extends Control
## Interactive Tactical Grid Army War Battle Scene (8 Major Campaigns of The Ashen Banner!).

const TERRAIN_COLORS := {
	"plain": Color(0.42, 0.58, 0.34),
	"forest": Color(0.20, 0.42, 0.24),
	"hill": Color(0.56, 0.48, 0.34),
	"bridge": Color(0.62, 0.46, 0.28),
	"fort": Color(0.68, 0.66, 0.62),
	"river": Color(0.18, 0.44, 0.68),
	"mountain": Color(0.38, 0.36, 0.38),
	"wall": Color(0.30, 0.28, 0.32),
}

var engine := ArmyEngine.new()
var _return_map: String = "fortress_great_hall"
var _selected_uid: String = ""
var _use_skill_next: bool = false
var _reachable: Array[Vector2i] = []

var _grid_container: GridContainer
var _info_lbl: Label
var _log_lbl: RichTextLabel
var _skill_btn: Button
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
	bg.color = Color(0.08, 0.08, 0.11, 1.0)
	add_child(bg)

	var main_vb := VBoxContainer.new()
	main_vb.set_anchors_preset(PRESET_FULL_RECT)
	main_vb.offset_left = 18
	main_vb.offset_right = -18
	main_vb.offset_top = 12
	main_vb.offset_bottom = -12
	main_vb.add_theme_constant_override("separation", 10)
	add_child(main_vb)

	# Header
	var top_hb := HBoxContainer.new()
	main_vb.add_child(top_hb)
	_info_lbl = UITheme.make_label("", 20, UITheme.TEXT_GOLD)
	_info_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	top_hb.add_child(_info_lbl)

	_skill_btn = Button.new()
	_skill_btn.text = "Toggle Commander War Skill: OFF"
	UITheme.style_button(_skill_btn)
	_skill_btn.pressed.connect(func():
		_use_skill_next = not _use_skill_next
		_skill_btn.text = "Toggle Commander War Skill: %s" % ("ON (+45%)" if _use_skill_next else "OFF")
	)
	top_hb.add_child(_skill_btn)

	_end_btn = Button.new()
	_end_btn.text = "End Turn →"
	UITheme.style_button(_end_btn, UITheme.BORDER_CRIMSON)
	_end_btn.pressed.connect(_on_end_turn)
	top_hb.add_child(_end_btn)

	# Center Map Grid
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	main_vb.add_child(center)
	_grid_container = GridContainer.new()
	_grid_container.columns = engine.width
	_grid_container.add_theme_constant_override("h_separation", 2)
	_grid_container.add_theme_constant_override("v_separation", 2)
	center.add_child(_grid_container)

	# Bottom War Log
	var log_panel := PanelContainer.new()
	UITheme.style_panel(log_panel)
	log_panel.custom_minimum_size = Vector2(0, 108)
	main_vb.add_child(log_panel)
	_log_lbl = RichTextLabel.new()
	_log_lbl.add_theme_font_size_override("normal_font_size", 15)
	_log_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	log_panel.add_child(_log_lbl)


func _render_grid() -> void:
	for c in _grid_container.get_children():
		c.queue_free()

	_info_lbl.text = "%s  |  Turn %d  |  Objective: %s" % [
		engine.war_data.get("title", engine.war_id), engine.turn_number, engine.war_data.get("objective", "Defeat Enemy Commander")
	]
	_log_lbl.text = "\n".join(engine.battle_log.slice(max(0, engine.battle_log.size() - 4)))

	var tile_sz := clampi(int(min(920.0 / float(engine.width), 500.0 / float(engine.height))), 36, 58)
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
			if not u.is_empty():
				if u["side"] == "player":
					border_col = Color(1.0, 0.85, 0.35) if u["uid"] == _selected_uid else Color(0.35, 0.72, 1.0)
					bg_col = Color(0.16, 0.34, 0.66) if not u["acted"] else Color(0.22, 0.28, 0.40)
				else:
					border_col = Color(0.95, 0.30, 0.30)
					bg_col = Color(0.62, 0.16, 0.20)
				btn.text = "%s\n%d" % [u["name"].left(4), int(u["hp"])]
				btn.add_theme_font_size_override("font_size", 11)
				btn.tooltip_text = "%s (%s) HP %d/%d ATK %d DEF %d Skill: %s" % [u["name"], u["unit_type"], u["hp"], u["max_hp"], u["atk"], u["def"], u["skill"]]
			else:
				btn.tooltip_text = "%s (DEF +%d)" % [t_name.capitalize(), int(ArmyEngine.TERRAIN_DATA.get(t_name, {}).get("def_bonus", 0))]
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
		_render_grid()
		return

	if _selected_uid != "":
		if not clicked_u.is_empty() and clicked_u["side"] == "enemy":
			var res := engine.attack_unit(_selected_uid, clicked_u["uid"], _use_skill_next)
			if res.get("ok", false):
				AudioManager.play_sfx("sfx_cavalry_charge" if _use_skill_next else "sfx_sword_slash")
				_use_skill_next = false
				_skill_btn.text = "Toggle Commander War Skill: OFF"
				_selected_uid = ""
				_reachable.clear()
				_check_end()
				_render_grid()
				return
		elif pos in _reachable:
			if engine.move_unit(_selected_uid, pos):
				AudioManager.play_sfx("sfx_unit_march")
				_reachable = engine.get_reachable_tiles(engine._find_unit(_selected_uid))
				_render_grid()
				return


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
