extends Control
## Interactive Tactical Grid Army War Battle Scene with Capture Tiles, Commander Cut-Ins, War Runes & Painted Portraits.

const TERRAIN_COLORS := {
	"plain": Color(0.38, 0.56, 0.30),
	"forest": Color(0.18, 0.40, 0.22),
	"hill": Color(0.56, 0.46, 0.32),
	"bridge": Color(0.64, 0.46, 0.26),
	"fort": Color(0.72, 0.68, 0.60),
	"river": Color(0.16, 0.42, 0.68),
	"mountain": Color(0.36, 0.34, 0.38),
	"wall": Color(0.28, 0.26, 0.32),
}

var engine := ArmyEngine.new()
var _return_map: String = "fortress_great_hall"
var _selected_uid: String = ""
var _use_skill_next: bool = false
var _reachable: Array[Vector2i] = []

var _grid_container: GridContainer
var _info_lbl: Label
var _unit_lbl: Label
var _portrait_rect: TextureRect
var _log_lbl: RichTextLabel
var _skill_btn: Button
var _rally_btn: Button
var _end_btn: Button


func _ready() -> void:
	var ctx := SceneRouter.pending_context
	var war_id := str(ctx.get("war_id", "war_01"))
	_return_map = str(ctx.get("return_map", GameState.current_map))
	engine.start_war_battle(war_id)
	AudioManager.play_bgm(str(engine.war_data.get("bgm", "bgm_war_drums")), 0.35)
	_build_ui()
	_render_grid()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color(0.07, 0.07, 0.11, 1.0)
	add_child(bg)

	var main_vb := VBoxContainer.new()
	main_vb.set_anchors_preset(PRESET_FULL_RECT)
	main_vb.offset_left = 18
	main_vb.offset_right = -18
	main_vb.offset_top = 12
	main_vb.offset_bottom = -12
	main_vb.add_theme_constant_override("separation", 8)
	add_child(main_vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	main_vb.add_child(top_hb)
	_info_lbl = UITheme.make_label("", 19, UITheme.TEXT_GOLD)
	_info_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	top_hb.add_child(_info_lbl)

	_skill_btn = Button.new()
	_skill_btn.text = "War Rune Attack: OFF"
	UITheme.style_button(_skill_btn)
	_skill_btn.pressed.connect(func():
		_use_skill_next = not _use_skill_next
		_skill_btn.text = "War Rune Attack: %s" % ("ON (+50%)" if _use_skill_next else "OFF")
	)
	top_hb.add_child(_skill_btn)

	_rally_btn = Button.new()
	_rally_btn.text = "Cast Army Rally / Heal"
	UITheme.style_button(_rally_btn)
	_rally_btn.pressed.connect(_on_support_rune)
	top_hb.add_child(_rally_btn)

	_end_btn = Button.new()
	_end_btn.text = "End Turn →"
	UITheme.style_button(_end_btn, UITheme.BORDER_CRIMSON)
	_end_btn.pressed.connect(_on_end_turn)
	top_hb.add_child(_end_btn)

	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	main_vb.add_child(center)
	_grid_container = GridContainer.new()
	_grid_container.columns = engine.width
	_grid_container.add_theme_constant_override("h_separation", 2)
	_grid_container.add_theme_constant_override("v_separation", 2)
	center.add_child(_grid_container)

	var bot_panel := PanelContainer.new()
	UITheme.style_panel(bot_panel)
	bot_panel.custom_minimum_size = Vector2(0, 118)
	main_vb.add_child(bot_panel)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 14)
	bot_panel.add_child(bhb)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(92, 92)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait_rect.texture = DataRegistry.get_portrait_texture("elena")
	bhb.add_child(_portrait_rect)

	var bvb := VBoxContainer.new()
	bvb.size_flags_horizontal = SIZE_EXPAND_FILL
	bhb.add_child(bvb)
	_unit_lbl = UITheme.make_label("Select a blue allied unit to move or strike.", 15, UITheme.TEXT_GOLD)
	bvb.add_child(_unit_lbl)
	_log_lbl = RichTextLabel.new()
	_log_lbl.size_flags_vertical = SIZE_EXPAND_FILL
	_log_lbl.add_theme_font_size_override("normal_font_size", 14)
	_log_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	bvb.add_child(_log_lbl)


func _render_grid() -> void:
	for c in _grid_container.get_children():
		c.queue_free()

	_info_lbl.text = "%s  |  Turn %d  |  %s" % [engine.get_battle_title(), engine.turn_number, engine.get_objective_text()]
	_log_lbl.text = "\n".join(engine.battle_log.slice(max(0, engine.battle_log.size() - 4)))
	if engine.pending_cutins.size() > 0:
		var ci: Dictionary = engine.pending_cutins[-1]
		_portrait_rect.texture = DataRegistry.get_portrait_texture(str(ci["speaker"]))
		engine.pending_cutins.clear()

	var cap := engine.get_capture_tile()
	var tile_sz := clampi(int(min(960.0 / float(engine.width), 485.0 / float(engine.height))), 34, 54)
	for y in range(engine.height):
		for x in range(engine.width):
			var pos := Vector2i(x, y)
			var t_name := engine.get_terrain_at(x, y)
			var u := engine.get_unit_at(x, y)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(tile_sz, tile_sz)
			var bg_col: Color = TERRAIN_COLORS.get(t_name, Color(0.4, 0.5, 0.4))
			if pos in _reachable:
				bg_col = bg_col.lerp(Color(0.25, 0.65, 1.0), 0.45)
			var border_col := Color(0.15, 0.15, 0.18)
			if pos == cap:
				border_col = Color(1.0, 0.85, 0.25)
				if u.is_empty():
					btn.text = "★"
			if not u.is_empty():
				if u["side"] == "player":
					border_col = Color(1.0, 0.88, 0.35) if u["uid"] == _selected_uid else Color(0.35, 0.72, 1.0)
					bg_col = Color(0.16, 0.36, 0.68) if not u["acted"] else Color(0.22, 0.28, 0.40)
				else:
					border_col = Color(1.0, 0.85, 0.35) if u["is_commander"] else Color(0.95, 0.30, 0.30)
					bg_col = Color(0.66, 0.16, 0.22)
				var crown := "♛" if u["is_commander"] else ""
				btn.text = "%s%d" % [crown, int(u["hp"])]
				var badge_path := "res://assets/art/ui/war_unit_%s.png" % str(u.get("unit_type", "infantry"))
				if ResourceLoader.exists(badge_path):
					btn.icon = load(badge_path)
					btn.expand_icon = true
				btn.add_theme_font_size_override("font_size", 11)
				btn.tooltip_text = "%s (%s) HP %d/%d ATK %d DEF %d MOV %d War Rune: %s" % [
					u["name"], u["unit_type"], u["hp"], u["max_hp"], u["atk"], u["def"], u["mov"], u["skill"]
				]
			btn.add_theme_stylebox_override("normal", UITheme.make_panel_style(bg_col, border_col, 3, 2))
			btn.add_theme_stylebox_override("hover", UITheme.make_panel_style(bg_col.lightened(0.15), Color(1, 0.9, 0.5), 3, 2))
			btn.pressed.connect(func(): _on_tile_clicked(pos))
			_grid_container.add_child(btn)


func _on_tile_clicked(pos: Vector2i) -> void:
	if engine.outcome != "ongoing":
		return
	var clicked_u := engine.get_unit_at(pos.x, pos.y)
	if not clicked_u.is_empty() and clicked_u["side"] == "player" and not clicked_u["acted"]:
		AudioManager.play_sfx("sfx_cursor")
		_selected_uid = clicked_u["uid"]
		_reachable = engine.get_reachable_tiles(clicked_u)
		_unit_lbl.text = "Selected: %s (%s) — HP %d/%d | ATK %d DEF %d | War Rune: %s (%d uses)" % [
			clicked_u["name"], clicked_u["unit_type"], clicked_u["hp"], clicked_u["max_hp"],
			clicked_u["atk"], clicked_u["def"], str(clicked_u["skill"]).replace("_", " ").capitalize(), int(clicked_u["skill_uses"])
		]
		if str(clicked_u.get("commander_id", "")) != "":
			_portrait_rect.texture = DataRegistry.get_portrait_texture(str(clicked_u["commander_id"]))
		_render_grid()
		return

	if _selected_uid != "":
		if not clicked_u.is_empty() and clicked_u["side"] == "enemy":
			var res := engine.attack_unit(_selected_uid, clicked_u["uid"], _use_skill_next)
			if res.get("ok", false):
				AudioManager.play_sfx("sfx_cavalry_charge" if _use_skill_next else "sfx_sword_slash")
				_use_skill_next = false
				_skill_btn.text = "War Rune Attack: OFF"
				_selected_uid = ""
				_reachable.clear()
				_check_end()
				_render_grid()
				return
		elif pos in _reachable:
			if engine.move_unit(_selected_uid, pos):
				AudioManager.play_sfx("sfx_unit_march")
				_reachable = engine.get_reachable_tiles(engine._find_unit(_selected_uid))
				_check_end()
				_render_grid()
				return


func _on_support_rune() -> void:
	if _selected_uid == "" or engine.outcome != "ongoing":
		return
	var res := engine.activate_support_war_rune(_selected_uid)
	if res.get("ok", false):
		AudioManager.play_sfx("sfx_war_horn")
		_selected_uid = ""
		_reachable.clear()
		_render_grid()


func _on_end_turn() -> void:
	if engine.outcome != "ongoing":
		SceneRouter.goto_map(_return_map, "return")
		return
	AudioManager.play_sfx("sfx_war_horn")
	_selected_uid = ""
	_reachable.clear()
	engine.end_player_turn()
	_check_end()
	_render_grid()


func _check_end() -> void:
	if engine.outcome == "victory":
		AudioManager.play_bgm("bgm_victory", 0.25)
		_end_btn.text = "CAMPAIGN VICTORY! Continue →"
	elif engine.outcome == "defeat":
		AudioManager.play_bgm("bgm_gameover", 0.25)
		_end_btn.text = "Retreat & Regroup →"
