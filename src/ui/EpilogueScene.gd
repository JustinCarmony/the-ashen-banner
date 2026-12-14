extends Control
## Ending Cutscene (DialogueBox) + Iconic Suikoden II 108 Stars of Destiny Epilogue Roll + New Game+ Clear Data!

const NG_PLUS_META_PATH: String = "user://ng_plus_meta.json"
const NG_PLUS_VETERAN_POTCH: int = 5000

var _ending_id: String = "ending_normal"
var _ending_scene_id: String = "dlg_ending_normal"
var _stars_list: Array[Dictionary] = []
var _star_idx: int = -1
var _cg_rect: TextureRect
var _title_lbl: Label
var _body_lbl: RichTextLabel
var _portrait: TextureRect
var _card: PanelContainer
var _next_btn: Button
var _ng_plus_btn: Button
var _status_lbl: Label
var _dialogue_box: DialogueBox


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
	else:
		AudioManager.play_bgm("bgm_epilogue_108")
	_build_ui(ed)

	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v
		if GameState.recruited_stars.has(str(s.get("id", ""))):
			_stars_list.append(s)

	_dialogue_box = DialogueBox.new()
	_dialogue_box.dialogue_completed.connect(_on_ending_dialogue_completed)
	add_child(_dialogue_box)

	if DataRegistry.dialogues.has(_ending_scene_id):
		_card.visible = false
		_dialogue_box.play_scene(_ending_scene_id)
	else:
		_card.visible = true
		_next_btn.grab_focus()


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


func _on_ending_dialogue_completed(scene_id: String, _outcome: Dictionary) -> void:
	GameState.set_flag("played_scene_" + scene_id, true)
	if _card != null:
		_card.visible = true
	if _next_btn != null:
		_next_btn.grab_focus()


func _build_ui(ed: Dictionary) -> void:
	_cg_rect = TextureRect.new()
	_cg_rect.set_anchors_preset(PRESET_FULL_RECT)
	_cg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cg_id: String = "cg_ending_true_108" if _ending_id == "ending_true_108" else ("cg_ending_bad" if _ending_id == "ending_bad" else "cg_ending_normal")
	_cg_rect.texture = DataRegistry.get_cg_texture(cg_id)
	add_child(_cg_rect)

	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.07, 0.45)
	add_child(shade)

	_card = PanelContainer.new()
	UITheme.style_panel(_card)
	_card.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_card.offset_left = 92
	_card.offset_right = -92
	_card.offset_top = -300
	_card.offset_bottom = -28
	add_child(_card)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	_card.add_child(hb)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(180, 180)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.visible = false
	hb.add_child(_portrait)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	hb.add_child(vb)

	_title_lbl = UITheme.make_label(str(ed.get("title", "Epilogue — The Ashen Banner")), 28, UITheme.TEXT_GOLD)
	vb.add_child(_title_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.size_flags_vertical = SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("normal_font_size", 19)
	_body_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	_body_lbl.text = "%s\n\nStars Gathered: %d / 108  •  Fortress Alabaster Tier %d  •  Playtime: %.1fh" % [
		str(ed.get("summary", "The war along the Silver-Weir River has ended, yet the oaths forged beneath The Ashen Banner will outlive empires.")),
		GameState.get_star_count(), GameState.castle_tier, GameState.playtime_seconds / 3600.0
	]
	vb.add_child(_body_lbl)

	_status_lbl = UITheme.make_label("", 14, UITheme.HP_GREEN)
	_status_lbl.visible = false
	vb.add_child(_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	_next_btn = Button.new()
	_next_btn.text = "Begin 108 Stars Epilogue Roll →"
	UITheme.style_button(_next_btn)
	_next_btn.pressed.connect(_advance_roll)
	btn_row.add_child(_next_btn)

	_ng_plus_btn = Button.new()
	_ng_plus_btn.text = "★ Save New Game+ Clear Data"
	UITheme.style_button(_ng_plus_btn, UITheme.BORDER_GOLD)
	_ng_plus_btn.pressed.connect(_on_save_ng_plus_pressed)
	btn_row.add_child(_ng_plus_btn)

	var title_btn: Button = Button.new()
	title_btn.text = "Return to Title"
	UITheme.style_button(title_btn, UITheme.BORDER_CRIMSON)
	title_btn.pressed.connect(func() -> void: SceneRouter.goto_title())
	btn_row.add_child(title_btn)


func _advance_roll() -> void:
	AudioManager.play_sfx("sfx_page_turn")
	if _star_idx == -1:
		AudioManager.play_bgm("bgm_epilogue_108")
	_star_idx += 1
	if _star_idx >= _stars_list.size():
		_portrait.visible = false
		_title_lbl.text = "FIN — Thank You for Raising The Ashen Banner"
		_body_lbl.text = "All %d recruited Stars have carved their names into the history of Orenthia and Vaelor.\n\n\"Even when crowns turn to ash, the promises we keep remain.\"\n\nSave New Game+ Clear Data below to carry over your Bestiary, World Codex, CG Gallery, Music Hall & +%d Potch Veteran Bonus into your next campaign!" % [
			_stars_list.size(), NG_PLUS_VETERAN_POTCH
		]
		_next_btn.disabled = true
		_ng_plus_btn.grab_focus()
		return
	var s: Dictionary = _stars_list[_star_idx]
	_portrait.visible = true
	_portrait.texture = DataRegistry.get_portrait_texture(str(s.get("id", "")))
	_title_lbl.text = "Star #%d — %s (%s)" % [int(s.get("star_number", 0)), str(s.get("name", "")), str(s.get("constellation", ""))]
	_body_lbl.text = "%s\n\n%s" % [str(s.get("title", "")), str(s.get("epilogue", "Lived on in peace beside the Silver-Weir."))]
	_next_btn.text = "Next Star (%d / %d) →" % [_star_idx + 1, _stars_list.size()]


func _on_save_ng_plus_pressed() -> void:
	var ok: bool = save_ng_plus_clear_data(_ending_id)
	if ok:
		AudioManager.play_sfx("sfx_save_chime")
		_ng_plus_btn.text = "✓ New Game+ Clear Data Saved"
		_status_lbl.text = "✓ Clear Data recorded (%s)! Next New Game grants +%d Potch Veteran Bonus & carries over Bestiary, Codex, CGs & Music Hall." % [
			NG_PLUS_META_PATH, NG_PLUS_VETERAN_POTCH
		]
		_status_lbl.add_theme_color_override("font_color", UITheme.HP_GREEN)
		_status_lbl.visible = true
	else:
		AudioManager.play_sfx("sfx_error")
		_status_lbl.text = "Unable to write New Game+ Clear Data."
		_status_lbl.add_theme_color_override("font_color", UITheme.HP_DANGER)
		_status_lbl.visible = true


static func load_ng_plus_meta() -> Dictionary:
	if not FileAccess.file_exists(NG_PLUS_META_PATH):
		return {}
	var raw_txt: String = FileAccess.get_file_as_string(NG_PLUS_META_PATH)
	if raw_txt.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw_txt)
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
		if bool(GameState.flags.get(fk, false)):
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
