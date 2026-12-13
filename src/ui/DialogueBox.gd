class_name DialogueBox
extends CanvasLayer
## Suikoden II-style portrait dialogue overlay with typewriter text, CG cutscene inserts, and branching choices.

signal dialogue_completed(scene_id: String, outcome: Dictionary)

var engine := DialogueEngine.new()
var _root: Control
var _cg_rect: TextureRect
var _panel: PanelContainer
var _portrait: TextureRect
var _speaker_lbl: Label
var _text_lbl: RichTextLabel
var _choices_box: VBoxContainer
var _prompt_lbl: Label
var _full_text: String = ""
var _shown_chars: float = 0.0
var _typing: bool = false
var _waiting_choice: bool = false


func _ready() -> void:
	layer = 50
	_build_ui()
	visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Optional full-screen CG overlay for dramatic story beats
	_cg_rect = TextureRect.new()
	_cg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cg_rect.visible = false
	_root.add_child(_cg_rect)

	# Bottom dialogue box
	_panel = PanelContainer.new()
	UITheme.style_panel(_panel, UITheme.BORDER_GOLD)
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 48
	_panel.offset_right = -48
	_panel.offset_top = -228
	_panel.offset_bottom = -20
	_root.add_child(_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	_panel.add_child(hb)

	# Framed painted portrait
	var p_frame := PanelContainer.new()
	UITheme.style_panel(p_frame, UITheme.BORDER_GOLD)
	p_frame.custom_minimum_size = Vector2(180, 180)
	hb.add_child(p_frame)

	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p_frame.add_child(_portrait)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	hb.add_child(vb)

	_speaker_lbl = UITheme.make_label("", 22, UITheme.TEXT_GOLD)
	vb.add_child(_speaker_lbl)

	_text_lbl = RichTextLabel.new()
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.bbcode_enabled = true
	_text_lbl.add_theme_font_size_override("normal_font_size", 19)
	_text_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	vb.add_child(_text_lbl)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 6)
	vb.add_child(_choices_box)

	_prompt_lbl = UITheme.make_label("Press SPACE / ENTER to continue...", 13, UITheme.TEXT_MUTED)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_prompt_lbl)


func play_scene(scene_id: String) -> bool:
	if not engine.start_scene(scene_id):
		return false
	visible = true
	_render_current_line()
	return true


func _process(delta: float) -> void:
	if not visible or not _typing:
		return
	_shown_chars += delta * 62.0 * GameState.text_speed
	if int(_shown_chars) >= _full_text.length():
		_text_lbl.visible_characters = -1
		_typing = false
	else:
		_text_lbl.visible_characters = int(_shown_chars)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _waiting_choice:
		return
	if event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		if _typing:
			_text_lbl.visible_characters = -1
			_typing = false
		else:
			AudioManager.play_sfx("sfx_confirm")
			_advance(-1)


func _render_current_line() -> void:
	var ln := engine.get_current_line()
	if ln.is_empty():
		visible = false
		_cg_rect.visible = false
		dialogue_completed.emit(engine.scene_id, engine.outcome)
		return

	# Optional CG & BGM cues
	if ln.has("cg") and str(ln["cg"]) != "":
		var cg_tex := DataRegistry.get_cg_texture(str(ln["cg"]))
		_cg_rect.texture = cg_tex
		_cg_rect.visible = cg_tex != null
	elif ln.has("clear_cg") and bool(ln["clear_cg"]):
		_cg_rect.visible = false
	if ln.has("bgm") and str(ln["bgm"]) != "":
		AudioManager.play_bgm(str(ln["bgm"]))
	if ln.has("sfx") and str(ln["sfx"]) != "":
		AudioManager.play_sfx(str(ln["sfx"]))

	var spk_id := str(ln.get("speaker_id", ""))
	var spk_name := str(ln.get("speaker", DataRegistry.stars.get(spk_id, {}).get("name", "Narrator")))
	_speaker_lbl.text = spk_name
	if spk_id != "" and spk_id != "narrator":
		_portrait.texture = DataRegistry.get_portrait_texture(spk_id)
		_portrait.get_parent().visible = true
	else:
		_portrait.get_parent().visible = false

	_full_text = str(ln.get("text", ""))
	_text_lbl.text = _full_text
	_shown_chars = 0.0
	_text_lbl.visible_characters = 0
	_typing = true

	for c in _choices_box.get_children():
		c.queue_free()
	var choices: Array = ln.get("choices", [])
	_waiting_choice = choices.size() > 0
	_prompt_lbl.visible = not _waiting_choice
	for idx in range(choices.size()):
		var ch: Dictionary = choices[idx]
		var btn := Button.new()
		btn.text = "> " + str(ch.get("text", "Continue"))
		UITheme.style_button(btn)
		var c_idx := idx
		btn.pressed.connect(func():
			AudioManager.play_sfx("sfx_confirm")
			_waiting_choice = false
			_advance(c_idx)
		)
		_choices_box.add_child(btn)
		if idx == 0:
			btn.grab_focus()


func _advance(choice_idx: int) -> void:
	engine.advance(choice_idx)
	_render_current_line()
