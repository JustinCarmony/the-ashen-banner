class_name DialogueBox
extends CanvasLayer
## Suikoden II-style dual-speaker portrait dialogue overlay with typewriter text,
## theatrical CG crossfades, branching choices, and an in-scene Conversation Log [L].

signal dialogue_completed(scene_id: String, outcome: Dictionary)

const MAX_BACKLOG_ENTRIES: int = 40
const CG_FADE_DURATION: float = 0.35
const PORTRAIT_TWEEN_DURATION: float = 0.24
const BLIP_CHAR_INTERVAL: int = 4
const TEXT_SPEED_FLAG_KEY: String = "dialogue_text_speed"
const TEXT_SPEED_CLASSIC: int = 0
const TEXT_SPEED_FAST: int = 1
const TEXT_SPEED_INSTANT: int = 2
const BASE_CHARS_PER_SEC: float = 62.0
const FAST_SPEED_MULT: float = 2.2
const AUTO_ADVANCE_PAUSE_SEC: float = 1.8

const PORTRAIT_ACTIVE_MODULATE: Color = Color(1.0, 1.0, 1.0, 1.0)
const PORTRAIT_DIM_MODULATE: Color = Color(0.68, 0.68, 0.72, 0.95)
const PORTRAIT_ACTIVE_SCALE: Vector2 = Vector2(1.03, 1.03)
const PORTRAIT_DIM_SCALE: Vector2 = Vector2(0.94, 0.94)
const LEFT_ACTIVE_POS: Vector2 = Vector2(14.0, -8.0)
const LEFT_DIM_POS: Vector2 = Vector2(-4.0, 0.0)
const LEFT_ENTER_POS: Vector2 = Vector2(-24.0, 0.0)
const RIGHT_ACTIVE_POS: Vector2 = Vector2(-14.0, -8.0)
const RIGHT_DIM_POS: Vector2 = Vector2(4.0, 0.0)
const RIGHT_ENTER_POS: Vector2 = Vector2(24.0, 0.0)

const COLOR_GOLD_GLOW: Color = Color(1.0, 0.86, 0.44, 1.0)
const COLOR_GOLD_SHADOW: Color = Color(0.96, 0.78, 0.30, 0.42)
const COLOR_BORDER_DIM: Color = Color(0.45, 0.40, 0.34, 0.85)
const COLOR_PARCHMENT_BG: Color = Color(0.93, 0.89, 0.80, 0.97)
const COLOR_PARCHMENT_CARD: Color = Color(0.96, 0.93, 0.86, 0.96)
const COLOR_PARCHMENT_CARD_ALT: Color = Color(0.91, 0.86, 0.76, 0.96)
const COLOR_PARCHMENT_ACTIVE: Color = Color(0.98, 0.94, 0.82, 1.0)
const COLOR_INK_DARK: Color = Color(0.15, 0.12, 0.09, 1.0)
const COLOR_INK_SPEAKER: Color = Color(0.50, 0.13, 0.16, 1.0)
const COLOR_INK_NARRATOR: Color = Color(0.38, 0.32, 0.25, 1.0)

var engine: DialogueEngine = DialogueEngine.new()

var _root: Control

# Theatrical CG crossfade layer
var _cg_layer: Control
var _cg_backdrop: ColorRect
var _cg_rect_prev: TextureRect
var _cg_rect: TextureRect
var _cg_vignette_outer: Panel
var _cg_vignette_gold: Panel
var _current_cg_id: String = ""
var _cg_tween: Tween

# Dual-speaker portrait stage (Left primary + Right conversation partner)
var _portrait_stage: Control
var _left_slot: Control
var _left_card: PanelContainer
var _left_portrait: TextureRect
var _left_name_plate: PanelContainer
var _left_name_lbl: Label
var _right_slot: Control
var _right_card: PanelContainer
var _right_portrait: TextureRect
var _right_name_plate: PanelContainer
var _right_name_lbl: Label
var _left_speaker_id: String = ""
var _left_speaker_name: String = ""
var _right_speaker_id: String = ""
var _right_speaker_name: String = ""
var _active_slot: String = ""
var _last_speaker_slot: String = ""
var _left_tween: Tween
var _right_tween: Tween

# Bottom dialogue box
var _panel: PanelContainer
var _speaker_badge: PanelContainer
var _speaker_lbl: Label
var _speed_btn: Button
var _auto_btn: Button
var _log_btn: Button
var _text_lbl: RichTextLabel
var _choices_box: VBoxContainer
var _choice_buttons: Array[Button] = []
var _footer_hb: HBoxContainer
var _prompt_lbl: Label
var _caret_wrap: Control
var _caret_lbl: Label

# Typewriter, speed, auto-advance & caret state
var _full_text: String = ""
var _parsed_text: String = ""
var _total_visible_chars: int = 0
var _shown_chars: float = 0.0
var _last_visible_count: int = 0
var _non_ws_count: int = 0
var _typing: bool = false
var _waiting_choice: bool = false
var _caret_time: float = 0.0
var _auto_advance: bool = false
var _auto_advance_elapsed: float = 0.0

# In-scene Conversation Log [L] overlay & rolling backlog
var _backlog: Array[Dictionary] = []
var _backlog_open: bool = false
var _backlog_overlay: Control
var _backlog_dimmer: ColorRect
var _backlog_modal: PanelContainer
var _backlog_count_lbl: Label
var _backlog_close_btn: Button
var _backlog_scroll: ScrollContainer
var _backlog_list: VBoxContainer
var _pre_backlog_focus: Control

# Cached styles for portrait cards & speaker nameplate
var _style_card_active: StyleBoxFlat
var _style_card_dim: StyleBoxFlat
var _style_plate_active: StyleBoxFlat
var _style_plate_dim: StyleBoxFlat
var _style_badge_speaker: StyleBoxFlat
var _style_badge_narrator: StyleBoxFlat


func _ready() -> void:
	layer = 50
	_init_styles()
	_build_ui()
	visibility_changed.connect(_on_visibility_changed)
	visible = false


func _exit_tree() -> void:
	_cleanup_runtime_effects()


func _on_visibility_changed() -> void:
	if not visible:
		_cleanup_runtime_effects()


func _cleanup_runtime_effects() -> void:
	_auto_advance = false
	_auto_advance_elapsed = 0.0
	_pre_backlog_focus = null
	_kill_tween(_cg_tween)
	_cg_tween = null
	_kill_tween(_left_tween)
	_left_tween = null
	_kill_tween(_right_tween)
	_right_tween = null
	_refresh_control_pills()


static func _get_autoload(autoload_name: String) -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var st: SceneTree = ml as SceneTree
		if st.root != null:
			return st.root.get_node_or_null(autoload_name)
	return null


static func get_text_speed_mode() -> int:
	var gs: Node = _get_autoload("GameState")
	if gs == null:
		return TEXT_SPEED_CLASSIC
	var flags_v: Variant = gs.get("flags")
	if typeof(flags_v) != TYPE_DICTIONARY:
		return TEXT_SPEED_CLASSIC
	var flags_dict: Dictionary = flags_v as Dictionary
	var raw_v: Variant = flags_dict.get(TEXT_SPEED_FLAG_KEY, TEXT_SPEED_CLASSIC)
	if typeof(raw_v) == TYPE_INT or typeof(raw_v) == TYPE_FLOAT:
		return clampi(int(raw_v), TEXT_SPEED_CLASSIC, TEXT_SPEED_INSTANT)
	return TEXT_SPEED_CLASSIC


static func get_text_speed_label(mode: int = -1) -> String:
	var resolved: int = get_text_speed_mode() if mode < 0 else clampi(mode, TEXT_SPEED_CLASSIC, TEXT_SPEED_INSTANT)
	match resolved:
		TEXT_SPEED_FAST:
			return "Fast"
		TEXT_SPEED_INSTANT:
			return "Instant"
		_:
			return "Classic"


func cycle_text_speed() -> int:
	var next_mode: int = (get_text_speed_mode() + 1) % 3
	GameState.flags[TEXT_SPEED_FLAG_KEY] = next_mode
	_refresh_control_pills()
	if next_mode == TEXT_SPEED_INSTANT and _typing and visible:
		_finish_typing()
	AudioManager.play_sfx("sfx_cursor")
	return next_mode


func toggle_auto_advance() -> bool:
	_auto_advance = not _auto_advance
	_auto_advance_elapsed = 0.0
	_refresh_control_pills()
	if visible:
		_update_prompt_and_caret()
	AudioManager.play_sfx("sfx_cursor")
	return _auto_advance


func is_auto_advance_enabled() -> bool:
	return _auto_advance


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless" or not is_inside_tree()


func _init_styles() -> void:
	_style_card_active = UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), COLOR_GOLD_GLOW, 8, 3)
	_style_card_active.content_margin_left = 8
	_style_card_active.content_margin_right = 8
	_style_card_active.content_margin_top = 8
	_style_card_active.content_margin_bottom = 8
	_style_card_active.shadow_color = COLOR_GOLD_SHADOW
	_style_card_active.shadow_size = 10

	_style_card_dim = UITheme.make_panel_style(Color(0.08, 0.07, 0.12, 0.90), COLOR_BORDER_DIM, 8, 2)
	_style_card_dim.content_margin_left = 8
	_style_card_dim.content_margin_right = 8
	_style_card_dim.content_margin_top = 8
	_style_card_dim.content_margin_bottom = 8

	_style_plate_active = UITheme.make_panel_style(Color(0.18, 0.12, 0.16, 0.98), COLOR_GOLD_GLOW, 4, 2)
	_style_plate_active.content_margin_left = 8
	_style_plate_active.content_margin_right = 8
	_style_plate_active.content_margin_top = 3
	_style_plate_active.content_margin_bottom = 3
	_style_plate_active.shadow_color = Color(0.96, 0.78, 0.30, 0.32)
	_style_plate_active.shadow_size = 4

	_style_plate_dim = UITheme.make_panel_style(Color(0.10, 0.09, 0.14, 0.92), COLOR_BORDER_DIM, 4, 1)
	_style_plate_dim.content_margin_left = 8
	_style_plate_dim.content_margin_right = 8
	_style_plate_dim.content_margin_top = 3
	_style_plate_dim.content_margin_bottom = 3

	_style_badge_speaker = UITheme.make_panel_style(Color(0.17, 0.11, 0.16, 0.96), COLOR_GOLD_GLOW, 5, 2)
	_style_badge_speaker.content_margin_left = 14
	_style_badge_speaker.content_margin_right = 14
	_style_badge_speaker.content_margin_top = 4
	_style_badge_speaker.content_margin_bottom = 4
	_style_badge_speaker.shadow_color = Color(0.96, 0.78, 0.30, 0.30)
	_style_badge_speaker.shadow_size = 6

	_style_badge_narrator = UITheme.make_panel_style(Color(0.11, 0.10, 0.15, 0.88), COLOR_BORDER_DIM, 5, 1)
	_style_badge_narrator.content_margin_left = 12
	_style_badge_narrator.content_margin_right = 12
	_style_badge_narrator.content_margin_top = 4
	_style_badge_narrator.content_margin_bottom = 4


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_cg_layer()
	_build_portrait_stage()
	_build_dialogue_panel()
	_build_backlog_overlay()


func _build_cg_layer() -> void:
	_cg_layer = Control.new()
	_cg_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_layer.visible = false
	_root.add_child(_cg_layer)

	_cg_backdrop = ColorRect.new()
	_cg_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cg_backdrop.color = Color(0.03, 0.02, 0.05, 0.94)
	_cg_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_layer.add_child(_cg_backdrop)

	_cg_rect_prev = TextureRect.new()
	_cg_rect_prev.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cg_rect_prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect_prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cg_rect_prev.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cg_rect_prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_rect_prev.visible = false
	_cg_layer.add_child(_cg_rect_prev)

	_cg_rect = TextureRect.new()
	_cg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_layer.add_child(_cg_rect)

	# Theatrical dark matte edge vignette
	_cg_vignette_outer = Panel.new()
	_cg_vignette_outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cg_vignette_outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer_sb: StyleBoxFlat = StyleBoxFlat.new()
	outer_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	outer_sb.border_color = Color(0.04, 0.03, 0.06, 0.62)
	outer_sb.set_border_width_all(18)
	_cg_vignette_outer.add_theme_stylebox_override("panel", outer_sb)
	_cg_layer.add_child(_cg_vignette_outer)

	# Subtle inset gold theatrical frame border
	_cg_vignette_gold = Panel.new()
	_cg_vignette_gold.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cg_vignette_gold.offset_left = 14
	_cg_vignette_gold.offset_top = 14
	_cg_vignette_gold.offset_right = -14
	_cg_vignette_gold.offset_bottom = -14
	_cg_vignette_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gold_sb: StyleBoxFlat = StyleBoxFlat.new()
	gold_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	gold_sb.border_color = Color(0.88, 0.72, 0.36, 0.78)
	gold_sb.set_border_width_all(2)
	gold_sb.set_corner_radius_all(4)
	gold_sb.shadow_color = Color(0.85, 0.70, 0.34, 0.25)
	gold_sb.shadow_size = 6
	_cg_vignette_gold.add_theme_stylebox_override("panel", gold_sb)
	_cg_layer.add_child(_cg_vignette_gold)


func _build_portrait_stage() -> void:
	_portrait_stage = Control.new()
	_portrait_stage.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_portrait_stage.offset_left = 48
	_portrait_stage.offset_right = -48
	_portrait_stage.offset_top = -498
	_portrait_stage.offset_bottom = -256
	_portrait_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_portrait_stage)

	# Left (Primary) portrait slot
	_left_slot = Control.new()
	_left_slot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_left_slot.offset_left = 8
	_left_slot.offset_right = 216
	_left_slot.offset_top = -234
	_left_slot.offset_bottom = 0
	_left_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_stage.add_child(_left_slot)

	var left_widgets: Dictionary = _create_portrait_card()
	_left_card = left_widgets["card"] as PanelContainer
	_left_portrait = left_widgets["portrait"] as TextureRect
	_left_name_plate = left_widgets["plate"] as PanelContainer
	_left_name_lbl = left_widgets["name_lbl"] as Label
	_left_card.visible = false
	_left_slot.add_child(_left_card)

	# Right (Conversation Partner) portrait slot
	_right_slot = Control.new()
	_right_slot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_right_slot.offset_left = -216
	_right_slot.offset_right = -8
	_right_slot.offset_top = -234
	_right_slot.offset_bottom = 0
	_right_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_stage.add_child(_right_slot)

	var right_widgets: Dictionary = _create_portrait_card()
	_right_card = right_widgets["card"] as PanelContainer
	_right_portrait = right_widgets["portrait"] as TextureRect
	_right_name_plate = right_widgets["plate"] as PanelContainer
	_right_name_lbl = right_widgets["name_lbl"] as Label
	_right_card.visible = false
	_right_slot.add_child(_right_card)


func _create_portrait_card() -> Dictionary:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(208.0, 234.0)
	card.size = Vector2(208.0, 234.0)
	card.pivot_offset = Vector2(104.0, 234.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _style_card_dim)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var portrait: TextureRect = TextureRect.new()
	portrait.custom_minimum_size = Vector2(186.0, 182.0)
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(portrait)

	var plate: PanelContainer = PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", _style_plate_dim)
	vb.add_child(plate)

	var name_lbl: Label = UITheme.make_label("", 13, UITheme.TEXT_GOLD)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(name_lbl)

	return {
		"card": card,
		"portrait": portrait,
		"plate": plate,
		"name_lbl": name_lbl,
	}


func _build_dialogue_panel() -> void:
	_panel = PanelContainer.new()
	UITheme.style_panel(_panel, UITheme.BORDER_GOLD)
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 48
	_panel.offset_right = -48
	_panel.offset_top = -228
	_panel.offset_bottom = -20
	_root.add_child(_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	_panel.add_child(vb)

	# Header bar: Glowing speaker nameplate on left + Speed / Auto / Log [L] pill strip on right
	var header_hb: HBoxContainer = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 8)
	vb.add_child(header_hb)

	_speaker_badge = PanelContainer.new()
	_speaker_badge.add_theme_stylebox_override("panel", _style_badge_speaker)
	header_hb.add_child(_speaker_badge)

	_speaker_lbl = UITheme.make_label("", 20, UITheme.TEXT_GOLD)
	_speaker_badge.add_child(_speaker_lbl)

	var header_spacer: Control = Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_hb.add_child(header_spacer)

	_speed_btn = Button.new()
	_speed_btn.name = "SpeedPillButton"
	_speed_btn.text = "Speed: %s" % get_text_speed_label()
	_speed_btn.tooltip_text = "Cycle Dialogue Text Speed (Classic / Fast / Instant)"
	_speed_btn.focus_mode = Control.FOCUS_NONE
	_speed_btn.custom_minimum_size = Vector2(124.0, 30.0)
	_style_pill_button(_speed_btn, get_text_speed_mode() != TEXT_SPEED_CLASSIC)
	_speed_btn.pressed.connect(func() -> void:
		cycle_text_speed()
	)
	header_hb.add_child(_speed_btn)

	_auto_btn = Button.new()
	_auto_btn.name = "AutoPillButton"
	_auto_btn.text = "Auto: OFF"
	_auto_btn.tooltip_text = "Toggle Cinematic Auto-Advance on non-choice lines"
	_auto_btn.focus_mode = Control.FOCUS_NONE
	_auto_btn.custom_minimum_size = Vector2(90.0, 30.0)
	_style_pill_button(_auto_btn, false)
	_auto_btn.pressed.connect(func() -> void:
		toggle_auto_advance()
	)
	header_hb.add_child(_auto_btn)

	_log_btn = Button.new()
	_log_btn.text = "Log [L]"
	_log_btn.tooltip_text = "Open Conversation Log (L)"
	_log_btn.focus_mode = Control.FOCUS_NONE
	_log_btn.custom_minimum_size = Vector2(88.0, 30.0)
	_style_log_button(_log_btn)
	_log_btn.pressed.connect(func() -> void:
		toggle_backlog()
	)
	header_hb.add_child(_log_btn)

	# Dialogue body text (with full BBCode support, e.g. [i]...[/i])
	_text_lbl = RichTextLabel.new()
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_lbl.bbcode_enabled = true
	_text_lbl.fit_content = true
	_text_lbl.scroll_active = false
	_text_lbl.custom_minimum_size = Vector2(0.0, 68.0)
	_text_lbl.add_theme_font_size_override("normal_font_size", 19)
	_text_lbl.add_theme_font_size_override("italics_font_size", 19)
	_text_lbl.add_theme_font_size_override("bold_font_size", 19)
	_text_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	vb.add_child(_text_lbl)

	# Branching choice container (hidden when no choices so zero wasted height)
	_choices_box = VBoxContainer.new()
	_choices_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_box.add_theme_constant_override("separation", 5)
	_choices_box.visible = false
	vb.add_child(_choices_box)

	# Bottom prompt + animated bouncing continue caret
	_footer_hb = HBoxContainer.new()
	_footer_hb.alignment = BoxContainer.ALIGNMENT_END
	_footer_hb.add_theme_constant_override("separation", 6)
	_footer_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_footer_hb)

	_prompt_lbl = UITheme.make_label("Press SPACE / ENTER to continue", 13, UITheme.TEXT_MUTED)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_hb.add_child(_prompt_lbl)

	_caret_wrap = Control.new()
	_caret_wrap.custom_minimum_size = Vector2(20.0, 20.0)
	_caret_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_hb.add_child(_caret_wrap)

	_caret_lbl = UITheme.make_label("▾", 18, COLOR_GOLD_GLOW)
	_caret_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caret_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caret_lbl.custom_minimum_size = Vector2(20.0, 20.0)
	_caret_lbl.size = Vector2(20.0, 20.0)
	_caret_lbl.visible = false
	_caret_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caret_wrap.add_child(_caret_lbl)


func _style_log_button(btn: Button) -> void:
	_style_pill_button(btn, false)


func _style_pill_button(btn: Button, is_active: bool) -> void:
	if btn == null:
		return
	var normal_bg: Color = Color(0.24, 0.16, 0.10, 0.94) if is_active else Color(0.12, 0.10, 0.17, 0.85)
	var normal_bdr: Color = COLOR_GOLD_GLOW if is_active else Color(0.68, 0.56, 0.30, 0.78)
	var normal: StyleBoxFlat = UITheme.make_panel_style(normal_bg, normal_bdr, 12, 1)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var hover: StyleBoxFlat = UITheme.make_panel_style(Color(0.26, 0.13, 0.17, 0.96), COLOR_GOLD_GLOW, 12, 1)
	hover.content_margin_left = 10
	hover.content_margin_right = 10
	hover.content_margin_top = 4
	hover.content_margin_bottom = 4
	var pressed: StyleBoxFlat = UITheme.make_panel_style(Color(0.38, 0.14, 0.19, 1.0), COLOR_GOLD_GLOW, 12, 1)
	pressed.content_margin_left = 10
	pressed.content_margin_right = 10
	pressed.content_margin_top = 4
	pressed.content_margin_bottom = 4
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", COLOR_GOLD_GLOW if is_active else UITheme.TEXT_MUTED)
	btn.add_theme_color_override("font_hover_color", UITheme.TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", COLOR_GOLD_GLOW)
	btn.add_theme_font_size_override("font_size", 13)


func _refresh_control_pills() -> void:
	if _speed_btn != null and is_instance_valid(_speed_btn):
		var mode: int = get_text_speed_mode()
		_speed_btn.text = "Speed: %s" % get_text_speed_label(mode)
		_style_pill_button(_speed_btn, mode != TEXT_SPEED_CLASSIC)
	if _auto_btn != null and is_instance_valid(_auto_btn):
		_auto_btn.text = "Auto: ON" if _auto_advance else "Auto: OFF"
		_style_pill_button(_auto_btn, _auto_advance)


func _build_backlog_overlay() -> void:
	_backlog_overlay = Control.new()
	_backlog_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backlog_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_backlog_overlay.visible = false
	_root.add_child(_backlog_overlay)

	_backlog_dimmer = ColorRect.new()
	_backlog_dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backlog_dimmer.color = Color(0.03, 0.02, 0.05, 0.78)
	_backlog_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_backlog_dimmer.gui_input.connect(_on_backlog_dimmer_gui_input)
	_backlog_overlay.add_child(_backlog_dimmer)

	# Outer slate & antique-gold frame
	_backlog_modal = PanelContainer.new()
	var modal_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.09, 0.08, 0.13, 0.98), UITheme.BORDER_GOLD, 8, 2)
	modal_sb.content_margin_left = 20
	modal_sb.content_margin_right = 20
	modal_sb.content_margin_top = 16
	modal_sb.content_margin_bottom = 14
	modal_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	modal_sb.shadow_size = 18
	_backlog_modal.add_theme_stylebox_override("panel", modal_sb)
	_backlog_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backlog_modal.offset_left = 136
	_backlog_modal.offset_right = -136
	_backlog_modal.offset_top = 48
	_backlog_modal.offset_bottom = -48
	_backlog_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_backlog_overlay.add_child(_backlog_modal)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	_backlog_modal.add_child(vb)

	# Modal Header
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	vb.add_child(top_hb)

	var title_lbl: Label = UITheme.make_label("Conversation Log", 22, UITheme.TEXT_GOLD)
	top_hb.add_child(title_lbl)

	_backlog_count_lbl = UITheme.make_label("", 13, UITheme.TEXT_MUTED)
	_backlog_count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	top_hb.add_child(_backlog_count_lbl)

	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(top_spacer)

	_backlog_close_btn = Button.new()
	_backlog_close_btn.text = "Close [Esc]"
	_backlog_close_btn.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(_backlog_close_btn, UITheme.BORDER_GOLD)
	_backlog_close_btn.add_theme_font_size_override("font_size", 14)
	_backlog_close_btn.custom_minimum_size = Vector2(118.0, 34.0)
	_backlog_close_btn.pressed.connect(func() -> void:
		close_backlog()
	)
	top_hb.add_child(_backlog_close_btn)

	# Gold hairline divider
	var rule: ColorRect = ColorRect.new()
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.color = Color(0.85, 0.70, 0.34, 0.48)
	vb.add_child(rule)

	# Inner parchment scroll folio
	var parchment_frame: PanelContainer = PanelContainer.new()
	parchment_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parchment_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var parch_sb: StyleBoxFlat = UITheme.make_panel_style(COLOR_PARCHMENT_BG, Color(0.58, 0.45, 0.24, 0.90), 5, 2)
	parch_sb.content_margin_left = 14
	parch_sb.content_margin_right = 14
	parch_sb.content_margin_top = 12
	parch_sb.content_margin_bottom = 12
	parchment_frame.add_theme_stylebox_override("panel", parch_sb)
	vb.add_child(parchment_frame)

	_backlog_scroll = ScrollContainer.new()
	_backlog_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backlog_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_backlog_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_backlog_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	parchment_frame.add_child(_backlog_scroll)

	_backlog_list = VBoxContainer.new()
	_backlog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backlog_list.add_theme_constant_override("separation", 8)
	_backlog_scroll.add_child(_backlog_list)

	# Footer hint
	var footer_hint: Label = UITheme.make_label("Scroll: Mouse Wheel / Up & Down   •   Return to exact line: Esc / L", 13, UITheme.TEXT_MUTED)
	footer_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(footer_hint)


func play_scene(scene_id: String) -> bool:
	if not engine.start_scene(scene_id):
		return false
	_close_backlog_silent()
	_reset_portrait_stage()
	_reset_cg_immediate()
	_auto_advance_elapsed = 0.0
	_refresh_control_pills()
	visible = true
	_render_current_line()
	return true


func get_backlog() -> Array[Dictionary]:
	return _backlog.duplicate(true)


func is_backlog_open() -> bool:
	return _backlog_open


func toggle_backlog() -> void:
	if _backlog_open:
		close_backlog()
	else:
		open_backlog()


func open_backlog() -> void:
	if not visible or _backlog_open:
		return
	_backlog_open = true
	_auto_advance_elapsed = 0.0
	_pre_backlog_focus = null
	if is_inside_tree() and get_viewport() != null:
		var owner_ctrl: Control = get_viewport().gui_get_focus_owner()
		if owner_ctrl != null and is_instance_valid(owner_ctrl):
			_pre_backlog_focus = owner_ctrl
			owner_ctrl.release_focus()
	_rebuild_backlog_entries()
	_backlog_overlay.visible = true
	AudioManager.play_sfx("sfx_page_turn")
	if not _is_headless():
		call_deferred("_scroll_backlog_to_bottom")


func close_backlog() -> void:
	if not _backlog_open:
		return
	_backlog_open = false
	_backlog_overlay.visible = false
	AudioManager.play_sfx("sfx_cancel")
	_restore_choice_focus()


func _close_backlog_silent() -> void:
	_backlog_open = false
	_pre_backlog_focus = null
	if _backlog_overlay != null:
		_backlog_overlay.visible = false


func _restore_choice_focus() -> void:
	if not _waiting_choice or not is_inside_tree() or not visible:
		_pre_backlog_focus = null
		return
	if _pre_backlog_focus != null and is_instance_valid(_pre_backlog_focus) and _pre_backlog_focus.is_inside_tree() and _pre_backlog_focus.is_visible_in_tree():
		_pre_backlog_focus.grab_focus()
	else:
		_focus_first_choice_deferred()
	_pre_backlog_focus = null


func _focus_first_choice_deferred() -> void:
	if not is_inside_tree() or not visible or not _waiting_choice or _backlog_open:
		return
	if _choice_buttons.is_empty():
		return
	var first_btn: Button = _choice_buttons[0]
	if is_instance_valid(first_btn) and first_btn.is_inside_tree() and first_btn.is_visible_in_tree():
		first_btn.grab_focus()


func _get_focused_choice_index() -> int:
	if not is_inside_tree() or get_viewport() == null:
		return -1
	var owner_ctrl: Control = get_viewport().gui_get_focus_owner()
	if owner_ctrl == null or not is_instance_valid(owner_ctrl):
		return -1
	for i: int in range(_choice_buttons.size()):
		if _choice_buttons[i] == owner_ctrl:
			return i
	return -1


func _move_choice_focus(delta_idx: int) -> void:
	var count: int = _choice_buttons.size()
	if count == 0 or not is_inside_tree() or not visible:
		return
	var cur_idx: int = _get_focused_choice_index()
	var next_idx: int = 0 if cur_idx < 0 else (cur_idx + delta_idx + count) % count
	var target_btn: Button = _choice_buttons[next_idx]
	if is_instance_valid(target_btn) and target_btn.is_inside_tree() and target_btn.is_visible_in_tree():
		target_btn.grab_focus()
		AudioManager.play_sfx("sfx_cursor")


func _on_backlog_dimmer_gui_input(event: InputEvent) -> void:
	if not _backlog_open:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_backlog()
			_mark_input_handled()


func _rebuild_backlog_entries() -> void:
	if _backlog_list == null:
		return
	for child: Node in _backlog_list.get_children():
		child.queue_free()

	var total: int = _backlog.size()
	if _backlog_count_lbl != null:
		var suffix: String = "line" if total == 1 else "lines"
		_backlog_count_lbl.text = "(%d %s · last %d kept)" % [total, suffix, MAX_BACKLOG_ENTRIES]

	if total == 0:
		var empty_lbl: Label = UITheme.make_label("No lines recorded yet.", 15, COLOR_INK_NARRATOR)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_backlog_list.add_child(empty_lbl)
		return

	for i: int in range(total):
		var entry: Dictionary = _backlog[i]
		var spk: String = str(entry.get("speaker", "Narrator"))
		var txt: String = str(entry.get("text", ""))
		var is_latest: bool = (i == total - 1)
		var is_narr: bool = spk.to_lower() == "narrator"

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg: Color = COLOR_PARCHMENT_ACTIVE if is_latest else (COLOR_PARCHMENT_CARD if i % 2 == 0 else COLOR_PARCHMENT_CARD_ALT)
		var border_col: Color = UITheme.BORDER_GOLD if is_latest else Color(0.76, 0.68, 0.52, 0.72)
		var card_sb: StyleBoxFlat = StyleBoxFlat.new()
		card_sb.bg_color = bg
		card_sb.border_color = border_col
		card_sb.border_width_left = 4 if is_latest else 2
		card_sb.border_width_top = 1
		card_sb.border_width_right = 1
		card_sb.border_width_bottom = 1
		card_sb.set_corner_radius_all(4)
		card_sb.content_margin_left = 12
		card_sb.content_margin_right = 12
		card_sb.content_margin_top = 8
		card_sb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", card_sb)
		_backlog_list.add_child(card)

		var entry_vb: VBoxContainer = VBoxContainer.new()
		entry_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry_vb.add_theme_constant_override("separation", 3)
		card.add_child(entry_vb)

		var spk_col: Color = COLOR_INK_NARRATOR if is_narr else COLOR_INK_SPEAKER
		var spk_text: String = spk + ("  ·  Current" if is_latest else "")
		var spk_lbl: Label = UITheme.make_label(spk_text, 14, spk_col)
		entry_vb.add_child(spk_lbl)

		var body_rtl: RichTextLabel = RichTextLabel.new()
		body_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body_rtl.bbcode_enabled = true
		body_rtl.fit_content = true
		body_rtl.scroll_active = false
		body_rtl.selection_enabled = false
		body_rtl.add_theme_font_size_override("normal_font_size", 16)
		body_rtl.add_theme_font_size_override("italics_font_size", 16)
		body_rtl.add_theme_font_size_override("bold_font_size", 16)
		body_rtl.add_theme_color_override("default_color", COLOR_INK_DARK)
		body_rtl.text = txt
		entry_vb.add_child(body_rtl)


func _scroll_backlog_to_bottom() -> void:
	if _backlog_scroll == null or not is_instance_valid(_backlog_scroll):
		return
	var vbar: VScrollBar = _backlog_scroll.get_v_scroll_bar()
	if vbar != null:
		_backlog_scroll.scroll_vertical = int(vbar.max_value)


func _process(delta: float) -> void:
	if not visible or _backlog_open:
		return

	if _typing:
		var speed_mode: int = get_text_speed_mode()
		if speed_mode == TEXT_SPEED_INSTANT:
			_finish_typing()
			return
		var speed_mult: float = FAST_SPEED_MULT if speed_mode == TEXT_SPEED_FAST else 1.0
		_shown_chars += delta * BASE_CHARS_PER_SEC * speed_mult * maxf(0.1, GameState.text_speed)
		var target_chars: int = mini(int(_shown_chars), _total_visible_chars)
		if target_chars > _last_visible_count:
			var should_blip: bool = false
			for ci: int in range(_last_visible_count, target_chars):
				var ch: String = _parsed_text.substr(ci, 1)
				if ch != " " and ch != "\t" and ch != "\n" and ch != "\r":
					_non_ws_count += 1
					if _non_ws_count % BLIP_CHAR_INTERVAL == 0:
						should_blip = true
			_last_visible_count = target_chars
			if should_blip and not _is_headless():
				AudioManager.play_sfx("sfx_text_blip")

		if target_chars >= _total_visible_chars:
			_finish_typing()
		else:
			_text_lbl.visible_characters = target_chars
	else:
		if not _waiting_choice and _caret_lbl != null and _caret_lbl.visible:
			if not _is_headless():
				_caret_time += delta
				_caret_lbl.position.y = sin(_caret_time * 5.5) * 3.5
				_caret_lbl.modulate.a = 0.72 + 0.28 * absf(cos(_caret_time * 2.75))
		if _auto_advance and not _waiting_choice and not _is_headless():
			_auto_advance_elapsed += delta
			if _auto_advance_elapsed >= AUTO_ADVANCE_PAUSE_SEC:
				_auto_advance_elapsed = 0.0
				_advance(-1)
		else:
			_auto_advance_elapsed = 0.0


func _is_key_event(event: InputEvent, key_code: Key, allow_modifiers: bool = false) -> bool:
	if not (event is InputEventKey):
		return false
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed:
		return false
	if not allow_modifiers and (ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed):
		return false
	return ke.keycode == key_code or ke.physical_keycode == key_code


func _is_joy_button_pressed(event: InputEvent, btn: JoyButton) -> bool:
	if not (event is InputEventJoypadButton):
		return false
	var jb: InputEventJoypadButton = event as InputEventJoypadButton
	return jb.pressed and jb.button_index == btn


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if _backlog_open:
		var close_key: bool = (
			not event.is_echo()
			and (
				_is_key_event(event, KEY_ESCAPE, true)
				or _is_key_event(event, KEY_BACKSPACE, true)
				or _is_key_event(event, KEY_L, false)
				or event.is_action_pressed("cancel")
				or event.is_action_pressed("ui_cancel")
				or _is_joy_button_pressed(event, JOY_BUTTON_B)
				or _is_joy_button_pressed(event, JOY_BUTTON_Y)
			)
		)
		if close_key:
			close_backlog()
			_mark_input_handled()
			return
		if (
			_is_key_event(event, KEY_UP, true)
			or _is_key_event(event, KEY_W, false)
			or _is_joy_button_pressed(event, JOY_BUTTON_DPAD_UP)
			or event.is_action_pressed("ui_up")
			or event.is_action_pressed("move_up")
		):
			_scroll_backlog_by(-56)
			_mark_input_handled()
			return
		if (
			_is_key_event(event, KEY_DOWN, true)
			or _is_key_event(event, KEY_S, false)
			or _is_joy_button_pressed(event, JOY_BUTTON_DPAD_DOWN)
			or event.is_action_pressed("ui_down")
			or event.is_action_pressed("move_down")
		):
			_scroll_backlog_by(56)
			_mark_input_handled()
			return
		if (
			_is_key_event(event, KEY_PAGEUP, true)
			or _is_joy_button_pressed(event, JOY_BUTTON_LEFT_SHOULDER)
			or event.is_action_pressed("ui_page_up")
		):
			_scroll_backlog_by(-240)
			_mark_input_handled()
			return
		if (
			_is_key_event(event, KEY_PAGEDOWN, true)
			or _is_joy_button_pressed(event, JOY_BUTTON_RIGHT_SHOULDER)
			or event.is_action_pressed("ui_page_down")
		):
			_scroll_backlog_by(240)
			_mark_input_handled()
			return
		if (
			event.is_action_pressed("interact")
			or event.is_action_pressed("ui_accept")
			or _is_key_event(event, KEY_SPACE, true)
			or _is_key_event(event, KEY_ENTER, true)
			or _is_key_event(event, KEY_KP_ENTER, true)
			or _is_key_event(event, KEY_Z, false)
			or _is_joy_button_pressed(event, JOY_BUTTON_A)
		):
			# Block dialogue advancement while reading the Conversation Log
			_mark_input_handled()
			return
		return

	# [L] or Gamepad Y toggles Conversation Log even on choice lines
	if not event.is_echo() and (_is_key_event(event, KEY_L, false) or _is_joy_button_pressed(event, JOY_BUTTON_Y)):
		toggle_backlog()
		_mark_input_handled()
		return

	# [A] toggles Auto-Advance when branching choices aren't active and Backlog isn't open
	if not _waiting_choice and not event.is_echo() and _is_key_event(event, KEY_A, false):
		toggle_auto_advance()
		_mark_input_handled()
		return


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if _backlog_open:
		return

	var is_left_click: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		is_left_click = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT

	var is_interact: bool = (
		not event.is_echo()
		and (
			event.is_action_pressed("interact")
			or event.is_action_pressed("ui_accept")
			or _is_joy_button_pressed(event, JOY_BUTTON_A)
		)
	)

	# Branching choice keyboard/gamepad navigation fallback & confirm
	if _waiting_choice:
		if _typing and is_left_click:
			_mark_input_handled()
			_finish_typing()
			return
		if (
			_is_key_event(event, KEY_UP, true)
			or _is_key_event(event, KEY_W, false)
			or _is_joy_button_pressed(event, JOY_BUTTON_DPAD_UP)
			or event.is_action_pressed("ui_up")
			or event.is_action_pressed("move_up")
		):
			_move_choice_focus(-1)
			_mark_input_handled()
			return
		if (
			_is_key_event(event, KEY_DOWN, true)
			or _is_key_event(event, KEY_S, false)
			or _is_joy_button_pressed(event, JOY_BUTTON_DPAD_DOWN)
			or event.is_action_pressed("ui_down")
			or event.is_action_pressed("move_down")
		):
			_move_choice_focus(1)
			_mark_input_handled()
			return
		if is_interact:
			var focused_idx: int = _get_focused_choice_index()
			if focused_idx >= 0 and focused_idx < _choice_buttons.size():
				var focused_btn: Button = _choice_buttons[focused_idx]
				if is_instance_valid(focused_btn):
					_mark_input_handled()
					focused_btn.pressed.emit()
					return
			_focus_first_choice_deferred()
			_mark_input_handled()
			return
		return

	if is_interact or is_left_click:
		_mark_input_handled()
		if _typing:
			_finish_typing()
		else:
			AudioManager.play_sfx("sfx_confirm")
			_advance(-1)


func _scroll_backlog_by(delta_y: int) -> void:
	if _backlog_scroll == null:
		return
	var next_val: int = maxi(0, _backlog_scroll.scroll_vertical + delta_y)
	_backlog_scroll.scroll_vertical = next_val


func _mark_input_handled() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _finish_typing() -> void:
	_typing = false
	_shown_chars = float(_total_visible_chars)
	_last_visible_count = _total_visible_chars
	_auto_advance_elapsed = 0.0
	_text_lbl.visible_characters = -1
	_update_prompt_and_caret()


func _update_prompt_and_caret() -> void:
	if _waiting_choice:
		if _footer_hb != null:
			_footer_hb.visible = false
		_prompt_lbl.visible = false
		_caret_lbl.visible = false
		_caret_wrap.visible = false
		return
	if _footer_hb != null:
		_footer_hb.visible = true
	_prompt_lbl.visible = true
	_caret_wrap.visible = true
	if _typing:
		_prompt_lbl.text = "SPACE / CLICK to complete"
		_caret_lbl.visible = false
	else:
		_prompt_lbl.text = "Auto-advancing… (SPACE to skip wait)" if _auto_advance else "Press SPACE / ENTER to continue"
		_caret_lbl.visible = true
		_caret_time = 0.0
		_caret_lbl.position.y = 0.0
		_caret_lbl.modulate.a = 1.0


func _render_current_line() -> void:
	_auto_advance_elapsed = 0.0
	var ln: Dictionary = engine.get_current_line()
	if ln.is_empty():
		_close_backlog_silent()
		_reset_cg_immediate()
		_reset_portrait_stage()
		_cleanup_runtime_effects()
		visible = false
		dialogue_completed.emit(engine.scene_id, engine.outcome)
		return

	_refresh_control_pills()

	# Optional CG crossfade & BGM/SFX cues
	if ln.has("cg") and str(ln["cg"]) != "":
		_show_cg(str(ln["cg"]))
	elif ln.has("clear_cg") and bool(ln["clear_cg"]):
		_clear_cg()
	if ln.has("bgm") and str(ln["bgm"]) != "":
		AudioManager.play_bgm(str(ln["bgm"]))
	if ln.has("sfx") and str(ln["sfx"]) != "":
		AudioManager.play_sfx(str(ln["sfx"]))

	# Resolve speaker identity and update Dual-Speaker Portrait Stage
	var spk_id: String = str(ln.get("speaker_id", "")).strip_edges()
	var star_data: Dictionary = DataRegistry.stars.get(spk_id, {})
	var fallback_name: String = str(star_data.get("name", "Narrator"))
	var spk_name: String = str(ln.get("speaker", fallback_name)).strip_edges()
	if spk_name == "":
		spk_name = "Narrator"

	_update_speaker_stage(spk_id, spk_name)

	# Prepare typewriter text (BBCode-aware visible character count)
	_full_text = str(ln.get("text", ""))
	_text_lbl.text = _full_text
	_parsed_text = _text_lbl.get_parsed_text()
	_total_visible_chars = _parsed_text.length()
	_shown_chars = 0.0
	_last_visible_count = 0
	_non_ws_count = 0
	var is_instant_speed: bool = get_text_speed_mode() == TEXT_SPEED_INSTANT
	_text_lbl.visible_characters = -1 if is_instant_speed else 0
	_typing = (_total_visible_chars > 0) and (not is_instant_speed)

	# Record line into rolling in-memory Conversation Log
	_record_backlog_line(spk_name, _full_text)

	# Rebuild branching choices
	_choice_buttons.clear()
	for c: Node in _choices_box.get_children():
		if c is BaseButton:
			var old_btn: BaseButton = c as BaseButton
			old_btn.disabled = true
			old_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			old_btn.focus_mode = Control.FOCUS_NONE
			for conn: Dictionary in old_btn.pressed.get_connections():
				var cb: Callable = conn.get("callable", Callable())
				if cb.is_valid() and old_btn.pressed.is_connected(cb):
					old_btn.pressed.disconnect(cb)
		if c is Control:
			(c as Control).visible = false
		c.queue_free()
	var choices: Array = ln.get("choices", [])
	_waiting_choice = choices.size() > 0
	_choices_box.visible = _waiting_choice
	for idx: int in range(choices.size()):
		var ch: Dictionary = choices[idx]
		var btn: Button = Button.new()
		btn.text = "> " + str(ch.get("text", "Continue"))
		btn.focus_mode = Control.FOCUS_ALL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UITheme.style_button(btn)
		btn.add_theme_font_size_override("font_size", 15)
		for st_name in ["normal", "hover", "focus", "pressed", "disabled"]:
			var sb: StyleBox = btn.get_theme_stylebox(st_name)
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
				flat.content_margin_top = 6
				flat.content_margin_bottom = 6
				flat.content_margin_left = 12
				flat.content_margin_right = 12
				btn.add_theme_stylebox_override(st_name, flat)
		var c_idx: int = idx
		btn.pressed.connect(func() -> void:
			if _backlog_open or not _waiting_choice or btn.disabled:
				return
			_waiting_choice = false
			for cb: Button in _choice_buttons:
				if is_instance_valid(cb):
					cb.disabled = true
					cb.mouse_filter = Control.MOUSE_FILTER_IGNORE
					cb.focus_mode = Control.FOCUS_NONE
			AudioManager.play_sfx("sfx_confirm")
			_advance(c_idx)
		)
		_choices_box.add_child(btn)
		_choice_buttons.append(btn)

	_update_dialogue_panel_layout(choices.size())

	var choice_count: int = _choice_buttons.size()
	for i: int in range(choice_count):
		var cur_btn: Button = _choice_buttons[i]
		var prev_btn: Button = _choice_buttons[(i - 1 + choice_count) % choice_count]
		var next_btn: Button = _choice_buttons[(i + 1) % choice_count]
		cur_btn.focus_neighbor_top = cur_btn.get_path_to(prev_btn)
		cur_btn.focus_neighbor_bottom = cur_btn.get_path_to(next_btn)
		cur_btn.focus_neighbor_left = cur_btn.get_path_to(cur_btn)
		cur_btn.focus_neighbor_right = cur_btn.get_path_to(cur_btn)
	if choice_count > 0:
		call_deferred("_focus_first_choice_deferred")

	if not _typing:
		_finish_typing()
	else:
		_update_prompt_and_caret()


func _record_backlog_line(speaker: String, text: String) -> void:
	var entry: Dictionary = {
		"speaker": speaker,
		"text": text,
	}
	_backlog.append(entry)
	while _backlog.size() > MAX_BACKLOG_ENTRIES:
		_backlog.pop_front()


func _reset_portrait_stage() -> void:
	_kill_tween(_left_tween)
	_kill_tween(_right_tween)
	_left_tween = null
	_right_tween = null
	_left_speaker_id = ""
	_left_speaker_name = ""
	_right_speaker_id = ""
	_right_speaker_name = ""
	_active_slot = ""
	_last_speaker_slot = ""
	if _left_card != null:
		_left_card.visible = false
		_left_card.position = LEFT_DIM_POS
		_left_card.scale = PORTRAIT_DIM_SCALE
		_left_card.modulate = PORTRAIT_DIM_MODULATE
		_left_portrait.texture = null
		_left_name_lbl.text = ""
	if _right_card != null:
		_right_card.visible = false
		_right_card.position = RIGHT_DIM_POS
		_right_card.scale = PORTRAIT_DIM_SCALE
		_right_card.modulate = PORTRAIT_DIM_MODULATE
		_right_portrait.texture = null
		_right_name_lbl.text = ""


func _update_speaker_stage(spk_id: String, spk_name: String) -> void:
	_speaker_lbl.text = spk_name

	var is_narrator: bool = (spk_id == "" or spk_id.to_lower() == "narrator" or spk_name.to_lower() == "narrator")
	var portrait_tex: Texture2D = null
	if not is_narrator:
		portrait_tex = DataRegistry.get_portrait_texture(spk_id)
		if portrait_tex == null:
			is_narrator = true

	if is_narrator:
		_speaker_badge.add_theme_stylebox_override("panel", _style_badge_narrator)
		_speaker_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		_active_slot = ""
		if _left_speaker_id != "":
			_apply_slot_visual("left", false, false)
		if _right_speaker_id != "":
			_apply_slot_visual("right", false, false)
		return

	_speaker_badge.add_theme_stylebox_override("panel", _style_badge_speaker)
	_speaker_lbl.add_theme_color_override("font_color", COLOR_GOLD_GLOW)

	var entering_left: bool = false
	var entering_right: bool = false

	if spk_id == _left_speaker_id:
		_left_speaker_name = spk_name
		_left_portrait.texture = portrait_tex
		_left_name_lbl.text = spk_name
		_active_slot = "left"
	elif spk_id == _right_speaker_id:
		_right_speaker_name = spk_name
		_right_portrait.texture = portrait_tex
		_right_name_lbl.text = spk_name
		_active_slot = "right"
	elif _left_speaker_id == "":
		_left_speaker_id = spk_id
		_left_speaker_name = spk_name
		_left_portrait.texture = portrait_tex
		_left_name_lbl.text = spk_name
		_active_slot = "left"
		entering_left = true
	elif _right_speaker_id == "":
		_right_speaker_id = spk_id
		_right_speaker_name = spk_name
		_right_portrait.texture = portrait_tex
		_right_name_lbl.text = spk_name
		_active_slot = "right"
		entering_right = true
	else:
		# Keep the previous distinct speaker visible on the opposite slot
		var prev_slot: String = _last_speaker_slot if _last_speaker_slot != "" else "left"
		if prev_slot == "left":
			_right_speaker_id = spk_id
			_right_speaker_name = spk_name
			_right_portrait.texture = portrait_tex
			_right_name_lbl.text = spk_name
			_active_slot = "right"
			entering_right = true
		else:
			_left_speaker_id = spk_id
			_left_speaker_name = spk_name
			_left_portrait.texture = portrait_tex
			_left_name_lbl.text = spk_name
			_active_slot = "left"
			entering_left = true

	_last_speaker_slot = _active_slot

	if _left_speaker_id != "":
		_apply_slot_visual("left", _active_slot == "left", entering_left)
	if _right_speaker_id != "":
		_apply_slot_visual("right", _active_slot == "right", entering_right)


func _apply_slot_visual(slot: String, is_active: bool, is_entering: bool) -> void:
	var is_left: bool = (slot == "left")
	var card: PanelContainer = _left_card if is_left else _right_card
	var plate: PanelContainer = _left_name_plate if is_left else _right_name_plate
	var name_lbl: Label = _left_name_lbl if is_left else _right_name_lbl

	card.visible = true
	card.z_index = 2 if is_active else 1
	card.add_theme_stylebox_override("panel", _style_card_active if is_active else _style_card_dim)
	plate.add_theme_stylebox_override("panel", _style_plate_active if is_active else _style_plate_dim)
	name_lbl.add_theme_color_override("font_color", COLOR_GOLD_GLOW if is_active else UITheme.TEXT_CREAM)

	var target_pos: Vector2 = (LEFT_ACTIVE_POS if is_active else LEFT_DIM_POS) if is_left else (RIGHT_ACTIVE_POS if is_active else RIGHT_DIM_POS)
	var target_scale: Vector2 = PORTRAIT_ACTIVE_SCALE if is_active else PORTRAIT_DIM_SCALE
	var target_mod: Color = PORTRAIT_ACTIVE_MODULATE if is_active else PORTRAIT_DIM_MODULATE

	if is_left:
		_kill_tween(_left_tween)
		_left_tween = null
	else:
		_kill_tween(_right_tween)
		_right_tween = null

	if _is_headless():
		card.position = target_pos
		card.scale = target_scale
		card.modulate = target_mod
		return

	if is_entering:
		card.position = LEFT_ENTER_POS if is_left else RIGHT_ENTER_POS
		card.scale = PORTRAIT_DIM_SCALE
		card.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "position", target_pos, PORTRAIT_TWEEN_DURATION)
	tw.tween_property(card, "scale", target_scale, PORTRAIT_TWEEN_DURATION)
	tw.tween_property(card, "modulate", target_mod, PORTRAIT_TWEEN_DURATION)
	if is_left:
		_left_tween = tw
	else:
		_right_tween = tw


func _update_dialogue_panel_layout(choice_count: int) -> void:
	var extra_h: int = clampi(choice_count * 40, 0, 160) if choice_count > 0 else 0
	if _panel != null:
		_panel.offset_top = -228 - extra_h
		_panel.offset_bottom = -20
	if _portrait_stage != null:
		var portrait_bottom: int = -256 - extra_h
		var portrait_top: int = maxi(-704, portrait_bottom - 242)
		_portrait_stage.offset_bottom = portrait_bottom
		_portrait_stage.offset_top = portrait_top
	if is_inside_tree():
		call_deferred("_sync_portrait_stage_clearance")


func _sync_portrait_stage_clearance() -> void:
	if _panel == null or _portrait_stage == null or not is_inside_tree():
		return
	var vp_h: float = _root.size.y if _root != null and _root.size.y > 0.0 else 720.0
	if _panel.size.y <= 0.0 or _panel.position.y <= 1.0:
		return
	var panel_top_from_bottom: int = int(floor(_panel.position.y - vp_h))
	var desired_bottom: int = panel_top_from_bottom - 14
	var min_top_offset: int = -int(vp_h) + 64
	var desired_top: int = maxi(min_top_offset, desired_bottom - 242)
	if desired_top == min_top_offset:
		desired_bottom = desired_top + 242
	_portrait_stage.offset_bottom = desired_bottom
	_portrait_stage.offset_top = desired_top


func _show_cg(cg_id: String) -> void:
	var cg_tex: Texture2D = DataRegistry.get_cg_texture(cg_id)
	if cg_tex == null:
		return
	if cg_id != "":
		GameState.set_flag("viewed_cg_" + cg_id, true)
	if cg_id == _current_cg_id and _cg_layer.visible and _cg_rect.texture == cg_tex:
		return

	_kill_tween(_cg_tween)
	_cg_tween = null

	var had_cg: bool = _cg_layer.visible and _cg_rect.texture != null
	_current_cg_id = cg_id

	if _is_headless():
		_cg_rect_prev.texture = null
		_cg_rect_prev.visible = false
		_cg_rect.texture = cg_tex
		_cg_rect.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_cg_layer.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_cg_layer.visible = true
		return

	if had_cg:
		# Smooth CG-to-CG crossfade without flashing the background
		_cg_rect_prev.texture = _cg_rect.texture
		_cg_rect_prev.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_cg_rect_prev.visible = true
		_cg_rect.texture = cg_tex
		_cg_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_cg_layer.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_cg_layer.visible = true
		var tw: Tween = create_tween()
		tw.set_trans(Tween.TRANS_SINE)
		tw.set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_cg_rect, "modulate:a", 1.0, CG_FADE_DURATION)
		tw.tween_callback(func() -> void:
			_cg_rect_prev.visible = false
			_cg_rect_prev.texture = null
		)
		_cg_tween = tw
	else:
		_cg_rect_prev.visible = false
		_cg_rect_prev.texture = null
		_cg_rect.texture = cg_tex
		_cg_rect.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_cg_layer.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_cg_layer.visible = true
		var tw: Tween = create_tween()
		tw.set_trans(Tween.TRANS_SINE)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(_cg_layer, "modulate:a", 1.0, CG_FADE_DURATION)
		_cg_tween = tw


func _clear_cg() -> void:
	_kill_tween(_cg_tween)
	_cg_tween = null
	_current_cg_id = ""
	if not _cg_layer.visible:
		return

	if _is_headless():
		_reset_cg_immediate()
		return

	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(_cg_layer, "modulate:a", 0.0, CG_FADE_DURATION)
	tw.tween_callback(func() -> void:
		_cg_layer.visible = false
		_cg_rect.texture = null
		_cg_rect_prev.texture = null
		_cg_rect_prev.visible = false
	)
	_cg_tween = tw


func _reset_cg_immediate() -> void:
	_kill_tween(_cg_tween)
	_cg_tween = null
	_current_cg_id = ""
	if _cg_layer != null:
		_cg_layer.visible = false
		_cg_layer.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _cg_rect != null:
		_cg_rect.texture = null
		_cg_rect.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _cg_rect_prev != null:
		_cg_rect_prev.texture = null
		_cg_rect_prev.visible = false


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()


func _advance(choice_idx: int) -> void:
	engine.advance(choice_idx)
	_render_current_line()
