extends Control
## Animated Title Screen for The Ashen Banner with Nano Banana 3 key art, NG+ Legacy Banner, Difficulty Tooltips, Save Loader, and Sound Test.

const NG_PLUS_META_PATH: String = "user://ng_plus_meta.json"
const NG_PLUS_VETERAN_POTCH: int = 5000

var _load_panel: PanelContainer = null
var _sound_panel: PanelContainer = null
var _controls_overlay: Control = null
var _archives_overlay: Control = null
var _btn_ng_plus: Button = null
var _btn_new: Button = null
var _btn_archives: Button = null
var _btn_diff: Button = null
var _btn_cont: Button = null
var _btn_sound: Button = null
var _btn_guide: Button = null
var _btn_quit: Button = null
var _diff_sub_lbl: Label = null
var _ng_plus_banner: PanelContainer = null
var _menu_buttons: Array[Button] = []
var _sound_primary_btn: Button = null
var _launching: bool = false


func _ready() -> void:
	_launching = false
	GamepadBinder.bind_defaults()
	AudioManager.play_bgm("bgm_title")
	_build_ui()
	call_deferred("_focus_primary_button")


func _is_any_modal_open() -> bool:
	if is_archives_preview_open() or is_controls_panel_open():
		return true
	if _load_panel != null and is_instance_valid(_load_panel) and _load_panel.visible:
		return true
	if _sound_panel != null and is_instance_valid(_sound_panel) and _sound_panel.visible:
		return true
	return false


func _is_cancel_event(event: InputEvent) -> bool:
	if event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
		return true
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.physical_keycode == KEY_ESCAPE):
			return true
	return false


func _try_close_top_modal() -> bool:
	if is_archives_preview_open():
		close_archives_preview()
		return true
	if is_controls_panel_open():
		close_controls_panel()
		return true
	if _load_panel != null and is_instance_valid(_load_panel) and _load_panel.visible:
		_close_load_panel()
		return true
	if _sound_panel != null and is_instance_valid(_sound_panel) and _sound_panel.visible:
		_close_sound_panel()
		return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return
	if _is_any_modal_open() and _is_cancel_event(event):
		if _try_close_top_modal():
			get_viewport().set_input_as_handled()
			return
	if _sound_panel != null and is_instance_valid(_sound_panel) and _sound_panel.visible and (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
	):
		var vp_s: Viewport = get_viewport()
		if vp_s != null:
			var cur_s: Control = vp_s.gui_get_focus_owner()
			if cur_s == null or not is_instance_valid(cur_s) or not _sound_panel.is_ancestor_of(cur_s):
				if _sound_primary_btn != null and is_instance_valid(_sound_primary_btn):
					_grab_focus_safe(_sound_primary_btn)
					vp_s.set_input_as_handled()
					return


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_F1 or ke.physical_keycode == KEY_F1):
			if is_controls_panel_open():
				close_controls_panel()
			elif not _is_any_modal_open():
				open_controls_panel()
			get_viewport().set_input_as_handled()
			return
	if _is_cancel_event(event):
		if _try_close_top_modal():
			get_viewport().set_input_as_handled()
			return
	if not _is_any_modal_open() and (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
	):
		var vp: Viewport = get_viewport()
		if vp != null:
			var cur: Control = vp.gui_get_focus_owner()
			if cur == null or not is_instance_valid(cur) or not cur.is_visible_in_tree():
				_focus_primary_button()
				vp.set_input_as_handled()
				return


func _get_primary_menu_button() -> Button:
	if _btn_cont != null and is_instance_valid(_btn_cont) and _btn_cont.visible and not _btn_cont.disabled:
		return _btn_cont
	if _btn_new != null and is_instance_valid(_btn_new) and _btn_new.visible and not _btn_new.disabled:
		return _btn_new
	if _btn_ng_plus != null and is_instance_valid(_btn_ng_plus) and _btn_ng_plus.visible and not _btn_ng_plus.disabled:
		return _btn_ng_plus
	var active: Array[Button] = get_focusable_menu_buttons()
	if not active.is_empty():
		return active[0]
	return null


func _grab_focus_safe(ctrl: Control) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if ctrl == null or not is_instance_valid(ctrl) or ctrl.is_queued_for_deletion():
		return
	if not ctrl.is_inside_tree() or not ctrl.visible or ctrl.focus_mode == Control.FOCUS_NONE:
		return
	if ctrl is BaseButton and (ctrl as BaseButton).disabled:
		return
	ctrl.grab_focus()


func _focus_primary_button() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if _is_any_modal_open():
		return
	var primary: Button = _get_primary_menu_button()
	if primary != null:
		_grab_focus_safe(primary)


func _restore_title_focus(preferred: Button = null) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if _is_any_modal_open():
		return
	if (
		preferred != null
		and is_instance_valid(preferred)
		and not preferred.is_queued_for_deletion()
		and preferred.is_inside_tree()
		and preferred.visible
		and not preferred.disabled
		and preferred.focus_mode != Control.FOCUS_NONE
	):
		preferred.grab_focus()
		return
	var primary: Button = _get_primary_menu_button()
	if primary != null:
		_grab_focus_safe(primary)


func _load_ng_plus_meta_safe() -> Dictionary:
	if not FileAccess.file_exists(NG_PLUS_META_PATH):
		return {}
	var raw_txt: String = FileAccess.get_file_as_string(NG_PLUS_META_PATH)
	if raw_txt.is_empty():
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(raw_txt) == OK:
		var parsed: Variant = parser.data
		if typeof(parsed) == TYPE_DICTIONARY:
			return parsed as Dictionary
	return {}


func is_ng_plus_available() -> bool:
	var meta: Dictionary = _load_ng_plus_meta_safe()
	return not meta.is_empty() and bool(meta.get("ng_plus_unlocked", false))


func has_ng_plus_button() -> bool:
	return _btn_ng_plus != null and is_instance_valid(_btn_ng_plus) and _btn_ng_plus.visible


func get_focusable_menu_buttons() -> Array[Button]:
	var active: Array[Button] = []
	for b in _menu_buttons:
		if b != null and is_instance_valid(b) and b.visible and not b.disabled:
			active.append(b)
	return active


func _style_compact_button(btn: Button, accent: Color = UITheme.BORDER_GOLD, compact: bool = false) -> void:
	UITheme.style_button(btn, accent)
	btn.add_theme_font_size_override("font_size", 15 if compact else 16)
	var v_margin: int = 5 if compact else 7
	for st_name in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBox = btn.get_theme_stylebox(st_name)
		if sb is StyleBoxFlat:
			var flat: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			flat.content_margin_top = v_margin
			flat.content_margin_bottom = v_margin
			btn.add_theme_stylebox_override(st_name, flat)


func _style_ng_plus_button(btn: Button, compact: bool = true) -> void:
	var n_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.24, 0.16, 0.05, 0.96), Color(1.0, 0.85, 0.34, 1.0), 6, 2)
	var h_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.36, 0.24, 0.07, 0.99), Color(1.0, 0.94, 0.56, 1.0), 6, 2)
	var p_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.46, 0.30, 0.09, 1.0), Color(1.0, 0.97, 0.72, 1.0), 6, 2)
	var v_margin: int = 5 if compact else 8
	for sb in [n_sb, h_sb, p_sb]:
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = v_margin
		sb.content_margin_bottom = v_margin
	btn.add_theme_stylebox_override("normal", n_sb)
	btn.add_theme_stylebox_override("hover", h_sb)
	btn.add_theme_stylebox_override("focus", h_sb)
	btn.add_theme_stylebox_override("pressed", p_sb)
	btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.78, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.98, 0.78, 1.0))
	btn.add_theme_font_size_override("font_size", 15 if compact else 16)


func _wire_menu_focus_chain() -> void:
	for b in _menu_buttons:
		if b != null and is_instance_valid(b):
			b.focus_mode = Control.FOCUS_NONE if (b.disabled or not b.visible) else Control.FOCUS_ALL
	var active: Array[Button] = get_focusable_menu_buttons()
	var count: int = active.size()
	if count == 0:
		return
	for i in range(count):
		var cur: Button = active[i]
		var prev_b: Button = active[(i - 1 + count) % count]
		var next_b: Button = active[(i + 1) % count]
		cur.focus_neighbor_top = cur.get_path_to(prev_b)
		cur.focus_neighbor_bottom = cur.get_path_to(next_b)
		cur.focus_previous = cur.get_path_to(prev_b)
		cur.focus_next = cur.get_path_to(next_b)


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
	var tint: ColorRect = ColorRect.new()
	tint.set_anchors_preset(PRESET_FULL_RECT)
	tint.color = Color(0.05, 0.03, 0.07, 0.30)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_path: String = "res://assets/shaders/warm_atmosphere.gdshader"
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(sh_path):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = load(sh_path)
		mat.set_shader_parameter("vignette_strength", 0.38)
		mat.set_shader_parameter("warm_lift", 0.06)
		tint.material = mat
	add_child(tint)

	# Sleek non-interactive top-down sky contrast gradient scrim behind title text
	var top_scrim: TextureRect = TextureRect.new()
	top_scrim.name = "TopSkyContrastScrim"
	top_scrim.set_anchors_preset(PRESET_TOP_WIDE)
	top_scrim.offset_top = 0.0
	top_scrim.offset_bottom = 260.0
	top_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	top_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scrim_grad: Gradient = Gradient.new()
	scrim_grad.colors = PackedColorArray([
		Color(0.05, 0.04, 0.09, 0.54),
		Color(0.05, 0.04, 0.09, 0.0),
	])
	scrim_grad.offsets = PackedFloat32Array([0.0, 1.0])
	var scrim_tex: GradientTexture2D = GradientTexture2D.new()
	scrim_tex.gradient = scrim_grad
	scrim_tex.width = 16
	scrim_tex.height = 256
	scrim_tex.fill = GradientTexture2D.FILL_LINEAR
	scrim_tex.fill_from = Vector2(0.5, 0.0)
	scrim_tex.fill_to = Vector2(0.5, 1.0)
	top_scrim.texture = scrim_tex
	add_child(top_scrim)

	var ng_meta: Dictionary = _load_ng_plus_meta_safe()
	var ng_ready: bool = not ng_meta.is_empty() and bool(ng_meta.get("ng_plus_unlocked", false))

	# Title Crest Top Banner
	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.set_anchors_preset(PRESET_TOP_WIDE)
	title_box.offset_top = 18 if ng_ready else 34
	title_box.offset_bottom = 260 if ng_ready else 250
	title_box.add_theme_constant_override("separation", 5 if ng_ready else 6)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(title_box)

	var title_outline_col: Color = Color(0.04, 0.03, 0.07, 0.92)

	var sup: Label = UITheme.make_label("THE 108 OATHS OF ORENTHIA & VAELOR", 15, UITheme.TEXT_GOLD)
	sup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sup.add_theme_color_override("font_outline_color", title_outline_col)
	sup.add_theme_constant_override("outline_size", 3)
	title_box.add_child(sup)

	var main_title: Label = UITheme.make_label("THE ASHEN BANNER", 60 if ng_ready else 62, UITheme.TEXT_CREAM)
	main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_title.add_theme_color_override("font_outline_color", title_outline_col)
	main_title.add_theme_constant_override("outline_size", 4)
	main_title.add_theme_color_override("font_shadow_color", Color(0.12, 0.04, 0.06, 0.95))
	main_title.add_theme_constant_override("shadow_offset_x", 3)
	main_title.add_theme_constant_override("shadow_offset_y", 4)
	title_box.add_child(main_title)

	var sub: Label = UITheme.make_label("A Political Fantasy RPG of 108 Stars, Twin Seals, and Divided Brothers", 17 if ng_ready else 18, Color(0.95, 0.88, 0.72, 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_outline_color", title_outline_col)
	sub.add_theme_constant_override("outline_size", 3)
	title_box.add_child(sub)

	# Gleaming Gold NG+ Legacy Banner when Clear Data exists (ng_plus_unlocked == true)
	if ng_ready:
		var ng_center: CenterContainer = CenterContainer.new()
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
		ng_sb.content_margin_top = 6
		ng_sb.content_margin_bottom = 6
		_ng_plus_banner.add_theme_stylebox_override("panel", ng_sb)
		ng_center.add_child(_ng_plus_banner)

		var ng_vb: VBoxContainer = VBoxContainer.new()
		ng_vb.add_theme_constant_override("separation", 2)
		_ng_plus_banner.add_child(ng_vb)

		var bonus_potch: int = int(ng_meta.get("veteran_potch_bonus", NG_PLUS_VETERAN_POTCH))
		var ng_title: Label = UITheme.make_label("★ NEW GAME+ LEGACY READY (+%d Potch & Full Archives)" % bonus_potch, 15, Color(1.0, 0.91, 0.50, 1.0))
		ng_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ng_vb.add_child(ng_title)

		var clears: int = maxi(1, int(ng_meta.get("clear_count", 1)))
		var endings_v: Variant = ng_meta.get("unlocked_endings", [])
		var endings_cnt: int = (endings_v as Array).size() if typeof(endings_v) == TYPE_ARRAY else 0
		var max_stars: int = int(ng_meta.get("max_stars_collected", 0))
		var bestiary_v: Variant = ng_meta.get("bestiary_defeated", [])
		var bestiary_cnt: int = (bestiary_v as Array).size() if typeof(bestiary_v) == TYPE_ARRAY else 0
		var ng_sub: Label = UITheme.make_label(
			"Clears: %d  •  Endings: %d/3  •  Best Stars: %d/108  •  Bestiary: %d  •  Codex, CGs, 12 Old Books & Music Ready" % [clears, endings_cnt, max_stars, bestiary_cnt],
			12,
			Color(0.96, 0.90, 0.72, 0.95)
		)
		ng_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ng_vb.add_child(ng_sub)

	# Menu Card (Bottom Center — anchored cleanly with >=30px breathing room above version footer at 720p & 1080p)
	var card: PanelContainer = PanelContainer.new()
	UITheme.style_panel(card, UITheme.BORDER_GOLD)
	var card_sb: StyleBox = card.get_theme_stylebox("panel")
	if card_sb is StyleBoxFlat:
		var flat_card: StyleBoxFlat = (card_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
		flat_card.content_margin_top = 10 if ng_ready else 12
		flat_card.content_margin_bottom = 10 if ng_ready else 12
		flat_card.content_margin_left = 18
		flat_card.content_margin_right = 18
		card.add_theme_stylebox_override("panel", flat_card)
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var half_w: float = 280.0 if ng_ready else 265.0
	card.offset_left = -half_w
	card.offset_right = half_w
	card.offset_top = -396.0 if ng_ready else -356.0
	card.offset_bottom = -56.0
	add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4 if ng_ready else 5)
	card.add_child(vb)

	_menu_buttons.clear()

	_btn_cont = Button.new()
	_btn_cont.text = "Continue Journey (Load Chronicle)"
	_style_compact_button(_btn_cont, UITheme.BORDER_GOLD, ng_ready)
	_btn_cont.disabled = not SaveManager.has_any_save()
	_btn_cont.pressed.connect(_open_load_panel)
	vb.add_child(_btn_cont)
	_menu_buttons.append(_btn_cont)

	if ng_ready:
		_btn_ng_plus = Button.new()
		_btn_ng_plus.text = "★ New Game+ (Legacy)"
		_style_ng_plus_button(_btn_ng_plus, true)
		_btn_ng_plus.pressed.connect(_on_new_game_plus)
		vb.add_child(_btn_ng_plus)
		_menu_buttons.append(_btn_ng_plus)

	_btn_new = Button.new()
	_btn_new.text = "New Game (Fresh)" if ng_ready else "New Campaign — Raise the Ashen Banner"
	_style_compact_button(_btn_new, UITheme.BORDER_GOLD, ng_ready)
	_btn_new.pressed.connect(_on_new_game)
	vb.add_child(_btn_new)
	_menu_buttons.append(_btn_new)

	if ng_ready:
		_btn_archives = Button.new()
		_btn_archives.text = "★ Quick Archives Preview (Legacy Record)"
		_style_compact_button(_btn_archives, Color(0.95, 0.80, 0.36, 1.0), true)
		_btn_archives.pressed.connect(open_archives_preview)
		vb.add_child(_btn_archives)
		_menu_buttons.append(_btn_archives)

	_btn_diff = Button.new()
	_btn_diff.text = _diff_label()
	_style_compact_button(_btn_diff, UITheme.BORDER_GOLD, ng_ready)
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
	_menu_buttons.append(_btn_diff)

	_diff_sub_lbl = UITheme.make_label(_diff_subtitle(), 12 if ng_ready else 13, _diff_subtitle_color())
	_diff_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_diff_sub_lbl)

	_btn_sound = Button.new()
	_btn_sound.text = "Music Hall (40-Track Orchestral Sound Test)"
	_style_compact_button(_btn_sound, UITheme.BORDER_GOLD, ng_ready)
	_btn_sound.pressed.connect(_open_sound_panel)
	vb.add_child(_btn_sound)
	_menu_buttons.append(_btn_sound)

	_btn_guide = Button.new()
	_btn_guide.text = "Controls & Guide [F1]"
	_style_compact_button(_btn_guide, UITheme.BORDER_GOLD, ng_ready)
	_btn_guide.pressed.connect(open_controls_panel)
	vb.add_child(_btn_guide)
	_menu_buttons.append(_btn_guide)

	_btn_quit = Button.new()
	_btn_quit.text = "Quit to Desktop"
	_style_compact_button(_btn_quit, UITheme.BORDER_CRIMSON, ng_ready)
	_btn_quit.pressed.connect(func() -> void: get_tree().quit())
	vb.add_child(_btn_quit)
	_menu_buttons.append(_btn_quit)

	_wire_menu_focus_chain()

	var ver: Label = UITheme.make_label("v1.0.0 Complete Edition  •  Godot 4.7.2  •  108 Stars of Destiny  •  WASD/Arrows Move • Space/Enter Confirm • Esc Menu • [M] Map • [F1] Guide", 12, Color(0.92, 0.87, 0.76, 0.92))
	ver.set_anchors_preset(PRESET_BOTTOM_WIDE)
	ver.offset_top = -26
	ver.offset_bottom = -6
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.07, 0.92))
	ver.add_theme_constant_override("outline_size", 3)
	add_child(ver)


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


func apply_ng_plus_legacy_state() -> Dictionary:
	var meta: Dictionary = _load_ng_plus_meta_safe()
	var bonus: int = int(meta.get("veteran_potch_bonus", NG_PLUS_VETERAN_POTCH))
	if bonus <= 0:
		bonus = NG_PLUS_VETERAN_POTCH
	GameState.set_flag("ng_plus_unlocked", true)
	GameState.set_flag("ng_plus_bonus_applied", true)
	GameState.set_flag("ng_plus_pending_welcome_toast", true)
	GameState.set_flag("ng_plus_cycle", maxi(1, int(meta.get("clear_count", 1))))
	var carried_bestiary: int = 0
	var bestiary_v: Variant = meta.get("bestiary_defeated", [])
	if typeof(bestiary_v) == TYPE_ARRAY:
		for eid_v in (bestiary_v as Array):
			var eid: String = str(eid_v)
			if eid != "":
				GameState.set_flag("bestiary_" + eid, true)
				carried_bestiary += 1
	GameState.add_potch(bonus)
	return {
		"ng_plus_unlocked": true,
		"bonus_potch": bonus,
		"bestiary_count": carried_bestiary,
	}


func _on_new_game_plus() -> void:
	if _launching:
		return
	_launching = true
	AudioManager.play_sfx("sfx_star_recruited")
	var chosen_diff: String = GameState.difficulty
	GameState.new_game()
	GameState.difficulty = chosen_diff
	apply_ng_plus_legacy_state()
	SceneRouter.goto_map(GameState.current_map, "start")


func _on_new_game() -> void:
	if _launching:
		return
	_launching = true
	AudioManager.play_sfx("sfx_confirm")
	var chosen_diff: String = GameState.difficulty
	GameState.new_game()
	GameState.difficulty = chosen_diff
	if is_ng_plus_available():
		GameState.set_flag("ng_plus_fresh_run", true)
	SceneRouter.goto_map(GameState.current_map, "start")


func is_archives_preview_open() -> bool:
	return _archives_overlay != null and is_instance_valid(_archives_overlay) and _archives_overlay.visible


func close_archives_preview() -> void:
	if not is_archives_preview_open():
		return
	AudioManager.play_sfx("sfx_cancel")
	if _archives_overlay != null and is_instance_valid(_archives_overlay):
		_archives_overlay.queue_free()
	_archives_overlay = null
	var return_btn: Button = _btn_archives if (_btn_archives != null and is_instance_valid(_btn_archives) and _btn_archives.visible) else _btn_ng_plus
	call_deferred("_restore_title_focus", return_btn)


func _format_ending_label(ending_id: String) -> String:
	match ending_id:
		"ending_true_108":
			return "True Ending — Under the Willow Tree (108 Stars)"
		"ending_normal":
			return "Standard Ending — Dawn Over Orenthia"
		"ending_bad":
			return "The Empty Throne (Bad Ending)"
		"ending_tragic":
			return "Tragic Ending — Ashes of the Twin Seals"
		_:
			return ending_id.replace("_", " ").capitalize()


func open_archives_preview() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _archives_overlay != null and is_instance_valid(_archives_overlay):
		_archives_overlay.queue_free()

	var ng_meta: Dictionary = _load_ng_plus_meta_safe()
	var clears: int = maxi(1, int(ng_meta.get("clear_count", 1)))
	var bonus_potch: int = int(ng_meta.get("veteran_potch_bonus", NG_PLUS_VETERAN_POTCH))
	var max_stars: int = int(ng_meta.get("max_stars_collected", 0))
	var endings_v: Variant = ng_meta.get("unlocked_endings", [])
	var endings_arr: Array = endings_v as Array if typeof(endings_v) == TYPE_ARRAY else []
	var bestiary_v: Variant = ng_meta.get("bestiary_defeated", [])
	var bestiary_cnt: int = (bestiary_v as Array).size() if typeof(bestiary_v) == TYPE_ARRAY else 0
	var old_books_total: int = maxi(12, DataRegistry.old_books.size())

	_archives_overlay = Control.new()
	_archives_overlay.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_archives_overlay)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.02, 0.05, 0.82)
	_archives_overlay.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	_archives_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 440)
	var card_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.06, 0.11, 0.98), Color(1.0, 0.85, 0.34, 1.0), 10, 3)
	card_sb.content_margin_left = 26
	card_sb.content_margin_right = 26
	card_sb.content_margin_top = 18
	card_sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", card_sb)
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	var title_lbl: Label = UITheme.make_label("★  NEW GAME+ LEGACY ARCHIVES PREVIEW  ★", 21, Color(1.0, 0.90, 0.48, 1.0))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(title_lbl)

	var sub_lbl: Label = UITheme.make_label(
		"Cleared Chronicles: %d   •   Best Stars: %d / 108   •   Endings Recorded: %d / 3" % [clears, max_stars, endings_arr.size()],
		13,
		Color(0.95, 0.89, 0.74, 0.95)
	)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(sub_lbl)

	var rule: ColorRect = ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.95, 0.80, 0.36, 0.78)
	root_vb.add_child(rule)

	var perks_card: PanelContainer = PanelContainer.new()
	var perks_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.13, 0.10, 0.16, 0.95), UITheme.BORDER_GOLD, 8, 1)
	perks_sb.content_margin_left = 16
	perks_sb.content_margin_right = 16
	perks_sb.content_margin_top = 12
	perks_sb.content_margin_bottom = 12
	perks_card.add_theme_stylebox_override("panel", perks_sb)
	root_vb.add_child(perks_card)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 6)
	perks_card.add_child(pvb)
	pvb.add_child(UITheme.make_label("LEGACY CARRY-OVER ON NEW GAME+", 14, Color(1.0, 0.88, 0.46, 1.0)))
	_add_controls_row(pvb, "+%d Potch" % bonus_potch, "Veteran Treasury Bonus granted at Prologue start (5,600 Potch total)")
	_add_controls_row(pvb, "Bestiary (%d)" % bestiary_cnt, "Defeated enemy intel & drops carried over immediately")
	_add_controls_row(pvb, "Codex & %d Books" % old_books_total, "World Codex chapters & all %d/%d Old Books unlocked in the Library" % [old_books_total, old_books_total])
	_add_controls_row(pvb, "CG & Music Hall", "Full Illustrated CG Gallery, Event Replays & 40-Track Sound Test unlocked")

	var end_card: PanelContainer = PanelContainer.new()
	end_card.add_theme_stylebox_override("panel", perks_sb.duplicate())
	root_vb.add_child(end_card)

	var evb: VBoxContainer = VBoxContainer.new()
	evb.add_theme_constant_override("separation", 4)
	end_card.add_child(evb)
	evb.add_child(UITheme.make_label("RECORDED ENDINGS", 14, Color(0.56, 0.94, 1.0, 1.0)))
	if endings_arr.is_empty():
		evb.add_child(UITheme.make_label("• Chronicle Cleared (Legacy Ready)", 13, UITheme.TEXT_CREAM))
	else:
		for e_v in endings_arr:
			evb.add_child(UITheme.make_label("✦  " + _format_ending_label(str(e_v)), 13, UITheme.TEXT_CREAM))

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	root_vb.add_child(btn_row)

	var launch_btn: Button = Button.new()
	launch_btn.text = "★ Launch New Game+ (Legacy)"
	launch_btn.custom_minimum_size = Vector2(280, 0)
	_style_ng_plus_button(launch_btn, false)
	launch_btn.pressed.connect(_on_new_game_plus)
	btn_row.add_child(launch_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "Close Preview [Esc]"
	close_btn.custom_minimum_size = Vector2(210, 0)
	UITheme.style_button(close_btn, UITheme.BORDER_GOLD)
	close_btn.pressed.connect(close_archives_preview)
	btn_row.add_child(close_btn)

	launch_btn.focus_neighbor_right = launch_btn.get_path_to(close_btn)
	launch_btn.focus_neighbor_left = launch_btn.get_path_to(close_btn)
	launch_btn.focus_neighbor_top = launch_btn.get_path_to(launch_btn)
	launch_btn.focus_neighbor_bottom = launch_btn.get_path_to(launch_btn)
	close_btn.focus_neighbor_left = close_btn.get_path_to(launch_btn)
	close_btn.focus_neighbor_right = close_btn.get_path_to(launch_btn)
	close_btn.focus_neighbor_top = close_btn.get_path_to(close_btn)
	close_btn.focus_neighbor_bottom = close_btn.get_path_to(close_btn)
	call_deferred("_grab_focus_safe", close_btn)


func _close_load_panel() -> void:
	AudioManager.play_sfx("sfx_cancel")
	if _load_panel != null and is_instance_valid(_load_panel):
		_load_panel.queue_free()
	_load_panel = null
	call_deferred("_restore_title_focus", _btn_cont)


func _load_portrait_texture_safe(star_id: String) -> Texture2D:
	var clean_id: String = star_id.strip_edges()
	if clean_id != "":
		var direct_path: String = "res://assets/art/portraits/portrait_%s.png" % clean_id
		if ResourceLoader.exists(direct_path):
			var res: Resource = load(direct_path)
			if res is Texture2D:
				return res as Texture2D
		return DataRegistry.get_portrait_texture(clean_id)
	return null


func _make_save_badge_pill(tag_text: String, accent: Color) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = accent.darkened(0.68)
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", sb)
	var plbl: Label = UITheme.make_label(tag_text, 11, accent.lightened(0.28))
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(plbl)
	return pill


func _make_mini_portrait_badge(star_id: String, sz: int = 28) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.16, 0.96)
	sb.border_color = UITheme.BORDER_GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 1
	sb.content_margin_right = 1
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	frame.add_theme_stylebox_override("panel", sb)
	frame.custom_minimum_size = Vector2(sz + 2, sz + 2)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var sdef_v: Variant = DataRegistry.stars.get(star_id, {})
	var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
	var star_name: String = str(sdef.get("name", star_id))
	frame.tooltip_text = star_name

	var tex: Texture2D = _load_portrait_texture_safe(star_id)
	if tex != null:
		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(sz, sz)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pt.texture = tex
		frame.add_child(pt)
	else:
		var initial: String = star_name.substr(0, 1).to_upper() if not star_name.is_empty() else "?"
		var fallback_lbl: Label = UITheme.make_label(initial, 11, UITheme.TEXT_GOLD)
		fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fallback_lbl.custom_minimum_size = Vector2(sz, sz)
		frame.add_child(fallback_lbl)
	return frame


func _difficulty_badge_color(diff_label: String) -> Color:
	match diff_label.strip_edges().to_lower():
		"story":
			return UITheme.HP_GREEN
		"tactician":
			return Color(1.0, 0.44, 0.38, 1.0)
		_:
			return UITheme.BORDER_GOLD


func _open_load_panel() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _load_panel != null and is_instance_valid(_load_panel):
		_load_panel.queue_free()
	_load_panel = PanelContainer.new()
	UITheme.style_panel(_load_panel)
	_load_panel.set_anchors_preset(PRESET_CENTER)
	_load_panel.offset_left = -410
	_load_panel.offset_right = 410
	_load_panel.offset_top = -240
	_load_panel.offset_bottom = 240
	add_child(_load_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_load_panel.add_child(vb)
	vb.add_child(UITheme.make_label("Select Saved Chronicle", 22, UITheme.TEXT_GOLD))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	var save_buttons: Array[Button] = []
	var first_save_btn: Button = null
	var slots: Array[Dictionary] = SaveManager.list_save_slots()
	for meta_v in slots:
		if typeof(meta_v) != TYPE_DICTIONARY:
			continue
		var meta: Dictionary = meta_v as Dictionary
		var slot: int = int(meta.get("slot", 0))
		var lbl_slot: String = "AUTOSAVE" if slot == 0 else "SLOT %02d" % slot
		var ng_cycle: int = int(meta.get("ng_plus_cycle", 0))
		var diff_label: String = str(meta.get("difficulty_label", SaveManager.format_difficulty_label(str(meta.get("difficulty", "classic")))))
		var stars_count: int = int(meta.get("stars_count", meta.get("stars", 0)))
		var castle_tier: int = int(meta.get("castle_tier", 0))
		var playtime_str: String = str(meta.get("playtime_str", ""))
		if playtime_str.strip_edges().is_empty():
			playtime_str = SaveManager.format_playtime_hm(float(meta.get("playtime_seconds", 0.0)))

		var slot_card: PanelContainer = PanelContainer.new()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var border_col: Color = Color(1.0, 0.86, 0.36, 1.0) if ng_cycle >= 1 else UITheme.BORDER_GOLD
		UITheme.style_panel(slot_card, border_col)

		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		slot_card.add_child(row_hb)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		row_hb.add_child(info_vb)

		var head_hb: HBoxContainer = HBoxContainer.new()
		head_hb.add_theme_constant_override("separation", 6)
		info_vb.add_child(head_hb)

		var head_lbl: Label = UITheme.make_label(
			"[%s]  %s  —  %s" % [
				lbl_slot,
				str(meta.get("chapter_title", "Chronicle")),
				str(meta.get("map_name", "Orenthia")),
			],
			14, UITheme.TEXT_GOLD
		)
		head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head_lbl.clip_text = true
		head_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		head_hb.add_child(head_lbl)

		head_hb.add_child(_make_save_badge_pill(diff_label, _difficulty_badge_color(diff_label)))
		if ng_cycle >= 1:
			var ng_txt: String = "♛ NG+" if ng_cycle == 1 else "♛ NG+%d" % ng_cycle
			head_hb.add_child(_make_save_badge_pill(ng_txt, Color(1.0, 0.86, 0.34, 1.0)))

		var body_hb: HBoxContainer = HBoxContainer.new()
		body_hb.add_theme_constant_override("separation", 8)
		info_vb.add_child(body_hb)

		var portraits_hb: HBoxContainer = HBoxContainer.new()
		portraits_hb.name = "TitleSavePortraitStrip_%02d" % slot
		portraits_hb.add_theme_constant_override("separation", 3)
		body_hb.add_child(portraits_hb)

		var party_v: Variant = meta.get("party_ids", [])
		var party_ids: Array = party_v as Array if typeof(party_v) == TYPE_ARRAY else []
		if party_ids.is_empty():
			var legacy_lbl: Label = UITheme.make_label("(Legacy Save)", 11, UITheme.TEXT_MUTED)
			legacy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			portraits_hb.add_child(legacy_lbl)
		else:
			var shown_p: int = 0
			for sid_v in party_ids:
				if shown_p >= 6:
					break
				var sid: String = str(sid_v).strip_edges()
				if sid == "":
					continue
				portraits_hb.add_child(_make_mini_portrait_badge(sid, 28))
				shown_p += 1

		var summary_lbl: Label = UITheme.make_label(
			"Stars %d/108  •  Fortress T%d  •  %s  •  %d Potch" % [
				stars_count,
				castle_tier,
				playtime_str,
				int(meta.get("potch", 0)),
			],
			12, UITheme.TEXT_CREAM
		)
		summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		summary_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		summary_lbl.clip_text = true
		summary_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body_hb.add_child(summary_lbl)

		var load_b: Button = Button.new()
		load_b.text = "Load"
		load_b.custom_minimum_size = Vector2(88, 34)
		load_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_style_compact_button(load_b, Color(0.45, 0.82, 1.0), true)
		var target_slot: int = slot
		load_b.pressed.connect(func() -> void:
			if _launching:
				return
			if SaveManager.load_game(target_slot):
				_launching = true
				AudioManager.play_sfx("sfx_confirm")
				SceneRouter.goto_map(GameState.current_map, "load")
		)
		row_hb.add_child(load_b)

		list.add_child(slot_card)
		save_buttons.append(load_b)
		if first_save_btn == null:
			first_save_btn = load_b

	if slots.is_empty():
		var empty_lbl: Label = UITheme.make_label("No saved Chronicles found yet.", 14, UITheme.TEXT_MUTED)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Close [Esc]"
	UITheme.style_button(close_btn, UITheme.BORDER_CRIMSON)
	close_btn.pressed.connect(_close_load_panel)
	vb.add_child(close_btn)

	var modal_btns: Array[Button] = []
	for sb_btn in save_buttons:
		modal_btns.append(sb_btn)
	modal_btns.append(close_btn)
	var m_cnt: int = modal_btns.size()
	for i in range(m_cnt):
		var cur_b: Button = modal_btns[i]
		var prev_b: Button = modal_btns[(i - 1 + m_cnt) % m_cnt]
		var next_b: Button = modal_btns[(i + 1) % m_cnt]
		cur_b.focus_neighbor_top = cur_b.get_path_to(prev_b)
		cur_b.focus_neighbor_bottom = cur_b.get_path_to(next_b)
		cur_b.focus_neighbor_left = cur_b.get_path_to(cur_b)
		cur_b.focus_neighbor_right = cur_b.get_path_to(cur_b)

	if first_save_btn != null:
		call_deferred("_grab_focus_safe", first_save_btn)
	else:
		call_deferred("_grab_focus_safe", close_btn)


func _close_sound_panel() -> void:
	AudioManager.play_sfx("sfx_cancel")
	AudioManager.play_bgm("bgm_title", 0.5)
	_sound_primary_btn = null
	if _sound_panel != null and is_instance_valid(_sound_panel):
		_sound_panel.visible = false
		if _sound_panel.get_parent() == self:
			remove_child(_sound_panel)
		_sound_panel.queue_free()
	_sound_panel = null
	call_deferred("_restore_title_focus", _btn_sound)


func _open_sound_panel() -> void:
	if _launching:
		return
	AudioManager.play_sfx("sfx_menu_open")
	_sound_primary_btn = null
	if _sound_panel != null and is_instance_valid(_sound_panel):
		_sound_panel.visible = false
		if _sound_panel.get_parent() == self:
			remove_child(_sound_panel)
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
	scroll.follow_focus = true
	vb.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	var manifest_txt: String = FileAccess.get_file_as_string("res://data/audio/manifest.json") if FileAccess.file_exists("res://data/audio/manifest.json") else "{}"
	var manifest_doc: Variant = null
	var manifest_parser: JSON = JSON.new()
	if manifest_parser.parse(manifest_txt) == OK:
		manifest_doc = manifest_parser.data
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
	var track_buttons: Array[Button] = []
	for entry in bgm_list:
		var tid: String = str(entry.get("id", ""))
		var b := Button.new()
		b.text = "%s (%s, %d BPM)" % [str(entry.get("title", tid)), str(entry.get("key", "")), int(entry.get("bpm", 100))]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(b)
		var play_tid: String = tid
		b.pressed.connect(func() -> void: AudioManager.play_bgm(play_tid, 0.35))
		grid.add_child(b)
		track_buttons.append(b)
		if first_track_btn == null:
			first_track_btn = b

	var close_btn := Button.new()
	close_btn.text = "Close Music Hall [Esc]"
	UITheme.style_button(close_btn, UITheme.BORDER_CRIMSON)
	close_btn.pressed.connect(_close_sound_panel)
	vb.add_child(close_btn)

	# Wire modal focus trap inside _sound_panel (loop top/bottom, block left/right escape)
	var tb_cnt: int = track_buttons.size()
	if tb_cnt == 0:
		close_btn.focus_neighbor_top = close_btn.get_path_to(close_btn)
		close_btn.focus_neighbor_bottom = close_btn.get_path_to(close_btn)
		close_btn.focus_neighbor_left = close_btn.get_path_to(close_btn)
		close_btn.focus_neighbor_right = close_btn.get_path_to(close_btn)
	else:
		for i in range(tb_cnt):
			var cur_b: Button = track_buttons[i]
			var col: int = i % 2
			var left_b: Button = track_buttons[i - 1] if col == 1 else cur_b
			var right_b: Button = track_buttons[i + 1] if (col == 0 and i + 1 < tb_cnt) else cur_b
			var top_b: Button = track_buttons[i - 2] if i >= 2 else close_btn
			var bot_b: Button = track_buttons[i + 2] if i + 2 < tb_cnt else close_btn
			cur_b.focus_neighbor_left = cur_b.get_path_to(left_b)
			cur_b.focus_neighbor_right = cur_b.get_path_to(right_b)
			cur_b.focus_neighbor_top = cur_b.get_path_to(top_b)
			cur_b.focus_neighbor_bottom = cur_b.get_path_to(bot_b)
		close_btn.focus_neighbor_top = close_btn.get_path_to(track_buttons[tb_cnt - 1])
		close_btn.focus_neighbor_bottom = close_btn.get_path_to(track_buttons[0])
		close_btn.focus_neighbor_left = close_btn.get_path_to(close_btn)
		close_btn.focus_neighbor_right = close_btn.get_path_to(close_btn)

	_sound_primary_btn = first_track_btn if first_track_btn != null else close_btn
	call_deferred("_grab_focus_safe", _sound_primary_btn)


func is_controls_panel_open() -> bool:
	return _controls_overlay != null and is_instance_valid(_controls_overlay) and _controls_overlay.visible


func close_controls_panel() -> void:
	if not is_controls_panel_open():
		return
	AudioManager.play_sfx("sfx_cancel")
	if _controls_overlay != null and is_instance_valid(_controls_overlay):
		_controls_overlay.queue_free()
	_controls_overlay = null
	call_deferred("_restore_title_focus", _btn_guide)


func _add_controls_row(parent: VBoxContainer, key_text: String, desc_text: String, compact: bool = false) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8 if compact else 10)
	parent.add_child(row)

	var pill: PanelContainer = PanelContainer.new()
	var pill_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.13, 0.21, 0.96), UITheme.BORDER_GOLD, 5, 1)
	pill_sb.content_margin_left = 7 if compact else 8
	pill_sb.content_margin_right = 7 if compact else 8
	pill_sb.content_margin_top = 2 if compact else 3
	pill_sb.content_margin_bottom = 2 if compact else 3
	pill.add_theme_stylebox_override("panel", pill_sb)
	pill.custom_minimum_size = Vector2(158 if compact else 168, 0)
	row.add_child(pill)

	var klbl: Label = UITheme.make_label(key_text, 11 if compact else 12, UITheme.TEXT_GOLD)
	klbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(klbl)

	var dlbl: Label = UITheme.make_label(desc_text, 12 if compact else 13, UITheme.TEXT_CREAM)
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
	panel.custom_minimum_size = Vector2(960, 480)
	var card_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.10, 0.08, 0.13, 0.98), UITheme.BORDER_GOLD, 10, 3)
	card_sb.content_margin_left = 22
	card_sb.content_margin_right = 22
	card_sb.content_margin_top = 14
	card_sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", card_sb)
	center.add_child(panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	panel.add_child(root_vb)

	var title_lbl: Label = UITheme.make_label("❖  CONTROLS & ADVENTURER'S GUIDE  ❖", 20, UITheme.TEXT_GOLD)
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
	cols_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(cols_hb)

	var left_card: PanelContainer = PanelContainer.new()
	left_card.size_flags_horizontal = SIZE_EXPAND_FILL
	var col_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.13, 0.11, 0.18, 0.94), Color(0.68, 0.55, 0.28, 0.85), 8, 1)
	col_sb.content_margin_left = 12
	col_sb.content_margin_right = 12
	col_sb.content_margin_top = 10
	col_sb.content_margin_bottom = 10
	left_card.add_theme_stylebox_override("panel", col_sb)
	cols_hb.add_child(left_card)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 5)
	left_card.add_child(lvb)
	lvb.add_child(UITheme.make_label("EXPLORATION & WORLD", 13, Color(0.98, 0.86, 0.48, 1.0)))

	_add_controls_row(lvb, "WASD / Arrows / D-Pad", "Move (Hold Shift to Sprint)", true)
	_add_controls_row(lvb, "Space / Enter / A", "Interact, Talk & Confirm", true)
	_add_controls_row(lvb, "Esc / B", "Pause Menu & Cancel / Back", true)
	_add_controls_row(lvb, "[M]", "Illustrated World Map & Fast Travel", true)
	_add_controls_row(lvb, "[N]", "Toggle Minimap", true)
	_add_controls_row(lvb, "[V]", "Fortress Lighting (Dawn / Noon / Dusk)", true)
	_add_controls_row(lvb, "[H]", "Chapter Hearthside Campfire Talk", true)
	_add_controls_row(lvb, "[F]", "Silver-Weir Fishing at Docks", true)
	_add_controls_row(lvb, "[F1]", "Toggle Controls & Guide", true)

	var right_card: PanelContainer = PanelContainer.new()
	right_card.size_flags_horizontal = SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", col_sb.duplicate())
	cols_hb.add_child(right_card)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 5)
	right_card.add_child(rvb)
	rvb.add_child(UITheme.make_label("MENUS, DIALOGUE & BATTLE", 13, Color(0.56, 0.94, 1.0, 1.0)))

	_add_controls_row(rvb, "[L]", "Dialogue Backlog & Speed / Auto-Advance pills", true)
	_add_controls_row(rvb, "Q / E / L1 / R1", "Switch Menu & Facility Tabs", true)
	_add_controls_row(rvb, "Tab", "Battle 2× Speed Toggle", true)
	_add_controls_row(rvb, "[T]", "Auto-Battle Tactic (Balanced / All-Out / Conserve MP / Heal First)", true)
	_add_controls_row(rvb, "[R]", "Battle Repeat Previous Turn", true)
	_add_controls_row(rvb, "[Z]", "Tactical War Grid Undo Move", true)
	_add_controls_row(rvb, "Mouse Click", "Select Pins, Tabs, Targets & Menus", true)
	_add_controls_row(rvb, "Start / Select", "Gamepad Pause & Quick Navigation", true)

	var tip_panel: PanelContainer = PanelContainer.new()
	var tip_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.18, 0.14, 0.08, 0.96), UITheme.BORDER_GOLD, 8, 2)
	tip_sb.content_margin_left = 14
	tip_sb.content_margin_right = 14
	tip_sb.content_margin_top = 8
	tip_sb.content_margin_bottom = 8
	tip_panel.add_theme_stylebox_override("panel", tip_sb)
	root_vb.add_child(tip_panel)

	var tip_vb: VBoxContainer = VBoxContainer.new()
	tip_vb.add_theme_constant_override("separation", 2)
	tip_panel.add_child(tip_vb)
	tip_vb.add_child(UITheme.make_label("★  ADVENTURER'S CHRONICLE TIP — THE 108 STARS OF DESTINY", 12, Color(1.0, 0.90, 0.48, 1.0)))
	var tip_body: Label = UITheme.make_label(
		"Recruit all 108 Stars of Destiny before Chapter 16 begins to unlock the True Ending! Check Cedric's Stone Tablet in Fortress Alabaster or open the Illustrated World Map [M] to spot towns, shrines, and side quests with allies awaiting your banner.",
		12,
		Color(0.96, 0.92, 0.82, 0.98)
	)
	tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_vb.add_child(tip_body)

	var btn_center: CenterContainer = CenterContainer.new()
	root_vb.add_child(btn_center)
	var close_btn: Button = Button.new()
	close_btn.text = "Close Guide [F1 / Esc]"
	close_btn.custom_minimum_size = Vector2(240, 34)
	UITheme.style_button(close_btn, UITheme.BORDER_GOLD)
	close_btn.pressed.connect(close_controls_panel)
	btn_center.add_child(close_btn)
	close_btn.focus_neighbor_top = close_btn.get_path_to(close_btn)
	close_btn.focus_neighbor_bottom = close_btn.get_path_to(close_btn)
	close_btn.focus_neighbor_left = close_btn.get_path_to(close_btn)
	close_btn.focus_neighbor_right = close_btn.get_path_to(close_btn)
	call_deferred("_grab_focus_safe", close_btn)
