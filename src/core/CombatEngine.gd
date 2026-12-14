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
var _raid_squad_states: Dictionary = {}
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
	_raid_squad_states.clear()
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
	_raid_squad_states.clear()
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
			a["base_def"] = int(a["def"])
			a["last_def"] = int(a["def"])
		if row_name == "back":
			if back_mag_pct > 0.0:
				var cur_mag: int = int(a.get("mag", 1))
				a["mag"] = maxi(cur_mag + 1, int(round(float(cur_mag) * (1.0 + back_mag_pct))))
				a["base_mag"] = int(a["mag"])
				a["last_mag"] = int(a["mag"])
			if back_acc_bonus > 0.0:
				p["accuracy_bonus"] = float(p.get("accuracy_bonus", 0.0)) + back_acc_bonus
		if all_spd_pct > 0.0:
			var cur_spd: int = int(a.get("spd", 1))
			a["spd"] = maxi(cur_spd + 1, int(round(float(cur_spd) * (1.0 + all_spd_pct))))
			a["base_spd"] = int(a["spd"])
			a["last_spd"] = int(a["spd"])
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


func _sync_allies_to_roster_state(group: Array) -> void:
	for a_v in group:
		if typeof(a_v) != TYPE_DICTIONARY:
			continue
		var a: Dictionary = a_v as Dictionary
		var sid := str(a.get("id", ""))
		if sid != "" and GameState.roster_state.has(sid):
			GameState.roster_state[sid]["hp"] = max(1, int(a.get("hp", 1))) if bool(a.get("alive", false)) else 1
			var mp_v: Variant = a.get("mp", [])
			if typeof(mp_v) == TYPE_ARRAY:
				GameState.roster_state[sid]["mp"] = (mp_v as Array).duplicate()


func advance_raid_squad() -> bool:
	if not is_raid_battle:
		return false
	if not allies.is_empty():
		_raid_squad_states[current_raid_squad] = allies.duplicate(true)
		_sync_allies_to_roster_state(allies)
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
		"awaken_on_hit": false, "awakened_atk_pct": 0.0, "awakened_spd_pct": 0.0,
		"chain_ally_turns": false, "guard_mitigation_bonus": 0.0,
		"status_immunities": [], "weapon_element": "", "weapon_bonus_pct": 0.0,
		"status_resist": 0.0, "poison_resist": 0.0, "death_resist": 0.0,
		"elem_resist": {}, "elem_power": {},
		"on_hit_status": "", "on_hit_chance": 0.0, "on_hit_effects": [],
	}
	for rid in runes_list:
		var r: Dictionary = DataRegistry.runes.get(rid, {})
		var pe: Dictionary = r.get("passive_effects", {})
		if pe.has("on_hit_status"):
			var ohs: String = str(pe.get("on_hit_status", "")).strip_edges().to_lower()
			if ohs != "":
				(p["on_hit_effects"] as Array).append({
					"status": ohs,
					"chance": float(pe.get("on_hit_chance", 0.2)),
				})
		for k in pe.keys():
			var v = pe[k]
			var ks: String = str(k)
			if ks in ["atk_pct", "def_pct", "mag_pct", "spd_pct", "crit_rate_bonus", "crit_damage_bonus",
					"lifesteal_pct", "hp_regen_pct", "evasion_pct", "accuracy_bonus", "heal_power_pct",
					"atk_ramp_per_turn", "atk_ramp_cap", "auto_heal_threshold", "on_hit_chance",
					"awakened_atk_pct", "awakened_spd_pct", "guard_mitigation_bonus", "weapon_bonus_pct",
					"status_resist", "poison_resist", "death_resist"]:
				p[ks] = float(p[ks]) + float(v)
			elif ks in ["atk_flat", "def_flat", "hp_flat", "spd_flat", "mdef_flat", "luck_flat", "extra_attacks", "auto_heal_amount"]:
				p[ks] = int(p[ks]) + int(v)
			elif ks in ["crit_rate_mult", "damage_taken_mult", "counter_rate_mult", "counter_damage_mult", "potch_mult", "xp_mult"]:
				p[ks] = float(p[ks]) * float(v)
			elif ks in ["permanent_berserk", "unbreakable_will", "awaken_on_hit", "chain_ally_turns"]:
				p[ks] = bool(p[ks]) or bool(v)
			elif ks == "on_hit_status":
				p[ks] = str(v)
			elif ks == "weapon_element":
				var wel: String = str(v).strip_edges().to_lower()
				if wel != "":
					p["weapon_element"] = wel
			elif ks == "status_immunities":
				if typeof(v) == TYPE_ARRAY:
					var imm_arr: Array = p["status_immunities"] as Array
					for imm_v in (v as Array):
						var imm_s: String = str(imm_v).strip_edges().to_lower()
						if imm_s != "" and not imm_arr.has(imm_s):
							imm_arr.append(imm_s)
			elif ks.ends_with("_resist"):
				var el: String = ks.replace("_resist", "")
				p["elem_resist"][el] = float(p["elem_resist"].get(el, 0.0)) + float(v)
			elif ks.ends_with("_power_pct"):
				var el: String = ks.replace("_power_pct", "")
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
	# Merge elemental / status resistances from equipped armors, helms, shields, and accessories
	var equip_v: Variant = st.get("equipment", {})
	if typeof(equip_v) == TYPE_DICTIONARY:
		for iid_v in (equip_v as Dictionary).values():
			var iid: String = str(iid_v).strip_edges()
			if iid == "" or not DataRegistry.items.has(iid):
				continue
			var it_v: Variant = DataRegistry.items.get(iid, {})
			if typeof(it_v) != TYPE_DICTIONARY:
				continue
			var it_stats_v: Variant = (it_v as Dictionary).get("stats", {})
			if typeof(it_stats_v) != TYPE_DICTIONARY:
				continue
			var res_v: Variant = (it_stats_v as Dictionary).get("resist", {})
			if typeof(res_v) == TYPE_DICTIONARY:
				for el_k in (res_v as Dictionary).keys():
					var el_s: String = str(el_k).strip_edges().to_lower()
					var rval: float = float((res_v as Dictionary)[el_k])
					if el_s == "poison":
						passives["poison_resist"] = float(passives.get("poison_resist", 0.0)) + rval
					elif el_s == "death":
						passives["death_resist"] = float(passives.get("death_resist", 0.0)) + rval
					elif el_s == "status":
						passives["status_resist"] = float(passives.get("status_resist", 0.0)) + rval
					elif el_s != "":
						passives["elem_resist"][el_s] = float(passives["elem_resist"].get(el_s, 0.0)) + rval

	var max_hp: int = maxi(1, int(calc["max_hp"]) + int(passives["hp_flat"]))
	var str_v: int = maxi(1, int(round((float(calc["str"]) + float(passives["atk_flat"])) * (1.0 + float(passives["atk_pct"])))))
	var def_v: int = maxi(1, int(round((float(calc["def"]) + float(passives["def_flat"])) * (1.0 + float(passives["def_pct"])))))
	var mag_v: int = maxi(1, int(round(float(calc["mag"]) * (1.0 + float(passives["mag_pct"])))))
	var mdef_v: int = maxi(1, int(calc["mdef"]) + int(passives["mdef_flat"]))
	var spd_v: int = maxi(1, int(round((float(calc["spd"]) + float(passives["spd_flat"])) * (1.0 + float(passives["spd_pct"])))))
	var init_statuses: Dictionary = {}
	var starts_slumbering: bool = bool(passives.get("awaken_on_hit", false))
	if starts_slumbering:
		init_statuses["sleep"] = 99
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
		"str": str_v,
		"def": def_v,
		"mag": mag_v,
		"mdef": mdef_v,
		"spd": spd_v,
		"base_str": str_v,
		"base_def": def_v,
		"base_mag": mag_v,
		"base_mdef": mdef_v,
		"base_spd": spd_v,
		"last_str": str_v,
		"last_def": def_v,
		"last_mag": mag_v,
		"last_mdef": mdef_v,
		"last_spd": spd_v,
		"applied_str_mult": 1.0,
		"applied_def_mult": 1.0,
		"applied_mag_mult": 1.0,
		"applied_mdef_mult": 1.0,
		"applied_spd_mult": 1.0,
		"stat_mods": {},
		"phase_atk_mult": 1.0,
		"phase_def_mult": 1.0,
		"skl": int(calc["skl"]),
		"lck": int(calc["lck"]) + int(passives["luck_flat"]),
		"runes": runes_list,
		"passives": passives,
		"shield_hp": 0,
		"invuln_hits": 0,
		"ramp_bonus": 0.0,
		"slumbering": starts_slumbering,
		"awakened": false,
		"will_used": false,
		"statuses": init_statuses,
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
	var def_v: int = int(st.get("def", 8))
	var mdef_v: int = int(st.get("mdef", 8))
	var spd_v: int = int(st.get("spd", 10))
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
		"def": def_v,
		"mag": scaled_mag,
		"mdef": mdef_v,
		"spd": spd_v,
		"base_str": scaled_str,
		"base_def": def_v,
		"base_mag": scaled_mag,
		"base_mdef": mdef_v,
		"base_spd": spd_v,
		"last_str": scaled_str,
		"last_def": def_v,
		"last_mag": scaled_mag,
		"last_mdef": mdef_v,
		"last_spd": spd_v,
		"applied_str_mult": 1.0,
		"applied_def_mult": 1.0,
		"applied_mag_mult": 1.0,
		"applied_mdef_mult": 1.0,
		"applied_spd_mult": 1.0,
		"stat_mods": {},
		"phase_atk_mult": 1.0,
		"phase_def_mult": 1.0,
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
		"charged_skill_element": "",
		"charged_warning": "",
		"passives": {},
		"shield_hp": 0,
		"invuln_hits": 0,
		"ramp_bonus": 0.0,
		"slumbering": false,
		"awakened": false,
		"will_used": false,
		"statuses": {},
		"defending": false,
		"alive": true,
	}


func _recompute_combatant_stats(c: Dictionary) -> void:
	var stat_keys: Array[String] = ["str", "def", "mag", "mdef", "spd"]
	for sk in stat_keys:
		var base_k: String = "base_" + sk
		var last_k: String = "last_" + sk
		var app_k: String = "applied_" + sk + "_mult"
		var cur_v: int = int(c.get(sk, 1))
		if not c.has(base_k):
			c[base_k] = cur_v
			c[last_k] = cur_v
			c[app_k] = 1.0
		elif cur_v != int(c.get(last_k, cur_v)):
			var prev_m: float = maxf(0.1, float(c.get(app_k, 1.0)))
			c[base_k] = int(round(float(cur_v) / prev_m))

	var mods_v: Variant = c.get("stat_mods", {})
	var mods: Dictionary = mods_v as Dictionary if typeof(mods_v) == TYPE_DICTIONARY else {}
	var p_v: Variant = c.get("passives", {})
	var p: Dictionary = p_v as Dictionary if typeof(p_v) == TYPE_DICTIONARY else {}
	var ph_atk: float = maxf(0.25, float(c.get("phase_atk_mult", 1.0)))
	var ph_def: float = maxf(0.25, float(c.get("phase_def_mult", 1.0)))
	var awk_atk: float = (1.0 + float(p.get("awakened_atk_pct", 0.0))) if bool(c.get("awakened", false)) else 1.0
	var awk_spd: float = (1.0 + float(p.get("awakened_spd_pct", 0.0))) if bool(c.get("awakened", false)) else 1.0

	var str_mult: float = maxf(0.25, ph_atk * awk_atk * (1.0 + float(mods.get("atk_up", 0.0)) - float(mods.get("atk_down", 0.0))))
	var def_mult: float = maxf(0.25, ph_def * (1.0 + float(mods.get("def_up", 0.0)) - float(mods.get("def_down", 0.0))))
	var mag_mult: float = maxf(0.25, ph_atk * (1.0 + float(mods.get("mag_up", 0.0))))
	var mdef_mult: float = maxf(0.25, 1.0 + float(mods.get("mdef_up", 0.0)) - float(mods.get("mdef_down", 0.0)))
	var spd_mult: float = maxf(0.25, awk_spd * (1.0 + float(mods.get("spd_up", 0.0)) - float(mods.get("spd_down", 0.0))))

	var mults: Dictionary = {
		"str": str_mult,
		"def": def_mult,
		"mag": mag_mult,
		"mdef": mdef_mult,
		"spd": spd_mult,
	}
	for sk in stat_keys:
		var bval: int = int(c.get("base_" + sk, 1))
		var mval: float = float(mults[sk])
		var new_v: int = 0 if bval <= 0 else maxi(1, int(round(float(bval) * mval)))
		c[sk] = new_v
		c["last_" + sk] = new_v
		c["applied_" + sk + "_mult"] = mval


func _apply_stat_mod(target: Dictionary, mod_key: String, pct: float, duration: int) -> void:
	if not target.has("stat_mods") or typeof(target["stat_mods"]) != TYPE_DICTIONARY:
		target["stat_mods"] = {}
	var mods: Dictionary = target["stat_mods"] as Dictionary
	var clean_pct: float = absf(pct)
	if clean_pct <= 0.0:
		clean_pct = 0.20
	mods[mod_key] = maxf(float(mods.get(mod_key, 0.0)), clean_pct)
	var statuses: Dictionary = target.get("statuses", {})
	statuses[mod_key] = maxi(int(statuses.get(mod_key, 0)), maxi(1, duration))
	target["statuses"] = statuses
	_recompute_combatant_stats(target)


func _cleanse_negative_statuses(target: Dictionary) -> void:
	var statuses: Dictionary = target.get("statuses", {})
	var mods_v: Variant = target.get("stat_mods", {})
	var mods: Dictionary = mods_v as Dictionary if typeof(mods_v) == TYPE_DICTIONARY else {}
	var neg_keys: Array[String] = [
		"poison", "burn", "stun", "unbalanced", "sleep", "silence",
		"blind", "confuse", "atk_down", "def_down", "mdef_down", "spd_down",
	]
	var mod_changed: bool = false
	for nk in neg_keys:
		if statuses.has(nk):
			statuses.erase(nk)
		if mods.has(nk):
			mods.erase(nk)
			mod_changed = true
	if bool(target.get("slumbering", false)):
		target["slumbering"] = false
	if mod_changed:
		_recompute_combatant_stats(target)


func _try_apply_status(target: Dictionary, status_key: String, duration: int, chance: float) -> bool:
	if not bool(target.get("alive", false)):
		return false
	var st: String = status_key.strip_edges().to_lower()
	if st == "" or chance <= 0.0:
		return false
	if bool(target.get("is_boss", false)) and st in ["stun", "sleep", "confuse", "instant_ko", "banish"]:
		return false
	var imm_v: Variant = target.get("immunities", [])
	if typeof(imm_v) == TYPE_ARRAY and (imm_v as Array).has(st):
		return false
	var tp_v: Variant = target.get("passives", {})
	var tp: Dictionary = tp_v as Dictionary if typeof(tp_v) == TYPE_DICTIONARY else {}
	var stimm_v: Variant = tp.get("status_immunities", [])
	if typeof(stimm_v) == TYPE_ARRAY and (stimm_v as Array).has(st):
		return false
	var eff_chance: float = chance * maxf(0.0, 1.0 - clampf(float(tp.get("status_resist", 0.0)), 0.0, 1.0))
	if st == "poison":
		var p_res: float = float(tp.get("poison_resist", 0.0)) + float(tp.get("elem_resist", {}).get("poison", 0.0))
		eff_chance *= maxf(0.0, 1.0 - clampf(p_res, 0.0, 1.0))
	elif st == "instant_ko" or st == "death":
		var d_res: float = float(tp.get("death_resist", 0.0)) + float(tp.get("elem_resist", {}).get("death", 0.0))
		eff_chance *= maxf(0.0, 1.0 - clampf(d_res, 0.0, 1.0))
	if eff_chance <= 0.0 or rng.randf() >= eff_chance:
		return false
	var statuses: Dictionary = target.get("statuses", {})
	var was_present: bool = statuses.has(st)
	statuses[st] = maxi(int(statuses.get(st, 0)), maxi(1, duration))
	target["statuses"] = statuses
	if not was_present:
		if not target.has("_fresh_statuses") or typeof(target["_fresh_statuses"]) != TYPE_DICTIONARY:
			target["_fresh_statuses"] = {}
		(target["_fresh_statuses"] as Dictionary)[st] = true
	return true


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
	if statuses.has("blind") and not seen.has("BLD"):
		badges.append({"label": "BLD", "color": Color(0.68, 0.66, 0.78, 1.0), "turns": maxi(1, int(statuses.get("blind", 1)))})
	if statuses.has("confuse") and not seen.has("CNF"):
		badges.append({"label": "CNF", "color": Color(0.94, 0.44, 0.84, 1.0), "turns": maxi(1, int(statuses.get("confuse", 1)))})
	if statuses.has("spd_up") and not seen.has("SPD+"):
		badges.append({"label": "SPD+", "color": Color(0.42, 0.90, 0.96, 1.0), "turns": maxi(1, int(statuses.get("spd_up", 1)))})
	if statuses.has("spd_down") and not seen.has("SPD-"):
		badges.append({"label": "SPD-", "color": Color(0.92, 0.56, 0.44, 1.0), "turns": maxi(1, int(statuses.get("spd_down", 1)))})
	if statuses.has("taunt") and not seen.has("TAUNT"):
		badges.append({"label": "TAUNT", "color": Color(1.0, 0.78, 0.30, 1.0), "turns": maxi(1, int(statuses.get("taunt", 1)))})
	if statuses.has("counter_barrier") and not seen.has("CNTR"):
		badges.append({"label": "CNTR", "color": Color(0.96, 0.72, 0.28, 1.0), "turns": maxi(1, int(statuses.get("counter_barrier", 1)))})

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
		if a.get("alive", false) and not a["statuses"].has("unbalanced") and not a["statuses"].has("stun") and not a["statuses"].has("sleep"):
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
	var low_allies: Array[Dictionary] = []
	for a in allies:
		if bool(a.get("alive", false)) and float(int(a.get("hp", 0))) / maxf(1.0, float(int(a.get("max_hp", 1)))) < 0.45:
			low_allies.append(a)
	low_allies.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: float = float(int(x.get("hp", 0))) / maxf(1.0, float(int(x.get("max_hp", 1))))
		var ry: float = float(int(y.get("hp", 0))) / maxf(1.0, float(int(y.get("max_hp", 1))))
		return rx < ry
	)
	var boss_charging: bool = _is_any_boss_charging(alive_enemies)
	var heals_queued: int = 0
	var max_heals: int = maxi(2, low_allies.size()) if not low_allies.is_empty() else 0
	for a in allies:
		if not bool(a.get("alive", false)):
			continue
		if not low_allies.is_empty() and heals_queued < max_heals:
			var heal_sp: Dictionary = _find_heal_spell(a)
			if not heal_sp.is_empty():
				var heal_tgt: Dictionary = low_allies[heals_queued % low_allies.size()]
				cmds.append({"actor_uid": str(a["uid"]), "type": "rune", "spell": heal_sp, "target_uid": str(heal_tgt["uid"])})
				heals_queued += 1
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
	var wounded_allies: Array[Dictionary] = []
	var most_wounded: Dictionary = {}
	var lowest_ratio: float = 0.75
	var ailment_allies: Array[Dictionary] = []

	for a in allies:
		if not bool(a.get("alive", false)):
			downed_allies.append(a)
			continue
		var ratio: float = float(int(a.get("hp", 0))) / maxf(1.0, float(int(a.get("max_hp", 1))))
		if ratio < 0.75:
			wounded_allies.append(a)
			if ratio < lowest_ratio:
				lowest_ratio = ratio
				most_wounded = a
		if _has_negative_ailment(a):
			ailment_allies.append(a)

	wounded_allies.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var rx: float = float(int(x.get("hp", 0))) / maxf(1.0, float(int(x.get("max_hp", 1))))
		var ry: float = float(int(y.get("hp", 0))) / maxf(1.0, float(int(y.get("max_hp", 1))))
		return rx < ry
	)
	var wounded_count: int = wounded_allies.size()

	var revive_idx: int = 0
	var heals_queued: int = 0
	var max_heals: int = mini(2, wounded_count) if wounded_count > 0 else 0
	var healed_uids: Dictionary = {}
	var shields_queued: int = 0
	var cleansed_uids: Dictionary = {}
	var attacks_queued: int = 0

	for a in allies:
		if not bool(a.get("alive", false)):
			continue
		var uid: String = str(a["uid"])

		# 1. Revive downed allies first (if an all_allies revive is cast, mark all downed covered)
		if revive_idx < downed_allies.size():
			var rev_sp: Dictionary = _find_revive_spell(a)
			if not rev_sp.is_empty():
				var downed_tgt: Dictionary = downed_allies[revive_idx]
				var rev_tmode: String = str(rev_sp.get("target", ""))
				var rev_uid: String = "" if rev_tmode == "all_allies" else str(downed_tgt["uid"])
				cmds.append({"actor_uid": uid, "type": "rune", "spell": rev_sp, "target_uid": rev_uid})
				if rev_tmode == "all_allies":
					revive_idx = downed_allies.size()
				else:
					revive_idx += 1
				continue

		# 2. Heal / cleanse / shield / regen without piling all healers onto one target
		var next_wounded: Dictionary = {}
		for wa in wounded_allies:
			if not healed_uids.has(str(wa["uid"])):
				next_wounded = wa
				break
		if next_wounded.is_empty() and heals_queued < max_heals and not most_wounded.is_empty():
			next_wounded = most_wounded

		var next_ailment: Dictionary = {}
		for aa in ailment_allies:
			if not cleansed_uids.has(str(aa["uid"])):
				next_ailment = aa
				break

		var want_heal_or_shield: bool = (heals_queued < max_heals or shields_queued < 1) and not most_wounded.is_empty()
		var want_cleanse: bool = not next_ailment.is_empty()
		if want_heal_or_shield or want_cleanse:
			var eff_wounded_cnt: int = wounded_count if heals_queued < max_heals else 0
			var sup_target_ref: Dictionary = next_wounded if not next_wounded.is_empty() else most_wounded
			var sup_sp: Dictionary = _find_heal_first_support_spell(a, eff_wounded_cnt, want_cleanse, sup_target_ref, shields_queued < 1 and wounded_count > 0)
			if not sup_sp.is_empty():
				var sup_eff: String = str(sup_sp.get("effect", ""))
				var sup_tmode: String = str(sup_sp.get("target", ""))
				var is_sup_heal: bool = sup_eff.contains("heal") or sup_eff.contains("full_heal")
				var is_sup_cleanse: bool = sup_eff.contains("cleanse")
				var is_sup_shield: bool = sup_eff.contains("shield") or sup_eff.contains("barrier") or sup_eff == "invulnerable_one_hit" or sup_eff == "buff_def" or sup_eff == "taunt_and_def_up"
				var sup_uid: String = ""
				if sup_tmode == "self":
					sup_uid = uid
				elif sup_tmode == "all_allies":
					sup_uid = ""
				elif sup_tmode in ["all_enemies", "all", "row_enemy", "single_enemy"]:
					sup_uid = str(alive_enemies[0]["uid"])
				elif is_sup_cleanse and not next_ailment.is_empty() and (not is_sup_heal or next_wounded.is_empty()):
					sup_uid = str(next_ailment["uid"])
				elif not next_wounded.is_empty():
					sup_uid = str(next_wounded["uid"])
				elif not next_ailment.is_empty():
					sup_uid = str(next_ailment["uid"])
				else:
					sup_uid = str(most_wounded["uid"])

				cmds.append({"actor_uid": uid, "type": "rune", "spell": sup_sp, "target_uid": sup_uid})
				if is_sup_heal:
					heals_queued += 1
					if sup_uid != "":
						healed_uids[sup_uid] = true
				if is_sup_shield:
					shields_queued += 1
				if is_sup_cleanse:
					if sup_tmode == "all_allies":
						for aa in ailment_allies:
							cleansed_uids[str(aa["uid"])] = true
					elif sup_uid != "":
						cleansed_uids[sup_uid] = true
				continue

		# 3. Guard telegraphed boss ultimates
		if boss_charging:
			cmds.append({"actor_uid": uid, "type": "defend"})
			continue

		var own_ratio: float = float(int(a.get("hp", 0))) / maxf(1.0, float(int(a.get("max_hp", 1))))
		var row_name: String = str(a.get("row", "front"))
		var target: Dictionary = _pick_first_melee_target(a, alive_enemies)

		# 4. Defend critically wounded back-row casters (< 45% HP)
		if row_name == "back" and own_ratio < 0.45:
			cmds.append({"actor_uid": uid, "type": "defend"})
			continue

		# 5. Front-row fighters defend only when personally low (< 45% HP) or counter-tanking while another ally attacks
		if row_name == "front":
			var p_v: Variant = a.get("passives", {})
			var p: Dictionary = p_v as Dictionary if typeof(p_v) == TYPE_DICTIONARY else {}
			var has_counter: bool = float(p.get("counter_rate_mult", 1.0)) > 1.0
			if (own_ratio < 0.45 or (has_counter and attacks_queued > 0)) and (attacks_queued > 0 or target.is_empty()):
				cmds.append({"actor_uid": uid, "type": "defend"})
				continue

		if not target.is_empty():
			cmds.append({"actor_uid": uid, "type": "attack", "target_uid": str(target["uid"])})
			attacks_queued += 1
		else:
			var dmg_sp: Dictionary = _find_damage_spell(a)
			if not dmg_sp.is_empty() and attacks_queued == 0:
				cmds.append({"actor_uid": uid, "type": "rune", "spell": dmg_sp, "target_uid": str(alive_enemies[0]["uid"])})
				attacks_queued += 1
			else:
				cmds.append({"actor_uid": uid, "type": "defend"})

	return cmds


func _has_negative_ailment(unit: Dictionary) -> bool:
	var st_v: Variant = unit.get("statuses", {})
	if typeof(st_v) != TYPE_DICTIONARY:
		return false
	var st: Dictionary = st_v as Dictionary
	for k in ["poison", "burn", "stun", "unbalanced", "silence", "sleep", "blind", "confuse", "atk_down", "def_down", "mdef_down", "spd_down"]:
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
	var ramp_mult: float = 1.0 + float(actor.get("ramp_bonus", 0.0))
	var wpn_bonus: float = 1.0 + float(p.get("weapon_bonus_pct", 0.0))
	var per_hit: float = maxf(1.0, (float(int(actor.get("str", 10))) * 1.65 - float(int(target.get("def", 8))) * 0.72) * ramp_mult * wpn_bonus)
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


func _find_heal_first_support_spell(ally: Dictionary, wounded_count: int, needs_cleanse: bool, target_ally: Dictionary, allow_shield: bool = true) -> Dictionary:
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
		if is_shield and allow_shield and not tgt_st.has("shield") and not tgt_st.has("aegis"):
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
		if bool(sp.get("can_cast", false)) and not eff.contains("self_heal") and not eff.contains("revive") and eff.contains("heal"):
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
		c["_fresh_statuses"] = {}
		var p: Dictionary = c.get("passives", {})
		if float(p.get("atk_ramp_per_turn", 0.0)) > 0.0:
			c["ramp_bonus"] = minf(float(p.get("atk_ramp_cap", 0.5)), float(c["ramp_bonus"]) + float(p["atk_ramp_per_turn"]))

	# Pre-collect Unite participants so faster partners never take a separate action before the Unite resolves
	var unite_partner_uids: Dictionary = {}
	for cmd_v in player_commands:
		if typeof(cmd_v) != TYPE_DICTIONARY:
			continue
		var ucmd: Dictionary = cmd_v as Dictionary
		if str(ucmd.get("type", "")) != "unite":
			continue
		var lead_uid: String = str(ucmd.get("actor_uid", ""))
		var u_v: Variant = ucmd.get("unite", {})
		if typeof(u_v) == TYPE_DICTIONARY:
			var u_reqs: Variant = (u_v as Dictionary).get("required_stars", [])
			if typeof(u_reqs) == TYPE_ARRAY:
				for req_id in (u_reqs as Array):
					var req_s: String = str(req_id)
					for a in allies:
						if str(a.get("id", "")) == req_s and str(a.get("uid", "")) != lead_uid:
							unite_partner_uids[str(a["uid"])] = true

	var all_cmds: Array[Dictionary] = []
	for cmd_v in player_commands:
		if typeof(cmd_v) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = cmd_v as Dictionary
		var actor_uid: String = str(cmd.get("actor_uid", ""))
		if str(cmd.get("type", "")) != "unite" and unite_partner_uids.has(actor_uid):
			continue
		var actor := _find_by_uid(actor_uid)
		if actor.is_empty() or not actor["alive"]:
			continue
		all_cmds.append(cmd)
	for e in enemies:
		if e["alive"]:
			all_cmds.append(_build_enemy_ai_cmd(e))

	all_cmds.sort_custom(func(a, b):
		var ca := _find_by_uid(str(a.get("actor_uid", "")))
		var cb := _find_by_uid(str(b.get("actor_uid", "")))
		var sp_a_v: Variant = a.get("spell", {})
		var sp_b_v: Variant = b.get("spell", {})
		var prio_a: int = int((sp_a_v as Dictionary).get("priority", 0)) if typeof(sp_a_v) == TYPE_DICTIONARY else 0
		var prio_b: int = int((sp_b_v as Dictionary).get("priority", 0)) if typeof(sp_b_v) == TYPE_DICTIONARY else 0
		var sa := int(ca.get("spd", 10)) + (500 if a.get("type") == "defend" else 0) + prio_a * 200
		var sb := int(cb.get("spd", 10)) + (500 if b.get("type") == "defend" else 0) + prio_b * 200
		return sa > sb
	)

	# Spark Rune (chain_ally_turns): when an active ally with chain_ally_turns acts, pull remaining non-defending allies right behind them
	var spark_idx: int = -1
	for ci in range(all_cmds.size()):
		var c_cmd: Dictionary = all_cmds[ci]
		if str(c_cmd.get("type", "")) == "defend":
			continue
		var c_act := _find_by_uid(str(c_cmd.get("actor_uid", "")))
		if c_act.is_empty() or not bool(c_act.get("alive", false)) or str(c_act.get("side", "")) != "ally":
			continue
		var c_st: Dictionary = c_act.get("statuses", {})
		if c_st.has("stun") or c_st.has("unbalanced") or c_st.has("sleep"):
			continue
		var c_p: Dictionary = c_act.get("passives", {})
		if bool(c_p.get("chain_ally_turns", false)):
			spark_idx = ci
			break
	if spark_idx >= 0 and spark_idx + 1 < all_cmds.size():
		var head: Array[Dictionary] = []
		var chained_allies: Array[Dictionary] = []
		var rest: Array[Dictionary] = []
		for ci in range(all_cmds.size()):
			var c_cmd: Dictionary = all_cmds[ci]
			if ci <= spark_idx:
				head.append(c_cmd)
			else:
				var c_act := _find_by_uid(str(c_cmd.get("actor_uid", "")))
				if not c_act.is_empty() and str(c_act.get("side", "")) == "ally" and str(c_cmd.get("type", "")) != "defend":
					chained_allies.append(c_cmd)
				else:
					rest.append(c_cmd)
		if not chained_allies.is_empty():
			var reordered: Array[Dictionary] = []
			reordered.append_array(head)
			reordered.append_array(chained_allies)
			reordered.append_array(rest)
			all_cmds = reordered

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
		if actor["statuses"].has("sleep"):
			if bool(actor.get("slumbering", false)):
				events.append({"type": "status_skip", "actor": actor["name"], "text": "%s slumbers deeply, awaiting a blow to awaken!" % actor["name"]})
			else:
				var slp_rem: int = int(actor["statuses"].get("sleep", 1)) - 1
				if slp_rem <= 0:
					actor["statuses"].erase("sleep")
					events.append({"type": "status_skip", "actor": actor["name"], "text": "%s is asleep and wakes up!" % actor["name"]})
				else:
					actor["statuses"]["sleep"] = slp_rem
					events.append({"type": "status_skip", "actor": actor["name"], "text": "%s is fast asleep!" % actor["name"]})
			continue

		if actor["statuses"].has("confuse") and rng.randf() < 0.50:
			var own_pool: Array[Dictionary] = _get_alive(allies if str(actor.get("side", "")) == "ally" else enemies)
			var other_own: Array[Dictionary] = []
			for ou in own_pool:
				if str(ou.get("uid", "")) != uid:
					other_own.append(ou)
			if not other_own.is_empty():
				var conf_tgt: Dictionary = other_own[rng.randi() % other_own.size()]
				events.append({"type": "status_skip", "actor": actor["name"], "text": "%s is confused and lashes out at %s!" % [actor["name"], conf_tgt["name"]]})
				events.append_array(_perform_physical_attack(actor, conf_tgt))
			else:
				events.append({"type": "status_skip", "actor": actor["name"], "text": "%s stumbles in confusion!" % actor["name"]})
			already_acted[uid] = true
			_check_boss_phase_transitions(events)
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
				if fled:
					break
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
			var rh: int = maxi(1, int(float(c["max_hp"]) * regen_pct))
			var actual_rh: int = mini(int(c["max_hp"]) - int(c["hp"]), rh)
			c["hp"] = mini(int(c["max_hp"]), int(c["hp"]) + rh)
			if actual_rh > 0:
				events.append({"type": "heal", "target": c["name"], "target_uid": c["uid"], "amount": actual_rh, "text": "%s regenerates %d HP." % [c["name"], actual_rh]})
		var ah_thr: float = float(p.get("auto_heal_threshold", 0.0))
		if ah_thr > 0.0 and float(c["hp"]) / max(1.0, float(c["max_hp"])) < ah_thr:
			var ah: int = max(15, int(p.get("auto_heal_amount", 40)))
			c["hp"] = min(int(c["max_hp"]), int(c["hp"]) + ah)
			events.append({"type": "heal", "target": c["name"], "target_uid": c["uid"], "amount": ah, "text": "%s's Medicine Rune restores %d HP!" % [c["name"], ah]})
		var fresh_st_v: Variant = c.get("_fresh_statuses", {})
		var fresh_st: Dictionary = fresh_st_v as Dictionary if typeof(fresh_st_v) == TYPE_DICTIONARY else {}
		if c["alive"] and c["statuses"].has("poison") and not fresh_st.has("poison"):
			var p_res: float = clampf(float(p.get("poison_resist", 0.0)) + float(p.get("elem_resist", {}).get("poison", 0.0)), 0.0, 1.0)
			if p_res < 1.0:
				var p_dmg: int = maxi(1, int(round(float(c["max_hp"]) * 0.07 * (1.0 - p_res))))
				if bool(c.get("is_boss", false)):
					p_dmg = mini(p_dmg, 350)
				_apply_damage(c, p_dmg, events)
				events.append({"type": "dot", "target": c["name"], "target_uid": c["uid"], "amount": p_dmg, "text": "%s suffers %d poison damage." % [c["name"], p_dmg]})
		if c["alive"] and c["statuses"].has("burn") and not fresh_st.has("burn"):
			var b_dmg: int = maxi(1, int(float(c["max_hp"]) * 0.07))
			if bool(c.get("is_boss", false)):
				b_dmg = mini(b_dmg, 350)
			_apply_damage(c, b_dmg, events)
			events.append({"type": "dot", "target": c["name"], "target_uid": c["uid"], "amount": b_dmg, "text": "%s suffers %d burn damage." % [c["name"], b_dmg]})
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
	# Note: rune_fury's +50% ATK is already applied in _build_ally_combatant via atk_pct (no double-dip).
	var atk_mult: float = (1.0 + float(actor.get("ramp_bonus", 0.0))) * (1.0 + float(p.get("weapon_bonus_pct", 0.0)))

	var atk_elem: String = str(p.get("weapon_element", "")).strip_edges().to_lower()
	if atk_elem == "" and str(actor.get("side", "")) == "ally":
		atk_elem = _get_weapon_temper_element(str(actor.get("id", "")))
	if atk_elem == "":
		atk_elem = "physical"

	var is_blind: bool = actor.get("statuses", {}).has("blind")
	var t_evasion_buff: float = float(target.get("stat_mods", {}).get("evasion_up", 0.0))

	for _h in range(hits):
		if not target["alive"]:
			break
		var hit_floor: float = 0.20 if is_blind else 0.45
		var blind_pen: float = 0.35 if is_blind else 0.0
		var hit_chance := clampf(
			0.88 + float(p.get("accuracy_bonus", 0.0)) - float(tp.get("evasion_pct", 0.0)) - t_evasion_buff - blind_pen + float(actor["skl"] - target["spd"]) * 0.007,
			hit_floor,
			0.99
		)
		if rng.randf() > hit_chance:
			evs.append({"type": "miss", "actor": actor["name"], "target": target["name"], "target_uid": target["uid"], "text": "%s's strike misses %s!" % [actor["name"], target["name"]]})
			continue
		var crit_base: float = 0.08 + float(actor["lck"] + actor["skl"]) * 0.0035 + float(p.get("crit_rate_bonus", 0.0))
		var crit_chance := clampf(crit_base * float(p.get("crit_rate_mult", 1.0)), 0.05, 0.72)
		var is_crit := rng.randf() < crit_chance
		var raw: float = (float(actor["str"]) * 1.65 - float(target["def"]) * 0.72) * atk_mult
		raw = maxf(1.0, raw)
		raw *= rng.randf_range(0.92, 1.08)

		# Effective weapon element (rune weapon_element OR weapon temper OR physical) affinity & resistances
		var elem_mult: float = 1.0
		if atk_elem != "physical":
			elem_mult += float(p.get("elem_power", {}).get(atk_elem, 0.0))
		var affinity_hit: String = "neutral"
		var tw_v: Variant = target.get("weaknesses", [])
		var tr_v: Variant = target.get("resistances", [])
		if typeof(tw_v) == TYPE_ARRAY and (tw_v as Array).has(atk_elem):
			elem_mult *= 1.45
			affinity_hit = "weak"
		elif typeof(tr_v) == TYPE_ARRAY and (tr_v as Array).has(atk_elem):
			elem_mult *= 0.60
			affinity_hit = "resist"
		var t_elem_res: float = float(tp.get("elem_resist", {}).get(atk_elem, 0.0))
		if t_elem_res > 0.0:
			elem_mult *= maxf(0.25, 1.0 - t_elem_res)
		raw *= elem_mult

		if is_crit:
			raw *= (1.55 + float(p.get("crit_damage_bonus", 0.0)))
		if target.get("defending", false):
			var guard_mult: float = maxf(0.25, 0.45 - float(tp.get("guard_mitigation_bonus", 0.0)))
			raw *= guard_mult
		if target.get("statuses", {}).has("unbalanced"):
			raw *= 1.25
		raw *= float(tp.get("damage_taken_mult", 1.0))
		var dmg: int = max(1, int(round(raw)))
		_apply_damage(target, dmg, evs)
		if str(actor.get("side", "")) == "ally" and str(target.get("side", "")) == "enemy":
			var target_eid: String = str(target.get("id", ""))
			if atk_elem != "physical":
				record_discovered_affinity(target_eid, atk_elem)
			elif (typeof(tw_v) == TYPE_ARRAY and (tw_v as Array).has("physical")) or (typeof(tr_v) == TYPE_ARRAY and (tr_v as Array).has("physical")):
				record_discovered_affinity(target_eid, "physical")
		evs.append({
			"type": "crit" if is_crit else "attack",
			"element": atk_elem,
			"affinity_hit": affinity_hit,
			"actor": actor["name"], "actor_uid": actor["uid"],
			"target": target["name"], "target_uid": target["uid"],
			"amount": dmg,
			"text": "%s %s %s for %d damage!" % [actor["name"], "CRITICALLY strikes" if is_crit else "attacks", target["name"], dmg],
		})
		var ls_pct: float = float(p.get("lifesteal_pct", 0.0))
		if ls_pct > 0.0 or actor.get("runes", []).has("rune_drain"):
			var drain: int = max(1, int(float(dmg) * maxf(0.2, ls_pct)))
			actor["hp"] = min(int(actor["max_hp"]), int(actor["hp"]) + drain)
		if target["alive"]:
			var ohe_v: Variant = p.get("on_hit_effects", [])
			if typeof(ohe_v) == TYPE_ARRAY and not (ohe_v as Array).is_empty():
				for ohe_item in (ohe_v as Array):
					if typeof(ohe_item) == TYPE_DICTIONARY:
						var ohe_d: Dictionary = ohe_item as Dictionary
						var st_k: String = str(ohe_d.get("status", ""))
						var st_ch: float = float(ohe_d.get("chance", 0.2))
						var st_dur: int = 1 if st_k == "stun" else 3
						_try_apply_status(target, st_k, st_dur, st_ch)
			else:
				var on_hit_st: String = str(p.get("on_hit_status", ""))
				if on_hit_st != "":
					_try_apply_status(target, on_hit_st, 1 if on_hit_st == "stun" else 3, float(p.get("on_hit_chance", 0.2)))
		# Counter-attack check (Counter Rune OR Revenge of Earth counter_barrier)
		var has_counter_rune: bool = float(tp.get("counter_rate_mult", 1.0)) > 1.0
		var has_counter_barrier: bool = target.get("statuses", {}).has("counter_barrier")
		var counter_chance: float = 0.65 if has_counter_barrier else (0.28 if has_counter_rune else 0.0)
		if target["alive"] and counter_chance > 0.0 and rng.randf() < counter_chance:
			var cdmg: int = max(1, int(round(float(target["str"]) * 0.9 * float(tp.get("counter_damage_mult", 1.0)))))
			_apply_damage(actor, cdmg, evs)
			evs.append({"type": "attack", "actor": target["name"], "target": actor["name"], "target_uid": actor["uid"], "amount": cdmg,
				"text": "%s counters %s for %d damage!" % [target["name"], actor["name"], cdmg]})
	return evs


func _perform_rune_spell(actor: Dictionary, spell: Dictionary, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	if spell.is_empty() or (not spell.has("effect") and not spell.has("power") and not spell.has("name") and not spell.has("type")):
		evs.append({"type": "error", "text": "%s cannot invoke an unknown rune spell!" % str(actor.get("name", "Unit"))})
		return evs

	var sp_type: String = str(spell.get("type", "")).strip_edges().to_lower()
	var is_free_cast: bool = bool(spell.get("_free_cast", false))
	# Mid-round silence check (scrolls bypass silence; enemy physical skills bypass silence)
	if not is_free_cast and actor.get("statuses", {}).has("silence"):
		if str(actor.get("side", "")) == "ally" or sp_type != "physical":
			evs.append({"type": "status_skip", "actor": actor["name"], "text": "%s is silenced and cannot cast %s!" % [actor["name"], str(spell.get("name", "Rune"))]})
			return evs

	var tier_idx: int = clampi(int(spell.get("tier", 1)), 1, 4) - 1
	if actor["side"] == "ally" and not is_free_cast:
		var mp_arr: Array = actor.get("mp", [0, 0, 0, 0])
		if tier_idx >= mp_arr.size() or int(mp_arr[tier_idx]) <= 0:
			evs.append({"type": "error", "text": "%s has no Tier %d charges remaining!" % [actor["name"], tier_idx + 1]})
			return evs
		mp_arr[tier_idx] = int(mp_arr[tier_idx]) - 1

	var eff: String = str(spell.get("effect", "")).strip_edges()
	if eff == "":
		if sp_type == "heal":
			eff = "heal"
		elif sp_type == "buff":
			var bstat: String = str(spell.get("buff_stat", "def")).strip_edges().to_lower()
			match bstat:
				"atk", "str":
					eff = "buff_atk_up"
				"mdef":
					eff = "buff_mdef_up"
				"spd":
					eff = "buff_spd_up"
				"mag":
					eff = "buff_mag_up"
				"evasion":
					eff = "buff_evasion_up"
				"all":
					eff = "buff_all_stats_up"
				_:
					eff = "buff_def_up"
		else:
			eff = "damage"

	var target_mode: String = str(spell.get("target", ""))
	var power: float = float(spell.get("power", 40))
	var elem: String = str(spell.get("element", "neutral"))
	var enemy_group: Array[Dictionary] = enemies if actor["side"] == "ally" else allies
	var ally_group: Array[Dictionary] = allies if actor["side"] == "ally" else enemies
	var targets: Array[Dictionary] = []

	if target_mode == "self":
		targets = [actor]
	elif target_mode == "all_allies" or eff in ["heal_all", "buff_all", "full_heal_and_revive_all", "party_damage_shield", "party_magic_barrier", "counter_barrier"]:
		targets = ally_group.duplicate() if eff.contains("revive") else _get_alive(ally_group)
	elif target_mode == "single_ally" or eff in ["heal", "revive", "revive_and_heal", "heal_and_cleanse", "full_heal_and_regen"]:
		var t: Dictionary = _find_by_uid(target_uid)
		if t.is_empty() or str(t.get("side", "")) != str(actor.get("side", "")):
			var alive_same: Array[Dictionary] = _get_alive(ally_group)
			t = alive_same[0] if not alive_same.is_empty() else (ally_group[0] if not ally_group.is_empty() else {})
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
	var is_pure_support := (
		target_mode in ["single_ally", "all_allies", "self"]
		or sp_type in ["heal", "buff"]
		or eff.begins_with("heal")
		or eff.begins_with("full_heal")
		or eff.begins_with("revive")
		or eff.begins_with("buff")
		or eff.begins_with("party_")
		or eff in ["damage_shield", "invulnerable_one_hit", "counter_barrier", "taunt_and_def_up"]
	)

	var buff_pct_v: float = float(spell.get("buff_pct", 0.0))
	var buff_dur: int = maxi(1, int(spell.get("duration", 3)))
	var sp_name_str: String = str(spell.get("name", "Rune"))

	for t in targets:
		if is_pure_support:
			if eff.contains("revive") and not t["alive"]:
				t["alive"] = true
				var rev_pct: float = float(spell.get("hp_pct", 0.6))
				t["hp"] = max(1, int(round(float(t["max_hp"]) * rev_pct)))
			if eff.contains("full_heal"):
				t["hp"] = int(t["max_hp"])
				evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": int(t["max_hp"]),
					"text": "%s invokes %s — %s is fully restored!" % [actor["name"], sp_name_str, t["name"]]})
			elif eff.contains("heal"):
				var heal: int = max(15, int((power * 0.6 + float(actor["mag"]) * 1.45) * (1.0 + float(p.get("heal_power_pct", 0.0)))))
				t["hp"] = min(int(t["max_hp"]), int(t["hp"]) + heal)
				evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": heal,
					"text": "%s casts %s — %s recovers %d HP!" % [actor["name"], sp_name_str, t["name"], heal]})
			if eff.contains("cleanse"):
				_cleanse_negative_statuses(t)
			if eff.contains("regen"):
				t["statuses"]["regen"] = maxi(int(t["statuses"].get("regen", 0)), buff_dur)
			if eff == "counter_barrier":
				t["statuses"]["counter_barrier"] = maxi(int(t["statuses"].get("counter_barrier", 0)), buff_dur)
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"],
					"text": "%s raises a counter barrier around %s!" % [actor["name"], t["name"]]})
			if eff == "taunt_and_def_up":
				t["statuses"]["taunt"] = maxi(int(t["statuses"].get("taunt", 0)), buff_dur)
				_apply_stat_mod(t, "def_up", buff_pct_v if buff_pct_v > 0.0 else 0.50, buff_dur)
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"],
					"text": "%s raises %s — drawing enemy fire and fortifying defense!" % [actor["name"], sp_name_str]})
			else:
				if eff.contains("def_up") or eff.contains("all_stats_up") or eff == "buff_def":
					_apply_stat_mod(t, "def_up", buff_pct_v if buff_pct_v > 0.0 else 0.25, buff_dur)
					evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s fortifies %s's defense!" % [actor["name"], t["name"]]})
				if eff.contains("atk_up") or eff.contains("all_stats_up") or eff == "buff_all":
					_apply_stat_mod(t, "atk_up", buff_pct_v if buff_pct_v > 0.0 else 0.20, buff_dur)
					evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s empowers %s's attack!" % [actor["name"], t["name"]]})
				if eff.contains("mag_up") or eff.contains("all_stats_up"):
					_apply_stat_mod(t, "mag_up", buff_pct_v if buff_pct_v > 0.0 else 0.20, buff_dur)
					if not eff.contains("all_stats_up"):
						evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s empowers %s's magic!" % [actor["name"], t["name"]]})
				if eff.contains("mdef_up") or eff.contains("all_stats_up"):
					_apply_stat_mod(t, "mdef_up", buff_pct_v if buff_pct_v > 0.0 else 0.25, buff_dur)
					t["statuses"]["aegis"] = maxi(int(t["statuses"].get("aegis", 0)), buff_dur)
					evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s raises a magic ward on %s!" % [actor["name"], t["name"]]})
				if eff.contains("spd_up") or eff.contains("all_stats_up") or eff == "buff_spd_evasion":
					_apply_stat_mod(t, "spd_up", buff_pct_v if buff_pct_v > 0.0 else 0.20, buff_dur)
					evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s quickens %s!" % [actor["name"], t["name"]]})
				if eff.contains("evasion"):
					var eva_pct: float = buff_pct_v if (buff_pct_v > 0.0 and str(spell.get("buff_stat", "")) == "evasion") else 0.25
					_apply_stat_mod(t, "evasion_up", eva_pct, buff_dur)
					if not eff.contains("spd_up") and eff != "buff_spd_evasion":
						evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s cloaks %s in elusive wind!" % [actor["name"], t["name"]]})
				if eff.contains("shield") and not eff.contains("barrier"):
					var sh_amt: int = int(spell.get("shield_hp", max(40, int(power * 0.5))))
					t["shield_hp"] = int(t.get("shield_hp", 0)) + maxi(1, sh_amt)
					t["statuses"]["shield"] = maxi(int(t["statuses"].get("shield", 0)), buff_dur)
					evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s shields %s (%d HP)!" % [actor["name"], t["name"], sh_amt]})
				if eff in ["invulnerable_one_hit", "party_magic_barrier", "heal_and_barrier"] or (eff != "counter_barrier" and int(spell.get("shield_hits", 0)) > 0):
					var sh_hits: int = maxi(1, int(spell.get("shield_hits", 1)))
					t["invuln_hits"] = int(t.get("invuln_hits", 0)) + sh_hits
					t["statuses"]["aegis"] = maxi(int(t["statuses"].get("aegis", 0)), buff_dur)
					evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s weaves a protective barrier around %s!" % [actor["name"], t["name"]]})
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
			if eff == "damage_vs_undead_bonus":
				var t_ident: String = (str(t.get("id", "")) + " " + str(t.get("name", ""))).to_lower()
				if t_ident.contains("wraith") or t_ident.contains("shade") or t_ident.contains("undead") or t_ident.contains("skeleton") or t_ident.contains("ghost") or t_ident.contains("lich") or t_ident.contains("specter"):
					mult *= 1.50
			if str(actor.get("side", "")) == "ally" and str(t.get("side", "")) == "enemy":
				record_discovered_affinity(str(t.get("id", "")), elem_lower)
			var tp: Dictionary = t.get("passives", {})
			var resist: float = float(tp.get("elem_resist", {}).get(elem_lower, 0.0))
			mult *= maxf(0.25, 1.0 - resist)
			var is_phys := eff.begins_with("physical") or elem_lower == "physical" or sp_type == "physical"
			var atk_stat: float = float(actor["str"]) if is_phys else float(actor["mag"])
			var ap: float = clampf(float(spell.get("armor_pierce", 0.0)), 0.0, 1.0)
			var def_stat: float = 0.0 if (eff == "damage_ignore_def" and ap <= 0.0) else (float(t["def"]) * 0.55 if is_phys else float(t["mdef"]) * 0.5)
			if ap > 0.0 and def_stat > 0.0:
				def_stat *= (1.0 - ap)
			var hit_count := int(spell.get("hits", 3)) if eff == "multi_hit_3" else 1
			var cmd_dmult: float = float(spell.get("damage_mult", 0.0))
			var base_offense: float = power * 0.38 + atk_stat * 1.55
			if is_phys and cmd_dmult > 1.0:
				base_offense = maxf(base_offense, atk_stat * cmd_dmult)
			var total_t_dmg: int = 0
			for _hc in range(hit_count):
				if not t["alive"]:
					break
				var raw: float = maxf(1.0, base_offense - def_stat) * mult * rng.randf_range(0.92, 1.08)
				if hit_count >= 3:
					raw *= 0.45
				if bool(t.get("defending", false)):
					var guard_mult: float = maxf(0.25, 0.45 - float(tp.get("guard_mitigation_bonus", 0.0)))
					raw *= guard_mult
				if t.get("statuses", {}).has("unbalanced"):
					raw *= 1.25
				raw *= float(tp.get("damage_taken_mult", 1.0))
				var dmg: int = max(1, int(round(raw)))
				_apply_damage(t, dmg, evs)
				total_t_dmg += dmg
				evs.append({"type": "magic", "element": elem_lower, "affinity_hit": affinity_hit, "actor": actor["name"], "actor_uid": actor["uid"], "target": t["name"], "target_uid": t["uid"], "amount": dmg,
					"text": "%s unleashes %s on %s for %d damage!" % [actor["name"], sp_name_str, t["name"], dmg]})
			if eff.contains("drain") or eff.contains("self_heal"):
				var drain_pct: float = float(spell.get("drain_pct", spell.get("self_heal_pct", 0.0)))
				var sh_heal: int = maxi(15, int(round(float(total_t_dmg) * drain_pct))) if drain_pct > 0.0 else maxi(15, int(power * 0.25))
				actor["hp"] = min(int(actor["max_hp"]), int(actor["hp"]) + sh_heal)
				evs.append({"type": "heal", "actor": actor["name"], "target": actor["name"], "target_uid": actor["uid"], "amount": sh_heal,
					"text": "%s absorbs %d HP!" % [actor["name"], sh_heal]})
			if t["alive"]:
				# Unified status infliction for both rune spells (status/status_chance) and enemy skills (status_effect/status_chance)
				var st_key: String = str(spell.get("status", spell.get("status_effect", ""))).strip_edges().to_lower()
				var st_chance: float = float(spell.get("status_chance", 1.0 if spell.has("status") else 0.0))
				if st_key == "":
					for fallback_st in ["burn", "poison", "stun", "silence", "sleep", "unbalanced", "blind", "confuse"]:
						var eff_match: String = "unbalance" if fallback_st == "unbalanced" else fallback_st
						if eff.contains(eff_match):
							st_key = fallback_st
							st_chance = float(spell.get("status_chance", 0.50))
							break
				if st_key != "" and st_chance > 0.0:
					var default_dur: int = 1 if st_key in ["stun", "unbalanced"] else (2 if st_key in ["sleep", "silence", "confuse"] else 3)
					var st_dur: int = maxi(1, int(spell.get("duration", default_dur)))
					if _try_apply_status(t, st_key, st_dur, st_chance):
						evs.append({"type": "status", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"],
							"text": "%s is afflicted with %s!" % [t["name"], st_key]})

				# Stat debuffs (def_down, atk_down, spd_down, mdef_down)
				var deb_pct: float = float(spell.get("debuff_pct", 0.20))
				var deb_dur: int = maxi(1, int(spell.get("duration", 3)))
				var deb_stat: String = str(spell.get("debuff_stat", "")).strip_edges().to_lower()
				if eff.contains("def_down") or deb_stat == "def":
					_apply_stat_mod(t, "def_down", deb_pct, deb_dur)
				if eff.contains("atk_down") or deb_stat in ["atk", "str"]:
					_apply_stat_mod(t, "atk_down", deb_pct, deb_dur)
				if eff.contains("spd_down") or deb_stat == "spd":
					_apply_stat_mod(t, "spd_down", deb_pct, deb_dur)
				if eff.contains("mdef_down") or deb_stat == "mdef":
					_apply_stat_mod(t, "mdef_down", deb_pct, deb_dur)

				# Shuffle rows on surviving non-boss targets
				if eff == "damage_and_shuffle" and not bool(t.get("is_boss", false)):
					t["row"] = "back" if str(t.get("row", "front")) == "front" else "front"

				# Instant KO & Banish (non-boss, non-immune, respecting death_resist)
				var ko_ch: float = float(spell.get("instant_ko_chance", 0.0))
				if ko_ch > 0.0 and not bool(t.get("is_boss", false)) and not t.get("immunities", []).has("instant_ko"):
					var d_res: float = clampf(float(tp.get("death_resist", 0.0)) + float(tp.get("elem_resist", {}).get("death", 0.0)), 0.0, 1.0)
					if d_res < 1.0 and rng.randf() < ko_ch * (1.0 - d_res):
						_apply_damage(t, int(t["hp"]) + int(t.get("shield_hp", 0)) + 9999, evs)
						if not t["alive"]:
							evs.append({"type": "magic", "element": elem_lower, "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": 0,
								"text": "%s is struck down instantly by %s!" % [t["name"], sp_name_str]})
				var ban_ch: float = float(spell.get("banish_chance", 0.0))
				if t["alive"] and ban_ch > 0.0 and not bool(t.get("is_boss", false)) and not t.get("immunities", []).has("banish"):
					if rng.randf() < ban_ch:
						t["hp"] = 0
						t["alive"] = false
						evs.append({"type": "magic", "element": elem_lower, "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": 0,
							"text": "%s is banished from the battlefield!" % t["name"]})

	if eff == "damage_with_self_recoil" and actor["alive"]:
		var recoil_pct: float = float(spell.get("self_recoil_pct", 0.15))
		var recoil_dmg: int = maxi(1, int(round(float(actor["max_hp"]) * recoil_pct)))
		var safe_recoil: int = mini(maxi(0, int(actor["hp"]) - 1), recoil_dmg)
		if safe_recoil > 0:
			actor["hp"] = int(actor["hp"]) - safe_recoil
			evs.append({"type": "dot", "target": actor["name"], "target_uid": actor["uid"], "amount": safe_recoil,
				"text": "%s takes %d recoil damage from %s!" % [actor["name"], safe_recoil, sp_name_str]})

	# Dual-effect spells like Rebirth of the 108 (damage enemies + heal/revive allies!)
	if eff in ["damage_and_party_heal", "damage_and_heal_party"]:
		var ally_heal: int = int(spell.get("ally_heal", 180))
		var do_revive := bool(spell.get("revive_allies", false))
		for a in ally_group:
			if not a["alive"] and do_revive:
				a["alive"] = true
				var rev_hp: int = max(1, int(float(a["max_hp"]) * 0.5))
				a["hp"] = rev_hp
				evs.append({"type": "heal", "actor": actor["name"], "target": a["name"], "target_uid": a["uid"], "amount": rev_hp,
					"text": "Warm Covenant light revives %s (+%d HP)!" % [a["name"], rev_hp]})
			elif a["alive"]:
				a["hp"] = min(int(a["max_hp"]), int(a["hp"]) + ally_heal)
				evs.append({"type": "heal", "actor": actor["name"], "target": a["name"], "target_uid": a["uid"], "amount": ally_heal,
					"text": "Warm Covenant light restores %s (+%d HP)!" % [a["name"], ally_heal]})
	if eff == "physical_unbalance_self" or bool(spell.get("unbalance_self", false)):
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
				var a_st: Dictionary = a.get("statuses", {})
				if not a_st.has("stun") and not a_st.has("sleep") and not a_st.has("unbalanced"):
					participants.append(a)
					combined_str += float(a["str"]) + float(a["mag"]) * 0.35
					break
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

	# Pre-check crit_guaranteed in bonus_effects
	var be_raw: Variant = unite.get("bonus_effects", null)
	var guaranteed_crit: bool = false
	if typeof(be_raw) == TYPE_ARRAY:
		for ef_v in (be_raw as Array):
			if typeof(ef_v) == TYPE_DICTIONARY and str((ef_v as Dictionary).get("type", "")) == "crit_guaranteed":
				if rng.randf() < float((ef_v as Dictionary).get("chance", 1.0)):
					guaranteed_crit = true
					break

	var total_dmg: int = 0
	var hit_evs: Array[Dictionary] = []
	for t in targets:
		var elem_mult: float = 1.0
		var affinity_hit: String = "neutral"
		if unite_elem != "" and unite_elem != "neutral":
			var tw_v: Variant = t.get("weaknesses", [])
			var tr_v: Variant = t.get("resistances", [])
			if typeof(tw_v) == TYPE_ARRAY and (tw_v as Array).has(unite_elem):
				elem_mult *= 1.45
				affinity_hit = "weak"
			elif typeof(tr_v) == TYPE_ARRAY and (tr_v as Array).has(unite_elem):
				elem_mult *= 0.60
				affinity_hit = "resist"
			var t_res: float = float(t.get("passives", {}).get("elem_resist", {}).get(unite_elem, 0.0))
			if t_res > 0.0:
				elem_mult *= maxf(0.25, 1.0 - t_res)
		var raw: float = (combined_str * 0.85 * mult - float(t["def"]) * 0.5) * elem_mult * rng.randf_range(0.95, 1.08)
		if guaranteed_crit:
			raw *= 1.50
		var dmg: int = max(5, int(round(raw)))
		_apply_damage(t, dmg, hit_evs)
		total_dmg += dmg
		if unite_elem != "" and unite_elem != "neutral":
			record_discovered_affinity(str(t.get("id", "")), unite_elem)
		hit_evs.append({
			"type": "unite_hit",
			"element": unite_elem,
			"affinity_hit": affinity_hit,
			"crit": guaranteed_crit,
			"target": t["name"],
			"target_uid": t["uid"],
			"amount": dmg,
			"text": "%s hits %s for %d damage!" % [uname, t["name"], dmg],
		})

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

	# Dispatch bonus_effects (Array of effect dicts on all 60 unites, plus legacy Dictionary fallback)
	if typeof(be_raw) == TYPE_ARRAY:
		for ef_v in (be_raw as Array):
			if typeof(ef_v) != TYPE_DICTIONARY:
				continue
			var ef: Dictionary = ef_v as Dictionary
			var btype: String = str(ef.get("type", "")).strip_edges().to_lower()
			var btgt: String = str(ef.get("target", "all_allies")).strip_edges().to_lower()
			var bval: float = float(ef.get("value", 0.0))
			var bdur: int = maxi(1, int(ef.get("duration", 3)))
			var bch: float = float(ef.get("chance", 1.0))
			var ally_pool: Array[Dictionary] = participants if btgt == "users" else _get_alive(allies)
			match btype:
				"heal":
					if rng.randf() < bch:
						var h_amt: int = maxi(1, int(round(bval)))
						for a in ally_pool:
							if a["alive"]:
								a["hp"] = mini(int(a["max_hp"]), int(a["hp"]) + h_amt)
								evs.append({"type": "heal", "target": a["name"], "target_uid": a["uid"], "amount": h_amt,
									"text": "%s restores %d HP to %s!" % [uname, h_amt, a["name"]]})
				"cleanse":
					if rng.randf() < bch:
						for a in ally_pool:
							if a["alive"]:
								_cleanse_negative_statuses(a)
								evs.append({"type": "buff", "target": a["name"], "target_uid": a["uid"],
									"text": "%s cleanses %s's ailments!" % [uname, a["name"]]})
				"buff_atk":
					if rng.randf() < bch:
						for a in ally_pool:
							if a["alive"]:
								_apply_stat_mod(a, "atk_up", bval if bval > 0.0 else 0.20, bdur)
								evs.append({"type": "buff", "target": a["name"], "target_uid": a["uid"],
									"text": "%s boosts %s's ATK!" % [uname, a["name"]]})
				"buff_def":
					if rng.randf() < bch:
						for a in ally_pool:
							if a["alive"]:
								_apply_stat_mod(a, "def_up", bval if bval > 0.0 else 0.25, bdur)
								evs.append({"type": "buff", "target": a["name"], "target_uid": a["uid"],
									"text": "%s boosts %s's DEF!" % [uname, a["name"]]})
				"buff_spd":
					if rng.randf() < bch:
						for a in ally_pool:
							if a["alive"]:
								_apply_stat_mod(a, "spd_up", bval if bval > 0.0 else 0.20, bdur)
								evs.append({"type": "buff", "target": a["name"], "target_uid": a["uid"],
									"text": "%s boosts %s's SPD!" % [uname, a["name"]]})
				"buff_mag":
					if rng.randf() < bch:
						for a in ally_pool:
							if a["alive"]:
								_apply_stat_mod(a, "mag_up", bval if bval > 0.0 else 0.25, bdur)
								evs.append({"type": "buff", "target": a["name"], "target_uid": a["uid"],
									"text": "%s boosts %s's MAG!" % [uname, a["name"]]})
				"armor_break":
					for t in targets:
						if t["alive"] and rng.randf() < bch:
							_apply_stat_mod(t, "def_down", bval if bval > 0.0 else 0.25, bdur)
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s shatters %s's armor!" % [uname, t["name"]]})
				"debuff_mdef":
					for t in targets:
						if t["alive"] and rng.randf() < bch:
							_apply_stat_mod(t, "mdef_down", bval if bval > 0.0 else 0.25, bdur)
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s weakens %s's magic defense!" % [uname, t["name"]]})
				"slow":
					for t in targets:
						if t["alive"] and rng.randf() < bch:
							_apply_stat_mod(t, "spd_down", bval if bval > 0.0 else 0.25, bdur)
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s slows %s!" % [uname, t["name"]]})
				"stun":
					for t in targets:
						if t["alive"] and _try_apply_status(t, "stun", 1, bch):
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s stuns %s!" % [uname, t["name"]]})
				"blind":
					for t in targets:
						if t["alive"] and _try_apply_status(t, "blind", 3, bch):
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s blinds %s!" % [uname, t["name"]]})
				"burn":
					for t in targets:
						if t["alive"] and _try_apply_status(t, "burn", 3, bch):
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s burns %s!" % [uname, t["name"]]})
				"silence":
					for t in targets:
						if t["alive"] and _try_apply_status(t, "silence", 2, bch):
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s silences %s!" % [uname, t["name"]]})
				"unbalance_target":
					for t in targets:
						if t["alive"] and _try_apply_status(t, "unbalanced", 1, bch):
							evs.append({"type": "status", "target": t["name"], "target_uid": t["uid"],
								"text": "%s unbalances %s!" % [uname, t["name"]]})
				"instant_ko":
					for t in targets:
						if t["alive"] and not bool(t.get("is_boss", false)) and not t.get("immunities", []).has("instant_ko"):
							var tp_d: Dictionary = t.get("passives", {})
							var d_res: float = clampf(float(tp_d.get("death_resist", 0.0)) + float(tp_d.get("elem_resist", {}).get("death", 0.0)), 0.0, 1.0)
							if d_res < 1.0 and rng.randf() < bch * (1.0 - d_res):
								_apply_damage(t, int(t["hp"]) + int(t.get("shield_hp", 0)) + 9999, evs)
								if not t["alive"]:
									evs.append({"type": "unite_hit", "target": t["name"], "target_uid": t["uid"], "amount": 0,
										"text": "%s finishes %s instantly!" % [uname, t["name"]]})
				"steal_potch":
					if rng.randf() < bch:
						var stolen: int = maxi(1, int(round(bval)))
						GameState.add_potch(stolen)
						evs.append({"type": "buff", "actor": uname, "target": participants[0]["name"], "target_uid": participants[0]["uid"],
							"text": "%s pilfers %d Potch!" % [uname, stolen]})

	var be_heal: int = int((be_raw as Dictionary).get("party_heal", 0)) if typeof(be_raw) == TYPE_DICTIONARY else 0
	var p_heal: int = int(unite.get("party_heal", be_heal))
	if p_heal > 0:
		for a in _get_alive(allies):
			a["hp"] = min(int(a["max_hp"]), int(a["hp"]) + p_heal)
			evs.append({"type": "heal", "target": a["name"], "target_uid": a["uid"], "amount": p_heal,
				"text": "%s restores %d HP to %s!" % [uname, p_heal, a["name"]]})
	return evs


func _perform_item(actor: Dictionary, item_id: String, target_uid: String) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	if not GameState.remove_item(item_id, 1):
		evs.append({"type": "error", "text": "Out of %s!" % item_id})
		return evs
	var it: Dictionary = DataRegistry.items.get(item_id, {})
	var it_name: String = str(it.get("name", item_id))
	var eff_dict: Dictionary = it.get("effect", {}) if typeof(it.get("effect", null)) == TYPE_DICTIONARY else {}
	var eff_type: String = str(eff_dict.get("type", "")).strip_edges().to_lower()
	var eff_target: String = str(eff_dict.get("target", "")).strip_edges().to_lower()

	# 1. Offensive Battle Scrolls (Flame / Thunder / Tempest / Dawnflare Scroll)
	if eff_type == "spell_damage":
		var scroll_spell: Dictionary = {
			"name": it_name,
			"effect": "damage",
			"type": "magical",
			"element": str(eff_dict.get("element", "neutral")),
			"power": float(eff_dict.get("power", 200)),
			"target": eff_target if eff_target != "" else "single_enemy",
			"tier": 1,
			"_free_cast": true,
		}
		if eff_dict.has("status"):
			scroll_spell["status"] = str(eff_dict.get("status", ""))
			scroll_spell["status_chance"] = float(eff_dict.get("status_chance", 1.0))
		return _perform_rune_spell(actor, scroll_spell, target_uid)

	# 2. Smoke Bomb (flee_battle)
	if eff_type == "flee_battle":
		if is_boss_battle:
			evs.append({"type": "flee_fail", "actor": actor["name"], "text": "%s throws a %s, but cannot flee a decisive battle!" % [actor["name"], it_name]})
		else:
			fled = true
			evs.append({"type": "flee_ok", "actor": actor["name"], "text": "%s throws a %s — the party vanishes in smoke!" % [actor["name"], it_name]})
		return evs

	var tgt := _find_by_uid(target_uid)
	if tgt.is_empty():
		tgt = actor

	# 3. Canopy Scroll (magic_barrier -> invuln_hits barrier)
	if eff_type == "magic_barrier":
		var sh_hits: int = maxi(1, int(eff_dict.get("shield_hits", 1)))
		var barrier_targets: Array = _get_alive(allies) if eff_target == "all_allies" else [tgt]
		for t in barrier_targets:
			if t["alive"]:
				t["invuln_hits"] = int(t.get("invuln_hits", 0)) + sh_hits
				t["statuses"]["aegis"] = maxi(int(t["statuses"].get("aegis", 0)), 3)
				evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"],
					"text": "%s invokes %s — a barrier shields %s!" % [actor["name"], it_name, t["name"]]})
		return evs

	# 4. Starlight Phial (restore_mp_tier -> restores Rune MP charges across tiers, NOT 1 HP!)
	if eff_type == "restore_mp_tier":
		var mp_add: int = maxi(1, int(eff_dict.get("amount", 1)))
		var mp_targets: Array = _get_alive(allies) if eff_target == "all_allies" else [tgt]
		for t in mp_targets:
			if not t["alive"]:
				continue
			var mp_arr: Array = t.get("mp", [])
			var max_mp_arr: Array = t.get("max_mp", [])
			var restored_total: int = 0
			for ti in range(mini(mp_arr.size(), max_mp_arr.size())):
				var before_c: int = int(mp_arr[ti])
				var cap_c: int = int(max_mp_arr[ti])
				var after_c: int = mini(cap_c, before_c + mp_add)
				mp_arr[ti] = after_c
				restored_total += (after_c - before_c)
			evs.append({
				"type": "mp_restore",
				"actor": actor["name"],
				"target": t["name"],
				"target_uid": t["uid"],
				"amount": maxi(1, restored_total),
				"mp_amount": maxi(1, restored_total),
				"text": "%s uses %s — %s restores %d Rune MP charge(s)!" % [actor["name"], it_name, t["name"], maxi(0, restored_total)],
			})
		return evs

	# 5. Healing, Revival, and Status Cure Consumables
	var is_revive: bool = bool(it.get("revive", false)) or eff_type.contains("revive")
	var is_cure: bool = bool(it.get("cure_status", false)) or eff_type.contains("cure") or eff_type.contains("cleanse")
	var targets: Array = []
	if eff_target == "all_allies":
		targets = allies.duplicate() if is_revive else _get_alive(allies)
	else:
		targets = [tgt]

	var heal: int = int(it.get("heal_hp", it.get("effect_value", eff_dict.get("amount", eff_dict.get("heal", 0)))))
	if eff_type.contains("full_heal"):
		heal = 99999
	var rev_pct: float = float(eff_dict.get("hp_pct", 0.5))

	if heal > 0 or is_revive:
		for t in targets:
			if not t["alive"] and is_revive:
				t["alive"] = true
				var rev_hp: int = maxi(1, int(round(float(t["max_hp"]) * rev_pct)))
				t["hp"] = rev_hp
				evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": rev_hp,
					"text": "%s uses %s — %s is revived with %d HP!" % [actor["name"], it_name, t["name"], rev_hp]})
			elif t["alive"] and heal > 0:
				var actual_h: int = min(int(t["max_hp"]) - int(t["hp"]), heal)
				t["hp"] = min(int(t["max_hp"]), int(t["hp"]) + heal)
				evs.append({"type": "heal", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "amount": max(1, actual_h),
					"text": "%s uses %s — %s recovers %d HP!" % [actor["name"], it_name, t["name"], max(1, actual_h)]})
	if is_cure:
		var specific_v: Variant = eff_dict.get("statuses", null)
		var has_specific: bool = typeof(specific_v) == TYPE_ARRAY and not (specific_v as Array).is_empty()
		for t in targets:
			if not t["alive"]:
				continue
			if has_specific and eff_type != "cure_all_status" and not eff_type.contains("cleanse"):
				var t_st: Dictionary = t.get("statuses", {})
				var t_mods: Dictionary = t.get("stat_mods", {})
				var mod_erased: bool = false
				for st_item in (specific_v as Array):
					var st_s: String = str(st_item).strip_edges().to_lower()
					t_st.erase(st_s)
					if t_mods.has(st_s):
						t_mods.erase(st_s)
						mod_erased = true
				if mod_erased:
					_recompute_combatant_stats(t)
			else:
				_cleanse_negative_statuses(t)
			evs.append({"type": "buff", "actor": actor["name"], "target": t["name"], "target_uid": t["uid"], "text": "%s cures %s's ailments!" % [actor["name"], t["name"]]})
	if evs.is_empty():
		evs.append({"type": "buff", "actor": actor["name"], "target": tgt["name"], "target_uid": tgt["uid"], "text": "%s uses %s!" % [actor["name"], it_name]})
	return evs


func _tick_status_durations(c: Dictionary) -> void:
	var statuses: Dictionary = c.get("statuses", {})
	var mods_v: Variant = c.get("stat_mods", {})
	var mods: Dictionary = mods_v as Dictionary if typeof(mods_v) == TYPE_DICTIONARY else {}
	var timed_keys: Array[String] = [
		"poison", "burn", "regen", "silence", "blind", "confuse",
		"def_up", "atk_up", "mag_up", "mdef_up", "spd_up", "evasion_up",
		"enrage", "shield", "aegis", "counter_barrier", "taunt",
		"atk_down", "def_down", "mdef_down", "spd_down",
	]
	var fresh_v: Variant = c.get("_fresh_statuses", {})
	var fresh: Dictionary = fresh_v as Dictionary if typeof(fresh_v) == TYPE_DICTIONARY else {}
	var stats_dirty: bool = false
	for key in timed_keys:
		if statuses.has(key):
			if fresh.has(key):
				continue
			var rem: int = int(statuses[key])
			if rem >= 90:
				continue
			rem -= 1
			if rem <= 0:
				statuses.erase(key)
				if mods.has(key):
					mods.erase(key)
					stats_dirty = true
			else:
				statuses[key] = rem
	# Purge any corrupted non-positive status duration to prevent underflow
	var existing_keys: Array = statuses.keys().duplicate()
	for k_v in existing_keys:
		if int(statuses.get(k_v, 0)) <= 0:
			statuses.erase(k_v)
			if mods.has(k_v):
				mods.erase(k_v)
				stats_dirty = true
	if stats_dirty:
		_recompute_combatant_stats(c)


func _check_boss_phase_transitions(events: Array[Dictionary]) -> void:
	for c in enemies:
		if not bool(c.get("alive", false)) or not bool(c.get("is_boss", false)):
			continue
		var max_hp_v: int = maxi(1, int(c.get("max_hp", 1)))
		var hp_pct: float = float(int(c.get("hp", 0))) / float(max_hp_v)
		var boss_name: String = str(c.get("name", "Boss"))
		var authored_phases: Array = c.get("phases", [])

		# Check authored multi-phase triggers first (e.g., 66% Phase II, 33% Phase III, Soren 45%)
		if authored_phases.size() > 0:
			for pi in range(authored_phases.size()):
				var ph: Dictionary = authored_phases[pi]
				var thr: float = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 0.5)))
				if pi > int(c.get("current_phase", 0)) and hp_pct <= thr:
					c["current_phase"] = pi
					var new_phase_num: int = int(ph.get("phase", pi + 1))
					var atk_m: float = float(ph.get("atk_mult", 1.12))
					if atk_m <= 1.0:
						atk_m = 1.12
					var def_m: float = float(ph.get("def_mult", 1.0))
					c["phase_atk_mult"] = atk_m
					c["phase_def_mult"] = def_m
					_recompute_combatant_stats(c)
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

		# Universal Boss Phase 2 Transition at <= 50% HP only for bosses without authored multi-phase tables
		if authored_phases.size() < 2 and not bool(c.get("phase_2_triggered", false)) and hp_pct <= 0.50:
			c["phase_2_triggered"] = true
			c["phase"] = 2
			c["phase_atk_mult"] = maxf(float(c.get("phase_atk_mult", 1.0)), 1.12)
			_recompute_combatant_stats(c)
			c["statuses"]["atk_up"] = 99
			var phase_name_fb: String = "Phase II — Ashen Fury"
			var bark: String = "%s erupts with Ashen fury! \"Enough — behold my true strength!\" (PHASE 2: +12%% ATK!)" % boss_name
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


func _pick_boss_ultimate_skill(boss: Dictionary) -> Dictionary:
	var skills: Array = boss.get("skills", [])
	var best_sk: Dictionary = {}
	var best_score: float = -1.0
	for sk_v in skills:
		if typeof(sk_v) != TYPE_DICTIONARY:
			continue
		var sk: Dictionary = sk_v as Dictionary
		var sk_type: String = str(sk.get("type", "")).strip_edges().to_lower()
		var sk_eff: String = str(sk.get("effect", "")).strip_edges().to_lower()
		var sk_pow: float = float(sk.get("power", 0.0))
		if sk_type in ["heal", "buff"] or sk_eff.begins_with("heal") or sk_eff.begins_with("buff"):
			continue
		if sk_type != "" and not (sk_type in ["physical", "magical"]):
			continue
		if sk_pow <= 0.0:
			continue
		var sk_tgt: String = str(sk.get("target", "")).strip_edges().to_lower()
		var aoe_bonus: float = 200.0 if sk_tgt in ["all", "all_enemies", "row", "row_enemy"] else 0.0
		var score: float = sk_pow + aoe_bonus
		if score > best_score:
			best_score = score
			best_sk = sk
	return best_sk


func _pick_boss_ultimate_name(boss: Dictionary) -> String:
	var sk: Dictionary = _pick_boss_ultimate_skill(boss)
	if not sk.is_empty():
		var sname: String = str(sk.get("name", ""))
		if sname != "":
			return sname
	return "Ashen Cataclysm"


func _perform_boss_telegraph(boss: Dictionary) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	boss["boss_turn_count"] = int(boss.get("boss_turn_count", 0)) + 1
	boss["charging_ultimate"] = true
	var boss_name: String = str(boss.get("name", "Boss"))
	var ult_sk: Dictionary = _pick_boss_ultimate_skill(boss)
	var skill_name: String = str(ult_sk.get("name", "")) if not ult_sk.is_empty() else ""
	if skill_name == "":
		skill_name = "Ashen Cataclysm"
	var skill_elem: String = str(ult_sk.get("element", "neutral")).strip_edges().to_lower() if not ult_sk.is_empty() else "neutral"
	var warning_text: String = "%s is gathering Ashen flame for %s — DEFEND next turn!" % [boss_name, skill_name]
	boss["charged_skill_name"] = skill_name
	boss["charged_skill_element"] = skill_elem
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
	var ult_sk: Dictionary = _pick_boss_ultimate_skill(boss)
	var skill_name: String = str(boss.get("charged_skill_name", ""))
	if skill_name == "":
		skill_name = _pick_boss_ultimate_name(boss)
	var ult_elem: String = str(boss.get("charged_skill_element", "")).strip_edges().to_lower()
	if ult_elem == "" and not ult_sk.is_empty():
		ult_elem = str(ult_sk.get("element", "neutral")).strip_edges().to_lower()
	boss["charged_skill_name"] = ""
	boss["charged_skill_element"] = ""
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
		if ult_elem != "" and ult_elem != "neutral" and ult_elem != "physical":
			var elem_res: float = float(tp.get("elem_resist", {}).get(ult_elem, 0.0))
			if elem_res > 0.0:
				raw *= maxf(0.25, 1.0 - elem_res)
		raw *= float(tp.get("damage_taken_mult", 1.0))

		var is_guarded: bool = (
			bool(t.get("defending", false))
			or int(t.get("shield_hp", 0)) > 0
			or int(t.get("invuln_hits", 0)) > 0
			or t_statuses.has("shield")
			or t_statuses.has("aegis")
		)
		if is_guarded:
			var ult_guard_mult: float = maxf(0.20, 0.35 - float(tp.get("guard_mitigation_bonus", 0.0)))
			raw *= ult_guard_mult

		var dmg: int = maxi(1, int(round(raw)))
		_apply_damage(t, dmg, evs)
		var line: String = ""
		if is_guarded:
			line = "%s's %s crashes into %s — GUARDED! (%d damage)" % [boss_name, skill_name, str(t["name"]), dmg]
		else:
			line = "%s's %s devastates %s for %d damage!" % [boss_name, skill_name, str(t["name"]), dmg]
		evs.append({
			"type": "boss_ultimate_hit",
			"element": ult_elem,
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


func _pick_weighted_enemy_skill(skills: Array) -> Dictionary:
	var total_w: float = 0.0
	for sk_v in skills:
		if typeof(sk_v) == TYPE_DICTIONARY:
			total_w += maxf(0.05, float((sk_v as Dictionary).get("weight", 1.0)))
	if total_w <= 0.0:
		return skills[0] as Dictionary if not skills.is_empty() else {}
	var roll: float = rng.randf() * total_w
	var acc: float = 0.0
	for sk_v in skills:
		if typeof(sk_v) == TYPE_DICTIONARY:
			acc += maxf(0.05, float((sk_v as Dictionary).get("weight", 1.0)))
			if roll <= acc:
				return sk_v as Dictionary
	return skills[skills.size() - 1] as Dictionary


func _pick_enemy_ally_target(pool: Array[Dictionary]) -> Dictionary:
	if pool.is_empty():
		return {}
	var taunters: Array[Dictionary] = []
	for u in pool:
		if u.get("statuses", {}).has("taunt"):
			taunters.append(u)
	var src: Array[Dictionary] = taunters if not taunters.is_empty() else pool
	return src[rng.randi() % src.size()]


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

	var all_skills: Array = enemy.get("skills", [])
	var active_skills: Array = all_skills
	var phases_v: Variant = enemy.get("phases", [])
	if typeof(phases_v) == TYPE_ARRAY and not (phases_v as Array).is_empty():
		var ph_arr: Array = phases_v as Array
		var p_idx: int = clampi(int(enemy.get("current_phase", 0)), 0, ph_arr.size() - 1)
		if typeof(ph_arr[p_idx]) == TYPE_DICTIONARY:
			var allowed_ids_v: Variant = (ph_arr[p_idx] as Dictionary).get("skills", [])
			if typeof(allowed_ids_v) == TYPE_ARRAY and not (allowed_ids_v as Array).is_empty():
				var allowed_ids: Array = allowed_ids_v as Array
				var filtered: Array = []
				for sk_v in all_skills:
					if typeof(sk_v) == TYPE_DICTIONARY and allowed_ids.has(str((sk_v as Dictionary).get("id", ""))):
						filtered.append(sk_v)
				if not filtered.is_empty():
					active_skills = filtered

	if active_skills.size() > 0 and rng.randf() < (0.45 if enemy.get("is_boss", false) else 0.25):
		var sk: Dictionary = _pick_weighted_enemy_skill(active_skills)
		var sk_tgt: String = str(sk.get("target", "")).strip_edges().to_lower()
		var target_uid: String = ""
		if sk_tgt == "self":
			target_uid = str(enemy["uid"])
		elif sk_tgt == "all_allies":
			target_uid = ""
		elif sk_tgt == "single_ally":
			# Enemy heal/buff targeting a teammate picks the lowest-HP-ratio living ENEMY (never a player ally!)
			var alive_enemies_side: Array[Dictionary] = _get_alive(enemies)
			var lowest_e: Dictionary = enemy
			var lowest_r: float = 2.0
			for ae in alive_enemies_side:
				var er: float = float(int(ae.get("hp", 0))) / maxf(1.0, float(int(ae.get("max_hp", 1))))
				if er < lowest_r:
					lowest_r = er
					lowest_e = ae
			target_uid = str(lowest_e["uid"])
		else:
			var tgt: Dictionary = _pick_enemy_ally_target(alive_allies)
			target_uid = str(tgt["uid"])
		return {"actor_uid": enemy["uid"], "type": "rune", "spell": sk, "target_uid": target_uid}
	var front := alive_allies.filter(func(a): return a["row"] == "front")
	var pool := front if (front.size() > 0 and enemy.get("range", "S") != "L") else alive_allies
	var chosen: Dictionary = _pick_enemy_ally_target(pool)
	return {"actor_uid": enemy["uid"], "type": "attack", "target_uid": chosen["uid"]}


func _apply_damage(target: Dictionary, amount: int, evs: Array[Dictionary] = []) -> void:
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
		if bool(p.get("unbreakable_will", false)) and not bool(target.get("will_used", false)):
			target["hp"] = 1
			target["will_used"] = true
		else:
			target["alive"] = false
	if bool(target.get("alive", false)) and rem > 0 and target.get("statuses", {}).has("sleep"):
		target["statuses"].erase("sleep")
		if bool(target.get("slumbering", false)):
			target["slumbering"] = false
			target["awakened"] = true
			_recompute_combatant_stats(target)
			evs.append({
				"type": "buff",
				"actor": str(target.get("name", "Unit")),
				"target": str(target.get("name", "Unit")),
				"target_uid": str(target.get("uid", "")),
				"text": "%s awakens from Waking slumber in a surge of power!" % str(target.get("name", "Unit")),
			})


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
	if is_raid_battle:
		for sq_idx_v in _raid_squad_states.keys():
			var rel_sq_v: Variant = _raid_squad_states[sq_idx_v]
			if typeof(rel_sq_v) == TYPE_ARRAY:
				_sync_allies_to_roster_state(rel_sq_v as Array)
	_sync_allies_to_roster_state(allies)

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
		if is_raid_battle:
			var awarded_ids: Dictionary = {}
			for sq_v in raid_squads:
				if typeof(sq_v) != TYPE_ARRAY:
					continue
				for sid_v in (sq_v as Array):
					var sid: String = str(sid_v).strip_edges()
					if sid == "" or awarded_ids.has(sid):
						continue
					if not GameState.roster_state.has(sid):
						continue
					awarded_ids[sid] = true
					var hero_lv: int = int(GameState.roster_state[sid]["level"])
					var lv_diff: int = avg_enemy_lv - hero_lv
					var normalized_xp: float = clampf(float(base_xp), 450.0, 1400.0)
					var mult: float = (pow(1.30, float(lv_diff)) if lv_diff >= 0 else pow(0.55, float(-lv_diff))) * xp_bonus_mult
					mult = clampf(mult, 0.02, 5.0)
					var gained_xp: int = max(5, int(round(normalized_xp * mult)))
					var lv_gain: int = GameState.award_xp(sid, gained_xp)
					if lv_gain > 0:
						var s_name: String = str(DataRegistry.stars.get(sid, {}).get("name", sid))
						level_ups.append({"id": sid, "name": s_name, "new_level": GameState.roster_state[sid]["level"]})
		else:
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
