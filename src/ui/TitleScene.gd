extends Control
## Animated Title Screen for The Ashen Banner with Nano Banana 3 key art, NG+ Legacy Banner, Difficulty Tooltips, Save Loader, and Sound Test.

const NG_PLUS_META_PATH: String = "user://ng_plus_meta.json"

var _load_panel: PanelContainer
var _sound_panel: PanelContainer
var _controls_overlay: Control = null
var _btn_new: Button
var _btn_diff: Button
var _btn_cont: Button
var _btn_sound: Button
var _btn_guide: Button
var _diff_sub_lbl: Label
var _ng_plus_banner: PanelContainer


func _ready() -> void:
	GamepadBinder.bind_defaults()
	AudioManager.play_bgm("bgm_title")
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_F1 or ke.physical_keycode == KEY_F1):
			if is_controls_panel_open():
				close_controls_panel()
			elif (_load_panel == null or not is_instance_valid(_load_panel)) and (_sound_panel == null or not is_instance_valid(_sound_panel)):
				open_controls_panel()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
		if is_controls_panel_open():
			close_controls_panel()
			get_viewport().set_input_as_handled()
			return
		if _load_panel != null and is_instance_valid(_load_panel):
			_close_load_panel()
			get_viewport().set_input_as_handled()
			return
		if _sound_panel != null and is_instance_valid(_sound_panel):
			_close_sound_panel()
			get_viewport().set_input_as_handled()
			return


func _load_ng_plus_meta_safe() -> Dictionary:
	if not FileAccess.file_exists(NG_PLUS_META_PATH):
		return {}
	var raw_txt: String = FileAccess.get_file_as_string(NG_PLUS_META_PATH)
	if raw_txt.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw_txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	return {}


func _build_ui() -> void:
	# Background painted CG (linear filtered for lush painting look)
	var bg := TextureRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.texture = DataRegistry.get_cg_texture("cg_title_banner")
	add_child(bg)

	# Warm cinematic gradient vignette + atmospheric dawn shader
	var tint := ColorRect.new()
	tint.set_anchors_preset(PRESET_FULL_RECT)
	tint.color = Color(0.05, 0.03, 0.07, 0.30)
	var sh_path: String = "res://assets/shaders/warm_atmosphere.gdshader"
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(sh_path):
		var mat := ShaderMaterial.new()
		mat.shader = load(sh_path)
		mat.set_shader_parameter("vignette_strength", 0.38)
		mat.set_shader_parameter("warm_lift", 0.06)
		tint.material = mat
	add_child(tint)

	# Title Crest Top Banner
	var title_box := VBoxContainer.new()
	title_box.set_anchors_preset(PRESET_TOP_WIDE)
	title_box.offset_top = 34
	title_box.offset_bottom = 250
	title_box.add_theme_constant_override("separation", 6)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(title_box)

	var sup := UITheme.make_label("THE 108 OATHS OF ORENTHIA & VAELOR", 15, UITheme.TEXT_GOLD)
	sup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(sup)

	var main_title := UITheme.make_label("THE ASHEN BANNER", 62, UITheme.TEXT_CREAM)
	main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_title.add_theme_color_override("font_shadow_color", Color(0.12, 0.04, 0.06, 0.95))
	main_title.add_theme_constant_override("shadow_offset_x", 3)
	main_title.add_theme_constant_override("shadow_offset_y", 4)
	title_box.add_child(main_title)

	var sub := UITheme.make_label("A Political Fantasy RPG of 108 Stars, Twin Seals, and Divided Brothers", 18, Color(0.95, 0.88, 0.72, 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(sub)

	# Gleaming Gold NG+ Legacy Banner when Clear Data exists
	if FileAccess.file_exists(NG_PLUS_META_PATH):
		var ng_meta: Dictionary = _load_ng_plus_meta_safe()
		var ng_center := CenterContainer.new()
		title_box.add_child(ng_center)

		_ng_plus_banner = PanelContainer.new()
		var ng_sb: StyleBoxFlat = UITheme.make_panel_style(
			Color(0.22, 0.15, 0.04, 0.94),
			Color(1.0, 0.86, 0.36, 1.0),
			8,
			2
		)
		ng_sb.content_margin_left = 20
		ng_sb.content_margin_right = 20
		ng_sb.content_margin_top = 7
		ng_sb.content_margin_bottom = 7
		_ng_plus_banner.add_theme_stylebox_override("panel", ng_sb)
		ng_center.add_child(_ng_plus_banner)

		var ng_vb := VBoxContainer.new()
		ng_vb.add_theme_constant_override("separation", 2)
		_ng_plus_banner.add_child(ng_vb)

		var ng_title := UITheme.make_label("★ NEW GAME+ LEGACY READY (+5,000 Potch & Archives)", 16, Color(1.0, 0.91, 0.50, 1.0))
		ng_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ng_vb.add_child(ng_title)

		var clears: int = int(ng_meta.get("clear_count", 0))
		var endings_v: Variant = ng_meta.get("unlocked_endings", [])
		var endings_cnt: int = (endings_v as Array).size() if typeof(endings_v) == TYPE_ARRAY else 0
		if clears > 0 or endings_cnt > 0:
			var ng_sub := UITheme.make_label(
				"Cleared Chronicles: %d  •  Endings Recorded: %d / 3  •  Bestiary, Codex, CGs & Music Carried Over" % [maxi(1, clears), endings_cnt],
				12,
				Color(0.96, 0.90, 0.72, 0.95)
			)
			ng_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ng_vb.add_child(ng_sub)

	# Menu Card (Bottom Center)
	var card := PanelContainer.new()
	UITheme.style_panel(card, UITheme.BORDER_GOLD)
	card.set_anchors_preset(PRESET_BOTTOM_WIDE)
	card.offset_left = 410
	card.offset_right = -410
	card.offset_top = -348
	card.offset_bottom = -38
	add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	_btn_new = Button.new()
	_btn_new.text = "New Campaign — Raise the Ashen Banner"
	UITheme.style_button(_btn_new)
	_btn_new.pressed.connect(_on_new_game)
	vb.add_child(_btn_new)

	_btn_diff = Button.new()
	_btn_diff.text = _diff_label()
	UITheme.style_button(_btn_diff)
	_btn_diff.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cursor")
		var modes: Array[String] = ["story", "classic", "tactician"]
		var idx: int = modes.find(GameState.difficulty)
		if idx < 0:
			idx = 1
		GameState.difficulty = modes[(idx + 1) % modes.size()]
		_refresh_difficulty_ui()
	)
	vb.add_child(_btn_diff)

	_diff_sub_lbl = UITheme.make_label(_diff_subtitle(), 13, _diff_subtitle_color())
	_diff_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_diff_sub_lbl)

	_btn_cont = Button.new()
	_btn_cont.text = "Continue Journey (Load Save)"
	UITheme.style_button(_btn_cont)
	_btn_cont.disabled = not SaveManager.has_any_save()
	_btn_cont.pressed.connect(_open_load_panel)
	vb.add_child(_btn_cont)

	_btn_sound = Button.new()
	_btn_sound.text = "Music Hall (40-Track Orchestral Sound Test)"
	UITheme.style_button(_btn_sound)
	_btn_sound.pressed.connect(_open_sound_panel)
	vb.add_child(_btn_sound)

	_btn_guide = Button.new()
	_btn_guide.text = "Controls & Guide [F1]"
	UITheme.style_button(_btn_guide, UITheme.BORDER_GOLD)
	_btn_guide.pressed.connect(open_controls_panel)
	vb.add_child(_btn_guide)

	var btn_quit := Button.new()
	btn_quit.text = "Quit to Desktop"
	UITheme.style_button(btn_quit, UITheme.BORDER_CRIMSON)
	btn_quit.pressed.connect(func() -> void: get_tree().quit())
	vb.add_child(btn_quit)

	var ver := UITheme.make_label("v1.0.0  •  Godot 4.7.2  •  108 Stars of Destiny  •  WASD/Arrows/D-Pad Move • Space/Enter/A Confirm • Esc/M/Start Menu • F1 Guide", 13, Color(0.88, 0.84, 0.76, 0.88))
	ver.set_anchors_preset(PRESET_BOTTOM_WIDE)
	ver.offset_top = -28
	ver.offset_bottom = -6
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ver)

	_btn_new.grab_focus()
	_btn_new.call_deferred("grab_focus")


func _refresh_difficulty_ui() -> void:
	if _btn_diff != null:
		_btn_diff.text = _diff_label()
	if _diff_sub_lbl != null:
		_diff_sub_lbl.text = _diff_subtitle()
		_diff_sub_lbl.add_theme_color_override("font_color", _diff_subtitle_color())


func _diff_label() -> String:
	match GameState.difficulty:
		"story": return "Difficulty: Story"
		"tactician": return "Difficulty: Tactician"
		_: return "Difficulty: Classic"


func _diff_subtitle() -> String:
	match GameState.difficulty:
		"story": return "Story (0.72× foes · Relaxed)"
		"tactician": return "Tactician (1.28× · Ruthless Strategy)"
		_: return "Classic (1.0× · Intended Suikoden Challenge)"


func _diff_subtitle_color() -> Color:
	match GameState.difficulty:
		"story": return UITheme.HP_GREEN
		"tactician": return Color(1.0, 0.50, 0.44, 1.0)
		_: return UITheme.TEXT_GOLD


func _on_new_game() -> void:
	AudioManager.play_sfx("sfx_confirm")
	var chosen_diff: String = GameState.difficulty
	GameState.new_game()
	GameState.difficulty = chosen_diff
	SceneRouter.goto_map(GameState.current_map, "start")


func _close_load_panel() -> void:
	AudioManager.play_sfx("sfx_cancel")
	if _load_panel != null and is_instance_valid(_load_panel):
		_load_panel.queue_free()
	_load_panel = null
	if _btn_cont != null and not _btn_cont.disabled:
		_btn_cont.call_deferred("grab_focus")
	elif _btn_new != null:
		_btn_new.call_deferred("grab_focus")


func _open_load_panel() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _load_panel != null and is_instance_valid(_load_panel):
		_load_panel.queue_free()
	_load_panel = PanelContainer.new()
	UITheme.style_panel(_load_panel)
	_load_panel.set_anchors_preset(PRESET_CENTER)
	_load_panel.offset_left = -320
	_load_panel.offset_right = 320
	_load_panel.offset_top = -220
	_load_panel.offset_bottom = 220
	add_child(_load_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_load_panel.add_child(vb)
	vb.add_child(UITheme.make_label("Select Saved Chronicle", 22, UITheme.TEXT_GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	var first_save_btn: Button = null
	for meta_v in SaveManager.list_saves():
		if typeof(meta_v) != TYPE_DICTIONARY:
			continue
		var meta: Dictionary = meta_v
		var slot: int = int(meta.get("slot", 0))
		var b := Button.new()
		var lbl_slot: String = "Autosave" if slot == 0 else "Slot %02d" % slot
		b.text = "%s — %s (%s) | Stars: %d/108 | Tier %d" % [
			lbl_slot, str(meta.get("map_name", "")), str(meta.get("chapter_title", "")),
			int(meta.get("stars", 0)), int(meta.get("castle_tier", 0))
		]
		UITheme.style_button(b)
		b.pressed.connect(func() -> void:
			if SaveManager.load_game(slot):
				AudioManager.play_sfx("sfx_confirm")
				SceneRouter.goto_map(GameState.current_map, "load")
		)
		list.add_child(b)
		if first_save_btn == null:
			first_save_btn = b

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	UITheme.style_button(close_btn, UITheme.BORDER_CRIMSON)
	close_btn.pressed.connect(_close_load_panel)
	vb.add_child(close_btn)

	if first_save_btn != null:
		first_save_btn.call_deferred("grab_focus")
	else:
		close_btn.call_deferred("grab_focus")


func _close_sound_panel() -> void:
	AudioManager.play_sfx("sfx_cancel")
	AudioManager.play_bgm("bgm_title", 0.5)
	if _sound_panel != null and is_instance_valid(_sound_panel):
		_sound_panel.queue_free()
	_sound_panel = null
	if _btn_sound != null:
		_btn_sound.call_deferred("grab_focus")


func _open_sound_panel() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _sound_panel != null and is_instance_valid(_sound_panel):
		_sound_panel.queue_free()
	_sound_panel = PanelContainer.new()
	UITheme.style_panel(_sound_panel)
	_sound_panel.set_anchors_preset(PRESET_CENTER)
	_sound_panel.offset_left = -360
	_sound_panel.offset_right = 360
	_sound_panel.offset_top = -250
	_sound_panel.offset_bottom = 250
	add_child(_sound_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_sound_panel.add_child(vb)
	vb.add_child(UITheme.make_label("Fortress Alabaster Music Hall — 40 Orchestral Themes", 20, UITheme.TEXT_GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	var manifest_txt: String = FileAccess.get_file_as_string("res://data/audio/manifest.json") if FileAccess.file_exists("res://data/audio/manifest.json") else "{}"
	var manifest_doc: Variant = JSON.parse_string(manifest_txt)
	var bgm_list: Array[Dictionary] = []
	if typeof(manifest_doc) == TYPE_DICTIONARY:
		var mdict: Dictionary = manifest_doc
		var bgm_v: Variant = mdict.get("bgm", {})
		if typeof(bgm_v) == TYPE_DICTIONARY:
			var bgm_dict: Dictionary = bgm_v
			for tid_v in bgm_dict.keys():
				var info_v: Variant = bgm_dict[tid_v]
				if typeof(info_v) == TYPE_DICTIONARY:
					var info: Dictionary = (info_v as Dictionary).duplicate(true)
					info["id"] = str(info.get("id", str(tid_v)))
					bgm_list.append(info)
		elif typeof(bgm_v) == TYPE_ARRAY:
			for item_v in (bgm_v as Array):
				if typeof(item_v) == TYPE_DICTIONARY:
					bgm_list.append(item_v as Dictionary)

	var first_track_btn: Button = null
	for entry in bgm_list:
		var tid: String = str(entry.get("id", ""))
		var b := Button.new()
		b.text = "%s (%s, %d BPM)" % [str(entry.get("title", tid)), str(entry.get("key", "")), int(entry.get("bpm", 100))]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(b)
		var play_tid: String = tid
		b.pressed.connect(func() -> void: AudioManager.play_bgm(play_tid, 0.35))
		grid.add_child(b)
		if first_track_btn == null:
			first_track_btn = b

	var close_btn := Button.new()
	close_btn.text = "Close Music Hall [Esc]"
	UITheme.style_button(close_btn, UITheme.BORDER_CRIMSON)
	close_btn.pressed.connect(_close_sound_panel)
	vb.add_child(close_btn)

	if first_track_btn != null:
		first_track_btn.call_deferred("grab_focus")
	else:
		close_btn.call_deferred("grab_focus")


func is_controls_panel_open() -> bool:
	return _controls_overlay != null and is_instance_valid(_controls_overlay) and _controls_overlay.visible


func close_controls_panel() -> void:
	if not is_controls_panel_open():
		return
	AudioManager.play_sfx("sfx_cancel")
	if _controls_overlay != null and is_instance_valid(_controls_overlay):
		_controls_overlay.queue_free()
	_controls_overlay = null
	if _btn_guide != null and is_instance_valid(_btn_guide):
		_btn_guide.call_deferred("grab_focus")


func _add_controls_row(parent: VBoxContainer, key_text: String, desc_text: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var pill: PanelContainer = PanelContainer.new()
	var pill_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.13, 0.21, 0.96), UITheme.BORDER_GOLD, 5, 1)
	pill_sb.content_margin_left = 8
	pill_sb.content_margin_right = 8
	pill_sb.content_margin_top = 3
	pill_sb.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", pill_sb)
	pill.custom_minimum_size = Vector2(168, 0)
	row.add_child(pill)

	var klbl: Label = UITheme.make_label(key_text, 12, UITheme.TEXT_GOLD)
	klbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(klbl)

	var dlbl: Label = UITheme.make_label(desc_text, 13, UITheme.TEXT_CREAM)
	dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(dlbl)


func open_controls_panel() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _controls_overlay != null and is_instance_valid(_controls_overlay):
		_controls_overlay.queue_free()

	_controls_overlay = Control.new()
	_controls_overlay.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_controls_overlay)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.02, 0.05, 0.80)
	_controls_overlay.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	_controls_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 520)
	var card_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.10, 0.08, 0.13, 0.98), UITheme.BORDER_GOLD, 10, 3)
	card_sb.content_margin_left = 26
	card_sb.content_margin_right = 26
	card_sb.content_margin_top = 18
	card_sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", card_sb)
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	var title_lbl: Label = UITheme.make_label("❖  CONTROLS & ADVENTURER'S GUIDE  ❖", 22, UITheme.TEXT_GOLD)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(title_lbl)

	var sub_lbl: Label = UITheme.make_label("Keyboard, Mouse & Gamepad Reference  •  The Ashen Banner", 12, UITheme.TEXT_MUTED)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(sub_lbl)

	var top_rule: ColorRect = ColorRect.new()
	top_rule.custom_minimum_size = Vector2(0, 2)
	top_rule.color = Color(0.85, 0.70, 0.34, 0.72)
	root_vb.add_child(top_rule)

	var cols_hb: HBoxContainer = HBoxContainer.new()
	cols_hb.size_flags_vertical = SIZE_EXPAND_FILL
	cols_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(cols_hb)

	var left_card: PanelContainer = PanelContainer.new()
	left_card.size_flags_horizontal = SIZE_EXPAND_FILL
	var col_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.13, 0.11, 0.18, 0.94), Color(0.68, 0.55, 0.28, 0.85), 8, 1)
	col_sb.content_margin_left = 14
	col_sb.content_margin_right = 14
	col_sb.content_margin_top = 12
	col_sb.content_margin_bottom = 12
	left_card.add_theme_stylebox_override("panel", col_sb)
	cols_hb.add_child(left_card)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 7)
	left_card.add_child(lvb)
	lvb.add_child(UITheme.make_label("EXPLORATION & WORLD", 14, Color(0.98, 0.86, 0.48, 1.0)))

	_add_controls_row(lvb, "WASD / Arrows / D-Pad", "Move (Hold Shift to Sprint)")
	_add_controls_row(lvb, "Space / Enter / A", "Interact, Talk & Confirm")
	_add_controls_row(lvb, "Esc / B", "Pause Menu & Cancel / Back")
	_add_controls_row(lvb, "M", "Illustrated World Map & Fast Travel")
	_add_controls_row(lvb, "H", "Chapter Hearthside Campfire Talk")
	_add_controls_row(lvb, "F", "Silver-Weir Fishing at Docks")
	_add_controls_row(lvb, "F1", "Toggle Controls & Guide")

	var right_card: PanelContainer = PanelContainer.new()
	right_card.size_flags_horizontal = SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", col_sb.duplicate())
	cols_hb.add_child(right_card)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 7)
	right_card.add_child(rvb)
	rvb.add_child(UITheme.make_label("MENUS, DIALOGUE & BATTLE", 14, Color(0.56, 0.94, 1.0, 1.0)))

	_add_controls_row(rvb, "L", "Dialogue Backlog (In Cutscenes)")
	_add_controls_row(rvb, "Q / E / L1 / R1", "Switch Menu & Facility Tabs")
	_add_controls_row(rvb, "Tab", "Battle 2× Speed Toggle")
	_add_controls_row(rvb, "R", "Battle Repeat Previous Turn")
	_add_controls_row(rvb, "Mouse Click", "Select Pins, Tabs, Targets & Menus")
	_add_controls_row(rvb, "Start / Select", "Gamepad Pause & Quick Navigation")

	var tip_panel: PanelContainer = PanelContainer.new()
	var tip_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.18, 0.14, 0.08, 0.96), UITheme.BORDER_GOLD, 8, 2)
	tip_sb.content_margin_left = 16
	tip_sb.content_margin_right = 16
	tip_sb.content_margin_top = 10
	tip_sb.content_margin_bottom = 10
	tip_panel.add_theme_stylebox_override("panel", tip_sb)
	root_vb.add_child(tip_panel)

	var tip_vb: VBoxContainer = VBoxContainer.new()
	tip_vb.add_theme_constant_override("separation", 3)
	tip_panel.add_child(tip_vb)
	tip_vb.add_child(UITheme.make_label("★  ADVENTURER'S CHRONICLE TIP — THE 108 STARS OF DESTINY", 13, Color(1.0, 0.90, 0.48, 1.0)))
	var tip_body: Label = UITheme.make_label(
		"Recruit all 108 Stars of Destiny before Chapter 16 begins to unlock the True Ending! Check Cedric's Stone Tablet in Fortress Alabaster or open the Illustrated World Map [M] to spot towns, shrines, and side quests with allies awaiting your banner.",
		13,
		Color(0.96, 0.92, 0.82, 0.98)
	)
	tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_vb.add_child(tip_body)

	var btn_center: CenterContainer = CenterContainer.new()
	root_vb.add_child(btn_center)
	var close_btn: Button = Button.new()
	close_btn.text = "Close Guide [F1 / Esc]"
	close_btn.custom_minimum_size = Vector2(240, 0)
	UITheme.style_button(close_btn, UITheme.BORDER_GOLD)
	close_btn.pressed.connect(close_controls_panel)
	btn_center.add_child(close_btn)
	close_btn.call_deferred("grab_focus")
