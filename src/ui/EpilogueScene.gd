extends Control
## Ending Cutscene (DialogueBox) + Iconic Suikoden II 108 Stars of Destiny Double-Spread Epilogue Roll +
## Campaign Chronicle Summary Ledger + New Game+ Clear Data Persistence!

const NG_PLUS_META_PATH: String = "user://ng_plus_meta.json"
const NG_PLUS_VETERAN_POTCH: int = 5000
const AUTO_SCROLL_INTERVAL: float = 5.5
const STARS_PER_SPREAD: int = 2
const ROLL_HINT_TEXT: String = "LB/RB: Pages  •  Key [A] / Pad [Y]: Auto-Scroll  •  [B/Esc]: Chronicle"
const ROLL_HINT_TEXT_GAMEPAD: String = "LB/RB: Pages  •  D-Pad: Footer  •  [Y]: Auto-Scroll  •  [B]: Chronicle"

var _ending_id: String = "ending_normal"
var _ending_scene_id: String = "dlg_ending_normal"
var _stars_list: Array = []
var _stage: String = "intro" # intro | roll | chronicle
var _spread_idx: int = 0
var _auto_scroll: bool = false
var _auto_scroll_timer: float = 0.0
var _spread_tween: Tween = null
var _ng_plus_saved: bool = false
var _exiting_to_title: bool = false

# Shared backdrop & dialogue overlay
var _cg_rect: TextureRect
var _shade: ColorRect
var _dialogue_box: DialogueBox

# Stage 1: Ending Overture Card
var _card: PanelContainer
var _title_lbl: Label
var _body_lbl: RichTextLabel
var _next_btn: Button
var _intro_skip_btn: Button
var _intro_ng_plus_btn: Button
var _intro_title_btn: Button
var _intro_status_lbl: Label

# Stage 2: Iconic 108-Star Double-Spread Roll Call
var _roll_layer: MarginContainer
var _roll_subtitle_lbl: Label
var _spread_counter_lbl: Label
var _roll_progress: ProgressBar
var _spread_hbox: HBoxContainer
var _left_card_refs: Dictionary = {}
var _right_card_refs: Dictionary = {}
var _prev_spread_btn: Button
var _auto_scroll_btn: Button
var _auto_hint_lbl: Label
var _next_spread_btn: Button
var _skip_chronicle_btn: Button

# Stage 3: Final Campaign Chronicle Summary Card
var _chronicle_layer: MarginContainer
var _chron_ending_lbl: Label
var _chron_quote_lbl: Label
var _chron_left_rows: VBoxContainer
var _chron_right_rows: VBoxContainer
var _status_lbl: Label
var _review_roll_btn: Button
var _ng_plus_btn: Button
var _chron_title_btn: Button


func _ready() -> void:
	var ctx_ending: String = str(SceneRouter.pending_context.get("ending_id", ""))
	if ctx_ending != "":
		_ending_id = ctx_ending
	else:
		_ending_id = _resolve_ending_id()
	_ending_scene_id = _resolve_ending_scene_id(_ending_id)
	GameState.ending_unlocked = _ending_id

	var ed: Dictionary = DataRegistry.endings.get(_ending_id, {})
	if _ending_id == "ending_true_108":
		AudioManager.play_bgm("bgm_true_ending")
	elif _ending_id == "ending_bad":
		AudioManager.play_bgm("bgm_tragedy")
	else:
		AudioManager.play_bgm("bgm_epilogue_108")

	_stars_list.clear()
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v as Dictionary
		if GameState.recruited_stars.has(str(s.get("id", ""))):
			_stars_list.append(s)

	_build_ui(ed)

	_dialogue_box = DialogueBox.new()
	_dialogue_box.dialogue_completed.connect(_on_ending_dialogue_completed)
	add_child(_dialogue_box)

	if DataRegistry.dialogues.has(_ending_scene_id):
		_card.visible = false
		_roll_layer.visible = false
		_chronicle_layer.visible = false
		_dialogue_box.play_scene(_ending_scene_id)
	else:
		_show_intro_stage()


func _process(delta: float) -> void:
	if _stage != "roll" or not _auto_scroll:
		return
	_auto_scroll_timer += delta
	var remaining: float = maxf(0.0, AUTO_SCROLL_INTERVAL - _auto_scroll_timer)
	if _auto_hint_lbl != null:
		_auto_hint_lbl.text = "Auto-Scroll active • Next spread in %.1fs" % remaining
	if _auto_scroll_timer >= AUTO_SCROLL_INTERVAL:
		_auto_scroll_timer = 0.0
		next_spread()


func _exit_tree() -> void:
	if _spread_tween != null and _spread_tween.is_valid():
		_spread_tween.kill()
	_spread_tween = null


func _grab_focus_safe(ctrl: Control) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if ctrl == null or not is_instance_valid(ctrl) or ctrl.is_queued_for_deletion():
		return
	if not ctrl.is_inside_tree() or not ctrl.is_visible_in_tree() or ctrl.focus_mode == Control.FOCUS_NONE:
		return
	if ctrl is BaseButton and (ctrl as BaseButton).disabled:
		return
	ctrl.grab_focus()


func _request_stage_focus(ctrl: Control) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if ctrl == null or not is_instance_valid(ctrl) or ctrl.is_queued_for_deletion():
		return
	call_deferred("_grab_focus_safe", ctrl)


func _wire_horizontal_focus_chain(buttons: Array) -> void:
	if not is_inside_tree():
		return
	var active: Array[Button] = []
	for b_v in buttons:
		if b_v is Button:
			var b: Button = b_v as Button
			if is_instance_valid(b) and b.is_inside_tree() and b.visible and not b.disabled:
				active.append(b)
	var cnt: int = active.size()
	if cnt <= 1:
		return
	for i in range(cnt):
		var cur: Button = active[i]
		var prev_b: Button = active[(i - 1 + cnt) % cnt]
		var next_b: Button = active[(i + 1) % cnt]
		cur.focus_neighbor_left = cur.get_path_to(prev_b)
		cur.focus_neighbor_right = cur.get_path_to(next_b)


func _return_to_title() -> void:
	if _exiting_to_title:
		return
	_exiting_to_title = true
	set_auto_scroll(false)
	if _spread_tween != null and _spread_tween.is_valid():
		_spread_tween.kill()
	_spread_tween = null
	AudioManager.play_sfx("sfx_confirm")
	SceneRouter.goto_title()


func _is_accept_press(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		return true
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and (kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER):
			return true
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed and jv.button_index == JOY_BUTTON_A:
			return true
	return false


func _is_cancel_press(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("cancel"):
		return true
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and kev.keycode == KEY_ESCAPE:
			return true
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed and jv.button_index == JOY_BUTTON_B:
			return true
	return false


func _get_roll_hint_text() -> String:
	if GamepadBinder.is_gamepad_connected():
		return ROLL_HINT_TEXT_GAMEPAD
	return ROLL_HINT_TEXT


func _is_roll_footer_button(ctrl: Control) -> bool:
	if ctrl == null or not is_instance_valid(ctrl):
		return false
	return ctrl == _prev_spread_btn or ctrl == _auto_scroll_btn or ctrl == _next_spread_btn or ctrl == _skip_chronicle_btn


func _is_shoulder_page_next(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed("ui_page_down"):
		return true
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and kev.keycode == KEY_PAGEDOWN:
			return true
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed and jv.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			return true
	return false


func _is_shoulder_page_prev(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed("ui_page_up"):
		return true
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and kev.keycode == KEY_PAGEUP:
			return true
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed and jv.button_index == JOY_BUTTON_LEFT_SHOULDER:
			return true
	return false


func _is_page_next_press(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed("ui_right"):
		return true
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and kev.keycode == KEY_RIGHT:
			return true
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed and jv.button_index == JOY_BUTTON_DPAD_RIGHT:
			return true
	return false


func _is_page_prev_press(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed("ui_left"):
		return true
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and kev.keycode == KEY_LEFT:
			return true
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed and jv.button_index == JOY_BUTTON_DPAD_LEFT:
			return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree() or _exiting_to_title:
		return
	if _dialogue_box != null and _dialogue_box.visible:
		return
	var vp: Viewport = get_viewport()

	if _stage == "roll":
		if _is_shoulder_page_next(event):
			next_spread()
			if vp != null:
				vp.set_input_as_handled()
			return
		if _is_shoulder_page_prev(event):
			prev_spread()
			if vp != null:
				vp.set_input_as_handled()
			return
		if event is InputEventKey:
			var kev: InputEventKey = event as InputEventKey
			if kev.pressed and not kev.echo and kev.keycode == KEY_A:
				set_auto_scroll(not _auto_scroll)
				if vp != null:
					vp.set_input_as_handled()
				return
		elif event is InputEventJoypadButton:
			var jv: InputEventJoypadButton = event as InputEventJoypadButton
			if jv.pressed and jv.button_index == JOY_BUTTON_Y:
				set_auto_scroll(not _auto_scroll)
				if vp != null:
					vp.set_input_as_handled()
				return
		var focused_r: Control = vp.gui_get_focus_owner() if vp != null else null
		var on_footer: bool = _is_roll_footer_button(focused_r)
		if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
			if not on_footer:
				_grab_focus_safe(_next_spread_btn)
			if vp != null:
				vp.set_input_as_handled()
			return
		if _is_page_next_press(event):
			if on_footer:
				return
			next_spread()
			if vp != null:
				vp.set_input_as_handled()
			return
		if _is_page_prev_press(event):
			if on_footer:
				return
			prev_spread()
			if vp != null:
				vp.set_input_as_handled()
			return
		if _is_accept_press(event):
			if on_footer:
				if focused_r == _prev_spread_btn and _prev_spread_btn != null and not _prev_spread_btn.disabled:
					prev_spread()
				elif focused_r == _auto_scroll_btn:
					AudioManager.play_sfx("sfx_confirm")
					set_auto_scroll(not _auto_scroll)
				elif focused_r == _skip_chronicle_btn:
					show_campaign_chronicle()
				else:
					next_spread()
			else:
				next_spread()
			if vp != null:
				vp.set_input_as_handled()
			return
		if _is_cancel_press(event):
			show_campaign_chronicle()
			if vp != null:
				vp.set_input_as_handled()
			return
		return

	if _stage == "chronicle":
		if _is_cancel_press(event):
			_return_to_title()
			if vp != null:
				vp.set_input_as_handled()
			return
		if _is_accept_press(event):
			var focused: Control = vp.gui_get_focus_owner() if vp != null else null
			if focused == null or not (focused is BaseButton) or not is_ancestor_of(focused):
				var fallback_btn: Button = _chron_title_btn if _ng_plus_saved else _ng_plus_btn
				if fallback_btn != null and is_instance_valid(fallback_btn) and not fallback_btn.disabled:
					fallback_btn.pressed.emit()
					if vp != null:
						vp.set_input_as_handled()
			return

	if _stage == "intro":
		if _is_accept_press(event):
			var focused_i: Control = vp.gui_get_focus_owner() if vp != null else null
			if focused_i == null or not (focused_i is BaseButton) or not is_ancestor_of(focused_i):
				begin_roll_call()
				if vp != null:
					vp.set_input_as_handled()
			return


func _resolve_ending_id() -> String:
	if GameState.has_flag("flag_fled_burden"):
		return "ending_bad"
	var spared_soren: bool = (
		GameState.has_flag("flag_true_ending_mercy")
		or GameState.has_flag("flag_duel_07_curse_shattered")
		or GameState.soren_mercy_defends >= 3
	)
	if GameState.get_star_count() >= 108 and spared_soren:
		return "ending_true_108"
	return QuestGraphEngine.resolve_ending()


func _resolve_ending_scene_id(eid: String) -> String:
	match eid:
		"ending_true_108":
			return "dlg_ending_true_108"
		"ending_bad":
			return "dlg_ending_bad"
		_:
			return "dlg_ending_normal"


func _format_ending_title(eid: String) -> String:
	var ed: Dictionary = DataRegistry.endings.get(eid, {})
	var t: String = str(ed.get("title", "")).strip_edges()
	if t != "":
		return t
	match eid:
		"ending_true_108":
			return "Under the Willow Tree"
		"ending_bad":
			return "The Empty Throne"
		_:
			return "Ashes & Crowns"


func _format_ending_quote(eid: String) -> String:
	match eid:
		"ending_true_108":
			return "\"Beneath the willow's silver boughs, all 108 Stars broke the blood-curse and kept the promise of dawn.\""
		"ending_bad":
			return "\"Cold marble remembers the cost of a lonely crown; yet even beneath ash, a single ember waits for kinder hands.\""
		_:
			return "\"Even when crowns turn to ash, the oaths forged beneath The Ashen Banner outlive empires.\""


func _format_difficulty_label() -> String:
	match str(GameState.difficulty).to_lower():
		"story":
			return "Story"
		"tactician":
			return "Tactician"
		_:
			return "Classic"


func _format_playtime(total_seconds: float) -> String:
	var secs_i: int = maxi(0, int(floor(total_seconds)))
	var hours: int = int(secs_i / 3600)
	var mins: int = int((secs_i % 3600) / 60)
	var secs: int = secs_i % 60
	return "%dh %02dm %02ds" % [hours, mins, secs]


static func _is_truthy_flag_value(val: Variant) -> bool:
	match typeof(val):
		TYPE_BOOL:
			return val as bool
		TYPE_INT:
			return (val as int) != 0
		TYPE_FLOAT:
			return not is_zero_approx(val as float)
		TYPE_STRING:
			var s: String = (val as String).strip_edges().to_lower()
			return not s.is_empty() and s != "0" and s != "false" and s != "no" and s != "off"
		TYPE_ARRAY:
			return not (val as Array).is_empty()
		TYPE_DICTIONARY:
			return not (val as Dictionary).is_empty()
		_:
			return val != null


static func is_star_bonded(star_id: String) -> bool:
	if star_id == "":
		return false
	if GameState.get_bond_bonus(star_id) > 0.0:
		return true
	if GameState.has_flag("flag_bond_" + star_id + "_max"):
		return true
	if star_id == "kaelen" and GameState.has_flag("flag_bond_kaelen_willow_max"):
		return true
	return false


static func resolve_star_portrait_path(star_id: String) -> String:
	if star_id == "":
		return ""
	var p1: String = "res://assets/art/portraits/portrait_%s.png" % star_id
	if ResourceLoader.exists(p1) or FileAccess.file_exists(p1):
		return p1
	var p2: String = "res://assets/art/portraits/%s.png" % star_id
	if ResourceLoader.exists(p2) or FileAccess.file_exists(p2):
		return p2
	return ""


func _load_star_portrait_texture(star_id: String) -> Texture2D:
	var p: String = resolve_star_portrait_path(star_id)
	if p != "" and ResourceLoader.exists(p):
		var res: Resource = load(p)
		if res is Texture2D:
			return res as Texture2D
	return DataRegistry.get_portrait_texture(star_id)


func _on_ending_dialogue_completed(scene_id: String, _outcome: Dictionary) -> void:
	GameState.set_flag("played_scene_" + scene_id, true)
	_show_intro_stage()


func _show_intro_stage() -> void:
	_stage = "intro"
	set_auto_scroll(false)
	if _dialogue_box != null:
		_dialogue_box.visible = false
	if _shade != null:
		_shade.color = Color(0.04, 0.03, 0.07, 0.46)
	if _card != null:
		_card.visible = true
	if _roll_layer != null:
		_roll_layer.visible = false
	if _chronicle_layer != null:
		_chronicle_layer.visible = false
	_wire_horizontal_focus_chain([_next_btn, _intro_skip_btn, _intro_ng_plus_btn, _intro_title_btn])
	_request_stage_focus(_next_btn)


func _build_ui(ed: Dictionary) -> void:
	_cg_rect = TextureRect.new()
	_cg_rect.set_anchors_preset(PRESET_FULL_RECT)
	_cg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cg_id: String = "cg_ending_true_108" if _ending_id == "ending_true_108" else ("cg_ending_bad" if _ending_id == "ending_bad" else "cg_ending_normal")
	_cg_rect.texture = DataRegistry.get_cg_texture(cg_id)
	add_child(_cg_rect)

	_shade = ColorRect.new()
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	_shade.color = Color(0.04, 0.03, 0.07, 0.46)
	add_child(_shade)

	_build_intro_card(ed)
	_build_roll_call_layer()
	_build_chronicle_layer()


func _build_intro_card(ed: Dictionary) -> void:
	_card = PanelContainer.new()
	UITheme.style_panel(_card)
	_card.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_left = 64
	_card.offset_right = -64
	_card.offset_top = -344
	_card.offset_bottom = -24
	add_child(_card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.size_flags_vertical = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	_card.add_child(vb)

	var eyebrow: Label = UITheme.make_label("✦ FINALE — THE ASHEN BANNER ✦", 13, UITheme.TEXT_MUTED)
	vb.add_child(eyebrow)

	var ending_title: String = _format_ending_title(_ending_id)
	_title_lbl = UITheme.make_label(ending_title, 26, UITheme.TEXT_GOLD)
	vb.add_child(_title_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_body_lbl.size_flags_vertical = SIZE_EXPAND_FILL
	_body_lbl.fit_content = true
	_body_lbl.scroll_active = false
	_body_lbl.add_theme_font_size_override("normal_font_size", 17)
	_body_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	_body_lbl.text = str(ed.get("summary", "The war along the Silver-Weir River has ended, yet the oaths forged beneath The Ashen Banner will outlive empires."))
	vb.add_child(_body_lbl)

	var stats_lbl: Label = UITheme.make_label(
		"Stars Gathered: %d / 108  •  Difficulty: %s  •  Fortress Alabaster Tier %d  •  Playtime: %s" % [
			GameState.get_star_count(),
			_format_difficulty_label(),
			GameState.castle_tier,
			_format_playtime(GameState.playtime_seconds),
		],
		14,
		UITheme.TEXT_GOLD
	)
	stats_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(stats_lbl)

	_intro_status_lbl = UITheme.make_label("", 13, UITheme.HP_GREEN)
	_intro_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_status_lbl.visible = false
	vb.add_child(_intro_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.size_flags_horizontal = SIZE_EXPAND_FILL
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	_next_btn = Button.new()
	_next_btn.text = "Begin 108 Stars Roll →"
	_style_intro_action_button(_next_btn, UITheme.BORDER_GOLD, 256.0)
	_next_btn.pressed.connect(begin_roll_call)
	btn_row.add_child(_next_btn)

	_intro_skip_btn = Button.new()
	_intro_skip_btn.text = "Campaign Chronicle"
	_style_intro_action_button(_intro_skip_btn, UITheme.BORDER_GOLD, 220.0)
	_intro_skip_btn.pressed.connect(show_campaign_chronicle)
	btn_row.add_child(_intro_skip_btn)

	_intro_ng_plus_btn = Button.new()
	_intro_ng_plus_btn.text = "★ Save NG+ Clear"
	_style_intro_action_button(_intro_ng_plus_btn, UITheme.BORDER_GOLD, 212.0)
	_intro_ng_plus_btn.pressed.connect(_on_save_ng_plus_pressed)
	btn_row.add_child(_intro_ng_plus_btn)

	_intro_title_btn = Button.new()
	_intro_title_btn.text = "Return to Title"
	_style_intro_action_button(_intro_title_btn, UITheme.BORDER_CRIMSON, 188.0)
	_intro_title_btn.pressed.connect(_return_to_title)
	btn_row.add_child(_intro_title_btn)


func _style_intro_action_button(btn: Button, accent: Color, min_width: float) -> void:
	UITheme.style_button(btn, accent)
	btn.add_theme_font_size_override("font_size", 15)
	for st_name: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBox = btn.get_theme_stylebox(st_name)
		if sb is StyleBoxFlat:
			var flat: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			flat.content_margin_left = 18
			flat.content_margin_right = 18
			flat.content_margin_top = 10
			flat.content_margin_bottom = 10
			btn.add_theme_stylebox_override(st_name, flat)
	btn.custom_minimum_size = Vector2(min_width, 42.0)


func _build_roll_call_layer() -> void:
	_roll_layer = MarginContainer.new()
	_roll_layer.set_anchors_preset(PRESET_FULL_RECT)
	_roll_layer.add_theme_constant_override("margin_left", 34)
	_roll_layer.add_theme_constant_override("margin_right", 34)
	_roll_layer.add_theme_constant_override("margin_top", 20)
	_roll_layer.add_theme_constant_override("margin_bottom", 20)
	_roll_layer.visible = false
	add_child(_roll_layer)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.size_flags_horizontal = SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 12)
	_roll_layer.add_child(root_vb)

	# Top Chronicle Header Bar
	var hdr_panel: PanelContainer = PanelContainer.new()
	hdr_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.07, 0.13, 0.94), UITheme.BORDER_GOLD, 7, 2))
	root_vb.add_child(hdr_panel)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 16)
	hdr_panel.add_child(hdr_hb)

	var hdr_left: VBoxContainer = VBoxContainer.new()
	hdr_left.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr_left.add_theme_constant_override("separation", 2)
	hdr_hb.add_child(hdr_left)

	var hdr_title: Label = UITheme.make_label("✦ 108 STARS OF DESTINY — WHERE ARE THEY NOW? ✦", 21, UITheme.TEXT_GOLD)
	hdr_left.add_child(hdr_title)

	var roll_sub_txt: String = (
		"In Quiet Remembrance of %s  •  Ending: %s — Voices carried forward through ash and winter."
		if _ending_id == "ending_bad"
		else "Chronicle of %s  •  Ending: %s"
	) % [GameState.army_name, _format_ending_title(_ending_id)]
	_roll_subtitle_lbl = UITheme.make_label(
		roll_sub_txt,
		13,
		UITheme.TEXT_MUTED
	)
	hdr_left.add_child(_roll_subtitle_lbl)

	var hdr_right: VBoxContainer = VBoxContainer.new()
	hdr_right.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_right.add_theme_constant_override("separation", 6)
	hdr_hb.add_child(hdr_right)

	_spread_counter_lbl = UITheme.make_label("Spread 1 / 54  •  Stars 1–2 of 108", 15, UITheme.TEXT_GOLD)
	_spread_counter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hdr_right.add_child(_spread_counter_lbl)

	_roll_progress = ProgressBar.new()
	_roll_progress.custom_minimum_size = Vector2(260, 10)
	_roll_progress.show_percentage = false
	_roll_progress.min_value = 0.0
	_roll_progress.max_value = 100.0
	var pb_bg: StyleBoxFlat = StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.14, 0.12, 0.20, 0.95)
	pb_bg.border_color = Color(0.50, 0.42, 0.22, 0.90)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(4)
	var pb_fill: StyleBoxFlat = StyleBoxFlat.new()
	pb_fill.bg_color = UITheme.BORDER_GOLD
	pb_fill.set_corner_radius_all(3)
	_roll_progress.add_theme_stylebox_override("background", pb_bg)
	_roll_progress.add_theme_stylebox_override("fill", pb_fill)
	hdr_right.add_child(_roll_progress)

	# Center Double-Spread Container (2 Stars Side-by-Side)
	_spread_hbox = HBoxContainer.new()
	_spread_hbox.size_flags_horizontal = SIZE_EXPAND_FILL
	_spread_hbox.size_flags_vertical = SIZE_EXPAND_FILL
	_spread_hbox.add_theme_constant_override("separation", 16)
	root_vb.add_child(_spread_hbox)

	_left_card_refs = _create_star_chronicle_card()
	_spread_hbox.add_child(_left_card_refs["panel"] as Control)

	var spine: ColorRect = ColorRect.new()
	spine.custom_minimum_size = Vector2(2, 0)
	spine.size_flags_vertical = SIZE_EXPAND_FILL
	spine.color = Color(0.85, 0.70, 0.34, 0.48)
	_spread_hbox.add_child(spine)

	_right_card_refs = _create_star_chronicle_card()
	_spread_hbox.add_child(_right_card_refs["panel"] as Control)

	# Bottom Controls Bar
	var foot_panel: PanelContainer = PanelContainer.new()
	foot_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.07, 0.13, 0.94), UITheme.BORDER_GOLD, 7, 2))
	root_vb.add_child(foot_panel)

	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 10)
	foot_panel.add_child(foot_hb)

	_prev_spread_btn = Button.new()
	_prev_spread_btn.text = "← Prev Spread"
	UITheme.style_button(_prev_spread_btn)
	_prev_spread_btn.pressed.connect(prev_spread)
	foot_hb.add_child(_prev_spread_btn)

	_auto_scroll_btn = Button.new()
	_auto_scroll_btn.toggle_mode = true
	_auto_scroll_btn.text = "▶ Auto-Scroll: OFF"
	UITheme.style_button(_auto_scroll_btn)
	_auto_scroll_btn.toggled.connect(_on_auto_scroll_toggled)
	foot_hb.add_child(_auto_scroll_btn)

	_auto_hint_lbl = UITheme.make_label(_get_roll_hint_text(), 13, UITheme.TEXT_MUTED)
	_auto_hint_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_auto_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_auto_hint_lbl.clip_text = true
	foot_hb.add_child(_auto_hint_lbl)

	_next_spread_btn = Button.new()
	_next_spread_btn.text = "Next Spread →"
	UITheme.style_button(_next_spread_btn, UITheme.BORDER_GOLD)
	_next_spread_btn.pressed.connect(next_spread)
	foot_hb.add_child(_next_spread_btn)

	_skip_chronicle_btn = Button.new()
	_skip_chronicle_btn.text = "Skip to Campaign Chronicle"
	UITheme.style_button(_skip_chronicle_btn, UITheme.BORDER_CRIMSON)
	_skip_chronicle_btn.pressed.connect(show_campaign_chronicle)
	foot_hb.add_child(_skip_chronicle_btn)


func _create_star_chronicle_card() -> Dictionary:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.08, 0.15, 0.94), UITheme.BORDER_GOLD, 8, 2))

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.size_flags_vertical = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	# Top Ribbon: Star #N · Constellation + Tier badge + gleaming gold BONDED FOREVER seal
	var ribbon: HBoxContainer = HBoxContainer.new()
	ribbon.add_theme_constant_override("separation", 8)
	vb.add_child(ribbon)

	var rank_lbl: Label = UITheme.make_label("Star #1 · Heavenly Hearth Star", 15, UITheme.TEXT_GOLD)
	rank_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	rank_lbl.clip_text = true
	ribbon.add_child(rank_lbl)

	var tier_badge: PanelContainer = PanelContainer.new()
	var tier_sb: StyleBoxFlat = StyleBoxFlat.new()
	tier_sb.bg_color = Color(0.22, 0.17, 0.08, 0.92)
	tier_sb.border_color = Color(0.85, 0.70, 0.34, 0.85)
	tier_sb.set_border_width_all(1)
	tier_sb.set_corner_radius_all(4)
	tier_sb.content_margin_left = 7
	tier_sb.content_margin_right = 7
	tier_sb.content_margin_top = 2
	tier_sb.content_margin_bottom = 2
	tier_badge.add_theme_stylebox_override("panel", tier_sb)
	var tier_lbl: Label = UITheme.make_label("HEAVEN", 11, UITheme.TEXT_GOLD)
	tier_badge.add_child(tier_lbl)
	ribbon.add_child(tier_badge)

	var bond_seal: PanelContainer = PanelContainer.new()
	var bond_sb: StyleBoxFlat = StyleBoxFlat.new()
	bond_sb.bg_color = Color(0.38, 0.26, 0.04, 0.98)
	bond_sb.border_color = Color(1.0, 0.88, 0.42, 1.0)
	bond_sb.set_border_width_all(2)
	bond_sb.set_corner_radius_all(5)
	bond_sb.content_margin_left = 9
	bond_sb.content_margin_right = 9
	bond_sb.content_margin_top = 3
	bond_sb.content_margin_bottom = 3
	bond_seal.add_theme_stylebox_override("panel", bond_sb)
	var bond_lbl: Label = UITheme.make_label("★ BONDED FOREVER", 12, Color(1.0, 0.94, 0.62, 1.0))
	bond_seal.add_child(bond_lbl)
	bond_seal.visible = false
	ribbon.add_child(bond_seal)

	# Portrait + Identity row
	var id_row: HBoxContainer = HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 16)
	vb.add_child(id_row)

	var portrait_frame: PanelContainer = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(168, 168)
	var pf_sb: StyleBoxFlat = StyleBoxFlat.new()
	pf_sb.bg_color = Color(0.06, 0.05, 0.09, 0.96)
	pf_sb.border_color = UITheme.BORDER_GOLD
	pf_sb.set_border_width_all(2)
	pf_sb.set_corner_radius_all(6)
	pf_sb.content_margin_left = 5
	pf_sb.content_margin_right = 5
	pf_sb.content_margin_top = 5
	pf_sb.content_margin_bottom = 5
	portrait_frame.add_theme_stylebox_override("panel", pf_sb)
	id_row.add_child(portrait_frame)

	var portrait_rect: TextureRect = TextureRect.new()
	portrait_rect.custom_minimum_size = Vector2(154, 154)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait_frame.add_child(portrait_rect)

	var id_vb: VBoxContainer = VBoxContainer.new()
	id_vb.size_flags_horizontal = SIZE_EXPAND_FILL
	id_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	id_vb.add_theme_constant_override("separation", 5)
	id_row.add_child(id_vb)

	var name_lbl: Label = UITheme.make_label("", 24, UITheme.TEXT_CREAM)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_vb.add_child(name_lbl)

	var title_lbl: Label = UITheme.make_label("", 15, UITheme.TEXT_GOLD)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_vb.add_child(title_lbl)

	var role_lbl: Label = UITheme.make_label("", 13, UITheme.TEXT_MUTED)
	role_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_vb.add_child(role_lbl)

	var weapon_lbl: Label = UITheme.make_label("", 12, Color(0.75, 0.74, 0.84, 1.0))
	weapon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_vb.add_child(weapon_lbl)

	var bond_note_lbl: Label = UITheme.make_label("✦ Heart-to-Heart Oath Sealed (+15% Synergy)", 12, Color(1.0, 0.88, 0.46, 1.0))
	bond_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bond_note_lbl.visible = false
	id_vb.add_child(bond_note_lbl)

	# Gold hairline divider
	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color(0.85, 0.70, 0.34, 0.38)
	vb.add_child(div)

	# Epilogue Chronicle Text Box
	var fate_box: PanelContainer = PanelContainer.new()
	fate_box.size_flags_horizontal = SIZE_EXPAND_FILL
	fate_box.size_flags_vertical = SIZE_EXPAND_FILL
	var fb_sb: StyleBoxFlat = StyleBoxFlat.new()
	fb_sb.bg_color = Color(0.06, 0.05, 0.10, 0.88)
	fb_sb.border_color = Color(0.52, 0.44, 0.24, 0.65)
	fb_sb.set_border_width_all(1)
	fb_sb.set_corner_radius_all(6)
	fb_sb.content_margin_left = 14
	fb_sb.content_margin_right = 14
	fb_sb.content_margin_top = 10
	fb_sb.content_margin_bottom = 10
	fate_box.add_theme_stylebox_override("panel", fb_sb)
	vb.add_child(fate_box)

	var fate_vb: VBoxContainer = VBoxContainer.new()
	fate_vb.size_flags_horizontal = SIZE_EXPAND_FILL
	fate_vb.size_flags_vertical = SIZE_EXPAND_FILL
	fate_vb.add_theme_constant_override("separation", 6)
	fate_box.add_child(fate_vb)

	var fate_eyebrow: Label = UITheme.make_label("POST-WAR CHRONICLE", 11, Color(0.85, 0.72, 0.40, 0.90))
	fate_vb.add_child(fate_eyebrow)

	var epilogue_rtl: RichTextLabel = RichTextLabel.new()
	epilogue_rtl.bbcode_enabled = true
	epilogue_rtl.size_flags_horizontal = SIZE_EXPAND_FILL
	epilogue_rtl.size_flags_vertical = SIZE_EXPAND_FILL
	epilogue_rtl.add_theme_font_size_override("normal_font_size", 16)
	epilogue_rtl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	fate_vb.add_child(epilogue_rtl)

	return {
		"panel": panel,
		"rank_lbl": rank_lbl,
		"tier_badge": tier_badge,
		"tier_lbl": tier_lbl,
		"bond_seal": bond_seal,
		"portrait_frame": portrait_frame,
		"portrait_rect": portrait_rect,
		"name_lbl": name_lbl,
		"title_lbl": title_lbl,
		"role_lbl": role_lbl,
		"weapon_lbl": weapon_lbl,
		"bond_note_lbl": bond_note_lbl,
		"fate_eyebrow": fate_eyebrow,
		"epilogue_rtl": epilogue_rtl,
	}


func _populate_star_card(refs: Dictionary, star_data: Dictionary) -> void:
	var rank_lbl: Label = refs["rank_lbl"] as Label
	var tier_badge: PanelContainer = refs["tier_badge"] as PanelContainer
	var tier_lbl: Label = refs["tier_lbl"] as Label
	var bond_seal: PanelContainer = refs["bond_seal"] as PanelContainer
	var portrait_frame: PanelContainer = refs["portrait_frame"] as PanelContainer
	var portrait_rect: TextureRect = refs["portrait_rect"] as TextureRect
	var name_lbl: Label = refs["name_lbl"] as Label
	var title_lbl: Label = refs["title_lbl"] as Label
	var role_lbl: Label = refs["role_lbl"] as Label
	var weapon_lbl: Label = refs["weapon_lbl"] as Label
	var bond_note_lbl: Label = refs["bond_note_lbl"] as Label
	var fate_eyebrow: Label = refs["fate_eyebrow"] as Label
	var epilogue_rtl: RichTextLabel = refs["epilogue_rtl"] as RichTextLabel
	var card_panel: PanelContainer = refs["panel"] as PanelContainer

	if star_data.is_empty():
		rank_lbl.text = "✦ Chronicle Closing Leaf ✦"
		tier_badge.visible = false
		bond_seal.visible = false
		portrait_frame.visible = false
		name_lbl.text = "The Ashen Banner"
		title_lbl.text = "All Recruited Stars Recorded"
		role_lbl.text = "Proceed to the Final Campaign Chronicle to view your complete ledger."
		weapon_lbl.text = ""
		bond_note_lbl.visible = false
		fate_eyebrow.text = "EPIGRAPH"
		epilogue_rtl.text = "[i]\"Some chairs stand open beside the hearth of Fortress Alabaster—remembered in song, and waiting for another dawn.\"[/i]"
		card_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.08, 0.13, 0.90), Color(0.55, 0.46, 0.28, 0.80), 8, 2))
		return

	var sid: String = str(star_data.get("id", ""))
	var star_num: int = int(star_data.get("star_number", 0))
	var constellation: String = str(star_data.get("constellation", "Star of Destiny"))
	var tier_str: String = str(star_data.get("tier", "earth")).to_upper()
	var bonded: bool = is_star_bonded(sid)

	rank_lbl.text = "Star #%d · %s" % [star_num, constellation]
	tier_badge.visible = true
	tier_lbl.text = tier_str
	var tier_sb: StyleBoxFlat = StyleBoxFlat.new()
	if tier_str == "HEAVEN":
		tier_sb.bg_color = Color(0.26, 0.19, 0.06, 0.94)
		tier_sb.border_color = Color(0.95, 0.78, 0.36, 0.95)
		tier_lbl.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
	else:
		tier_sb.bg_color = Color(0.11, 0.18, 0.28, 0.94)
		tier_sb.border_color = Color(0.62, 0.78, 0.94, 0.90)
		tier_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 1.0))
	tier_sb.set_border_width_all(1)
	tier_sb.set_corner_radius_all(4)
	tier_sb.content_margin_left = 7
	tier_sb.content_margin_right = 7
	tier_sb.content_margin_top = 2
	tier_sb.content_margin_bottom = 2
	tier_badge.add_theme_stylebox_override("panel", tier_sb)

	bond_seal.visible = bonded
	bond_note_lbl.visible = bonded

	# Elevate card border to radiant gold when bonded!
	var border_col: Color = Color(1.0, 0.86, 0.40, 1.0) if bonded else UITheme.BORDER_GOLD
	card_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.08, 0.15, 0.95), border_col, 8, 2))

	portrait_frame.visible = true
	portrait_rect.texture = _load_star_portrait_texture(sid)
	var pf_sb: StyleBoxFlat = StyleBoxFlat.new()
	pf_sb.bg_color = Color(0.06, 0.05, 0.09, 0.96)
	pf_sb.border_color = Color(1.0, 0.88, 0.44, 1.0) if bonded else UITheme.BORDER_GOLD
	pf_sb.set_border_width_all(2)
	pf_sb.set_corner_radius_all(6)
	pf_sb.content_margin_left = 5
	pf_sb.content_margin_right = 5
	pf_sb.content_margin_top = 5
	pf_sb.content_margin_bottom = 5
	portrait_frame.add_theme_stylebox_override("panel", pf_sb)

	name_lbl.text = str(star_data.get("name", sid.capitalize()))
	title_lbl.text = str(star_data.get("title", "Star of Destiny"))

	var role_name: String = str(star_data.get("role", "ally")).replace("_", " ").capitalize()
	var castle_role: String = str(star_data.get("castle_role", "")).replace("_", " ").capitalize()
	var faction_name: String = str(star_data.get("faction", "")).replace("_", " ").capitalize()
	if castle_role != "" and castle_role.to_lower() != role_name.to_lower():
		role_lbl.text = "Role: %s  •  Fortress: %s" % [role_name, castle_role]
	else:
		role_lbl.text = "Role: %s" % role_name

	var weapon_name: String = str(star_data.get("weapon_name", "")).strip_edges()
	var meta_parts: Array[String] = []
	if faction_name != "":
		meta_parts.append("Origin: %s" % faction_name)
	if weapon_name != "":
		meta_parts.append("Armament: %s" % weapon_name)
	weapon_lbl.text = "  •  ".join(meta_parts)

	var epilogue_txt: String = str(star_data.get("epilogue", "Lived on in peace beside the Silver-Weir.")).strip_edges()
	if _ending_id == "ending_bad":
		fate_eyebrow.text = "MEMORIAL CHRONICLE"
		if star_data.has("epilogue_bad") and str(star_data.get("epilogue_bad", "")).strip_edges() != "":
			epilogue_txt = str(star_data["epilogue_bad"]).strip_edges()
	elif _ending_id == "ending_normal":
		fate_eyebrow.text = "POST-WAR CHRONICLE"
		if star_data.has("epilogue_normal") and str(star_data.get("epilogue_normal", "")).strip_edges() != "":
			epilogue_txt = str(star_data["epilogue_normal"]).strip_edges()
	else:
		fate_eyebrow.text = "POST-WAR CHRONICLE"
	epilogue_rtl.text = epilogue_txt


func _build_chronicle_layer() -> void:
	_chronicle_layer = MarginContainer.new()
	_chronicle_layer.set_anchors_preset(PRESET_FULL_RECT)
	_chronicle_layer.add_theme_constant_override("margin_left", 52)
	_chronicle_layer.add_theme_constant_override("margin_right", 52)
	_chronicle_layer.add_theme_constant_override("margin_top", 22)
	_chronicle_layer.add_theme_constant_override("margin_bottom", 22)
	_chronicle_layer.visible = false
	add_child(_chronicle_layer)

	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	frame.size_flags_vertical = SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.07, 0.13, 0.96), UITheme.BORDER_GOLD, 9, 2))
	_chronicle_layer.add_child(frame)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.size_flags_vertical = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	frame.add_child(vb)

	var fin_eyebrow: Label = UITheme.make_label("✦ FIN — FINAL CAMPAIGN CHRONICLE OF THE ASHEN BANNER ✦", 14, UITheme.TEXT_GOLD)
	fin_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(fin_eyebrow)

	_chron_ending_lbl = UITheme.make_label(_format_ending_title(_ending_id), 28, UITheme.TEXT_GOLD)
	_chron_ending_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_chron_ending_lbl)

	_chron_quote_lbl = UITheme.make_label(_format_ending_quote(_ending_id), 14, UITheme.TEXT_CREAM)
	_chron_quote_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chron_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_chron_quote_lbl)

	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color(0.85, 0.70, 0.34, 0.45)
	vb.add_child(div)

	# 2-Column Campaign Ledger
	var cols_hb: HBoxContainer = HBoxContainer.new()
	cols_hb.size_flags_horizontal = SIZE_EXPAND_FILL
	cols_hb.size_flags_vertical = SIZE_EXPAND_FILL
	cols_hb.add_theme_constant_override("separation", 20)
	vb.add_child(cols_hb)

	var left_col_panel: PanelContainer = PanelContainer.new()
	left_col_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	left_col_panel.size_flags_vertical = SIZE_EXPAND_FILL
	left_col_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.17, 0.94), Color(0.68, 0.56, 0.28, 0.85), 7, 1))
	cols_hb.add_child(left_col_panel)

	var left_wrap: VBoxContainer = VBoxContainer.new()
	left_wrap.size_flags_horizontal = SIZE_EXPAND_FILL
	left_wrap.size_flags_vertical = SIZE_EXPAND_FILL
	left_wrap.add_theme_constant_override("separation", 6)
	left_col_panel.add_child(left_wrap)

	var left_hdr: Label = UITheme.make_label("✦ CAMPAIGN & WORLD LEGACY", 14, UITheme.TEXT_GOLD)
	left_wrap.add_child(left_hdr)

	_chron_left_rows = VBoxContainer.new()
	_chron_left_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_chron_left_rows.size_flags_vertical = SIZE_EXPAND_FILL
	_chron_left_rows.add_theme_constant_override("separation", 4)
	left_wrap.add_child(_chron_left_rows)

	var right_col_panel: PanelContainer = PanelContainer.new()
	right_col_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	right_col_panel.size_flags_vertical = SIZE_EXPAND_FILL
	right_col_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.17, 0.94), Color(0.68, 0.56, 0.28, 0.85), 7, 1))
	cols_hb.add_child(right_col_panel)

	var right_wrap: VBoxContainer = VBoxContainer.new()
	right_wrap.size_flags_horizontal = SIZE_EXPAND_FILL
	right_wrap.size_flags_vertical = SIZE_EXPAND_FILL
	right_wrap.add_theme_constant_override("separation", 6)
	right_col_panel.add_child(right_wrap)

	var right_hdr: Label = UITheme.make_label("✦ FORTRESS ALABASTER & MASTERY", 14, UITheme.TEXT_GOLD)
	right_wrap.add_child(right_hdr)

	_chron_right_rows = VBoxContainer.new()
	_chron_right_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_chron_right_rows.size_flags_vertical = SIZE_EXPAND_FILL
	_chron_right_rows.add_theme_constant_override("separation", 4)
	right_wrap.add_child(_chron_right_rows)

	_status_lbl = UITheme.make_label(
		"Save New Game+ Clear Data below to carry over Bestiary, World Codex, CG Gallery, Music Hall & +%d Potch Veteran Bonus!" % NG_PLUS_VETERAN_POTCH,
		13,
		UITheme.TEXT_MUTED
	)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	_review_roll_btn = Button.new()
	_review_roll_btn.text = "← Revisit 108-Star Roll Call"
	UITheme.style_button(_review_roll_btn)
	_review_roll_btn.pressed.connect(begin_roll_call)
	btn_row.add_child(_review_roll_btn)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	btn_row.add_child(spacer)

	_ng_plus_btn = Button.new()
	_ng_plus_btn.text = "★ Save New Game+ Clear Data"
	UITheme.style_button(_ng_plus_btn, UITheme.BORDER_GOLD)
	_ng_plus_btn.pressed.connect(_on_save_ng_plus_pressed)
	btn_row.add_child(_ng_plus_btn)

	_chron_title_btn = Button.new()
	_chron_title_btn.text = "Return to Title [Esc]"
	UITheme.style_button(_chron_title_btn, UITheme.BORDER_CRIMSON)
	_chron_title_btn.pressed.connect(_return_to_title)
	btn_row.add_child(_chron_title_btn)


func _make_ledger_row(label_text: String, value_text: String, highlight_gold: bool = false, alt_row: bool = false) -> PanelContainer:
	var row_panel: PanelContainer = PanelContainer.new()
	row_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var r_sb: StyleBoxFlat = StyleBoxFlat.new()
	r_sb.bg_color = Color(0.15, 0.13, 0.22, 0.72) if alt_row else Color(0.08, 0.07, 0.12, 0.65)
	r_sb.set_corner_radius_all(4)
	r_sb.content_margin_left = 12
	r_sb.content_margin_right = 12
	r_sb.content_margin_top = 4
	r_sb.content_margin_bottom = 4
	row_panel.add_theme_stylebox_override("panel", r_sb)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.size_flags_horizontal = SIZE_EXPAND_FILL
	row_panel.add_child(hb)

	var k_lbl: Label = UITheme.make_label(label_text, 14, UITheme.TEXT_CREAM)
	k_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	hb.add_child(k_lbl)

	var val_col: Color = UITheme.TEXT_GOLD if highlight_gold else Color(0.95, 0.93, 0.88, 1.0)
	var v_lbl: Label = UITheme.make_label(value_text, 14, val_col)
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(v_lbl)
	return row_panel


func get_spread_count() -> int:
	if _stars_list.is_empty():
		return 0
	return int(ceili(float(_stars_list.size()) / float(STARS_PER_SPREAD)))


func get_current_spread_stars() -> Array:
	var out: Array = []
	if _stars_list.is_empty():
		return out
	var start_i: int = _spread_idx * STARS_PER_SPREAD
	for offset in range(STARS_PER_SPREAD):
		var idx: int = start_i + offset
		if idx >= 0 and idx < _stars_list.size():
			out.append(_stars_list[idx])
	return out


func begin_roll_call() -> void:
	AudioManager.play_sfx("sfx_page_turn")
	if _ending_id == "ending_true_108":
		AudioManager.play_bgm("bgm_true_ending")
	elif _ending_id == "ending_bad":
		AudioManager.play_bgm("bgm_tragedy")
	else:
		AudioManager.play_bgm("bgm_epilogue_108")
	if _stars_list.is_empty():
		show_campaign_chronicle()
		return
	_stage = "roll"
	_spread_idx = 0
	_auto_scroll_timer = 0.0
	if _dialogue_box != null:
		_dialogue_box.visible = false
	if _shade != null:
		_shade.color = Color(0.04, 0.03, 0.07, 0.74)
	if _card != null:
		_card.visible = false
	if _chronicle_layer != null:
		_chronicle_layer.visible = false
	if _roll_layer != null:
		_roll_layer.visible = true
	if _auto_hint_lbl != null and not _auto_scroll:
		_auto_hint_lbl.text = _get_roll_hint_text()
	_render_spread(true)
	_request_stage_focus(_next_spread_btn)


func _advance_roll() -> void:
	if _stage != "roll":
		begin_roll_call()
	else:
		next_spread()


func prev_spread() -> void:
	if _stage != "roll":
		return
	if _spread_idx <= 0:
		return
	AudioManager.play_sfx("sfx_page_turn")
	_spread_idx -= 1
	_auto_scroll_timer = 0.0
	_render_spread(true)


func next_spread() -> void:
	if _stage != "roll":
		return
	var total_spreads: int = get_spread_count()
	if _spread_idx + 1 >= total_spreads:
		show_campaign_chronicle()
		return
	AudioManager.play_sfx("sfx_page_turn")
	_spread_idx += 1
	_auto_scroll_timer = 0.0
	_render_spread(true)


func set_auto_scroll(enabled: bool) -> void:
	_auto_scroll = enabled
	_auto_scroll_timer = 0.0
	if _auto_scroll_btn != null:
		if _auto_scroll_btn.button_pressed != enabled:
			_auto_scroll_btn.set_pressed_no_signal(enabled)
		_auto_scroll_btn.text = "|| Auto-Scroll: ON" if enabled else "▶ Auto-Scroll: OFF"
		UITheme.style_button(_auto_scroll_btn, Color(1.0, 0.88, 0.42, 1.0) if enabled else Color(0.62, 0.56, 0.44, 0.90))
	if _auto_hint_lbl != null:
		if enabled:
			_auto_hint_lbl.text = "Auto-Scroll active • Next spread in %.1fs" % AUTO_SCROLL_INTERVAL
			_auto_hint_lbl.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		else:
			_auto_hint_lbl.text = _get_roll_hint_text()
			_auto_hint_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)


func _on_auto_scroll_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("sfx_confirm")
	set_auto_scroll(toggled_on)
	if _stage == "roll":
		_request_stage_focus(_next_spread_btn)


func _render_spread(animate: bool = true) -> void:
	var total_stars: int = _stars_list.size()
	var total_spreads: int = maxi(1, get_spread_count())
	_spread_idx = clampi(_spread_idx, 0, total_spreads - 1)

	var left_idx: int = _spread_idx * STARS_PER_SPREAD
	var right_idx: int = left_idx + 1
	var left_star: Dictionary = (_stars_list[left_idx] as Dictionary) if left_idx < total_stars else {}
	var right_star: Dictionary = (_stars_list[right_idx] as Dictionary) if right_idx < total_stars else {}

	_populate_star_card(_left_card_refs, left_star)
	_populate_star_card(_right_card_refs, right_star)

	var shown_first: int = mini(total_stars, left_idx + 1)
	var shown_last: int = mini(total_stars, right_idx + 1)
	if _spread_counter_lbl != null:
		if shown_first == shown_last:
			_spread_counter_lbl.text = "Spread %d / %d  •  Star %d of %d" % [_spread_idx + 1, total_spreads, shown_first, total_stars]
		else:
			_spread_counter_lbl.text = "Spread %d / %d  •  Stars %d–%d of %d" % [_spread_idx + 1, total_spreads, shown_first, shown_last, total_stars]
	if _roll_progress != null:
		_roll_progress.value = (float(_spread_idx + 1) / float(total_spreads)) * 100.0
	if _prev_spread_btn != null:
		_prev_spread_btn.disabled = (_spread_idx <= 0)
	if _next_spread_btn != null:
		if _spread_idx + 1 >= total_spreads:
			_next_spread_btn.text = "Final Campaign Chronicle →"
		else:
			_next_spread_btn.text = "Next Spread →"
	_wire_horizontal_focus_chain([_prev_spread_btn, _auto_scroll_btn, _next_spread_btn, _skip_chronicle_btn])
	if _prev_spread_btn != null and _prev_spread_btn.disabled and _prev_spread_btn.has_focus():
		_request_stage_focus(_next_spread_btn)

	if animate and _spread_hbox != null and is_inside_tree() and DisplayServer.get_name() != "headless":
		if _spread_tween != null and _spread_tween.is_valid():
			_spread_tween.kill()
		_spread_hbox.modulate.a = 0.0
		_spread_tween = create_tween()
		_spread_tween.tween_property(_spread_hbox, "modulate:a", 1.0, 0.26)


func compute_campaign_chronicle() -> Dictionary:
	var stars_tot: int = 108
	var stars_done: int = mini(stars_tot, GameState.get_star_count())

	# Companion Bonds (X / 108)
	var bonds_tot: int = 108
	var bonds_done: int = 0
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v as Dictionary
		var sid: String = str(s.get("id", ""))
		if sid == "":
			continue
		var has_bond: bool = (
			is_star_bonded(sid)
			or GameState.has_flag("played_bond_bond_" + sid)
			or GameState.has_flag("played_scene_bond_" + sid)
			or (sid == "kaelen" and (GameState.has_flag("played_bond_bond_kaelen_willow") or GameState.has_flag("played_scene_bond_kaelen_willow")))
		)
		if has_bond:
			bonds_done += 1
	bonds_done = mini(bonds_tot, bonds_done)

	# Side Quests (X / 24)
	var sq_tot: int = 24 if DataRegistry.side_quests.is_empty() else DataRegistry.side_quests.size()
	var sq_done: int = mini(sq_tot, SideQuestEngine.get_completed_count())

	# Dungeon Puzzles (X / 11)
	var puzzles_tot: int = 11
	var puzzles_seen: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_puzzle_") and fk.ends_with("_solved") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			puzzles_seen[fk] = true
	var puzzles_done: int = mini(puzzles_tot, puzzles_seen.size())

	# Monument Plaques (X / 14)
	var plaques_tot: int = 14
	var plaques_seen: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("read_plaque_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			plaques_seen[fk.trim_prefix("read_plaque_")] = true
		elif fk.begins_with("flag_plaque_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			plaques_seen[fk.trim_prefix("flag_plaque_")] = true
	var plaques_done: int = mini(plaques_tot, plaques_seen.size())

	# Suggestion Box Letters (X / 48)
	var letters_tot: int = 48 if DataRegistry.suggestion_box.is_empty() else DataRegistry.suggestion_box.size()
	var letters_seen: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_letter_read_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			letters_seen[fk.trim_prefix("flag_letter_read_")] = true
	var letters_done: int = mini(letters_tot, letters_seen.size())

	# Angler's Log (X / 16)
	var fish_tot: int = 16
	var fish_seen: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("fish_caught_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			fish_seen[fk.trim_prefix("fish_caught_")] = true
	var fish_done: int = mini(fish_tot, fish_seen.size())

	# Fortress Theater Plays (X / 4)
	var theater_tot: int = 4 if DataRegistry.theater_plays.is_empty() else DataRegistry.theater_plays.size()
	var theater_done: int = 0
	if not DataRegistry.theater_plays.is_empty():
		for p_v in DataRegistry.theater_plays:
			if typeof(p_v) != TYPE_DICTIONARY:
				continue
			var pid: String = str((p_v as Dictionary).get("id", ""))
			if pid != "" and GameState.has_flag("flag_theater_cleared_" + pid):
				theater_done += 1
	else:
		for fk_v in GameState.flags.keys():
			var fk: String = str(fk_v)
			if fk.begins_with("flag_theater_cleared_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
				theater_done += 1
	theater_done = mini(theater_tot, theater_done)

	# Arena Boss Trials (X / 4)
	var arena_tot: int = 4
	var arena_done: int = 0
	for trial_idx in range(1, 5):
		if GameState.has_flag("flag_arena_trial_%d" % trial_idx):
			arena_done += 1

	# Cooking Rivals (X / 6)
	var cooking_tot: int = 6 if DataRegistry.cooking_rivals.is_empty() else DataRegistry.cooking_rivals.size()
	var cooking_done: int = mini(cooking_tot, maxi(0, GameState.cooking_wins))

	# Bounty Hunts Cleared (X / 12)
	var bounties_tot: int = maxi(12, DataRegistry.monster_hunts.size())
	var bounties_done: int = mini(bounties_tot, CastleFacilityUI.count_cleared_bounties())

	# Old Books Collected (X / 12)
	var books_tot: int = maxi(12, CastleFacilityUI.get_old_books_total())
	var books_done: int = mini(books_tot, CastleFacilityUI.count_unlocked_old_books())

	# Workshop Recipes Crafted (X / 18)
	var workshop_tot: int = maxi(18, DataRegistry.crafting_recipes.size())
	var workshop_done: int = mini(workshop_tot, CastleFacilityUI.count_crafted_recipes())

	# Expedition Dispatches Cleared (X / 12)
	var dispatches_tot: int = maxi(12, DataRegistry.caravan_missions.size())
	var dispatches_done: int = mini(dispatches_tot, CastleFacilityUI.count_cleared_dispatches())

	# Hall of Embers Medals Earned (X / 24)
	var medals_tot: int = maxi(24, CastleFacilityUI.get_achievements_total())
	var medals_done: int = mini(medals_tot, CastleFacilityUI.count_unlocked_achievements())

	# Banner & Crown Card Rivals (X / 6)
	var card_rivals_tot: int = TabletopCardGame.get_total_rival_count()
	var card_rivals_done: int = mini(card_rivals_tot, TabletopCardGame.get_beaten_rival_count())

	return {
		"ending_id": _ending_id,
		"ending_title": _format_ending_title(_ending_id),
		"difficulty": GameState.difficulty,
		"difficulty_label": _format_difficulty_label(),
		"stars_recruited": stars_done,
		"stars_total": stars_tot,
		"bonds_forged": bonds_done,
		"bonds_total": bonds_tot,
		"side_quests_done": sq_done,
		"side_quests_total": sq_tot,
		"puzzles_solved": puzzles_done,
		"puzzles_total": puzzles_tot,
		"plaques_read": plaques_done,
		"plaques_total": plaques_tot,
		"letters_read": letters_done,
		"letters_total": letters_tot,
		"fish_caught": fish_done,
		"fish_total": fish_tot,
		"theater_plays_done": theater_done,
		"theater_plays_total": theater_tot,
		"arena_trials_done": arena_done,
		"arena_trials_total": arena_tot,
		"cooking_rivals_done": cooking_done,
		"cooking_rivals_total": cooking_tot,
		"bounties_cleared": bounties_done,
		"bounties_total": bounties_tot,
		"old_books_collected": books_done,
		"old_books_total": books_tot,
		"workshop_crafted": workshop_done,
		"workshop_total": workshop_tot,
		"dispatches_cleared": dispatches_done,
		"dispatches_total": dispatches_tot,
		"medals_earned": medals_done,
		"medals_total": medals_tot,
		"card_rivals_beaten": card_rivals_done,
		"card_rivals_total": card_rivals_tot,
		"castle_tier": GameState.castle_tier,
		"playtime_seconds": GameState.playtime_seconds,
		"playtime_formatted": _format_playtime(GameState.playtime_seconds),
	}


func show_campaign_chronicle() -> void:
	AudioManager.play_sfx("sfx_page_turn")
	_stage = "chronicle"
	set_auto_scroll(false)
	if _dialogue_box != null:
		_dialogue_box.visible = false
	if _shade != null:
		_shade.color = Color(0.04, 0.03, 0.07, 0.78)
	if _card != null:
		_card.visible = false
	if _roll_layer != null:
		_roll_layer.visible = false
	if _chronicle_layer != null:
		_chronicle_layer.visible = true

	var ledger: Dictionary = compute_campaign_chronicle()
	if _chron_ending_lbl != null:
		_chron_ending_lbl.text = str(ledger["ending_title"])
	if _chron_quote_lbl != null:
		_chron_quote_lbl.text = _format_ending_quote(_ending_id)

	if _chron_left_rows != null:
		for ch in _chron_left_rows.get_children():
			ch.queue_free()
		var left_entries: Array = [
			["Ending Achieved", str(ledger["ending_title"]), _ending_id == "ending_true_108"],
			["Difficulty", str(ledger["difficulty_label"]), str(ledger["difficulty"]) == "tactician"],
			["Stars of Destiny", "%d / %d" % [int(ledger["stars_recruited"]), int(ledger["stars_total"])], int(ledger["stars_recruited"]) >= int(ledger["stars_total"])],
			["Companion Bonds", "%d / %d" % [int(ledger["bonds_forged"]), int(ledger["bonds_total"])], int(ledger["bonds_forged"]) >= int(ledger["bonds_total"])],
			["Side Quests", "%d / %d" % [int(ledger["side_quests_done"]), int(ledger["side_quests_total"])], int(ledger["side_quests_done"]) >= int(ledger["side_quests_total"])],
			["Dungeon Puzzles", "%d / %d" % [int(ledger["puzzles_solved"]), int(ledger["puzzles_total"])], int(ledger["puzzles_solved"]) >= int(ledger["puzzles_total"])],
			["Monument Plaques", "%d / %d" % [int(ledger["plaques_read"]), int(ledger["plaques_total"])], int(ledger["plaques_read"]) >= int(ledger["plaques_total"])],
			["Old Books Collected", "%d / %d" % [int(ledger["old_books_collected"]), int(ledger["old_books_total"])], int(ledger["old_books_collected"]) >= int(ledger["old_books_total"])],
			["Banner & Crown Rivals", "%d / %d" % [int(ledger["card_rivals_beaten"]), int(ledger["card_rivals_total"])], int(ledger["card_rivals_beaten"]) >= int(ledger["card_rivals_total"])],
			["Hall of Embers Medals", "%d / %d" % [int(ledger["medals_earned"]), int(ledger["medals_total"])], int(ledger["medals_earned"]) >= int(ledger["medals_total"])],
		]
		for i in range(left_entries.size()):
			var entry: Array = left_entries[i] as Array
			_chron_left_rows.add_child(_make_ledger_row(str(entry[0]), str(entry[1]), bool(entry[2]), i % 2 == 1))

	if _chron_right_rows != null:
		for ch in _chron_right_rows.get_children():
			ch.queue_free()
		var right_entries: Array = [
			["Suggestion Box Letters", "%d / %d" % [int(ledger["letters_read"]), int(ledger["letters_total"])], int(ledger["letters_read"]) >= int(ledger["letters_total"])],
			["Angler's Log", "%d / %d" % [int(ledger["fish_caught"]), int(ledger["fish_total"])], int(ledger["fish_caught"]) >= int(ledger["fish_total"])],
			["Fortress Theater Plays", "%d / %d" % [int(ledger["theater_plays_done"]), int(ledger["theater_plays_total"])], int(ledger["theater_plays_done"]) >= int(ledger["theater_plays_total"])],
			["Arena Boss Trials", "%d / %d" % [int(ledger["arena_trials_done"]), int(ledger["arena_trials_total"])], int(ledger["arena_trials_done"]) >= int(ledger["arena_trials_total"])],
			["Cooking Rivals", "%d / %d" % [int(ledger["cooking_rivals_done"]), int(ledger["cooking_rivals_total"])], int(ledger["cooking_rivals_done"]) >= int(ledger["cooking_rivals_total"])],
			["Bounty Hunts Cleared", "%d / %d" % [int(ledger["bounties_cleared"]), int(ledger["bounties_total"])], int(ledger["bounties_cleared"]) >= int(ledger["bounties_total"])],
			["Workshop Recipes", "%d / %d" % [int(ledger["workshop_crafted"]), int(ledger["workshop_total"])], int(ledger["workshop_crafted"]) >= int(ledger["workshop_total"])],
			["Expedition Dispatches", "%d / %d" % [int(ledger["dispatches_cleared"]), int(ledger["dispatches_total"])], int(ledger["dispatches_cleared"]) >= int(ledger["dispatches_total"])],
			["Fortress Alabaster", "Tier %d" % int(ledger["castle_tier"]), int(ledger["castle_tier"]) >= 4],
			["Total Playtime", str(ledger["playtime_formatted"]), false],
		]
		for i in range(right_entries.size()):
			var entry: Array = right_entries[i] as Array
			_chron_right_rows.add_child(_make_ledger_row(str(entry[0]), str(entry[1]), bool(entry[2]), i % 2 == 1))

	if _review_roll_btn != null:
		_review_roll_btn.disabled = _stars_list.is_empty()
	_wire_horizontal_focus_chain([_review_roll_btn, _ng_plus_btn, _chron_title_btn])
	_request_stage_focus(_chron_title_btn if _ng_plus_saved else _ng_plus_btn)


func _on_save_ng_plus_pressed() -> void:
	if _ng_plus_saved:
		return
	var ok: bool = save_ng_plus_clear_data(_ending_id)
	if ok:
		_ng_plus_saved = true
		AudioManager.play_sfx("sfx_save_chime")
		var saved_txt: String = "✓ Clear Data recorded (%s)! Next New Game grants +%d Potch Veteran Bonus & carries over Bestiary, Codex, CGs & Music Hall." % [
			NG_PLUS_META_PATH, NG_PLUS_VETERAN_POTCH
		]
		if _ng_plus_btn != null:
			_ng_plus_btn.text = "✓ New Game+ Clear Data Saved"
		if _intro_ng_plus_btn != null:
			_intro_ng_plus_btn.text = "✓ NG+ Clear Saved"
		if _status_lbl != null:
			_status_lbl.text = saved_txt
			_status_lbl.add_theme_color_override("font_color", UITheme.HP_GREEN)
			_status_lbl.visible = true
		if _intro_status_lbl != null:
			_intro_status_lbl.text = saved_txt
			_intro_status_lbl.add_theme_color_override("font_color", UITheme.HP_GREEN)
			_intro_status_lbl.visible = true
		if _stage == "chronicle":
			_request_stage_focus(_chron_title_btn)
		elif _stage == "intro":
			_request_stage_focus(_next_btn)
	else:
		AudioManager.play_sfx("sfx_error")
		var err_txt: String = "Unable to write New Game+ Clear Data."
		if _status_lbl != null:
			_status_lbl.text = err_txt
			_status_lbl.add_theme_color_override("font_color", UITheme.HP_DANGER)
			_status_lbl.visible = true
		if _intro_status_lbl != null:
			_intro_status_lbl.text = err_txt
			_intro_status_lbl.add_theme_color_override("font_color", UITheme.HP_DANGER)
			_intro_status_lbl.visible = true


static func load_ng_plus_meta() -> Dictionary:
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


static func save_ng_plus_clear_data(ending_id: String) -> bool:
	var prev: Dictionary = load_ng_plus_meta()
	var prev_clears: int = int(prev.get("clear_count", 0))

	var endings_map: Dictionary = {}
	var prev_endings_v: Variant = prev.get("unlocked_endings", [])
	if typeof(prev_endings_v) == TYPE_ARRAY:
		for e_v in (prev_endings_v as Array):
			endings_map[str(e_v)] = true
	if ending_id != "":
		endings_map[ending_id] = true
	var unlocked_endings: Array[String] = []
	for ek_v in endings_map.keys():
		unlocked_endings.append(str(ek_v))
	unlocked_endings.sort()

	var bestiary_map: Dictionary = {}
	var prev_best_v: Variant = prev.get("bestiary_defeated", [])
	if typeof(prev_best_v) == TYPE_ARRAY:
		for b_v in (prev_best_v as Array):
			bestiary_map[str(b_v)] = true
	for boss_id_v in GameState.defeated_bosses.keys():
		bestiary_map[str(boss_id_v)] = true
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if not (fk.begins_with("defeated_enemy_") or fk.begins_with("bestiary_")):
			continue
		if _is_truthy_flag_value(GameState.flags.get(fk, false)):
			if fk.begins_with("defeated_enemy_"):
				bestiary_map[fk.trim_prefix("defeated_enemy_")] = true
			elif fk.begins_with("bestiary_"):
				bestiary_map[fk.trim_prefix("bestiary_")] = true
	var bestiary_defeated: Array[String] = []
	for bk_v in bestiary_map.keys():
		bestiary_defeated.append(str(bk_v))
	bestiary_defeated.sort()

	var payload: Dictionary = {
		"ng_plus_unlocked": true,
		"veteran_potch_bonus": NG_PLUS_VETERAN_POTCH,
		"clear_count": prev_clears + 1,
		"last_ending": ending_id,
		"unlocked_endings": unlocked_endings,
		"bestiary_defeated": bestiary_defeated,
		"codex_unlocked": true,
		"cg_gallery_unlocked": true,
		"music_hall_unlocked": true,
		"max_stars_collected": maxi(int(prev.get("max_stars_collected", 0)), GameState.get_star_count()),
		"saved_at": Time.get_datetime_string_from_system(false, true),
	}

	var f: FileAccess = FileAccess.open(NG_PLUS_META_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	GameState.set_flag("ng_plus_unlocked", true)
	return true
