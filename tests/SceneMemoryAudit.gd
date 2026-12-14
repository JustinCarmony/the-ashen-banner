extends Node
## Dedicated Scene Lifecycle & Orphan Node Leak Audit for "The Ashen Banner".
## Repeatedly instantiates, mounts, lightly exercises, unmounts, and frees every
## major interactive scene and UI overlay across multiple cycles, asserting ZERO
## leaked orphan nodes (delta == 0) and ZERO missing resources / script errors.
##
## Run: godot --headless --path . res://tests/MemoryAuditRunner.tscn

const CYCLES_PER_SCENE: int = 3

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _scene_reports: Array[Dictionary] = []


func _ready() -> void:
	call_deferred("_run_audit")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(msg)
		printerr("  [FAIL] " + msg)


func _flush_frames(count: int = 2) -> void:
	var tree: SceneTree = get_tree()
	for _i in range(count):
		await tree.process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _prepare_baseline_state() -> void:
	DataRegistry.load_all()
	GameState.new_game()
	GameState.set_flag("flag_fortress_claimed", true)
	var starters: Array[String] = [
		"kaelen", "liora", "garrick", "brennan", "talia", "mireille",
		"seraphina", "orion", "vesper", "dante", "elena", "rowan",
		"torin", "cedric", "aeliana", "isolde", "magdalena", "freya_storm",
	]
	for sid in starters:
		GameState.recruit_star(sid, false)
		GameState.award_xp(sid, 12000)
	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "liora")
	GameState.set_formation_slot(2, "garrick")
	GameState.set_formation_slot(3, "talia")
	GameState.set_formation_slot(4, "seraphina")
	GameState.set_formation_slot(5, "mireille")
	GameState.add_item("item_herb", 5)
	GameState.add_item("helm_steel_helm", 2)
	GameState.add_item("armor_chainmail", 2)
	GameState.add_item("shield_iron", 2)
	GameState.add_item("acc_power_glove", 2)


func _audit_packed_scene(label: String, scene_path: String, ctx: Dictionary, exerciser: Callable) -> void:
	var exists: bool = ResourceLoader.exists(scene_path)
	_assert(exists, "%s: scene resource exists (%s)" % [label, scene_path])
	if not exists:
		return

	var packed: PackedScene = load(scene_path) as PackedScene
	_assert(packed != null, "%s: PackedScene loaded cleanly" % label)
	if packed == null:
		return

	var root: Window = get_tree().root
	await _flush_frames(2)
	var before_all: int = _orphan_count()
	var max_cycle_delta: int = 0
	var prev_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)

	for cycle in range(1, CYCLES_PER_SCENE + 1):
		_prepare_baseline_state()
		SceneRouter.pending_context = ctx.duplicate(true)
		await _flush_frames(1)
		var before_c: int = _orphan_count()

		var inst: Node = packed.instantiate()
		_assert(inst != null, "%s [cycle %d]: instantiated cleanly" % [label, cycle])
		if inst != null:
			root.add_child(inst)
			await _flush_frames(1)
			if exerciser.is_valid():
				exerciser.call(inst)
			await _flush_frames(1)
			if is_instance_valid(inst):
				if inst.get_parent() != null:
					inst.get_parent().remove_child(inst)
				inst.free()
			await _flush_frames(2)

		var after_c: int = _orphan_count()
		var delta_c: int = after_c - before_c
		if delta_c > max_cycle_delta:
			max_cycle_delta = delta_c
		_assert(delta_c == 0, "%s [cycle %d]: zero orphan node leak (before=%d, after=%d, delta=%d)" % [label, cycle, before_c, after_c, delta_c])
		if delta_c != 0:
			print_orphan_nodes()

	SceneRouter.pending_context = prev_ctx
	await _flush_frames(2)
	var after_all: int = _orphan_count()
	var total_delta: int = after_all - before_all
	_assert(total_delta == 0, "%s: zero cumulative orphan node leak across %d cycles (delta=%d)" % [label, CYCLES_PER_SCENE, total_delta])

	_scene_reports.append({
		"label": label,
		"cycles": CYCLES_PER_SCENE,
		"before": before_all,
		"after": after_all,
		"delta": total_delta,
		"max_cycle_delta": max_cycle_delta,
	})
	print("  [%-34s] %d cycles | orphans %d -> %d (delta=%d)" % [label, CYCLES_PER_SCENE, before_all, after_all, total_delta])


func _audit_script_overlay(label: String, factory: Callable, exerciser: Callable) -> void:
	var root: Window = get_tree().root
	await _flush_frames(2)
	var before_all: int = _orphan_count()
	var max_cycle_delta: int = 0

	for cycle in range(1, CYCLES_PER_SCENE + 1):
		_prepare_baseline_state()
		await _flush_frames(1)
		var before_c: int = _orphan_count()

		var inst_v: Variant = factory.call()
		var inst: Node = inst_v as Node
		_assert(inst != null, "%s [cycle %d]: instantiated cleanly" % [label, cycle])
		if inst != null:
			root.add_child(inst)
			await _flush_frames(1)
			if exerciser.is_valid():
				exerciser.call(inst)
			await _flush_frames(1)
			if is_instance_valid(inst):
				if inst.get_parent() != null:
					inst.get_parent().remove_child(inst)
				inst.free()
			await _flush_frames(2)

		var after_c: int = _orphan_count()
		var delta_c: int = after_c - before_c
		if delta_c > max_cycle_delta:
			max_cycle_delta = delta_c
		_assert(delta_c == 0, "%s [cycle %d]: zero orphan node leak (before=%d, after=%d, delta=%d)" % [label, cycle, before_c, after_c, delta_c])
		if delta_c != 0:
			print_orphan_nodes()

	await _flush_frames(2)
	var after_all: int = _orphan_count()
	var total_delta: int = after_all - before_all
	_assert(total_delta == 0, "%s: zero cumulative orphan node leak across %d cycles (delta=%d)" % [label, CYCLES_PER_SCENE, total_delta])

	_scene_reports.append({
		"label": label,
		"cycles": CYCLES_PER_SCENE,
		"before": before_all,
		"after": after_all,
		"delta": total_delta,
		"max_cycle_delta": max_cycle_delta,
	})
	print("  [%-34s] %d cycles | orphans %d -> %d (delta=%d)" % [label, CYCLES_PER_SCENE, before_all, after_all, total_delta])


func _exercise_title(inst: Node) -> void:
	if inst.has_method("open_controls_panel") and inst.has_method("close_controls_panel"):
		inst.call("open_controls_panel")
		inst.call("close_controls_panel")


func _exercise_map(inst: Node) -> void:
	if inst.has_method("_physics_process"):
		inst.call("_physics_process", 0.05)
	if inst.has_method("get_ambient_wildlife_layer"):
		var wl: Node2D = inst.call("get_ambient_wildlife_layer") as Node2D
		_assert(wl != null, "MapScene has valid AmbientWildlifeLayer during lifecycle")
	if inst.has_method("is_safe_stroll_tile"):
		var _safe: bool = bool(inst.call("is_safe_stroll_tile", 3, 3, -1))


func _exercise_battle(inst: Node) -> void:
	if inst.has_method("toggle_battle_speed"):
		inst.call("toggle_battle_speed")
		inst.call("toggle_battle_speed")
	var eng: CombatEngine = inst.get("engine") as CombatEngine
	if eng != null and not eng.enemies.is_empty() and inst.has_method("show_enemy_intel"):
		inst.call("show_enemy_intel", eng.enemies[0])
		inst.call("show_enemy_intel", {})
	if inst.has_method("build_repeat_commands"):
		var _cmds: Array = inst.call("build_repeat_commands") as Array


func _exercise_raid_battle(inst: Node) -> void:
	if inst.has_method("toggle_battle_speed"):
		inst.call("toggle_battle_speed")
		inst.call("toggle_battle_speed")


func _exercise_duel(inst: Node) -> void:
	if inst.has_method("_refresh_bars"):
		inst.call("_refresh_bars")


func _exercise_army_battle(inst: Node) -> void:
	if inst.has_method("_update_preview"):
		inst.call("_update_preview", Vector2i(1, 1))


func _exercise_epilogue(inst: Node) -> void:
	if inst.has_method("_on_ending_dialogue_completed"):
		inst.call("_on_ending_dialogue_completed", "dlg_ending_normal", {})
	if inst.has_method("begin_roll_call"):
		inst.call("begin_roll_call")
	if inst.has_method("next_spread"):
		inst.call("next_spread")
	if inst.has_method("show_campaign_chronicle"):
		inst.call("show_campaign_chronicle")


func _exercise_castle_facility(inst: Node) -> void:
	var fac: CastleFacilityUI = inst as CastleFacilityUI
	if fac == null:
		return
	fac.open_facility("inn")
	fac.open_facility("blacksmith")
	fac.open_facility("old_books")
	fac.open_facility("tablet")
	fac.visible = false


func _exercise_pause_menu(inst: Node) -> void:
	var pm: PauseMenu = inst as PauseMenu
	if pm == null:
		return
	pm.open_menu()
	pm.call("_switch_tab", "equipment", false)
	pm.call("_switch_tab", "stars", false)
	pm.close_menu()


func _exercise_dialogue_box(inst: Node) -> void:
	var db: DialogueBox = inst as DialogueBox
	if db == null:
		return
	db.play_scene("dlg_ch00_prologue")
	db.open_backlog()
	db.close_backlog()
	db.visible = false


func _exercise_fishing(inst: Node) -> void:
	var fg: FishingMiniGame = inst as FishingMiniGame
	if fg == null:
		return
	fg.start_fishing("fortress_docks_garden")
	fg._process(0.05)
	fg.close_fishing()


func _exercise_card_game(inst: Node) -> void:
	var cg: TabletopCardGame = inst as TabletopCardGame
	if cg == null:
		return
	cg.open_game()
	var start_res: Dictionary = cg.start_match("rival_01_tomas")
	_assert(bool(start_res.get("ok", false)), "TabletopCardGame started match vs rival_01_tomas cleanly")
	var move_res: Dictionary = cg.play_player_move(0, 1, 1, true)
	_assert(bool(move_res.get("ok", false)), "TabletopCardGame played player+AI move cleanly")
	cg._process(0.05)
	cg.close_game()


func _run_audit() -> void:
	print("========================================================================")
	print("  THE ASHEN BANNER — SCENE LIFECYCLE & ORPHAN NODE LEAK AUDIT (L2d)")
	print("========================================================================")

	_prepare_baseline_state()
	await _flush_frames(2)
	var global_start_orphans: int = _orphan_count()
	print("  Baseline orphan nodes before audit: %d\n" % global_start_orphans)

	# 1. TitleScene.tscn
	await _audit_packed_scene("TitleScene.tscn", "res://src/ui/TitleScene.tscn", {}, _exercise_title)

	# 2. MapScene.tscn across 3 biomes (fortress_courtyard, sunhaven_port, sunken_reliquary)
	await _audit_packed_scene("MapScene [fortress_courtyard]", "res://src/world/MapScene.tscn", {"map_id": "fortress_courtyard", "spawn_id": "default"}, _exercise_map)
	await _audit_packed_scene("MapScene [sunhaven_port]", "res://src/world/MapScene.tscn", {"map_id": "sunhaven_port", "spawn_id": "default"}, _exercise_map)
	await _audit_packed_scene("MapScene [sunken_reliquary]", "res://src/world/MapScene.tscn", {"map_id": "sunken_reliquary", "spawn_id": "default"}, _exercise_map)

	# 3. BattleScene.tscn
	await _audit_packed_scene("BattleScene.tscn", "res://src/battle/BattleScene.tscn", {
		"enemies": ["enemy_vaelor_footman", "enemy_vaelor_archer"],
		"is_boss": false,
		"return_map": "fortress_courtyard",
	}, _exercise_battle)

	# 4. RaidBattleScene.tscn
	await _audit_packed_scene("RaidBattleScene.tscn", "res://src/battle/RaidBattleScene.tscn", {
		"boss_ids": ["boss_malakor_vanguard"],
		"return_map": "fortress_courtyard",
	}, _exercise_raid_battle)

	# 5. DuelScene.tscn
	await _audit_packed_scene("DuelScene.tscn", "res://src/battle/DuelScene.tscn", {
		"duel_id": "duel_01",
		"return_map": "fortress_courtyard",
	}, _exercise_duel)

	# 6. ArmyBattleScene.tscn
	await _audit_packed_scene("ArmyBattleScene.tscn", "res://src/battle/ArmyBattleScene.tscn", {
		"war_id": "war_01",
		"return_map": "fortress_great_hall",
	}, _exercise_army_battle)

	# 7. EpilogueScene.tscn
	await _audit_packed_scene("EpilogueScene.tscn", "res://src/ui/EpilogueScene.tscn", {
		"ending_id": "ending_normal",
	}, _exercise_epilogue)

	# 8. CastleFacilityUI
	await _audit_script_overlay("CastleFacilityUI", func() -> Node: return CastleFacilityUI.new(), _exercise_castle_facility)

	# 9. PauseMenu
	await _audit_script_overlay("PauseMenu", func() -> Node: return PauseMenu.new(), _exercise_pause_menu)

	# 10. DialogueBox
	await _audit_script_overlay("DialogueBox", func() -> Node: return DialogueBox.new(), _exercise_dialogue_box)

	# 11. FishingMiniGame
	await _audit_script_overlay("FishingMiniGame", func() -> Node: return FishingMiniGame.new(), _exercise_fishing)

	# 12. TabletopCardGame (14th scene target)
	await _audit_script_overlay("TabletopCardGame", func() -> Node: return TabletopCardGame.new(), _exercise_card_game)

	await _flush_frames(3)
	var global_end_orphans: int = _orphan_count()
	var global_delta: int = global_end_orphans - global_start_orphans
	_assert(global_delta == 0, "Global orphan node delta across all %d scene targets == 0 (start=%d, end=%d, delta=%d)" % [_scene_reports.size(), global_start_orphans, global_end_orphans, global_delta])
	_assert(global_end_orphans == 0, "Final SceneTree orphan node count == 0 (got %d)" % global_end_orphans)

	print("\n========================================================================")
	print("  SCENE MEMORY AUDIT SUMMARY")
	print("========================================================================")
	print("  Scenes & overlays audited : %d (%d cycles each = %d mounts/frees)" % [_scene_reports.size(), CYCLES_PER_SCENE, _scene_reports.size() * CYCLES_PER_SCENE])
	print("  Orphan nodes (start->end) : %d -> %d (delta = %d)" % [global_start_orphans, global_end_orphans, global_delta])
	print("  Assertions                : %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		print("\n  FAILURES:")
		for f_msg in _failures:
			print("    * " + f_msg)
	print("========================================================================")

	get_tree().quit(1 if _failed > 0 else 0)
