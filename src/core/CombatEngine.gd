class_name CombatEngine
extends RefCounted
## Full-featured 6-member Suikoden II-style turn-based combat & 3-party (18-hero) raid engine.
## Supports S/M/L range, Front/Back rows, 45 Runes (all 47 spell effects & 54 passives), 30+ Unite Attacks, Boss Phases, Telegraphed Ultimates, and Rubber-Band XP.

signal boss_phase_changed(boss_name: String, phase: int, bark: String)
signal boss_telegraph_started(boss_name: String, skill_name: String, warning_text: String)

const AUTO_TACTIC_NAMES: Array[String] = ["Balanced", "All-Out", "Conserve MP", "Heal First"]
const AUTO_TACTIC_BALANCED: int = 0
const AUTO_TACTIC_ALL_OUT: int = 1
const AUTO_TACTIC_CONSERVE_MP: int = 2
const AUTO_TACTIC_HEAL_FIRST: int = 3
const AUTO_TACTIC_FLAG: String = "auto_tactic_mode"
const SCOUT_STARS: Array[String] = ["nyx_shadow", "celeste_astro", "seraphina_lore", "clara_chart"]

var allies: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var turn_number: int = 0
var battle_log: Array[String] = []
var is_boss_battle: bool = false
var is_raid_battle: bool = false
var raid_squads: Array = []
var current_raid_squad: int = 0
var fled: bool = false
var active_formation_auras: Array = []
var _formation_unite_bonus_pct: float = 0.0
var discovered_affinities: Dictionary = {} # enemy_id -> {elem_lower: true}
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
	discovered_affinities.clear()
	active_formation_auras = []
	_formation_unite_bonus_pct = 0.0
	turn_number = 0
	is_boss_battle = boss
	is_raid_battle = false
	fled = false
	for idx in range(min(6, party_ids.size())):
		var sid: String = str(party_ids[idx])
		if sid != "":
			allies.append(_build_ally_combatant(sid, idx))
	_apply_formation_auras(party_ids)
	for idx in range(min(6, enemy_ids.size())):
		enemies.append(_build_enemy_combatant(str(enemy_ids[idx]), idx))


func start_raid_battle(squads: Array, boss_enemy_ids: Array) -> void:
	raid_squads = squads.duplicate(true)
	current_raid_squad = 0
	is_raid_battle = true
	is_boss_battle = true
	fled = false
	battle_log.clear()
	discovered_affinities.clear()
	turn_number = 0
	enemies.clear()
	for idx in range(min(6, boss_enemy_ids.size())):
		enemies.append(_build_enemy_combatant(str(boss_enemy_ids[idx]), idx))
	_load_raid_squad(0)
	battle_log.append("THE IRON VANGUARD NIGHT RAID BEGINS! Squad 1 of %d takes the field!" % raid_squads.size())


func _load_raid_squad(squad_idx: int) -> void:
	allies.clear()
	active_formation_auras = []
	_formation_unite_bonus_pct = 0.0
	if squad_idx < 0 or squad_idx >= raid_squads.size():
		return
	var sq_v: Variant = raid_squads[squad_idx]
	if typeof(sq_v) != TYPE_ARRAY:
		return
	var sq: Array = sq_v as Array
	for idx in range(min(6, sq.size())):
		var sid: String = str(sq[idx])
		if sid != "":
			allies.append(_build_ally_combatant(sid, idx))
	_apply_formation_auras(sq)


func _apply_formation_auras(formation: Array) -> void:
	active_formation_auras = GameState.compute_formation_auras(formation)
	_formation_unite_bonus_pct = 0.0
	if active_formation_auras.is_empty():
		return

	var front_def_pct: float = 0.0
	var back_mag_pct: float = 0.0
	var back_acc_bonus: float = 0.0
	var unite_pct: float = 0.0
	var crit_bonus: float = 0.0
	var all_spd_pct: float = 0.0
	var regen_pct: float = 0.0
	var aura_labels: Array[String] = []

	for aura_v in active_formation_auras:
		if typeof(aura_v) != TYPE_DICTIONARY:
			continue
		var aura: Dictionary = aura_v as Dictionary
		aura_labels.append("%s %s" % [str(aura.get("icon", "✦")), str(aura.get("name", ""))])
		var b_v: Variant = aura.get("bonuses", {})
		if typeof(b_v) != TYPE_DICTIONARY:
			continue
		var b: Dictionary = b_v as Dictionary
		front_def_pct += float(b.get("front_def_pct", 0.0))
		back_mag_pct += float(b.get("back_mag_pct", 0.0))
		back_acc_bonus += float(b.get("back_acc_bonus", 0.0))
		unite_pct += float(b.get("unite_pct", 0.0))
		crit_bonus += float(b.get("crit_bonus", 0.0))
		all_spd_pct += float(b.get("all_spd_pct", 0.0))
		regen_pct += float(b.get("regen_pct", 0.0))

	_formation_unite_bonus_pct = unite_pct

	for a in allies:
		var row_name: String = str(a.get("row", "front"))
		var p_v: Variant = a.get("passives", {})
		var p: Dictionary = p_v as Dictionary if typeof(p_v) == TYPE_DICTIONARY else {}
		if row_name == "front" and front_def_pct > 0.0:
			var cur_def: int = int(a.get("def", 1))
			a["def"] = maxi(cur_def + 1, int(round(float(cur_def) * (1.0 + front_def_pct))))
		if row_name == "back":
			if back_mag_pct > 0.0:
				var cur_mag: int = int(a.get("mag", 1))
				a["mag"] = maxi(cur_mag + 1, int(round(float(cur_mag) * (1.0 + back_mag_pct))))
			if back_acc_bonus > 0.0:
				p["accuracy_bonus"] = float(p.get("accuracy_bonus", 0.0)) + back_acc_bonus
		if all_spd_pct > 0.0:
			var cur_spd: int = int(a.get("spd", 1))
			a["spd"] = maxi(cur_spd + 1, int(round(float(cur_spd) * (1.0 + all_spd_pct))))
		if crit_bonus > 0.0:
			p["crit_rate_bonus"] = float(p.get("crit_rate_bonus", 0.0)) + crit_bonus
		if regen_pct > 0.0:
			p["hp_regen_pct"] = float(p.get("hp_regen_pct", 0.0)) + regen_pct
		if unite_pct > 0.0:
			p["unite_power_pct"] = float(p.get("unite_power_pct", 0.0)) + unite_pct
		a["passives"] = p

	if not aura_labels.is_empty():
		battle_log.append("Formation Synergy Active: %s" % ", ".join(aura_labels))


func _raid_squad_has_members(squad_idx: int) -> bool:
	if squad_idx < 0 or squad_idx >= raid_squads.size():
		return false
	var sq_v: Variant = raid_squads[squad_idx]
	if typeof(sq_v) != TYPE_ARRAY:
		return false
	for sid_v in (sq_v as Array):
		if str(sid_v) != "":
			return true
	return false


func _has_remaining_raid_squad() -> bool:
	if not is_raid_battle:
		return false
	for idx in range(current_raid_squad + 1, raid_squads.size()):
		if _raid_squad_has_members(idx):
			return true
	return false


func advance_raid_squad() -> bool:
	if not is_raid_battle:
		return false
	while current_raid_squad + 1 < raid_squads.size():
		current_raid_squad += 1
		_load_raid_squad(current_raid_squad)
		if not _get_alive(allies).is_empty():
			battle_log.append("Squad %d charges in to relieve the vanguard!" % (current_raid_squad + 1))
			return true
	return false


func _aggregate_rune_passives(runes_list: Array[String]) -> Dictionary:
	var p: Dictionary = {
		"atk_pct": 0.0, "def_pct": 0.0, "mag_pct": 0.0, "spd_pct": 0.0,
		"atk_flat": 0, "def_flat": 0, "hp_flat": 0, "spd_flat": 0, "mdef_flat": 0, "luck_flat": 0,
		"extra_attacks": 0, "crit_rate_bonus": 0.0, "crit_rate_mult": 1.0, "crit_damage_bonus": 0.0,
		"damage_taken_mult": 1.0, "lifesteal_pct": 0.0, "hp_regen_pct": 0.0,
		"evasion_pct": 0.0, "accuracy_bonus": 0.0, "counter_rate_mult": 1.0, "counter_damage_mult": 1.0,
		"heal_power_pct": 0.0, "potch_mult": 1.0, "xp_mult": 1.0,
		"atk_ramp_per_turn": 0.0, "atk_ramp_cap": 0.0, "permanent_berserk": false,
		"auto_heal_threshold": 0.0, "auto_heal_amount": 0, "unbreakable_will": false,
		"elem_resist": {}, "elem_power": {}, "on_hit_status": "", "on_hit_chance": 0.0,
	}
	for rid in runes_list:
		var r: Dictionary = DataRegistry.runes.get(rid, {})
		var pe: Dictionary = r.get("passive_effects", {})
		for k in pe.keys():
			var v = pe[k]
			if k in ["atk_pct", "def_pct", "mag_pct", "spd_pct", "crit_rate_bonus", "crit_damage_bonus",
					"lifesteal_pct", "hp_regen_pct", "evasion_pct", "accuracy_bonus", "heal_power_pct",
					"atk_ramp_per_turn", "atk_ramp_cap", "auto_heal_threshold", "on_hit_chance"]:
				p[k] = float(p[k]) + float(v)
			elif k in ["atk_flat", "def_flat", "hp_flat", "spd_flat", "mdef_flat", "luck_flat", "extra_attacks", "auto_heal_amount"]:
				p[k] = int(p[k]) + int(v)
			elif k in ["crit_rate_mult", "damage_taken_mult", "counter_rate_mult", "counter_damage_mult", "potch_mult", "xp_mult"]:
				p[k] = float(p[k]) * float(v)
			elif k in ["permanent_berserk", "unbreakable_will"]:
				p[k] = bool(p[k]) or bool(v)
			elif k == "on_hit_status":
				p[k] = str(v)
			elif str(k).ends_with("_resist"):
				var el: String = str(k).replace("_resist", "")
				p["elem_resist"][el] = float(p["elem_resist"].get(el, 0.0)) + float(v)
			elif str(k).ends_with("_power_pct"):
				var el: String = str(k).replace("_power_pct", "")
				p["elem_power"][el] = float(p["elem_power"].get(el, 0.0)) + float(v)
	return p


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
	var passives := _aggregate_rune_passives(runes_list)
	var max_hp: int = maxi(1, int(calc["max_hp"]) + int(passives["hp_flat"]))
	var str_v: int = int(round((float(calc["str"]) + float(passives["atk_flat"])) * (1.0 + float(passives["atk_pct"]))))
	var def_v: int = int(round((float(calc["def"]) + float(passives["def_flat"])) * (1.0 + float(passives["def_pct"]))))
	var mag_v: int = int(round(float(calc["mag"]) * (1.0 + float(passives["mag_pct"]))))
	var spd_v: int = int(round((float(calc["spd"]) + float(passives["spd_flat"])) * (1.0 + float(passives["spd_pct"]))))
	return {
		"uid": "ally_%d_%s" % [slot, star_id],
		"id": star_id,
		"name": def_data.get("name", star_id),
		"side": "ally",
		"slot": slot,
		"row": "front" if slot < 3 else "back",
		"range": def_data.get("weapon_range", "S"),
		"level": int(st.get("level", 1)),
		"hp": clampi(int(st.get("hp", max_hp)), 1, max_hp),
		"max_hp": max_hp,
		"mp": st.get("mp", calc["max_mp"]).duplicate(),
		"max_mp": calc["max_mp"].duplicate(),
		"str": max(1, str_v),
		"def": max(1, def_v),
		"mag": max(1, mag_v),
		"mdef": max(1, int(calc["mdef"]) + int(passives["mdef_flat"])),
		"spd": max(1, spd_v),
		"skl": int(calc["skl"]),
		"lck": int(calc["lck"]) + int(passives["luck_flat"]),
		"runes": runes_list,
		"passives": passives,
		"shield_hp": 0,
		"invuln_hits": 0,
		"ramp_bonus": 0.0,
		"statuses": {},
		"defending": false,
		"alive": true,
	}


func _build_enemy_combatant(enemy_id: String, slot: int) -> Dictionary:
	var ed: Dictionary = DataRegistry.enemies.get(enemy_id, {})
	var st: Dictionary = ed.get("stats", ed)
	var diff_mult: float = GameState.get_difficulty_enemy_mult()
	var base_hp: int = int(st.get("hp", ed.get("hp", 60)))
	var max_hp: int = maxi(10, int(round(float(base_hp) * diff_mult)))
	var scaled_str: int = maxi(1, int(round(float(int(st.get("atk", st.get("str", 12)))) * diff_mult)))
	var scaled_mag: int = maxi(1, int(round(float(int(st.get("mag", 10))) * diff_mult)))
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
		"str": scaled_str,
		"def": int(st.get("def", 8)),
		"mag": scaled_mag,
		"mdef": int(st.get("mdef", 8)),
		"spd": int(st.get("spd", 10)),
		"skl": int(st.get("skl", st.get("spd", 10))),
		"lck": int(st.get("luck", st.get("lck", 5))),
		"xp": maxi(0, int(ed.get("xp", 120))),
		"potch": maxi(0, int(ed.get("potch", 80))),
		"weaknesses": ed.get("weaknesses", []),
		"resistances": ed.get("resistances", []),
		"immunities": ed.get("immunities", []),
		"skills": ed.get("skills", []),
		"drops": ed.get("drops", []),
		"is_boss": bool(ed.get("is_boss", false)),
		"phases": ed.get("phases", []),
		"current_phase": 0,
		"phase": 1,
		"phase_2_triggered": false,
		"boss_turn_count": 0,
		"charging_ultimate": false,
		"charged_skill_name": "",
		"charged_warning": "",
		"passives": {},
		"shield_hp": 0,
		"invuln_hits": 0,
		"ramp_bonus": 0.0,
		"statuses": {},
		"defending": false,
		"alive": true,
	}


func get_unit_status_badges(unit: Dictionary) -> Array:
	var badges: Array = []
	var seen: Dictionary = {}
	var statuses: Dictionary = unit.get("statuses", {})

	if bool(unit.get("charging_ultimate", false)):
		badges.append({"label": "CHARGE!", "color": Color(1.0, 0.36, 0.18, 1.0), "turns": 1})
		seen["CHARGE!"] = true

	var has_atk_up: bool = (
		statuses.has("atk_up")
		or statuses.has("enrage")
		or float(unit.get("ramp_bonus", 0.0)) > 0.0
		or (bool(unit.get("is_boss", false)) and int(unit.get("phase", 1)) >= 2)
	)
	if has_atk_up:
		var atk_turns: int = maxi(0, int(statuses.get("atk_up", statuses.get("enrage", 0))))
		badges.append({"label": "ATK+", "color": Color(1.0, 0.62, 0.24, 1.0), "turns": atk_turns})
		seen["ATK+"] = true

	if bool(unit.get("defending", false)) or statuses.has("def_up"):
		var def_turns: int = int(statuses.get("def_up", 1))
		badges.append({"label": "DEF+", "color": Color(0.36, 0.74, 1.0, 1.0), "turns": maxi(1, def_turns)})
		seen["DEF+"] = true

	var has_shield: bool = (
		int(unit.get("shield_hp", 0)) > 0
		or int(unit.get("invuln_hits", 0)) > 0
		or statuses.has("shield")
		or statuses.has("aegis")
	)
	if has_shield:
		var sh_turns: int = int(statuses.get("shield", statuses.get("aegis", 1)))
		badges.append({"label": "SHLD", "color": Color(0.42, 0.94, 0.96, 1.0), "turns": maxi(1, sh_turns)})
		seen["SHLD"] = true

	if statuses.has("regen"):
		badges.append({"label": "REGEN", "color": Color(0.32, 0.92, 0.50, 1.0), "turns": maxi(1, int(statuses.get("regen", 1)))})
		seen["REGEN"] = true

	if statuses.has("poison"):
		badges.append({"label": "PSN", "color": Color(0.76, 0.36, 0.94, 1.0), "turns": maxi(1, int(statuses.get("poison", 1)))})
		seen["PSN"] = true

	if statuses.has("burn"):
		badges.append({"label": "BRN", "color": Color(1.0, 0.42, 0.22, 1.0), "turns": maxi(1, int(statuses.get("burn", 1)))})
		seen["BRN"] = true

	if statuses.has("stun"):
		badges.append({"label": "STUN", "color": Color(1.0, 0.86, 0.24, 1.0), "turns": maxi(1, int(statuses.get("stun", 1)))})
		seen["STUN"] = true

	if statuses.has("unbalanced"):
		badges.append({"label": "UNBAL", "color": Color(0.96, 0.58, 0.34, 1.0), "turns": maxi(1, int(statuses.get("unbalanced", 1)))})
		seen["UNBAL"] = true

	if statuses.has("silence") and not seen.has("SIL"):
		badges.append({"label": "SIL", "color": Color(0.66, 0.62, 0.86, 1.0), "turns": maxi(1, int(statuses.get("silence", 1)))})
	if statuses.has("sleep") and not seen.has("SLP"):
		badges.append({"label": "SLP", "color": Color(0.56, 0.72, 0.96, 1.0), "turns": maxi(1, int(statuses.get("sleep", 1)))})
	if statuses.has("atk_down") and not seen.has("ATK-"):
		badges.append({"label": "ATK-", "color": Color(0.92, 0.40, 0.46, 1.0), "turns": maxi(1, int(statuses.get("atk_down", 1)))})
	if statuses.has("def_down") and not seen.has("DEF-"):
		badges.append({"label": "DEF-", "color": Color(0.92, 0.40, 0.46, 1.0), "turns": maxi(1, int(statuses.get("def_down", 1)))})

	return badges


static func is_enemy_defeated_in_state(enemy_id: String) -> bool:
	var eid: String = enemy_id.strip_edges()
	if eid == "":
		return false
	return (
		GameState.defeated_bosses.has(eid)
		or GameState.has_flag("defeated_enemy_" + eid)
		or GameState.has_flag("bestiary_" + eid)
	)


static func is_enemy_intel_known(enemy_id: String, party_ids: Array) -> bool:
	if is_enemy_defeated_in_state(enemy_id):
		return true
	for sid_v in party_ids:
		var sid: String = ""
		if typeof(sid_v) == TYPE_DICTIONARY:
			sid = str((sid_v as Dictionary).get("id", "")).strip_edges()
		else:
			sid = str(sid_v).strip_edges()
		if sid != "" and SCOUT_STARS.has(sid):
			return true
	return false


static func _get_weapon_temper_element(star_id: String) -> String:
	var sid: String = star_id.strip_edges()
	if sid == "":
		return ""
	var temper_id: String = ""
	if GameState.roster_state.has(sid):
		var st_v: Variant = GameState.roster_state[sid]
		if typeof(st_v) == TYPE_DICTIONARY:
			temper_id = str((st_v as Dictionary).get("temper", "")).strip_edges().to_lower()
	if temper_id == "":
		var flag_v: Variant = GameState.flags.get("temper_" + sid, "")
		if typeof(flag_v) == TYPE_STRING:
			temper_id = str(flag_v).strip_edges().to_lower()
	match temper_id:
		"ember":
			return "fire"
		"frost":
			return "water"
		"gale":
			return "wind"
		"ironclad":
			return "earth"
		"starlight":
			return "light"
		_:
			return ""


func record_discovered_affinity(enemy_id: String, raw_element: String) -> void:
	var eid: String = enemy_id.strip_edges()
	var elem: String = raw_element.strip_edges().to_lower()
	if eid == "" or elem == "" or elem == "neutral":
		return
	var entry: Dictionary = {}
	if discovered_affinities.has(eid) and typeof(discovered_affinities[eid]) == TYPE_DICTIONARY:
		entry = discovered_affinities[eid] as Dictionary
	entry[elem] = true
	discovered_affinities[eid] = entry


func get_enemy_scout_summary(enemy: Dictionary) -> Dictionary:
	if enemy.is_empty():
		return {
			"known_all": false,
			"weaknesses": [],
			"resistances": [],
			"has_hidden": false,
		}
	var eid: String = str(enemy.get("id", "")).strip_edges()
	var party_ids: Array[String] = []
	for a in allies:
		var sid: String = str(a.get("id", "")).strip_edges()
		if sid != "" and not party_ids.has(sid):
			party_ids.append(sid)
	if party_ids.is_empty():
		party_ids = GameState.get_active_party_ids()

	var known_all: bool = is_enemy_intel_known(eid, party_ids)
	var raw_weak: Array[String] = []
	var raw_weak_v: Variant = enemy.get("weaknesses", [])
	if typeof(raw_weak_v) == TYPE_ARRAY:
		for w_v in (raw_weak_v as Array):
			var w_str: String = str(w_v).strip_edges().to_lower()
			if w_str != "" and not raw_weak.has(w_str):
				raw_weak.append(w_str)

	var raw_res: Array[String] = []
	var raw_res_v: Variant = enemy.get("resistances", [])
	if typeof(raw_res_v) == TYPE_ARRAY:
		for r_v in (raw_res_v as Array):
			var r_str: String = str(r_v).strip_edges().to_lower()
			if r_str != "" and not raw_res.has(r_str):
				raw_res.append(r_str)

	var known_weak: Array[String] = []
	var known_res: Array[String] = []
	var has_hidden: bool = false
	if known_all:
		known_weak = raw_weak.duplicate()
		known_res = raw_res.duplicate()
		has_hidden = false
	else:
		var disc_v: Variant = discovered_affinities.get(eid, {})
		var disc: Dictionary = disc_v as Dictionary if typeof(disc_v) == TYPE_DICTIONARY else {}
		for w_el in raw_weak:
			if disc.has(w_el):
				known_weak.append(w_el)
			else:
				has_hidden = true
		for r_el in raw_res:
			if disc.has(r_el):
				known_res.append(r_el)
			else:
				has_hidden = true

	return {
		"known_all": known_all,
		"weaknesses": known_weak,
		"resistances": known_res,
		"has_hidden": has_hidden,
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
	var mp_arr: Array = ally.get("mp", [0, 0, 0, 0])
	var statuses: Dictionary = ally.get("statuses", {})
	for rid in ally.get("runes", []):
		var r: Dictionary = DataRegistry.runes.get(rid, {})
		if r.is_empty():
			continue
		for sp in r.get("spells", []):
			var tier: int = clampi(int(sp.get("tier", 1)), 1, 4) - 1
			var charges: int = int(mp_arr[tier]) if tier < mp_arr.size() else 0
			var copy: Dictionary = sp.duplicate(true)
			copy["rune_id"] = rid
			copy["rune_name"] = r.get("name", rid)
			copy["charges_left"] = charges
			copy["can_cast"] = charges > 0 and not statuses.has("silence")
			out.append(copy)
	return out


static func get_auto_tactic_mode() -> int:
	var raw_v: Variant = GameState.flags.get(AUTO_TACTIC_FLAG, AUTO_TACTIC_BALANCED)
	if typeof(raw_v) == TYPE_INT or typeof(raw_v) == TYPE_FLOAT:
		return clampi(int(raw_v), 0, AUTO_TACTIC_NAMES.size() - 1)
	return AUTO_TACTIC_BALANCED


static func set_auto_tactic_mode(mode: int) -> int:
	var clamped: int = clampi(mode, 0, AUTO_TACTIC_NAMES.size() - 1)
	GameState.flags[AUTO_TACTIC_FLAG] = clamped
	return clamped


static func cycle_auto_tactic_mode() -> int:
	var next_mode: int = (get_auto_tactic_mode() + 1) % AUTO_TACTIC_NAMES.size()
	return set_auto_tactic_mode(next_mode)


static func get_auto_tactic_label(mode: int = -1) -> String:
	var resolved: int = get_auto_tactic_mode() if mode < 0 else clampi(mode, 0, AUTO_TACTIC_NAMES.size() - 1)
	return AUTO_TACTIC_NAMES[resolved]


func _resolve_auto_tactic(mode: String, tactic_override: int) -> int:
	if tactic_override >= 0:
		return clampi(tactic_override, 0, AUTO_TACTIC_NAMES.size() - 1)
	match mode:
		"balanced":
			return AUTO_TACTIC_BALANCED
		"all_out":
			return AUTO_TACTIC_ALL_OUT
		"conserve_mp":
			return AUTO_TACTIC_CONSERVE_MP
		"heal_first":
			return AUTO_TACTIC_HEAL_FIRST
		_:
			return get_auto_tactic_mode()


func build_auto_commands(mode: String = "smart", tactic_override: int = -1) -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	var alive_enemies: Array[Dictionary] = _get_alive(enemies)
	if alive_enemies.is_empty():
		return cmds

	# Pure physical rush fallback when caller explicitly requests legacy "attack" mode
	if mode == "attack" and tactic_override < 0:
		for a in allies:
			if not bool(a.get("alive", false)):
				continue
			var melee_target: Dictionary = _pick_first_melee_target(a, alive_enemies)
			if not melee_target.is_empty():
				cmds.append({"actor_uid": str(a["uid"]), "type": "attack", "target_uid": str(melee_target["uid"])})
			else:
				cmds.append({"actor_uid": str(a["uid"]), "type": "defend"})
		return cmds

	var tactic: int = _resolve_auto_tactic(mode, tactic_override)
	match tactic:
		AUTO_TACTIC_ALL_OUT:
			return _build_all_out_commands(alive_enemies)
		AUTO_TACTIC_CONSERVE_MP:
			return _build_conserve_mp_commands(alive_enemies)
		AUTO_TACTIC_HEAL_FIRST:
			return _build_heal_first_commands(alive_enemies)
		_:
			return _build_balanced_commands(alive_enemies)


func _is_any_boss_charging(alive_enemies: Array[Dictionary]) -> bool:
	for e_chk in alive_enemies:
		if bool(e_chk.get("charging_ultimate", false)):
			return true
	return false


func _pick_first_melee_target(ally: Dictionary, alive_enemies: Array[Dictionary]) -> Dictionary:
	for e in alive_enemies:
		if can_target_melee(ally, e):
			return e
	return {}


func _pick_best_melee_target(ally: Dictionary, alive_enemies: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = -1.0
	for e in alive_enemies:
		if not can_target_melee(ally, e):
			continue
		var is_boss_e: float = 250.0 if bool(e.get("is_boss", false)) else 0.0
		var def_pen: float = float(int(e.get("def", 8)))
		var score: float = 1000.0 + is_boss_e - def_pen
		if score > best_score:
			best_score = score
			best = e
	return best


func _build_balanced_commands(alive_enemies: Array[Dictionary]) -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	var low_ally: Dictionary = {}
	for a in allies:
		if bool(a.get("alive", false)) and float(int(a.get("hp", 0))) / maxf(1.0, float(int(a.get("max_hp", 1)))) < 0.45:
			low_ally = a
			break
	var boss_charging: bool = _is_any_boss_charging(alive_enemies)
	for a in allies:
		if not bool(a.get("alive", false)):
			continue
		if not low_ally.is_empty():
			var heal_sp: Dictionary = _find_heal_spell(a)
			if not heal_sp.is_empty():
				cmds.append({"actor_uid": str(a["uid"]), "type": "rune", "spell": heal_sp, "target_uid": str(low_ally["uid"])})
				continue
		if boss_charging:
			cmds.append({"actor_uid": str(a["uid"]), "type": "defend"})
			continue
		var target: Dictionary = _pick_first_melee_target(a, alive_enemies)
		if not target.is_empty():
			cmds.append({"actor_uid": str(a["uid"]), "type": "attack", "target_uid": str(target["uid"])})
		else:
			var dmg_sp: Dictionary = _find_damage_spell(a)
			if not dmg_sp.is_empty():
				cmds.append({"actor_uid": str(a["uid"]), "type": "rune", "spell": dmg_sp, "target_uid": str(alive_enemies[0]["uid"])})
			else:
				cmds.append({"actor_uid": str(a["uid"]), "type": "defend"})
	return cmds


func _build_all_out_commands(alive_enemies: Array[Dictionary]) -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	var booked_star_ids: Dictionary = {}
	var booked_uids: Dictionary = {}

	# 1. Prioritize available Unite Attacks first (marking participants cleanly so no double-booking)
	var avail_unites: Array[Dictionary] = get_available_unites()
	var multi_enemy: bool = alive_enemies.size() >= 2
	avail_unites.sort_custom(func(u_a: Dictionary, u_b: Dictionary) -> bool:
		var mult_a: float = float(u_a.get("damage_multiplier", u_a.get("multiplier", 1.8)))
		var mult_b: float = float(u_b.get("damage_multiplier", u_b.get("multiplier", 1.8)))
		var tmode_a: String = str(u_a.get("target_mode", u_a.get("target", "single")))
		var tmode_b: String = str(u_b.get("target_mode", u_b.get("target", "single")))
		var score_a: float = mult_a * (1.35 if multi_enemy and tmode_a in ["all", "all_enemies"] else 1.0)
		var score_b: float = mult_b * (1.35 if multi_enemy and tmode_b in ["all", "all_enemies"] else 1.0)
		return score_a > score_b
	)

	var primary_enemy: Dictionary = alive_enemies[0]
	for e in alive_enemies:
		if bool(e.get("is_boss", false)) or int(e.get("hp", 0)) > int(primary_enemy.get("hp", 0)):
			primary_enemy = e

	for u in avail_unites:
		var reqs_v: Variant = u.get("required_stars", [])
		if typeof(reqs_v) != TYPE_ARRAY:
			continue
		var reqs: Array = reqs_v as Array
		if reqs.is_empty():
			continue
		var participants: Array[Dictionary] = []
		var can_book: bool = true
		for req_v in reqs:
			var req_id: String = str(req_v)
			if booked_star_ids.has(req_id):
				can_book = false
				break
			var found_ally: Dictionary = {}
			for a in allies:
				if str(a.get("id", "")) == req_id and bool(a.get("alive", false)):
					var st_v: Variant = a.get("statuses", {})
					var st: Dictionary = st_v as Dictionary if typeof(st_v) == TYPE_DICTIONARY else {}
					if not st.has("stun") and not st.has("unbalanced") and not st.has("sleep"):
						found_ally = a
						break
			if found_ally.is_empty():
				can_book = false
				break
			participants.append(found_ally)
		if can_book and participants.size() == reqs.size():
			for p_ally in participants:
				booked_star_ids[str(p_ally["id"])] = true
				booked_uids[str(p_ally["uid"])] = true
			var u_mode: String = str(u.get("target_mode", u.get("target", "single")))
			var u_target_uid: String = "" if u_mode in ["all", "all_enemies"] else str(primary_enemy["uid"])
			cmds.append({
				"actor_uid": str(participants[0]["uid"]),
				"type": "unite",
				"unite": u,
				"target_uid": u_target_uid,
			})

	# 2. Remaining allies: strongest offensive Rune spells targeting weaknesses, then high-STR physical attacks
	for a in allies:
		if not bool(a.get("alive", false)):
			continue
		var uid: String = str(a["uid"])
		if booked_uids.has(uid):
			continue
		var best_sp: Dictionary = _find_best_offensive_spell(a, alive_enemies)
		var melee_target: Dictionary = _pick_best_melee_target(a, alive_enemies)
		var can_melee: bool = not melee_target.is_empty()

		if not best_sp.is_empty() and bool(best_sp.get("hits_weakness", false)):
			cmds.append({
				"actor_uid": uid,
				"type": "rune",
				"spell": best_sp["spell"] as Dictionary,
				"target_uid": str(best_sp["target_uid"]),
			})
			continue

		var phys_est: float = 0.0
		if can_melee:
			phys_est = _estimate_physical_attack_damage(a, melee_target)

		if not best_sp.is_empty() and (not can_melee or float(best_sp.get("est_damage", 0.0)) > phys_est * 1.15):
			cmds.append({
				"actor_uid": uid,
				"type": "rune",
				"spell": best_sp["spell"] as Dictionary,
				"target_uid": str(best_sp["target_uid"]),
			})
		elif can_melee:
			cmds.append({"actor_uid": uid, "type": "attack", "target_uid": str(melee_target["uid"])})
		else:
			cmds.append({"actor_uid": uid, "type": "defend"})

	return cmds


func _build_conserve_mp_commands(alive_enemies: Array[Dictionary]) -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	var boss_charging: bool = _is_any_boss_charging(alive_enemies)
	for a in allies:
		if not bool(a.get("alive", false)):
			continue
		var uid: String = str(a["uid"])
		if boss_charging:
			cmds.append({"actor_uid": uid, "type": "defend"})
			continue
		var target: Dictionary = _pick_first_melee_target(a, alive_enemies)
		if not target.is_empty():
			cmds.append({"actor_uid": uid, "type": "attack", "target_uid": str(target["uid"])})
		else:
			cmds.append({"actor_uid": uid, "type": "defend"})
	return cmds


func _build_heal_first_commands(alive_enemies: Array[Dictionary]) -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	var boss_charging: bool = _is_any_boss_charging(alive_enemies)

	var downed_allies: Array[Dictionary] = []
	var most_wounded: Dictionary = {}
	var lowest_ratio: float = 0.75
	var wounded_count: int = 0
	var ailment_ally: Dictionary = {}

	for a in allies:
		if not bool(a.get("alive", false)):
			downed_allies.append(a)
			continue
		var ratio: float = float(int(a.get("hp", 0))) / maxf(1.0, float(int(a.get("max_hp", 1))))
		if ratio < 0.75:
			wounded_count += 1
			if ratio < lowest_ratio:
				lowest_ratio = ratio
				most_wounded = a
		if ailment_ally.is_empty() and _has_negative_ailment(a):
			ailment_ally = a

	var revive_idx: int = 0
	for a in allies:
		if not bool(a.get("alive", false)):
			continue
		var uid: String = str(a["uid"])

		# 1. Revive downed allies first
		if revive_idx < downed_allies.size():
			var rev_sp: Dictionary = _find_revive_spell(a)
			if not rev_sp.is_empty():
				var downed_tgt: Dictionary = downed_allies[revive_idx]
				var rev_tmode: String = str(rev_sp.get("target", ""))
				var rev_uid: String = "" if rev_tmode == "all_allies" else str(downed_tgt["uid"])
				cmds.append({"actor_uid": uid, "type": "rune", "spell": rev_sp, "target_uid": rev_uid})
				revive_idx += 1
				continue

		# 2. Aggressively heal / cleanse / shield / regen whenever ANY living ally is < 75% HP or afflicted
		if not most_wounded.is_empty() or not ailment_ally.is_empty():
			var sup_sp: Dictionary = _find_heal_first_support_spell(a, wounded_count, not ailment_ally.is_empty(), most_wounded)
			if not sup_sp.is_empty():
				var sup_tmode: String = str(sup_sp.get("target", ""))
				var sup_uid: String = ""
				if sup_tmode == "self":
					sup_uid = uid
				elif sup_tmode == "all_allies":
					sup_uid = ""
				elif sup_tmode in ["all_enemies", "all", "row_enemy", "single_enemy"]:
					sup_uid = str(alive_enemies[0]["uid"])
				elif not most_wounded.is_empty():
					sup_uid = str(most_wounded["uid"])
				else:
					sup_uid = str(ailment_ally["uid"])
				cmds.append({"actor_uid": uid, "type": "rune", "spell": sup_sp, "target_uid": sup_uid})
				continue

		# 3. Guard telegraphed boss ultimates
		if boss_charging:
			cmds.append({"actor_uid": uid, "type": "defend"})
			continue

		var own_ratio: float = float(int(a.get("hp", 0))) / maxf(1.0, float(int(a.get("max_hp", 1))))
		var row_name: String = str(a.get("row", "front"))

		# 4. Defend wounded back-row casters (< 50% HP)
		if row_name == "back" and own_ratio < 0.50:
			cmds.append({"actor_uid": uid, "type": "defend"})
			continue

		# 5. Front-row fighters guard & counter when wounded, equipped to counter, or shielding wounded allies
		if row_name == "front":
			var p_v: Variant = a.get("passives", {})
			var p: Dictionary = p_v as Dictionary if typeof(p_v) == TYPE_DICTIONARY else {}
			var has_counter: bool = float(p.get("counter_rate_mult", 1.0)) > 1.0
			if own_ratio < 0.55 or has_counter or not most_wounded.is_empty():
				cmds.append({"actor_uid": uid, "type": "defend"})
				continue

		var target: Dictionary = _pick_first_melee_target(a, alive_enemies)
		if not target.is_empty():
			cmds.append({"actor_uid": uid, "type": "attack", "target_uid": str(target["uid"])})
		else:
			cmds.append({"actor_uid": uid, "type": "defend"})

	return cmds


func _has_negative_ailment(unit: Dictionary) -> bool:
	var st_v: Variant = unit.get("statuses", {})
	if typeof(st_v) != TYPE_DICTIONARY:
		return false
	var st: Dictionary = st_v as Dictionary
	for k in ["poison", "burn", "stun", "unbalanced", "silence", "sleep", "atk_down", "def_down"]:
		if st.has(k):
			return true
	return false


func _estimate_physical_attack_damage(actor: Dictionary, target: Dictionary) -> float:
	var p_v: Variant = actor.get("passives", {})
	var p: Dictionary = p_v as Dictionary if typeof(p_v) == TYPE_DICTIONARY else {}
	var hits: int = 1 + int(p.get("extra_attacks", 0))
	var runes_v: Variant = actor.get("runes", [])
	if typeof(runes_v) == TYPE_ARRAY:
		var r_arr: Array = runes_v as Array
		if r_arr.has("rune_double_beat") and hits < 2:
			hits = 2
	var fury_mult: float = 1.45 if (bool(p.get("permanent_berserk", false)) or (typeof(runes_v) == TYPE_ARRAY and (runes_v as Array).has("rune_fury"))) else 1.0
	fury_mult *= (1.0 + float(actor.get("ramp_bonus", 0.0)))
	var per_hit: float = maxf(1.0, (float(int(actor.get("str", 10))) * 1.65 - float(int(target.get("def", 8))) * 0.72) * fury_mult)
	return per_hit * float(hits)


func _is_offensive_spell(sp: Dictionary) -> bool:
	if not bool(sp.get("can_cast", false)):
		return false
	var eff: String = str(sp.get("effect", "damage"))
	var tmode: String = str(sp.get("target", ""))
	if tmode in ["self", "single_ally", "all_allies"]:
		return false
	if eff.contains("shield") or eff.contains("barrier") or eff.begins_with("buff") or eff.begins_with("party_") or eff == "invulnerable_one_hit" or eff == "taunt_and_def_up":
		return false
	return eff.contains("damage") or eff.contains("physical") or eff == "multi_hit_3"


func _find_best_offensive_spell(ally: Dictionary, alive_enemies: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = -1.0
	var p_v: Variant = ally.get("passives", {})
	var p: Dictionary = p_v as Dictionary if typeof(p_v) == TYPE_DICTIONARY else {}
	var elem_pow_v: Variant = p.get("elem_power", {})
	var elem_pow: Dictionary = elem_pow_v as Dictionary if typeof(elem_pow_v) == TYPE_DICTIONARY else {}

	for sp in get_available_spells(ally):
		if not _is_offensive_spell(sp):
			continue
		var eff: String = str(sp.get("effect", "damage"))
		var tmode: String = str(sp.get("target", "single_enemy"))
		var elem: String = str(sp.get("element", "neutral")).to_lower()
		var power: float = float(sp.get("power", 40))
		var tier: int = int(sp.get("tier", 1))
		var is_phys: bool = eff.begins_with("physical") or elem == "physical"
		var atk_stat: float = float(int(ally.get("str", 10))) if is_phys else float(int(ally.get("mag", 10)))
		var hit_mult: float = 1.35 if eff == "multi_hit_3" else 1.0
		var base_elem_mult: float = 1.0 + float(elem_pow.get(elem, 0.0))

		var chosen_uid: String = str(alive_enemies[0]["uid"])
		var est_dmg: float = 0.0
		var hits_weak: bool = false

		if tmode in ["all_enemies", "all"] or eff == "damage_all":
			for e in alive_enemies:
				var e_mult: float = base_elem_mult
				var w_v: Variant = e.get("weaknesses", [])
				var r_v: Variant = e.get("resistances", [])
				if typeof(w_v) == TYPE_ARRAY and (w_v as Array).has(elem):
					e_mult *= 1.45
					hits_weak = true
				elif typeof(r_v) == TYPE_ARRAY and (r_v as Array).has(elem):
					e_mult *= 0.6
				var def_stat: float = 0.0 if eff == "damage_ignore_def" else (float(int(e.get("def", 8))) * 0.55 if is_phys else float(int(e.get("mdef", 8))) * 0.5)
				est_dmg += maxf(1.0, (power * 0.38 + atk_stat * 1.55 - def_stat) * e_mult * hit_mult)
		elif tmode in ["row_enemy", "row"] or eff == "damage_row":
			var best_row_dmg: float = -1.0
			for rname in ["front", "back"]:
				var row_dmg: float = 0.0
				var row_weak: bool = false
				var row_uid: String = ""
				for e in alive_enemies:
					if str(e.get("row", "front")) != rname:
						continue
					if row_uid == "":
						row_uid = str(e["uid"])
					var e_mult: float = base_elem_mult
					var w_v: Variant = e.get("weaknesses", [])
					var r_v: Variant = e.get("resistances", [])
					if typeof(w_v) == TYPE_ARRAY and (w_v as Array).has(elem):
						e_mult *= 1.45
						row_weak = true
					elif typeof(r_v) == TYPE_ARRAY and (r_v as Array).has(elem):
						e_mult *= 0.6
					var def_stat: float = 0.0 if eff == "damage_ignore_def" else (float(int(e.get("def", 8))) * 0.55 if is_phys else float(int(e.get("mdef", 8))) * 0.5)
					row_dmg += maxf(1.0, (power * 0.38 + atk_stat * 1.55 - def_stat) * e_mult * hit_mult)
				if row_uid != "" and row_dmg > best_row_dmg:
					best_row_dmg = row_dmg
					est_dmg = row_dmg
					hits_weak = row_weak
					chosen_uid = row_uid
		else:
			var best_single_score: float = -1.0
			for e in alive_enemies:
				var e_mult: float = base_elem_mult
				var e_weak: bool = false
				var w_v: Variant = e.get("weaknesses", [])
				var r_v: Variant = e.get("resistances", [])
				if typeof(w_v) == TYPE_ARRAY and (w_v as Array).has(elem):
					e_mult *= 1.45
					e_weak = true
				elif typeof(r_v) == TYPE_ARRAY and (r_v as Array).has(elem):
					e_mult *= 0.6
				var def_stat: float = 0.0 if eff == "damage_ignore_def" else (float(int(e.get("def", 8))) * 0.55 if is_phys else float(int(e.get("mdef", 8))) * 0.5)
				var e_dmg: float = maxf(1.0, (power * 0.38 + atk_stat * 1.55 - def_stat) * e_mult * hit_mult)
				var e_score: float = e_dmg + (400.0 if e_weak else 0.0)
				if e_score > best_single_score:
					best_single_score = e_score
					est_dmg = e_dmg
					hits_weak = e_weak
					chosen_uid = str(e["uid"])

		var score: float = est_dmg + (500.0 if hits_weak else 0.0) + float(tier) * 20.0
		if score > best_score:
			best_score = score
			best = {
				"spell": sp,
				"target_uid": chosen_uid,
				"est_damage": est_dmg,
				"hits_weakness": hits_weak,
				"score": score,
			}

	return best


func _find_revive_spell(ally: Dictionary) -> Dictionary:
	for sp in get_available_spells(ally):
		var eff: String = str(sp.get("effect", ""))
		if bool(sp.get("can_cast", false)) and eff.contains("revive"):
			return sp
	return {}


func _find_heal_first_support_spell(ally: Dictionary, wounded_count: int, needs_cleanse: bool, target_ally: Dictionary) -> Dictionary:
	var best_sp: Dictionary = {}
	var best_score: float = -1.0
	var tgt_st_v: Variant = target_ally.get("statuses", {}) if not target_ally.is_empty() else {}
	var tgt_st: Dictionary = tgt_st_v as Dictionary if typeof(tgt_st_v) == TYPE_DICTIONARY else {}

	for sp in get_available_spells(ally):
		if not bool(sp.get("can_cast", false)):
			continue
		var eff: String = str(sp.get("effect", ""))
		var tmode: String = str(sp.get("target", ""))
		if eff.contains("self_heal"):
			continue
		var is_heal: bool = eff.contains("heal") or eff.contains("full_heal")
		var is_cleanse: bool = eff.contains("cleanse")
		var is_regen: bool = eff.contains("regen")
		var is_shield: bool = (
			eff.contains("shield")
			or eff.contains("barrier")
			or eff == "invulnerable_one_hit"
			or eff == "buff_def"
			or eff == "taunt_and_def_up"
		)
		if not (is_heal or is_cleanse or is_regen or is_shield):
			continue
		var score: float = 0.0
		if is_heal and wounded_count > 0:
			score += 300.0
			if tmode == "all_allies" or eff in ["heal_all", "damage_and_party_heal", "damage_and_heal_party", "full_heal_and_revive_all"]:
				score += 120.0 if wounded_count >= 2 else 25.0
			if eff.contains("full_heal"):
				score += 50.0
		if is_cleanse and needs_cleanse:
			score += 220.0
		if is_regen and wounded_count > 0 and not tgt_st.has("regen"):
			score += 140.0
		if is_shield and wounded_count > 0 and not tgt_st.has("shield") and not tgt_st.has("aegis"):
			score += 130.0
			if tmode == "all_allies" or eff.begins_with("party_"):
				score += 40.0
		if score <= 0.0:
			continue
		score += float(sp.get("power", 0)) * 0.1
		if score > best_score:
			best_score = score
			best_sp = sp
	return best_sp


func _find_heal_spell(ally: Dictionary) -> Dictionary:
	for sp in get_available_spells(ally):
		var eff: String = str(sp.get("effect", ""))
		if bool(sp.get("can_cast", false)) and not eff.contains("self_heal") and (eff.contains("heal") or eff.contains("revive")):
			return sp
	return {}


func _find_damage_spell(ally: Dictionary) -> Dictionary:
	for sp in get_available_spells(ally):
		if _is_offensive_spell(sp):
			return sp
	return {}


func execute_round(player_commands: Array) -> Array[Dictionary]:
	if get_battle_outcome() != "ongoing":
		return []
	turn_number += 1
	var events: Array[Dictionary] = []

	for c in allies + enemies:
		c["defending"] = false
		var p: Dictionary = c.get("passives", {})
		if float(p.get("atk_ramp_per_turn", 0.0)) > 0.0:
			c["ramp_bonus"] = minf(float(p.get("atk_ramp_cap", 0.5)), float(c["ramp_bonus"]) + float(p["atk_ramp_per_turn"]))

	var all_cmds: Array[Dictionary] = []
	for cmd_v in player_commands:
		if typeof(cmd_v) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = cmd_v as Dictionary
		var actor := _find_by_uid(str(cmd.get("actor_uid", "")))
		if actor.is_empty() or not actor["alive"]:
			continue
		all_cmds.append(cmd)
	for e in enemies:
		if e["alive"]:
			all_cmds.append(_build_enemy_ai_cmd(e))

	all_cmds.sort_custom(func(a, b):
		var ca := _find_by_uid(str(a.get("actor_uid", "")))
		var cb := _find_by_uid(str(b.get("actor_uid", "")))
		var sa := int(ca.get("spd", 10)) + (500 if a.get("type") == "defend" else 0)
		var sb := int(cb.get("spd", 10)) + (500 if b.get("type") == "defend" else 0)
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
		if actor["statuses"].has("stun") or actor["statuses"].has("unbalanced") or actor["statuses"].has("sleep"):
			var st_name := "stunned" if actor["statuses"].has("stun") else ("asleep" if actor["statuses"].has("sleep") else "unbalanced")
			events.append({"type": "status_skip", "actor": actor["name"], "text": "%s is %s and recovers!" % [actor["name"], st_name]})
			actor["statuses"].erase("stun")
			actor["statuses"].erase("unbalanced")
			actor["statuses"].erase("sleep")
			continue

		var cmd_type: String = str(cmd.get("type", "attack"))
		match cmd_type:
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
				var sp_v: Variant = cmd.get("spell", {})
				var sp: Dictionary = sp_v as Dictionary if typeof(sp_v) == TYPE_DICTIONARY else {}
				events.append_array(_perform_rune_spell(actor, sp, str(cmd.get("target_uid", ""))))
			"unite":
				var u_v: Variant = cmd.get("unite", {})
				var u: Dictionary = u_v as Dictionary if typeof(u_v) == TYPE_DICTIONARY else {}
				var u_reqs: Variant = u.get("required_stars", [])
				if typeof(u_reqs) == TYPE_ARRAY:
					for req_id in (u_reqs as Array):
						for a in allies:
							if a["id"] == req_id:
								already_acted[a["uid"]] = true
				events.append_array(_perform_unite_attack(u, str(cmd.get("target_uid", ""))))
			"item":
				events.append_array(_perform_item(actor, str(cmd.get("item_id", "")), str(cmd.get("target_uid", ""))))
			"boss_charge":
				events.append_array(_perform_boss_telegraph(actor))
			"boss_ultimate":
				events.append_array(_perform_boss_ultimate(actor))

		if str(actor.get("side", "")) == "enemy" and bool(actor.get("is_boss", false)) and cmd_type != "boss_charge" and cmd_type != "boss_ultimate":
			actor["boss_turn_count"] = int(actor.get("boss_turn_count", 0)) + 1

		already_acted[uid] = true
		_check_boss_phase_transitions(events)

	# End-of-turn passive regen, status DoTs, auto-heal, status duration ticks, and boss phase triggers
	for c in allies + enemies:
		if not c["alive"]:
			continue
		var p: Dictionary = c.get("passives", {})
		var regen_pct: float = float(p.get("hp_regen_pct", 0.0))
		if regen_pct > 0.0 and int(c["hp"]) < int(c["max_hp"]):
			var rh: int = max(1, int(float(c["max_hp"]) * regen_pct))
			c["hp"] = min(int(c["max_hp"]), int(c["hp"]) + rh)
		var ah_thr: float = float(p.get("auto_heal_threshold", 0.0))
		if ah_thr > 0.0 and float(c["hp"]) / max(1.0, float(c["max_hp"])) < ah_thr:
			var ah: int = max(15, int(p.get("auto_heal_amount", 40)))
			c["hp"] = min(int(c["max_hp"]), int(c["hp"]) + ah)
			events.append({"type": "heal", "target": c["name"], "target_uid": c["uid"], "amount": ah, "text": "%s's Medicine Rune restores %d HP!" % [c["name"], ah]})
		if c["statuses"].has("poison") or c["statuses"].has("burn"):
			var dmg: int = max(1, int(float(c["max_hp"]) * 0.07))
			_apply_damage(c, dmg)
			events.append({"type": "dot", "target": c["name"], "target_uid": c["uid"], "amount": dmg, "text": "%s suffers %d status damage." % [c["name"], dmg]})
		if c["alive"] and c["statuses"].has("regen"):
			var heal: int = max(1, int(float(c["max_hp"]) * 0.12))
			c["hp"] = min(int(c["max_hp"]), int(c["hp"]) + heal)
			events.append({"type": "heal", "target": c["name"], "target_uid": c["uid"], "amount": heal, "text": "%s regenerates %d HP." % [c["name"], heal]})
		if c["alive"]:
			_tick_status_durations(c)

	_check_boss_phase_transitions(events)

	if is_raid_battle and _get_alive(allies).is_empty() and not _get_alive(enemies).is_empty():
		if advance_raid_squad():
			events.append({"type": "raid_rotate", "text": "Squad %d rushes onto the battlefield!" % (current_raid_squad + 1)})

	for ev in events:
		if ev.has("text"):
			battle_log.append(str(ev["text"]))
	return events


func _perform_physical_attack(actor: Dictionary, target: Dictionary) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	var p: Dictionary = actor.get("passives", {})
	var tp: Dictionary = target.get("passives", {})
	var hits: int = 1 + int(p.get("extra_attacks", 0))
	if actor.get("runes", []).has("rune_double_beat") and hits < 2:
		hits = 2
	var fury_mult: float = 1.45 if (bool(p.get("permanent_berserk", false)) or actor.get("runes", []).has("rune_fury")) else 1.0
	fury_mult *= (1.0 + float(actor.get("ramp_bonus", 0.0)))

	for _h in range(hits):
		if not target["alive"]:
			break
		var hit_chance := clampf(0.88 + float(p.get("accuracy_bonus", 0.0)) - float(tp.get("evasion_pct", 0.0)) + float(actor["skl"] - target["spd"]) * 0.007, 0.45, 0.99)
		if rng.randf() > hit_chance:
			evs.append({"type": "miss", "actor": actor["name"], "target": target["name"], "target_uid": target["uid"], "text": "%s's strike misses %s!" % [actor["name"], target["name"]]})
			continue
		var crit_base: float = 0.08 + float(actor["lck"] + actor["skl"]) * 0.0035 + float(p.get("crit_rate_bonus", 0.0))
		var crit_chance := clampf(crit_base * float(p.get("crit_rate_mult", 1.0)), 0.05, 0.72)
		var is_crit := rng.randf() < crit_chance
		var raw: float = (float(actor["str"]) * 1.65 - float(target["def"]) * 0.72) * fury_mult
		raw *= rng.randf_range(0.92, 1.08)
		if is_crit:
			raw *= (1.55 + float(p.get("crit_damage_bonus", 0.0)))
		if target.get("defending", false):
			raw *= 0.45
		raw *= float(tp.get("damage_taken_mult", 1.0))
		var dmg: int = max(1, int(round(raw)))
		_apply_damage(target, dmg)
		if str(actor.get("side", "")) == "ally" and str(target.get("side", "")) == "enemy":
			var target_eid: String = str(target.get("id", ""))
			var temper_elem: String = _get_weapon_temper_element(str(actor.get("id", "")))
			if temper_elem != "":
				record_discovered_affinity(target_eid, temper_elem)
			var tw_v: Variant = target.get("weaknesses", [])
			var tr_v: Variant = target.get("resistances", [])
			if (typeof(tw_v) == TYPE_ARRAY and (tw_v as Array).has("physical")) or (typeof(tr_v) == TYPE_ARRAY and (tr_v as Array).has("physical")):
				record_discovered_affinity(target_eid, "physical")
		evs.append({
			"type": "crit" if is_crit else "attack",
			"actor": actor["name"], "actor_uid": actor["uid"],
			"target": target["name"], "target_uid": target["uid"],
			"amount": dmg,
			"text": "%s %s %s for %d damage!" % [actor["name"], "CRITICALLY strikes" if is_crit else "attacks", target["name"], dmg],
		})
		var ls_pct: float = float(p.get("lifesteal_pct", 0.0))
		if ls_pct > 0.0 or actor.get("runes", []).has("rune_drain"):
			var drain: int = max(1, int(float(dmg) * maxf(0.2, ls_pct)))
			actor["hp"] = min(int(actor["max_hp"]), int(actor["hp"]) + drain)
		var on_hit_st: String = str(p.get("on_hit_status", ""))
		if on_hit_st != "" and target["alive"] and rng.randf() < float(p.get("on_hit_chance", 0.2)):
			target["statuses"][on_hit_st] = 3
		# Counter-attack check
		if target["alive"] and float(tp.get("counter_rate_mult", 1.0)) > 1.0 and rng.randf() < 0.28:
			var cdmg: int = max(1, int(round(float(target["str"]) * 0.9 * float(tp.get("counter_damage_mult", 1.0)))))
			_apply_damage(actor, cdmg)
			evs.append({"type": "attack", "actor": target["name"], "target": actor["name"], "target_uid": actor["uid"], "amount": cdmg,
				"text": "%s counters %s for %d damage!" % [target["name"], actor["name"], cdmg]})
	return evs


func _perform_rune_spell(actor: Dictionary, spell: Dictionary, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	if spell.is_empty() or (not spell.has("effect") and not spell.has("power") and not spell.has("name")):
		evs.append({"type": "error", "text": "%s cannot invoke an unknown rune spell!" % str(actor.get("name", "Unit"))})
		return evs
	var tier_idx: int = clampi(int(spell.get("tier", 1)), 1, 4) - 1
	if actor["side"] == "ally":
		var mp_arr: Array = actor.get("mp", [0, 0, 0, 0])
		if tier_idx >= mp_arr.size() or int(mp_arr[tier_idx]) <= 0:
			evs.append({"type": "error", "text": "%s has no Tier %d charges remaining!" % [actor["name"], tier_idx + 1]})
			return evs
		mp_arr[tier_idx] = int(mp_arr[tier_idx]) - 1

	var eff: String = str(spell.get("effect", "damage"))
	var target_mode: String = str(spell.get("target", ""))
	var power: float = float(spell.get("power", 40))
	var elem: String = str(spell.get("element", "neutral"))
	var enemy_group: Array[Dictionary] = enemies if actor["side"] == "ally" else allies
	var ally_group: Array[Dictionary] = allies if actor["side"] == "ally" else enemies
	var targets: Array[Dictionary] = []

	if target_mode == "self":
		targets = [actor]
	elif target_mode == "all_allies" or eff in ["heal_all", "buff_all", "full_heal_and_revive_all", "party_damage_shield", "party_magic_barrier"]:
		targets = ally_group.duplicate() if eff.contains("revive") else _get_alive(ally_group)
	elif target_mode == "single_ally" or eff in ["heal", "revive", "revive_and_heal", "heal_and_cleanse", "full_heal_and_regen"]:
		var t: Dictionary = _find_by_uid(target_uid)
		if t.is_empty() and not ally_group.is_empty():
			t = ally_group[0]
		if not t.is_empty():
			targets = [t]
	elif target_mode in ["all_enemies", "all"] or eff == "damage_all":
		targets = _get_alive(enemy_group)
	elif target_mode in ["row_enemy", "row"] or eff == "damage_row":
		var t := _resolve_target(actor, target_uid)
		var row_name := str(t.get("row", "front"))
		for e in _get_alive(enemy_group):
			if e["row"] == row_name:
				targets.append(e)
	else:
		var t := _resolve_target(actor, target_uid)
		if not t.is_empty():
			targets = [t]

	var p: Dictionary = actor.get("passives", {})
	var is_pure_support := target_mode in ["single_ally", "all_allies", "self"] or eff.begins_with("heal") or eff.begins_with("full_heal") or eff.begins_with("revive") or eff.begins_with("buff") or eff.begins_with("party_") or eff in ["damage_shield", "invulnerable_one_hit", "counter_barrier", "taunt_and_def_up"]

	for t in targets:
		if is_pure_support:
			if eff.contains("revive") and not t["alive"]:
				t["alive"] = true
				t["hp"] = max(1, int(float(t["max_hp"]) * 0.6))
			if eff.contains("full_heal"):
				t["hp"] = int(t["max_hp"])
				evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": int(t["max_hp"]),
					"text": "%s invokes %s — %s is fully restored!" % [actor["name"], spell.get("name", "Rune"), t["name"]]})
			elif eff.contains("heal"):
				var heal: int = max(15, int((power * 0.6 + float(actor["mag"]) * 1.45) * (1.0 + float(p.get("heal_power_pct", 0.0)))))
				t["hp"] = min(int(t["max_hp"]), int(t["hp"]) + heal)
				evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": heal,
					"text": "%s casts %s — %s recovers %d HP!" % [actor["name"], spell.get("name", "Rune"), t["name"], heal]})
			if eff.contains("cleanse"):
				t["statuses"].clear()
			if eff.contains("regen"):
				t["statuses"]["regen"] = 3
			if eff.contains("def_up") or eff.contains("all_stats_up") or eff == "buff_def":
				t["def"] = int(float(t["def"]) * 1.25)
				t["statuses"]["def_up"] = 3
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s fortifies %s's defense!" % [actor["name"], t["name"]]})
			if eff.contains("atk_up") or eff.contains("all_stats_up") or eff == "buff_all":
				t["str"] = int(float(t["str"]) * 1.20)
				t["statuses"]["atk_up"] = 3
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s empowers %s's attack!" % [actor["name"], t["name"]]})
			if eff.contains("mdef_up") or eff.contains("barrier") or eff.contains("all_stats_up"):
				t["mdef"] = int(float(t["mdef"]) * 1.25)
				t["statuses"]["aegis"] = 3
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s raises a magic barrier on %s!" % [actor["name"], t["name"]]})
			if eff.contains("spd_up") or eff.contains("evasion") or eff.contains("all_stats_up"):
				t["spd"] = int(float(t["spd"]) * 1.18)
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s quickens %s!" % [actor["name"], t["name"]]})
			if eff.contains("shield"):
				t["shield_hp"] = int(t.get("shield_hp", 0)) + max(40, int(power * 0.5))
				t["statuses"]["shield"] = 3
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s shields %s!" % [actor["name"], t["name"]]})
			if eff == "invulnerable_one_hit":
				t["invuln_hits"] = int(t.get("invuln_hits", 0)) + 1
				t["statuses"]["aegis"] = 2
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s weaves a blink ward around %s!" % [actor["name"], t["name"]]})
		else:
			var elem_lower: String = elem.strip_edges().to_lower()
			var mult := 1.0 + float(p.get("elem_power", {}).get(elem_lower, 0.0))
			var affinity_hit: String = "neutral"
			if t.get("weaknesses", []).has(elem_lower):
				mult *= 1.45
				affinity_hit = "weak"
			elif t.get("resistances", []).has(elem_lower):
				mult *= 0.6
				affinity_hit = "resist"
			if str(actor.get("side", "")) == "ally" and str(t.get("side", "")) == "enemy":
				record_discovered_affinity(str(t.get("id", "")), elem_lower)
			var resist: float = float(t.get("passives", {}).get("elem_resist", {}).get(elem_lower, 0.0))
			mult *= maxf(0.25, 1.0 - resist)
			var is_phys := eff.begins_with("physical") or elem_lower == "physical"
			var atk_stat: float = float(actor["str"]) if is_phys else float(actor["mag"])
			var def_stat: float = 0.0 if eff == "damage_ignore_def" else (float(t["def"]) * 0.55 if is_phys else float(t["mdef"]) * 0.5)
			var hit_count := 3 if eff == "multi_hit_3" else 1
			for _hc in range(hit_count):
				if not t["alive"]:
					break
				var raw: float = (power * 0.38 + atk_stat * 1.55 - def_stat) * mult * rng.randf_range(0.92, 1.08)
				if hit_count == 3:
					raw *= 0.45
				var dmg: int = max(1, int(round(raw)))
				_apply_damage(t, dmg)
				evs.append({"type": "magic", "element": elem_lower, "affinity_hit": affinity_hit, "actor": actor["name"], "actor_uid": actor["uid"], "target": t["name"], "target_uid": t["uid"], "amount": dmg,
					"text": "%s unleashes %s on %s for %d damage!" % [actor["name"], spell.get("name", "Rune"), t["name"], dmg]})
			if eff.contains("drain") or eff.contains("self_heal"):
				actor["hp"] = min(int(actor["max_hp"]), int(actor["hp"]) + max(15, int(power * 0.25)))
			if eff.contains("burn") and t["alive"]:
				t["statuses"]["burn"] = 3
			if eff.contains("poison") and t["alive"]:
				t["statuses"]["poison"] = 3
			if eff.contains("stun") and t["alive"] and not t.get("is_boss", false):
				t["statuses"]["stun"] = 1
			if eff.contains("silence") and t["alive"]:
				t["statuses"]["silence"] = 2
			if eff.contains("def_down") and t["alive"]:
				t["def"] = max(1, int(float(t["def"]) * 0.8))
				t["statuses"]["def_down"] = 3
			if eff.contains("atk_down") and t["alive"]:
				t["str"] = max(1, int(float(t["str"]) * 0.82))
				t["statuses"]["atk_down"] = 3

	# Dual-effect spells like Rebirth of the 108 (damage enemies + heal/revive allies!)
	if eff in ["damage_and_party_heal", "damage_and_heal_party"]:
		var ally_heal: int = int(spell.get("ally_heal", 180))
		var do_revive := bool(spell.get("revive_allies", false))
		for a in ally_group:
			if not a["alive"] and do_revive:
				a["alive"] = true
				a["hp"] = max(1, int(float(a["max_hp"]) * 0.5))
			elif a["alive"]:
				a["hp"] = min(int(a["max_hp"]), int(a["hp"]) + ally_heal)
		evs.append({"type": "heal", "actor": actor["name"], "text": "Warm Covenant light restores all allies (+%d HP)!" % ally_heal})
	if eff == "physical_unbalance_self":
		actor["statuses"]["unbalanced"] = 1
	return evs


func _perform_unite_attack(unite: Dictionary, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	var reqs_v: Variant = unite.get("required_stars", [])
	if typeof(reqs_v) != TYPE_ARRAY:
		return evs
	var reqs: Array = reqs_v as Array
	if reqs.is_empty():
		return evs
	var participants: Array[Dictionary] = []
	var combined_str: float = 0.0
	for req_id in reqs:
		for a in allies:
			if a["id"] == req_id and a["alive"]:
				participants.append(a)
				combined_str += float(a["str"]) + float(a["mag"]) * 0.35
	if participants.size() < reqs.size():
		return evs

	var uname := str(unite.get("name", "Unite Attack"))
	var star_bond_bonus: float = 0.0
	for p_hero in participants:
		star_bond_bonus += GameState.get_bond_bonus(str(p_hero["id"]))
	var bond_mult: float = 1.0 + _formation_unite_bonus_pct + star_bond_bonus
	var mult := float(unite.get("damage_multiplier", unite.get("multiplier", 1.8))) * bond_mult
	var tmode := str(unite.get("target_mode", unite.get("target", "single")))
	var callout_txt := str(unite.get("dialogue", unite.get("callout", unite.get("flavor_dialogue", "Together!"))))
	var unite_elem: String = str(unite.get("element", "")).strip_edges().to_lower()
	var targets: Array[Dictionary] = []
	if tmode in ["all", "all_enemies"]:
		targets = _get_alive(enemies)
	elif tmode in ["row", "row_enemy"]:
		var t := _resolve_target(participants[0], target_uid)
		var rn := str(t.get("row", "front"))
		for e in _get_alive(enemies):
			if e["row"] == rn:
				targets.append(e)
	else:
		var t := _resolve_target(participants[0], target_uid)
		if not t.is_empty():
			targets = [t]

	var total_dmg: int = 0
	var hit_evs: Array[Dictionary] = []
	for t in targets:
		var raw: float = (combined_str * 0.85 * mult - float(t["def"]) * 0.5) * rng.randf_range(0.95, 1.08)
		var dmg: int = max(5, int(round(raw)))
		_apply_damage(t, dmg)
		total_dmg += dmg
		if unite_elem != "" and unite_elem != "neutral":
			record_discovered_affinity(str(t.get("id", "")), unite_elem)
		hit_evs.append({"type": "unite_hit", "target": t["name"], "target_uid": t["uid"], "amount": dmg,
			"text": "%s hits %s for %d damage!" % [uname, t["name"], dmg]})

	evs.append({
		"type": "unite_banner",
		"name": uname,
		"stars": unite.get("required_stars", []),
		"callout": callout_txt,
		"bond_bonus": star_bond_bonus,
		"total_damage": total_dmg,
		"damage": total_dmg,
		"text": "UNITE ATTACK: %s! \"%s\"" % [uname, callout_txt],
	})
	evs.append_array(hit_evs)

	var unbal_val = unite.get("unbalances_users", unite.get("unbalances_caster", false))
	if typeof(unbal_val) == TYPE_ARRAY:
		for uid_star in unbal_val:
			for p_hero in participants:
				if p_hero["id"] == str(uid_star):
					p_hero["statuses"]["unbalanced"] = 1
	elif bool(unbal_val) and participants.size() > 0:
		participants[0]["statuses"]["unbalanced"] = 1
	var be = unite.get("bonus_effects", null)
	var be_heal: int = int(be.get("party_heal", 0)) if typeof(be) == TYPE_DICTIONARY else 0
	var p_heal: int = int(unite.get("party_heal", be_heal))
	if p_heal > 0:
		for a in _get_alive(allies):
			a["hp"] = min(int(a["max_hp"]), int(a["hp"]) + p_heal)
	return evs


func _perform_item(actor: Dictionary, item_id: String, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	if not GameState.remove_item(item_id, 1):
		evs.append({"type": "error", "text": "Out of %s!" % item_id})
		return evs
	var it: Dictionary = DataRegistry.items.get(item_id, {})
	var eff_dict: Dictionary = it.get("effect", {}) if typeof(it.get("effect", null)) == TYPE_DICTIONARY else {}
	var eff_type: String = str(eff_dict.get("type", ""))
	var tgt := _find_by_uid(target_uid)
	if tgt.is_empty():
		tgt = actor
	var targets: Array = _get_alive(allies) if str(eff_dict.get("target", "")) == "all_allies" else [tgt]

	var heal: int = int(it.get("heal_hp", it.get("effect_value", eff_dict.get("amount", 0))))
	var is_revive: bool = bool(it.get("revive", false)) or eff_type.contains("revive")
	var is_cure: bool = bool(it.get("cure_status", false)) or eff_type.contains("cure") or eff_type.contains("cleanse")
	if eff_type.contains("full_heal"):
		heal = 99999

	if heal > 0 or is_revive:
		for t in targets:
			if not t["alive"] and is_revive:
				t["alive"] = true
				t["hp"] = max(1, int(float(t["max_hp"]) * 0.5))
			if t["alive"]:
				var actual_h: int = min(int(t["max_hp"]) - int(t["hp"]), heal)
				t["hp"] = min(int(t["max_hp"]), int(t["hp"]) + heal)
				evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": max(1, actual_h),
					"text": "%s uses %s — %s recovers %d HP!" % [actor["name"], it.get("name", item_id), t["name"], max(1, actual_h)]})
	if is_cure:
		for t in targets:
			t["statuses"].clear()
			evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "text": "%s cures %s's ailments!" % [actor["name"], t["name"]]})
	if evs.is_empty():
		evs.append({"type": "buff", "actor": actor["name"], "target": tgt["name"], "text": "%s uses %s!" % [actor["name"], it.get("name", item_id)]})
	return evs


func _tick_status_durations(c: Dictionary) -> void:
	var statuses: Dictionary = c.get("statuses", {})
	var timed_keys: Array[String] = ["poison", "burn", "regen", "silence", "def_up", "atk_up", "enrage", "shield", "aegis", "atk_down", "def_down"]
	for key in timed_keys:
		if statuses.has(key):
			var rem: int = int(statuses[key])
			if rem >= 90:
				continue
			rem -= 1
			if rem <= 0:
				statuses.erase(key)
			else:
				statuses[key] = rem
	# Purge any corrupted non-positive status duration to prevent underflow
	var existing_keys: Array = statuses.keys().duplicate()
	for k_v in existing_keys:
		if int(statuses.get(k_v, 0)) <= 0:
			statuses.erase(k_v)


func _check_boss_phase_transitions(events: Array[Dictionary]) -> void:
	for c in enemies:
		if not bool(c.get("alive", false)) or not bool(c.get("is_boss", false)):
			continue
		var max_hp_v: int = maxi(1, int(c.get("max_hp", 1)))
		var hp_pct: float = float(int(c.get("hp", 0))) / float(max_hp_v)
		var boss_name: String = str(c.get("name", "Boss"))
		var authored_phases: Array = c.get("phases", [])

		# Check authored multi-phase triggers first (e.g., 66% Phase II, 33% Phase III)
		if authored_phases.size() > 0:
			for pi in range(authored_phases.size()):
				var ph: Dictionary = authored_phases[pi]
				var thr: float = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 0.5)))
				if pi > int(c.get("current_phase", 0)) and hp_pct <= thr:
					c["current_phase"] = pi
					var new_phase_num: int = int(ph.get("phase", pi + 1))
					var mult: float = float(ph.get("atk_mult", 1.12))
					if mult <= 1.0:
						mult = 1.12
					c["str"] = maxi(1, int(round(float(int(c["str"])) * mult)))
					c["phase"] = maxi(int(c.get("phase", 1)), new_phase_num)
					c["statuses"]["atk_up"] = 99
					if new_phase_num >= 2:
						c["phase_2_triggered"] = true
					var phase_name: String = str(ph.get("name", "Phase %d" % new_phase_num))
					var dlg: String = str(ph.get("dialogue", "%s unleashes full power!" % boss_name))
					boss_phase_changed.emit(boss_name, new_phase_num, dlg)
					events.append({
						"type": "boss_phase",
						"actor": boss_name,
						"actor_uid": str(c["uid"]),
						"phase": new_phase_num,
						"phase_name": phase_name,
						"phase_dialogue": dlg,
						"text": dlg,
					})

		# Universal Boss Phase 2 Transition at <= 50% HP for any boss not yet in Phase 2
		if not bool(c.get("phase_2_triggered", false)) and hp_pct <= 0.50:
			c["phase_2_triggered"] = true
			c["phase"] = 2
			c["str"] = maxi(1, int(round(float(int(c["str"])) * 1.12)))
			c["statuses"]["atk_up"] = 99
			var phase_name_fb: String = "Phase II — Ashen Fury"
			var bark: String = "%s erupts with Ashen fury! \"Enough — behold my true strength!\" (PHASE 2: +12%% ATK!)" % boss_name
			if authored_phases.size() >= 2:
				var p2: Dictionary = authored_phases[1]
				var authored_name: String = str(p2.get("name", ""))
				if authored_name != "":
					phase_name_fb = authored_name
				var authored_dlg: String = str(p2.get("dialogue", ""))
				if authored_dlg != "":
					bark = authored_dlg
				c["current_phase"] = maxi(int(c.get("current_phase", 0)), 1)
			boss_phase_changed.emit(boss_name, 2, bark)
			events.append({
				"type": "boss_phase",
				"actor": boss_name,
				"actor_uid": str(c["uid"]),
				"phase": 2,
				"phase_name": phase_name_fb,
				"phase_dialogue": bark,
				"text": bark,
			})


func _pick_boss_ultimate_name(boss: Dictionary) -> String:
	var skills: Array = boss.get("skills", [])
	if skills.size() > 0:
		var last_sk: Dictionary = skills[skills.size() - 1]
		var sname: String = str(last_sk.get("name", ""))
		if sname != "":
			return sname
	return "Ashen Cataclysm"


func _perform_boss_telegraph(boss: Dictionary) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	boss["boss_turn_count"] = int(boss.get("boss_turn_count", 0)) + 1
	boss["charging_ultimate"] = true
	var boss_name: String = str(boss.get("name", "Boss"))
	var skill_name: String = _pick_boss_ultimate_name(boss)
	var warning_text: String = "%s is gathering Ashen flame for %s — DEFEND next turn!" % [boss_name, skill_name]
	boss["charged_skill_name"] = skill_name
	boss["charged_warning"] = warning_text
	boss_telegraph_started.emit(boss_name, skill_name, warning_text)
	evs.append({
		"type": "boss_telegraph",
		"actor": boss_name,
		"actor_uid": str(boss["uid"]),
		"skill_name": skill_name,
		"warning_text": warning_text,
		"text": "⚠ %s" % warning_text,
	})
	return evs


func _perform_boss_ultimate(boss: Dictionary) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	boss["boss_turn_count"] = int(boss.get("boss_turn_count", 0)) + 1
	boss["charging_ultimate"] = false
	var boss_name: String = str(boss.get("name", "Boss"))
	var skill_name: String = str(boss.get("charged_skill_name", ""))
	if skill_name == "":
		skill_name = _pick_boss_ultimate_name(boss)
	boss["charged_skill_name"] = ""
	boss["charged_warning"] = ""

	var targets: Array[Dictionary] = _get_alive(allies)
	if targets.is_empty():
		return evs

	evs.append({
		"type": "boss_ultimate_banner",
		"actor": boss_name,
		"actor_uid": str(boss["uid"]),
		"skill_name": skill_name,
		"text": "★ %s unleashes ULTIMATE: %s! ★" % [boss_name, skill_name],
	})

	var atk_power: float = maxf(float(int(boss.get("str", 12))), float(int(boss.get("mag", 10))))
	for t in targets:
		if not bool(t.get("alive", false)):
			continue
		var tp: Dictionary = t.get("passives", {})
		var t_statuses: Dictionary = t.get("statuses", {})
		var def_mit: float = (float(int(t.get("def", 8))) + float(int(t.get("mdef", 8)))) * 0.36
		var raw: float = maxf(12.0, (atk_power * 1.65 - def_mit) * 1.45) * rng.randf_range(0.94, 1.06)
		raw *= float(tp.get("damage_taken_mult", 1.0))

		var is_guarded: bool = (
			bool(t.get("defending", false))
			or int(t.get("shield_hp", 0)) > 0
			or int(t.get("invuln_hits", 0)) > 0
			or t_statuses.has("shield")
			or t_statuses.has("aegis")
		)
		if is_guarded:
			raw *= 0.35

		var dmg: int = maxi(1, int(round(raw)))
		_apply_damage(t, dmg)
		var line: String = ""
		if is_guarded:
			line = "%s's %s crashes into %s — GUARDED! (%d damage)" % [boss_name, skill_name, str(t["name"]), dmg]
		else:
			line = "%s's %s devastates %s for %d damage!" % [boss_name, skill_name, str(t["name"]), dmg]
		evs.append({
			"type": "boss_ultimate_hit",
			"actor": boss_name,
			"actor_uid": str(boss["uid"]),
			"target": str(t["name"]),
			"target_uid": str(t["uid"]),
			"skill_name": skill_name,
			"amount": dmg,
			"guarded": is_guarded,
			"text": line,
		})
	return evs


func _build_enemy_ai_cmd(enemy: Dictionary) -> Dictionary:
	var alive_allies := _get_alive(allies)
	if alive_allies.is_empty():
		return {"actor_uid": enemy["uid"], "type": "defend"}
	if bool(enemy.get("charging_ultimate", false)):
		return {"actor_uid": enemy["uid"], "type": "boss_ultimate"}
	if bool(enemy.get("is_boss", false)) and int(enemy.get("max_hp", 0)) >= 1200:
		var next_boss_turn: int = int(enemy.get("boss_turn_count", 0)) + 1
		if next_boss_turn % 3 == 0:
			return {"actor_uid": enemy["uid"], "type": "boss_charge"}
	var skills: Array = enemy.get("skills", [])
	if skills.size() > 0 and rng.randf() < (0.45 if enemy.get("is_boss", false) else 0.25):
		var sk: Dictionary = skills[rng.randi() % skills.size()]
		var tgt := alive_allies[rng.randi() % alive_allies.size()]
		return {"actor_uid": enemy["uid"], "type": "rune", "spell": sk, "target_uid": tgt["uid"]}
	var front := alive_allies.filter(func(a): return a["row"] == "front")
	var pool := front if (front.size() > 0 and enemy.get("range", "S") != "L") else alive_allies
	var chosen: Dictionary = pool[rng.randi() % pool.size()]
	return {"actor_uid": enemy["uid"], "type": "attack", "target_uid": chosen["uid"]}


func _apply_damage(target: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	if int(target.get("invuln_hits", 0)) > 0:
		target["invuln_hits"] = int(target["invuln_hits"]) - 1
		return
	var rem := amount
	var sh := int(target.get("shield_hp", 0))
	if sh > 0:
		var absorbed: int = min(sh, rem)
		target["shield_hp"] = sh - absorbed
		rem -= absorbed
	target["hp"] = max(0, int(target["hp"]) - rem)
	if int(target["hp"]) <= 0:
		var p: Dictionary = target.get("passives", {})
		if bool(p.get("unbreakable_will", false)) and not target["statuses"].has("will_used"):
			target["hp"] = 1
			target["statuses"]["will_used"] = 1
		else:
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
		if is_raid_battle and _has_remaining_raid_squad():
			return "ongoing"
		return "defeat"
	return "ongoing"


func apply_rewards_and_sync_state() -> Dictionary:
	for a in allies:
		var sid := str(a["id"])
		if GameState.roster_state.has(sid):
			GameState.roster_state[sid]["hp"] = max(1, int(a["hp"])) if a["alive"] else 1
			GameState.roster_state[sid]["mp"] = a["mp"].duplicate()

	if get_battle_outcome() != "victory":
		return {"outcome": get_battle_outcome(), "xp": 0, "potch": 0, "drops": [], "level_ups": []}

	var potch_mult := 1.0
	var xp_bonus_mult := 1.0
	for a in allies:
		var p: Dictionary = a.get("passives", {})
		potch_mult = maxf(potch_mult, float(p.get("potch_mult", 1.0)))
		xp_bonus_mult = maxf(xp_bonus_mult, float(p.get("xp_mult", 1.0)))

	var total_potch: int = 0
	var avg_enemy_lv: int = 1
	var base_xp: int = 0
	var drops: Array[String] = []
	for e in enemies:
		var e_potch: int = maxi(0, int(e.get("potch", 50)))
		var e_xp: int = maxi(0, int(e.get("xp", 100)))
		total_potch += maxi(0, int(round(float(e_potch) * maxf(0.0, potch_mult))))
		base_xp += e_xp
		avg_enemy_lv = max(avg_enemy_lv, int(e.get("level", 1)))
		var defeated_eid: String = str(e.get("id", "")).strip_edges()
		if defeated_eid != "" and DataRegistry.enemies.has(defeated_eid):
			GameState.set_flag("defeated_enemy_" + defeated_eid, true)
		if e.get("is_boss", false):
			GameState.defeated_bosses[e["id"]] = true
		for dr in e.get("drops", []):
			if rng.randf() < float(dr.get("chance", 0.2)):
				var iid := str(dr.get("item_id", ""))
				if iid != "":
					GameState.add_item(iid, 1)
					drops.append(iid)

	GameState.flags["battles_won"] = int(GameState.flags.get("battles_won", 0)) + 1
	if total_potch > 0:
		GameState.add_potch(total_potch)
	var level_ups: Array[Dictionary] = []
	if base_xp > 0 and not enemies.is_empty():
		for a in allies:
			if not a["alive"]:
				continue
			var sid := str(a["id"])
			var hero_lv := int(GameState.roster_state[sid]["level"])
			var lv_diff := avg_enemy_lv - hero_lv
			# Authentic Suikoden II rubber-band XP: fast catch-up for low-level Stars, prevents over-leveling past zone cap
			var normalized_xp: float = clampf(float(base_xp), 120.0, 520.0) if not is_boss_battle else clampf(float(base_xp), 450.0, 1400.0)
			var mult: float = (pow(1.30, float(lv_diff)) if lv_diff >= 0 else pow(0.55, float(-lv_diff))) * xp_bonus_mult
			mult = clampf(mult, 0.02, 5.0)
			var gained_xp: int = max(5, int(round(normalized_xp * mult)))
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
