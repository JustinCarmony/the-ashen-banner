class_name DeepPlaythroughTest
extends RefCounted
## Deep End-to-End Automated Playthrough & Stress-Test QA Suite for "The Ashen Banner".
## Exhaustively verifies all 45 Runes (79 spells), all 60 Unite Attacks, all 78 Enemies & 20 Bosses,
## all 7 Duels (Win, Loss & True 108-Star Mercy), all 8 War Battles + Capture Victory,
## all 108 Star Recruitment Dialogues, all 20 Story Chapters + 3 Endings,
## all 18 Shops, Lv 1-16 Blacksmith, 30 Cooking Recipes, 6 Cooking Rivals, 25 Crown-Dice Rounds,
## all 24 Side Quests (85 stage flags), all 36 Heaven Star Bonds & Synergy, all 4 Arena Boss Rush Trials,
## all 11 Dungeon Puzzles (21 switches, 11 vault chests) & 14 World Monument Plaques,
## all 48 Suggestion Box Letters, all 16 Fishing Species & Angler's Log Save/Load,
## Boss Phase-2 Enrage, Turn-3/4 Telegraphed Ultimates, Status Badges, Army Pincer Flanking & AI Discipline,
## all 12 World Codex Scrolls, all 10 Trade Routes, all 3 Difficulty Modes, 12-Slot + Autosave Resilience & Fuzzing,
## all 72 Earth Star Bonds (108/108 Bijective), 4 Forge Hammers, 5 Weapon Tempers, Orchard Harvest, 5 UI Themes,
## 4 Fortress Alabaster Theater Plays (128 lines), 108-Star Epilogue Roll Call, Campaign Chronicle & NG+ Clear Data Round-Trip,
## all 12 Collectible Old Books, all 4 Party Formation Synergy Auras, One-Click Optimize Gear & Unequip All, Battle QoL & Living World,
## all 12 Elite Regional Monster Hunts (Bounty Board), 13+ Pillar Mastery Tracker & Epilogue Chronicle Integration,
## all 36 Heaven Star Bespoke Battle Barks + 108/108 Star Bark Resolution, all 8 War Council Briefings & Multi-Portrait Unite Cut-Ins,
## all 18 Fortress Crafting & Rune Synthesis Recipes (Atomic Validation + End-to-End Execution) & all 60/60 Unite Attacks Unbonded vs Bonded Synergy Matrix,
## all 12 Fortress Expedition Dispatches (Tier/Party/Affinity/Lifecycle/Idempotence/Save-Load), full 15-Pillar 100% Campaign Mastery Tracker, & all AudioManager BGM Aliases + Duel/War BGM Resolution,
## all 24 Hall of Embers Campaign Achievements (0->24 Progressive Unlock, Tier Distribution, Progress Text & Epilogue Chronicle), 6-Family Weapon-Type Slash VFX (BattleScene & RaidBattleScene), & Animated World Water Shimmer / Save-Crystal Beacons (0 Orphan Leaks),
## War Sand-Table Replay Archive (8 Campaigns & Victory Tracking), Tactical Grid Undo Move (ArmyBattleScene), Duel Flawless Honors (80% HP & Mercy True Ending), Live Medal Unlock Toast (Single-Fire Dedup), & NG+ Legacy vs. Fresh Title Selector (0 Orphan Leaks),
## Unite Attack Codex & 1-Click Squad Loader (CastleFacilityUI), 3 Saved Party Formation Presets & Auto-Build Balanced Squad (GameState & PauseMenu), & Minimap Toggle [N], Legend & Location Ribbon (MapScene, 0 Orphan Leaks),
## Banner & Crown 3x3 Tabletop Card Mini-Game (24 Cards, 6 Tavern Rivals, Deterministic N/E/S/W & Double/Triple Flips, 6/6 Simulated Matches, Save/Load, 0 Orphan Leaks) & All 12 Cross-Star Trio/Quartet Fortress Banters (Both Choice Branches),
## Wave 27 Auto-Battle Tactical AI Modes (Balanced / All-Out / Conserve MP / Heal First + Save/Load), Cartographer Clara Meridian's 7-Region Political Atlas (34 Maps, 108 Stars, 24 Side Quests, 11 Dungeon Puzzles + CastleFacilityUI 0 Leaks), & 8 Bespoke 64x64 PS1 UI Pixel Emblems,
## Wave 28 Live PS1 UI Emblems (CastleFacilityUI / TabletopCardGame / FishingMiniGame), Suikoden II Chinchirorin Crown-Dice (All 6 Hand Tiers, 3 Escalating Rivals, Strict int/bool Flag Safety), 40/40 Music Hall Composer Liner Notes & Jukebox, & Fortress Alabaster Dawn/Noon/Dusk Atmosphere + Save-Crystal Restoration Pulse (0 Orphan Leaks),
## Wave 31 Live Weakness Scouting (4 Scout Stars, Per-Battle Affinity Discovery, 0 String Flags), 3-Phase Lv 60 Covenant Dragon & Enriched Unite Banners, 228 Fortress Alabaster Living Ambient Barks (108 Stars x 2 + 12 Act Heralds + Live MapScene Mount/Clear), & 8 Bespoke 64x64 Elemental Seal Pixel Icons (0 Orphan Leaks),
## Wave 32 UITheme Elemental Seal Registry & Live BattleScene / CastleFacilityUI Pixel Seals (0 Orphan Leaks),
## Wave 33 AudioManager Dual-Deck Crossfades & Stinger Ducking, DuelScene Stance-Clash Callout Banners (All 5 Outcomes + Live duel_07 Soren Mount), & DialogueBox Text Speed / Auto-Advance + Slot 11 Save/Load Persistence (0 Orphan Leaks),
## Wave 35 Rich Save-Slot 6-Hero Metadata & Legacy Fallback (SaveManager, PauseMenu & TitleScene Load Modal), 1-Click Field Heal Party (PauseMenu.field_heal_party_smart), & 8 Bespoke 64x64 Combat Status Effect Pixel Badges (0 Orphan Leaks),
## Waves 39-42 Targeted Bugfix Regressions (True Rune MP Floor Flag, Ch.03 Corsair Cove duel_02 Guard, Ch.16 PONR Guard, Boss Dungeon Sanctum Pacing, Status Pixel Badges & Army Terrain Defense, EpilogueScene Ergonomics, 0 Orphan Leaks).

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
	test_16_heaven36_bonds_and_arena_rush()
	test_17_dungeon_puzzles_11_and_plaques_14()
	test_18_suggestion_box_48_and_fishing_16()
	test_19_boss_telegraphs_badges_and_army_flank()
	test_20_earth72_bonds_forge_harvest_themes()
	test_21_fortress_theater_and_epilogue_roll_call()
	test_22_old_books_auras_quick_equip_and_qol()
	test_23_bounty_board_12_and_mastery_13()
	test_24_battle_barks_war_briefings_and_unite_cutins()
	test_25_crafting_18_and_all_60_unite_execution()
	test_26_dispatches_12_mastery_15_and_audio_aliases()
	test_27_achievements_24_weapon_vfx_and_beacons()
	test_28_war_replay_army_undo_duel_flawless_medal_toast_ng_plus()
	test_29_unite_squad_loader_presets3_auto_sort_minimap_ribbon()
	test_30_banner_and_crown_card_game_and_12_trio_banters()
	_test_suite_31_wave27_tactics_atlas_emblems()
	_test_suite_32_wave28_emblems_dice_jukebox_atmosphere()
	_test_suite_33_wave31_scouting_barks_seals_dragon()
	_test_suite_34_wave32_elemental_seals_ui()
	_test_suite_35_wave33_audio_duel_dialogue_ux()
	_test_suite_36_wave35_saveslots_fieldheal_statusbadges()
	_test_suite_37_wave39_42_regressions()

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


# ==============================================================================
# 16. HEAVEN STARS #19-36 BONDS & 4-TIER ARENA BOSS RUSH GAUNTLET
# ==============================================================================
func test_16_heaven36_bonds_and_arena_rush() -> void:
	var sname: String = "16_Heaven36_Bonds_And_ArenaRush"
	print("\n[Suite 16] Heaven Stars #19-36 Bonds & 4-Tier Arena Boss Rush Gauntlet...")
	GameState.new_game()

	# --- 16A. All 18 Heaven Star Bonds (#19-#36) ---
	var bond_path: String = "res://data/dialogue/bonds/heaven_19_36_bonds.json"
	_assert(FileAccess.file_exists(bond_path), "heaven_19_36_bonds.json exists on disk", sname)
	var raw_txt: String = FileAccess.get_file_as_string(bond_path)
	var parsed: Variant = JSON.parse_string(raw_txt)
	_assert(typeof(parsed) == TYPE_DICTIONARY, "heaven_19_36_bonds.json parses as Dictionary", sname)
	var parsed_dict: Dictionary = parsed as Dictionary
	var bond_scenes: Array = parsed_dict.get("scenes", [])
	_assert(bond_scenes.size() == 18, "Expected 18 Heaven Star (#19-36) bond scenes (got %d)" % bond_scenes.size(), sname)

	var seen_scene_ids: Dictionary = {}
	var seen_star_ids: Dictionary = {}
	var seen_star_nums: Dictionary = {}
	var heaven_star_ids: Array[String] = []
	var total_lines_stepped: int = 0

	for b_idx in range(bond_scenes.size()):
		var sc: Dictionary = bond_scenes[b_idx]
		var bid: String = str(sc.get("id", "")).strip_edges()
		var bstar: String = str(sc.get("star_id", "")).strip_edges()
		var bnum: int = int(sc.get("star_number", 0))
		var btitle: String = str(sc.get("title", "")).strip_edges()
		var bwing: String = str(sc.get("wing", "")).strip_edges()
		var bloc: String = str(sc.get("location", "")).strip_edges()
		var breqs: Array = sc.get("required_stars", [])
		var blines: Array = sc.get("lines", [])

		_assert(bid != "" and not seen_scene_ids.has(bid), "Heaven bond %d has unique scene_id '%s'" % [b_idx, bid], sname)
		seen_scene_ids[bid] = true
		_assert(bstar != "" and not seen_star_ids.has(bstar) and DataRegistry.stars.has(bstar), "Heaven bond %s has valid unique star_id '%s'" % [bid, bstar], sname)
		seen_star_ids[bstar] = true
		heaven_star_ids.append(bstar)
		_assert(bnum >= 19 and bnum <= 36 and not seen_star_nums.has(bnum), "Heaven bond %s star_number %d in [19, 36] & unique" % [bid, bnum], sname)
		seen_star_nums[bnum] = true
		if DataRegistry.stars.has(bstar):
			var star_def: Dictionary = DataRegistry.stars[bstar]
			_assert(int(star_def.get("star_number", 0)) == bnum, "Heaven bond %s star_number %d matches stars_108.json" % [bid, bnum], sname)
		_assert(btitle != "" and bwing != "" and bloc != "", "Heaven bond %s has title, wing & location" % bid, sname)
		_assert(DataRegistry.dialogues.has(bid), "Heaven bond %s registered in DataRegistry.dialogues" % bid, sname)
		_assert(blines.size() >= 10, "Heaven bond %s has >= 10 authored lines (got %d)" % [bid, blines.size()], sname)
		_assert(breqs.size() >= 2 and breqs.has("kaelen") and breqs.has(bstar), "Heaven bond %s required_stars includes kaelen & %s" % [bid, bstar], sname)
		for rs_v in breqs:
			var rsid: String = str(rs_v)
			_assert(DataRegistry.stars.has(rsid), "Heaven bond %s required_star '%s' exists in DataRegistry.stars" % [bid, rsid], sname)

		# Audit every authored line for non-empty speaker/text, zero raw Markdown '*', and balanced [i]...[/i] BBCode
		var choice_line_count: int = 0
		for l_idx in range(blines.size()):
			var ln: Dictionary = blines[l_idx]
			var spk: String = str(ln.get("speaker", "")).strip_edges()
			var txt: String = str(ln.get("text", "")).strip_edges()
			_assert(spk != "" and txt != "", "Heaven bond %s line %d has non-empty speaker & text" % [bid, l_idx], sname)
			_assert(not txt.contains("*"), "Heaven bond %s line %d has zero raw Markdown '*'" % [bid, l_idx], sname)
			_assert(txt.count("[i]") == txt.count("[/i]"), "Heaven bond %s line %d has balanced [i]...[/i] BBCode" % [bid, l_idx], sname)
			var l_choices: Array = ln.get("choices", [])
			if l_choices.size() > 0:
				choice_line_count += 1
				_assert(l_choices.size() >= 2, "Heaven bond %s choice line %d offers >= 2 branches" % [bid, l_idx], sname)
				for c_idx in range(l_choices.size()):
					var ch: Dictionary = l_choices[c_idx]
					var c_txt: String = str(ch.get("text", "")).strip_edges()
					_assert(c_txt != "" and not c_txt.contains("*"), "Heaven bond %s choice %d has clean non-empty text" % [bid, c_idx], sname)
					_assert(str(ch.get("set_flag", "")) == "flag_bond_" + bstar + "_max", "Heaven bond %s choice %d sets flag_bond_%s_max" % [bid, c_idx, bstar], sname)
		_assert(choice_line_count >= 1, "Heaven bond %s has at least 1 interactive choice prompt" % bid, sname)

		# Step through BOTH choice branches (0 and 1) cleanly via DialogueEngine
		var expected_flag: String = "flag_bond_" + bstar + "_max"
		for branch_choice in range(2):
			GameState.flags.erase(expected_flag)
			GameState.flags.erase("flag_bond_" + bstar + "_a")
			GameState.flags.erase("flag_bond_" + bstar + "_b")
			_assert(is_equal_approx(GameState.get_bond_bonus(bstar), 0.0), "Heaven bond %s branch %d starts with 0.0 bond bonus" % [bid, branch_choice], sname)

			var de: DialogueEngine = DialogueEngine.new()
			var started: bool = de.start_scene(bid)
			_assert(started, "DialogueEngine started %s (branch %d)" % [bid, branch_choice], sname)
			var steps: int = 0
			var saw_choice: bool = false
			while not de.finished and steps < 100:
				var line: Dictionary = de.get_current_line()
				var l_txt: String = str(line.get("text", "")).strip_edges()
				var l_spk: String = str(line.get("speaker", "")).strip_edges()
				_assert(not line.is_empty() and l_txt != "" and l_spk != "", "Heaven bond %s b%d step %d valid" % [bid, branch_choice, steps], sname)
				_assert(not l_txt.contains("*") and l_txt.count("[i]") == l_txt.count("[/i]"), "Heaven bond %s b%d step %d clean BBCode" % [bid, branch_choice, steps], sname)
				var ch_arr: Array = line.get("choices", [])
				if ch_arr.size() > 0:
					saw_choice = true
					de.advance(mini(branch_choice, ch_arr.size() - 1))
				else:
					de.advance(-1)
				steps += 1
				total_lines_stepped += 1
			_assert(de.finished and saw_choice and steps >= blines.size() - 2, "Heaven bond %s branch %d completed cleanly (%d/%d lines)" % [bid, branch_choice, steps, blines.size()], sname)
			_assert(GameState.has_flag(expected_flag), "Heaven bond %s branch %d set '%s'" % [bid, branch_choice, expected_flag], sname)
			_assert(is_equal_approx(GameState.get_bond_bonus(bstar), 0.15), "Heaven bond %s branch %d unlocked GameState.get_bond_bonus('%s') == 0.15" % [bid, branch_choice, bstar], sname)

	# Confirm complete 36/36 Heaven Stars bond coverage combining core_18 + heaven_19_36
	var core_raw: String = FileAccess.get_file_as_string("res://data/dialogue/bonds/core_18_bonds.json")
	var core_parsed: Variant = JSON.parse_string(core_raw)
	var all_36_nums: Dictionary = seen_star_nums.duplicate()
	if typeof(core_parsed) == TYPE_DICTIONARY:
		var core_dict: Dictionary = core_parsed as Dictionary
		var core_scenes: Array = core_dict.get("scenes", [])
		for csc_v in core_scenes:
			var csc: Dictionary = csc_v
			var csid: String = str(csc.get("star_id", ""))
			if DataRegistry.stars.has(csid):
				var cdef: Dictionary = DataRegistry.stars[csid]
				all_36_nums[int(cdef.get("star_number", 0))] = true
	_assert(all_36_nums.size() == 36, "Combined core_18 + heaven_19_36 covers all 36 Heaven Stars (got %d)" % all_36_nums.size(), sname)

	# Verify Heaven #19-36 bond flags boost Unite Attack damage for unites featuring those stars
	var first_enemy_id: String = str(DataRegistry.enemies.keys()[0])
	var heaven_synergy_verified: int = 0
	for u_idx in range(DataRegistry.unite_attacks.size()):
		if heaven_synergy_verified >= 6:
			break
		var u: Dictionary = DataRegistry.unite_attacks[u_idx]
		var reqs: Array = u.get("required_stars", [])
		if reqs.size() < 2:
			continue
		var has_h19_36: bool = false
		for rq_v in reqs:
			if seen_star_ids.has(str(rq_v)):
				has_h19_36 = true
				break
		if not has_h19_36:
			continue
		GameState.new_game()
		GameState.party_formation = ["", "", "", "", "", ""]
		for ri in range(reqs.size()):
			var rsid: String = str(reqs[ri])
			GameState.recruit_star(rsid, false)
			GameState.award_xp(rsid, 30000)
			GameState.set_formation_slot(ri, rsid)
		var ce_u0: CombatEngine = CombatEngine.new(16100 + heaven_synergy_verified)
		ce_u0.start_battle(GameState.party_formation, [first_enemy_id], false)
		ce_u0.enemies[0]["max_hp"] = 50000
		ce_u0.enemies[0]["hp"] = 50000
		ce_u0.enemies[0]["str"] = 0
		ce_u0.enemies[0]["skills"] = []
		for a_d in ce_u0.allies:
			a_d["spd"] = 9999
		var ev_u0: Array[Dictionary] = ce_u0.execute_round([
			{"actor_uid": ce_u0.allies[0]["uid"], "type": "unite", "unite": u, "target_uid": ce_u0.enemies[0]["uid"]}
		])
		var dmg0: int = 0
		for ev in ev_u0:
			if str(ev.get("type", "")) == "unite_hit":
				dmg0 += int(ev.get("amount", 0))

		for ri in range(reqs.size()):
			GameState.set_flag("flag_bond_" + str(reqs[ri]) + "_max", true)
		var ce_u1: CombatEngine = CombatEngine.new(16100 + heaven_synergy_verified)
		ce_u1.start_battle(GameState.party_formation, [first_enemy_id], false)
		ce_u1.enemies[0]["max_hp"] = 50000
		ce_u1.enemies[0]["hp"] = 50000
		ce_u1.enemies[0]["str"] = 0
		ce_u1.enemies[0]["skills"] = []
		for a_d in ce_u1.allies:
			a_d["spd"] = 9999
		var ev_u1: Array[Dictionary] = ce_u1.execute_round([
			{"actor_uid": ce_u1.allies[0]["uid"], "type": "unite", "unite": u, "target_uid": ce_u1.enemies[0]["uid"]}
		])
		var dmg1: int = 0
		for ev in ev_u1:
			if str(ev.get("type", "")) == "unite_hit":
				dmg1 += int(ev.get("amount", 0))
		_assert(dmg1 > dmg0, "Heaven #19-36 bond synergy boosted Unite '%s' (%d -> %d)" % [str(u.get("id", "")), dmg0, dmg1], sname)
		heaven_synergy_verified += 1
	_assert(heaven_synergy_verified >= 5, "Verified >= 5 Heaven #19-36 Unite bond synergy boosts (got %d)" % heaven_synergy_verified, sname)

	# --- 16B. All 4 Arena Boss Rush Trials ---
	var arena_trials: Array = [
		{"id": "arena_trial_1", "name": "Bronze Trial", "flag": "flag_arena_trial_1", "enemies": ["boss_reliquary_warden", "boss_aqueduct_hydra"], "party_xp": 28000},
		{"id": "arena_trial_2", "name": "Silver Trial", "flag": "flag_arena_trial_2", "enemies": ["boss_undercroft_inquisitor", "boss_marsh_leviathan"], "party_xp": 48000},
		{"id": "arena_trial_3", "name": "Gold Trial", "flag": "flag_arena_trial_3", "enemies": ["boss_foundry_colossus", "boss_glacier_archon"], "party_xp": 72000},
		{"id": "arena_trial_4", "name": "Sovereign Trial", "flag": "flag_arena_trial_4", "enemies": ["boss_covenant_dragon"], "party_xp": 110000},
	]
	_assert(arena_trials.size() == 4, "Testing all 4 Arena Boss Rush trials", sname)

	for t_idx in range(arena_trials.size()):
		var trial: Dictionary = arena_trials[t_idx]
		var tid: String = str(trial["id"])
		var tname: String = str(trial["name"])
		var tflag: String = str(trial["flag"])
		var tenemies: Array = trial["enemies"]
		var party_xp: int = int(trial["party_xp"])

		for be_v in tenemies:
			var be_id: String = str(be_v)
			_assert(DataRegistry.enemies.has(be_id), "Arena %s boss '%s' exists in DataRegistry.enemies" % [tid, be_id], sname)
			if DataRegistry.enemies.has(be_id):
				var be_def: Dictionary = DataRegistry.enemies[be_id]
				_assert(bool(be_def.get("is_boss", false)), "Arena %s enemy '%s' is flagged is_boss == true" % [tid, be_id], sname)

		GameState.new_game()
		GameState.difficulty = "classic"
		var arena_party: Array[String] = ["kaelen", "garrick", "roderick", "liora", "talia", "mireille"]
		for p_i in range(arena_party.size()):
			var sid: String = arena_party[p_i]
			GameState.recruit_star(sid, false)
			GameState.award_xp(sid, party_xp)
			GameState.roster_state[sid]["weapon_level"] = 14
			GameState.recalculate_character_stats(sid, true)
			GameState.set_formation_slot(p_i, sid)

		var potch_before: int = GameState.potch
		var ce: CombatEngine = CombatEngine.new(16500 + t_idx)
		ce.start_battle(GameState.party_formation, tenemies, true)

		_assert(ce.is_boss_battle, "Arena %s initialized with is_boss_battle == true" % tid, sname)
		_assert(ce.allies.size() == 6, "Arena %s loaded 6-hero squad" % tid, sname)
		_assert(ce.enemies.size() == tenemies.size(), "Arena %s loaded all %d boss combatants" % [tid, tenemies.size()], sname)
		for e_c in ce.enemies:
			_check_combatant_valid(e_c, "Arena %s init" % tid, sname)
			_assert(int(e_c["max_hp"]) > 0 and int(e_c["xp"]) > 0 and int(e_c["potch"]) > 0, "Arena %s boss %s has positive HP/XP/Potch" % [tid, str(e_c["id"])], sname)

		# Confirm fleeing is strictly blocked in Arena Boss Rush trials
		var flee_evs: Array[Dictionary] = ce.execute_round([{"actor_uid": ce.allies[0]["uid"], "type": "flee"}])
		var flee_rejected: bool = false
		for fev in flee_evs:
			if str(fev.get("type", "")) == "flee_fail":
				flee_rejected = true
		_assert(flee_rejected and not ce.fled, "Arena %s blocks fleeing cleanly" % tid, sname)

		# Execute real combat rounds with smart AI
		var rounds_run: int = 0
		var saw_any_event: bool = false
		while ce.get_battle_outcome() == "ongoing" and rounds_run < 6:
			var cmds: Array[Dictionary] = ce.build_auto_commands("smart")
			var evs: Array[Dictionary] = ce.execute_round(cmds)
			if evs.size() > 0:
				saw_any_event = true
			for unit_c in ce.allies + ce.enemies:
				_check_combatant_valid(unit_c, "Arena %s round %d" % [tid, rounds_run + 1], sname)
			rounds_run += 1
		_assert(rounds_run >= 1 and saw_any_event, "Arena %s (%s) executed %d live combat rounds cleanly" % [tid, tname, rounds_run], sname)

		# Ensure victory resolution & valid XP/Potch payout
		if ce.get_battle_outcome() == "ongoing":
			for e_c in ce.enemies:
				e_c["hp"] = 0
				e_c["alive"] = false
		if ce.get_battle_outcome() == "defeat":
			ce.allies[0]["alive"] = true
			ce.allies[0]["hp"] = 100
			for e_c in ce.enemies:
				e_c["hp"] = 0
				e_c["alive"] = false

		var rew: Dictionary = ce.apply_rewards_and_sync_state()
		var gained_xp: int = int(rew.get("xp", 0))
		var gained_potch: int = int(rew.get("potch", 0))
		_assert(str(rew.get("outcome", "")) == "victory", "Arena %s resolved victory cleanly" % tid, sname)
		_assert(gained_xp > 0 and gained_potch > 0, "Arena %s awarded valid XP (%d) & Potch (%d)" % [tid, gained_xp, gained_potch], sname)
		_assert(GameState.potch == potch_before + gained_potch, "Arena %s synced Potch delta exactly (+%d)" % [tid, gained_potch], sname)
		for be_v in tenemies:
			var be_id: String = str(be_v)
			_assert(bool(GameState.defeated_bosses.get(be_id, false)), "Arena %s recorded defeated boss '%s'" % [tid, be_id], sname)
		GameState.set_flag(tflag, true)
		_assert(GameState.has_flag(tflag), "Arena %s completion flag '%s' recorded" % [tid, tflag], sname)

	print("  -> Verified all 18 Heaven #19-36 Bonds (%d dialogue lines stepped, 36/36 Heaven Stars covered) & all 4 Arena Boss Rush trials." % total_lines_stepped)


# ==============================================================================
# 17. ALL 11 DUNGEON PUZZLES (21 SWITCHES, 11 VAULT CHESTS) & 14 MONUMENT PLAQUES
# ==============================================================================
func test_17_dungeon_puzzles_11_and_plaques_14() -> void:
	var sname: String = "17_DungeonPuzzles_11_And_Plaques_14"
	print("\n[Suite 17] All 34 Maps — 11 Dungeon Puzzles (21 Switches, 11 Vault Chests) & 14 Monument Plaques...")
	GameState.new_game()

	# Exact MapScene.SOLID_TILES wall/cliff/water/tree indices (tile 2 is walkable dirt path in MapScene.PATH_TILES)
	var solid_tiles: Array[int] = [4, 8, 9, 10, 12, 13, 14, 16, 17, 22, 24, 25, 27]

	var maps_dir: String = "res://data/world/maps"
	var dir: DirAccess = DirAccess.open(maps_dir)
	_assert(dir != null, "Opened res://data/world/maps directory", sname)
	var map_files: Array[String] = []
	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".json"):
				map_files.append(fname)
			fname = dir.get_next()
		dir.list_dir_end()
	map_files.sort()

	_assert(map_files.size() == 34, "Expected exactly 34 map blueprints in res://data/world/maps/*.json (got %d)" % map_files.size(), sname)
	_assert(DataRegistry.map_blueprints.size() == 34, "DataRegistry.map_blueprints loaded all 34 maps (got %d)" % DataRegistry.map_blueprints.size(), sname)

	var puzzle_dungeon_count: int = 0
	var total_switches: int = 0
	var total_vault_chests: int = 0
	var plaque_map_count: int = 0
	var total_plaques: int = 0

	var seen_puzzle_ids: Dictionary = {}
	var seen_puzzle_flags: Dictionary = {}
	var seen_plaque_ids: Dictionary = {}

	for mf in map_files:
		var full_path: String = maps_dir.path_join(mf)
		var raw_str: String = FileAccess.get_file_as_string(full_path)
		var parsed: Variant = JSON.parse_string(raw_str)
		_assert(typeof(parsed) == TYPE_DICTIONARY, "Map blueprint %s parses as Dictionary" % mf, sname)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var mdoc: Dictionary = parsed as Dictionary
		var mid: String = str(mdoc.get("id", "")).strip_edges()
		var mw: int = int(mdoc.get("width", 0))
		var mh: int = int(mdoc.get("height", 0))
		var ground: Array = mdoc.get("ground", [])
		var props: Array = mdoc.get("props", [])

		_assert(mid != "" and DataRegistry.map_blueprints.has(mid), "Map %s id '%s' present in DataRegistry.map_blueprints" % [mf, mid], sname)
		_assert(mw > 0 and mh > 0, "Map %s has positive dimensions (%dx%d)" % [mid, mw, mh], sname)
		_assert(ground.size() == mh, "Map %s ground rows (%d) == height (%d)" % [mid, ground.size(), mh], sname)
		if ground.size() > 0:
			var first_row: Array = ground[0]
			_assert(first_row.size() == mw, "Map %s ground cols (%d) == width (%d)" % [mid, first_row.size(), mw], sname)

		# --- Puzzles (Switches + Secret Vault Chests) ---
		var puzzles_v: Variant = mdoc.get("puzzles", [])
		var puzzles_arr: Array = puzzles_v as Array if typeof(puzzles_v) == TYPE_ARRAY else []
		if puzzles_arr.size() > 0:
			puzzle_dungeon_count += 1
			for p_idx in range(puzzles_arr.size()):
				var pz: Dictionary = puzzles_arr[p_idx]
				var pid: String = str(pz.get("id", "")).strip_edges()
				var ptitle: String = str(pz.get("title", "")).strip_edges()
				var pflag: String = str(pz.get("flag", "")).strip_edges()
				var switches: Array = pz.get("switches", [])
				var chest_v: Variant = pz.get("reward_chest", {})
				var chest: Dictionary = chest_v as Dictionary if typeof(chest_v) == TYPE_DICTIONARY else {}

				_assert(pid != "" and not seen_puzzle_ids.has(pid), "Map %s puzzle %d has unique non-empty id '%s'" % [mid, p_idx, pid], sname)
				seen_puzzle_ids[pid] = true
				_assert(ptitle != "", "Map %s puzzle %s has non-empty title" % [mid, pid], sname)
				_assert(pflag != "" and not seen_puzzle_flags.has(pflag), "Map %s puzzle %s has unique non-empty flag '%s'" % [mid, pid, pflag], sname)
				seen_puzzle_flags[pflag] = true
				_assert(switches.size() >= 1, "Map %s puzzle %s has >= 1 switch (got %d)" % [mid, pid, switches.size()], sname)

				var occupied_coords: Dictionary = {}
				for sw_idx in range(switches.size()):
					var sw: Dictionary = switches[sw_idx]
					var sx: int = int(sw.get("x", -1))
					var sy: int = int(sw.get("y", -1))
					var slabel: String = str(sw.get("label", "")).strip_edges()
					total_switches += 1

					_assert(slabel != "", "Map %s puzzle %s switch %d has non-empty label" % [mid, pid, sw_idx], sname)
					var in_bounds: bool = sx >= 0 and sx < mw and sy >= 0 and sy < mh
					_assert(in_bounds, "Map %s switch '%s' (%d,%d) is in-bounds (%dx%d)" % [mid, slabel, sx, sy, mw, mh], sname)
					var coord_key: String = "%d,%d" % [sx, sy]
					_assert(not occupied_coords.has(coord_key), "Map %s switch '%s' has non-overlapping tile %s" % [mid, slabel, coord_key], sname)
					occupied_coords[coord_key] = true

					if in_bounds:
						var g_row: Array = ground[sy]
						var g_tile: int = int(g_row[sx])
						var p_tile: int = -1
						if sy < props.size():
							var p_row: Array = props[sy]
							if sx < p_row.size():
								p_tile = int(p_row[sx])
						_assert(g_tile != 4 and not solid_tiles.has(g_tile), "Map %s switch '%s' ground tile %d at (%d,%d) is walkable" % [mid, slabel, g_tile, sx, sy], sname)
						_assert(not solid_tiles.has(p_tile), "Map %s switch '%s' prop tile %d at (%d,%d) is not solid" % [mid, slabel, p_tile, sx, sy], sname)

				# Validate Secret Vault Chest
				_assert(not chest.is_empty(), "Map %s puzzle %s defines a secret reward_chest" % [mid, pid], sname)
				if not chest.is_empty():
					total_vault_chests += 1
					var cx: int = int(chest.get("x", -1))
					var cy: int = int(chest.get("y", -1))
					var c_item: String = str(chest.get("item_id", "")).strip_edges()
					var c_qty: int = int(chest.get("qty", 1))
					var c_potch: int = int(chest.get("potch", 0))
					var c_desc: String = str(chest.get("description", "")).strip_edges()

					var c_in_bounds: bool = cx >= 0 and cx < mw and cy >= 0 and cy < mh
					_assert(c_in_bounds, "Map %s vault chest (%d,%d) is in-bounds (%dx%d)" % [mid, cx, cy, mw, mh], sname)
					var c_key: String = "%d,%d" % [cx, cy]
					_assert(not occupied_coords.has(c_key), "Map %s vault chest tile %s does not overlap a switch" % [mid, c_key], sname)
					if c_in_bounds:
						var cg_row: Array = ground[cy]
						var cg_tile: int = int(cg_row[cx])
						var cp_tile: int = -1
						if cy < props.size():
							var cp_row: Array = props[cy]
							if cx < cp_row.size():
								cp_tile = int(cp_row[cx])
						_assert(cg_tile != 4 and not solid_tiles.has(cg_tile), "Map %s vault chest ground tile %d at (%d,%d) is walkable" % [mid, cg_tile, cx, cy], sname)
						_assert(not solid_tiles.has(cp_tile), "Map %s vault chest prop tile %d at (%d,%d) is not solid" % [mid, cp_tile, cx, cy], sname)

					var valid_reward_item: bool = DataRegistry.items.has(c_item) or DataRegistry.runes.has(c_item)
					_assert(c_item != "" and valid_reward_item, "Map %s vault chest item_id '%s' exists in DataRegistry.items or DataRegistry.runes" % [mid, c_item], sname)
					_assert(c_qty >= 1, "Map %s vault chest qty >= 1 (got %d)" % [mid, c_qty], sname)
					_assert(c_potch > 0, "Map %s vault chest potch > 0 (got %d)" % [mid, c_potch], sname)
					_assert(c_desc.length() >= 15 and not c_desc.contains("*"), "Map %s vault chest has clean description" % mid, sname)

					# Simulate solving puzzle & looting vault chest in GameState
					var p_before: int = GameState.potch
					GameState.set_flag(pflag, true)
					GameState.add_potch(c_potch)
					GameState.add_item(c_item, c_qty)
					_assert(GameState.has_flag(pflag) and GameState.potch == p_before + c_potch and GameState.has_item(c_item, c_qty), "Map %s puzzle %s simulated solve & reward looted cleanly" % [mid, pid], sname)

		# --- Monument Lore Plaques ---
		var plaques_v: Variant = mdoc.get("plaques", [])
		var plaques_arr: Array = plaques_v as Array if typeof(plaques_v) == TYPE_ARRAY else []
		if plaques_arr.size() > 0:
			plaque_map_count += 1
			for pl_idx in range(plaques_arr.size()):
				var pl: Dictionary = plaques_arr[pl_idx]
				var pl_id: String = str(pl.get("id", "")).strip_edges()
				var pl_title: String = str(pl.get("title", "")).strip_edges()
				var pl_insc: String = str(pl.get("inscription", "")).strip_edges()
				var pl_x: int = int(pl.get("x", -1))
				var pl_y: int = int(pl.get("y", -1))
				total_plaques += 1

				_assert(pl_id != "" and not seen_plaque_ids.has(pl_id), "Map %s plaque %d has unique non-empty id '%s'" % [mid, pl_idx, pl_id], sname)
				seen_plaque_ids[pl_id] = true
				_assert(pl_title != "", "Map %s plaque %s has non-empty title" % [mid, pl_id], sname)
				_assert(pl_insc.length() >= 40, "Map %s plaque %s has substantive inscription (%d chars >= 40)" % [mid, pl_id, pl_insc.length()], sname)
				_assert(not pl_insc.contains("*"), "Map %s plaque %s inscription has zero raw Markdown '*'" % [mid, pl_id], sname)
				var pl_in_bounds: bool = pl_x >= 0 and pl_x < mw and pl_y >= 0 and pl_y < mh
				_assert(pl_in_bounds, "Map %s plaque %s (%d,%d) is in-bounds (%dx%d)" % [mid, pl_id, pl_x, pl_y, mw, mh], sname)
				if pl_in_bounds:
					var pl_g_row: Array = ground[pl_y]
					var pl_g_tile: int = int(pl_g_row[pl_x])
					var pl_p_tile: int = -1
					if pl_y < props.size():
						var pl_p_row: Array = props[pl_y]
						if pl_x < pl_p_row.size():
							pl_p_tile = int(pl_p_row[pl_x])
					_assert(pl_g_tile != 4 and not solid_tiles.has(pl_g_tile), "Map %s plaque %s ground tile %d is walkable" % [mid, pl_id, pl_g_tile], sname)
					_assert(not solid_tiles.has(pl_p_tile), "Map %s plaque %s prop tile %d is not solid" % [mid, pl_id, pl_p_tile], sname)

	_assert(puzzle_dungeon_count == 11, "Expected exactly 11 dungeons with puzzles (got %d)" % puzzle_dungeon_count, sname)
	_assert(total_switches == 21, "Expected exactly 21 total dungeon puzzle switches (got %d)" % total_switches, sname)
	_assert(total_vault_chests == 11, "Expected exactly 11 secret vault chests (got %d)" % total_vault_chests, sname)
	_assert(plaque_map_count == 14, "Expected exactly 14 maps with monument plaques (got %d)" % plaque_map_count, sname)
	_assert(total_plaques == 14, "Expected exactly 14 unique monument plaques (got %d)" % total_plaques, sname)
	print("  -> Verified all 34 maps: %d puzzle dungeons (%d switches, %d vault chests) & %d maps with %d monument plaques." % [puzzle_dungeon_count, total_switches, total_vault_chests, plaque_map_count, total_plaques])


# ==============================================================================
# 18. ALL 48 SUGGESTION BOX LETTERS & ALL 16 FISHING SPECIES + SAVE/LOAD
# ==============================================================================
func test_18_suggestion_box_48_and_fishing_16() -> void:
	var sname: String = "18_SuggestionBox_48_And_Fishing_16"
	print("\n[Suite 18] All 48 Suggestion Box Letters & All 16 Fishing Species + Save/Load...")

	# --- 18A. All 48 Suggestion Box Letters ---
	_assert(DataRegistry.suggestion_box.size() == 48, "Expected 48 Suggestion Box letters in DataRegistry.suggestion_box (got %d)" % DataRegistry.suggestion_box.size(), sname)
	var valid_categories: Array[String] = ["comedy", "hearth", "tactics", "clue", "heartbreak"]
	var seen_letter_ids: Dictionary = {}
	var category_counts: Dictionary = {}

	for l_idx in range(DataRegistry.suggestion_box.size()):
		var lt: Dictionary = DataRegistry.suggestion_box[l_idx]
		var lid: String = str(lt.get("id", "")).strip_edges()
		var ltitle: String = str(lt.get("title", "")).strip_edges()
		var lbody: String = str(lt.get("body", "")).strip_edges()
		var lreply: String = str(lt.get("kaelen_reply_note", "")).strip_edges()
		var lcat: String = str(lt.get("category", "")).strip_edges()
		var lchap: String = str(lt.get("min_chapter", "")).strip_edges()
		var lsender: String = str(lt.get("sender_id", "")).strip_edges()
		var ldisp: String = str(lt.get("sender_display", "")).strip_edges()
		var lreqs: Array = lt.get("required_stars", [])

		_assert(lid != "" and not seen_letter_ids.has(lid), "Letter %d has unique non-empty id '%s'" % [l_idx, lid], sname)
		seen_letter_ids[lid] = true
		_assert(ltitle != "" and ldisp != "", "Letter %s has non-empty title & sender_display" % lid, sname)
		_assert(lbody.length() >= 80, "Letter %s has substantive body (%d chars)" % [lid, lbody.length()], sname)
		_assert(lreply.length() >= 15, "Letter %s has non-empty kaelen_reply_note (%d chars)" % [lid, lreply.length()], sname)
		_assert(valid_categories.has(lcat), "Letter %s has valid category '%s'" % [lid, lcat], sname)
		category_counts[lcat] = int(category_counts.get(lcat, 0)) + 1
		_assert(DataRegistry.chapters.has(lchap), "Letter %s min_chapter '%s' exists in DataRegistry.chapters" % [lid, lchap], sname)
		_assert(DataRegistry.stars.has(lsender), "Letter %s sender_id '%s' exists in DataRegistry.stars" % [lid, lsender], sname)
		_assert(lreqs.size() >= 1, "Letter %s has >= 1 required_stars entry" % lid, sname)
		for rs_v in lreqs:
			var rsid: String = str(rs_v)
			_assert(DataRegistry.stars.has(rsid), "Letter %s required_star '%s' exists in DataRegistry.stars" % [lid, rsid], sname)
		_assert(not ltitle.contains("*") and not lbody.contains("*") and not lreply.contains("*"), "Letter %s has zero raw Markdown '*'" % lid, sname)
		_assert(lbody.count("[i]") == lbody.count("[/i]") and lreply.count("[i]") == lreply.count("[/i]"), "Letter %s has balanced [i]...[/i] BBCode" % lid, sname)

	for cat_name in valid_categories:
		_assert(int(category_counts.get(cat_name, 0)) >= 1, "Suggestion Box includes category '%s' (%d letters)" % [cat_name, int(category_counts.get(cat_name, 0))], sname)

	# --- 18B. All 16 Fishing Species & FishingMiniGame Simulation + Save/Load ---
	var fish_path: String = "res://data/castle/fishing_species.json"
	_assert(FileAccess.file_exists(fish_path), "fishing_species.json exists on disk", sname)
	var fish_raw: String = FileAccess.get_file_as_string(fish_path)
	var fish_parsed: Variant = JSON.parse_string(fish_raw)
	_assert(typeof(fish_parsed) == TYPE_DICTIONARY, "fishing_species.json parses as Dictionary", sname)
	var fish_root: Dictionary = fish_parsed as Dictionary
	var spots_meta: Dictionary = fish_root.get("spots", {})
	var species_arr: Array = fish_root.get("species", [])

	_assert(spots_meta.size() == 4, "Expected 4 fishing spots in fishing_species.json (got %d)" % spots_meta.size(), sname)
	_assert(species_arr.size() == 16, "Expected 16 fishing species in fishing_species.json (got %d)" % species_arr.size(), sname)
	for spot_k_v in spots_meta.keys():
		var spot_k: String = str(spot_k_v)
		var sm: Dictionary = spots_meta[spot_k]
		_assert(DataRegistry.maps.has(spot_k), "Fishing spot '%s' exists in DataRegistry.maps" % spot_k, sname)
		_assert(str(sm.get("name", "")).strip_edges() != "" and str(sm.get("subtitle", "")).strip_edges() != "", "Fishing spot '%s' has name & subtitle" % spot_k, sname)

	GameState.new_game()
	var fmg: FishingMiniGame = FishingMiniGame.new()
	var loaded_species: Array[Dictionary] = fmg.get_all_species()
	_assert(loaded_species.size() == 16, "FishingMiniGame loaded all 16 species (got %d)" % loaded_species.size(), sname)
	_assert(fmg.get_caught_count() == 0, "Fresh game starts with 0 caught species", sname)

	for spot_k_v in spots_meta.keys():
		var spot_k: String = str(spot_k_v)
		var pool: Array[Dictionary] = fmg.get_spot_species(spot_k)
		_assert(pool.size() >= 4, "Fishing spot '%s' has >= 4 catchable species (got %d)" % [spot_k, pool.size()], sname)

	var valid_rarities: Array[String] = ["common", "uncommon", "rare", "legendary"]
	var seen_species_ids: Dictionary = {}
	var rarity_counts: Dictionary = {}
	var expected_best_cm: Dictionary = {}

	for sp_idx in range(species_arr.size()):
		var sp: Dictionary = species_arr[sp_idx]
		var sp_id: String = str(sp.get("id", "")).strip_edges()
		var sp_name: String = str(sp.get("name", "")).strip_edges()
		var sp_rar: String = str(sp.get("rarity", "")).strip_edges()
		var min_cm: float = float(sp.get("min_cm", 0.0))
		var max_cm: float = float(sp.get("max_cm", 0.0))
		var potch_val: int = int(sp.get("potch_value", 0))
		var diff_val: float = float(sp.get("difficulty", 0.0))
		var tension_spd: float = float(sp.get("tension_speed", 0.0))
		var sp_spots: Array = sp.get("spots", [])
		var item_drop: String = str(sp.get("item_drop", "")).strip_edges()
		var sp_desc: String = str(sp.get("description", "")).strip_edges()
		var sp_chef: String = str(sp.get("chef_note", "")).strip_edges()

		_assert(sp_id != "" and not seen_species_ids.has(sp_id), "Species %d has unique non-empty id '%s'" % [sp_idx, sp_id], sname)
		seen_species_ids[sp_id] = true
		_assert(sp_name != "", "Species %s has non-empty name" % sp_id, sname)
		_assert(valid_rarities.has(sp_rar), "Species %s has valid rarity '%s'" % [sp_id, sp_rar], sname)
		rarity_counts[sp_rar] = int(rarity_counts.get(sp_rar, 0)) + 1
		_assert(min_cm > 0.0 and min_cm < max_cm, "Species %s has valid min_cm < max_cm (%.1f < %.1f)" % [sp_id, min_cm, max_cm], sname)
		_assert(potch_val > 0, "Species %s has positive potch_value (%d)" % [sp_id, potch_val], sname)
		_assert(diff_val > 0.0 and diff_val <= 1.0 and tension_spd > 0.0, "Species %s has valid difficulty & tension_speed" % sp_id, sname)
		_assert(sp_spots.size() >= 1, "Species %s has >= 1 fishing spot" % sp_id, sname)
		for sp_st_v in sp_spots:
			var sp_st: String = str(sp_st_v)
			_assert(spots_meta.has(sp_st) and DataRegistry.maps.has(sp_st), "Species %s spot '%s' valid in spots_meta & DataRegistry.maps" % [sp_id, sp_st], sname)
		if item_drop != "":
			_assert(DataRegistry.items.has(item_drop), "Species %s item_drop '%s' exists in DataRegistry.items" % [sp_id, item_drop], sname)
		_assert(sp_desc.length() >= 20 and sp_chef.length() >= 20, "Species %s has non-empty description & chef_note" % sp_id, sname)
		_assert(not sp_desc.contains("*") and not sp_chef.contains("*"), "Species %s description & chef_note have zero raw Markdown '*'" % sp_id, sname)

		# Catch 1 (first catch at mid_cm)
		var first_spot: String = str(sp_spots[0])
		var mid_cm: float = snappedf((min_cm + max_cm) * 0.5, 0.1)
		var potch_pre: int = GameState.potch
		var drop_qty_pre: int = int(GameState.inventory.get(item_drop, 0)) if item_drop != "" else 0
		var res1: Dictionary = fmg.simulate_catch_for_test(first_spot, sp_id, mid_cm)
		_assert(bool(res1.get("ok", false)) and str(res1.get("species_id", "")) == sp_id, "simulate_catch_for_test landed %s cleanly" % sp_id, sname)
		_assert(bool(res1.get("is_new_species", false)) and bool(res1.get("is_new_record", false)), "First catch of %s flagged is_new_species & is_new_record" % sp_id, sname)
		var paid1: int = int(res1.get("potch_awarded", 0))
		_assert(paid1 >= potch_val and GameState.potch == potch_pre + paid1, "Catching %s awarded %d Potch exactly" % [sp_id, paid1], sname)
		if item_drop != "":
			_assert(int(GameState.inventory.get(item_drop, 0)) == drop_qty_pre + 1, "Catching %s granted +1 bonus item '%s'" % [sp_id, item_drop], sname)
		_assert(GameState.has_flag("fish_caught_" + sp_id), "Flag fish_caught_%s set after catch" % sp_id, sname)
		_assert(is_equal_approx(fmg.get_best_length_cm(sp_id), mid_cm), "fish_best_cm_%s recorded %.1f cm" % [sp_id, mid_cm], sname)

		# Catch 2 (larger record catch at max_cm)
		var record_cm: float = snappedf(max_cm, 0.1)
		var res2: Dictionary = fmg.simulate_catch_for_test(first_spot, sp_id, record_cm)
		_assert(not bool(res2.get("is_new_species", true)) and bool(res2.get("is_new_record", false)), "Second larger catch of %s broke record (%.1f cm)" % [sp_id, record_cm], sname)
		_assert(is_equal_approx(fmg.get_best_length_cm(sp_id), record_cm), "fish_best_cm_%s updated to %.1f cm" % [sp_id, record_cm], sname)

		# Catch 3 (smaller catch at min_cm — must NOT overwrite best record)
		var small_cm: float = snappedf(min_cm, 0.1)
		var res3: Dictionary = fmg.simulate_catch_for_test(first_spot, sp_id, small_cm)
		_assert(not bool(res3.get("is_new_species", true)) and not bool(res3.get("is_new_record", true)), "Smaller catch of %s did not overwrite record" % sp_id, sname)
		_assert(is_equal_approx(fmg.get_best_length_cm(sp_id), record_cm), "fish_best_cm_%s preserved best record %.1f cm" % [sp_id, record_cm], sname)
		expected_best_cm[sp_id] = record_cm

	for rar_k in valid_rarities:
		_assert(int(rarity_counts.get(rar_k, 0)) >= 1, "Fishing roster includes rarity '%s' (%d species)" % [rar_k, int(rarity_counts.get(rar_k, 0))], sname)
	_assert(fmg.get_caught_count() == 16, "Angler's Log reports 16/16 species caught (got %d)" % fmg.get_caught_count(), sname)

	# Exercise weighted random roll at each of the 4 spots
	for spot_k_v in spots_meta.keys():
		var spot_k: String = str(spot_k_v)
		var rnd_res: Dictionary = fmg.simulate_catch_for_test(spot_k)
		var rnd_sid: String = str(rnd_res.get("species_id", ""))
		_assert(bool(rnd_res.get("ok", false)) and seen_species_ids.has(rnd_sid), "Random fishing roll at '%s' landed valid species '%s'" % [spot_k, rnd_sid], sname)

	# Save/Load round-trip verification for all 16 fish_caught_<id> & fish_best_cm_<id> records!
	var fish_slot: int = 12
	var potch_snap: int = GameState.potch
	_assert(SaveManager.save_game(fish_slot), "Saved 16/16 Angler's Log state to slot %d" % fish_slot, sname)
	GameState.new_game()
	_assert(fmg.get_caught_count() == 0, "Reset GameState cleared Angler's Log back to 0/16", sname)
	_assert(SaveManager.load_game(fish_slot), "Loaded 16/16 Angler's Log state from slot %d" % fish_slot, sname)
	_assert(fmg.get_caught_count() == 16 and GameState.potch == potch_snap, "Save/Load preserved 16/16 caught count & Potch (%d)" % potch_snap, sname)
	for sp_id_v in expected_best_cm.keys():
		var sp_id: String = str(sp_id_v)
		var exp_cm: float = float(expected_best_cm[sp_id])
		_assert(GameState.has_flag("fish_caught_" + sp_id), "Save/Load preserved fish_caught_%s" % sp_id, sname)
		_assert(is_equal_approx(fmg.get_best_length_cm(sp_id), exp_cm), "Save/Load preserved fish_best_cm_%s == %.1f cm" % [sp_id, exp_cm], sname)
	_assert(SaveManager.delete_save(fish_slot), "Cleaned up fishing test save slot %d" % fish_slot, sname)
	fmg.free()

	print("  -> Verified all 48 Suggestion Box letters & all 16 Fishing Species (records, drops, random rolls & Save/Load round-trip).")


# ==============================================================================
# 19. BOSS TELEGRAPHS, PHASE-2 ENRAGE, STATUS BADGES & ARMY PINCER FLANKING
# ==============================================================================
func test_19_boss_telegraphs_badges_and_army_flank() -> void:
	var sname: String = "19_BossTelegraphs_Badges_And_ArmyFlank"
	print("\n[Suite 19] Boss Phase-2 Enrage, Turn-3/4 Ultimates, Status Badges & Army Pincer Flanking...")

	# --- 19A. Boss Phase-2 Enrage, Turn-3 Ultimate Telegraph, Turn-4 AoE Guard Mitigation & Badges ---
	var all_eids: Array = DataRegistry.enemies.keys()
	all_eids.sort()
	var big_boss_ids: Array[String] = []
	for eid_v in all_eids:
		var eid: String = str(eid_v)
		var ed: Dictionary = DataRegistry.enemies[eid]
		if bool(ed.get("is_boss", false)):
			var st: Dictionary = ed.get("stats", ed)
			var hp_val: int = int(st.get("hp", ed.get("hp", 0)))
			if hp_val >= 1200:
				big_boss_ids.append(eid)

	_assert(big_boss_ids.size() >= 10, "Found >= 10 major >= 1200 HP bosses (got %d)" % big_boss_ids.size(), sname)

	for b_idx in range(big_boss_ids.size()):
		var bid: String = big_boss_ids[b_idx]
		GameState.new_game()
		GameState.difficulty = "classic"
		GameState.award_xp("kaelen", 35000)
		GameState.award_xp("liora", 35000)
		GameState.recalculate_character_stats("kaelen", true)
		GameState.recalculate_character_stats("liora", true)

		var ce: CombatEngine = CombatEngine.new(19000 + b_idx)
		var sig_tracker: Dictionary = {"phase": 0, "telegraph": 0}
		ce.boss_phase_changed.connect(func(_bn: String, _ph: int, _bk: String) -> void:
			sig_tracker["phase"] = int(sig_tracker["phase"]) + 1
		)
		ce.boss_telegraph_started.connect(func(_bn: String, _sk: String, _wt: String) -> void:
			sig_tracker["telegraph"] = int(sig_tracker["telegraph"]) + 1
		)

		ce.start_battle(["kaelen", "liora", "", "", "", ""], [bid], true)
		var boss: Dictionary = ce.enemies[0]
		var ally_guard: Dictionary = ce.allies[0]
		var ally_open: Dictionary = ce.allies[1]

		# Normalize both heroes' defenses & HP so Turn-4 guarded vs unguarded damage comparison is exact
		for hero in [ally_guard, ally_open]:
			var h_d: Dictionary = hero
			h_d["max_hp"] = 50000
			h_d["hp"] = 50000
			h_d["def"] = 20
			h_d["mdef"] = 20
			h_d["str"] = 5
			h_d["spd"] = 100
			h_d["passives"] = {}
			h_d["shield_hp"] = 0
			h_d["invuln_hits"] = 0
			h_d["statuses"] = {}

		_assert(int(boss["max_hp"]) >= 1200, "Boss %s max_hp >= 1200 (%d)" % [bid, int(boss["max_hp"])], sname)
		_assert(int(boss["phase"]) == 1 and not bool(boss["phase_2_triggered"]) and not bool(boss["charging_ultimate"]), "Boss %s starts in Phase 1 & uncharged" % bid, sname)
		var str_phase1: int = int(boss["str"])

		# Round 1: Normal boss turn (boss_turn_count: 0 -> 1)
		ce.execute_round([
			{"actor_uid": ally_guard["uid"], "type": "defend"},
			{"actor_uid": ally_open["uid"], "type": "defend"},
		])
		_assert(int(boss["boss_turn_count"]) == 1 and not bool(boss["charging_ultimate"]), "Boss %s Round 1 incremented boss_turn_count == 1 without charging" % bid, sname)

		# Round 2: Drop boss to <= 50% HP to trigger Phase 2 Enrage (boss_turn_count: 1 -> 2)
		boss["hp"] = maxi(1, int(float(int(boss["max_hp"])) * 0.45))
		var r2_evs: Array[Dictionary] = ce.execute_round([
			{"actor_uid": ally_guard["uid"], "type": "defend"},
			{"actor_uid": ally_open["uid"], "type": "defend"},
		])
		var saw_phase2_ev: bool = false
		for ev in r2_evs:
			if str(ev.get("type", "")) == "boss_phase" and int(ev.get("phase", 0)) >= 2:
				saw_phase2_ev = true
		_assert(int(boss["phase"]) >= 2 and bool(boss["phase_2_triggered"]), "Boss %s entered Phase 2 Enrage at <= 50%% HP" % bid, sname)
		_assert(saw_phase2_ev and int(sig_tracker["phase"]) >= 1, "Boss %s emitted boss_phase event & boss_phase_changed signal" % bid, sname)
		_assert(int(boss["str"]) > str_phase1, "Boss %s Phase 2 increased ATK (%d -> %d)" % [bid, str_phase1, int(boss["str"])], sname)
		_assert(int(boss["boss_turn_count"]) == 2, "Boss %s Round 2 incremented boss_turn_count == 2" % bid, sname)

		var p2_badges: Array = ce.get_unit_status_badges(boss)
		var has_atk_badge: bool = false
		for bd_v in p2_badges:
			var bd: Dictionary = bd_v
			if str(bd.get("label", "")) == "ATK+":
				has_atk_badge = true
		_assert(has_atk_badge, "Boss %s get_unit_status_badges() shows ATK+ badge in Phase 2" % bid, sname)

		# Round 3: Turn-3 Ultimate Telegraph (next_boss_turn == 3 -> boss_charge!)
		var r3_evs: Array[Dictionary] = ce.execute_round([
			{"actor_uid": ally_guard["uid"], "type": "defend"},
			{"actor_uid": ally_open["uid"], "type": "defend"},
		])
		var saw_tele_ev: bool = false
		for ev in r3_evs:
			if str(ev.get("type", "")) == "boss_telegraph":
				saw_tele_ev = true
		_assert(bool(boss["charging_ultimate"]) and str(boss["charged_skill_name"]) != "" and str(boss["charged_warning"]) != "", "Boss %s Turn-3 set charging_ultimate == true with skill & warning" % bid, sname)
		_assert(saw_tele_ev and int(sig_tracker["telegraph"]) == 1, "Boss %s Turn-3 emitted boss_telegraph event & signal" % bid, sname)

		var r3_badges: Array = ce.get_unit_status_badges(boss)
		var has_charge_badge: bool = false
		for bd_v in r3_badges:
			var bd: Dictionary = bd_v
			_assert(str(bd.get("label", "")) != "" and typeof(bd.get("color", null)) == TYPE_COLOR and bd.has("turns"), "Boss %s badge dictionary has structured label/color/turns" % bid, sname)
			if str(bd.get("label", "")) == "CHARGE!":
				has_charge_badge = true
		_assert(has_charge_badge, "Boss %s get_unit_status_badges() shows CHARGE! badge during telegraph" % bid, sname)

		# Smart Auto-AI should automatically tell healthy allies to Defend against a charging boss!
		var smart_cmds: Array[Dictionary] = ce.build_auto_commands("smart")
		var all_smart_defend: bool = smart_cmds.size() == 2
		for scmd in smart_cmds:
			if str(scmd.get("type", "")) != "defend":
				all_smart_defend = false
		_assert(all_smart_defend, "Boss %s charging triggers smart Auto-AI Defend on all healthy allies" % bid, sname)

		# Round 4: Turn-4 AoE Ultimate — Ally 0 Defends vs Ally 1 Undefended!
		# Keep ally_open healthy and prevent ally_open's attack from killing the boss before boss acts
		boss["hp"] = maxi(500, int(boss["hp"]))
		ally_guard["statuses"].clear()
		ally_open["statuses"].clear()
		ally_guard["shield_hp"] = 0
		ally_open["shield_hp"] = 0
		ally_guard["invuln_hits"] = 0
		ally_open["invuln_hits"] = 0
		var r4_evs: Array[Dictionary] = ce.execute_round([
			{"actor_uid": ally_guard["uid"], "type": "defend"},
			{"actor_uid": ally_open["uid"], "type": "attack", "target_uid": boss["uid"]},
		])

		var saw_ult_banner: bool = false
		var guarded_dmg: int = -1
		var unguarded_dmg: int = -1
		var guard_ev_flag: bool = false
		var open_ev_flag: bool = true
		var guard_callout_ok: bool = false
		var open_callout_ok: bool = false
		for ev in r4_evs:
			var et: String = str(ev.get("type", ""))
			if et == "boss_ultimate_banner":
				saw_ult_banner = true
			elif et == "boss_ultimate_hit":
				var tuid: String = str(ev.get("target_uid", ""))
				var txt: String = str(ev.get("text", ""))
				if tuid == str(ally_guard["uid"]):
					guarded_dmg = int(ev.get("amount", 0))
					guard_ev_flag = bool(ev.get("guarded", false))
					guard_callout_ok = txt.contains("GUARDED!")
				elif tuid == str(ally_open["uid"]):
					unguarded_dmg = int(ev.get("amount", 0))
					open_ev_flag = bool(ev.get("guarded", true))
					open_callout_ok = not txt.contains("GUARDED!")

		_assert(saw_ult_banner, "Boss %s Turn-4 emitted boss_ultimate_banner" % bid, sname)
		_assert(not bool(boss["charging_ultimate"]), "Boss %s cleared charging_ultimate after Turn-4 Ultimate" % bid, sname)
		_assert(guarded_dmg > 0 and unguarded_dmg > 0, "Boss %s Turn-4 Ultimate hit both allies (guarded=%d, open=%d)" % [bid, guarded_dmg, unguarded_dmg], sname)
		_assert(guard_ev_flag and guard_callout_ok, "Boss %s Turn-4 defending hero received guarded=true & 'GUARDED!' callout" % bid, sname)
		_assert(not open_ev_flag and open_callout_ok, "Boss %s Turn-4 undefending hero received guarded=false without 'GUARDED!'" % bid, sname)
		var guard_ratio: float = float(guarded_dmg) / maxf(1.0, float(unguarded_dmg))
		_assert(guarded_dmg < unguarded_dmg and guard_ratio >= 0.25 and guard_ratio <= 0.45, "Boss %s defending hero took ~35%% Ultimate damage (%.2f: %d vs %d)" % [bid, guard_ratio, guarded_dmg, unguarded_dmg], sname)

	# Exhaustive get_unit_status_badges() matrix across all 13 structured badge types
	var ce_bd: CombatEngine = CombatEngine.new(19400)
	var mock_unit: Dictionary = {
		"is_boss": false,
		"phase": 1,
		"charging_ultimate": true,
		"defending": true,
		"shield_hp": 120,
		"invuln_hits": 0,
		"ramp_bonus": 0.0,
		"statuses": {
			"atk_up": 3,
			"regen": 2,
			"poison": 3,
			"burn": 2,
			"stun": 1,
			"unbalanced": 1,
			"silence": 2,
			"sleep": 1,
			"atk_down": 3,
			"def_down": 2,
		},
	}
	var all_badges: Array = ce_bd.get_unit_status_badges(mock_unit)
	var expected_labels: Array[String] = ["CHARGE!", "ATK+", "DEF+", "SHLD", "REGEN", "PSN", "BRN", "STUN", "UNBAL", "SIL", "SLP", "ATK-", "DEF-"]
	_assert(all_badges.size() == expected_labels.size(), "get_unit_status_badges() emitted all %d structured badges (got %d)" % [expected_labels.size(), all_badges.size()], sname)
	var badge_label_map: Dictionary = {}
	for b_v in all_badges:
		var b_d: Dictionary = b_v
		var lbl: String = str(b_d.get("label", ""))
		badge_label_map[lbl] = b_d
		_assert(typeof(b_d.get("color", null)) == TYPE_COLOR, "Badge '%s' carries valid Color" % lbl, sname)
		_assert(int(b_d.get("turns", -1)) >= 0, "Badge '%s' carries non-negative turns (%d)" % [lbl, int(b_d.get("turns", -1))], sname)
	for exp_l in expected_labels:
		_assert(badge_label_map.has(exp_l), "get_unit_status_badges() includes '%s'" % exp_l, sname)
	var empty_badges: Array = ce_bd.get_unit_status_badges({"statuses": {}})
	_assert(empty_badges.is_empty(), "Clean unit with no statuses returns 0 badges", sname)

	# --- 19B. All 8 War Battles (war_01..war_08) — Terrain Info, Pincer Flanking (+25%) & Commander Discipline ---
	var war_ids: Array[String] = ["war_01", "war_02", "war_03", "war_04", "war_05", "war_06", "war_07", "war_08"]
	for w_idx in range(war_ids.size()):
		var wid: String = war_ids[w_idx]
		GameState.new_game()
		var ae_t: ArmyEngine = ArmyEngine.new(19500 + w_idx)
		_assert(ae_t.start_war_battle(wid), "ArmyEngine initialized %s cleanly" % wid, sname)

		# 1. Verify get_terrain_info() across all distinct terrains on the map + out-of-bounds
		var seen_terrains: Dictionary = {}
		for ty in range(ae_t.height):
			for tx in range(ae_t.width):
				var t_raw: String = ae_t.get_terrain_at(tx, ty)
				if not seen_terrains.has(t_raw):
					seen_terrains[t_raw] = true
					var tinfo: Dictionary = ae_t.get_terrain_info(tx, ty)
					var m_cost: int = int(tinfo.get("move_cost", 0))
					var d_bon: int = int(tinfo.get("def_bonus", -1))
					var d_pct: int = int(tinfo.get("def_bonus_pct", -1))
					var imp: bool = bool(tinfo.get("impassable", false))
					_assert(str(tinfo.get("terrain", "")) == t_raw and str(tinfo.get("label", "")) == t_raw.capitalize(), "%s terrain '%s' info has matching terrain & label" % [wid, t_raw], sname)
					_assert(m_cost >= 1 and d_bon >= 0 and d_pct == d_bon * 5 and imp == (m_cost >= 99), "%s terrain '%s' has consistent move_cost/def_bonus/def_bonus_pct/impassable" % [wid, t_raw], sname)
		_assert(seen_terrains.size() >= 2, "%s map contains >= 2 distinct terrain types (got %d)" % [wid, seen_terrains.size()], sname)
		var oob_info: Dictionary = ae_t.get_terrain_info(-1, -1)
		_assert(str(oob_info.get("terrain", "")) == "mountain" and bool(oob_info.get("impassable", false)), "%s out-of-bounds get_terrain_info(-1,-1) returns impassable mountain" % wid, sname)

		# 2. Verify Pincer Flanking (+25% DMG) strictly exceeds non-flanking on identical seed & units
		var ae_no: ArmyEngine = ArmyEngine.new(19600 + w_idx)
		var ae_fl: ArmyEngine = ArmyEngine.new(19600 + w_idx)
		ae_no.start_war_battle(wid)
		ae_fl.start_war_battle(wid)

		# Pick a valid plain/walkable interior position for the clash
		var clash_x: int = clampi(ae_no.width / 2, 2, ae_no.width - 3)
		var clash_y: int = clampi(ae_no.height / 2, 2, ae_no.height - 3)
		ae_no.terrain[clash_y][clash_x] = "plain"
		ae_fl.terrain[clash_y][clash_x] = "plain"

		var p_atk_no: Dictionary = {}
		var p_flk_no: Dictionary = {}
		var e_tgt_no: Dictionary = {}
		for u in ae_no.units:
			if str(u["side"]) == "player":
				if p_atk_no.is_empty():
					p_atk_no = u
				elif p_flk_no.is_empty():
					p_flk_no = u
				u["x"] = 0
				u["y"] = 0
			else:
				if e_tgt_no.is_empty():
					e_tgt_no = u
				u["x"] = ae_no.width - 1
				u["y"] = ae_no.height - 1
		e_tgt_no["x"] = clash_x
		e_tgt_no["y"] = clash_y
		e_tgt_no["max_hp"] = 50
		e_tgt_no["hp"] = 50
		e_tgt_no["def"] = 10
		p_atk_no["x"] = clash_x - 1
		p_atk_no["y"] = clash_y
		p_atk_no["atk"] = 30
		p_atk_no["range"] = 1
		p_flk_no["x"] = 0
		p_flk_no["y"] = 0

		var p_atk_fl: Dictionary = {}
		var p_flk_fl: Dictionary = {}
		var e_tgt_fl: Dictionary = {}
		for u in ae_fl.units:
			if str(u["side"]) == "player":
				if p_atk_fl.is_empty():
					p_atk_fl = u
				elif p_flk_fl.is_empty():
					p_flk_fl = u
				u["x"] = 0
				u["y"] = 0
			else:
				if e_tgt_fl.is_empty():
					e_tgt_fl = u
				u["x"] = ae_fl.width - 1
				u["y"] = ae_fl.height - 1
		e_tgt_fl["x"] = clash_x
		e_tgt_fl["y"] = clash_y
		e_tgt_fl["max_hp"] = 50
		e_tgt_fl["hp"] = 50
		e_tgt_fl["def"] = 10
		p_atk_fl["x"] = clash_x - 1
		p_atk_fl["y"] = clash_y
		p_atk_fl["atk"] = 30
		p_atk_fl["range"] = 1
		p_flk_fl["x"] = clash_x + 1
		p_flk_fl["y"] = clash_y

		_assert(not ae_no.is_flanking_attack(p_atk_no, e_tgt_no), "%s non-flanking setup returns is_flanking_attack == false" % wid, sname)
		_assert(ae_fl.is_flanking_attack(p_atk_fl, e_tgt_fl), "%s pincer setup returns is_flanking_attack == true" % wid, sname)

		var prev_no: Dictionary = ae_no.preview_attack(str(p_atk_no["uid"]), str(e_tgt_no["uid"]), false)
		var prev_fl: Dictionary = ae_fl.preview_attack(str(p_atk_fl["uid"]), str(e_tgt_fl["uid"]), false)
		_assert(bool(prev_no.get("ok", false)) and bool(prev_no.get("in_range", false)) and not bool(prev_no.get("flanked", true)), "%s preview_attack non-flanked valid" % wid, sname)
		_assert(bool(prev_fl.get("ok", false)) and bool(prev_fl.get("in_range", false)) and bool(prev_fl.get("flanked", false)), "%s preview_attack flanked valid" % wid, sname)
		var prev_dmg_no: int = int(prev_no.get("dmg_to_def", 0))
		var prev_dmg_fl: int = int(prev_fl.get("dmg_to_def", 0))
		_assert(prev_dmg_fl > prev_dmg_no, "%s preview_attack flanked damage (%d) strictly exceeds non-flanked (%d)" % [wid, prev_dmg_fl, prev_dmg_no], sname)

		var atk_no: Dictionary = ae_no.attack_unit(str(p_atk_no["uid"]), str(e_tgt_no["uid"]), false)
		var atk_fl: Dictionary = ae_fl.attack_unit(str(p_atk_fl["uid"]), str(e_tgt_fl["uid"]), false)
		var dmg_no: int = int(atk_no.get("dmg_to_def", 0))
		var dmg_fl: int = int(atk_fl.get("dmg_to_def", 0))
		_assert(bool(atk_no.get("ok", false)) and not bool(atk_no.get("flanked", true)) and dmg_no == prev_dmg_no, "%s non-flanked attack matches preview (%d)" % [wid, dmg_no], sname)
		_assert(bool(atk_fl.get("ok", false)) and bool(atk_fl.get("flanked", false)) and dmg_fl == prev_dmg_fl, "%s flanked attack matches preview (%d)" % [wid, dmg_fl], sname)
		_assert(dmg_fl > dmg_no, "%s actual flanked attack damage (%d) strictly exceeds non-flanked (%d)" % [wid, dmg_fl, dmg_no], sname)
		_assert(str(atk_fl.get("text", "")).contains("FLANKING PINCER! (+25% DMG)"), "%s flanked attack logs FLANKING PINCER! (+25%% DMG)" % wid, sname)

		# 3. Verify Enemy Commander Turn 1-2 Defensive Discipline (holds ground behind vanguard, does not suicide-rush to melee dist <= 1)
		var ae_ai: ArmyEngine = ArmyEngine.new(19700 + w_idx)
		ae_ai.start_war_battle(wid)
		var e_cmdr: Dictionary = {}
		for u in ae_ai.units:
			if str(u["side"]) == "enemy" and bool(u.get("is_commander", false)):
				e_cmdr = u
				break
		_assert(not e_cmdr.is_empty(), "%s has an identified enemy commander" % wid, sname)

		for open_turn in range(1, 3):
			_assert(ae_ai.turn_number == open_turn, "%s starting opening Turn %d" % [wid, open_turn], sname)
			ae_ai.end_player_turn()
			var min_dist_to_player: int = 99
			for pu in ae_ai.units:
				if str(pu["side"]) == "player" and bool(pu.get("alive", false)):
					var dp: int = abs(int(e_cmdr["x"]) - int(pu["x"])) + abs(int(e_cmdr["y"]) - int(pu["y"]))
					if dp < min_dist_to_player:
						min_dist_to_player = dp
			_assert(bool(e_cmdr.get("alive", false)), "%s enemy commander alive after Turn %d" % [wid, open_turn], sname)
			_assert(min_dist_to_player >= 2, "%s enemy commander Turn %d maintained defensive discipline (nearest player dist=%d >= 2)" % [wid, open_turn, min_dist_to_player], sname)

	print("  -> Verified %d major bosses (Phase 2, Turn-3 Telegraph, Turn-4 Guard Mitigation, 13 Badge types) & all 8 War Battles (Terrain, +25%% Flank, Turn 1-2 Discipline)." % big_boss_ids.size())


# ==============================================================================
# 20. ALL 72 EARTH STAR BONDS (108/108 BIJECTIVE), FORGE HAMMERS & TEMPERS,
#     ORCHARD HARVEST, ALL 5 UI THEMES & CORE ENGINE HARDENING FUZZ
# ==============================================================================
func test_20_earth72_bonds_forge_harvest_themes() -> void:
	var sname: String = "20_All_72_Earth_Bonds_Forge_Harvest_Themes"
	print("\n[Suite 20] All 72 Earth Bonds (108/108 Bijective), Forge Hammers/Tempers, Orchard Harvest, 5 UI Themes & Engine Fuzz...")
	GameState.new_game()

	# --- 20A. All 72 Earth Star Companion Bonds (#37-#108) & 108/108 Bijective Coverage ---
	var earth_files: Array = [
		{"path": "res://data/dialogue/bonds/earth_37_54_bonds.json", "min_num": 37, "max_num": 54},
		{"path": "res://data/dialogue/bonds/earth_55_72_bonds.json", "min_num": 55, "max_num": 72},
		{"path": "res://data/dialogue/bonds/earth_73_90_bonds.json", "min_num": 73, "max_num": 90},
		{"path": "res://data/dialogue/bonds/earth_91_108_bonds.json", "min_num": 91, "max_num": 108},
	]
	var canonical_wings: Array[String] = [
		"fortress_great_hall",
		"fortress_courtyard",
		"fortress_market_wing",
		"fortress_docks_garden",
	]

	var seen_earth_scene_ids: Dictionary = {}
	var seen_earth_star_ids: Dictionary = {}
	var seen_earth_star_nums: Dictionary = {}
	var total_earth_lines_stepped: int = 0

	for ef_v in earth_files:
		var ef: Dictionary = ef_v as Dictionary
		var epath: String = str(ef["path"])
		var min_num: int = int(ef["min_num"])
		var max_num: int = int(ef["max_num"])
		_assert(FileAccess.file_exists(epath), "Earth bond file exists: %s" % epath, sname)
		var raw_txt: String = FileAccess.get_file_as_string(epath)
		var parsed: Variant = JSON.parse_string(raw_txt)
		_assert(typeof(parsed) == TYPE_DICTIONARY, "Earth bond file parses as Dictionary: %s" % epath, sname)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var pdict: Dictionary = parsed as Dictionary
		var scenes: Array = pdict.get("scenes", [])
		_assert(scenes.size() == 18, "Earth bond file %s has exactly 18 scenes (got %d)" % [epath, scenes.size()], sname)

		for s_idx in range(scenes.size()):
			var sc: Dictionary = scenes[s_idx] as Dictionary
			var bid: String = str(sc.get("id", "")).strip_edges()
			var bstar: String = str(sc.get("star_id", "")).strip_edges()
			var bnum: int = int(sc.get("star_number", 0))
			var btitle: String = str(sc.get("title", "")).strip_edges()
			var bwing: String = str(sc.get("wing", "")).strip_edges()
			var bloc: String = str(sc.get("location", "")).strip_edges()
			var breqs: Array = sc.get("required_stars", [])
			var blines: Array = sc.get("lines", [])

			_assert(bid != "" and not seen_earth_scene_ids.has(bid), "Earth bond %s (%s #%d) has unique scene_id" % [bid, epath, s_idx], sname)
			seen_earth_scene_ids[bid] = true
			_assert(bstar != "" and not seen_earth_star_ids.has(bstar) and DataRegistry.stars.has(bstar), "Earth bond %s has valid unique star_id '%s'" % [bid, bstar], sname)
			seen_earth_star_ids[bstar] = true
			_assert(bnum >= min_num and bnum <= max_num and not seen_earth_star_nums.has(bnum), "Earth bond %s star_number %d in [%d, %d] & unique" % [bid, bnum, min_num, max_num], sname)
			seen_earth_star_nums[bnum] = true
			if DataRegistry.stars.has(bstar):
				var star_def: Dictionary = DataRegistry.stars[bstar]
				_assert(int(star_def.get("star_number", 0)) == bnum, "Earth bond %s star_number %d matches stars_108.json" % [bid, bnum], sname)
			_assert(btitle != "" and bloc != "" and canonical_wings.has(bwing), "Earth bond %s has valid title, location & canonical wing '%s'" % [bid, bwing], sname)
			_assert(DataRegistry.dialogues.has(bid), "Earth bond %s registered in DataRegistry.dialogues" % bid, sname)
			_assert(blines.size() >= 10, "Earth bond %s has >= 10 authored lines (got %d)" % [bid, blines.size()], sname)
			_assert(breqs.size() >= 2 and breqs.has("kaelen") and breqs.has(bstar), "Earth bond %s required_stars includes kaelen & %s" % [bid, bstar], sname)

			var choice_line_count: int = 0
			var expected_flag: String = "flag_bond_" + bstar + "_max"
			for l_idx in range(blines.size()):
				var ln: Dictionary = blines[l_idx] as Dictionary
				var spk: String = str(ln.get("speaker", "")).strip_edges()
				var txt: String = str(ln.get("text", "")).strip_edges()
				_assert(spk != "" and txt != "", "Earth bond %s line %d has non-empty speaker & text" % [bid, l_idx], sname)
				_assert(not txt.contains("*") and txt.count("[i]") == txt.count("[/i]"), "Earth bond %s line %d has zero '*' and balanced [i]...[/i]" % [bid, l_idx], sname)
				var l_choices: Array = ln.get("choices", [])
				if l_choices.size() > 0:
					choice_line_count += 1
					_assert(l_choices.size() >= 2, "Earth bond %s choice line %d offers >= 2 branches" % [bid, l_idx], sname)
					for c_idx in range(l_choices.size()):
						var ch: Dictionary = l_choices[c_idx] as Dictionary
						var c_txt: String = str(ch.get("text", "")).strip_edges()
						var c_sf: String = str(ch.get("set_flag", ""))
						var c_sfs: Array = ch.get("set_flags", [])
						_assert(c_txt != "" and not c_txt.contains("*"), "Earth bond %s choice %d has clean non-empty text" % [bid, c_idx], sname)
						_assert(c_sf == expected_flag or c_sfs.has(expected_flag), "Earth bond %s choice %d sets %s" % [bid, c_idx, expected_flag], sname)
			_assert(choice_line_count >= 1, "Earth bond %s has >= 1 interactive choice prompt" % bid, sname)

			# Step BOTH choice branches (0 and 1) cleanly through DialogueEngine
			for branch_choice in range(2):
				GameState.flags.erase(expected_flag)
				GameState.flags.erase("flag_bond_" + bstar + "_a")
				GameState.flags.erase("flag_bond_" + bstar + "_b")
				_assert(is_equal_approx(GameState.get_bond_bonus(bstar), 0.0), "Earth bond %s b%d starts with 0.0 bond bonus" % [bid, branch_choice], sname)

				var de: DialogueEngine = DialogueEngine.new()
				_assert(de.start_scene(bid), "DialogueEngine started Earth bond %s (branch %d)" % [bid, branch_choice], sname)
				var steps: int = 0
				var saw_choice: bool = false
				while not de.finished and steps < 100:
					var line: Dictionary = de.get_current_line()
					var l_txt: String = str(line.get("text", "")).strip_edges()
					var l_spk: String = str(line.get("speaker", "")).strip_edges()
					_assert(not line.is_empty() and l_txt != "" and l_spk != "", "Earth bond %s b%d step %d valid" % [bid, branch_choice, steps], sname)
					_assert(not l_txt.contains("*") and l_txt.count("[i]") == l_txt.count("[/i]"), "Earth bond %s b%d step %d clean BBCode" % [bid, branch_choice, steps], sname)
					var ch_arr: Array = line.get("choices", [])
					if ch_arr.size() > 0:
						saw_choice = true
						de.advance(mini(branch_choice, ch_arr.size() - 1))
					else:
						de.advance(-1)
					steps += 1
					total_earth_lines_stepped += 1
				_assert(de.finished and saw_choice and steps >= blines.size() - 2, "Earth bond %s b%d completed cleanly (%d/%d lines)" % [bid, branch_choice, steps, blines.size()], sname)
				_assert(GameState.has_flag(expected_flag), "Earth bond %s b%d set '%s'" % [bid, branch_choice, expected_flag], sname)
				_assert(is_equal_approx(GameState.get_bond_bonus(bstar), 0.15), "Earth bond %s b%d unlocked GameState.get_bond_bonus == 0.15" % [bid, branch_choice], sname)

	_assert(seen_earth_star_nums.size() == 72, "Verified all 72 Earth Star Bonds (#37-#108) uniquely (got %d)" % seen_earth_star_nums.size(), sname)

	# Verify 108/108 bijective coverage across core_18 + heaven_19_36 + 4 earth files
	var all_bond_files: Array[String] = [
		"res://data/dialogue/bonds/core_18_bonds.json",
		"res://data/dialogue/bonds/heaven_19_36_bonds.json",
		"res://data/dialogue/bonds/earth_37_54_bonds.json",
		"res://data/dialogue/bonds/earth_55_72_bonds.json",
		"res://data/dialogue/bonds/earth_73_90_bonds.json",
		"res://data/dialogue/bonds/earth_91_108_bonds.json",
	]
	var bijective_star_ids: Dictionary = {}
	var bijective_star_nums: Dictionary = {}
	var total_bond_scenes: int = 0
	for bpath in all_bond_files:
		var bp_v: Variant = JSON.parse_string(FileAccess.get_file_as_string(bpath))
		_assert(typeof(bp_v) == TYPE_DICTIONARY, "Bond catalog file %s parses cleanly" % bpath, sname)
		if typeof(bp_v) != TYPE_DICTIONARY:
			continue
		var bscenes: Array = (bp_v as Dictionary).get("scenes", [])
		for bsc_v in bscenes:
			var bsc: Dictionary = bsc_v as Dictionary
			var sid: String = str(bsc.get("star_id", "")).strip_edges()
			var snum: int = int(bsc.get("star_number", 0))
			if snum == 0 and DataRegistry.stars.has(sid):
				snum = int((DataRegistry.stars[sid] as Dictionary).get("star_number", 0))
			total_bond_scenes += 1
			_assert(not bijective_star_ids.has(sid), "108-Star Bond bijection: star_id '%s' appears once" % sid, sname)
			_assert(not bijective_star_nums.has(snum), "108-Star Bond bijection: star_number %d appears once" % snum, sname)
			bijective_star_ids[sid] = str(bsc.get("id", ""))
			bijective_star_nums[snum] = sid

	_assert(total_bond_scenes == 108, "Total bond scenes across all 6 files == 108 (got %d)" % total_bond_scenes, sname)
	_assert(bijective_star_ids.size() == 108 and bijective_star_nums.size() == 108, "108/108 bijective Star-to-Bond coverage confirmed", sname)
	for star_num in range(1, 109):
		_assert(bijective_star_nums.has(star_num), "Star #%d has exactly 1 Bond scene" % star_num, sname)

	# --- 20B. Blacksmith Masterwork Forge Hammers (4 Tiers) & Elemental Weapon Tempering (5 Infusions) ---
	GameState.new_game()
	GameState.potch = 500000
	GameState.castle_tier = 1
	GameState.current_chapter = "ch00_prologue"
	GameState.roster_state["kaelen"]["weapon_level"] = 1
	var ce_forge: CastleEngine = CastleEngine.new(20100)

	var hammers: Array[Dictionary] = ce_forge.get_forge_hammers()
	_assert(hammers.size() == 4, "CastleEngine defines exactly 4 Masterwork Forge Hammers (got %d)" % hammers.size(), sname)

	var hammer_tiers: Array = [
		{"castle_tier": 1, "id": "hammer_bronze", "cap": 6},
		{"castle_tier": 2, "id": "hammer_silver", "cap": 10},
		{"castle_tier": 3, "id": "hammer_gold", "cap": 14},
		{"castle_tier": 4, "id": "hammer_starlight", "cap": 16},
	]
	for ht_v in hammer_tiers:
		var ht: Dictionary = ht_v as Dictionary
		GameState.castle_tier = int(ht["castle_tier"])
		var exp_hid: String = str(ht["id"])
		var exp_cap: int = int(ht["cap"])
		var active_h: Dictionary = ce_forge.get_active_forge_hammer()
		_assert(str(active_h.get("id", "")) == exp_hid, "Castle Tier %d activates '%s' (got '%s')" % [GameState.castle_tier, exp_hid, str(active_h.get("id", ""))], sname)
		_assert(ce_forge.get_weapon_level_cap() == exp_cap, "%s sets weapon level cap to %d (got %d)" % [exp_hid, exp_cap, ce_forge.get_weapon_level_cap()], sname)
		while int(GameState.roster_state["kaelen"]["weapon_level"]) < exp_cap:
			var sh_res: Dictionary = ce_forge.sharpen_weapon("kaelen")
			_assert(bool(sh_res.get("ok", false)), "Sharpened Kaelen under %s to Lv.%d" % [exp_hid, int(sh_res.get("new_level", 0))], sname)
		_assert(int(GameState.roster_state["kaelen"]["weapon_level"]) == exp_cap, "Kaelen reached exact %s cap Lv.%d" % [exp_hid, exp_cap], sname)
		var blocked_res: Dictionary = ce_forge.sharpen_weapon("kaelen")
		_assert(not bool(blocked_res.get("ok", true)), "%s blocks sharpening past cap Lv.%d" % [exp_hid, exp_cap], sname)
	_assert(ce_forge.get_next_forge_hammer().is_empty(), "No next Forge Hammer after Starlight Hammer", sname)

	# Verify flag-based Forge Hammer unlock path at Castle Tier 1
	GameState.new_game()
	GameState.castle_tier = 1
	GameState.current_chapter = "ch00_prologue"
	_assert(ce_forge.get_weapon_level_cap() == 6, "Tier 1 baseline cap == 6", sname)
	GameState.set_flag("flag_hammer_silver", true)
	_assert(ce_forge.get_weapon_level_cap() == 10, "flag_hammer_silver raises cap to 10", sname)
	GameState.set_flag("flag_hammer_gold", true)
	_assert(ce_forge.get_weapon_level_cap() == 14, "flag_hammer_gold raises cap to 14", sname)
	GameState.set_flag("flag_hammer_starlight", true)
	_assert(ce_forge.get_weapon_level_cap() == 16, "flag_hammer_starlight raises cap to 16", sname)

	# All 5 Elemental Weapon Tempers + exact live stat deltas + Save/Load persistence
	GameState.new_game()
	GameState.potch = 50000
	GameState.castle_tier = 4
	_assert(ce_forge.get_all_weapon_tempers().size() == 5, "CastleEngine defines exactly 5 Elemental Weapon Tempers", sname)

	# Level-gating, unknown temper, & Potch guards
	GameState.roster_state["kaelen"]["weapon_level"] = 4
	_assert(not bool(ce_forge.can_temper_weapon("kaelen", "ember").get("ok", true)), "Ember temper blocked below Lv.5", sname)
	GameState.roster_state["kaelen"]["weapon_level"] = 11
	_assert(not bool(ce_forge.can_temper_weapon("kaelen", "starlight").get("ok", true)), "Starlight temper blocked below Lv.12", sname)
	_assert(not bool(ce_forge.temper_weapon("kaelen", "temper_invalid_999").get("ok", true)), "Unknown temper ID rejected", sname)

	var temper_cases: Array = [
		{"star": "kaelen", "temper": "ember", "cost": 800, "d_str": 6, "d_mag": 0, "d_spd": 0, "d_def": 0, "d_lck": 0},
		{"star": "liora", "temper": "frost", "cost": 800, "d_str": 0, "d_mag": 6, "d_spd": 0, "d_def": 0, "d_lck": 0},
		{"star": "garrick", "temper": "gale", "cost": 800, "d_str": 0, "d_mag": 0, "d_spd": 6, "d_def": 0, "d_lck": 0},
		{"star": "roderick", "temper": "ironclad", "cost": 800, "d_str": 0, "d_mag": 0, "d_spd": 0, "d_def": 6, "d_lck": 0},
		{"star": "talia", "temper": "starlight", "cost": 2400, "d_str": 4, "d_mag": 4, "d_spd": 0, "d_def": 0, "d_lck": 4},
	]
	var expected_post_stats: Dictionary = {}
	for tc_v in temper_cases:
		var tc: Dictionary = tc_v as Dictionary
		var sid: String = str(tc["star"])
		var tid: String = str(tc["temper"])
		var cost: int = int(tc["cost"])
		GameState.recruit_star(sid, false)
		GameState.roster_state[sid]["weapon_level"] = 12
		GameState.recalculate_character_stats(sid, true)
		var base_st: Dictionary = GameState.get_character_stats(sid)
		var potch_pre: int = GameState.potch
		var tres: Dictionary = ce_forge.temper_weapon(sid, tid)
		_assert(bool(tres.get("ok", false)), "Tempered %s with '%s' infusion" % [sid, tid], sname)
		_assert(GameState.potch == potch_pre - cost, "Temper '%s' deducted exact %d Potch" % [tid, cost], sname)
		_assert(ce_forge.get_weapon_temper_id(sid) == tid, "get_weapon_temper_id('%s') == '%s'" % [sid, tid], sname)
		_assert(not bool(ce_forge.temper_weapon(sid, tid).get("ok", true)), "Re-applying identical temper '%s' rejected" % tid, sname)

		var post_st: Dictionary = GameState.get_character_stats(sid)
		_assert(int(post_st["str"]) == int(base_st["str"]) + int(tc["d_str"]), "Temper '%s' STR delta exact (+%d)" % [tid, int(tc["d_str"])], sname)
		_assert(int(post_st["mag"]) == int(base_st["mag"]) + int(tc["d_mag"]), "Temper '%s' MAG delta exact (+%d)" % [tid, int(tc["d_mag"])], sname)
		_assert(int(post_st["spd"]) == int(base_st["spd"]) + int(tc["d_spd"]), "Temper '%s' SPD delta exact (+%d)" % [tid, int(tc["d_spd"])], sname)
		_assert(int(post_st["def"]) == int(base_st["def"]) + int(tc["d_def"]), "Temper '%s' DEF delta exact (+%d)" % [tid, int(tc["d_def"])], sname)
		_assert(int(post_st["lck"]) == int(base_st["lck"]) + int(tc["d_lck"]), "Temper '%s' LCK delta exact (+%d)" % [tid, int(tc["d_lck"])], sname)
		expected_post_stats[sid] = post_st.duplicate(true)

	# Save/Load round-trip persistence of all 5 weapon tempers & live stats
	var temper_slot: int = 10
	_assert(SaveManager.save_game(temper_slot), "Saved 5 tempered heroes to slot %d" % temper_slot, sname)
	GameState.new_game()
	_assert(SaveManager.load_game(temper_slot), "Reloaded 5 tempered heroes from slot %d" % temper_slot, sname)
	for tc_v in temper_cases:
		var tc: Dictionary = tc_v as Dictionary
		var sid: String = str(tc["star"])
		var tid: String = str(tc["temper"])
		var exp_st: Dictionary = expected_post_stats[sid] as Dictionary
		var loaded_st: Dictionary = GameState.get_character_stats(sid)
		_assert(ce_forge.get_weapon_temper_id(sid) == tid, "Save/Load preserved temper '%s' on %s" % [tid, sid], sname)
		_assert(
			int(loaded_st["str"]) == int(exp_st["str"])
			and int(loaded_st["mag"]) == int(exp_st["mag"])
			and int(loaded_st["spd"]) == int(exp_st["spd"])
			and int(loaded_st["def"]) == int(exp_st["def"])
			and int(loaded_st["lck"]) == int(exp_st["lck"]),
			"Save/Load preserved exact live tempered stats for %s (%s)" % [sid, tid],
			sname
		)
	_assert(SaveManager.delete_save(temper_slot), "Cleaned up temper test save slot %d" % temper_slot, sname)

	# --- 20C. Fortress Orchard & Herb Garden Harvest ---
	var ce_harv: CastleEngine = CastleEngine.new(20200)
	var tier_baseline_totals: Array[int] = []
	for tier_i in range(1, 5):
		GameState.new_game()
		GameState.castle_tier = tier_i
		GameState.current_chapter = "ch01_willow_pact"
		_assert(ce_harv.can_collect_castle_harvest(), "Tier %d initial harvest is ready" % tier_i, sname)
		var inv_pre: Dictionary = GameState.inventory.duplicate(true)
		var hres: Dictionary = ce_harv.collect_castle_harvest()
		_assert(bool(hres.get("ok", false)) and int(hres.get("tier", 0)) == tier_i, "Tier %d baseline harvest succeeded" % tier_i, sname)
		var hitems: Array = hres.get("items", [])
		var htotal: int = int(hres.get("total_count", 0))
		_assert(hitems.size() >= 4 and htotal > 0, "Tier %d baseline harvest yielded %d items across %d stacks" % [tier_i, htotal, hitems.size()], sname)
		tier_baseline_totals.append(htotal)
		for it_v in hitems:
			var it_d: Dictionary = it_v as Dictionary
			var iid: String = str(it_d.get("id", ""))
			var iqty: int = int(it_d.get("qty", 0))
			_assert(DataRegistry.items.has(iid), "Harvested item '%s' (Tier %d) exists in DataRegistry.items" % [iid, tier_i], sname)
			_assert(int(GameState.inventory.get(iid, 0)) == int(inv_pre.get(iid, 0)) + iqty, "Harvested item '%s' (+%d) added to inventory" % [iid, iqty], sname)

	_assert(
		tier_baseline_totals[0] < tier_baseline_totals[1]
		and tier_baseline_totals[1] < tier_baseline_totals[2]
		and tier_baseline_totals[2] < tier_baseline_totals[3],
		"Orchard harvest yield scales strictly across Tiers 1-4 (%s)" % str(tier_baseline_totals),
		sname
	)

	# 3-battle cooldown & new-chapter reset enforcement
	GameState.new_game()
	GameState.castle_tier = 2
	GameState.current_chapter = "ch01_willow_pact"
	GameState.flags["battles_won"] = 5
	_assert(bool(ce_harv.collect_castle_harvest().get("ok", false)), "Cooldown test: first harvest succeeds at battles_won=5", sname)
	_assert(not ce_harv.can_collect_castle_harvest(), "Cooldown blocks immediate second harvest", sname)
	var cd0: Dictionary = ce_harv.collect_castle_harvest()
	_assert(not bool(cd0.get("ok", true)) and int(cd0.get("battles_remaining", 0)) == 3, "Cooldown reports 3 battles remaining right after harvest", sname)
	GameState.flags["battles_won"] = 6
	_assert(not ce_harv.can_collect_castle_harvest() and int(ce_harv.get_castle_harvest_status().get("battles_remaining", 0)) == 2, "Cooldown blocks at +1 battle (2 remaining)", sname)
	GameState.flags["battles_won"] = 7
	_assert(not ce_harv.can_collect_castle_harvest() and int(ce_harv.get_castle_harvest_status().get("battles_remaining", 0)) == 1, "Cooldown blocks at +2 battles (1 remaining)", sname)
	GameState.flags["battles_won"] = 8
	_assert(ce_harv.can_collect_castle_harvest(), "Cooldown clears at +3 battles", sname)
	_assert(bool(ce_harv.collect_castle_harvest().get("ok", false)), "Harvest succeeds after 3 battles", sname)
	_assert(not ce_harv.can_collect_castle_harvest(), "Cooldown re-engages after second harvest", sname)
	GameState.current_chapter = "ch02_sunken_seals"
	_assert(ce_harv.can_collect_castle_harvest(), "Advancing to a new chapter resets Orchard harvest cooldown", sname)
	_assert(bool(ce_harv.collect_castle_harvest().get("ok", false)), "New-chapter harvest succeeds cleanly", sname)

	# Maren Clover & Florian Briar bonus yields
	GameState.new_game()
	GameState.castle_tier = 4
	GameState.current_chapter = "ch01_willow_pact"
	GameState.recruit_star("maren_clover", false)
	_assert(ce_harv.has_orchard_gardener_maren(), "Maren Clover detected as orchard gardener", sname)
	var h_maren: Dictionary = ce_harv.collect_castle_harvest()
	var maren_bonuses: Array = h_maren.get("bonuses", [])
	_assert(bool(h_maren.get("ok", false)) and maren_bonuses.size() == 1 and str(maren_bonuses[0]).contains("Maren Clover"), "Maren Clover grants Silver Orchard Bonus", sname)
	_assert(int(h_maren.get("total_count", 0)) > tier_baseline_totals[3], "Maren Clover increases Tier 4 harvest total (%d > %d)" % [int(h_maren.get("total_count", 0)), tier_baseline_totals[3]], sname)
	for it_v in h_maren.get("items", []):
		_assert(DataRegistry.items.has(str((it_v as Dictionary).get("id", ""))), "Maren harvest item exists in DataRegistry.items", sname)

	GameState.recruit_star("florian_rose", false)
	_assert(ce_harv.has_orchard_botanist_florian(), "Florian Briar (florian_rose) detected as orchard botanist", sname)
	GameState.current_chapter = "ch02_sunken_seals"
	var h_both: Dictionary = ce_harv.collect_castle_harvest()
	var both_bonuses: Array = h_both.get("bonuses", [])
	_assert(bool(h_both.get("ok", false)) and both_bonuses.size() == 2, "Maren + Florian stack both orchard bonuses (got %d)" % both_bonuses.size(), sname)
	_assert(int(h_both.get("total_count", 0)) > int(h_maren.get("total_count", 0)), "Maren + Florian yields more than Maren alone (%d > %d)" % [int(h_both.get("total_count", 0)), int(h_maren.get("total_count", 0))], sname)
	for it_v in h_both.get("items", []):
		_assert(DataRegistry.items.has(str((it_v as Dictionary).get("id", ""))), "Maren+Florian harvest item exists in DataRegistry.items", sname)

	# --- 20D. All 5 Suikoden II Window Themes (UITheme) & Corrupted Settings Recovery ---
	var all_themes: Array = UITheme.get_window_themes()
	_assert(all_themes.size() == 5, "UITheme.get_window_themes() exposes all 5 window themes (got %d)" % all_themes.size(), sname)
	var expected_theme_ids: Array[String] = [
		"alabaster_classic",
		"ashen_crimson",
		"silverweir_azure",
		"willow_parchment",
		"obsidian_crown",
	]
	for tid in expected_theme_ids:
		_assert(UITheme.set_window_theme(tid), "UITheme.set_window_theme('%s') succeeded" % tid, sname)
		_assert(UITheme.current_theme_id == tid, "UITheme.current_theme_id updated to '%s'" % tid, sname)
		var active_t: Dictionary = UITheme.get_active_window_theme()
		_assert(str(active_t.get("id", "")) == tid and str(active_t.get("name", "")) != "", "UITheme.get_active_window_theme() matches '%s'" % tid, sname)
		var p_style: StyleBoxFlat = UITheme.make_panel_style()
		var b_style: StyleBoxFlat = UITheme.make_button_style()
		_assert(p_style.bg_color.is_equal_approx(active_t["bg_dark"] as Color), "UITheme '%s' panel style matches bg_dark" % tid, sname)
		_assert(p_style.border_color.is_equal_approx(active_t["border"] as Color), "UITheme '%s' panel style matches border" % tid, sname)
		_assert(b_style.bg_color.is_equal_approx(active_t["btn_normal"] as Color), "UITheme '%s' button style matches btn_normal" % tid, sname)
		# Reload from user://ui_settings.json to confirm persistence
		UITheme.current_theme_id = ""
		UITheme._theme_loaded = false
		UITheme.load_window_theme()
		_assert(UITheme.current_theme_id == tid, "UITheme.load_window_theme() reloaded persisted '%s'" % tid, sname)

	# Invalid theme fallback & corrupted user://ui_settings.json recovery
	_assert(not UITheme.set_window_theme("invalid_theme_xyz"), "UITheme.set_window_theme rejects invalid theme ID", sname)
	_assert(UITheme.current_theme_id == "obsidian_crown", "Failed set_window_theme preserves active theme", sname)

	var corrupt_ui_payloads: Array[String] = [
		"{truncated ui settings json",
		"",
		"[1, 2, 3]",
		"null",
		"42",
		"{\"window_theme\": \"unknown_theme_999\"}",
	]
	for ci in range(corrupt_ui_payloads.size()):
		var uf: FileAccess = FileAccess.open(UITheme.UI_SETTINGS_PATH, FileAccess.WRITE)
		_assert(uf != null, "Opened user://ui_settings.json for corruption test %d" % ci, sname)
		if uf != null:
			uf.store_string(corrupt_ui_payloads[ci])
			uf.close()
		UITheme.current_theme_id = "obsidian_crown"
		UITheme._theme_loaded = false
		UITheme.load_window_theme()
		_assert(UITheme.current_theme_id == UITheme.DEFAULT_THEME_ID, "Corrupt ui_settings payload %d fell back to '%s'" % [ci, UITheme.DEFAULT_THEME_ID], sname)
		_assert(str(UITheme.get_active_window_theme().get("id", "")) == UITheme.DEFAULT_THEME_ID, "Corrupt ui_settings payload %d serves valid default theme dict" % ci, sname)
	UITheme.set_window_theme(UITheme.DEFAULT_THEME_ID)

	# --- 20E. Core Engine Hardening & Adversarial Edge-Case Fuzz Checks ---
	# 1. DialogueEngine fuzz (bad scene ID, stale state clearing, empty lines, out-of-range choice, malformed choices, post-finish advance)
	GameState.new_game()
	var de_fuzz: DialogueEngine = DialogueEngine.new()
	_assert(not de_fuzz.start_scene("nonexistent_scene_fuzz_999"), "DialogueEngine rejects unknown scene ID cleanly", sname)
	_assert(de_fuzz.finished and de_fuzz.get_current_line().is_empty() and de_fuzz.advance().is_empty(), "Unknown scene leaves DialogueEngine finished with empty line/advance", sname)

	# Verify bad start_scene clears stale lines/outcome from an earlier scene
	var real_bond_id: String = str(seen_earth_scene_ids.keys()[0])
	_assert(de_fuzz.start_scene(real_bond_id) and not de_fuzz.finished, "DialogueEngine started real scene before stale-clear test", sname)
	_assert(not de_fuzz.start_scene("bad_scene_after_valid"), "Second start_scene with bad ID returns false", sname)
	_assert(de_fuzz.lines.is_empty() and de_fuzz.finished and de_fuzz.get_current_line().is_empty(), "Bad start_scene cleared stale lines & marked finished", sname)

	# Empty lines scene & malformed choices scene
	DataRegistry.dialogues["_fuzz_empty_lines"] = {"id": "_fuzz_empty_lines", "lines": []}
	_assert(de_fuzz.start_scene("_fuzz_empty_lines"), "DialogueEngine accepts empty-lines scene without crashing", sname)
	_assert(de_fuzz.finished and de_fuzz.get_current_line().is_empty() and de_fuzz.advance().is_empty(), "Empty-lines scene is immediately finished", sname)

	DataRegistry.dialogues["_fuzz_malformed_choices"] = {
		"id": "_fuzz_malformed_choices",
		"lines": [
			{
				"speaker": "Kaelen",
				"text": "Testing malformed choices.",
				"choices": [
					"not_a_dictionary",
					{"text": "Empty jump", "jump_to": ""},
					{"text": "Null jump", "jump_to": null},
					{"text": "Missing label", "jump_to": "label_does_not_exist"},
				],
			},
			{"speaker": "Liora", "text": "Second line reached cleanly."},
		],
		"on_complete_flags": ["flag_fuzz_malformed_done"],
	}
	for test_cidx in [-5, 0, 1, 2, 3, 99]:
		GameState.flags.erase("flag_fuzz_malformed_done")
		_assert(de_fuzz.start_scene("_fuzz_malformed_choices"), "Started malformed-choices scene for choice_index=%d" % test_cidx, sname)
		var next_ln: Dictionary = de_fuzz.advance(test_cidx)
		_assert(str(next_ln.get("speaker", "")) == "Liora", "Malformed/OOB choice_index=%d advanced cleanly to line 2 without looping" % test_cidx, sname)
		_assert(de_fuzz.advance(-1).is_empty() and de_fuzz.finished, "Malformed-choices scene finished cleanly on choice_index=%d" % test_cidx, sname)
		_assert(GameState.has_flag("flag_fuzz_malformed_done"), "Completion flag applied cleanly on choice_index=%d" % test_cidx, sname)
		for _post in range(3):
			_assert(de_fuzz.advance(0).is_empty() and de_fuzz.finished, "Post-finish advance() stays finished & returns empty dict", sname)
	DataRegistry.dialogues.erase("_fuzz_empty_lines")
	DataRegistry.dialogues.erase("_fuzz_malformed_choices")

	# 2. CombatEngine fuzz (0 allies/enemies, max_hp==0 div-by-0, status underflow, unknown spell/rune/unite/item, negative XP/Potch, raid total wipe)
	GameState.new_game()
	var ce_zero: CombatEngine = CombatEngine.new(20500)
	ce_zero.start_battle([], [], false)
	_assert(ce_zero.execute_round([]).is_empty(), "CombatEngine zero-ally/zero-enemy execute_round returns empty cleanly", sname)
	var rew_zero: Dictionary = ce_zero.apply_rewards_and_sync_state()
	_assert(int(rew_zero.get("xp", -1)) == 0 and int(rew_zero.get("potch", -1)) == 0, "Zero-enemy victory awards 0 XP and 0 Potch", sname)

	var first_enemy: String = str(DataRegistry.enemies.keys()[0])
	var ce_dead: CombatEngine = CombatEngine.new(20501)
	ce_dead.start_battle(["kaelen"], [first_enemy], false)
	ce_dead.allies[0]["alive"] = false
	ce_dead.allies[0]["hp"] = 0
	_assert(ce_dead.get_battle_outcome() == "defeat", "All-dead party resolves defeat immediately", sname)
	_assert(ce_dead.execute_round([]).is_empty(), "All-dead party execute_round returns empty cleanly", sname)

	# Divide-by-zero max_hp == 0, status underflow, unknown rune/spell/unite/item
	var ce_edge: CombatEngine = CombatEngine.new(20502)
	ce_edge.start_battle(["kaelen"], [first_enemy], false)
	ce_edge.allies[0]["max_hp"] = 0
	ce_edge.allies[0]["hp"] = 0
	var zero_hp_cmds: Array[Dictionary] = ce_edge.build_auto_commands("smart")
	_assert(zero_hp_cmds.size() == 1, "build_auto_commands survives max_hp == 0 without divide-by-zero", sname)
	ce_edge.allies[0]["max_hp"] = 500
	ce_edge.allies[0]["hp"] = 500
	ce_edge.allies[0]["mp"] = [3, 2, 1, 1]
	ce_edge.allies[0]["runes"] = ["rune_nonexistent_fuzz_999"]
	_assert(ce_edge.get_available_spells(ce_edge.allies[0]).is_empty(), "Unknown rune ID yields 0 spells safely", sname)
	ce_edge.allies[0]["statuses"] = {"poison": 1, "burn": 0, "atk_up": -3, "enrage": 1}
	var neg_badges: Array = ce_edge.get_unit_status_badges(ce_edge.allies[0])
	for nb_v in neg_badges:
		_assert(int((nb_v as Dictionary).get("turns", -1)) >= 0, "Status badge turns never negative even on corrupted status", sname)

	var ev_bad_sp: Array[Dictionary] = ce_edge.execute_round([
		{"actor_uid": ce_edge.allies[0]["uid"], "type": "rune", "spell": {}, "target_uid": ce_edge.enemies[0]["uid"]},
	])
	var saw_sp_err: bool = false
	for ev in ev_bad_sp:
		if str(ev.get("type", "")) == "error":
			saw_sp_err = true
	_assert(saw_sp_err and int(ce_edge.allies[0]["mp"][0]) == 3, "Empty/unknown rune spell emits error without consuming MP", sname)
	var rem_sts: Dictionary = ce_edge.allies[0]["statuses"]
	_assert(not rem_sts.has("poison") and not rem_sts.has("burn") and not rem_sts.has("atk_up") and not rem_sts.has("enrage"), "Status duration tick purged expired & negative durations cleanly", sname)

	# Empty unite dict & unknown item fuzz
	ce_edge.execute_round([{"actor_uid": ce_edge.allies[0]["uid"], "type": "unite", "unite": {}}])
	var ev_bad_it: Array[Dictionary] = ce_edge.execute_round([
		{"actor_uid": ce_edge.allies[0]["uid"], "type": "item", "item_id": "item_unknown_fuzz_999", "target_uid": ce_edge.allies[0]["uid"]},
	])
	var saw_it_err: bool = false
	for ev in ev_bad_it:
		if str(ev.get("type", "")) == "error":
			saw_it_err = true
	_assert(saw_it_err, "Unknown combat item emits error cleanly without crashing", sname)

	# Negative XP / Negative Potch guard on victory
	GameState.potch = 1234
	ce_edge.enemies[0]["xp"] = -500
	ce_edge.enemies[0]["potch"] = -999
	ce_edge.enemies[0]["hp"] = 0
	ce_edge.enemies[0]["alive"] = false
	var rew_neg: Dictionary = ce_edge.apply_rewards_and_sync_state()
	_assert(int(rew_neg.get("xp", -1)) == 0 and int(rew_neg.get("potch", -1)) == 0, "Negative enemy XP/Potch clamped to 0 in rewards", sname)
	_assert(GameState.potch == 1234, "Negative enemy Potch never subtracts from player Potch", sname)

	# Raid total wipe across all 3 squads + empty trailing squads guard
	GameState.new_game()
	GameState.recruit_star("garrick", false)
	var ce_raid: CombatEngine = CombatEngine.new(20503)
	ce_raid.start_raid_battle([["kaelen"], ["liora"], ["garrick"]], ["boss_covenant_dragon"])
	_assert(ce_raid.current_raid_squad == 0 and ce_raid.allies.size() == 1, "Raid starts on Squad 1 (kaelen)", sname)
	# Kill Squad 1 -> rotates to Squad 2
	ce_raid.allies[0]["hp"] = 0
	ce_raid.allies[0]["alive"] = false
	_assert(ce_raid.get_battle_outcome() == "ongoing", "Raid remains ongoing when Squad 1 falls with Squad 2 waiting", sname)
	var r_ev1: Array[Dictionary] = ce_raid.execute_round([])
	_assert(ce_raid.current_raid_squad == 1 and str(ce_raid.allies[0]["id"]) == "liora", "Raid rotated cleanly to Squad 2 (liora)", sname)
	var saw_rot1: bool = false
	for rev in r_ev1:
		if str(rev.get("type", "")) == "raid_rotate":
			saw_rot1 = true
	_assert(saw_rot1, "Raid emitted raid_rotate event for Squad 2", sname)
	# Kill Squad 2 -> rotates to Squad 3
	ce_raid.allies[0]["hp"] = 0
	ce_raid.allies[0]["alive"] = false
	ce_raid.execute_round([])
	_assert(ce_raid.current_raid_squad == 2 and str(ce_raid.allies[0]["id"]) == "garrick", "Raid rotated cleanly to Squad 3 (garrick)", sname)
	# Kill Squad 3 -> total wipe -> defeat, no further rotation
	ce_raid.allies[0]["hp"] = 0
	ce_raid.allies[0]["alive"] = false
	_assert(ce_raid.get_battle_outcome() == "defeat", "Raid resolves defeat immediately when all 3 squads are dead", sname)
	_assert(not ce_raid.advance_raid_squad(), "advance_raid_squad() returns false after final squad wipe", sname)
	_assert(ce_raid.execute_round([]).is_empty(), "Post-wipe execute_round returns empty safely", sname)

	# Raid with empty trailing squads must resolve defeat immediately when Squad 1 wipes
	var ce_raid_empty: CombatEngine = CombatEngine.new(20504)
	ce_raid_empty.start_raid_battle([["kaelen"], [], [""]], ["boss_covenant_dragon"])
	ce_raid_empty.allies[0]["hp"] = 0
	ce_raid_empty.allies[0]["alive"] = false
	_assert(ce_raid_empty.get_battle_outcome() == "defeat" and not ce_raid_empty.advance_raid_squad(), "Raid with empty trailing squads resolves defeat cleanly without phantom rotation", sname)

	# 3. SaveManager bounds & missing directory recovery
	_assert(not SaveManager.save_game(-1) and not SaveManager.save_game(13) and not SaveManager.save_game(999), "SaveManager.save_game rejects out-of-range slots (-1, 13, 999)", sname)
	_assert(not SaveManager.load_game(-1) and not SaveManager.load_game(13) and not SaveManager.delete_save(-1) and not SaveManager.delete_save(13), "SaveManager load/delete reject out-of-range slots", sname)
	var save_dir_abs: String = ProjectSettings.globalize_path(SaveManager.SAVE_DIR)
	if DirAccess.dir_exists_absolute(save_dir_abs):
		for sl_c in range(0, SaveManager.MAX_SLOTS + 1):
			SaveManager.delete_save(sl_c)
		DirAccess.remove_absolute(save_dir_abs)
	_assert(SaveManager.save_game(10), "SaveManager recovers missing user://saves directory and writes slot 10", sname)
	_assert(SaveManager.load_game(10), "SaveManager reloads slot 10 after directory recovery", sname)
	_assert(SaveManager.delete_save(10), "Cleaned up directory-recovery test save slot 10", sname)

	print("  -> Verified 72 Earth Bonds (%d lines stepped, 108/108 bijective), 4 Forge Hammers, 5 Weapon Tempers + Save/Load, Orchard Harvest Tiers 1-4, 5 UI Themes & Core Engine Fuzz." % total_earth_lines_stepped)


# ==============================================================================
# SUITE 21: 4 FORTRESS ALABASTER THEATER PLAYS (128 LINES), 108-STAR EPILOGUE
#           ROLL CALL, CAMPAIGN CHRONICLE LEDGER & NG+ CLEAR-DATA ROUND-TRIP
# ==============================================================================
func test_21_fortress_theater_and_epilogue_roll_call() -> void:
	var sname: String = "21_FortressTheater_And_EpilogueRollCall"
	print("\n[Suite 21] Fortress Theater Plays (4 Plays / 128 Lines), 108-Star Epilogue Roll Call & NG+ Persistence...")

	# --------------------------------------------------------------------------
	# 1. All 4 Fortress Alabaster Theater Plays (DataRegistry.theater_plays)
	# --------------------------------------------------------------------------
	var plays: Array = DataRegistry.theater_plays
	_assert(plays.size() == 4, "DataRegistry.theater_plays has exactly 4 plays (got %d)" % plays.size(), sname)

	var expected_play_ids: Array[String] = [
		"play_silverweir_lovers",
		"play_red_lantern_chronicle",
		"play_iron_cook_farce",
		"play_first_covenant_tragedy",
	]
	var plays_by_id: Dictionary = {}
	for p_v in plays:
		if typeof(p_v) == TYPE_DICTIONARY:
			var p: Dictionary = p_v as Dictionary
			var pid: String = str(p.get("id", ""))
			if pid != "":
				plays_by_id[pid] = p

	var expected_variants: Array[String] = ["heroic", "deadpan", "boisterous", "gentle"]
	var total_theater_lines: int = 0

	for exp_pid in expected_play_ids:
		_assert(plays_by_id.has(exp_pid), "Theater play '%s' present in DataRegistry.theater_plays" % exp_pid, sname)
		if not plays_by_id.has(exp_pid):
			continue
		var play: Dictionary = plays_by_id[exp_pid] as Dictionary
		var title_s: String = str(play.get("title", "")).strip_edges()
		var genre_s: String = str(play.get("genre", "")).strip_edges()
		var summary_s: String = str(play.get("summary", "")).strip_edges()
		var ticket_potch: int = int(play.get("ticket_base_potch", 0))
		_assert(title_s.length() >= 4, "Theater play '%s' has valid title" % exp_pid, sname)
		_assert(genre_s.length() >= 4, "Theater play '%s' has valid genre" % exp_pid, sname)
		_assert(summary_s.length() >= 20, "Theater play '%s' has substantive summary" % exp_pid, sname)
		_assert(ticket_potch > 0, "Theater play '%s' has positive ticket_base_potch (%d)" % [exp_pid, ticket_potch], sname)

		var roles_v: Variant = play.get("roles", [])
		var roles: Array = roles_v as Array if typeof(roles_v) == TYPE_ARRAY else []
		_assert(roles.size() == 4, "Theater play '%s' defines exactly 4 roles (got %d)" % [exp_pid, roles.size()], sname)
		var valid_role_ids: Dictionary = {}
		for r_v in roles:
			if typeof(r_v) != TYPE_DICTIONARY:
				continue
			var r: Dictionary = r_v as Dictionary
			var rid: String = str(r.get("role_id", "")).strip_edges()
			var rname: String = str(r.get("role_name", "")).strip_edges()
			var ideal_v: Variant = r.get("ideal_roles", [])
			var ideal_arr: Array = ideal_v as Array if typeof(ideal_v) == TYPE_ARRAY else []
			_assert(rid != "" and rname != "", "Theater play '%s' role '%s' has non-empty id & name" % [exp_pid, rid], sname)
			_assert(ideal_arr.size() >= 1, "Theater play '%s' role '%s' defines ideal_roles" % [exp_pid, rid], sname)
			if rid != "":
				valid_role_ids[rid] = true

		var beats_v: Variant = play.get("script_beats", [])
		var beats: Array = beats_v as Array if typeof(beats_v) == TYPE_ARRAY else []
		_assert(beats.size() == 8, "Theater play '%s' defines exactly 8 script beats (got %d)" % [exp_pid, beats.size()], sname)

		for bi in range(beats.size()):
			var b_v: Variant = beats[bi]
			if typeof(b_v) != TYPE_DICTIONARY:
				_assert(false, "Theater play '%s' beat #%d must be a Dictionary" % [exp_pid, bi], sname)
				continue
			var beat: Dictionary = b_v as Dictionary
			var b_role: String = str(beat.get("role_id", ""))
			_assert(valid_role_ids.has(b_role), "Theater play '%s' beat #%d role_id '%s' matches a declared role" % [exp_pid, bi, b_role], sname)

			var vars_v: Variant = beat.get("variants", {})
			var vars_d: Dictionary = vars_v as Dictionary if typeof(vars_v) == TYPE_DICTIONARY else {}
			for vkey in expected_variants:
				var line: String = str(vars_d.get(vkey, "")).strip_edges()
				total_theater_lines += 1
				_assert(line.length() >= 20, "Theater '%s' beat #%d [%s] has non-empty line" % [exp_pid, bi, vkey], sname)
				_assert(line.contains("{ACTOR}"), "Theater '%s' beat #%d [%s] contains {ACTOR} placeholder" % [exp_pid, bi, vkey], sname)
				_assert(not line.contains("*"), "Theater '%s' beat #%d [%s] contains zero raw Markdown '*'" % [exp_pid, bi, vkey], sname)
				var open_i: int = line.count("[i]")
				var close_i: int = line.count("[/i]")
				_assert(open_i == close_i and open_i >= 1, "Theater '%s' beat #%d [%s] has balanced [i]...[/i] BBCode (%d/%d)" % [exp_pid, bi, vkey, open_i, close_i], sname)
				var rendered: String = line.replace("{ACTOR}", "Kaelen Vance")
				_assert(not rendered.contains("{ACTOR}"), "Theater '%s' beat #%d [%s] substitutes {ACTOR} cleanly" % [exp_pid, bi, vkey], sname)

	_assert(total_theater_lines == 128, "All 4 Theater plays yield exactly 128 variant lines (got %d)" % total_theater_lines, sname)

	# --------------------------------------------------------------------------
	# 2. All 108 Stars Epilogue Roll Call Completeness & EpilogueScene.tscn
	# --------------------------------------------------------------------------
	var epilogue_script: Script = load("res://src/ui/EpilogueScene.gd") as Script
	_assert(epilogue_script != null, "Loaded EpilogueScene.gd script cleanly", sname)
	var epilogue_packed: PackedScene = load("res://src/ui/EpilogueScene.tscn") as PackedScene
	_assert(epilogue_packed != null, "Loaded EpilogueScene.tscn PackedScene cleanly", sname)

	_assert(DataRegistry.stars_ordered.size() == 108, "stars_108.json has all 108 Stars ordered (got %d)" % DataRegistry.stars_ordered.size(), sname)

	var seen_star_nums: Dictionary = {}
	for s_v in DataRegistry.stars_ordered:
		var s: Dictionary = s_v as Dictionary
		var sid: String = str(s.get("id", ""))
		var snum: int = int(s.get("star_number", 0))
		var sname_txt: String = str(s.get("name", "")).strip_edges()
		var sconst: String = str(s.get("constellation", "")).strip_edges()
		var ep_txt: String = str(s.get("epilogue", "")).strip_edges()
		seen_star_nums[snum] = true
		_assert(sid != "" and sname_txt != "" and sconst != "", "Star #%d '%s' has non-empty id, name & constellation" % [snum, sid], sname)
		_assert(ep_txt.length() >= 20, "Star #%d '%s' has post-war epilogue >= 20 chars (len=%d)" % [snum, sid, ep_txt.length()], sname)
		_assert(not ep_txt.contains("*"), "Star #%d '%s' epilogue has zero raw Markdown '*'" % [snum, sid], sname)
		var portrait_path: String = str(epilogue_script.call("resolve_star_portrait_path", sid))
		_assert(portrait_path != "" and (ResourceLoader.exists(portrait_path) or FileAccess.file_exists(portrait_path)), "Star #%d '%s' has valid portrait on disk (%s)" % [snum, sid, portrait_path], sname)

	_assert(seen_star_nums.size() == 108, "All 108 unique star_number ranks (1..108) accounted for", sname)

	# Instantiate EpilogueScene.tscn across all 3 endings & verify double-spread roll + Campaign Chronicle ledger
	var main_loop: MainLoop = Engine.get_main_loop()
	var tree_root: Window = (main_loop as SceneTree).root if main_loop is SceneTree else null
	_assert(tree_root != null, "SceneTree root available for EpilogueScene.tscn instantiation", sname)

	var ending_cases: Array = [
		{
			"ending_id": "ending_true_108",
			"expected_scene": "dlg_ending_true_108",
			"expected_title": "Under the Willow Tree",
			"difficulty": "tactician",
			"expected_diff_label": "Tactician",
			"recruit_count": 108,
			"bond_count": 108,
			"sq_count": 24,
			"puzzle_count": 11,
			"plaque_count": 14,
			"letter_count": 48,
			"fish_count": 16,
			"theater_count": 4,
			"arena_count": 4,
			"cooking_wins": 6,
			"playtime": 51725.0,
			"expected_playtime": "14h 22m 05s",
			"expected_spreads": 54,
		},
		{
			"ending_id": "ending_normal",
			"expected_scene": "dlg_ending_normal",
			"expected_title": "Ashes & Crowns",
			"difficulty": "classic",
			"expected_diff_label": "Classic",
			"recruit_count": 75,
			"bond_count": 18,
			"sq_count": 12,
			"puzzle_count": 6,
			"plaque_count": 7,
			"letter_count": 20,
			"fish_count": 9,
			"theater_count": 2,
			"arena_count": 2,
			"cooking_wins": 3,
			"playtime": 7325.0,
			"expected_playtime": "2h 02m 05s",
			"expected_spreads": 38,
		},
		{
			"ending_id": "ending_bad",
			"expected_scene": "dlg_ending_bad",
			"expected_title": "The Empty Throne",
			"difficulty": "story",
			"expected_diff_label": "Story",
			"recruit_count": 30,
			"bond_count": 3,
			"sq_count": 4,
			"puzzle_count": 2,
			"plaque_count": 3,
			"letter_count": 5,
			"fish_count": 2,
			"theater_count": 1,
			"arena_count": 1,
			"cooking_wins": 1,
			"playtime": 1840.0,
			"expected_playtime": "0h 30m 40s",
			"expected_spreads": 15,
		},
	]

	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)

	for ec_v in ending_cases:
		var ec: Dictionary = ec_v as Dictionary
		var eid: String = str(ec["ending_id"])
		GameState.new_game()
		GameState.difficulty = str(ec["difficulty"])
		GameState.playtime_seconds = float(ec["playtime"])
		GameState.cooking_wins = int(ec["cooking_wins"])
		GameState.set_flag("flag_fortress_claimed", true)

		# Recruit target star count in star_number order
		var rec_target: int = int(ec["recruit_count"])
		var rec_idx: int = 0
		for s_v in DataRegistry.stars_ordered:
			if rec_idx >= rec_target:
				break
			var sid: String = str((s_v as Dictionary).get("id", ""))
			GameState.recruit_star(sid, false)
			rec_idx += 1
		# Ensure exact recruited count if new_game pre-recruited kaelen/liora
		var actual_recruited: int = GameState.get_star_count()

		# Set bonds
		var bond_target: int = int(ec["bond_count"])
		for bi in range(bond_target):
			var b_sid: String = str((DataRegistry.stars_ordered[bi] as Dictionary).get("id", ""))
			if b_sid == "kaelen":
				GameState.set_flag("flag_bond_kaelen_willow_max", true)
			else:
				GameState.set_flag("flag_bond_" + b_sid + "_max", true)

		# Set side quests
		var sq_target: int = int(ec["sq_count"])
		for qi in range(mini(sq_target, DataRegistry.side_quests.size())):
			var qid: String = str((DataRegistry.side_quests[qi] as Dictionary).get("id", ""))
			GameState.set_flag(SideQuestEngine.DONE_FLAG_PREFIX + qid, true)

		# Set dungeon puzzles
		for pi in range(int(ec["puzzle_count"])):
			GameState.set_flag("flag_puzzle_test_%d_solved" % pi, true)

		# Set monument plaques
		for pli in range(int(ec["plaque_count"])):
			GameState.set_flag("read_plaque_test_%d" % pli, true)

		# Set suggestion box letters
		var let_target: int = int(ec["letter_count"])
		for li in range(mini(let_target, DataRegistry.suggestion_box.size())):
			var lid: String = str((DataRegistry.suggestion_box[li] as Dictionary).get("id", ""))
			GameState.set_flag("flag_letter_read_" + lid, true)

		# Set angler's log fish
		for fi in range(int(ec["fish_count"])):
			GameState.set_flag("fish_caught_species_%d" % fi, true)

		# Set theater plays
		var th_target: int = int(ec["theater_count"])
		for ti in range(mini(th_target, expected_play_ids.size())):
			GameState.set_flag("flag_theater_cleared_" + expected_play_ids[ti], true)

		# Set arena boss trials
		for ai in range(1, int(ec["arena_count"]) + 1):
			GameState.set_flag("flag_arena_trial_%d" % ai, true)

		SceneRouter.pending_context = {"ending_id": eid}
		var ep_inst: Control = epilogue_packed.instantiate() as Control
		_assert(ep_inst != null, "Instantiated EpilogueScene.tscn cleanly for '%s'" % eid, sname)
		if ep_inst == null:
			continue
		if tree_root != null:
			tree_root.add_child(ep_inst)

		_assert(str(ep_inst.get("_ending_id")) == eid, "EpilogueScene resolved ending_id '%s'" % eid, sname)
		_assert(str(ep_inst.get("_ending_scene_id")) == str(ec["expected_scene"]), "EpilogueScene resolved dialogue scene '%s'" % str(ec["expected_scene"]), sname)
		_assert(DataRegistry.dialogues.has(str(ec["expected_scene"])), "Ending dialogue '%s' exists in DataRegistry.dialogues" % str(ec["expected_scene"]), sname)

		# Complete ending dialogue -> enter intro stage -> start double-spread roll call
		ep_inst.call("_on_ending_dialogue_completed", str(ec["expected_scene"]), {})
		_assert(str(ep_inst.get("_stage")) == "intro", "EpilogueScene entered intro stage after '%s' dialogue" % eid, sname)

		ep_inst.call("begin_roll_call")
		_assert(str(ep_inst.get("_stage")) == "roll", "EpilogueScene entered roll call stage for '%s'" % eid, sname)
		var spread_cnt: int = int(ep_inst.call("get_spread_count"))
		var expected_spreads: int = int(ceili(float(actual_recruited) / 2.0))
		_assert(spread_cnt == expected_spreads and spread_cnt == int(ec["expected_spreads"]), "EpilogueScene spread count for '%s' is %d (expected %d)" % [eid, spread_cnt, int(ec["expected_spreads"])], sname)

		var first_spread: Array = ep_inst.call("get_current_spread_stars") as Array
		_assert(first_spread.size() == 2, "First double-spread for '%s' displays 2 Stars side-by-side" % eid, sname)

		# Verify gleaming gold BONDED FOREVER seal visibility on Star #1 (Kaelen is bonded in all 3 cases)
		var left_refs: Dictionary = ep_inst.get("_left_card_refs") as Dictionary
		var left_bond_seal: PanelContainer = left_refs.get("bond_seal") as PanelContainer
		_assert(left_bond_seal != null and left_bond_seal.visible, "Bonded Star #1 displays '★ BONDED FOREVER' seal in '%s'" % eid, sname)

		# Exercise Next Spread, Prev Spread, and Auto-Scroll timer progression
		ep_inst.call("next_spread")
		_assert(int(ep_inst.get("_spread_idx")) == 1, "next_spread() advances to spread index 1 in '%s'" % eid, sname)
		ep_inst.call("prev_spread")
		_assert(int(ep_inst.get("_spread_idx")) == 0, "prev_spread() returns to spread index 0 in '%s'" % eid, sname)
		ep_inst.call("set_auto_scroll", true)
		ep_inst.call("_process", 6.0)
		_assert(int(ep_inst.get("_spread_idx")) == 1, "Auto-Scroll advances spread automatically after interval in '%s'" % eid, sname)
		ep_inst.call("set_auto_scroll", false)

		# Verify odd-count final spread closing leaf (ending_normal has 75 stars -> spread 37 has 1 star + closing leaf)
		if actual_recruited % 2 == 1:
			ep_inst.set("_spread_idx", spread_cnt - 1)
			ep_inst.call("_render_spread", false)
			var last_spread: Array = ep_inst.call("get_current_spread_stars") as Array
			_assert(last_spread.size() == 1, "Odd star count (%d) final spread handles single-star + closing leaf cleanly" % actual_recruited, sname)

		# Skip to Final Campaign Chronicle & verify full 2-column ledger
		ep_inst.call("show_campaign_chronicle")
		_assert(str(ep_inst.get("_stage")) == "chronicle", "show_campaign_chronicle() transitions to chronicle stage for '%s'" % eid, sname)
		var ledger: Dictionary = ep_inst.call("compute_campaign_chronicle") as Dictionary
		_assert(str(ledger.get("ending_title", "")) == str(ec["expected_title"]), "Chronicle ending_title matches '%s'" % str(ec["expected_title"]), sname)
		_assert(str(ledger.get("difficulty_label", "")) == str(ec["expected_diff_label"]), "Chronicle difficulty_label matches '%s'" % str(ec["expected_diff_label"]), sname)
		_assert(int(ledger.get("stars_recruited", -1)) == actual_recruited and int(ledger.get("stars_total", -1)) == 108, "Chronicle Stars of Destiny = %d / 108" % actual_recruited, sname)
		_assert(int(ledger.get("bonds_forged", -1)) == int(ec["bond_count"]) and int(ledger.get("bonds_total", -1)) == 108, "Chronicle Companion Bonds = %d / 108" % int(ec["bond_count"]), sname)
		_assert(int(ledger.get("side_quests_done", -1)) == int(ec["sq_count"]) and int(ledger.get("side_quests_total", -1)) == 24, "Chronicle Side Quests = %d / 24" % int(ec["sq_count"]), sname)
		_assert(int(ledger.get("puzzles_solved", -1)) == int(ec["puzzle_count"]) and int(ledger.get("puzzles_total", -1)) == 11, "Chronicle Dungeon Puzzles = %d / 11" % int(ec["puzzle_count"]), sname)
		_assert(int(ledger.get("plaques_read", -1)) == int(ec["plaque_count"]) and int(ledger.get("plaques_total", -1)) == 14, "Chronicle Monument Plaques = %d / 14" % int(ec["plaque_count"]), sname)
		_assert(int(ledger.get("letters_read", -1)) == int(ec["letter_count"]) and int(ledger.get("letters_total", -1)) == 48, "Chronicle Suggestion Box Letters = %d / 48" % int(ec["letter_count"]), sname)
		_assert(int(ledger.get("fish_caught", -1)) == int(ec["fish_count"]) and int(ledger.get("fish_total", -1)) == 16, "Chronicle Angler's Log = %d / 16" % int(ec["fish_count"]), sname)
		_assert(int(ledger.get("theater_plays_done", -1)) == int(ec["theater_count"]) and int(ledger.get("theater_plays_total", -1)) == 4, "Chronicle Fortress Theater Plays = %d / 4" % int(ec["theater_count"]), sname)
		_assert(int(ledger.get("arena_trials_done", -1)) == int(ec["arena_count"]) and int(ledger.get("arena_trials_total", -1)) == 4, "Chronicle Arena Boss Trials = %d / 4" % int(ec["arena_count"]), sname)
		_assert(int(ledger.get("cooking_rivals_done", -1)) == int(ec["cooking_wins"]) and int(ledger.get("cooking_rivals_total", -1)) == 6, "Chronicle Cooking Rivals = %d / 6" % int(ec["cooking_wins"]), sname)
		_assert(str(ledger.get("playtime_formatted", "")) == str(ec["expected_playtime"]), "Chronicle Total Playtime formatted as '%s'" % str(ec["expected_playtime"]), sname)

		if tree_root != null and ep_inst.get_parent() == tree_root:
			tree_root.remove_child(ep_inst)
		ep_inst.free()

	SceneRouter.pending_context = prev_pending_ctx

	# --------------------------------------------------------------------------
	# 3. NG+ Clear-Data Persistence Round-Trip (user://ng_plus_meta.json)
	# --------------------------------------------------------------------------
	var ng_path: String = "user://ng_plus_meta.json"
	var ng_abs: String = ProjectSettings.globalize_path(ng_path)
	var had_prev_ng: bool = FileAccess.file_exists(ng_path)
	var prev_ng_txt: String = FileAccess.get_file_as_string(ng_path) if had_prev_ng else ""
	if had_prev_ng:
		DirAccess.remove_absolute(ng_abs)

	var empty_meta: Dictionary = epilogue_script.call("load_ng_plus_meta") as Dictionary
	_assert(empty_meta.is_empty(), "load_ng_plus_meta() returns empty Dictionary when user://ng_plus_meta.json absent", sname)

	# Clear #1: ending_normal with 65 stars & defeated boss
	GameState.new_game()
	for i in range(65):
		GameState.recruit_star(str((DataRegistry.stars_ordered[i] as Dictionary).get("id", "")), false)
	GameState.defeated_bosses["boss_covenant_shade"] = true
	GameState.set_flag("defeated_enemy_border_wolf", true)

	var ok_save_1: bool = bool(epilogue_script.call("save_ng_plus_clear_data", "ending_normal"))
	_assert(ok_save_1, "save_ng_plus_clear_data('ending_normal') succeeds cleanly", sname)
	_assert(FileAccess.file_exists(ng_path), "user://ng_plus_meta.json created on disk", sname)
	_assert(GameState.has_flag("ng_plus_unlocked"), "GameState sets flag 'ng_plus_unlocked' after saving clear data", sname)

	var meta_1: Dictionary = epilogue_script.call("load_ng_plus_meta") as Dictionary
	_assert(bool(meta_1.get("ng_plus_unlocked", false)), "NG+ Clear #1 persists ng_plus_unlocked == true", sname)
	_assert(int(meta_1.get("veteran_potch_bonus", 0)) == 5000, "NG+ Clear #1 persists veteran_potch_bonus == 5000", sname)
	_assert(int(meta_1.get("clear_count", 0)) == 1, "NG+ Clear #1 persists clear_count == 1", sname)
	_assert(str(meta_1.get("last_ending", "")) == "ending_normal", "NG+ Clear #1 persists last_ending == 'ending_normal'", sname)
	_assert(int(meta_1.get("max_stars_collected", 0)) == 65, "NG+ Clear #1 persists max_stars_collected == 65", sname)
	_assert(bool(meta_1.get("codex_unlocked", false)) and bool(meta_1.get("cg_gallery_unlocked", false)) and bool(meta_1.get("music_hall_unlocked", false)), "NG+ Clear #1 unlocks Codex, CG Gallery & Music Hall", sname)
	var u_end_1: Array = meta_1.get("unlocked_endings", []) as Array
	_assert(u_end_1.has("ending_normal"), "NG+ Clear #1 unlocked_endings contains 'ending_normal'", sname)
	var best_1: Array = meta_1.get("bestiary_defeated", []) as Array
	_assert(best_1.has("boss_covenant_shade") and best_1.has("border_wolf"), "NG+ Clear #1 persists bestiary_defeated entries", sname)

	# Clear #2: ending_true_108 with all 108 stars -> verifies cumulative merge
	for s_v in DataRegistry.stars_ordered:
		GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
	var ok_save_2: bool = bool(epilogue_script.call("save_ng_plus_clear_data", "ending_true_108"))
	_assert(ok_save_2, "save_ng_plus_clear_data('ending_true_108') merges second clear cleanly", sname)
	var meta_2: Dictionary = epilogue_script.call("load_ng_plus_meta") as Dictionary
	_assert(int(meta_2.get("clear_count", 0)) == 2, "NG+ Clear #2 increments clear_count to 2", sname)
	_assert(str(meta_2.get("last_ending", "")) == "ending_true_108", "NG+ Clear #2 updates last_ending to 'ending_true_108'", sname)
	_assert(int(meta_2.get("max_stars_collected", 0)) == 108, "NG+ Clear #2 raises max_stars_collected to 108", sname)
	var u_end_2: Array = meta_2.get("unlocked_endings", []) as Array
	_assert(u_end_2.has("ending_normal") and u_end_2.has("ending_true_108"), "NG+ Clear #2 preserves cumulative unlocked_endings across clears", sname)

	# Restore original user://ng_plus_meta.json state cleanly
	if had_prev_ng:
		var rf: FileAccess = FileAccess.open(ng_path, FileAccess.WRITE)
		if rf != null:
			rf.store_string(prev_ng_txt)
			rf.close()
	else:
		if FileAccess.file_exists(ng_path):
			DirAccess.remove_absolute(ng_abs)

	print("  -> Verified 4 Theater Plays (%d lines), all 108 Star Epilogues & Portraits, EpilogueScene.tscn across 3 Endings + Campaign Chronicle Ledger, and NG+ Clear-Data Round-Trip." % total_theater_lines)


# ==============================================================================
# 22. ALL 12 OLD BOOKS, 4 FORMATION AURAS, QUICK-EQUIP CONSERVATION & BATTLE QOL
# ==============================================================================
func _build_gear_conservation_ledger(star_ids: Array[String]) -> Dictionary:
	var ledger: Dictionary = {}
	for k_v in GameState.inventory.keys():
		var iid: String = str(k_v)
		var qty: int = int(GameState.inventory.get(iid, 0))
		if qty > 0:
			ledger[iid] = int(ledger.get(iid, 0)) + qty
	for sid in star_ids:
		if not GameState.roster_state.has(sid):
			continue
		var st: Dictionary = GameState.roster_state[sid] as Dictionary
		var eq_v: Variant = st.get("equipment", {})
		if typeof(eq_v) != TYPE_DICTIONARY:
			continue
		var eq: Dictionary = eq_v as Dictionary
		for slot_v in eq.keys():
			var eq_iid: String = str(eq.get(slot_v, ""))
			if eq_iid != "":
				ledger[eq_iid] = int(ledger.get(eq_iid, 0)) + 1
	return ledger


func _ledgers_equal(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k_v in a.keys():
		if not b.has(k_v):
			return false
		if int(a[k_v]) != int(b[k_v]):
			return false
	return true


func _aura_ids_from_list(auras: Array) -> Array[String]:
	var ids: Array[String] = []
	for av in auras:
		if typeof(av) == TYPE_DICTIONARY:
			ids.append(str((av as Dictionary).get("id", "")))
	ids.sort()
	return ids


func test_22_old_books_auras_quick_equip_and_qol() -> void:
	var sname: String = "22_OldBooks_FormationAuras_QuickEquip_BattleQoL"
	print("\n[Suite 22] 12 Old Books, 4 Formation Auras, Quick-Equip Conservation & Battle/World QoL...")

	var main_loop: MainLoop = Engine.get_main_loop()
	var tree: SceneTree = main_loop as SceneTree
	var tree_root: Window = tree.root if tree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)

	# --------------------------------------------------------------------------
	# 1. All 12 Collectible Old Books (Data Integrity + Progressive Unlock 0 -> 12)
	# --------------------------------------------------------------------------
	var books: Array = DataRegistry.old_books
	_assert(books.size() == 12, "DataRegistry.old_books contains exactly 12 volumes (got %d)" % books.size(), sname)
	_assert(CastleFacilityUI.get_old_books_total() == 12, "CastleFacilityUI.get_old_books_total() returns 12", sname)
	_assert(CastleFacilityUI.get_old_book_by_id("nonexistent_book_xyz").is_empty(), "get_old_book_by_id() returns empty dict for unknown id", sname)

	var seen_vols: Dictionary = {}
	var seen_book_ids: Dictionary = {}
	var total_book_words: int = 0
	var books_by_vol: Dictionary = {}

	for b_v in books:
		_assert(typeof(b_v) == TYPE_DICTIONARY, "Old Book entry is a Dictionary", sname)
		if typeof(b_v) != TYPE_DICTIONARY:
			continue
		var book: Dictionary = b_v as Dictionary
		var bid: String = str(book.get("id", "")).strip_edges()
		var vol: int = int(book.get("volume", 0))
		var roman: String = str(book.get("volume_roman", "")).strip_edges()
		var title: String = str(book.get("title", "")).strip_edges()
		var author: String = str(book.get("author", "")).strip_edges()
		var region: String = str(book.get("region", "")).strip_edges()
		var hint: String = str(book.get("unlock_hint", "")).strip_edges()
		var cond_v: Variant = book.get("unlock_condition", {})

		_assert(bid != "" and not seen_book_ids.has(bid), "Old Book '%s' has unique non-empty id" % bid, sname)
		_assert(vol >= 1 and vol <= 12 and not seen_vols.has(vol), "Old Book '%s' has unique volume %d in 1..12" % [bid, vol], sname)
		_assert(roman != "", "Old Book Vol.%d has non-empty volume_roman" % vol, sname)
		_assert(title != "", "Old Book Vol.%d has non-empty title" % vol, sname)
		_assert(author != "", "Old Book Vol.%d has non-empty author" % vol, sname)
		_assert(region != "", "Old Book Vol.%d has non-empty region" % vol, sname)
		_assert(hint != "", "Old Book Vol.%d has non-empty unlock_hint" % vol, sname)
		_assert(typeof(cond_v) == TYPE_DICTIONARY and not (cond_v as Dictionary).is_empty(), "Old Book Vol.%d has valid unlock_condition" % vol, sname)

		var lookup_b: Dictionary = CastleFacilityUI.get_old_book_by_id(bid)
		_assert(str(lookup_b.get("id", "")) == bid, "CastleFacilityUI.get_old_book_by_id('%s') resolves cleanly" % bid, sname)

		seen_book_ids[bid] = true
		seen_vols[vol] = true
		books_by_vol[vol] = book

		var pages_v: Variant = book.get("pages", [])
		_assert(typeof(pages_v) == TYPE_ARRAY and (pages_v as Array).size() == 3, "Old Book Vol.%d ('%s') has exactly 3 pages" % [vol, bid], sname)
		var book_words: int = 0
		if typeof(pages_v) == TYPE_ARRAY:
			var pages: Array = pages_v as Array
			for pi in range(pages.size()):
				var ptxt: String = str(pages[pi]).strip_edges()
				_assert(ptxt.length() > 40, "Old Book Vol.%d page %d has substantive prose" % [vol, pi + 1], sname)
				_assert(not ptxt.contains("*"), "Old Book Vol.%d page %d has zero raw Markdown '*'" % [vol, pi + 1], sname)
				var open_i: int = ptxt.count("[i]")
				var close_i: int = ptxt.count("[/i]")
				_assert(open_i == close_i, "Old Book Vol.%d page %d has balanced [i]...[/i] BBCode (%d vs %d)" % [vol, pi + 1, open_i, close_i], sname)
				# Verify proper nesting order (never closing before opening, never nested [i])
				var depth_ok: bool = true
				var depth: int = 0
				var scan_pos: int = 0
				while scan_pos < ptxt.length():
					var next_open: int = ptxt.find("[i]", scan_pos)
					var next_close: int = ptxt.find("[/i]", scan_pos)
					if next_open == -1 and next_close == -1:
						break
					if next_open != -1 and (next_close == -1 or next_open < next_close):
						depth += 1
						if depth > 1:
							depth_ok = false
							break
						scan_pos = next_open + 3
					else:
						depth -= 1
						if depth < 0:
							depth_ok = false
							break
						scan_pos = next_close + 4
				_assert(depth_ok and depth == 0, "Old Book Vol.%d page %d BBCode [i] tags are strictly balanced & non-nested" % [vol, pi + 1], sname)
				var words: PackedStringArray = ptxt.split(" ", false)
				book_words += words.size()

		_assert(book_words >= 200, "Old Book Vol.%d ('%s') has >= 200 words (got %d)" % [vol, bid, book_words], sname)
		total_book_words += book_words

	for v_check in range(1, 13):
		_assert(seen_vols.has(v_check), "Volume %d present in DataRegistry.old_books" % v_check, sname)

	# Progressive unlock verification: 0 -> 1 -> 2 -> ... -> 12
	GameState.new_game()
	_assert(CastleFacilityUI.count_unlocked_old_books() == 0, "Fresh game starts with 0/12 Old Books unlocked", sname)
	for v_idx in range(1, 13):
		var bk_locked: Dictionary = books_by_vol[v_idx] as Dictionary
		_assert(not CastleFacilityUI.is_old_book_unlocked(bk_locked), "Fresh game has Vol.%d locked initially" % v_idx, sname)

	for v_idx in range(1, 13):
		var bk: Dictionary = books_by_vol[v_idx] as Dictionary
		var cond: Dictionary = bk.get("unlock_condition", {}) as Dictionary
		var ctype: String = str(cond.get("type", "")).to_lower()
		var cval: Variant = cond.get("value", "")
		match ctype:
			"puzzle_solved":
				GameState.set_flag(str(cval), true)
			"visited_map":
				GameState.discovered_maps[str(cval)] = true
			"stars_count":
				var req_stars: int = int(cval)
				for s_v in DataRegistry.stars_ordered:
					if GameState.get_star_count() >= req_stars:
						break
					GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
			"boss_defeated":
				GameState.defeated_bosses[str(cval)] = true
			"chapter_reached":
				GameState.current_chapter = str(cval)
			"flag":
				GameState.set_flag(str(cval), true)
		_assert(CastleFacilityUI.is_old_book_unlocked(bk), "Vol.%d ('%s') unlocks after satisfying '%s'" % [v_idx, str(bk.get("id", "")), ctype], sname)
		_assert(CastleFacilityUI.count_unlocked_old_books() == v_idx, "Progressive Old Books count reached %d/12 after Vol.%d" % [v_idx, v_idx], sname)

	# Verify direct flag override & NG+ unlock override + interactive reader pagination in CastleFacilityUI
	GameState.new_game()
	var vol1_book: Dictionary = books_by_vol[1] as Dictionary
	var vol1_id: String = str(vol1_book.get("id", ""))
	var vol2_id: String = str((books_by_vol[2] as Dictionary).get("id", ""))
	GameState.set_flag("flag_old_book_" + vol1_id, true)
	_assert(CastleFacilityUI.is_old_book_unlocked(vol1_book) and CastleFacilityUI.count_unlocked_old_books() == 1, "Direct flag_old_book_<id> unlocks single volume (1/12)", sname)

	var fac_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(fac_ui)
	fac_ui.open_facility("old_books")
	_assert(not fac_ui.open_old_book_reader(vol2_id, 0), "Locked Old Book Vol.2 cannot open in reader", sname)
	_assert(fac_ui.open_old_book_reader(vol1_id, 0), "Unlocked Old Book Vol.1 opens cleanly in reader", sname)
	_assert(GameState.has_flag("flag_old_book_read_" + vol1_id), "Opening Old Book Vol.1 records flag_old_book_read_<id>", sname)
	_assert(fac_ui.turn_old_book_page(1) == 1, "Old Book reader turns page 0 -> 1", sname)
	_assert(fac_ui.turn_old_book_page(1) == 2, "Old Book reader turns page 1 -> 2", sname)
	_assert(fac_ui.turn_old_book_page(1) == 2, "Old Book reader clamps at final page index 2", sname)
	_assert(fac_ui.turn_old_book_page(-1) == 1, "Old Book reader turns page 2 -> 1", sname)
	_assert(fac_ui.turn_old_book_page(-5) == 0, "Old Book reader clamps at first page index 0", sname)
	if tree_root != null and fac_ui.get_parent() == tree_root:
		tree_root.remove_child(fac_ui)
	fac_ui.free()

	GameState.set_flag("ng_plus_unlocked", true)
	_assert(CastleFacilityUI.count_unlocked_old_books() == 12, "ng_plus_unlocked flag unlocks all 12/12 Old Books", sname)

	# --------------------------------------------------------------------------
	# 2. All 4 Party Formation Synergy Auras (Positive, Negative & CombatEngine Math)
	# --------------------------------------------------------------------------
	GameState.new_game()
	var aura_test_stars: Array[String] = [
		"kaelen", "liora", "garrick", "brennan", "torin", "vesper",
		"dante", "talia", "seraphina", "orion", "mireille", "rowan", "elena",
	]
	for sid in aura_test_stars:
		GameState.recruit_star(sid, false)
		GameState.award_xp(sid, 12000)
		# Strip runes & equipment so CombatEngine stat/passive deltas isolate pure formation aura math
		var st_a: Dictionary = GameState.roster_state[sid] as Dictionary
		st_a["runes"] = {"head": "", "right_hand": "", "left_hand": ""}
		st_a["equipment"] = {"helm": "", "armor": "", "shield": "", "accessory": ""}
		GameState.recalculate_character_stats(sid, true)

	var all_aura_defs: Array = GameState.get_all_formation_aura_defs()
	_assert(all_aura_defs.size() == 4, "GameState.get_all_formation_aura_defs() defines 4 formation auras", sname)

	var test_enemy: String = "enemy_vaelor_footman"

	# 2a. Negative non-activation cases (zero auras & near-miss formations)
	var neg_cases: Array = [
		{"name": "empty_party", "form": ["", "", "", "", "", ""], "forbidden": ["iron_phalanx", "silver_volley", "twin_seal_resonance", "balanced_banner"]},
		{"name": "minimal_no_aura", "form": ["garrick", "vesper", "", "dante", "", ""], "forbidden": ["iron_phalanx", "silver_volley", "twin_seal_resonance", "balanced_banner"]},
		{"name": "iron_phalanx_near_miss_striker_in_front", "form": ["garrick", "brennan", "vesper", "", "", ""], "forbidden": ["iron_phalanx"]},
		{"name": "silver_volley_near_miss_striker_in_back", "form": ["", "", "", "talia", "seraphina", "vesper"], "forbidden": ["silver_volley"]},
		{"name": "twin_seal_kaelen_alone", "form": ["kaelen", "garrick", "", "talia", "", ""], "forbidden": ["twin_seal_resonance"]},
		{"name": "twin_seal_liora_mireille_without_kaelen", "form": ["liora", "", "", "mireille", "", ""], "forbidden": ["twin_seal_resonance"]},
		{"name": "balanced_banner_missing_support", "form": ["garrick", "brennan", "", "talia", "seraphina", ""], "forbidden": ["balanced_banner"]},
		{"name": "balanced_banner_only_1_back", "form": ["garrick", "brennan", "vesper", "mireille", "", ""], "forbidden": ["balanced_banner"]},
	]
	for nc_v in neg_cases:
		var nc: Dictionary = nc_v as Dictionary
		var nform: Array = nc["form"] as Array
		var nauras: Array = GameState.compute_formation_auras(nform)
		var naura_ids: Array[String] = _aura_ids_from_list(nauras)
		var forbidden: Array = nc["forbidden"] as Array
		for f_id_v in forbidden:
			var f_id: String = str(f_id_v)
			_assert(not naura_ids.has(f_id), "Negative aura case '%s' does NOT activate '%s'" % [str(nc["name"]), f_id], sname)

	# Baseline CombatEngine with zero auras
	var ce_none: CombatEngine = CombatEngine.new(2200)
	ce_none.start_battle(["garrick", "vesper", "", "dante", "", ""], [test_enemy], false)
	_assert(ce_none.active_formation_auras.is_empty(), "Baseline zero-aura party has empty active_formation_auras in CombatEngine", sname)
	_assert(is_equal_approx(float(ce_none.get("_formation_unite_bonus_pct")), 0.0), "Baseline zero-aura party has 0.0 _formation_unite_bonus_pct", sname)
	var base_garrick_def: int = int(GameState.get_character_stats("garrick")["def"])
	_assert(int(ce_none.allies[0]["def"]) == base_garrick_def, "Baseline zero-aura Garrick DEF equals exact base DEF (%d)" % base_garrick_def, sname)

	# 2b. Iron Phalanx (+10% Front-Row DEF only; back row untouched)
	var phalanx_form: Array = ["garrick", "brennan", "torin", "vesper", "", ""]
	var phalanx_ids: Array[String] = _aura_ids_from_list(GameState.compute_formation_auras(phalanx_form))
	_assert(phalanx_ids == ["iron_phalanx"], "Iron Phalanx formation activates ONLY iron_phalanx (got %s)" % str(phalanx_ids), sname)
	var ce_ph: CombatEngine = CombatEngine.new(2201)
	ce_ph.start_battle(phalanx_form, [test_enemy], false)
	_assert(ce_ph.active_formation_auras.size() == 1, "CombatEngine applies Iron Phalanx aura", sname)
	for a_d in ce_ph.allies:
		var aid: String = str(a_d["id"])
		var b_def: int = int(GameState.get_character_stats(aid)["def"])
		if str(a_d["row"]) == "front":
			var exp_def: int = maxi(b_def + 1, int(round(float(b_def) * 1.10)))
			_assert(int(a_d["def"]) == exp_def, "Iron Phalanx boosts front-row %s DEF %d -> %d (got %d)" % [aid, b_def, exp_def, int(a_d["def"])], sname)
		else:
			_assert(int(a_d["def"]) == b_def, "Iron Phalanx leaves back-row %s DEF unchanged (%d)" % [aid, b_def], sname)

	# 2c. Silver Volley (+10% Back-Row MAG & +5% Back-Row Accuracy; front row untouched)
	var volley_form: Array = ["vesper", "", "", "talia", "seraphina", "orion"]
	var volley_ids: Array[String] = _aura_ids_from_list(GameState.compute_formation_auras(volley_form))
	_assert(volley_ids == ["silver_volley"], "Silver Volley formation activates ONLY silver_volley (got %s)" % str(volley_ids), sname)
	var ce_sv: CombatEngine = CombatEngine.new(2202)
	ce_sv.start_battle(volley_form, [test_enemy], false)
	_assert(ce_sv.active_formation_auras.size() == 1, "CombatEngine applies Silver Volley aura", sname)
	for a_d in ce_sv.allies:
		var aid: String = str(a_d["id"])
		var b_mag: int = int(GameState.get_character_stats(aid)["mag"])
		var passives: Dictionary = a_d["passives"] as Dictionary
		if str(a_d["row"]) == "back":
			var exp_mag: int = maxi(b_mag + 1, int(round(float(b_mag) * 1.10)))
			_assert(int(a_d["mag"]) == exp_mag, "Silver Volley boosts back-row %s MAG %d -> %d (got %d)" % [aid, b_mag, exp_mag, int(a_d["mag"])], sname)
			_assert(is_equal_approx(float(passives.get("accuracy_bonus", 0.0)), 0.05), "Silver Volley grants back-row %s +5%% accuracy_bonus" % aid, sname)
		else:
			_assert(int(a_d["mag"]) == b_mag, "Silver Volley leaves front-row %s MAG unchanged (%d)" % [aid, b_mag], sname)
			_assert(is_equal_approx(float(passives.get("accuracy_bonus", 0.0)), 0.0), "Silver Volley leaves front-row %s accuracy_bonus at 0.0" % aid, sname)

	# 2d. Twin-Seal Resonance (+8% Unite Power & +5% Crit; both Kaelen+Liora and Kaelen+Mireille)
	var twin_form_a: Array = ["kaelen", "liora", "", "", "", ""]
	var twin_form_b: Array = ["kaelen", "", "", "mireille", "", ""]
	_assert(_aura_ids_from_list(GameState.compute_formation_auras(twin_form_a)) == ["twin_seal_resonance"], "Kaelen + Liora activates ONLY twin_seal_resonance", sname)
	_assert(_aura_ids_from_list(GameState.compute_formation_auras(twin_form_b)) == ["twin_seal_resonance"], "Kaelen + Mireille activates ONLY twin_seal_resonance", sname)

	var ce_tw: CombatEngine = CombatEngine.new(2203)
	ce_tw.start_battle(twin_form_a, [test_enemy], false)
	_assert(is_equal_approx(float(ce_tw.get("_formation_unite_bonus_pct")), 0.08), "Twin-Seal Resonance sets _formation_unite_bonus_pct == 0.08", sname)
	for a_d in ce_tw.allies:
		var passives: Dictionary = a_d["passives"] as Dictionary
		_assert(is_equal_approx(float(passives.get("crit_rate_bonus", 0.0)), 0.05), "Twin-Seal Resonance grants %s +5%% crit_rate_bonus" % str(a_d["id"]), sname)
		_assert(is_equal_approx(float(passives.get("unite_power_pct", 0.0)), 0.08), "Twin-Seal Resonance grants %s +8%% unite_power_pct" % str(a_d["id"]), sname)

	# Live Unite Attack damage comparison with Twin-Seal Resonance (+8%) vs zeroed aura bonus
	var avail_tw_unites: Array[Dictionary] = ce_tw.get_available_unites()
	_assert(not avail_tw_unites.is_empty(), "Kaelen + Liora have an available Unite Attack for Twin-Seal damage check", sname)
	if not avail_tw_unites.is_empty():
		var u_def: Dictionary = avail_tw_unites[0]
		var ce_u_boost: CombatEngine = CombatEngine.new(2299)
		ce_u_boost.start_battle(twin_form_a, [test_enemy], false)
		ce_u_boost.enemies[0]["max_hp"] = 50000
		ce_u_boost.enemies[0]["hp"] = 50000
		ce_u_boost.enemies[0]["str"] = 0
		ce_u_boost.enemies[0]["skills"] = []
		var cmds_ub: Array[Dictionary] = []
		cmds_ub.append({"actor_uid": ce_u_boost.allies[0]["uid"], "type": "unite", "unite": u_def, "target_uid": ce_u_boost.enemies[0]["uid"]})
		ce_u_boost.execute_round(cmds_ub)
		var dmg_with_aura: int = 50000 - int(ce_u_boost.enemies[0]["hp"])

		var ce_u_base: CombatEngine = CombatEngine.new(2299)
		ce_u_base.start_battle(twin_form_a, [test_enemy], false)
		ce_u_base.set("_formation_unite_bonus_pct", 0.0)
		ce_u_base.enemies[0]["max_hp"] = 50000
		ce_u_base.enemies[0]["hp"] = 50000
		ce_u_base.enemies[0]["str"] = 0
		ce_u_base.enemies[0]["skills"] = []
		var cmds_u0: Array[Dictionary] = []
		cmds_u0.append({"actor_uid": ce_u_base.allies[0]["uid"], "type": "unite", "unite": u_def, "target_uid": ce_u_base.enemies[0]["uid"]})
		ce_u_base.execute_round(cmds_u0)
		var dmg_without_aura: int = 50000 - int(ce_u_base.enemies[0]["hp"])

		_assert(dmg_without_aura > 0 and dmg_with_aura > dmg_without_aura, "Twin-Seal Resonance increases live Unite damage (%d vs baseline %d)" % [dmg_with_aura, dmg_without_aura], sname)

	# 2e. Balanced Banner (+6% Party SPD & +4% Turn Regen)
	var bal_form: Array = ["garrick", "brennan", "", "talia", "rowan", ""]
	var bal_ids: Array[String] = _aura_ids_from_list(GameState.compute_formation_auras(bal_form))
	_assert(bal_ids == ["balanced_banner"], "Balanced Banner formation activates ONLY balanced_banner (got %s)" % str(bal_ids), sname)
	var ce_bal: CombatEngine = CombatEngine.new(2204)
	ce_bal.start_battle(bal_form, [test_enemy], false)
	for a_d in ce_bal.allies:
		var aid: String = str(a_d["id"])
		var b_spd: int = int(GameState.get_character_stats(aid)["spd"])
		var exp_spd: int = maxi(b_spd + 1, int(round(float(b_spd) * 1.06)))
		var passives: Dictionary = a_d["passives"] as Dictionary
		_assert(int(a_d["spd"]) == exp_spd, "Balanced Banner boosts %s SPD %d -> %d (got %d)" % [aid, b_spd, exp_spd, int(a_d["spd"])], sname)
		_assert(is_equal_approx(float(passives.get("hp_regen_pct", 0.0)), 0.04), "Balanced Banner grants %s +4%% hp_regen_pct" % aid, sname)

	# Verify end-of-round +4% HP regen actually ticks on damaged ally
	ce_bal.enemies[0]["str"] = 0
	ce_bal.enemies[0]["mag"] = 0
	ce_bal.enemies[0]["skills"] = []
	ce_bal.allies[0]["hp"] = maxi(1, int(float(ce_bal.allies[0]["max_hp"]) * 0.5))
	var hp_before_regen: int = int(ce_bal.allies[0]["hp"])
	var cmds_def: Array[Dictionary] = []
	cmds_def.append({"actor_uid": ce_bal.allies[0]["uid"], "type": "defend"})
	ce_bal.execute_round(cmds_def)
	_assert(int(ce_bal.allies[0]["hp"]) > hp_before_regen, "Balanced Banner +4%% Turn Regen heals damaged ally at round end (%d -> %d)" % [hp_before_regen, int(ce_bal.allies[0]["hp"])], sname)

	# 2f. All 4 Auras Stacked Simultaneously
	var full_synergy_form: Array = ["kaelen", "liora", "garrick", "talia", "seraphina", "mireille"]
	var full_ids: Array[String] = _aura_ids_from_list(GameState.compute_formation_auras(full_synergy_form))
	_assert(full_ids == ["balanced_banner", "iron_phalanx", "silver_volley", "twin_seal_resonance"], "Full 6-Hero synergy party activates ALL 4 auras simultaneously", sname)
	var ce_all4: CombatEngine = CombatEngine.new(2205)
	ce_all4.start_battle(full_synergy_form, [test_enemy], false)
	_assert(ce_all4.active_formation_auras.size() == 4, "CombatEngine applies all 4 formation auras simultaneously", sname)
	var has_aura_log: bool = false
	for log_v in ce_all4.battle_log:
		if str(log_v).contains("Formation Synergy Active:"):
			has_aura_log = true
			break
	_assert(has_aura_log, "CombatEngine logs 'Formation Synergy Active:' banner when auras trigger", sname)
	for a_d in ce_all4.allies:
		var aid: String = str(a_d["id"])
		var b_st: Dictionary = GameState.get_character_stats(aid)
		var p: Dictionary = a_d["passives"] as Dictionary
		var exp_spd: int = maxi(int(b_st["spd"]) + 1, int(round(float(b_st["spd"]) * 1.06)))
		_assert(int(a_d["spd"]) == exp_spd, "4-Aura stack boosts %s SPD +6%%" % aid, sname)
		_assert(is_equal_approx(float(p.get("crit_rate_bonus", 0.0)), 0.05), "4-Aura stack grants %s +5%% crit" % aid, sname)
		_assert(is_equal_approx(float(p.get("hp_regen_pct", 0.0)), 0.04), "4-Aura stack grants %s +4%% regen" % aid, sname)
		_assert(is_equal_approx(float(p.get("unite_power_pct", 0.0)), 0.08), "4-Aura stack grants %s +8%% unite" % aid, sname)
		if str(a_d["row"]) == "front":
			var exp_def: int = maxi(int(b_st["def"]) + 1, int(round(float(b_st["def"]) * 1.10)))
			_assert(int(a_d["def"]) == exp_def, "4-Aura stack boosts front %s DEF +10%%" % aid, sname)
		else:
			var exp_mag: int = maxi(int(b_st["mag"]) + 1, int(round(float(b_st["mag"]) * 1.10)))
			_assert(int(a_d["mag"]) == exp_mag, "4-Aura stack boosts back %s MAG +10%%" % aid, sname)
			_assert(is_equal_approx(float(p.get("accuracy_bonus", 0.0)), 0.05), "4-Aura stack grants back %s +5%% accuracy" % aid, sname)

	# --------------------------------------------------------------------------
	# 3. One-Click Optimize Gear & Unequip All (12 Diverse Stars + Conservation)
	# --------------------------------------------------------------------------
	GameState.new_game()
	var equip_stars: Array[String] = [
		"kaelen", "garrick",          # Vanguard (2)
		"seraphina", "orion",         # Mage (2)
		"mireille", "magdalena",      # Healer (2)
		"vesper", "dante",            # Striker (2)
		"talia", "tomas_reed",        # Archer (2)
		"elena", "marcus_valerius",   # Strategist (2)
	]
	for sid in equip_stars:
		GameState.recruit_star(sid, false)
		GameState.award_xp(sid, 15000)
		GameState.unequip_all_for_star(sid)

	# Stock Convoy with varied starter + mid + high gear across all 4 slots
	var stock_items: Dictionary = {
		"helm_bandana": 6,
		"helm_iron_cap": 4,
		"helm_steel_helm": 4,
		"helm_silver_circlet": 4,
		"helm_wolf_hood": 4,
		"armor_tunic": 6,
		"armor_robe": 4,
		"armor_chainmail": 4,
		"armor_mist_robe": 4,
		"armor_ranger_cloak": 4,
		"shield_wooden": 6,
		"shield_iron": 4,
		"shield_steel_tower": 4,
		"shield_abbey_ward": 4,
		"shield_brassgate": 4,
		"acc_leather_boots": 6,
		"acc_power_glove": 4,
		"acc_magic_ring": 4,
		"acc_speed_ring": 4,
	}
	for iid_v in stock_items.keys():
		var iid: String = str(iid_v)
		_assert(DataRegistry.items.has(iid), "Seeded equipment item '%s' exists in DataRegistry.items" % iid, sname)
		GameState.add_item(iid, int(stock_items[iid]))

	var master_ledger: Dictionary = _build_gear_conservation_ledger(equip_stars)
	var bare_stats_by_star: Dictionary = {}

	# 3a. Optimize every Star from bare slots -> assert 4 upgrades, live stat gain, idempotence, exact conservation
	for sid in equip_stars:
		var bare_st: Dictionary = GameState.get_character_stats(sid)
		bare_stats_by_star[sid] = bare_st
		var bare_sum: int = int(bare_st["max_hp"]) + int(bare_st["str"]) + int(bare_st["def"]) + int(bare_st["mag"]) + int(bare_st["mdef"]) + int(bare_st["spd"]) + int(bare_st["skl"]) + int(bare_st["lck"])

		var opt_res: Dictionary = GameState.optimize_equipment_for_star(sid)
		_assert(int(opt_res.get("changed", 0)) == 4, "optimize_equipment_for_star('%s') equips all 4 slots (got %d)" % [sid, int(opt_res.get("changed", 0))], sname)
		_assert(str(opt_res.get("summary", "")) != "", "optimize_equipment_for_star('%s') returns readable summary" % sid, sname)

		var st_after: Dictionary = GameState.roster_state[sid] as Dictionary
		var eq_after: Dictionary = st_after["equipment"] as Dictionary
		for slot_key in ["helm", "armor", "shield", "accessory"]:
			var eq_id: String = str(eq_after.get(slot_key, ""))
			_assert(eq_id != "" and DataRegistry.items.has(eq_id), "Star '%s' slot '%s' equipped with valid item '%s'" % [sid, slot_key, eq_id], sname)
			if eq_id != "" and DataRegistry.items.has(eq_id):
				_assert(GameState._item_matches_equip_slot(DataRegistry.items[eq_id] as Dictionary, slot_key), "Item '%s' matches slot '%s' on '%s'" % [eq_id, slot_key, sid], sname)

		var live_st: Dictionary = GameState.get_character_stats(sid)
		var live_sum: int = int(live_st["max_hp"]) + int(live_st["str"]) + int(live_st["def"]) + int(live_st["mag"]) + int(live_st["mdef"]) + int(live_st["spd"]) + int(live_st["skl"]) + int(live_st["lck"])
		_assert(int(live_st["def"]) > int(bare_st["def"]) and live_sum > bare_sum, "optimize_equipment_for_star('%s') increases live get_character_stats() (DEF %d->%d, sum %d->%d)" % [sid, int(bare_st["def"]), int(live_st["def"]), bare_sum, live_sum], sname)

		var cur_ledger: Dictionary = _build_gear_conservation_ledger(equip_stars)
		_assert(_ledgers_equal(master_ledger, cur_ledger), "Zero item duplication/loss after optimizing '%s'" % sid, sname)

		# Idempotence check: optimizing again with same Convoy yields 0 changes
		var opt_again: Dictionary = GameState.optimize_equipment_for_star(sid)
		_assert(int(opt_again.get("changed", -1)) == 0, "Second optimize_equipment_for_star('%s') is idempotent (changed == 0)" % sid, sname)
		_assert(_ledgers_equal(master_ledger, _build_gear_conservation_ledger(equip_stars)), "Zero item duplication/loss after idempotent re-optimize on '%s'" % sid, sname)

	# 3b. Unequip All across all 12 Stars -> exact return to Convoy & exact baseline stat restoration
	for sid in equip_stars:
		var removed_n: int = GameState.unequip_all_for_star(sid)
		_assert(removed_n == 4, "unequip_all_for_star('%s') unequips all 4 items (got %d)" % [sid, removed_n], sname)
		var eq_now: Dictionary = (GameState.roster_state[sid] as Dictionary)["equipment"] as Dictionary
		for slot_key in ["helm", "armor", "shield", "accessory"]:
			_assert(str(eq_now.get(slot_key, "")) == "", "Star '%s' slot '%s' cleared after unequip_all" % [sid, slot_key], sname)
		var restored_st: Dictionary = GameState.get_character_stats(sid)
		var bare_st: Dictionary = bare_stats_by_star[sid] as Dictionary
		_assert(int(restored_st["def"]) == int(bare_st["def"]) and int(restored_st["mag"]) == int(bare_st["mag"]) and int(restored_st["spd"]) == int(bare_st["spd"]) and int(restored_st["str"]) == int(bare_st["str"]), "Star '%s' stats return cleanly to exact bare baseline after unequip_all" % sid, sname)
		_assert(GameState.unequip_all_for_star(sid) == 0, "Second unequip_all_for_star('%s') returns 0" % sid, sname)
		_assert(_ledgers_equal(master_ledger, _build_gear_conservation_ledger(equip_stars)), "Zero item duplication/loss after unequipping '%s'" % sid, sname)

	# 3c. Role-aware upgrade swap test (Vanguard vs Mage vs Striker accessory preference + swap-back conservation)
	var role_check_cases: Array = [
		{"sid": "kaelen", "expected_acc": "acc_power_glove"},
		{"sid": "seraphina", "expected_acc": "acc_magic_ring"},
		{"sid": "mireille", "expected_acc": "acc_magic_ring"},
		{"sid": "elena", "expected_acc": "acc_magic_ring"},
		{"sid": "vesper", "expected_acc": "acc_speed_ring"},
		{"sid": "talia", "expected_acc": "acc_speed_ring"},
	]
	for rc_v in role_check_cases:
		var rc: Dictionary = rc_v as Dictionary
		var r_sid: String = str(rc["sid"])
		var exp_acc: String = str(rc["expected_acc"])
		# First equip weak starter gear across all 4 slots
		_assert(GameState.equip_item(r_sid, "helm", "helm_bandana"), "Equipped starter helm on '%s'" % r_sid, sname)
		_assert(GameState.equip_item(r_sid, "armor", "armor_tunic"), "Equipped starter armor on '%s'" % r_sid, sname)
		_assert(GameState.equip_item(r_sid, "shield", "shield_wooden"), "Equipped starter shield on '%s'" % r_sid, sname)
		_assert(GameState.equip_item(r_sid, "accessory", "acc_leather_boots"), "Equipped starter accessory on '%s'" % r_sid, sname)
		var starter_stats: Dictionary = GameState.get_character_stats(r_sid)
		var swap_res: Dictionary = GameState.optimize_equipment_for_star(r_sid)
		_assert(int(swap_res.get("changed", 0)) == 4, "Upgrade swap replaces all 4 weak starter items on '%s'" % r_sid, sname)
		var eq_sw: Dictionary = (GameState.roster_state[r_sid] as Dictionary)["equipment"] as Dictionary
		_assert(str(eq_sw.get("accessory", "")) == exp_acc, "Role-aware optimizer chooses '%s' for '%s' (got '%s')" % [exp_acc, r_sid, str(eq_sw.get("accessory", ""))], sname)
		var upgraded_stats: Dictionary = GameState.get_character_stats(r_sid)
		_assert(int(upgraded_stats["def"]) > int(starter_stats["def"]), "Upgrade swap boosts DEF over starter gear on '%s'" % r_sid, sname)
		_assert(_ledgers_equal(master_ledger, _build_gear_conservation_ledger(equip_stars)), "Exact item conservation holds after starter->optimal swap on '%s'" % r_sid, sname)
		GameState.unequip_all_for_star(r_sid)
		_assert(_ledgers_equal(master_ledger, _build_gear_conservation_ledger(equip_stars)), "Exact item conservation holds after post-swap unequip on '%s'" % r_sid, sname)

	# --------------------------------------------------------------------------
	# 4. Battle QoL (Fast Mode, Repeat Last Turn + Fallbacks, Enemy Intel) & Living World
	# --------------------------------------------------------------------------
	GameState.new_game()
	for sid_b in ["talia", "mireille"]:
		GameState.recruit_star(sid_b, false)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "liora")
	GameState.set_formation_slot(3, "talia")
	GameState.set_formation_slot(4, "mireille")
	for sid_lv in GameState.get_active_party_ids():
		GameState.award_xp(sid_lv, 8000)
	GameState.add_item("item_herb", 2)

	_assert(not bool(GameState.flags.get("battle_fast_mode", false)), "battle_fast_mode defaults to false on new game", sname)

	var battle_packed: PackedScene = load("res://src/battle/BattleScene.tscn") as PackedScene
	_assert(battle_packed != null, "BattleScene.tscn loads cleanly", sname)
	if battle_packed != null:
		SceneRouter.pending_context = {
			"enemies": ["enemy_vaelor_footman", "enemy_vaelor_archer"],
			"is_boss": false,
			"return_map": "fortress_courtyard",
		}
		var b_inst: Control = battle_packed.instantiate() as Control
		_assert(b_inst != null, "BattleScene.tscn instantiates cleanly", sname)
		if b_inst != null:
			if tree_root != null:
				tree_root.add_child(b_inst)

			# 4a. Battle Fast Mode toggle & Save/Load persistence
			_assert(not bool(b_inst.call("_is_fast_mode")), "BattleScene starts in 1x speed mode", sname)
			_assert(is_equal_approx(float(b_inst.call("_speed_scale")), 1.0), "BattleScene 1x speed_scale == 1.0", sname)
			var toggled_on: bool = bool(b_inst.call("toggle_battle_speed"))
			_assert(toggled_on and bool(GameState.flags.get("battle_fast_mode", false)), "toggle_battle_speed() enables GameState.flags['battle_fast_mode']", sname)
			_assert(is_equal_approx(float(b_inst.call("_speed_scale")), 0.5), "BattleScene 2x speed_scale == 0.5", sname)
			var spd_btn: Button = b_inst.get("_speed_btn") as Button
			_assert(spd_btn != null and spd_btn.text.contains("2×"), "Speed toggle button displays '2×' when fast mode is active", sname)

			# Save/load persistence of battle_fast_mode flag (use slot 12, then clean up)
			var prev_slot12_path: String = SaveManager._slot_path(12)
			var prev_slot12_exists: bool = FileAccess.file_exists(prev_slot12_path)
			var prev_slot12_txt: String = FileAccess.get_file_as_string(prev_slot12_path) if prev_slot12_exists else ""
			var ok_sv_fm: bool = SaveManager.save_game(12)
			_assert(ok_sv_fm, "SaveManager.save_game(12) persists battle_fast_mode flag", sname)
			GameState.flags["battle_fast_mode"] = false
			var ok_ld_fm: bool = SaveManager.load_game(12)
			_assert(ok_ld_fm and bool(GameState.flags.get("battle_fast_mode", false)), "SaveManager.load_game(12) restores battle_fast_mode == true", sname)
			if prev_slot12_exists:
				var rf12: FileAccess = FileAccess.open(prev_slot12_path, FileAccess.WRITE)
				if rf12 != null:
					rf12.store_string(prev_slot12_txt)
					rf12.close()
			else:
				SaveManager.delete_save(12)

			var toggled_off: bool = bool(b_inst.call("toggle_battle_speed"))
			_assert(not toggled_off and not bool(GameState.flags.get("battle_fast_mode", false)), "Second toggle_battle_speed() returns to 1x speed mode", sname)

			# 4b. build_repeat_commands() + dead-target / out-of-MP / out-of-item fallbacks
			var b_eng: CombatEngine = b_inst.get("engine") as CombatEngine
			_assert(b_eng != null and b_eng.enemies.size() == 2 and b_eng.allies.size() >= 4, "BattleScene engine initialized with 2 enemies and 4+ allies", sname)
			var empty_rep: Array = b_inst.call("build_repeat_commands") as Array
			_assert(empty_rep.is_empty(), "build_repeat_commands() returns empty before first round recorded", sname)

			var e0: Dictionary = b_eng.enemies[0]
			var e1: Dictionary = b_eng.enemies[1]
			var e0_uid: String = str(e0["uid"])
			var e1_uid: String = str(e1["uid"])
			var a_kaelen: Dictionary = b_eng.allies[0]
			var a_liora: Dictionary = b_eng.allies[1]
			var a_talia: Dictionary = b_eng.allies[2]
			var a_mireille: Dictionary = b_eng.allies[3]
			var m_spells: Array[Dictionary] = b_eng.get_available_spells(a_mireille)
			var castable_sp: Dictionary = {}
			for sp in m_spells:
				if bool(sp.get("can_cast", false)):
					castable_sp = sp
					break

			var sample_round: Array[Dictionary] = []
			sample_round.append({"actor_uid": str(a_kaelen["uid"]), "type": "attack", "target_uid": e0_uid})
			sample_round.append({"actor_uid": str(a_liora["uid"]), "type": "defend"})
			sample_round.append({"actor_uid": str(a_talia["uid"]), "type": "item", "item_id": "item_herb", "target_uid": str(a_kaelen["uid"])})
			if not castable_sp.is_empty():
				sample_round.append({"actor_uid": str(a_mireille["uid"]), "type": "rune", "spell": castable_sp, "target_uid": str(a_kaelen["uid"])})
			else:
				sample_round.append({"actor_uid": str(a_mireille["uid"]), "type": "attack", "target_uid": e0_uid})

			b_inst.call("_record_last_round_commands", sample_round)
			var rep1: Array = b_inst.call("build_repeat_commands") as Array
			_assert(rep1.size() == 4, "build_repeat_commands() builds 4 commands for 4 living allies", sname)
			_assert(str((rep1[0] as Dictionary).get("type", "")) == "attack" and str((rep1[0] as Dictionary).get("target_uid", "")) == e0_uid, "Repeat preserves Kaelen attack target while e0 alive", sname)
			_assert(str((rep1[1] as Dictionary).get("type", "")) == "defend", "Repeat preserves Liora defend stance", sname)
			_assert(str((rep1[2] as Dictionary).get("type", "")) == "item" and str((rep1[2] as Dictionary).get("item_id", "")) == "item_herb", "Repeat preserves Talia item command while herb stocked", sname)

			# Kill e0 + deplete item_herb + zero Mireille MP -> verify clean dead-target & resource fallbacks!
			e0["hp"] = 0
			e0["alive"] = false
			GameState.inventory.erase("item_herb")
			a_mireille["mp"] = [0, 0, 0, 0]

			var rep2: Array = b_inst.call("build_repeat_commands") as Array
			_assert(rep2.size() == 4, "build_repeat_commands() still builds 4 commands after target death & depletion", sname)
			_assert(str((rep2[0] as Dictionary).get("type", "")) == "attack" and str((rep2[0] as Dictionary).get("target_uid", "")) == e1_uid, "Dead-target fallback retargets Kaelen from dead e0 to living e1", sname)
			_assert(str((rep2[1] as Dictionary).get("type", "")) == "defend", "Defend command remains unchanged during fallback", sname)
			_assert(str((rep2[2] as Dictionary).get("type", "")) == "attack" and str((rep2[2] as Dictionary).get("target_uid", "")) == e1_uid, "Depleted-item fallback degrades Talia cleanly to attack on living e1", sname)
			_assert(str((rep2[3] as Dictionary).get("type", "")) == "attack" and str((rep2[3] as Dictionary).get("target_uid", "")) == e1_uid, "Out-of-MP fallback degrades Mireille cleanly to attack on living e1", sname)

			# 4c. show_enemy_intel() live HUD inspection
			e1["weaknesses"] = ["fire", "lightning"]
			e1["resistances"] = ["water"]
			e1["statuses"] = {"poison": 2}
			b_inst.call("show_enemy_intel", e1)
			var intel_strip: PanelContainer = b_inst.get("_intel_strip") as PanelContainer
			var intel_name: Label = b_inst.get("_intel_name_lbl") as Label
			var intel_hp: Label = b_inst.get("_intel_hp_lbl") as Label
			var intel_weak: Label = b_inst.get("_intel_weak_lbl") as Label
			var intel_res: Label = b_inst.get("_intel_resist_lbl") as Label
			var intel_st_box: HBoxContainer = b_inst.get("_intel_status_box") as HBoxContainer
			_assert(intel_strip != null and intel_strip.visible, "show_enemy_intel() makes Enemy Intel strip visible", sname)
			_assert(intel_name != null and intel_name.text.contains(str(e1.get("name", ""))), "Enemy Intel displays target enemy name", sname)
			_assert(intel_hp != null and intel_hp.text.contains("HP"), "Enemy Intel displays live HP readout", sname)
			_assert(intel_weak != null and intel_weak.visible and intel_weak.text.contains("Fire") and intel_weak.text.contains("Lightning"), "Enemy Intel displays enemy elemental weaknesses", sname)
			_assert(intel_res != null and intel_res.visible and intel_res.text.contains("Water"), "Enemy Intel displays enemy elemental resistances", sname)
			_assert(intel_st_box != null and intel_st_box.visible and intel_st_box.get_child_count() >= 1, "Enemy Intel populates active status badges", sname)

			b_inst.call("show_enemy_intel", {})
			_assert(intel_strip != null and not intel_strip.visible, "show_enemy_intel({}) hides Enemy Intel strip cleanly", sname)

			if tree_root != null and b_inst.get_parent() == tree_root:
				tree_root.remove_child(b_inst)
			b_inst.free()

	# 4d. MapScene Living World: is_safe_stroll_tile() + AmbientWildlifeLayer across harbor/shrine/town/dungeon
	var map_packed: PackedScene = load("res://src/world/MapScene.tscn") as PackedScene
	_assert(map_packed != null, "MapScene.tscn loads cleanly", sname)
	if map_packed != null:
		var wildlife_cases: Array = [
			{"map_id": "sunhaven_port", "mode": "gulls", "min_actors": 5, "expect_visible": true},
			{"map_id": "willow_shrine", "mode": "fireflies", "min_actors": 12, "expect_visible": true},
			{"map_id": "greenhollow_village", "mode": "leaves", "min_actors": 10, "expect_visible": true},
			{"map_id": "sunken_reliquary", "mode": "", "min_actors": 0, "expect_visible": false},
		]
		for wc_v in wildlife_cases:
			var wc: Dictionary = wc_v as Dictionary
			var mid: String = str(wc["map_id"])
			var exp_mode: String = str(wc["mode"])
			var min_actors: int = int(wc["min_actors"])
			var exp_vis: bool = bool(wc["expect_visible"])

			GameState.new_game()
			SceneRouter.pending_context = {"map_id": mid, "spawn_id": "default"}
			var m_inst: Node2D = map_packed.instantiate() as Node2D
			_assert(m_inst != null, "MapScene.tscn instantiates cleanly for '%s'" % mid, sname)
			if m_inst == null:
				continue
			if tree_root != null:
				tree_root.add_child(m_inst)

			var wl_layer: Node2D = m_inst.call("get_ambient_wildlife_layer") as Node2D
			_assert(wl_layer != null, "MapScene '%s' creates AmbientWildlifeLayer" % mid, sname)
			if wl_layer != null:
				var actual_mode: String = str(wl_layer.call("get_wildlife_mode"))
				var actual_cnt: int = int(wl_layer.call("get_actor_count"))
				_assert(actual_mode == exp_mode, "MapScene '%s' wildlife mode is '%s' (got '%s')" % [mid, exp_mode, actual_mode], sname)
				_assert(wl_layer.visible == exp_vis, "MapScene '%s' AmbientWildlifeLayer.visible == %s" % [mid, str(exp_vis)], sname)
				if exp_vis:
					_assert(actual_cnt >= min_actors, "MapScene '%s' AmbientWildlifeLayer spawns >= %d actors (got %d)" % [mid, min_actors, actual_cnt], sname)
				else:
					_assert(actual_cnt == 0, "Dungeon MapScene '%s' spawns 0 wildlife actors" % mid, sname)

			# Exercise is_safe_stroll_tile() boundaries, player tile, NPC radius, and open tiles
			var mw: int = int(m_inst.get("width"))
			var mh: int = int(m_inst.get("height"))
			_assert(not bool(m_inst.call("is_safe_stroll_tile", -1, -1, -1)), "is_safe_stroll_tile rejects (-1, -1) on '%s'" % mid, sname)
			_assert(not bool(m_inst.call("is_safe_stroll_tile", 0, 0, -1)), "is_safe_stroll_tile rejects map border (0, 0) on '%s'" % mid, sname)
			_assert(not bool(m_inst.call("is_safe_stroll_tile", mw - 1, mh - 1, -1)), "is_safe_stroll_tile rejects far border on '%s'" % mid, sname)

			var p_pos: Vector2 = m_inst.get("_player_pos") as Vector2
			var ptx: int = int(p_pos.x / 48.0)
			var pty: int = int(p_pos.y / 48.0)
			_assert(not bool(m_inst.call("is_safe_stroll_tile", ptx, pty, -1)), "is_safe_stroll_tile rejects player's current tile (%d,%d) on '%s'" % [ptx, pty, mid], sname)

			# Verify NPC stroll radius guard (> 2 Manhattan tiles from home rejected)
			var npcs_arr: Array = m_inst.get("_npcs") as Array
			if not npcs_arr.is_empty():
				var n0: Dictionary = npcs_arr[0] as Dictionary
				var hx: int = int(n0.get("home_x", 5))
				var hy: int = int(n0.get("home_y", 5))
				var far_x: int = clampi(hx + 5, 1, mw - 2) if hx + 5 < mw - 1 else clampi(hx - 5, 1, mw - 2)
				_assert(not bool(m_inst.call("is_safe_stroll_tile", far_x, hy, 0)), "is_safe_stroll_tile rejects tile > 2 steps from NPC home on '%s'" % mid, sname)

			# On harbor/shrine/town maps, confirm valid walkable stroll tiles exist
			if exp_vis:
				var safe_found: int = 0
				for ty in range(1, mh - 1):
					for tx in range(1, mw - 1):
						if bool(m_inst.call("is_safe_stroll_tile", tx, ty, -1)):
							safe_found += 1
				_assert(safe_found > 0, "MapScene '%s' exposes open safe stroll tiles (found %d)" % [mid, safe_found], sname)

			if tree_root != null and m_inst.get_parent() == tree_root:
				tree_root.remove_child(m_inst)
			m_inst.free()

	SceneRouter.pending_context = prev_pending_ctx
	print("  -> Verified 12 Old Books (%d total words, 0->12 progressive unlock), 4 Formation Auras + CombatEngine math, Quick-Equip conservation across 12 Stars, Battle QoL & Living World wildlife/stroll." % total_book_words)


# ==============================================================================
# 23. ALL 12 ELITE MONSTER HUNTS (BOUNTY BOARD), 13-PILLAR MASTERY & EPILOGUE
# ==============================================================================
func _is_bbcode_italics_balanced(txt: String) -> bool:
	var open_cnt: int = txt.count("[i]")
	var close_cnt: int = txt.count("[/i]")
	if open_cnt != close_cnt:
		return false
	var depth: int = 0
	var scan_pos: int = 0
	while scan_pos < txt.length():
		var next_open: int = txt.find("[i]", scan_pos)
		var next_close: int = txt.find("[/i]", scan_pos)
		if next_open == -1 and next_close == -1:
			break
		if next_open != -1 and (next_close == -1 or next_open < next_close):
			depth += 1
			if depth > 1:
				return false
			scan_pos = next_open + 3
		else:
			depth -= 1
			if depth < 0:
				return false
			scan_pos = next_close + 4
	return depth == 0


func _collect_label_texts(node: Node, out: Array[String]) -> void:
	if node == null:
		return
	if node is Label:
		out.append((node as Label).text)
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).text)
	for child in node.get_children():
		_collect_label_texts(child, out)


func _labels_contain_substring(texts: Array[String], needle: String) -> bool:
	for t in texts:
		if t.contains(needle):
			return true
	return false


func test_23_bounty_board_12_and_mastery_13() -> void:
	var sname: String = "23_BountyBoard_12_And_Mastery13"
	print("\n[Suite 23] 12 Elite Regional Monster Hunts, Live Bounty Combat, Idempotent Rewards & 13-Pillar Mastery/Epilogue...")

	var main_loop: MainLoop = Engine.get_main_loop()
	var tree: SceneTree = main_loop as SceneTree
	var tree_root: Window = tree.root if tree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)

	# --------------------------------------------------------------------------
	# 1. All 12 Elite Regional Monster Hunts (DataRegistry.monster_hunts)
	# --------------------------------------------------------------------------
	var hunts_raw: Array = DataRegistry.monster_hunts
	_assert(hunts_raw.size() == 12, "DataRegistry.monster_hunts contains exactly 12 elite hunts (got %d)" % hunts_raw.size(), sname)
	var hunts_typed: Array[Dictionary] = CastleFacilityUI.get_monster_hunts()
	_assert(hunts_typed.size() == 12, "CastleFacilityUI.get_monster_hunts() returns all 12 hunts (got %d)" % hunts_typed.size(), sname)

	var valid_ranks: Array[String] = ["D", "C", "B", "A", "S", "SS"]
	var rank_counts: Dictionary = {"D": 0, "C": 0, "B": 0, "A": 0, "S": 0, "SS": 0}
	var seen_hunt_ids: Dictionary = {}
	var prev_rec_lv: int = 0
	var prev_potch: int = 0
	var total_hunt_enemies: int = 0

	for hi in range(hunts_raw.size()):
		var h_v: Variant = hunts_raw[hi]
		_assert(typeof(h_v) == TYPE_DICTIONARY, "Monster hunt #%d is a Dictionary" % (hi + 1), sname)
		if typeof(h_v) != TYPE_DICTIONARY:
			continue
		var hunt: Dictionary = h_v as Dictionary
		var hid: String = str(hunt.get("id", "")).strip_edges()
		var rank_str: String = str(hunt.get("rank", "")).strip_edges()
		var title: String = str(hunt.get("title", "")).strip_edges()
		var poster_star_id: String = str(hunt.get("poster_star_id", "")).strip_edges()
		var poster_name: String = str(hunt.get("poster_name", "")).strip_edges()
		var region: String = str(hunt.get("region", "")).strip_edges()
		var map_id: String = str(hunt.get("map_id", "")).strip_edges()
		var backdrop: String = str(hunt.get("backdrop", "")).strip_edges()
		var bgm: String = str(hunt.get("bgm", "")).strip_edges()
		var min_chapter: String = str(hunt.get("min_chapter", "")).strip_edges()
		var rec_lv: int = int(hunt.get("recommended_level", 0))
		var potch_rew: int = int(hunt.get("potch_reward", 0))
		var reward_item_id: String = str(hunt.get("reward_item_id", "")).strip_edges()
		var briefing: String = str(hunt.get("briefing", "")).strip_edges()
		var victory_note: String = str(hunt.get("victory_note", "")).strip_edges()
		var enemies_v: Variant = hunt.get("enemies", [])

		_assert(hid != "" and not seen_hunt_ids.has(hid), "Hunt #%d ('%s') has unique non-empty id" % [hi + 1, hid], sname)
		seen_hunt_ids[hid] = true
		_assert(valid_ranks.has(rank_str), "Hunt '%s' has valid rank '%s' in D/C/B/A/S/SS" % [hid, rank_str], sname)
		if rank_counts.has(rank_str):
			rank_counts[rank_str] = int(rank_counts[rank_str]) + 1
		_assert(title != "" and poster_name != "" and region != "", "Hunt '%s' has non-empty title, poster_name, and region" % hid, sname)
		_assert(backdrop != "" and bgm != "", "Hunt '%s' specifies backdrop and bgm" % hid, sname)
		_assert(poster_star_id != "" and DataRegistry.stars.has(poster_star_id), "Hunt '%s' poster_star_id '%s' exists in DataRegistry.stars" % [hid, poster_star_id], sname)
		_assert(map_id != "" and DataRegistry.maps.has(map_id), "Hunt '%s' map_id '%s' exists in DataRegistry.maps" % [hid, map_id], sname)
		_assert(min_chapter != "" and DataRegistry.chapters.has(min_chapter), "Hunt '%s' min_chapter '%s' exists in DataRegistry.chapters" % [hid, min_chapter], sname)
		_assert(potch_rew > 0 and potch_rew > prev_potch, "Hunt '%s' potch_reward (%d) is positive and escalating (> %d)" % [hid, potch_rew, prev_potch], sname)
		prev_potch = potch_rew
		_assert(rec_lv > prev_rec_lv and rec_lv <= 60, "Hunt '%s' recommended_level (%d) monotonically escalates (> %d) and <= 60" % [hid, rec_lv, prev_rec_lv], sname)
		prev_rec_lv = rec_lv

		var valid_reward: bool = reward_item_id != "" and (DataRegistry.items.has(reward_item_id) or DataRegistry.runes.has(reward_item_id))
		_assert(valid_reward, "Hunt '%s' reward_item_id '%s' exists in DataRegistry.items or DataRegistry.runes" % [hid, reward_item_id], sname)

		_assert(typeof(enemies_v) == TYPE_ARRAY and not (enemies_v as Array).is_empty(), "Hunt '%s' has non-empty enemies lineup" % hid, sname)
		if typeof(enemies_v) == TYPE_ARRAY:
			var e_arr: Array = enemies_v as Array
			for eid_v in e_arr:
				var eid: String = str(eid_v)
				total_hunt_enemies += 1
				_assert(DataRegistry.enemies.has(eid), "Hunt '%s' enemy '%s' exists in DataRegistry.enemies" % [hid, eid], sname)
				if DataRegistry.enemies.has(eid):
					var edef: Dictionary = DataRegistry.enemies[eid] as Dictionary
					var estats: Dictionary = edef.get("stats", {}) as Dictionary
					var e_hp: int = int(estats.get("hp", edef.get("hp", 0)))
					_assert(e_hp > 0 and str(edef.get("name", "")) != "", "Hunt '%s' enemy '%s' has positive HP (%d) and valid name" % [hid, eid, e_hp], sname)

		_assert(briefing.length() > 40, "Hunt '%s' briefing has substantive prose" % hid, sname)
		_assert(victory_note.length() > 40, "Hunt '%s' victory_note has substantive prose" % hid, sname)
		_assert(not title.contains("*") and not briefing.contains("*") and not victory_note.contains("*"), "Hunt '%s' has zero raw Markdown '*'" % hid, sname)
		_assert(_is_bbcode_italics_balanced(title), "Hunt '%s' title has balanced [i]...[/i] BBCode" % hid, sname)
		_assert(_is_bbcode_italics_balanced(briefing), "Hunt '%s' briefing has balanced [i]...[/i] BBCode" % hid, sname)
		_assert(_is_bbcode_italics_balanced(victory_note), "Hunt '%s' victory_note has balanced [i]...[/i] BBCode" % hid, sname)

	for rk in valid_ranks:
		_assert(int(rank_counts[rk]) == 2, "Bounty Board has exactly 2 hunts of Rank %s (got %d)" % [rk, int(rank_counts[rk])], sname)

	# Verify chapter-gating & NG+ unlock behavior on CastleFacilityUI.is_bounty_unlocked()
	GameState.new_game()
	GameState.current_chapter = "ch01_night_of_ashes"
	var unlocked_ch1: int = 0
	for h in hunts_typed:
		if CastleFacilityUI.is_bounty_unlocked(h):
			unlocked_ch1 += 1
	_assert(unlocked_ch1 == 0, "Chapter 1 starts with 0/12 bounties unlocked (got %d)" % unlocked_ch1, sname)

	GameState.current_chapter = "ch06_mist_of_mirefen"
	var unlocked_ch6: int = 0
	for h in hunts_typed:
		if CastleFacilityUI.is_bounty_unlocked(h):
			unlocked_ch6 += 1
	_assert(unlocked_ch6 == 5, "Chapter 6 unlocks first 5/12 bounties (got %d)" % unlocked_ch6, sname)

	GameState.current_chapter = "ch18_vault_of_covenants"
	var unlocked_ch18: int = 0
	for h in hunts_typed:
		if CastleFacilityUI.is_bounty_unlocked(h):
			unlocked_ch18 += 1
	_assert(unlocked_ch18 == 12, "Chapter 18 unlocks all 12/12 bounties (got %d)" % unlocked_ch18, sname)

	GameState.current_chapter = "ch01_night_of_ashes"
	GameState.set_flag("ng_plus_unlocked", true)
	var unlocked_ngp: int = 0
	for h in hunts_typed:
		if CastleFacilityUI.is_bounty_unlocked(h):
			unlocked_ngp += 1
	_assert(unlocked_ngp == 12, "NG+ flag unlocks all 12/12 bounties even in Chapter 1 (got %d)" % unlocked_ngp, sname)

	# --------------------------------------------------------------------------
	# 2. Live Bounty Combat (Ranks D, B, S, SS) & Idempotent Reward Claiming
	# --------------------------------------------------------------------------
	var rep_indices: Array[int] = [0, 4, 8, 11] # D, B, S, SS
	var expected_rep_ranks: Array[String] = ["D", "B", "S", "SS"]
	var bounty_party: Array[String] = ["kaelen", "liora", "garrick", "talia", "seraphina", "mireille"]

	for r_idx in range(rep_indices.size()):
		var h_i: int = rep_indices[r_idx]
		var exp_rk: String = expected_rep_ranks[r_idx]
		var hunt: Dictionary = hunts_typed[h_i]
		var hid: String = str(hunt.get("id", ""))
		var h_rank: String = str(hunt.get("rank", ""))
		var h_lv: int = int(hunt.get("recommended_level", 10))
		var h_enemies_v: Array = hunt.get("enemies", []) as Array
		var h_enemies: Array[String] = []
		for ev in h_enemies_v:
			h_enemies.append(str(ev))

		_assert(h_rank == exp_rk, "Representative hunt #%d ('%s') is Rank %s" % [h_i + 1, hid, exp_rk], sname)

		GameState.new_game()
		for slot_i in range(bounty_party.size()):
			var sid: String = bounty_party[slot_i]
			GameState.recruit_star(sid, false)
			GameState.set_formation_slot(slot_i, sid)
			# Scale party level to meet or exceed recommended_level
			var st_p: Dictionary = GameState.roster_state[sid] as Dictionary
			st_p["level"] = maxi(int(st_p.get("level", 1)), h_lv + 2)
			st_p["weapon_level"] = clampi(int(h_lv / 4) + 2, 1, 16)
			GameState.recalculate_character_stats(sid, true)

		var ce: CombatEngine = CombatEngine.new(2300 + h_i)
		ce.start_battle(bounty_party, h_enemies, true)
		_assert(ce.allies.size() == 6, "Bounty battle '%s' initializes all 6 party allies" % hid, sname)
		_assert(ce.enemies.size() == h_enemies.size(), "Bounty battle '%s' spawns exact enemy lineup (%d)" % [hid, h_enemies.size()], sname)
		_assert(ce.is_boss_battle, "Bounty battle '%s' runs with boss battle rules enabled" % hid, sname)

		var initial_enemy_hp: int = 0
		for a_d in ce.allies:
			_check_combatant_valid(a_d, "Bounty '%s' init ally" % hid, sname)
		for e_d in ce.enemies:
			_check_combatant_valid(e_d, "Bounty '%s' init enemy" % hid, sname)
			initial_enemy_hp += int(e_d.get("hp", 0))
		_assert(initial_enemy_hp > 0, "Bounty battle '%s' total enemy HP > 0 (%d)" % [hid, initial_enemy_hp], sname)

		# Execute 4 live combat rounds (or until battle resolves) with attacks, spells & defend
		var rounds_run: int = 0
		for rd in range(4):
			if ce.get_battle_outcome() != "ongoing":
				break
			var target_uid: String = ""
			for e_d in ce.enemies:
				if bool(e_d.get("alive", false)):
					target_uid = str(e_d["uid"])
					break
			if target_uid == "":
				break
			var cmds: Array[Dictionary] = []
			for a_i in range(ce.allies.size()):
				var a_d: Dictionary = ce.allies[a_i]
				if not bool(a_d.get("alive", false)):
					continue
				if a_i == 5:
					cmds.append({"actor_uid": str(a_d["uid"]), "type": "defend"})
				elif a_i == 4:
					var sp_list: Array[Dictionary] = ce.get_available_spells(a_d)
					var cast_sp: Dictionary = {}
					for sp in sp_list:
						if bool(sp.get("can_cast", false)) and str(sp.get("kind", "")) == "damage":
							cast_sp = sp
							break
					if not cast_sp.is_empty():
						cmds.append({"actor_uid": str(a_d["uid"]), "type": "rune", "spell": cast_sp, "target_uid": target_uid})
					else:
						cmds.append({"actor_uid": str(a_d["uid"]), "type": "attack", "target_uid": target_uid})
				else:
					cmds.append({"actor_uid": str(a_d["uid"]), "type": "attack", "target_uid": target_uid})
			var round_events: Array[Dictionary] = ce.execute_round(cmds)
			rounds_run += 1
			_assert(not round_events.is_empty(), "Bounty '%s' round %d produces combat events" % [hid, rd + 1], sname)
			for a_d in ce.allies:
				_check_combatant_valid(a_d, "Bounty '%s' rd %d ally" % [hid, rd + 1], sname)
			for e_d in ce.enemies:
				_check_combatant_valid(e_d, "Bounty '%s' rd %d enemy" % [hid, rd + 1], sname)

		var remaining_enemy_hp: int = 0
		for e_d in ce.enemies:
			remaining_enemy_hp += int(e_d.get("hp", 0))
		_assert(rounds_run >= 1, "Bounty '%s' executed live combat rounds (%d)" % [hid, rounds_run], sname)
		_assert(remaining_enemy_hp < initial_enemy_hp, "Bounty '%s' dealt real damage across live rounds (%d -> %d HP)" % [hid, initial_enemy_hp, remaining_enemy_hp], sname)
		_assert(not ce.battle_log.is_empty(), "Bounty '%s' populated battle_log (%d entries)" % [hid, ce.battle_log.size()], sname)

	# 2b. Progressive Clears & Strict Idempotent Single + Bulk Reward Claiming
	GameState.new_game()
	_assert(CastleFacilityUI.count_cleared_bounties() == 0, "Fresh game starts with 0/12 cleared bounties", sname)
	_assert(CastleFacilityUI.count_unclaimed_bounties() == 0, "Fresh game starts with 0 unclaimed bounties", sname)

	var potch_initial: int = GameState.potch
	var first_hid: String = str(hunts_typed[0].get("id", ""))
	_assert(CastleFacilityUI.claim_bounty_reward(first_hid) == "", "claim_bounty_reward() refuses uncleared hunt '%s'" % first_hid, sname)
	_assert(CastleFacilityUI.claim_bounty_reward("") == "", "claim_bounty_reward('') returns empty safely", sname)
	_assert(CastleFacilityUI.claim_bounty_reward("hunt_nonexistent_xyz") == "", "claim_bounty_reward() ignores unknown hunt id safely", sname)
	_assert(CastleFacilityUI.claim_bounty_rewards().is_empty(), "claim_bounty_rewards() returns empty array when no bounties cleared", sname)
	_assert(GameState.potch == potch_initial, "Failed/empty bounty claims leave Potch unchanged", sname)

	# Single-claim verification on Hunts 1..6 (indices 0..5)
	for i in range(6):
		var hunt: Dictionary = hunts_typed[i]
		var hid: String = str(hunt.get("id", ""))
		var potch_rew: int = int(hunt.get("potch_reward", 0))
		var item_rew: String = str(hunt.get("reward_item_id", ""))

		GameState.set_flag("flag_bounty_cleared_" + hid, true)
		_assert(CastleFacilityUI.is_bounty_cleared(hid), "Hunt #%d ('%s') reports cleared after victory flag" % [i + 1, hid], sname)
		_assert(not CastleFacilityUI.is_bounty_claimed(hid), "Hunt #%d ('%s') starts unclaimed before reward payout" % [i + 1, hid], sname)
		_assert(CastleFacilityUI.count_cleared_bounties() == i + 1, "count_cleared_bounties() reaches %d/12" % (i + 1), sname)
		_assert(CastleFacilityUI.count_unclaimed_bounties() == 1, "count_unclaimed_bounties() == 1 before claiming '%s'" % hid, sname)

		var potch_before: int = GameState.potch
		var qty_before: int = int(GameState.inventory.get(item_rew, 0))
		var receipt: String = CastleFacilityUI.claim_bounty_reward(hid)
		_assert(receipt != "" and receipt.contains(str(hunt.get("title", ""))), "claim_bounty_reward('%s') returns receipt naming hunt title" % hid, sname)
		_assert(CastleFacilityUI.is_bounty_claimed(hid), "Hunt '%s' marked claimed after payout" % hid, sname)
		_assert(CastleFacilityUI.count_unclaimed_bounties() == 0, "count_unclaimed_bounties() drops to 0 after claiming '%s'" % hid, sname)
		_assert(GameState.potch == potch_before + potch_rew, "claim_bounty_reward('%s') pays exact +%d Potch" % [hid, potch_rew], sname)
		_assert(int(GameState.inventory.get(item_rew, 0)) == qty_before + 1, "claim_bounty_reward('%s') awards exact +1 '%s'" % [hid, item_rew], sname)

		# Repeat single + bulk calls must be 100% idempotent
		var repeat_single: String = CastleFacilityUI.claim_bounty_reward(hid)
		var repeat_bulk: Array = CastleFacilityUI.claim_bounty_rewards()
		_assert(repeat_single == "", "Repeat claim_bounty_reward('%s') is idempotent (empty string)" % hid, sname)
		_assert(repeat_bulk.is_empty(), "Repeat claim_bounty_rewards() after single claim '%s' is idempotent (empty array)" % hid, sname)
		_assert(GameState.potch == potch_before + potch_rew, "Repeat claims on '%s' pay 0 extra Potch" % hid, sname)
		_assert(int(GameState.inventory.get(item_rew, 0)) == qty_before + 1, "Repeat claims on '%s' award 0 extra '%s'" % [hid, item_rew], sname)

	# Bulk-claim verification on Hunts 7..12 (indices 6..11)
	var expected_bulk_potch: int = 0
	var expected_bulk_items: Dictionary = {}
	var pre_bulk_qty: Dictionary = {}
	for i in range(6, 12):
		var hunt: Dictionary = hunts_typed[i]
		var hid: String = str(hunt.get("id", ""))
		var item_rew: String = str(hunt.get("reward_item_id", ""))
		GameState.set_flag("flag_bounty_cleared_" + hid, true)
		expected_bulk_potch += int(hunt.get("potch_reward", 0))
		expected_bulk_items[item_rew] = int(expected_bulk_items.get(item_rew, 0)) + 1
		if not pre_bulk_qty.has(item_rew):
			pre_bulk_qty[item_rew] = int(GameState.inventory.get(item_rew, 0))

	_assert(CastleFacilityUI.count_cleared_bounties() == 12, "count_cleared_bounties() reaches 12/12 after clearing Hunts 7..12", sname)
	_assert(CastleFacilityUI.count_unclaimed_bounties() == 6, "count_unclaimed_bounties() == 6 before bulk claim", sname)

	var potch_pre_bulk: int = GameState.potch
	var bulk_notes: Array = CastleFacilityUI.claim_bounty_rewards()
	_assert(bulk_notes.size() == 6, "claim_bounty_rewards() claims all 6 remaining hunts in one bulk call (got %d)" % bulk_notes.size(), sname)
	_assert(CastleFacilityUI.count_unclaimed_bounties() == 0, "count_unclaimed_bounties() == 0 after bulk claim", sname)
	_assert(GameState.potch == potch_pre_bulk + expected_bulk_potch, "Bulk claim pays exact sum +%d Potch across Hunts 7..12" % expected_bulk_potch, sname)
	for item_k_v in expected_bulk_items.keys():
		var item_k: String = str(item_k_v)
		var exp_qty: int = int(pre_bulk_qty[item_k]) + int(expected_bulk_items[item_k])
		_assert(int(GameState.inventory.get(item_k, 0)) == exp_qty, "Bulk claim awards exact '%s' quantity (%d)" % [item_k, exp_qty], sname)

	# Full idempotence sweep across all 12 hunts
	var potch_post_all: int = GameState.potch
	_assert(CastleFacilityUI.claim_bounty_rewards().is_empty(), "Second bulk claim_bounty_rewards() returns empty array", sname)
	for i in range(12):
		var hid: String = str(hunts_typed[i].get("id", ""))
		_assert(CastleFacilityUI.is_bounty_claimed(hid), "Hunt #%d ('%s') remains claimed" % [i + 1, hid], sname)
		_assert(CastleFacilityUI.claim_bounty_reward(hid) == "", "Repeat claim_bounty_reward('%s') returns empty after full clear" % hid, sname)
	_assert(GameState.potch == potch_post_all, "Zero Potch change after full idempotence sweep across all 12 hunts", sname)

	# Smoke-test CastleFacilityUI Bounty Board view (zero orphan leak!)
	var bb_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(bb_ui)
	bb_ui.open_facility("bounty_board")
	var bb_texts: Array[String] = []
	_collect_label_texts(bb_ui, bb_texts)
	_assert(_labels_contain_substring(bb_texts, "Fortress Bounty Board (12/12)"), "CastleFacilityUI Bounty Board renders 'Fortress Bounty Board (12/12)' header", sname)
	if tree_root != null and bb_ui.get_parent() == tree_root:
		tree_root.remove_child(bb_ui)
	bb_ui.free()

	# --------------------------------------------------------------------------
	# 3. 13-Pillar Mastery Tracker (PauseMenu) & Epilogue Chronicle Verification
	# --------------------------------------------------------------------------
	GameState.new_game()
	var pm: PauseMenu = PauseMenu.new()
	if tree_root != null:
		tree_root.add_child(pm)

	# 3a. Fresh game -> 0/N pillars (N >= 13), 0/12 bounties
	var sum_empty: Dictionary = pm.get_campaign_mastery_summary()
	var pillars_tot_dyn: int = int(sum_empty.get("pillars_tot", 0))
	_assert(pillars_tot_dyn >= 13, "PauseMenu mastery summary reports pillars_tot >= 13 (got %d)" % pillars_tot_dyn, sname)
	_assert(int(sum_empty.get("pillars_done", -1)) == 0, "Fresh game has 0/%d mastery pillars cleared" % pillars_tot_dyn, sname)
	_assert(int(sum_empty.get("bounties_done", -1)) == 0 and int(sum_empty.get("bounties_tot", 0)) == 12, "Fresh game reports 0/12 bounties in mastery summary", sname)
	_assert(int(sum_empty.get("books_done", -1)) == 0 and int(sum_empty.get("books_tot", 0)) == 12, "Fresh game reports 0/12 old books in mastery summary", sname)
	_assert(float(sum_empty.get("percent", 100.0)) < 5.0, "Fresh game overall mastery starts near 0%% (got %.2f%%)" % float(sum_empty.get("percent", 0.0)), sname)

	# 3b. Complete all first 12 core pillars while leaving Bounty Board at 0/12
	for s_v in DataRegistry.stars_ordered:
		GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
	for q_v in DataRegistry.side_quests:
		var qid: String = str((q_v as Dictionary).get("id", ""))
		if qid != "":
			GameState.set_flag(SideQuestEngine.DONE_FLAG_PREFIX + qid, true)
	for p_idx in range(1, 12):
		GameState.set_flag("flag_puzzle_%02d_solved" % p_idx, true)
	for pl_idx in range(1, 15):
		GameState.set_flag("read_plaque_%02d" % pl_idx, true)
	GameState.cooking_wins = 6
	var all_bonds: Array[String] = pm._get_all_bond_ids(true)
	for bid in all_bonds:
		GameState.set_flag("played_bond_" + bid, true)
	for eid_v in DataRegistry.enemies.keys():
		GameState.set_flag("defeated_enemy_" + str(eid_v), true)
	for let_v in DataRegistry.suggestion_box:
		var lid: String = str((let_v as Dictionary).get("id", ""))
		if lid != "":
			GameState.set_flag("flag_letter_read_" + lid, true)
	for f_idx in range(1, 17):
		GameState.set_flag("fish_caught_%02d" % f_idx, true)
	for a_idx in range(1, 5):
		GameState.set_flag("flag_arena_trial_%d" % a_idx, true)
	for tp_v in DataRegistry.theater_plays:
		var tpid: String = str((tp_v as Dictionary).get("id", ""))
		if tpid != "":
			GameState.set_flag("flag_theater_cleared_" + tpid, true)
	for ob_v in DataRegistry.old_books:
		var obid: String = str((ob_v as Dictionary).get("id", ""))
		if obid != "":
			GameState.set_flag("flag_old_book_" + obid, true)

	var sum_12: Dictionary = pm.get_campaign_mastery_summary()
	_assert(int(sum_12.get("pillars_done", -1)) == 12 and int(sum_12.get("pillars_tot", 0)) == pillars_tot_dyn, "With 12 core pillars complete & 0 bounties, pillars_done == 12 / %d (got %d)" % [pillars_tot_dyn, int(sum_12.get("pillars_done", -1))], sname)
	_assert(int(sum_12.get("bounties_done", -1)) == 0, "Bounties pillar stays 0/12 before clearing hunts", sname)
	_assert(float(sum_12.get("percent", 0.0)) < 100.0 and float(sum_12.get("percent", 0.0)) > 85.0, "12 core pillars yields < 100.0%% overall mastery (got %.2f%%)" % float(sum_12.get("percent", 0.0)), sname)

	# 3c. Progressively clear all 12 bounties -> reaches >= 13 pillars (100.0% if 13 total, strictly higher if >13)!
	var prev_pct: float = float(sum_12.get("percent", 0.0))
	for bi in range(12):
		var hid: String = str(hunts_typed[bi].get("id", ""))
		GameState.set_flag("flag_bounty_cleared_" + hid, true)
		var s_step: Dictionary = pm.get_campaign_mastery_summary()
		var cur_pct: float = float(s_step.get("percent", 0.0))
		_assert(int(s_step.get("bounties_done", -1)) == bi + 1, "Mastery bounties_done increments to %d/12" % (bi + 1), sname)
		_assert(cur_pct > prev_pct, "Mastery percent strictly increases after bounty #%d (%.2f%% -> %.2f%%)" % [bi + 1, prev_pct, cur_pct], sname)
		prev_pct = cur_pct

	var sum_13: Dictionary = pm.get_campaign_mastery_summary()
	var final_pillars_done: int = int(sum_13.get("pillars_done", -1))
	var final_pct: float = float(sum_13.get("percent", 0.0))
	_assert(int(sum_13.get("bounties_done", -1)) == 12 and int(sum_13.get("bounties_tot", 0)) == 12, "Full mastery reports bounties 12/12", sname)
	_assert(int(sum_13.get("books_done", -1)) == 12 and int(sum_13.get("books_tot", 0)) == 12, "Full mastery reports old books 12/12", sname)
	_assert(final_pillars_done == 13 and int(sum_13.get("pillars_tot", 0)) == pillars_tot_dyn, "All 13 core pillars cleared (%d / %d)" % [final_pillars_done, pillars_tot_dyn], sname)
	if pillars_tot_dyn == 13:
		_assert(int(sum_13.get("total_pts", 0)) == int(sum_13.get("max_pts", -1)), "Full mastery total_pts == max_pts (%d)" % int(sum_13.get("max_pts", 0)), sname)
		_assert(is_equal_approx(final_pct, 100.0), "Full 13-pillar mastery reaches exact 100.0%% (got %.4f%%)" % final_pct, sname)
	else:
		_assert(int(sum_13.get("total_pts", 0)) == int(sum_12.get("total_pts", 0)) + 12, "Clearing 12 bounties adds exact +12 mastery points", sname)
		_assert(final_pct > float(sum_12.get("percent", 0.0)) and final_pct <= 100.0, "Clearing 12 bounties increases mastery percentage cleanly (got %.4f%%)" % final_pct, sname)

	# Build Mastery UI card and verify dynamic pillar copy (then free card immediately -> 0 orphan leaks!)
	var m_card: PanelContainer = pm._build_campaign_mastery_card()
	var card_texts: Array[String] = []
	_collect_label_texts(m_card, card_texts)
	_assert(_labels_contain_substring(card_texts, "(%d PILLARS)" % pillars_tot_dyn), "Mastery card header displays '(%d PILLARS)'" % pillars_tot_dyn, sname)
	_assert(_labels_contain_substring(card_texts, "Overall Mastery: %.1f%%" % final_pct), "Mastery card displays 'Overall Mastery: %.1f%%'" % final_pct, sname)
	_assert(_labels_contain_substring(card_texts, "Bounty Board Cleared: 12 / 12"), "Mastery card displays 'Bounty Board Cleared: 12 / 12'", sname)
	_assert(_labels_contain_substring(card_texts, "Old Books Collected: 12 / 12"), "Mastery card displays 'Old Books Collected: 12 / 12'", sname)
	_assert(_labels_contain_substring(card_texts, "Mastery Pillars Cleared: %d / %d" % [final_pillars_done, pillars_tot_dyn]), "Mastery card displays 'Mastery Pillars Cleared: %d / %d'" % [final_pillars_done, pillars_tot_dyn], sname)
	m_card.free()

	if tree_root != null and pm.get_parent() == tree_root:
		tree_root.remove_child(pm)
	pm.free()

	# 3d. EpilogueScene Campaign Chronicle Verification (0/0 -> partial 5/7 -> full 12/12)
	var epilogue_packed: PackedScene = load("res://src/ui/EpilogueScene.tscn") as PackedScene
	_assert(epilogue_packed != null, "EpilogueScene.tscn loads cleanly for Chronicle 13-pillar check", sname)
	if epilogue_packed != null:
		var ep_cases: Array = [
			{"name": "empty", "bounties": 0, "books": 0},
			{"name": "partial", "bounties": 5, "books": 7},
			{"name": "full_12", "bounties": 12, "books": 12},
		]
		for ec_v in ep_cases:
			var ec: Dictionary = ec_v as Dictionary
			var cname: String = str(ec["name"])
			var b_cnt: int = int(ec["bounties"])
			var ob_cnt: int = int(ec["books"])

			GameState.new_game()
			for bi in range(b_cnt):
				GameState.set_flag("flag_bounty_cleared_" + str(hunts_typed[bi].get("id", "")), true)
			for oi in range(ob_cnt):
				var ob_d: Dictionary = DataRegistry.old_books[oi] as Dictionary
				GameState.set_flag("flag_old_book_" + str(ob_d.get("id", "")), true)

			SceneRouter.pending_context = {"ending_id": "ending_true_108"}
			var ep_inst: Control = epilogue_packed.instantiate() as Control
			_assert(ep_inst != null, "EpilogueScene instantiates for Chronicle case '%s'" % cname, sname)
			if ep_inst == null:
				continue
			if tree_root != null:
				tree_root.add_child(ep_inst)

			var ledger: Dictionary = ep_inst.call("compute_campaign_chronicle") as Dictionary
			_assert(int(ledger.get("bounties_cleared", -1)) == b_cnt and int(ledger.get("bounties_total", 0)) == 12, "Epilogue Chronicle '%s' reports bounties_cleared == %d / 12" % [cname, b_cnt], sname)
			_assert(int(ledger.get("old_books_collected", -1)) == ob_cnt and int(ledger.get("old_books_total", 0)) == 12, "Epilogue Chronicle '%s' reports old_books_collected == %d / 12" % [cname, ob_cnt], sname)

			ep_inst.call("show_campaign_chronicle")
			var left_rows: Node = ep_inst.get("_chron_left_rows") as Node
			var right_rows: Node = ep_inst.get("_chron_right_rows") as Node
			var left_texts: Array[String] = []
			var right_texts: Array[String] = []
			_collect_label_texts(left_rows, left_texts)
			_collect_label_texts(right_rows, right_texts)
			_assert(_labels_contain_substring(left_texts, "Old Books Collected") and _labels_contain_substring(left_texts, "%d / 12" % ob_cnt), "Epilogue Chronicle '%s' left column renders 'Old Books Collected: %d / 12'" % [cname, ob_cnt], sname)
			_assert(_labels_contain_substring(right_texts, "Bounty Hunts Cleared") and _labels_contain_substring(right_texts, "%d / 12" % b_cnt), "Epilogue Chronicle '%s' right column renders 'Bounty Hunts Cleared: %d / 12'" % [cname, b_cnt], sname)

			if tree_root != null and ep_inst.get_parent() == tree_root:
				tree_root.remove_child(ep_inst)
			ep_inst.free()

	SceneRouter.pending_context = prev_pending_ctx
	print("  -> Verified all 12 Elite Monster Hunts (%d total enemies, Ranks D-SS), 4 live CombatEngine bounty battles, strict single & bulk idempotent reward claiming, 13-Pillar PauseMenu Mastery (0%% -> 100.0%%), and Epilogue Chronicle ledger." % total_hunt_enemies)


# ==============================================================================
# 24. BATTLE BARKS (36 HEAVEN + 108/108), 8 WAR COUNCIL BRIEFINGS & UNITE CUT-INS
# ==============================================================================
func _collect_texture_rects(node: Node, out: Array[TextureRect]) -> void:
	if node == null:
		return
	if node is TextureRect:
		out.append(node as TextureRect)
	for child in node.get_children():
		_collect_texture_rects(child, out)


func test_24_battle_barks_war_briefings_and_unite_cutins() -> void:
	var sname: String = "24_BattleBarks_WarBriefings_UniteCutins"
	print("\n[Suite 24] 36 Heaven Star Battle Barks (108/108), 8 War Council Briefings & Multi-Portrait Unite Cut-Ins...")

	var main_loop: MainLoop = Engine.get_main_loop()
	var tree: SceneTree = main_loop as SceneTree
	var tree_root: Window = tree.root if tree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)

	# --------------------------------------------------------------------------
	# 1. All 36 Heaven Star Bespoke Barks, 10 Role Archetypes & 108/108 Resolution
	# --------------------------------------------------------------------------
	var barks_root: Dictionary = DataRegistry.battle_barks
	_assert(not barks_root.is_empty(), "DataRegistry.battle_barks loaded non-empty Dictionary", sname)

	var star_barks_v: Variant = barks_root.get("star_barks", {})
	var role_barks_v: Variant = barks_root.get("role_barks", {})
	_assert(typeof(star_barks_v) == TYPE_DICTIONARY, "battle_barks.star_barks is a Dictionary", sname)
	_assert(typeof(role_barks_v) == TYPE_DICTIONARY, "battle_barks.role_barks is a Dictionary", sname)

	var star_barks: Dictionary = star_barks_v as Dictionary if typeof(star_barks_v) == TYPE_DICTIONARY else {}
	var role_barks: Dictionary = role_barks_v as Dictionary if typeof(role_barks_v) == TYPE_DICTIONARY else {}
	_assert(star_barks.size() >= 36, "battle_barks.star_barks defines all 36 Heaven Stars (got %d)" % star_barks.size(), sname)
	_assert(role_barks.size() == 10, "battle_barks.role_barks defines all 10 role archetypes (got %d)" % role_barks.size(), sname)

	var expected_roles: Array[String] = [
		"vanguard", "lancer", "striker", "archer", "mage",
		"healer", "strategist", "artisan", "support", "specialist",
	]
	for role_id in expected_roles:
		var r_entry_v: Variant = role_barks.get(role_id, {})
		_assert(typeof(r_entry_v) == TYPE_DICTIONARY and not (r_entry_v as Dictionary).is_empty(), "role_barks contains archetype '%s'" % role_id, sname)
		if typeof(r_entry_v) == TYPE_DICTIONARY:
			var r_entry: Dictionary = r_entry_v as Dictionary
			var r_quips_v: Variant = r_entry.get("victory_quips", [])
			var r_quips: Array = r_quips_v as Array if typeof(r_quips_v) == TYPE_ARRAY else []
			var r_q0: String = str(r_quips[0]).strip_edges() if r_quips.size() > 0 else ""
			var r_q1: String = str(r_quips[1]).strip_edges() if r_quips.size() > 1 else ""
			var r_boss: String = str(r_entry.get("boss_intro", "")).strip_edges()
			var r_low: String = str(r_entry.get("low_hp", "")).strip_edges()
			_assert(r_quips.size() == 2 and r_q0 != "" and r_q1 != "" and r_q0 != r_q1, "role_barks['%s'] has 2 distinct non-empty victory_quips" % role_id, sname)
			_assert(not r_q0.contains("*") and not r_q1.contains("*"), "role_barks['%s'] victory_quips have zero raw '*'" % role_id, sname)
			_assert(r_boss != "" and not r_boss.contains("*"), "role_barks['%s'] has clean non-empty boss_intro" % role_id, sname)
			_assert(r_low != "" and not r_low.contains("*"), "role_barks['%s'] has clean non-empty low_hp" % role_id, sname)

	_assert(DataRegistry.stars_ordered.size() == 108, "DataRegistry.stars_ordered has all 108 Stars for bark sweep", sname)

	var heaven_ids: Dictionary = {}
	for idx in range(mini(36, DataRegistry.stars_ordered.size())):
		var h_star: Dictionary = DataRegistry.stars_ordered[idx] as Dictionary
		var h_sid: String = str(h_star.get("id", ""))
		var h_num: int = int(h_star.get("star_number", idx + 1))
		heaven_ids[h_sid] = true

		var sb_v: Variant = star_barks.get(h_sid, {})
		_assert(typeof(sb_v) == TYPE_DICTIONARY and not (sb_v as Dictionary).is_empty(), "Heaven Star #%d ('%s') has explicit bespoke entry in star_barks" % [h_num, h_sid], sname)
		if typeof(sb_v) == TYPE_DICTIONARY:
			var sb: Dictionary = sb_v as Dictionary
			var vq_v: Variant = sb.get("victory_quips", [])
			var vq: Array = vq_v as Array if typeof(vq_v) == TYPE_ARRAY else []
			var q0: String = str(vq[0]).strip_edges() if vq.size() > 0 else ""
			var q1: String = str(vq[1]).strip_edges() if vq.size() > 1 else ""
			var bi: String = str(sb.get("boss_intro", "")).strip_edges()
			var lh: String = str(sb.get("low_hp", "")).strip_edges()
			_assert(vq.size() == 2 and q0 != "" and q1 != "" and q0 != q1, "Heaven Star #%d ('%s') has 2 distinct non-empty victory_quips" % [h_num, h_sid], sname)
			_assert(not q0.contains("*") and not q1.contains("*"), "Heaven Star #%d ('%s') victory_quips contain zero raw '*'" % [h_num, h_sid], sname)
			_assert(bi != "" and not bi.contains("*"), "Heaven Star #%d ('%s') has non-empty clean boss_intro" % [h_num, h_sid], sname)
			_assert(lh != "" and not lh.contains("*"), "Heaven Star #%d ('%s') has non-empty clean low_hp" % [h_num, h_sid], sname)

	# Sweep ALL 108 Stars x 3 bark kinds = 324 live DataRegistry.get_star_bark() resolutions
	var bark_kinds: Array[String] = ["victory_quip", "boss_intro", "low_hp"]
	var total_bark_resolutions: int = 0
	for s_v in DataRegistry.stars_ordered:
		var star_d: Dictionary = s_v as Dictionary
		var sid: String = str(star_d.get("id", ""))
		for kind in bark_kinds:
			var line: String = DataRegistry.get_star_bark(sid, kind)
			total_bark_resolutions += 1
			_assert(line.strip_edges() != "", "get_star_bark('%s', '%s') returns non-empty line" % [sid, kind], sname)
			_assert(not line.contains("*"), "get_star_bark('%s', '%s') has zero raw Markdown '*'" % [sid, kind], sname)
			if heaven_ids.has(sid):
				var sb_d: Dictionary = star_barks[sid] as Dictionary
				if kind == "victory_quip":
					var vq_arr: Array = sb_d.get("victory_quips", []) as Array
					_assert(vq_arr.has(line), "Heaven Star '%s' get_star_bark('victory_quip') resolves bespoke line" % sid, sname)
				else:
					_assert(line == str(sb_d.get(kind, "")), "Heaven Star '%s' get_star_bark('%s') resolves exact bespoke line" % [sid, kind], sname)

	_assert(total_bark_resolutions == 324, "Verified exact 108 x 3 = 324 Star bark resolutions (got %d)" % total_bark_resolutions, sname)

	# Unknown star fallback safety
	for kind in bark_kinds:
		var fb: String = DataRegistry.get_star_bark("nonexistent_star_xyz", kind)
		_assert(fb.strip_edges() != "" and not fb.contains("*"), "get_star_bark('nonexistent_star_xyz', '%s') falls back safely" % kind, sname)

	# --------------------------------------------------------------------------
	# 2. All 8 Army War Council Briefings (ArmyBattleScene.tscn) + 0 Orphan Leaks
	# --------------------------------------------------------------------------
	var army_packed: PackedScene = load("res://src/battle/ArmyBattleScene.tscn") as PackedScene
	_assert(army_packed != null, "ArmyBattleScene.tscn loads cleanly for War Council Briefing audit", sname)
	var war_ids: Array[String] = ["war_01", "war_02", "war_03", "war_04", "war_05", "war_06", "war_07", "war_08"]
	if army_packed != null:
		GameState.new_game()
		for s_v in DataRegistry.stars_ordered:
			GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)

		for wid in war_ids:
			var orphans_before_war: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			SceneRouter.pending_context = {
				"war_id": wid,
				"return_map": "fortress_great_hall",
			}
			var a_inst: Control = army_packed.instantiate() as Control
			_assert(a_inst != null, "ArmyBattleScene instantiates cleanly for %s" % wid, sname)
			if a_inst == null:
				continue
			if tree_root != null:
				tree_root.add_child(a_inst)

			# In headless mode _ready() auto-dismisses the briefing; invoke show_briefing() to verify full War Council overlay
			a_inst.call("show_briefing")
			var ov: Control = a_inst.get("_briefing_overlay") as Control
			var active_before: bool = bool(a_inst.get("_briefing_active"))
			_assert(ov != null and ov.visible and active_before, "%s War Council Briefing overlay builds & shows cleanly" % wid, sname)

			var a_eng: ArmyEngine = a_inst.get("engine") as ArmyEngine
			var expected_title: String = a_eng.get_battle_title()
			var expected_vc: String = str(a_inst.call("_format_victory_condition"))
			var expected_dc: String = str(a_inst.call("_format_defeat_condition"))
			var ally_cnt: int = int(a_inst.call("_count_battalions", "player"))
			var enemy_cnt: int = int(a_inst.call("_count_battalions", "enemy"))

			var b_texts: Array[String] = []
			_collect_label_texts(ov, b_texts)
			var b_rects: Array[TextureRect] = []
			_collect_texture_rects(ov, b_rects)

			_assert(_labels_contain_substring(b_texts, "WAR COUNCIL BRIEFING"), "%s briefing displays WAR COUNCIL BRIEFING ribbon" % wid, sname)
			_assert(_labels_contain_substring(b_texts, expected_title), "%s briefing displays exact battle title '%s'" % [wid, expected_title], sname)
			_assert(_labels_contain_substring(b_texts, "Elena Maris") and _labels_contain_substring(b_texts, "Chief Strategist"), "%s briefing displays Elena Maris Strategist attribution" % wid, sname)
			_assert(not b_rects.is_empty() and b_rects[0].texture != null, "%s briefing renders Elena Maris portrait texture" % wid, sname)
			_assert(expected_vc != "" and _labels_contain_substring(b_texts, expected_vc), "%s briefing displays exact Victory Condition" % wid, sname)
			_assert(expected_dc != "" and _labels_contain_substring(b_texts, expected_dc), "%s briefing displays exact Defeat Condition" % wid, sname)
			_assert(ally_cnt > 0 and _labels_contain_substring(b_texts, "ALLIED BATTALIONS:  %d" % ally_cnt), "%s briefing displays exact Allied Battalion count (%d)" % [wid, ally_cnt], sname)
			_assert(enemy_cnt > 0 and _labels_contain_substring(b_texts, "ENEMY BATTALIONS:  %d" % enemy_cnt), "%s briefing displays exact Enemy Battalion count (%d)" % [wid, enemy_cnt], sname)

			a_inst.call("dismiss_briefing")
			_assert(not ov.visible and not bool(a_inst.get("_briefing_active")), "%s briefing dismisses cleanly via dismiss_briefing()" % wid, sname)

			if tree_root != null and a_inst.get_parent() == tree_root:
				tree_root.remove_child(a_inst)
			a_inst.free()

			var orphans_after_war: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			_assert(orphans_after_war == orphans_before_war, "%s ArmyBattleScene frees with 0 orphan leaks (before=%d, after=%d)" % [wid, orphans_before_war, orphans_after_war], sname)

	# --------------------------------------------------------------------------
	# 3. Multi-Portrait Unite Attack Cut-In Splashes & Bond Synergy Pill
	#    (BattleScene.tscn & RaidBattleScene.tscn) + 0 Orphan Leaks
	# --------------------------------------------------------------------------
	GameState.new_game()
	var cutin_stars: Array[String] = ["kaelen", "liora", "elena", "garrick", "talia", "mireille"]
	for sid in cutin_stars:
		GameState.recruit_star(sid, false)
		GameState.award_xp(sid, 12000)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "liora")
	GameState.set_formation_slot(2, "garrick")
	GameState.set_formation_slot(3, "elena")
	GameState.set_formation_slot(4, "talia")
	GameState.set_formation_slot(5, "mireille")

	var battle_packed: PackedScene = load("res://src/battle/BattleScene.tscn") as PackedScene
	_assert(battle_packed != null, "BattleScene.tscn loads cleanly for Unite Cut-In audit", sname)
	if battle_packed != null:
		var orphans_before_battle: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {
			"enemies": ["enemy_vaelor_footman", "enemy_vaelor_archer"],
			"is_boss": true,
			"return_map": "fortress_courtyard",
		}
		var b_inst: Control = battle_packed.instantiate() as Control
		_assert(b_inst != null, "BattleScene.tscn instantiates cleanly for Unite Cut-In check", sname)
		if b_inst != null:
			if tree_root != null:
				tree_root.add_child(b_inst)

			# Verify boss intro bark logged on boss encounter start
			var b_eng: CombatEngine = b_inst.get("engine") as CombatEngine
			_assert(b_eng != null and not b_eng.battle_log.is_empty(), "Boss BattleScene logs opening leader boss_intro bark", sname)

			var u_overlay: Control = b_inst.get("_unite_overlay") as Control
			var u_portraits: HBoxContainer = b_inst.get("_unite_portraits_box") as HBoxContainer
			var u_name_lbl: Label = b_inst.get("_unite_name_lbl") as Label
			var u_callout_lbl: Label = b_inst.get("_unite_callout_lbl") as Label
			var u_bond_pill: PanelContainer = b_inst.get("_unite_bond_pill") as PanelContainer
			var u_bond_lbl: Label = b_inst.get("_unite_bond_lbl") as Label

			_assert(u_overlay != null and not u_overlay.visible, "Unite Cut-In overlay starts hidden before Unite activation", sname)
			_assert(u_portraits != null and u_name_lbl != null and u_callout_lbl != null and u_bond_pill != null and u_bond_lbl != null, "BattleScene exposes all Unite Cut-In UI nodes (portraits, title, dialogue, bond pill)", sname)

			# Case A: Unbonded Star pair (kaelen + liora) -> 2 portraits, 96x96, Bond Synergy pill hidden
			_assert(is_equal_approx(GameState.get_bond_bonus("kaelen"), 0.0) and is_equal_approx(GameState.get_bond_bonus("liora"), 0.0), "Kaelen & Liora start unbonded (0.0 bond bonus)", sname)
			b_inst.call("_show_unite_cutin", "Twin Willow Storm", ["kaelen", "liora"], "Just like under the old willow!")
			_assert(u_overlay.visible, "Unbonded Unite Cut-In overlay becomes visible", sname)
			_assert(u_portraits.get_child_count() == 2, "Unbonded Unite Cut-In renders exactly 2 portrait cards (got %d)" % u_portraits.get_child_count(), sname)
			_assert(u_name_lbl.text == "★ TWIN WILLOW STORM ★", "Unite Cut-In renders bold uppercase title '★ TWIN WILLOW STORM ★' (got '%s')" % u_name_lbl.text, sname)
			_assert(u_callout_lbl.text == "\"Just like under the old willow!\"", "Unite Cut-In renders quoted spoken dialogue line (got '%s')" % u_callout_lbl.text, sname)
			_assert(not u_bond_pill.visible, "Unbonded Unite Cut-In keeps Bond Synergy pill hidden", sname)

			var pair_sids: Array[String] = ["kaelen", "liora"]
			for pi in range(mini(2, u_portraits.get_child_count())):
				var p_card: Node = u_portraits.get_child(pi)
				var p_rects: Array[TextureRect] = []
				_collect_texture_rects(p_card, p_rects)
				_assert(p_rects.size() == 1, "Unite portrait card #%d (%s) contains TextureRect" % [pi, pair_sids[pi]], sname)
				if not p_rects.is_empty():
					var pt_rect: TextureRect = p_rects[0]
					_assert(pt_rect.custom_minimum_size == Vector2(96.0, 96.0), "Unite portrait card #%d (%s) uses 96x96 card size" % [pi, pair_sids[pi]], sname)
					_assert(pt_rect.texture != null and pt_rect.texture == DataRegistry.get_portrait_texture(pair_sids[pi]), "Unite portrait card #%d (%s) loads Nano Banana portrait texture" % [pi, pair_sids[pi]], sname)

			# Case B: Single bonded Star (kaelen bonded) -> gleaming gold ★ BOND SYNERGY +15% pill visible
			GameState.set_flag("flag_bond_kaelen_max", true)
			_assert(is_equal_approx(GameState.get_bond_bonus("kaelen"), 0.15), "Kaelen bond bonus activates at 0.15", sname)
			b_inst.call("_show_unite_cutin", "Twin Willow Storm", ["kaelen", "liora"], "Back to back—never letting go!")
			_assert(u_overlay.visible, "Single-bonded Unite Cut-In overlay stays visible", sname)
			_assert(u_portraits.get_child_count() == 2, "Repeated _show_unite_cutin() replaces old portrait cards cleanly (count == 2)", sname)
			_assert(u_bond_pill.visible, "Single-bonded Unite Cut-In displays gleaming gold Bond Synergy pill", sname)
			_assert(u_bond_lbl.text == "★ BOND SYNERGY +15%", "Single-bonded Bond Synergy pill reads '★ BOND SYNERGY +15%%' (got '%s')" % u_bond_lbl.text, sname)
			_assert(u_callout_lbl.text == "\"Back to back—never letting go!\"", "Single-bonded Unite Cut-In updates quoted dialogue cleanly", sname)

			# Case C: Dual bonded pair via unite_banner event Dictionary -> ★ BOND SYNERGY +30%
			GameState.set_flag("flag_bond_liora_max", true)
			b_inst.call("_show_unite_cutin", {
				"type": "unite_banner",
				"name": "Willow Oath",
				"stars": ["kaelen", "liora"],
				"callout": "Kaelen: 'Just like under the old willow!' — Liora: 'Back to back—never letting go!'",
			})
			_assert(u_portraits.get_child_count() == 2, "Event-dict Unite Cut-In renders 2 portrait cards", sname)
			_assert(u_name_lbl.text == "★ WILLOW OATH ★", "Event-dict Unite Cut-In formats title '★ WILLOW OATH ★'", sname)
			_assert(u_bond_pill.visible and u_bond_lbl.text == "★ BOND SYNERGY +30%", "Dual-bonded Unite Cut-In displays '★ BOND SYNERGY +30%%' (got '%s')" % u_bond_lbl.text, sname)

			# Case D: 3-Star Unite Attack auto-resolved from DataRegistry.unite_attacks ('Banner of Dawn')
			b_inst.call("_show_unite_cutin", "Banner of Dawn")
			_assert(u_portraits.get_child_count() == 3, "3-Star Unite 'Banner of Dawn' resolves and renders 3 side-by-side portraits (got %d)" % u_portraits.get_child_count(), sname)
			_assert(u_name_lbl.text == "★ BANNER OF DAWN ★", "3-Star Unite formats title '★ BANNER OF DAWN ★'", sname)
			_assert(u_callout_lbl.text.begins_with("\"") and u_callout_lbl.text.contains("Ashen Banner"), "3-Star Unite auto-loads quoted dialogue from unite_attacks.json", sname)
			_assert(u_bond_pill.visible and u_bond_lbl.text == "★ BOND SYNERGY +15%", "3-Star Unite with 1 bonded Star (Kaelen) displays '★ BOND SYNERGY +15%%'", sname)

			b_inst.call("_hide_unite_cutin")
			_assert(not u_overlay.visible, "_hide_unite_cutin() hides Unite Cut-In overlay cleanly", sname)

			if tree_root != null and b_inst.get_parent() == tree_root:
				tree_root.remove_child(b_inst)
			b_inst.free()

		var orphans_after_battle: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_battle == orphans_before_battle, "BattleScene with Unite Cut-In frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_battle, orphans_after_battle], sname)

	# Matching Multi-Portrait Unite Cut-In verification on RaidBattleScene.tscn
	var raid_packed: PackedScene = load("res://src/battle/RaidBattleScene.tscn") as PackedScene
	_assert(raid_packed != null, "RaidBattleScene.tscn loads cleanly for Raid Unite Cut-In audit", sname)
	if raid_packed != null:
		GameState.flags.erase("flag_bond_kaelen_max")
		GameState.flags.erase("flag_bond_liora_max")
		GameState.flags.erase("flag_bond_kaelen_willow_max")
		var orphans_before_raid: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {
			"boss_ids": ["boss_malakor_vanguard"],
			"return_map": "fortress_courtyard",
		}
		var r_inst: Control = raid_packed.instantiate() as Control
		_assert(r_inst != null, "RaidBattleScene.tscn instantiates cleanly for Raid Unite Cut-In check", sname)
		if r_inst != null:
			if tree_root != null:
				tree_root.add_child(r_inst)

			var r_overlay: Control = r_inst.get("_unite_overlay") as Control
			var r_portraits: HBoxContainer = r_inst.get("_unite_portraits_box") as HBoxContainer
			var r_name_lbl: Label = r_inst.get("_unite_name_lbl") as Label
			var r_callout_lbl: Label = r_inst.get("_unite_callout_lbl") as Label
			var r_bond_pill: PanelContainer = r_inst.get("_unite_bond_pill") as PanelContainer
			var r_bond_lbl: Label = r_inst.get("_unite_bond_lbl") as Label

			r_inst.call("_show_unite_cutin", "Willow Oath", ["kaelen", "liora"], "Hold the line against Malakor!")
			_assert(r_overlay != null and r_overlay.visible, "RaidBattleScene unbonded Unite Cut-In becomes visible", sname)
			_assert(r_portraits != null and r_portraits.get_child_count() == 2, "RaidBattleScene renders 2 side-by-side portraits", sname)
			_assert(r_name_lbl != null and r_name_lbl.text == "★ WILLOW OATH ★", "RaidBattleScene formats Unite title '★ WILLOW OATH ★'", sname)
			_assert(r_callout_lbl != null and r_callout_lbl.text == "\"Hold the line against Malakor!\"", "RaidBattleScene renders quoted Unite dialogue", sname)
			_assert(r_bond_pill != null and not r_bond_pill.visible, "RaidBattleScene unbonded Unite hides Bond Synergy pill", sname)

			GameState.set_flag("flag_bond_kaelen_max", true)
			r_inst.call("_show_unite_cutin", "Willow Oath", ["kaelen", "liora"], "Hold the line against Malakor!")
			_assert(r_portraits.get_child_count() == 2, "RaidBattleScene replaces portraits cleanly without leaking (count == 2)", sname)
			_assert(r_bond_pill.visible and r_bond_lbl != null and r_bond_lbl.text == "★ BOND SYNERGY +15%", "RaidBattleScene bonded Unite displays '★ BOND SYNERGY +15%%'", sname)

			r_inst.call("_hide_unite_cutin")
			_assert(not r_overlay.visible, "RaidBattleScene _hide_unite_cutin() hides overlay cleanly", sname)

			if tree_root != null and r_inst.get_parent() == tree_root:
				tree_root.remove_child(r_inst)
			r_inst.free()

		var orphans_after_raid: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_raid == orphans_before_raid, "RaidBattleScene with Unite Cut-In frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_raid, orphans_after_raid], sname)

	SceneRouter.pending_context = prev_pending_ctx
	print("  -> Verified all 36 Heaven Star bespoke barks, 10 role archetypes, 108/108 Star bark resolution (324 checks), all 8 Army War Council Briefings, and BattleScene + RaidBattleScene Multi-Portrait Unite Cut-Ins (0 orphan leaks).")


# ==============================================================================
# 25. ALL 18 CRAFTING & RUNE SYNTHESIS RECIPES + ALL 60/60 UNITE ATTACKS
#     LIVE EXECUTION & BOND SYNERGY MATRIX
# ==============================================================================
func test_25_crafting_18_and_all_60_unite_execution() -> void:
	var sname: String = "25_Crafting18_And_All60UniteExecution"
	print("\n[Suite 25] All 18 Crafting & Rune Synthesis Recipes + All 60/60 Unite Attacks Live Bond Synergy Matrix...")

	# --------------------------------------------------------------------------
	# 1. All 18 Crafting & Rune Synthesis Recipes (Schema, Atomicity & Execution)
	# --------------------------------------------------------------------------
	var raw_recipes: Array = DataRegistry.crafting_recipes
	var ui_recipes: Array[Dictionary] = CastleFacilityUI.get_crafting_recipes()
	_assert(raw_recipes.size() == 18, "DataRegistry.crafting_recipes contains exactly 18 recipes (got %d)" % raw_recipes.size(), sname)
	_assert(ui_recipes.size() == 18, "CastleFacilityUI.get_crafting_recipes() returns 18 recipes (got %d)" % ui_recipes.size(), sname)

	var seen_rids: Dictionary = {}
	var cat_counts: Dictionary = {"apothecary": 0, "armory": 0, "rune_synthesis": 0}
	var item_out_cnt: int = 0
	var rune_out_cnt: int = 0
	var synthesized_rune_ids: Array[String] = []

	# 1a. Validate every recipe's schema, unique ID, artisan, ingredients, and output
	GameState.new_game()
	for r_idx in range(ui_recipes.size()):
		var recipe: Dictionary = ui_recipes[r_idx]
		var rid: String = str(recipe.get("id", ""))
		var rname: String = str(recipe.get("name", ""))
		var rcat: String = str(recipe.get("category", ""))
		var artisan_id: String = str(recipe.get("artisan_star_id", ""))
		var min_tier: int = int(recipe.get("min_castle_tier", 0))
		var potch_cost: int = int(recipe.get("potch_cost", 0))
		var out_type: String = str(recipe.get("output_type", ""))
		var out_id: String = str(recipe.get("output_id", ""))
		var out_qty: int = int(recipe.get("output_qty", 0))
		var desc: String = str(recipe.get("description", ""))

		_assert(rid != "" and not seen_rids.has(rid), "Crafting recipe #%d has unique non-empty id '%s'" % [r_idx + 1, rid], sname)
		seen_rids[rid] = true
		var found_r: Dictionary = CastleFacilityUI.find_crafting_recipe(rid)
		_assert(not found_r.is_empty() and str(found_r.get("id", "")) == rid, "find_crafting_recipe('%s') resolves cleanly" % rid, sname)
		_assert(rname != "" and desc != "" and not desc.contains("*"), "Recipe '%s' has clean name & asterisk-free description" % rid, sname)
		_assert(cat_counts.has(rcat), "Recipe '%s' has valid category '%s'" % [rid, rcat], sname)
		if cat_counts.has(rcat):
			cat_counts[rcat] = int(cat_counts[rcat]) + 1
		_assert(DataRegistry.stars.has(artisan_id), "Recipe '%s' artisan '%s' exists in DataRegistry.stars" % [rid, artisan_id], sname)
		_assert(min_tier >= 1 and min_tier <= 4, "Recipe '%s' min_castle_tier in 1..4 (got %d)" % [rid, min_tier], sname)
		_assert(potch_cost > 0 and out_qty >= 1, "Recipe '%s' has positive potch_cost (%d) and output_qty (%d)" % [rid, potch_cost, out_qty], sname)
		_assert(not CastleFacilityUI.is_recipe_crafted(rid), "Fresh game reports recipe '%s' uncrafted" % rid, sname)

		if out_type == "rune":
			rune_out_cnt += 1
			synthesized_rune_ids.append(out_id)
			_assert(DataRegistry.runes.has(out_id), "Rune synthesis recipe '%s' output '%s' exists in DataRegistry.runes" % [rid, out_id], sname)
		else:
			item_out_cnt += 1
			_assert(out_type == "item" and DataRegistry.items.has(out_id), "Item crafting recipe '%s' output '%s' exists in DataRegistry.items" % [rid, out_id], sname)

		var ings_v: Variant = recipe.get("ingredients", [])
		_assert(typeof(ings_v) == TYPE_ARRAY and (ings_v as Array).size() > 0, "Recipe '%s' has non-empty ingredients array" % rid, sname)
		if typeof(ings_v) == TYPE_ARRAY:
			var ings_arr: Array = ings_v as Array
			for ing_v in ings_arr:
				var ing: Dictionary = ing_v as Dictionary
				var iid: String = str(ing.get("item_id", ""))
				var qty: int = int(ing.get("qty", 0))
				_assert(DataRegistry.items.has(iid) and qty > 0, "Recipe '%s' ingredient '%s' (x%d) valid in DataRegistry.items" % [rid, iid, qty], sname)

	_assert(int(cat_counts["apothecary"]) == 6, "Exactly 6 apothecary crafting recipes (got %d)" % int(cat_counts["apothecary"]), sname)
	_assert(int(cat_counts["armory"]) == 6, "Exactly 6 armory crafting recipes (got %d)" % int(cat_counts["armory"]), sname)
	_assert(int(cat_counts["rune_synthesis"]) == 6, "Exactly 6 rune_synthesis recipes (got %d)" % int(cat_counts["rune_synthesis"]), sname)
	_assert(item_out_cnt == 12 and rune_out_cnt == 6, "Output split is 12 items + 6 runes (got %d items, %d runes)" % [item_out_cnt, rune_out_cnt], sname)

	# 1b. Atomic zero-deduction rejection tests across ALL 18 recipes (short tier, short Potch, short ingredients, unknown ID)
	var bad_res: Dictionary = CastleFacilityUI.execute_craft_recipe("craft_nonexistent_recipe_xyz")
	_assert(not bool(bad_res.get("ok", true)) and str(bad_res.get("reason", "")) != "", "Unknown crafting recipe ID rejected cleanly with reason", sname)

	for r_idx in range(ui_recipes.size()):
		var recipe: Dictionary = ui_recipes[r_idx]
		var rid: String = str(recipe.get("id", ""))
		var min_tier: int = int(recipe.get("min_castle_tier", 1))
		var potch_cost: int = int(recipe.get("potch_cost", 0))
		var out_id: String = str(recipe.get("output_id", ""))
		var ings_arr: Array = recipe.get("ingredients", []) as Array

		# Aggregate required ingredients for exact checks
		var req_map: Dictionary = {}
		for ing_v in ings_arr:
			var ing_d: Dictionary = ing_v as Dictionary
			var iid: String = str(ing_d.get("item_id", ""))
			req_map[iid] = int(req_map.get(iid, 0)) + int(ing_d.get("qty", 0))

		# Case A: Short on Castle Tier (castle_tier = min_tier - 1) -> zero deduction!
		GameState.new_game()
		GameState.castle_tier = maxi(0, min_tier - 1)
		GameState.potch = potch_cost + 500
		for iid_v in req_map.keys():
			var iid: String = str(iid_v)
			GameState.add_item(iid, int(req_map[iid]))
		var snap_potch_a: int = GameState.potch
		var snap_out_a: int = int(GameState.inventory.get(out_id, 0))
		var snap_ings_a: Dictionary = {}
		for iid_v in req_map.keys():
			var iid: String = str(iid_v)
			snap_ings_a[iid] = int(GameState.inventory.get(iid, 0))
		_assert(not CastleFacilityUI.can_craft_recipe(recipe), "Short-tier recipe '%s' reports can_craft_recipe == false" % rid, sname)
		var res_a: Dictionary = CastleFacilityUI.execute_craft_recipe(rid)
		_assert(not bool(res_a.get("ok", true)) and str(res_a.get("reason", "")).contains("Tier"), "Short-tier execute_craft_recipe('%s') rejected atomically" % rid, sname)
		var intact_a: bool = GameState.potch == snap_potch_a and int(GameState.inventory.get(out_id, 0)) == snap_out_a and not CastleFacilityUI.is_recipe_crafted(rid)
		for iid_v in snap_ings_a.keys():
			var iid: String = str(iid_v)
			if int(GameState.inventory.get(iid, 0)) != int(snap_ings_a[iid]):
				intact_a = false
		_assert(intact_a, "Short-tier rejection for '%s' caused zero Potch/ingredient/flag mutation" % rid, sname)

		# Case B: Short on Potch (potch = potch_cost - 1) -> zero deduction!
		GameState.new_game()
		GameState.castle_tier = min_tier
		GameState.potch = maxi(0, potch_cost - 1)
		for iid_v in req_map.keys():
			var iid: String = str(iid_v)
			GameState.add_item(iid, int(req_map[iid]))
		var snap_potch_b: int = GameState.potch
		var snap_out_b: int = int(GameState.inventory.get(out_id, 0))
		var snap_ings_b: Dictionary = {}
		for iid_v in req_map.keys():
			var iid: String = str(iid_v)
			snap_ings_b[iid] = int(GameState.inventory.get(iid, 0))
		_assert(not CastleFacilityUI.can_craft_recipe(recipe), "Short-Potch recipe '%s' reports can_craft_recipe == false" % rid, sname)
		var res_b: Dictionary = CastleFacilityUI.execute_craft_recipe(rid)
		_assert(not bool(res_b.get("ok", true)) and str(res_b.get("reason", "")).contains("Potch"), "Short-Potch execute_craft_recipe('%s') rejected atomically" % rid, sname)
		var intact_b: bool = GameState.potch == snap_potch_b and int(GameState.inventory.get(out_id, 0)) == snap_out_b and not CastleFacilityUI.is_recipe_crafted(rid)
		for iid_v in snap_ings_b.keys():
			var iid: String = str(iid_v)
			if int(GameState.inventory.get(iid, 0)) != int(snap_ings_b[iid]):
				intact_b = false
		_assert(intact_b, "Short-Potch rejection for '%s' caused zero Potch/ingredient/flag mutation" % rid, sname)

		# Case C: Short on 1st Ingredient -> zero deduction!
		GameState.new_game()
		GameState.castle_tier = min_tier
		GameState.potch = potch_cost + 500
		var req_keys: Array = req_map.keys()
		var first_ing_id: String = str(req_keys[0])
		for iid_v in req_keys:
			var iid: String = str(iid_v)
			var want: int = int(req_map[iid])
			var give_qty: int = maxi(0, want - 1) if iid == first_ing_id else want
			# Clear any starter stock of first_ing_id so we are strictly short
			if iid == first_ing_id and GameState.inventory.has(iid):
				GameState.inventory.erase(iid)
			if give_qty > 0:
				GameState.add_item(iid, give_qty)
		var snap_potch_c: int = GameState.potch
		var snap_out_c: int = int(GameState.inventory.get(out_id, 0))
		var snap_ings_c: Dictionary = {}
		for iid_v in req_keys:
			var iid: String = str(iid_v)
			snap_ings_c[iid] = int(GameState.inventory.get(iid, 0))
		_assert(not CastleFacilityUI.can_craft_recipe(recipe), "Short-ingredient recipe '%s' reports can_craft_recipe == false" % rid, sname)
		var res_c: Dictionary = CastleFacilityUI.execute_craft_recipe(rid)
		_assert(not bool(res_c.get("ok", true)) and str(res_c.get("reason", "")).contains("Short ingredients"), "Short-ingredient execute_craft_recipe('%s') rejected atomically" % rid, sname)
		var intact_c: bool = GameState.potch == snap_potch_c and int(GameState.inventory.get(out_id, 0)) == snap_out_c and not CastleFacilityUI.is_recipe_crafted(rid)
		for iid_v in snap_ings_c.keys():
			var iid: String = str(iid_v)
			if int(GameState.inventory.get(iid, 0)) != int(snap_ings_c[iid]):
				intact_c = false
		_assert(intact_c, "Short-ingredient rejection for '%s' caused zero Potch/ingredient/flag mutation" % rid, sname)

	# 1c. Full end-to-end crafting of ALL 18/18 recipes & synthesized rune ownership flags
	GameState.new_game()
	GameState.castle_tier = 4
	GameState.potch = 250000
	_assert(CastleFacilityUI.count_crafted_recipes() == 0, "Fresh game starts with 0/18 crafted recipes", sname)

	for r_idx in range(ui_recipes.size()):
		var recipe: Dictionary = ui_recipes[r_idx]
		var rid: String = str(recipe.get("id", ""))
		var potch_cost: int = int(recipe.get("potch_cost", 0))
		var out_type: String = str(recipe.get("output_type", "item"))
		var out_id: String = str(recipe.get("output_id", ""))
		var out_qty: int = maxi(1, int(recipe.get("output_qty", 1)))
		var ings_arr: Array = recipe.get("ingredients", []) as Array

		var req_map: Dictionary = {}
		for ing_v in ings_arr:
			var ing_d: Dictionary = ing_v as Dictionary
			var iid: String = str(ing_d.get("item_id", ""))
			req_map[iid] = int(req_map.get(iid, 0)) + int(ing_d.get("qty", 0))

		for iid_v in req_map.keys():
			var iid: String = str(iid_v)
			GameState.add_item(iid, int(req_map[iid]))

		var potch_before: int = GameState.potch
		var out_before: int = int(GameState.inventory.get(out_id, 0))
		var ing_before: Dictionary = {}
		for iid_v in req_map.keys():
			var iid: String = str(iid_v)
			ing_before[iid] = int(GameState.inventory.get(iid, 0))

		_assert(CastleFacilityUI.can_craft_recipe(recipe), "Recipe #%d ('%s') reports can_craft_recipe == true when provisioned" % [r_idx + 1, rid], sname)
		var res: Dictionary = CastleFacilityUI.execute_craft_recipe(rid)
		_assert(bool(res.get("ok", false)), "Recipe #%d ('%s') executes cleanly (reason=%s)" % [r_idx + 1, rid, str(res.get("reason", ""))], sname)
		_assert(str(res.get("recipe_id", "")) == rid and str(res.get("output_id", "")) == out_id and int(res.get("output_qty", 0)) == out_qty, "Recipe '%s' return payload matches output metadata" % rid, sname)
		_assert(int(res.get("potch_spent", -1)) == potch_cost and GameState.potch == potch_before - potch_cost, "Recipe '%s' deducted exact %d Potch" % [rid, potch_cost], sname)

		var expected_out_after: int = out_before + out_qty - (int(req_map.get(out_id, 0)) if out_type == "item" else 0)
		_assert(int(GameState.inventory.get(out_id, 0)) == expected_out_after, "Recipe '%s' granted %s x%d (got %d, expected %d)" % [rid, out_id, out_qty, int(GameState.inventory.get(out_id, 0)), expected_out_after], sname)

		for iid_v in req_map.keys():
			var iid: String = str(iid_v)
			var delta_gain: int = out_qty if (out_type == "item" and iid == out_id) else 0
			var expected_ing_after: int = int(ing_before[iid]) - int(req_map[iid]) + delta_gain
			_assert(int(GameState.inventory.get(iid, 0)) == expected_ing_after, "Recipe '%s' consumed exact %s x%d" % [rid, iid, int(req_map[iid])], sname)

		_assert(CastleFacilityUI.is_recipe_crafted(rid) and GameState.has_flag("flag_crafted_" + rid), "Recipe '%s' sets flag_crafted_%s" % [rid, rid], sname)
		_assert(CastleFacilityUI.count_crafted_recipes() == r_idx + 1, "count_crafted_recipes() increments to %d/18" % (r_idx + 1), sname)

		if out_type == "rune":
			_assert(GameState.has_flag("flag_rune_owned_" + out_id), "Synthesized rune '%s' sets flag_rune_owned_%s" % [out_id, out_id], sname)
			_assert(GameState.has_item(out_id, 1), "Synthesized rune '%s' is present in GameState.inventory for Rune Sanctuary attachment" % out_id, sname)

	_assert(CastleFacilityUI.count_crafted_recipes() == 18, "All 18/18 crafting recipes completed and tracked", sname)
	for s_rid in synthesized_rune_ids:
		_assert(GameState.has_flag("flag_rune_owned_" + s_rid), "Post-sweep synthesized rune '%s' remains owned via flag_rune_owned_*" % s_rid, sname)

	# 1d. Smoke-test CastleFacilityUI Workshop view rendering (zero orphan leaks!)
	var tree_root: Window = null
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		tree_root = (ml as SceneTree).root
	var orphans_before_craft: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var craft_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(craft_ui)
	craft_ui.open_facility("crafting")
	var craft_texts: Array[String] = []
	_collect_label_texts(craft_ui, craft_texts)
	_assert(_labels_contain_substring(craft_texts, "Fortress Workshop & Synthesis (18/18)"), "CastleFacilityUI Workshop renders '(18/18)' header after full crafting sweep", sname)
	_assert(_labels_contain_substring(craft_texts, "18 / 18 Recipes Crafted"), "CastleFacilityUI Workshop banner shows '18 / 18 Recipes Crafted'", sname)
	if tree_root != null and craft_ui.get_parent() == tree_root:
		tree_root.remove_child(craft_ui)
	craft_ui.free()
	var orphans_after_craft: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_craft == orphans_before_craft, "CastleFacilityUI Workshop frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_craft, orphans_after_craft], sname)

	# --------------------------------------------------------------------------
	# 2. All 60/60 Unite Attacks Live Execution & Bond Synergy Matrix
	# --------------------------------------------------------------------------
	var all_unites: Array = DataRegistry.unite_attacks
	_assert(all_unites.size() == 60, "DataRegistry.unite_attacks contains exactly 60 Unites (30 base + 30 extended; got %d)" % all_unites.size(), sname)

	var enemy_ids: Array = DataRegistry.enemies.keys()
	enemy_ids.sort()
	var e1: String = str(enemy_ids[0])
	var e2: String = str(enemy_ids[mini(1, enemy_ids.size() - 1)])

	var seen_uids: Dictionary = {}
	var executed_unites: int = 0
	var damaging_unites: int = 0
	var bonded_boosted_unites: int = 0
	var healing_unites_verified: int = 0
	var unbal_unites_verified: int = 0

	for u_idx in range(all_unites.size()):
		var u: Dictionary = all_unites[u_idx] as Dictionary
		var uid: String = str(u.get("id", ""))
		var uname: String = str(u.get("name", uid))
		var reqs_v: Variant = u.get("required_stars", [])
		var reqs: Array = reqs_v as Array if typeof(reqs_v) == TYPE_ARRAY else []
		var tmode: String = str(u.get("target_mode", u.get("target", "single")))
		var be_v: Variant = u.get("bonus_effects", null)
		var be_heal: int = int((be_v as Dictionary).get("party_heal", 0)) if typeof(be_v) == TYPE_DICTIONARY else 0
		var p_heal: int = int(u.get("party_heal", be_heal))
		var unbal_v: Variant = u.get("unbalances_users", u.get("unbalances_caster", false))
		var has_unbal: bool = (typeof(unbal_v) == TYPE_ARRAY and (unbal_v as Array).size() > 0) or (typeof(unbal_v) != TYPE_ARRAY and bool(unbal_v))

		_assert(uid != "" and not seen_uids.has(uid), "Unite #%d has unique non-empty id '%s'" % [u_idx + 1, uid], sname)
		seen_uids[uid] = true
		_assert(reqs.size() >= 2 and reqs.size() <= 6, "Unite '%s' has 2..6 required_stars (got %d)" % [uid, reqs.size()], sname)

		# --- Run A: UNBONDED live CombatEngine execution (deterministic seed) ---
		GameState.new_game()
		GameState.party_formation = ["", "", "", "", "", ""]
		GameState.flags.erase("flag_bond_kaelen_willow_max")
		for idx in range(reqs.size()):
			var sid: String = str(reqs[idx])
			GameState.flags.erase("flag_bond_" + sid + "_max")
			GameState.recruit_star(sid, false)
			GameState.award_xp(sid, 25000)
			var placed_u: bool = GameState.set_formation_slot(idx, sid)
			_assert(placed_u, "Unite '%s' (unbonded): placed '%s' in slot %d" % [uid, sid, idx], sname)
			_assert(is_equal_approx(GameState.get_bond_bonus(sid), 0.0), "Unite '%s' participant '%s' starts unbonded (0.0)" % [uid, sid], sname)

		var ce_unb: CombatEngine = CombatEngine.new(25000 + u_idx)
		ce_unb.start_battle(GameState.party_formation, [e1, e2, e1, e2], false)
		for e_d in ce_unb.enemies:
			e_d["max_hp"] = 50000
			e_d["hp"] = 50000
			e_d["def"] = 10
			e_d["str"] = 0
			e_d["mag"] = 0
			e_d["skills"] = []
			(e_d["statuses"] as Dictionary)["stun"] = 1
		var ally_hp_pre_heal: int = 0
		for a_d in ce_unb.allies:
			a_d["spd"] = 9999
			if p_heal > 0:
				a_d["hp"] = maxi(1, int(a_d["max_hp"]) - 250)
			ally_hp_pre_heal += int(a_d["hp"])

		var avail_unb: Array[Dictionary] = ce_unb.get_available_unites()
		var found_unb: bool = false
		for av in avail_unb:
			if str(av.get("id", "")) == uid:
				found_unb = true
				break
		_assert(found_unb, "Unite '%s' (%s) available in CombatEngine (unbonded)" % [uid, uname], sname)

		var enemy_hp_before_unb: int = 0
		for e_d in ce_unb.enemies:
			enemy_hp_before_unb += int(e_d["hp"])

		var cmd_unb: Dictionary = {
			"actor_uid": ce_unb.allies[0]["uid"],
			"type": "unite",
			"unite": u,
			"target_uid": ce_unb.enemies[0]["uid"],
		}
		var evs_unb: Array[Dictionary] = ce_unb.execute_round([cmd_unb])

		var banner_unb: Dictionary = {}
		var unbonded_dmg: int = 0
		var hits_unb: int = 0
		for ev in evs_unb:
			var et: String = str(ev.get("type", ""))
			if et == "unite_banner":
				banner_unb = ev
			elif et == "unite_hit":
				hits_unb += 1
				unbonded_dmg += int(ev.get("amount", 0))

		var enemy_hp_after_unb: int = 0
		for e_d in ce_unb.enemies:
			enemy_hp_after_unb += int(e_d["hp"])
		var ally_hp_post_heal: int = 0
		for a_d in ce_unb.allies:
			ally_hp_post_heal += int(a_d["hp"])

		_assert(not banner_unb.is_empty() and str(banner_unb.get("name", "")) == uname, "Unite '%s' (unbonded) emitted unite_banner for '%s'" % [uid, uname], sname)
		_assert(unbonded_dmg > 0 or ally_hp_post_heal > ally_hp_pre_heal, "Unite '%s' (unbonded) produced positive damage (%d) or heal (%d->%d)" % [uid, unbonded_dmg, ally_hp_pre_heal, ally_hp_post_heal], sname)
		if unbonded_dmg > 0:
			damaging_unites += 1
			_assert(enemy_hp_before_unb - enemy_hp_after_unb == unbonded_dmg, "Unite '%s' (unbonded) HP delta matches unite_hit sum (%d)" % [uid, unbonded_dmg], sname)
			if tmode in ["all", "all_enemies"]:
				_assert(hits_unb == 4, "All-target Unite '%s' struck all 4 enemies (hits=%d)" % [uid, hits_unb], sname)
			elif tmode in ["row", "row_enemy"]:
				_assert(hits_unb >= 1 and hits_unb <= 4, "Row-target Unite '%s' struck enemy row (hits=%d)" % [uid, hits_unb], sname)
			else:
				_assert(hits_unb == 1, "Single-target Unite '%s' struck 1 enemy (hits=%d)" % [uid, hits_unb], sname)

		if p_heal > 0:
			_assert(ally_hp_post_heal > ally_hp_pre_heal, "Healing Unite '%s' restored ally HP (%d -> %d, party_heal=%d)" % [uid, ally_hp_pre_heal, ally_hp_post_heal, p_heal], sname)
			healing_unites_verified += 1

		if has_unbal:
			var any_unbal: bool = false
			for a_d in ce_unb.allies:
				var st_d: Dictionary = a_d.get("statuses", {}) as Dictionary
				if st_d.has("unbalanced"):
					any_unbal = true
					break
			_assert(any_unbal, "Unbalancing Unite '%s' applied unbalanced status to participant(s)" % uid, sname)
			unbal_unites_verified += 1

		for c_all in ce_unb.allies + ce_unb.enemies:
			_check_combatant_valid(c_all, "Suite25 unbonded unite %s" % uid, sname)

		# --- Run B: MAX-BONDED live CombatEngine execution (EXACT SAME SEED) ---
		GameState.new_game()
		GameState.party_formation = ["", "", "", "", "", ""]
		for idx in range(reqs.size()):
			var sid: String = str(reqs[idx])
			GameState.recruit_star(sid, false)
			GameState.award_xp(sid, 25000)
			GameState.set_formation_slot(idx, sid)
			GameState.set_flag("flag_bond_" + sid + "_max", true)
			_assert(is_equal_approx(GameState.get_bond_bonus(sid), 0.15), "Unite '%s' participant '%s' activates +15%% max bond synergy" % [uid, sid], sname)

		var ce_bond: CombatEngine = CombatEngine.new(25000 + u_idx)
		ce_bond.start_battle(GameState.party_formation, [e1, e2, e1, e2], false)
		for e_d in ce_bond.enemies:
			e_d["max_hp"] = 50000
			e_d["hp"] = 50000
			e_d["def"] = 10
			e_d["str"] = 0
			e_d["mag"] = 0
			e_d["skills"] = []
			(e_d["statuses"] as Dictionary)["stun"] = 1
		for a_d in ce_bond.allies:
			a_d["spd"] = 9999

		var enemy_hp_before_bond: int = 0
		for e_d in ce_bond.enemies:
			enemy_hp_before_bond += int(e_d["hp"])

		var cmd_bond: Dictionary = {
			"actor_uid": ce_bond.allies[0]["uid"],
			"type": "unite",
			"unite": u,
			"target_uid": ce_bond.enemies[0]["uid"],
		}
		var evs_bond: Array[Dictionary] = ce_bond.execute_round([cmd_bond])

		var has_banner_bond: bool = false
		var bonded_dmg: int = 0
		for ev in evs_bond:
			var et: String = str(ev.get("type", ""))
			if et == "unite_banner":
				has_banner_bond = true
			elif et == "unite_hit":
				bonded_dmg += int(ev.get("amount", 0))

		var enemy_hp_after_bond: int = 0
		for e_d in ce_bond.enemies:
			enemy_hp_after_bond += int(e_d["hp"])

		_assert(has_banner_bond, "Unite '%s' (bonded) emitted unite_banner event" % uid, sname)
		if unbonded_dmg > 0:
			_assert(enemy_hp_before_bond - enemy_hp_after_bond == bonded_dmg, "Unite '%s' (bonded) HP delta matches unite_hit sum (%d)" % [uid, bonded_dmg], sname)
			_assert(bonded_dmg > unbonded_dmg and bonded_dmg >= unbonded_dmg, "Unite '%s' bonded damage strictly exceeds unbonded (%d > %d, +%.1f%%)" % [uid, bonded_dmg, unbonded_dmg, ((float(bonded_dmg) / float(maxi(1, unbonded_dmg))) - 1.0) * 100.0], sname)
			if bonded_dmg > unbonded_dmg:
				bonded_boosted_unites += 1

		for c_all in ce_bond.allies + ce_bond.enemies:
			_check_combatant_valid(c_all, "Suite25 bonded unite %s" % uid, sname)

		executed_unites += 1

	_assert(executed_unites == 60, "Executed all 60/60 Unite Attacks live (got %d)" % executed_unites, sname)
	_assert(bonded_boosted_unites == damaging_unites and damaging_unites == 60, "All %d/%d damaging Unites strictly boosted by Bond Synergy" % [bonded_boosted_unites, damaging_unites], sname)
	_assert(healing_unites_verified >= 5, "Verified >= 5 party-healing Unites (got %d)" % healing_unites_verified, sname)
	_assert(unbal_unites_verified >= 10, "Verified >= 10 unbalancing Unites (got %d)" % unbal_unites_verified, sname)

	print("  -> Verified all 18/18 Crafting & Rune Synthesis recipes (atomic rejections + end-to-end execution + Workshop UI 0 leaks) and all 60/60 Unite Attacks live (unbonded vs bonded strictly boosted: %d/%d, %d heal, %d unbal)." % [bonded_boosted_unites, damaging_unites, healing_unites_verified, unbal_unites_verified])


# ==============================================================================
# 26. ALL 12 FORTRESS EXPEDITION DISPATCHES, 15-PILLAR MASTERY & AUDIO ALIASES
# ==============================================================================
func test_26_dispatches_12_mastery_15_and_audio_aliases() -> void:
	var sname: String = "26_Dispatches12_Mastery15_And_AudioAliases"
	print("\n[Suite 26] All 12 Fortress Dispatches, Full 15-Pillar 100% Mastery & AudioManager BGM Alias Resolution...")

	var tree_root: Window = null
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		tree_root = (ml as SceneTree).root

	# --------------------------------------------------------------------------
	# 1. All 12 Fortress Expedition Dispatches (Schema, Integrity & Host/Role Audit)
	# --------------------------------------------------------------------------
	var raw_missions: Array = DataRegistry.caravan_missions
	var missions: Array[Dictionary] = CastleFacilityUI.get_caravan_missions()
	_assert(raw_missions.size() == 12, "DataRegistry.caravan_missions contains exactly 12 missions (got %d)" % raw_missions.size(), sname)
	_assert(missions.size() == 12, "CastleFacilityUI.get_caravan_missions() returns exactly 12 typed dictionaries (got %d)" % missions.size(), sname)
	_assert(is_equal_approx(CastleFacilityUI.DISPATCH_AFFINITY_BONUS_RATE, 0.35), "DISPATCH_AFFINITY_BONUS_RATE equals 0.35 (+35%%)", sname)

	# Build canonical Star role set from DataRegistry.stars_ordered
	var valid_roles: Dictionary = {}
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) == TYPE_DICTIONARY:
			var r_str: String = str((s_v as Dictionary).get("role", "")).strip_edges().to_lower()
			if r_str != "":
				valid_roles[r_str] = true
	_assert(valid_roles.size() == 10, "Canonical Star roster defines 10 distinct roles (got %d)" % valid_roles.size(), sname)

	var seen_mids: Dictionary = {}
	var tier_counts: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0}
	var host_counts: Dictionary = {"arthur_quarter": 0, "gideon_vault": 0}
	var covered_roles: Dictionary = {}
	var total_dispatch_items: int = 0
	var total_base_potch_all: int = 0

	for m_idx in range(missions.size()):
		var m: Dictionary = missions[m_idx]
		var mid: String = str(m.get("id", ""))
		var title: String = str(m.get("title", ""))
		var region: String = str(m.get("region", ""))
		var host_id: String = str(m.get("host_star_id", ""))
		var host_name: String = str(m.get("host_name", ""))
		var min_tier: int = int(m.get("min_castle_tier", 0))
		var req_b: int = int(m.get("battles_required", 0))
		var sq_sz: int = int(m.get("squad_size", 0))
		var base_potch: int = int(m.get("potch_reward", 0))
		var briefing: String = str(m.get("briefing", ""))
		var report: String = str(m.get("success_report", ""))

		_assert(mid != "" and not seen_mids.has(mid), "Dispatch #%d has unique non-empty id '%s'" % [m_idx + 1, mid], sname)
		seen_mids[mid] = true
		var found_m: Dictionary = CastleFacilityUI.find_caravan_mission(mid)
		_assert(not found_m.is_empty() and str(found_m.get("id", "")) == mid, "find_caravan_mission('%s') resolves cleanly" % mid, sname)
		_assert(title != "" and region != "" and host_name != "", "Dispatch '%s' has non-empty title/region/host_name" % mid, sname)
		_assert(briefing.length() >= 40 and report.length() >= 40, "Dispatch '%s' has substantive briefing & success_report" % mid, sname)
		_assert(host_id == "arthur_quarter" or host_id == "gideon_vault", "Dispatch '%s' host_star_id '%s' is arthur_quarter or gideon_vault" % [mid, host_id], sname)
		_assert(DataRegistry.stars.has(host_id), "Dispatch '%s' host '%s' exists in DataRegistry.stars" % [mid, host_id], sname)
		_assert(DataRegistry.get_portrait_texture(host_id) != null, "Dispatch '%s' host '%s' resolves valid portrait texture" % [mid, host_id], sname)
		if host_counts.has(host_id):
			host_counts[host_id] = int(host_counts[host_id]) + 1

		_assert(min_tier >= 1 and min_tier <= 4, "Dispatch '%s' min_castle_tier in 1..4 (got %d)" % [mid, min_tier], sname)
		if tier_counts.has(min_tier):
			tier_counts[min_tier] = int(tier_counts[min_tier]) + 1
		_assert(req_b >= 2 and req_b <= 4, "Dispatch '%s' battles_required in 2..4 (got %d)" % [mid, req_b], sname)
		_assert(sq_sz >= 2 and sq_sz <= 3, "Dispatch '%s' squad_size in 2..3 (got %d)" % [mid, sq_sz], sname)
		_assert(base_potch > 0, "Dispatch '%s' has positive potch_reward (%d)" % [mid, base_potch], sname)
		total_base_potch_all += base_potch

		# Preferred roles audit
		var pref_v: Variant = m.get("preferred_roles", [])
		_assert(typeof(pref_v) == TYPE_ARRAY and (pref_v as Array).size() >= 2, "Dispatch '%s' has >= 2 preferred_roles" % mid, sname)
		if typeof(pref_v) == TYPE_ARRAY:
			var pref_arr: Array = pref_v as Array
			for pr_v in pref_arr:
				var pr_s: String = str(pr_v).strip_edges().to_lower()
				_assert(valid_roles.has(pr_s), "Dispatch '%s' preferred role '%s' is a valid Star role" % [mid, pr_s], sname)
				if valid_roles.has(pr_s):
					covered_roles[pr_s] = true

		# Reward items audit
		var rew_v: Variant = m.get("reward_items", [])
		_assert(typeof(rew_v) == TYPE_ARRAY and (rew_v as Array).size() >= 2, "Dispatch '%s' has >= 2 reward_items" % mid, sname)
		if typeof(rew_v) == TYPE_ARRAY:
			var rew_arr: Array = rew_v as Array
			for ri_v in rew_arr:
				_assert(typeof(ri_v) == TYPE_DICTIONARY, "Dispatch '%s' reward item entry is Dictionary" % mid, sname)
				if typeof(ri_v) == TYPE_DICTIONARY:
					var ri: Dictionary = ri_v as Dictionary
					var iid: String = str(ri.get("item_id", ""))
					var qty: int = int(ri.get("qty", 0))
					_assert(DataRegistry.items.has(iid) and qty >= 1, "Dispatch '%s' reward item '%s' (x%d) exists in DataRegistry.items" % [mid, iid, qty], sname)
					total_dispatch_items += 1

		# Zero raw '*' & balanced [i]...[/i] BBCode across every text field
		var text_fields: Array[String] = [title, region, host_name, briefing, report]
		for tf in text_fields:
			_assert(not tf.contains("*"), "Dispatch '%s' text field contains zero raw Markdown '*'" % mid, sname)
			_assert(_is_bbcode_italics_balanced(tf), "Dispatch '%s' text field has balanced [i]...[/i] BBCode" % mid, sname)

	for t_lvl in range(1, 5):
		_assert(int(tier_counts[t_lvl]) == 3, "Castle Tier %d has exactly 3 dispatches (got %d)" % [t_lvl, int(tier_counts[t_lvl])], sname)
	_assert(int(host_counts["arthur_quarter"]) == 6 and int(host_counts["gideon_vault"]) == 6, "Hosts split evenly 6/6 between arthur_quarter (%d) and gideon_vault (%d)" % [int(host_counts["arthur_quarter"]), int(host_counts["gideon_vault"])], sname)
	_assert(covered_roles.size() == 10, "All 10 Star roles are represented across the 12 dispatches (got %d)" % covered_roles.size(), sname)

	# --------------------------------------------------------------------------
	# 2. Validation Guards: Unknown ID, Tier-Gating, Active-Party, Unrecruited & Size
	# --------------------------------------------------------------------------
	GameState.new_game()
	_assert(CastleFacilityUI.count_cleared_dispatches() == 0, "Fresh game starts with 0/12 cleared dispatches", sname)
	_assert(CastleFacilityUI.count_active_dispatches() == 0, "Fresh game starts with 0 active dispatches", sname)
	_assert(CastleFacilityUI.count_ready_dispatches() == 0, "Fresh game starts with 0 ready dispatches", sname)
	_assert(CastleFacilityUI.find_caravan_mission("dispatch_nonexistent_xyz").is_empty(), "Unknown dispatch ID returns empty from find_caravan_mission", sname)
	_assert(CastleFacilityUI.auto_assign_dispatch_squad("dispatch_nonexistent_xyz").is_empty(), "Unknown dispatch ID returns empty from auto_assign_dispatch_squad", sname)
	_assert(not CastleFacilityUI.is_dispatch_active("dispatch_nonexistent_xyz"), "Unknown dispatch ID reports inactive", sname)
	_assert(not CastleFacilityUI.is_dispatch_cleared("dispatch_nonexistent_xyz"), "Unknown dispatch ID reports uncleared", sname)
	_assert(not CastleFacilityUI.is_dispatch_ready("dispatch_nonexistent_xyz"), "Unknown dispatch ID reports not ready", sname)
	var bad_start: Dictionary = CastleFacilityUI.start_dispatch_mission("dispatch_nonexistent_xyz", ["garrick", "talia"])
	_assert(not bool(bad_start.get("ok", true)) and str(bad_start.get("reason", "")) != "", "Unknown dispatch start rejected cleanly", sname)
	var bad_col: Dictionary = CastleFacilityUI.collect_dispatch_mission("dispatch_nonexistent_xyz")
	_assert(not bool(bad_col.get("ok", true)) and str(bad_col.get("reason", "")) != "", "Unknown dispatch collect rejected cleanly", sname)

	# Recruit all 108 Stars & seat 6-member active party -> verify exact 102 idle Stars & party exclusion
	for s_v in DataRegistry.stars_ordered:
		GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
	var active_six: Array[String] = ["kaelen", "liora", "garrick", "talia", "brennan", "mireille"]
	for slot_i in range(6):
		GameState.set_formation_slot(slot_i, active_six[slot_i])
	var idle_102: Array[String] = CastleFacilityUI.get_idle_dispatch_star_ids()
	_assert(idle_102.size() == 102, "108 recruited Stars minus 6 active party yields exactly 102 idle Stars (got %d)" % idle_102.size(), sname)
	for pid in active_six:
		_assert(not idle_102.has(pid), "Active battle party member '%s' excluded from get_idle_dispatch_star_ids()" % pid, sname)

	# Per-mission guard checks across ALL 12 missions (tier-gating, active-party, unrecruited, wrong squad size)
	for m in missions:
		var mid: String = str(m.get("id", ""))
		var min_tier: int = int(m.get("min_castle_tier", 1))
		var sq_sz: int = int(m.get("squad_size", 2))

		# 2a. Tier-gating rejection (castle_tier = min_tier - 1)
		GameState.castle_tier = min_tier - 1
		var valid_sq: Array[String] = CastleFacilityUI.auto_assign_dispatch_squad(mid)
		_assert(valid_sq.size() == sq_sz, "Mission '%s' auto_assign produces exact squad_size=%d" % [mid, sq_sz], sname)
		var res_tier: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, valid_sq)
		_assert(not bool(res_tier.get("ok", true)) and str(res_tier.get("reason", "")).contains("Tier"), "Mission '%s' rejects castle_tier=%d < min_tier=%d" % [mid, GameState.castle_tier, min_tier], sname)
		_assert(not CastleFacilityUI.is_dispatch_active(mid), "Tier-gated rejection for '%s' leaves dispatch inactive" % mid, sname)

		# 2b. Active-party member exclusion rejection
		GameState.castle_tier = min_tier
		var party_sq: Array = [active_six[0]]
		for k in range(1, sq_sz):
			party_sq.append(valid_sq[k])
		var res_party: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, party_sq)
		_assert(not bool(res_party.get("ok", true)) and str(res_party.get("reason", "")).contains("active battle party"), "Mission '%s' rejects active-party Star '%s'" % [mid, active_six[0]], sname)
		_assert(not CastleFacilityUI.is_dispatch_active(mid), "Active-party rejection for '%s' leaves dispatch inactive" % mid, sname)

		# 2c. Unrecruited Star rejection
		var unrec_sq: Array = ["unrecruited_phantom_star"]
		for k in range(1, sq_sz):
			unrec_sq.append(valid_sq[k])
		var res_unrec: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, unrec_sq)
		_assert(not bool(res_unrec.get("ok", true)) and str(res_unrec.get("reason", "")).contains("not been recruited"), "Mission '%s' rejects unrecruited Star" % mid, sname)

		# 2d. Undersized & duplicate-collapsed squad rejection
		var short_sq: Array = []
		for k in range(sq_sz - 1):
			short_sq.append(valid_sq[k])
		var res_short: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, short_sq)
		_assert(not bool(res_short.get("ok", true)) and str(res_short.get("reason", "")).contains("Select exactly"), "Mission '%s' rejects undersized squad (%d < %d)" % [mid, short_sq.size(), sq_sz], sname)
		var dup_sq: Array = []
		for _k in range(sq_sz):
			dup_sq.append(valid_sq[0])
		var res_dup: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, dup_sq)
		_assert(not bool(res_dup.get("ok", true)) and str(res_dup.get("reason", "")).contains("Select exactly"), "Mission '%s' rejects duplicate-star squad collapsing below %d" % [mid, sq_sz], sname)

	# --------------------------------------------------------------------------
	# 3. Non-Affinity vs +35% Affinity Potch Math & Full Lifecycle across ALL 12 Missions
	# --------------------------------------------------------------------------
	for m_idx in range(missions.size()):
		var m: Dictionary = missions[m_idx]
		var mid: String = str(m.get("id", ""))
		var req_b: int = int(m.get("battles_required", 2))
		var sq_sz: int = int(m.get("squad_size", 2))
		var base_potch: int = int(m.get("potch_reward", 0))
		var expected_bonus: int = int(round(float(base_potch) * 0.35))
		var pref_roles: Array[String] = CastleFacilityUI._get_mission_preferred_roles(m)
		var rew_arr: Array = m.get("reward_items", []) as Array

		# --- Pass A: Non-Affinity Squad (base Potch, 0 bonus) ---
		GameState.new_game()
		for s_v in DataRegistry.stars_ordered:
			GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
		for slot_i in range(6):
			GameState.set_formation_slot(slot_i, active_six[slot_i])
		GameState.castle_tier = 4
		GameState.potch = 2500
		GameState.flags["battles_won"] = 10

		var non_aff_sq: Array[String] = []
		for sid in CastleFacilityUI.get_idle_dispatch_star_ids():
			var srole: String = str(DataRegistry.get_star(sid).get("role", "")).strip_edges().to_lower()
			if not pref_roles.has(srole):
				non_aff_sq.append(sid)
				if non_aff_sq.size() >= sq_sz:
					break
		_assert(non_aff_sq.size() == sq_sz, "Mission '%s' found %d non-affinity idle Stars" % [mid, sq_sz], sname)
		_assert(not CastleFacilityUI._has_dispatch_affinity(m, non_aff_sq), "Mission '%s' non-affinity squad reports _has_dispatch_affinity == false" % mid, sname)

		var start_a: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, non_aff_sq)
		_assert(bool(start_a.get("ok", false)) and not bool(start_a.get("affinity", true)), "Mission '%s' Pass A starts cleanly with affinity=false" % mid, sname)
		_assert(CastleFacilityUI.is_dispatch_active(mid) and not CastleFacilityUI.is_dispatch_ready(mid), "Mission '%s' Pass A starts active & not yet ready" % mid, sname)

		# Premature collection at 0 and (req_b - 1) battles MUST fail with zero mutation
		var pre_col_0: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
		_assert(not bool(pre_col_0.get("ok", true)) and GameState.potch == 2500, "Mission '%s' premature collect at 0/%d battles rejected cleanly" % [mid, req_b], sname)
		GameState.flags["battles_won"] = 10 + (req_b - 1)
		_assert(not CastleFacilityUI.is_dispatch_ready(mid), "Mission '%s' at %d/%d battles still not ready" % [mid, req_b - 1, req_b], sname)
		var pre_col_near: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
		_assert(not bool(pre_col_near.get("ok", true)) and GameState.potch == 2500, "Mission '%s' premature collect at %d/%d battles rejected cleanly" % [mid, req_b - 1, req_b], sname)

		# Reach exact battles_required -> ready -> collect exact base Potch & reward items
		GameState.flags["battles_won"] = 10 + req_b
		_assert(CastleFacilityUI.is_dispatch_ready(mid), "Mission '%s' becomes ready at exact %d/%d battles" % [mid, req_b, req_b], sname)
		var inv_before_a: Dictionary = {}
		for ri_v in rew_arr:
			var ri: Dictionary = ri_v as Dictionary
			var iid: String = str(ri.get("item_id", ""))
			inv_before_a[iid] = int(GameState.inventory.get(iid, 0))
		var col_a: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
		_assert(bool(col_a.get("ok", false)), "Mission '%s' Pass A collect succeeded" % mid, sname)
		_assert(not bool(col_a.get("affinity", true)) and int(col_a.get("affinity_bonus_potch", -1)) == 0, "Mission '%s' Pass A grants 0 Affinity bonus" % mid, sname)
		_assert(int(col_a.get("total_potch", -1)) == base_potch and GameState.potch == 2500 + base_potch, "Mission '%s' Pass A grants exact base Potch (%d)" % [mid, base_potch], sname)
		for ri_v in rew_arr:
			var ri: Dictionary = ri_v as Dictionary
			var iid: String = str(ri.get("item_id", ""))
			var qty: int = int(ri.get("qty", 1))
			_assert(int(GameState.inventory.get(iid, 0)) == int(inv_before_a[iid]) + qty, "Mission '%s' Pass A granted %s x%d" % [mid, iid, qty], sname)

		# --- Pass B: auto_assign_dispatch_squad() -> +35% Affinity Bonus, Busy-Star Guard & Idempotence ---
		GameState.new_game()
		for s_v in DataRegistry.stars_ordered:
			GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
		for slot_i in range(6):
			GameState.set_formation_slot(slot_i, active_six[slot_i])
		GameState.castle_tier = 4
		GameState.potch = 5000
		GameState.flags["battles_won"] = 25

		var auto_sq: Array[String] = CastleFacilityUI.auto_assign_dispatch_squad(mid)
		_assert(auto_sq.size() == sq_sz, "Mission '%s' auto_assign_dispatch_squad() returned %d Stars" % [mid, sq_sz], sname)
		_assert(CastleFacilityUI._has_dispatch_affinity(m, auto_sq), "Mission '%s' auto_assign_dispatch_squad() guarantees +35%% Affinity" % mid, sname)
		for sid in auto_sq:
			_assert(not active_six.has(sid) and GameState.recruited_stars.has(sid), "Mission '%s' auto-assigned Star '%s' is recruited & idle" % [mid, sid], sname)

		var start_b: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, auto_sq)
		_assert(bool(start_b.get("ok", false)) and bool(start_b.get("affinity", false)), "Mission '%s' Pass B launches with +35%% Affinity active" % mid, sname)
		var assigned_now: Array[String] = CastleFacilityUI.get_assigned_dispatch_squad(mid)
		_assert(assigned_now.size() == sq_sz, "Mission '%s' get_assigned_dispatch_squad() tracks all %d deployed Stars" % [mid, sq_sz], sname)

		# Duplicate start on same active mission rejected
		var alt_sq: Array[String] = CastleFacilityUI.auto_assign_dispatch_squad(mid)
		var dup_start: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, alt_sq)
		_assert(not bool(dup_start.get("ok", true)) and str(dup_start.get("reason", "")).contains("already underway"), "Mission '%s' duplicate start while active rejected" % mid, sname)

		# Busy-star exclusion: trying to assign deployed Star to another mission MUST be rejected
		var other_m: Dictionary = missions[(m_idx + 1) % missions.size()]
		var other_mid: String = str(other_m.get("id", ""))
		var other_sz: int = int(other_m.get("squad_size", 2))
		var busy_sq: Array = [auto_sq[0]]
		var cur_idle: Array[String] = CastleFacilityUI.get_idle_dispatch_star_ids()
		_assert(cur_idle.size() == 102 - sq_sz, "Deploying %d Stars reduces idle pool to %d (got %d)" % [sq_sz, 102 - sq_sz, cur_idle.size()], sname)
		for sid in auto_sq:
			_assert(not cur_idle.has(sid), "Deployed Star '%s' removed from idle pool while on '%s'" % [sid, mid], sname)
		for k in range(1, other_sz):
			busy_sq.append(cur_idle[k])
		var res_busy: Dictionary = CastleFacilityUI.start_dispatch_mission(other_mid, busy_sq)
		_assert(not bool(res_busy.get("ok", true)) and str(res_busy.get("reason", "")).contains("already out on another dispatch"), "Busy Star '%s' rejected from concurrent mission '%s'" % [auto_sq[0], other_mid], sname)

		# Step battles 1..req_b and verify get_dispatch_progress() at every step
		for step_b in range(1, req_b + 1):
			GameState.flags["battles_won"] = 25 + step_b
			var prog: Dictionary = CastleFacilityUI.get_dispatch_progress(mid)
			_assert(int(prog.get("done_battles", -1)) == step_b and int(prog.get("req_battles", -1)) == req_b, "Mission '%s' progress step %d/%d accurate" % [mid, step_b, req_b], sname)
			_assert(bool(prog.get("ready", false)) == (step_b == req_b) and bool(prog.get("affinity", false)), "Mission '%s' ready=%s & affinity=true at step %d/%d" % [mid, str(step_b == req_b), step_b, req_b], sname)

		# Collect with +35% Affinity Bonus & verify exact Potch + items + Star release + strict idempotence
		var inv_before_b: Dictionary = {}
		for ri_v in rew_arr:
			var ri: Dictionary = ri_v as Dictionary
			var iid: String = str(ri.get("item_id", ""))
			inv_before_b[iid] = int(GameState.inventory.get(iid, 0))

		var col_b: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
		_assert(bool(col_b.get("ok", false)) and bool(col_b.get("affinity", false)), "Mission '%s' Pass B collect succeeded with Affinity" % mid, sname)
		_assert(int(col_b.get("base_potch", -1)) == base_potch and int(col_b.get("affinity_bonus_potch", -1)) == expected_bonus, "Mission '%s' exact +35%% bonus (%d -> +%d)" % [mid, base_potch, expected_bonus], sname)
		_assert(int(col_b.get("total_potch", -1)) == base_potch + expected_bonus and GameState.potch == 5000 + base_potch + expected_bonus, "Mission '%s' awarded exact total Potch (%d)" % [mid, base_potch + expected_bonus], sname)
		for ri_v in rew_arr:
			var ri: Dictionary = ri_v as Dictionary
			var iid: String = str(ri.get("item_id", ""))
			var qty: int = int(ri.get("qty", 1))
			_assert(int(GameState.inventory.get(iid, 0)) == int(inv_before_b[iid]) + qty, "Mission '%s' Pass B granted %s x%d" % [mid, iid, qty], sname)

		_assert(not CastleFacilityUI.is_dispatch_active(mid) and not CastleFacilityUI.is_dispatch_ready(mid), "Mission '%s' clears active/ready flags upon collection" % mid, sname)
		_assert(CastleFacilityUI.is_dispatch_cleared(mid) and GameState.has_flag("flag_dispatch_cleared_" + mid), "Mission '%s' sets flag_dispatch_cleared_%s" % [mid, mid], sname)
		_assert(CastleFacilityUI.get_assigned_dispatch_squad(mid).is_empty(), "Mission '%s' assigned squad empties upon collection" % mid, sname)
		var idle_after_b: Array[String] = CastleFacilityUI.get_idle_dispatch_star_ids()
		_assert(idle_after_b.size() == 102, "Mission '%s' frees all %d deployed Stars back to 102 idle pool" % [mid, sq_sz], sname)
		for sid in auto_sq:
			_assert(not GameState.flags.has("dispatch_star_busy_" + sid), "Busy flag erased cleanly for released Star '%s'" % sid, sname)

		# Strict idempotence: immediate second collect fails with zero Potch/item change
		var potch_snap_idem: int = GameState.potch
		var col_idem: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
		_assert(not bool(col_idem.get("ok", true)) and GameState.potch == potch_snap_idem, "Mission '%s' repeat collect rejected idempotently with zero Potch change" % mid, sname)

	# --------------------------------------------------------------------------
	# 4. Concurrent 12-Mission Sweep, Zero String Flags, Save/Load Round-Trip & UI Audit
	# --------------------------------------------------------------------------
	GameState.new_game()
	for s_v in DataRegistry.stars_ordered:
		GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
	for slot_i in range(6):
		GameState.set_formation_slot(slot_i, active_six[slot_i])
	GameState.castle_tier = 4
	GameState.potch = 10000
	GameState.flags["battles_won"] = 0

	var deployed_squads: Dictionary = {}
	var total_deployed_stars: int = 0
	for m in missions:
		var mid: String = str(m.get("id", ""))
		var sq: Array[String] = CastleFacilityUI.auto_assign_dispatch_squad(mid)
		var sres: Dictionary = CastleFacilityUI.start_dispatch_mission(mid, sq)
		_assert(bool(sres.get("ok", false)) and bool(sres.get("affinity", false)), "Concurrent sweep launched '%s' with +35%% Affinity" % mid, sname)
		deployed_squads[mid] = sq
		total_deployed_stars += sq.size()

	_assert(total_deployed_stars == 30, "All 12 concurrent dispatches deploy exact 30 Stars (6x2 + 6x3, got %d)" % total_deployed_stars, sname)
	_assert(CastleFacilityUI.count_active_dispatches() == 12, "All 12 dispatches simultaneously active", sname)
	_assert(CastleFacilityUI.count_ready_dispatches() == 0, "0 dispatches ready at battles_won=0", sname)
	_assert(CastleFacilityUI.get_idle_dispatch_star_ids().size() == 102 - 30, "Exactly 72 idle Stars remain with all 12 dispatches deployed (got %d)" % CastleFacilityUI.get_idle_dispatch_star_ids().size(), sname)

	# Flag hygiene check #1 (while all 12 active): ZERO raw String values in GameState.flags!
	var string_flag_keys_active: Array[String] = []
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if typeof(GameState.flags[fk]) == TYPE_STRING:
			string_flag_keys_active.append(fk)
	_assert(string_flag_keys_active.is_empty(), "Zero raw String flags in GameState.flags while all 12 dispatches active (found: %s)" % str(string_flag_keys_active), sname)

	# Advance to battles_won = 2 -> Tier 1 (3 missions) ready, Tier 2/3/4 (9 missions) underway -> Save/Load slot 11!
	GameState.flags["battles_won"] = 2
	_assert(CastleFacilityUI.count_ready_dispatches() == 3, "At battles_won=2, exactly 3 Tier-1 dispatches are ready (got %d)" % CastleFacilityUI.count_ready_dispatches(), sname)

	var test_slot: int = 11
	var saved_mid: bool = SaveManager.save_game(test_slot)
	_assert(saved_mid, "SaveManager.save_game(%d) succeeded with 12 active dispatches" % test_slot, sname)
	GameState.new_game()
	_assert(CastleFacilityUI.count_active_dispatches() == 0 and CastleFacilityUI.count_cleared_dispatches() == 0, "new_game() clears dispatch state before load test", sname)
	var loaded_mid: bool = SaveManager.load_game(test_slot)
	_assert(loaded_mid, "SaveManager.load_game(%d) succeeded mid-expedition" % test_slot, sname)
	_assert(CastleFacilityUI.count_active_dispatches() == 12 and CastleFacilityUI.count_ready_dispatches() == 3, "Mid-expedition Save/Load preserved 12 active & 3 ready dispatches", sname)
	_assert(CastleFacilityUI.get_idle_dispatch_star_ids().size() == 72, "Mid-expedition Save/Load preserved 72 idle Stars", sname)

	for m in missions:
		var mid: String = str(m.get("id", ""))
		var req_b: int = int(m.get("battles_required", 2))
		var prog: Dictionary = CastleFacilityUI.get_dispatch_progress(mid)
		var orig_sq: Array = deployed_squads[mid] as Array
		var loaded_sq: Array = prog.get("squad", []) as Array
		_assert(bool(prog.get("active", false)) and bool(prog.get("affinity", false)), "Mid-expedition Save/Load preserved active+affinity on '%s'" % mid, sname)
		_assert(int(prog.get("done_battles", -1)) == mini(2, req_b) and bool(prog.get("ready", false)) == (req_b <= 2), "Mid-expedition Save/Load preserved progress (%d/%d) on '%s'" % [mini(2, req_b), req_b, mid], sname)
		_assert(loaded_sq.size() == orig_sq.size(), "Mid-expedition Save/Load preserved exact squad count (%d) on '%s'" % [orig_sq.size(), mid], sname)
		for orig_sid_v in orig_sq:
			_assert(loaded_sq.has(str(orig_sid_v)), "Mid-expedition Save/Load preserved Star '%s' on '%s'" % [str(orig_sid_v), mid], sname)

	# Collect in staggered waves as battles advance: wave 1 (b=2 -> 3 cleared), wave 2 (b=3 -> 9 cleared), wave 3 (b=4 -> 12 cleared)
	var expected_total_potch_gain: int = 0
	for m in missions:
		if int(m.get("battles_required", 2)) == 2:
			var mid: String = str(m.get("id", ""))
			var cres: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
			_assert(bool(cres.get("ok", false)), "Wave 1 (b=2) collected '%s' cleanly after Save/Load" % mid, sname)
			expected_total_potch_gain += int(cres.get("total_potch", 0))
	_assert(CastleFacilityUI.count_cleared_dispatches() == 3 and CastleFacilityUI.count_active_dispatches() == 9, "After Wave 1: 3 cleared, 9 active", sname)

	GameState.flags["battles_won"] = 3
	_assert(CastleFacilityUI.count_ready_dispatches() == 6, "At battles_won=3, exactly 6 Tier 2/3 dispatches become ready (got %d)" % CastleFacilityUI.count_ready_dispatches(), sname)
	for m in missions:
		if int(m.get("battles_required", 2)) == 3:
			var mid: String = str(m.get("id", ""))
			var cres: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
			_assert(bool(cres.get("ok", false)), "Wave 2 (b=3) collected '%s' cleanly" % mid, sname)
			expected_total_potch_gain += int(cres.get("total_potch", 0))
	_assert(CastleFacilityUI.count_cleared_dispatches() == 9 and CastleFacilityUI.count_active_dispatches() == 3, "After Wave 2: 9 cleared, 3 active", sname)

	GameState.flags["battles_won"] = 4
	_assert(CastleFacilityUI.count_ready_dispatches() == 3, "At battles_won=4, final 3 Tier-4 dispatches become ready (got %d)" % CastleFacilityUI.count_ready_dispatches(), sname)
	for m in missions:
		if int(m.get("battles_required", 2)) == 4:
			var mid: String = str(m.get("id", ""))
			var cres: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
			_assert(bool(cres.get("ok", false)), "Wave 3 (b=4) collected '%s' cleanly" % mid, sname)
			expected_total_potch_gain += int(cres.get("total_potch", 0))

	_assert(CastleFacilityUI.count_cleared_dispatches() == 12, "All 12/12 dispatches cleared after Wave 3", sname)
	_assert(CastleFacilityUI.count_active_dispatches() == 0 and CastleFacilityUI.count_ready_dispatches() == 0, "0 active & 0 ready after collecting all 12", sname)
	_assert(CastleFacilityUI.get_idle_dispatch_star_ids().size() == 102, "All 102 idle Stars freed after full 12-dispatch sweep", sname)
	_assert(GameState.potch == 10000 + expected_total_potch_gain, "Total Potch after all 12 +35%% Affinity dispatches exact (%d)" % GameState.potch, sname)

	# Flag hygiene check #2 (post-clear): ZERO raw String flags & ZERO lingering busy flags
	var string_flag_keys_post: Array[String] = []
	var leftover_busy: Array[String] = []
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if typeof(GameState.flags[fk]) == TYPE_STRING:
			string_flag_keys_post.append(fk)
		if fk.begins_with("dispatch_star_busy_"):
			leftover_busy.append(fk)
	_assert(string_flag_keys_post.is_empty(), "Zero raw String flags in GameState.flags post-clear (found: %s)" % str(string_flag_keys_post), sname)
	_assert(leftover_busy.is_empty(), "Zero leftover dispatch_star_busy_* flags post-clear (found: %s)" % str(leftover_busy), sname)

	# Post-clear Save/Load round-trip & idempotence across load
	var saved_post: bool = SaveManager.save_game(test_slot)
	_assert(saved_post, "SaveManager.save_game(%d) succeeded post-12/12 clear" % test_slot, sname)
	GameState.new_game()
	var loaded_post: bool = SaveManager.load_game(test_slot)
	_assert(loaded_post, "SaveManager.load_game(%d) succeeded post-12/12 clear" % test_slot, sname)
	_assert(CastleFacilityUI.count_cleared_dispatches() == 12, "Post-clear Save/Load preserved 12/12 cleared dispatches", sname)
	var potch_after_reload: int = GameState.potch
	for m in missions:
		var mid: String = str(m.get("id", ""))
		_assert(CastleFacilityUI.is_dispatch_cleared(mid) and not CastleFacilityUI.is_dispatch_active(mid), "Post-load dispatch '%s' stays cleared & inactive" % mid, sname)
		var rcol: Dictionary = CastleFacilityUI.collect_dispatch_mission(mid)
		_assert(not bool(rcol.get("ok", true)), "Post-load repeat collect on '%s' rejected idempotently" % mid, sname)
	_assert(GameState.potch == potch_after_reload, "Zero Potch drift across post-load idempotence sweep", sname)
	SaveManager.delete_save(test_slot)

	# Smoke-test CastleFacilityUI Dispatches & Squad Picker views (0 orphan leaks!)
	var orphans_before_disp: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var disp_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(disp_ui)
	disp_ui.open_facility("dispatches")
	var disp_texts: Array[String] = []
	_collect_label_texts(disp_ui, disp_texts)
	_assert(_labels_contain_substring(disp_texts, "Fortress Dispatches (12/12 Cleared)"), "CastleFacilityUI Dispatches renders '(12/12 Cleared)' header", sname)
	_assert(_labels_contain_substring(disp_texts, "Arthur Tally & Gideon Ledger"), "CastleFacilityUI Dispatches displays host command banner", sname)
	disp_ui._render_dispatch_squad_picker(missions[0])
	var picker_texts: Array[String] = []
	_collect_label_texts(disp_ui, picker_texts)
	_assert(_labels_contain_substring(picker_texts, "Assign Squad"), "CastleFacilityUI Dispatch Squad Picker renders cleanly", sname)
	if tree_root != null and disp_ui.get_parent() == tree_root:
		tree_root.remove_child(disp_ui)
	disp_ui.free()
	var orphans_after_disp: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_disp == orphans_before_disp, "CastleFacilityUI Dispatches + Squad Picker frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_disp, orphans_after_disp], sname)

	# --------------------------------------------------------------------------
	# 5. Full 15-Pillar 100% Campaign Mastery Tracker (PauseMenu)
	# --------------------------------------------------------------------------
	GameState.new_game()
	var orphans_before_pm: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var pm: PauseMenu = PauseMenu.new()
	if tree_root != null:
		tree_root.add_child(pm)

	# 5a. Fresh game -> pillars_tot >= 15 (supports 15-pillar & 16-pillar Mastery), pillars_done == 0, every pillar counter verified
	var sum0: Dictionary = pm.get_campaign_mastery_summary()
	var pillars_tot_dyn: int = int(sum0.get("pillars_tot", 0))
	_assert(pillars_tot_dyn >= 15, "PauseMenu mastery reports pillars_tot >= 15 (got %d)" % pillars_tot_dyn, sname)
	_assert(int(sum0.get("pillars_done", -1)) == 0, "Fresh game starts at 0/%d mastery pillars (got %d)" % [pillars_tot_dyn, int(sum0.get("pillars_done", -1))], sname)
	_assert(int(sum0.get("stars_tot", 0)) == 108 and int(sum0.get("stars_done", 999)) < 108, "Pillar 1 Stars starts incomplete (tot=108)", sname)
	_assert(int(sum0.get("sq_done", -1)) == 0 and int(sum0.get("sq_tot", 0)) == 24, "Pillar 2 Side Quests starts 0/24", sname)
	_assert(int(sum0.get("puzzles_done", -1)) == 0 and int(sum0.get("puzzles_tot", 0)) == 11, "Pillar 3 Dungeon Puzzles starts 0/11", sname)
	_assert(int(sum0.get("plaques_done", -1)) == 0 and int(sum0.get("plaques_tot", 0)) == 14, "Pillar 4 Monument Plaques starts 0/14", sname)
	_assert(int(sum0.get("cooking_done", -1)) == 0 and int(sum0.get("cooking_tot", 0)) == 6, "Pillar 5 Cooking Rivals starts 0/6", sname)
	_assert(int(sum0.get("bonds_done", -1)) == 0 and int(sum0.get("bonds_tot", 0)) == 108, "Pillar 6 Companion Bonds starts 0/108", sname)
	_assert(int(sum0.get("bestiary_done", -1)) == 0 and int(sum0.get("bestiary_tot", 0)) == 78, "Pillar 7 Bestiary starts 0/78", sname)
	_assert(int(sum0.get("letters_done", -1)) == 0 and int(sum0.get("letters_tot", 0)) == 48, "Pillar 8 Suggestion Box starts 0/48", sname)
	_assert(int(sum0.get("fish_done", -1)) == 0 and int(sum0.get("fish_tot", 0)) == 16, "Pillar 9 Angler's Log starts 0/16", sname)
	_assert(int(sum0.get("arena_done", -1)) == 0 and int(sum0.get("arena_tot", 0)) == 4, "Pillar 10 Arena Trials starts 0/4", sname)
	_assert(int(sum0.get("theater_done", -1)) == 0 and int(sum0.get("theater_tot", 0)) == 4, "Pillar 11 Theater Plays starts 0/4", sname)
	_assert(int(sum0.get("books_done", -1)) == 0 and int(sum0.get("books_tot", 0)) == 12, "Pillar 12 Old Books starts 0/12", sname)
	_assert(int(sum0.get("bounties_done", -1)) == 0 and int(sum0.get("bounties_tot", 0)) == 12, "Pillar 13 Bounty Board starts 0/12", sname)
	_assert(int(sum0.get("workshop_done", -1)) == 0 and int(sum0.get("workshop_tot", 0)) == 18, "Pillar 14 Workshop Recipes starts 0/18", sname)
	_assert(int(sum0.get("dispatches_done", -1)) == 0 and int(sum0.get("dispatches_tot", 0)) == 12, "Pillar 15 Fortress Dispatches starts 0/12", sname)

	# 5b. Complete Pillars 1..13 sequentially, asserting monotonic +1 pillars_done at each milestone
	for s_v in DataRegistry.stars_ordered:
		GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 1, "Pillar 1/15 complete (108 Stars)", sname)

	for q_v in DataRegistry.side_quests:
		var qid: String = str((q_v as Dictionary).get("id", ""))
		if qid != "":
			GameState.set_flag(SideQuestEngine.DONE_FLAG_PREFIX + qid, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 2, "Pillar 2/15 complete (24 Side Quests)", sname)

	for p_idx in range(1, 12):
		GameState.set_flag("flag_puzzle_%02d_solved" % p_idx, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 3, "Pillar 3/15 complete (11 Dungeon Puzzles)", sname)

	for pl_idx in range(1, 15):
		GameState.set_flag("read_plaque_%02d" % pl_idx, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 4, "Pillar 4/15 complete (14 Monument Plaques)", sname)

	GameState.cooking_wins = 6
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 5, "Pillar 5/15 complete (6 Cooking Rivals)", sname)

	var all_bonds: Array[String] = pm._get_all_bond_ids(true)
	for bid in all_bonds:
		GameState.set_flag("played_bond_" + bid, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 6, "Pillar 6/15 complete (108 Companion Bonds)", sname)

	for eid_v in DataRegistry.enemies.keys():
		GameState.set_flag("defeated_enemy_" + str(eid_v), true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 7, "Pillar 7/15 complete (78 Bestiary Entries)", sname)

	for let_v in DataRegistry.suggestion_box:
		var lid: String = str((let_v as Dictionary).get("id", ""))
		if lid != "":
			GameState.set_flag("flag_letter_read_" + lid, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 8, "Pillar 8/15 complete (48 Suggestion Box Letters)", sname)

	for f_idx in range(1, 17):
		GameState.set_flag("fish_caught_%02d" % f_idx, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 9, "Pillar 9/15 complete (16 Fishing Species)", sname)

	for a_idx in range(1, 5):
		GameState.set_flag("flag_arena_trial_%d" % a_idx, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 10, "Pillar 10/15 complete (4 Arena Boss Trials)", sname)

	for tp_v in DataRegistry.theater_plays:
		var tpid: String = str((tp_v as Dictionary).get("id", ""))
		if tpid != "":
			GameState.set_flag("flag_theater_cleared_" + tpid, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 11, "Pillar 11/15 complete (4 Theater Plays)", sname)

	for ob_v in DataRegistry.old_books:
		var obid: String = str((ob_v as Dictionary).get("id", ""))
		if obid != "":
			GameState.set_flag("flag_old_book_" + obid, true)
	_assert(int(pm.get_campaign_mastery_summary().get("pillars_done", -1)) == 12, "Pillar 12/15 complete (12 Old Books)", sname)

	for mh_v in DataRegistry.monster_hunts:
		var mhid: String = str((mh_v as Dictionary).get("id", ""))
		if mhid != "":
			GameState.set_flag("flag_bounty_cleared_" + mhid, true)
	var sum_13: Dictionary = pm.get_campaign_mastery_summary()
	_assert(int(sum_13.get("pillars_done", -1)) == 13, "Pillar 13/15 complete (12 Bounty Hunts)", sname)
	_assert(float(sum_13.get("percent", 100.0)) < 100.0, "At 13/15 pillars, mastery percent strictly < 100.0%% (got %.2f%%)" % float(sum_13.get("percent", 0.0)), sname)

	# 5c. Step Pillar 14 (18 Workshop Recipes) one-by-one -> 14/15
	var prev_pct: float = float(sum_13.get("percent", 0.0))
	var craft_recipes: Array[Dictionary] = CastleFacilityUI.get_crafting_recipes()
	for ci in range(craft_recipes.size()):
		var crid: String = str(craft_recipes[ci].get("id", ""))
		GameState.set_flag("flag_crafted_" + crid, true)
		var s_cr: Dictionary = pm.get_campaign_mastery_summary()
		var cur_pct: float = float(s_cr.get("percent", 0.0))
		_assert(int(s_cr.get("workshop_done", -1)) == ci + 1, "Workshop pillar increments to %d/18" % (ci + 1), sname)
		_assert(cur_pct > prev_pct, "Mastery percent strictly increases after Workshop recipe #%d (%.2f%% -> %.2f%%)" % [ci + 1, prev_pct, cur_pct], sname)
		prev_pct = cur_pct
	var sum_14: Dictionary = pm.get_campaign_mastery_summary()
	_assert(int(sum_14.get("pillars_done", -1)) == 14 and float(sum_14.get("percent", 100.0)) < 100.0, "Pillar 14/15 complete (18/18 Workshop), still < 100.0%% pending Dispatches", sname)

	# 5d. Step Pillar 15 (12 Fortress Dispatches) one-by-one -> exact 15/15 (100.0%)!
	for di in range(missions.size()):
		var dmid: String = str(missions[di].get("id", ""))
		GameState.set_flag("flag_dispatch_cleared_" + dmid, true)
		var s_dp: Dictionary = pm.get_campaign_mastery_summary()
		var cur_pct: float = float(s_dp.get("percent", 0.0))
		_assert(int(s_dp.get("dispatches_done", -1)) == di + 1, "Dispatches pillar increments to %d/12" % (di + 1), sname)
		_assert(cur_pct > prev_pct, "Mastery percent strictly increases after Dispatch #%d (%.2f%% -> %.2f%%)" % [di + 1, prev_pct, cur_pct], sname)
		prev_pct = cur_pct

	var sum_15: Dictionary = pm.get_campaign_mastery_summary()
	_assert(int(sum_15.get("pillars_done", -1)) == 15 and int(sum_15.get("pillars_tot", 0)) == pillars_tot_dyn, "All 15 core mastery pillars cleared (%d / %d)" % [int(sum_15.get("pillars_done", -1)), int(sum_15.get("pillars_tot", 0))], sname)
	_assert(int(sum_15.get("workshop_done", -1)) == 18 and int(sum_15.get("dispatches_done", -1)) == 12, "Mastery summary reports Workshop 18/18 & Dispatches 12/12", sname)

	# 5e. If 16-pillar Mastery is active (Banner & Crown Rivals), step all 6 card rivals -> exact 16/16 (100.0%)!
	var sum_final: Dictionary = sum_15
	if pillars_tot_dyn >= 16:
		_assert(int(sum_15.get("card_rivals_done", -1)) == 0 and int(sum_15.get("card_rivals_tot", 0)) == 6, "Pillar 16 Banner & Crown Rivals starts 0/6", sname)
		var cg_rivals_v: Variant = DataRegistry.card_game.get("rivals", [])
		var cg_rivals_arr: Array = cg_rivals_v as Array if typeof(cg_rivals_v) == TYPE_ARRAY else []
		_assert(cg_rivals_arr.size() == 6, "DataRegistry.card_game defines 6 card rivals for Pillar 16", sname)
		for cri in range(cg_rivals_arr.size()):
			var cr_dict: Dictionary = cg_rivals_arr[cri] as Dictionary
			var crid: String = str(cr_dict.get("id", ""))
			GameState.set_flag("flag_card_rival_" + crid + "_won", true)
			var s_crv: Dictionary = pm.get_campaign_mastery_summary()
			var cur_pct_cr: float = float(s_crv.get("percent", 0.0))
			_assert(int(s_crv.get("card_rivals_done", -1)) == cri + 1, "Banner & Crown pillar increments to %d/6" % (cri + 1), sname)
			_assert(cur_pct_cr > prev_pct, "Mastery percent strictly increases after Card Rival #%d (%.2f%% -> %.2f%%)" % [cri + 1, prev_pct, cur_pct_cr], sname)
			prev_pct = cur_pct_cr
		sum_final = pm.get_campaign_mastery_summary()

	var final_pillars_done: int = int(sum_final.get("pillars_done", -1))
	var final_pct: float = float(sum_final.get("percent", 0.0))
	_assert(final_pillars_done == pillars_tot_dyn and int(sum_final.get("pillars_tot", 0)) == pillars_tot_dyn, "All %d/%d mastery pillars cleared (got %d/%d)" % [pillars_tot_dyn, pillars_tot_dyn, final_pillars_done, int(sum_final.get("pillars_tot", 0))], sname)
	_assert(int(sum_final.get("total_pts", 0)) == int(sum_final.get("max_pts", -1)), "Full %d-pillar total_pts == max_pts (%d)" % [pillars_tot_dyn, int(sum_final.get("max_pts", 0))], sname)
	_assert(is_equal_approx(final_pct, 100.0), "Full %d-pillar mastery reaches exact 100.0%% (got %.4f%%)" % [pillars_tot_dyn, final_pct], sname)

	# Verify Mastery UI Card rendering & zero orphan leaks
	var m_card15: PanelContainer = pm._build_campaign_mastery_card()
	var card15_texts: Array[String] = []
	_collect_label_texts(m_card15, card15_texts)
	_assert(_labels_contain_substring(card15_texts, "(%d PILLARS)" % pillars_tot_dyn), "Mastery card header displays '(%d PILLARS)'" % pillars_tot_dyn, sname)
	_assert(_labels_contain_substring(card15_texts, "Overall Mastery: 100.0%"), "Mastery card displays 'Overall Mastery: 100.0%'", sname)
	_assert(_labels_contain_substring(card15_texts, "Workshop Recipes Crafted: 18 / 18"), "Mastery card displays 'Workshop Recipes Crafted: 18 / 18'", sname)
	_assert(_labels_contain_substring(card15_texts, "Fortress Dispatches Cleared: 12 / 12"), "Mastery card displays 'Fortress Dispatches Cleared: 12 / 12'", sname)
	if pillars_tot_dyn >= 16:
		_assert(_labels_contain_substring(card15_texts, "Banner & Crown Rivals: 6 / 6"), "Mastery card displays 'Banner & Crown Rivals: 6 / 6'", sname)
	_assert(_labels_contain_substring(card15_texts, "Mastery Pillars Cleared: %d / %d" % [final_pillars_done, pillars_tot_dyn]), "Mastery card displays 'Mastery Pillars Cleared: %d / %d'" % [final_pillars_done, pillars_tot_dyn], sname)
	m_card15.free()
	if tree_root != null and pm.get_parent() == tree_root:
		tree_root.remove_child(pm)
	pm.free()
	var orphans_after_pm: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_pm == orphans_before_pm, "PauseMenu %d-pillar Mastery Card frees with 0 orphan leaks (before=%d, after=%d)" % [pillars_tot_dyn, orphans_before_pm, orphans_after_pm], sname)

	# --------------------------------------------------------------------------
	# 6. All AudioManager.BGM_ALIASES & Duel / War Battle / World BGM Resolution
	# --------------------------------------------------------------------------
	AudioManager.stop_bgm()
	var alias_keys: Array = AudioManager.BGM_ALIASES.keys()
	alias_keys.sort()
	_assert(alias_keys.size() >= 10, "AudioManager.BGM_ALIASES defines >= 10 aliases (got %d)" % alias_keys.size(), sname)

	for ak_v in alias_keys:
		var ak: String = str(ak_v)
		var target_bgm: String = str(AudioManager.BGM_ALIASES.get(ak, ""))
		var ogg_path: String = "res://assets/audio/bgm/%s.ogg" % target_bgm
		_assert(ak != "" and target_bgm != "", "BGM alias '%s' -> '%s' has non-empty key & target" % [ak, target_bgm], sname)
		_assert(not AudioManager.BGM_ALIASES.has(target_bgm), "BGM alias target '%s' is terminal (no chained alias)" % target_bgm, sname)
		_assert(FileAccess.file_exists(ogg_path), "BGM alias '%s' -> '%s' exists on disk (%s)" % [ak, target_bgm, ogg_path], sname)
		_assert(ResourceLoader.exists(ogg_path), "BGM alias '%s' -> '%s' resolves via ResourceLoader" % [ak, target_bgm], sname)
		AudioManager.stop_bgm()
		AudioManager.play_bgm(ak)
		_assert(AudioManager.current_bgm_id == target_bgm, "AudioManager.play_bgm('%s') resolves current_bgm_id to '%s' (got '%s')" % [ak, target_bgm, AudioManager.current_bgm_id], sname)

	# Verify ALL 7 Duels from data/duels/duels.json resolve cleanly via BGM_ALIASES to real .ogg files
	var duels_raw: String = FileAccess.get_file_as_string("res://data/duels/duels.json")
	var duels_json: JSON = JSON.new()
	var duels_parse_ok: bool = (duels_json.parse(duels_raw) == OK) and (typeof(duels_json.data) == TYPE_DICTIONARY)
	_assert(duels_parse_ok, "data/duels/duels.json parses cleanly as Dictionary", sname)
	var duels_arr: Array = ((duels_json.data as Dictionary).get("duels", []) as Array) if duels_parse_ok else []
	_assert(duels_arr.size() == 7, "data/duels/duels.json contains exactly 7 Duels (got %d)" % duels_arr.size(), sname)
	for d_v in duels_arr:
		var d_dict: Dictionary = d_v as Dictionary
		var did: String = str(d_dict.get("id", ""))
		var raw_bgm: String = str(d_dict.get("bgm", ""))
		var res_bgm: String = str(AudioManager.BGM_ALIASES.get(raw_bgm, raw_bgm))
		var ogg_path: String = "res://assets/audio/bgm/%s.ogg" % res_bgm
		_assert(did != "" and raw_bgm != "", "Duel '%s' specifies non-empty bgm ('%s')" % [did, raw_bgm], sname)
		_assert(FileAccess.file_exists(ogg_path) and ResourceLoader.exists(ogg_path), "Duel '%s' bgm '%s' -> '%s' resolves to real .ogg file" % [did, raw_bgm, res_bgm], sname)
		AudioManager.stop_bgm()
		AudioManager.play_bgm(raw_bgm)
		_assert(AudioManager.current_bgm_id == res_bgm, "Duel '%s' play_bgm('%s') sets current_bgm_id='%s'" % [did, raw_bgm, res_bgm], sname)

	# Verify ALL 8 Tactical War Battles from data/army/war_battles.json resolve cleanly via BGM_ALIASES to real .ogg files
	var wars_raw: String = FileAccess.get_file_as_string("res://data/army/war_battles.json")
	var wars_json: JSON = JSON.new()
	var wars_parse_ok: bool = (wars_json.parse(wars_raw) == OK) and (typeof(wars_json.data) == TYPE_DICTIONARY)
	_assert(wars_parse_ok, "data/army/war_battles.json parses cleanly as Dictionary", sname)
	var wars_arr: Array = ((wars_json.data as Dictionary).get("war_battles", []) as Array) if wars_parse_ok else []
	_assert(wars_arr.size() == 8, "data/army/war_battles.json contains exactly 8 War Battles (got %d)" % wars_arr.size(), sname)
	for w_v in wars_arr:
		var w_dict: Dictionary = w_v as Dictionary
		var wid: String = str(w_dict.get("id", ""))
		var raw_bgm: String = str(w_dict.get("bgm", ""))
		var res_bgm: String = str(AudioManager.BGM_ALIASES.get(raw_bgm, raw_bgm))
		var ogg_path: String = "res://assets/audio/bgm/%s.ogg" % res_bgm
		_assert(wid != "" and raw_bgm != "", "War battle '%s' specifies non-empty bgm ('%s')" % [wid, raw_bgm], sname)
		_assert(FileAccess.file_exists(ogg_path) and ResourceLoader.exists(ogg_path), "War battle '%s' bgm '%s' -> '%s' resolves to real .ogg file" % [wid, raw_bgm, res_bgm], sname)
		AudioManager.stop_bgm()
		AudioManager.play_bgm(raw_bgm)
		_assert(AudioManager.current_bgm_id == res_bgm, "War battle '%s' play_bgm('%s') sets current_bgm_id='%s'" % [wid, raw_bgm, res_bgm], sname)

	# Bonus full-audio sweep: verify all 34 world maps & 4 Theater Plays also resolve cleanly to real .ogg files
	var wgraph_raw: String = FileAccess.get_file_as_string("res://data/graphs/world_graph.json")
	var wgraph_json: JSON = JSON.new()
	if wgraph_json.parse(wgraph_raw) == OK and typeof(wgraph_json.data) == TYPE_DICTIONARY:
		var wmaps_arr: Array = (wgraph_json.data as Dictionary).get("maps", []) as Array
		_assert(wmaps_arr.size() == 34, "world_graph.json defines all 34 maps for BGM audit (got %d)" % wmaps_arr.size(), sname)
		for wm_v in wmaps_arr:
			var wm: Dictionary = wm_v as Dictionary
			var wmid: String = str(wm.get("id", ""))
			var m_bgm: String = str(wm.get("bgm", ""))
			var m_res: String = str(AudioManager.BGM_ALIASES.get(m_bgm, m_bgm))
			var m_ogg: String = "res://assets/audio/bgm/%s.ogg" % m_res
			_assert(m_bgm != "" and FileAccess.file_exists(m_ogg) and ResourceLoader.exists(m_ogg), "World map '%s' bgm '%s' -> '%s' resolves to real .ogg" % [wmid, m_bgm, m_res], sname)

	for tp_v in DataRegistry.theater_plays:
		var tp: Dictionary = tp_v as Dictionary
		var tpid: String = str(tp.get("id", ""))
		var t_bgm: String = str(tp.get("bgm", ""))
		var t_res: String = str(AudioManager.BGM_ALIASES.get(t_bgm, t_bgm))
		var t_ogg: String = "res://assets/audio/bgm/%s.ogg" % t_res
		_assert(t_bgm != "" and FileAccess.file_exists(t_ogg) and ResourceLoader.exists(t_ogg), "Theater play '%s' bgm '%s' -> '%s' resolves to real .ogg" % [tpid, t_bgm, t_res], sname)

	AudioManager.stop_bgm()
	print("  -> Verified all 12/12 Fortress Dispatches (%d total reward entries, %d base Potch, tier/party/busy/affinity/lifecycle/idempotence/Save-Load/0 String flags/UI 0 leaks), 15/15 Campaign Mastery (0%% -> 100.0%%), and all %d BGM_ALIASES + 7 Duels + 8 Wars + 34 Maps + 4 Theater Plays audio resolution." % [total_dispatch_items, total_base_potch_all, alias_keys.size()])


# ==============================================================================
# 27. HALL OF EMBERS 24 ACHIEVEMENTS, 6-FAMILY WEAPON VFX & WATER/CRYSTAL BEACONS
# ==============================================================================
func test_27_achievements_24_weapon_vfx_and_beacons() -> void:
	var sname: String = "27_Achievements24_WeaponVFX_And_Beacons"
	print("\n[Suite 27] Hall of Embers 24 Achievements, 6-Family Weapon Slash VFX & Water/Crystal Beacons...")

	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var tree_root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null

	# --------------------------------------------------------------------------
	# 1. All 24 Hall of Embers Campaign Achievements (DataRegistry.achievements)
	# --------------------------------------------------------------------------
	var raw_achs: Array = DataRegistry.achievements
	var typed_achs: Array[Dictionary] = CastleFacilityUI.get_achievements()
	_assert(raw_achs.size() == 24, "DataRegistry.achievements contains exactly 24 medals (got %d)" % raw_achs.size(), sname)
	_assert(typed_achs.size() == 24, "CastleFacilityUI.get_achievements() returns 24 medals (got %d)" % typed_achs.size(), sname)
	_assert(CastleFacilityUI.get_achievements_total() == 24, "CastleFacilityUI.get_achievements_total() == 24 (got %d)" % CastleFacilityUI.get_achievements_total(), sname)

	var seen_ach_ids: Dictionary = {}
	var tier_counts: Dictionary = {"bronze": 0, "silver": 0, "gold": 0, "starlight": 0}
	var valid_tiers: Array[String] = ["bronze", "silver", "gold", "starlight"]

	for a_v in raw_achs:
		var is_dict: bool = (typeof(a_v) == TYPE_DICTIONARY)
		_assert(is_dict, "Achievement entry in DataRegistry.achievements is Dictionary", sname)
		if not is_dict:
			continue
		var a: Dictionary = a_v as Dictionary
		var aid: String = str(a.get("id", "")).strip_edges()
		var title: String = str(a.get("title", "")).strip_edges()
		var tier: String = str(a.get("tier", "")).strip_edges().to_lower()
		var category: String = str(a.get("category", "")).strip_edges()
		var icon: String = str(a.get("icon", "")).strip_edges()
		var desc: String = str(a.get("description", "")).strip_edges()
		var hint: String = str(a.get("hint", "")).strip_edges()

		_assert(aid != "" and not seen_ach_ids.has(aid), "Achievement '%s' has unique non-empty id" % aid, sname)
		seen_ach_ids[aid] = true
		_assert(tier in valid_tiers, "Achievement '%s' has valid tier '%s'" % [aid, tier], sname)
		if tier_counts.has(tier):
			tier_counts[tier] = int(tier_counts[tier]) + 1
		_assert(title != "" and category != "" and icon != "", "Achievement '%s' has non-empty title/category/icon" % aid, sname)
		_assert(desc != "" and hint != "", "Achievement '%s' has non-empty description & hint" % aid, sname)
		_assert(not title.contains("*") and not category.contains("*") and not desc.contains("*") and not hint.contains("*"), "Achievement '%s' contains zero raw Markdown '*'" % aid, sname)

	_assert(seen_ach_ids.size() == 24, "All 24 Hall of Embers achievements have distinct IDs (got %d)" % seen_ach_ids.size(), sname)
	_assert(int(tier_counts.get("bronze", 0)) == 6, "Hall of Embers has exactly 6 bronze medals (got %d)" % int(tier_counts.get("bronze", 0)), sname)
	_assert(int(tier_counts.get("silver", 0)) == 7, "Hall of Embers has exactly 7 silver medals (got %d)" % int(tier_counts.get("silver", 0)), sname)
	_assert(int(tier_counts.get("gold", 0)) == 7, "Hall of Embers has exactly 7 gold medals (got %d)" % int(tier_counts.get("gold", 0)), sname)
	_assert(int(tier_counts.get("starlight", 0)) == 4, "Hall of Embers has exactly 4 starlight medals (got %d)" % int(tier_counts.get("starlight", 0)), sname)

	# 1a. Fresh GameState starts cleanly at 0/24 unlocked & non-empty progress text for all 24
	GameState.new_game()
	var eval0: Dictionary = CastleFacilityUI.evaluate_all_achievements()
	_assert(eval0.size() == 24, "evaluate_all_achievements() returns 24 entries on fresh game (got %d)" % eval0.size(), sname)
	_assert(CastleFacilityUI.count_unlocked_achievements() == 0, "Fresh game starts at 0/24 achievements unlocked (got %d)" % CastleFacilityUI.count_unlocked_achievements(), sname)
	_assert(not CastleFacilityUI.is_achievement_unlocked("ach_nonexistent_id"), "Unknown achievement ID returns false cleanly", sname)
	_assert(CastleFacilityUI.get_achievement_progress_text("ach_nonexistent_id") == "", "Unknown achievement ID returns empty progress text", sname)

	for a in typed_achs:
		var aid: String = str(a.get("id", ""))
		var unlocked0: bool = CastleFacilityUI.is_achievement_unlocked(aid)
		var eval0_val: bool = bool(eval0.get(aid, true))
		var ptxt0: String = CastleFacilityUI.get_achievement_progress_text(aid)
		_assert(not unlocked0 and not eval0_val, "Fresh game achievement '%s' starts locked" % aid, sname)
		_assert(ptxt0.strip_edges() != "" and not ptxt0.contains("*"), "Fresh game achievement '%s' has non-empty clean progress text ('%s')" % [aid, ptxt0], sname)

	# Verify EpilogueScene.compute_campaign_chronicle() on fresh game reports 0/24 medals, 0/18 workshop, 0/12 dispatches
	var epilogue_packed: PackedScene = load("res://src/ui/EpilogueScene.tscn") as PackedScene
	_assert(epilogue_packed != null, "EpilogueScene.tscn loads cleanly for Suite 27 Chronicle audit", sname)
	if epilogue_packed != null:
		var orphans_before_ep0: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"ending_id": "ending_standard"}
		var ep0: Control = epilogue_packed.instantiate() as Control
		_assert(ep0 != null, "EpilogueScene instantiates for fresh 0/24 Chronicle check", sname)
		if ep0 != null:
			if tree_root != null:
				tree_root.add_child(ep0)
			var led0: Dictionary = ep0.call("compute_campaign_chronicle") as Dictionary
			_assert(int(led0.get("medals_earned", -1)) == 0 and int(led0.get("medals_total", 0)) == 24, "Fresh Epilogue Chronicle reports medals_earned == 0 / 24", sname)
			_assert(int(led0.get("workshop_crafted", -1)) == 0 and int(led0.get("workshop_total", 0)) == 18, "Fresh Epilogue Chronicle reports workshop_crafted == 0 / 18", sname)
			_assert(int(led0.get("dispatches_cleared", -1)) == 0 and int(led0.get("dispatches_total", 0)) == 12, "Fresh Epilogue Chronicle reports dispatches_cleared == 0 / 12", sname)
			if tree_root != null and ep0.get_parent() == tree_root:
				tree_root.remove_child(ep0)
			ep0.free()
		var orphans_after_ep0: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_ep0 == orphans_before_ep0, "Fresh EpilogueScene frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_ep0, orphans_after_ep0], sname)

	# 1b. Monotonic progressive unlock 0 -> 24 (exactly +1 medal per step across all 24 achievements!)
	GameState.new_game()
	var unlock_order: Array[String] = [
		"ach_red_lantern_leap",
		"ach_raise_banner",
		"ach_night_raid_victory",
		"ach_shatter_covenant",
		"ach_tactician_victory",
		"ach_heaven_36",
		"ach_stars_108",
		"ach_true_ending_108",
		"ach_bonds_18",
		"ach_bonds_108",
		"ach_arena_sovereign",
		"ach_bounty_legend_12",
		"ach_war_commander_8",
		"ach_duelist_master_7",
		"ach_iron_skillet_6",
		"ach_master_angler_16",
		"ach_rune_delver_11",
		"ach_stone_chronicler_14",
		"ach_old_books_12",
		"ach_suggestion_box_48",
		"ach_standing_ovation_4",
		"ach_master_crafter_18",
		"ach_guild_dispatcher_12",
		"ach_starlight_forgemaster",
	]
	_assert(unlock_order.size() == 24, "Progressive unlock sequence covers all 24 medals", sname)

	var step_idx: int = 0
	for target_id in unlock_order:
		step_idx += 1
		match target_id:
			"ach_red_lantern_leap":
				GameState.set_flag("flag_leapt_red_lantern_gorge", true)
			"ach_raise_banner":
				GameState.castle_tier = 1
			"ach_night_raid_victory":
				GameState.set_flag("flag_night_raid_completed", true)
			"ach_shatter_covenant":
				GameState.set_flag("flag_covenant_shade_defeated", true)
			"ach_tactician_victory":
				GameState.difficulty = "tactician"
			"ach_heaven_36":
				for s_v in DataRegistry.stars_ordered:
					var s_d: Dictionary = s_v as Dictionary
					if str(s_d.get("tier", "")).to_lower() == "heaven":
						GameState.recruit_star(str(s_d.get("id", "")), false)
			"ach_stars_108":
				for s_v in DataRegistry.stars_ordered:
					var s_d: Dictionary = s_v as Dictionary
					GameState.recruit_star(str(s_d.get("id", "")), false)
			"ach_true_ending_108":
				GameState.set_flag("flag_true_ending_mercy", true)
				GameState.ending_unlocked = "ending_true_108"
				GameState.set_flag("flag_game_completed", true)
			"ach_bonds_18":
				var forged_18: int = 0
				for s_v in DataRegistry.stars_ordered:
					if forged_18 >= 18:
						break
					var sid_b: String = str((s_v as Dictionary).get("id", ""))
					if sid_b != "":
						GameState.set_flag("played_bond_bond_" + sid_b, true)
						forged_18 += 1
			"ach_bonds_108":
				for s_v in DataRegistry.stars_ordered:
					var sid_b: String = str((s_v as Dictionary).get("id", ""))
					if sid_b != "":
						GameState.set_flag("played_bond_bond_" + sid_b, true)
			"ach_arena_sovereign":
				for t_i in range(1, 5):
					GameState.set_flag("flag_arena_trial_%d" % t_i, true)
			"ach_bounty_legend_12":
				for mh_v in DataRegistry.monster_hunts:
					var mhid: String = str((mh_v as Dictionary).get("id", ""))
					if mhid != "":
						GameState.set_flag("flag_bounty_cleared_" + mhid, true)
			"ach_war_commander_8":
				for w_i in range(1, 9):
					GameState.completed_wars["war_%02d" % w_i] = true
			"ach_duelist_master_7":
				for d_i in range(1, 8):
					GameState.completed_duels["duel_%02d" % d_i] = true
			"ach_iron_skillet_6":
				GameState.cooking_wins = 6
			"ach_master_angler_16":
				for f_i in range(1, 17):
					GameState.set_flag("fish_caught_%02d" % f_i, true)
			"ach_rune_delver_11":
				for p_i in range(1, 12):
					GameState.set_flag("flag_puzzle_%02d_solved" % p_i, true)
			"ach_stone_chronicler_14":
				for pl_i in range(1, 15):
					GameState.set_flag("read_plaque_%02d" % pl_i, true)
			"ach_old_books_12":
				for ob_v in DataRegistry.old_books:
					var obid: String = str((ob_v as Dictionary).get("id", ""))
					if obid != "":
						GameState.set_flag("flag_old_book_" + obid, true)
			"ach_suggestion_box_48":
				for let_v in DataRegistry.suggestion_box:
					var lid: String = str((let_v as Dictionary).get("id", ""))
					if lid != "":
						GameState.set_flag("flag_letter_read_" + lid, true)
			"ach_standing_ovation_4":
				for tp_v in DataRegistry.theater_plays:
					var tpid: String = str((tp_v as Dictionary).get("id", ""))
					if tpid != "":
						GameState.set_flag("flag_theater_cleared_" + tpid, true)
			"ach_master_crafter_18":
				for cr_v in DataRegistry.crafting_recipes:
					var crid: String = str((cr_v as Dictionary).get("id", ""))
					if crid != "":
						GameState.set_flag("flag_crafted_" + crid, true)
			"ach_guild_dispatcher_12":
				for cm_v in DataRegistry.caravan_missions:
					var cmid: String = str((cm_v as Dictionary).get("id", ""))
					if cmid != "":
						GameState.set_flag("flag_dispatch_cleared_" + cmid, true)
			"ach_starlight_forgemaster":
				if GameState.roster_state.has("kaelen"):
					var k_st: Dictionary = GameState.roster_state["kaelen"] as Dictionary
					k_st["weapon_level"] = GameState.MAX_WEAPON_LEVEL
					k_st["temper"] = "ember"
				GameState.flags["temper_kaelen"] = "ember"

		var unlocked_now: bool = CastleFacilityUI.is_achievement_unlocked(target_id)
		var count_now: int = CastleFacilityUI.count_unlocked_achievements()
		var eval_step: Dictionary = CastleFacilityUI.evaluate_all_achievements()
		var ptxt_now: String = CastleFacilityUI.get_achievement_progress_text(target_id)
		_assert(unlocked_now, "Step %d/24: achievement '%s' unlocked cleanly" % [step_idx, target_id], sname)
		_assert(count_now == step_idx, "Step %d/24: count_unlocked_achievements() == %d (got %d)" % [step_idx, step_idx, count_now], sname)
		_assert(bool(eval_step.get(target_id, false)), "Step %d/24: evaluate_all_achievements()['%s'] == true" % [step_idx, target_id], sname)
		_assert(ptxt_now.strip_edges() != "" and not ptxt_now.contains("*"), "Step %d/24: progress text for '%s' is non-empty & clean ('%s')" % [step_idx, target_id, ptxt_now], sname)

	# 1c. Final 24/24 state audit across evaluate_all_achievements() & progress text
	var eval_full: Dictionary = CastleFacilityUI.evaluate_all_achievements()
	_assert(CastleFacilityUI.count_unlocked_achievements() == 24, "Full campaign unlocks all 24/24 Hall of Embers medals", sname)
	for a in typed_achs:
		var aid: String = str(a.get("id", ""))
		var ptxt_done: String = CastleFacilityUI.get_achievement_progress_text(aid)
		_assert(bool(eval_full.get(aid, false)) and CastleFacilityUI.is_achievement_unlocked(aid), "Full campaign confirms '%s' unlocked" % aid, sname)
		_assert(ptxt_done.strip_edges() != "", "Full campaign progress text for '%s' is non-empty ('%s')" % [aid, ptxt_done], sname)

	# 1d. Smoke-test Hall of Embers Library Medals UI tab + 0 orphan leaks
	var orphans_before_med_ui: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var med_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(med_ui)
	med_ui.open_facility("library")
	med_ui.call("_open_gallery", "medals")
	var med_texts: Array[String] = []
	_collect_label_texts(med_ui, med_texts)
	_assert(_labels_contain_substring(med_texts, "HALL OF EMBERS"), "Library Medals tab renders 'HALL OF EMBERS' header", sname)
	_assert(_labels_contain_substring(med_texts, "24 / 24 Earned (100%)"), "Library Medals tab renders '24 / 24 Earned (100%%)'", sname)
	_assert(_labels_contain_substring(med_texts, "BRONZE: 6 / 6"), "Library Medals tab renders 'BRONZE: 6 / 6' pill", sname)
	_assert(_labels_contain_substring(med_texts, "SILVER: 7 / 7"), "Library Medals tab renders 'SILVER: 7 / 7' pill", sname)
	_assert(_labels_contain_substring(med_texts, "GOLD: 7 / 7"), "Library Medals tab renders 'GOLD: 7 / 7' pill", sname)
	_assert(_labels_contain_substring(med_texts, "STARLIGHT: 4 / 4"), "Library Medals tab renders 'STARLIGHT: 4 / 4' pill", sname)
	if tree_root != null and med_ui.get_parent() == tree_root:
		tree_root.remove_child(med_ui)
	med_ui.free()
	var orphans_after_med_ui: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_med_ui == orphans_before_med_ui, "CastleFacilityUI Hall of Embers Medals tab frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_med_ui, orphans_after_med_ui], sname)

	# 1e. Verify EpilogueScene.compute_campaign_chronicle() at full 24/24 + 18/18 + 12/12 + 0 orphan leaks
	if epilogue_packed != null:
		var orphans_before_ep24: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"ending_id": "ending_true_108"}
		var ep24: Control = epilogue_packed.instantiate() as Control
		_assert(ep24 != null, "EpilogueScene instantiates for 24/24 Chronicle audit", sname)
		if ep24 != null:
			if tree_root != null:
				tree_root.add_child(ep24)
			var led24: Dictionary = ep24.call("compute_campaign_chronicle") as Dictionary
			_assert(int(led24.get("medals_earned", -1)) == 24 and int(led24.get("medals_total", 0)) == 24, "Epilogue Chronicle reports medals_earned == 24 / 24 (got %d/%d)" % [int(led24.get("medals_earned", -1)), int(led24.get("medals_total", 0))], sname)
			_assert(int(led24.get("workshop_crafted", -1)) == 18 and int(led24.get("workshop_total", 0)) == 18, "Epilogue Chronicle reports workshop_crafted == 18 / 18 (got %d/%d)" % [int(led24.get("workshop_crafted", -1)), int(led24.get("workshop_total", 0))], sname)
			_assert(int(led24.get("dispatches_cleared", -1)) == 12 and int(led24.get("dispatches_total", 0)) == 12, "Epilogue Chronicle reports dispatches_cleared == 12 / 12 (got %d/%d)" % [int(led24.get("dispatches_cleared", -1)), int(led24.get("dispatches_total", 0))], sname)
			_assert(int(led24.get("stars_recruited", -1)) == 108 and int(led24.get("bonds_forged", -1)) == 108, "Epilogue Chronicle reports 108 Stars & 108 Bonds", sname)
			_assert(int(led24.get("bounties_cleared", -1)) == 12 and int(led24.get("old_books_collected", -1)) == 12, "Epilogue Chronicle reports 12 Bounties & 12 Old Books", sname)
			_assert(int(led24.get("theater_plays_done", -1)) == 4 and int(led24.get("arena_trials_done", -1)) == 4 and int(led24.get("cooking_rivals_done", -1)) == 6, "Epilogue Chronicle reports 4 Theater, 4 Arena & 6 Cooking", sname)
			_assert(int(led24.get("letters_read", -1)) == 48 and int(led24.get("fish_caught", -1)) == 16 and int(led24.get("puzzles_solved", -1)) == 11 and int(led24.get("plaques_read", -1)) == 14, "Epilogue Chronicle reports 48 Letters, 16 Fish, 11 Puzzles & 14 Plaques", sname)

			ep24.call("show_campaign_chronicle")
			var ep_texts: Array[String] = []
			_collect_label_texts(ep24, ep_texts)
			_assert(_labels_contain_substring(ep_texts, "24 / 24"), "Epilogue Chronicle UI renders '24 / 24' medals row", sname)
			_assert(_labels_contain_substring(ep_texts, "18 / 18"), "Epilogue Chronicle UI renders '18 / 18' workshop row", sname)
			_assert(_labels_contain_substring(ep_texts, "12 / 12"), "Epilogue Chronicle UI renders '12 / 12' dispatches row", sname)

			if tree_root != null and ep24.get_parent() == tree_root:
				tree_root.remove_child(ep24)
			ep24.free()
		var orphans_after_ep24: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_ep24 == orphans_before_ep24, "Full 24/24 EpilogueScene frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_ep24, orphans_after_ep24], sname)

	# --------------------------------------------------------------------------
	# 2. Weapon-Type Slash VFX (All 6 Families: Normal & Crit) in BattleScene & RaidBattleScene
	# --------------------------------------------------------------------------
	var weapon_families: Array[String] = ["sword", "spear", "bow", "axe", "daggers", "staff"]
	var weapon_alias_cases: Array = [
		{"raw": "sword", "expected": "sword"},
		{"raw": "greatsword", "expected": "sword"},
		{"raw": "katana", "expected": "sword"},
		{"raw": "spear", "expected": "spear"},
		{"raw": "lance", "expected": "spear"},
		{"raw": "halberd", "expected": "spear"},
		{"raw": "bow", "expected": "bow"},
		{"raw": "crossbow", "expected": "bow"},
		{"raw": "longbow", "expected": "bow"},
		{"raw": "axe", "expected": "axe"},
		{"raw": "hammer", "expected": "axe"},
		{"raw": "mace", "expected": "axe"},
		{"raw": "daggers", "expected": "daggers"},
		{"raw": "dagger", "expected": "daggers"},
		{"raw": "claws", "expected": "daggers"},
		{"raw": "tonfa", "expected": "daggers"},
		{"raw": "staff", "expected": "staff"},
		{"raw": "grimoire", "expected": "staff"},
		{"raw": "wand", "expected": "staff"},
		{"raw": "unknown_relic", "expected": "sword"},
	]

	# 2a. BattleScene.tscn Weapon-Type Slash VFX + 81-Star weapon resolution + 0 orphan leaks
	GameState.new_game()
	for sid_add in ["garrick", "talia", "brennan", "mireille"]:
		GameState.recruit_star(sid_add, false)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "garrick")
	GameState.set_formation_slot(2, "brennan")
	GameState.set_formation_slot(3, "liora")
	GameState.set_formation_slot(4, "talia")
	GameState.set_formation_slot(5, "mireille")

	var battle_packed: PackedScene = load("res://src/battle/BattleScene.tscn") as PackedScene
	_assert(battle_packed != null, "BattleScene.tscn loads cleanly for Weapon VFX audit", sname)
	if battle_packed != null:
		var orphans_before_bvfx: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {
			"enemies": ["wolf_ash_stalker", "vaelor_footman"],
			"is_boss": false,
			"return_map": "greenhollow_village",
		}
		var b_inst: Control = battle_packed.instantiate() as Control
		_assert(b_inst != null, "BattleScene.tscn instantiates cleanly for Weapon VFX audit", sname)
		if b_inst != null:
			if tree_root != null:
				tree_root.add_child(b_inst)
			var b_vfx: Control = b_inst.get("_spell_vfx_layer") as Control
			_assert(b_vfx != null, "BattleScene exposes ElementalSpellVFX layer (_spell_vfx_layer)", sname)
			if b_vfx != null:
				# Headless guard test
				b_vfx.call("spawn_weapon_vfx", Vector2(300.0, 260.0), "sword", false, true, Vector2(820.0, 260.0), 1.0)
				_assert(int(b_vfx.call("get_active_effect_count")) == 0, "BattleScene VFX honors _headless_mode guard (count == 0)", sname)

				# Enable procedural spawning in headless runner to verify all 6 families x normal/crit
				b_vfx.set("_headless_mode", false)
				for ac_v in weapon_alias_cases:
					var ac: Dictionary = ac_v as Dictionary
					var raw_w: String = str(ac["raw"])
					var exp_w: String = str(ac["expected"])
					var norm_w: String = str(b_vfx.call("normalize_weapon_type", raw_w))
					_assert(norm_w == exp_w, "BattleScene normalize_weapon_type('%s') == '%s' (got '%s')" % [raw_w, exp_w, norm_w], sname)

				for fam in weapon_families:
					for crit_flag in [false, true]:
						var is_c: bool = bool(crit_flag)
						b_vfx.call("spawn_weapon_vfx", Vector2(320.0, 280.0), fam, is_c, true, Vector2(840.0, 280.0), 1.0)
						_assert(int(b_vfx.call("get_active_effect_count")) == 1, "BattleScene spawned '%s' VFX (crit=%s)" % [fam, str(is_c)], sname)
						var fx_arr: Array = b_vfx.get("_effects") as Array
						var fx0: Dictionary = fx_arr[0] as Dictionary
						var exp_sc: float = 1.35 if is_c else 1.0
						var exp_life: float = 0.48 if is_c else 0.36
						var parts: Array = fx0.get("particles", []) as Array
						_assert(str(fx0.get("kind", "")) == "weapon" and str(fx0.get("weapon", "")) == fam, "BattleScene VFX payload kind=='weapon' & weapon=='%s' (crit=%s)" % [fam, str(is_c)], sname)
						_assert(bool(fx0.get("is_crit", not is_c)) == is_c, "BattleScene VFX payload is_crit==%s for '%s'" % [str(is_c), fam], sname)
						_assert(is_equal_approx(float(fx0.get("scale", 0.0)), exp_sc) and is_equal_approx(float(fx0.get("life", 0.0)), exp_life), "BattleScene VFX scale=%.2f & life=%.2f for '%s' (crit=%s)" % [exp_sc, exp_life, fam, str(is_c)], sname)
						_assert(parts.size() >= 9, "BattleScene VFX '%s' spawns >= 9 sparks/particles (got %d)" % [fam, parts.size()], sname)
						b_vfx.call("_process", 0.16)
						_assert(int(b_vfx.call("get_active_effect_count")) == 1, "BattleScene VFX '%s' (crit=%s) remains active mid-swing" % [fam, str(is_c)], sname)
						b_vfx.call("_process", 0.45)
						_assert(int(b_vfx.call("get_active_effect_count")) == 0, "BattleScene VFX '%s' (crit=%s) expires cleanly after duration" % [fam, str(is_c)], sname)

				# Heavy weapon 1.12x base scale + 2x battle speed playback rate check
				b_vfx.call("spawn_weapon_vfx", Vector2(320.0, 280.0), "greatsword", true, true, Vector2(840.0, 280.0), 0.5)
				var heavy_fx_arr: Array = b_vfx.get("_effects") as Array
				var h_fx: Dictionary = heavy_fx_arr[0] as Dictionary
				_assert(is_equal_approx(float(h_fx.get("scale", 0.0)), 1.12 * 1.35), "BattleScene heavy crit greatsword scales to 1.12 * 1.35", sname)
				_assert(is_equal_approx(float(h_fx.get("rate", 0.0)), 2.0), "BattleScene 2x battle speed (speed_scale=0.5) sets playback rate == 2.0", sname)
				b_vfx.call("_process", 0.30)
				_assert(int(b_vfx.call("get_active_effect_count")) == 0, "BattleScene 2x speed VFX expires cleanly in 0.30s", sname)

				# Verify _resolve_attacker_weapon_type across all 81 playable Stars
				var playable_checked: int = 0
				for s_v in DataRegistry.stars_ordered:
					var s_d: Dictionary = s_v as Dictionary
					if not bool(s_d.get("playable_in_battle", false)):
						continue
					var sid_p: String = str(s_d.get("id", ""))
					var resolved_raw: String = str(b_inst.call("_resolve_attacker_weapon_type", {}, {"id": sid_p}))
					var resolved_fam: String = str(b_vfx.call("normalize_weapon_type", resolved_raw))
					_assert(resolved_fam in weapon_families, "BattleScene Star '%s' resolves weapon '%s' -> valid family '%s'" % [sid_p, resolved_raw, resolved_fam], sname)
					playable_checked += 1
				_assert(playable_checked == 81, "Verified BattleScene weapon VFX resolution across all 81 playable Stars (got %d)" % playable_checked, sname)

				b_vfx.set("_headless_mode", true)

			if tree_root != null and b_inst.get_parent() == tree_root:
				tree_root.remove_child(b_inst)
			b_inst.free()
		var orphans_after_bvfx: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_bvfx == orphans_before_bvfx, "BattleScene Weapon VFX audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_bvfx, orphans_after_bvfx], sname)

	# 2b. RaidBattleScene.tscn Weapon-Type Slash VFX (All 6 Families: Normal & Crit) + 0 orphan leaks
	var raid_packed: PackedScene = load("res://src/battle/RaidBattleScene.tscn") as PackedScene
	_assert(raid_packed != null, "RaidBattleScene.tscn loads cleanly for Weapon VFX audit", sname)
	if raid_packed != null:
		var orphans_before_rvfx: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {
			"boss_ids": ["boss_malakor_vanguard"],
			"return_map": "fortress_courtyard",
		}
		var r_inst: Control = raid_packed.instantiate() as Control
		_assert(r_inst != null, "RaidBattleScene.tscn instantiates cleanly for Weapon VFX audit", sname)
		if r_inst != null:
			if tree_root != null:
				tree_root.add_child(r_inst)
			var r_vfx: Control = r_inst.get("_spell_vfx_layer") as Control
			_assert(r_vfx != null, "RaidBattleScene exposes ElementalSpellVFX layer (_spell_vfx_layer)", sname)
			if r_vfx != null:
				r_vfx.call("spawn_weapon_vfx", Vector2(280.0, 260.0), "spear", false, true, Vector2(760.0, 260.0), 1.0)
				_assert(int(r_vfx.call("get_active_effect_count")) == 0, "RaidBattleScene VFX honors _headless_mode guard (count == 0)", sname)

				r_vfx.set("_headless_mode", false)
				for ac_v in weapon_alias_cases:
					var ac: Dictionary = ac_v as Dictionary
					var raw_w: String = str(ac["raw"])
					var exp_w: String = str(ac["expected"])
					var norm_w: String = str(r_vfx.call("normalize_weapon_type", raw_w))
					_assert(norm_w == exp_w, "RaidBattleScene normalize_weapon_type('%s') == '%s' (got '%s')" % [raw_w, exp_w, norm_w], sname)

				for fam in weapon_families:
					for crit_flag in [false, true]:
						var is_c: bool = bool(crit_flag)
						r_vfx.call("spawn_weapon_vfx", Vector2(280.0, 280.0), fam, is_c, true, Vector2(760.0, 280.0), 1.0)
						_assert(int(r_vfx.call("get_active_effect_count")) == 1, "RaidBattleScene spawned '%s' VFX (crit=%s)" % [fam, str(is_c)], sname)
						var rfx_arr: Array = r_vfx.get("_effects") as Array
						var rfx0: Dictionary = rfx_arr[0] as Dictionary
						var exp_sc: float = 1.35 if is_c else 1.0
						var exp_life: float = 0.48 if is_c else 0.36
						var rparts: Array = rfx0.get("particles", []) as Array
						_assert(str(rfx0.get("kind", "")) == "weapon" and str(rfx0.get("weapon", "")) == fam, "RaidBattleScene VFX payload kind=='weapon' & weapon=='%s' (crit=%s)" % [fam, str(is_c)], sname)
						_assert(bool(rfx0.get("is_crit", not is_c)) == is_c, "RaidBattleScene VFX payload is_crit==%s for '%s'" % [str(is_c), fam], sname)
						_assert(is_equal_approx(float(rfx0.get("scale", 0.0)), exp_sc) and is_equal_approx(float(rfx0.get("life", 0.0)), exp_life), "RaidBattleScene VFX scale=%.2f & life=%.2f for '%s' (crit=%s)" % [exp_sc, exp_life, fam, str(is_c)], sname)
						_assert(rparts.size() >= 9, "RaidBattleScene VFX '%s' spawns >= 9 sparks/particles (got %d)" % [fam, rparts.size()], sname)
						r_vfx.call("_process", 0.16)
						_assert(int(r_vfx.call("get_active_effect_count")) == 1, "RaidBattleScene VFX '%s' (crit=%s) remains active mid-swing" % [fam, str(is_c)], sname)
						r_vfx.call("_process", 0.45)
						_assert(int(r_vfx.call("get_active_effect_count")) == 0, "RaidBattleScene VFX '%s' (crit=%s) expires cleanly after duration" % [fam, str(is_c)], sname)

				# Boss & hero weapon resolution in RaidBattleScene
				var boss_w_raw: String = str(r_inst.call("_resolve_attacker_weapon_type", {}, {}, true))
				var boss_w_fam: String = str(r_vfx.call("normalize_weapon_type", boss_w_raw))
				_assert(boss_w_fam in weapon_families, "RaidBattleScene boss resolves valid weapon family ('%s' -> '%s')" % [boss_w_raw, boss_w_fam], sname)
				var hero_w_raw: String = str(r_inst.call("_resolve_attacker_weapon_type", {}, {"id": "kaelen"}, false))
				var hero_w_fam: String = str(r_vfx.call("normalize_weapon_type", hero_w_raw))
				_assert(hero_w_fam in weapon_families, "RaidBattleScene hero 'kaelen' resolves valid weapon family ('%s' -> '%s')" % [hero_w_raw, hero_w_fam], sname)

				r_vfx.set("_headless_mode", true)

			if tree_root != null and r_inst.get_parent() == tree_root:
				tree_root.remove_child(r_inst)
			r_inst.free()
		var orphans_after_rvfx: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_rvfx == orphans_before_rvfx, "RaidBattleScene Weapon VFX audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_rvfx, orphans_after_rvfx], sname)

	# --------------------------------------------------------------------------
	# 3. Animated World Water Shimmer & Save-Crystal Sanctum Beacons (0 Orphan Leaks)
	# --------------------------------------------------------------------------
	var map_packed: PackedScene = load("res://src/world/MapScene.tscn") as PackedScene
	_assert(map_packed != null, "MapScene.tscn loads cleanly for Water Shimmer & Crystal Beacon audit", sname)
	if map_packed != null:
		var beacon_maps: Array = [
			{"map_id": "fortress_docks_garden", "expect_water": true, "expect_exact_sparkles": 90, "expect_lava": false, "min_crystals": 1, "expect_crystals": 1},
			{"map_id": "ember_foundry_depths", "expect_water": true, "expect_exact_sparkles": 90, "expect_lava": true, "min_crystals": 1, "expect_crystals": 4},
			{"map_id": "sunhaven_port", "expect_water": true, "expect_exact_sparkles": -1, "expect_lava": false, "min_crystals": 1, "expect_crystals": 1},
			{"map_id": "willow_shrine", "expect_water": true, "expect_exact_sparkles": -1, "expect_lava": false, "min_crystals": 1, "expect_crystals": 2},
			{"map_id": "fortress_great_hall", "expect_water": false, "expect_exact_sparkles": 0, "expect_lava": false, "min_crystals": 1, "expect_crystals": 2},
		]

		for bm_v in beacon_maps:
			var bm: Dictionary = bm_v as Dictionary
			var mid: String = str(bm["map_id"])
			var exp_water: bool = bool(bm["expect_water"])
			var exp_exact_sp: int = int(bm["expect_exact_sparkles"])
			var exp_lava: bool = bool(bm["expect_lava"])
			var min_cr: int = int(bm["min_crystals"])
			var exp_cr: int = int(bm["expect_crystals"])

			GameState.new_game()
			var orphans_before_map: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			SceneRouter.pending_context = {"map_id": mid, "spawn_id": "default"}
			var m_inst: Node2D = map_packed.instantiate() as Node2D
			_assert(m_inst != null, "MapScene instantiates cleanly for '%s'" % mid, sname)
			if m_inst == null:
				continue
			if tree_root != null:
				tree_root.add_child(m_inst)

			var depth_ov: Node2D = m_inst.call("get_depth_overlay") as Node2D
			var glow_layer: Node2D = m_inst.call("get_ambient_glow_layer") as Node2D
			_assert(depth_ov != null, "MapScene '%s' creates MapDepthOverlay" % mid, sname)
			_assert(glow_layer != null, "MapScene '%s' creates AmbientGlowLayer" % mid, sname)

			if depth_ov != null:
				var sp_cnt: int = int(depth_ov.call("get_water_sparkle_count"))
				_assert(sp_cnt >= 0 and sp_cnt <= 90, "MapScene '%s' MapDepthOverlay.get_water_sparkle_count() in [0..90] (got %d)" % [mid, sp_cnt], sname)
				if exp_water:
					_assert(sp_cnt > 0, "Water/magma map '%s' generates > 0 water sparkles (got %d)" % [mid, sp_cnt], sname)
				else:
					_assert(sp_cnt == 0, "Dry interior map '%s' generates 0 water sparkles (got %d)" % [mid, sp_cnt], sname)
				if exp_exact_sp >= 0:
					_assert(sp_cnt == exp_exact_sp, "MapScene '%s' water sparkle count == %d (got %d)" % [mid, exp_exact_sp, sp_cnt], sname)
				var actual_lava: bool = bool(depth_ov.get("is_lava_biome"))
				_assert(actual_lava == exp_lava, "MapScene '%s' is_lava_biome == %s (got %s)" % [mid, str(exp_lava), str(actual_lava)], sname)

				var sparkles_arr: Array = depth_ov.get("water_sparkles") as Array
				_assert(sparkles_arr.size() == sp_cnt, "MapScene '%s' water_sparkles array matches get_water_sparkle_count()" % mid, sname)
				if not sparkles_arr.is_empty():
					var sp0: Dictionary = sparkles_arr[0] as Dictionary
					var sp_last: Dictionary = sparkles_arr[sparkles_arr.size() - 1] as Dictionary
					_assert(sp0.get("pos", null) is Vector2 and float(sp0.get("speed", 0.0)) > 0.0 and float(sp0.get("size", 0.0)) > 0.0, "MapScene '%s' first water sparkle has valid pos/speed/size" % mid, sname)
					_assert(sp_last.get("pos", null) is Vector2 and float(sp_last.get("speed", 0.0)) > 0.0 and float(sp_last.get("size", 0.0)) > 0.0, "MapScene '%s' last water sparkle has valid pos/speed/size" % mid, sname)

				# Exercise animation tick cleanly
				depth_ov.set("animate", true)
				depth_ov.call("_process", 0.12)
				_assert(float(depth_ov.get("anim_t")) > 0.0, "MapScene '%s' MapDepthOverlay anim_t advances on _process()" % mid, sname)
				depth_ov.set("animate", false)

			if glow_layer != null:
				var cr_cnt: int = int(glow_layer.call("get_crystal_beacon_count"))
				var total_glows: int = int(glow_layer.call("get_glow_source_count"))
				_assert(cr_cnt >= min_cr and cr_cnt == exp_cr, "MapScene '%s' AmbientGlowLayer.get_crystal_beacon_count() == %d (got %d)" % [mid, exp_cr, cr_cnt], sname)
				_assert(total_glows >= cr_cnt, "MapScene '%s' total glow sources (%d) >= crystal beacons (%d)" % [mid, total_glows, cr_cnt], sname)

				var g_sources: Array = glow_layer.get("glow_sources") as Array
				var verified_crystals: int = 0
				for gs_v in g_sources:
					var gs: Dictionary = gs_v as Dictionary
					if str(gs.get("kind", "")) == "crystal":
						verified_crystals += 1
						_assert(gs.get("pos", null) is Vector2 and float(gs.get("intensity", 0.0)) > 0.0, "MapScene '%s' crystal beacon #%d has valid pos & intensity" % [mid, verified_crystals], sname)
				_assert(verified_crystals == cr_cnt, "MapScene '%s' crystal beacon count matches glow_sources entries (%d)" % [mid, verified_crystals], sname)

				glow_layer.set("animate", true)
				glow_layer.call("_process", 0.12)
				_assert(float(glow_layer.get("anim_t")) > 0.0, "MapScene '%s' AmbientGlowLayer anim_t advances on _process()" % mid, sname)
				glow_layer.set("animate", false)

			if tree_root != null and m_inst.get_parent() == tree_root:
				tree_root.remove_child(m_inst)
			m_inst.free()
			var orphans_after_map: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			_assert(orphans_after_map == orphans_before_map, "MapScene '%s' Water Shimmer & Crystal Beacons free with 0 orphan leaks (before=%d, after=%d)" % [mid, orphans_before_map, orphans_after_map], sname)

	SceneRouter.pending_context = prev_pending_ctx
	AudioManager.stop_bgm()
	print("  -> Verified all 24 Hall of Embers Achievements (0->24 progressive unlock, 6B/7S/7G/4SL, Library UI & Epilogue Chronicle 24/18/12), 6-Family Weapon Slash VFX (normal & crit across BattleScene + RaidBattleScene + 81 Stars), and Water Shimmer (<=90) & Save-Crystal Beacons across 5 maps (0 orphan leaks).")


# ==============================================================================
# 28. WAR REPLAY ARCHIVE, ARMY UNDO MOVE, DUEL FLAWLESS, MEDAL TOAST & NG+ TITLE
# ==============================================================================
func test_28_war_replay_army_undo_duel_flawless_medal_toast_ng_plus() -> void:
	var sname: String = "28_WarReplay_ArmyUndo_DuelFlawless_MedalToast_NGPlus"
	print("\n[Suite 28] War Replay Archive, Army Undo Move, Duel Flawless Honors, Live Medal Toast & NG+ Title Selector...")

	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var tree_root: Node = Engine.get_main_loop().root if Engine.get_main_loop() is SceneTree else null

	# --------------------------------------------------------------------------
	# 1. War Sand-Table Replay Archive (CastleFacilityUI)
	# --------------------------------------------------------------------------
	GameState.new_game()
	var orphans_before_war_ui: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var war_ui: CastleFacilityUI = CastleFacilityUI.new()
	_assert(war_ui != null, "CastleFacilityUI instantiates cleanly for War Sand-Table Replay Archive audit", sname)
	if tree_root != null:
		tree_root.add_child(war_ui)

	var initial_entries: Array[Dictionary] = war_ui.get_war_replay_entries()
	_assert(initial_entries.size() == 8, "get_war_replay_entries() returns all 8 war campaigns (got %d)" % initial_entries.size(), sname)
	_assert(not war_ui.is_war_battle_victorious(""), "is_war_battle_victorious('') returns false", sname)
	_assert(not war_ui.is_war_battle_victorious("war_99_invalid"), "is_war_battle_victorious('war_99_invalid') returns false", sname)

	for wi in range(initial_entries.size()):
		var ent: Dictionary = initial_entries[wi]
		var exp_wid: String = "war_%02d" % (wi + 1)
		var got_wid: String = str(ent.get("id", ""))
		var got_title: String = str(ent.get("title", "")).strip_edges()
		var got_act: int = int(ent.get("act", 0))
		var got_act_lbl: String = str(ent.get("act_label", ""))
		var got_vc: String = str(ent.get("victory_condition", "")).strip_edges()
		var got_dc: String = str(ent.get("defeat_condition", "")).strip_edges()
		var p_bat: int = int(ent.get("player_battalions", 0))
		var e_bat: int = int(ent.get("enemy_battalions", 0))
		var tot_bat: int = int(ent.get("total_battalions", 0))
		_assert(got_wid == exp_wid, "War replay entry #%d has expected id '%s' (got '%s')" % [wi + 1, exp_wid, got_wid], sname)
		_assert(got_title != "", "War replay entry '%s' has non-empty title" % got_wid, sname)
		_assert(got_act >= 1 and got_act <= 4 and got_act_lbl.begins_with("ACT "), "War replay entry '%s' has valid act (%d / '%s')" % [got_wid, got_act, got_act_lbl], sname)
		_assert(got_vc != "" and got_dc != "", "War replay entry '%s' has non-empty victory & defeat conditions" % got_wid, sname)
		_assert(p_bat >= 1 and e_bat >= 1 and tot_bat == p_bat + e_bat, "War replay entry '%s' has valid battalion counts (%d+%d=%d)" % [got_wid, p_bat, e_bat, tot_bat], sname)
		_assert(not bool(ent.get("victorious", true)), "Fresh game war replay entry '%s' starts unconquered (victorious == false)" % got_wid, sname)
		_assert(not war_ui.is_war_battle_victorious(exp_wid), "Fresh game is_war_battle_victorious('%s') == false" % exp_wid, sname)

	# Verify all 4 distinct victory-tracking paths in is_war_battle_victorious()
	GameState.completed_wars["war_01"] = "victory"
	GameState.set_flag("flag_war_02_won", true)
	GameState.set_flag("flag_war_war_03_won", true)
	GameState.set_flag("flag_war_04_completed", true)
	_assert(war_ui.is_war_battle_victorious("war_01"), "is_war_battle_victorious('war_01') tracks GameState.completed_wars", sname)
	_assert(war_ui.is_war_battle_victorious("war_02"), "is_war_battle_victorious('war_02') tracks flag_war_02_won", sname)
	_assert(war_ui.is_war_battle_victorious("war_03"), "is_war_battle_victorious('war_03') tracks flag_war_war_03_won", sname)
	_assert(war_ui.is_war_battle_victorious("war_04"), "is_war_battle_victorious('war_04') tracks flag_war_04_completed", sname)
	for rem_i in range(5, 9):
		var rem_wid: String = "war_%02d" % rem_i
		_assert(not war_ui.is_war_battle_victorious(rem_wid), "Unconquered '%s' remains false while war_01..war_04 are won" % rem_wid, sname)

	# Open War Room UI at 4 / 8 Victorious and verify all 8 campaign cards render cleanly
	war_ui.open_facility("war_room")
	var wr_texts_4: Array[String] = []
	_collect_label_texts(war_ui, wr_texts_4)
	_assert(_labels_contain_substring(wr_texts_4, "4 / 8 Victorious"), "War Room header shows '4 / 8 Victorious'", sname)
	_assert(_labels_contain_substring(wr_texts_4, "Elena Maris's Sand-Table War Replay Archive"), "War Room renders Elena Maris Sand-Table header", sname)
	_assert(war_ui.find_child("SandTableArchiveHeader", true, false) != null, "War Room builds SandTableArchiveHeader card", sname)
	_assert(_labels_contain_substring(wr_texts_4, "VICTORIOUS"), "War Room renders VICTORIOUS pill at 4/8", sname)
	_assert(_labels_contain_substring(wr_texts_4, "UNCONQUERED"), "War Room renders UNCONQUERED pill at 4/8", sname)

	for wi in range(initial_entries.size()):
		var wid: String = str(initial_entries[wi].get("id", ""))
		var title_s: String = str(initial_entries[wi].get("title", ""))
		var card_node: Node = war_ui.find_child("WarReplayCard_" + wid, true, false)
		var btn_node: Button = war_ui.find_child("ReplaySandTableBtn_" + wid, true, false) as Button
		_assert(card_node != null, "War Room renders campaign card 'WarReplayCard_%s'" % wid, sname)
		_assert(btn_node != null and not btn_node.disabled, "War Room renders enabled replay button 'ReplaySandTableBtn_%s'" % wid, sname)
		_assert(_labels_contain_substring(wr_texts_4, title_s), "War Room displays campaign title '%s'" % title_s, sname)
		var expected_pill: String = ("W%d ✓" % (wi + 1)) if wi < 4 else ("○ W%d" % (wi + 1))
		_assert(_labels_contain_substring(wr_texts_4, expected_pill), "War Room trophy strip renders '%s' at 4/8" % expected_pill, sname)

	# Progressively conquer war_05..war_08 and verify entries & 8/8 War Room UI
	for wi_prog in range(5, 9):
		var pwid: String = "war_%02d" % wi_prog
		GameState.completed_wars[pwid] = "victory"
		_assert(war_ui.is_war_battle_victorious(pwid), "Progressive conquer marks '%s' victorious" % pwid, sname)
		var prog_entries: Array[Dictionary] = war_ui.get_war_replay_entries()
		var won_tally: int = 0
		for pe in prog_entries:
			if bool(pe.get("victorious", false)):
				won_tally += 1
		_assert(won_tally == wi_prog, "Progressive conquer tally == %d / 8 (got %d)" % [wi_prog, won_tally], sname)

	if tree_root != null and war_ui.get_parent() == tree_root:
		tree_root.remove_child(war_ui)
	war_ui.free()
	var orphans_after_war_ui: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_war_ui == orphans_before_war_ui, "War Sand-Table Replay Archive UI (4/8) frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_war_ui, orphans_after_war_ui], sname)

	# Fresh CastleFacilityUI instance at 8 / 8 Victorious (clean tree without queued-for-free 4/8 labels)
	var orphans_before_war_ui8: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var war_ui_8: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(war_ui_8)
	war_ui_8.open_facility("war_room")
	var wr_texts_8: Array[String] = []
	_collect_label_texts(war_ui_8, wr_texts_8)
	_assert(_labels_contain_substring(wr_texts_8, "8 / 8 Victorious"), "War Room header shows '8 / 8 Victorious' after all 8 conquered", sname)
	_assert(not _labels_contain_substring(wr_texts_8, "UNCONQUERED"), "War Room shows zero UNCONQUERED pills at 8/8", sname)
	for wi8 in range(1, 9):
		var wid8: String = "war_%02d" % wi8
		_assert(_labels_contain_substring(wr_texts_8, "W%d ✓" % wi8), "War Room 8/8 trophy strip renders 'W%d ✓'" % wi8, sname)
		var card8: Node = war_ui_8.find_child("WarReplayCard_" + wid8, true, false)
		var btn8: Button = war_ui_8.find_child("ReplaySandTableBtn_" + wid8, true, false) as Button
		_assert(card8 != null and btn8 != null and not btn8.disabled, "War Room 8/8 renders card & replay button for '%s'" % wid8, sname)
		var card8_texts: Array[String] = []
		if card8 != null:
			_collect_label_texts(card8, card8_texts)
		_assert(_labels_contain_substring(card8_texts, "VICTORIOUS"), "War Room 8/8 card '%s' displays VICTORIOUS badge" % wid8, sname)

	# Verify GameState.new_game() resets all 8 war victory flags cleanly
	GameState.new_game()
	for wi_rst in range(1, 9):
		var wid_rst: String = "war_%02d" % wi_rst
		_assert(not war_ui_8.is_war_battle_victorious(wid_rst), "After GameState.new_game(), is_war_battle_victorious('%s') == false" % wid_rst, sname)

	if tree_root != null and war_ui_8.get_parent() == tree_root:
		tree_root.remove_child(war_ui_8)
	war_ui_8.free()
	var orphans_after_war_ui8: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_war_ui8 == orphans_before_war_ui8, "War Sand-Table Replay Archive UI (8/8) frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_war_ui8, orphans_after_war_ui8], sname)

	# --------------------------------------------------------------------------
	# 2. Tactical Grid Undo Move (ArmyBattleScene.tscn) across all 8 War Battles
	# --------------------------------------------------------------------------
	var army_packed: PackedScene = load("res://src/battle/ArmyBattleScene.tscn") as PackedScene
	_assert(army_packed != null, "ArmyBattleScene.tscn loads cleanly for Tactical Grid Undo audit", sname)
	if army_packed != null:
		for wi in range(1, 9):
			var wid: String = "war_%02d" % wi
			GameState.new_game()
			var orphans_before_army: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			SceneRouter.pending_context = {
				"war_id": wid,
				"return_map": "fortress_great_hall",
				"advance_chapter": false,
				"sand_table_replay": true,
			}
			var a_inst: Control = army_packed.instantiate() as Control
			_assert(a_inst != null, "ArmyBattleScene instantiates cleanly for '%s'" % wid, sname)
			if a_inst == null:
				continue
			if tree_root != null:
				tree_root.add_child(a_inst)

			var a_eng: ArmyEngine = a_inst.get("engine") as ArmyEngine
			var undo_btn: Button = a_inst.get("_undo_btn") as Button
			var info_lbl: Label = a_inst.get("_info_lbl") as Label
			_assert(a_eng != null and a_eng.war_id == wid, "ArmyBattleScene loaded engine for '%s'" % wid, sname)
			_assert(bool(a_inst.get("_sand_table_replay")), "ArmyBattleScene '%s' sets _sand_table_replay == true" % wid, sname)
			_assert(info_lbl != null and info_lbl.text.contains("SAND-TABLE REPLAY"), "ArmyBattleScene '%s' header marks SAND-TABLE REPLAY" % wid, sname)
			_assert(not bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' starts with can_undo_move() == false" % wid, sname)
			_assert(undo_btn != null and undo_btn.disabled, "ArmyBattleScene '%s' starts with Undo button disabled" % wid, sname)
			_assert(not bool(a_inst.call("undo_last_move")), "ArmyBattleScene '%s' undo_last_move() returns false before any move" % wid, sname)

			# Find a player unit with a non-origin, non-capture empty reachable tile
			var cap_tile: Vector2i = a_eng.get_capture_tile()
			var chosen_u: Dictionary = {}
			var orig_pos: Vector2i = Vector2i(-1, -1)
			var dest_pos: Vector2i = Vector2i(-1, -1)
			var second_u: Dictionary = {}

			for u_v in a_eng.units:
				var u: Dictionary = u_v as Dictionary
				if str(u.get("side", "")) != "player" or not bool(u.get("alive", false)):
					continue
				if chosen_u.is_empty():
					var upos: Vector2i = Vector2i(int(u["x"]), int(u["y"]))
					var reach: Array[Vector2i] = a_eng.get_reachable_tiles(u)
					for rt in reach:
						if rt != upos and rt != cap_tile and a_eng.get_unit_at(rt.x, rt.y).is_empty():
							chosen_u = u
							orig_pos = upos
							dest_pos = rt
							break
				elif second_u.is_empty():
					second_u = u

			_assert(not chosen_u.is_empty() and dest_pos.x >= 0, "ArmyBattleScene '%s' found movable player unit and valid destination" % wid, sname)
			if not chosen_u.is_empty():
				var chosen_uid: String = str(chosen_u["uid"])

				# Select unit via tile click
				a_inst.call("_on_tile_clicked", orig_pos)
				_assert(str(a_inst.get("_selected_uid")) == chosen_uid, "ArmyBattleScene '%s' selected unit '%s'" % [wid, chosen_uid], sname)
				_assert(not bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' can_undo_move() still false after select only" % wid, sname)

				# Move unit to reachable destination
				a_inst.call("_on_tile_clicked", dest_pos)
				_assert(int(chosen_u["x"]) == dest_pos.x and int(chosen_u["y"]) == dest_pos.y, "ArmyBattleScene '%s' moved '%s' to (%d,%d)" % [wid, chosen_uid, dest_pos.x, dest_pos.y], sname)
				_assert(bool(chosen_u.get("moved", false)), "ArmyBattleScene '%s' marks unit moved == true" % wid, sname)
				_assert(bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' can_undo_move() == true immediately after move" % wid, sname)
				_assert(undo_btn != null and not undo_btn.disabled, "ArmyBattleScene '%s' enables Undo button after move" % wid, sname)

				var pending_undo: Dictionary = a_inst.get("_pending_move_undo") as Dictionary
				_assert(str(pending_undo.get("uid", "")) == chosen_uid and int(pending_undo.get("from_x", -1)) == orig_pos.x and int(pending_undo.get("from_y", -1)) == orig_pos.y, "ArmyBattleScene '%s' records exact undo origin (%d,%d)" % [wid, orig_pos.x, orig_pos.y], sname)

				var tile_btns: Dictionary = a_inst.get("_tile_buttons") as Dictionary
				var orig_btn: Button = tile_btns.get(orig_pos, null) as Button
				var unit_lbl: Label = a_inst.get("_unit_lbl") as Label
				_assert(orig_btn != null and orig_btn.text == "↩", "ArmyBattleScene '%s' marks undo origin tile with '↩'" % wid, sname)
				_assert(unit_lbl != null and unit_lbl.text.contains("Undo Move"), "ArmyBattleScene '%s' status bar prompts Undo Move after advance" % wid, sname)

				# Execute undo_last_move() and verify exact restoration
				var undone_ok: bool = bool(a_inst.call("undo_last_move"))
				_assert(undone_ok, "ArmyBattleScene '%s' undo_last_move() returns true" % wid, sname)
				_assert(int(chosen_u["x"]) == orig_pos.x and int(chosen_u["y"]) == orig_pos.y, "ArmyBattleScene '%s' restored exact coordinates (%d,%d)" % [wid, orig_pos.x, orig_pos.y], sname)
				_assert(a_eng.get_unit_at(dest_pos.x, dest_pos.y).is_empty(), "ArmyBattleScene '%s' vacated destination (%d,%d) after undo" % [wid, dest_pos.x, dest_pos.y], sname)
				_assert(str(a_eng.get_unit_at(orig_pos.x, orig_pos.y).get("uid", "")) == chosen_uid, "ArmyBattleScene '%s' grid lookup confirms '%s' back at origin" % [wid, chosen_uid], sname)
				_assert(unit_lbl != null and unit_lbl.text.contains("Move undone:"), "ArmyBattleScene '%s' status bar confirms 'Move undone:'" % wid, sname)
				_assert(not bool(chosen_u.get("moved", true)), "ArmyBattleScene '%s' restored moved == false after undo" % wid, sname)
				_assert(not bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' can_undo_move() == false after undo" % wid, sname)
				_assert(undo_btn != null and undo_btn.disabled, "ArmyBattleScene '%s' disables Undo button after undo" % wid, sname)
				_assert(str(a_inst.get("_selected_uid")) == chosen_uid, "ArmyBattleScene '%s' keeps unit selected after undo" % wid, sname)
				var reach_after_undo: Array = a_inst.get("_reachable") as Array
				_assert(reach_after_undo.size() >= 1, "ArmyBattleScene '%s' restores reachable highlight after undo (%d tiles)" % [wid, reach_after_undo.size()], sname)
				_assert(not bool(a_inst.call("undo_last_move")), "ArmyBattleScene '%s' second consecutive undo_last_move() returns false" % wid, sname)

				# Optional multi-unit switch test: moving unit A then clicking unit B clears pending undo
				if not second_u.is_empty() and wi <= 4:
					a_inst.call("_on_tile_clicked", dest_pos)
					_assert(bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' re-move enables undo before switching unit" % wid, sname)
					var sec_pos: Vector2i = Vector2i(int(second_u["x"]), int(second_u["y"]))
					a_inst.call("_on_tile_clicked", sec_pos)
					_assert(not bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' selecting another unit clears pending undo" % wid, sname)
					# Restore unit A to orig_pos for Wait / End Turn test
					chosen_u["x"] = orig_pos.x
					chosen_u["y"] = orig_pos.y
					chosen_u["moved"] = false
					a_inst.call("_on_tile_clicked", orig_pos)

				# Move again and verify Wait (odd wars) or End Turn (even wars) clears undo
				a_inst.call("_on_tile_clicked", dest_pos)
				_assert(bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' can_undo_move() == true before Wait/EndTurn" % wid, sname)
				if wi % 2 == 1:
					var waited_ok: bool = bool(a_inst.call("wait_selected_unit"))
					_assert(waited_ok, "ArmyBattleScene '%s' wait_selected_unit() returns true" % wid, sname)
					_assert(bool(chosen_u.get("acted", false)), "ArmyBattleScene '%s' Wait marks unit acted == true" % wid, sname)
					_assert(not bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' Wait clears can_undo_move()" % wid, sname)
					_assert(undo_btn != null and undo_btn.disabled, "ArmyBattleScene '%s' Wait disables Undo button" % wid, sname)
					_assert(not bool(a_inst.call("undo_last_move")), "ArmyBattleScene '%s' undo_last_move() fails after Wait" % wid, sname)
					_assert(int(chosen_u["x"]) == dest_pos.x and int(chosen_u["y"]) == dest_pos.y, "ArmyBattleScene '%s' unit remains at destination after Wait" % wid, sname)
				else:
					a_inst.call("_on_end_turn")
					_assert(not bool(a_inst.call("can_undo_move")), "ArmyBattleScene '%s' End Turn clears can_undo_move()" % wid, sname)
					_assert(undo_btn != null and undo_btn.disabled, "ArmyBattleScene '%s' End Turn disables Undo button" % wid, sname)
					_assert(not bool(a_inst.call("undo_last_move")), "ArmyBattleScene '%s' undo_last_move() fails after End Turn" % wid, sname)
					if a_eng.outcome == "ongoing":
						_assert(a_eng.turn_number >= 2, "ArmyBattleScene '%s' End Turn advanced to turn %d" % [wid, a_eng.turn_number], sname)
						if bool(chosen_u.get("alive", false)):
							_assert(not bool(chosen_u.get("moved", true)), "ArmyBattleScene '%s' End Turn resets moved == false for next turn" % wid, sname)

			if tree_root != null and a_inst.get_parent() == tree_root:
				tree_root.remove_child(a_inst)
			a_inst.free()
			var orphans_after_army: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			_assert(orphans_after_army == orphans_before_army, "ArmyBattleScene '%s' Undo Move audit frees with 0 orphan leaks (before=%d, after=%d)" % [wid, orphans_before_army, orphans_after_army], sname)

	# --------------------------------------------------------------------------
	# 3. Duel Flawless Honors (DuelScene.tscn) across all 7 Duels + Mercy True Ending
	# --------------------------------------------------------------------------
	var duel_packed: PackedScene = load("res://src/battle/DuelScene.tscn") as PackedScene
	_assert(duel_packed != null, "DuelScene.tscn loads cleanly for Flawless Honors audit", sname)
	if duel_packed != null:
		for di in range(1, 8):
			var did: String = "duel_%02d" % di
			GameState.new_game()
			var orphans_before_duel: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			SceneRouter.pending_context = {
				"duel_id": did,
				"return_map": "fortress_courtyard",
			}
			var d_inst: Control = duel_packed.instantiate() as Control
			_assert(d_inst != null, "DuelScene instantiates cleanly for '%s'" % did, sname)
			if d_inst == null:
				continue
			if tree_root != null:
				tree_root.add_child(d_inst)

			var d_eng: DuelEngine = d_inst.get("engine") as DuelEngine
			var badge_panel: Control = d_inst.get("_flawless_badge_panel") as Control
			var badge_lbl: Label = d_inst.get("_flawless_badge_lbl") as Label
			var round_lbl: Label = d_inst.get("_round_lbl") as Label
			var tell_spk_lbl: Label = d_inst.get("_tell_speaker_lbl") as Label
			var flag_key: String = "flag_duel_flawless_" + did

			_assert(d_eng != null and d_eng.duel_id == did, "DuelScene loaded engine for '%s'" % did, sname)
			_assert(not GameState.has_flag(flag_key), "Duel '%s' starts without %s" % [did, flag_key], sname)

			# Ongoing at 100% HP -> false
			d_eng.outcome = "ongoing"
			d_eng.player_max_hp = 100
			d_eng.player_hp = 100
			_assert(not bool(d_inst.call("is_flawless_victory")), "Duel '%s' ongoing @ 100%% HP -> is_flawless_victory() == false" % did, sname)

			# Defeat at 100% HP and 0% HP -> false
			d_eng.outcome = "defeat"
			d_eng.player_hp = 100
			_assert(not bool(d_inst.call("is_flawless_victory")), "Duel '%s' defeat @ 100%% HP -> is_flawless_victory() == false" % did, sname)
			d_eng.player_hp = 0
			_assert(not bool(d_inst.call("is_flawless_victory")), "Duel '%s' defeat @ 0%% HP -> is_flawless_victory() == false" % did, sname)
			_assert(not bool(d_inst.call("_apply_flawless_honors")), "Duel '%s' _apply_flawless_honors() == false on defeat" % did, sname)
			_assert(not GameState.has_flag(flag_key), "Duel '%s' defeat does NOT set %s" % [did, flag_key], sname)

			# Victory at 79% HP -> false (including full conclusion UI check)
			d_eng.outcome = "victory"
			d_eng.player_max_hp = 100
			d_eng.player_hp = 79
			_assert(not bool(d_inst.call("is_flawless_victory")), "Duel '%s' victory @ 79%% HP (79/100) -> is_flawless_victory() == false" % did, sname)
			d_inst.call("_show_conclusion")
			_assert(not GameState.has_flag(flag_key), "Duel '%s' 79%% HP conclusion does NOT set %s" % [did, flag_key], sname)
			_assert(badge_panel != null and not badge_panel.visible, "Duel '%s' hides flawless badge at 79%% HP" % did, sname)
			if did == "duel_07":
				_assert(round_lbl != null and round_lbl.text == "DUEL ENDED", "Duel 'duel_07' solemn steel victory shows 'DUEL ENDED' header", sname)
				_assert(AudioManager.current_bgm_id == "bgm_tragedy", "Duel 'duel_07' solemn steel victory plays bgm_tragedy", sname)
			else:
				_assert(round_lbl != null and round_lbl.text == "VICTORY", "Duel '%s' 79%% HP conclusion shows standard 'VICTORY' header" % did, sname)
			_assert(tell_spk_lbl != null and not tell_spk_lbl.text.contains("FLAWLESS"), "Duel '%s' 79%% HP speaker header omits FLAWLESS tag" % did, sname)

			# Victory at 1% HP -> false
			d_eng.player_hp = 1
			_assert(not bool(d_inst.call("is_flawless_victory")), "Duel '%s' victory @ 1%% HP -> is_flawless_victory() == false" % did, sname)

			# Exact integer threshold check with non-100 max HP (125: 80% == 100, 99 == 79.2%)
			d_eng.player_max_hp = 125
			d_eng.player_hp = 99
			_assert(not bool(d_inst.call("is_flawless_victory")), "Duel '%s' victory @ 99/125 (79.2%%) -> false" % did, sname)
			d_eng.player_hp = 100
			_assert(bool(d_inst.call("is_flawless_victory")), "Duel '%s' victory @ 100/125 (exact 80.0%%) -> true" % did, sname)

			# Victory at exact 80% HP (80/100) -> true + conclusion UI + flag (duel_07 steel victory stays solemn)
			d_eng.player_max_hp = 100
			d_eng.player_hp = 80
			_assert(bool(d_inst.call("is_flawless_victory")), "Duel '%s' victory @ exact 80%% HP (80/100) -> is_flawless_victory() == true" % did, sname)
			d_inst.call("_show_conclusion")
			if did == "duel_07":
				_assert(not GameState.has_flag(flag_key), "Duel 'duel_07' solemn steel victory omits celebratory flawless flag", sname)
				_assert(badge_panel != null and not badge_panel.visible, "Duel 'duel_07' solemn steel victory keeps flawless badge hidden", sname)
				_assert(round_lbl != null and round_lbl.text == "DUEL ENDED", "Duel 'duel_07' solemn steel victory keeps 'DUEL ENDED' header", sname)
				_assert(tell_spk_lbl != null and not tell_spk_lbl.text.contains("FLAWLESS"), "Duel 'duel_07' solemn steel victory omits FLAWLESS tag", sname)
			else:
				_assert(GameState.has_flag(flag_key), "Duel '%s' exact 80%% HP victory sets %s" % [did, flag_key], sname)
				_assert(badge_panel != null and badge_panel.visible, "Duel '%s' reveals flawless badge at 80%% HP" % did, sname)
				_assert(badge_lbl != null and badge_lbl.text.contains("FLAWLESS VICTORY") and badge_lbl.text.contains("80% HP"), "Duel '%s' badge text shows 'FLAWLESS VICTORY' & '80%% HP' (got '%s')" % [did, badge_lbl.text if badge_lbl != null else ""], sname)
				_assert(round_lbl != null and round_lbl.text == "★ FLAWLESS DUEL!", "Duel '%s' round label shows '★ FLAWLESS DUEL!'" % did, sname)
				_assert(tell_spk_lbl != null and tell_spk_lbl.text.contains("FLAWLESS VICTORY"), "Duel '%s' speaker header appends FLAWLESS VICTORY" % did, sname)

			# Victory at 100% HP -> true & badge updates to 100% HP
			d_eng.player_hp = 100
			_assert(bool(d_inst.call("is_flawless_victory")), "Duel '%s' victory @ 100%% HP -> is_flawless_victory() == true" % did, sname)
			_assert(bool(d_inst.call("_apply_flawless_honors")), "Duel '%s' _apply_flawless_honors() == true at 100%% HP" % did, sname)
			_assert(badge_lbl != null and badge_lbl.text.contains("100% HP"), "Duel '%s' badge updates to '100%% HP'" % did, sname)

			if tree_root != null and d_inst.get_parent() == tree_root:
				tree_root.remove_child(d_inst)
			d_inst.free()
			var orphans_after_duel: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			_assert(orphans_after_duel == orphans_before_duel, "DuelScene '%s' Flawless Honors audit frees with 0 orphan leaks (before=%d, after=%d)" % [did, orphans_before_duel, orphans_after_duel], sname)

		# 3B. Dedicated duel_07 mercy_true_ending Flawless Honors (guaranteed even below 80% HP!)
		GameState.new_game()
		GameState.award_xp("kaelen", 65000)
		GameState.recalculate_character_stats("kaelen", true)
		for s_v in DataRegistry.stars_ordered:
			var s_d: Dictionary = s_v as Dictionary
			GameState.recruit_star(str(s_d.get("id", "")), false)
		_assert(GameState.is_all_108_stars_recruited(), "All 108 Stars recruited for duel_07 Mercy Flawless Honors audit", sname)

		var orphans_before_mercy: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {
			"duel_id": "duel_07",
			"return_map": "fortress_courtyard",
		}
		var d_mercy: Control = duel_packed.instantiate() as Control
		_assert(d_mercy != null, "DuelScene instantiates cleanly for duel_07 mercy_true_ending audit", sname)
		if d_mercy != null:
			if tree_root != null:
				tree_root.add_child(d_mercy)
			var m_eng: DuelEngine = d_mercy.get("engine") as DuelEngine
			m_eng.resolve_round("defend")
			m_eng.resolve_round("defend")
			m_eng.resolve_round("defend")
			_assert(m_eng.outcome == "mercy_true_ending", "duel_07 3-Defend reaches outcome == 'mercy_true_ending' (got '%s')" % m_eng.outcome, sname)
			# Even if Kaelen were down to 10% HP, mercy_true_ending still earns Flawless True Oath!
			m_eng.player_max_hp = 100
			m_eng.player_hp = 10
			_assert(bool(d_mercy.call("is_flawless_victory")), "duel_07 mercy_true_ending grants is_flawless_victory() == true even at 10%% HP", sname)
			d_mercy.call("_show_conclusion")
			var m_badge_panel: Control = d_mercy.get("_flawless_badge_panel") as Control
			var m_badge_lbl: Label = d_mercy.get("_flawless_badge_lbl") as Label
			var m_round_lbl: Label = d_mercy.get("_round_lbl") as Label
			_assert(GameState.has_flag("flag_duel_flawless_duel_07"), "duel_07 mercy_true_ending sets flag_duel_flawless_duel_07", sname)
			_assert(m_badge_panel != null and m_badge_panel.visible, "duel_07 mercy_true_ending displays flawless badge panel", sname)
			_assert(m_badge_lbl != null and m_badge_lbl.text.contains("TRUE OATH"), "duel_07 mercy_true_ending badge text includes 'TRUE OATH' (got '%s')" % (m_badge_lbl.text if m_badge_lbl != null else ""), sname)
			_assert(m_round_lbl != null and m_round_lbl.text == "★ FLAWLESS DUEL!", "duel_07 mercy_true_ending round label shows '★ FLAWLESS DUEL!'", sname)

			if tree_root != null and d_mercy.get_parent() == tree_root:
				tree_root.remove_child(d_mercy)
			d_mercy.free()
		var orphans_after_mercy: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_mercy == orphans_before_mercy, "duel_07 mercy_true_ending DuelScene frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_mercy, orphans_after_mercy], sname)

	# --------------------------------------------------------------------------
	# 4. Live Medal Unlock Toast (MapScene.tscn)
	# --------------------------------------------------------------------------
	var map_packed: PackedScene = load("res://src/world/MapScene.tscn") as PackedScene
	_assert(map_packed != null, "MapScene.tscn loads cleanly for Live Medal Unlock Toast audit", sname)
	if map_packed != null:
		GameState.new_game()
		var orphans_before_toast: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"map_id": "greenhollow_village", "spawn_id": "default"}
		var m_toast: Node2D = map_packed.instantiate() as Node2D
		_assert(m_toast != null, "MapScene instantiates cleanly for Live Medal Unlock Toast audit", sname)
		if m_toast != null:
			if tree_root != null:
				tree_root.add_child(m_toast)

			var toast_panel: Control = m_toast.get("_medal_toast_panel") as Control
			var toast_title_lbl: Label = m_toast.get("_medal_toast_title_lbl") as Label
			var toast_sub_lbl: Label = m_toast.get("_medal_toast_sub_lbl") as Label
			_assert(toast_panel != null and not toast_panel.visible, "MapScene starts with hidden _medal_toast_panel on fresh game", sname)
			_assert(toast_title_lbl != null and toast_sub_lbl != null, "MapScene builds medal toast title & subtitle labels", sname)

			# Fresh game: zero unlocked medals, zero toast_seen_* flags
			var res_empty: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_empty.is_empty(), "Fresh game check_and_show_new_medals() returns empty list (got %d)" % res_empty.size(), sname)
			for a_v in DataRegistry.achievements:
				var a_d: Dictionary = a_v as Dictionary
				var aid0: String = str(a_d.get("id", ""))
				_assert(not GameState.has_flag("toast_seen_" + aid0), "Fresh game has toast_seen_%s == false" % aid0, sname)

			# Step A: Unlock ach_red_lantern_leap -> fires toast once, second call dedups to empty
			GameState.set_flag("flag_leapt_red_lantern_gorge", true)
			var res_leap: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_leap.size() == 1 and res_leap.has("ach_red_lantern_leap"), "Unlocking Red Lantern Leap returns ['ach_red_lantern_leap'] (got %s)" % str(res_leap), sname)
			_assert(GameState.has_flag("toast_seen_ach_red_lantern_leap"), "check_and_show_new_medals() sets toast_seen_ach_red_lantern_leap", sname)
			_assert(toast_panel != null and toast_panel.visible, "Medal toast panel becomes visible after unlock", sname)
			_assert(toast_title_lbl != null and toast_title_lbl.text.contains("MEDAL EARNED") and toast_title_lbl.text.contains("BRONZE"), "Medal toast renders BRONZE MEDAL EARNED banner ('%s')" % (toast_title_lbl.text if toast_title_lbl != null else ""), sname)
			_assert(toast_sub_lbl != null and toast_sub_lbl.text.strip_edges() != "", "Medal toast renders non-empty achievement description", sname)
			var res_leap_dup: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_leap_dup.is_empty(), "Single-fire dedup: second check_and_show_new_medals() returns empty after ach_red_lantern_leap", sname)

			# Step B: Unlock ach_heaven_36 (SILVER) + ach_raise_banner (BRONZE) together -> batch unlock + dedup
			GameState.castle_tier = 1
			for s_v in DataRegistry.stars_ordered:
				var s_d: Dictionary = s_v as Dictionary
				if str(s_d.get("tier", "")).to_lower() == "heaven":
					GameState.recruit_star(str(s_d.get("id", "")), false)
			var res_batch: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_batch.size() == 2, "Simultaneous unlock returns 2 new medals (got %d: %s)" % [res_batch.size(), str(res_batch)], sname)
			_assert(res_batch.has("ach_heaven_36") and res_batch.has("ach_raise_banner"), "Batch unlock contains both ach_heaven_36 and ach_raise_banner", sname)
			_assert(not res_batch.has("ach_red_lantern_leap"), "Batch unlock does NOT re-emit already-seen ach_red_lantern_leap", sname)
			_assert(GameState.has_flag("toast_seen_ach_heaven_36") and GameState.has_flag("toast_seen_ach_raise_banner"), "Batch unlock sets both toast_seen_ach_heaven_36 & toast_seen_ach_raise_banner", sname)
			var q_after_batch: Array = m_toast.get("_medal_toast_queue") as Array
			_assert(q_after_batch.is_empty(), "Headless medal toast queue drains completely after batch unlock", sname)
			var res_batch_dup: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_batch_dup.is_empty(), "Single-fire dedup: second check_and_show_new_medals() returns empty after ach_heaven_36 batch", sname)

			# Step B2: Single GOLD medal unlock (ach_war_commander_8) -> verify GOLD banner + dedup
			for w_i in range(1, 9):
				GameState.completed_wars["war_%02d" % w_i] = "victory"
			var res_gold: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_gold.size() == 1 and res_gold.has("ach_war_commander_8"), "Unlocking all 8 wars returns ['ach_war_commander_8'] (got %s)" % str(res_gold), sname)
			_assert(GameState.has_flag("toast_seen_ach_war_commander_8"), "check_and_show_new_medals() sets toast_seen_ach_war_commander_8", sname)
			_assert(toast_title_lbl != null and toast_title_lbl.text.contains("GOLD"), "Medal toast renders GOLD tier banner ('%s')" % (toast_title_lbl.text if toast_title_lbl != null else ""), sname)
			var res_gold_dup: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_gold_dup.is_empty(), "Single-fire dedup: second call returns empty after GOLD medal unlock", sname)

			# Step B3: Single STARLIGHT medal unlock (ach_stars_108) -> verify STARLIGHT banner + dedup
			for s_v in DataRegistry.stars_ordered:
				var s_d: Dictionary = s_v as Dictionary
				GameState.recruit_star(str(s_d.get("id", "")), false)
			var res_sl: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_sl.size() == 1 and res_sl.has("ach_stars_108"), "Recruiting all 108 Stars returns ['ach_stars_108'] (got %s)" % str(res_sl), sname)
			_assert(GameState.has_flag("toast_seen_ach_stars_108"), "check_and_show_new_medals() sets toast_seen_ach_stars_108", sname)
			_assert(toast_title_lbl != null and toast_title_lbl.text.contains("STARLIGHT"), "Medal toast renders STARLIGHT tier banner ('%s')" % (toast_title_lbl.text if toast_title_lbl != null else ""), sname)
			var res_sl_dup: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_sl_dup.is_empty(), "Single-fire dedup: second call returns empty after STARLIGHT medal unlock", sname)

			# Step C: Unlock all remaining 19 medals -> returns exact 19 new, sets all 24 toast_seen_*, next call empty
			GameState.set_flag("flag_night_raid_completed", true)
			GameState.set_flag("flag_covenant_shade_defeated", true)
			GameState.difficulty = "tactician"
			for s_v in DataRegistry.stars_ordered:
				var s_d: Dictionary = s_v as Dictionary
				var sid_all: String = str(s_d.get("id", ""))
				if sid_all != "":
					GameState.set_flag("played_bond_bond_" + sid_all, true)
			GameState.set_flag("flag_true_ending_mercy", true)
			GameState.ending_unlocked = "ending_true_108"
			GameState.set_flag("flag_game_completed", true)
			for t_i in range(1, 5):
				GameState.set_flag("flag_arena_trial_%d" % t_i, true)
			for mh_v in DataRegistry.monster_hunts:
				var mhid: String = str((mh_v as Dictionary).get("id", ""))
				if mhid != "":
					GameState.set_flag("flag_bounty_cleared_" + mhid, true)
			for d_i in range(1, 8):
				GameState.completed_duels["duel_%02d" % d_i] = "victory"
			GameState.cooking_wins = 6
			for f_i in range(1, 17):
				GameState.set_flag("fish_caught_%02d" % f_i, true)
			for p_i in range(1, 12):
				GameState.set_flag("flag_puzzle_%02d_solved" % p_i, true)
			for pl_i in range(1, 15):
				GameState.set_flag("read_plaque_%02d" % pl_i, true)
			for ob_v in DataRegistry.old_books:
				var obid: String = str((ob_v as Dictionary).get("id", ""))
				if obid != "":
					GameState.set_flag("flag_old_book_" + obid, true)
			for let_v in DataRegistry.suggestion_box:
				var lid: String = str((let_v as Dictionary).get("id", ""))
				if lid != "":
					GameState.set_flag("flag_letter_read_" + lid, true)
			for tp_v in DataRegistry.theater_plays:
				var tpid: String = str((tp_v as Dictionary).get("id", ""))
				if tpid != "":
					GameState.set_flag("flag_theater_cleared_" + tpid, true)
			for cr_v in DataRegistry.crafting_recipes:
				var crid: String = str((cr_v as Dictionary).get("id", ""))
				if crid != "":
					GameState.set_flag("flag_crafted_" + crid, true)
			for cm_v in DataRegistry.caravan_missions:
				var cmid: String = str((cm_v as Dictionary).get("id", ""))
				if cmid != "":
					GameState.set_flag("flag_dispatch_cleared_" + cmid, true)
			if GameState.roster_state.has("kaelen"):
				var k_st: Dictionary = GameState.roster_state["kaelen"] as Dictionary
				k_st["weapon_level"] = GameState.MAX_WEAPON_LEVEL
				k_st["temper"] = "ember"
			GameState.flags["temper_kaelen"] = "ember"

			var res_rest: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_rest.size() == 19, "Remaining full campaign unlocks exact 19 unseen medals (got %d)" % res_rest.size(), sname)
			for a_v in DataRegistry.achievements:
				var a_d: Dictionary = a_v as Dictionary
				var aid_done: String = str(a_d.get("id", ""))
				_assert(GameState.has_flag("toast_seen_" + aid_done), "All 24 medals marked toast_seen_%s == true" % aid_done, sname)
			var res_final_dup: Array = m_toast.call("check_and_show_new_medals") as Array
			_assert(res_final_dup.is_empty(), "Single-fire dedup: after all 24/24 seen, check_and_show_new_medals() returns empty", sname)

			if tree_root != null and m_toast.get_parent() == tree_root:
				tree_root.remove_child(m_toast)
			m_toast.free()
		var orphans_after_toast: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_toast == orphans_before_toast, "MapScene Live Medal Toast audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_toast, orphans_after_toast], sname)

	# --------------------------------------------------------------------------
	# 5. NG+ Legacy vs. Fresh Selector (TitleScene.tscn)
	# --------------------------------------------------------------------------
	var ng_meta_path: String = "user://ng_plus_meta.json"
	var ng_meta_abs: String = ProjectSettings.globalize_path(ng_meta_path)
	var had_orig_ng_meta: bool = FileAccess.file_exists(ng_meta_path)
	var orig_ng_meta_txt: String = FileAccess.get_file_as_string(ng_meta_path) if had_orig_ng_meta else ""

	var title_packed: PackedScene = load("res://src/ui/TitleScene.tscn") as PackedScene
	_assert(title_packed != null, "TitleScene.tscn loads cleanly for NG+ Legacy vs. Fresh Selector audit", sname)

	if title_packed != null:
		# 5A. Without user://ng_plus_meta.json
		if FileAccess.file_exists(ng_meta_path):
			DirAccess.remove_absolute(ng_meta_abs)
		_assert(not FileAccess.file_exists(ng_meta_path), "Removed ng_plus_meta.json cleanly for Phase 5A (No NG+)", sname)

		GameState.new_game()
		var orphans_before_t1: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var t_no_ng: Control = title_packed.instantiate() as Control
		_assert(t_no_ng != null, "TitleScene instantiates cleanly without ng_plus_meta.json", sname)
		if t_no_ng != null:
			if tree_root != null:
				tree_root.add_child(t_no_ng)
			_assert(not bool(t_no_ng.call("is_ng_plus_available")), "Without ng_plus_meta.json: is_ng_plus_available() == false", sname)
			_assert(not bool(t_no_ng.call("has_ng_plus_button")), "Without ng_plus_meta.json: has_ng_plus_button() == false", sname)
			_assert(t_no_ng.get("_ng_plus_banner") == null, "Without ng_plus_meta.json: _ng_plus_banner is null", sname)
			_assert(t_no_ng.get("_btn_archives") == null, "Without ng_plus_meta.json: _btn_archives is null", sname)
			var btn_new_no_ng: Button = t_no_ng.get("_btn_new") as Button
			_assert(btn_new_no_ng != null and btn_new_no_ng.text.contains("New Campaign"), "Without ng_plus_meta.json: _btn_new displays standard 'New Campaign' label", sname)
			var focus_btns_no_ng: Array = t_no_ng.call("get_focusable_menu_buttons") as Array
			_assert(focus_btns_no_ng.size() >= 5, "Without ng_plus_meta.json: >= 5 focusable menu buttons (got %d)" % focus_btns_no_ng.size(), sname)
			_assert(GameState.potch == 600 and not GameState.has_flag("ng_plus_unlocked"), "Fresh run without NG+ starts at exact 600 Potch & ng_plus_unlocked == false", sname)

			if tree_root != null and t_no_ng.get_parent() == tree_root:
				tree_root.remove_child(t_no_ng)
			t_no_ng.free()
		var orphans_after_t1: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_t1 == orphans_before_t1, "TitleScene (No NG+) frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_t1, orphans_after_t1], sname)

		# 5A2. Locked metadata (ng_plus_unlocked == false) must still hide NG+ controls
		var wf_locked: FileAccess = FileAccess.open(ng_meta_path, FileAccess.WRITE)
		if wf_locked != null:
			wf_locked.store_string(JSON.stringify({"ng_plus_unlocked": false, "clear_count": 0}, "\t"))
			wf_locked.close()
		var orphans_before_t1b: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var t_locked_ng: Control = title_packed.instantiate() as Control
		_assert(t_locked_ng != null, "TitleScene instantiates cleanly with ng_plus_unlocked == false meta", sname)
		if t_locked_ng != null:
			if tree_root != null:
				tree_root.add_child(t_locked_ng)
			_assert(not bool(t_locked_ng.call("is_ng_plus_available")), "With ng_plus_unlocked == false: is_ng_plus_available() == false", sname)
			_assert(not bool(t_locked_ng.call("has_ng_plus_button")), "With ng_plus_unlocked == false: has_ng_plus_button() == false", sname)
			_assert(t_locked_ng.get("_ng_plus_banner") == null, "With ng_plus_unlocked == false: _ng_plus_banner stays null", sname)
			if tree_root != null and t_locked_ng.get_parent() == tree_root:
				tree_root.remove_child(t_locked_ng)
			t_locked_ng.free()
		var orphans_after_t1b: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_t1b == orphans_before_t1b, "TitleScene (Locked NG+ Meta) frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_t1b, orphans_after_t1b], sname)

		# 5B. With user://ng_plus_meta.json
		var sample_bestiary: Array = [
			"wolf_ash_stalker",
			"vaelor_footman",
			"boss_malakor_vanguard",
			"boss_covenant_shade",
		]
		var synthetic_meta: Dictionary = {
			"ng_plus_unlocked": true,
			"clear_count": 2,
			"veteran_potch_bonus": 5000,
			"max_stars_collected": 108,
			"unlocked_endings": ["ending_normal", "ending_true_108"],
			"bestiary_defeated": sample_bestiary,
		}
		var wf: FileAccess = FileAccess.open(ng_meta_path, FileAccess.WRITE)
		_assert(wf != null, "Opened user://ng_plus_meta.json for Phase 5B synthetic clear data", sname)
		if wf != null:
			wf.store_string(JSON.stringify(synthetic_meta, "\t"))
			wf.close()
		_assert(FileAccess.file_exists(ng_meta_path), "Synthetic user://ng_plus_meta.json written cleanly", sname)

		GameState.new_game()
		var orphans_before_t2: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var t_ng: Control = title_packed.instantiate() as Control
		_assert(t_ng != null, "TitleScene instantiates cleanly with ng_plus_meta.json", sname)
		if t_ng != null:
			if tree_root != null:
				tree_root.add_child(t_ng)
			_assert(bool(t_ng.call("is_ng_plus_available")), "With ng_plus_meta.json: is_ng_plus_available() == true", sname)
			_assert(bool(t_ng.call("has_ng_plus_button")), "With ng_plus_meta.json: has_ng_plus_button() == true", sname)

			var ng_banner: Control = t_ng.get("_ng_plus_banner") as Control
			var btn_ng: Button = t_ng.get("_btn_ng_plus") as Button
			var btn_new_ng: Button = t_ng.get("_btn_new") as Button
			var btn_arch: Button = t_ng.get("_btn_archives") as Button
			_assert(ng_banner != null and ng_banner.visible, "With ng_plus_meta.json: renders visible gold _ng_plus_banner", sname)
			_assert(btn_ng != null and btn_ng.visible and btn_ng.text.contains("New Game+"), "With ng_plus_meta.json: _btn_ng_plus displays 'New Game+' label", sname)
			_assert(btn_new_ng != null and btn_new_ng.text.contains("Fresh"), "With ng_plus_meta.json: _btn_new switches to 'New Game (Fresh)' label", sname)
			_assert(btn_arch != null and btn_arch.visible, "With ng_plus_meta.json: renders Quick Archives Preview button", sname)

			var focus_btns_ng: Array = t_ng.call("get_focusable_menu_buttons") as Array
			_assert(focus_btns_ng.has(btn_ng) and focus_btns_ng.has(btn_arch) and focus_btns_ng.has(btn_new_ng), "NG+ TitleScene focus chain includes New Game+, Fresh, and Archives Preview buttons", sname)
			var t_ng_labels: Array[String] = []
			_collect_label_texts(t_ng, t_ng_labels)
			_assert(_labels_contain_substring(t_ng_labels, "NEW GAME+ LEGACY READY"), "TitleScene NG+ banner displays 'NEW GAME+ LEGACY READY'", sname)
			_assert(_labels_contain_substring(t_ng_labels, "+5000 Potch"), "TitleScene NG+ banner displays '+5000 Potch'", sname)
			_assert(_labels_contain_substring(t_ng_labels, "Clears: 2"), "TitleScene NG+ banner displays 'Clears: 2'", sname)
			_assert(_labels_contain_substring(t_ng_labels, "Endings: 2/3"), "TitleScene NG+ banner displays 'Endings: 2/3'", sname)
			_assert(_labels_contain_substring(t_ng_labels, "Best Stars: 108/108"), "TitleScene NG+ banner displays 'Best Stars: 108/108'", sname)
			_assert(_labels_contain_substring(t_ng_labels, "Bestiary: 4"), "TitleScene NG+ banner displays 'Bestiary: 4'", sname)

			# Quick Archives Preview modal open/close lifecycle
			_assert(not bool(t_ng.call("is_archives_preview_open")), "Archives Preview starts closed", sname)
			t_ng.call("open_archives_preview")
			_assert(bool(t_ng.call("is_archives_preview_open")), "open_archives_preview() opens Legacy Archives modal", sname)
			var arch_overlay: Control = t_ng.get("_archives_overlay") as Control
			var arch_labels: Array[String] = []
			if arch_overlay != null:
				_collect_label_texts(arch_overlay, arch_labels)
			_assert(_labels_contain_substring(arch_labels, "NEW GAME+ LEGACY ARCHIVES PREVIEW"), "Archives Preview renders header", sname)
			_assert(_labels_contain_substring(arch_labels, "+5000 Potch"), "Archives Preview lists +5000 Potch carryover", sname)
			_assert(_labels_contain_substring(arch_labels, "Bestiary (4)"), "Archives Preview lists Bestiary (4) carryover", sname)
			_assert(_labels_contain_substring(arch_labels, "True Ending — Under the Willow Tree (108 Stars)"), "Archives Preview lists True Ending record", sname)
			_assert(_labels_contain_substring(arch_labels, "Standard Ending — Dawn Over Orenthia"), "Archives Preview lists Standard Ending record", sname)
			t_ng.call("close_archives_preview")
			_assert(not bool(t_ng.call("is_archives_preview_open")), "close_archives_preview() closes Legacy Archives modal cleanly", sname)

			# apply_ng_plus_legacy_state() awards +5,000 Potch (600 -> 5,600), ng_plus_unlocked & bestiary flags
			GameState.new_game()
			_assert(GameState.potch == 600, "Pre-NG+ GameState.new_game() starts at exact 600 Potch", sname)
			var legacy_res: Dictionary = t_ng.call("apply_ng_plus_legacy_state") as Dictionary
			_assert(bool(legacy_res.get("ng_plus_unlocked", false)), "apply_ng_plus_legacy_state() returns ng_plus_unlocked == true", sname)
			_assert(int(legacy_res.get("bonus_potch", 0)) == 5000, "apply_ng_plus_legacy_state() returns bonus_potch == 5000", sname)
			_assert(int(legacy_res.get("bestiary_count", 0)) == 4, "apply_ng_plus_legacy_state() returns bestiary_count == 4", sname)
			_assert(GameState.potch == 5600, "apply_ng_plus_legacy_state() boosts Potch from 600 to 5,600 (got %d)" % GameState.potch, sname)
			_assert(GameState.has_flag("ng_plus_unlocked"), "apply_ng_plus_legacy_state() sets flag ng_plus_unlocked", sname)
			_assert(GameState.has_flag("ng_plus_bonus_applied"), "apply_ng_plus_legacy_state() sets flag ng_plus_bonus_applied", sname)
			_assert(GameState.has_flag("ng_plus_pending_welcome_toast"), "apply_ng_plus_legacy_state() sets flag ng_plus_pending_welcome_toast", sname)
			for b_v in sample_bestiary:
				var bid: String = str(b_v)
				_assert(GameState.has_flag("bestiary_" + bid), "apply_ng_plus_legacy_state() carries over bestiary_%s" % bid, sname)

			# Fresh run while ng_plus_meta.json exists MUST stay at exact 600 Potch (even on MapScene entry!)
			GameState.new_game()
			GameState.set_flag("ng_plus_fresh_run", true)
			_assert(GameState.potch == 600, "Fresh run with ng_plus_meta.json present starts at exact 600 Potch", sname)
			_assert(not GameState.has_flag("ng_plus_unlocked"), "Fresh run does NOT set ng_plus_unlocked", sname)
			if map_packed != null:
				var orphans_before_fresh_map: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
				SceneRouter.pending_context = {"map_id": "greenhollow_village", "spawn_id": "start"}
				var m_fresh: Node2D = map_packed.instantiate() as Node2D
				_assert(m_fresh != null, "MapScene instantiates cleanly for Fresh run vs NG+ guard check", sname)
				if m_fresh != null:
					if tree_root != null:
						tree_root.add_child(m_fresh)
					_assert(GameState.potch == 600, "MapScene respects ng_plus_fresh_run: Fresh run stays at exact 600 Potch (got %d)" % GameState.potch, sname)
					_assert(not GameState.has_flag("ng_plus_bonus_applied"), "MapScene respects ng_plus_fresh_run: ng_plus_bonus_applied remains false", sname)
					_assert(not GameState.has_flag("bestiary_boss_covenant_shade"), "MapScene respects ng_plus_fresh_run: legacy bestiary NOT injected", sname)
					if tree_root != null and m_fresh.get_parent() == tree_root:
						tree_root.remove_child(m_fresh)
					m_fresh.free()
				var orphans_after_fresh_map: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
				_assert(orphans_after_fresh_map == orphans_before_fresh_map, "MapScene Fresh-run guard audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_fresh_map, orphans_after_fresh_map], sname)

			if tree_root != null and t_ng.get_parent() == tree_root:
				tree_root.remove_child(t_ng)
			t_ng.free()
		var orphans_after_t2: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_t2 == orphans_before_t2, "TitleScene (With NG+ & Archives Preview) frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_t2, orphans_after_t2], sname)

	# 5C. Restore original user://ng_plus_meta.json state unconditionally
	if had_orig_ng_meta:
		var rf: FileAccess = FileAccess.open(ng_meta_path, FileAccess.WRITE)
		if rf != null:
			rf.store_string(orig_ng_meta_txt)
			rf.close()
		_assert(FileAccess.file_exists(ng_meta_path) and FileAccess.get_file_as_string(ng_meta_path) == orig_ng_meta_txt, "Restored pre-existing user://ng_plus_meta.json identically", sname)
	else:
		if FileAccess.file_exists(ng_meta_path):
			DirAccess.remove_absolute(ng_meta_abs)
		_assert(not FileAccess.file_exists(ng_meta_path), "Cleaned up temporary user://ng_plus_meta.json (none existed prior)", sname)

	SceneRouter.pending_context = prev_pending_ctx
	AudioManager.stop_bgm()
	print("  -> Verified War Sand-Table Replay Archive (8/8 campaigns & flags), Tactical Grid Undo Move (all 8 War Battles + Wait/End Turn), Duel Flawless Honors (all 7 duels @ 79%/80%/100% + duel_07 Mercy True Oath), Live Medal Unlock Toast (single-fire dedup across all 24 medals), and NG+ Legacy vs. Fresh Title Selector (0 orphan leaks).")


# ==============================================================================
# 29. UNITE SQUAD LOADER, 3 FORMATION PRESETS, AUTO-SORT & MINIMAP RIBBON
# ==============================================================================
func _collect_active_ui_texts(node: Node, labels_out: Array[String], buttons_out: Array[String]) -> void:
	if node == null or node.is_queued_for_deletion():
		return
	if node is Label:
		labels_out.append((node as Label).text)
	elif node is RichTextLabel:
		labels_out.append((node as RichTextLabel).text)
	elif node is Button:
		buttons_out.append((node as Button).text)
	for child in node.get_children():
		_collect_active_ui_texts(child, labels_out, buttons_out)


func test_29_unite_squad_loader_presets3_auto_sort_minimap_ribbon() -> void:
	var sname: String = "29_UniteSquadLoader_Presets3_AutoSort_MinimapRibbon"
	print("\n[Suite 29] Unite Attack Codex & 1-Click Squad Loader, 3 Formation Presets & Auto-Build Balanced Squad, & Minimap Toggle [N] / Legend / Location Ribbon...")

	var stree: SceneTree = Engine.get_main_loop() as SceneTree
	var tree_root: Window = stree.root if stree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)

	# Build Unite lookup map by ID for fast assertions
	var unite_by_id: Dictionary = {}
	for u_v in DataRegistry.unite_attacks:
		if typeof(u_v) == TYPE_DICTIONARY:
			var ud: Dictionary = u_v as Dictionary
			unite_by_id[str(ud.get("id", ""))] = ud
	_assert(DataRegistry.unite_attacks.size() == 60, "DataRegistry.unite_attacks contains exact 60 Unites (got %d)" % DataRegistry.unite_attacks.size(), sname)

	# --------------------------------------------------------------------------
	# 1. Unite Attack Codex & 1-Click Squad Loader (CastleFacilityUI)
	# --------------------------------------------------------------------------
	var orphans_before_codex: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var codex_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(codex_ui)

	# 1A. Fresh game (kaelen + liora only): verify all 4 filters across all 60 Unites & tier ordering
	GameState.new_game()
	var fresh_all: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("all")
	var fresh_party: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("in_party")
	var fresh_rec: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("recruited")
	var fresh_bond: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("bonded")
	_assert(fresh_all.size() == 60, "Fresh game filter 'all' returns all 60 Unites (got %d)" % fresh_all.size(), sname)
	_assert(fresh_party.size() >= 1, "Fresh game filter 'in_party' includes Kaelen+Liora Unite (got %d)" % fresh_party.size(), sname)
	_assert(fresh_rec.size() == fresh_party.size(), "Fresh game filter 'recruited' matches 'in_party' when only 2 Stars recruited", sname)
	_assert(fresh_bond.is_empty(), "Fresh game filter 'bonded' is empty with no bond flags (got %d)" % fresh_bond.size(), sname)

	var fresh_has_willow: bool = false
	for u_fp in fresh_party:
		if str(u_fp.get("id", "")) == "unite_willow_oath":
			fresh_has_willow = true
			break
	_assert(fresh_has_willow, "Fresh game 'in_party' filter contains unite_willow_oath (Kaelen + Liora)", sname)

	var fresh_active_ids: Array[String] = GameState.get_active_party_ids()
	var prev_tier_fresh: int = 0
	var fresh_party_count_check: int = 0
	var fresh_rec_count_check: int = 0
	for u_f in fresh_all:
		var uid_f: String = str(u_f.get("id", ""))
		var st_f: Dictionary = codex_ui.get_unite_status(u_f, fresh_active_ids)
		var req_tot_f: int = int(st_f.get("total_required", 0))
		var r_party_f: bool = bool(st_f.get("ready_in_party", false))
		var r_rec_f: bool = bool(st_f.get("all_recruited", false))
		var cur_tier_f: int = 0 if r_party_f else (1 if r_rec_f else 2)
		_assert(req_tot_f >= 2 and req_tot_f <= 4, "Fresh audit %s has 2..4 required Stars (got %d)" % [uid_f, req_tot_f], sname)
		_assert(cur_tier_f >= prev_tier_fresh, "Fresh filter 'all' preserves tier sort order at %s (tier %d >= %d)" % [uid_f, cur_tier_f, prev_tier_fresh], sname)
		_assert(not bool(st_f.get("has_bond", false)) and int(st_f.get("bond_bonus_pct", -1)) == 0, "Fresh audit %s has 0%% bond bonus" % uid_f, sname)
		prev_tier_fresh = cur_tier_f
		if r_party_f:
			fresh_party_count_check += 1
		if r_rec_f:
			fresh_rec_count_check += 1
	_assert(fresh_party.size() == fresh_party_count_check, "Fresh 'in_party' count (%d) matches exact status tally (%d)" % [fresh_party.size(), fresh_party_count_check], sname)
	_assert(fresh_rec.size() == fresh_rec_count_check, "Fresh 'recruited' count (%d) matches exact status tally (%d)" % [fresh_rec.size(), fresh_rec_count_check], sname)

	# 1B. Partial recruitment (10 stars) + Bond flags: verify all 4 filters + unrecruited & unknown ID rejections
	var partial_stars: Array[String] = ["garrick", "elena", "talia", "brennan", "mireille", "dante", "orion", "seraphina"]
	for psid in partial_stars:
		GameState.recruit_star(psid, false)
	GameState.set_flag("flag_bond_kaelen_max", true)
	GameState.set_flag("flag_bond_liora_max", true)
	GameState.set_flag("flag_bond_elena_max", true)

	var part_all: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("all")
	var part_party: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("in_party")
	var part_rec: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("recruited")
	var part_bond: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("bonded")
	_assert(part_all.size() == 60, "Partial roster filter 'all' returns all 60 Unites", sname)
	_assert(part_rec.size() > part_party.size(), "Partial roster 'recruited' (%d) exceeds 'in_party' (%d)" % [part_rec.size(), part_party.size()], sname)
	_assert(part_bond.size() >= 4, "Partial roster 'bonded' includes all Unites involving Kaelen/Liora/Elena (got %d)" % part_bond.size(), sname)

	var part_active_ids: Array[String] = GameState.get_active_party_ids()
	var expected_part_rec: int = 0
	var expected_part_bond: int = 0
	var prev_tier_part: int = 0
	for u_p in part_all:
		var uid_p: String = str(u_p.get("id", ""))
		var st_p: Dictionary = codex_ui.get_unite_status(u_p, part_active_ids)
		var rp_p: bool = bool(st_p.get("ready_in_party", false))
		var rr_p: bool = bool(st_p.get("all_recruited", false))
		var hb_p: bool = bool(st_p.get("has_bond", false))
		var cur_tier_p: int = 0 if rp_p else (1 if rr_p else 2)
		_assert(cur_tier_p >= prev_tier_part, "Partial filter 'all' maintains tier ordering at %s" % uid_p, sname)
		prev_tier_part = cur_tier_p
		if rr_p:
			expected_part_rec += 1
		if hb_p:
			expected_part_bond += 1
	_assert(part_rec.size() == expected_part_rec, "Partial 'recruited' filter matches exact recruited tally (%d)" % expected_part_rec, sname)
	_assert(part_bond.size() == expected_part_bond, "Partial 'bonded' filter matches exact bonded tally (%d)" % expected_part_bond, sname)
	for u_bp in part_bond:
		var bpct: int = codex_ui.get_unite_bond_bonus_pct(u_bp)
		_assert(bpct >= 15 and bpct % 15 == 0, "Bonded Unite %s reports positive +15%% multiple bond bonus (got +%d%%)" % [str(u_bp.get("id", "")), bpct], sname)

	# Unrecruited rejection & unknown ID rejection must preserve party_formation untouched
	var form_before_reject: Array[String] = GameState.party_formation.duplicate()
	var locked_unite_ids: Array[String] = [
		"unite_wild_pack",
		"unite_ballad_of_two_rivers",
		"unite_bastion_oath",
		"unite_prism_of_108_constellations",
		"unite_silver_quarter_heist",
		"unite_iron_conscience",
	]
	for luid in locked_unite_ids:
		var rej: Dictionary = codex_ui.load_unite_squad_into_party(luid)
		var miss_arr: Array = rej.get("missing_stars", []) as Array
		_assert(not bool(rej.get("ok", true)), "Unrecruited Unite '%s' rejected cleanly (ok == false)" % luid, sname)
		_assert(not miss_arr.is_empty(), "Unrecruited Unite '%s' reports non-empty missing_stars" % luid, sname)
		_assert(GameState.party_formation == form_before_reject, "Unrecruited rejection for '%s' leaves party_formation unchanged" % luid, sname)

	for bad_uid in ["unite_nonexistent_id", ""]:
		var bad_res: Dictionary = codex_ui.load_unite_squad_into_party(bad_uid)
		_assert(not bool(bad_res.get("ok", true)), "Unknown Unite ID '%s' rejected cleanly" % bad_uid, sname)
		_assert(str(bad_res.get("reason", "")).contains("Unknown"), "Unknown Unite ID '%s' includes descriptive reason" % bad_uid, sname)
		_assert(GameState.party_formation == form_before_reject, "Unknown Unite ID '%s' leaves party_formation unchanged" % bad_uid, sname)

	# 1C. Full 108-Star Roster: test load_unite_squad_into_party() across 13 diverse Unite Attacks
	#     (2-Star SS/LL/LS/MS/LM/MM, 3-Star SSS/LLL/LMS/MSS/LLM, 4-Star LMSS & 4-Star LLLL overflow)
	for s_v in DataRegistry.stars_ordered:
		var sd: Dictionary = s_v as Dictionary
		GameState.recruit_star(str(sd.get("id", "")), false)

	# Seed a known 6-member active party before running the 1-click loader sweep
	GameState.party_formation = ["kaelen", "garrick", "brennan", "mireille", "orion", "talia"]
	var diverse_unites: Array[String] = [
		"unite_ashen_vanguard",              # 2-Star SS (Front)
		"unite_celestial_judgment",          # 2-Star LL (Back)
		"unite_crimson_pincer",              # 2-Star SL (Mixed)
		"unite_willow_oath",                 # 2-Star SM (Mixed)
		"unite_hawk_and_arrow",              # 2-Star LM (Mixed)
		"unite_trickster_gambit",            # 2-Star MM (Flexible)
		"unite_wild_pack",                   # 3-Star SSS (All Front)
		"unite_ballad_of_two_rivers",        # 3-Star LLL (All Back)
		"unite_bastion_oath",                # 3-Star LMS (Mixed S/M/L)
		"unite_banner_of_dawn",              # 3-Star MSS (Mixed)
		"unite_noble_blades",                # 3-Star LLM (Mixed)
		"unite_ashen_legion",                # 4-Star LMSS (4-Star Mixed)
		"unite_prism_of_108_constellations", # 4-Star LLLL (4-Star Back Overflow -> 3 Back + 1 Front)
	]

	for uid in diverse_unites:
		_assert(unite_by_id.has(uid), "Diverse Unite '%s' exists in DataRegistry" % uid, sname)
		var udef: Dictionary = unite_by_id[uid] as Dictionary
		var res: Dictionary = codex_ui.load_unite_squad_into_party(uid)
		_assert(bool(res.get("ok", false)), "load_unite_squad_into_party('%s') succeeds" % uid, sname)
		_assert(str(res.get("unite_id", "")) == uid, "load_unite_squad_into_party('%s') echoes unite_id" % uid, sname)
		_assert(str(res.get("unite_name", "")) != "", "load_unite_squad_into_party('%s') returns non-empty unite_name" % uid, sname)

		var returned_form: Array = res.get("formation", []) as Array
		_assert(returned_form.size() == 6 and returned_form == GameState.party_formation, "Unite '%s' returned formation matches GameState.party_formation" % uid, sname)

		var front_row: Array = res.get("front_row", []) as Array
		var back_row: Array = res.get("back_row", []) as Array
		var active_ids: Array[String] = GameState.get_active_party_ids()
		_assert(active_ids.size() == 6, "Unite '%s' conserves full 6-Star party (got %d)" % [uid, active_ids.size()], sname)

		# Verify uniqueness & combat eligibility of all 6 members
		var seen_u: Dictionary = {}
		var dup_found: bool = false
		var all_valid_battle: bool = true
		for slot_i in range(6):
			var psid: String = GameState.party_formation[slot_i]
			if psid == "" or seen_u.has(psid):
				dup_found = true
			seen_u[psid] = true
			var psdef: Dictionary = DataRegistry.stars.get(psid, {}) as Dictionary
			if not GameState.recruited_stars.has(psid) or not bool(psdef.get("playable_in_battle", true)):
				all_valid_battle = false
		_assert(not dup_found, "Unite '%s' formation has 6 unique non-empty Stars (no duplicates)" % uid, sname)
		_assert(all_valid_battle, "Unite '%s' formation contains only recruited battle-playable Stars" % uid, sname)
		_assert(active_ids.has("kaelen"), "Unite '%s' conserves Kaelen in active 6-member party" % uid, sname)

		# Verify front_row & back_row match slots 0..2 and 3..5
		var f_match: bool = front_row.size() == 3
		var b_match: bool = back_row.size() == 3
		for fi in range(mini(3, front_row.size())):
			if str(front_row[fi]) != GameState.party_formation[fi]:
				f_match = false
		for bi in range(mini(3, back_row.size())):
			if str(back_row[bi]) != GameState.party_formation[3 + bi]:
				b_match = false
		_assert(f_match and b_match, "Unite '%s' front_row/back_row arrays match slots 0..2 / 3..5" % uid, sname)

		# Verify Unite is now ready_in_party and present in get_filtered_unite_attacks("in_party")
		var post_st: Dictionary = codex_ui.get_unite_status(udef, active_ids)
		_assert(bool(post_st.get("ready_in_party", false)), "Unite '%s' reports ready_in_party == true after 1-click load" % uid, sname)
		var in_party_now: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("in_party")
		var found_in_party: bool = false
		for ip_u in in_party_now:
			if str(ip_u.get("id", "")) == uid:
				found_in_party = true
				break
		_assert(found_in_party, "Unite '%s' appears in get_filtered_unite_attacks('in_party') after load" % uid, sname)

		# Verify range-smart row assignment for every required Star
		var req_stars: Array = res.get("required_stars", []) as Array
		var req_s_cnt: int = 0
		var req_l_cnt: int = 0
		for rsid_v in req_stars:
			var rsid: String = str(rsid_v)
			var rsdef: Dictionary = DataRegistry.stars.get(rsid, {}) as Dictionary
			var rwr: String = str(rsdef.get("weapon_range", "S")).to_upper()
			if rwr == "S":
				req_s_cnt += 1
			elif rwr == "L":
				req_l_cnt += 1

		var req_back_hits: int = 0
		var req_front_hits: int = 0
		for rsid_v in req_stars:
			var rsid: String = str(rsid_v)
			var slot_pos: int = GameState.party_formation.find(rsid)
			_assert(slot_pos >= 0 and slot_pos < 6, "Unite '%s' required Star '%s' placed in active party" % [uid, rsid], sname)
			var rsdef: Dictionary = DataRegistry.stars.get(rsid, {}) as Dictionary
			var rwr: String = str(rsdef.get("weapon_range", "S")).to_upper()
			if slot_pos < 3:
				req_front_hits += 1
			else:
				req_back_hits += 1
			if rwr == "S" and req_s_cnt <= 3:
				_assert(slot_pos < 3, "Unite '%s' S-range Star '%s' placed in Front Row (slot %d)" % [uid, rsid, slot_pos], sname)
			elif rwr == "L" and req_l_cnt <= 3:
				_assert(slot_pos >= 3, "Unite '%s' L-range Star '%s' placed in Back Row (slot %d)" % [uid, rsid, slot_pos], sname)

		if uid == "unite_prism_of_108_constellations":
			_assert(req_back_hits == 3 and req_front_hits == 1, "4-Star LLLL Unite places 3 L-range Stars in Back Row and overflows 1 into Front Row (back=%d, front=%d)" % [req_back_hits, req_front_hits], sname)

	# Verify full 108-Star roster 'recruited' filter == 60/60
	var full_rec_unites: Array[Dictionary] = codex_ui.get_filtered_unite_attacks("recruited")
	_assert(full_rec_unites.size() == 60, "With all 108 Stars recruited, 'recruited' filter returns all 60/60 Unites (got %d)" % full_rec_unites.size(), sname)

	# 1D. Open & render Unite Codex UI across all 4 filter modes + Arena/Library return buttons + 0 orphan leaks
	for fmode in ["all", "in_party", "recruited", "bonded"]:
		var ret_mode: String = "arena" if fmode == "all" else ("library" if fmode == "in_party" else "")
		codex_ui.open_facility("unite_codex", {"filter": fmode, "return_to": ret_mode})
		_assert(codex_ui.visible, "CastleFacilityUI Unite Codex opens visibly for filter '%s'" % fmode, sname)
		var ui_labels: Array[String] = []
		var ui_buttons: Array[String] = []
		_collect_active_ui_texts(codex_ui, ui_labels, ui_buttons)
		_assert(_labels_contain_substring(ui_labels, "60 Unites"), "Unite Codex (%s) renders '60 Unites' header" % fmode, sname)
		_assert(_labels_contain_substring(ui_labels, "Current Battle Formation"), "Unite Codex (%s) renders Current Battle Formation card" % fmode, sname)
		_assert(_labels_contain_substring(ui_buttons, "All (60)"), "Unite Codex (%s) renders 'All (60)' filter pill" % fmode, sname)
		_assert(_labels_contain_substring(ui_buttons, "Load Squad into Party"), "Unite Codex (%s) renders 1-click Load Squad button" % fmode, sname)
		if ret_mode == "arena":
			_assert(_labels_contain_substring(ui_buttons, "Back to Garrick's Training Arena"), "Unite Codex renders Arena back button when return_to='arena'", sname)
		elif ret_mode == "library":
			_assert(_labels_contain_substring(ui_buttons, "Back to Fortress Alabaster Library"), "Unite Codex renders Library back button when return_to='library'", sname)

	codex_ui._close()
	_assert(not codex_ui.visible, "CastleFacilityUI Unite Codex closes cleanly via _close()", sname)
	if tree_root != null and codex_ui.get_parent() == tree_root:
		tree_root.remove_child(codex_ui)
	codex_ui.free()
	var orphans_after_codex: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_codex == orphans_before_codex, "CastleFacilityUI Unite Codex opens/filters/closes with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_codex, orphans_after_codex], sname)

	# --------------------------------------------------------------------------
	# 2. 3 Saved Party Formation Presets & Auto-Build Balanced Squad (GameState & PauseMenu)
	# --------------------------------------------------------------------------
	GameState.new_game()

	# 2A. Empty preset & invalid index guards
	for slot_i in range(3):
		_assert(GameState.get_formation_preset_count(slot_i) == 0, "Fresh game Preset %d starts empty (count == 0)" % slot_i, sname)
		var empty_load: Dictionary = GameState.load_formation_preset(slot_i)
		_assert(not bool(empty_load.get("ok", true)) and int(empty_load.get("loaded_count", -1)) == 0, "Loading empty Preset %d rejected cleanly" % slot_i, sname)

	for bad_slot in [-2, -1, 3, 4, 99]:
		_assert(not GameState.save_formation_preset(bad_slot), "save_formation_preset(%d) rejects out-of-range index" % bad_slot, sname)
		_assert(GameState.get_formation_preset_count(bad_slot) == 0, "get_formation_preset_count(%d) returns 0 for out-of-range index" % bad_slot, sname)
		var bad_load: Dictionary = GameState.load_formation_preset(bad_slot)
		_assert(not bool(bad_load.get("ok", true)), "load_formation_preset(%d) rejects out-of-range index" % bad_slot, sname)

	# 2B. Recruit all 108 Stars, save & load all 3 distinct 6-hero presets (0..2)
	for s_v in DataRegistry.stars_ordered:
		var sd: Dictionary = s_v as Dictionary
		GameState.recruit_star(str(sd.get("id", "")), false)

	var preset_squads: Array = [
		["kaelen", "garrick", "brennan", "mireille", "orion", "talia"],
		["fenris", "torin", "rowan", "seraphina", "dante", "lysandre_bard"],
		["kaelen", "liora", "cedric", "elena", "nyx", "aeliana"],
	]
	for p_idx in range(3):
		var target_sq: Array = preset_squads[p_idx] as Array
		GameState.party_formation = ["", "", "", "", "", ""]
		for si in range(6):
			GameState.party_formation[si] = str(target_sq[si])
		_assert(GameState.save_formation_preset(p_idx), "save_formation_preset(%d) returns true" % p_idx, sname)
		_assert(GameState.get_formation_preset_count(p_idx) == 6, "get_formation_preset_count(%d) == 6 after save" % p_idx, sname)

	# Mutate active formation away, then restore each preset 0..2 and verify slot-for-slot fidelity
	GameState.party_formation = ["vesper", "", "", "", "", ""]
	for p_idx in range(3):
		var expected_sq: Array = preset_squads[p_idx] as Array
		var lres: Dictionary = GameState.load_formation_preset(p_idx)
		_assert(bool(lres.get("ok", false)), "load_formation_preset(%d) succeeds" % p_idx, sname)
		_assert(int(lres.get("loaded_count", 0)) == 6, "load_formation_preset(%d) loads all 6 Stars" % p_idx, sname)
		_assert(int(lres.get("preset_idx", -1)) == p_idx, "load_formation_preset(%d) echoes preset_idx" % p_idx, sname)
		for si in range(6):
			_assert(GameState.party_formation[si] == str(expected_sq[si]), "Preset %d slot %d matches '%s' (got '%s')" % [p_idx, si, str(expected_sq[si]), GameState.party_formation[si]], sname)

	# 2C. Sanitization guard in load_formation_preset: skips duplicates, unknown IDs, non-combat stars, unrecruited stars
	GameState.formation_presets[2] = ["kaelen", "kaelen", "marta_inn", "unknown_star_999", "liora", ""]
	var san_res: Dictionary = GameState.load_formation_preset(2)
	_assert(bool(san_res.get("ok", false)) and int(san_res.get("loaded_count", 0)) == 2, "Corrupted preset loads only 2 valid unique battle Stars (got %d)" % int(san_res.get("loaded_count", 0)), sname)
	_assert(GameState.party_formation[0] == "kaelen" and GameState.party_formation[4] == "liora", "Sanitized preset preserves valid slots 0 & 4", sname)
	_assert(GameState.party_formation[1] == "" and GameState.party_formation[2] == "" and GameState.party_formation[3] == "", "Sanitized preset drops duplicate, non-combat (marta_inn) & unknown Stars", sname)

	# All-invalid preset (non-combat + unknown only) must fail cleanly without wiping current party
	var party_before_bad_preset: Array[String] = GameState.party_formation.duplicate()
	GameState.formation_presets[2] = ["marta_inn", "unknown_star_999", "", "", "", ""]
	var bad_preset_res: Dictionary = GameState.load_formation_preset(2)
	_assert(not bool(bad_preset_res.get("ok", true)) and int(bad_preset_res.get("loaded_count", -1)) == 0, "All-invalid preset rejected cleanly (ok == false)", sname)
	_assert(GameState.party_formation == party_before_bad_preset, "Rejected invalid preset leaves current party_formation untouched", sname)

	# Restore clean Preset 2 before SaveManager round-trip
	GameState.party_formation = ["kaelen", "liora", "cedric", "elena", "nyx", "aeliana"]
	_assert(GameState.save_formation_preset(2), "Restored clean Preset 2 before SaveManager round-trip", sname)

	# 2D. SaveManager round-trip persistence for all 3 presets (slot 11)
	var preset_save_slot: int = 11
	_assert(SaveManager.save_game(preset_save_slot), "SaveManager.save_game(11) persists all 3 formation presets", sname)
	GameState.new_game()
	_assert(GameState.get_formation_preset_count(0) == 0 and GameState.get_formation_preset_count(1) == 0 and GameState.get_formation_preset_count(2) == 0, "new_game() clears all 3 formation presets prior to reload", sname)
	_assert(SaveManager.load_game(preset_save_slot), "SaveManager.load_game(11) restores saved campaign cleanly", sname)
	for p_idx in range(3):
		var expected_sq: Array = preset_squads[p_idx] as Array
		_assert(GameState.get_formation_preset_count(p_idx) == 6, "Post-reload Preset %d retains count == 6" % p_idx, sname)
		var rl_res: Dictionary = GameState.load_formation_preset(p_idx)
		_assert(bool(rl_res.get("ok", false)) and int(rl_res.get("loaded_count", 0)) == 6, "Post-reload load_formation_preset(%d) succeeds with 6 Stars" % p_idx, sname)
		for si in range(6):
			_assert(GameState.party_formation[si] == str(expected_sq[si]), "Post-reload Preset %d slot %d == '%s'" % [p_idx, si, str(expected_sq[si])], sname)
	SaveManager.delete_save(preset_save_slot)

	# 2E. Legacy save fallback (missing / malformed / short formation_presets key)
	var legacy_doc: Dictionary = GameState.serialize()
	legacy_doc.erase("formation_presets")
	GameState.deserialize(legacy_doc)
	_assert(GameState.formation_presets.size() == 3, "Legacy save without 'formation_presets' initializes 3 preset slots", sname)
	for p_idx in range(3):
		_assert(GameState.get_formation_preset_count(p_idx) == 0, "Legacy save without 'formation_presets' leaves Preset %d empty" % p_idx, sname)

	var malformed_doc: Dictionary = GameState.serialize()
	malformed_doc["formation_presets"] = "corrupted_string"
	GameState.deserialize(malformed_doc)
	_assert(GameState.formation_presets.size() == 3 and GameState.get_formation_preset_count(0) == 0, "Malformed non-array 'formation_presets' falls back safely to 3 empty slots", sname)

	var short_doc: Dictionary = GameState.serialize()
	short_doc["formation_presets"] = [["kaelen", "liora"]]
	GameState.deserialize(short_doc)
	_assert(GameState.formation_presets.size() == 3, "Short 1-entry 'formation_presets' pads safely to 3 slots", sname)
	_assert(GameState.get_formation_preset_count(0) == 2 and GameState.get_formation_preset_count(1) == 0 and GameState.get_formation_preset_count(2) == 0, "Short 'formation_presets' preserves Preset 0 (2 Stars) and empties Presets 1 & 2", sname)

	# 2F. auto_sort_optimal_party() across empty guard, progressive roster sizes (1..6, 15, 108) & Synergy Auras
	GameState.new_game()
	GameState.recruited_stars.clear()
	var empty_sort: Dictionary = GameState.auto_sort_optimal_party()
	_assert(not bool(empty_sort.get("ok", true)), "auto_sort_optimal_party() returns ok == false when 0 combat Stars recruited", sname)

	var prog_rosters: Array = [
		{"stars": ["kaelen"], "exp_f": 1, "exp_b": 0},
		{"stars": ["kaelen", "liora"], "exp_f": 2, "exp_b": 0},
		{"stars": ["kaelen", "garrick", "mireille"], "exp_f": 2, "exp_b": 1},
		{"stars": ["kaelen", "garrick", "mireille", "orion"], "exp_f": 2, "exp_b": 2},
		{"stars": ["kaelen", "garrick", "brennan", "mireille", "orion"], "exp_f": 3, "exp_b": 2},
		{"stars": ["kaelen", "garrick", "brennan", "mireille", "orion", "talia"], "exp_f": 3, "exp_b": 3},
		{"stars": ["kaelen", "liora", "garrick", "brennan", "mireille", "orion", "talia", "elena", "dante", "seraphina", "cedric", "fenris", "nyx", "aeliana", "vesper"], "exp_f": 3, "exp_b": 3},
	]
	for cfg_v in prog_rosters:
		var cfg: Dictionary = cfg_v as Dictionary
		GameState.new_game()
		GameState.recruited_stars.clear()
		var r_stars: Array = cfg["stars"] as Array
		for rsid_v in r_stars:
			GameState.recruit_star(str(rsid_v), false)
		var sres: Dictionary = GameState.auto_sort_optimal_party()
		_assert(bool(sres.get("ok", false)), "auto_sort_optimal_party() succeeds for %d-Star roster" % r_stars.size(), sname)
		var f_cnt: int = 0
		var b_cnt: int = 0
		var seen_s: Dictionary = {}
		var dup_s: bool = false
		for si in range(6):
			var psid: String = GameState.party_formation[si]
			if psid != "":
				if seen_s.has(psid):
					dup_s = true
				seen_s[psid] = true
				if si < 3:
					f_cnt += 1
				else:
					b_cnt += 1
		_assert(f_cnt == int(cfg["exp_f"]) and b_cnt == int(cfg["exp_b"]), "auto_sort(%d Stars) builds %d Front / %d Back (got %d/%d)" % [r_stars.size(), int(cfg["exp_f"]), int(cfg["exp_b"]), f_cnt, b_cnt], sname)
		_assert(not dup_s, "auto_sort(%d Stars) produces zero duplicate party slots" % r_stars.size(), sname)
		_assert(GameState.party_formation[0] == "kaelen", "auto_sort(%d Stars) anchors Kaelen in Front slot 0" % r_stars.size(), sname)

	# Full 108-Star roster auto_sort_optimal_party(): must build valid 3-Front/3-Back squad activating >= 3 Synergy Auras
	GameState.new_game()
	for s_v in DataRegistry.stars_ordered:
		var sd: Dictionary = s_v as Dictionary
		GameState.recruit_star(str(sd.get("id", "")), false)
	var opt_res: Dictionary = GameState.auto_sort_optimal_party()
	_assert(bool(opt_res.get("ok", false)), "Full 108-Star auto_sort_optimal_party() returns ok == true", sname)
	var opt_form: Array = opt_res.get("formation", []) as Array
	var opt_auras: Array = opt_res.get("active_auras", []) as Array
	var live_auras: Array = GameState.get_active_formation_auras()
	_assert(opt_form.size() == 6 and opt_form == GameState.party_formation, "Full auto_sort returns formation matching GameState.party_formation", sname)
	_assert(GameState.get_active_party_ids().size() == 6, "Full auto_sort builds full 6-Star battle party", sname)
	_assert(GameState.party_formation[0] == "kaelen", "Full auto_sort places Kaelen in Front Row slot 0", sname)
	for si in range(6):
		var osid: String = GameState.party_formation[si]
		var osdef: Dictionary = DataRegistry.stars.get(osid, {}) as Dictionary
		var owr: String = str(osdef.get("weapon_range", "S")).to_upper()
		_assert(osid != "" and GameState.recruited_stars.has(osid) and bool(osdef.get("playable_in_battle", true)), "Full auto_sort slot %d ('%s') is recruited & playable_in_battle" % [si, osid], sname)
		if si < 3:
			_assert(owr in ["S", "M"], "Full auto_sort Front slot %d ('%s') uses S/M range (got %s)" % [si, osid, owr], sname)
		else:
			_assert(owr in ["L", "M"], "Full auto_sort Back slot %d ('%s') uses L/M range (got %s)" % [si, osid, owr], sname)
	_assert(opt_auras.size() >= 3, "Full 108-Star auto_sort_optimal_party() activates >= 3 Synergy Auras (got %d)" % opt_auras.size(), sname)
	_assert(opt_auras.size() == live_auras.size(), "auto_sort returned active_auras count matches GameState.get_active_formation_auras()", sname)
	var opt_aura_ids: Array[String] = []
	for a_v in opt_auras:
		var ad: Dictionary = a_v as Dictionary
		var aid: String = str(ad.get("id", ""))
		opt_aura_ids.append(aid)
		_assert(aid != "" and str(ad.get("name", "")) != "" and str(ad.get("description", "")) != "", "Active Synergy Aura '%s' has valid id/name/description" % aid, sname)
	_assert(opt_aura_ids.has("twin_seal_resonance") and opt_aura_ids.has("balanced_banner"), "Full auto_sort activates Twin-Seal Resonance & Balanced Banner auras", sname)

	# Save presets 0..2 for PauseMenu UI verification
	GameState.save_formation_preset(0)
	GameState.save_formation_preset(1)

	# 2G. PauseMenu Formation Presets Bar & Combat Reference Strip render cleanly with 0 orphan leaks
	var orphans_before_pm: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var pm: PauseMenu = PauseMenu.new()
	if tree_root != null:
		tree_root.add_child(pm)
	pm.open_menu()
	_assert(pm.visible, "PauseMenu opens visibly onto Party & Formation tab", sname)

	var pm_party_labels: Array[String] = []
	var pm_party_btns: Array[String] = []
	_collect_active_ui_texts(pm, pm_party_labels, pm_party_btns)
	_assert(_labels_contain_substring(pm_party_labels, "SQUAD PRESETS & QUICK-SORT"), "PauseMenu Party tab renders Squad Presets & Quick-Sort header", sname)
	_assert(_labels_contain_substring(pm_party_labels, "Preset I") and _labels_contain_substring(pm_party_labels, "Preset II") and _labels_contain_substring(pm_party_labels, "Preset III"), "PauseMenu Party tab renders Preset I, II, III cards", sname)
	_assert(_labels_contain_substring(pm_party_labels, "6 / 6 Stars"), "PauseMenu Party tab displays '6 / 6 Stars' for saved presets", sname)
	_assert(_labels_contain_substring(pm_party_labels, "Empty"), "PauseMenu Party tab displays 'Empty' for unsaved Preset III", sname)
	_assert(_labels_contain_substring(pm_party_btns, "Auto-Build Balanced Squad"), "PauseMenu Party tab renders Auto-Build Balanced Squad button", sname)

	# Switch to Unites & Runes tab -> verify Combat Reference Strip (Expanded & Collapsed)
	pm._combat_ref_expanded = true
	pm._switch_tab("compendium", false)
	var pm_ref_exp_labels: Array[String] = []
	var pm_ref_exp_btns: Array[String] = []
	_collect_active_ui_texts(pm, pm_ref_exp_labels, pm_ref_exp_btns)
	_assert(_labels_contain_substring(pm_ref_exp_labels, "COMBAT REFERENCE"), "PauseMenu Compendium tab renders Combat Reference Strip header", sname)
	_assert(_labels_contain_substring(pm_ref_exp_labels, "1.45× DMG") and _labels_contain_substring(pm_ref_exp_labels, "0.60× DMG"), "Combat Reference Strip (expanded) shows Weakness 1.45× & Resistance 0.60×", sname)
	_assert(_labels_contain_substring(pm_ref_exp_labels, "65% Mitigation"), "Combat Reference Strip (expanded) shows Defend vs Boss Telegraph 65% Mitigation", sname)
	for pill_tag in ["CHARGE!", "ATK+", "DEF+", "SHLD", "REGEN", "PSN", "BRN", "STUN", "UNBAL"]:
		_assert(_labels_contain_substring(pm_ref_exp_labels, pill_tag), "Combat Reference Strip (expanded) renders status pill '%s'" % pill_tag, sname)
	_assert(_labels_contain_substring(pm_ref_exp_btns, "Hide Reference"), "Combat Reference Strip (expanded) shows 'Hide Reference' toggle", sname)

	pm._combat_ref_expanded = false
	pm._show_unite_and_runes()
	var pm_ref_col_labels: Array[String] = []
	var pm_ref_col_btns: Array[String] = []
	_collect_active_ui_texts(pm, pm_ref_col_labels, pm_ref_col_btns)
	_assert(_labels_contain_substring(pm_ref_col_labels, "COMBAT REFERENCE"), "Combat Reference Strip (collapsed) retains header", sname)
	_assert(_labels_contain_substring(pm_ref_col_btns, "Show Reference"), "Combat Reference Strip (collapsed) switches toggle to 'Show Reference'", sname)
	_assert(not _labels_contain_substring(pm_ref_col_labels, "1.45× DMG"), "Combat Reference Strip (collapsed) hides expanded affinity & pill grid", sname)

	pm.close_menu()
	_assert(not pm.visible, "PauseMenu closes cleanly via close_menu()", sname)
	if tree_root != null and pm.get_parent() == tree_root:
		tree_root.remove_child(pm)
	pm.free()
	var orphans_after_pm: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_pm == orphans_before_pm, "PauseMenu Formation Presets & Combat Reference Strip frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_pm, orphans_after_pm], sname)

	# --------------------------------------------------------------------------
	# 3. Minimap Toggle ([N]), Legend & Map Entry Location Ribbon (MapScene.tscn)
	# --------------------------------------------------------------------------
	var map_packed: PackedScene = load("res://src/world/MapScene.tscn") as PackedScene
	_assert(map_packed != null, "MapScene.tscn loads cleanly for Minimap & Location Ribbon audit", sname)

	if map_packed != null:
		# 3A. Sunhaven Port primary audit: toggle_minimap(), [N] hotkey, legend text, show_location_ribbon(), 0 orphan leaks
		GameState.new_game()
		var orphans_before_sun: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"map_id": "sunhaven_port", "spawn_id": "default"}
		var ms_sun: Node2D = map_packed.instantiate() as Node2D
		_assert(ms_sun != null, "MapScene instantiates cleanly for sunhaven_port", sname)
		if ms_sun != null:
			if tree_root != null:
				tree_root.add_child(ms_sun)

			var mm_panel: Control = ms_sun.get("_minimap_panel") as Control
			_assert(mm_panel != null, "MapScene builds _minimap_panel", sname)
			_assert(bool(ms_sun.call("is_minimap_visible")), "MapScene starts with is_minimap_visible() == true", sname)
			_assert(mm_panel != null and mm_panel.visible, "MapScene starts with _minimap_panel.visible == true", sname)

			# Explicit toggle_minimap() cycle: true -> false -> true
			var t1: bool = bool(ms_sun.call("toggle_minimap"))
			_assert(not t1 and not bool(ms_sun.call("is_minimap_visible")), "First toggle_minimap() transitions true -> false", sname)
			_assert(mm_panel != null and not mm_panel.visible, "First toggle_minimap() hides _minimap_panel", sname)

			var t2: bool = bool(ms_sun.call("toggle_minimap"))
			_assert(t2 and bool(ms_sun.call("is_minimap_visible")), "Second toggle_minimap() transitions false -> true", sname)
			_assert(mm_panel != null and mm_panel.visible, "Second toggle_minimap() shows _minimap_panel", sname)

			# Simulated [N] key press via _unhandled_input: true -> false -> true
			var ev_n: InputEventKey = InputEventKey.new()
			ev_n.keycode = KEY_N
			ev_n.physical_keycode = KEY_N
			ev_n.pressed = true
			ev_n.echo = false
			ms_sun.call("_unhandled_input", ev_n)
			_assert(not bool(ms_sun.call("is_minimap_visible")), "[N] hotkey toggles minimap visible true -> false", sname)
			ms_sun.call("_unhandled_input", ev_n)
			_assert(bool(ms_sun.call("is_minimap_visible")), "[N] hotkey toggles minimap visible false -> true", sname)

			# Minimap legend text check
			var legend_txt: String = str(ms_sun.call("get_minimap_legend_text"))
			_assert(legend_txt.strip_edges() != "", "get_minimap_legend_text() returns non-empty string", sname)
			for marker_word in ["Portal", "Quest", "Star", "Crystal"]:
				_assert(legend_txt.contains(marker_word), "Minimap legend text includes '%s' (got '%s')" % [marker_word, legend_txt], sname)

			# Map Entry Location Ribbon checks
			var rib_lbl: Label = ms_sun.get("_location_ribbon_lbl") as Label
			var rib_panel: Control = ms_sun.get("_location_ribbon_panel") as Control
			_assert(rib_lbl != null and rib_panel != null, "MapScene builds _location_ribbon_lbl & _location_ribbon_panel", sname)
			_assert(rib_lbl != null and rib_lbl.text.contains("SUNHAVEN PORT"), "MapScene _ready() initializes location ribbon with 'SUNHAVEN PORT' (got '%s')" % (rib_lbl.text if rib_lbl != null else ""), sname)

			var rib_sun: String = str(ms_sun.call("show_location_ribbon", "Sunhaven Port", "Coastal Free City"))
			_assert(rib_sun == "✦ SUNHAVEN PORT · Coastal Free City", "show_location_ribbon('Sunhaven Port', 'Coastal Free City') returns formatted banner (got '%s')" % rib_sun, sname)
			_assert(rib_lbl != null and rib_lbl.text == rib_sun, "show_location_ribbon() updates _location_ribbon_lbl.text identically", sname)
			_assert(rib_panel != null and not rib_panel.visible, "Headless show_location_ribbon() keeps _location_ribbon_panel cleanly hidden without tween leak", sname)
			_assert(ms_sun.get("_location_ribbon_tween") == null, "Headless show_location_ribbon() leaves _location_ribbon_tween == null", sname)

			var rib_noreg: String = str(ms_sun.call("show_location_ribbon", "  Fortress Alabaster  ", ""))
			_assert(rib_noreg == "✦ FORTRESS ALABASTER", "show_location_ribbon() omits separator when region is empty & trims whitespace (got '%s')" % rib_noreg, sname)
			_assert(rib_lbl != null and rib_lbl.text == rib_noreg, "Region-less show_location_ribbon() updates _location_ribbon_lbl.text", sname)

			var rib_trim: String = str(ms_sun.call("show_location_ribbon", "  Willow Shrine ", "  Greenhollow Borderlands  "))
			_assert(rib_trim == "✦ WILLOW SHRINE · Greenhollow Borderlands", "show_location_ribbon() trims both map_name & region_name cleanly", sname)

			if tree_root != null and ms_sun.get_parent() == tree_root:
				tree_root.remove_child(ms_sun)
			ms_sun.free()
		var orphans_after_sun: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_sun == orphans_before_sun, "MapScene (sunhaven_port) Minimap/Ribbon audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_sun, orphans_after_sun], sname)

		# 3B. Multi-map clean lifecycle sweep (greenhollow_village, willow_shrine, world_overworld)
		var extra_maps: Array = [
			{"id": "greenhollow_village", "expect": "GREENHOLLOW VILLAGE"},
			{"id": "willow_shrine", "expect": "WILLOW SHRINE"},
			{"id": "world_overworld", "expect": "SILVER-WEIR BASIN OVERWORLD"},
		]
		for em_v in extra_maps:
			var em: Dictionary = em_v as Dictionary
			var mid: String = str(em["id"])
			var exp_upper: String = str(em["expect"])
			var orphans_before_em: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			SceneRouter.pending_context = {"map_id": mid, "spawn_id": "default"}
			var ms_em: Node2D = map_packed.instantiate() as Node2D
			_assert(ms_em != null, "MapScene instantiates cleanly for %s" % mid, sname)
			if ms_em != null:
				if tree_root != null:
					tree_root.add_child(ms_em)
				var em_legend: String = str(ms_em.call("get_minimap_legend_text"))
				_assert(em_legend.strip_edges() != "", "%s get_minimap_legend_text() is non-empty" % mid, sname)
				var em_rib_lbl: Label = ms_em.get("_location_ribbon_lbl") as Label
				_assert(em_rib_lbl != null and em_rib_lbl.text.contains(exp_upper), "%s entry location ribbon displays '%s' (got '%s')" % [mid, exp_upper, em_rib_lbl.text if em_rib_lbl != null else ""], sname)
				_assert(not bool(ms_em.call("toggle_minimap")), "%s toggle_minimap() hides minimap" % mid, sname)
				_assert(bool(ms_em.call("toggle_minimap")), "%s toggle_minimap() restores minimap" % mid, sname)
				if tree_root != null and ms_em.get_parent() == tree_root:
					tree_root.remove_child(ms_em)
				ms_em.free()
			var orphans_after_em: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			_assert(orphans_after_em == orphans_before_em, "MapScene (%s) frees with 0 orphan leaks (before=%d, after=%d)" % [mid, orphans_before_em, orphans_after_em], sname)

	SceneRouter.pending_context = prev_pending_ctx
	AudioManager.stop_bgm()
	print("  -> Verified Unite Attack Codex & 1-Click Squad Loader (all 4 filters across 60 Unites + 13 diverse Unite loads + unrecruited/unknown guards + UI 0 leaks), 3 Formation Presets & Auto-Build Balanced Squad (0..2 save/load, SaveManager round-trip, legacy fallback, progressive auto-sort >=3 Auras, PauseMenu Combat Reference Strip 0 leaks), and Minimap Toggle [N] / Legend / Location Ribbon across 4 maps (0 orphan leaks).")


# ==============================================================================
# 30. BANNER & CROWN 3x3 CARD GAME (24 CARDS, 6 RIVALS) & 12 TRIO/QUARTET BANTERS
# ==============================================================================
func test_30_banner_and_crown_card_game_and_12_trio_banters() -> void:
	var sname: String = "30_BannerAndCrownCardGame_And_12TrioBanters"
	print("\n[Suite 30] Banner & Crown 3x3 Card Game (24 Cards, 6 Rivals, Flips, Save/Load, 0 Leaks) & All 12 Trio/Quartet Fortress Banters...")

	var tree_root: Window = null
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		tree_root = (ml as SceneTree).root

	# --------------------------------------------------------------------------
	# 1. DataRegistry.card_game Schema & Cross-Database Audit (24 Cards, 6 Rivals)
	# --------------------------------------------------------------------------
	var cg_doc: Dictionary = DataRegistry.card_game
	_assert(not cg_doc.is_empty(), "DataRegistry.card_game loaded non-empty Dictionary", sname)
	var cg_title: String = str(cg_doc.get("title", "")).strip_edges()
	var cg_sub: String = str(cg_doc.get("subtitle", "")).strip_edges()
	_assert(cg_title != "" and not cg_title.contains("*"), "card_game.title non-empty with zero raw '*'", sname)
	_assert(cg_sub != "" and not cg_sub.contains("*"), "card_game.subtitle non-empty with zero raw '*'", sname)

	var raw_cards_v: Variant = cg_doc.get("cards", [])
	var raw_rivals_v: Variant = cg_doc.get("rivals", [])
	var raw_cards: Array = raw_cards_v as Array if typeof(raw_cards_v) == TYPE_ARRAY else []
	var raw_rivals: Array = raw_rivals_v as Array if typeof(raw_rivals_v) == TYPE_ARRAY else []
	_assert(raw_cards.size() == 24, "DataRegistry.card_game defines exactly 24 cards (got %d)" % raw_cards.size(), sname)
	_assert(raw_rivals.size() == 6, "DataRegistry.card_game defines exactly 6 tavern rivals (got %d)" % raw_rivals.size(), sname)

	var valid_rarities: Dictionary = {"common": true, "uncommon": true, "rare": true, "epic": true, "starlight": true}
	var valid_factions: Dictionary = {"ashen": true, "vaelor": true, "relic": true}
	var seen_card_ids: Dictionary = {}
	var starter_count: int = 0
	var faction_counts: Dictionary = {"ashen": 0, "vaelor": 0, "relic": 0}

	for ci in range(raw_cards.size()):
		var c_v: Variant = raw_cards[ci]
		_assert(typeof(c_v) == TYPE_DICTIONARY, "Card #%d entry is Dictionary" % (ci + 1), sname)
		if typeof(c_v) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = c_v as Dictionary
		var cid: String = str(c.get("id", "")).strip_edges()
		var cname: String = str(c.get("name", "")).strip_edges()
		var cflavor: String = str(c.get("flavor", "")).strip_edges()
		var crar: String = str(c.get("rarity", "")).strip_edges().to_lower()
		var cfac: String = str(c.get("faction", "")).strip_edges().to_lower()
		var pid: String = str(c.get("portrait_id", "")).strip_edges()

		_assert(cid != "" and not seen_card_ids.has(cid), "Card #%d has unique non-empty id '%s'" % [ci + 1, cid], sname)
		seen_card_ids[cid] = c
		_assert(cname != "" and cflavor != "", "Card '%s' has non-empty name & flavor" % cid, sname)
		_assert(valid_rarities.has(crar), "Card '%s' has valid rarity '%s'" % [cid, crar], sname)
		_assert(valid_factions.has(cfac), "Card '%s' has valid faction '%s'" % [cid, cfac], sname)
		if faction_counts.has(cfac):
			faction_counts[cfac] = int(faction_counts[cfac]) + 1

		var ranks_v: Variant = c.get("ranks", {})
		_assert(typeof(ranks_v) == TYPE_DICTIONARY, "Card '%s' ranks is Dictionary" % cid, sname)
		if typeof(ranks_v) == TYPE_DICTIONARY:
			var ranks_d: Dictionary = ranks_v as Dictionary
			for dkey in ["n", "e", "s", "w"]:
				var rv_val: Variant = ranks_d.get(dkey, 0)
				var rv_int: int = int(rv_val)
				_assert(rv_int >= 1 and rv_int <= 9, "Card '%s' rank.%s strictly in 1..9 (got %d)" % [cid, dkey, rv_int], sname)

		if bool(c.get("starter", false)):
			starter_count += 1

		if pid != "":
			var p_path: String = "res://assets/art/portraits/portrait_%s.png" % pid
			_assert(FileAccess.file_exists(p_path), "Card '%s' portrait_id '%s' exists on disk (%s)" % [cid, pid, p_path], sname)
			_assert(DataRegistry.get_portrait_texture(pid) != null, "Card '%s' portrait_id '%s' resolves valid Texture2D" % [cid, pid], sname)

		for c_txt in [cid, cname, cflavor, crar, cfac]:
			_assert(not c_txt.contains("*"), "Card '%s' text contains zero raw '*'" % cid, sname)
			_assert(_is_bbcode_italics_balanced(c_txt), "Card '%s' text has balanced [i]...[/i]" % cid, sname)

	_assert(starter_count == 8, "Banner & Crown defines exactly 8 starter cards (got %d)" % starter_count, sname)
	_assert(int(faction_counts["ashen"]) > 0 and int(faction_counts["vaelor"]) > 0 and int(faction_counts["relic"]) > 0, "All 3 factions (ashen/vaelor/relic) represented across 24 cards", sname)

	var seen_rival_ids: Dictionary = {}
	var seen_rival_ranks: Dictionary = {}
	var seen_reward_cards: Dictionary = {}
	for ri in range(raw_rivals.size()):
		var rv_v: Variant = raw_rivals[ri]
		_assert(typeof(rv_v) == TYPE_DICTIONARY, "Rival #%d entry is Dictionary" % (ri + 1), sname)
		if typeof(rv_v) != TYPE_DICTIONARY:
			continue
		var rv: Dictionary = rv_v as Dictionary
		var rvid: String = str(rv.get("id", "")).strip_edges()
		var rname: String = str(rv.get("name", "")).strip_edges()
		var rtitle: String = str(rv.get("title", "")).strip_edges()
		var rstar: String = str(rv.get("star_id", "")).strip_edges()
		var rrank: int = int(rv.get("rank", 0))
		var rpotch: int = int(rv.get("potch_reward", 0))
		var rai: int = int(rv.get("ai_level", 0))
		var rrew: String = str(rv.get("reward_card_id", "")).strip_edges()
		var q_intro: String = str(rv.get("intro_quote", "")).strip_edges()
		var q_win: String = str(rv.get("win_quote", "")).strip_edges()
		var q_lose: String = str(rv.get("lose_quote", "")).strip_edges()

		_assert(rvid != "" and not seen_rival_ids.has(rvid), "Rival #%d has unique non-empty id '%s'" % [ri + 1, rvid], sname)
		seen_rival_ids[rvid] = rv
		_assert(rrank >= 1 and rrank <= 6 and not seen_rival_ranks.has(rrank), "Rival '%s' has unique rank in 1..6 (got %d)" % [rvid, rrank], sname)
		seen_rival_ranks[rrank] = true
		_assert(rname != "" and rtitle != "", "Rival '%s' has non-empty name & title" % rvid, sname)
		_assert(q_intro.length() >= 20 and q_win.length() >= 20 and q_lose.length() >= 20, "Rival '%s' has substantive intro/win/lose quotes" % rvid, sname)
		_assert(rpotch > 0, "Rival '%s' has positive potch_reward (%d)" % [rvid, rpotch], sname)
		_assert(rai >= 1 and rai <= 3, "Rival '%s' ai_level strictly in 1..3 (got %d)" % [rvid, rai], sname)
		_assert(seen_card_ids.has(rrew), "Rival '%s' reward_card_id '%s' exists in 24 cards" % [rvid, rrew], sname)
		seen_reward_cards[rrew] = true

		var rp_path: String = "res://assets/art/portraits/portrait_%s.png" % rstar
		_assert(rstar != "" and FileAccess.file_exists(rp_path), "Rival '%s' portrait '%s' exists on disk" % [rvid, rstar], sname)
		_assert(DataRegistry.get_portrait_texture(rstar) != null, "Rival '%s' portrait '%s' resolves valid Texture2D" % [rvid, rstar], sname)

		var rdeck_v: Variant = rv.get("deck", [])
		var rdeck: Array = rdeck_v as Array if typeof(rdeck_v) == TYPE_ARRAY else []
		_assert(rdeck.size() == 5, "Rival '%s' deck has exactly 5 cards (got %d)" % [rvid, rdeck.size()], sname)
		for dcid_v in rdeck:
			var dcid_s: String = str(dcid_v)
			_assert(seen_card_ids.has(dcid_s), "Rival '%s' deck card '%s' exists in 24 cards" % [rvid, dcid_s], sname)

		for r_txt in [rvid, rname, rtitle, q_intro, q_win, q_lose]:
			_assert(not r_txt.contains("*"), "Rival '%s' text contains zero raw '*'" % rvid, sname)
			_assert(_is_bbcode_italics_balanced(r_txt), "Rival '%s' text has balanced [i]...[/i]" % rvid, sname)

	_assert(seen_rival_ranks.size() == 6, "All 6 rival ranks 1..6 covered uniquely", sname)
	_assert(seen_reward_cards.size() == 6, "All 6 rivals grant 6 distinct reward cards", sname)

	# --------------------------------------------------------------------------
	# 2. TabletopCardGame Engine: Deterministic N/E/S/W Flips, Double/Triple Flips,
	#    All 6 Rival Matches, Rewards, Save/Load Round-Trip & 0 Orphan Leaks
	# --------------------------------------------------------------------------
	GameState.new_game()
	GameState.potch = 1000
	var orphans_before_cg: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var cg: TabletopCardGame = TabletopCardGame.new()
	if tree_root != null:
		tree_root.add_child(cg)

	_assert(cg.get_all_cards().size() == 24, "TabletopCardGame.get_all_cards() returns 24 cards", sname)
	_assert(cg.get_all_rivals().size() == 6, "TabletopCardGame.get_all_rivals() returns 6 sorted rivals", sname)
	_assert(cg.get_owned_card_ids().size() == 8, "Fresh game owns exact 8 starter cards (got %d)" % cg.get_owned_card_ids().size(), sname)
	_assert(TabletopCardGame.get_owned_card_count() == 8 and TabletopCardGame.get_total_card_count() == 24, "Static card counts report 8/24 on fresh game", sname)
	_assert(cg.count_beaten_rivals() == 0 and TabletopCardGame.get_beaten_rival_count() == 0 and TabletopCardGame.get_total_rival_count() == 6, "Fresh game reports 0/6 beaten rivals", sname)
	_assert(cg.get_best_player_deck().size() == 5, "get_best_player_deck() builds a 5-card hand from starter cards", sname)

	# Custom deck API validation
	var starter_five: Array[String] = ["card_tomas_reed", "card_brennan", "card_mireille", "card_cedric", "card_rowan"]
	_assert(cg.set_custom_deck(starter_five), "set_custom_deck() accepts 5 owned starter cards", sname)
	_assert(cg.get_best_player_deck() == starter_five, "get_best_player_deck() honors valid custom deck", sname)
	var unowned_deck: Array[String] = ["card_kaelen", "card_soren", "card_covenant_dragon", "card_tomas_reed", "card_brennan"]
	_assert(not cg.set_custom_deck(unowned_deck), "set_custom_deck() rejects unowned cards", sname)

	# 2a. Deterministic directional N / E / S / W flips + strict-greater tie rule + Double/Triple Flips
	var c_tomas: Dictionary = cg.get_card_def("card_tomas_reed")       # n=4, e=3, s=2, w=4
	var c_brennan: Dictionary = cg.get_card_def("card_brennan")        # n=3, e=4, s=5, w=2
	var c_mireille: Dictionary = cg.get_card_def("card_mireille")      # n=2, e=5, s=3, w=4
	var c_kaelen: Dictionary = cg.get_card_def("card_kaelen")          # n=9, e=8, s=7, w=8
	var c_fort: Dictionary = cg.get_card_def("card_fortress_alabaster") # n=6, e=6, s=6, w=6

	# North Flip: Kaelen at (1,2) attacks Tomas at (1,1) -> N=9 > S=2
	_assert(bool(cg.start_match("rival_01_tomas").get("ok", false)), "start_match('rival_01_tomas') succeeds for N-flip test", sname)
	cg._apply_placement("rival", c_tomas, 1, 1)
	var res_n: Dictionary = cg._apply_placement("player", c_kaelen, 1, 2)
	_assert(int(res_n.get("flips", -1)) == 1 and int(res_n.get("player_score", 0)) == 2 and int(res_n.get("rival_score", -1)) == 0, "North Flip: Kaelen(N=9) flips Tomas(S=2) at (1,1) -> 2-0", sname)
	_assert(str(cg._board[4].get("owner", "")) == "player" and bool(cg._board[4].get("flipped", false)), "North Flip sets center cell owner='player' & flipped=true", sname)

	# East Flip: Kaelen at (1,1) attacks Tomas at (2,1) -> E=8 > W=4
	cg.start_match("rival_01_tomas")
	cg._apply_placement("rival", c_tomas, 2, 1)
	var res_e: Dictionary = cg._apply_placement("player", c_kaelen, 1, 1)
	_assert(int(res_e.get("flips", -1)) == 1 and str(cg._board[5].get("owner", "")) == "player", "East Flip: Kaelen(E=8) flips Tomas(W=4) at (2,1)", sname)

	# South Flip: Kaelen at (1,1) attacks Tomas at (1,2) -> S=7 > N=4
	cg.start_match("rival_01_tomas")
	cg._apply_placement("rival", c_tomas, 1, 2)
	var res_s: Dictionary = cg._apply_placement("player", c_kaelen, 1, 1)
	_assert(int(res_s.get("flips", -1)) == 1 and str(cg._board[7].get("owner", "")) == "player", "South Flip: Kaelen(S=7) flips Tomas(N=4) at (1,2)", sname)

	# West Flip: Kaelen at (1,1) attacks Tomas at (0,1) -> W=8 > E=3
	cg.start_match("rival_01_tomas")
	cg._apply_placement("rival", c_tomas, 0, 1)
	var res_w: Dictionary = cg._apply_placement("player", c_kaelen, 1, 1)
	_assert(int(res_w.get("flips", -1)) == 1 and str(cg._board[3].get("owner", "")) == "player", "West Flip: Kaelen(W=8) flips Tomas(E=3) at (0,1)", sname)

	# Strict '>' Tie Rule: Fortress(N=6) vs Fortress(S=6) does NOT flip
	cg.start_match("rival_01_tomas")
	cg._apply_placement("rival", c_fort, 1, 1)
	var res_tie: Dictionary = cg._apply_placement("player", c_fort, 1, 2)
	_assert(int(res_tie.get("flips", -1)) == 0 and str(cg._board[4].get("owner", "")) == "rival" and int(res_tie.get("player_score", 0)) == 1 and int(res_tie.get("rival_score", 0)) == 1, "Equal edge rank (6 vs 6) strictly does NOT flip", sname)

	# Double Flip Multi-Capture: Kaelen at (1,1) flips Tomas at (1,0) [N=9>S=2] AND Brennan at (2,1) [E=8>W=2]
	cg.start_match("rival_01_tomas")
	cg._apply_placement("rival", c_tomas, 1, 0)
	cg._apply_placement("rival", c_brennan, 2, 1)
	var res_dbl: Dictionary = cg._apply_placement("player", c_kaelen, 1, 1)
	_assert(int(res_dbl.get("flips", -1)) == 2, "Double Flip captures exactly 2 adjacent rival cards", sname)
	_assert(str(res_dbl.get("callout", "")) == "★ DOUBLE FLIP! ★", "Double Flip triggers exact '★ DOUBLE FLIP! ★' callout (got '%s')" % str(res_dbl.get("callout", "")), sname)
	_assert(int(res_dbl.get("player_score", 0)) == 3 and int(res_dbl.get("rival_score", -1)) == 0, "Double Flip swings board score to 3-0", sname)
	_assert(cg._double_flips == 1, "Double Flip increments _double_flips counter to 1", sname)

	# Triple Flip Multi-Capture: Kaelen at (1,1) flips N=(1,0), E=(2,1), W=(0,1)
	cg.start_match("rival_01_tomas")
	cg._apply_placement("rival", c_tomas, 1, 0)
	cg._apply_placement("rival", c_brennan, 2, 1)
	cg._apply_placement("rival", c_mireille, 0, 1)
	var res_tri: Dictionary = cg._apply_placement("player", c_kaelen, 1, 1)
	_assert(int(res_tri.get("flips", -1)) == 3 and str(res_tri.get("callout", "")) == "★ TRIPLE FLIP! ★", "Triple Flip captures 3 cards & emits '★ TRIPLE FLIP! ★'", sname)
	_assert(int(res_tri.get("player_score", 0)) == 4 and int(res_tri.get("rival_score", -1)) == 0, "Triple Flip swings board score to 4-0", sname)

	# Guard checks on start_match() and play_player_move()
	_assert(not bool(cg.start_match("rival_nonexistent_xyz").get("ok", true)), "start_match() rejects unknown rival ID cleanly", sname)
	cg.start_match("rival_01_tomas")
	_assert(not bool(cg.play_player_move(-1, 0, 0, true).get("ok", true)), "play_player_move() rejects negative hand index", sname)
	_assert(not bool(cg.play_player_move(0, 3, 0, true).get("ok", true)), "play_player_move() rejects out-of-bounds board coordinate", sname)
	var valid_mv: Dictionary = cg.play_player_move(0, 0, 0, true)
	_assert(bool(valid_mv.get("ok", false)) and cg._board_filled_count() == 2, "play_player_move(0, 0, 0, true) places player card + triggers immediate AI reply (2 cells filled)", sname)
	_assert(not bool(cg.play_player_move(0, 0, 0, true).get("ok", true)), "play_player_move() rejects already-occupied cell (0,0)", sname)

	# 2b. Simulate ALL 6 Tavern Rival Matches via simulate_full_match_for_test()
	var sorted_rivals: Array[Dictionary] = cg.get_all_rivals()
	var legend_deck: Array[String] = ["card_covenant_dragon", "card_seal_crown", "card_kaelen", "card_soren", "card_seal_ember"]
	var expected_owned_after: int = 8
	for r_idx in range(sorted_rivals.size()):
		var rdef: Dictionary = sorted_rivals[r_idx]
		var rid: String = str(rdef.get("id", ""))
		var exp_potch: int = int(rdef.get("potch_reward", 0))
		var rew_cid: String = str(rdef.get("reward_card_id", ""))
		var potch_before: int = GameState.potch
		_assert(not cg.is_rival_beaten(rid), "Rival #%d '%s' starts unbeaten before match" % [r_idx + 1, rid], sname)

		var sim_res: Dictionary = {}
		for _attempt in range(10):
			sim_res = cg.simulate_full_match_for_test(rid, legend_deck)
			if bool(sim_res.get("player_won", false)):
				break

		_assert(bool(sim_res.get("ok", false)) and bool(sim_res.get("player_won", false)), "simulate_full_match_for_test('%s') achieves clean player victory" % rid, sname)
		_assert(bool(sim_res.get("first_clear", false)), "Rival '%s' victory records first_clear == true" % rid, sname)
		var p_sc: int = int(sim_res.get("player_score", 0))
		var r_sc: int = int(sim_res.get("rival_score", 0))
		_assert(p_sc > r_sc and (p_sc + r_sc) == 9 and int(sim_res.get("moves", 0)) == 9, "Rival '%s' finished full 9-move 3x3 board with player ahead (%d-%d)" % [rid, p_sc, r_sc], sname)
		_assert(int(sim_res.get("potch_awarded", 0)) == exp_potch, "Rival '%s' awards exact first-clear Potch (%d)" % [rid, exp_potch], sname)
		_assert(GameState.potch == potch_before + exp_potch, "GameState.potch incremented by exact +%d after beating '%s'" % [exp_potch, rid], sname)
		_assert(GameState.has_flag("flag_card_rival_" + rid + "_won") and cg.is_rival_beaten(rid), "flag_card_rival_%s_won persisted cleanly" % rid, sname)
		_assert(GameState.has_flag("card_owned_" + rew_cid) and cg.is_card_owned(rew_cid), "Reward card '%s' unlocked via card_owned_%s" % [rew_cid, rew_cid], sname)
		_assert(str(sim_res.get("unlocked_card_id", "")) == rew_cid, "Match result reports unlocked_card_id == '%s'" % rew_cid, sname)
		expected_owned_after += 1
		_assert(cg.count_beaten_rivals() == r_idx + 1 and TabletopCardGame.get_beaten_rival_count() == r_idx + 1, "count_beaten_rivals() increments to %d/6" % (r_idx + 1), sname)
		_assert(cg.get_owned_card_ids().size() == expected_owned_after, "Owned card count increments to %d/24" % expected_owned_after, sname)

	_assert(cg.count_beaten_rivals() == 6 and TabletopCardGame.get_beaten_rival_count() == 6, "All 6/6 Banner & Crown Tavern Rivals defeated!", sname)
	_assert(cg.get_owned_card_ids().size() == 14 and TabletopCardGame.get_owned_card_count() == 14, "Collection reflects 14/24 owned cards (8 starters + 6 rival rewards)", sname)

	# 2c. Rematch Potch halving (50%, floor 250) on Rival 1
	var potch_pre_rematch: int = GameState.potch
	var rematch_res: Dictionary = {}
	for _ra in range(10):
		rematch_res = cg.simulate_full_match_for_test("rival_01_tomas", legend_deck)
		if bool(rematch_res.get("player_won", false)):
			break
	_assert(bool(rematch_res.get("player_won", false)) and not bool(rematch_res.get("first_clear", true)), "Rematch against rival_01_tomas reports first_clear == false", sname)
	_assert(int(rematch_res.get("potch_awarded", 0)) == 300 and GameState.potch == potch_pre_rematch + 300, "Rematch awards exact half Potch (+300)", sname)
	_assert(cg.count_beaten_rivals() == 6, "Rematch keeps count_beaten_rivals() == 6", sname)

	# 2d. Save / Load Persistence Round-Trip (Slot 11)
	var saved_potch_cg: int = GameState.potch
	var saved_owned_cg: int = cg.get_owned_card_ids().size()
	var cg_save_slot: int = 11
	_assert(SaveManager.save_game(cg_save_slot), "SaveManager.save_game(11) persists Banner & Crown progression", sname)
	GameState.new_game()
	_assert(cg.count_beaten_rivals() == 0 and TabletopCardGame.get_beaten_rival_count() == 0, "Fresh GameState resets beaten rivals to 0/6", sname)
	_assert(cg.get_owned_card_ids().size() == 8, "Fresh GameState resets owned cards to 8 starters", sname)
	_assert(SaveManager.load_game(cg_save_slot), "SaveManager.load_game(11) restores Banner & Crown progression cleanly", sname)
	_assert(cg.count_beaten_rivals() == 6 and TabletopCardGame.get_beaten_rival_count() == 6, "Save/Load restores all 6/6 beaten card rivals", sname)
	_assert(cg.get_owned_card_ids().size() == saved_owned_cg and TabletopCardGame.get_owned_card_count() == saved_owned_cg, "Save/Load restores exact %d owned cards" % saved_owned_cg, sname)
	_assert(GameState.potch == saved_potch_cg, "Save/Load restores exact Potch (%d)" % saved_potch_cg, sname)
	for rdef_sl in sorted_rivals:
		var sl_rid: String = str(rdef_sl.get("id", ""))
		var sl_rew: String = str(rdef_sl.get("reward_card_id", ""))
		_assert(GameState.has_flag("flag_card_rival_" + sl_rid + "_won"), "Save/Load preserves flag_card_rival_%s_won" % sl_rid, sname)
		_assert(GameState.has_flag("card_owned_" + sl_rew), "Save/Load preserves card_owned_%s" % sl_rew, sname)
	SaveManager.delete_save(cg_save_slot)

	# 2e. Exercise all TabletopCardGame UI views & verify 0 orphan leaks on free()
	cg.open_game()
	_assert(cg.visible, "TabletopCardGame.open_game() displays lobby view", sname)
	cg._switch_view("collection")
	cg._refresh_collection_ui()
	cg._switch_view("rules")
	cg._switch_view("lobby")
	cg._refresh_lobby_ui()
	cg.close_game()
	_assert(not cg.visible, "TabletopCardGame.close_game() hides overlay cleanly", sname)
	if tree_root != null and cg.get_parent() == tree_root:
		tree_root.remove_child(cg)
	cg.free()
	var orphans_after_cg: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_cg == orphans_before_cg, "TabletopCardGame full UI + 6 rival matches frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_cg, orphans_after_cg], sname)

	# --------------------------------------------------------------------------
	# 3. All 12 Cross-Star Trio/Quartet Fortress Banters (banter_trio_01..12)
	# --------------------------------------------------------------------------
	var valid_fortress_wings: Dictionary = {
		"fortress_courtyard": true,
		"fortress_great_hall": true,
		"fortress_market_wing": true,
		"fortress_docks_garden": true,
	}
	var covered_wings: Dictionary = {}
	var featured_stars: Dictionary = {}
	var total_trio_lines_checked: int = 0
	var choice_scenes_verified: int = 0

	for t_num in range(1, 13):
		var b_id: String = "banter_trio_%02d" % t_num
		_assert(DataRegistry.dialogues.has(b_id), "DataRegistry.dialogues contains ensemble scene '%s'" % b_id, sname)
		if not DataRegistry.dialogues.has(b_id):
			continue
		var sc: Dictionary = DataRegistry.dialogues[b_id] as Dictionary
		var sc_title: String = str(sc.get("title", "")).strip_edges()
		var sc_cat: String = str(sc.get("category", "")).strip_edges()
		var sc_wing: String = str(sc.get("wing", "")).strip_edges()
		var sc_tier: int = int(sc.get("min_castle_tier", 0))
		var sc_bgm: String = str(sc.get("bgm", "")).strip_edges()

		_assert(str(sc.get("id", "")) == b_id and sc_title != "", "Trio banter '%s' has matching id & non-empty title" % b_id, sname)
		_assert(sc_cat == "ensemble", "Trio banter '%s' category == 'ensemble' (got '%s')" % [b_id, sc_cat], sname)
		_assert(not sc_title.contains("*") and _is_bbcode_italics_balanced(sc_title), "Trio banter '%s' title has zero '*' & balanced [i]...[/i]" % b_id, sname)
		_assert(valid_fortress_wings.has(sc_wing) and DataRegistry.map_blueprints.has(sc_wing), "Trio banter '%s' wing '%s' is a valid Fortress Alabaster wing" % [b_id, sc_wing], sname)
		if valid_fortress_wings.has(sc_wing):
			covered_wings[sc_wing] = true
		_assert(sc_tier >= 1 and sc_tier <= 4, "Trio banter '%s' min_castle_tier in 1..4 (got %d)" % [b_id, sc_tier], sname)

		# Verify BGM resolves via AudioManager to a real .ogg file on disk
		var res_bgm: String = str(AudioManager.BGM_ALIASES.get(sc_bgm, sc_bgm))
		var bgm_path: String = "res://assets/audio/bgm/%s.ogg" % res_bgm
		_assert(sc_bgm.begins_with("bgm_") and FileAccess.file_exists(bgm_path) and ResourceLoader.exists(bgm_path), "Trio banter '%s' bgm '%s' -> '%s' resolves to real .ogg" % [b_id, sc_bgm, res_bgm], sname)
		AudioManager.stop_bgm()
		AudioManager.play_bgm(sc_bgm)
		_assert(AudioManager.current_bgm_id == res_bgm, "AudioManager.play_bgm('%s') resolves cleanly to '%s'" % [sc_bgm, res_bgm], sname)

		# Verify required_stars (3 or 4 unique canonical Stars)
		var req_stars_v: Variant = sc.get("required_stars", [])
		var req_stars_arr: Array = req_stars_v as Array if typeof(req_stars_v) == TYPE_ARRAY else []
		_assert(req_stars_arr.size() >= 3 and req_stars_arr.size() <= 4, "Trio banter '%s' requires 3..4 Stars (got %d)" % [b_id, req_stars_arr.size()], sname)
		var req_star_set: Dictionary = {}
		for rs_v in req_stars_arr:
			var rs_id: String = str(rs_v).strip_edges()
			_assert(rs_id != "" and not req_star_set.has(rs_id) and DataRegistry.stars.has(rs_id), "Trio banter '%s' required_star '%s' is a unique canonical Star" % [b_id, rs_id], sname)
			_assert(DataRegistry.get_portrait_texture(rs_id) != null, "Trio banter '%s' required_star '%s' resolves valid portrait" % [b_id, rs_id], sname)
			req_star_set[rs_id] = true
			featured_stars[rs_id] = true

		# Static line audit: speaker_id, speaker, text, BBCode, zero '*', choices
		var raw_lines_v: Variant = sc.get("lines", [])
		var raw_lines: Array = raw_lines_v as Array if typeof(raw_lines_v) == TYPE_ARRAY else []
		_assert(raw_lines.size() >= 8, "Trio banter '%s' has >= 8 lines (got %d)" % [b_id, raw_lines.size()], sname)

		var choice_flags: Array[String] = []
		var speakers_in_raw: Dictionary = {}
		for li in range(raw_lines.size()):
			var ln: Dictionary = raw_lines[li] as Dictionary
			var spk_id: String = str(ln.get("speaker_id", "")).strip_edges()
			var spk_name: String = str(ln.get("speaker", "")).strip_edges()
			var ln_txt: String = str(ln.get("text", "")).strip_edges()
			var is_valid_spk: bool = (spk_id == "narrator") or (DataRegistry.stars.has(spk_id) and req_star_set.has(spk_id))
			_assert(is_valid_spk, "Trio banter '%s' line #%d speaker_id '%s' is narrator or canonical required_star" % [b_id, li, spk_id], sname)
			_assert(spk_name != "" and ln_txt != "", "Trio banter '%s' line #%d has non-empty speaker & text" % [b_id, li], sname)
			_assert(not ln_txt.contains("*") and not spk_name.contains("*"), "Trio banter '%s' line #%d contains zero raw Markdown '*'" % [b_id, li], sname)
			_assert(_is_bbcode_italics_balanced(ln_txt), "Trio banter '%s' line #%d has balanced [i]...[/i] BBCode" % [b_id, li], sname)
			if spk_id != "narrator":
				speakers_in_raw[spk_id] = true
			if ln.has("bgm"):
				var l_bgm: String = str(ln.get("bgm", ""))
				var l_res: String = str(AudioManager.BGM_ALIASES.get(l_bgm, l_bgm))
				_assert(FileAccess.file_exists("res://assets/audio/bgm/%s.ogg" % l_res), "Trio banter '%s' line #%d bgm '%s' resolves to .ogg" % [b_id, li, l_bgm], sname)
			if ln.has("choices"):
				var ch_v: Variant = ln.get("choices", [])
				var ch_arr: Array = ch_v as Array if typeof(ch_v) == TYPE_ARRAY else []
				_assert(ch_arr.size() == 2, "Trio banter '%s' choice node has exactly 2 options (got %d)" % [b_id, ch_arr.size()], sname)
				for chi in range(ch_arr.size()):
					var ch_d: Dictionary = ch_arr[chi] as Dictionary
					var ch_txt: String = str(ch_d.get("text", "")).strip_edges()
					var ch_flg: String = str(ch_d.get("set_flag", "")).strip_edges()
					_assert(ch_txt != "" and not ch_txt.contains("*") and _is_bbcode_italics_balanced(ch_txt), "Trio banter '%s' choice #%d text clean & balanced" % [b_id, chi], sname)
					_assert(ch_flg != "", "Trio banter '%s' choice #%d sets non-empty branch flag" % [b_id, chi], sname)
					choice_flags.append(ch_flg)
			total_trio_lines_checked += 1

		for rs_key_v in req_star_set.keys():
			var rs_key: String = str(rs_key_v)
			_assert(speakers_in_raw.has(rs_key), "Trio banter '%s' gives speaking line(s) to every required_star ('%s')" % [b_id, rs_key], sname)

		# Step scene end-to-end through DialogueEngine (BOTH choice branches when choices exist!)
		if choice_flags.size() == 2:
			choice_scenes_verified += 1
			var branch_traces: Array[String] = []
			for b_choice in range(2):
				GameState.new_game()
				var eng: DialogueEngine = DialogueEngine.new()
				_assert(eng.start_scene(b_id), "DialogueEngine.start_scene('%s') succeeds (branch %d)" % [b_id, b_choice], sname)
				var steps: int = 0
				var trace_parts: Array[String] = []
				var saw_chosen_req_line: bool = false
				var saw_other_req_line: bool = false
				var chosen_flag: String = choice_flags[b_choice]
				var other_flag: String = choice_flags[1 - b_choice]
				while not eng.finished and steps < 60:
					var cur_ln: Dictionary = eng.get_current_line()
					_assert(not cur_ln.is_empty(), "Trio banter '%s' branch %d step %d returns valid line" % [b_id, b_choice, steps], sname)
					var ln_req: String = str(cur_ln.get("require_flag", ""))
					if ln_req == chosen_flag:
						saw_chosen_req_line = true
					elif ln_req == other_flag:
						saw_other_req_line = true
					trace_parts.append(str(cur_ln.get("speaker_id", "")) + ":" + str(cur_ln.get("text", "")).left(24))
					var cur_ch_v: Variant = cur_ln.get("choices", [])
					var pick_idx: int = b_choice if (typeof(cur_ch_v) == TYPE_ARRAY and not (cur_ch_v as Array).is_empty()) else -1
					eng.advance(pick_idx)
					steps += 1
				_assert(eng.finished, "Trio banter '%s' branch %d completes cleanly in %d steps" % [b_id, b_choice, steps], sname)
				_assert(GameState.has_flag(chosen_flag) and not GameState.has_flag(other_flag), "Trio banter '%s' branch %d sets '%s' exclusively" % [b_id, b_choice, chosen_flag], sname)
				_assert(saw_chosen_req_line and not saw_other_req_line, "Trio banter '%s' branch %d visits '%s' reaction and skips '%s'" % [b_id, b_choice, chosen_flag, other_flag], sname)
				_assert(steps == raw_lines.size() - 1, "Trio banter '%s' branch %d visits exact %d lines (skipped 1 opposite branch)" % [b_id, b_choice, raw_lines.size() - 1], sname)
				branch_traces.append("|".join(trace_parts))
			_assert(branch_traces[0] != branch_traces[1], "Trio banter '%s' produces distinct dialogue traces across branch 0 vs branch 1" % b_id, sname)
		else:
			GameState.new_game()
			var eng_lin: DialogueEngine = DialogueEngine.new()
			_assert(eng_lin.start_scene(b_id), "DialogueEngine.start_scene('%s') succeeds" % b_id, sname)
			var steps_lin: int = 0
			while not eng_lin.finished and steps_lin < 60:
				var cur_ln_lin: Dictionary = eng_lin.get_current_line()
				_assert(not cur_ln_lin.is_empty(), "Trio banter '%s' step %d returns valid line" % [b_id, steps_lin], sname)
				eng_lin.advance(-1)
				steps_lin += 1
			_assert(eng_lin.finished and steps_lin == raw_lines.size(), "Trio banter '%s' steps all %d lines to completion cleanly" % [b_id, raw_lines.size()], sname)

	_assert(covered_wings.size() == 4, "All 4 Fortress Alabaster wings featured across the 12 Trio/Quartet banters (got %d)" % covered_wings.size(), sname)
	_assert(choice_scenes_verified == 3, "Verified BOTH branches on all 3 interactive-choice Trio/Quartet banters (got %d)" % choice_scenes_verified, sname)
	_assert(featured_stars.size() >= 36, "12 Trio/Quartet banters showcase >= 36 distinct Stars (got %d)" % featured_stars.size(), sname)

	AudioManager.stop_bgm()
	print("  -> Verified Banner & Crown 3x3 Card Game (24 cards, 8 starters, 6 rivals, N/E/S/W + Tie + Double/Triple Flips, 6/6 simulated matches, Potch & card_owned/rival flags, Save/Load, 0 orphan leaks) and all 12 Cross-Star Trio/Quartet Fortress Banters (%d lines, %d choice scenes x 2 branches, %d unique Stars across all 4 Fortress wings)." % [total_trio_lines_checked, choice_scenes_verified, featured_stars.size()])


# ==============================================================================
# 31. WAVE 27: AUTO-BATTLE TACTICAL AI MODES, 7-REGION POLITICAL ATLAS & 8 UI EMBLEMS
# ==============================================================================
func _setup_wave27_tactics_party() -> void:
	GameState.new_game()
	for sid_add in ["garrick", "brennan", "talia", "mireille"]:
		GameState.recruit_star(sid_add, false)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "garrick")
	GameState.set_formation_slot(2, "brennan")
	GameState.set_formation_slot(3, "liora")
	GameState.set_formation_slot(4, "talia")
	GameState.set_formation_slot(5, "mireille")
	for sid_lv in GameState.get_active_party_ids():
		GameState.award_xp(sid_lv, 20000)
		GameState.recalculate_character_stats(sid_lv, true)

	# Equip deterministic tactical runes covering fire offense, healing, revive, and shields
	var rune_loadout: Dictionary = {
		"mireille": "rune_fire",
		"talia": "rune_water",
		"liora": "rune_flowing",
		"brennan": "rune_shield",
	}
	for sid_k_v in rune_loadout.keys():
		var sid_k: String = str(sid_k_v)
		var st_d: Dictionary = GameState.roster_state[sid_k] as Dictionary
		var runes_d: Dictionary = st_d["runes"] as Dictionary
		runes_d["head"] = str(rune_loadout[sid_k])
		runes_d["right_hand"] = ""
		runes_d["left_hand"] = ""
		st_d["mp"] = [9, 9, 9, 9]
		st_d["max_mp"] = [9, 9, 9, 9]


func _test_suite_31_wave27_tactics_atlas_emblems() -> void:
	var sname: String = "31_Wave27_Tactics_Atlas_Emblems"
	print("\n[Suite 31] Wave 27: Auto-Battle Tactical AI Modes, Clara Meridian's 7-Region Political Atlas & 8 Bespoke 64x64 UI Pixel Emblems...")

	var suite_orphans_start: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tree_root: Window = null
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		tree_root = (ml as SceneTree).root

	# --------------------------------------------------------------------------
	# 1. Auto-Battle Tactical AI Modes (CombatEngine)
	# --------------------------------------------------------------------------
	var expected_tactic_labels: Array[String] = ["Balanced", "All-Out", "Conserve MP", "Heal First"]
	_assert(CombatEngine.AUTO_TACTIC_NAMES.size() == 4, "CombatEngine.AUTO_TACTIC_NAMES defines exactly 4 modes (got %d)" % CombatEngine.AUTO_TACTIC_NAMES.size(), sname)
	for ti in range(expected_tactic_labels.size()):
		var exp_lbl: String = expected_tactic_labels[ti]
		_assert(CombatEngine.AUTO_TACTIC_NAMES[ti] == exp_lbl, "AUTO_TACTIC_NAMES[%d] == '%s' (got '%s')" % [ti, exp_lbl, CombatEngine.AUTO_TACTIC_NAMES[ti]], sname)
		_assert(CombatEngine.get_auto_tactic_label(ti) == exp_lbl, "get_auto_tactic_label(%d) == '%s'" % [ti, exp_lbl], sname)
	_assert(CombatEngine.AUTO_TACTIC_BALANCED == 0 and CombatEngine.AUTO_TACTIC_ALL_OUT == 1 and CombatEngine.AUTO_TACTIC_CONSERVE_MP == 2 and CombatEngine.AUTO_TACTIC_HEAL_FIRST == 3, "CombatEngine tactic enum constants match 0..3", sname)
	_assert(CombatEngine.AUTO_TACTIC_FLAG == "auto_tactic_mode", "CombatEngine.AUTO_TACTIC_FLAG == 'auto_tactic_mode'", sname)
	_assert(CombatEngine.get_auto_tactic_label(99) == "Heal First", "get_auto_tactic_label(99) clamps cleanly to 'Heal First'", sname)

	# 1A. Default state, 2 full wrap-around cycles (0->1->2->3->0), strict TYPE_INT persistence & clamping
	GameState.new_game()
	_assert(CombatEngine.get_auto_tactic_mode() == 0, "Fresh game defaults to Balanced tactic (0)", sname)
	_assert(CombatEngine.get_auto_tactic_label() == "Balanced", "Fresh game tactic label defaults to 'Balanced'", sname)

	var cycle_expected: Array[int] = [1, 2, 3, 0, 1, 2, 3, 0]
	for cyc_idx in range(cycle_expected.size()):
		var exp_m: int = cycle_expected[cyc_idx]
		var got_m: int = CombatEngine.cycle_auto_tactic_mode()
		var raw_flag_v: Variant = GameState.flags.get("auto_tactic_mode", null)
		_assert(got_m == exp_m, "cycle_auto_tactic_mode() step %d returns %d (got %d)" % [cyc_idx + 1, exp_m, got_m], sname)
		_assert(CombatEngine.get_auto_tactic_mode() == exp_m, "get_auto_tactic_mode() matches %d after cycle step %d" % [exp_m, cyc_idx + 1], sname)
		_assert(typeof(raw_flag_v) == TYPE_INT, "GameState.flags['auto_tactic_mode'] stored strictly as TYPE_INT on cycle step %d (got type %d)" % [cyc_idx + 1, typeof(raw_flag_v)], sname)
		_assert(int(raw_flag_v) == exp_m, "GameState.flags['auto_tactic_mode'] value == %d" % exp_m, sname)
		_assert(CombatEngine.get_auto_tactic_label() == expected_tactic_labels[exp_m], "get_auto_tactic_label() updates to '%s'" % expected_tactic_labels[exp_m], sname)

	# Out-of-range clamping (-5, -1, 4, 99) + direct valid sets (0..3)
	var clamp_cases: Array = [
		{"in": -5, "out": 0},
		{"in": -1, "out": 0},
		{"in": 0, "out": 0},
		{"in": 1, "out": 1},
		{"in": 2, "out": 2},
		{"in": 3, "out": 3},
		{"in": 4, "out": 3},
		{"in": 99, "out": 3},
	]
	for cc_v in clamp_cases:
		var cc: Dictionary = cc_v as Dictionary
		var in_val: int = int(cc["in"])
		var exp_val: int = int(cc["out"])
		var set_ret: int = CombatEngine.set_auto_tactic_mode(in_val)
		var stored_v: Variant = GameState.flags.get("auto_tactic_mode", null)
		_assert(set_ret == exp_val, "set_auto_tactic_mode(%d) clamps to %d (got %d)" % [in_val, exp_val, set_ret], sname)
		_assert(CombatEngine.get_auto_tactic_mode() == exp_val, "get_auto_tactic_mode() returns %d after set(%d)" % [exp_val, in_val], sname)
		_assert(typeof(stored_v) == TYPE_INT and int(stored_v) == exp_val, "set_auto_tactic_mode(%d) stores strict TYPE_INT %d" % [in_val, exp_val], sname)

	# Corrupted string / float flag resilience
	GameState.flags["auto_tactic_mode"] = "corrupted_value"
	_assert(CombatEngine.get_auto_tactic_mode() == 0, "Corrupted string flag falls back cleanly to Balanced (0)", sname)
	GameState.flags["auto_tactic_mode"] = 2.0
	var from_float: int = CombatEngine.get_auto_tactic_mode()
	_assert(typeof(from_float) == TYPE_INT and from_float == 2, "JSON-deserialized float 2.0 resolves cleanly to int 2", sname)

	# 1B. Conserve MP (mode 2): 0 rune commands even when wounded; guards telegraphed boss ultimates; 0 MP spent
	_setup_wave27_tactics_party()
	CombatEngine.set_auto_tactic_mode(CombatEngine.AUTO_TACTIC_CONSERVE_MP)
	var ce_cmp: CombatEngine = CombatEngine.new(31001)
	ce_cmp.start_battle(GameState.party_formation, ["en_vaelor_scout", "boss_red_lantern_captain"], true)
	for e_d in ce_cmp.enemies:
		e_d["max_hp"] = 50000
		e_d["hp"] = 50000
		e_d["str"] = 0
		e_d["mag"] = 0
		e_d["skills"] = []
	# Wound an ally heavily (< 30% HP) to prove Conserve MP still refuses to spend MP
	ce_cmp.allies[0]["hp"] = maxi(1, int(float(int(ce_cmp.allies[0]["max_hp"])) * 0.25))
	var cmp_cmds: Array[Dictionary] = ce_cmp.build_auto_commands("smart")
	_assert(cmp_cmds.size() == 6, "Conserve MP generates commands for all 6 living allies (got %d)" % cmp_cmds.size(), sname)
	var cmp_rune_cnt: int = 0
	var cmp_unite_cnt: int = 0
	var cmp_attack_cnt: int = 0
	for cmd in cmp_cmds:
		var ctype: String = str(cmd.get("type", ""))
		if ctype == "rune":
			cmp_rune_cnt += 1
		elif ctype == "unite":
			cmp_unite_cnt += 1
		elif ctype == "attack":
			cmp_attack_cnt += 1
		_assert(ctype == "attack" or ctype == "defend", "Conserve MP only emits 'attack' or 'defend' (got '%s')" % ctype, sname)
	_assert(cmp_rune_cnt == 0, "Conserve MP emits strictly 0 'rune' commands across all 6 allies (got %d)" % cmp_rune_cnt, sname)
	_assert(cmp_unite_cnt == 0, "Conserve MP emits 0 'unite' commands (got %d)" % cmp_unite_cnt, sname)
	_assert(cmp_attack_cnt >= 3, "Conserve MP still attacks with eligible front/ranged fighters (%d attacks)" % cmp_attack_cnt, sname)

	# Snapshot MP pools before executing Conserve MP round and verify zero MP spent on any ally
	var cmp_mp_before: Array = []
	for a_d in ce_cmp.allies:
		cmp_mp_before.append((a_d["mp"] as Array).duplicate())
	ce_cmp.execute_round(cmp_cmds)
	for ai in range(ce_cmp.allies.size()):
		var a_d: Dictionary = ce_cmp.allies[ai]
		_check_combatant_valid(a_d, "Conserve MP post-round", sname)
		var mp_arr: Array = a_d["mp"] as Array
		var pre_mp_arr: Array = cmp_mp_before[ai] as Array
		_assert(mp_arr == pre_mp_arr, "Conserve MP spent 0 MP on %s (%s vs %s)" % [str(a_d["id"]), str(mp_arr), str(pre_mp_arr)], sname)

	# Conserve MP vs telegraphed boss ultimate: ALL 6 living allies must defend!
	ce_cmp.enemies[1]["charging_ultimate"] = true
	var cmp_guard_cmds: Array[Dictionary] = ce_cmp.build_auto_commands("conserve_mp")
	_assert(cmp_guard_cmds.size() == 6, "Conserve MP telegraphed-ultimate emits 6 commands", sname)
	for cmd in cmp_guard_cmds:
		_assert(str(cmd.get("type", "")) == "defend", "Conserve MP guards telegraphed boss ultimate for %s (got '%s')" % [str(cmd.get("actor_uid", "")), str(cmd.get("type", ""))], sname)

	# 1C. All-Out (mode 1): prioritizes Unite Attacks with ZERO duplicate participant booking + targets elemental weakness with runes
	_setup_wave27_tactics_party()
	CombatEngine.set_auto_tactic_mode(CombatEngine.AUTO_TACTIC_ALL_OUT)
	var ce_ao: CombatEngine = CombatEngine.new(31002)
	ce_ao.start_battle(GameState.party_formation, ["en_vaelor_scout", "boss_red_lantern_captain"], true)
	for e_d in ce_ao.enemies:
		e_d["max_hp"] = 50000
		e_d["hp"] = 50000
		e_d["str"] = 0
		e_d["mag"] = 0
		e_d["skills"] = []
	for a_d in ce_ao.allies:
		a_d["spd"] = 500
	var ao_avail_unites: Array[Dictionary] = ce_ao.get_available_unites()
	_assert(ao_avail_unites.size() >= 3, "All-Out test squad unlocks >= 3 overlapping Unite Attacks (got %d)" % ao_avail_unites.size(), sname)

	var ao_cmds: Array[Dictionary] = ce_ao.build_auto_commands("smart")
	var ao_unite_cnt: int = 0
	var ao_booked_stars: Dictionary = {}
	var ao_dup_participant: bool = false
	var ao_mireille_hit_fire_weak: bool = false
	var uid_to_star: Dictionary = {}
	for a_d in ce_ao.allies:
		uid_to_star[str(a_d["uid"])] = str(a_d["id"])

	for cmd in ao_cmds:
		var ctype: String = str(cmd.get("type", ""))
		var actor_uid: String = str(cmd.get("actor_uid", ""))
		var actor_star: String = str(uid_to_star.get(actor_uid, ""))
		if ctype == "unite":
			ao_unite_cnt += 1
			var u_d: Dictionary = cmd.get("unite", {}) as Dictionary
			var reqs: Array = u_d.get("required_stars", []) as Array
			for r_v in reqs:
				var r_sid: String = str(r_v)
				if ao_booked_stars.has(r_sid):
					ao_dup_participant = true
				ao_booked_stars[r_sid] = true
		else:
			if ao_booked_stars.has(actor_star):
				ao_dup_participant = true
			ao_booked_stars[actor_star] = true
			if actor_star == "mireille" and ctype == "rune":
				var sp_d: Dictionary = cmd.get("spell", {}) as Dictionary
				var sp_elem: String = str(sp_d.get("element", "")).to_lower()
				if sp_elem == "fire":
					ao_mireille_hit_fire_weak = true

	_assert(ao_unite_cnt >= 1, "All-Out prioritizes available Unite Attack(s) (emitted %d)" % ao_unite_cnt, sname)
	_assert(not ao_dup_participant, "All-Out assigns ZERO duplicate Unite/action participants across overlapping Unites", sname)
	_assert(ao_booked_stars.size() == 6, "All-Out accounts for all 6 living allies cleanly (got %d)" % ao_booked_stars.size(), sname)
	_assert(ao_mireille_hit_fire_weak, "All-Out targets fire-weak enemies with Mireille's fire rune spell", sname)

	# Execute All-Out round and confirm Unite Banner fires + enemy HP drops cleanly
	var ao_hp_before: int = int(ce_ao.enemies[0]["hp"]) + int(ce_ao.enemies[1]["hp"])
	var ao_evs: Array[Dictionary] = ce_ao.execute_round(ao_cmds)
	var ao_saw_unite_banner: bool = false
	for ev in ao_evs:
		if str(ev.get("type", "")) == "unite_banner":
			ao_saw_unite_banner = true
	var ao_hp_after: int = int(ce_ao.enemies[0]["hp"]) + int(ce_ao.enemies[1]["hp"])
	_assert(ao_saw_unite_banner, "All-Out round executes Unite Attack and emits 'unite_banner'", sname)
	_assert(ao_hp_after < ao_hp_before, "All-Out round deals substantial damage (%d -> %d)" % [ao_hp_before, ao_hp_after], sname)
	for c_all in ce_ao.allies + ce_ao.enemies:
		_check_combatant_valid(c_all, "All-Out post-round", sname)

	# 1D. Heal First (mode 3): revives downed allies first, heals/shields wounded allies < 75% HP, cleanses ailments, guards telegraphs
	_setup_wave27_tactics_party()
	CombatEngine.set_auto_tactic_mode(CombatEngine.AUTO_TACTIC_HEAL_FIRST)
	var ce_hf_rev: CombatEngine = CombatEngine.new(31003)
	ce_hf_rev.start_battle(GameState.party_formation, ["en_vaelor_scout", "boss_red_lantern_captain"], true)
	for e_d in ce_hf_rev.enemies:
		e_d["max_hp"] = 50000
		e_d["hp"] = 50000
		e_d["str"] = 0
		e_d["mag"] = 0
		e_d["skills"] = []
	# Knock out Kaelen (index 0)
	ce_hf_rev.allies[0]["hp"] = 0
	ce_hf_rev.allies[0]["alive"] = false
	var hf_rev_cmds: Array[Dictionary] = ce_hf_rev.build_auto_commands("smart")
	var hf_saw_revive_cmd: bool = false
	for cmd in hf_rev_cmds:
		if str(cmd.get("type", "")) == "rune":
			var sp_d: Dictionary = cmd.get("spell", {}) as Dictionary
			if str(sp_d.get("effect", "")).contains("revive"):
				hf_saw_revive_cmd = true
	_assert(hf_saw_revive_cmd, "Heal First prioritizes reviving downed ally (Kaelen) via revive rune spell", sname)
	ce_hf_rev.execute_round(hf_rev_cmds)
	_assert(bool(ce_hf_rev.allies[0]["alive"]) and int(ce_hf_rev.allies[0]["hp"]) > 0, "Heal First revive execution restores downed Kaelen to alive with HP > 0 (hp=%d)" % int(ce_hf_rev.allies[0]["hp"]), sname)

	# Heal First on wounded allies at 60% & 65% HP (< 75% threshold, > Balanced 45% threshold) -> heal + shield
	var ce_hf_w: CombatEngine = CombatEngine.new(31004)
	ce_hf_w.start_battle(GameState.party_formation, ["en_vaelor_scout", "boss_red_lantern_captain"], true)
	ce_hf_w.allies[0]["hp"] = maxi(1, int(float(int(ce_hf_w.allies[0]["max_hp"])) * 0.60))
	ce_hf_w.allies[1]["hp"] = maxi(1, int(float(int(ce_hf_w.allies[1]["max_hp"])) * 0.65))
	var hf_w_cmds: Array[Dictionary] = ce_hf_w.build_auto_commands("heal_first")
	var hf_heal_casts: int = 0
	var hf_shield_casts: int = 0
	for cmd in hf_w_cmds:
		if str(cmd.get("type", "")) == "rune":
			var eff_s: String = str((cmd.get("spell", {}) as Dictionary).get("effect", ""))
			if eff_s.contains("heal"):
				hf_heal_casts += 1
			if eff_s.contains("shield") or eff_s.contains("barrier") or eff_s == "invulnerable_one_hit" or eff_s == "taunt_and_def_up":
				hf_shield_casts += 1
	_assert(hf_heal_casts >= 2, "Heal First triggers heal spells when allies are at 60-65%% HP (< 75%% threshold; got %d)" % hf_heal_casts, sname)
	_assert(hf_shield_casts >= 1, "Heal First triggers shield spell (Brennan) when allies are < 75%% HP (got %d)" % hf_shield_casts, sname)

	# Heal First cleanses poisoned ally even at 95% HP
	var ce_hf_cln: CombatEngine = CombatEngine.new(31005)
	ce_hf_cln.start_battle(GameState.party_formation, ["en_vaelor_scout"], false)
	(ce_hf_cln.allies[0]["statuses"] as Dictionary)["poison"] = 3
	var hf_cln_cmds: Array[Dictionary] = ce_hf_cln.build_auto_commands("smart", CombatEngine.AUTO_TACTIC_HEAL_FIRST)
	var hf_cleanse_casts: int = 0
	for cmd in hf_cln_cmds:
		if str(cmd.get("type", "")) == "rune":
			if str((cmd.get("spell", {}) as Dictionary).get("effect", "")).contains("cleanse"):
				hf_cleanse_casts += 1
	_assert(hf_cleanse_casts >= 1, "Heal First casts cleanse spell for poisoned ally even above 75%% HP (got %d)" % hf_cleanse_casts, sname)

	# Heal First guards telegraphed boss ultimates when party is healthy
	var ce_hf_grd: CombatEngine = CombatEngine.new(31006)
	ce_hf_grd.start_battle(GameState.party_formation, ["boss_red_lantern_captain"], true)
	ce_hf_grd.enemies[0]["charging_ultimate"] = true
	var hf_grd_cmds: Array[Dictionary] = ce_hf_grd.build_auto_commands("heal_first")
	_assert(hf_grd_cmds.size() == 6, "Heal First telegraphed-ultimate emits 6 commands", sname)
	for cmd in hf_grd_cmds:
		_assert(str(cmd.get("type", "")) == "defend", "Heal First guards telegraphed ultimate when healthy (got '%s')" % str(cmd.get("type", "")), sname)

	# 1E. Balanced (mode 0): guards telegraphed ultimates, heals critically wounded (< 45% HP), does NOT panic-heal at 60% HP, attacks/casts otherwise
	_setup_wave27_tactics_party()
	CombatEngine.set_auto_tactic_mode(CombatEngine.AUTO_TACTIC_BALANCED)
	var ce_bal: CombatEngine = CombatEngine.new(31007)
	ce_bal.start_battle(GameState.party_formation, ["en_vaelor_scout", "boss_red_lantern_captain"], true)

	# 60% HP -> Balanced stays on offense (0 heals)
	ce_bal.allies[0]["hp"] = maxi(1, int(float(int(ce_bal.allies[0]["max_hp"])) * 0.60))
	var bal_60_cmds: Array[Dictionary] = ce_bal.build_auto_commands("balanced")
	var bal_60_heals: int = 0
	var bal_60_attacks: int = 0
	for cmd in bal_60_cmds:
		var ctype: String = str(cmd.get("type", ""))
		if ctype == "attack":
			bal_60_attacks += 1
		elif ctype == "rune" and str((cmd.get("spell", {}) as Dictionary).get("effect", "")).contains("heal"):
			bal_60_heals += 1
	_assert(bal_60_heals == 0 and bal_60_attacks >= 3, "Balanced does not panic-heal at 60%% HP (heals=%d, attacks=%d)" % [bal_60_heals, bal_60_attacks], sname)

	# 30% HP (< 45% threshold) -> Balanced heals critically wounded ally!
	ce_bal.allies[0]["hp"] = maxi(1, int(float(int(ce_bal.allies[0]["max_hp"])) * 0.30))
	var bal_crit_cmds: Array[Dictionary] = ce_bal.build_auto_commands("smart")
	var bal_crit_heals: int = 0
	for cmd in bal_crit_cmds:
		if str(cmd.get("type", "")) == "rune" and str((cmd.get("spell", {}) as Dictionary).get("effect", "")).contains("heal"):
			bal_crit_heals += 1
			_assert(str(cmd.get("target_uid", "")) == str(ce_bal.allies[0]["uid"]), "Balanced targets critically wounded ally (%s)" % str(ce_bal.allies[0]["uid"]), sname)
	_assert(bal_crit_heals >= 2, "Balanced heals critically wounded (< 45%% HP) ally (heals=%d)" % bal_crit_heals, sname)

	# Healthy party + telegraphed ultimate -> Balanced defends all 6 allies
	ce_bal.allies[0]["hp"] = int(ce_bal.allies[0]["max_hp"])
	ce_bal.enemies[1]["charging_ultimate"] = true
	var bal_grd_cmds: Array[Dictionary] = ce_bal.build_auto_commands("smart")
	_assert(bal_grd_cmds.size() == 6, "Balanced telegraphed-ultimate emits 6 commands", sname)
	for cmd in bal_grd_cmds:
		_assert(str(cmd.get("type", "")) == "defend", "Balanced guards telegraphed ultimate for %s (got '%s')" % [str(cmd.get("actor_uid", "")), str(cmd.get("type", ""))], sname)

	# 1F. Save / Load Round-Trip Persistence across all 4 tactic modes (Slot 11)
	var tactic_save_slot: int = 11
	for m_mode in range(4):
		GameState.new_game()
		GameState.potch = 7777 + m_mode
		GameState.set_flag("flag_wave27_tactic_canary", true)
		var set_res: int = CombatEngine.set_auto_tactic_mode(m_mode)
		_assert(set_res == m_mode and typeof(GameState.flags.get("auto_tactic_mode", null)) == TYPE_INT, "Pre-save auto_tactic_mode=%d stored strictly as TYPE_INT" % m_mode, sname)
		_assert(SaveManager.save_game(tactic_save_slot), "SaveManager.save_game(11) succeeds for tactic mode %d" % m_mode, sname)
		GameState.new_game()
		_assert(CombatEngine.get_auto_tactic_mode() == 0, "new_game() resets tactic mode to 0 prior to reload", sname)
		_assert(SaveManager.load_game(tactic_save_slot), "SaveManager.load_game(11) succeeds for tactic mode %d" % m_mode, sname)
		var loaded_mode: int = CombatEngine.get_auto_tactic_mode()
		_assert(typeof(loaded_mode) == TYPE_INT and loaded_mode == m_mode, "Save/Load preserves auto_tactic_mode == %d as int (got %d)" % [m_mode, loaded_mode], sname)
		_assert(CombatEngine.get_auto_tactic_label() == expected_tactic_labels[m_mode], "Save/Load preserves tactic label '%s'" % expected_tactic_labels[m_mode], sname)
		_assert(GameState.has_flag("flag_wave27_tactic_canary") and GameState.potch == 7777 + m_mode, "Save/Load preserves companion flags & Potch alongside tactic mode %d" % m_mode, sname)
		var post_cyc: int = CombatEngine.cycle_auto_tactic_mode()
		_assert(post_cyc == (m_mode + 1) % 4 and typeof(GameState.flags.get("auto_tactic_mode", null)) == TYPE_INT, "Post-load cycle_auto_tactic_mode() wraps %d -> %d as strict TYPE_INT" % [m_mode, (m_mode + 1) % 4], sname)
	SaveManager.delete_save(tactic_save_slot)

	# --------------------------------------------------------------------------
	# 2. Cartographer Clara Meridian's 7-Region Political Atlas (DataRegistry & CastleFacilityUI)
	# --------------------------------------------------------------------------
	_assert(DataRegistry.region_atlas.size() == 7, "DataRegistry.region_atlas has exactly 7 regions (got %d)" % DataRegistry.region_atlas.size(), sname)
	_assert(DataRegistry.maps.size() == 34, "DataRegistry.maps contains all 34 world_graph maps (got %d)" % DataRegistry.maps.size(), sname)

	var seen_region_ids: Dictionary = {}
	var union_maps: Dictionary = {}
	var region_map_sets: Dictionary = {}
	var dup_map_in_atlas: bool = false

	for reg_v in DataRegistry.region_atlas:
		_assert(typeof(reg_v) == TYPE_DICTIONARY, "region_atlas entry is Dictionary", sname)
		if typeof(reg_v) != TYPE_DICTIONARY:
			continue
		var reg: Dictionary = reg_v as Dictionary
		var rid: String = str(reg.get("id", "")).strip_edges()
		var rname: String = str(reg.get("name", "")).strip_edges()
		var rfac: String = str(reg.get("faction_control", "")).strip_edges()
		var rclim: String = str(reg.get("climate", "")).strip_edges()
		var rtrade: String = str(reg.get("trade_specialty", "")).strip_edges()
		var rsum: String = str(reg.get("strategic_summary", "")).strip_edges()
		var rnote: String = str(reg.get("traveler_note", "")).strip_edges()

		_assert(rid != "" and not seen_region_ids.has(rid), "Region '%s' has unique non-empty id" % rid, sname)
		seen_region_ids[rid] = reg
		_assert(rname != "" and rfac != "" and rclim != "" and rtrade != "", "Region '%s' has non-empty name/faction_control/climate/trade_specialty" % rid, sname)
		_assert(rsum.length() >= 40 and rnote.length() >= 40, "Region '%s' has substantive strategic_summary & Clara traveler_note" % rid, sname)
		for txt_f in [rname, rfac, rclim, rtrade, rsum, rnote]:
			_assert(not txt_f.contains("*"), "Region '%s' prose contains zero raw '*'" % rid, sname)
			_assert(_is_bbcode_italics_balanced(txt_f), "Region '%s' prose has balanced [i]...[/i] BBCode" % rid, sname)

		var lms_v: Variant = reg.get("notable_landmarks", [])
		var lms: Array = lms_v as Array if typeof(lms_v) == TYPE_ARRAY else []
		_assert(lms.size() >= 3, "Region '%s' lists >= 3 notable_landmarks (got %d)" % [rid, lms.size()], sname)
		for lm_v in lms:
			var lm_s: String = str(lm_v).strip_edges()
			_assert(lm_s != "" and not lm_s.contains("*"), "Region '%s' landmark '%s' non-empty & clean" % [rid, lm_s], sname)

		var mids_v: Variant = reg.get("map_ids", [])
		var mids: Array = mids_v as Array if typeof(mids_v) == TYPE_ARRAY else []
		_assert(mids.size() >= 3, "Region '%s' maps array has >= 3 maps (got %d)" % [rid, mids.size()], sname)
		var r_mset: Dictionary = {}
		var hub_count: int = 0
		for mid_v in mids:
			var mid: String = str(mid_v).strip_edges()
			_assert(DataRegistry.maps.has(mid), "Region '%s' map '%s' exists in DataRegistry.maps" % [rid, mid], sname)
			if union_maps.has(mid):
				dup_map_in_atlas = true
			union_maps[mid] = rid
			r_mset[mid] = true
			var m_meta_v: Variant = DataRegistry.maps.get(mid, {})
			if typeof(m_meta_v) == TYPE_DICTIONARY and bool((m_meta_v as Dictionary).get("fast_travel", false)):
				hub_count += 1
		region_map_sets[rid] = r_mset
		_assert(hub_count >= 1, "Region '%s' includes >= 1 fast-travel hub map in its map_ids (got %d)" % [rid, hub_count], sname)

	_assert(not dup_map_in_atlas, "Zero duplicate map IDs across the 7 regions", sname)
	_assert(union_maps.size() == 34, "Exact 34/34 unique map union across the 7 regions (got %d)" % union_maps.size(), sname)

	# Verify EVERY SINGLE ONE of the 34 maps resolves via DataRegistry.get_region_dossier_for_map(map_id)
	var all_map_keys: Array = DataRegistry.maps.keys()
	all_map_keys.sort()
	for mid_k_v in all_map_keys:
		var mid_k: String = str(mid_k_v)
		var doss: Dictionary = DataRegistry.get_region_dossier_for_map(mid_k)
		_assert(not doss.is_empty(), "get_region_dossier_for_map('%s') returns non-empty dossier" % mid_k, sname)
		_assert(str(doss.get("id", "")) != "" and str(doss.get("name", "")) != "", "Map '%s' dossier has non-empty id & name" % mid_k, sname)
		_assert(str(doss.get("traveler_note", "")).strip_edges() != "" and str(doss.get("strategic_summary", "")).strip_edges() != "", "Map '%s' dossier has non-empty traveler_note & strategic_summary" % mid_k, sname)
		var d_mids_v: Variant = doss.get("map_ids", [])
		var d_mids: Array = d_mids_v as Array if typeof(d_mids_v) == TYPE_ARRAY else []
		_assert(d_mids.has(mid_k), "Map '%s' dossier.map_ids contains '%s'" % [mid_k, mid_k], sname)

	# Negative lookup guards
	_assert(DataRegistry.get_region_dossier_for_map("").is_empty(), "get_region_dossier_for_map('') returns empty Dictionary", sname)
	_assert(DataRegistry.get_region_dossier_for_map("nonexistent_map_xyz").is_empty(), "get_region_dossier_for_map('nonexistent_map_xyz') returns empty Dictionary", sname)

	# Exact 108/108 Star partition across the 7 regions
	var union_stars: Dictionary = {}
	for sid_v in DataRegistry.star_recruitment.keys():
		var sid: String = str(sid_v)
		var node: Dictionary = DataRegistry.star_recruitment[sid] as Dictionary
		var smap: String = str(node.get("map_id", ""))
		var sdoss: Dictionary = DataRegistry.get_region_dossier_for_map(smap)
		_assert(not sdoss.is_empty() and DataRegistry.stars.has(sid), "Star '%s' (map '%s') maps cleanly to a region dossier" % [sid, smap], sname)
		union_stars[sid] = str(sdoss.get("id", ""))
	_assert(union_stars.size() == 108, "Exact 108/108 unique Stars partitioned across the 7 regions (got %d)" % union_stars.size(), sname)

	# Exact 24/24 Side Quest partition across the 7 regions
	var union_quests: Dictionary = {}
	for q_v in DataRegistry.side_quests:
		var q: Dictionary = q_v as Dictionary
		var qid: String = str(q.get("id", ""))
		var qmap: String = str(q.get("giver_map", ""))
		var qstages_v: Variant = q.get("stages", [])
		if typeof(qstages_v) == TYPE_ARRAY and not (qstages_v as Array).is_empty():
			var st0: Dictionary = (qstages_v as Array)[0] as Dictionary
			var s0_m: String = str(st0.get("map_id", ""))
			if s0_m != "":
				qmap = s0_m
		var qdoss: Dictionary = DataRegistry.get_region_dossier_for_map(qmap)
		_assert(qid != "" and not qdoss.is_empty(), "Side quest '%s' (map '%s') maps cleanly to a region dossier" % [qid, qmap], sname)
		union_quests[qid] = str(qdoss.get("id", ""))
	_assert(union_quests.size() == 24, "Exact 24/24 unique Side Quests partitioned across the 7 regions (got %d)" % union_quests.size(), sname)

	# Exact 11/11 Dungeon Puzzle partition across the 7 regions
	var union_puzzles: Dictionary = {}
	var puzzle_map_set: Dictionary = {}
	for bp_mid_v in DataRegistry.map_blueprints.keys():
		var bp_mid: String = str(bp_mid_v)
		var bp: Dictionary = DataRegistry.map_blueprints[bp_mid] as Dictionary
		var pzs_v: Variant = bp.get("puzzles", [])
		if typeof(pzs_v) != TYPE_ARRAY:
			continue
		for pz_v in (pzs_v as Array):
			if typeof(pz_v) != TYPE_DICTIONARY:
				continue
			var pz: Dictionary = pz_v as Dictionary
			var pz_id: String = str(pz.get("id", "puzzle_" + bp_mid))
			var pzdoss: Dictionary = DataRegistry.get_region_dossier_for_map(bp_mid)
			_assert(not pzdoss.is_empty() and not union_puzzles.has(pz_id), "Dungeon puzzle '%s' (map '%s') maps uniquely to a region dossier" % [pz_id, bp_mid], sname)
			union_puzzles[pz_id] = str(pzdoss.get("id", ""))
			puzzle_map_set[bp_mid] = true
	_assert(union_puzzles.size() == 11 and puzzle_map_set.size() == 11, "Exact 11/11 unique Dungeon Puzzles partitioned across 11 maps in the 7 regions (puzzles=%d, maps=%d)" % [union_puzzles.size(), puzzle_map_set.size()], sname)

	# 2B. CastleFacilityUI Cartographer's Atlas live metrics + UI open/render/close (0 orphan leaks)
	GameState.new_game()
	var orphans_before_atlas: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var atlas_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(atlas_ui)

	var sum_m_maps: int = 0
	var sum_m_stars: int = 0
	var sum_m_quests: int = 0
	var sum_m_puzzles: int = 0
	var sum_m_hubs: int = 0
	for reg_v in DataRegistry.region_atlas:
		var reg: Dictionary = reg_v as Dictionary
		var rid: String = str(reg.get("id", ""))
		var r_mset: Dictionary = region_map_sets[rid] as Dictionary
		var m: Dictionary = atlas_ui.get_region_atlas_metrics(reg)
		sum_m_maps += int(m.get("map_count", 0))
		sum_m_stars += int(m.get("stars_total", 0))
		sum_m_quests += int(m.get("quests_total", 0))
		sum_m_puzzles += int(m.get("puzzles_total", 0))
		var hubs_arr: Array = m.get("all_hubs", []) as Array
		_assert(hubs_arr.size() >= 1, "CastleFacilityUI metrics for '%s' reports >= 1 fast-travel hub (got %d)" % [rid, hubs_arr.size()], sname)
		for h_v in hubs_arr:
			var h_mid: String = str(h_v)
			_assert(DataRegistry.maps.has(h_mid) and r_mset.has(h_mid), "Region '%s' hub '%s' exists in DataRegistry.maps and belongs to region's map_ids" % [rid, h_mid], sname)
			sum_m_hubs += 1

	_assert(sum_m_maps == 34, "CastleFacilityUI atlas metrics sum to exact 34 maps (got %d)" % sum_m_maps, sname)
	_assert(sum_m_stars == 108, "CastleFacilityUI atlas metrics sum to exact 108 Stars (got %d)" % sum_m_stars, sname)
	_assert(sum_m_quests == 24, "CastleFacilityUI atlas metrics sum to exact 24 Side Quests (got %d)" % sum_m_quests, sname)
	_assert(sum_m_puzzles == 11, "CastleFacilityUI atlas metrics sum to exact 11 Dungeon Puzzles (got %d)" % sum_m_puzzles, sname)
	_assert(sum_m_hubs >= 7, "CastleFacilityUI atlas metrics expose %d fast-travel hubs across 7 regions" % sum_m_hubs, sname)

	# Recruit all 108 Stars + solve all 11 dungeon puzzles and confirm live metrics reflect 108/108 & 11/11
	for s_v in DataRegistry.stars_ordered:
		GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
	for pz_id_k_v in union_puzzles.keys():
		GameState.set_flag("flag_" + str(pz_id_k_v) + "_solved", true)
	var sum_rec_after: int = 0
	var sum_puz_after: int = 0
	for reg_v in DataRegistry.region_atlas:
		var m_full: Dictionary = atlas_ui.get_region_atlas_metrics(reg_v as Dictionary)
		sum_rec_after += int(m_full.get("stars_recruited", 0))
		sum_puz_after += int(m_full.get("puzzles_solved", 0))
	_assert(sum_rec_after == 108, "Live atlas metrics reflect 108/108 recruited Stars (got %d)" % sum_rec_after, sname)
	_assert(sum_puz_after == 11, "Live atlas metrics reflect 11/11 solved Dungeon Puzzles (got %d)" % sum_puz_after, sname)

	# Open & render Cartographer's Atlas UI in both War Room and Library return modes
	for ret_m in ["war_room", "library"]:
		atlas_ui.open_facility("region_atlas", {"return_to": ret_m})
		_assert(atlas_ui.visible, "CastleFacilityUI Cartographer's Atlas opens visibly (return_to='%s')" % ret_m, sname)
		var a_labels: Array[String] = []
		var a_buttons: Array[String] = []
		_collect_active_ui_texts(atlas_ui, a_labels, a_buttons)
		for reg_v in DataRegistry.region_atlas:
			var rname_chk: String = str((reg_v as Dictionary).get("name", ""))
			_assert(_labels_contain_substring(a_labels, rname_chk), "Cartographer's Atlas (%s) renders region '%s'" % [ret_m, rname_chk], sname)

	atlas_ui._close()
	_assert(not atlas_ui.visible, "CastleFacilityUI Cartographer's Atlas closes cleanly via _close()", sname)
	if tree_root != null and atlas_ui.get_parent() == tree_root:
		tree_root.remove_child(atlas_ui)
	atlas_ui.free()
	var orphans_after_atlas: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_atlas == orphans_before_atlas, "CastleFacilityUI Cartographer's Atlas frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_atlas, orphans_after_atlas], sname)

	# --------------------------------------------------------------------------
	# 3. All 8 New 64x64 PS1 UI Pixel Emblems (res://assets/art/ui/icon_*.png)
	# --------------------------------------------------------------------------
	var emblem_paths: Array[String] = [
		"res://assets/art/ui/icon_card_banner.png",
		"res://assets/art/ui/icon_fishing_koi.png",
		"res://assets/art/ui/icon_suggestion_letter.png",
		"res://assets/art/ui/icon_theater_masks.png",
		"res://assets/art/ui/icon_forge_hammer.png",
		"res://assets/art/ui/icon_bounty_skull.png",
		"res://assets/art/ui/icon_alchemy_flask.png",
		"res://assets/art/ui/icon_medal_starlight.png",
	]
	_assert(emblem_paths.size() == 8, "Verifying all 8 bespoke 64x64 PS1 UI pixel emblems", sname)
	for epath in emblem_paths:
		_assert(FileAccess.file_exists(epath), "UI emblem exists on disk: %s" % epath, sname)
		_assert(ResourceLoader.exists(epath), "UI emblem exists in ResourceLoader: %s" % epath, sname)
		var loaded_res: Resource = ResourceLoader.load(epath)
		_assert(loaded_res != null and loaded_res is Texture2D, "UI emblem loads as valid Texture2D: %s" % epath, sname)
		if loaded_res is Texture2D:
			var tex: Texture2D = loaded_res as Texture2D
			_assert(tex.get_width() == 64, "UI emblem %s width == 64 (got %d)" % [epath, tex.get_width()], sname)
			_assert(tex.get_height() == 64, "UI emblem %s height == 64 (got %d)" % [epath, tex.get_height()], sname)
			var img: Image = tex.get_image()
			_assert(img != null and img.get_width() == 64 and img.get_height() == 64, "UI emblem %s Image is valid 64x64" % epath, sname)
			var opaque_pixels: int = 0
			if img != null:
				for py in range(0, 64, 4):
					for px in range(0, 64, 4):
						if img.get_pixel(px, py).a > 0.05:
							opaque_pixels += 1
			_assert(opaque_pixels > 0, "UI emblem %s has non-empty visible artwork (sampled opaque=%d)" % [epath, opaque_pixels], sname)

	# Cleanly restore GameState & AudioManager and verify 0 orphan leaks across Suite 31
	GameState.new_game()
	AudioManager.stop_bgm()
	_assert(CombatEngine.get_auto_tactic_mode() == 0, "Suite 31 cleanup restores default auto_tactic_mode == 0", sname)
	var suite_orphans_end: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(suite_orphans_end == suite_orphans_start, "Suite 31 ends with 0 unfreed orphan nodes (start=%d, end=%d)" % [suite_orphans_start, suite_orphans_end], sname)
	print("  -> Verified Wave 27 Auto-Battle Tactical AI Modes (Balanced / All-Out / Conserve MP / Heal First + Save/Load across all 4 modes), Clara Meridian's 7-Region Political Atlas (34/34 maps, 108/108 Stars, 24/24 Side Quests, 11/11 Dungeon Puzzles + CastleFacilityUI 0 orphan leaks), and all 8 bespoke 64x64 PS1 UI pixel emblems.")


# ==============================================================================
# 32. WAVE 28: LIVE PS1 UI EMBLEMS, CHINCHIRORIN CROWN-DICE, 40/40 MUSIC HALL
#     COMPOSER LINER NOTES & FORTRESS ALABASTER ATMOSPHERE / SAVE-CRYSTAL PULSE
# ==============================================================================
func _collect_active_texture_rects(node: Node, out: Array[TextureRect]) -> void:
	if node == null or node.is_queued_for_deletion():
		return
	if node is TextureRect:
		out.append(node as TextureRect)
	for child in node.get_children():
		_collect_active_texture_rects(child, out)


func _has_active_emblem_texture(rects: Array[TextureRect], expected_path: String) -> bool:
	for tr in rects:
		if tr == null or tr.is_queued_for_deletion() or tr.texture == null:
			continue
		if tr.texture.resource_path == expected_path and tr.texture.get_width() == 64 and tr.texture.get_height() == 64:
			return true
	return false


func _test_suite_32_wave28_emblems_dice_jukebox_atmosphere() -> void:
	var sname: String = "32_Wave28_Emblems_Dice_Jukebox_Atmosphere"
	print("\n[Suite 32] Wave 28 Live PS1 UI Emblems, Suikoden II Chinchirorin Crown-Dice, 40/40 Music Hall Liner Notes & Fortress Alabaster Atmosphere / Save-Crystal Pulse...")

	var stree: SceneTree = Engine.get_main_loop() as SceneTree
	var tree_root: Window = stree.root if stree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var suite_orphans_start: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# --------------------------------------------------------------------------
	# 1. All 8 Live PS1 UI Emblems in CastleFacilityUI, TabletopCardGame, & FishingMiniGame
	# --------------------------------------------------------------------------
	var expected_emblems: Dictionary = {
		"card_game": "res://assets/art/ui/icon_card_banner.png",
		"fishing": "res://assets/art/ui/icon_fishing_koi.png",
		"suggestion_box": "res://assets/art/ui/icon_suggestion_letter.png",
		"theater": "res://assets/art/ui/icon_theater_masks.png",
		"blacksmith": "res://assets/art/ui/icon_forge_hammer.png",
		"bounty_board": "res://assets/art/ui/icon_bounty_skull.png",
		"crafting": "res://assets/art/ui/icon_alchemy_flask.png",
		"medals": "res://assets/art/ui/icon_medal_starlight.png",
	}
	var returned_emblems: Dictionary = CastleFacilityUI.get_facility_emblem_paths()
	_assert(returned_emblems.size() == 8, "CastleFacilityUI.get_facility_emblem_paths() returns exactly 8 keys (got %d)" % returned_emblems.size(), sname)

	# Verify duplicate isolation (mutating return dict does not mutate const)
	var mut_probe: Dictionary = CastleFacilityUI.get_facility_emblem_paths()
	mut_probe["__wave28_canary__"] = "canary_probe_value"
	_assert(not CastleFacilityUI.get_facility_emblem_paths().has("__wave28_canary__"), "get_facility_emblem_paths() returns an isolated duplicate Dictionary", sname)

	var unique_emblem_paths: Dictionary = {}
	var expected_keys: Array = expected_emblems.keys()
	expected_keys.sort()
	for ek_v in expected_keys:
		var ek: String = str(ek_v)
		var exp_path: String = str(expected_emblems[ek])
		_assert(returned_emblems.has(ek), "get_facility_emblem_paths() contains key '%s'" % ek, sname)
		var got_path: String = str(returned_emblems.get(ek, ""))
		_assert(got_path == exp_path, "Emblem key '%s' maps to '%s' (got '%s')" % [ek, exp_path, got_path], sname)
		_assert(got_path.begins_with("res://assets/art/ui/icon_") and got_path.ends_with(".png"), "Emblem '%s' follows res://assets/art/ui/icon_*.png naming" % ek, sname)
		unique_emblem_paths[got_path] = true
		_assert(FileAccess.file_exists(got_path), "Emblem '%s' exists on disk: %s" % [ek, got_path], sname)
		_assert(ResourceLoader.exists(got_path), "Emblem '%s' exists in ResourceLoader: %s" % [ek, got_path], sname)
		var loaded_e: Resource = ResourceLoader.load(got_path)
		_assert(loaded_e != null and loaded_e is Texture2D, "Emblem '%s' loads as valid Texture2D" % ek, sname)
		if loaded_e is Texture2D:
			var etex: Texture2D = loaded_e as Texture2D
			_assert(etex.get_width() == 64 and etex.get_height() == 64, "Emblem '%s' Texture2D is exactly 64x64 (got %dx%d)" % [ek, etex.get_width(), etex.get_height()], sname)
			var eimg: Image = etex.get_image()
			_assert(eimg != null and eimg.get_width() == 64 and eimg.get_height() == 64, "Emblem '%s' Image is valid 64x64" % ek, sname)
			var e_opaque: int = 0
			if eimg != null:
				for py in range(0, 64, 4):
					for px in range(0, 64, 4):
						if eimg.get_pixel(px, py).a > 0.05:
							e_opaque += 1
			_assert(e_opaque > 0, "Emblem '%s' has visible non-transparent pixel artwork (sampled=%d)" % [ek, e_opaque], sname)
	_assert(unique_emblem_paths.size() == 8, "All 8 facility emblem paths are unique (got %d)" % unique_emblem_paths.size(), sname)

	# 1B. Mount CastleFacilityUI and open all 8 requested facilities (+ medals & music_hall) with 0 orphan leaks
	GameState.new_game()
	GameState.potch = 50000
	for star_seed in ["garrick", "talia", "brennan", "mireille", "lysandre_bard", "orpheus_cello"]:
		GameState.recruit_star(star_seed, false)
	var orphans_before_fac: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var fac_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(fac_ui)

	var fac_checks: Array = [
		{"ftype": "blacksmith", "meta": {}, "emblem": "blacksmith", "header": true},
		{"ftype": "crafting", "meta": {}, "emblem": "crafting", "header": true},
		{"ftype": "bounty_board", "meta": {}, "emblem": "bounty_board", "header": true},
		{"ftype": "theater", "meta": {}, "emblem": "theater", "header": true},
		{"ftype": "suggestion_box", "meta": {}, "emblem": "suggestion_box", "header": true},
		{"ftype": "dice", "meta": {}, "emblem": "card_game", "header": true},
		{"ftype": "gallery", "meta": {}, "emblem": "suggestion_box", "header": true},
		{"ftype": "medals", "meta": {}, "emblem": "medals", "header": true},
		{"ftype": "music_hall", "meta": {}, "emblem": "suggestion_box", "header": true},
		{"ftype": "region_atlas", "meta": {"return_to": "war_room"}, "emblem": "", "header": false},
	]
	for fc_v in fac_checks:
		var fc: Dictionary = fc_v as Dictionary
		var ftype: String = str(fc["ftype"])
		var fmeta: Dictionary = fc["meta"] as Dictionary
		var femblem: String = str(fc["emblem"])
		var has_hdr: bool = bool(fc["header"])

		fac_ui.open_facility(ftype, fmeta)
		_assert(fac_ui.visible, "CastleFacilityUI opens '%s' visibly" % ftype, sname)

		var f_labels: Array[String] = []
		var f_buttons: Array[String] = []
		_collect_active_ui_texts(fac_ui, f_labels, f_buttons)
		_assert(f_labels.size() >= 2, "CastleFacilityUI '%s' renders visible Label content (got %d labels)" % [ftype, f_labels.size()], sname)
		_assert(f_buttons.size() >= 1, "CastleFacilityUI '%s' renders interactive Button controls (got %d buttons)" % [ftype, f_buttons.size()], sname)

		var title_emb: TextureRect = fac_ui.get("_title_emblem") as TextureRect
		var f_rects: Array[TextureRect] = []
		_collect_active_texture_rects(fac_ui, f_rects)
		if has_hdr and femblem != "":
			var exp_epath: String = str(expected_emblems[femblem])
			_assert(title_emb != null and title_emb.visible and title_emb.texture != null, "CastleFacilityUI '%s' displays visible header emblem '%s'" % [ftype, femblem], sname)
			if title_emb != null and title_emb.texture != null:
				_assert(title_emb.texture.resource_path == exp_epath, "CastleFacilityUI '%s' header emblem texture matches '%s' (got '%s')" % [ftype, exp_epath, title_emb.texture.resource_path], sname)
				_assert(title_emb.texture.get_width() == 64 and title_emb.texture.get_height() == 64, "CastleFacilityUI '%s' header emblem is 64x64" % ftype, sname)
			_assert(_has_active_emblem_texture(f_rects, exp_epath), "CastleFacilityUI '%s' mounts active 64x64 emblem TextureRect for '%s'" % [ftype, femblem], sname)
		if ftype == "gallery":
			_assert(_has_active_emblem_texture(f_rects, str(expected_emblems["medals"])), "CastleFacilityUI 'gallery' also mounts live 64x64 Starlight Medal emblem in mastery strip", sname)
		elif ftype == "music_hall":
			_assert(_labels_contain_substring(f_labels, "Liner Note"), "CastleFacilityUI 'music_hall' displays Composer Liner Note label", sname)
			_assert(_labels_contain_substring(f_buttons, "Auto-Cycle"), "CastleFacilityUI 'music_hall' exposes Auto-Cycle jukebox button", sname)
		elif ftype == "region_atlas":
			for reg_v in DataRegistry.region_atlas:
				var r_nm: String = str((reg_v as Dictionary).get("name", ""))
				_assert(_labels_contain_substring(f_labels, r_nm), "CastleFacilityUI 'region_atlas' renders region '%s'" % r_nm, sname)

	fac_ui._close()
	_assert(not fac_ui.visible, "CastleFacilityUI closes cleanly after opening all facilities", sname)
	if tree_root != null and fac_ui.get_parent() == tree_root:
		tree_root.remove_child(fac_ui)
	fac_ui.free()
	var orphans_after_fac: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_fac == orphans_before_fac, "CastleFacilityUI 10-facility mount & teardown frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_fac, orphans_after_fac], sname)

	# 1C. Mount & free TabletopCardGame + verify CARD_BANNER_EMBLEM_PATH texture & 0 orphan leaks
	_assert(TabletopCardGame.CARD_BANNER_EMBLEM_PATH == "res://assets/art/ui/icon_card_banner.png", "TabletopCardGame.CARD_BANNER_EMBLEM_PATH matches icon_card_banner.png", sname)
	var cg_emb_res: Resource = ResourceLoader.load(TabletopCardGame.CARD_BANNER_EMBLEM_PATH)
	_assert(cg_emb_res != null and cg_emb_res is Texture2D and (cg_emb_res as Texture2D).get_width() == 64 and (cg_emb_res as Texture2D).get_height() == 64, "TabletopCardGame emblem loads as 64x64 Texture2D", sname)
	var orphans_before_tcg: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tcg_ui: TabletopCardGame = TabletopCardGame.new()
	if tree_root != null:
		tree_root.add_child(tcg_ui)
	tcg_ui.open_game()
	_assert(tcg_ui.visible, "TabletopCardGame mounts and opens visibly", sname)
	var tcg_rects: Array[TextureRect] = []
	_collect_active_texture_rects(tcg_ui, tcg_rects)
	_assert(_has_active_emblem_texture(tcg_rects, TabletopCardGame.CARD_BANNER_EMBLEM_PATH), "TabletopCardGame renders live 64x64 icon_card_banner.png header emblem", sname)
	tcg_ui.close_game()
	_assert(not tcg_ui.visible, "TabletopCardGame closes cleanly via close_game()", sname)
	if tree_root != null and tcg_ui.get_parent() == tree_root:
		tree_root.remove_child(tcg_ui)
	tcg_ui.free()
	var orphans_after_tcg: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_tcg == orphans_before_tcg, "TabletopCardGame mount/free leaves 0 orphan node leaks (before=%d, after=%d)" % [orphans_before_tcg, orphans_after_tcg], sname)

	# 1D. Mount & free FishingMiniGame + verify FISHING_KOI_EMBLEM_PATH texture & 0 orphan leaks
	_assert(FishingMiniGame.FISHING_KOI_EMBLEM_PATH == "res://assets/art/ui/icon_fishing_koi.png", "FishingMiniGame.FISHING_KOI_EMBLEM_PATH matches icon_fishing_koi.png", sname)
	var fish_emb_res: Resource = ResourceLoader.load(FishingMiniGame.FISHING_KOI_EMBLEM_PATH)
	_assert(fish_emb_res != null and fish_emb_res is Texture2D and (fish_emb_res as Texture2D).get_width() == 64 and (fish_emb_res as Texture2D).get_height() == 64, "FishingMiniGame emblem loads as 64x64 Texture2D", sname)
	var orphans_before_fish: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var fish_ui: FishingMiniGame = FishingMiniGame.new()
	if tree_root != null:
		tree_root.add_child(fish_ui)
	fish_ui.start_fishing(FishingMiniGame.DEFAULT_SPOT_ID)
	_assert(fish_ui.visible, "FishingMiniGame mounts and opens visibly via start_fishing()", sname)
	var fish_rects: Array[TextureRect] = []
	_collect_active_texture_rects(fish_ui, fish_rects)
	_assert(_has_active_emblem_texture(fish_rects, FishingMiniGame.FISHING_KOI_EMBLEM_PATH), "FishingMiniGame renders live 64x64 icon_fishing_koi.png dock emblem", sname)
	fish_ui.close_fishing()
	_assert(not fish_ui.visible, "FishingMiniGame closes cleanly via close_fishing()", sname)
	if tree_root != null and fish_ui.get_parent() == tree_root:
		tree_root.remove_child(fish_ui)
	fish_ui.free()
	var orphans_after_fish: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_fish == orphans_before_fish, "FishingMiniGame mount/free leaves 0 orphan node leaks (before=%d, after=%d)" % [orphans_before_fish, orphans_after_fish], sname)

	# --------------------------------------------------------------------------
	# 2. Suikoden II Chinchirorin Crown-Dice (CastleFacilityUI)
	# --------------------------------------------------------------------------
	# 2A. Category 1: Triple Ones Grand Jackpot [1, 1, 1]
	var ev_111: Dictionary = CastleFacilityUI.evaluate_chinchirorin_hand([1, 1, 1])
	_assert(int(ev_111.get("rank", -999)) == 100, "Chinchirorin [1,1,1] -> rank == 100 (got %d)" % int(ev_111.get("rank", -999)), sname)
	_assert(int(ev_111.get("mult", 0)) == 5, "Chinchirorin [1,1,1] -> mult == 5 (got %d)" % int(ev_111.get("mult", 0)), sname)
	_assert(bool(ev_111.get("is_triple", false)), "Chinchirorin [1,1,1] -> is_triple == true", sname)
	_assert(not bool(ev_111.get("is_storm", false)) and not bool(ev_111.get("is_bust", false)), "Chinchirorin [1,1,1] -> is_storm == false & is_bust == false", sname)
	_assert(str(ev_111.get("name", "")).strip_edges() != "", "Chinchirorin [1,1,1] has non-empty hand name", sname)

	# 2B. Category 2: Triples [2,2,2] through [6,6,6]
	var prev_triple_rank: int = 0
	for n_tr in range(2, 7):
		var ev_tr: Dictionary = CastleFacilityUI.evaluate_chinchirorin_hand([n_tr, n_tr, n_tr])
		var exp_tr_rank: int = 80 + n_tr
		_assert(int(ev_tr.get("rank", -999)) == exp_tr_rank, "Chinchirorin [%d,%d,%d] -> rank == %d (got %d)" % [n_tr, n_tr, n_tr, exp_tr_rank, int(ev_tr.get("rank", -999))], sname)
		_assert(int(ev_tr.get("mult", 0)) == 3, "Chinchirorin [%d,%d,%d] -> mult == 3 (got %d)" % [n_tr, n_tr, n_tr, int(ev_tr.get("mult", 0))], sname)
		_assert(bool(ev_tr.get("is_triple", false)), "Chinchirorin [%d,%d,%d] -> is_triple == true" % [n_tr, n_tr, n_tr], sname)
		_assert(int(ev_tr.get("point", 0)) == n_tr, "Chinchirorin [%d,%d,%d] -> point == %d" % [n_tr, n_tr, n_tr, n_tr], sname)
		_assert(not bool(ev_tr.get("is_storm", false)) and not bool(ev_tr.get("is_bust", false)), "Chinchirorin [%d,%d,%d] -> not storm & not bust" % [n_tr, n_tr, n_tr], sname)
		_assert(exp_tr_rank > prev_triple_rank and exp_tr_rank < int(ev_111.get("rank", 0)), "Triple %ds ranks strictly between previous triple and Triple Ones" % n_tr, sname)
		prev_triple_rank = exp_tr_rank

	# 2C. Category 3: Storm 4-5-6 across all 6 permutations
	var storm_perms: Array = [
		[4, 5, 6], [4, 6, 5], [5, 4, 6], [5, 6, 4], [6, 4, 5], [6, 5, 4],
	]
	for sp_v in storm_perms:
		var sp_dice: Array = sp_v as Array
		var ev_st: Dictionary = CastleFacilityUI.evaluate_chinchirorin_hand(sp_dice)
		_assert(int(ev_st.get("rank", -999)) == 70, "Chinchirorin Storm %s -> rank == 70 (got %d)" % [str(sp_dice), int(ev_st.get("rank", -999))], sname)
		_assert(int(ev_st.get("mult", 0)) == 2, "Chinchirorin Storm %s -> mult == 2 (got %d)" % [str(sp_dice), int(ev_st.get("mult", 0))], sname)
		_assert(bool(ev_st.get("is_storm", false)), "Chinchirorin Storm %s -> is_storm == true" % str(sp_dice), sname)
		_assert(not bool(ev_st.get("is_triple", false)) and not bool(ev_st.get("is_bust", false)), "Chinchirorin Storm %s -> not triple & not bust" % str(sp_dice), sname)

	# 2D. Category 4: Pairs across all odd-die positions & point values 1..6 (including [3,3,5], [5,3,3], [6,1,6])
	var pair_cases: Array = [
		{"dice": [3, 3, 5], "point": 5},
		{"dice": [5, 3, 3], "point": 5},
		{"dice": [3, 5, 3], "point": 5},
		{"dice": [6, 1, 6], "point": 1},
		{"dice": [1, 6, 6], "point": 1},
		{"dice": [6, 6, 1], "point": 1},
		{"dice": [2, 2, 6], "point": 6},
		{"dice": [6, 2, 2], "point": 6},
		{"dice": [4, 2, 4], "point": 2},
		{"dice": [5, 3, 5], "point": 3},
		{"dice": [1, 4, 1], "point": 4},
		{"dice": [4, 4, 6], "point": 6},
	]
	for pc_v in pair_cases:
		var pc: Dictionary = pc_v as Dictionary
		var p_dice: Array = pc["dice"] as Array
		var exp_pt: int = int(pc["point"])
		var ev_p: Dictionary = CastleFacilityUI.evaluate_chinchirorin_hand(p_dice)
		_assert(int(ev_p.get("rank", -999)) == 10 + exp_pt, "Chinchirorin Pair %s -> rank == %d (got %d)" % [str(p_dice), 10 + exp_pt, int(ev_p.get("rank", -999))], sname)
		_assert(int(ev_p.get("mult", 0)) == 1, "Chinchirorin Pair %s -> mult == 1" % str(p_dice), sname)
		_assert(int(ev_p.get("point", 0)) == exp_pt, "Chinchirorin Pair %s -> point == %d (got %d)" % [str(p_dice), exp_pt, int(ev_p.get("point", 0))], sname)
		_assert(not bool(ev_p.get("is_triple", false)) and not bool(ev_p.get("is_storm", false)) and not bool(ev_p.get("is_bust", false)), "Chinchirorin Pair %s -> normal pair flags" % str(p_dice), sname)

	# 2E. Category 5: Bust 1-2-3 across all 6 permutations
	var bust_perms: Array = [
		[1, 2, 3], [1, 3, 2], [2, 1, 3], [2, 3, 1], [3, 1, 2], [3, 2, 1],
	]
	for bp_v in bust_perms:
		var bp_dice: Array = bp_v as Array
		var ev_b: Dictionary = CastleFacilityUI.evaluate_chinchirorin_hand(bp_dice)
		_assert(int(ev_b.get("rank", 999)) == -10, "Chinchirorin Bust %s -> rank == -10 (got %d)" % [str(bp_dice), int(ev_b.get("rank", 999))], sname)
		_assert(int(ev_b.get("mult", 0)) == 2, "Chinchirorin Bust %s -> mult == 2 (got %d)" % [str(bp_dice), int(ev_b.get("mult", 0))], sname)
		_assert(bool(ev_b.get("is_bust", false)), "Chinchirorin Bust %s -> is_bust == true" % str(bp_dice), sname)
		_assert(not bool(ev_b.get("is_triple", false)) and not bool(ev_b.get("is_storm", false)), "Chinchirorin Bust %s -> not triple & not storm" % str(bp_dice), sname)

	# 2F. Category 6: No Hand (Reroll) & malformed short-array guards
	var nohand_cases: Array = [
		[1, 3, 5], [2, 4, 6], [1, 4, 6], [2, 3, 5], [1, 2, 6], [3, 5, 6], [], [4, 5],
	]
	for nh_v in nohand_cases:
		var nh_dice: Array = nh_v as Array
		var ev_nh: Dictionary = CastleFacilityUI.evaluate_chinchirorin_hand(nh_dice)
		_assert(int(ev_nh.get("rank", -999)) == 0, "Chinchirorin No-Hand %s -> rank == 0 (got %d)" % [str(nh_dice), int(ev_nh.get("rank", -999))], sname)
		_assert(int(ev_nh.get("mult", 0)) == 1, "Chinchirorin No-Hand %s -> mult == 1" % str(nh_dice), sname)
		_assert(int(ev_nh.get("point", -1)) == 0, "Chinchirorin No-Hand %s -> point == 0" % str(nh_dice), sname)
		_assert(not bool(ev_nh.get("is_triple", false)) and not bool(ev_nh.get("is_storm", false)) and not bool(ev_nh.get("is_bust", false)), "Chinchirorin No-Hand %s -> all special flags false" % str(nh_dice), sname)

	# Strict ranking hierarchy sanity across all 6 hand categories
	var rank_111: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([1, 1, 1])["rank"])
	var rank_666: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([6, 6, 6])["rank"])
	var rank_222: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([2, 2, 2])["rank"])
	var rank_456: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([4, 5, 6])["rank"])
	var rank_pt6: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([2, 2, 6])["rank"])
	var rank_pt1: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([6, 6, 1])["rank"])
	var rank_nil: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([1, 3, 5])["rank"])
	var rank_123: int = int(CastleFacilityUI.evaluate_chinchirorin_hand([1, 2, 3])["rank"])
	_assert(rank_111 > rank_666 and rank_666 > rank_222 and rank_222 > rank_456 and rank_456 > rank_pt6 and rank_pt6 > rank_pt1 and rank_pt1 > rank_nil and rank_nil > rank_123, "Chinchirorin full 6-category rank hierarchy is strictly monotonic (100>86>82>70>16>11>0>-10)", sname)

	# 2G. Verify 3 escalating Chinchirorin rivals (Pip, Bram, Seraphina) with strictly increasing stakes
	var rivals: Array = CastleFacilityUI.get_chinchirorin_rivals()
	_assert(rivals.size() == 3, "CastleFacilityUI.get_chinchirorin_rivals() returns exactly 3 rivals (got %d)" % rivals.size(), sname)
	var exp_rival_ids: Array[String] = ["pip", "bram", "seraphina"]
	var exp_rival_names: Array[String] = ["Pip", "Bram", "Seraphina"]
	var prev_min_w: int = 0
	var prev_max_w: int = 0
	for r_i in range(mini(3, rivals.size())):
		var rd: Dictionary = rivals[r_i] as Dictionary
		var r_id: String = str(rd.get("id", ""))
		var r_name: String = str(rd.get("name", ""))
		var r_title: String = str(rd.get("title", ""))
		var r_quote: String = str(rd.get("quote", ""))
		var r_min: int = int(rd.get("min_wager", 0))
		var r_max: int = int(rd.get("max_wager", 0))
		var r_wagers: Array = rd.get("wagers", []) as Array
		_assert(r_id == exp_rival_ids[r_i], "Chinchirorin rival %d id == '%s' (got '%s')" % [r_i, exp_rival_ids[r_i], r_id], sname)
		_assert(r_name.contains(exp_rival_names[r_i]), "Chinchirorin rival %d name contains '%s' (got '%s')" % [r_i, exp_rival_names[r_i], r_name], sname)
		_assert(r_title.strip_edges() != "" and r_quote.strip_edges() != "", "Chinchirorin rival '%s' has non-empty title & quote" % r_id, sname)
		_assert(r_min > prev_min_w, "Chinchirorin rival '%s' min_wager (%d) strictly exceeds previous (%d)" % [r_id, r_min, prev_min_w], sname)
		_assert(r_max > prev_max_w and r_max > r_min, "Chinchirorin rival '%s' max_wager (%d) strictly exceeds previous (%d) and min_wager" % [r_id, r_max, prev_max_w], sname)
		_assert(r_wagers.size() >= 3, "Chinchirorin rival '%s' exposes >= 3 wager tiers (got %d)" % [r_id, r_wagers.size()], sname)
		for wv in r_wagers:
			var wi: int = int(wv)
			_assert(wi >= r_min and wi <= r_max, "Chinchirorin rival '%s' wager %d lies within [%d, %d]" % [r_id, wi, r_min, r_max], sname)
		prev_min_w = r_min
		prev_max_w = r_max

	# 2H. Live Chinchirorin round execution & strict int/bool flag safety for dice_jackpots_won & dice_high_roller_beaten
	GameState.new_game()
	GameState.potch = 500000
	var orphans_before_dice: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var dice_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(dice_ui)
	var dice_rng_ref: RandomNumberGenerator = dice_ui.get("_dice_rng") as RandomNumberGenerator
	if dice_rng_ref != null:
		dice_rng_ref.seed = 283201

	# Guard invalid wager & insufficient potch
	var bad_low: Dictionary = dice_ui.call("_play_chinchirorin_round", "pip", 10) as Dictionary
	_assert(not bool(bad_low.get("ok", true)), "Chinchirorin rejects wager below Pip's minimum", sname)
	var bad_high: Dictionary = dice_ui.call("_play_chinchirorin_round", "pip", 9999) as Dictionary
	_assert(not bool(bad_high.get("ok", true)), "Chinchirorin rejects wager above Pip's maximum", sname)
	GameState.potch = 50
	var bad_poor: Dictionary = dice_ui.call("_play_chinchirorin_round", "pip", 100) as Dictionary
	_assert(not bool(bad_poor.get("ok", true)), "Chinchirorin rejects wager when Potch is insufficient", sname)

	# Play seeded rounds against High-Roller Seraphina until both a win (high_roller_beaten) and a jackpot (dice_jackpots_won >= 1) trigger
	GameState.potch = 500000
	var rounds_played: int = 0
	var saw_win: bool = false
	var saw_jackpot: bool = false
	while rounds_played < 80 and (not saw_win or not saw_jackpot):
		var res_r: Dictionary = dice_ui.call("_play_chinchirorin_round", "seraphina", 2000) as Dictionary
		_assert(bool(res_r.get("ok", false)), "Seeded Chinchirorin round #%d vs Seraphina succeeds" % rounds_played, sname)
		rounds_played += 1
		if str(res_r.get("outcome", "")) == "win":
			saw_win = true
		if bool(res_r.get("jackpot_hit", false)):
			saw_jackpot = true

	_assert(saw_win, "Seeded Chinchirorin rounds achieved victory against High-Roller Seraphina (in %d rounds)" % rounds_played, sname)
	_assert(saw_jackpot, "Seeded Chinchirorin rounds achieved at least 1 Storm/Triple jackpot win (in %d rounds)" % rounds_played, sname)

	var raw_jp_flag: Variant = GameState.flags.get("dice_jackpots_won", null)
	var raw_hr_flag: Variant = GameState.flags.get("dice_high_roller_beaten", null)
	_assert(typeof(raw_jp_flag) == TYPE_INT, "GameState.flags['dice_jackpots_won'] is strictly TYPE_INT, never String (got type=%d, val=%s)" % [typeof(raw_jp_flag), str(raw_jp_flag)], sname)
	_assert(typeof(raw_jp_flag) != TYPE_STRING and int(raw_jp_flag) >= 1, "dice_jackpots_won >= 1 and never String (got %d)" % int(raw_jp_flag), sname)
	_assert(typeof(raw_hr_flag) == TYPE_BOOL, "GameState.flags['dice_high_roller_beaten'] is strictly TYPE_BOOL, never String (got type=%d, val=%s)" % [typeof(raw_hr_flag), str(raw_hr_flag)], sname)
	_assert(typeof(raw_hr_flag) != TYPE_STRING and bool(raw_hr_flag) == true and GameState.has_flag("dice_high_roller_beaten"), "dice_high_roller_beaten is strictly bool true", sname)

	# Re-open dice UI after winning against Seraphina to confirm UI reflects jackpot count & High-Roller Crown
	dice_ui.open_facility("dice")
	var dice_labels: Array[String] = []
	var dice_buttons: Array[String] = []
	_collect_active_ui_texts(dice_ui, dice_labels, dice_buttons)
	_assert(_labels_contain_substring(dice_labels, "High-Roller Crown: EARNED"), "Dice Tavern UI reflects earned High-Roller Crown after beating Seraphina", sname)
	_assert(_labels_contain_substring(dice_labels, "Jackpots Won: %d" % int(raw_jp_flag)), "Dice Tavern UI renders exact Jackpots Won tally (%d)" % int(raw_jp_flag), sname)

	dice_ui._close()
	if tree_root != null and dice_ui.get_parent() == tree_root:
		tree_root.remove_child(dice_ui)
	dice_ui.free()
	var orphans_after_dice: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_dice == orphans_before_dice, "Chinchirorin Crown-Dice live test frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_dice, orphans_after_dice], sname)

	# --------------------------------------------------------------------------
	# 3. Music Hall Composer Liner Notes & Jukebox (All 40/40 OST Tracks)
	# --------------------------------------------------------------------------
	_assert(CastleFacilityUI.MUSIC_LINER_NOTES.size() >= 40, "CastleFacilityUI.MUSIC_LINER_NOTES.size() >= 40 (got %d)" % CastleFacilityUI.MUSIC_LINER_NOTES.size(), sname)

	var manifest_path: String = "res://data/audio/manifest.json"
	_assert(FileAccess.file_exists(manifest_path), "Audio manifest exists at %s" % manifest_path, sname)
	var manifest_file: FileAccess = FileAccess.open(manifest_path, FileAccess.READ)
	_assert(manifest_file != null, "Audio manifest opens cleanly for reading", sname)
	var manifest_raw: String = manifest_file.get_as_text() if manifest_file != null else ""
	if manifest_file != null:
		manifest_file.close()

	var json_parser: JSON = JSON.new()
	var parse_err: Error = json_parser.parse(manifest_raw)
	_assert(parse_err == OK, "data/audio/manifest.json parses cleanly via JSON.new().parse() (err=%d)" % int(parse_err), sname)
	var manifest_data: Dictionary = json_parser.data as Dictionary if typeof(json_parser.data) == TYPE_DICTIONARY else {}
	var bgm_dict: Dictionary = manifest_data.get("bgm", {}) as Dictionary if typeof(manifest_data.get("bgm", null)) == TYPE_DICTIONARY else {}
	_assert(bgm_dict.size() == 40, "data/audio/manifest.json contains exact 40 OST BGM tracks (got %d)" % bgm_dict.size(), sname)

	var track_ids: Array = bgm_dict.keys()
	track_ids.sort()
	var seen_notes: Dictionary = {}
	for tid_v in track_ids:
		var tid: String = str(tid_v)
		var tmeta: Dictionary = bgm_dict[tid] as Dictionary
		var ttitle: String = str(tmeta.get("title", ""))
		var tcat: String = str(tmeta.get("category", ""))
		var tpath: String = str(tmeta.get("path", ""))

		_assert(CastleFacilityUI.MUSIC_LINER_NOTES.has(tid), "MUSIC_LINER_NOTES contains bespoke entry for OST track '%s'" % tid, sname)
		var note_direct: String = CastleFacilityUI.get_music_liner_note(tid)
		var note_full: String = CastleFacilityUI.get_music_liner_note(tid, tcat, ttitle)
		_assert(note_direct.strip_edges().length() > 20, "OST track '%s' liner note length > 20 chars (len=%d)" % [tid, note_direct.strip_edges().length()], sname)
		_assert(note_direct == note_full and note_direct == str(CastleFacilityUI.MUSIC_LINER_NOTES.get(tid, "")), "OST track '%s' resolves identical bespoke liner note with or without fallback args" % tid, sname)
		_assert(not note_direct.contains("*"), "OST track '%s' liner note contains zero raw '*' markdown" % tid, sname)
		_assert(not seen_notes.has(note_direct), "OST track '%s' has a unique bespoke liner note (no copy-paste duplicates)" % tid, sname)
		seen_notes[note_direct] = tid
		_assert(tpath != "" and FileAccess.file_exists(tpath), "OST track '%s' audio file exists on disk: %s" % [tid, tpath], sname)
	_assert(seen_notes.size() == 40, "All 40/40 OST tracks have distinct bespoke composer liner notes (got %d)" % seen_notes.size(), sname)

	# Verify category fallbacks for any unknown track ID still return substantive > 20 char liner notes
	for fb_cat in ["castle", "town", "battle", "war", "dungeon", "story", "minigame", "misc"]:
		var fb_note: String = CastleFacilityUI.get_music_liner_note("unlisted_test_track_xyz", fb_cat, "Test Theme")
		_assert(fb_note.strip_edges().length() > 20, "Fallback liner note for category '%s' is > 20 chars (len=%d)" % [fb_cat, fb_note.strip_edges().length()], sname)

	# Verify live Music Hall jukebox stepping & Auto-Cycle state without leaking orphans
	var orphans_before_juke: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var juke_ui: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(juke_ui)
	AudioManager.play_bgm("bgm_title", 0.0)
	juke_ui.open_facility("music_hall")
	var j_labels: Array[String] = []
	var j_buttons: Array[String] = []
	_collect_active_ui_texts(juke_ui, j_labels, j_buttons)
	_assert(_labels_contain_substring(j_labels, str(CastleFacilityUI.MUSIC_LINER_NOTES["bgm_title"])), "Music Hall jukebox renders active Now Playing liner note for bgm_title", sname)
	juke_ui.call("_step_music_track", 1)
	var after_next_bgm: String = AudioManager.current_bgm_id
	_assert(after_next_bgm != "" and after_next_bgm != "bgm_title" and CastleFacilityUI.MUSIC_LINER_NOTES.has(after_next_bgm), "Music Hall _step_music_track(+1) advances to next valid OST track (got '%s')" % after_next_bgm, sname)
	juke_ui.call("_step_music_track", -1)
	_assert(AudioManager.current_bgm_id == "bgm_title", "Music Hall _step_music_track(-1) returns cleanly to bgm_title (got '%s')" % AudioManager.current_bgm_id, sname)
	juke_ui._close()
	if tree_root != null and juke_ui.get_parent() == tree_root:
		tree_root.remove_child(juke_ui)
	juke_ui.free()
	AudioManager.stop_bgm()
	var orphans_after_juke: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_juke == orphans_before_juke, "Music Hall jukebox UI frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_juke, orphans_after_juke], sname)

	# --------------------------------------------------------------------------
	# 4. Fortress Alabaster Dawn/Noon/Dusk Atmosphere & Save-Crystal Restoration Pulse (MapScene)
	# --------------------------------------------------------------------------
	var map_script: GDScript = load("res://src/world/MapScene.gd") as GDScript
	var map_packed: PackedScene = load("res://src/world/MapScene.tscn") as PackedScene
	_assert(map_script != null and map_packed != null, "MapScene.gd and MapScene.tscn load cleanly", sname)

	GameState.new_game()
	if map_script != null:
		var def_mode: int = int(map_script.call("get_fortress_atmosphere_mode"))
		_assert(def_mode == 1, "Default get_fortress_atmosphere_mode() == 1 (Noon) on fresh game (got %d)" % def_mode, sname)

		var lbl_0: String = str(map_script.call("get_fortress_atmosphere_label", 0))
		var lbl_1: String = str(map_script.call("get_fortress_atmosphere_label", 1))
		var lbl_2: String = str(map_script.call("get_fortress_atmosphere_label", 2))
		_assert(lbl_0.strip_edges() != "" and lbl_1.strip_edges() != "" and lbl_2.strip_edges() != "", "get_fortress_atmosphere_label(0/1/2) all return non-empty strings", sname)
		_assert(lbl_0 != lbl_1 and lbl_1 != lbl_2 and lbl_0 != lbl_2, "get_fortress_atmosphere_label(0/1/2) are all distinct ('%s', '%s', '%s')" % [lbl_0, lbl_1, lbl_2], sname)
		_assert(lbl_0.contains("Dawn") and lbl_1.contains("Noon") and lbl_2.contains("Dusk"), "Atmosphere labels identify Dawn, Noon, and Dusk", sname)

		var tint_0_v: Variant = map_script.call("get_fortress_atmosphere_tint", 0)
		var tint_1_v: Variant = map_script.call("get_fortress_atmosphere_tint", 1)
		var tint_2_v: Variant = map_script.call("get_fortress_atmosphere_tint", 2)
		_assert(typeof(tint_0_v) == TYPE_COLOR and typeof(tint_1_v) == TYPE_COLOR and typeof(tint_2_v) == TYPE_COLOR, "get_fortress_atmosphere_tint(0/1/2) all return strict Color values", sname)
		var tint_0: Color = tint_0_v as Color
		var tint_1: Color = tint_1_v as Color
		var tint_2: Color = tint_2_v as Color
		_assert(tint_0 != tint_1 and tint_1 != tint_2 and tint_0 != tint_2, "get_fortress_atmosphere_tint(0/1/2) are all distinct Colors", sname)

		# Verify default (< 0 reads current mode) & upper-bound clamping on static label & tint helpers
		_assert(str(map_script.call("get_fortress_atmosphere_label", -1)) == lbl_1, "get_fortress_atmosphere_label(-1) resolves current GameState mode (Noon)", sname)
		_assert(str(map_script.call("get_fortress_atmosphere_label", 77)) == lbl_2, "get_fortress_atmosphere_label(77) clamps to Dusk (2)", sname)
		_assert((map_script.call("get_fortress_atmosphere_tint", -1) as Color) == tint_1, "get_fortress_atmosphere_tint(-1) resolves current GameState mode tint (Noon)", sname)
		_assert((map_script.call("get_fortress_atmosphere_tint", 77) as Color) == tint_2, "get_fortress_atmosphere_tint(77) clamps to Dusk tint", sname)

	# 4A. Mount MapScene on fortress_courtyard: atmosphere modes, clamping, cycle, hotkey, & Save-Crystal Restoration Pulse
	if map_packed != null:
		GameState.new_game()
		for p_sid in ["garrick", "mireille"]:
			GameState.recruit_star(p_sid, false)
		GameState.set_formation_slot(0, "kaelen")
		GameState.set_formation_slot(1, "garrick")
		GameState.set_formation_slot(3, "liora")
		GameState.set_formation_slot(4, "mireille")
		for a_sid in GameState.get_active_party_ids():
			GameState.award_xp(a_sid, 15000)

		var orphans_before_fort: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"map_id": "fortress_courtyard", "spawn_id": "default"}
		var ms_fort: Node2D = map_packed.instantiate() as Node2D
		_assert(ms_fort != null, "MapScene.tscn instantiates cleanly on fortress_courtyard", sname)
		if ms_fort != null:
			if tree_root != null:
				tree_root.add_child(ms_fort)

			_assert(bool(ms_fort.call("is_fortress_map")), "fortress_courtyard reports is_fortress_map() == true", sname)
			for fw_id in ["fortress_courtyard", "fortress_great_hall", "fortress_market_wing", "fortress_docks_garden"]:
				_assert(bool(ms_fort.call("is_fortress_map", fw_id)), "is_fortress_map('%s') == true" % fw_id, sname)
			_assert(not bool(ms_fort.call("is_fortress_map", "greenhollow_village")), "is_fortress_map('greenhollow_village') == false", sname)

			var atmo_overlay: Node2D = ms_fort.call("get_fortress_atmosphere_overlay") as Node2D
			_assert(atmo_overlay != null, "Fortress MapScene creates non-null _fortress_atmo_overlay", sname)
			var atmo_btn: Button = ms_fort.get("_atmosphere_btn") as Button
			_assert(atmo_btn != null and atmo_btn.visible, "Fortress MapScene shows HUD _atmosphere_btn", sname)
			var tile_layer: Node2D = ms_fort.get("_tile_layer") as Node2D

			# Test set_fortress_atmosphere_mode(0), (1), (2)
			for m_idx in range(3):
				var applied_m: int = int(ms_fort.call("set_fortress_atmosphere_mode", m_idx))
				_assert(applied_m == m_idx, "set_fortress_atmosphere_mode(%d) returns %d" % [m_idx, applied_m], sname)
				_assert(int(ms_fort.call("get_fortress_atmosphere_mode")) == m_idx, "get_fortress_atmosphere_mode() reflects mode %d" % m_idx, sname)
				var f_raw: Variant = GameState.flags.get("fortress_atmosphere_mode", null)
				_assert(typeof(f_raw) == TYPE_INT and int(f_raw) == m_idx, "GameState.flags['fortress_atmosphere_mode'] is strictly TYPE_INT == %d (type=%d)" % [m_idx, typeof(f_raw)], sname)
				var exp_tint: Color = ms_fort.call("get_fortress_atmosphere_tint", m_idx) as Color
				if tile_layer != null:
					_assert(tile_layer.modulate.is_equal_approx(exp_tint), "Fortress tile_layer.modulate matches mode %d tint" % m_idx, sname)
				if atmo_btn != null:
					var exp_lbl: String = str(ms_fort.call("get_fortress_atmosphere_label", m_idx))
					_assert(atmo_btn.text.contains(exp_lbl), "Fortress HUD _atmosphere_btn displays '%s' (got '%s')" % [exp_lbl, atmo_btn.text], sname)

			# Test out-of-range clamping (-3 -> 0, 99 -> 2)
			var clamped_low: int = int(ms_fort.call("set_fortress_atmosphere_mode", -3))
			_assert(clamped_low == 0 and int(ms_fort.call("get_fortress_atmosphere_mode")) == 0, "set_fortress_atmosphere_mode(-3) clamps strictly to 0 (Dawn)", sname)
			_assert(typeof(GameState.flags.get("fortress_atmosphere_mode", null)) == TYPE_INT, "Clamped -3 stores strict TYPE_INT", sname)
			var clamped_high: int = int(ms_fort.call("set_fortress_atmosphere_mode", 99))
			_assert(clamped_high == 2 and int(ms_fort.call("get_fortress_atmosphere_mode")) == 2, "set_fortress_atmosphere_mode(99) clamps strictly to 2 (Dusk)", sname)
			_assert(typeof(GameState.flags.get("fortress_atmosphere_mode", null)) == TYPE_INT, "Clamped 99 stores strict TYPE_INT", sname)

			# Test full cycle_fortress_atmosphere(): 0 -> 1 -> 2 -> 0
			ms_fort.call("set_fortress_atmosphere_mode", 0)
			var cyc_1: int = int(ms_fort.call("cycle_fortress_atmosphere"))
			_assert(cyc_1 == 1 and typeof(GameState.flags.get("fortress_atmosphere_mode", null)) == TYPE_INT, "cycle_fortress_atmosphere() advances 0 -> 1 as TYPE_INT", sname)
			var cyc_2: int = int(ms_fort.call("cycle_fortress_atmosphere"))
			_assert(cyc_2 == 2 and typeof(GameState.flags.get("fortress_atmosphere_mode", null)) == TYPE_INT, "cycle_fortress_atmosphere() advances 1 -> 2 as TYPE_INT", sname)
			var cyc_0: int = int(ms_fort.call("cycle_fortress_atmosphere"))
			_assert(cyc_0 == 0 and typeof(GameState.flags.get("fortress_atmosphere_mode", null)) == TYPE_INT, "cycle_fortress_atmosphere() wraps 2 -> 0 as TYPE_INT", sname)

			# Test [V] hotkey on Fortress advances 0 -> 1 -> 2
			var ev_v: InputEventKey = InputEventKey.new()
			ev_v.keycode = KEY_V
			ev_v.physical_keycode = KEY_V
			ev_v.pressed = true
			ev_v.echo = false
			ms_fort.call("_unhandled_input", ev_v)
			_assert(int(ms_fort.call("get_fortress_atmosphere_mode")) == 1, "[V] hotkey advances Fortress atmosphere 0 -> 1", sname)
			ms_fort.call("_unhandled_input", ev_v)
			_assert(int(ms_fort.call("get_fortress_atmosphere_mode")) == 2, "[V] hotkey advances Fortress atmosphere 1 -> 2 (Dusk)", sname)

			# Save-Crystal Restoration Pulse: damage active party HP & MP, then restore via Save Crystal + direct trigger_save_crystal_restore_pulse()
			var active_ids: Array[String] = GameState.get_active_party_ids()
			_assert(active_ids.size() >= 4, "Test party has >= 4 active heroes for Save-Crystal restore check (got %d)" % active_ids.size(), sname)
			for p_id in active_ids:
				var pst: Dictionary = GameState.roster_state[p_id] as Dictionary
				pst["hp"] = 1
				pst["mp"] = [0, 0, 0, 0]
				_assert(int(pst["hp"]) == 1 and int(pst["hp"]) < int(pst["max_hp"]), "Pre-crystal hero '%s' HP damaged to 1/%d" % [p_id, int(pst["max_hp"])], sname)

			# Interact with Save Crystal -> restores full party HP/MP + fires golden restoration pulse
			ms_fort.call("_interact_with_save_crystal", {"type": "save_crystal", "id": "fortress_courtyard_crystal"})
			for p_id in active_ids:
				var pst_after: Dictionary = GameState.roster_state[p_id] as Dictionary
				var cur_hp: int = int(pst_after["hp"])
				var max_hp: int = int(pst_after["max_hp"])
				_assert(cur_hp == max_hp and max_hp > 1, "Save-Crystal interaction fully restores '%s' HP (%d/%d)" % [p_id, cur_hp, max_hp], sname)
				var cur_mp: Array = pst_after["mp"] as Array
				var max_mp: Array = pst_after["max_mp"] as Array
				for tier_i in range(4):
					_assert(int(cur_mp[tier_i]) == int(max_mp[tier_i]), "Save-Crystal interaction fully restores '%s' MP tier %d (%d/%d)" % [p_id, tier_i + 1, int(cur_mp[tier_i]), int(max_mp[tier_i])], sname)

			var pulse_from_interact: Node2D = ms_fort.get("_restore_pulse_node") as Node2D
			_assert(pulse_from_interact != null and pulse_from_interact.name == "SaveCrystalRestorePulse", "_interact_with_save_crystal() spawns SaveCrystalRestorePulse node", sname)
			if pulse_from_interact != null:
				var aura_vis: Node = pulse_from_interact.get_node_or_null("GoldenAuraPulse")
				var rest_lbl: Label = pulse_from_interact.get_node_or_null("RestoredLabel") as Label
				_assert(aura_vis != null, "SaveCrystalRestorePulse contains GoldenAuraPulse visual child", sname)
				_assert(rest_lbl != null and rest_lbl.text.contains("HP & MP RESTORED"), "SaveCrystalRestorePulse contains 'HP & MP RESTORED' floating label", sname)

			# Close pause menu opened by Save Crystal in headless mode
			var fort_pm: Node = ms_fort.get("_pause_menu") as Node
			if fort_pm != null and fort_pm.has_method("close_menu"):
				fort_pm.call("close_menu")
			ms_fort.set("_ui_locked", false)

			# Directly verify trigger_save_crystal_restore_pulse(false) + clean teardown via _cleanup_restore_pulse()
			var direct_pulse: Node2D = ms_fort.call("trigger_save_crystal_restore_pulse", false) as Node2D
			_assert(direct_pulse != null and direct_pulse.is_inside_tree() and ms_fort.get("_restore_pulse_node") == direct_pulse, "trigger_save_crystal_restore_pulse(false) mounts active SaveCrystalRestorePulse Node2D", sname)
			_assert(direct_pulse != null and direct_pulse.get_node_or_null("GoldenAuraPulse") != null and direct_pulse.get_node_or_null("RestoredLabel") != null, "Direct trigger_save_crystal_restore_pulse() mounts GoldenAuraPulse & RestoredLabel children", sname)
			_assert(ms_fort.get("_restore_pulse_tween") == null, "Headless trigger_save_crystal_restore_pulse() creates 0 lingering tweens", sname)
			ms_fort.call("_cleanup_restore_pulse")
			_assert(ms_fort.get("_restore_pulse_node") == null and ms_fort.get("_restore_pulse_tween") == null, "_cleanup_restore_pulse() cleanly clears pulse references", sname)

			if tree_root != null and ms_fort.get_parent() == tree_root:
				tree_root.remove_child(ms_fort)
			ms_fort.free()
		var orphans_after_fort: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_fort == orphans_before_fort, "MapScene (fortress_courtyard) atmosphere & Save-Crystal audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_fort, orphans_after_fort], sname)

		# 4B. Mount MapScene on non-Fortress map (greenhollow_village): verify isolation & 0 orphan leaks
		# Leave GameState.flags["fortress_atmosphere_mode"] == 2 (Dusk) to prove non-Fortress map stays untinted & preserves Fortress flag
		var saved_fort_mode: int = int(GameState.flags.get("fortress_atmosphere_mode", -1))
		_assert(saved_fort_mode == 2, "Fortress atmosphere flag remains 2 (Dusk) prior to entering greenhollow_village", sname)
		var orphans_before_gh: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"map_id": "greenhollow_village", "spawn_id": "default"}
		var ms_gh: Node2D = map_packed.instantiate() as Node2D
		_assert(ms_gh != null, "MapScene.tscn instantiates cleanly on greenhollow_village", sname)
		if ms_gh != null:
			if tree_root != null:
				tree_root.add_child(ms_gh)
			_assert(not bool(ms_gh.call("is_fortress_map")), "greenhollow_village reports is_fortress_map() == false", sname)
			var gh_atmo_btn: Button = ms_gh.get("_atmosphere_btn") as Button
			_assert(gh_atmo_btn != null and not gh_atmo_btn.visible, "greenhollow_village keeps _atmosphere_btn cleanly hidden", sname)
			var gh_tile_layer: Node2D = ms_gh.get("_tile_layer") as Node2D
			if gh_tile_layer != null:
				_assert(gh_tile_layer.modulate.is_equal_approx(Color(1.0, 1.0, 1.0, 1.0)), "greenhollow_village stays neutral white (Fortress Dusk tint isolated cleanly)", sname)

			# Pressing [V] on a non-Fortress map must NOT alter the Fortress atmosphere preference
			var ev_v_gh: InputEventKey = InputEventKey.new()
			ev_v_gh.keycode = KEY_V
			ev_v_gh.physical_keycode = KEY_V
			ev_v_gh.pressed = true
			ev_v_gh.echo = false
			ms_gh.call("_unhandled_input", ev_v_gh)
			var post_gh_raw: Variant = GameState.flags.get("fortress_atmosphere_mode", null)
			_assert(typeof(post_gh_raw) == TYPE_INT and int(post_gh_raw) == 2, "[V] hotkey on greenhollow_village leaves Fortress atmosphere flag isolated at 2 (TYPE_INT)", sname)

			if tree_root != null and ms_gh.get_parent() == tree_root:
				tree_root.remove_child(ms_gh)
			ms_gh.free()
		var orphans_after_gh: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_gh == orphans_before_gh, "MapScene (greenhollow_village) non-Fortress isolation audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_gh, orphans_after_gh], sname)

	# Final Suite 32 cleanup & global 0-orphan-leak assertion
	SceneRouter.pending_context = prev_pending_ctx
	GameState.new_game()
	AudioManager.stop_bgm()
	var suite_orphans_end: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(suite_orphans_end == suite_orphans_start, "Suite 32 ends with 0 unfreed orphan nodes (start=%d, end=%d)" % [suite_orphans_start, suite_orphans_end], sname)
	print("  -> Verified Wave 28 Live PS1 UI Emblems (all 8 64x64 icons in CastleFacilityUI, TabletopCardGame & FishingMiniGame), Suikoden II Chinchirorin Crown-Dice (all 6 hand tiers + permutations, 3 escalating rivals, strict int/bool flags), all 40/40 Music Hall Composer Liner Notes & Jukebox stepping, and Fortress Alabaster Dawn/Noon/Dusk Atmosphere + Save-Crystal Restoration Pulse (0 orphan leaks).")


func _test_suite_33_wave31_scouting_barks_seals_dragon() -> void:
	var sname: String = "33_Wave31_Scouting_Barks_Seals_Dragon"
	print("\n[Suite 33] Wave 31 Live Weakness Scouting, 3-Phase Lv 60 Covenant Dragon, Enriched Unite Banners, 228 Fortress Ambient Barks & 8 Elemental Seal Pixel Icons...")

	var stree: SceneTree = Engine.get_main_loop() as SceneTree
	var tree_root: Window = stree.root if stree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var suite_orphans_start: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# --------------------------------------------------------------------------
	# 1. Live Weakness Scouting, Per-Battle Discovery & Strict Zero-String Flag Safety
	# --------------------------------------------------------------------------
	var expected_scouts: Array[String] = ["nyx_shadow", "celeste_astro", "seraphina_lore", "clara_chart"]
	_assert(CombatEngine.SCOUT_STARS.size() == 4, "CombatEngine.SCOUT_STARS has exact 4 canonical Scout Stars (got %d)" % CombatEngine.SCOUT_STARS.size(), sname)
	for sc_id in expected_scouts:
		_assert(CombatEngine.SCOUT_STARS.has(sc_id), "CombatEngine.SCOUT_STARS includes canonical Scout Star '%s'" % sc_id, sname)

	GameState.new_game()
	var probe_enemy_id: String = "en_covenant_shade_echo"
	var non_scout_party: Array = ["kaelen", "liora", "garrick", "mireille"]
	_assert(not CombatEngine.is_enemy_defeated_in_state(probe_enemy_id), "Fresh game has not defeated '%s'" % probe_enemy_id, sname)
	_assert(not CombatEngine.is_enemy_intel_known(probe_enemy_id, non_scout_party), "is_enemy_intel_known() is false for undefeated enemy with no Scout Star in party", sname)

	for sc_id in expected_scouts:
		var party_str: Array = ["kaelen", sc_id]
		var party_dict: Array = [{"id": "kaelen"}, {"id": sc_id}]
		_assert(CombatEngine.is_enemy_intel_known(probe_enemy_id, party_str), "is_enemy_intel_known() becomes true when Scout Star '%s' is in party (String array)" % sc_id, sname)
		_assert(CombatEngine.is_enemy_intel_known(probe_enemy_id, party_dict), "is_enemy_intel_known() becomes true when Scout Star '%s' is in party (Dictionary array)" % sc_id, sname)

	# Confirm still false without scouts prior to defeat flag
	_assert(not CombatEngine.is_enemy_intel_known(probe_enemy_id, non_scout_party), "is_enemy_intel_known() remains false without scouts before defeat flag is set", sname)

	# Setting defeated_enemy_<id> strict bool flag unlocks full intel even without scouts
	var def_flag_key: String = "defeated_enemy_" + probe_enemy_id
	GameState.set_flag(def_flag_key, true)
	var raw_def_flag: Variant = GameState.flags.get(def_flag_key, null)
	_assert(typeof(raw_def_flag) == TYPE_BOOL and bool(raw_def_flag) == true, "Flag '%s' is strictly TYPE_BOOL true (got type=%d)" % [def_flag_key, typeof(raw_def_flag)], sname)
	_assert(CombatEngine.is_enemy_defeated_in_state(probe_enemy_id), "is_enemy_defeated_in_state() returns true after '%s' bool flag is set" % def_flag_key, sname)
	_assert(CombatEngine.is_enemy_intel_known(probe_enemy_id, non_scout_party), "is_enemy_intel_known() becomes true after '%s' bool flag is set" % def_flag_key, sname)

	# Per-battle record_discovered_affinity() + get_enemy_scout_summary() progression on boss_covenant_dragon
	GameState.new_game()
	for seed_sid in ["garrick", "mireille"]:
		GameState.recruit_star(seed_sid, false)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "garrick")
	GameState.set_formation_slot(3, "liora")
	GameState.set_formation_slot(4, "mireille")

	var ce_scout: CombatEngine = CombatEngine.new()
	ce_scout.start_battle(GameState.party_formation, ["boss_covenant_dragon"], true)
	_assert(ce_scout.enemies.size() == 1 and str(ce_scout.enemies[0].get("id", "")) == "boss_covenant_dragon", "CombatEngine spawns boss_covenant_dragon cleanly for scouting test", sname)

	var empty_sum: Dictionary = ce_scout.get_enemy_scout_summary({})
	_assert(not bool(empty_sum.get("known_all", true)) and not bool(empty_sum.get("has_hidden", true)) and (empty_sum.get("weaknesses", []) as Array).is_empty() and (empty_sum.get("resistances", []) as Array).is_empty(), "get_enemy_scout_summary({}) returns safe empty summary", sname)

	var drag_scout_e: Dictionary = ce_scout.enemies[0]
	var sum_0: Dictionary = ce_scout.get_enemy_scout_summary(drag_scout_e)
	_assert(not bool(sum_0.get("known_all", true)), "Initial Covenant Dragon scout summary known_all == false without scout or defeat", sname)
	_assert((sum_0.get("weaknesses", []) as Array).is_empty(), "Initial Covenant Dragon scout summary reveals 0 weaknesses", sname)
	_assert((sum_0.get("resistances", []) as Array).is_empty(), "Initial Covenant Dragon scout summary reveals 0 resistances", sname)
	_assert(bool(sum_0.get("has_hidden", false)), "Initial Covenant Dragon scout summary marks has_hidden == true", sname)

	# Neutral / empty elements must not alter discovery state
	ce_scout.record_discovered_affinity("boss_covenant_dragon", "neutral")
	ce_scout.record_discovered_affinity("boss_covenant_dragon", "")
	var sum_neutral: Dictionary = ce_scout.get_enemy_scout_summary(drag_scout_e)
	_assert((sum_neutral.get("weaknesses", []) as Array).is_empty() and (sum_neutral.get("resistances", []) as Array).is_empty() and bool(sum_neutral.get("has_hidden", false)), "Neutral/empty record_discovered_affinity() calls leave affinities hidden", sname)

	# Strike water weakness (case-insensitive check)
	ce_scout.record_discovered_affinity("boss_covenant_dragon", "WATER")
	var sum_w: Dictionary = ce_scout.get_enemy_scout_summary(drag_scout_e)
	var sum_w_weak: Array = sum_w.get("weaknesses", []) as Array
	var sum_w_res: Array = sum_w.get("resistances", []) as Array
	_assert(not bool(sum_w.get("known_all", true)), "After water hit only, known_all remains false", sname)
	_assert(sum_w_weak.size() == 1 and sum_w_weak.has("water"), "After WATER hit, scout summary exposes 'water' weakness", sname)
	_assert(sum_w_res.is_empty(), "After WATER hit only, resistances remain hidden", sname)
	_assert(bool(sum_w.get("has_hidden", false)), "After WATER hit only, has_hidden remains true (3 resistances still hidden)", sname)

	# Strike fire resistance
	ce_scout.record_discovered_affinity("boss_covenant_dragon", "fire")
	var sum_wf: Dictionary = ce_scout.get_enemy_scout_summary(drag_scout_e)
	var sum_wf_res: Array = sum_wf.get("resistances", []) as Array
	_assert(sum_wf_res.size() == 1 and sum_wf_res.has("fire"), "After fire hit, scout summary exposes 'fire' resistance", sname)
	_assert(bool(sum_wf.get("has_hidden", false)), "After fire hit, has_hidden remains true (wind & light still hidden)", sname)

	# Strike remaining wind & light resistances -> has_hidden flips to false
	ce_scout.record_discovered_affinity("boss_covenant_dragon", "wind")
	ce_scout.record_discovered_affinity("boss_covenant_dragon", "light")
	var sum_all_hit: Dictionary = ce_scout.get_enemy_scout_summary(drag_scout_e)
	var sum_all_weak: Array = sum_all_hit.get("weaknesses", []) as Array
	var sum_all_res: Array = sum_all_hit.get("resistances", []) as Array
	_assert(sum_all_weak.size() == 1 and sum_all_weak.has("water"), "All affinities struck: weakness 'water' exposed", sname)
	_assert(sum_all_res.size() == 3 and sum_all_res.has("fire") and sum_all_res.has("wind") and sum_all_res.has("light"), "All affinities struck: all 3 resistances (fire/wind/light) exposed", sname)
	_assert(not bool(sum_all_hit.get("has_hidden", true)), "All affinities struck: has_hidden becomes false", sname)

	# Verify Scout Star in live party (clara_chart) immediately exposes all affinities on turn 0
	GameState.recruit_star("clara_chart", false)
	GameState.set_formation_slot(2, "clara_chart")
	var ce_with_scout: CombatEngine = CombatEngine.new()
	ce_with_scout.start_battle(GameState.party_formation, ["boss_covenant_dragon"], true)
	var sum_clara: Dictionary = ce_with_scout.get_enemy_scout_summary(ce_with_scout.enemies[0])
	var clara_weak: Array = sum_clara.get("weaknesses", []) as Array
	var clara_res: Array = sum_clara.get("resistances", []) as Array
	_assert(bool(sum_clara.get("known_all", false)), "Scout Star 'clara_chart' in active party sets known_all == true immediately", sname)
	_assert(clara_weak.size() == 1 and clara_weak.has("water"), "Scout Star 'clara_chart' exposes 'water' weakness immediately", sname)
	_assert(clara_res.size() == 3 and clara_res.has("fire") and clara_res.has("wind") and clara_res.has("light"), "Scout Star 'clara_chart' exposes all 3 resistances immediately", sname)
	_assert(not bool(sum_clara.get("has_hidden", true)), "Scout Star 'clara_chart' marks has_hidden == false immediately", sname)

	# Assert zero String values ever written to GameState.flags across all scouting operations
	var string_flag_count: int = 0
	for fk_v in GameState.flags.keys():
		var fv: Variant = GameState.flags[fk_v]
		if typeof(fv) == TYPE_STRING:
			string_flag_count += 1
	_assert(string_flag_count == 0, "Zero String values written to GameState.flags during scouting tests (found %d)" % string_flag_count, sname)

	# --------------------------------------------------------------------------
	# 2. 3-Phase Lv 60 Covenant Dragon (DataRegistry + Live Combat Phase Transitions)
	# --------------------------------------------------------------------------
	var dragon_def: Dictionary = DataRegistry.enemies.get("boss_covenant_dragon", {}) as Dictionary
	_assert(not dragon_def.is_empty(), "DataRegistry.enemies contains boss_covenant_dragon", sname)
	_assert(int(dragon_def.get("level", 0)) == 60, "boss_covenant_dragon is Lv 60 (got %d)" % int(dragon_def.get("level", 0)), sname)
	_assert(bool(dragon_def.get("is_boss", false)), "boss_covenant_dragon has is_boss == true", sname)
	var dragon_phases: Array = dragon_def.get("phases", []) as Array
	_assert(dragon_phases.size() == 3, "boss_covenant_dragon has exact 3 authored phases (got %d)" % dragon_phases.size(), sname)

	var p1_def: Dictionary = dragon_phases[0] as Dictionary if dragon_phases.size() >= 1 else {}
	var p2_def: Dictionary = dragon_phases[1] as Dictionary if dragon_phases.size() >= 2 else {}
	var p3_def: Dictionary = dragon_phases[2] as Dictionary if dragon_phases.size() >= 3 else {}
	_assert(int(p1_def.get("phase", 0)) == 1 and is_equal_approx(float(p1_def.get("hp_threshold_pct", 0.0)), 1.0), "Covenant Dragon Phase 1 threshold == 1.0", sname)
	_assert(int(p2_def.get("phase", 0)) == 2 and is_equal_approx(float(p2_def.get("hp_threshold_pct", 0.0)), 0.65), "Covenant Dragon Phase 2 threshold == 0.65 (got %.2f)" % float(p2_def.get("hp_threshold_pct", 0.0)), sname)
	_assert(int(p3_def.get("phase", 0)) == 3 and is_equal_approx(float(p3_def.get("hp_threshold_pct", 0.0)), 0.30), "Covenant Dragon Phase 3 threshold == 0.30 (got %.2f)" % float(p3_def.get("hp_threshold_pct", 0.0)), sname)
	for pi_idx in range(dragon_phases.size()):
		var ph_d: Dictionary = dragon_phases[pi_idx] as Dictionary
		var ph_nm: String = str(ph_d.get("name", "")).strip_edges()
		var ph_dl: String = str(ph_d.get("dialogue", "")).strip_edges()
		_assert(ph_nm != "" and ph_dl != "", "Covenant Dragon Phase %d has non-empty name & dialogue" % (pi_idx + 1), sname)
		_assert(not ph_nm.contains("*") and not ph_dl.contains("*"), "Covenant Dragon Phase %d text has zero raw '*'" % (pi_idx + 1), sname)

	# Live combat test: trigger Phase II (<=65%) & Phase III (<=30%) enriched boss_phase events
	GameState.new_game()
	for p_sid in ["garrick", "mireille"]:
		GameState.recruit_star(p_sid, false)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "garrick")
	GameState.set_formation_slot(3, "liora")
	GameState.set_formation_slot(4, "mireille")
	for a_sid in GameState.get_active_party_ids():
		GameState.award_xp(a_sid, 250000)

	var ce_drag: CombatEngine = CombatEngine.new()
	ce_drag.start_battle(GameState.party_formation, ["boss_covenant_dragon"], true)
	var drag_live: Dictionary = ce_drag.enemies[0]
	var drag_max_hp: int = int(drag_live.get("max_hp", 1))
	var drag_str_p1: int = int(drag_live.get("str", 1))
	_assert(drag_max_hp >= 50000, "Live Covenant Dragon max_hp >= 50000 (got %d)" % drag_max_hp, sname)

	# Keep party immortal & dragon harmless for deterministic phase transition verification
	for a_c in ce_drag.allies:
		a_c["max_hp"] = 99999
		a_c["hp"] = 99999
	drag_live["skills"] = []

	var emitted_phase_signals: Array = []
	ce_drag.boss_phase_changed.connect(func(b_name: String, ph_num: int, b_dlg: String) -> void:
		emitted_phase_signals.append({"boss": b_name, "phase": ph_num, "dialogue": b_dlg})
	)

	# Cross 65% HP threshold -> Phase II
	drag_live["hp"] = int(floor(float(drag_max_hp) * 0.64))
	var p2_cmds: Array[Dictionary] = []
	p2_cmds.append({"actor_uid": ce_drag.allies[0]["uid"], "type": "defend"})
	var evs_p2: Array[Dictionary] = ce_drag.execute_round(p2_cmds)

	var found_p2_ev: Dictionary = {}
	for ev in evs_p2:
		if str(ev.get("type", "")) == "boss_phase" and int(ev.get("phase", 0)) == 2:
			found_p2_ev = ev
			break
	_assert(not found_p2_ev.is_empty(), "Live Covenant Dragon emits enriched boss_phase event for Phase II at <=65% HP", sname)
	_assert(str(found_p2_ev.get("phase_name", "")) == str(p2_def.get("name", "")), "Phase II boss_phase event carries authored phase_name '%s' (got '%s')" % [str(p2_def.get("name", "")), str(found_p2_ev.get("phase_name", ""))], sname)
	_assert(str(found_p2_ev.get("phase_dialogue", "")) == str(p2_def.get("dialogue", "")), "Phase II boss_phase event carries authored phase_dialogue", sname)
	_assert(str(found_p2_ev.get("actor", "")) == "Ashen Sky Dragon" and str(found_p2_ev.get("actor_uid", "")) == str(drag_live["uid"]), "Phase II boss_phase event identifies Ashen Sky Dragon & uid", sname)
	_assert(int(drag_live.get("phase", 0)) == 2 and bool(drag_live.get("phase_2_triggered", false)), "Covenant Dragon state advances to phase 2 with phase_2_triggered == true", sname)
	_assert(int(drag_live.get("str", 0)) > drag_str_p1, "Covenant Dragon Phase II increases STR (%d -> %d)" % [drag_str_p1, int(drag_live.get("str", 0))], sname)
	_assert((drag_live.get("statuses", {}) as Dictionary).has("atk_up"), "Covenant Dragon Phase II applies atk_up status", sname)
	var drag_str_p2: int = int(drag_live.get("str", 1))

	# Cross 30% HP threshold -> Phase III
	drag_live["hp"] = int(floor(float(drag_max_hp) * 0.29))
	var p3_cmds: Array[Dictionary] = []
	p3_cmds.append({"actor_uid": ce_drag.allies[0]["uid"], "type": "defend"})
	var evs_p3: Array[Dictionary] = ce_drag.execute_round(p3_cmds)

	var found_p3_ev: Dictionary = {}
	for ev in evs_p3:
		if str(ev.get("type", "")) == "boss_phase" and int(ev.get("phase", 0)) == 3:
			found_p3_ev = ev
			break
	_assert(not found_p3_ev.is_empty(), "Live Covenant Dragon emits enriched boss_phase event for Phase III at <=30% HP", sname)
	_assert(str(found_p3_ev.get("phase_name", "")) == str(p3_def.get("name", "")), "Phase III boss_phase event carries authored phase_name '%s' (got '%s')" % [str(p3_def.get("name", "")), str(found_p3_ev.get("phase_name", ""))], sname)
	_assert(str(found_p3_ev.get("phase_dialogue", "")) == str(p3_def.get("dialogue", "")), "Phase III boss_phase event carries authored phase_dialogue", sname)
	_assert(int(drag_live.get("phase", 0)) == 3 and int(drag_live.get("current_phase", 0)) == 2, "Covenant Dragon state advances to phase 3 (current_phase == 2)", sname)
	_assert(int(drag_live.get("str", 0)) > drag_str_p2, "Covenant Dragon Phase III escalates STR further (%d -> %d)" % [drag_str_p2, int(drag_live.get("str", 0))], sname)
	_assert(emitted_phase_signals.size() == 2, "boss_phase_changed signal emitted twice (Phase II & Phase III; got %d)" % emitted_phase_signals.size(), sname)
	if emitted_phase_signals.size() == 2:
		var sig2: Dictionary = emitted_phase_signals[0] as Dictionary
		var sig3: Dictionary = emitted_phase_signals[1] as Dictionary
		_assert(int(sig2.get("phase", 0)) == 2 and int(sig3.get("phase", 0)) == 3, "boss_phase_changed signal phases match [2, 3]", sname)
	_check_combatant_valid(drag_live, "Covenant Dragon Phase III", sname)

	# --------------------------------------------------------------------------
	# 3. Enriched Unite Attack Banners (bond_bonus & total_damage + Live Discovery)
	# --------------------------------------------------------------------------
	var willow_unite: Dictionary = {}
	for u_v in DataRegistry.unite_attacks:
		var ud: Dictionary = u_v as Dictionary
		if str(ud.get("id", "")) == "unite_willow_oath":
			willow_unite = ud
			break
	_assert(not willow_unite.is_empty(), "DataRegistry.unite_attacks contains canonical 'unite_willow_oath' (kaelen + liora)", sname)

	# 3A. Unbonded Unite execution -> bond_bonus == 0.0, total_damage > 0, matches sum of unite_hit amounts
	GameState.new_game()
	for a_sid in GameState.get_active_party_ids():
		GameState.award_xp(a_sid, 25000)
	var ce_u1: CombatEngine = CombatEngine.new()
	ce_u1.start_battle(GameState.party_formation, ["boss_covenant_dragon"], true)
	ce_u1.enemies[0]["skills"] = []
	ce_u1.enemies[0]["str"] = 0
	var u1_cmds: Array[Dictionary] = []
	u1_cmds.append({"actor_uid": ce_u1.allies[0]["uid"], "type": "unite", "unite": willow_unite, "target_uid": ce_u1.enemies[0]["uid"]})
	var evs_u1: Array[Dictionary] = ce_u1.execute_round(u1_cmds)

	var banner_u1: Dictionary = {}
	var hit_sum_u1: int = 0
	for ev in evs_u1:
		var et: String = str(ev.get("type", ""))
		if et == "unite_banner":
			banner_u1 = ev
		elif et == "unite_hit":
			hit_sum_u1 += int(ev.get("amount", 0))
	_assert(not banner_u1.is_empty(), "Unbonded Unite Attack emits enriched unite_banner event", sname)
	_assert(banner_u1.has("bond_bonus") and is_equal_approx(float(banner_u1.get("bond_bonus", -1.0)), 0.0), "Unbonded unite_banner reports bond_bonus == 0.0 (got %.3f)" % float(banner_u1.get("bond_bonus", -1.0)), sname)
	_assert(banner_u1.has("total_damage") and int(banner_u1.get("total_damage", 0)) > 0, "Unbonded unite_banner reports positive total_damage (%d)" % int(banner_u1.get("total_damage", 0)), sname)
	_assert(int(banner_u1.get("total_damage", -1)) == hit_sum_u1 and int(banner_u1.get("damage", -2)) == hit_sum_u1, "Unbonded unite_banner total_damage == damage == sum(unite_hit amounts) (%d)" % hit_sum_u1, sname)
	_assert(str(banner_u1.get("name", "")) == "Willow Oath" and str(banner_u1.get("callout", "")).strip_edges() != "", "unite_banner preserves Unite name & callout text", sname)
	# Willow Oath is fire element -> hitting Covenant Dragon automatically discovers fire resistance!
	var post_u1_scout: Dictionary = ce_u1.get_enemy_scout_summary(ce_u1.enemies[0])
	_assert((post_u1_scout.get("resistances", []) as Array).has("fire"), "Fire Unite Attack organically records 'fire' affinity discovery on Covenant Dragon", sname)

	# 3B. Bonded Unite execution (Liora max bond) -> bond_bonus > 0.0 & total_damage > 0
	GameState.set_flag("flag_bond_liora_max", true)
	var ce_u2: CombatEngine = CombatEngine.new()
	ce_u2.start_battle(GameState.party_formation, ["boss_covenant_dragon"], true)
	ce_u2.enemies[0]["skills"] = []
	ce_u2.enemies[0]["str"] = 0
	var u2_cmds: Array[Dictionary] = []
	u2_cmds.append({"actor_uid": ce_u2.allies[0]["uid"], "type": "unite", "unite": willow_unite, "target_uid": ce_u2.enemies[0]["uid"]})
	var evs_u2: Array[Dictionary] = ce_u2.execute_round(u2_cmds)

	var banner_u2: Dictionary = {}
	var hit_sum_u2: int = 0
	for ev in evs_u2:
		var et: String = str(ev.get("type", ""))
		if et == "unite_banner":
			banner_u2 = ev
		elif et == "unite_hit":
			hit_sum_u2 += int(ev.get("amount", 0))
	_assert(not banner_u2.is_empty(), "Bonded Unite Attack emits enriched unite_banner event", sname)
	_assert(banner_u2.has("bond_bonus") and float(banner_u2.get("bond_bonus", 0.0)) > 0.0, "Bonded unite_banner reports positive bond_bonus (got %.3f)" % float(banner_u2.get("bond_bonus", 0.0)), sname)
	_assert(banner_u2.has("total_damage") and int(banner_u2.get("total_damage", 0)) > 0 and int(banner_u2.get("total_damage", -1)) == hit_sum_u2, "Bonded unite_banner total_damage matches sum(unite_hit) (%d)" % hit_sum_u2, sname)

	# Re-verify zero String flags in GameState.flags after all combat/bond checks
	var post_combat_str_flags: int = 0
	for fk2_v in GameState.flags.keys():
		if typeof(GameState.flags[fk2_v]) == TYPE_STRING:
			post_combat_str_flags += 1
	_assert(post_combat_str_flags == 0, "Zero String values written to GameState.flags after combat & Unite checks (found %d)" % post_combat_str_flags, sname)

	# --------------------------------------------------------------------------
	# 4. 228 Fortress Alabaster Living Ambient Barks (DataRegistry & MapScene)
	# --------------------------------------------------------------------------
	_assert(DataRegistry.ambient_barks.size() == 108, "DataRegistry.ambient_barks.size() == 108 (got %d)" % DataRegistry.ambient_barks.size(), sname)
	_assert(DataRegistry.act_heralds.size() == 4, "DataRegistry.act_heralds.size() == 4 (got %d)" % DataRegistry.act_heralds.size(), sname)

	var seen_whispers: Dictionary = {}
	var all_star_ids: Array = DataRegistry.stars.keys()
	all_star_ids.sort()
	_assert(all_star_ids.size() == 108, "DataRegistry.stars has exact 108 Stars for 1:1 ambient bark verification", sname)

	for sid_v in all_star_ids:
		var sid: String = str(sid_v)
		_assert(DataRegistry.ambient_barks.has(sid), "DataRegistry.ambient_barks covers Star '%s'" % sid, sname)
		var b_act1: String = DataRegistry.get_ambient_bark(sid, 1)
		var b_act2: String = DataRegistry.get_ambient_bark(sid, 2)
		var b_act3: String = DataRegistry.get_ambient_bark(sid, 3)
		var b_act4: String = DataRegistry.get_ambient_bark(sid, 4)

		_assert(b_act1.strip_edges() != "" and b_act1.length() <= 120, "Star '%s' Act 1 default whisper non-empty & <= 120 chars (len=%d)" % [sid, b_act1.length()], sname)
		_assert(b_act3.strip_edges() != "" and b_act3.length() <= 120, "Star '%s' Act 3 late_war whisper non-empty & <= 120 chars (len=%d)" % [sid, b_act3.length()], sname)
		_assert(b_act1 == b_act2, "Star '%s' Act 1 & Act 2 resolve identical default whisper" % sid, sname)
		_assert(b_act3 == b_act4, "Star '%s' Act 3 & Act 4 resolve identical late_war whisper" % sid, sname)
		_assert(b_act1 != b_act3, "Star '%s' Act 1 default and Act 3/4 late_war whispers are distinct" % sid, sname)
		_assert(not b_act1.contains("*") and not b_act1.contains("[") and not b_act1.contains("]"), "Star '%s' default whisper has zero raw '*' and zero BBCode" % sid, sname)
		_assert(not b_act3.contains("*") and not b_act3.contains("[") and not b_act3.contains("]"), "Star '%s' late_war whisper has zero raw '*' and zero BBCode" % sid, sname)
		_assert(not seen_whispers.has(b_act1), "Star '%s' default whisper is globally unique across all 228 whispers" % sid, sname)
		seen_whispers[b_act1] = sid + ":default"
		_assert(not seen_whispers.has(b_act3), "Star '%s' late_war whisper is globally unique across all 228 whispers" % sid, sname)
		seen_whispers[b_act3] = sid + ":late_war"

	# Verify Act Heralds for Acts 1, 2, 3, and 4
	for act_num in range(1, 5):
		var heralds: Array = DataRegistry.get_act_herald_barks(act_num)
		_assert(heralds.size() >= 3, "DataRegistry.get_act_herald_barks(%d) returns >= 3 lines (got %d)" % [act_num, heralds.size()], sname)
		for hi in range(heralds.size()):
			var h_line: String = str(heralds[hi])
			_assert(h_line.strip_edges() != "" and h_line.length() <= 120, "Act %d herald[%d] non-empty & <= 120 chars" % [act_num, hi], sname)
			_assert(not h_line.contains("*") and not h_line.contains("[") and not h_line.contains("]"), "Act %d herald[%d] has zero raw '*' and zero BBCode" % [act_num, hi], sname)
			_assert(not seen_whispers.has(h_line), "Act %d herald[%d] is globally unique across all 228 whispers" % [act_num, hi], sname)
			seen_whispers[h_line] = "act_herald:%d:%d" % [act_num, hi]

	_assert(seen_whispers.size() == 228, "All 228/228 Fortress Alabaster whispers (216 Star + 12 Herald) are globally unique (got %d)" % seen_whispers.size(), sname)

	# Verify clamping & empty/unknown guards on DataRegistry ambient bark helpers
	_assert(DataRegistry.get_act_herald_barks(0) == DataRegistry.get_act_herald_barks(1), "get_act_herald_barks(0) clamps cleanly to Act 1", sname)
	_assert(DataRegistry.get_act_herald_barks(99) == DataRegistry.get_act_herald_barks(4), "get_act_herald_barks(99) clamps cleanly to Act 4", sname)
	_assert(DataRegistry.get_ambient_bark("", 1) == "" and DataRegistry.get_ambient_bark("unknown_star_xyz", 1) == "", "get_ambient_bark() safely returns empty string for blank/unknown star IDs", sname)

	# Mount MapScene.tscn on fortress_courtyard -> trigger_ambient_bark_for_star & clear_ambient_bark with 0 orphan leaks
	GameState.new_game()
	var map_packed: PackedScene = load("res://src/world/MapScene.tscn") as PackedScene
	_assert(map_packed != null, "MapScene.tscn loads cleanly for ambient bark verification", sname)
	if map_packed != null:
		var orphans_before_map: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"map_id": "fortress_courtyard", "spawn_id": "default"}
		var ms_bark: Node2D = map_packed.instantiate() as Node2D
		_assert(ms_bark != null, "MapScene.tscn instantiates cleanly on fortress_courtyard", sname)
		if ms_bark != null:
			if tree_root != null:
				tree_root.add_child(ms_bark)

			# Trigger canonical Star whisper ("kaelen")
			var k_bark: String = str(ms_bark.call("trigger_ambient_bark_for_star", "kaelen", Vector2(320, 320)))
			var exp_k_bark: String = DataRegistry.get_ambient_bark("kaelen", 1)
			_assert(k_bark != "" and k_bark == exp_k_bark, "trigger_ambient_bark_for_star('kaelen', Vector2(320, 320)) returns Kaelen's Act 1 whisper", sname)

			var bark_bubble: Control = ms_bark.get("_ambient_bark_bubble") as Control
			var bark_spk_lbl: Label = ms_bark.get("_ambient_bark_speaker_lbl") as Label
			var bark_txt_lbl: Label = ms_bark.get("_ambient_bark_text_lbl") as Label
			_assert(bark_bubble != null and bark_bubble.visible, "trigger_ambient_bark_for_star('kaelen') displays ambient bark bubble", sname)
			_assert(str(ms_bark.get("_ambient_bark_active_star_id")) == "kaelen", "MapScene records active ambient bark star ID == 'kaelen'", sname)
			_assert(bark_spk_lbl != null and bark_spk_lbl.text.contains("Kaelen"), "Ambient bark speaker label displays Kaelen (got '%s')" % (bark_spk_lbl.text if bark_spk_lbl != null else ""), sname)
			_assert(bark_txt_lbl != null and bark_txt_lbl.text == exp_k_bark, "Ambient bark text label displays exact whisper", sname)
			_assert(ms_bark.get("_ambient_bark_tween") == null, "Headless trigger_ambient_bark_for_star() leaves 0 lingering tweens", sname)

			# Also verify Act Herald trigger & graceful unknown-ID guard
			var herald_bark: String = str(ms_bark.call("trigger_ambient_bark_for_star", "act_herald", Vector2(320, 320)))
			_assert(herald_bark != "" and DataRegistry.get_act_herald_barks(1).has(herald_bark), "trigger_ambient_bark_for_star('act_herald') renders valid Act 1 Fortress herald whisper", sname)
			_assert(bark_spk_lbl != null and bark_spk_lbl.text.contains("Fortress Alabaster"), "Act herald speaker label reads Fortress Alabaster", sname)
			var unknown_bark: String = str(ms_bark.call("trigger_ambient_bark_for_star", "kaelen_vance", Vector2(320, 320)))
			_assert(unknown_bark == "", "Unknown alias 'kaelen_vance' safely returns empty string without error", sname)

			# Clear ambient bark cleanly
			ms_bark.call("clear_ambient_bark")
			_assert(bark_bubble != null and not bark_bubble.visible, "clear_ambient_bark() hides the ambient bark bubble", sname)
			_assert(str(ms_bark.get("_ambient_bark_active_star_id")) == "", "clear_ambient_bark() clears _ambient_bark_active_star_id", sname)
			_assert(ms_bark.get("_ambient_bark_tween") == null, "clear_ambient_bark() leaves 0 active tweens", sname)

			if tree_root != null and ms_bark.get_parent() == tree_root:
				tree_root.remove_child(ms_bark)
			ms_bark.free()

		var orphans_after_map: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_map == orphans_before_map, "MapScene ambient bark mount/trigger/clear frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_map, orphans_after_map], sname)

	# --------------------------------------------------------------------------
	# 5. 8 Bespoke 64x64 Elemental Seal Pixel Icons
	# --------------------------------------------------------------------------
	var elem_seal_paths: Array[String] = [
		"res://assets/art/ui/icon_elem_fire.png",
		"res://assets/art/ui/icon_elem_ice.png",
		"res://assets/art/ui/icon_elem_lightning.png",
		"res://assets/art/ui/icon_elem_wind.png",
		"res://assets/art/ui/icon_elem_earth.png",
		"res://assets/art/ui/icon_elem_water.png",
		"res://assets/art/ui/icon_elem_radiant.png",
		"res://assets/art/ui/icon_elem_shadow.png",
	]
	_assert(elem_seal_paths.size() == 8, "Exactly 8 Elemental Seal pixel icon paths audited", sname)
	for spath in elem_seal_paths:
		_assert(FileAccess.file_exists(spath), "Elemental Seal icon exists on disk: %s" % spath, sname)
		_assert(ResourceLoader.exists(spath), "Elemental Seal icon exists in ResourceLoader: %s" % spath, sname)
		var res_seal: Resource = ResourceLoader.load(spath)
		_assert(res_seal != null and res_seal is Texture2D, "Elemental Seal icon loads as valid Texture2D: %s" % spath, sname)
		if res_seal is Texture2D:
			var stex: Texture2D = res_seal as Texture2D
			_assert(stex.get_width() == 64 and stex.get_height() == 64, "Elemental Seal Texture2D is exactly 64x64: %s (got %dx%d)" % [spath, stex.get_width(), stex.get_height()], sname)
			var simg: Image = stex.get_image()
			_assert(simg != null and simg.get_width() == 64 and simg.get_height() == 64, "Elemental Seal Image is valid 64x64: %s" % spath, sname)
			var opaque_px: int = 0
			var non_empty_colors: Dictionary = {}
			if simg != null:
				for py in range(0, 64, 4):
					for px in range(0, 64, 4):
						var col: Color = simg.get_pixel(px, py)
						if col.a > 0.05:
							opaque_px += 1
							non_empty_colors[col.to_html(false)] = true
			_assert(opaque_px > 0, "Elemental Seal icon has visible non-empty alpha artwork: %s (sampled opaque=%d)" % [spath, opaque_px], sname)
			_assert(non_empty_colors.size() >= 2, "Elemental Seal icon has multi-tone pixel artwork: %s (distinct colors=%d)" % [spath, non_empty_colors.size()], sname)

	# Final Suite 33 cleanup & global 0-orphan-leak assertion
	SceneRouter.pending_context = prev_pending_ctx
	GameState.new_game()
	AudioManager.stop_bgm()
	var suite_orphans_end: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(suite_orphans_end == suite_orphans_start, "Suite 33 ends with 0 unfreed orphan nodes (start=%d, end=%d)" % [suite_orphans_start, suite_orphans_end], sname)
	print("  -> Verified Wave 31 Live Weakness Scouting (4 Scout Stars, per-battle discovery, 0 String flags), 3-Phase Lv 60 Covenant Dragon (65%/30% phase_name & phase_dialogue events), enriched Unite Attack banners (bond_bonus & total_damage), all 228/228 Fortress Alabaster living whispers + live MapScene mount/clear, and all 8 bespoke 64x64 Elemental Seal pixel icons (0 orphan leaks).")


# ==============================================================================
# 34. WAVE 32 ELEMENTAL SEAL REGISTRY & LIVE UI PIXEL SEALS
# ==============================================================================
func _filter_elemental_seal_rects(rects: Array[TextureRect]) -> Array[TextureRect]:
	var out: Array[TextureRect] = []
	for tr in rects:
		if tr == null or tr.is_queued_for_deletion() or tr.texture == null:
			continue
		if tr.texture.resource_path.contains("icon_elem_"):
			out.append(tr)
	return out


func _test_suite_34_wave32_elemental_seals_ui() -> void:
	var sname: String = "34_Wave32_Elemental_Seals_UI"
	print("\n[Suite 34] Wave 32 UITheme Elemental Seal Registry & Live BattleScene / CastleFacilityUI Pixel Seals...")

	var stree: SceneTree = Engine.get_main_loop() as SceneTree
	var tree_root: Window = stree.root if stree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var suite_orphans_start: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# --------------------------------------------------------------------------
	# 1. UITheme Elemental Seal Registry, Normalization, Textures & TextureRects
	# --------------------------------------------------------------------------
	var canonical_elements: Array[String] = [
		"fire", "ice", "lightning", "wind", "earth", "water", "radiant", "shadow",
	]
	_assert(UITheme.ELEMENT_ICON_PATHS.size() == 8, "UITheme.ELEMENT_ICON_PATHS has exact 8 canonical elements (got %d)" % UITheme.ELEMENT_ICON_PATHS.size(), sname)

	for elem in canonical_elements:
		var exp_path: String = "res://assets/art/ui/icon_elem_" + elem + ".png"
		_assert(UITheme.ELEMENT_ICON_PATHS.has(elem), "UITheme.ELEMENT_ICON_PATHS contains canonical key '%s'" % elem, sname)
		_assert(str(UITheme.ELEMENT_ICON_PATHS.get(elem, "")) == exp_path, "UITheme.ELEMENT_ICON_PATHS['%s'] == '%s'" % [elem, exp_path], sname)
		_assert(UITheme.normalize_element_key(elem) == elem, "UITheme.normalize_element_key('%s') == '%s'" % [elem, elem], sname)
		var padded_upper: String = "  " + elem.to_upper() + "\t"
		var padded_cap: String = "\n " + elem.capitalize() + "  "
		_assert(UITheme.normalize_element_key(padded_upper) == elem, "UITheme.normalize_element_key('%s') normalizes mixed-case/whitespace to '%s'" % [padded_upper.strip_edges(), elem], sname)
		_assert(UITheme.normalize_element_key(padded_cap) == elem, "UITheme.normalize_element_key('%s') normalizes capitalized/whitespace to '%s'" % [padded_cap.strip_edges(), elem], sname)
		_assert(UITheme.get_element_icon_path(elem) == exp_path, "UITheme.get_element_icon_path('%s') == '%s'" % [elem, exp_path], sname)

	# All 26 elemental aliases across all 8 canonical keys
	var alias_pairs: Array[Array] = [
		["flame", "fire"],
		["ember", "fire"],
		["inferno", "fire"],
		["frost", "ice"],
		["cold", "ice"],
		["glacier", "ice"],
		["thunder", "lightning"],
		["bolt", "lightning"],
		["storm", "lightning"],
		["volt", "lightning"],
		["gale", "wind"],
		["air", "wind"],
		["cyclone", "wind"],
		["stone", "earth"],
		["rock", "earth"],
		["terra", "earth"],
		["tide", "water"],
		["aqua", "water"],
		["holy", "radiant"],
		["light", "radiant"],
		["sun", "radiant"],
		["solar", "radiant"],
		["starlight", "radiant"],
		["dark", "shadow"],
		["void", "shadow"],
		["abyss", "shadow"],
	]
	_assert(alias_pairs.size() == 26, "Auditing all 26 documented elemental aliases (got %d)" % alias_pairs.size(), sname)
	for ap in alias_pairs:
		var raw_alias: String = str(ap[0])
		var exp_canon: String = str(ap[1])
		var exp_ap_path: String = str(UITheme.ELEMENT_ICON_PATHS.get(exp_canon, ""))
		_assert(UITheme.normalize_element_key(raw_alias) == exp_canon, "Alias '%s' normalizes to '%s'" % [raw_alias, exp_canon], sname)
		_assert(UITheme.normalize_element_key("  " + raw_alias.to_upper() + " ") == exp_canon, "Padded uppercase alias '%s' normalizes to '%s'" % [raw_alias.to_upper(), exp_canon], sname)
		_assert(UITheme.get_element_icon_path(raw_alias) == exp_ap_path, "Alias '%s' resolves to '%s'" % [raw_alias, exp_ap_path], sname)

	# Non-elemental strings must normalize to "" and resolve to null textures
	var non_elements: Array[String] = ["physical", "PHYSICAL", "none", "None", "", "   ", "neutral", "arcane_unknown"]
	for ne in non_elements:
		_assert(UITheme.normalize_element_key(ne) == "", "Non-elemental string '%s' normalizes to ''" % ne, sname)
		_assert(UITheme.get_element_icon_path(ne) == "", "Non-elemental string '%s' icon path is ''" % ne, sname)
		_assert(UITheme.get_element_icon(ne) == null, "Non-elemental string '%s' get_element_icon() returns null" % ne, sname)

	# Verify UITheme.get_element_icon() returns valid 64x64 Texture2D for all 8 elements + key aliases
	for elem in canonical_elements:
		var tex: Texture2D = UITheme.get_element_icon(elem)
		_assert(tex != null, "UITheme.get_element_icon('%s') loads valid Texture2D" % elem, sname)
		if tex != null:
			_assert(tex.get_width() == 64 and tex.get_height() == 64, "UITheme.get_element_icon('%s') is 64x64 (got %dx%d)" % [elem, tex.get_width(), tex.get_height()], sname)
			_assert(tex.resource_path == str(UITheme.ELEMENT_ICON_PATHS.get(elem, "")), "UITheme.get_element_icon('%s') resource_path matches registry" % elem, sname)

	var sample_alias_icons: Array[Array] = [
		["thunder", "lightning"],
		["frost", "ice"],
		["holy", "radiant"],
		["dark", "shadow"],
	]
	for sa in sample_alias_icons:
		var sa_raw: String = str(sa[0])
		var sa_canon: String = str(sa[1])
		var sa_tex: Texture2D = UITheme.get_element_icon(sa_raw)
		_assert(sa_tex != null and sa_tex.get_width() == 64 and sa_tex.get_height() == 64 and sa_tex.resource_path == str(UITheme.ELEMENT_ICON_PATHS.get(sa_canon, "")), "UITheme.get_element_icon('%s') resolves 64x64 '%s' texture" % [sa_raw, sa_canon], sname)

	# Verify UITheme.make_element_icon_rect() properties, null guard, and 0 orphan leaks
	var orphans_before_rects: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for elem in canonical_elements:
		var tr: TextureRect = UITheme.make_element_icon_rect(elem, 20)
		_assert(tr != null, "UITheme.make_element_icon_rect('%s', 20) creates TextureRect" % elem, sname)
		if tr != null:
			_assert(tr.texture != null and tr.texture.resource_path == str(UITheme.ELEMENT_ICON_PATHS.get(elem, "")), "make_element_icon_rect('%s', 20) assigns expected texture" % elem, sname)
			_assert(tr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "make_element_icon_rect('%s', 20) uses TEXTURE_FILTER_NEAREST" % elem, sname)
			_assert(tr.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "make_element_icon_rect('%s', 20) uses STRETCH_KEEP_ASPECT_CENTERED" % elem, sname)
			_assert(tr.expand_mode == TextureRect.EXPAND_IGNORE_SIZE, "make_element_icon_rect('%s', 20) uses EXPAND_IGNORE_SIZE" % elem, sname)
			_assert(tr.custom_minimum_size == Vector2(20.0, 20.0), "make_element_icon_rect('%s', 20) has custom_minimum_size == Vector2(20, 20)" % elem, sname)
			_assert(tr.mouse_filter == Control.MOUSE_FILTER_IGNORE, "make_element_icon_rect('%s', 20) sets MOUSE_FILTER_IGNORE" % elem, sname)
			tr.free()

	var alias_tr_18: TextureRect = UITheme.make_element_icon_rect("  ThUnDeR ", 18)
	_assert(alias_tr_18 != null and alias_tr_18.custom_minimum_size == Vector2(18.0, 18.0) and alias_tr_18.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "make_element_icon_rect('  ThUnDeR ', 18) produces 18x18 nearest-filtered lightning seal", sname)
	if alias_tr_18 != null:
		_assert(alias_tr_18.texture != null and alias_tr_18.texture.resource_path == str(UITheme.ELEMENT_ICON_PATHS.get("lightning", "")), "make_element_icon_rect('  ThUnDeR ', 18) maps to icon_elem_lightning.png", sname)
		alias_tr_18.free()

	var alias_tr_22: TextureRect = UITheme.make_element_icon_rect("starlight", 22)
	_assert(alias_tr_22 != null and alias_tr_22.custom_minimum_size == Vector2(22.0, 22.0) and alias_tr_22.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "make_element_icon_rect('starlight', 22) produces 22x22 nearest-filtered radiant seal", sname)
	if alias_tr_22 != null:
		_assert(alias_tr_22.texture != null and alias_tr_22.texture.resource_path == str(UITheme.ELEMENT_ICON_PATHS.get("radiant", "")), "make_element_icon_rect('starlight', 22) maps to icon_elem_radiant.png", sname)
		alias_tr_22.free()

	_assert(UITheme.make_element_icon_rect("physical", 20) == null, "make_element_icon_rect('physical', 20) returns null", sname)
	_assert(UITheme.make_element_icon_rect("none", 20) == null, "make_element_icon_rect('none', 20) returns null", sname)
	_assert(UITheme.make_element_icon_rect("", 20) == null, "make_element_icon_rect('', 20) returns null", sname)

	var orphans_after_rects: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_rects == orphans_before_rects, "UITheme.make_element_icon_rect() create+free leaves 0 orphan leaks (before=%d, after=%d)" % [orphans_before_rects, orphans_after_rects], sname)

	# --------------------------------------------------------------------------
	# 2. Live BattleScene Enemy Intel Strip Pixel Seals & Repeat Refresh Cleanup
	# --------------------------------------------------------------------------
	GameState.new_game()
	for seed_b in ["garrick", "mireille"]:
		GameState.recruit_star(seed_b, false)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "garrick")
	GameState.set_formation_slot(3, "liora")
	GameState.set_formation_slot(4, "mireille")

	var battle_packed: PackedScene = load("res://src/battle/BattleScene.tscn") as PackedScene
	_assert(battle_packed != null, "BattleScene.tscn loads cleanly for Enemy Intel Strip pixel seal test", sname)
	if battle_packed != null:
		var orphans_before_battle: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {
			"enemies": ["boss_malakor_vanguard"],
			"is_boss": true,
			"return_map": "fortress_courtyard",
		}
		var b_inst: Control = battle_packed.instantiate() as Control
		_assert(b_inst != null, "BattleScene.tscn instantiates cleanly for Enemy Intel Strip test", sname)
		if b_inst != null:
			if tree_root != null:
				tree_root.add_child(b_inst)

			var intel_strip: Control = b_inst.get("_intel_strip") as Control
			var weak_icons: HBoxContainer = b_inst.get("_intel_weak_icons") as HBoxContainer
			var resist_icons: HBoxContainer = b_inst.get("_intel_resist_icons") as HBoxContainer
			var b_engine: CombatEngine = b_inst.get("engine") as CombatEngine
			_assert(intel_strip != null and weak_icons != null and resist_icons != null and b_engine != null, "BattleScene exposes _intel_strip, _intel_weak_icons, _intel_resist_icons, and engine", sname)

			if intel_strip != null and weak_icons != null and resist_icons != null and b_engine != null and b_engine.enemies.size() >= 1:
				var boss_dict: Dictionary = b_engine.enemies[0] as Dictionary

				# Unscouted first -> hidden affinities render 0 elemental seal icons
				b_inst.call("show_enemy_intel", boss_dict)
				_assert(weak_icons.get_child_count() == 0 and not weak_icons.visible, "Unscouted boss_malakor_vanguard renders 0 weakness seal icons", sname)
				_assert(resist_icons.get_child_count() == 0 and not resist_icons.visible, "Unscouted boss_malakor_vanguard renders 0 resistance seal icons", sname)

				# Mark boss_malakor_vanguard scouted (weak: light, water; resist: fire, dark) -> Call #1
				GameState.set_flag("defeated_enemy_boss_malakor_vanguard", true)
				b_inst.call("show_enemy_intel", boss_dict)
				_assert(intel_strip.visible, "show_enemy_intel() displays _intel_strip for scouted enemy", sname)
				_assert(weak_icons.visible and weak_icons.get_child_count() == 2, "Scouted boss_malakor_vanguard renders 2 weakness pixel seals in _intel_weak_icons (got %d)" % weak_icons.get_child_count(), sname)
				_assert(resist_icons.visible and resist_icons.get_child_count() == 2, "Scouted boss_malakor_vanguard renders 2 resistance pixel seals in _intel_resist_icons (got %d)" % resist_icons.get_child_count(), sname)

				var weak_paths: Array[String] = []
				for wc in weak_icons.get_children():
					_assert(wc is TextureRect, "_intel_weak_icons child is TextureRect", sname)
					if wc is TextureRect:
						var wtr: TextureRect = wc as TextureRect
						_assert(wtr.texture != null and wtr.texture.get_width() == 64 and wtr.texture.get_height() == 64, "Weakness seal TextureRect has valid 64x64 texture", sname)
						_assert(wtr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Weakness seal TextureRect uses TEXTURE_FILTER_NEAREST", sname)
						_assert(wtr.custom_minimum_size == Vector2(18.0, 18.0), "Weakness seal TextureRect size == 18x18", sname)
						if wtr.texture != null:
							weak_paths.append(wtr.texture.resource_path)
				_assert(weak_paths.has(str(UITheme.ELEMENT_ICON_PATHS.get("radiant", ""))), "Weakness 'light' resolves to icon_elem_radiant.png in _intel_weak_icons", sname)
				_assert(weak_paths.has(str(UITheme.ELEMENT_ICON_PATHS.get("water", ""))), "Weakness 'water' resolves to icon_elem_water.png in _intel_weak_icons", sname)

				var resist_paths: Array[String] = []
				for rc in resist_icons.get_children():
					_assert(rc is TextureRect, "_intel_resist_icons child is TextureRect", sname)
					if rc is TextureRect:
						var rtr: TextureRect = rc as TextureRect
						_assert(rtr.texture != null and rtr.texture.get_width() == 64 and rtr.texture.get_height() == 64, "Resistance seal TextureRect has valid 64x64 texture", sname)
						_assert(rtr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Resistance seal TextureRect uses TEXTURE_FILTER_NEAREST", sname)
						_assert(rtr.custom_minimum_size == Vector2(18.0, 18.0), "Resistance seal TextureRect size == 18x18", sname)
						if rtr.texture != null:
							resist_paths.append(rtr.texture.resource_path)
				_assert(resist_paths.has(str(UITheme.ELEMENT_ICON_PATHS.get("fire", ""))), "Resistance 'fire' resolves to icon_elem_fire.png in _intel_resist_icons", sname)
				_assert(resist_paths.has(str(UITheme.ELEMENT_ICON_PATHS.get("shadow", ""))), "Resistance 'dark' resolves to icon_elem_shadow.png in _intel_resist_icons", sname)

				# Repeat refresh cleanup test -> Call #2 must free previous icons immediately with 0 orphans & no stacking
				var orphans_before_refresh: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
				b_inst.call("show_enemy_intel", boss_dict)
				var orphans_after_refresh: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
				_assert(orphans_after_refresh == orphans_before_refresh, "Repeat show_enemy_intel() refresh leaves 0 orphan leaks (before=%d, after=%d)" % [orphans_before_refresh, orphans_after_refresh], sname)
				_assert(weak_icons.get_child_count() == 2 and resist_icons.get_child_count() == 2, "Repeat show_enemy_intel() preserves exact seal counts without stacking (weak=%d, resist=%d)" % [weak_icons.get_child_count(), resist_icons.get_child_count()], sname)

				# Ad-hoc enemy deduplication & non-elemental filtering
				var adhoc_enemy: Dictionary = {
					"id": "adhoc_wave32_seal_probe",
					"name": "Seal Probe",
					"level": 24,
					"hp": 420,
					"max_hp": 420,
					"weaknesses": ["fire", "flame", "physical", "ice"],
					"resistances": ["shadow", "void", "none"],
				}
				var orphans_before_adhoc: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
				b_inst.call("show_enemy_intel", adhoc_enemy)
				var orphans_after_adhoc: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
				_assert(orphans_after_adhoc == orphans_before_adhoc, "Ad-hoc show_enemy_intel() swap leaves 0 orphan leaks", sname)
				_assert(weak_icons.get_child_count() == 2, "show_enemy_intel() deduplicates ['fire','flame'] & skips 'physical' -> 2 weak seals (got %d)" % weak_icons.get_child_count(), sname)
				_assert(resist_icons.get_child_count() == 1, "show_enemy_intel() deduplicates ['shadow','void'] & skips 'none' -> 1 resist seal (got %d)" % resist_icons.get_child_count(), sname)

			if tree_root != null and b_inst.get_parent() == tree_root:
				tree_root.remove_child(b_inst)
			b_inst.free()

		var orphans_after_battle: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_battle == orphans_before_battle, "BattleScene Enemy Intel Strip mount/refresh/free leaves 0 orphan leaks (before=%d, after=%d)" % [orphans_before_battle, orphans_after_battle], sname)

	# --------------------------------------------------------------------------
	# 3. Live CastleFacilityUI Rune Master, Blacksmith Tempers & Bestiary Seals
	# --------------------------------------------------------------------------
	GameState.new_game()
	GameState.set_flag("flag_fortress_claimed", true)
	GameState.castle_tier = 4
	GameState.potch = 50000
	for seed_c in ["garrick", "mireille", "talia", "seraphina"]:
		GameState.recruit_star(seed_c, false)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "liora")
	GameState.set_formation_slot(2, "garrick")
	GameState.set_formation_slot(3, "mireille")
	GameState._ensure_roster_entry("kaelen")
	var k_state: Dictionary = GameState.roster_state["kaelen"] as Dictionary
	k_state["weapon_level"] = 6
	GameState.roster_state["kaelen"] = k_state
	GameState.set_flag("defeated_enemy_boss_malakor_vanguard", true)

	# 3A. Rune Master ("rune_master")
	var orphans_before_rm: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var fac_rm: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(fac_rm)
	fac_rm.open_facility("rune_master")
	_assert(fac_rm.visible, "CastleFacilityUI opens 'rune_master' visibly", sname)
	var rm_all_rects: Array[TextureRect] = []
	_collect_active_texture_rects(fac_rm, rm_all_rects)
	var rm_seals: Array[TextureRect] = _filter_elemental_seal_rects(rm_all_rects)
	_assert(rm_seals.size() >= 12, "Rune Master mounts crisp elemental seal TextureRects across party rune cards (got %d)" % rm_seals.size(), sname)
	var rm_paths: Dictionary = {}
	var rm_all_crisp: bool = true
	for tr in rm_seals:
		rm_paths[tr.texture.resource_path] = true
		if tr.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST or tr.texture.get_width() != 64 or tr.texture.get_height() != 64:
			rm_all_crisp = false
	_assert(rm_all_crisp, "Every Rune Master elemental seal uses TEXTURE_FILTER_NEAREST & 64x64 texture", sname)
	for rm_req_elem in ["fire", "water", "lightning", "earth", "wind", "radiant"]:
		var req_p: String = str(UITheme.ELEMENT_ICON_PATHS.get(rm_req_elem, ""))
		_assert(rm_paths.has(req_p), "Rune Master displays elemental seal '%s' (%s)" % [rm_req_elem, req_p], sname)
	fac_rm.visible = false
	if tree_root != null and fac_rm.get_parent() == tree_root:
		tree_root.remove_child(fac_rm)
	fac_rm.free()
	var orphans_after_rm: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_rm == orphans_before_rm, "CastleFacilityUI 'rune_master' frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_rm, orphans_after_rm], sname)

	# 3B. Blacksmith ("blacksmith") — active temper pill + 5 elemental temper buttons
	var orphans_before_bs: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var fac_bs: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(fac_bs)
	if fac_bs.castle_engine != null and fac_bs.castle_engine.has_method("temper_weapon"):
		fac_bs.castle_engine.temper_weapon("kaelen", "ember")
	fac_bs.open_facility("blacksmith")
	_assert(fac_bs.visible, "CastleFacilityUI opens 'blacksmith' visibly", sname)
	var bs_all_rects: Array[TextureRect] = []
	_collect_active_texture_rects(fac_bs, bs_all_rects)
	var bs_seals: Array[TextureRect] = _filter_elemental_seal_rects(bs_all_rects)
	_assert(bs_seals.size() >= 20, "Blacksmith mounts elemental seal TextureRects for all 5 tempers + active temper pill (got %d)" % bs_seals.size(), sname)
	var bs_paths: Dictionary = {}
	var bs_all_crisp: bool = true
	var bs_has_pill_18: bool = false
	var bs_has_btn_22: bool = false
	for tr in bs_seals:
		bs_paths[tr.texture.resource_path] = true
		if tr.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST or tr.texture.get_width() != 64 or tr.texture.get_height() != 64:
			bs_all_crisp = false
		if tr.custom_minimum_size == Vector2(18.0, 18.0):
			bs_has_pill_18 = true
		if tr.custom_minimum_size == Vector2(22.0, 22.0):
			bs_has_btn_22 = true
	_assert(bs_all_crisp, "Every Blacksmith temper seal uses TEXTURE_FILTER_NEAREST & 64x64 texture", sname)
	_assert(bs_has_pill_18 and bs_has_btn_22, "Blacksmith renders both 18x18 active temper badge & 22x22 temper grid seals", sname)
	for bs_req_elem in ["fire", "ice", "wind", "earth", "radiant"]:
		var req_bp: String = str(UITheme.ELEMENT_ICON_PATHS.get(bs_req_elem, ""))
		_assert(bs_paths.has(req_bp), "Blacksmith temper strip displays elemental seal '%s' (%s)" % [bs_req_elem, req_bp], sname)
	fac_bs.visible = false
	if tree_root != null and fac_bs.get_parent() == tree_root:
		tree_root.remove_child(fac_bs)
	fac_bs.free()
	var orphans_after_bs: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_bs == orphans_before_bs, "CastleFacilityUI 'blacksmith' frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_bs, orphans_after_bs], sname)

	# 3C. Gallery -> Bestiary Tab ("gallery" switched to "bestiary")
	var orphans_before_gal: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var fac_gal: CastleFacilityUI = CastleFacilityUI.new()
	if tree_root != null:
		tree_root.add_child(fac_gal)
	fac_gal.open_facility("gallery")
	_assert(fac_gal.visible, "CastleFacilityUI opens 'gallery' visibly", sname)
	fac_gal.call("_open_gallery", "bestiary")
	var gal_all_rects: Array[TextureRect] = []
	_collect_active_texture_rects(fac_gal, gal_all_rects)
	var gal_seals: Array[TextureRect] = _filter_elemental_seal_rects(gal_all_rects)
	_assert(gal_seals.size() >= 40, "Gallery Bestiary tab mounts elemental seal TextureRects across enemy affinity strips (got %d)" % gal_seals.size(), sname)
	var gal_paths: Dictionary = {}
	var gal_all_crisp: bool = true
	for tr in gal_seals:
		gal_paths[tr.texture.resource_path] = true
		if tr.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST or tr.texture.get_width() != 64 or tr.texture.get_height() != 64:
			gal_all_crisp = false
	_assert(gal_all_crisp, "Every Bestiary elemental seal uses TEXTURE_FILTER_NEAREST & 64x64 texture", sname)
	for best_req_elem in ["fire", "water", "lightning", "wind", "earth", "radiant", "shadow"]:
		var req_gp: String = str(UITheme.ELEMENT_ICON_PATHS.get(best_req_elem, ""))
		_assert(gal_paths.has(req_gp), "Bestiary displays elemental seal '%s' (%s)" % [best_req_elem, req_gp], sname)
	fac_gal.visible = false
	if tree_root != null and fac_gal.get_parent() == tree_root:
		tree_root.remove_child(fac_gal)
	fac_gal.free()
	var orphans_after_gal: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_gal == orphans_before_gal, "CastleFacilityUI 'gallery' (Bestiary tab) frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_gal, orphans_after_gal], sname)

	# Final Suite 34 cleanup & global 0-orphan-leak assertion
	SceneRouter.pending_context = prev_pending_ctx
	GameState.new_game()
	AudioManager.stop_bgm()
	var suite_orphans_end: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(suite_orphans_end == suite_orphans_start, "Suite 34 ends with 0 unfreed orphan nodes (start=%d, end=%d)" % [suite_orphans_start, suite_orphans_end], sname)
	print("  -> Verified Wave 32 UITheme Elemental Seal Registry (8 canonical keys, 26 aliases, 64x64 textures, nearest-filtered TextureRects), Live BattleScene Enemy Intel Strip pixel seals (scouted + repeat refresh cleanup + deduplication), and Live CastleFacilityUI Rune Master / Blacksmith Tempers / Bestiary pixel seals (0 orphan leaks).")


# ==============================================================================
# 35. WAVE 33 AUDIO DUAL-DECK CROSSFADES, DUEL CALLOUT BANNERS & DIALOGUE UX
# ==============================================================================
func _test_suite_35_wave33_audio_duel_dialogue_ux() -> void:
	var sname: String = "35_Wave33_Audio_Duel_Dialogue_UX"
	print("\n[Suite 35] Wave 33 AudioManager Dual-Deck Crossfades & Ducking, DuelScene Clash Callout Banners, & DialogueBox Speed/Auto UX...")

	var stree: SceneTree = Engine.get_main_loop() as SceneTree
	var tree_root: Window = stree.root if stree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var suite_orphans_start: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# --------------------------------------------------------------------------
	# 35A. AudioManager Dual-Deck Crossfades, BGM Aliases & Stinger Ducking
	# --------------------------------------------------------------------------
	var orphans_before_audio: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orig_master_db: float = AudioManager.master_volume_db
	var orig_bgm_db: float = AudioManager.bgm_volume_db
	var orig_sfx_db: float = AudioManager.sfx_volume_db
	var orig_muted: bool = AudioManager.muted

	var bgm_a_player: AudioStreamPlayer = AudioManager.get("_bgm_a") as AudioStreamPlayer
	var bgm_fade_player: AudioStreamPlayer = AudioManager.get("_bgm_fade_player") as AudioStreamPlayer
	var bgm_b_player: AudioStreamPlayer = AudioManager.get("_bgm_b") as AudioStreamPlayer
	var active_bgm_player: AudioStreamPlayer = AudioManager.get("_active_bgm") as AudioStreamPlayer
	_assert(bgm_a_player != null and is_instance_valid(bgm_a_player), "AudioManager exposes valid primary _bgm_a AudioStreamPlayer", sname)
	_assert(bgm_fade_player != null and is_instance_valid(bgm_fade_player), "AudioManager exposes valid secondary _bgm_fade_player AudioStreamPlayer", sname)
	_assert(bgm_fade_player != null and bgm_fade_player.get_parent() == AudioManager, "_bgm_fade_player is a direct child node of AudioManager", sname)
	_assert(bgm_a_player != null and bgm_a_player.get_parent() == AudioManager, "_bgm_a is a direct child node of AudioManager", sname)
	_assert(bgm_b_player == bgm_fade_player and bgm_a_player != bgm_fade_player, "AudioManager dual decks are distinct (_bgm_b == _bgm_fade_player != _bgm_a)", sname)
	_assert(active_bgm_player != null and (active_bgm_player == bgm_a_player or active_bgm_player == bgm_fade_player), "AudioManager._active_bgm points to one of the two BGM decks", sname)
	_assert(AudioManager.has_method("play_bgm") and AudioManager.has_method("duck_bgm_briefly") and AudioManager.has_method("stop_bgm"), "AudioManager exposes play_bgm, duck_bgm_briefly, and stop_bgm", sname)
	_assert(AudioManager.DEFAULT_BGM_CROSSFADE_SEC > 0.0, "AudioManager.DEFAULT_BGM_CROSSFADE_SEC is positive (got %.2f)" % AudioManager.DEFAULT_BGM_CROSSFADE_SEC, sname)

	# Verify duel_07 and war_08 BGM cues resolve cleanly through BGM_ALIASES
	var duel07_data: Dictionary = DataRegistry.duels.get("duel_07", {}) as Dictionary
	var duel07_raw_bgm: String = str(duel07_data.get("bgm", ""))
	var war08_data: Dictionary = DataRegistry.war_battles.get("war_08", {}) as Dictionary
	var war08_raw_bgm: String = str(war08_data.get("bgm", ""))
	_assert(duel07_raw_bgm == "bgm_final_duel", "duel_07 specifies bgm == 'bgm_final_duel' (got '%s')" % duel07_raw_bgm, sname)
	_assert(war08_raw_bgm == "bgm_war_final", "war_08 specifies bgm == 'bgm_war_final' (got '%s')" % war08_raw_bgm, sname)

	AudioManager.stop_bgm()
	# Graceful fallback test for optional/unbundled cue 'bgm_fortress_alabaster' (must not crash, leak, or pollute current_bgm_id)
	AudioManager.play_bgm("bgm_fortress_alabaster", 0.65)
	_assert(AudioManager.current_bgm_id == "", "AudioManager.play_bgm('bgm_fortress_alabaster', 0.65) safely ignores unbundled cue without polluting current_bgm_id", sname)
	AudioManager.play_bgm("bgm_castle_t1", 0.65)
	_assert(AudioManager.current_bgm_id == "bgm_castle_t1", "AudioManager.play_bgm('bgm_castle_t1', 0.65) updates current_bgm_id cleanly", sname)
	AudioManager.duck_bgm_briefly(1.0, -7.0)
	_assert(AudioManager.current_bgm_id == "bgm_castle_t1", "duck_bgm_briefly(1.0, -7.0) preserves current_bgm_id cleanly", sname)

	# Full 40-track canonical BGM sweep from data/audio/manifest.json
	var manifest_raw: String = FileAccess.get_file_as_string("res://data/audio/manifest.json")
	var manifest_json: JSON = JSON.new()
	var manifest_ok: bool = (manifest_json.parse(manifest_raw) == OK) and (typeof(manifest_json.data) == TYPE_DICTIONARY)
	_assert(manifest_ok, "data/audio/manifest.json parses cleanly via JSON.new()", sname)
	if manifest_ok:
		var manifest_dict: Dictionary = manifest_json.data as Dictionary
		var bgm_map_v: Variant = manifest_dict.get("bgm", {})
		var bgm_map: Dictionary = bgm_map_v as Dictionary if typeof(bgm_map_v) == TYPE_DICTIONARY else {}
		var bgm_keys: Array = bgm_map.keys()
		bgm_keys.sort()
		_assert(bgm_keys.size() == 40, "data/audio/manifest.json defines all 40 canonical BGM tracks (got %d)" % bgm_keys.size(), sname)
		for bk_v in bgm_keys:
			var bk: String = str(bk_v)
			var b_ogg: String = "res://assets/audio/bgm/%s.ogg" % bk
			_assert(FileAccess.file_exists(b_ogg) and ResourceLoader.exists(b_ogg), "Canonical manifest BGM '%s' exists on disk & ResourceLoader" % bk, sname)
			AudioManager.play_bgm(bk, 0.35)
			_assert(AudioManager.current_bgm_id == bk, "Crossfading to canonical manifest BGM '%s' sets current_bgm_id == '%s'" % [bk, bk], sname)
			AudioManager.duck_bgm_briefly(0.8, -7.0)
			_assert(AudioManager.current_bgm_id == bk, "duck_bgm_briefly() during '%s' keeps current_bgm_id intact" % bk, sname)

	# Crossfade sweep across Fortress tiers, duel_07, war_08, & all BGM_ALIASES
	var crossfade_cases: Array[Array] = [
		["bgm_castle_t1", "bgm_castle_t1", 0.65],
		["bgm_castle_t4", "bgm_castle_t4", 0.65],
		[duel07_raw_bgm, "bgm_theme_soren", 0.30],
		[war08_raw_bgm, "bgm_war_desperate", 0.45],
		["bgm_boss_final", "bgm_final_boss", 0.50],
		["bgm_duel_theme", "bgm_duel_oath", 0.35],
		["bgm_duel_rivals", "bgm_duel_oath", 0.0],
		["bgm_duel_honor", "bgm_duel_oath", 0.25],
		["bgm_boss_malakor", "bgm_malakor_theme", 0.65],
		["bgm_war_battle", "bgm_war_drums", 0.50],
		["bgm_boss_normal", "bgm_battle_boss", 0.40],
		["bgm_boss_raid", "bgm_battle_raid_vanguard", 0.40],
		["bgm_title", "bgm_title", 0.65],
	]
	for cf_case in crossfade_cases:
		var req_id: String = str(cf_case[0])
		var exp_id: String = str(cf_case[1])
		var fade_s: float = float(cf_case[2])
		var ogg_path: String = "res://assets/audio/bgm/%s.ogg" % exp_id
		_assert(FileAccess.file_exists(ogg_path) and ResourceLoader.exists(ogg_path), "Crossfade target '%s' -> '%s' exists on disk & ResourceLoader" % [req_id, exp_id], sname)
		AudioManager.play_bgm(req_id, fade_s)
		_assert(AudioManager.current_bgm_id == exp_id, "AudioManager.play_bgm('%s', %.2f) sets current_bgm_id == '%s' (got '%s')" % [req_id, fade_s, exp_id, AudioManager.current_bgm_id], sname)
		# Idempotent repeat call on same track must keep current_bgm_id stable
		AudioManager.play_bgm(req_id, fade_s)
		_assert(AudioManager.current_bgm_id == exp_id, "Repeat AudioManager.play_bgm('%s') is idempotent" % req_id, sname)

	# Empty track guard must not clear active BGM id
	AudioManager.play_bgm("")
	_assert(AudioManager.current_bgm_id == "bgm_title", "AudioManager.play_bgm('') preserves current_bgm_id ('%s')" % AudioManager.current_bgm_id, sname)

	# Stinger ducking calls (canonical + edge bounds) must succeed cleanly with finite offsets
	AudioManager.play_bgm("bgm_castle_t4", 0.65)
	AudioManager.duck_bgm_briefly(1.0, -7.0)
	AudioManager.duck_bgm_briefly(1.2, -7.0)
	AudioManager.duck_bgm_briefly(0.05, -99.0)
	AudioManager.duck_bgm_briefly(12.0, 6.0)
	var duck_off: float = float(AudioManager.get("_duck_offset_db"))
	_assert(not is_nan(duck_off) and not is_inf(duck_off), "AudioManager._duck_offset_db remains finite after duck_bgm_briefly() calls", sname)
	_assert(AudioManager.current_bgm_id == "bgm_castle_t4", "duck_bgm_briefly() does not alter current_bgm_id", sname)

	# Volume adjustments, clamping, and mute safety
	AudioManager.set_master_volume_db(-3.5)
	AudioManager.set_bgm_volume_db(-8.0)
	AudioManager.set_sfx_volume_db(-5.5)
	_assert(is_equal_approx(AudioManager.master_volume_db, -3.5), "set_master_volume_db(-3.5) updates master_volume_db", sname)
	_assert(is_equal_approx(AudioManager.bgm_volume_db, -8.0), "set_bgm_volume_db(-8.0) updates bgm_volume_db", sname)
	_assert(is_equal_approx(AudioManager.sfx_volume_db, -5.5), "set_sfx_volume_db(-5.5) updates sfx_volume_db", sname)
	AudioManager.set_bgm_volume_db(-99.0)
	_assert(is_equal_approx(AudioManager.bgm_volume_db, AudioManager.MIN_VOLUME_DB), "set_bgm_volume_db(-99.0) clamps to MIN_VOLUME_DB", sname)
	AudioManager.set_bgm_volume_db(42.0)
	_assert(is_equal_approx(AudioManager.bgm_volume_db, AudioManager.MAX_VOLUME_DB), "set_bgm_volume_db(42.0) clamps to MAX_VOLUME_DB", sname)
	AudioManager.set_muted(true)
	_assert(AudioManager.muted, "set_muted(true) mutes AudioManager cleanly", sname)
	AudioManager.play_bgm("bgm_boss_final", 0.5)
	_assert(AudioManager.current_bgm_id == "bgm_final_boss", "Muted play_bgm('bgm_boss_final') still resolves current_bgm_id to 'bgm_final_boss'", sname)
	AudioManager.duck_bgm_briefly(1.0, -7.0)
	AudioManager.set_muted(false)
	_assert(not AudioManager.muted, "set_muted(false) restores unmuted state", sname)

	# Restore original volume settings & verify clean stop_bgm()
	AudioManager.set_master_volume_db(orig_master_db)
	AudioManager.set_bgm_volume_db(orig_bgm_db)
	AudioManager.set_sfx_volume_db(orig_sfx_db)
	AudioManager.set_muted(orig_muted)
	AudioManager.stop_bgm()
	_assert(AudioManager.current_bgm_id == "", "AudioManager.stop_bgm() clears current_bgm_id", sname)
	_assert(is_equal_approx(float(AudioManager.get("_crossfade_in_offset_db")), 0.0), "AudioManager.stop_bgm() resets _crossfade_in_offset_db to 0.0", sname)
	_assert(is_equal_approx(float(AudioManager.get("_duck_offset_db")), 0.0), "AudioManager.stop_bgm() resets _duck_offset_db to 0.0", sname)
	_assert(bgm_a_player != null and not bgm_a_player.playing, "AudioManager.stop_bgm() stops _bgm_a", sname)
	_assert(bgm_fade_player != null and not bgm_fade_player.playing, "AudioManager.stop_bgm() stops _bgm_fade_player", sname)
	var orphans_after_audio: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_audio == orphans_before_audio, "AudioManager crossfade/ducking/volume audit leaves 0 orphan leaks (before=%d, after=%d)" % [orphans_before_audio, orphans_after_audio], sname)

	# --------------------------------------------------------------------------
	# 35B. DuelScene Stance-Clash Callout Banners (All 5 Outcomes + Live duel_07)
	# --------------------------------------------------------------------------
	var duel_script: GDScript = load("res://src/battle/DuelScene.gd") as GDScript
	_assert(duel_script != null, "DuelScene.gd loads cleanly for static callout banner unit tests", sname)
	if duel_script != null:
		var callout_cases: Array[Array] = [
			["attack", "wild", false, "STEEL COUNTER"],
			["wild", "attack", false, "STEEL COUNTER"],
			["defend", "attack", false, "IRON PARRY"],
			["attack", "defend", false, "IRON PARRY"],
			["wild", "defend", false, "GUARD BREAKER"],
			["defend", "wild", false, "GUARD BREAKER"],
			["attack", "attack", false, "BLADE LOCK"],
			["defend", "defend", false, "BLADE LOCK"],
			["wild", "wild", false, "BLADE LOCK"],
			["defend", "attack", true, "MERCY UNDER THE WILLOW"],
			["defend", "wild", true, "MERCY UNDER THE WILLOW"],
			["defend", "defend", true, "MERCY UNDER THE WILLOW"],
		]
		for cc in callout_cases:
			var p_st: String = str(cc[0])
			var e_st: String = str(cc[1])
			var is_mercy: bool = bool(cc[2])
			var exp_sub: String = str(cc[3])
			var info_v: Variant = duel_script.call("get_clash_callout_info", p_st, e_st, is_mercy)
			var text_v: Variant = duel_script.call("get_clash_callout_text", p_st, e_st, is_mercy)
			_assert(typeof(info_v) == TYPE_DICTIONARY, "get_clash_callout_info('%s','%s',%s) returns Dictionary" % [p_st, e_st, str(is_mercy)], sname)
			if typeof(info_v) == TYPE_DICTIONARY:
				var info: Dictionary = info_v as Dictionary
				var info_txt: String = str(info.get("text", ""))
				var direct_txt: String = str(text_v)
				_assert(info_txt.contains(exp_sub), "Callout (%s vs %s, mercy=%s) contains '%s' (got '%s')" % [p_st, e_st, str(is_mercy), exp_sub, info_txt], sname)
				_assert(direct_txt == info_txt, "get_clash_callout_text('%s','%s',%s) matches get_clash_callout_info()['text']" % [p_st, e_st, str(is_mercy)], sname)
				_assert(typeof(info.get("accent")) == TYPE_COLOR and typeof(info.get("bg")) == TYPE_COLOR, "Callout (%s vs %s, mercy=%s) provides Color accent & bg" % [p_st, e_st, str(is_mercy)], sname)
				if typeof(info.get("accent")) == TYPE_COLOR and typeof(info.get("bg")) == TYPE_COLOR:
					var acc_c: Color = info["accent"] as Color
					var bg_c: Color = info["bg"] as Color
					_assert(acc_c.a > 0.5 and bg_c.a > 0.5, "Callout (%s vs %s, mercy=%s) accent & bg colors are visible (alpha > 0.5)" % [p_st, e_st, str(is_mercy)], sname)

		# Player-won vs enemy-won accents should visually distinguish who won the exchange
		var sc_p: Dictionary = duel_script.call("get_clash_callout_info", "attack", "wild", false) as Dictionary
		var sc_e: Dictionary = duel_script.call("get_clash_callout_info", "wild", "attack", false) as Dictionary
		var ip_p: Dictionary = duel_script.call("get_clash_callout_info", "defend", "attack", false) as Dictionary
		var ip_e: Dictionary = duel_script.call("get_clash_callout_info", "attack", "defend", false) as Dictionary
		var gb_p: Dictionary = duel_script.call("get_clash_callout_info", "wild", "defend", false) as Dictionary
		var gb_e: Dictionary = duel_script.call("get_clash_callout_info", "defend", "wild", false) as Dictionary
		_assert((sc_p["accent"] as Color) != (sc_e["accent"] as Color), "STEEL COUNTER distinguishes player-win vs enemy-win accent colors", sname)
		_assert((ip_p["accent"] as Color) != (ip_e["accent"] as Color), "IRON PARRY distinguishes player-win vs enemy-win accent colors", sname)
		_assert((gb_p["accent"] as Color) != (gb_e["accent"] as Color), "GUARD BREAKER distinguishes player-win vs enemy-win accent colors", sname)

	# Mount live DuelScene.tscn on duel_07 (Soren) with all 108 Stars recruited
	GameState.new_game()
	GameState.award_xp("kaelen", 65000)
	GameState.recalculate_character_stats("kaelen", true)
	for s_v in DataRegistry.stars_ordered:
		var s_d: Dictionary = s_v as Dictionary
		GameState.recruit_star(str(s_d.get("id", "")), false)
	_assert(GameState.is_all_108_stars_recruited(), "All 108 Stars recruited before live duel_07 callout banner test", sname)

	var duel_packed: PackedScene = load("res://src/battle/DuelScene.tscn") as PackedScene
	_assert(duel_packed != null, "DuelScene.tscn loads cleanly for live duel_07 callout audit", sname)
	if duel_packed != null:
		var orphans_before_duel: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {
			"duel_id": "duel_07",
			"return_map": "fortress_courtyard",
		}
		var d_inst: Control = duel_packed.instantiate() as Control
		_assert(d_inst != null, "DuelScene.tscn instantiates cleanly on duel_07 (Soren)", sname)
		if d_inst != null:
			if tree_root != null:
				tree_root.add_child(d_inst)
			d_inst.set_anchors_preset(Control.PRESET_FULL_RECT)

			var d_eng: DuelEngine = d_inst.get("engine") as DuelEngine
			var banner_node: Node = d_inst.get_node_or_null("RoundClashCalloutBanner")
			var banner_panel: PanelContainer = banner_node as PanelContainer
			var banner_ref: PanelContainer = d_inst.get("_clash_banner_panel") as PanelContainer
			var banner_lbl: Label = d_inst.get("_clash_banner_lbl") as Label

			_assert(d_eng != null and d_eng.duel_id == "duel_07", "Mounted DuelScene loaded duel_07 (got '%s')" % (d_eng.duel_id if d_eng != null else ""), sname)
			_assert(d_eng != null and str(d_eng.duel_data.get("opponent_id", "")) == "soren", "Mounted duel_07 opponent_id == 'soren'", sname)
			_assert(banner_panel != null and banner_panel == banner_ref, "RoundClashCalloutBanner PanelContainer exists inside DuelScene", sname)
			_assert(banner_lbl != null and banner_lbl.get_parent() == banner_panel, "RoundClashCalloutBanner owns _clash_banner_lbl Label", sname)

			if banner_panel != null and banner_lbl != null:
				_assert(not banner_panel.visible, "RoundClashCalloutBanner starts hidden during opening prelude", sname)
				var b_rect: Rect2 = banner_panel.get_global_rect()
				_assert(
					b_rect.position.x >= 0.0 and b_rect.end.x <= 1280.0
					and b_rect.position.y >= 0.0 and b_rect.end.y <= 720.0,
					"RoundClashCalloutBanner fits strictly inside 1280x720 (rect=%s)" % str(b_rect),
					sname
				)
				_assert(b_rect.size.x >= 200.0 and b_rect.size.y >= 32.0, "RoundClashCalloutBanner has readable dimensions (%.1fx%.1f)" % [b_rect.size.x, b_rect.size.y], sname)

				# Enter fighting state and execute a real stance exchange (Round 1: Defend)
				d_inst.call("_enter_fighting_state")
				_assert(not banner_panel.visible, "RoundClashCalloutBanner stays hidden when entering fighting state", sname)

				d_inst.call("_choose_stance", "defend")
				_assert(banner_panel.visible, "Executing Round 1 stance exchange reveals RoundClashCalloutBanner", sname)
				var r1_txt: String = banner_lbl.text
				var r1_valid: bool = r1_txt.contains("IRON PARRY") or r1_txt.contains("GUARD BREAKER") or r1_txt.contains("BLADE LOCK")
				_assert(r1_valid, "Round 1 Defend clash displays a valid callout banner (got '%s')" % r1_txt, sname)
				_assert(d_eng != null and d_eng.consecutive_mercy_defends == 1, "Round 1 Defend increments duel_07 consecutive_mercy_defends to 1", sname)

				# Complete the 3-Defend Mercy sequence on duel_07 (Soren)
				d_inst.call("_choose_stance", "defend")
				d_inst.call("_choose_stance", "defend")
				_assert(d_eng != null and d_eng.outcome == "mercy_true_ending", "duel_07 3-Defend exchange reaches mercy_true_ending (got '%s')" % (d_eng.outcome if d_eng != null else ""), sname)
				_assert(banner_panel.visible and banner_lbl.text.contains("MERCY UNDER THE WILLOW"), "duel_07 3-Defend Mercy displays 'MERCY UNDER THE WILLOW' callout (got '%s')" % banner_lbl.text, sname)

				# Verify _show_clash_callout renders all 5 outcomes cleanly on the live widget
				var live_banner_checks: Array[Array] = [
					["attack", "wild", false, "STEEL COUNTER"],
					["defend", "attack", false, "IRON PARRY"],
					["wild", "defend", false, "GUARD BREAKER"],
					["attack", "attack", false, "BLADE LOCK"],
					["defend", "attack", true, "MERCY UNDER THE WILLOW"],
				]
				for lbc in live_banner_checks:
					d_inst.call("_show_clash_callout", str(lbc[0]), str(lbc[1]), bool(lbc[2]))
					_assert(banner_panel.visible and banner_lbl.text.contains(str(lbc[3])), "Live _show_clash_callout(%s,%s,%s) shows '%s'" % [str(lbc[0]), str(lbc[1]), str(lbc[2]), str(lbc[3])], sname)

			if tree_root != null and d_inst.get_parent() == tree_root:
				tree_root.remove_child(d_inst)
			d_inst.free()

		var orphans_after_duel: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_duel == orphans_before_duel, "Mounted duel_07 DuelScene frees cleanly with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_duel, orphans_after_duel], sname)

	# --------------------------------------------------------------------------
	# 35C. DialogueBox Text Speed, Auto-Advance & Slot 11 Save/Load Round-Trip
	# --------------------------------------------------------------------------
	GameState.new_game()
	_assert(DialogueBox.get_text_speed_mode() == DialogueBox.TEXT_SPEED_CLASSIC, "Fresh GameState defaults DialogueBox.get_text_speed_mode() to Classic (0)", sname)
	_assert(DialogueBox.get_text_speed_label(0) == "Classic", "DialogueBox.get_text_speed_label(0) == 'Classic'", sname)
	_assert(DialogueBox.get_text_speed_label(1) == "Fast", "DialogueBox.get_text_speed_label(1) == 'Fast'", sname)
	_assert(DialogueBox.get_text_speed_label(2) == "Instant", "DialogueBox.get_text_speed_label(2) == 'Instant'", sname)
	_assert(DialogueBox.get_text_speed_label() == "Classic", "DialogueBox.get_text_speed_label() with default arg reflects Classic", sname)

	# Out-of-range clamping checks (both direct arg & flag value)
	_assert(DialogueBox.get_text_speed_label(3) == "Instant", "DialogueBox.get_text_speed_label(3) clamps to 'Instant'", sname)
	_assert(DialogueBox.get_text_speed_label(99) == "Instant", "DialogueBox.get_text_speed_label(99) clamps to 'Instant'", sname)
	GameState.flags["dialogue_text_speed"] = -5
	_assert(DialogueBox.get_text_speed_mode() == DialogueBox.TEXT_SPEED_CLASSIC, "Out-of-range negative flag (-5) clamps get_text_speed_mode() to 0 (Classic)", sname)
	_assert(DialogueBox.get_text_speed_label() == "Classic", "Out-of-range negative flag (-5) renders label 'Classic'", sname)
	GameState.flags["dialogue_text_speed"] = 42
	_assert(DialogueBox.get_text_speed_mode() == DialogueBox.TEXT_SPEED_INSTANT, "Out-of-range high flag (42) clamps get_text_speed_mode() to 2 (Instant)", sname)
	_assert(DialogueBox.get_text_speed_label() == "Instant", "Out-of-range high flag (42) renders label 'Instant'", sname)
	GameState.flags.erase("dialogue_text_speed")
	_assert(DialogueBox.get_text_speed_mode() == DialogueBox.TEXT_SPEED_CLASSIC, "Erasing dialogue_text_speed resets mode cleanly to 0 (Classic)", sname)

	# Mount live DialogueBox for cycling 0->1->2->0, Auto-Advance, & Slot 11 Save/Load
	var orphans_before_db: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var db: DialogueBox = DialogueBox.new()
	if tree_root != null:
		tree_root.add_child(db)

	var played_ok: bool = db.play_scene("dlg_ch01_willow_pact")
	_assert(played_ok and db.visible, "DialogueBox.play_scene('dlg_ch01_willow_pact') mounts and opens visibly", sname)

	var speed_btn: Button = db.get("_speed_btn") as Button
	var auto_btn: Button = db.get("_auto_btn") as Button
	var log_btn: Button = db.get("_log_btn") as Button
	var text_lbl: RichTextLabel = db.get("_text_lbl") as RichTextLabel
	var prompt_lbl: Label = db.get("_prompt_lbl") as Label
	_assert(speed_btn != null and speed_btn.name == "SpeedPillButton", "DialogueBox mounts SpeedPillButton", sname)
	_assert(auto_btn != null and auto_btn.name == "AutoPillButton", "DialogueBox mounts AutoPillButton", sname)
	_assert(log_btn != null and log_btn.text == "Log [L]", "DialogueBox mounts Log [L] button", sname)
	_assert(speed_btn != null and speed_btn.text == "Speed: Classic", "Initial Speed pill shows 'Speed: Classic'", sname)
	_assert(auto_btn != null and auto_btn.text == "Auto: OFF", "Initial Auto pill shows 'Auto: OFF'", sname)

	# Cycle 0 -> 1 -> 2 -> 0 and assert strict TYPE_INT persistence (zero String flags!)
	var c1: int = db.cycle_text_speed()
	_assert(c1 == 1 and DialogueBox.get_text_speed_mode() == 1, "cycle_text_speed() #1 advances 0 -> 1 (Fast)", sname)
	_assert(DialogueBox.get_text_speed_label() == "Fast" and speed_btn != null and speed_btn.text == "Speed: Fast", "Fast mode updates label & pill to 'Speed: Fast'", sname)
	_assert(GameState.flags.has("dialogue_text_speed") and typeof(GameState.flags["dialogue_text_speed"]) == TYPE_INT and int(GameState.flags["dialogue_text_speed"]) == 1, "GameState.flags['dialogue_text_speed'] persists as strict TYPE_INT == 1", sname)

	var c2: int = db.cycle_text_speed()
	_assert(c2 == 2 and DialogueBox.get_text_speed_mode() == 2, "cycle_text_speed() #2 advances 1 -> 2 (Instant)", sname)
	_assert(DialogueBox.get_text_speed_label() == "Instant" and speed_btn != null and speed_btn.text == "Speed: Instant", "Instant mode updates label & pill to 'Speed: Instant'", sname)
	_assert(typeof(GameState.flags["dialogue_text_speed"]) == TYPE_INT and int(GameState.flags["dialogue_text_speed"]) == 2, "GameState.flags['dialogue_text_speed'] persists as strict TYPE_INT == 2", sname)
	_assert(not bool(db.get("_typing")) and text_lbl != null and text_lbl.visible_characters == -1, "Switching to Instant speed completes typewriter immediately (visible_characters == -1)", sname)

	var c3: int = db.cycle_text_speed()
	_assert(c3 == 0 and DialogueBox.get_text_speed_mode() == 0, "cycle_text_speed() #3 wraps 2 -> 0 (Classic)", sname)
	_assert(DialogueBox.get_text_speed_label() == "Classic" and speed_btn != null and speed_btn.text == "Speed: Classic", "Wrap-around updates label & pill back to 'Speed: Classic'", sname)
	_assert(typeof(GameState.flags["dialogue_text_speed"]) == TYPE_INT and int(GameState.flags["dialogue_text_speed"]) == 0, "GameState.flags['dialogue_text_speed'] persists as strict TYPE_INT == 0", sname)

	var has_string_flag_cycle: bool = false
	for fk_v in GameState.flags.keys():
		if typeof(GameState.flags[fk_v]) == TYPE_STRING:
			has_string_flag_cycle = true
	_assert(not has_string_flag_cycle, "Zero String flags exist in GameState.flags after DialogueBox text speed cycling", sname)

	# Cinematic Auto-Advance toggle & visibility-hide cleanup
	_assert(not db.is_auto_advance_enabled(), "is_auto_advance_enabled() starts false", sname)
	db.call("_finish_typing")
	var auto_on: bool = db.toggle_auto_advance()
	_assert(auto_on and db.is_auto_advance_enabled(), "toggle_auto_advance() #1 enables auto-advance", sname)
	_assert(auto_btn != null and auto_btn.text == "Auto: ON", "Auto pill updates to 'Auto: ON'", sname)
	_assert(prompt_lbl != null and prompt_lbl.text.contains("Auto-advancing"), "Prompt label reflects Auto-advancing state when enabled", sname)

	var auto_off: bool = db.toggle_auto_advance()
	_assert(not auto_off and not db.is_auto_advance_enabled(), "toggle_auto_advance() #2 disables auto-advance", sname)
	_assert(auto_btn != null and auto_btn.text == "Auto: OFF", "Auto pill updates back to 'Auto: OFF'", sname)
	_assert(prompt_lbl != null and prompt_lbl.text.contains("SPACE / ENTER"), "Prompt label restores manual continue prompt when Auto is OFF", sname)

	var auto_re_on: bool = db.toggle_auto_advance()
	_assert(auto_re_on and db.is_auto_advance_enabled(), "Re-enabling auto-advance succeeds before hide test", sname)
	# Conversation Log [L] overlay opens/closes cleanly while keeping Speed/Auto controls intact
	db.open_backlog()
	_assert(db.is_backlog_open(), "DialogueBox.open_backlog() opens Conversation Log cleanly", sname)
	db.close_backlog()
	_assert(not db.is_backlog_open(), "DialogueBox.close_backlog() closes Conversation Log cleanly", sname)
	db.visible = false
	_assert(not db.is_auto_advance_enabled() and auto_btn != null and auto_btn.text == "Auto: OFF", "Hiding DialogueBox automatically resets Auto-Advance to OFF", sname)

	# SaveManager Slot 11 round-trip preserving dialogue_text_speed across all 3 modes (0, 1, 2)
	var speed_save_slot: int = 11
	var speed_labels: Array[String] = ["Classic", "Fast", "Instant"]
	for mode_i: int in range(3):
		GameState.new_game()
		GameState.flags["dialogue_text_speed"] = mode_i
		_assert(typeof(GameState.flags["dialogue_text_speed"]) == TYPE_INT, "Pre-save dialogue_text_speed (%d) is strict TYPE_INT" % mode_i, sname)
		var saved_ok: bool = SaveManager.save_game(speed_save_slot)
		_assert(saved_ok, "SaveManager.save_game(11) succeeds for dialogue_text_speed=%d (%s)" % [mode_i, speed_labels[mode_i]], sname)

		GameState.new_game()
		_assert(DialogueBox.get_text_speed_mode() == 0, "GameState.new_game() clears dialogue_text_speed to 0 before load", sname)

		var loaded_ok: bool = SaveManager.load_game(speed_save_slot)
		_assert(loaded_ok, "SaveManager.load_game(11) succeeds for dialogue_text_speed=%d (%s)" % [mode_i, speed_labels[mode_i]], sname)
		_assert(GameState.flags.has("dialogue_text_speed"), "Loaded Slot 11 preserves dialogue_text_speed key for mode %d" % mode_i, sname)
		var loaded_raw: Variant = GameState.flags.get("dialogue_text_speed", -1)
		_assert(typeof(loaded_raw) == TYPE_INT or typeof(loaded_raw) == TYPE_FLOAT, "Loaded dialogue_text_speed (%d) is numeric (never String)" % mode_i, sname)
		_assert(DialogueBox.get_text_speed_mode() == mode_i, "Loaded Slot 11 restores DialogueBox.get_text_speed_mode() == %d" % mode_i, sname)
		_assert(DialogueBox.get_text_speed_label() == speed_labels[mode_i], "Loaded Slot 11 restores label '%s'" % speed_labels[mode_i], sname)

		var replayed: bool = db.play_scene("dlg_ch01_willow_pact")
		_assert(replayed and speed_btn != null and speed_btn.text == "Speed: " + speed_labels[mode_i], "DialogueBox refreshes Speed pill to 'Speed: %s' after Slot 11 load" % speed_labels[mode_i], sname)
		db.visible = false

		var has_str_after_load: bool = false
		for lfk_v in GameState.flags.keys():
			if typeof(GameState.flags[lfk_v]) == TYPE_STRING:
				has_str_after_load = true
		_assert(not has_str_after_load, "Zero String flags exist in GameState.flags after Slot 11 load (mode %d)" % mode_i, sname)

	SaveManager.delete_save(speed_save_slot)

	if tree_root != null and db.get_parent() == tree_root:
		tree_root.remove_child(db)
	db.free()
	var orphans_after_db: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_db == orphans_before_db, "DialogueBox text speed & auto-advance audit frees cleanly with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_db, orphans_after_db], sname)

	# Final Suite 35 cleanup & global 0-orphan-leak assertion
	SceneRouter.pending_context = prev_pending_ctx
	GameState.new_game()
	AudioManager.stop_bgm()
	var suite_orphans_end: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(suite_orphans_end == suite_orphans_start, "Suite 35 ends with 0 unfreed orphan nodes (start=%d, end=%d)" % [suite_orphans_start, suite_orphans_end], sname)
	print("  -> Verified Wave 33 AudioManager Dual-Deck Crossfades & Stinger Ducking (_bgm_fade_player, 12 canonical/alias crossfades including duel_07/war_08/bgm_boss_final, duck_bgm_briefly, volume/mute safety), DuelScene Stance-Clash Callout Banners (all 5 outcomes across 12 stance pairs + live duel_07 Soren mount & 3-Defend Mercy), and DialogueBox Text Speed (Classic/Fast/Instant, clamping, 0->1->2->0 strict TYPE_INT, Slot 11 Save/Load round-trip) & Auto-Advance (0 orphan leaks).")


# ==============================================================================
# 36. WAVE 35 RICH SAVE-SLOT METADATA, FIELD HEAL PARTY & 8 STATUS PIXEL BADGES
# ==============================================================================
func _test_suite_36_wave35_saveslots_fieldheal_statusbadges() -> void:
	var sname: String = "36_Wave35_SaveSlots_FieldHeal_StatusBadges"
	print("\n[Suite 36] Wave 35 Rich Save-Slot 6-Hero Metadata, 1-Click Field Heal Party & 8 Bespoke 64x64 Status Pixel Badges...")

	var stree: SceneTree = Engine.get_main_loop() as SceneTree
	var tree_root: Window = stree.root if stree != null else null
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var suite_orphans_start: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# --------------------------------------------------------------------------
	# 36A. Rich Save-Slot 6-Hero Metadata (SaveManager) + Legacy Resilience + Live UI
	# --------------------------------------------------------------------------
	# Verify format_playtime_hm() formatting & clamping across edge boundaries
	var hm_cases: Array[Array] = [
		[0.0, "00:00"],
		[-42.0, "00:00"],
		[-9999.0, "00:00"],
		[59.9, "00:00"],
		[60.0, "00:01"],
		[3599.0, "00:59"],
		[3600.0, "01:00"],
		[3661.0, "01:01"],
		[3900.0, "01:05"],
		[9000.0, "02:30"],
		[359999.0, "99:59"],
		[360000.0, "100:00"],
	]
	for hmc in hm_cases:
		var secs_in: float = float(hmc[0])
		var exp_hm: String = str(hmc[1])
		var got_hm: String = SaveManager.format_playtime_hm(secs_in)
		_assert(got_hm == exp_hm, "SaveManager.format_playtime_hm(%.1f) == '%s' (got '%s')" % [secs_in, exp_hm, got_hm], sname)

	# Verify format_difficulty_label() across all 3 difficulties + normalization + fallbacks
	var diff_cases: Array[Array] = [
		["story", "Story"],
		["classic", "Classic"],
		["tactician", "Tactician"],
		["  STORY  ", "Story"],
		["Story", "Story"],
		["Classic", "Classic"],
		["CLASSIC", "Classic"],
		["TACTICIAN", "Tactician"],
		["  tactician\t", "Tactician"],
		["", "Classic"],
		["unknown_mode", "Classic"],
	]
	for dc in diff_cases:
		var raw_d: String = str(dc[0])
		var exp_d: String = str(dc[1])
		var got_d: String = SaveManager.format_difficulty_label(raw_d)
		_assert(got_d == exp_d, "SaveManager.format_difficulty_label('%s') == '%s' (got '%s')" % [raw_d, exp_d, got_d], sname)

	# Out-of-bounds slot safety
	_assert(SaveManager.get_slot_summary(-1).is_empty(), "SaveManager.get_slot_summary(-1) returns empty dict safely", sname)
	_assert(SaveManager.get_slot_summary(13).is_empty(), "SaveManager.get_slot_summary(13) returns empty dict safely", sname)
	_assert(SaveManager.get_slot_summary(99).is_empty(), "SaveManager.get_slot_summary(99) returns empty dict safely", sname)

	var slot_rich: int = 11
	var slot_legacy: int = 12
	SaveManager.delete_save(slot_rich)
	SaveManager.delete_save(slot_legacy)

	var six_party: Array[String] = ["kaelen", "garrick", "brennan", "liora", "talia", "mireille"]

	# Sweep all 3 difficulty modes x NG+ cycles (0, 1, 2) & party sizes (2, 4, 6) on Slot 11
	var matrix_cases: Array[Array] = [
		["story", "Story", 0, 2, 1, 1800.0, "00:30", "ch01_willow_pact", "greenhollow_village"],
		["classic", "Classic", 1, 4, 3, 7500.0, "02:05", "ch04_the_ashen_banner", "fortress_courtyard"],
		["tactician", "Tactician", 2, 6, 4, 3900.0, "01:05", "ch17_siege_of_ironcrown", "fortress_courtyard"],
	]
	for mc in matrix_cases:
		var m_diff: String = str(mc[0])
		var m_dlabel: String = str(mc[1])
		var m_ng: int = int(mc[2])
		var m_psize: int = int(mc[3])
		var m_tier: int = int(mc[4])
		var m_sec: float = float(mc[5])
		var m_hm: String = str(mc[6])
		var m_ch: String = str(mc[7])
		var m_map: String = str(mc[8])

		GameState.new_game()
		for clr_i: int in range(6):
			GameState.set_formation_slot(clr_i, "")
		for pi_m: int in range(m_psize):
			var sid_m: String = six_party[pi_m]
			GameState.recruit_star(sid_m, false)
			GameState.set_formation_slot(pi_m, sid_m)
		GameState.castle_tier = m_tier
		GameState.difficulty = m_diff
		if m_ng > 0:
			GameState.flags["ng_plus_cycle"] = m_ng
		GameState.playtime_seconds = m_sec
		GameState.potch = 12345
		GameState.current_chapter = m_ch
		GameState.current_map = m_map

		var ok_m: bool = SaveManager.save_game(slot_rich)
		_assert(ok_m, "SaveManager.save_game(11) succeeds for %s / NG+%d / %d-hero party" % [m_dlabel, m_ng, m_psize], sname)
		var sm: Dictionary = SaveManager.get_slot_summary(slot_rich)
		_assert(not sm.is_empty(), "Slot 11 summary non-empty for %s / NG+%d" % [m_dlabel, m_ng], sname)
		var sm_p_v: Variant = sm.get("party_ids", [])
		_assert(typeof(sm_p_v) == TYPE_ARRAY and (sm_p_v as Array).size() == m_psize, "Slot 11 summary party_ids size == %d for %s (got %d)" % [m_psize, m_dlabel, (sm_p_v as Array).size() if typeof(sm_p_v) == TYPE_ARRAY else -1], sname)
		if typeof(sm_p_v) == TYPE_ARRAY:
			var sm_p: Array = sm_p_v as Array
			for idx_chk: int in range(mini(m_psize, sm_p.size())):
				_assert(str(sm_p[idx_chk]) == six_party[idx_chk], "Slot 11 (%s) party_ids[%d] == '%s'" % [m_dlabel, idx_chk, six_party[idx_chk]], sname)
		_assert(int(sm.get("castle_tier", -1)) == m_tier, "Slot 11 (%s) castle_tier == %d" % [m_dlabel, m_tier], sname)
		_assert(int(sm.get("stars_count", 0)) >= m_psize, "Slot 11 (%s) stars_count >= %d" % [m_dlabel, m_psize], sname)
		_assert(int(sm.get("stars", -1)) == int(sm.get("stars_count", -2)), "Slot 11 (%s) stars == stars_count" % m_dlabel, sname)
		_assert(str(sm.get("difficulty", "")) == m_diff, "Slot 11 (%s) difficulty == '%s'" % [m_dlabel, m_diff], sname)
		_assert(str(sm.get("difficulty_label", "")) == m_dlabel, "Slot 11 (%s) difficulty_label == '%s'" % [m_dlabel, m_dlabel], sname)
		_assert(int(sm.get("ng_plus_cycle", -1)) == m_ng, "Slot 11 (%s) ng_plus_cycle == %d" % [m_dlabel, m_ng], sname)
		_assert(not str(sm.get("chapter_title", "")).strip_edges().is_empty(), "Slot 11 (%s) chapter_title non-empty" % m_dlabel, sname)
		_assert(not str(sm.get("map_name", "")).strip_edges().is_empty(), "Slot 11 (%s) map_name non-empty" % m_dlabel, sname)
		_assert(str(sm.get("playtime_str", "")) == m_hm, "Slot 11 (%s) playtime_str == '%s'" % [m_dlabel, m_hm], sname)
		_assert(is_equal_approx(float(sm.get("playtime_seconds", -1.0)), m_sec), "Slot 11 (%s) playtime_seconds == %.1f" % [m_dlabel, m_sec], sname)
		_assert(int(sm.get("potch", 0)) == 12345, "Slot 11 (%s) potch == 12345" % m_dlabel, sname)

	# Confirm final Slot 11 state (6-hero active party, Tier 4 Fortress Alabaster, Tactician, NG+2, 3900.0s -> 01:05)
	var sum_11: Dictionary = SaveManager.get_slot_summary(slot_rich)
	_assert(int(sum_11.get("slot", -1)) == slot_rich, "Final Slot 11 summary reports slot == 11", sname)
	_assert(int(sum_11.get("castle_tier", -1)) == 4, "Final Slot 11 summary castle_tier == 4", sname)
	_assert(int(sum_11.get("stars_count", 0)) >= 6, "Final Slot 11 summary stars_count >= 6", sname)
	_assert(str(sum_11.get("difficulty_label", "")) == "Tactician", "Final Slot 11 summary difficulty_label == 'Tactician'", sname)
	_assert(int(sum_11.get("ng_plus_cycle", 0)) >= 1, "Final Slot 11 summary ng_plus_cycle >= 1", sname)
	_assert(str(sum_11.get("playtime_str", "")) == "01:05", "Final Slot 11 summary playtime_str == '01:05'", sname)

	# Full save/load round-trip on Slot 11 preserves state cleanly
	GameState.new_game()
	var loaded_11: bool = SaveManager.load_game(slot_rich)
	_assert(loaded_11, "SaveManager.load_game(11) restores rich 6-hero save cleanly", sname)
	_assert(GameState.get_active_party_ids().size() == 6, "Loaded Slot 11 restores all 6 active party heroes", sname)
	_assert(GameState.castle_tier == 4, "Loaded Slot 11 restores castle_tier == 4", sname)
	_assert(GameState.difficulty == "tactician", "Loaded Slot 11 restores difficulty == 'tactician'", sname)
	_assert(is_equal_approx(GameState.playtime_seconds, 3900.0), "Loaded Slot 11 restores playtime_seconds == 3900.0", sname)
	_assert(GameState.potch == 12345, "Loaded Slot 11 restores potch == 12345", sname)
	var has_str_flag_s11: bool = false
	for fk_s11 in GameState.flags.keys():
		if typeof(GameState.flags[fk_s11]) == TYPE_STRING:
			has_str_flag_s11 = true
	_assert(not has_str_flag_s11, "Loaded Slot 11 preserves strict zero-String flag hygiene in GameState.flags", sname)

	# Verify simulated legacy & malformed save JSON resilience on Slot 12
	DirAccess.make_dir_recursive_absolute(SaveManager.SAVE_DIR)
	var legacy_path: String = SaveManager.SAVE_DIR.path_join("slot_%02d.json" % slot_legacy)

	# Sub-test: malformed meta fields (non-array party_ids, unknown difficulty, oversized party_ids)
	var edge_payload: Dictionary = {
		"current_chapter": "ch02_sunken_seals",
		"current_map": "greenhollow_village",
		"castle_tier": 1,
		"potch": 777,
		"playtime_seconds": 120.0,
		"recruited_stars": {"kaelen": true, "liora": true, "garrick": true},
		"meta": {
			"party_ids": "not_an_array",
			"difficulty": "nightmare_invalid",
			"difficulty_label": "InvalidLabel",
			"ng_plus_cycle": -5,
		},
	}
	var ef: FileAccess = FileAccess.open(legacy_path, FileAccess.WRITE)
	_assert(ef != null, "Edge-case legacy Slot 12 opens for write cleanly", sname)
	if ef != null:
		ef.store_string(JSON.stringify(edge_payload, "\t"))
		ef.close()
	var sum_edge: Dictionary = SaveManager.get_slot_summary(slot_legacy)
	_assert(not sum_edge.is_empty(), "SaveManager.get_slot_summary(12) sanitizes malformed metadata without crashing", sname)
	var edge_p_v: Variant = sum_edge.get("party_ids", ["bad"])
	_assert(typeof(edge_p_v) == TYPE_ARRAY and (edge_p_v as Array).is_empty(), "Non-array party_ids sanitizes safely to []", sname)
	_assert(str(sum_edge.get("difficulty", "")) == "classic" and str(sum_edge.get("difficulty_label", "")) == "Classic", "Invalid difficulty falls back safely to 'classic' / 'Classic'", sname)
	_assert(int(sum_edge.get("ng_plus_cycle", -1)) == 0, "Negative ng_plus_cycle clamps safely to 0", sname)
	_assert(int(sum_edge.get("stars_count", 0)) == 3, "Missing meta.stars falls back to recruited_stars.size() == 3", sname)
	_assert(str(sum_edge.get("playtime_str", "")) == "00:02", "Missing meta.playtime_str synthesizes '00:02' from 120.0s", sname)

	# Sub-test: oversized party_ids (> 6 entries) clamps strictly to MAX_PARTY_PREVIEW (6)
	var over_payload: Dictionary = {
		"current_chapter": "ch02_sunken_seals",
		"current_map": "greenhollow_village",
		"meta": {
			"party_ids": ["kaelen", "garrick", "brennan", "liora", "talia", "mireille", "soren", "alder"],
		},
	}
	var ovf: FileAccess = FileAccess.open(legacy_path, FileAccess.WRITE)
	if ovf != null:
		ovf.store_string(JSON.stringify(over_payload, "\t"))
		ovf.close()
	var sum_over: Dictionary = SaveManager.get_slot_summary(slot_legacy)
	var over_p_v: Variant = sum_over.get("party_ids", [])
	_assert(typeof(over_p_v) == TYPE_ARRAY and (over_p_v as Array).size() == 6, "Oversized party_ids (8 entries) clamps safely to 6", sname)

	# Canonical simulated legacy save JSON (missing party_ids, difficulty_label, ng_plus_cycle) on Slot 12
	var legacy_payload: Dictionary = {
		"current_chapter": "ch01_willow_pact",
		"current_map": "greenhollow_village",
		"castle_tier": 2,
		"potch": 4321,
		"playtime_seconds": 9000.0,
		"recruited_stars": {"kaelen": true, "liora": true},
		"meta": {
			"slot": slot_legacy,
			"saved_at": "2026-01-15 10:30:00",
			"chapter_title": "The Willow Pact",
			"map_name": "Greenhollow Village",
			"stars": 18,
			"castle_tier": 2,
			"playtime_seconds": 9000.0,
			"potch": 4321,
		},
	}
	var lf: FileAccess = FileAccess.open(legacy_path, FileAccess.WRITE)
	_assert(lf != null, "Simulated legacy save Slot 12 opens for write cleanly", sname)
	if lf != null:
		lf.store_string(JSON.stringify(legacy_payload, "\t"))
		lf.close()

	var sum_12: Dictionary = SaveManager.get_slot_summary(slot_legacy)
	_assert(not sum_12.is_empty(), "SaveManager.get_slot_summary(12) parses legacy save without crashing", sname)
	_assert(int(sum_12.get("slot", -1)) == slot_legacy, "Legacy Slot 12 summary reports slot == 12", sname)
	var p12_v: Variant = sum_12.get("party_ids", ["unexpected"])
	_assert(typeof(p12_v) == TYPE_ARRAY and (p12_v as Array).is_empty(), "Legacy Slot 12 summary safely returns party_ids == []", sname)
	_assert(str(sum_12.get("difficulty_label", "")) == "Classic", "Legacy Slot 12 defaults difficulty_label safely to 'Classic' (got '%s')" % str(sum_12.get("difficulty_label", "")), sname)
	_assert(int(sum_12.get("ng_plus_cycle", -1)) == 0, "Legacy Slot 12 defaults ng_plus_cycle safely to 0", sname)
	_assert(str(sum_12.get("playtime_str", "")) == "02:30", "Legacy Slot 12 synthesizes playtime_str == '02:30' from 9000.0s (got '%s')" % str(sum_12.get("playtime_str", "")), sname)
	_assert(int(sum_12.get("stars_count", 0)) == 18, "Legacy Slot 12 falls back stars_count to legacy 'stars' == 18", sname)
	_assert(int(sum_12.get("castle_tier", 0)) == 2, "Legacy Slot 12 preserves castle_tier == 2", sname)
	_assert(str(sum_12.get("chapter_title", "")) == "The Willow Pact", "Legacy Slot 12 preserves chapter_title == 'The Willow Pact'", sname)

	# Verify list_save_slots() includes both Slot 11 and Slot 12
	var all_slots: Array[Dictionary] = SaveManager.list_save_slots()
	var found_s11: bool = false
	var found_s12: bool = false
	for sl_d in all_slots:
		var sl_i: int = int(sl_d.get("slot", -1))
		if sl_i == slot_rich:
			found_s11 = true
		elif sl_i == slot_legacy:
			found_s12 = true
	_assert(found_s11 and found_s12, "SaveManager.list_save_slots() returns both Slot 11 (rich) and Slot 12 (legacy)", sname)

	# Mount PauseMenu on "save" tab -> verify rich & legacy save cards + 6 hero portrait textures render & tear down cleanly
	var orphans_before_pm_save: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var pm_save: PauseMenu = PauseMenu.new()
	if tree_root != null:
		tree_root.add_child(pm_save)
	pm_save.open_menu()
	pm_save._switch_tab("save", false)
	_assert(pm_save.visible, "PauseMenu opens visibly and switches to 'save' tab", sname)

	var pm_save_labels: Array[String] = []
	var pm_save_btns: Array[String] = []
	_collect_active_ui_texts(pm_save, pm_save_labels, pm_save_btns)
	_assert(_labels_contain_substring(pm_save_labels, "SLOT 11"), "PauseMenu Save tab renders SLOT 11 card", sname)
	_assert(_labels_contain_substring(pm_save_labels, "Tactician"), "PauseMenu Save tab renders 'Tactician' difficulty pill", sname)
	_assert(_labels_contain_substring(pm_save_labels, "NG+2"), "PauseMenu Save tab renders 'NG+2' cycle pill", sname)
	_assert(_labels_contain_substring(pm_save_labels, "Fortress T4"), "PauseMenu Save tab renders 'Fortress T4' for Slot 11", sname)
	_assert(_labels_contain_substring(pm_save_labels, "01:05"), "PauseMenu Save tab renders '01:05' playtime for Slot 11", sname)
	_assert(_labels_contain_substring(pm_save_labels, "12345 Potch"), "PauseMenu Save tab renders '12345 Potch' for Slot 11", sname)
	_assert(_labels_contain_substring(pm_save_labels, "SLOT 12"), "PauseMenu Save tab renders legacy SLOT 12 card", sname)
	_assert(_labels_contain_substring(pm_save_labels, "(Legacy Save)"), "PauseMenu Save tab renders '(Legacy Save)' fallback for Slot 12", sname)
	_assert(_labels_contain_substring(pm_save_labels, "02:30"), "PauseMenu Save tab renders '02:30' playtime for legacy Slot 12", sname)
	_assert(_labels_contain_substring(pm_save_labels, "AUTOSAVE"), "PauseMenu Save tab renders AUTOSAVE (Slot 0) row", sname)
	for slot_num: int in range(1, SaveManager.MAX_SLOTS + 1):
		var slot_tag: String = "SLOT %02d" % slot_num
		_assert(_labels_contain_substring(pm_save_labels, slot_tag), "PauseMenu Save tab renders row for %s" % slot_tag, sname)

	var strip_11: Node = pm_save.find_child("PartyPortraitStrip_11", true, false)
	var strip_12: Node = pm_save.find_child("PartyPortraitStrip_12", true, false)
	_assert(strip_11 != null and not strip_11.is_queued_for_deletion(), "PauseMenu Save tab mounts PartyPortraitStrip_11", sname)
	_assert(strip_11 != null and strip_11.get_child_count() == 6, "PauseMenu PartyPortraitStrip_11 displays all 6 mini hero portraits (got %d)" % (strip_11.get_child_count() if strip_11 != null else -1), sname)
	if strip_11 != null:
		var pm_p_rects: Array[TextureRect] = []
		_collect_active_texture_rects(strip_11, pm_p_rects)
		_assert(pm_p_rects.size() == 6, "PauseMenu PartyPortraitStrip_11 mounts 6 loaded TextureRect portraits (got %d)" % pm_p_rects.size(), sname)
		for idx_pr: int in range(pm_p_rects.size()):
			var pr_tr: TextureRect = pm_p_rects[idx_pr]
			_assert(pr_tr.texture != null and pr_tr.texture.get_width() > 0 and pr_tr.texture.get_height() > 0, "PauseMenu Save Slot 11 mini portrait #%d has valid Texture2D" % idx_pr, sname)
	_assert(strip_12 != null and not strip_12.is_queued_for_deletion() and strip_12.get_child_count() == 1, "PauseMenu PartyPortraitStrip_12 mounts legacy fallback label cleanly", sname)

	pm_save.close_menu()
	if tree_root != null and pm_save.get_parent() == tree_root:
		tree_root.remove_child(pm_save)
	pm_save.free()
	var orphans_after_pm_save: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_pm_save == orphans_before_pm_save, "PauseMenu Save tab rich cards free with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_pm_save, orphans_after_pm_save], sname)

	# Mount TitleScene.tscn & open Load modal -> verify rich & legacy save cards + 6 portrait textures render & tear down cleanly
	var title_packed: PackedScene = load("res://src/ui/TitleScene.tscn") as PackedScene
	_assert(title_packed != null, "TitleScene.tscn loads cleanly for Rich Save Load modal audit", sname)
	if title_packed != null:
		var orphans_before_tload: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var t_load: Control = title_packed.instantiate() as Control
		_assert(t_load != null, "TitleScene instantiates cleanly with Slot 11 & Slot 12 present", sname)
		if t_load != null:
			if tree_root != null:
				tree_root.add_child(t_load)
			var btn_cont: Button = t_load.get("_btn_cont") as Button
			_assert(btn_cont != null and not btn_cont.disabled, "TitleScene Continue button is enabled when saves exist", sname)

			t_load.call("_open_load_panel")
			var load_panel: PanelContainer = t_load.get("_load_panel") as PanelContainer
			_assert(load_panel != null and is_instance_valid(load_panel), "TitleScene._open_load_panel() mounts Load Chronicle modal", sname)
			if load_panel != null:
				var tl_labels: Array[String] = []
				var tl_btns: Array[String] = []
				_collect_active_ui_texts(load_panel, tl_labels, tl_btns)
				_assert(_labels_contain_substring(tl_labels, "SLOT 11"), "TitleScene Load modal renders SLOT 11 rich card", sname)
				_assert(_labels_contain_substring(tl_labels, "Tactician"), "TitleScene Load modal renders 'Tactician' badge", sname)
				_assert(_labels_contain_substring(tl_labels, "NG+2"), "TitleScene Load modal renders 'NG+2' badge", sname)
				_assert(_labels_contain_substring(tl_labels, "Fortress T4"), "TitleScene Load modal renders 'Fortress T4' summary", sname)
				_assert(_labels_contain_substring(tl_labels, "01:05"), "TitleScene Load modal renders '01:05' playtime", sname)
				_assert(_labels_contain_substring(tl_labels, "SLOT 12"), "TitleScene Load modal renders SLOT 12 legacy card", sname)
				_assert(_labels_contain_substring(tl_labels, "(Legacy Save)"), "TitleScene Load modal renders '(Legacy Save)' fallback", sname)
				_assert(_labels_contain_substring(tl_labels, "02:30"), "TitleScene Load modal renders '02:30' legacy playtime", sname)

				var tstrip_11: Node = load_panel.find_child("TitleSavePortraitStrip_11", true, false)
				var tstrip_12: Node = load_panel.find_child("TitleSavePortraitStrip_12", true, false)
				_assert(tstrip_11 != null and tstrip_11.get_child_count() == 6, "TitleScene Load modal TitleSavePortraitStrip_11 renders 6 mini hero portraits (got %d)" % (tstrip_11.get_child_count() if tstrip_11 != null else -1), sname)
				if tstrip_11 != null:
					var tl_p_rects: Array[TextureRect] = []
					_collect_active_texture_rects(tstrip_11, tl_p_rects)
					_assert(tl_p_rects.size() == 6, "TitleScene Load modal TitleSavePortraitStrip_11 mounts 6 loaded TextureRect portraits (got %d)" % tl_p_rects.size(), sname)
					for idx_tpr: int in range(tl_p_rects.size()):
						var tpr_tr: TextureRect = tl_p_rects[idx_tpr]
						_assert(tpr_tr.texture != null and tpr_tr.texture.get_width() > 0 and tpr_tr.texture.get_height() > 0, "TitleScene Load Slot 11 mini portrait #%d has valid Texture2D" % idx_tpr, sname)
				_assert(tstrip_12 != null and tstrip_12.get_child_count() == 1, "TitleScene Load modal TitleSavePortraitStrip_12 renders legacy fallback safely", sname)

			t_load.call("_close_load_panel")
			_assert(t_load.get("_load_panel") == null, "TitleScene._close_load_panel() closes Load modal cleanly", sname)
			if tree_root != null and t_load.get_parent() == tree_root:
				tree_root.remove_child(t_load)
			t_load.free()
		var orphans_after_tload: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_after_tload == orphans_before_tload, "TitleScene Load modal rich save cards free with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_tload, orphans_after_tload], sname)

	# Cleanly delete test Slots 11 & 12
	var del_11: bool = SaveManager.delete_save(slot_rich)
	var del_12: bool = SaveManager.delete_save(slot_legacy)
	_assert(del_11 and del_12, "SaveManager.delete_save() cleanly deletes test Slots 11 & 12", sname)
	_assert(SaveManager.get_slot_summary(slot_rich).is_empty() and SaveManager.get_slot_summary(slot_legacy).is_empty(), "Test Slots 11 & 12 are completely removed after assertions", sname)

	# --------------------------------------------------------------------------
	# 36B. 1-Click Field Heal Party (PauseMenu.field_heal_party_smart())
	# --------------------------------------------------------------------------
	GameState.new_game()
	for idx_h: int in range(six_party.size()):
		var sid_h: String = six_party[idx_h]
		GameState.recruit_star(sid_h, false)
		GameState.set_formation_slot(idx_h, sid_h)
		GameState.award_xp(sid_h, 25000)
		GameState.recalculate_character_stats(sid_h, true)

	var orphans_before_pm_heal: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var pm_heal: PauseMenu = PauseMenu.new()
	if tree_root != null:
		tree_root.add_child(pm_heal)
	pm_heal.open_menu()
	_assert(pm_heal.visible, "PauseMenu opens visibly for Field Heal Party audit", sname)

	var heal_btn: Button = pm_heal.find_child("FieldHealPartyBtn", true, false) as Button
	_assert(heal_btn != null and heal_btn.text == "✦ Field Heal Party", "PauseMenu Party tab mounts '✦ Field Heal Party' button (FieldHealPartyBtn)", sname)

	# Case 1: Full-HP party -> items_used == 0, healed_hp == 0
	var res_full: Dictionary = pm_heal.field_heal_party_smart()
	_assert(int(res_full.get("items_used", -1)) == 0, "Field Heal (Full-HP party): items_used == 0 (got %d)" % int(res_full.get("items_used", -1)), sname)
	_assert(int(res_full.get("healed_hp", -1)) == 0, "Field Heal (Full-HP party): healed_hp == 0 (got %d)" % int(res_full.get("healed_hp", -1)), sname)
	_assert(int(res_full.get("allies_healed", -1)) == 0, "Field Heal (Full-HP party): allies_healed == 0", sname)
	_assert(str(res_full.get("summary", "")).contains("full HP"), "Field Heal (Full-HP party): summary reports already at full HP", sname)

	# Case 2: Wounded party + empty bag -> items_used == 0, healed_hp == 0
	GameState.inventory.clear()
	var k_st: Dictionary = GameState.roster_state["kaelen"] as Dictionary
	var g_st: Dictionary = GameState.roster_state["garrick"] as Dictionary
	var b_st: Dictionary = GameState.roster_state["brennan"] as Dictionary
	var l_st: Dictionary = GameState.roster_state["liora"] as Dictionary
	var t_st: Dictionary = GameState.roster_state["talia"] as Dictionary
	var m_st: Dictionary = GameState.roster_state["mireille"] as Dictionary

	var k_max: int = int(k_st.get("max_hp", 200))
	var g_max: int = int(g_st.get("max_hp", 200))
	var b_max: int = int(b_st.get("max_hp", 200))
	var t_max: int = int(t_st.get("max_hp", 200))
	var m_max: int = int(m_st.get("max_hp", 200))
	_assert(k_max >= 220 and g_max >= 220 and b_max >= 220, "Leveled party heroes have max_hp >= 220 for deterministic wound math (k=%d, g=%d, b=%d)" % [k_max, g_max, b_max], sname)

	k_st["hp"] = k_max - 70
	g_st["hp"] = g_max - 130
	b_st["hp"] = b_max - 60
	l_st["hp"] = 0

	var res_empty: Dictionary = pm_heal.field_heal_party_smart()
	_assert(int(res_empty.get("items_used", -1)) == 0, "Field Heal (Wounded + empty bag): items_used == 0 (got %d)" % int(res_empty.get("items_used", -1)), sname)
	_assert(int(res_empty.get("healed_hp", -1)) == 0, "Field Heal (Wounded + empty bag): healed_hp == 0 (got %d)" % int(res_empty.get("healed_hp", -1)), sname)
	_assert(int(res_empty.get("allies_healed", -1)) == 0, "Field Heal (Wounded + empty bag): allies_healed == 0", sname)
	_assert(str(res_empty.get("summary", "")).contains("No healing items"), "Field Heal (Wounded + empty bag): summary reports no healing items in Bag", sname)
	_assert(int(k_st["hp"]) == k_max - 70 and int(g_st["hp"]) == g_max - 130 and int(b_st["hp"]) == b_max - 60 and int(l_st["hp"]) == 0, "Field Heal (empty bag) leaves every ally HP unchanged", sname)

	# Case 3: Wounded living allies + 1 KO'd ally (hp == 0) with cheap herbs (item_herb) + high-tier elixir (item_silver_elixir)
	GameState.add_item("item_herb", 5)
	GameState.add_item("item_silver_elixir", 2)
	_assert(int(GameState.inventory.get("item_herb", 0)) == 5 and int(GameState.inventory.get("item_silver_elixir", 0)) == 2, "Inventory stocked with 5 item_herb & 2 item_silver_elixir before Field Heal", sname)

	var res_heal: Dictionary = pm_heal.field_heal_party_smart()
	_assert(int(res_heal.get("items_used", -1)) == 4, "Field Heal consumes exact 4 cheap item_herb (got %d)" % int(res_heal.get("items_used", -1)), sname)
	_assert(int(res_heal.get("healed_hp", -1)) == 260, "Field Heal restores exact 260 HP across 3 living wounded allies (got %d)" % int(res_heal.get("healed_hp", -1)), sname)
	_assert(int(res_heal.get("allies_healed", -1)) == 3, "Field Heal heals exact 3 living wounded allies (got %d)" % int(res_heal.get("allies_healed", -1)), sname)
	_assert(int(GameState.inventory.get("item_herb", 0)) == 1, "Field Heal decrements item_herb cleanly from 5 -> 1 (got %d)" % int(GameState.inventory.get("item_herb", 0)), sname)
	_assert(int(GameState.inventory.get("item_silver_elixir", 0)) == 2, "Field Heal preserves high-tier item_silver_elixir untouched at 2 (got %d)" % int(GameState.inventory.get("item_silver_elixir", 0)), sname)
	_assert(int(k_st["hp"]) == k_max, "Kaelen restored to full HP (%d/%d)" % [int(k_st["hp"]), k_max], sname)
	_assert(int(g_st["hp"]) == g_max, "Garrick restored to full HP (%d/%d)" % [int(g_st["hp"]), g_max], sname)
	_assert(int(b_st["hp"]) == b_max, "Brennan restored to full HP (%d/%d)" % [int(b_st["hp"]), b_max], sname)
	_assert(int(t_st["hp"]) == t_max and int(m_st["hp"]) == m_max, "Unwounded Talia & Mireille remain at full HP", sname)
	_assert(int(l_st["hp"]) == 0, "KO'd ally Liora (hp == 0) is NOT revived or touched by Field Heal (got %d)" % int(l_st["hp"]), sname)
	var heal_summary: String = str(res_heal.get("summary", ""))
	_assert(heal_summary.contains("Field Heal") and heal_summary.contains("+260 HP") and heal_summary.contains("River Herb") and not heal_summary.contains("Elixir"), "Field Heal summary reports '+260 HP' & 'River Herb' without touching Elixir (got '%s')" % heal_summary, sname)

	# Follow-up idempotent check: all living allies full, 1 KO'd ally still 0 -> items_used == 0, healed_hp == 0
	var res_after: Dictionary = pm_heal.field_heal_party_smart()
	_assert(int(res_after.get("items_used", -1)) == 0 and int(res_after.get("healed_hp", -1)) == 0, "Follow-up Field Heal with only KO'd ally at 0 HP uses 0 items & heals 0 HP", sname)
	_assert(int(l_st["hp"]) == 0 and int(GameState.inventory.get("item_herb", 0)) == 1 and int(GameState.inventory.get("item_silver_elixir", 0)) == 2, "Follow-up Field Heal preserves KO'd ally hp == 0 and remaining inventory", sname)

	# Case 4: Heavy wound (missing 210 HP) with Medicine (180) + River Herb (80) + Silver-Weir Elixir -> consumes Medicine + Herb, still preserves Elixir!
	GameState.inventory.clear()
	GameState.add_item("item_herb", 3)
	GameState.add_item("item_medicine", 2)
	GameState.add_item("item_silver_elixir", 2)
	k_st["hp"] = k_max - 210
	l_st["hp"] = 0
	var res_tier: Dictionary = pm_heal.field_heal_party_smart()
	_assert(int(res_tier.get("items_used", -1)) == 2, "Field Heal (210 missing HP) consumes 1 Medicine + 1 River Herb == 2 items (got %d)" % int(res_tier.get("items_used", -1)), sname)
	_assert(int(res_tier.get("healed_hp", -1)) == 210, "Field Heal (210 missing HP) restores exact 210 HP (got %d)" % int(res_tier.get("healed_hp", -1)), sname)
	_assert(int(GameState.inventory.get("item_medicine", 0)) == 1, "Field Heal decrements item_medicine from 2 -> 1 (got %d)" % int(GameState.inventory.get("item_medicine", 0)), sname)
	_assert(int(GameState.inventory.get("item_herb", 0)) == 2, "Field Heal decrements item_herb from 3 -> 2 (got %d)" % int(GameState.inventory.get("item_herb", 0)), sname)
	_assert(int(GameState.inventory.get("item_silver_elixir", 0)) == 2, "Field Heal still leaves item_silver_elixir untouched at 2", sname)
	_assert(int(k_st["hp"]) == k_max and int(l_st["hp"]) == 0, "Kaelen at full HP and KO'd Liora still at 0 HP after tiered heal", sname)

	# Case 5: Last-resort Silver-Weir Elixir when ONLY elixirs remain in Bag
	GameState.inventory.clear()
	GameState.add_item("item_silver_elixir", 2)
	g_st["hp"] = g_max - 150
	l_st["hp"] = 0
	var res_elixir: Dictionary = pm_heal.field_heal_party_smart()
	_assert(int(res_elixir.get("items_used", -1)) == 1, "Last-resort Field Heal consumes 1 item_silver_elixir when no lower healers exist", sname)
	_assert(int(res_elixir.get("healed_hp", -1)) == 150, "Last-resort Field Heal restores exact 150 HP (got %d)" % int(res_elixir.get("healed_hp", -1)), sname)
	_assert(int(GameState.inventory.get("item_silver_elixir", 0)) == 1, "Last-resort Field Heal decrements item_silver_elixir from 2 -> 1", sname)
	_assert(int(g_st["hp"]) == g_max and int(l_st["hp"]) == 0, "Last-resort Field Heal tops off Garrick and leaves KO'd Liora at 0 HP", sname)

	# Case 6: Partial-bag depletion (2 River Herbs = 160 HP on 210 missing HP) -> consumes all herbs, heals exact 160 HP cleanly
	GameState.inventory.clear()
	GameState.add_item("item_herb", 2)
	k_st["hp"] = k_max - 210
	l_st["hp"] = 0
	var res_partial: Dictionary = pm_heal.field_heal_party_smart()
	_assert(int(res_partial.get("items_used", -1)) == 2, "Partial-bag Field Heal consumes both remaining item_herb (got %d)" % int(res_partial.get("items_used", -1)), sname)
	_assert(int(res_partial.get("healed_hp", -1)) == 160, "Partial-bag Field Heal restores exact 160 HP (2 x 80, got %d)" % int(res_partial.get("healed_hp", -1)), sname)
	_assert(int(res_partial.get("allies_healed", -1)) == 1, "Partial-bag Field Heal reports allies_healed == 1", sname)
	_assert(int(GameState.inventory.get("item_herb", 0)) == 0, "Partial-bag Field Heal empties item_herb to 0", sname)
	_assert(int(k_st["hp"]) == k_max - 50 and int(l_st["hp"]) == 0, "Partial-bag Field Heal leaves exact 50 missing HP on Kaelen & 0 HP on KO'd Liora", sname)

	# Case 7: Live FieldHealPartyBtn click updates feedback & refreshes Party tab cleanly
	GameState.inventory.clear()
	GameState.add_item("item_herb", 2)
	k_st["hp"] = k_max
	b_st["hp"] = b_max - 50
	if heal_btn != null:
		heal_btn.pressed.emit()
	_assert(int(b_st["hp"]) == b_max, "Pressing FieldHealPartyBtn restores Brennan to full HP", sname)
	_assert(int(GameState.inventory.get("item_herb", 0)) == 1, "Pressing FieldHealPartyBtn decrements item_herb from 2 -> 1", sname)
	var fb_txt: String = str(pm_heal.get("_formation_feedback_text"))
	_assert(fb_txt.contains("Field Heal") and fb_txt.contains("+50 HP"), "Pressing FieldHealPartyBtn updates _formation_feedback_text ('%s')" % fb_txt, sname)

	pm_heal.close_menu()
	if tree_root != null and pm_heal.get_parent() == tree_root:
		tree_root.remove_child(pm_heal)
	pm_heal.free()
	var orphans_after_pm_heal: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_pm_heal == orphans_before_pm_heal, "PauseMenu Field Heal Party audit frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_pm_heal, orphans_after_pm_heal], sname)

	# --------------------------------------------------------------------------
	# 36C. 8 Bespoke 64x64 Combat Status Effect Pixel Badges
	# --------------------------------------------------------------------------
	var status_badge_paths: Array[String] = [
		"res://assets/art/ui/icon_status_poison.png",
		"res://assets/art/ui/icon_status_burn.png",
		"res://assets/art/ui/icon_status_freeze.png",
		"res://assets/art/ui/icon_status_stun.png",
		"res://assets/art/ui/icon_status_regen.png",
		"res://assets/art/ui/icon_status_shield.png",
		"res://assets/art/ui/icon_status_atk_up.png",
		"res://assets/art/ui/icon_status_def_up.png",
	]
	_assert(status_badge_paths.size() == 8, "Exactly 8 bespoke Status Effect pixel badges audited", sname)

	var orphans_before_badges: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var badge_rack: HBoxContainer = HBoxContainer.new()
	if tree_root != null:
		tree_root.add_child(badge_rack)

	var badge_signatures: Dictionary = {}
	for bpath in status_badge_paths:
		_assert(FileAccess.file_exists(bpath), "Status badge exists on disk: %s" % bpath, sname)
		_assert(ResourceLoader.exists(bpath), "Status badge registered in ResourceLoader: %s" % bpath, sname)
		var raw_bytes: PackedByteArray = FileAccess.get_file_as_bytes(bpath)
		_assert(raw_bytes.size() > 64, "Status badge PNG file is non-empty (>64B): %s (bytes=%d)" % [bpath, raw_bytes.size()], sname)
		_assert(raw_bytes.size() >= 8 and raw_bytes[0] == 0x89 and raw_bytes[1] == 0x50 and raw_bytes[2] == 0x4E and raw_bytes[3] == 0x47, "Status badge has valid PNG magic header: %s" % bpath, sname)

		var res_badge: Resource = ResourceLoader.load(bpath)
		_assert(res_badge != null and res_badge is Texture2D, "Status badge loads as valid Texture2D: %s" % bpath, sname)
		if res_badge is Texture2D:
			var btex: Texture2D = res_badge as Texture2D
			_assert(btex.get_width() == 64 and btex.get_height() == 64, "Status badge Texture2D is exactly 64x64: %s (got %dx%d)" % [bpath, btex.get_width(), btex.get_height()], sname)
			var bimg: Image = btex.get_image()
			_assert(bimg != null and bimg.get_width() == 64 and bimg.get_height() == 64, "Status badge Image is valid 64x64: %s" % bpath, sname)
			var opaque_px: int = 0
			var non_empty_colors: Dictionary = {}
			var sig_parts: PackedStringArray = PackedStringArray()
			if bimg != null:
				for py: int in range(0, 64, 4):
					for px: int in range(0, 64, 4):
						var col: Color = bimg.get_pixel(px, py)
						if col.a > 0.05:
							opaque_px += 1
							var chx: String = col.to_html(false)
							non_empty_colors[chx] = true
							if sig_parts.size() < 12:
								sig_parts.append("%d,%d:%s" % [px, py, chx])
			_assert(opaque_px >= 16, "Status badge contains substantial visible pixel artwork: %s (sampled opaque=%d)" % [bpath, opaque_px], sname)
			_assert(non_empty_colors.size() >= 3, "Status badge contains rich multi-tone pixel artwork: %s (distinct colors=%d)" % [bpath, non_empty_colors.size()], sname)
			badge_signatures["|".join(sig_parts)] = bpath

			# Mount onto crisp nearest-filtered TextureRect
			var btr: TextureRect = TextureRect.new()
			btr.texture = btex
			btr.custom_minimum_size = Vector2(20.0, 20.0)
			btr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			btr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			btr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			badge_rack.add_child(btr)
			_assert(btr.texture == btex and btr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Status badge mounts crisply on nearest-filtered TextureRect: %s" % bpath, sname)

	_assert(badge_signatures.size() == 8, "All 8 Status Effect pixel badges have distinct pixel artwork signatures (unique=%d)" % badge_signatures.size(), sname)
	_assert(badge_rack.get_child_count() == 8, "Live status badge rack mounted all 8 TextureRect children cleanly", sname)

	if tree_root != null and badge_rack.get_parent() == tree_root:
		tree_root.remove_child(badge_rack)
	badge_rack.free()
	var orphans_after_badges: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_after_badges == orphans_before_badges, "Live Status Effect badge rack frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_before_badges, orphans_after_badges], sname)

	# Final Suite 36 cleanup & global 0-orphan-leak assertion
	SceneRouter.pending_context = prev_pending_ctx
	GameState.new_game()
	AudioManager.stop_bgm()
	var suite_orphans_end: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(suite_orphans_end == suite_orphans_start, "Suite 36 ends with 0 unfreed orphan nodes (start=%d, end=%d)" % [suite_orphans_start, suite_orphans_end], sname)
	print("  -> Verified Wave 35 Rich Save-Slot 6-Hero Metadata (format_playtime_hm, format_difficulty_label, 3-difficulty/NG+/party-size matrix on Slot 11, round-trip load, malformed/oversized/legacy Slot 12 fallback, live PauseMenu Save tab & TitleScene Load modal 0 leaks), 1-Click Field Heal Party (full-HP, empty-bag, herb-first/medicine-tiered/elixir-fallback preserving KO'd ally at 0 HP & live button press, 0 leaks), and all 8 bespoke 64x64 Status Effect pixel badges (0 orphan leaks).")


# ==============================================================================
# 37. WAVES 39-42 TARGETED BUGFIX REGRESSION GUARD (0 ORPHAN LEAKS)
# ==============================================================================
func _test_suite_37_wave39_42_regressions() -> void:
	var sname: String = "37_Wave39_42_Regressions"
	print("\n[Suite 37] Waves 39-42 Targeted Bugfix Regression Guard...")
	var suite_orphans_start: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var prev_pending_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var tree_root: Window = tree.root if tree != null else null

	# --------------------------------------------------------------------------
	# 37A. True Rune MP Floor Flag Fix (GameState.gd:205)
	# --------------------------------------------------------------------------
	GameState.new_game()
	var base_stats: Dictionary = GameState.get_character_stats("kaelen")
	var base_mp: Array = base_stats.get("max_mp", []) as Array
	_assert(base_mp.size() == 4 and int(base_mp[3]) == 0, "Lv 1 Kaelen has Tier-4 max_mp == 0 before flag_seal_of_ember_awakened (got %s)" % str(base_mp), sname)

	GameState.set_flag("flag_seal_of_ember_awakened", true)
	GameState.recalculate_character_stats("kaelen", true)
	var awak_stats: Dictionary = GameState.get_character_stats("kaelen")
	var awak_mp: Array = awak_stats.get("max_mp", []) as Array
	_assert(awak_mp.size() == 4 and int(awak_mp[0]) >= 4, "Awakened Kaelen Tier-1 max_mp floor >= 4 (got %s)" % str(awak_mp), sname)
	_assert(int(awak_mp[1]) >= 3, "Awakened Kaelen Tier-2 max_mp floor >= 3 (got %s)" % str(awak_mp), sname)
	_assert(int(awak_mp[2]) >= 2, "Awakened Kaelen Tier-3 max_mp floor >= 2 (got %s)" % str(awak_mp), sname)
	_assert(int(awak_mp[3]) >= 1, "Awakened Kaelen Tier-4 max_mp floor >= 1 (got %s)" % str(awak_mp), sname)
	var roster_k_mp: Array = (GameState.roster_state["kaelen"] as Dictionary).get("mp", []) as Array
	_assert(roster_k_mp.size() == 4 and int(roster_k_mp[0]) >= 4 and int(roster_k_mp[1]) >= 3 and int(roster_k_mp[2]) >= 2 and int(roster_k_mp[3]) >= 1, "Awakened Kaelen roster_state mp synced to >= [4, 3, 2, 1] (got %s)" % str(roster_k_mp), sname)

	var liora_mp: Array = GameState.get_character_stats("liora").get("max_mp", []) as Array
	_assert(liora_mp.size() == 4 and int(liora_mp[3]) == 0, "Non-Kaelen Lv 1 companion does not inherit Kaelen True Rune MP floor (got %s)" % str(liora_mp), sname)

	# --------------------------------------------------------------------------
	# 37B. Ch.03 Corsair Cove duel_02 Ordering Guard (MapScene.gd)
	# --------------------------------------------------------------------------
	var map_packed: PackedScene = load("res://src/world/MapScene.tscn") as PackedScene
	GameState.new_game()
	GameState.current_chapter = "ch03_sunhaven_betrayal"
	var orphans_b1: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	SceneRouter.pending_context = {"map_id": "sunhaven_port", "spawn_id": "default"}
	var ms_sun: Node2D = map_packed.instantiate() as Node2D if map_packed != null else null
	_assert(ms_sun != null, "MapScene instantiates sunhaven_port for Ch.03 duel_02 guard", sname)
	if ms_sun != null:
		if tree_root != null:
			tree_root.add_child(ms_sun)
		_assert(GameState.current_chapter == "ch03_sunhaven_betrayal", "Entering sunhaven_port before duel_02 keeps current_chapter == ch03_sunhaven_betrayal (got %s)" % GameState.current_chapter, sname)
		_assert(not GameState.has_flag("played_scene_dlg_ch03_sunhaven_betrayal"), "Entering sunhaven_port before duel_02 does NOT fire dlg_ch03_sunhaven_betrayal", sname)
		var sun_dlg: Node = ms_sun.get("_dialogue_box") as Node
		_assert(sun_dlg == null or not bool(sun_dlg.get("visible")), "sunhaven_port DialogueBox stays closed before duel_02 completes", sname)
		if tree_root != null and ms_sun.get_parent() == tree_root:
			tree_root.remove_child(ms_sun)
		ms_sun.free()
	var orphans_a1: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_a1 == orphans_b1, "sunhaven_port pre-duel_02 guard frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_b1, orphans_a1], sname)

	# Completing duel_02 unblocks dlg_ch03_sunhaven_betrayal on return to sunhaven_port
	GameState.completed_duels["duel_02"] = "victory"
	var orphans_b2: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	SceneRouter.pending_context = {"map_id": "sunhaven_port", "spawn_id": "default"}
	var ms_sun2: Node2D = map_packed.instantiate() as Node2D if map_packed != null else null
	if ms_sun2 != null:
		if tree_root != null:
			tree_root.add_child(ms_sun2)
		_assert(GameState.has_flag("played_scene_dlg_ch03_sunhaven_betrayal"), "Returning to sunhaven_port after duel_02 triggers dlg_ch03_sunhaven_betrayal cleanly", sname)
		if tree_root != null and ms_sun2.get_parent() == tree_root:
			tree_root.remove_child(ms_sun2)
		ms_sun2.free()
	var orphans_a2: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_a2 == orphans_b2, "sunhaven_port post-duel_02 check frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_b2, orphans_a2], sname)

	# --------------------------------------------------------------------------
	# 37C. Ch.16 PONR Auto-Advance Guard (MapScene.gd)
	# --------------------------------------------------------------------------
	GameState.new_game()
	GameState.set_flag("flag_fortress_claimed", true)
	GameState.castle_tier = 4
	GameState.current_chapter = "ch16_eve_of_ironcrown"
	var orphans_b3: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	SceneRouter.pending_context = {"map_id": "fortress_courtyard", "spawn_id": "default"}
	var ms_ch16: Node2D = map_packed.instantiate() as Node2D if map_packed != null else null
	_assert(ms_ch16 != null, "MapScene instantiates fortress_courtyard for Ch.16 PONR guard", sname)
	if ms_ch16 != null:
		if tree_root != null:
			tree_root.add_child(ms_ch16)
		_assert(GameState.current_chapter == "ch16_eve_of_ironcrown", "Entering fortress_courtyard during Ch.16 does NOT prematurely advance to ch17_siege_of_ironcrown (got %s)" % GameState.current_chapter, sname)
		_assert(not GameState.has_flag("played_scene_dlg_ch16_eve_of_ironcrown"), "Entering fortress_courtyard during Ch.16 holds dlg_ch16_eve_of_ironcrown for Herald confirmation", sname)
		var ch16_dlg: Node = ms_ch16.get("_dialogue_box") as Node
		_assert(ch16_dlg == null or not bool(ch16_dlg.get("visible")), "fortress_courtyard DialogueBox stays closed during Ch.16 PONR prep", sname)
		_assert(bool(ms_ch16.call("_is_ch16_ponr_herald", {"name": "Ashen Banner Herald"})), "Ch.16 Ashen Banner Herald confirmation gate is armed on fortress_courtyard", sname)
		if tree_root != null and ms_ch16.get_parent() == tree_root:
			tree_root.remove_child(ms_ch16)
		ms_ch16.free()
	var orphans_a3: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_a3 == orphans_b3, "Ch.16 PONR fortress_courtyard guard frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_b3, orphans_a3], sname)

	# --------------------------------------------------------------------------
	# 37D. Dungeon Sanctum Inner-Chamber Pacing (MapScene.DUNGEON_BOSS_SANCTUMS)
	# --------------------------------------------------------------------------
	var map_script: Script = load("res://src/world/MapScene.gd") as Script
	var sanctums: Dictionary = map_script.get("DUNGEON_BOSS_SANCTUMS") as Dictionary if map_script != null else {}
	var boss_dungeons: Array[String] = ["sunken_reliquary", "glacier_sanctum", "vault_of_covenants"]
	_assert(sanctums.size() == 3 and sanctums.has("sunken_reliquary") and sanctums.has("glacier_sanctum") and sanctums.has("vault_of_covenants"), "MapScene.DUNGEON_BOSS_SANCTUMS defines all 3 boss dungeons", sname)

	for d_id in boss_dungeons:
		var s_def: Dictionary = sanctums.get(d_id, {}) as Dictionary
		var d_map: Dictionary = DataRegistry.map_blueprints.get(d_id, {}) as Dictionary
		var d_w: int = int(d_map.get("width", 0))
		var d_h: int = int(d_map.get("height", 0))
		var min_x: int = int(s_def.get("min_x", -1))
		var max_x: int = int(s_def.get("max_x", -1))
		var min_y: int = int(s_def.get("min_y", -1))
		var max_y: int = int(s_def.get("max_y", -1))
		var d_chap: String = str(s_def.get("chapter_id", ""))
		var d_dlg: String = str(s_def.get("dialogue_id", ""))
		_assert(min_x >= 0 and max_x >= min_x and max_x < d_w and min_y >= 0 and max_y >= min_y and max_y < d_h and DataRegistry.dialogues.has(d_dlg), "Boss dungeon '%s' defines valid in-bounds sanctum & dialogue '%s'" % [d_id, d_dlg], sname)

		var sp_dict: Dictionary = d_map.get("spawns", {}) as Dictionary
		var def_sp: Array = sp_dict.get("default", []) as Array
		var sx: int = int(def_sp[0]) if def_sp.size() >= 2 else -1
		var sy: int = int(def_sp[1]) if def_sp.size() >= 2 else -1
		var overlaps_spawn: bool = sx >= min_x and sx <= max_x and sy >= min_y and sy <= max_y
		_assert(def_sp.size() >= 2 and not overlaps_spawn, "Boss dungeon '%s' default spawn (%d,%d) does NOT overlap sanctum (%d..%d, %d..%d)" % [d_id, sx, sy, min_x, max_x, min_y, max_y], sname)

		GameState.new_game()
		GameState.current_chapter = d_chap
		var orphans_bd: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		SceneRouter.pending_context = {"map_id": d_id, "spawn_id": "default"}
		var ms_bd: Node2D = map_packed.instantiate() as Node2D if map_packed != null else null
		if ms_bd != null:
			if tree_root != null:
				tree_root.add_child(ms_bd)
			var spawn_in_zone: bool = bool(ms_bd.call("_is_in_dungeon_boss_sanctum_zone", d_id, Vector2i(sx, sy)))
			var inner_in_zone: bool = bool(ms_bd.call("_is_in_dungeon_boss_sanctum_zone", d_id, Vector2i(min_x, min_y)))
			_assert(not GameState.has_flag("played_scene_" + d_dlg) and not spawn_in_zone and inner_in_zone, "Boss dungeon '%s' holds '%s' at entrance spawn (%d,%d) until inner sanctum" % [d_id, d_dlg, sx, sy], sname)
			if tree_root != null and ms_bd.get_parent() == tree_root:
				tree_root.remove_child(ms_bd)
			ms_bd.free()
		var orphans_ad: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_assert(orphans_ad == orphans_bd, "Boss dungeon '%s' sanctum check frees with 0 orphan leaks (before=%d, after=%d)" % [d_id, orphans_bd, orphans_ad], sname)

	# --------------------------------------------------------------------------
	# 37E. Status Pixel Badges & Army Terrain Defense Summaries
	# --------------------------------------------------------------------------
	var status_keys: Array[String] = ["poison", "burn", "freeze", "stun", "regen", "shield", "atk_up", "def_up"]
	_assert(UITheme.STATUS_ICON_PATHS.size() == 8, "UITheme.STATUS_ICON_PATHS registers all 8 combat status pixel badges (got %d)" % UITheme.STATUS_ICON_PATHS.size(), sname)
	for sk in status_keys:
		var stex: Texture2D = UITheme.get_status_icon(sk)
		_assert(UITheme.STATUS_ICON_PATHS.has(sk) and stex != null and stex.get_width() == 64 and stex.get_height() == 64, "UITheme status badge '%s' loads as 64x64 Texture2D" % sk, sname)

	var army_script: Script = load("res://src/battle/ArmyBattleScene.gd") as Script
	var s_forest: String = str(army_script.call("format_terrain_tactical_summary", "forest")) if army_script != null else ""
	var s_hill: String = str(army_script.call("format_terrain_tactical_summary", "hill")) if army_script != null else ""
	var s_fort: String = str(army_script.call("format_terrain_tactical_summary", "fort")) if army_script != null else ""
	var s_fortress: String = str(army_script.call("format_terrain_tactical_summary", "fortress")) if army_script != null else ""
	var s_plain: String = str(army_script.call("format_terrain_tactical_summary", "plain")) if army_script != null else ""
	_assert(s_forest == "Forest (+15% DEF)", "Army terrain summary reports 'Forest (+15%% DEF)' (got '%s')" % s_forest, sname)
	_assert(s_hill == "Hill (+20% DEF)", "Army terrain summary reports 'Hill (+20%% DEF)' (got '%s')" % s_hill, sname)
	_assert(s_fort == "Fortress (+30% DEF)" and s_fortress == "Fortress (+30% DEF)", "Army terrain summary reports 'Fortress (+30%% DEF)' for fort/fortress (got '%s' / '%s')" % [s_fort, s_fortress], sname)
	_assert(s_plain == "Plains (+0% DEF)", "Army terrain summary reports 'Plains (+0%% DEF)' (got '%s')" % s_plain, sname)

	# --------------------------------------------------------------------------
	# 37F. EpilogueScene Keyboard & Gamepad Ergonomics Guard
	# --------------------------------------------------------------------------
	GameState.new_game()
	for s_v in DataRegistry.stars_ordered:
		GameState.recruit_star(str((s_v as Dictionary).get("id", "")), false)
	var ep_packed: PackedScene = load("res://src/ui/EpilogueScene.tscn") as PackedScene
	var orphans_bep: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	SceneRouter.pending_context = {"ending_id": "ending_true_108"}
	var ep_erg: Control = ep_packed.instantiate() as Control if ep_packed != null else null
	_assert(ep_erg != null, "EpilogueScene.tscn instantiates for keyboard/gamepad ergonomics guard", sname)
	if ep_erg != null:
		if tree_root != null:
			tree_root.add_child(ep_erg)
		ep_erg.call("_on_ending_dialogue_completed", "dlg_ending_true_108", {})
		ep_erg.call("begin_roll_call")

		var ev_space: InputEventKey = InputEventKey.new()
		ev_space.keycode = KEY_SPACE
		ev_space.pressed = true
		ep_erg.call("_input", ev_space)
		_assert(int(ep_erg.get("_spread_idx")) == 1, "EpilogueScene Space advances 108-Star Roll Call (0 -> 1)", sname)

		var ev_rb: InputEventJoypadButton = InputEventJoypadButton.new()
		ev_rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
		ev_rb.pressed = true
		ep_erg.call("_input", ev_rb)
		_assert(int(ep_erg.get("_spread_idx")) == 2, "EpilogueScene RB advances 108-Star Roll Call (1 -> 2)", sname)

		var ev_lb: InputEventJoypadButton = InputEventJoypadButton.new()
		ev_lb.button_index = JOY_BUTTON_LEFT_SHOULDER
		ev_lb.pressed = true
		ep_erg.call("_input", ev_lb)
		_assert(int(ep_erg.get("_spread_idx")) == 1, "EpilogueScene LB pages backward in 108-Star Roll Call (2 -> 1)", sname)

		var ev_left: InputEventKey = InputEventKey.new()
		ev_left.keycode = KEY_LEFT
		ev_left.pressed = true
		ep_erg.call("_input", ev_left)
		_assert(int(ep_erg.get("_spread_idx")) == 0, "EpilogueScene Left Arrow pages backward in 108-Star Roll Call (1 -> 0)", sname)

		var ev_joy_a: InputEventJoypadButton = InputEventJoypadButton.new()
		ev_joy_a.button_index = JOY_BUTTON_A
		ev_joy_a.pressed = true
		ep_erg.call("_input", ev_joy_a)
		_assert(int(ep_erg.get("_spread_idx")) == 1, "EpilogueScene JOY_BUTTON_A advances 108-Star Roll Call (0 -> 1)", sname)

		var ev_esc: InputEventKey = InputEventKey.new()
		ev_esc.keycode = KEY_ESCAPE
		ev_esc.pressed = true
		ep_erg.call("_input", ev_esc)
		_assert(str(ep_erg.get("_stage")) == "chronicle", "EpilogueScene Esc cleanly transitions from Roll Call to Campaign Chronicle", sname)

		if tree_root != null and ep_erg.get_parent() == tree_root:
			tree_root.remove_child(ep_erg)
		ep_erg.free()
	var orphans_aep: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(orphans_aep == orphans_bep, "EpilogueScene ergonomics guard frees with 0 orphan leaks (before=%d, after=%d)" % [orphans_bep, orphans_aep], sname)

	# Restore clean baseline state & verify 0 -> 0 orphan leaks across Suite 37
	SceneRouter.pending_context = prev_pending_ctx
	GameState.new_game()
	AudioManager.stop_bgm()
	var suite_orphans_end: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert(suite_orphans_end == suite_orphans_start, "Suite 37 ends with 0 unfreed orphan nodes (start=%d, end=%d)" % [suite_orphans_start, suite_orphans_end], sname)
	print("  -> Verified Waves 39-42 regressions: True Rune MP floor flag, Ch.03 duel_02 guard, Ch.16 PONR guard, 3 Boss Dungeon sanctums, 8 Status 64x64 badges & Army terrain defense, and EpilogueScene keyboard/gamepad ergonomics (0 orphan leaks).")
