extends Node
## Automated Godot Headless Test Suite + Full-Game Playthrough Bot for The Ashen Banner.
## Run: godot --headless --path . res://tests/TestRunner.tscn -- --suite all

var failures: Array[String] = []
var passed: int = 0


func _ready() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append("FAIL: " + msg)
		printerr("  [FAIL] " + msg)


func _run_all() -> void:
	var args := OS.get_cmdline_user_args()
	var suite := "all"
	for i in range(args.size()):
		if args[i] == "--suite" and i + 1 < args.size():
			suite = args[i + 1]

	print("=== The Ashen Banner — Godot Headless Verification Suite (%s) ===" % suite)
	DataRegistry.load_all()

	if suite in ["all", "core"]:
		_test_data_and_state()
	if suite in ["all", "combat"]:
		_test_combat_and_raid()
	if suite in ["all", "duel"]:
		_test_duels_and_mercy()
	if suite in ["all", "army"]:
		_test_army_battles()
	if suite in ["all", "castle"]:
		_test_castle_and_save()
	if suite in ["all", "playthrough"]:
		_test_full_game_playthrough_all_3_endings()
	if suite in ["all", "scenes"]:
		_test_scene_instantiation()

	print("\n=== SUMMARY: %d passed, %d failed ===" % [passed, failures.size()])
	get_tree().quit(1 if failures.size() > 0 else 0)


func _test_data_and_state() -> void:
	print("[Suite] Core Data & GameState...")
	_assert(DataRegistry.stars.size() == 108, "Loaded exactly 108 Stars (got %d)" % DataRegistry.stars.size())
	_assert(DataRegistry.chapters.size() >= 18, "Loaded >= 18 story chapters (got %d)" % DataRegistry.chapters.size())
	_assert(DataRegistry.maps.size() >= 30, "Loaded >= 30 world maps (got %d)" % DataRegistry.maps.size())
	_assert(DataRegistry.runes.size() >= 35, "Loaded >= 35 runes (got %d)" % DataRegistry.runes.size())
	_assert(DataRegistry.unite_attacks.size() >= 24, "Loaded >= 24 unite attacks (got %d)" % DataRegistry.unite_attacks.size())
	_assert(DataRegistry.duels.size() >= 7, "Loaded >= 7 duels (got %d)" % DataRegistry.duels.size())
	_assert(DataRegistry.war_battles.size() >= 8, "Loaded >= 8 war battles (got %d)" % DataRegistry.war_battles.size())

	GameState.new_game()
	_assert(GameState.get_star_count() == 2, "New game starts with 2 Stars (Kaelen & Liora)")
	_assert(GameState.party_formation[0] == "kaelen", "Kaelen is Front Slot 0")
	var lv_gain := GameState.award_xp("kaelen", 2500)
	_assert(lv_gain == 2, "2500 XP yields 2 levels (got %d)" % lv_gain)


func _test_combat_and_raid() -> void:
	print("[Suite] 6-Party Combat, S/M/L Range, Runes, Unite Attacks & 3-Party Raid...")
	GameState.new_game()
	for sid in ["garrick", "talia", "brennan", "mireille"]:
		GameState.recruit_star(sid, false)
	GameState.set_formation_slot(0, "kaelen")    # Front S
	GameState.set_formation_slot(1, "garrick")   # Front S
	GameState.set_formation_slot(2, "brennan")   # Front S
	GameState.set_formation_slot(3, "liora")     # Back M
	GameState.set_formation_slot(4, "talia")     # Back L
	GameState.set_formation_slot(5, "mireille")  # Back L
	for sid in GameState.get_active_party_ids():
		GameState.award_xp(sid, 12000)

	var enemy_ids := DataRegistry.enemies.keys()
	var sample_e := [enemy_ids[0], enemy_ids[min(1, enemy_ids.size() - 1)]]
	var ce := CombatEngine.new(42)
	ce.start_battle(GameState.party_formation, sample_e, false)
	_assert(ce.allies.size() == 6, "CombatEngine initialized 6 allies")
	var unites := ce.get_available_unites()
	_assert(unites.size() >= 1, "At least 1 Unite Attack available for core party (got %d)" % unites.size())

	# Execute Unite Attack if available, then auto-battle to victory
	var rounds := 0
	while ce.get_battle_outcome() == "ongoing" and rounds < 30:
		var cmds := ce.build_auto_commands("smart")
		if rounds == 0 and unites.size() > 0:
			cmds[0] = {"actor_uid": ce.allies[0]["uid"], "type": "unite", "unite": unites[0], "target_uid": ce.enemies[0]["uid"]}
		ce.execute_round(cmds)
		rounds += 1
	_assert(ce.get_battle_outcome() == "victory", "Core party wins standard battle (outcome=%s)" % ce.get_battle_outcome())
	var rew := ce.apply_rewards_and_sync_state()
	_assert(int(rew["potch"]) > 0, "Victory awarded Potch")

	# Test 3-Party (18-Hero) Raid Battle!
	var raid_stars: Array[String] = []
	for s in DataRegistry.stars_ordered:
		if s.get("playable_in_battle", true):
			GameState.recruit_star(s["id"], false)
			GameState.award_xp(s["id"], 32000)
			raid_stars.append(s["id"])
			if raid_stars.size() >= 18:
				break
	var squads := [raid_stars.slice(0, 6), raid_stars.slice(6, 12), raid_stars.slice(12, 18)]
	var raid_boss: String = "boss_malakor_vanguard" if DataRegistry.enemies.has("boss_malakor_vanguard") else str(enemy_ids[0])
	var rce := CombatEngine.new(77)
	rce.start_raid_battle(squads, [raid_boss])
	_assert(rce.is_raid_battle and rce.raid_squads.size() == 3, "3-Party Raid initialized with 3 squads (18 heroes)")
	var r_rounds := 0
	while rce.get_battle_outcome() == "ongoing" and r_rounds < 60:
		rce.execute_round(rce.build_auto_commands("smart"))
		r_rounds += 1
	_assert(rce.get_battle_outcome() in ["victory", "defeat"], "3-Party Raid reached clean terminal outcome (%s in %d rounds)" % [rce.get_battle_outcome(), r_rounds])


func _test_duels_and_mercy() -> void:
	print("[Suite] 1v1 Duels & True 108-Star Ending Mercy Condition...")
	GameState.new_game()
	GameState.award_xp("kaelen", 35000)
	var de := DuelEngine.new(99)
	_assert(de.start_duel("duel_01"), "Started duel_01")
	# Counter-play using tell knowledge to verify triangle math
	var rounds := 0
	while de.outcome == "ongoing" and rounds < 30:
		var best := "defend" if de.next_enemy_stance == "attack" else ("attack" if de.next_enemy_stance == "wild" else "wild")
		de.resolve_round(best)
		rounds += 1
	_assert(de.outcome == "victory", "Optimal duel counter-play wins duel_01 (outcome=%s)" % de.outcome)

	# Test Final Duel (duel_07) 3-Defend Mercy with ALL 108 Stars!
	for s in DataRegistry.stars_ordered:
		GameState.recruit_star(s["id"], false)
	_assert(GameState.is_all_108_stars_recruited(), "All 108 Stars recruited")
	var de7 := DuelEngine.new(108)
	_assert(de7.start_duel("duel_07"), "Started final duel_07 vs Soren")
	de7.resolve_round("defend")
	de7.resolve_round("defend")
	de7.resolve_round("defend")
	_assert(de7.outcome == "mercy_true_ending", "3 consecutive Defends with 108 Stars triggers mercy_true_ending (got %s)" % de7.outcome)
	_assert(QuestGraphEngine.resolve_ending() == "ending_true_108", "QuestGraphEngine resolves ending_true_108")


func _test_army_battles() -> void:
	print("[Suite] Tactical Grid Army Battles...")
	GameState.new_game()
	var ae := ArmyEngine.new(12)
	_assert(ae.start_war_battle("war_01"), "Started war_01")
	_assert(ae.units.size() >= 4, "war_01 has >= 4 units")
	var first_p := {}
	for u in ae.units:
		if u["side"] == "player":
			first_p = u
			break
	var reach := ae.get_reachable_tiles(first_p)
	_assert(reach.size() >= 2, "Player unit has >= 2 reachable tiles on war grid")
	ae.end_player_turn()
	_assert(ae.turn_number == 2, "Army battle advances to Turn 2 after enemy AI phase")


func _test_castle_and_save() -> void:
	print("[Suite] 4-Tier Fortress Alabaster, Blacksmith, Minigames & Save/Load Roundtrip...")
	GameState.new_game()
	GameState.add_potch(50000)
	GameState.set_flag("flag_fortress_claimed", true)
	_assert(GameState.castle_tier == 1, "Castle upgrades to Tier 1 on claim")
	for i in range(30):
		GameState.recruit_star(DataRegistry.stars_ordered[i]["id"], false)
	_assert(GameState.castle_tier == 2, "Castle upgrades to Tier 2 at >= 25 Stars (got T%d)" % GameState.castle_tier)
	for i in range(30, 60):
		GameState.recruit_star(DataRegistry.stars_ordered[i]["id"], false)
	_assert(GameState.castle_tier == 3, "Castle upgrades to Tier 3 at >= 55 Stars (got T%d)" % GameState.castle_tier)
	for i in range(60, 90):
		GameState.recruit_star(DataRegistry.stars_ordered[i]["id"], false)
	_assert(GameState.castle_tier == 4, "Castle upgrades to Tier 4 at >= 85 Stars (got T%d)" % GameState.castle_tier)

	var ce := CastleEngine.new(55)
	var sh := ce.sharpen_weapon("kaelen")
	_assert(bool(sh.get("ok", false)), "Blacksmith sharpens Kaelen's tonfas")
	var hints := ce.get_detective_hints(5)
	_assert(hints.size() == 5, "Detective Nyx returns 5 hints for remaining unrecruited Stars")
	var dice := ce.play_crown_dice(100)
	_assert(bool(dice.get("ok", false)), "Crown-Dice minigame resolves cleanly")
	if DataRegistry.cooking_recipes.size() >= 3:
		var cook := ce.run_cooking_showdown(DataRegistry.cooking_recipes[0]["id"], DataRegistry.cooking_recipes[1]["id"], DataRegistry.cooking_recipes[2]["id"])
		_assert(cook.has("player_score") and cook["judge_notes"].size() >= 1, "Cooking Showdown scores against Star Judges")

	# Save/Load roundtrip
	_assert(SaveManager.save_game(12), "Save to Slot 12 succeeded")
	var saved_stars := GameState.get_star_count()
	var saved_potch := GameState.potch
	GameState.new_game()
	_assert(GameState.get_star_count() == 2, "Reset state cleared stars")
	_assert(SaveManager.load_game(12), "Load from Slot 12 succeeded")
	_assert(GameState.get_star_count() == saved_stars and GameState.potch == saved_potch, "Save/Load preserved exact stars & potch")
	SaveManager.delete_save(12)


func _test_full_game_playthrough_all_3_endings() -> void:
	print("[Suite] Automated Full-Game Playthrough Bot (Prologue -> Acts I-IV -> 3 Endings)...")
	# Path 1: Normal Ending
	GameState.new_game()
	var steps := 0
	while steps < 30:
		var ch := QuestGraphEngine.get_current_chapter_data()
		if ch.is_empty():
			break
		var nxt := QuestGraphEngine.complete_current_chapter()
		steps += 1
		if nxt == "":
			break
	_assert(steps >= 18, "Full story graph traversed >= 18 chapters cleanly (traversed %d)" % steps)
	_assert(QuestGraphEngine.resolve_ending() == "ending_normal", "Standard playthrough resolves Normal Ending")

	# Path 2: Bad Ending
	GameState.set_flag("flag_fled_burden", true)
	_assert(QuestGraphEngine.resolve_ending() == "ending_bad", "Fleeing burden resolves Bad Ending")

	# Path 3: True 108-Star Ending
	GameState.set_flag("flag_fled_burden", false)
	for s in DataRegistry.stars_ordered:
		GameState.recruit_star(s["id"], false)
	GameState.set_flag("flag_true_ending_mercy", true)
	_assert(QuestGraphEngine.resolve_ending() == "ending_true_108", "108 Stars + Mercy resolves True 108-Star Ending")


func _test_scene_instantiation() -> void:
	print("[Suite] Godot Scene Instantiation Check...")
	for spath in [
		"res://src/ui/TitleScene.tscn",
		"res://src/world/MapScene.tscn",
		"res://src/battle/BattleScene.tscn",
		"res://src/battle/RaidBattleScene.tscn",
		"res://src/battle/DuelScene.tscn",
		"res://src/battle/ArmyBattleScene.tscn",
		"res://src/ui/EpilogueScene.tscn",
	]:
		var packed := load(spath)
		_assert(packed != null, "PackedScene loaded cleanly: %s" % spath)
