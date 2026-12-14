class_name ArmyEngine
extends RefCounted
## Full Tactical Grid War Battle Engine supporting all 8 campaigns, Capture Tiles, Survive-Turn VCs, Mid-Battle Triggers, Sub-Officers & 8 War Runes.

const TERRAIN_DATA := {
	"plain":    {"move_cost": 1, "def_bonus": 0},
	"forest":   {"move_cost": 2, "def_bonus": 3},
	"hill":     {"move_cost": 2, "def_bonus": 4},
	"bridge":   {"move_cost": 1, "def_bonus": 1},
	"fort":     {"move_cost": 1, "def_bonus": 6},
	"river":    {"move_cost": 99, "def_bonus": 0},
	"mountain": {"move_cost": 99, "def_bonus": 5},
	"wall":     {"move_cost": 99, "def_bonus": 8},
}

const MATCHUP_BONUS := {
	"cavalry:archer": 1.35,
	"archer:mage": 1.30,
	"mage:infantry": 1.35,
	"infantry:cavalry": 1.30,
}

var war_id: String = ""
var war_data: Dictionary = {}
var width: int = 12
var height: int = 9
var terrain: Array = []
var units: Array[Dictionary] = []
var turn_number: int = 1
var active_side: String = "player"
var outcome: String = "ongoing"
var battle_log: Array[String] = []
var triggered_dialogue_turns: Dictionary = {}
var pending_cutins: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


func _init(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()


func start_war_battle(p_war_id: String) -> bool:
	if not DataRegistry.war_battles.has(p_war_id):
		return false
	war_id = p_war_id
	war_data = DataRegistry.war_battles[p_war_id]
	width = int(war_data.get("grid_width", 12))
	height = int(war_data.get("grid_height", 9))
	terrain = _build_terrain_grid(war_data)
	units.clear()
	battle_log.clear()
	triggered_dialogue_turns.clear()
	pending_cutins.clear()
	turn_number = 1
	active_side = "player"
	outcome = "ongoing"

	var star_bonus: int = int(GameState.get_star_count() / 15)
	for idx in range(war_data.get("player_units", []).size()):
		var u: Dictionary = war_data["player_units"][idx]
		units.append(_create_unit(u, "player", idx, star_bonus))
	for idx in range(war_data.get("enemy_units", []).size()):
		var u: Dictionary = war_data["enemy_units"][idx]
		units.append(_create_unit(u, "enemy", idx, 0))

	battle_log.append("WAR BATTLE: %s — %s" % [get_battle_title(), get_objective_text()])
	_check_mid_battle_triggers()
	return true


func get_battle_title() -> String:
	return str(war_data.get("name", war_data.get("title", war_id)))


func get_objective_text() -> String:
	if war_data.has("subtitle") and str(war_data["subtitle"]) != "":
		return str(war_data["subtitle"])
	var vc: Dictionary = war_data.get("victory_condition", {})
	var vtype: String = str(vc.get("type", "defeat_commander"))
	match vtype:
		"defeat_commander_or_capture", "capture_fort_or_defeat_commander":
			return "Defeat the Enemy Commander or Capture the Target Fort!"
		"survive_turns_or_defeat_commander":
			return "Hold the line for %d turns or defeat the Enemy Commander!" % int(vc.get("survive_turns", 6))
		_:
			return "Defeat the Enemy Commander!"


func get_capture_tile() -> Vector2i:
	var vc: Dictionary = war_data.get("victory_condition", {})
	if vc.has("capture_tile"):
		var arr: Array = vc["capture_tile"]
		if arr.size() >= 2:
			return Vector2i(int(arr[0]), int(arr[1]))
	return Vector2i(-1, -1)


func _build_terrain_grid(wd: Dictionary) -> Array:
	if wd.has("terrain") and typeof(wd["terrain"]) == TYPE_ARRAY and wd["terrain"].size() > 0:
		return wd["terrain"].duplicate(true)
	var grid: Array = []
	var rows: Array = wd.get("terrain_rows", [])
	var legend := {".": "plain", "F": "forest", "H": "hill", "~": "river", "=": "bridge", "C": "fort", "^": "mountain", "#": "wall"}
	for y in range(height):
		var row: Array = []
		var src := str(rows[y]) if y < rows.size() else ""
		for x in range(width):
			var ch := src.substr(x, 1) if x < src.length() else "."
			row.append(legend.get(ch, "plain"))
		grid.append(row)
	return grid


func _create_unit(u: Dictionary, side: String, idx: int, star_bonus: int) -> Dictionary:
	var cid := str(u.get("commander_id", ""))
	var star_def: Dictionary = DataRegistry.stars.get(cid, {})
	var army_role: Dictionary = star_def.get("army_role", {})
	var sub_bonus := 0
	for sub_id in u.get("sub_officers", []):
		if GameState.recruited_stars.has(str(sub_id)):
			sub_bonus += 1
	var max_hp := int(u.get("max_hp", u.get("hp", 10)))
	var uid := str(u.get("id", "%s_%d" % [side, idx]))
	var vc_tgt := str(war_data.get("victory_condition", {}).get("target_unit", ""))
	var dc_tgt := str(war_data.get("defeat_condition", {}).get("target_unit", ""))
	var is_cmd := bool(u.get("is_commander", idx == 0)) or uid == vc_tgt or uid == dc_tgt
	return {
		"uid": uid,
		"name": u.get("name", star_def.get("name", "Unit %d" % idx)),
		"commander_id": cid,
		"side": side,
		"unit_type": str(u.get("unit_type", army_role.get("unit_type", "infantry"))),
		"x": clampi(int(u.get("x", 0)), 0, width - 1),
		"y": clampi(int(u.get("y", 0)), 0, height - 1),
		"hp": int(u.get("hp", max_hp)),
		"max_hp": max_hp,
		"atk": int(u.get("atk", army_role.get("atk", 10))) + star_bonus + sub_bonus,
		"def": int(u.get("def", army_role.get("def", 8))) + int(star_bonus / 2) + sub_bonus,
		"mov": int(u.get("move", u.get("mov", army_role.get("mov", 4)))),
		"range": int(u.get("range", 2 if str(u.get("unit_type", "")) in ["archer", "mage"] else 1)),
		"is_commander": is_cmd,
		"skill": str(u.get("war_rune", u.get("skill", army_role.get("commander_skill", "ember_rally")))),
		"skill_uses": 2,
		"acted": false,
		"alive": true,
	}


func _check_mid_battle_triggers() -> void:
	for trig in war_data.get("mid_battle_triggers", []):
		var t_turn := int(trig.get("turn", -1))
		if t_turn == turn_number and not triggered_dialogue_turns.has(t_turn):
			triggered_dialogue_turns[t_turn] = true
			var cutin := {"speaker": str(trig.get("speaker", "elena")), "text": str(trig.get("text", ""))}
			pending_cutins.append(cutin)
			battle_log.append("[%s]: \"%s\"" % [cutin["speaker"].capitalize(), cutin["text"]])


func get_terrain_at(x: int, y: int) -> String:
	if y < 0 or y >= height or x < 0 or x >= width:
		return "mountain"
	return str(terrain[y][x])


func get_unit_at(x: int, y: int) -> Dictionary:
	for u in units:
		if u["alive"] and u["x"] == x and u["y"] == y:
			return u
	return {}


func get_reachable_tiles(unit: Dictionary) -> Array[Vector2i]:
	var visited := {Vector2i(unit["x"], unit["y"]): 0}
	var queue: Array = [[Vector2i(unit["x"], unit["y"]), 0]]
	var result: Array[Vector2i] = []
	var max_mov := int(unit["mov"])
	var is_navy := str(unit["unit_type"]) == "navy"
	while queue.size() > 0:
		var item = queue.pop_front()
		var pos: Vector2i = item[0]
		var cost: int = item[1]
		result.append(pos)
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var np: Vector2i = pos + dir
			if np.x < 0 or np.x >= width or np.y < 0 or np.y >= height:
				continue
			var t := get_terrain_at(np.x, np.y)
			var step_cost := 1 if (is_navy and t == "river") else int(TERRAIN_DATA.get(t, {}).get("move_cost", 1))
			if step_cost >= 99:
				continue
			var occ := get_unit_at(np.x, np.y)
			if not occ.is_empty() and occ["side"] != unit["side"]:
				continue
			var nc := cost + step_cost
			if nc <= max_mov and (not visited.has(np) or nc < visited[np]):
				visited[np] = nc
				queue.append([np, nc])
	return result


func move_unit(unit_uid: String, dest: Vector2i) -> bool:
	var u := _find_unit(unit_uid)
	if u.is_empty() or not u["alive"] or u["acted"]:
		return false
	var occ := get_unit_at(dest.x, dest.y)
	if not occ.is_empty() and occ["uid"] != u["uid"]:
		return false
	if dest not in get_reachable_tiles(u):
		return false
	u["x"] = dest.x
	u["y"] = dest.y
	_evaluate_outcome()
	return true


func activate_support_war_rune(unit_uid: String) -> Dictionary:
	var u := _find_unit(unit_uid)
	if u.is_empty() or not u["alive"] or u["acted"] or int(u["skill_uses"]) <= 0:
		return {"ok": false}
	var sk := str(u["skill"])
	u["skill_uses"] = int(u["skill_uses"]) - 1
	u["acted"] = true
	var msg := ""
	if sk == "healing_wind":
		for ally in units:
			if ally["side"] == u["side"] and ally["alive"]:
				ally["hp"] = min(int(ally["max_hp"]), int(ally["hp"]) + 4)
		msg = "%s invokes HEALING WIND! All allied divisions recover +4 HP!" % u["name"]
	elif sk == "shield_wall":
		for ally in units:
			if ally["side"] == u["side"] and ally["alive"]:
				ally["def"] = int(ally["def"]) + 3
		msg = "%s raises SHIELD WALL! Allied army DEF +3!" % u["name"]
	else:
		for ally in units:
			if ally["side"] == u["side"] and ally["alive"]:
				ally["atk"] = int(ally["atk"]) + 2
				ally["hp"] = min(int(ally["max_hp"]), int(ally["hp"]) + 2)
		msg = "%s sounds EMBER RALLY! Allied divisions gain +2 ATK & +2 HP!" % u["name"]
	battle_log.append(msg)
	return {"ok": true, "text": msg}


func attack_unit(attacker_uid: String, target_uid: String, use_skill: bool = false) -> Dictionary:
	var atk_u := _find_unit(attacker_uid)
	var def_u := _find_unit(target_uid)
	if atk_u.is_empty() or def_u.is_empty() or not atk_u["alive"] or not def_u["alive"]:
		return {"ok": false}
	var dist: int = abs(int(atk_u["x"]) - int(def_u["x"])) + abs(int(atk_u["y"]) - int(def_u["y"]))
	var eff_range: int = int(atk_u["range"]) + (1 if (use_skill and str(atk_u["skill"]) in ["fire_spear", "lightning_volley", "imperial_barrage"]) else 0)
	if dist > eff_range:
		return {"ok": false, "reason": "out_of_range"}

	var bonus := float(MATCHUP_BONUS.get("%s:%s" % [atk_u["unit_type"], def_u["unit_type"]], 1.0))
	var skill_tag := ""
	if use_skill and int(atk_u["skill_uses"]) > 0:
		atk_u["skill_uses"] = int(atk_u["skill_uses"]) - 1
		bonus *= 1.50
		skill_tag = " [%s!]" % str(atk_u["skill"]).replace("_", " ").capitalize()
	var t_def := int(TERRAIN_DATA.get(get_terrain_at(int(def_u["x"]), int(def_u["y"])), {}).get("def_bonus", 0))
	var dmg_to_def: int = max(1, int(round((float(atk_u["atk"]) * bonus - float(int(def_u["def"]) + t_def) * 0.45) * 0.44)))
	def_u["hp"] = max(0, int(def_u["hp"]) - dmg_to_def)
	var dmg_to_atk := 0
	if int(def_u["hp"]) <= 0:
		def_u["alive"] = false
	elif dist <= int(def_u["range"]) and not (use_skill and str(atk_u["skill"]) == "shadow_ambush"):
		dmg_to_atk = max(0, int(round((float(def_u["atk"]) - float(atk_u["def"]) * 0.55) * 0.25)))
		atk_u["hp"] = max(0, int(atk_u["hp"]) - dmg_to_atk)
		if int(atk_u["hp"]) <= 0:
			atk_u["alive"] = false

	atk_u["acted"] = true
	var msg := "%s%s clashes with %s! (%d dmg / %d counter)" % [atk_u["name"], skill_tag, def_u["name"], dmg_to_def, dmg_to_atk]
	battle_log.append(msg)
	_evaluate_outcome()
	return {"ok": true, "dmg_to_def": dmg_to_def, "dmg_to_atk": dmg_to_atk, "text": msg, "outcome": outcome}


func end_player_turn() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	active_side = "enemy"
	for eu in units:
		if eu["side"] != "enemy" or not eu["alive"]:
			continue
		if outcome != "ongoing":
			break
		eu["acted"] = false
		var target := _nearest_enemy(eu, "player")
		if target.is_empty():
			break
		var best_tile := Vector2i(int(eu["x"]), int(eu["y"]))
		var best_dist := 9999
		for tile in get_reachable_tiles(eu):
			var occ := get_unit_at(tile.x, tile.y)
			if not occ.is_empty() and occ["uid"] != eu["uid"]:
				continue
			var d: int = abs(tile.x - int(target["x"])) + abs(tile.y - int(target["y"]))
			if d < best_dist:
				best_dist = d
				best_tile = tile
		eu["x"] = best_tile.x
		eu["y"] = best_tile.y
		if abs(int(eu["x"]) - int(target["x"])) + abs(int(eu["y"]) - int(target["y"])) <= int(eu["range"]):
			events.append(attack_unit(eu["uid"], target["uid"], false))
		else:
			eu["acted"] = true

	turn_number += 1
	active_side = "player"
	for pu in units:
		if pu["side"] == "player" and pu["alive"]:
			pu["acted"] = false
	_check_mid_battle_triggers()
	_evaluate_outcome()
	return events


func _nearest_enemy(unit: Dictionary, target_side: String) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 9999
	for other in units:
		if other["side"] == target_side and other["alive"]:
			var d: int = abs(int(unit["x"]) - int(other["x"])) + abs(int(unit["y"]) - int(other["y"]))
			if d < best_d:
				best_d = d
				best = other
	return best


func _evaluate_outcome() -> void:
	if outcome != "ongoing":
		return
	var p_cmd_alive := false
	var e_cmd_alive := false
	var p_any := false
	var e_any := false
	var cap_tile := get_capture_tile()
	var captured := false
	for u in units:
		if not u["alive"]:
			continue
		if u["side"] == "player":
			p_any = true
			if u["is_commander"]:
				p_cmd_alive = true
			if cap_tile.x >= 0 and int(u["x"]) == cap_tile.x and int(u["y"]) == cap_tile.y:
				captured = true
		else:
			e_any = true
			if u["is_commander"]:
				e_cmd_alive = true

	var vc: Dictionary = war_data.get("victory_condition", {})
	var survive_turns: int = int(vc.get("survive_turns", war_data.get("survive_turns", 0)))
	if captured or not e_any or not e_cmd_alive or (survive_turns > 0 and turn_number > survive_turns and p_cmd_alive):
		outcome = "victory"
		GameState.completed_wars[war_id] = "victory"
		var rew: Dictionary = war_data.get("rewards", {})
		if int(rew.get("potch", 0)) > 0:
			GameState.add_potch(int(rew["potch"]))
		if str(rew.get("item_id", "")) != "":
			GameState.add_item(str(rew["item_id"]), 1)
	elif not p_any or not p_cmd_alive:
		outcome = "defeat"


func _find_unit(uid: String) -> Dictionary:
	for u in units:
		if u["uid"] == uid:
			return u
	return {}
