extends Node
## Live Godot Headless Multi-Resolution UI Layout Geometry Auditor for "The Ashen Banner".
## Mounts every major interactive scene, modal overlay, pause tab, and castle facility
## inside 1280x720 (38 views) and flagship views inside 1920x1080 (13 views -> 51 total),
## pumps 3 process frames so Godot computes real Control layout rects, and verifies:
##   1. Visible non-scrollable top-level Panel/PanelContainer frames are >= 16x16 and within active viewport (+/-4px).
##   2. Visible scrollable Panel/PanelContainer frames inside ScrollContainers never collapse to 0px width.
##   3. Visible enabled Button controls have clickable hitboxes (>= 16x16) and stay on-screen when unclipped.
##   4. Visible TextureRect controls with assigned textures have valid non-zero texture & layout dimensions.
##   5. Zero orphan node leaks (delta == 0) after mounting & freeing every view.
##
## Run: godot --headless --path . tests/UILayoutAuditRunner.tscn

const VIEWPORT_W: float = 1280.0
const VIEWPORT_H: float = 720.0
const WIDESCREEN_W: float = 1920.0
const WIDESCREEN_H: float = 1080.0
const BOUNDS_TOLERANCE: float = 4.0
const MIN_PANEL_DIM: float = 16.0
const MIN_BUTTON_DIM: float = 16.0
const LAYOUT_FRAMES: int = 3

var _active_viewport_w: float = VIEWPORT_W
var _active_viewport_h: float = VIEWPORT_H
var _passed_views: int = 0
var _failed_views: int = 0
var _passed_1280: int = 0
var _failed_1280: int = 0
var _passed_1920: int = 0
var _failed_1920: int = 0
var _total_controls: int = 0
var _total_panels: int = 0
var _total_buttons: int = 0
var _total_textures: int = 0
var _all_findings: Array[String] = []
var _view_reports: Array[Dictionary] = []


func _ready() -> void:
	call_deferred("_run_audit")


func _flush_frames(count: int = LAYOUT_FRAMES) -> void:
	var tree: SceneTree = get_tree()
	for _i in range(count):
		await tree.process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _set_viewport_size(width: int, height: int) -> Vector2i:
	var root: Window = get_tree().root
	var target: Vector2i = Vector2i(width, height)
	if root.size != target:
		root.size = target
	if root.content_scale_size != target:
		root.content_scale_size = target
	_active_viewport_w = float(width)
	_active_viewport_h = float(height)
	return root.size


func _ensure_viewport_size() -> Vector2i:
	return _set_viewport_size(int(VIEWPORT_W), int(VIEWPORT_H))


func _prepare_rich_state(recruit_all_108: bool = false) -> void:
	DataRegistry.load_all()
	GameState.new_game()
	GameState.set_flag("flag_fortress_claimed", true)
	GameState.castle_tier = 4
	GameState.potch = 50000
	GameState.current_map = "fortress_courtyard"

	if recruit_all_108:
		for sid_v in DataRegistry.stars.keys():
			var sid: String = str(sid_v)
			GameState.recruit_star(sid, false)
			GameState.award_xp(sid, 18000)
	else:
		var starters: Array[String] = [
			"kaelen", "liora", "garrick", "brennan", "talia", "mireille",
			"seraphina", "orion", "vesper", "dante", "elena", "rowan",
			"torin", "cedric", "aeliana", "isolde", "magdalena", "freya_storm",
			"soren", "nyx", "lyra", "marcus", "kestrel", "sabine",
		]
		for sid in starters:
			GameState.recruit_star(sid, false)
			GameState.award_xp(sid, 15000)

	GameState.set_formation_slot(0, "kaelen")
	GameState.set_formation_slot(1, "liora")
	GameState.set_formation_slot(2, "garrick")
	GameState.set_formation_slot(3, "talia")
	GameState.set_formation_slot(4, "seraphina")
	GameState.set_formation_slot(5, "mireille")

	GameState.add_item("item_herb", 10)
	GameState.add_item("item_mega_medicine", 5)
	GameState.add_item("helm_steel_helm", 2)
	GameState.add_item("armor_chainmail", 2)
	GameState.add_item("shield_iron", 2)
	GameState.add_item("acc_power_glove", 2)

	var visited_maps: Array[String] = [
		"fortress_courtyard", "fortress_great_hall", "fortress_market_wing",
		"fortress_docks_garden", "sunhaven_port", "greenhollow_village",
		"frostwatch_village", "red_lantern_camp", "cedarvale_town",
		"silverweir_ferry_crossing", "world_overworld",
	]
	for mid in visited_maps:
		if GameState.has_method("mark_map_visited"):
			GameState.call("mark_map_visited", mid)


func _is_horizontal_scrollable(sc: ScrollContainer) -> bool:
	return sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED


func _is_vertical_scrollable(sc: ScrollContainer) -> bool:
	return sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED


func _rel_path(root_node: Node, node: Node) -> String:
	if node == root_node:
		return root_node.name
	var p: NodePath = root_node.get_path_to(node)
	return str(p)


func _rect_str(r: Rect2) -> String:
	return "Rect2(x=%.1f, y=%.1f, w=%.1f, h=%.1f | end=(%.1f, %.1f))" % [
		r.position.x, r.position.y, r.size.x, r.size.y, r.end.x, r.end.y
	]


func _walk_controls(
	root_node: Node,
	node: Node,
	in_screen_space: bool,
	in_v_scroll: bool,
	in_h_scroll: bool,
	in_panel: bool,
	stats: Dictionary
) -> void:
	if node == null or not is_instance_valid(node):
		return

	if node is CanvasLayer:
		var cl: CanvasLayer = node as CanvasLayer
		if not cl.visible:
			return
		for child in cl.get_children():
			_walk_controls(root_node, child, true, false, false, false, stats)
		return

	if node is CanvasItem:
		var ci: CanvasItem = node as CanvasItem
		if not ci.visible:
			return

	var next_screen_space: bool = in_screen_space
	var next_v_scroll: bool = in_v_scroll
	var next_h_scroll: bool = in_h_scroll
	var next_panel: bool = in_panel

	if node is Control:
		var ctrl: Control = node as Control
		if node == root_node:
			next_screen_space = true

		if next_screen_space:
			stats["controls"] = int(stats["controls"]) + 1
			var rect: Rect2 = ctrl.get_global_rect()
			var path_s: String = _rel_path(root_node, ctrl)
			var issues: Array = stats["issues"] as Array

			if ctrl is ScrollContainer:
				var sc: ScrollContainer = ctrl as ScrollContainer
				next_v_scroll = in_v_scroll or _is_vertical_scrollable(sc)
				next_h_scroll = in_h_scroll or _is_horizontal_scrollable(sc)

			if ctrl is Panel or ctrl is PanelContainer:
				stats["panels"] = int(stats["panels"]) + 1
				var is_top_level_panel: bool = not in_panel
				var is_decorative_leaf: bool = (
					(ctrl is Panel)
					and not (ctrl is PanelContainer)
					and ctrl.get_child_count() == 0
					and ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE
				)
				if not in_v_scroll and not in_h_scroll:
					if is_top_level_panel and not is_decorative_leaf:
						if rect.size.x < MIN_PANEL_DIM or rect.size.y < MIN_PANEL_DIM:
							issues.append("COLLAPSED_PANEL [%s]: %s (min %.0fx%.0f)" % [path_s, _rect_str(rect), MIN_PANEL_DIM, MIN_PANEL_DIM])
					elif is_decorative_leaf:
						if rect.size.x <= 0.0 or rect.size.y <= 0.0:
							issues.append("ZERO_DECOR_PANEL [%s]: %s" % [path_s, _rect_str(rect)])
					var oob_x: bool = rect.position.x < -BOUNDS_TOLERANCE or rect.end.x > _active_viewport_w + BOUNDS_TOLERANCE
					var oob_y: bool = rect.position.y < -BOUNDS_TOLERANCE or rect.end.y > _active_viewport_h + BOUNDS_TOLERANCE
					if oob_x or oob_y:
						issues.append("PANEL_OOB [%s]: %s (viewport %.0fx%.0f +/-%.0f)" % [path_s, _rect_str(rect), _active_viewport_w, _active_viewport_h, BOUNDS_TOLERANCE])
				else:
					# Inside a ScrollContainer: never collapse to 0px width; enforce horizontal bounds unless horizontally scrollable
					if rect.size.x < 1.0:
						issues.append("SCROLL_PANEL_ZERO_WIDTH [%s]: %s" % [path_s, _rect_str(rect)])
					if not in_h_scroll:
						if rect.position.x < -BOUNDS_TOLERANCE or rect.end.x > _active_viewport_w + BOUNDS_TOLERANCE:
							issues.append("SCROLL_PANEL_HORIZ_OOB [%s]: %s" % [path_s, _rect_str(rect)])
				next_panel = true

			if ctrl is Button:
				var btn: Button = ctrl as Button
				if not btn.disabled:
					stats["buttons"] = int(stats["buttons"]) + 1
					if rect.size.x < MIN_BUTTON_DIM or rect.size.y < MIN_BUTTON_DIM:
						issues.append("TINY_BUTTON [%s] (text='%s'): %s (min %.0fx%.0f)" % [path_s, btn.text.left(28), _rect_str(rect), MIN_BUTTON_DIM, MIN_BUTTON_DIM])
					if not in_v_scroll and not in_h_scroll:
						var b_oob_x: bool = rect.position.x < -BOUNDS_TOLERANCE or rect.end.x > _active_viewport_w + BOUNDS_TOLERANCE
						var b_oob_y: bool = rect.position.y < -BOUNDS_TOLERANCE or rect.end.y > _active_viewport_h + BOUNDS_TOLERANCE
						if b_oob_x or b_oob_y:
							issues.append("BUTTON_OOB [%s] (text='%s'): %s" % [path_s, btn.text.left(28), _rect_str(rect)])

			if ctrl is TextureRect:
				var tr: TextureRect = ctrl as TextureRect
				if tr.texture != null:
					stats["textures"] = int(stats["textures"]) + 1
					var tw: int = tr.texture.get_width()
					var th: int = tr.texture.get_height()
					if tw <= 0 or th <= 0:
						issues.append("INVALID_TEXTURE_DIM [%s]: tex=%dx%d" % [path_s, tw, th])
					if rect.size.x <= 0.0 or rect.size.y <= 0.0:
						issues.append("COLLAPSED_TEXTURERECT [%s]: %s (tex=%dx%d)" % [path_s, _rect_str(rect), tw, th])

	for child in node.get_children():
		_walk_controls(root_node, child, next_screen_space, next_v_scroll, next_h_scroll, next_panel, stats)


func _audit_mounted_view(view_label: String, inst: Node) -> Dictionary:
	await _flush_frames(LAYOUT_FRAMES)
	var stats: Dictionary = {
		"label": view_label,
		"controls": 0,
		"panels": 0,
		"buttons": 0,
		"textures": 0,
		"issues": [],
	}
	var root_in_screen: bool = inst is Control
	_walk_controls(inst, inst, root_in_screen, false, false, false, stats)
	return stats


func _record_view_report(stats: Dictionary, orphan_before: int, orphan_after: int) -> void:
	var label: String = str(stats["label"])
	var controls: int = int(stats["controls"])
	var panels: int = int(stats["panels"])
	var buttons: int = int(stats["buttons"])
	var textures: int = int(stats["textures"])
	var issues: Array = stats["issues"] as Array
	var orphan_delta: int = orphan_after - orphan_before

	if controls == 0:
		issues.append("NO_VISIBLE_CONTROLS: mounted view rendered 0 visible screen-space Control nodes")
	if orphan_delta != 0:
		issues.append("ORPHAN_LEAK: orphans %d -> %d (delta=%d)" % [orphan_before, orphan_after, orphan_delta])

	_total_controls += controls
	_total_panels += panels
	_total_buttons += buttons
	_total_textures += textures

	var ok: bool = issues.is_empty()
	var is_widescreen: bool = int(_active_viewport_w) == int(WIDESCREEN_W) and int(_active_viewport_h) == int(WIDESCREEN_H)
	if ok:
		_passed_views += 1
		if is_widescreen:
			_passed_1920 += 1
		else:
			_passed_1280 += 1
	else:
		_failed_views += 1
		if is_widescreen:
			_failed_1920 += 1
		else:
			_failed_1280 += 1
		for issue_v in issues:
			_all_findings.append("[%s] %s" % [label, str(issue_v)])

	var status_str: String = "PASS" if ok else "FAIL"
	print("  [%s] %-54s | ctrl=%3d pnl=%2d btn=%3d tex=%2d | orphans %d->%d | issues=%d" % [
		status_str, label, controls, panels, buttons, textures, orphan_before, orphan_after, issues.size()
	])
	if not ok:
		for issue_v in issues:
			print("         ! %s" % str(issue_v))

	_view_reports.append({
		"label": label,
		"resolution": "%dx%d" % [int(_active_viewport_w), int(_active_viewport_h)],
		"status": status_str,
		"controls": controls,
		"panels": panels,
		"buttons": buttons,
		"textures": textures,
		"orphan_before": orphan_before,
		"orphan_after": orphan_after,
		"issues": issues,
	})


func _free_instance(inst: Node) -> void:
	if inst != null and is_instance_valid(inst):
		if inst.get_parent() != null:
			inst.get_parent().remove_child(inst)
		inst.free()


func _audit_packed_scene_single(
	label: String,
	scene_path: String,
	ctx: Dictionary,
	setup_cb: Callable,
	recruit_all_108: bool = false
) -> void:
	var root: Window = get_tree().root
	var prev_ctx: Dictionary = SceneRouter.pending_context.duplicate(true)
	_prepare_rich_state(recruit_all_108)
	SceneRouter.pending_context = ctx.duplicate(true)
	await _flush_frames(2)
	var before_o: int = _orphan_count()

	var packed: PackedScene = load(scene_path) as PackedScene
	var inst: Node = packed.instantiate() if packed != null else null
	var stats: Dictionary = {
		"label": label,
		"controls": 0,
		"panels": 0,
		"buttons": 0,
		"textures": 0,
		"issues": [],
	}
	if inst == null:
		(stats["issues"] as Array).append("INSTANTIATE_FAILED: could not load/instantiate %s" % scene_path)
	else:
		root.add_child(inst)
		if inst is Control:
			var c_inst: Control = inst as Control
			c_inst.set_anchors_preset(Control.PRESET_FULL_RECT)
		await _flush_frames(1)
		if setup_cb.is_valid():
			setup_cb.call(inst)
		stats = await _audit_mounted_view(label, inst)
		_free_instance(inst)

	SceneRouter.pending_context = prev_ctx
	await _flush_frames(2)
	var after_o: int = _orphan_count()
	if after_o != before_o:
		print_orphan_nodes()
	_record_view_report(stats, before_o, after_o)


func _audit_script_overlay_single(
	label: String,
	factory: Callable,
	setup_cb: Callable,
	teardown_cb: Callable = Callable(),
	recruit_all_108: bool = false
) -> void:
	var root: Window = get_tree().root
	_prepare_rich_state(recruit_all_108)
	await _flush_frames(2)
	var before_o: int = _orphan_count()

	var inst_v: Variant = factory.call()
	var inst: Node = inst_v as Node
	var stats: Dictionary = {
		"label": label,
		"controls": 0,
		"panels": 0,
		"buttons": 0,
		"textures": 0,
		"issues": [],
	}
	if inst == null:
		(stats["issues"] as Array).append("INSTANTIATE_FAILED: factory returned null")
	else:
		root.add_child(inst)
		await _flush_frames(1)
		if setup_cb.is_valid():
			setup_cb.call(inst)
		stats = await _audit_mounted_view(label, inst)
		if teardown_cb.is_valid():
			teardown_cb.call(inst)
		_free_instance(inst)

	await _flush_frames(2)
	var after_o: int = _orphan_count()
	if after_o != before_o:
		print_orphan_nodes()
	_record_view_report(stats, before_o, after_o)


func _audit_dialogue_box_view(label: String) -> void:
	var root: Window = get_tree().root
	_prepare_rich_state(false)
	await _flush_frames(2)
	var before_o: int = _orphan_count()

	var db: DialogueBox = DialogueBox.new()
	var stats: Dictionary = {
		"label": label,
		"controls": 0,
		"panels": 0,
		"buttons": 0,
		"textures": 0,
		"issues": [],
	}
	root.add_child(db)
	await _flush_frames(1)

	var started: bool = db.play_scene("dlg_ch01_willow_pact")
	if started:
		for _step: int in range(5):
			db.call("_advance", -1)
		db.call("_finish_typing")

	stats = await _audit_mounted_view(label, db)
	var issues: Array = stats["issues"] as Array

	if not started:
		issues.append("DIALOGUE_START_FAILED: play_scene('dlg_ch01_willow_pact') returned false")
	if not db.visible:
		issues.append("DIALOGUE_NOT_VISIBLE: DialogueBox CanvasLayer is hidden")

	var left_card: PanelContainer = db.get("_left_card") as PanelContainer
	var right_card: PanelContainer = db.get("_right_card") as PanelContainer
	var left_portrait: TextureRect = db.get("_left_portrait") as TextureRect
	var right_portrait: TextureRect = db.get("_right_portrait") as TextureRect
	var panel_ctrl: PanelContainer = db.get("_panel") as PanelContainer
	var speed_btn: Button = db.get("_speed_btn") as Button
	var auto_btn: Button = db.get("_auto_btn") as Button
	var log_btn: Button = db.get("_log_btn") as Button
	var text_lbl: RichTextLabel = db.get("_text_lbl") as RichTextLabel
	var choices_box: VBoxContainer = db.get("_choices_box") as VBoxContainer

	if left_card == null or not left_card.visible or left_portrait == null or left_portrait.texture == null:
		issues.append("MISSING_LEFT_PORTRAIT: dual-speaker left portrait frame or texture not visible")
	if right_card == null or not right_card.visible or right_portrait == null or right_portrait.texture == null:
		issues.append("MISSING_RIGHT_PORTRAIT: dual-speaker right portrait frame or texture not visible")
	if panel_ctrl == null or not panel_ctrl.visible:
		issues.append("MISSING_DIALOGUE_PANEL: bottom dialogue panel not visible")
	if speed_btn == null or not speed_btn.visible or not speed_btn.text.begins_with("Speed:"):
		issues.append("MISSING_SPEED_PILL: Speed pill button missing or hidden")
	if auto_btn == null or not auto_btn.visible or not auto_btn.text.begins_with("Auto:"):
		issues.append("MISSING_AUTO_PILL: Auto pill button missing or hidden")
	if log_btn == null or not log_btn.visible or log_btn.text != "Log [L]":
		issues.append("MISSING_LOG_PILL: Log [L] pill button missing or hidden")
	if text_lbl == null or not text_lbl.visible or text_lbl.text.strip_edges().is_empty():
		issues.append("MISSING_TEXT_BOX: Dialogue RichTextLabel missing, hidden, or empty")
	else:
		var t_rect: Rect2 = text_lbl.get_global_rect()
		if t_rect.size.x < MIN_PANEL_DIM or t_rect.size.y < MIN_PANEL_DIM:
			issues.append("COLLAPSED_TEXT_BOX: %s" % _rect_str(t_rect))
		elif (
			t_rect.position.x < -BOUNDS_TOLERANCE
			or t_rect.end.x > _active_viewport_w + BOUNDS_TOLERANCE
			or t_rect.position.y < -BOUNDS_TOLERANCE
			or t_rect.end.y > _active_viewport_h + BOUNDS_TOLERANCE
		):
			issues.append("TEXT_BOX_OOB: %s (viewport %.0fx%.0f)" % [_rect_str(t_rect), _active_viewport_w, _active_viewport_h])

	var visible_choice_btns: int = 0
	if choices_box != null and choices_box.visible:
		for ch_node: Node in choices_box.get_children():
			if ch_node is Button and not ch_node.is_queued_for_deletion():
				var cbtn: Button = ch_node as Button
				if cbtn.visible and not cbtn.disabled:
					visible_choice_btns += 1
	if visible_choice_btns < 2:
		issues.append("MISSING_CHOICE_BUTTONS: expected >= 2 visible choice buttons, got %d" % visible_choice_btns)

	db.visible = false
	_free_instance(db)
	AudioManager.stop_bgm()

	await _flush_frames(2)
	var after_o: int = _orphan_count()
	if after_o != before_o:
		print_orphan_nodes()
	_record_view_report(stats, before_o, after_o)


func _run_audit() -> void:
	var vp_size: Vector2i = _ensure_viewport_size()
	print("=====================================================================================================")
	print("  THE ASHEN BANNER — LIVE GODOT HEADLESS MULTI-RESOLUTION UI LAYOUT AUDITOR (1280x720 + 1920x1080)")
	print("=====================================================================================================")
	print("  Pass 1 Viewport: %dx%d | Bounds tolerance: +/-%.0fpx | Min panel/button: %.0fx%.0f | Frames/view: %d" % [
		vp_size.x, vp_size.y, BOUNDS_TOLERANCE, MIN_PANEL_DIM, MIN_BUTTON_DIM, LAYOUT_FRAMES
	])

	_prepare_rich_state(false)
	await _flush_frames(2)
	var global_start_orphans: int = _orphan_count()
	print("  Baseline orphan nodes before audit: %d\n" % global_start_orphans)

	# 1. TitleScene.tscn (Default + Controls modal)
	await _audit_packed_scene_single("TitleScene.tscn [Main]", "res://src/ui/TitleScene.tscn", {}, Callable())
	await _audit_packed_scene_single(
		"TitleScene.tscn [Controls Modal]",
		"res://src/ui/TitleScene.tscn",
		{},
		func(inst: Node) -> void:
			if inst.has_method("open_controls_panel"):
				inst.call("open_controls_panel")
	)

	# 2. MapScene.tscn — fortress_courtyard in Dawn, Noon, Dusk + [M] World Map + [F1] Controls Guide
	var fc_ctx: Dictionary = {"map_id": "fortress_courtyard", "spawn_id": "default"}
	await _audit_packed_scene_single(
		"MapScene [fortress_courtyard: Dawn]",
		"res://src/world/MapScene.tscn",
		fc_ctx,
		func(inst: Node) -> void:
			if inst.has_method("set_fortress_atmosphere_mode"):
				inst.call("set_fortress_atmosphere_mode", 0)
	)
	await _audit_packed_scene_single(
		"MapScene [fortress_courtyard: Noon]",
		"res://src/world/MapScene.tscn",
		fc_ctx,
		func(inst: Node) -> void:
			if inst.has_method("set_fortress_atmosphere_mode"):
				inst.call("set_fortress_atmosphere_mode", 1)
	)
	await _audit_packed_scene_single(
		"MapScene [fortress_courtyard: Dusk]",
		"res://src/world/MapScene.tscn",
		fc_ctx,
		func(inst: Node) -> void:
			if inst.has_method("set_fortress_atmosphere_mode"):
				inst.call("set_fortress_atmosphere_mode", 2)
	)
	await _audit_packed_scene_single(
		"MapScene [M] World Map Overlay",
		"res://src/world/MapScene.tscn",
		fc_ctx,
		func(inst: Node) -> void:
			if inst.has_method("_open_world_map"):
				inst.call("_open_world_map")
	)
	await _audit_packed_scene_single(
		"MapScene [F1] Controls Guide",
		"res://src/world/MapScene.tscn",
		fc_ctx,
		func(inst: Node) -> void:
			if inst.has_method("open_controls_modal"):
				inst.call("open_controls_modal")
	)

	# 3. PauseMenu.gd — all tabs (Party & Formation, Equipment, Unites & Runes, Chronicle, Side Quests, Stars, Convoy Bag, World Map, Save, Settings)
	var pause_tabs: Array[Array] = [
		["party", "PauseMenu [Party & Formation]"],
		["items", "PauseMenu [Bag / Convoy Inventory]"],
		["equipment", "PauseMenu [Equipment]"],
		["compendium", "PauseMenu [Unites & Runes]"],
		["chronicle", "PauseMenu [Chronicle & Quests]"],
		["side_quests", "PauseMenu [Side Quests]"],
		["stars", "PauseMenu [108 Stars Tablet]"],
		["world_map", "PauseMenu [World Map Travel]"],
		["save", "PauseMenu [Save / Load]"],
		["settings", "PauseMenu [Settings]"],
	]
	for tdef in pause_tabs:
		var tkey: String = str(tdef[0])
		var tlabel: String = str(tdef[1])
		await _audit_script_overlay_single(
			tlabel,
			func() -> Node: return PauseMenu.new(),
			func(inst: Node) -> void:
				var pm: PauseMenu = inst as PauseMenu
				if pm != null:
					pm.open_menu()
					pm.call("_switch_tab", tkey, false),
			func(inst: Node) -> void:
				var pm: PauseMenu = inst as PauseMenu
				if pm != null:
					pm.close_menu()
		)

	# 4. BattleScene.tscn (Standard Encounter + Boss Encounter)
	await _audit_packed_scene_single(
		"BattleScene [Standard Encounter]",
		"res://src/battle/BattleScene.tscn",
		{
			"enemies": ["enemy_vaelor_footman", "enemy_vaelor_archer"],
			"is_boss": false,
			"return_map": "fortress_courtyard",
		},
		Callable()
	)
	await _audit_packed_scene_single(
		"BattleScene [Boss Encounter]",
		"res://src/battle/BattleScene.tscn",
		{
			"enemies": ["boss_malakor_vanguard"],
			"is_boss": true,
			"return_map": "fortress_courtyard",
			"backdrop": "bg_red_lantern_night",
		},
		Callable()
	)

	# 5. RaidBattleScene.tscn
	await _audit_packed_scene_single(
		"RaidBattleScene.tscn [18-Hero Raid]",
		"res://src/battle/RaidBattleScene.tscn",
		{
			"boss_ids": ["boss_malakor_vanguard"],
			"return_map": "fortress_courtyard",
		},
		Callable()
	)

	# 6. DuelScene.tscn
	await _audit_packed_scene_single(
		"DuelScene.tscn [1v1 Duel]",
		"res://src/battle/DuelScene.tscn",
		{
			"duel_id": "duel_01",
			"return_map": "fortress_courtyard",
		},
		Callable()
	)

	# 7. ArmyBattleScene.tscn
	await _audit_packed_scene_single(
		"ArmyBattleScene.tscn [War Grid]",
		"res://src/battle/ArmyBattleScene.tscn",
		{
			"war_id": "war_01",
			"return_map": "fortress_great_hall",
		},
		Callable()
	)

	# 8. EpilogueScene.tscn (True Ending: Opening, Roll Call, Campaign Chronicle)
	await _audit_packed_scene_single(
		"EpilogueScene [True Ending: Opening]",
		"res://src/ui/EpilogueScene.tscn",
		{"ending_id": "ending_true_108"},
		Callable(),
		true
	)
	await _audit_packed_scene_single(
		"EpilogueScene [True Ending: Roll Call]",
		"res://src/ui/EpilogueScene.tscn",
		{"ending_id": "ending_true_108"},
		func(inst: Node) -> void:
			if inst.has_method("_on_ending_dialogue_completed"):
				inst.call("_on_ending_dialogue_completed", "dlg_ending_true_108", {})
			if inst.has_method("begin_roll_call"):
				inst.call("begin_roll_call"),
		true
	)
	await _audit_packed_scene_single(
		"EpilogueScene [True Ending: Chronicle]",
		"res://src/ui/EpilogueScene.tscn",
		{"ending_id": "ending_true_108"},
		func(inst: Node) -> void:
			if inst.has_method("_on_ending_dialogue_completed"):
				inst.call("_on_ending_dialogue_completed", "dlg_ending_true_108", {})
			if inst.has_method("show_campaign_chronicle"):
				inst.call("show_campaign_chronicle"),
		true
	)

	# 9. TabletopCardGame.gd (Lobby + Active 3x3 Match)
	await _audit_script_overlay_single(
		"TabletopCardGame [Lobby]",
		func() -> Node: return TabletopCardGame.new(),
		func(inst: Node) -> void:
			var cg: TabletopCardGame = inst as TabletopCardGame
			if cg != null:
				cg.open_game(),
		func(inst: Node) -> void:
			var cg: TabletopCardGame = inst as TabletopCardGame
			if cg != null:
				cg.close_game()
	)
	await _audit_script_overlay_single(
		"TabletopCardGame [Active Match]",
		func() -> Node: return TabletopCardGame.new(),
		func(inst: Node) -> void:
			var cg: TabletopCardGame = inst as TabletopCardGame
			if cg != null:
				cg.open_game()
				cg.start_match("rival_01_tomas"),
		func(inst: Node) -> void:
			var cg: TabletopCardGame = inst as TabletopCardGame
			if cg != null:
				cg.close_game()
	)

	# 10. FishingMiniGame.gd
	await _audit_script_overlay_single(
		"FishingMiniGame [fortress_docks_garden]",
		func() -> Node: return FishingMiniGame.new(),
		func(inst: Node) -> void:
			var fg: FishingMiniGame = inst as FishingMiniGame
			if fg != null:
				fg.start_fishing("fortress_docks_garden"),
		func(inst: Node) -> void:
			var fg: FishingMiniGame = inst as FishingMiniGame
			if fg != null:
				fg.close_fishing()
	)

	# 11. CastleFacilityUI.gd — all 9 specified facilities
	var facilities: Array[String] = [
		"blacksmith",
		"crafting",
		"dice",
		"war_room",
		"region_atlas",
		"gallery",
		"theater",
		"bounty_board",
		"suggestion_box",
	]
	for fac_id in facilities:
		var cap_fac: String = fac_id
		await _audit_script_overlay_single(
			"CastleFacilityUI [%s]" % cap_fac,
			func() -> Node: return CastleFacilityUI.new(),
			func(inst: Node) -> void:
				var fac: CastleFacilityUI = inst as CastleFacilityUI
				if fac != null:
					fac.open_facility(cap_fac),
			func(inst: Node) -> void:
				var fac: CastleFacilityUI = inst as CastleFacilityUI
				if fac != null:
					fac.visible = false
		)

	# 11b. DialogueBox.gd — Dual-Speaker + Speed / Auto / Log [L] Pills + Branching Choices @ 1280x720
	await _audit_dialogue_box_view("DialogueBox [Dual-Speaker + Speed/Auto Pills @ 1280x720]")

	# =========================================================================
	# PASS 2: 1920x1080 Widescreen / MacBook Pro Retina (13 Flagship Views)
	# =========================================================================
	var wide_size: Vector2i = _set_viewport_size(int(WIDESCREEN_W), int(WIDESCREEN_H))
	await _flush_frames(2)
	var wide_vis: Vector2 = get_tree().root.get_visible_rect().size
	print("\n-----------------------------------------------------------------------------------------------------")
	print("  PASS 2 — 1920x1080 WIDESCREEN / RETINA AUDIT (root=%dx%d, visible_rect=%.0fx%.0f)" % [
		wide_size.x, wide_size.y, wide_vis.x, wide_vis.y
	])
	print("-----------------------------------------------------------------------------------------------------")

	# 12. TitleScene.tscn [Main @ 1920x1080]
	await _audit_packed_scene_single("TitleScene.tscn [Main @ 1920x1080]", "res://src/ui/TitleScene.tscn", {}, Callable())

	# 13. MapScene.tscn [fortress_courtyard Noon @ 1920x1080]
	await _audit_packed_scene_single(
		"MapScene.tscn [fortress_courtyard Noon @ 1920x1080]",
		"res://src/world/MapScene.tscn",
		fc_ctx,
		func(inst: Node) -> void:
			if inst.has_method("set_fortress_atmosphere_mode"):
				inst.call("set_fortress_atmosphere_mode", 1)
	)

	# 14-15. PauseMenu [party @ 1920x1080] & PauseMenu [settings @ 1920x1080]
	var wide_pause_tabs: Array[Array] = [
		["party", "PauseMenu [party @ 1920x1080]"],
		["settings", "PauseMenu [settings @ 1920x1080]"],
	]
	for wtdef in wide_pause_tabs:
		var wtkey: String = str(wtdef[0])
		var wtlabel: String = str(wtdef[1])
		await _audit_script_overlay_single(
			wtlabel,
			func() -> Node: return PauseMenu.new(),
			func(inst: Node) -> void:
				var pm: PauseMenu = inst as PauseMenu
				if pm != null:
					pm.open_menu()
					pm.call("_switch_tab", wtkey, false),
			func(inst: Node) -> void:
				var pm: PauseMenu = inst as PauseMenu
				if pm != null:
					pm.close_menu()
		)

	# 16. BattleScene [Boss Encounter @ 1920x1080]
	await _audit_packed_scene_single(
		"BattleScene [Boss Encounter @ 1920x1080]",
		"res://src/battle/BattleScene.tscn",
		{
			"enemies": ["boss_malakor_vanguard"],
			"is_boss": true,
			"return_map": "fortress_courtyard",
			"backdrop": "bg_red_lantern_night",
		},
		Callable()
	)

	# 17. RaidBattleScene.tscn [18-Hero Raid @ 1920x1080]
	await _audit_packed_scene_single(
		"RaidBattleScene.tscn [18-Hero Raid @ 1920x1080]",
		"res://src/battle/RaidBattleScene.tscn",
		{
			"boss_ids": ["boss_malakor_vanguard"],
			"return_map": "fortress_courtyard",
		},
		Callable()
	)

	# 18. DuelScene.tscn [1v1 Duel @ 1920x1080]
	await _audit_packed_scene_single(
		"DuelScene.tscn [1v1 Duel @ 1920x1080]",
		"res://src/battle/DuelScene.tscn",
		{
			"duel_id": "duel_01",
			"return_map": "fortress_courtyard",
		},
		Callable()
	)

	# 19. ArmyBattleScene.tscn [War Grid @ 1920x1080]
	await _audit_packed_scene_single(
		"ArmyBattleScene.tscn [War Grid @ 1920x1080]",
		"res://src/battle/ArmyBattleScene.tscn",
		{
			"war_id": "war_01",
			"return_map": "fortress_great_hall",
		},
		Callable()
	)

	# 20. EpilogueScene [True Ending: Roll Call @ 1920x1080]
	await _audit_packed_scene_single(
		"EpilogueScene [True Ending: Roll Call @ 1920x1080]",
		"res://src/ui/EpilogueScene.tscn",
		{"ending_id": "ending_true_108"},
		func(inst: Node) -> void:
			if inst.has_method("_on_ending_dialogue_completed"):
				inst.call("_on_ending_dialogue_completed", "dlg_ending_true_108", {})
			if inst.has_method("begin_roll_call"):
				inst.call("begin_roll_call"),
		true
	)

	# 21-23. CastleFacilityUI [blacksmith / dice / region_atlas @ 1920x1080]
	var wide_facilities: Array[String] = ["blacksmith", "dice", "region_atlas"]
	for wfac_id in wide_facilities:
		var cap_wfac: String = wfac_id
		await _audit_script_overlay_single(
			"CastleFacilityUI [%s @ 1920x1080]" % cap_wfac,
			func() -> Node: return CastleFacilityUI.new(),
			func(inst: Node) -> void:
				var fac: CastleFacilityUI = inst as CastleFacilityUI
				if fac != null:
					fac.open_facility(cap_wfac),
			func(inst: Node) -> void:
				var fac: CastleFacilityUI = inst as CastleFacilityUI
				if fac != null:
					fac.visible = false
		)

	# 24. DialogueBox.gd — Dual-Speaker + Speed / Auto / Log [L] Pills + Branching Choices @ 1920x1080
	await _audit_dialogue_box_view("DialogueBox [Dual-Speaker + Speed/Auto Pills @ 1920x1080]")

	# Cleanly restore viewport/root size back to 1280x720
	var restored_size: Vector2i = _set_viewport_size(int(VIEWPORT_W), int(VIEWPORT_H))
	await _flush_frames(3)
	var restored_ok: bool = (
		restored_size == Vector2i(int(VIEWPORT_W), int(VIEWPORT_H))
		and get_tree().root.content_scale_size == Vector2i(int(VIEWPORT_W), int(VIEWPORT_H))
	)
	if not restored_ok:
		_all_findings.append("VIEWPORT_RESTORE_FAILED: expected 1280x720, got root.size=%s content_scale_size=%s" % [
			str(restored_size), str(get_tree().root.content_scale_size)
		])

	var global_end_orphans: int = _orphan_count()
	var global_delta: int = global_end_orphans - global_start_orphans

	print("\n=====================================================================================================")
	print("  MULTI-RESOLUTION UI LAYOUT GEOMETRY AUDIT SUMMARY")
	print("=====================================================================================================")
	print("  Pass 1 (1280x720)         : %d (%d PASS, %d FAIL)" % [_passed_1280 + _failed_1280, _passed_1280, _failed_1280])
	print("  Pass 2 (1920x1080)        : %d (%d PASS, %d FAIL)" % [_passed_1920 + _failed_1920, _passed_1920, _failed_1920])
	print("  Total views audited       : %d (%d PASS, %d FAIL)" % [_view_reports.size(), _passed_views, _failed_views])
	print("  Controls / Panels         : %d visible controls, %d panels" % [_total_controls, _total_panels])
	print("  Buttons / TextureRects    : %d enabled buttons, %d assigned TextureRects" % [_total_buttons, _total_textures])
	print("  Viewport restored         : %dx%d (%s)" % [restored_size.x, restored_size.y, "OK" if restored_ok else "FAIL"])
	print("  Orphan nodes (start->end) : %d -> %d (delta = %d)" % [global_start_orphans, global_end_orphans, global_delta])
	if not _all_findings.is_empty():
		print("\n  LAYOUT FINDINGS (%d):" % _all_findings.size())
		for f_msg in _all_findings:
			print("    * %s" % f_msg)
	if global_delta != 0:
		print("\n  [FAIL] Global orphan node delta != 0 (%d -> %d)" % [global_start_orphans, global_end_orphans])
	print("=====================================================================================================")

	var exit_code: int = 1 if (_failed_views > 0 or not restored_ok or global_delta != 0 or global_end_orphans != 0) else 0
	get_tree().quit(exit_code)
