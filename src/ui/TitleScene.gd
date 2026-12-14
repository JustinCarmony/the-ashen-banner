extends Control
## Animated Title Screen for The Ashen Banner with Nano Banana 3 key art, Save Loader, and Sound Test.

var _load_panel: PanelContainer
var _sound_panel: PanelContainer


func _ready() -> void:
	AudioManager.play_bgm("bgm_title")
	_build_ui()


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
	var sh_path := "res://assets/shaders/warm_atmosphere.gdshader"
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
	title_box.offset_top = 42
	title_box.offset_bottom = 220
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

	# Menu Card (Bottom Center-Right)
	var card := PanelContainer.new()
	UITheme.style_panel(card, UITheme.BORDER_GOLD)
	card.set_anchors_preset(PRESET_BOTTOM_WIDE)
	card.offset_left = 440
	card.offset_right = -440
	card.offset_top = -255
	card.offset_bottom = -42
	add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var btn_new := Button.new()
	btn_new.text = "New Campaign — Raise the Ashen Banner"
	UITheme.style_button(btn_new)
	btn_new.pressed.connect(_on_new_game)
	vb.add_child(btn_new)

	var btn_diff := Button.new()
	btn_diff.text = _diff_label()
	UITheme.style_button(btn_diff)
	btn_diff.pressed.connect(func():
		AudioManager.play_sfx("sfx_cursor")
		var modes: Array[String] = ["story", "classic", "tactician"]
		var idx: int = modes.find(GameState.difficulty)
		GameState.difficulty = modes[(idx + 1) % modes.size()]
		btn_diff.text = _diff_label()
	)
	vb.add_child(btn_diff)

	var btn_cont := Button.new()
	btn_cont.text = "Continue Journey (Load Save)"
	UITheme.style_button(btn_cont)
	btn_cont.disabled = not SaveManager.has_any_save()
	btn_cont.pressed.connect(_open_load_panel)
	vb.add_child(btn_cont)

	var btn_sound := Button.new()
	btn_sound.text = "Music Hall (40-Track Orchestral Sound Test)"
	UITheme.style_button(btn_sound)
	btn_sound.pressed.connect(_open_sound_panel)
	vb.add_child(btn_sound)

	var btn_quit := Button.new()
	btn_quit.text = "Quit to Desktop"
	UITheme.style_button(btn_quit, UITheme.BORDER_CRIMSON)
	btn_quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(btn_quit)

	var ver := UITheme.make_label("v1.0.0  •  Godot 4.7.2  •  108 Stars of Destiny  •  WASD/Arrows Move • Space/Enter Interact • Esc/M Menu", 13, Color(0.88, 0.84, 0.76, 0.88))
	ver.set_anchors_preset(PRESET_BOTTOM_WIDE)
	ver.offset_top = -28
	ver.offset_bottom = -6
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ver)

	btn_new.grab_focus()


func _diff_label() -> String:
	match GameState.difficulty:
		"story": return "Difficulty: Story Mode (Relaxed 0.72x Enemy Power)"
		"tactician": return "Difficulty: Tactician Hard (1.28x Enemy Power)"
		_: return "Difficulty: Classic Suikoden (1.0x Balanced)"


func _on_new_game() -> void:
	AudioManager.play_sfx("sfx_confirm")
	var chosen_diff: String = GameState.difficulty
	GameState.new_game()
	GameState.difficulty = chosen_diff
	SceneRouter.goto_map(GameState.current_map, "start")


func _open_load_panel() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _load_panel:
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

	for meta in SaveManager.list_saves():
		var slot: int = int(meta.get("slot", 0))
		var b := Button.new()
		var lbl_slot := "Autosave" if slot == 0 else "Slot %02d" % slot
		b.text = "%s — %s (%s) | Stars: %d/108 | Tier %d" % [
			lbl_slot, meta.get("map_name", ""), meta.get("chapter_title", ""),
			int(meta.get("stars", 0)), int(meta.get("castle_tier", 0))
		]
		UITheme.style_button(b)
		b.pressed.connect(func():
			if SaveManager.load_game(slot):
				AudioManager.play_sfx("sfx_confirm")
				SceneRouter.goto_map(GameState.current_map, "load")
		)
		list.add_child(b)

	var close_btn := Button.new()
	close_btn.text = "Close"
	UITheme.style_button(close_btn, UITheme.BORDER_CRIMSON)
	close_btn.pressed.connect(func(): _load_panel.queue_free(); _load_panel = null)
	vb.add_child(close_btn)


func _open_sound_panel() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _sound_panel:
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
	var manifest_doc = JSON.parse_string(manifest_txt)
	var bgm_entries: Array = manifest_doc.get("bgm", []) if typeof(manifest_doc) == TYPE_DICTIONARY else []
	for entry_var in bgm_entries:
		var entry: Dictionary = entry_var
		var tid: String = str(entry.get("id", ""))
		var b := Button.new()
		b.text = "%s (%s, %d BPM)" % [str(entry.get("title", tid)), str(entry.get("key", "")), int(entry.get("bpm", 100))]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(b)
		b.pressed.connect(func(): AudioManager.play_bgm(tid, 0.35))
		grid.add_child(b)

	var close_btn := Button.new()
	close_btn.text = "Close Music Hall"
	UITheme.style_button(close_btn, UITheme.BORDER_CRIMSON)
	close_btn.pressed.connect(func():
		AudioManager.play_bgm("bgm_title", 0.5)
		_sound_panel.queue_free()
		_sound_panel = null
	)
	vb.add_child(close_btn)
