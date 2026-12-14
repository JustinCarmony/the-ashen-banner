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

const WAR_BESTIARY_BOSS_MAP: Dictionary = {
	"war_05": ["boss_lord_corvus_guard", "boss_lord_corvus"],
	"war_08": ["boss_imperial_aegis_guard"],
}

const SUPPORT_WAR_RUNES: Array[String] = ["healing_wind", "shield_wall", "ember_rally"]
const OFFENSIVE_WAR_RUNES: Array[String] = ["cavalry_charge", "fire_spear", "lightning_volley", "imperial_barrage", "shadow_ambush"]
const EXTENDED_RANGE_WAR_RUNES: Array[String] = ["fire_spear", "lightning_volley", "imperial_barrage"]
const NAVY_PASSABLE_TERRAINS: Array[String] = ["river", "water", "coast", "dock"]
const REPLAY_DRILL_STIPEND: int = 250

var war_id: String = ""
var war_data: Dictionary = {}
var is_replay: bool = false
var last_reward_summary: Dictionary = {}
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


func start_war_battle(p_war_id: String, p_is_replay: bool = false) -> bool:
	if not DataRegistry.war_battles.has(p_war_id):
		return false
	war_id = p_war_id
	war_data = DataRegistry.war_battles[p_war_id]
	is_replay = p_is_replay
	last_reward_summary.clear()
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
	var morale_atk := 0
	var morale_def := 0
	if side == "player":
		var mb: Dictionary = GameState.get_castle_morale_bonuses()
		morale_atk = int(mb.get("army_atk_bonus", 0))
		morale_def = int(mb.get("army_def_bonus", 0))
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
		"atk": int(u.get("atk", army_role.get("atk", 10))) + star_bonus + sub_bonus + morale_atk,
		"def": int(u.get("def", army_role.get("def", 8))) + int(star_bonus / 2) + sub_bonus + morale_def,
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
			var speaker_id: String = str(trig.get("speaker", "")).strip_edges()
			if speaker_id == "":
				speaker_id = "elena"
			var star_v: Variant = DataRegistry.stars.get(speaker_id, {})
			var star_def: Dictionary = star_v as Dictionary if typeof(star_v) == TYPE_DICTIONARY else {}
			var speaker_name: String = str(star_def.get("name", "")).strip_edges()
			if speaker_name == "":
				speaker_name = "Elena Maris" if speaker_id == "elena" else speaker_id.capitalize()
			var cutin: Dictionary = {
				"speaker": speaker_id,
				"speaker_name": speaker_name,
				"text": str(trig.get("text", "")),
			}
			pending_cutins.append(cutin)
			battle_log.append("%s: \"%s\"" % [speaker_name, cutin["text"]])


func get_terrain_at(x: int, y: int) -> String:
	if y < 0 or y >= height or x < 0 or x >= width:
		return "mountain"
	return str(terrain[y][x])


func get_terrain_info(x: int, y: int) -> Dictionary:
	var t_name: String = get_terrain_at(x, y)
	var td: Dictionary = TERRAIN_DATA.get(t_name, {"move_cost": 1, "def_bonus": 0})
	var m_cost: int = int(td.get("move_cost", 1))
	var d_bonus: int = int(td.get("def_bonus", 0))
	return {
		"terrain": t_name,
		"label": t_name.capitalize(),
		"move_cost": m_cost,
		"def_bonus": d_bonus,
		"def_bonus_pct": d_bonus * 5,
		"impassable": m_cost >= 99,
	}


func is_flanking_attack(attacker: Dictionary, target: Dictionary) -> bool:
	if attacker.is_empty() or target.is_empty():
		return false
	var atk_side: String = str(attacker.get("side", ""))
	var atk_uid: String = str(attacker.get("uid", ""))
	var tx: int = int(target.get("x", -1))
	var ty: int = int(target.get("y", -1))
	for other in units:
		if not bool(other.get("alive", false)):
			continue
		if str(other.get("side", "")) != atk_side:
			continue
		if str(other.get("uid", "")) == atk_uid:
			continue
		var d: int = abs(int(other.get("x", -99)) - tx) + abs(int(other.get("y", -99)) - ty)
		if d == 1:
			return true
	return false


func is_support_war_rune(skill_id: String) -> bool:
	return skill_id in SUPPORT_WAR_RUNES


func is_offensive_war_rune(skill_id: String) -> bool:
	return skill_id in OFFENSIVE_WAR_RUNES


func _get_unit_step_cost(unit: Dictionary, terrain_name: String) -> int:
	if str(unit.get("unit_type", "")) == "navy":
		return 1 if terrain_name in NAVY_PASSABLE_TERRAINS else 99
	return int(TERRAIN_DATA.get(terrain_name, {}).get("move_cost", 1))


func preview_attack(attacker_uid: String, target_uid: String, use_skill: bool = false) -> Dictionary:
	var atk_u: Dictionary = _find_unit(attacker_uid)
	var def_u: Dictionary = _find_unit(target_uid)
	if atk_u.is_empty() or def_u.is_empty() or not bool(atk_u["alive"]) or not bool(def_u["alive"]):
		return {"ok": false, "in_range": false, "flanked": false}
	var sk: String = str(atk_u["skill"])
	var can_use_off_skill: bool = use_skill and int(atk_u["skill_uses"]) > 0 and is_offensive_war_rune(sk)
	var dist: int = abs(int(atk_u["x"]) - int(def_u["x"])) + abs(int(atk_u["y"]) - int(def_u["y"]))
	var eff_range: int = int(atk_u["range"]) + (1 if (can_use_off_skill and sk in EXTENDED_RANGE_WAR_RUNES) else 0)
	var in_range: bool = dist <= eff_range
	var bonus: float = float(MATCHUP_BONUS.get("%s:%s" % [str(atk_u["unit_type"]), str(def_u["unit_type"])], 1.0))
	if can_use_off_skill:
		bonus *= 1.50
	var t_info: Dictionary = get_terrain_info(int(def_u["x"]), int(def_u["y"]))
	var t_def: int = int(t_info["def_bonus"])
	var flanked: bool = is_flanking_attack(atk_u, def_u)
	var raw_dmg: float = (float(int(atk_u["atk"])) * bonus - float(int(def_u["def"]) + t_def) * 0.45) * 0.44
	if flanked:
		raw_dmg *= 1.25
	var est_dmg: int = maxi(1, int(round(raw_dmg)))
	var est_counter: int = 0
	if int(def_u["hp"]) - est_dmg > 0 and dist <= int(def_u["range"]) and not (can_use_off_skill and sk == "shadow_ambush"):
		est_counter = maxi(0, int(round((float(int(def_u["atk"])) - float(int(atk_u["def"])) * 0.55) * 0.25)))
	return {
		"ok": true,
		"in_range": in_range,
		"flanked": flanked,
		"matchup_mult": float(MATCHUP_BONUS.get("%s:%s" % [str(atk_u["unit_type"]), str(def_u["unit_type"])], 1.0)),
		"dmg_to_def": est_dmg,
		"dmg_to_atk": est_counter,
		"target_terrain": str(t_info["label"]),
		"target_def_pct": int(t_info["def_bonus_pct"]),
	}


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
			var step_cost := _get_unit_step_cost(unit, t)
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
	if not is_support_war_rune(sk):
		return {"ok": false, "reason": "not_support_rune"}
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
	elif sk == "ember_rally":
		for ally in units:
			if ally["side"] == u["side"] and ally["alive"]:
				ally["atk"] = int(ally["atk"]) + 2
				ally["hp"] = min(int(ally["max_hp"]), int(ally["hp"]) + 2)
		msg = "%s sounds EMBER RALLY! Allied divisions gain +2 ATK & +2 HP!" % u["name"]
	battle_log.append(msg)
	return {"ok": true, "text": msg}


func attack_unit(attacker_uid: String, target_uid: String, use_skill: bool = false) -> Dictionary:
	var atk_u: Dictionary = _find_unit(attacker_uid)
	var def_u: Dictionary = _find_unit(target_uid)
	if atk_u.is_empty() or def_u.is_empty() or not bool(atk_u["alive"]) or not bool(def_u["alive"]):
		return {"ok": false}
	var sk: String = str(atk_u["skill"])
	var can_use_off_skill: bool = use_skill and int(atk_u["skill_uses"]) > 0 and is_offensive_war_rune(sk)
	var dist: int = abs(int(atk_u["x"]) - int(def_u["x"])) + abs(int(atk_u["y"]) - int(def_u["y"]))
	var eff_range: int = int(atk_u["range"]) + (1 if (can_use_off_skill and sk in EXTENDED_RANGE_WAR_RUNES) else 0)
	if dist > eff_range:
		return {"ok": false, "reason": "out_of_range"}

	var bonus: float = float(MATCHUP_BONUS.get("%s:%s" % [str(atk_u["unit_type"]), str(def_u["unit_type"])], 1.0))
	var skill_tag: String = ""
	if can_use_off_skill:
		atk_u["skill_uses"] = int(atk_u["skill_uses"]) - 1
		bonus *= 1.50
		skill_tag = " [%s!]" % sk.replace("_", " ").capitalize()
	var t_def: int = int(TERRAIN_DATA.get(get_terrain_at(int(def_u["x"]), int(def_u["y"])), {}).get("def_bonus", 0))
	var flanked: bool = is_flanking_attack(atk_u, def_u)
	var raw_dmg: float = (float(int(atk_u["atk"])) * bonus - float(int(def_u["def"]) + t_def) * 0.45) * 0.44
	if flanked:
		raw_dmg *= 1.25
	var dmg_to_def: int = maxi(1, int(round(raw_dmg)))
	def_u["hp"] = maxi(0, int(def_u["hp"]) - dmg_to_def)
	var dmg_to_atk: int = 0
	if int(def_u["hp"]) <= 0:
		def_u["alive"] = false
	elif dist <= int(def_u["range"]) and not (can_use_off_skill and sk == "shadow_ambush"):
		dmg_to_atk = maxi(0, int(round((float(int(def_u["atk"])) - float(int(atk_u["def"])) * 0.55) * 0.25)))
		atk_u["hp"] = maxi(0, int(atk_u["hp"]) - dmg_to_atk)
		if int(atk_u["hp"]) <= 0:
			atk_u["alive"] = false

	atk_u["acted"] = true
	var flank_tag: String = " FLANKING PINCER! (+25% DMG)" if flanked else ""
	var msg: String = "%s%s clashes with %s! (%d dmg / %d counter)%s" % [str(atk_u["name"]), skill_tag, str(def_u["name"]), dmg_to_def, dmg_to_atk, flank_tag]
	battle_log.append(msg)
	_evaluate_outcome()
	return {
		"ok": true,
		"attacker_uid": str(atk_u["uid"]),
		"target_uid": str(def_u["uid"]),
		"target_pos": Vector2i(int(def_u["x"]), int(def_u["y"])),
		"dmg_to_def": dmg_to_def,
		"dmg_to_atk": dmg_to_atk,
		"flanked": flanked,
		"text": msg,
		"outcome": outcome,
	}


func end_player_turn() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	active_side = "enemy"
	var cap_tile: Vector2i = get_capture_tile()
	for eu in units:
		if str(eu["side"]) != "enemy" or not bool(eu["alive"]):
			continue
		if outcome != "ongoing":
			break
		eu["acted"] = false
		var valid_tiles: Array[Vector2i] = _get_valid_move_tiles(eu)
		if valid_tiles.is_empty():
			eu["acted"] = true
			continue

		var living_players: Array[Dictionary] = []
		for pu in units:
			if str(pu["side"]) == "player" and bool(pu["alive"]):
				living_players.append(pu)
		if living_players.is_empty():
			break

		var eu_sk: String = str(eu.get("skill", ""))
		var eu_uses: int = int(eu.get("skill_uses", 0))
		var eu_is_cmdr: bool = bool(eu.get("is_commander", false))
		var can_off_rune: bool = eu_uses > 0 and is_offensive_war_rune(eu_sk)
		var can_sup_rune: bool = eu_uses > 0 and is_support_war_rune(eu_sk)

		# Enemy commanders / support units with a support war rune trigger it cleanly when beneficial
		if can_sup_rune and (eu_is_cmdr or str(eu.get("unit_type", "")) == "support"):
			var should_cast_sup: bool = false
			if eu_sk == "healing_wind":
				for ally_e in units:
					if str(ally_e["side"]) == "enemy" and bool(ally_e["alive"]) and int(ally_e["hp"]) <= int(ally_e["max_hp"]) - 3:
						should_cast_sup = true
						break
			elif turn_number >= 2 and eu_uses >= 2:
				var min_p_dist: int = 99
				for pu in living_players:
					var dp: int = abs(int(eu["x"]) - int(pu["x"])) + abs(int(eu["y"]) - int(pu["y"]))
					if dp < min_p_dist:
						min_p_dist = dp
				if min_p_dist <= 5:
					should_cast_sup = true
			if should_cast_sup:
				var sres: Dictionary = activate_support_war_rune(str(eu["uid"]))
				if bool(sres.get("ok", false)):
					events.append(sres)
					continue

		# Evaluate all (tile, target) attack combinations with tactical scoring
		var best_attack_score: float = -999999.0
		var best_attack_tile: Vector2i = Vector2i(int(eu["x"]), int(eu["y"]))
		var best_attack_target: Dictionary = {}
		var best_attack_use_skill: bool = false
		var eu_base_range: int = int(eu["range"])
		var eu_max_range: int = eu_base_range + (1 if (can_off_rune and eu_sk in EXTENDED_RANGE_WAR_RUNES) else 0)

		for tile in valid_tiles:
			if eu_is_cmdr and turn_number < 3:
				var min_dp_cmd: int = 99
				for pu in living_players:
					var dp_c: int = abs(tile.x - int(pu["x"])) + abs(tile.y - int(pu["y"]))
					if dp_c < min_dp_cmd:
						min_dp_cmd = dp_c
				if min_dp_cmd < 2:
					continue
			for p_tgt in living_players:
				var d: int = abs(tile.x - int(p_tgt["x"])) + abs(tile.y - int(p_tgt["y"]))
				if d <= eu_max_range:
					var needs_skill_for_range: bool = d > eu_base_range
					var wants_skill: bool = can_off_rune and (needs_skill_for_range or eu_is_cmdr or int(eu["hp"]) * 4 <= int(eu["max_hp"]) * 3)
					var score: float = _score_ai_attack(eu, tile, p_tgt, cap_tile, d)
					if wants_skill:
						score += 12.0
					if score > best_attack_score:
						best_attack_score = score
						best_attack_tile = tile
						best_attack_target = p_tgt
						best_attack_use_skill = wants_skill

		if not best_attack_target.is_empty():
			eu["x"] = best_attack_tile.x
			eu["y"] = best_attack_tile.y
			events.append(attack_unit(str(eu["uid"]), str(best_attack_target["uid"]), best_attack_use_skill))
		else:
			var best_move_tile: Vector2i = _choose_ai_advance_tile(eu, valid_tiles, living_players, cap_tile)
			eu["x"] = best_move_tile.x
			eu["y"] = best_move_tile.y
			eu["acted"] = true

	turn_number += 1
	active_side = "player"
	for pu in units:
		if str(pu["side"]) == "player" and bool(pu["alive"]):
			pu["acted"] = false
	_check_mid_battle_triggers()
	_evaluate_outcome()
	return events


func _get_valid_move_tiles(unit: Dictionary) -> Array[Vector2i]:
	var valid: Array[Vector2i] = []
	var uid: String = str(unit["uid"])
	for tile in get_reachable_tiles(unit):
		var occ: Dictionary = get_unit_at(tile.x, tile.y)
		if occ.is_empty() or str(occ["uid"]) == uid:
			valid.append(tile)
	return valid


func _score_ai_attack(eu: Dictionary, tile: Vector2i, target: Dictionary, cap_tile: Vector2i, dist: int) -> float:
	var matchup: float = float(MATCHUP_BONUS.get("%s:%s" % [str(eu["unit_type"]), str(target["unit_type"])], 1.0))
	var tgt_t_def: int = int(TERRAIN_DATA.get(get_terrain_at(int(target["x"]), int(target["y"])), {}).get("def_bonus", 0))
	var tile_def: int = int(TERRAIN_DATA.get(get_terrain_at(tile.x, tile.y), {}).get("def_bonus", 0))
	var flanked: bool = is_flanking_attack(eu, target)
	var raw_dmg: float = (float(int(eu["atk"])) * matchup - float(int(target["def"]) + tgt_t_def) * 0.45) * 0.44
	if flanked:
		raw_dmg *= 1.25
	var est_dmg: int = maxi(1, int(round(raw_dmg)))

	var score: float = float(est_dmg) * 8.0
	if flanked:
		score += 36.0
	if est_dmg >= int(target["hp"]):
		score += 42.0

	var hp_ratio: float = float(int(target["hp"])) / float(maxi(1, int(target["max_hp"])))
	score += (1.0 - hp_ratio) * 18.0

	var tgt_type: String = str(target.get("unit_type", "infantry"))
	if tgt_type in ["archer", "mage"]:
		score += 15.0
		if hp_ratio < 0.75:
			score += 20.0

	if bool(target.get("is_commander", false)):
		score += 10.0

	# Respect terrain defense & chokepoints
	score += float(tile_def) * 3.5
	score -= float(tgt_t_def) * 2.0

	# Capture map objective defense
	if cap_tile.x >= 0:
		var tgt_cap_d: int = abs(int(target["x"]) - cap_tile.x) + abs(int(target["y"]) - cap_tile.y)
		if tgt_cap_d <= 3:
			score += 24.0
		if tile == cap_tile:
			score += 16.0

	# Minimize counter-attack risk (especially for archers/mages attacking at range 2)
	if int(target["hp"]) - est_dmg > 0 and dist <= int(target["range"]):
		var est_counter: int = maxi(0, int(round((float(int(target["atk"])) - float(int(eu["def"])) * 0.55) * 0.25)))
		score -= float(est_counter) * 4.5

	return score


func _compute_bfs_distance_field(unit: Dictionary, goal_pos: Vector2i) -> Dictionary:
	var dist_map: Dictionary = {}
	var queue: Array[Vector2i] = []
	var goal_cost: int = _get_unit_step_cost(unit, get_terrain_at(goal_pos.x, goal_pos.y))
	if goal_cost < 99:
		dist_map[goal_pos] = 0
		queue.append(goal_pos)
	else:
		# If goal tile itself is impassable for this unit (e.g. navy targeting land unit), seed from walkable tiles nearest the goal
		var best_m: int = 9999
		for y in range(height):
			for x in range(width):
				if _get_unit_step_cost(unit, get_terrain_at(x, y)) < 99:
					var md: int = abs(x - goal_pos.x) + abs(y - goal_pos.y)
					if md < best_m:
						best_m = md
		for y in range(height):
			for x in range(width):
				if _get_unit_step_cost(unit, get_terrain_at(x, y)) < 99:
					var md: int = abs(x - goal_pos.x) + abs(y - goal_pos.y)
					if md == best_m:
						var p: Vector2i = Vector2i(x, y)
						dist_map[p] = 0
						queue.append(p)
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var cur_d: int = int(dist_map[cur])
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var np: Vector2i = cur + dir
			if np.x < 0 or np.x >= width or np.y < 0 or np.y >= height:
				continue
			if dist_map.has(np):
				continue
			if _get_unit_step_cost(unit, get_terrain_at(np.x, np.y)) >= 99:
				continue
			dist_map[np] = cur_d + 1
			queue.append(np)
	return dist_map


func _choose_ai_advance_tile(eu: Dictionary, valid_tiles: Array[Vector2i], living_players: Array[Dictionary], cap_tile: Vector2i) -> Vector2i:
	var best_tile: Vector2i = Vector2i(int(eu["x"]), int(eu["y"]))
	var best_score: float = -999999.0

	# Pick primary strategic goal: defend threatened capture tile, or pursue highest-value target
	var focus_pos: Vector2i = Vector2i(int(living_players[0]["x"]), int(living_players[0]["y"]))
	var focus_prio: float = -999999.0
	var cap_threatened: bool = false
	if cap_tile.x >= 0:
		for p in living_players:
			var dc: int = abs(int(p["x"]) - cap_tile.x) + abs(int(p["y"]) - cap_tile.y)
			if dc <= 4:
				cap_threatened = true
				break

	if cap_threatened and not bool(eu.get("is_commander", false)):
		focus_pos = cap_tile
	else:
		for p in living_players:
			var d: int = abs(int(eu["x"]) - int(p["x"])) + abs(int(eu["y"]) - int(p["y"]))
			var hp_ratio: float = float(int(p["hp"])) / float(maxi(1, int(p["max_hp"])))
			var prio: float = -float(d) * 3.0 + (1.0 - hp_ratio) * 14.0
			if str(p.get("unit_type", "")) in ["archer", "mage"]:
				prio += 10.0
			if is_flanking_attack(eu, p):
				prio += 16.0
			if cap_tile.x >= 0:
				var dc: int = abs(int(p["x"]) - cap_tile.x) + abs(int(p["y"]) - cap_tile.y)
				if dc <= 4:
					prio += 18.0
			if prio > focus_prio:
				focus_prio = prio
				focus_pos = Vector2i(int(p["x"]), int(p["y"]))

	var bfs_dist: Dictionary = _compute_bfs_distance_field(eu, focus_pos)
	var is_cmdr: bool = bool(eu.get("is_commander", false))
	for tile in valid_tiles:
		var raw_manhattan: int = abs(tile.x - focus_pos.x) + abs(tile.y - focus_pos.y)
		var path_dist: int = int(bfs_dist.get(tile, raw_manhattan + 20))
		var tile_def: int = int(TERRAIN_DATA.get(get_terrain_at(tile.x, tile.y), {}).get("def_bonus", 0))
		var sc: float = -float(path_dist) * 8.0 - float(raw_manhattan) * 0.5 + float(tile_def) * 1.4
		if is_cmdr and turn_number < 3:
			# Commanders hold strategic ground behind their vanguard on opening turns instead of rushing into Turn 2 snipes
			var nearest_p: int = 99
			for p in living_players:
				var dp: int = abs(tile.x - int(p["x"])) + abs(tile.y - int(p["y"]))
				if dp < nearest_p:
					nearest_p = dp
			sc = float(tile_def) * 6.0 - abs(float(nearest_p) - 4.0) * 5.0
		if cap_tile.x >= 0 and tile == cap_tile:
			sc += 14.0
		# Bonus for moving adjacent to a player unit to enable flanking next turn
		for p in living_players:
			var dp: int = abs(tile.x - int(p["x"])) + abs(tile.y - int(p["y"]))
			if dp == 1:
				sc += 6.0
				if is_flanking_attack(eu, p):
					sc += 8.0
		if sc > best_score:
			best_score = sc
			best_tile = tile

	return best_tile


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
		var already_won: bool = GameState.completed_wars.has(war_id)
		if is_replay:
			GameState.add_potch(REPLAY_DRILL_STIPEND)
			last_reward_summary = {"is_replay": true, "potch": REPLAY_DRILL_STIPEND, "item_id": ""}
			battle_log.append("Practice Victory! Awarded %dP drill stipend." % REPLAY_DRILL_STIPEND)
		else:
			GameState.completed_wars[war_id] = "victory"
			_record_war_bestiary_victory()
			var rew: Dictionary = war_data.get("rewards", {})
			if not already_won:
				var p_award: int = int(rew.get("potch", 0))
				var item_award: String = str(rew.get("item_id", ""))
				if p_award > 0:
					GameState.add_potch(p_award)
				if item_award != "":
					GameState.add_item(item_award, 1)
				last_reward_summary = {"is_replay": false, "potch": p_award, "item_id": item_award}
			else:
				GameState.add_potch(REPLAY_DRILL_STIPEND)
				last_reward_summary = {"is_replay": true, "potch": REPLAY_DRILL_STIPEND, "item_id": ""}
				battle_log.append("Practice Victory! Awarded %dP drill stipend." % REPLAY_DRILL_STIPEND)
	elif not p_any or not p_cmd_alive:
		outcome = "defeat"


func _record_war_bestiary_victory() -> void:
	var mapped_v: Variant = WAR_BESTIARY_BOSS_MAP.get(war_id, [])
	if typeof(mapped_v) != TYPE_ARRAY:
		return
	for bid_v in (mapped_v as Array):
		var bid: String = str(bid_v).strip_edges()
		if bid != "" and DataRegistry.enemies.has(bid):
			GameState.set_flag("defeated_enemy_" + bid, true)
			GameState.defeated_bosses[bid] = true


func _find_unit(uid: String) -> Dictionary:
	for u in units:
		if u["uid"] == uid:
			return u
	return {}
