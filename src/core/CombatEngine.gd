class_name CombatEngine
extends RefCounted
## Pure-logic 6-member Suikoden II-style turn-based combat & 3-party (18-hero) raid engine.

var allies: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var turn_number: int = 0
var battle_log: Array[String] = []
var is_boss_battle: bool = false
var is_raid_battle: bool = false
var raid_squads: Array = []          # Array of Arrays of star_ids (up to 3 squads of 6)
var current_raid_squad: int = 0
var fled: bool = false
var rng := RandomNumberGenerator.new()


func _init(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()


func start_battle(party_ids: Array, enemy_ids: Array, boss: bool = false) -> void:
	allies.clear()
	enemies.clear()
	battle_log.clear()
	turn_number = 0
	is_boss_battle = boss
	is_raid_battle = false
	fled = false

	for idx in range(min(6, party_ids.size())):
		var sid: String = str(party_ids[idx])
		if sid == "":
			continue
		allies.append(_build_ally_combatant(sid, idx))

	for idx in range(min(6, enemy_ids.size())):
		var eid: String = str(enemy_ids[idx])
		enemies.append(_build_enemy_combatant(eid, idx))


func start_raid_battle(squads: Array, boss_enemy_ids: Array) -> void:
	raid_squads = squads.duplicate(true)
	current_raid_squad = 0
	is_raid_battle = true
	is_boss_battle = true
	fled = false
	battle_log.clear()
	turn_number = 0
	enemies.clear()
	for idx in range(min(6, boss_enemy_ids.size())):
		enemies.append(_build_enemy_combatant(str(boss_enemy_ids[idx]), idx))
	_load_raid_squad(0)
	battle_log.append("THE IRON VANGUARD NIGHT RAID BEGINS! Squad 1 of %d takes the field!" % raid_squads.size())


func _load_raid_squad(squad_idx: int) -> void:
	allies.clear()
	if squad_idx < 0 or squad_idx >= raid_squads.size():
		return
	var sq: Array = raid_squads[squad_idx]
	for idx in range(min(6, sq.size())):
		var sid: String = str(sq[idx])
		if sid != "":
			allies.append(_build_ally_combatant(sid, idx))


func advance_raid_squad() -> bool:
	if not is_raid_battle:
		return false
	if current_raid_squad + 1 < raid_squads.size():
		current_raid_squad += 1
		_load_raid_squad(current_raid_squad)
		battle_log.append("Squad %d charges in to relieve the vanguard!" % (current_raid_squad + 1))
		return true
	return false


func _build_ally_combatant(star_id: String, slot: int) -> Dictionary:
	GameState._ensure_roster_entry(star_id)
	var def_data: Dictionary = DataRegistry.stars.get(star_id, {})
	var st: Dictionary = GameState.roster_state[star_id]
	var calc: Dictionary = GameState.get_character_stats(star_id)
	var runes_list: Array[String] = []
	for rslot in ["head", "right_hand", "left_hand"]:
		var rid := str(st.get("runes", {}).get(rslot, ""))
		if rid != "":
			runes_list.append(rid)
	return {
		"uid": "ally_%d_%s" % [slot, star_id],
		"id": star_id,
		"name": def_data.get("name", star_id),
		"side": "ally",
		"slot": slot,
		"row": "front" if slot < 3 else "back",
		"range": def_data.get("weapon_range", "S"),
		"level": int(st.get("level", 1)),
		"hp": clampi(int(st.get("hp", calc["max_hp"])), 1, calc["max_hp"]),
		"max_hp": calc["max_hp"],
		"mp": st.get("mp", calc["max_mp"]).duplicate(),
		"max_mp": calc["max_mp"].duplicate(),
		"str": calc["str"],
		"def": calc["def"],
		"mag": calc["mag"],
		"mdef": calc["mdef"],
		"spd": calc["spd"],
		"skl": calc["skl"],
		"lck": calc["lck"],
		"runes": runes_list,
		"statuses": {},
		"defending": false,
		"alive": true,
	}


func _build_enemy_combatant(enemy_id: String, slot: int) -> Dictionary:
	var ed: Dictionary = DataRegistry.enemies.get(enemy_id, {})
	var st: Dictionary = ed.get("stats", ed)
	var max_hp := int(st.get("hp", ed.get("hp", 60)))
	return {
		"uid": "enemy_%d_%s" % [slot, enemy_id],
		"id": enemy_id,
		"name": ed.get("name", enemy_id),
		"side": "enemy",
		"slot": slot,
		"row": "front" if slot < 3 else "back",
		"range": ed.get("range", "M"),
		"level": int(ed.get("level", 1)),
		"hp": max_hp,
		"max_hp": max_hp,
		"str": int(st.get("atk", st.get("str", 12))),
		"def": int(st.get("def", 8)),
		"mag": int(st.get("mag", 10)),
		"mdef": int(st.get("mdef", 8)),
		"spd": int(st.get("spd", 10)),
		"skl": int(st.get("skl", st.get("spd", 10))),
		"lck": int(st.get("luck", st.get("lck", 5))),
		"xp": int(ed.get("xp", 120)),
		"potch": int(ed.get("potch", 80)),
		"weaknesses": ed.get("weaknesses", []),
		"resistances": ed.get("resistances", []),
		"skills": ed.get("skills", []),
		"drops": ed.get("drops", []),
		"is_boss": bool(ed.get("is_boss", false)),
		"phases": ed.get("phases", []),
		"current_phase": 0,
		"statuses": {},
		"defending": false,
		"alive": true,
	}


func can_target_melee(attacker: Dictionary, target: Dictionary) -> bool:
	if not target.get("alive", false):
		return false
	var rng_type: String = str(attacker.get("range", "S"))
	if rng_type == "L":
		return true
	var enemy_front_alive := _has_alive_in_row(enemies if attacker["side"] == "ally" else allies, "front")
	if rng_type == "M":
		if target["row"] == "back" and enemy_front_alive:
			return false
		return true
	# S-range: must be in front row (or own front row empty), can only hit enemy front row if any alive
	var own_front_alive := _has_alive_in_row(allies if attacker["side"] == "ally" else enemies, "front")
	if attacker["row"] == "back" and own_front_alive:
		return false
	if target["row"] == "back" and enemy_front_alive:
		return false
	return true


func _has_alive_in_row(group: Array[Dictionary], row_name: String) -> bool:
	for c in group:
		if c.get("alive", false) and c.get("row", "front") == row_name:
			return true
	return false


func get_available_unites() -> Array[Dictionary]:
	var alive_ids := {}
	for a in allies:
		if a.get("alive", false) and not a["statuses"].has("unbalanced") and not a["statuses"].has("stun"):
			alive_ids[a["id"]] = true
	var avail: Array[Dictionary] = []
	for u in DataRegistry.unite_attacks:
		var reqs: Array = u.get("required_stars", [])
		if reqs.is_empty():
			continue
		var ok := true
		for r in reqs:
			if not alive_ids.has(str(r)):
				ok = false
				break
		if ok:
			avail.append(u)
	return avail


func get_available_spells(ally: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rid in ally.get("runes", []):
		var r: Dictionary = DataRegistry.runes.get(rid, {})
		for sp in r.get("spells", []):
			var tier: int = clampi(int(sp.get("tier", 1)), 1, 4) - 1
			var charges: int = int(ally["mp"][tier])
			var copy: Dictionary = sp.duplicate(true)
			copy["rune_id"] = rid
			copy["rune_name"] = r.get("name", rid)
			copy["charges_left"] = charges
			copy["can_cast"] = charges > 0 and not ally["statuses"].has("silence")
			out.append(copy)
	return out


func build_auto_commands(mode: String = "smart") -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	var alive_enemies := _get_alive(enemies)
	if alive_enemies.is_empty():
		return cmds
	var low_ally: Dictionary = {}
	for a in allies:
		if a["alive"] and float(a["hp"]) / float(a["max_hp"]) < 0.42:
			low_ally = a
			break
	for a in allies:
		if not a["alive"]:
			continue
		if mode == "smart" and not low_ally.is_empty():
			# Try healing spell first
			var heal_sp := _find_heal_spell(a)
			if not heal_sp.is_empty():
				cmds.append({"actor_uid": a["uid"], "type": "rune", "spell": heal_sp, "target_uid": low_ally["uid"]})
				continue
		# Pick a valid target
		var target := alive_enemies[0]
		for e in alive_enemies:
			if can_target_melee(a, e):
				target = e
				break
		if can_target_melee(a, target):
			cmds.append({"actor_uid": a["uid"], "type": "attack", "target_uid": target["uid"]})
		else:
			# Back row S-range unit defends or casts spell
			var dmg_sp := _find_damage_spell(a)
			if mode == "smart" and not dmg_sp.is_empty():
				cmds.append({"actor_uid": a["uid"], "type": "rune", "spell": dmg_sp, "target_uid": alive_enemies[0]["uid"]})
			else:
				cmds.append({"actor_uid": a["uid"], "type": "defend"})
	return cmds


func _find_heal_spell(ally: Dictionary) -> Dictionary:
	for sp in get_available_spells(ally):
		if sp["can_cast"] and sp.get("effect", "") in ["heal", "heal_all", "revive"]:
			return sp
	return {}


func _find_damage_spell(ally: Dictionary) -> Dictionary:
	for sp in get_available_spells(ally):
		if sp["can_cast"] and sp.get("effect", "damage") in ["damage", "damage_all", "damage_row"]:
			return sp
	return {}


func execute_round(player_commands: Array) -> Array[Dictionary]:
	turn_number += 1
	var events: Array[Dictionary] = []

	for c in allies + enemies:
		c["defending"] = false

	# Generate enemy AI commands
	var all_cmds: Array[Dictionary] = []
	var consumed_actors := {}
	for cmd in player_commands:
		var actor := _find_by_uid(str(cmd.get("actor_uid", "")))
		if actor.is_empty() or not actor["alive"]:
			continue
		if cmd.get("type") == "unite":
			var u: Dictionary = cmd.get("unite", {})
			for req_id in u.get("required_stars", []):
				for a in allies:
					if a["id"] == req_id:
						consumed_actors[a["uid"]] = true
		all_cmds.append(cmd)

	for e in enemies:
		if e["alive"]:
			all_cmds.append(_build_enemy_ai_cmd(e))

	# Sort by speed + small jitter (defend & unite resolve cleanly)
	all_cmds.sort_custom(func(a, b):
		var ca := _find_by_uid(str(a.get("actor_uid", "")))
		var cb := _find_by_uid(str(b.get("actor_uid", "")))
		var sa := int(ca.get("spd", 10)) + (50 if a.get("type") == "defend" else 0)
		var sb := int(cb.get("spd", 10)) + (50 if b.get("type") == "defend" else 0)
		return sa > sb
	)

	var already_acted := {}
	for cmd in all_cmds:
		if get_battle_outcome() != "ongoing":
			break
		var uid := str(cmd.get("actor_uid", ""))
		if already_acted.has(uid):
			continue
		var actor := _find_by_uid(uid)
		if actor.is_empty() or not actor["alive"]:
			continue
		if actor["statuses"].has("stun") or actor["statuses"].has("unbalanced"):
			var st_name := "stunned" if actor["statuses"].has("stun") else "unbalanced"
			events.append({"type": "status_skip", "actor": actor["name"], "text": "%s is %s and recovers!" % [actor["name"], st_name]})
			actor["statuses"].erase("stun")
			actor["statuses"].erase("unbalanced")
			continue

		match str(cmd.get("type", "attack")):
			"defend":
				actor["defending"] = true
				events.append({"type": "defend", "actor": actor["name"], "text": "%s assumes a defensive stance." % actor["name"]})
			"flee":
				if is_boss_battle:
					events.append({"type": "flee_fail", "actor": actor["name"], "text": "Cannot flee from a decisive battle!"})
				elif rng.randf() < 0.78:
					fled = true
					events.append({"type": "flee_ok", "actor": actor["name"], "text": "The party successfully retreats!"})
					break
				else:
					events.append({"type": "flee_fail", "actor": actor["name"], "text": "Escape route blocked!"})
			"attack":
				var tgt := _resolve_target(actor, str(cmd.get("target_uid", "")))
				if not tgt.is_empty():
					events.append_array(_perform_physical_attack(actor, tgt))
			"rune":
				var sp: Dictionary = cmd.get("spell", {})
				events.append_array(_perform_rune_spell(actor, sp, str(cmd.get("target_uid", ""))))
			"unite":
				var u: Dictionary = cmd.get("unite", {})
				for req_id in u.get("required_stars", []):
					for a in allies:
						if a["id"] == req_id:
							already_acted[a["uid"]] = true
				events.append_array(_perform_unite_attack(u, str(cmd.get("target_uid", ""))))
			"item":
				events.append_array(_perform_item(actor, str(cmd.get("item_id", "")), str(cmd.get("target_uid", ""))))
		already_acted[uid] = true

	# End-of-turn status ticks & Boss Phase transitions
	for c in allies + enemies:
		if not c["alive"]:
			continue
		if c["statuses"].has("poison"):
			var dmg: int = max(1, int(float(c["max_hp"]) * 0.08))
			_apply_damage(c, dmg)
			events.append({"type": "dot", "target": c["name"], "amount": dmg, "text": "%s suffers %d poison damage." % [c["name"], dmg]})
		if c["statuses"].has("regen"):
			var heal: int = max(1, int(float(c["max_hp"]) * 0.12))
			c["hp"] = min(c["max_hp"], c["hp"] + heal)
			events.append({"type": "heal", "target": c["name"], "amount": heal, "text": "%s regenerates %d HP." % [c["name"], heal]})
		# Boss phase escalation
		if c["side"] == "enemy" and c.get("is_boss", false) and c.get("phases", []).size() > 0:
			var hp_pct := float(c["hp"]) / float(max(1, c["max_hp"]))
			for pi in range(c["phases"].size()):
				var ph: Dictionary = c["phases"][pi]
				if pi > int(c["current_phase"]) and hp_pct <= float(ph.get("hp_threshold", 0.5)):
					c["current_phase"] = pi
					c["str"] = int(c["str"] * float(ph.get("atk_mult", 1.15)))
					events.append({"type": "boss_phase", "actor": c["name"], "text": ph.get("dialogue", "%s unleashes full power!" % c["name"])})

	# Check 3-Party Raid automatic squad rotation if current squad wiped
	if is_raid_battle and _get_alive(allies).is_empty() and not _get_alive(enemies).is_empty():
		if advance_raid_squad():
			events.append({"type": "raid_rotate", "text": "Squad %d rushes onto the battlefield!" % (current_raid_squad + 1)})

	for ev in events:
		if ev.has("text"):
			battle_log.append(str(ev["text"]))
	return events


func _perform_physical_attack(actor: Dictionary, target: Dictionary) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	var hits := 2 if actor.get("runes", []).has("rune_double_beat") else 1
	var fury_mult := 1.45 if actor.get("runes", []).has("rune_fury") else 1.0
	for _h in range(hits):
		if not target["alive"]:
			break
		var hit_chance := clampf(0.88 + float(actor["skl"] - target["spd"]) * 0.008, 0.55, 0.99)
		if rng.randf() > hit_chance:
			evs.append({"type": "miss", "actor": actor["name"], "target": target["name"], "text": "%s's strike misses %s!" % [actor["name"], target["name"]]})
			continue
		var crit_chance := clampf(0.08 + float(actor["lck"] + actor["skl"]) * 0.004 + (0.20 if actor.get("runes", []).has("rune_killer") else 0.0), 0.05, 0.65)
		var is_crit := rng.randf() < crit_chance
		var raw := (float(actor["str"]) * 1.65 - float(target["def"]) * 0.72) * fury_mult
		raw *= rng.randf_range(0.92, 1.08)
		if is_crit:
			raw *= 1.6
		if target.get("defending", false):
			raw *= 0.45
		var dmg: int = max(1, int(round(raw)))
		_apply_damage(target, dmg)
		evs.append({
			"type": "crit" if is_crit else "attack",
			"actor": actor["name"],
			"target": target["name"],
			"target_uid": target["uid"],
			"amount": dmg,
			"text": "%s %s %s for %d damage!" % [actor["name"], "CRITICALLY strikes" if is_crit else "attacks", target["name"], dmg],
		})
		if actor.get("runes", []).has("rune_drain"):
			var drain: int = max(1, int(dmg * 0.25))
			actor["hp"] = min(actor["max_hp"], actor["hp"] + drain)
	return evs


func _perform_rune_spell(actor: Dictionary, spell: Dictionary, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	var tier_idx := clampi(int(spell.get("tier", 1)), 1, 4) - 1
	if actor["side"] == "ally":
		if int(actor["mp"][tier_idx]) <= 0:
			evs.append({"type": "error", "text": "%s has no Tier %d charges remaining!" % [actor["name"], tier_idx + 1]})
			return evs
		actor["mp"][tier_idx] = int(actor["mp"][tier_idx]) - 1

	var eff := str(spell.get("effect", "damage"))
	var power := float(spell.get("power", 40))
	var elem := str(spell.get("element", "neutral"))
	var targets: Array[Dictionary] = []
	var enemy_group := enemies if actor["side"] == "ally" else allies
	var ally_group := allies if actor["side"] == "ally" else enemies

	if eff in ["heal", "revive"]:
		var t := _find_by_uid(target_uid)
		if t.is_empty():
			t = ally_group[0]
		targets = [t]
	elif eff in ["heal_all", "buff_all"]:
		targets = _get_alive(ally_group)
	elif eff == "damage_all":
		targets = _get_alive(enemy_group)
	elif eff == "damage_row":
		var t := _resolve_target(actor, target_uid)
		var row_name := str(t.get("row", "front"))
		for e in _get_alive(enemy_group):
			if e["row"] == row_name:
				targets.append(e)
	else:
		var t := _resolve_target(actor, target_uid)
		if not t.is_empty():
			targets = [t]

	for t in targets:
		if eff in ["heal", "heal_all"]:
			var heal: int = max(10, int(power + float(actor["mag"]) * 1.4))
			t["hp"] = min(t["max_hp"], t["hp"] + heal)
			evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": heal,
				"text": "%s casts %s — %s recovers %d HP!" % [actor["name"], spell.get("name", "Rune"), t["name"], heal]})
		elif eff == "revive":
			t["alive"] = true
			t["hp"] = max(1, int(t["max_hp"] * 0.6))
			evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": t["hp"],
				"text": "%s invokes %s — %s returns to the fight!" % [actor["name"], spell.get("name", "Resurrection"), t["name"]]})
		elif eff == "buff_all":
			t["statuses"]["regen"] = 3
			t["def"] = int(t["def"] * 1.15)
			evs.append({"type": "buff", "actor": actor["name"], "target": t["name"],
				"text": "%s casts %s — %s is emboldened!" % [actor["name"], spell.get("name", "Aegis"), t["name"]]})
		else:
			var mult := 1.0
			if t.get("weaknesses", []).has(elem):
				mult = 1.5
			elif t.get("resistances", []).has(elem):
				mult = 0.6
			var raw := (power + float(actor["mag"]) * 1.55 - float(t["mdef"]) * 0.55) * mult * rng.randf_range(0.92, 1.08)
			var dmg: int = max(1, int(round(raw)))
			_apply_damage(t, dmg)
			evs.append({"type": "magic", "element": elem, "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": dmg,
				"text": "%s unleashes %s on %s for %d damage!" % [actor["name"], spell.get("name", "Rune"), t["name"], dmg]})
	return evs


func _perform_unite_attack(unite: Dictionary, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	var participants: Array[Dictionary] = []
	var combined_str := 0.0
	for req_id in unite.get("required_stars", []):
		for a in allies:
			if a["id"] == req_id and a["alive"]:
				participants.append(a)
				combined_str += float(a["str"]) + float(a["mag"]) * 0.35
	if participants.size() < unite.get("required_stars", []).size():
		return evs

	var uname := str(unite.get("name", "Unite Attack"))
	var mult := float(unite.get("multiplier", 1.8))
	var tmode := str(unite.get("target_mode", "single"))
	var targets: Array[Dictionary] = []
	if tmode == "all":
		targets = _get_alive(enemies)
	else:
		var t := _resolve_target(participants[0], target_uid)
		if not t.is_empty():
			targets = [t]

	evs.append({"type": "unite_banner", "name": uname, "text": "UNITE ATTACK: %s! \"%s\"" % [uname, unite.get("callout", "Together!")]})
	for t in targets:
		var raw := (combined_str * 0.85 * mult - float(t["def"]) * 0.5) * rng.randf_range(0.95, 1.08)
		var dmg: int = max(5, int(round(raw)))
		_apply_damage(t, dmg)
		evs.append({"type": "unite_hit", "target": t["name"], "target_uid": t["uid"], "amount": dmg,
			"text": "%s hits %s for %d damage!" % [uname, t["name"], dmg]})

	if bool(unite.get("unbalances_caster", false)) and participants.size() > 0:
		participants[0]["statuses"]["unbalanced"] = 1
	if int(unite.get("party_heal", 0)) > 0:
		var h := int(unite["party_heal"])
		for a in _get_alive(allies):
			a["hp"] = min(a["max_hp"], a["hp"] + h)
	return evs


func _perform_item(actor: Dictionary, item_id: String, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	if not GameState.remove_item(item_id, 1):
		evs.append({"type": "error", "text": "Out of %s!" % item_id})
		return evs
	var it: Dictionary = DataRegistry.items.get(item_id, {})
	var tgt := _find_by_uid(target_uid)
	if tgt.is_empty():
		tgt = actor
	var heal := int(it.get("heal_hp", 0))
	if heal > 0:
		if not tgt["alive"] and bool(it.get("revive", false)):
			tgt["alive"] = true
		if tgt["alive"]:
			tgt["hp"] = min(tgt["max_hp"], tgt["hp"] + heal)
			evs.append({"type": "heal", "actor": actor["name"], "target": tgt["name"], "target_uid": tgt["uid"], "amount": heal,
				"text": "%s uses %s — %s recovers %d HP!" % [actor["name"], it.get("name", item_id), tgt["name"], heal]})
	if bool(it.get("cure_status", false)):
		tgt["statuses"].clear()
		evs.append({"type": "buff", "actor": actor["name"], "target": tgt["name"],
			"text": "%s cures %s's ailments!" % [actor["name"], tgt["name"]]})
	return evs


func _build_enemy_ai_cmd(enemy: Dictionary) -> Dictionary:
	var alive_allies := _get_alive(allies)
	if alive_allies.is_empty():
		return {"actor_uid": enemy["uid"], "type": "defend"}
	var skills: Array = enemy.get("skills", [])
	if skills.size() > 0 and rng.randf() < (0.45 if enemy.get("is_boss", false) else 0.25):
		var sk: Dictionary = skills[rng.randi() % skills.size()]
		var tgt := alive_allies[rng.randi() % alive_allies.size()]
		return {"actor_uid": enemy["uid"], "type": "rune", "spell": sk, "target_uid": tgt["uid"]}
	# Prefer front-row ally if melee
	var front := alive_allies.filter(func(a): return a["row"] == "front")
	var pool := front if (front.size() > 0 and enemy.get("range", "S") != "L") else alive_allies
	var chosen: Dictionary = pool[rng.randi() % pool.size()]
	return {"actor_uid": enemy["uid"], "type": "attack", "target_uid": chosen["uid"]}


func _apply_damage(target: Dictionary, amount: int) -> void:
	target["hp"] = max(0, int(target["hp"]) - amount)
	if target["hp"] <= 0:
		target["alive"] = false


func _resolve_target(actor: Dictionary, target_uid: String) -> Dictionary:
	var pool := enemies if actor["side"] == "ally" else allies
	var t := _find_by_uid(target_uid)
	if not t.is_empty() and t["alive"]:
		return t
	var alive := _get_alive(pool)
	return alive[0] if alive.size() > 0 else {}


func _find_by_uid(uid: String) -> Dictionary:
	for c in allies + enemies:
		if c["uid"] == uid:
			return c
	return {}


func _get_alive(group: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in group:
		if c.get("alive", false):
			out.append(c)
	return out


func get_battle_outcome() -> String:
	if fled:
		return "fled"
	if _get_alive(enemies).is_empty():
		return "victory"
	if _get_alive(allies).is_empty():
		if is_raid_battle and current_raid_squad + 1 < raid_squads.size():
			return "ongoing"
		return "defeat"
	return "ongoing"


func apply_rewards_and_sync_state() -> Dictionary:
	# Sync HP/MP back to GameState
	for a in allies:
		var sid := str(a["id"])
		if GameState.roster_state.has(sid):
			GameState.roster_state[sid]["hp"] = max(1, int(a["hp"])) if a["alive"] else 1
			GameState.roster_state[sid]["mp"] = a["mp"].duplicate()

	if get_battle_outcome() != "victory":
		return {"outcome": get_battle_outcome(), "xp": 0, "potch": 0, "drops": [], "level_ups": []}

	var total_potch := 0
	var avg_enemy_lv := 1
	var base_xp := 0
	var drops: Array[String] = []
	for e in enemies:
		total_potch += int(e.get("potch", 50))
		base_xp += int(e.get("xp", 100))
		avg_enemy_lv = max(avg_enemy_lv, int(e.get("level", 1)))
		if e.get("is_boss", false):
			GameState.defeated_bosses[e["id"]] = true
		for dr in e.get("drops", []):
			if rng.randf() < float(dr.get("chance", 0.2)):
				var iid := str(dr.get("item_id", ""))
				if iid != "":
					GameState.add_item(iid, 1)
					drops.append(iid)

	GameState.add_potch(total_potch)
	var level_ups: Array[Dictionary] = []
	for a in allies:
		if not a["alive"]:
			continue
		var sid := str(a["id"])
		var hero_lv := int(GameState.roster_state[sid]["level"])
		# Suikoden rubber-band XP formula: low-level recruits catch up rapidly!
		var lv_diff := avg_enemy_lv - hero_lv
		var mult := clampf(pow(1.22, float(lv_diff)), 0.15, 4.5)
		var gained_xp: int = max(15, int(round(float(base_xp) * mult)))
		var lv_gain := GameState.award_xp(sid, gained_xp)
		if lv_gain > 0:
			level_ups.append({"id": sid, "name": a["name"], "new_level": GameState.roster_state[sid]["level"]})

	return {
		"outcome": "victory",
		"xp": base_xp,
		"potch": total_potch,
		"drops": drops,
		"level_ups": level_ups,
	}
