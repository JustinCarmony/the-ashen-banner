extends Control
## Ending Cinematic + Iconic Suikoden II 108 Stars of Destiny Epilogue Roll!

var _ending_id: String = "ending_normal"
var _stars_list: Array = []
var _star_idx: int = -1
var _cg_rect: TextureRect
var _title_lbl: Label
var _body_lbl: RichTextLabel
var _portrait: TextureRect
var _card: PanelContainer
var _next_btn: Button


func _ready() -> void:
	_ending_id = str(SceneRouter.pending_context.get("ending_id", QuestGraphEngine.resolve_ending()))
	var ed: Dictionary = DataRegistry.endings.get(_ending_id, {})
	if _ending_id == "ending_true_108":
		AudioManager.play_bgm("bgm_true_ending")
	else:
		AudioManager.play_bgm("bgm_epilogue_108")
	_build_ui(ed)
	for s in DataRegistry.stars_ordered:
		if GameState.recruited_stars.has(s["id"]):
			_stars_list.append(s)


func _build_ui(ed: Dictionary) -> void:
	_cg_rect = TextureRect.new()
	_cg_rect.set_anchors_preset(PRESET_FULL_RECT)
	_cg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cg_id := "cg_ending_true_108" if _ending_id == "ending_true_108" else ("cg_ending_bad" if _ending_id == "ending_bad" else "cg_ending_normal")
	_cg_rect.texture = DataRegistry.get_cg_texture(cg_id)
	add_child(_cg_rect)

	var shade := ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.07, 0.45)
	add_child(shade)

	_card = PanelContainer.new()
	UITheme.style_panel(_card)
	_card.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_card.offset_left = 100
	_card.offset_right = -100
	_card.offset_top = -280
	_card.offset_bottom = -32
	add_child(_card)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	_card.add_child(hb)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(180, 180)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.visible = false
	hb.add_child(_portrait)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	hb.add_child(vb)

	_title_lbl = UITheme.make_label(ed.get("title", "Epilogue — The Ashen Banner"), 28, UITheme.TEXT_GOLD)
	vb.add_child(_title_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.size_flags_vertical = SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("normal_font_size", 19)
	_body_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	_body_lbl.text = "%s\n\nStars Gathered: %d / 108  •  Fortress Alabaster Tier %d  •  Playtime: %.1fh" % [
		ed.get("summary", "The war along the Silver-Weir River has ended, yet the oaths forged beneath The Ashen Banner will outlive empires."),
		GameState.get_star_count(), GameState.castle_tier, GameState.playtime_seconds / 3600.0
	]
	vb.add_child(_body_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	_next_btn = Button.new()
	_next_btn.text = "Begin 108 Stars Epilogue Roll →"
	UITheme.style_button(_next_btn)
	_next_btn.pressed.connect(_advance_roll)
	btn_row.add_child(_next_btn)

	var title_btn := Button.new()
	title_btn.text = "Return to Title"
	UITheme.style_button(title_btn, UITheme.BORDER_CRIMSON)
	title_btn.pressed.connect(func(): SceneRouter.goto_title())
	btn_row.add_child(title_btn)
	_next_btn.grab_focus()


func _advance_roll() -> void:
	AudioManager.play_sfx("sfx_page_turn")
	if _star_idx == -1:
		AudioManager.play_bgm("bgm_epilogue_108")
	_star_idx += 1
	if _star_idx >= _stars_list.size():
		_portrait.visible = false
		_title_lbl.text = "FIN — Thank You for Raising The Ashen Banner"
		_body_lbl.text = "All %d recruited Stars have carved their names into the history of Orenthia and Vaelor.\n\n\"Even when crowns turn to ash, the promises we keep remain.\"" % _stars_list.size()
		_next_btn.disabled = true
		return
	var s: Dictionary = _stars_list[_star_idx]
	_portrait.visible = true
	_portrait.texture = DataRegistry.get_portrait_texture(str(s["id"]))
	_title_lbl.text = "Star #%d — %s (%s)" % [int(s["star_number"]), s["name"], s["constellation"]]
	_body_lbl.text = "%s\n\n%s" % [s.get("title", ""), s.get("epilogue", "Lived on in peace beside the Silver-Weir.")]
	_next_btn.text = "Next Star (%d / %d) →" % [_star_idx + 1, _stars_list.size()]
