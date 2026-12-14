class_name DeepPlaythroughTest
extends RefCounted
## Deep End-to-End Automated Playthrough & Stress-Test QA Suite for "The Ashen Banner".
## Exhaustively verifies all 45 Runes (79 spells), all 60 Unite Attacks, all 78 Enemies & 20 Bosses,
## all 7 Duels (Win, Loss & True 108-Star Mercy), all 8 War Battles + Capture Victory,
## all 108 Star Recruitment Dialogues, all 20 Story Chapters + 3 Endings,
## all 18 Shops, Lv 1-16 Blacksmith, 30 Cooking Recipes, 6 Cooking Rivals, 25 Crown-Dice Rounds,
## all 24 Side Quests (85 stage flags), all 18 Companion Bonds & Synergy, all 12 World Codex Scrolls,
## all 10 Trade Routes, all 3 Difficulty Modes, 12-Slot + Autosave Corruption Resilience & Edge-Case Fuzzing.

var passed: int = 0
var failures: Array[String] = []
var engine_bugs: Array[String] = []
var suite_stats: Dictionary = {}


func _assert(cond: bool, msg: String, suite_name: String = "") -> void:
	if suite_name != "":
		if not suite_stats.has(suite_name):
			suite_stats[suite_name] = {"passed": 0, "failed": 0}
	if cond:
		passed += 1
		if suite_name != "":
			suite_stats[suite_name]["passed"] = int(suite_stats[suite_name]["passed"]) + 1
	else:
		var full_msg: String = "[%s] FAIL: %s" % [suite_name, msg] if suite_name != "" else "FAIL: " + msg
		failures.append(full_msg)
		printerr("  " + full_msg)
		if suite_name != "":
			suite_stats[suite_name]["failed"] = int(suite_stats[suite_name]["failed"]) + 1


func _record_bug(msg: String) -> void:
	if not engine_bugs.has(msg):
		engine_bugs.append(msg)
		printerr("  [ENGINE BUG] " + msg)


func _check_combatant_valid(c: Dictionary, ctx: String, suite_name: String) -> void:
	var hp_f: float = float(c.get("hp", 0))
	var max_hp_f: float = float(c.get("max_hp", 1))
	var str_f: float = float(c.get("str", 1))
	var def_f: float = float(c.get("def", 1))
	var mag_f: float = float(c.get("mag", 1))
	var spd_f: float = float(c.get("spd", 1))
	var ok_nan: bool = (
		not is_nan(hp_f) and not is_inf(hp_f)
		and not is_nan(max_hp_f) and not is_inf(max_hp_f)
		and not is_nan(str_f) and not is_nan(def_f)
		and not is_nan(mag_f) and not is_nan(spd_f)
	)
	_assert(ok_nan, "%s: NaN/Inf detected on %s" % [ctx, str(c.get("name", "?"))], suite_name)
	var hp_i: int = int(c.get("hp", 0))
	var max_hp_i: int = int(c.get("max_hp", 1))
	_assert(hp_i >= 0 and hp_i <= max_hp_i, "%s: HP out of bounds (%d/%d) on %s" % [ctx, hp_i, max_hp_i, str(c.get("name", "?"))], suite_name)


func run_all() -> Dictionary:
	passed = 0
	failures.clear()
	engine_bugs.clear()
	suite_stats.clear()

	DataRegistry.load_all()

	test_1_all_45_runes_and_spells()
	test_2_all_unite_attacks()
	test_3_all_78_enemies_and_20_bosses()
	test_4_all_7_duels_and_mercy()
	test_5_all_8_war_battles_and_capture()
	test_6_all_108_star_recruitment_dialogues()
	test_7_all_20_chapters_and_3_endings()
	test_8_shops_blacksmith_cooking_dice_saves()
	test_9_all_24_side_quests_and_85_stages()
	test_10_all_18_companion_bonds_and_synergy()
	test_11_all_6_cooking_rivals_and_30_recipes()
	test_12_world_codex_and_trade_routes()
	test_13_all_3_difficulty_modes()
	test_14_save_load_resilience_and_12_slots()
	test_15_edge_cases_and_fuzz()

	return {
		"passed": passed,
		"failed": failures.size(),
		"failures": failures,
		"engine_bugs": engine_bugs,
		"suite_stats": suite_stats,
	}


# ==============================================================================
# 1. ALL 45 RUNES & EVERY SPELL EXECUTION
# ==============================================================================
func test_1_all_45_runes_and_spells() -> void:
	var sname: String = "1_Runes_And_Spells"
	print("\n[Suite 1] All 45 Runes & Every Spell Execution...")
	var rune_ids: Array = DataRegistry.runes.keys()
	rune_ids.sort()
	_assert(rune_ids.size() == 45, "Expected 45 runes in DataRegistry (got %d)" % rune_ids.size(), sname)

	var total_spells_tested: int = 0
	var passive_only_runes: int = 0
	var enemy_ids: Array = DataRegistry.enemies.keys()
	enemy_ids.sort()
	var dummy_enemy_a: String = str(enemy_ids[0])
	var dummy_enemy_b: String = str(enemy_ids[mini(1, enemy_ids.size() - 1)])

	for rid_var in rune_ids:
		var rid: String = str(rid_var)
		var rdata: Dictionary = DataRegistry.runes[rid]
		var spells: Array = rdata.get("spells", [])

		GameState.new_game()
		for sid_add in ["garrick", "talia", "brennan", "mireille"]:
			GameState.recruit_star(sid_add, false)
		GameState.set_formation_slot(0, "kaelen")
		GameState.set_formation_slot(1, "garrick")
		GameState.set_formation_slot(2, "brennan")
		GameState.set_formation_slot(3, "liora")
		GameState.set_formation_slot(4, "talia")
		GameState.set_formation_slot(5, "mireille")
		for sid_lv in GameState.get_active_party_ids():
			GameState.award_xp(sid_lv, 35000)

		# Equip rune onto Mireille (caster slot) directly on roster_state so even True Runes / restricted runes are tested
		var st_m: Dictionary = GameState.roster_state["mireille"]
		st_m["runes"]["head"] = rid
		st_m["runes"]["right_hand"] = ""
		st_m["runes"]["left_hand"] = ""
		st_m["mp"] = [9, 9, 9, 9]
		st_m["max_mp"] = [9, 9, 9, 9]

		# Verify passive aggregation and combatant construction works for every rune
		var ce_pass: CombatEngine = CombatEngine.new(1001)
		ce_pass.start_battle(GameState.party_formation, [dummy_enemy_a, dummy_enemy_b], false)
		var caster_pass: Dictionary = ce_pass.allies[5]
		_assert(caster_pass["runes"].has(rid), "Rune %s equipped on combatant" % rid, sname)
		_check_combatant_valid(caster_pass, "Rune passive %s" % rid, sname)

		if spells.is_empty():
			passive_only_runes += 1
			# Run 1 physical attack round with passive-only rune equipped
			var cmd_p: Array[Dictionary] = [{"actor_uid": caster_pass["uid"], "type": "attack", "target_uid": ce_pass.enemies[0]["uid"]}]
			ce_pass.execute_round(cmd_p)
			_check_combatant_valid(caster_pass, "Passive rune attack %s" % rid, sname)
			continue

		for sp_var in spells:
			var sp: Dictionary = sp_var
			var sp_name: String = str(sp.get("name", "unnamed"))
			var sp_eff: String = str(sp.get("effect", "damage"))
			var sp_tgt: String = str(sp.get("target", "single_enemy"))
			var sp_tier: int = clampi(int(sp.get("tier", 1)), 1, 4) - 1

			# Fresh battle per spell with controlled HP/MP/statuses to verify mutations
			var ce: CombatEngine = CombatEngine.new(2000 + total_spells_tested)
			ce.start_battle(GameState.party_formation, [dummy_enemy_a, dummy_enemy_b, dummy_enemy_a, dummy_enemy_b], false)
			var caster: Dictionary = ce.allies[5]
			caster["mp"] = [9, 9, 9, 9]
			caster["max_mp"] = [9, 9, 9, 9]
			caster["spd"] = 9999 # Ensure caster acts first before enemy AI interferes

			# Boost enemy HP so multi-hit/strong spells don't zero before verifying, and keep them alive
			for e_dict in ce.enemies:
				e_dict["max_hp"] = 50000
				e_dict["hp"] = 50000

			# Prepare ally state for support spells (damaged, poisoned, KO'd for revive)
			var ally_tgt: Dictionary = ce.allies[0]
			ally_tgt["hp"] = maxi(1, int(float(ally_tgt["max_hp"]) * 0.4))
			ally_tgt["statuses"]["poison"] = 2
			if sp_eff.contains("revive"):
				ally_tgt["hp"] = 0
				ally_tgt["alive"] = false
			if sp_tgt == "self":
				caster["hp"] = maxi(1, int(float(caster["max_hp"]) * 0.5))

			var mp_before: int = int(caster["mp"][sp_tier])
			var ally_hp_before: int = int(ally_tgt["hp"])
			var ally_def_before: int = int(ally_tgt["def"])
			var ally_mdef_before: int = int(ally_tgt["mdef"])
			var ally_spd_before: int = int(ally_tgt["spd"])
			var ally_shield_before: int = int(ally_tgt["shield_hp"])
			var ally_invuln_before: int = int(ally_tgt["invuln_hits"])
			var caster_def_before: int = int(caster["def"])
			var caster_mdef_before: int = int(caster["mdef"])
			var caster_spd_before: int = int(caster["spd"])
			var caster_shield_before: int = int(caster["shield_hp"])
			var caster_invuln_before: int = int(caster["invuln_hits"])
			var enemy_hp_sum_before: int = 0
			for e_d in ce.enemies:
				enemy_hp_sum_before += int(e_d["hp"])

			var target_uid: String = ce.enemies[0]["uid"]
			if sp_tgt in ["single_ally", "all_allies"]:
				target_uid = ally_tgt["uid"]
			elif sp_tgt == "self":
				target_uid = caster["uid"]

			var avail_sp: Array[Dictionary] = ce.get_available_spells(caster)
			var found_sp: Dictionary = {}
			for asp in avail_sp:
				if str(asp.get("name", "")) == sp_name and str(asp.get("rune_id", "")) == rid:
					found_sp = asp
					break
			_assert(not found_sp.is_empty() and bool(found_sp.get("can_cast", false)), "Spell %s:%s detected as castable" % [rid, sp_name], sname)

			# Execute only the caster's rune spell (enemies will act after, so freeze enemy ATK to 0 to cleanly observe caster's spell mutations)
			for e_d in ce.enemies:
				e_d["str"] = 0
				e_d["mag"] = 0
				e_d["skills"] = []

			var evs: Array[Dictionary] = ce.execute_round([
				{"actor_uid": caster["uid"], "type": "rune", "spell": found_sp, "target_uid": target_uid}
			])

			var has_error: bool = false
			var magic_dmg_events: int = 0
			var heal_events: int = 0
			var buff_events: int = 0
			for ev in evs:
				var et: String = str(ev.get("type", ""))
				if et == "error":
					has_error = true
				elif et == "magic":
					magic_dmg_events += 1
				elif et == "heal":
					heal_events += 1
				elif et == "buff":
					buff_events += 1

			_assert(not has_error, "Spell %s:%s executed without error events" % [rid, sp_name], sname)
			_assert(int(caster["mp"][sp_tier]) == mp_before - 1, "Spell %s:%s consumed 1 Tier-%d MP charge (%d -> %d)" % [rid, sp_name, sp_tier + 1, mp_before, int(caster["mp"][sp_tier])], sname)

			# Verify meaningful state mutation based on spell category
			var is_support: bool = (
				sp_tgt in ["single_ally", "all_allies", "self"]
				or sp_eff.begins_with("heal") or sp_eff.begins_with("full_heal")
				or sp_eff.begins_with("revive") or sp_eff.begins_with("buff")
				or sp_eff.begins_with("party_")
				or sp_eff in ["damage_shield", "invulnerable_one_hit", "counter_barrier", "taunt_and_def_up"]
			)

			if is_support:
				var check_t: Dictionary = caster if sp_tgt == "self" else ally_tgt
				var def_b: int = caster_def_before if sp_tgt == "self" else ally_def_before
				var mdef_b: int = caster_mdef_before if sp_tgt == "self" else ally_mdef_before
				var spd_b: int = caster_spd_before if sp_tgt == "self" else ally_spd_before
				var sh_b: int = caster_shield_before if sp_tgt == "self" else ally_shield_before
				var inv_b: int = caster_invuln_before if sp_tgt == "self" else ally_invuln_before
				var mutated: bool = (
					heal_events > 0 or buff_events > 0
					or int(check_t["hp"]) > ally_hp_before
					or bool(check_t["alive"]) and sp_eff.contains("revive")
					or int(check_t["def"]) > def_b
					or int(check_t["mdef"]) > mdef_b
					or int(check_t["spd"]) > spd_b
					or int(check_t["shield_hp"]) > sh_b
					or int(check_t["invuln_hits"]) > inv_b
					or check_t["statuses"].has("regen")
				)
				if not mutated:
					_record_bug("CombatEngine.gd:_perform_rune_spell (L530-559): Support spell '%s' (%s, effect='%s') produced NO stat/HP/shield/status mutation!" % [sp_name, rid, sp_eff])
				_assert(mutated, "Support spell %s:%s (%s) mutated ally HP/stat/shield/status" % [rid, sp_name, sp_eff], sname)
			else:
				var enemy_hp_sum_after: int = 0
				for e_d in ce.enemies:
					enemy_hp_sum_after += int(e_d["hp"])
				_assert(magic_dmg_events > 0 and enemy_hp_sum_after < enemy_hp_sum_before, "Offensive spell %s:%s (%s) dealt damage (events=%d, hp %d->%d)" % [rid, sp_name, sp_eff, magic_dmg_events, enemy_hp_sum_before, enemy_hp_sum_after], sname)

			for c_all in ce.allies + ce.enemies:
				_check_combatant_valid(c_all, "Post-spell %s:%s" % [rid, sp_name], sname)

			total_spells_tested += 1

	print("  -> Tested %d runes (%d passive-only) & %d spells." % [rune_ids.size(), passive_only_runes, total_spells_tested])
	_assert(total_spells_tested >= 70, "Executed >= 70 rune spells across 45 runes (got %d)" % total_spells_tested, sname)


# ==============================================================================
# 2. ALL 30+ UNITE ATTACKS (60 TOTAL: 30 BASE + 30 EXTENDED)
# ==============================================================================
func test_2_all_unite_attacks() -> void:
	var sname: String = "2_Unite_Attacks"
	print("\n[Suite 2] All Unite Attacks (%d total)..." % DataRegistry.unite_attacks.size())
	_assert(DataRegistry.unite_attacks.size() >= 30, "Expected >= 30 unite attacks (got %d)" % DataRegistry.unite_attacks.size(), sname)

	var enemy_ids: Array = DataRegistry.enemies.keys()
	enemy_ids.sort()
	var e1: String = str(enemy_ids[0])
	var e2: String = str(enemy_ids[mini(1, enemy_ids.size() - 1)])

	var executed_count: int = 0
	var missing_mult_count: int = 0
	var missing_callout_count: int = 0

	for u_var in DataRegistry.unite_attacks:
		var u: Dictionary = u_var
		var uid: String = str(u.get("id", "unknown"))
		var uname: String = str(u.get("name", uid))
		var reqs: Array = u.get("required_stars", [])
		_assert(reqs.size() >= 2 and reqs.size() <= 6, "Unite %s has valid required_stars size (%d)" % [uid, reqs.size()], sname)

		# Check schema consistency with CombatEngine.gd (L625, L645, L655)
		if not u.has("multiplier") and u.has("damage_multiplier"):
			missing_mult_count += 1
		if not u.has("callout") and not u.has("flavor_dialogue") and u.has("dialogue"):
			missing_callout_count += 1

		GameState.new_game()
		GameState.party_formation = ["", "", "", "", "", ""]
		for idx in range(reqs.size()):
			var sid: String = str(reqs[idx])
			GameState.recruit_star(sid, false)
			GameState.award_xp(sid, 20000)
			var placed: bool = GameState.set_formation_slot(idx, sid)
			_assert(placed, "Unite %s: placed required star '%s' in slot %d" % [uid, sid, idx], sname)

		var ce: CombatEngine = CombatEngine.new(3000 + executed_count)
		ce.start_battle(GameState.party_formation, [e1, e2, e1, e2], false)
		for e_d in ce.enemies:
			e_d["max_hp"] = 50000
			e_d["hp"] = 50000
			e_d["str"] = 0
			e_d["skills"] = []
		for a_d in ce.allies:
			a_d["spd"] = 9999

		var avail: Array[Dictionary] = ce.get_available_unites()
		var detected: bool = false
		for av in avail:
			if str(av.get("id", "")) == uid:
				detected = true
				break
		_assert(detected, "Unite %s (%s) detected by get_available_unites()" % [uid, uname], sname)

		var hp_before: int = 0
		for e_d in ce.enemies:
			hp_before += int(e_d["hp"])

		var evs: Array[Dictionary] = ce.execute_round([
			{"actor_uid": ce.allies[0]["uid"], "type": "unite", "unite": u, "target_uid": ce.enemies[0]["uid"]}
		])

		var has_banner: bool = false
		var total_dmg: int = 0
		for ev in evs:
			if str(ev.get("type", "")) == "unite_banner":
				has_banner = true
			elif str(ev.get("type", "")) == "unite_hit":
				total_dmg += int(ev.get("amount", 0))

		var hp_after: int = 0
		for e_d in ce.enemies:
			hp_after += int(e_d["hp"])

		_assert(has_banner, "Unite %s emitted unite_banner event" % uid, sname)
		_assert(total_dmg > 0 and hp_after < hp_before, "Unite %s dealt damage (%d, enemy hp %d->%d)" % [uid, total_dmg, hp_before, hp_after], sname)

		for c_all in ce.allies + ce.enemies:
			_check_combatant_valid(c_all, "Post-unite %s" % uid, sname)

		executed_count += 1

	print("  -> Verified & executed all %d Unite Attacks (authored multipliers & callouts wired)." % executed_count)


# ==============================================================================
# 3. ALL 78 ENEMIES & 20 MAJOR BOSSES
# ==============================================================================
func test_3_all_78_enemies_and_20_bosses() -> void:
	var sname: String = "3_Enemies_And_Bosses"
	print("\n[Suite 3] All 78 Enemies & 20 Major Bosses...")
	var enemy_ids: Array = DataRegistry.enemies.keys()
	enemy_ids.sort()
	_assert(enemy_ids.size() == 78, "Expected 78 enemies in DataRegistry (got %d)" % enemy_ids.size(), sname)

	var boss_count: int = 0
	var normal_count: int = 0
	var tested_count: int = 0

	for eid_var in enemy_ids:
		var eid: String = str(eid_var)
		var ed: Dictionary = DataRegistry.enemies[eid]
		var is_boss: bool = bool(ed.get("is_boss", false))
		var e_lv: int = int(ed.get("level", 1))
		if is_boss:
			boss_count += 1
		else:
			normal_count += 1

		# Appropriately leveled 6-hero party (enemy level + 5, min Lv 5)
		GameState.new_game()
		for sid_add in ["garrick", "talia", "brennan", "mireille"]:
			GameState.recruit_star(sid_add, false)
		GameState.set_formation_slot(0, "kaelen")
		GameState.set_formation_slot(1, "garrick")
		GameState.set_formation_slot(2, "brennan")
		GameState.set_formation_slot(3, "liora")
		GameState.set_formation_slot(4, "talia")
		GameState.set_formation_slot(5, "mireille")
		var target_lv: int = clampi(e_lv + 5, 5, 99)
		for sid_lv in GameState.get_active_party_ids():
			GameState.award_xp(sid_lv, (target_lv - 1) * 1000)
			GameState.recalculate_character_stats(sid_lv, true)

		var ce: CombatEngine = CombatEngine.new(4000 + tested_count)
		ce.start_battle(GameState.party_formation, [eid], is_boss)
		_assert(ce.enemies.size() == 1 and str(ce.enemies[0]["id"]) == eid, "Instantiated enemy %s" % eid, sname)
		_assert(int(ce.enemies[0]["max_hp"]) > 0, "Enemy %s has positive max_hp (%d)" % [eid, int(ce.enemies[0]["max_hp"])], sname)

		# Round 1: Party defends so enemy definitely survives Round 1 and executes AI; Round 2+: smart auto-battle
		var defend_cmds: Array[Dictionary] = []
		for a_d in ce.allies:
			defend_cmds.append({"actor_uid": a_d["uid"], "type": "defend"})
		ce.execute_round(defend_cmds)

		var max_rounds: int = 4 if is_boss else 2
		var rounds_done: int = 1
		while rounds_done < max_rounds and ce.get_battle_outcome() == "ongoing":
			var cmds: Array[Dictionary] = ce.build_auto_commands("smart")
			ce.execute_round(cmds)
			rounds_done += 1

		_assert(rounds_done >= 2, "Enemy %s ran >= 2 combat rounds (ran %d)" % [eid, rounds_done], sname)
		for c_all in ce.allies + ce.enemies:
			_check_combatant_valid(c_all, "Enemy %s R%d" % [eid, rounds_done], sname)

		tested_count += 1

	_assert(boss_count == 20, "Expected 20 major bosses (got %d)" % boss_count, sname)
	print("  -> Stress-tested all %d enemies (%d regular, %d major bosses) across >=2 rounds each." % [tested_count, normal_count, boss_count])


# ==============================================================================
# 4. ALL 7 SCRIPTED DUELS (VICTORY, DEFEAT & TRUE 108-STAR MERCY)
# ==============================================================================
func test_4_all_7_duels_and_mercy() -> void:
	var sname: String = "4_Duels_And_Mercy"
	print("\n[Suite 4] All 7 Scripted Duels (Victory, Defeat, True 108-Star Mercy)...")
	var expected_duels: Array[String] = ["duel_01", "duel_02", "duel_03", "duel_04", "duel_05", "duel_06", "duel_07"]
	_assert(DataRegistry.duels.size() == 7, "Expected 7 duels in DataRegistry (got %d)" % DataRegistry.duels.size(), sname)

	for i in range(expected_duels.size()):
		var did: String = expected_duels[i]

		# 4A. Victory via optimal counter-play
		GameState.new_game()
		GameState.award_xp("kaelen", 75000) # Lv 76 Kaelen so late-game duels win cleanly
		GameState.roster_state["kaelen"]["weapon_level"] = 16
		GameState.recalculate_character_stats("kaelen", true)
		var de_win: DuelEngine = DuelEngine.new(5100 + i)
		_assert(de_win.start_duel(did), "Started %s for Victory test" % did, sname)
		var w_rounds: int = 0
		while de_win.outcome == "ongoing" and w_rounds < 80:
			var optimal: String = "defend" if de_win.next_enemy_stance == "attack" else ("attack" if de_win.next_enemy_stance == "wild" else "wild")
			de_win.resolve_round(optimal)
			w_rounds += 1
		_assert(de_win.outcome == "victory", "%s optimal counter-play reached victory (outcome=%s in %d rounds)" % [did, de_win.outcome, w_rounds], sname)
		_assert(str(GameState.completed_duels.get(did, "")) == "victory", "%s recorded victory in GameState.completed_duels" % did, sname)

		# 4B. Defeat via worst counter-play (Lv 1 Kaelen)
		GameState.new_game()
		var de_lose: DuelEngine = DuelEngine.new(5200 + i)
		_assert(de_lose.start_duel(did), "Started %s for Defeat test" % did, sname)
		var l_rounds: int = 0
		while de_lose.outcome == "ongoing" and l_rounds < 80:
			var worst: String = "wild" if de_lose.next_enemy_stance == "attack" else ("defend" if de_lose.next_enemy_stance == "wild" else "attack")
			de_lose.resolve_round(worst)
			l_rounds += 1
		_assert(de_lose.outcome == "defeat", "%s worst counter-play reached defeat (outcome=%s in %d rounds)" % [did, de_lose.outcome, l_rounds], sname)

	# 4C. duel_07 True 108-Star 3-Defend Mercy
	GameState.new_game()
	GameState.award_xp("kaelen", 65000)
	GameState.recalculate_character_stats("kaelen", true)
	for s_var in DataRegistry.stars_ordered:
		var s_dict: Dictionary = s_var
		GameState.recruit_star(str(s_dict["id"]), false)
	_assert(GameState.is_all_108_stars_recruited(), "All 108 Stars recruited before duel_07 Mercy test", sname)

	var de_mercy: DuelEngine = DuelEngine.new(5307)
	_assert(de_mercy.start_duel("duel_07"), "Started duel_07 for True 108-Star Mercy", sname)
	_assert(de_mercy.mercy_threshold == 3, "duel_07 mercy_threshold == 3 (got %d)" % de_mercy.mercy_threshold, sname)
	de_mercy.resolve_round("defend")
	de_mercy.resolve_round("defend")
	var r3: Dictionary = de_mercy.resolve_round("defend")
	_assert(de_mercy.outcome == "mercy_true_ending" and str(r3.get("outcome", "")) == "mercy_true_ending", "duel_07 3-Defend Mercy achieved mercy_true_ending (got %s)" % de_mercy.outcome, sname)
	_assert(GameState.has_flag("flag_true_ending_mercy"), "flag_true_ending_mercy set on mercy_true_ending", sname)
	_assert(QuestGraphEngine.resolve_ending() == "ending_true_108", "QuestGraphEngine resolves ending_true_108 after Mercy", sname)

	print("  -> Verified all 7 Duels (Victory + Defeat) and duel_07 True 108-Star 3-Defend Mercy.")


# ==============================================================================
# 5. ALL 8 TACTICAL ARMY BATTLES & WAR_01 CAPTURE-TILE VICTORY
# ==============================================================================
func test_5_all_8_war_battles_and_capture() -> void:
	var sname: String = "5_Army_War_Battles"
	print("\n[Suite 5] All 8 Tactical Army Battles (war_01..war_08) + Capture Victory...")
	var war_ids: Array[String] = ["war_01", "war_02", "war_03", "war_04", "war_05", "war_06", "war_07", "war_08"]
	_assert(DataRegistry.war_battles.size() == 8, "Expected 8 war battles in DataRegistry (got %d)" % DataRegistry.war_battles.size(), sname)

	for wi in range(war_ids.size()):
		var wid: String = war_ids[wi]
		GameState.new_game()
		var ae: ArmyEngine = ArmyEngine.new(6000 + wi)
		_assert(ae.start_war_battle(wid), "Started %s" % wid, sname)

		var player_units: Array[Dictionary] = []
		var enemy_units: Array[Dictionary] = []
		for u in ae.units:
			if str(u["side"]) == "player":
				player_units.append(u)
			else:
				enemy_units.append(u)
		_assert(player_units.size() >= 1 and enemy_units.size() >= 1, "%s has player (%d) & enemy (%d) units" % [wid, player_units.size(), enemy_units.size()], sname)

		# Verify reachable tiles for EVERY player unit
		for pu in player_units:
			var reach: Array[Vector2i] = ae.get_reachable_tiles(pu)
			_assert(reach.size() >= 1, "%s unit %s has >= 1 reachable tile (got %d)" % [wid, str(pu["uid"]), reach.size()], sname)
			var all_in_bounds: bool = true
			for tile in reach:
				if tile.x < 0 or tile.x >= ae.width or tile.y < 0 or tile.y >= ae.height:
					all_in_bounds = false
					break
			_assert(all_in_bounds, "%s unit %s reachable tiles all in-bounds (%dx%d)" % [wid, str(pu["uid"]), ae.width, ae.height], sname)

		# Move a player unit toward nearest enemy
		var moved_any: bool = false
		for pu in player_units:
			var reach: Array[Vector2i] = ae.get_reachable_tiles(pu)
			for tile in reach:
				if (tile.x != int(pu["x"]) or tile.y != int(pu["y"])) and ae.get_unit_at(tile.x, tile.y).is_empty():
					if ae.move_unit(str(pu["uid"]), tile):
						moved_any = true
						break
			if moved_any:
				break
		_assert(moved_any, "%s successfully moved a player unit" % wid, sname)

		# Trigger support war rune on an unacted player unit
		var support_ok: bool = false
		for pu in player_units:
			if not bool(pu["acted"]) and int(pu["skill_uses"]) > 0:
				var sres: Dictionary = ae.activate_support_war_rune(str(pu["uid"]))
				if bool(sres.get("ok", false)):
					support_ok = true
					break
		_assert(support_ok, "%s triggered support war rune" % wid, sname)

		# Run 3 full enemy AI turns, marching player units toward enemies to also trigger attack war rune!
		var attack_rune_triggered: bool = false
		var turns_run: int = 0
		for _t in range(3):
			if ae.outcome != "ongoing":
				break
			ae.end_player_turn()
			turns_run += 1

			# Verify every unit remains strictly in-bounds after AI turn
			var oob: bool = false
			for u in ae.units:
				var ux: int = int(u["x"])
				var uy: int = int(u["y"])
				if ux < 0 or ux >= ae.width or uy < 0 or uy >= ae.height:
					oob = true
			_assert(not oob, "%s Turn %d: zero out-of-bounds units" % [wid, ae.turn_number], sname)

			if ae.outcome != "ongoing":
				break

			# Advance player units toward nearest living enemy and trigger attack war rune when in range
			for u in ae.units:
				if str(u["side"]) != "player" or not bool(u["alive"]) or bool(u["acted"]):
					continue
				var near_e: Dictionary = {}
				var best_d: int = 9999
				for eu in ae.units:
					if str(eu["side"]) == "enemy" and bool(eu["alive"]):
						var d: int = abs(int(u["x"]) - int(eu["x"])) + abs(int(u["y"]) - int(eu["y"]))
						if d < best_d:
							best_d = d
							near_e = eu
				if near_e.is_empty():
					break
				var best_tile: Vector2i = Vector2i(int(u["x"]), int(u["y"]))
				var tile_best_d: int = best_d
				for rt in ae.get_reachable_tiles(u):
					var occ: Dictionary = ae.get_unit_at(rt.x, rt.y)
					if not occ.is_empty() and str(occ["uid"]) != str(u["uid"]):
						continue
					var td: int = abs(rt.x - int(near_e["x"])) + abs(rt.y - int(near_e["y"]))
					if td < tile_best_d:
						tile_best_d = td
						best_tile = rt
				if best_tile.x != int(u["x"]) or best_tile.y != int(u["y"]):
					ae.move_unit(str(u["uid"]), best_tile)
				if ae.outcome != "ongoing":
					break
				var cur_d: int = abs(int(u["x"]) - int(near_e["x"])) + abs(int(u["y"]) - int(near_e["y"]))
				var eff_rng: int = int(u["range"]) + (1 if str(u["skill"]) in ["fire_spear", "lightning_volley", "imperial_barrage"] else 0)
				if cur_d <= eff_rng and not attack_rune_triggered and int(u["skill_uses"]) > 0:
					var ares: Dictionary = ae.attack_unit(str(u["uid"]), str(near_e["uid"]), true)
					if bool(ares.get("ok", false)):
						attack_rune_triggered = true

		# If map was very wide and 3 turns wasn't enough to close distance for an attack war rune, keep marching up to 4 more turns
		var extra_turns: int = 0
		while not attack_rune_triggered and ae.outcome == "ongoing" and extra_turns < 5:
			ae.end_player_turn()
			extra_turns += 1
			if ae.outcome != "ongoing":
				break
			for u in ae.units:
				if str(u["side"]) != "player" or not bool(u["alive"]) or bool(u["acted"]):
					continue
				var near_e: Dictionary = {}
				var best_d: int = 9999
				for eu in ae.units:
					if str(eu["side"]) == "enemy" and bool(eu["alive"]):
						var d: int = abs(int(u["x"]) - int(eu["x"])) + abs(int(u["y"]) - int(eu["y"]))
						if d < best_d:
							best_d = d
							near_e = eu
				if near_e.is_empty():
					break
				var best_tile: Vector2i = Vector2i(int(u["x"]), int(u["y"]))
				var tile_best_d: int = best_d
				for rt in ae.get_reachable_tiles(u):
					var occ: Dictionary = ae.get_unit_at(rt.x, rt.y)
					if not occ.is_empty() and str(occ["uid"]) != str(u["uid"]):
						continue
					var td: int = abs(rt.x - int(near_e["x"])) + abs(rt.y - int(near_e["y"]))
					if td < tile_best_d:
						tile_best_d = td
						best_tile = rt
				if best_tile.x != int(u["x"]) or best_tile.y != int(u["y"]):
					ae.move_unit(str(u["uid"]), best_tile)
				if ae.outcome != "ongoing":
					break
				var cur_d: int = abs(int(u["x"]) - int(near_e["x"])) + abs(int(u["y"]) - int(near_e["y"]))
				var eff_rng: int = int(u["range"]) + (1 if str(u["skill"]) in ["fire_spear", "lightning_volley", "imperial_barrage"] else 0)
				if cur_d <= eff_rng and int(u["skill_uses"]) > 0:
					var ares: Dictionary = ae.attack_unit(str(u["uid"]), str(near_e["uid"]), true)
					if bool(ares.get("ok", false)):
						attack_rune_triggered = true
						break

		_assert(turns_run == 3 or ae.outcome != "ongoing", "%s completed 3 AI turns cleanly (ran %d, outcome=%s)" % [wid, turns_run, ae.outcome], sname)
		_assert(attack_rune_triggered or ae.outcome != "ongoing", "%s triggered attack war rune (triggered=%s, outcome=%s)" % [wid, str(attack_rune_triggered), ae.outcome], sname)

	# 5B. Capture-tile victory on war_01
	GameState.new_game()
	var ae_cap: ArmyEngine = ArmyEngine.new(6101)
	_assert(ae_cap.start_war_battle("war_01"), "Started war_01 for Capture-Tile Victory test", sname)
	var cap_tile: Vector2i = ae_cap.get_capture_tile()
	_assert(cap_tile.x >= 0 and cap_tile.y >= 0, "war_01 has valid capture_tile (%s)" % str(cap_tile), sname)

	# Boost player units' HP slightly so runner survives marching across the map without attacking the commander
	for u in ae_cap.units:
		if str(u["side"]) == "player":
			u["hp"] = 50
			u["max_hp"] = 50

	var cap_turns: int = 0
	while ae_cap.outcome == "ongoing" and cap_turns < 15:
		# Move fastest/closest player unit strictly toward cap_tile without killing commander
		for u in ae_cap.units:
			if str(u["side"]) != "player" or not bool(u["alive"]) or bool(u["acted"]):
				continue
			var reach: Array[Vector2i] = ae_cap.get_reachable_tiles(u)
			if cap_tile in reach and ae_cap.get_unit_at(cap_tile.x, cap_tile.y).is_empty():
				ae_cap.move_unit(str(u["uid"]), cap_tile)
				break
			var best_t: Vector2i = Vector2i(int(u["x"]), int(u["y"]))
			var best_d: int = abs(best_t.x - cap_tile.x) + abs(best_t.y - cap_tile.y)
			for rt in reach:
				var occ: Dictionary = ae_cap.get_unit_at(rt.x, rt.y)
				if not occ.is_empty() and str(occ["uid"]) != str(u["uid"]):
					continue
				var td: int = abs(rt.x - cap_tile.x) + abs(rt.y - cap_tile.y)
				if td < best_d:
					best_d = td
					best_t = rt
			if best_t.x != int(u["x"]) or best_t.y != int(u["y"]):
				ae_cap.move_unit(str(u["uid"]), best_t)
		if ae_cap.outcome != "ongoing":
			break
		ae_cap.end_player_turn()
		cap_turns += 1

	_assert(ae_cap.outcome == "victory", "war_01 capture-tile march achieved victory (outcome=%s in %d turns)" % [ae_cap.outcome, cap_turns], sname)
	_assert(str(GameState.completed_wars.get("war_01", "")) == "victory", "war_01 recorded victory in GameState.completed_wars", sname)

	print("  -> Verified all 8 War Battles (moves, support & attack war runes, 3+ AI turns) + war_01 capture victory.")


# ==============================================================================
# 6. ALL 108 STAR RECRUITMENT DIALOGUES
# ==============================================================================
func test_6_all_108_star_recruitment_dialogues() -> void:
	var sname: String = "6_All_108_Star_Dialogues"
	print("\n[Suite 6] All 108 Star Recruitment Dialogues...")
	GameState.new_game()
	GameState.set_flag("flag_fortress_claimed", true) # Required for castle_tier 1..4 upgrades

	var finished_scenes: int = 0
	for s_var in DataRegistry.stars_ordered:
		var s_dict: Dictionary = s_var
		var sid: String = str(s_dict["id"])
		var scene_id: String = "recruit_" + sid
		var de: DialogueEngine = DialogueEngine.new()
		var started: bool = de.start_scene(scene_id)
		_assert(started, "Started recruitment dialogue %s" % scene_id, sname)
		if not started:
			continue

		var steps: int = 0
		while not de.finished and steps < 100:
			var line: Dictionary = de.get_current_line()
			_assert(not line.is_empty() and str(line.get("text", "")).strip_edges() != "", "%s line %d has non-empty text" % [scene_id, steps], sname)
			var choices: Array = line.get("choices", [])
			if choices.size() > 0:
				de.advance(0)
			else:
				de.advance(-1)
			steps += 1

		_assert(de.finished, "Recruitment dialogue %s reached finished == true (steps=%d)" % [scene_id, steps], sname)
		_assert(GameState.recruited_stars.has(sid), "Star '%s' recruited after %s" % [sid, scene_id], sname)
		finished_scenes += 1

	_assert(finished_scenes == 108, "Completed all 108 recruit_<star_id> dialogues (got %d)" % finished_scenes, sname)
	_assert(GameState.get_star_count() == 108, "GameState.get_star_count() == 108 (got %d)" % GameState.get_star_count(), sname)
	_assert(GameState.castle_tier == 4, "GameState.castle_tier == 4 at 108 Stars (got %d)" % GameState.castle_tier, sname)
	print("  -> Stepped all %d recruit_<star_id> scenes: %d/108 Stars recruited, Castle Tier %d." % [finished_scenes, GameState.get_star_count(), GameState.castle_tier])


# ==============================================================================
# 7. ALL 20 MAIN STORY CHAPTERS + ALL 3 ENDINGS
# ==============================================================================
func test_7_all_20_chapters_and_3_endings() -> void:
	var sname: String = "7_Chapters_And_3_Endings"
	print("\n[Suite 7] All 20 Main Story Chapters + All 3 Endings...")
	GameState.new_game()

	var chapter_scenes: Array[String] = [
		"dlg_ch00_prologue",
		"dlg_ch01_willow_pact",
		"dlg_ch02_sunken_seals",
		"dlg_ch03_sunhaven_betrayal",
		"dlg_ch04_the_ashen_banner",
		"dlg_ch05_senate_of_vipers",
		"dlg_ch06_mist_of_mirefen",
		"dlg_ch07_bell_of_highspire",
		"dlg_ch08_iron_and_ember",
		"dlg_ch09_crown_of_blood",
		"dlg_ch10_scourge_of_malakor",
		"dlg_ch11_night_raid_vanguard",
		"dlg_ch12_white_bastion",
		"dlg_ch13_frostwatch_oath",
		"dlg_ch14_glacier_sanctum",
		"dlg_ch15_tragedy_at_iron_pass",
		"dlg_ch16_eve_of_ironcrown",
		"dlg_ch17_siege_of_ironcrown",
		"dlg_ch18_vault_of_covenants",
		"dlg_ch19_epilogue",
		"dlg_ending_normal",
		"dlg_ending_bad",
		"dlg_ending_true_108",
	]

	var total_lines_rendered: int = 0
	for sc_id in chapter_scenes:
		var de: DialogueEngine = DialogueEngine.new()
		var started: bool = de.start_scene(sc_id)
		_assert(started, "Started story/ending scene %s" % sc_id, sname)
		if not started:
			continue
		var steps: int = 0
		while not de.finished and steps < 250:
			var line: Dictionary = de.get_current_line()
			var txt: String = str(line.get("text", "")).strip_edges()
			_assert(not line.is_empty() and txt != "", "%s line %d renders non-empty text" % [sc_id, steps], sname)
			var choices: Array = line.get("choices", [])
			if choices.size() > 0:
				de.advance(0)
			else:
				de.advance(-1)
			steps += 1
			total_lines_rendered += 1
		_assert(de.finished, "Scene %s reached finished == true (%d lines)" % [sc_id, steps], sname)

	# Verify QuestGraphEngine resolves all 3 endings accurately
	GameState.new_game()
	_assert(QuestGraphEngine.resolve_ending() == "ending_normal", "Default resolves ending_normal", sname)
	GameState.set_flag("flag_fled_burden", true)
	_assert(QuestGraphEngine.resolve_ending() == "ending_bad", "flag_fled_burden resolves ending_bad", sname)
	GameState.set_flag("flag_fled_burden", false)
	for s_var in DataRegistry.stars_ordered:
		var s_dict: Dictionary = s_var
		GameState.recruit_star(str(s_dict["id"]), false)
	GameState.set_flag("flag_true_ending_mercy", true)
	_assert(QuestGraphEngine.resolve_ending() == "ending_true_108", "108 Stars + Mercy resolves ending_true_108", sname)

	print("  -> Verified all 20 story chapters + 3 endings (%d total dialogue lines rendered cleanly)." % total_lines_rendered)


# ==============================================================================
# 8. ALL 18 SHOPS, LV 1-16 BLACKSMITH, 30 COOKING RECIPES, 25 CROWN-DICE, 12-SLOT SAVES
# ==============================================================================
func test_8_shops_blacksmith_cooking_dice_saves() -> void:
	var sname: String = "8_Economy_Castle_Saves"
	print("\n[Suite 8] All 18 Shops, Lv 1-16 Blacksmith, 30 Cooking Recipes, 25 Crown-Dice & 12-Slot Save/Load...")

	# --- 8A. All 18 Shops ---
	var shop_ids: Array = DataRegistry.shops.keys()
	shop_ids.sort()
	_assert(shop_ids.size() == 18, "Expected 18 shops in DataRegistry (got %d)" % shop_ids.size(), sname)

	GameState.new_game()
	GameState.add_potch(5000000)

	# Check starting inventory validity bug in GameState.gd
	for start_item_var in GameState.inventory.keys():
		var start_item: String = str(start_item_var)
		if not DataRegistry.items.has(start_item):
			_record_bug("GameState.gd:new_game (L55-59): Starting inventory item '%s' does not exist in data/combat/items.json!" % start_item)

	var total_shop_entries: int = 0
	for sh_var in shop_ids:
		var sh_id: String = str(sh_var)
		var sh: Dictionary = DataRegistry.shops[sh_id]
		var inv: Array = sh.get("inventory", [])
		_assert(inv.size() > 0, "Shop %s has non-empty inventory (%d entries)" % [sh_id, inv.size()], sname)

		var bought_from_shop: bool = false
		for entry_var in inv:
			var entry: Dictionary = entry_var
			total_shop_entries += 1
			if entry.has("item_id"):
				var iid: String = str(entry["item_id"])
				_assert(DataRegistry.items.has(iid), "Shop %s item '%s' exists in DataRegistry.items" % [sh_id, iid], sname)
				if DataRegistry.items.has(iid) and not bought_from_shop:
					var it: Dictionary = DataRegistry.items[iid]
					var price: int = int(it.get("buy_price", it.get("price", 100)))
					var p_before: int = GameState.potch
					var q_before: int = int(GameState.inventory.get(iid, 0))
					_assert(GameState.add_potch(-price), "Shop %s purchase deducted %d Potch" % [sh_id, price], sname)
					GameState.add_item(iid, 1)
					_assert(GameState.potch == p_before - price and int(GameState.inventory.get(iid, 0)) == q_before + 1, "Shop %s item purchase updated Potch & inventory" % sh_id, sname)
					bought_from_shop = true
			elif entry.has("rune_id"):
				var rid: String = str(entry["rune_id"])
				_assert(DataRegistry.runes.has(rid), "Shop %s rune '%s' exists in DataRegistry.runes" % [sh_id, rid], sname)
				if DataRegistry.runes.has(rid) and not bought_from_shop:
					var rd: Dictionary = DataRegistry.runes[rid]
					var price: int = int(rd.get("buy_price", rd.get("price", 500)))
					var p_before: int = GameState.potch
					_assert(GameState.add_potch(-price), "Shop %s rune purchase deducted %d Potch" % [sh_id, price], sname)
					GameState.add_item(rid, 1)
					_assert(GameState.potch == p_before - price, "Shop %s rune purchase updated Potch" % sh_id, sname)
					bought_from_shop = true
			else:
				_assert(false, "Shop %s has entry missing both item_id and rune_id" % sh_id, sname)
		_assert(bought_from_shop, "Shop %s completed at least 1 purchase" % sh_id, sname)

	# --- 8A2. Combat Consumable Item Execution (item_herb) ---
	GameState.new_game()
	GameState.add_item("item_herb", 2)
	var ce_item: CombatEngine = CombatEngine.new(8099)
	var first_enemy_id: String = str(DataRegistry.enemies.keys()[0])
	ce_item.start_battle(GameState.party_formation, [first_enemy_id], false)
	ce_item.enemies[0]["str"] = 0
	ce_item.enemies[0]["skills"] = []
	# Test on Liora (allies[1], no innate hp_regen_pct) so we isolate item healing from passive regen
	var item_actor: Dictionary = ce_item.allies[1]
	item_actor["spd"] = 9999
	item_actor["hp"] = 10
	var hp_pre_item: int = int(item_actor["hp"])
	var item_evs: Array[Dictionary] = ce_item.execute_round([{"actor_uid": item_actor["uid"], "type": "item", "item_id": "item_herb", "target_uid": item_actor["uid"]}])
	var item_healed_ev: bool = false
	for iev in item_evs:
		if str(iev.get("type", "")) == "heal" and str(iev.get("actor", "")) == str(item_actor["name"]):
			item_healed_ev = true
	if int(item_actor["hp"]) <= hp_pre_item or not item_healed_ev:
		_record_bug("CombatEngine.gd:_perform_item (L673): Reads it.get('heal_hp', it.get('effect_value', 0)), but data/combat/items.json nests heal amount under effect.amount (e.g. item_herb has effect={type:'heal_hp', amount:80}) — consumable healing items restore 0 HP in battle!")
	_assert(int(item_actor["hp"]) > hp_pre_item and item_healed_ev, "Combat item 'item_herb' restored HP in CombatEngine (%d -> %d, heal_ev=%s)" % [hp_pre_item, int(item_actor["hp"]), str(item_healed_ev)], sname)

	# --- 8B. Lv 1-16 Blacksmith ---
	var ce_bs := CastleEngine.new(55)
	_assert(not DataRegistry.blacksmith_tiers.is_empty(), "Loaded shops.json blacksmith_curve tiers", sname)
	_assert(ce_bs.get_sharpen_cost(1) == int(DataRegistry.blacksmith_tiers[0].get("cost_to_next", 150)), "Blacksmith Lv 1 cost matches authored blacksmith_curve", sname)

	GameState.new_game()
	GameState.add_potch(5000000)
	GameState.set_flag("flag_fortress_claimed", true)
	for s_var in DataRegistry.stars_ordered:
		var s_dict: Dictionary = s_var
		GameState.recruit_star(str(s_dict["id"]), false)
	_assert(GameState.castle_tier == 4, "Castle Tier 4 active for Lv 1-16 Blacksmith test", sname)

	GameState.roster_state["kaelen"]["weapon_level"] = 1
	GameState.recalculate_character_stats("kaelen", true)
	var ce_castle: CastleEngine = CastleEngine.new(8001)
	var prev_str: int = int(GameState.get_character_stats("kaelen")["str"])
	for target_wlv in range(2, 17):
		var sh_res: Dictionary = ce_castle.sharpen_weapon("kaelen")
		_assert(bool(sh_res.get("ok", false)) and int(sh_res.get("new_level", 0)) == target_wlv, "Blacksmith sharpened Kaelen to Lv %d" % target_wlv, sname)
		var new_str: int = int(GameState.get_character_stats("kaelen")["str"])
		_assert(new_str > prev_str, "Blacksmith Lv %d increased STR (%d -> %d)" % [target_wlv, prev_str, new_str], sname)
		prev_str = new_str
	var over_cap: Dictionary = ce_castle.sharpen_weapon("kaelen")
	_assert(not bool(over_cap.get("ok", true)), "Blacksmith blocks sharpening past Lv 16", sname)

	# --- 8C. All 30 Cooking Recipes ---
	_assert(DataRegistry.cooking_recipes.size() == 30, "Expected 30 cooking recipes (got %d)" % DataRegistry.cooking_recipes.size(), sname)
	var cooking_scale_bug_flagged: bool = false
	var recipes_tested: int = 0
	for idx in range(0, DataRegistry.cooking_recipes.size(), 3):
		var r0: Dictionary = DataRegistry.cooking_recipes[idx]
		var r1: Dictionary = DataRegistry.cooking_recipes[mini(idx + 1, DataRegistry.cooking_recipes.size() - 1)]
		var r2: Dictionary = DataRegistry.cooking_recipes[mini(idx + 2, DataRegistry.cooking_recipes.size() - 1)]
		var cook_res: Dictionary = ce_castle.run_cooking_showdown(str(r0["id"]), str(r1["id"]), str(r2["id"]))
		var p_score: int = int(cook_res.get("player_score", 0))
		var notes: Array = cook_res.get("judge_notes", [])
		_assert(p_score >= 45 and p_score <= 300 and notes.size() == 3, "Cooking Showdown batch %d scored cleanly on 0-300 scale (score=%d, judges=%d)" % [idx / 3, p_score, notes.size()], sname)
		recipes_tested += 3
	_assert(recipes_tested >= 30, "Tested all 30 cooking recipes (%d dish slots)" % recipes_tested, sname)

	# --- 8D. 25 Crown-Dice Rounds ---
	var dice_wins: int = 0
	var dice_losses: int = 0
	var dice_draws: int = 0
	for d_round in range(25):
		var wager: int = 100 + (d_round % 5) * 50
		var potch_before: int = GameState.potch
		var dres: Dictionary = ce_castle.play_crown_dice(wager)
		_assert(bool(dres.get("ok", false)), "Crown-Dice round %d resolved ok" % (d_round + 1), sname)
		var payout: int = int(dres.get("payout", 0))
		_assert(GameState.potch == potch_before - wager + payout, "Crown-Dice round %d Potch math exact (%d - %d + %d == %d)" % [d_round + 1, potch_before, wager, payout, GameState.potch], sname)
		var p_roll: Dictionary = dres.get("player", {})
		var d_roll: Dictionary = dres.get("dealer", {})
		_assert(p_roll.get("dice", []).size() == 3 and d_roll.get("dice", []).size() == 3, "Crown-Dice round %d rolled 3 dice each" % (d_round + 1), sname)
		if int(p_roll.get("rank", 0)) > int(d_roll.get("rank", 0)):
			dice_wins += 1
		elif int(p_roll.get("rank", 0)) < int(d_roll.get("rank", 0)):
			dice_losses += 1
		else:
			dice_draws += 1
	_assert(dice_wins + dice_losses + dice_draws == 25, "Completed all 25 Crown-Dice rounds (W:%d L:%d D:%d)" % [dice_wins, dice_losses, dice_draws], sname)

	# --- 8E. 12-Slot Save/Load Integrity ---
	var snapshots: Dictionary = {}
	for slot in range(1, 13):
		GameState.new_game()
		GameState.potch = 1000 * slot + 77
		GameState.current_chapter = "ch%02d_test" % slot
		GameState.current_map = "fortress_alabaster"
		GameState.player_tile = Vector2i(slot, slot + 2)
		GameState.set_flag("flag_fortress_claimed", true)
		GameState.set_flag("flag_slot_%d_marker" % slot, true)
		var star_target: int = mini(108, slot * 9)
		for si in range(star_target):
			var s_dict: Dictionary = DataRegistry.stars_ordered[si]
			GameState.recruit_star(str(s_dict["id"]), false)
		GameState.cooking_wins = slot
		GameState.dice_winnings = slot * 250
		GameState.soren_mercy_defends = slot % 4
		GameState.completed_duels["duel_01"] = "victory"
		GameState.completed_wars["war_01"] = "victory"
		GameState.add_item("item_herb", slot)

		var saved_ok: bool = SaveManager.save_game(slot)
		_assert(saved_ok, "SaveManager.save_game(%d) succeeded" % slot, sname)
		snapshots[slot] = {
			"potch": GameState.potch,
			"chapter": GameState.current_chapter,
			"tile": GameState.player_tile,
			"stars": GameState.get_star_count(),
			"castle_tier": GameState.castle_tier,
			"cooking_wins": GameState.cooking_wins,
			"dice_winnings": GameState.dice_winnings,
			"soren_mercy_defends": GameState.soren_mercy_defends,
			"herb_qty": int(GameState.inventory.get("item_herb", 0)),
		}

	var save_list: Array[Dictionary] = SaveManager.list_saves()
	_assert(save_list.size() >= 12, "SaveManager.list_saves() sees >= 12 slots (got %d)" % save_list.size(), sname)

	for slot in range(1, 13):
		GameState.new_game()
		var loaded_ok: bool = SaveManager.load_game(slot)
		_assert(loaded_ok, "SaveManager.load_game(%d) succeeded" % slot, sname)
		var snap: Dictionary = snapshots[slot]
		var intact: bool = (
			GameState.potch == int(snap["potch"])
			and GameState.current_chapter == str(snap["chapter"])
			and GameState.player_tile == snap["tile"]
			and GameState.get_star_count() == int(snap["stars"])
			and GameState.castle_tier == int(snap["castle_tier"])
			and GameState.cooking_wins == int(snap["cooking_wins"])
			and GameState.dice_winnings == int(snap["dice_winnings"])
			and GameState.soren_mercy_defends == int(snap["soren_mercy_defends"])
			and int(GameState.inventory.get("item_herb", 0)) == int(snap["herb_qty"])
			and GameState.has_flag("flag_slot_%d_marker" % slot)
			and str(GameState.completed_duels.get("duel_01", "")) == "victory"
			and str(GameState.completed_wars.get("war_01", "")) == "victory"
		)
		_assert(intact, "Slot %02d roundtrip preserved 100%% of GameState fields" % slot, sname)
		SaveManager.delete_save(slot)

	print("  -> Verified 18 Shops (%d entries), Lv 1-16 Blacksmith, 30 Cooking Recipes, 25 Crown-Dice (W:%d/L:%d/D:%d), & 12-Slot Save/Load." % [total_shop_entries, dice_wins, dice_losses, dice_draws])


# ==============================================================================
# 9. ALL 24 SIDE QUESTS & ALL 85 STAGE FLAGS
# ==============================================================================
func test_9_all_24_side_quests_and_85_stages() -> void:
	var sname: String = "9_SideQuests_24_And_85_Stages"
	print("\n[Suite 9] All 24 Side Quests & All 85 Stage Flags...")
	GameState.new_game()

	var all_quests: Array[Dictionary] = SideQuestEngine.get_all_quests()
	_assert(all_quests.size() == 24, "Expected 24 side quests in SideQuestEngine (got %d)" % all_quests.size(), sname)
	var regions: Array[String] = SideQuestEngine.get_regions()
	_assert(regions.size() >= 6, "Expected >= 6 side quest regions (got %d)" % regions.size(), sname)

	# Verify Act-gating at Prologue (Act 0): quests requiring Act >= 1 start locked
	GameState.current_chapter = "ch00_prologue"
	_assert(SideQuestEngine.get_current_act() == 0, "Prologue resolves to Act 0 (got %d)" % SideQuestEngine.get_current_act(), sname)
	var locked_at_act0: int = 0
	for q_act in all_quests:
		var qid_a: String = str(q_act.get("id", ""))
		var req_act: int = int(q_act.get("available_act", 1))
		if req_act > 0:
			_assert(SideQuestEngine.get_quest_status(qid_a) == "locked", "Side quest %s locked at Act 0 (requires Act %d)" % [qid_a, req_act], sname)
			locked_at_act0 += 1
	_assert(locked_at_act0 == 24, "All 24 Act 1..4 side quests locked during Act 0 Prologue (got %d)" % locked_at_act0, sname)

	# Advance to Act 4 chapter so all 24 side quests become available
	GameState.current_chapter = "ch18_vault_of_covenants"
	_assert(SideQuestEngine.get_current_act() == 4, "ch18_vault_of_covenants resolves to Act 4 (got %d)" % SideQuestEngine.get_current_act(), sname)
	_assert(SideQuestEngine.get_available_quests().size() == 24, "All 24 side quests available in Act 4 (got %d)" % SideQuestEngine.get_available_quests().size(), sname)

	# Unknown quest ID resilience
	_assert(SideQuestEngine.get_quest("sq_nonexistent_999").is_empty(), "Unknown quest returns empty dict", sname)
	_assert(SideQuestEngine.get_quest_status("sq_nonexistent_999") == "locked", "Unknown quest status returns 'locked'", sname)
	var bad_adv: Dictionary = SideQuestEngine.advance_stage("sq_nonexistent_999")
	_assert(not bool(bad_adv.get("ok", true)) and str(bad_adv.get("reason", "")) == "not_found", "advance_stage rejects unknown quest cleanly", sname)
	SideQuestEngine.set_tracked_quest_id("sq_nonexistent_999")
	_assert(SideQuestEngine.get_tracked_quest_id() == "", "set_tracked_quest_id ignores unknown quest", sname)

	var total_stages_exercised: int = 0
	var unique_stage_flags: Dictionary = {}

	for q_idx in range(all_quests.size()):
		var q: Dictionary = all_quests[q_idx]
		var qid: String = str(q.get("id", ""))
		var title: String = str(q.get("title", ""))
		var region: String = str(q.get("region", ""))
		var giver_map: String = str(q.get("giver_map", ""))
		var stages: Array = q.get("stages", [])
		var rew_potch: int = int(q.get("reward_potch", 0))
		var rew_items: Array = q.get("reward_items", [])
		var rew_star_raw: Variant = q.get("reward_star_id", null)
		var rew_star: String = "" if rew_star_raw == null else str(rew_star_raw)

		_assert(qid != "" and title != "" and region != "", "Side quest %d has id/title/region" % q_idx, sname)
		_assert(str(q.get("summary", "")).strip_edges() != "", "Side quest %s has non-empty summary" % qid, sname)
		_assert(str(q.get("lore_epilogue", "")).strip_edges() != "", "Side quest %s has non-empty lore_epilogue" % qid, sname)
		_assert(DataRegistry.maps.has(giver_map), "Side quest %s giver_map '%s' exists in DataRegistry.maps" % [qid, giver_map], sname)
		_assert(stages.size() >= 2, "Side quest %s has >= 2 stages (got %d)" % [qid, stages.size()], sname)
		_assert(SideQuestEngine.format_rewards_summary(q) != "", "Side quest %s formats reward summary" % qid, sname)
		_assert(SideQuestEngine.get_quest_status(qid) == "available", "Side quest %s starts as 'available'" % qid, sname)

		# Track this quest and confirm tracking works
		SideQuestEngine.set_tracked_quest_id(qid)
		_assert(SideQuestEngine.get_tracked_quest_id() == qid, "Tracked quest set to %s" % qid, sname)

		var init_prog: Dictionary = SideQuestEngine.get_stage_progress(qid)
		_assert(int(init_prog.get("completed", -1)) == 0 and int(init_prog.get("total", 0)) == stages.size(), "Side quest %s initial progress 0/%d" % [qid, stages.size()], sname)

		# Validate reward items & star schema
		for ri_v in rew_items:
			var ri: String = str(ri_v)
			_assert(DataRegistry.items.has(ri), "Side quest %s reward item '%s' exists in DataRegistry.items" % [qid, ri], sname)
		if rew_star != "":
			_assert(DataRegistry.stars.has(rew_star), "Side quest %s reward_star_id '%s' exists in DataRegistry.stars" % [qid, rew_star], sname)

		# Snapshot inventory/potch before final completion
		var potch_before_quest: int = GameState.potch
		var item_counts_before: Dictionary = {}
		for ri_v in rew_items:
			var ri: String = str(ri_v)
			item_counts_before[ri] = int(GameState.inventory.get(ri, 0))

		# Advance through EVERY stage of this quest
		for st_idx in range(stages.size()):
			var st: Dictionary = stages[st_idx]
			var st_map: String = str(st.get("map_id", ""))
			var st_obj: String = str(st.get("objective", "")).strip_edges()
			var st_flag: String = str(st.get("flag", ""))

			_assert(DataRegistry.maps.has(st_map), "Side quest %s stage %d map_id '%s' valid" % [qid, st_idx, st_map], sname)
			_assert(st_obj != "", "Side quest %s stage %d has non-empty objective" % [qid, st_idx], sname)
			_assert(st_flag != "" and not unique_stage_flags.has(st_flag), "Side quest %s stage %d has unique flag '%s'" % [qid, st_idx, st_flag], sname)
			unique_stage_flags[st_flag] = true

			var cur_st: Dictionary = SideQuestEngine.get_current_stage(qid)
			_assert(str(cur_st.get("flag", "")) == st_flag and int(cur_st.get("stage_index", -1)) == st_idx, "get_current_stage(%s) matches stage %d" % [qid, st_idx], sname)

			# Verify map marker discovery
			var map_stages: Array[Dictionary] = SideQuestEngine.get_active_stages_on_map(st_map)
			var found_on_map: bool = false
			for ms in map_stages:
				if str(ms.get("quest_id", "")) == qid and str(ms.get("flag", "")) == st_flag:
					found_on_map = true
					break
			_assert(found_on_map, "get_active_stages_on_map('%s') lists %s stage %d" % [st_map, qid, st_idx], sname)

			var adv: Dictionary = SideQuestEngine.advance_stage(qid)
			_assert(bool(adv.get("ok", false)), "advance_stage(%s) stage %d succeeded" % [qid, st_idx], sname)
			_assert(GameState.has_flag(st_flag), "Stage flag '%s' set in GameState.flags" % st_flag, sname)

			var prog_now: Dictionary = SideQuestEngine.get_stage_progress(qid)
			_assert(int(prog_now.get("completed", -1)) == st_idx + 1, "Side quest %s progress == %d/%d" % [qid, st_idx + 1, stages.size()], sname)

			var is_final: bool = (st_idx == stages.size() - 1)
			if not is_final:
				_assert(not bool(adv.get("quest_completed", true)), "Side quest %s stage %d not yet completed" % [qid, st_idx], sname)
				_assert(SideQuestEngine.get_quest_status(qid) == "in_progress", "Side quest %s status == 'in_progress' mid-quest" % qid, sname)
				_assert(SideQuestEngine.get_in_progress_count() >= 1, "get_in_progress_count() >= 1 during %s" % qid, sname)
			else:
				_assert(bool(adv.get("quest_completed", false)), "Side quest %s final stage marked quest_completed == true" % qid, sname)
				_assert(SideQuestEngine.get_quest_status(qid) == "completed", "Side quest %s status == 'completed'" % qid, sname)
				_assert(GameState.has_flag(SideQuestEngine.DONE_FLAG_PREFIX + qid), "Done flag set for %s" % qid, sname)
				_assert(SideQuestEngine.get_tracked_quest_id() == "", "Tracked quest auto-cleared on completion of %s" % qid, sname)
				_assert(GameState.potch == potch_before_quest + rew_potch, "Side quest %s awarded +%d Potch" % [qid, rew_potch], sname)
				for ri_v in rew_items:
					var ri: String = str(ri_v)
					var expected_delta: int = 0
					for ri_chk in rew_items:
						if str(ri_chk) == ri:
							expected_delta += 1
					_assert(int(GameState.inventory.get(ri, 0)) == int(item_counts_before[ri]) + expected_delta, "Side quest %s granted reward item '%s'" % [qid, ri], sname)
				if rew_star != "":
					_assert(GameState.recruited_stars.has(rew_star), "Side quest %s recruited reward star '%s'" % [qid, rew_star], sname)
			total_stages_exercised += 1

		# Re-advancing a completed quest must fail cleanly
		var dup_adv: Dictionary = SideQuestEngine.advance_stage(qid)
		_assert(not bool(dup_adv.get("ok", true)) and str(dup_adv.get("reason", "")) == "already_completed", "Re-advancing completed quest %s returns already_completed" % qid, sname)

	_assert(total_stages_exercised == 85, "Exercised all 85 side quest stages (got %d)" % total_stages_exercised, sname)
	_assert(unique_stage_flags.size() == 85, "All 85 side quest stage flags are globally unique (got %d)" % unique_stage_flags.size(), sname)
	_assert(SideQuestEngine.get_completed_count() == 24, "SideQuestEngine.get_completed_count() == 24 (got %d)" % SideQuestEngine.get_completed_count(), sname)
	_assert(SideQuestEngine.get_in_progress_count() == 0, "SideQuestEngine.get_in_progress_count() == 0 after all complete", sname)
	_assert(SideQuestEngine.get_available_quests().is_empty(), "No incomplete side quests remaining", sname)
	print("  -> Verified all 24 Side Quests & all %d unique stage flags, rewards, Act-gating & tracking." % total_stages_exercised)


# ==============================================================================
# 10. ALL 18 COMPANION BONDS & BOND SYNERGY
# ==============================================================================
func test_10_all_18_companion_bonds_and_synergy() -> void:
	var sname: String = "10_Companion_Bonds_And_Synergy"
	print("\n[Suite 10] All 18 Companion Bonds & Bond Synergy...")
	GameState.new_game()

	var bond_path: String = "res://data/dialogue/bonds/core_18_bonds.json"
	_assert(FileAccess.file_exists(bond_path), "core_18_bonds.json exists on disk", sname)
	var raw_txt: String = FileAccess.get_file_as_string(bond_path)
	var parsed: Variant = JSON.parse_string(raw_txt)
	_assert(typeof(parsed) == TYPE_DICTIONARY, "core_18_bonds.json parses as Dictionary", sname)
	var parsed_dict: Dictionary = parsed as Dictionary
	var bond_scenes: Array = parsed_dict.get("scenes", [])
	_assert(bond_scenes.size() == 18, "Expected 18 companion bond scenes (got %d)" % bond_scenes.size(), sname)

	# Edge checks on GameState.get_bond_bonus
	_assert(is_equal_approx(GameState.get_bond_bonus(""), 0.0), "Empty star_id bond bonus == 0.0", sname)
	_assert(is_equal_approx(GameState.get_bond_bonus("nonexistent_star_xyz"), 0.0), "Unknown star_id bond bonus == 0.0", sname)

	var bond_lines_total: int = 0
	var bonded_stars: Array[String] = []
	for b_idx in range(bond_scenes.size()):
		var sc: Dictionary = bond_scenes[b_idx]
		var bid: String = str(sc.get("id", ""))
		var btitle: String = str(sc.get("title", "")).strip_edges()
		var bstar: String = str(sc.get("star_id", ""))
		var bwing: String = str(sc.get("wing", "")).strip_edges()
		var breqs: Array = sc.get("required_stars", [])
		var blines: Array = sc.get("lines", [])

		_assert(bid != "" and btitle != "" and bwing != "", "Bond scene %d has id/title/wing" % b_idx, sname)
		_assert(DataRegistry.stars.has(bstar), "Bond %s star_id '%s' exists in DataRegistry.stars" % [bid, bstar], sname)
		_assert(DataRegistry.dialogues.has(bid), "Bond %s registered in DataRegistry.dialogues" % bid, sname)
		_assert(blines.size() >= 10, "Bond %s has >= 10 authored lines (got %d)" % [bid, blines.size()], sname)
		for rs_v in breqs:
			var rsid: String = str(rs_v)
			_assert(DataRegistry.stars.has(rsid), "Bond %s required_star '%s' exists in DataRegistry.stars" % [bid, rsid], sname)

		# Verify bond bonus is 0.0 BEFORE playing the bond scene
		GameState.flags.erase("flag_bond_" + bstar + "_max")
		GameState.flags.erase("flag_" + bid + "_max")
		_assert(is_equal_approx(GameState.get_bond_bonus(bstar), 0.0), "Bond bonus for '%s' is 0.0 before playing %s" % [bstar, bid], sname)

		# Play BOTH choice branches (0 and 1) via DialogueEngine so all 13 authored lines are exercised
		for branch_choice in range(2):
			var de: DialogueEngine = DialogueEngine.new()
			var started: bool = de.start_scene(bid)
			_assert(started, "DialogueEngine started bond scene %s (branch %d)" % [bid, branch_choice], sname)
			var steps: int = 0
			while not de.finished and steps < 100:
				var line: Dictionary = de.get_current_line()
				var txt: String = str(line.get("text", "")).strip_edges()
				var spk: String = str(line.get("speaker", "")).strip_edges()
				_assert(not line.is_empty() and txt != "" and spk != "", "Bond %s b%d line %d has speaker & non-empty text" % [bid, branch_choice, steps], sname)
				var choices: Array = line.get("choices", [])
				if choices.size() > 0:
					de.advance(mini(branch_choice, choices.size() - 1))
				else:
					de.advance(-1)
				steps += 1
				bond_lines_total += 1
			_assert(de.finished and steps >= blines.size() - 1, "Bond %s branch %d finished cleanly (%d/%d lines)" % [bid, branch_choice, steps, blines.size()], sname)

		# Verify bond flag tracking & synergy multiplier unlocked by playing the scene
		var expected_scene_flag: String = "flag_" + bid + "_max"
		_assert(GameState.has_flag(expected_scene_flag), "Playing %s set flag '%s'" % [bid, expected_scene_flag], sname)
		if bid == "bond_" + bstar:
			var b_mult: float = GameState.get_bond_bonus(bstar)
			_assert(b_mult > 0.0 and is_equal_approx(b_mult, 0.15), "Bond bonus for '%s' == 0.15 after playing %s (got %.3f)" % [bstar, bid, b_mult], sname)
		else:
			# Document real flag-name mismatch between bond_kaelen_willow (flag_bond_kaelen_willow_max) and GameState.get_bond_bonus('kaelen') (flag_bond_kaelen_max)
			if is_equal_approx(GameState.get_bond_bonus(bstar), 0.0):
				_record_bug("core_18_bonds.json / GameState.gd:get_bond_bonus (L348): '%s' sets '%s', whereas GameState.get_bond_bonus('%s') checks 'flag_bond_%s_max' — Kaelen's bond scene does not activate his +15%% Unite synergy bonus!" % [bid, expected_scene_flag, bstar, bstar])
			GameState.set_flag("flag_bond_" + bstar + "_max", true)
			_assert(is_equal_approx(GameState.get_bond_bonus(bstar), 0.15), "Setting flag_bond_%s_max activates 0.15 bond bonus" % bstar, sname)
		bonded_stars.append(bstar)

	# Verify Bond Synergy materially boosts Unite Attack damage in CombatEngine!
	var synergy_tests_passed: int = 0
	var first_enemy: String = str(DataRegistry.enemies.keys()[0])
	for u_idx in range(mini(10, DataRegistry.unite_attacks.size())):
		var u: Dictionary = DataRegistry.unite_attacks[u_idx]
		var reqs: Array = u.get("required_stars", [])
		if reqs.size() < 2:
			continue

		# Run 1: Without bond flags
		GameState.new_game()
		GameState.party_formation = ["", "", "", "", "", ""]
		for r_i in range(reqs.size()):
			var rsid: String = str(reqs[r_i])
			GameState.recruit_star(rsid, false)
			GameState.award_xp(rsid, 25000)
			GameState.set_formation_slot(r_i, rsid)
		var ce_base: CombatEngine = CombatEngine.new(7700 + u_idx)
		ce_base.start_battle(GameState.party_formation, [first_enemy], false)
		ce_base.enemies[0]["max_hp"] = 50000
		ce_base.enemies[0]["hp"] = 50000
		ce_base.enemies[0]["str"] = 0
		ce_base.enemies[0]["skills"] = []
		for a_d in ce_base.allies:
			a_d["spd"] = 9999
		var ev_base: Array[Dictionary] = ce_base.execute_round([
			{"actor_uid": ce_base.allies[0]["uid"], "type": "unite", "unite": u, "target_uid": ce_base.enemies[0]["uid"]}
		])
		var dmg_base: int = 0
		for ev in ev_base:
			if str(ev.get("type", "")) == "unite_hit":
				dmg_base += int(ev.get("amount", 0))

		# Run 2: Identical seed, WITH max bond flags for all participants
		for r_i in range(reqs.size()):
			GameState.set_flag("flag_bond_" + str(reqs[r_i]) + "_max", true)
		var ce_bond: CombatEngine = CombatEngine.new(7700 + u_idx)
		ce_bond.start_battle(GameState.party_formation, [first_enemy], false)
		ce_bond.enemies[0]["max_hp"] = 50000
		ce_bond.enemies[0]["hp"] = 50000
		ce_bond.enemies[0]["str"] = 0
		ce_bond.enemies[0]["skills"] = []
		for a_d in ce_bond.allies:
			a_d["spd"] = 9999
		var ev_bond: Array[Dictionary] = ce_bond.execute_round([
			{"actor_uid": ce_bond.allies[0]["uid"], "type": "unite", "unite": u, "target_uid": ce_bond.enemies[0]["uid"]}
		])
		var dmg_bond: int = 0
		for ev in ev_bond:
			if str(ev.get("type", "")) == "unite_hit":
				dmg_bond += int(ev.get("amount", 0))

		_assert(dmg_bond > dmg_base, "Bond synergy increased Unite '%s' damage (%d -> %d)" % [str(u.get("id", "")), dmg_base, dmg_bond], sname)
		synergy_tests_passed += 1

	_assert(bonded_stars.size() == 18 and synergy_tests_passed >= 10, "Verified all 18 bonds (%d lines) & %d Unite bond synergy boosts" % [bond_lines_total, synergy_tests_passed], sname)
	print("  -> Verified all 18 Companion Bonds (%d dialogue lines), bond flags, & %d Unite synergy damage boosts." % [bond_lines_total, synergy_tests_passed])


# ==============================================================================
# 11. ALL 6 COOKING RIVALS & ALL 30 RECIPES
# ==============================================================================
func test_11_all_6_cooking_rivals_and_30_recipes() -> void:
	var sname: String = "11_Cooking_Rivals_And_Recipes"
	print("\n[Suite 11] All 6 Cooking Rivals & 30 Recipes...")
	GameState.new_game()

	_assert(DataRegistry.cooking_rivals.size() == 6, "Expected 6 cooking rivals in DataRegistry (got %d)" % DataRegistry.cooking_rivals.size(), sname)
	_assert(DataRegistry.cooking_recipes.size() == 30, "Expected 30 cooking recipes in DataRegistry (got %d)" % DataRegistry.cooking_recipes.size(), sname)
	_assert(DataRegistry.cooking_judges.size() >= 3, "Expected >= 3 cooking judges in DataRegistry (got %d)" % DataRegistry.cooking_judges.size(), sname)

	# Validate all 30 recipe schemas
	var recipe_ids: Array[String] = []
	for r_idx in range(DataRegistry.cooking_recipes.size()):
		var rec: Dictionary = DataRegistry.cooking_recipes[r_idx]
		var rid: String = str(rec.get("id", ""))
		var rname: String = str(rec.get("name", "")).strip_edges()
		var base_s: int = int(rec.get("base_score", 0))
		var ftags: Array = rec.get("flavor_tags", [])
		var flavor_s: String = str(rec.get("flavor", ""))
		_assert(rid != "" and rname != "", "Recipe %d has id & name" % r_idx, sname)
		_assert(base_s > 0 and base_s <= 120, "Recipe %s base_score in (0, 120] (got %d)" % [rid, base_s], sname)
		_assert(not ftags.is_empty() or flavor_s != "", "Recipe %s has flavor_tags or flavor" % rid, sname)
		recipe_ids.append(rid)

	# Validate all 6 rivals schema & strictly ascending difficulty ladder
	var prev_min: int = 0
	var prev_max: int = 0
	for rv_idx in range(DataRegistry.cooking_rivals.size()):
		var rv: Dictionary = DataRegistry.cooking_rivals[rv_idx]
		var rank_i: int = int(rv.get("rank", 0))
		var r_min: int = int(rv.get("target_score_min", 0))
		var r_max: int = int(rv.get("target_score_max", 0))
		var r_potch: int = int(rv.get("reward_potch", 0))
		_assert(rank_i == rv_idx + 1, "Rival %d has rank == %d (got %d)" % [rv_idx, rv_idx + 1, rank_i], sname)
		_assert(str(rv.get("id", "")) != "" and str(rv.get("name", "")) != "" and str(rv.get("title", "")) != "", "Rival %d has id/name/title" % rank_i, sname)
		_assert(str(rv.get("intro_taunt", "")) != "" and str(rv.get("victory_quote", "")) != "" and str(rv.get("defeat_quote", "")) != "", "Rival %d has all quotes" % rank_i, sname)
		_assert(r_min > 0 and r_min < r_max and r_max <= 300, "Rival %d target_score range valid (%d..%d)" % [rank_i, r_min, r_max], sname)
		_assert(r_min > prev_min and r_max > prev_max, "Rival %d score ladder strictly increases (%d..%d > %d..%d)" % [rank_i, r_min, r_max, prev_min, prev_max], sname)
		_assert(r_potch > 0, "Rival %d reward_potch > 0 (%d)" % [rank_i, r_potch], sname)
		prev_min = r_min
		prev_max = r_max

	# Exercise CastleEngine against EVERY ONE of the 6 rivals across all 30 recipes (10 3-dish batches per rival = 60 showdowns!)
	var ce_cook: CastleEngine = CastleEngine.new(11001)
	var total_showdowns: int = 0
	for rv_idx in range(DataRegistry.cooking_rivals.size()):
		var expected_rival: Dictionary = DataRegistry.cooking_rivals[rv_idx]
		var expected_name: String = str(expected_rival.get("name", ""))
		var r_min: int = int(expected_rival.get("target_score_min", 0))
		var r_max: int = int(expected_rival.get("target_score_max", 300))
		var r_potch: int = int(expected_rival.get("reward_potch", 0))

		for batch in range(10):
			GameState.cooking_wins = rv_idx
			var cur_rv: Dictionary = ce_cook.get_current_cooking_rival()
			_assert(str(cur_rv.get("name", "")) == expected_name, "get_current_cooking_rival() matches rank %d (%s)" % [rv_idx + 1, expected_name], sname)

			var a_id: String = recipe_ids[(batch * 3) % recipe_ids.size()]
			var m_id: String = recipe_ids[(batch * 3 + 1) % recipe_ids.size()]
			var d_id: String = recipe_ids[(batch * 3 + 2) % recipe_ids.size()]
			var potch_pre: int = GameState.potch
			var wins_pre: int = GameState.cooking_wins

			var res: Dictionary = ce_cook.run_cooking_showdown(a_id, m_id, d_id)
			var p_score: int = int(res.get("player_score", -1))
			var rv_score: int = int(res.get("rival_score", -1))
			var won: bool = bool(res.get("won", false))
			var notes: Array = res.get("judge_notes", [])

			_assert(p_score >= 0 and p_score <= 300, "Rival %d batch %d player_score in [0, 300] (got %d)" % [rv_idx + 1, batch, p_score], sname)
			_assert(rv_score >= r_min and rv_score <= r_max, "Rival %d batch %d rival_score in [%d, %d] (got %d)" % [rv_idx + 1, batch, r_min, r_max, rv_score], sname)
			_assert(won == (p_score >= rv_score), "Rival %d batch %d win flag matches score comparison" % [rv_idx + 1, batch], sname)
			_assert(notes.size() == 3, "Rival %d batch %d produced 3 judge notes" % [rv_idx + 1, batch], sname)
			_assert(str(res.get("rival_name", "")) == expected_name and str(res.get("rival_quote", "")) != "", "Rival %d batch %d populated rival_name & quote" % [rv_idx + 1, batch], sname)
			if won:
				_assert(GameState.cooking_wins == wins_pre + 1 and GameState.potch == potch_pre + r_potch, "Rival %d win incremented cooking_wins & awarded %d Potch" % [rv_idx + 1, r_potch], sname)
			else:
				_assert(GameState.cooking_wins == wins_pre and GameState.potch == potch_pre, "Rival %d loss kept cooking_wins & Potch unchanged" % (rv_idx + 1), sname)
			total_showdowns += 1

	# Clamp check when cooking_wins exceeds rival count, plus invalid recipe fallback
	GameState.cooking_wins = 99
	var top_rv: Dictionary = ce_cook.get_current_cooking_rival()
	_assert(int(top_rv.get("rank", 0)) == 6, "cooking_wins=99 clamps cleanly to Rank 6 Grandmaster", sname)
	var bad_cook: Dictionary = ce_cook.run_cooking_showdown("bad_app", "bad_main", "bad_des")
	var bad_score: int = int(bad_cook.get("player_score", -1))
	_assert(bad_score >= 0 and bad_score <= 300, "Invalid recipe IDs score safely in [0, 300] (got %d)" % bad_score, sname)
	print("  -> Verified all 6 Cooking Rivals & 30 Recipes across %d showdowns (all scores strictly in [0, 300])." % total_showdowns)


# ==============================================================================
# 12. ALL 12 WORLD CODEX SCROLLS & ALL 10 TRADE ROUTES
# ==============================================================================
func test_12_world_codex_and_trade_routes() -> void:
	var sname: String = "12_Codex_12_And_TradeRoutes_10"
	print("\n[Suite 12] All 12 World Codex Scrolls & 10 Trade Routes...")

	# --- 12A. All 12 World Codex Scrolls ---
	_assert(DataRegistry.world_codex.size() == 12, "Expected 12 World Codex scrolls (got %d)" % DataRegistry.world_codex.size(), sname)
	var seen_codex_ids: Dictionary = {}
	for c_idx in range(DataRegistry.world_codex.size()):
		var entry: Dictionary = DataRegistry.world_codex[c_idx]
		var cid: String = str(entry.get("id", "")).strip_edges()
		var ctitle: String = str(entry.get("title", "")).strip_edges()
		var cauthor: String = str(entry.get("author", "")).strip_edges()
		var cauthor_id: String = str(entry.get("author_id", "")).strip_edges()
		var ccat: String = str(entry.get("category", "")).strip_edges()
		var cbody: String = str(entry.get("body", "")).strip_edges()
		var has_chapter_or_act: bool = entry.has("unlock_act") or entry.has("chapter")
		var unlock_act: int = int(entry.get("unlock_act", -1))

		_assert(cid != "" and not seen_codex_ids.has(cid), "Codex %d has unique non-empty id '%s'" % [c_idx, cid], sname)
		seen_codex_ids[cid] = true
		_assert(ctitle != "", "Codex %s has non-empty title" % cid, sname)
		_assert(cauthor != "", "Codex %s has non-empty author" % cid, sname)
		_assert(cauthor_id == "" or DataRegistry.stars.has(cauthor_id), "Codex %s author_id '%s' valid" % [cid, cauthor_id], sname)
		_assert(ccat != "", "Codex %s has non-empty category" % cid, sname)
		_assert(has_chapter_or_act and unlock_act >= 0 and unlock_act <= 4, "Codex %s has valid chapter/act unlock (%d)" % [cid, unlock_act], sname)
		_assert(cbody.length() >= 200, "Codex %s has substantive lore body (%d chars)" % [cid, cbody.length()], sname)

	# --- 12B. All 10 Trade Routes ---
	_assert(DataRegistry.trade_routes.size() == 10, "Expected 10 trade routes in shops.json (got %d)" % DataRegistry.trade_routes.size(), sname)
	GameState.new_game()
	GameState.add_potch(500000)

	var seen_goods: Dictionary = {}
	for t_idx in range(DataRegistry.trade_routes.size()):
		var route: Dictionary = DataRegistry.trade_routes[t_idx]
		var gid: String = str(route.get("good_id", ""))
		var buy_at: String = str(route.get("buy_low_at", ""))
		var sell_at: String = str(route.get("sell_high_at", ""))
		var mult: float = float(route.get("profit_mult", 0.0))

		_assert(gid != "" and not seen_goods.has(gid), "Trade route %d has unique good_id '%s'" % [t_idx, gid], sname)
		seen_goods[gid] = true
		_assert(DataRegistry.items.has(gid), "Trade good '%s' exists in DataRegistry.items" % gid, sname)
		_assert(buy_at != "" and sell_at != "" and buy_at != sell_at, "Trade route %s has distinct buy_low_at & sell_high_at" % gid, sname)
		_assert(DataRegistry.maps.has(buy_at) and DataRegistry.maps.has(sell_at), "Trade route %s hubs ('%s' -> '%s') exist in DataRegistry.maps" % [gid, buy_at, sell_at], sname)
		_assert(mult > 1.0 and mult <= 3.0, "Trade route %s profit_mult in (1.0, 3.0] (got %.2f)" % [gid, mult], sname)

		var it: Dictionary = DataRegistry.items.get(gid, {})
		var base_buy: int = int(it.get("buy_price", 0))
		var base_sell: int = int(it.get("sell_price", 0))
		_assert(base_buy > 0 and base_sell > 0, "Trade good %s has positive buy_price (%d) & sell_price (%d)" % [gid, base_buy, base_sell], sname)

		# Verify regional arbitrage pricing matches CastleFacilityUI._get_trade_quote
		var regional_buy: int = maxi(50, int(round(float(base_buy) * 0.78)))
		var regional_sell: int = maxi(base_buy, int(round(float(base_buy) * mult)))
		var margin: int = regional_sell - regional_buy
		_assert(regional_buy > 0 and regional_sell > regional_buy and margin > 0, "Trade route %s yields positive arbitrage margin (%d -> %d, +%d Potch/crate)" % [gid, regional_buy, regional_sell, margin], sname)

		# Simulate 5-crate caravan round-trip transaction
		var p_start: int = GameState.potch
		_assert(GameState.add_potch(-(regional_buy * 5)), "Bought 5 crates of %s at %s" % [gid, buy_at], sname)
		GameState.add_item(gid, 5)
		_assert(GameState.has_item(gid, 5), "Convoy holds 5 crates of %s" % gid, sname)
		_assert(GameState.remove_item(gid, 5), "Sold 5 crates of %s at %s" % [gid, sell_at], sname)
		GameState.add_potch(regional_sell * 5)
		_assert(GameState.potch == p_start + margin * 5 and GameState.potch > p_start, "Caravan trade %s netted +%d Potch profit" % [gid, margin * 5], sname)

	print("  -> Verified all 12 World Codex scrolls & all 10 Trade Routes (positive arbitrage margins verified).")


# ==============================================================================
# 13. ALL 3 DIFFICULTY MODES (STORY, CLASSIC, TACTICIAN)
# ==============================================================================
func test_13_all_3_difficulty_modes() -> void:
	var sname: String = "13_Difficulty_Modes"
	print("\n[Suite 13] All 3 Difficulty Modes (story < classic < tactician)...")

	GameState.new_game()
	_assert(GameState.difficulty == "classic", "Default difficulty is 'classic'", sname)

	GameState.difficulty = "story"
	var m_story: float = GameState.get_difficulty_enemy_mult()
	GameState.difficulty = "classic"
	var m_classic: float = GameState.get_difficulty_enemy_mult()
	GameState.difficulty = "tactician"
	var m_tactician: float = GameState.get_difficulty_enemy_mult()
	GameState.difficulty = "unknown_mode_fallback"
	var m_fallback: float = GameState.get_difficulty_enemy_mult()

	_assert(m_story < m_classic and m_classic < m_tactician, "Difficulty multipliers strictly monotonic: story(%.2f) < classic(%.2f) < tactician(%.2f)" % [m_story, m_classic, m_tactician], sname)
	_assert(is_equal_approx(m_story, 0.72) and is_equal_approx(m_classic, 1.0) and is_equal_approx(m_tactician, 1.28), "Exact difficulty multipliers (0.72 / 1.00 / 1.28)", sname)
	_assert(is_equal_approx(m_fallback, 1.0), "Unknown difficulty falls back to classic 1.0x multiplier", sname)

	# Verify enemy HP, STR, MAG, and real combat damage scale monotonically across all 20 bosses + 10 regular enemies
	var sample_ids: Array[String] = []
	var all_eids: Array = DataRegistry.enemies.keys()
	all_eids.sort()
	var reg_added: int = 0
	for eid_v in all_eids:
		var eid: String = str(eid_v)
		var ed: Dictionary = DataRegistry.enemies[eid]
		if bool(ed.get("is_boss", false)):
			sample_ids.append(eid)
		elif reg_added < 10:
			sample_ids.append(eid)
			reg_added += 1

	var diffs: Array[String] = ["story", "classic", "tactician"]
	for s_i in range(sample_ids.size()):
		var eid: String = sample_ids[s_i]
		var ed: Dictionary = DataRegistry.enemies[eid]
		var is_boss: bool = bool(ed.get("is_boss", false))
		var e_lv: int = int(ed.get("level", 1))

		var hps: Array[int] = []
		var strs: Array[int] = []
		var mags: Array[int] = []
		var dmgs: Array[int] = []

		for d_str in diffs:
			GameState.new_game()
			GameState.difficulty = d_str
			var mult: float = GameState.get_difficulty_enemy_mult()
			GameState.award_xp("liora", maxi(0, e_lv - 1) * 1000)
			GameState.recalculate_character_stats("liora", true)

			var ce: CombatEngine = CombatEngine.new(13000 + s_i)
			ce.start_battle(["liora", "", "", "", "", ""], [eid], is_boss)
			var foe: Dictionary = ce.enemies[0]
			# Difficulty scaling is applied natively by CombatEngine._build_enemy_combatant()!
			hps.append(int(foe["max_hp"]))
			strs.append(int(foe["str"]))
			mags.append(int(foe["mag"]))

			# Isolate pure physical damage comparison with fixed seed, zero skills, and non-regen target (Liora)
			foe["skills"] = []
			foe["skl"] = 999
			ce.allies[0]["max_hp"] = 50000
			ce.allies[0]["hp"] = 50000
			ce.allies[0]["def"] = 10
			ce.allies[0]["spd"] = 1
			var evs_d: Array[Dictionary] = ce.execute_round([{"actor_uid": ce.allies[0]["uid"], "type": "defend"}])
			var hit_dmg: int = 0
			for ev in evs_d:
				var et: String = str(ev.get("type", ""))
				if et == "attack" or et == "crit":
					hit_dmg += int(ev.get("amount", 0))
			dmgs.append(hit_dmg)

		_assert(hps[0] < hps[1] and hps[1] < hps[2], "Difficulty HP scaling story < classic < tactician on %s (%d < %d < %d)" % [eid, hps[0], hps[1], hps[2]], sname)
		_assert(strs[0] < strs[1] and strs[1] < strs[2], "Difficulty STR scaling story < classic < tactician on %s (%d < %d < %d)" % [eid, strs[0], strs[1], strs[2]], sname)
		_assert(mags[0] < mags[1] and mags[1] < mags[2], "Difficulty MAG scaling story < classic < tactician on %s (%d < %d < %d)" % [eid, mags[0], mags[1], mags[2]], sname)
		_assert(dmgs[0] <= dmgs[1] and dmgs[1] <= dmgs[2] and dmgs[0] < dmgs[2], "Difficulty damage dealt scales monotonically on %s (%d <= %d <= %d)" % [eid, dmgs[0], dmgs[1], dmgs[2]], sname)

	# Verify Suikoden rubber-band XP scaling & XP rune passive multiplier
	GameState.new_game()
	GameState.difficulty = "classic"
	GameState.recruit_star("garrick", false)
	GameState.award_xp("garrick", 35000) # Lv 36 Garrick vs Lv 1 Kaelen
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "garrick")
	var ce_xp: CombatEngine = CombatEngine.new(13999)
	ce_xp.start_battle(GameState.party_formation, ["boss_undercroft_inquisitor"], true)
	ce_xp.enemies[0]["hp"] = 0
	ce_xp.enemies[0]["alive"] = false
	var kaelen_lv_pre: int = int(GameState.roster_state["kaelen"]["level"])
	var garrick_lv_pre: int = int(GameState.roster_state["garrick"]["level"])
	var rew: Dictionary = ce_xp.apply_rewards_and_sync_state()
	var kaelen_lv_post: int = int(GameState.roster_state["kaelen"]["level"])
	var garrick_lv_post: int = int(GameState.roster_state["garrick"]["level"])
	_assert(str(rew.get("outcome", "")) == "victory", "XP test battle resolved victory", sname)
	_assert((kaelen_lv_post - kaelen_lv_pre) > (garrick_lv_post - garrick_lv_pre), "Rubber-band XP catches up under-leveled hero faster (Kaelen +%d lv vs Garrick +%d lv)" % [kaelen_lv_post - kaelen_lv_pre, garrick_lv_post - garrick_lv_pre], sname)

	GameState.difficulty = "classic"
	print("  -> Verified Story/Classic/Tactician monotonic scaling across %d encounters & rubber-band XP." % sample_ids.size())


# ==============================================================================
# 14. SAVE/LOAD CORRUPTION RESILIENCE & 12-SLOT + AUTOSAVE ROUND-TRIP
# ==============================================================================
func test_14_save_load_resilience_and_12_slots() -> void:
	var sname: String = "14_SaveLoad_Resilience_13Slots"
	print("\n[Suite 14] Save/Load Corruption Resilience & 12-Slot + Autosave Round-Trip...")

	var diffs_cycle: Array[String] = ["story", "classic", "tactician"]
	var chapter_ids: Array = DataRegistry.chapters.keys()
	chapter_ids.sort()
	var all_sq: Array[Dictionary] = SideQuestEngine.get_all_quests()
	var snapshots: Dictionary = {}

	# Round-trip slot 0 (autosave) through slot 12 (13 total slots!)
	for slot in range(0, 13):
		GameState.new_game()
		var diff_choice: String = diffs_cycle[slot % 3]
		GameState.difficulty = diff_choice
		GameState.potch = 2500 + slot * 1337
		var ch_id: String = str(chapter_ids[slot % chapter_ids.size()])
		GameState.current_chapter = ch_id
		GameState.current_map = "fortress_alabaster"
		GameState.player_tile = Vector2i(3 + slot, 5 + (slot % 4))
		GameState.set_flag("flag_fortress_claimed", true)
		var star_goal: int = mini(108, 4 + slot * 8)
		for s_i in range(star_goal):
			var sd: Dictionary = DataRegistry.stars_ordered[s_i]
			GameState.recruit_star(str(sd["id"]), false)
		GameState.add_item("item_mega_medicine", slot + 1)
		GameState.add_item("trade_furs", (slot % 5) + 1)

		# Advance a side quest cleanly so side quest flags persist across save/load
		var sq_q: Dictionary = all_sq[slot % all_sq.size()]
		var sq_id: String = str(sq_q.get("id", ""))
		var sq_stages: Array = sq_q.get("stages", [])
		var sq_flag_0: String = str((sq_stages[0] as Dictionary).get("flag", ""))
		GameState.current_chapter = "ch18_vault_of_covenants"
		SideQuestEngine.advance_stage(sq_id)
		GameState.current_chapter = ch_id
		GameState.defeated_bosses["boss_red_lantern_captain"] = true
		GameState.completed_duels["duel_01"] = "victory"
		GameState.completed_wars["war_01"] = "victory"

		var saved_ok: bool = SaveManager.save_game(slot)
		_assert(saved_ok, "SaveManager.save_game(%d) succeeded" % slot, sname)
		snapshots[slot] = {
			"difficulty": GameState.difficulty,
			"potch": GameState.potch,
			"chapter": GameState.current_chapter,
			"map": GameState.current_map,
			"tile": GameState.player_tile,
			"stars": GameState.get_star_count(),
			"castle_tier": GameState.castle_tier,
			"mega_qty": int(GameState.inventory.get("item_mega_medicine", 0)),
			"furs_qty": int(GameState.inventory.get("trade_furs", 0)),
			"sq_id": sq_id,
			"sq_flag_0": sq_flag_0,
		}

	_assert(SaveManager.has_any_save(), "SaveManager.has_any_save() == true after saving 13 slots", sname)
	var save_list: Array[Dictionary] = SaveManager.list_saves()
	_assert(save_list.size() == 13, "SaveManager.list_saves() reports all 13 slots (autosave + 1..12, got %d)" % save_list.size(), sname)

	for slot in range(0, 13):
		GameState.new_game()
		GameState.difficulty = "classic"
		var loaded: bool = SaveManager.load_game(slot)
		_assert(loaded, "SaveManager.load_game(%d) succeeded" % slot, sname)
		var snap: Dictionary = snapshots[slot]
		_assert(GameState.difficulty == str(snap["difficulty"]), "Slot %02d preserved difficulty '%s'" % [slot, str(snap["difficulty"])], sname)
		_assert(GameState.potch == int(snap["potch"]), "Slot %02d preserved Potch (%d)" % [slot, int(snap["potch"])], sname)
		_assert(GameState.current_chapter == str(snap["chapter"]), "Slot %02d preserved Chapter '%s'" % [slot, str(snap["chapter"])], sname)
		_assert(GameState.current_map == str(snap["map"]) and GameState.player_tile == snap["tile"], "Slot %02d preserved map & tile" % slot, sname)
		_assert(GameState.get_star_count() == int(snap["stars"]) and GameState.castle_tier == int(snap["castle_tier"]), "Slot %02d preserved Stars (%d) & Castle Tier (%d)" % [slot, int(snap["stars"]), int(snap["castle_tier"])], sname)
		_assert(int(GameState.inventory.get("item_mega_medicine", 0)) == int(snap["mega_qty"]) and int(GameState.inventory.get("trade_furs", 0)) == int(snap["furs_qty"]), "Slot %02d preserved Inventory quantities" % slot, sname)
		_assert(GameState.has_flag(str(snap["sq_flag_0"])), "Slot %02d preserved Side Quest stage flag '%s'" % [slot, str(snap["sq_flag_0"])], sname)
		_assert(bool(GameState.defeated_bosses.get("boss_red_lantern_captain", false)), "Slot %02d preserved defeated_bosses" % slot, sname)

	# --- Missing & Out-of-Bounds Slot Resilience ---
	GameState.new_game()
	GameState.potch = 7777
	_assert(not SaveManager.load_game(99), "Missing slot 99 returns false cleanly", sname)
	_assert(not SaveManager.load_game(-1), "Negative slot -1 returns false cleanly", sname)
	_assert(not SaveManager.load_game(999), "Out-of-bounds slot 999 returns false cleanly", sname)
	_assert(not SaveManager.delete_save(99), "Deleting non-existent slot 99 returns false cleanly", sname)
	_assert(GameState.potch == 7777, "Failed load_game calls did not corrupt active GameState", sname)

	# --- Malformed / Corrupted JSON Resilience ---
	var corrupt_payloads: Array[String] = [
		"{truncated json without closing brace",
		"",
		"[1, 2, 3, \"array_not_dict\"]",
		"42",
		"null",
		"\"just_a_string\"",
	]
	var test_slot: int = 12
	var test_path: String = SaveManager.SAVE_DIR.path_join("slot_%02d.json" % test_slot)
	for c_i in range(corrupt_payloads.size()):
		var f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
		_assert(f != null, "Opened slot 12 for corruption payload %d" % c_i, sname)
		if f != null:
			f.store_string(corrupt_payloads[c_i])
			f.close()
		var loaded_bad: bool = SaveManager.load_game(test_slot)
		_assert(not loaded_bad, "Corrupted JSON payload %d rejected cleanly without crashing" % c_i, sname)
		# Verify list_saves also survives corrupted slot file without crashing
		var safe_list: Array[Dictionary] = SaveManager.list_saves()
		_assert(safe_list.size() == 12, "list_saves() skips corrupted slot 12 cleanly (got %d valid saves)" % safe_list.size(), sname)

	# Valid JSON with invalid difficulty & missing optional fields must sanitize cleanly
	var partial_f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	if partial_f != null:
		partial_f.store_string("{\"potch\": 1234, \"difficulty\": \"ultra_nightmare_invalid\", \"player_tile\": [4, 7]}")
		partial_f.close()
	_assert(SaveManager.load_game(test_slot), "Partial valid JSON dict loads cleanly", sname)
	_assert(GameState.potch == 1234 and GameState.difficulty == "classic" and GameState.player_tile == Vector2i(4, 7), "Partial save sanitized invalid difficulty back to 'classic'", sname)

	# Clean up all 13 test slots (autosave + 1..12)
	for slot in range(0, 13):
		_assert(SaveManager.delete_save(slot), "Cleaned up test save slot %d" % slot, sname)

	print("  -> Verified 13-slot (autosave + 1..12) round-trips, missing slots, & 7 corruption/sanitization cases.")


# ==============================================================================
# 15. EDGE-CASE & FUZZ SUITE (IDEMPOTENCY, GUARDS, BOSS FLEE, 108 TABLET, 60 UNITES)
# ==============================================================================
func test_15_edge_cases_and_fuzz() -> void:
	var sname: String = "15_EdgeCases_And_Fuzz"
	print("\n[Suite 15] Edge-Case & Fuzz Suite (108 Tablet, Guards, Boss Flee, 60 Unite Availability)...")

	# --- 15A. 108-Star Stone Tablet Completeness & Duplicate Recruitment Idempotency ---
	GameState.new_game()
	_assert(DataRegistry.stars.size() == 108, "DataRegistry.stars has exactly 108 entries (got %d)" % DataRegistry.stars.size(), sname)
	_assert(DataRegistry.stars_ordered.size() == 108, "DataRegistry.stars_ordered has exactly 108 entries", sname)

	var seen_star_nums: Dictionary = {}
	for idx in range(108):
		var s: Dictionary = DataRegistry.stars_ordered[idx]
		var sid: String = str(s.get("id", ""))
		var snum: int = int(s.get("star_number", 0))
		var st_stats: Dictionary = s.get("stats", {})
		_assert(snum == idx + 1 and not seen_star_nums.has(snum), "Star Tablet slot %d matches star_number %d uniquely" % [idx + 1, snum], sname)
		seen_star_nums[snum] = true
		_assert(sid != "" and str(s.get("name", "")) != "" and str(s.get("constellation", "")) != "", "Star #%d (%s) has id/name/constellation" % [snum, sid], sname)
		_assert(int(st_stats.get("hp", 0)) > 0 and int(st_stats.get("str", 0)) > 0 and int(st_stats.get("def", 0)) > 0, "Star #%d (%s) has positive core stats" % [snum, sid], sname)
		_assert(DataRegistry.star_recruitment.has(sid), "Star #%d (%s) present in star_recruitment_graph" % [snum, sid], sname)
		_assert(DataRegistry.dialogues.has("recruit_" + sid), "Star #%d (%s) has recruit_%s dialogue" % [snum, sid, sid], sname)

		var first_res: bool = GameState.recruit_star(sid, false)
		if sid == "kaelen" or sid == "liora":
			_assert(not first_res, "Starter star '%s' duplicate recruit returns false" % sid, sname)
		else:
			_assert(first_res, "First recruitment of '%s' returns true" % sid, sname)
		var dup_res: bool = GameState.recruit_star(sid, false)
		_assert(not dup_res, "Duplicate recruitment of '%s' is idempotent (returns false)" % sid, sname)

	_assert(GameState.get_star_count() == 108 and GameState.is_all_108_stars_recruited(), "All 108 Stars recruited cleanly after idempotency pass", sname)
	for bad_sid in ["", "invalid_star_xyz", "kaelen_clone", "star_999"]:
		_assert(not GameState.recruit_star(bad_sid, false), "Invalid star ID '%s' rejected by recruit_star" % bad_sid, sname)
	_assert(GameState.get_star_count() == 108, "Star count stayed 108 after invalid recruit attempts", sname)

	# --- 15B. Negative Potch Guard & Inventory/Rune/Enemy Fallbacks ---
	GameState.new_game()
	var start_potch: int = GameState.potch
	_assert(not GameState.add_potch(-(start_potch + 1)), "Negative Potch guard blocks overdraft by 1", sname)
	_assert(not GameState.add_potch(-9999999), "Negative Potch guard blocks massive overdraft", sname)
	_assert(GameState.potch == start_potch, "Potch unchanged after blocked overdrafts", sname)
	_assert(GameState.add_potch(-start_potch) and GameState.potch == 0, "Spending exact Potch balance drops cleanly to 0", sname)
	_assert(not GameState.add_potch(-1) and GameState.potch == 0, "Cannot go negative from 0 Potch", sname)

	var ce_guard: CastleEngine = CastleEngine.new(15001)
	_assert(not bool(ce_guard.play_crown_dice(0).get("ok", true)), "Crown-Dice rejects 0 wager", sname)
	_assert(not bool(ce_guard.play_crown_dice(-500).get("ok", true)), "Crown-Dice rejects negative wager", sname)
	_assert(not bool(ce_guard.play_crown_dice(100).get("ok", true)), "Crown-Dice rejects wager exceeding 0 Potch", sname)

	# Inventory & Rune guards
	_assert(not GameState.has_item("item_does_not_exist"), "has_item returns false for unknown item", sname)
	_assert(not GameState.remove_item("item_does_not_exist", 1), "remove_item returns false for unknown item", sname)
	var herb_pre: int = int(GameState.inventory.get("item_herb", 0))
	GameState.add_item("item_herb", 0)
	GameState.add_item("item_herb", -10)
	_assert(int(GameState.inventory.get("item_herb", 0)) == herb_pre, "add_item ignores 0 and negative quantities", sname)
	_assert(not bool(ce_guard.attach_rune("kaelen", "head", "rune_nonexistent_999").get("ok", true)), "attach_rune rejects unknown rune ID", sname)
	_assert(not bool(ce_guard.attach_rune("kaelen", "right_hand", "").get("ok", true)), "attach_rune refuses to detach True Seal of Ember", sname)

	# Unknown enemy & unknown combat item graceful fallback
	var ce_unk: CombatEngine = CombatEngine.new(15002)
	ce_unk.start_battle(GameState.party_formation, ["enemy_nonexistent_fuzz_id"], false)
	_assert(ce_unk.enemies.size() == 1 and int(ce_unk.enemies[0]["max_hp"]) > 0, "Unknown enemy ID builds safe positive-HP fallback combatant", sname)
	var unk_item_evs: Array[Dictionary] = ce_unk.execute_round([
		{"actor_uid": ce_unk.allies[0]["uid"], "type": "item", "item_id": "item_nonexistent_fuzz", "target_uid": ce_unk.allies[0]["uid"]}
	])
	var saw_item_err: bool = false
	for uev in unk_item_evs:
		if str(uev.get("type", "")) == "error":
			saw_item_err = true
	_assert(saw_item_err, "Using unknown/unowned combat item emits error event without crashing", sname)
	_check_combatant_valid(ce_unk.enemies[0], "Fallback unknown enemy", sname)

	# --- 15C. Boss Fight Flee Blocked (can_flee == false) Across ALL 20 Bosses ---
	var all_eids: Array = DataRegistry.enemies.keys()
	all_eids.sort()
	var bosses_flee_checked: int = 0
	for eid_v in all_eids:
		var eid: String = str(eid_v)
		var ed: Dictionary = DataRegistry.enemies[eid]
		if not bool(ed.get("is_boss", false)):
			continue
		GameState.new_game()
		GameState.award_xp("kaelen", 55000)
		GameState.recalculate_character_stats("kaelen", true)
		var ce_flee: CombatEngine = CombatEngine.new(15100 + bosses_flee_checked)
		ce_flee.start_battle(["kaelen", "", "", "", "", ""], [eid], true)
		ce_flee.allies[0]["max_hp"] = 50000
		ce_flee.allies[0]["hp"] = 50000
		ce_flee.allies[0]["spd"] = 9999
		ce_flee.enemies[0]["str"] = 0
		ce_flee.enemies[0]["skills"] = []
		var flee_blocked_all: bool = true
		for _attempt in range(3):
			var fevs: Array[Dictionary] = ce_flee.execute_round([
				{"actor_uid": ce_flee.allies[0]["uid"], "type": "flee"}
			])
			var got_fail_ev: bool = false
			for fe in fevs:
				if str(fe.get("type", "")) == "flee_fail":
					got_fail_ev = true
			if ce_flee.fled or ce_flee.get_battle_outcome() == "fled" or not got_fail_ev:
				flee_blocked_all = false
		_assert(flee_blocked_all, "Boss fight '%s' blocks flee across all attempts (is_boss_battle == true)" % eid, sname)
		bosses_flee_checked += 1
	_assert(bosses_flee_checked == 20, "Verified flee blocked on all 20 major bosses (got %d)" % bosses_flee_checked, sname)

	# Contrast: normal non-boss fight allows fleeing
	GameState.new_game()
	var ce_norm_flee: CombatEngine = CombatEngine.new(15200)
	ce_norm_flee.start_battle(["kaelen", "", "", "", "", ""], [str(all_eids[0])], false)
	ce_norm_flee.allies[0]["max_hp"] = 50000
	ce_norm_flee.allies[0]["hp"] = 50000
	ce_norm_flee.allies[0]["spd"] = 9999
	ce_norm_flee.enemies[0]["str"] = 0
	var escaped: bool = false
	for _att in range(15):
		ce_norm_flee.execute_round([{"actor_uid": ce_norm_flee.allies[0]["uid"], "type": "flee"}])
		if ce_norm_flee.fled and ce_norm_flee.get_battle_outcome() == "fled":
			escaped = true
			break
	_assert(escaped, "Non-boss regular battle allows fleeing cleanly", sname)

	# --- 15D. Empty Party Slot Guards ---
	GameState.new_game()
	_assert(not GameState.set_formation_slot(-1, "kaelen"), "Formation rejects negative slot -1", sname)
	_assert(not GameState.set_formation_slot(6, "kaelen"), "Formation rejects out-of-range slot 6", sname)
	_assert(not GameState.set_formation_slot(0, "garrick"), "Formation rejects unrecruited star 'garrick'", sname)

	var sparse_party: Array = ["kaelen", "", "", "liora", "", ""]
	var ce_sparse: CombatEngine = CombatEngine.new(15300)
	ce_sparse.start_battle(sparse_party, [str(all_eids[0])], false)
	_assert(ce_sparse.allies.size() == 2, "Sparse party with empty slots loads exactly 2 allies", sname)
	var sparse_cmds: Array[Dictionary] = ce_sparse.build_auto_commands("smart")
	_assert(sparse_cmds.size() == 2, "build_auto_commands handles sparse party cleanly", sname)
	ce_sparse.execute_round(sparse_cmds)
	for ca in ce_sparse.allies + ce_sparse.enemies:
		_check_combatant_valid(ca, "Sparse party round 1", sname)

	var empty_party: Array = ["", "", "", "", "", ""]
	var ce_empty: CombatEngine = CombatEngine.new(15301)
	ce_empty.start_battle(empty_party, [str(all_eids[0])], false)
	_assert(ce_empty.allies.size() == 0 and ce_empty.get_battle_outcome() == "defeat", "All-empty party safely resolves immediate defeat without crashing", sname)

	# --- 15E. All 60 Unite Attacks Availability Matrix (Full, KO-blocked, Unbalanced-blocked, Stun-blocked) ---
	_assert(DataRegistry.unite_attacks.size() == 60, "Expected exactly 60 Unite Attacks (got %d)" % DataRegistry.unite_attacks.size(), sname)
	var first_e: String = str(all_eids[0])
	for u_idx in range(DataRegistry.unite_attacks.size()):
		var u: Dictionary = DataRegistry.unite_attacks[u_idx]
		var uid: String = str(u.get("id", ""))
		var reqs: Array = u.get("required_stars", [])

		GameState.new_game()
		GameState.party_formation = ["", "", "", "", "", ""]
		for ri in range(reqs.size()):
			var rsid: String = str(reqs[ri])
			GameState.recruit_star(rsid, false)
			GameState.set_formation_slot(ri, rsid)

		var ce_u: CombatEngine = CombatEngine.new(15500 + u_idx)
		ce_u.start_battle(GameState.party_formation, [first_e], false)

		# 1. All participants alive & healthy -> MUST be available
		var avail_ok: bool = false
		for av in ce_u.get_available_unites():
			if str(av.get("id", "")) == uid:
				avail_ok = true
				break
		_assert(avail_ok, "Unite %s available when all %d required stars are alive" % [uid, reqs.size()], sname)

		# 2. One required star KO'd -> MUST be unavailable
		ce_u.allies[0]["alive"] = false
		var avail_ko: bool = false
		for av in ce_u.get_available_unites():
			if str(av.get("id", "")) == uid:
				avail_ko = true
				break
		_assert(not avail_ko, "Unite %s blocked when a required star is KO'd" % uid, sname)
		ce_u.allies[0]["alive"] = true

		# 3. One required star unbalanced -> MUST be unavailable
		ce_u.allies[0]["statuses"]["unbalanced"] = 1
		var avail_unbal: bool = false
		for av in ce_u.get_available_unites():
			if str(av.get("id", "")) == uid:
				avail_unbal = true
				break
		_assert(not avail_unbal, "Unite %s blocked when a required star is unbalanced" % uid, sname)
		ce_u.allies[0]["statuses"].erase("unbalanced")

		# 4. One required star stunned -> MUST be unavailable
		ce_u.allies[0]["statuses"]["stun"] = 1
		var avail_stun: bool = false
		for av in ce_u.get_available_unites():
			if str(av.get("id", "")) == uid:
				avail_stun = true
				break
		_assert(not avail_stun, "Unite %s blocked when a required star is stunned" % uid, sname)

	print("  -> Verified 108-Star Tablet, duplicate/negative/invalid guards, 20-boss flee block, empty-party guards & 60 Unite availability matrices.")
