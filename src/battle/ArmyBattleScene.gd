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

var engine: ArmyEngine = ArmyEngine.new()
var _return_map: String = "fortress_great_hall"
var _selected_uid: String = ""
var _use_skill_next: bool = false
var _reachable: Array[Vector2i] = []
var _hovered_pos: Vector2i = Vector2i(-1, -1)
var _tile_buttons: Dictionary = {}       # Vector2i -> Button
var _headless: bool = false

var _grid_container: GridContainer
var _fx_layer: Control
var _info_lbl: Label
var _unit_lbl: Label
var _portrait_rect: TextureRect
var _log_lbl: RichTextLabel
var _skill_btn: Button
var _rally_btn: Button
var _end_btn: Button

var _preview_panel: PanelContainer
var _preview_title_lbl: Label
var _preview_terrain_lbl: Label
var _preview_combat_lbl: Label
var _preview_flank_lbl: Label


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	var ctx: Dictionary = SceneRouter.pending_context
	var war_id: String = str(ctx.get("war_id", "war_01"))
	_return_map = str(ctx.get("return_map", GameState.current_map))
	engine.start_war_battle(war_id)
	AudioManager.play_bgm(str(engine.war_data.get("bgm", "bgm_war_drums")), 0.35)
	_build_ui()
	_render_grid()
	_update_preview(Vector2i(0, 0))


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
	_skill_btn.pressed.connect(func() -> void:
		_use_skill_next = not _use_skill_next
		_skill_btn.text = "War Rune Attack: %s" % ("ON (+50%)" if _use_skill_next else "OFF")
		if _hovered_pos.x >= 0:
			_update_preview(_hovered_pos)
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

	# Tactical Tile & Attack Preview Box
	_preview_panel = PanelContainer.new()
	UITheme.style_panel(_preview_panel, UITheme.BORDER_GOLD)
	_preview_panel.custom_minimum_size = Vector2(335, 96)
	bhb.add_child(_preview_panel)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 3)
	_preview_panel.add_child(pvb)

	_preview_title_lbl = UITheme.make_label("TACTICAL PREVIEW", 14, UITheme.TEXT_GOLD)
	pvb.add_child(_preview_title_lbl)

	_preview_terrain_lbl = UITheme.make_label("Hover any tile for terrain & DEF %.", 12, UITheme.TEXT_CREAM)
	pvb.add_child(_preview_terrain_lbl)

	_preview_combat_lbl = UITheme.make_label("Select an ally & hover enemy for strike preview.", 12, Color(0.75, 0.88, 1.0, 1.0))
	_preview_combat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pvb.add_child(_preview_combat_lbl)

	_preview_flank_lbl = UITheme.make_label("★ FLANK BONUS +25%! ★", 13, Color(1.0, 0.86, 0.24, 1.0))
	_preview_flank_lbl.visible = false
	pvb.add_child(_preview_flank_lbl)

	# Floating callout VFX overlay above the grid
	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_layer)


func _render_grid() -> void:
	for c in _grid_container.get_children():
		c.queue_free()
	_tile_buttons.clear()

	_info_lbl.text = "%s  |  Turn %d  |  %s" % [engine.get_battle_title(), engine.turn_number, engine.get_objective_text()]
	_log_lbl.text = "\n".join(engine.battle_log.slice(max(0, engine.battle_log.size() - 4)))
	if engine.pending_cutins.size() > 0:
		var ci: Dictionary = engine.pending_cutins[-1]
		_portrait_rect.texture = DataRegistry.get_portrait_texture(str(ci["speaker"]))
		engine.pending_cutins.clear()

	var selected_unit: Dictionary = engine._find_unit(_selected_uid) if _selected_uid != "" else {}
	var cap: Vector2i = engine.get_capture_tile()
	var tile_sz: int = clampi(int(min(960.0 / float(engine.width), 485.0 / float(engine.height))), 34, 54)
	for y in range(engine.height):
		for x in range(engine.width):
			var pos: Vector2i = Vector2i(x, y)
			var t_name: String = engine.get_terrain_at(x, y)
			var t_info: Dictionary = engine.get_terrain_info(x, y)
			var u: Dictionary = engine.get_unit_at(x, y)
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(tile_sz, tile_sz)
			var bg_col: Color = TERRAIN_COLORS.get(t_name, Color(0.4, 0.5, 0.4))
			if pos in _reachable:
				bg_col = bg_col.lerp(Color(0.25, 0.65, 1.0), 0.45)
			var border_col: Color = Color(0.15, 0.15, 0.18)
			if pos == cap:
				border_col = Color(1.0, 0.85, 0.25)
				if u.is_empty():
					btn.text = "★"
			if not u.is_empty():
				if str(u["side"]) == "player":
					border_col = Color(1.0, 0.88, 0.35) if str(u["uid"]) == _selected_uid else Color(0.35, 0.72, 1.0)
					bg_col = Color(0.16, 0.36, 0.68) if not bool(u["acted"]) else Color(0.22, 0.28, 0.40)
				else:
					var can_flank_this: bool = not selected_unit.is_empty() and engine.is_flanking_attack(selected_unit, u)
					border_col = Color(1.0, 0.78, 0.22) if can_flank_this else (Color(1.0, 0.85, 0.35) if bool(u["is_commander"]) else Color(0.95, 0.30, 0.30))
					bg_col = Color(0.76, 0.24, 0.18) if can_flank_this else Color(0.66, 0.16, 0.22)
				var crown: String = "♛" if bool(u["is_commander"]) else ""
				btn.text = "%s%d" % [crown, int(u["hp"])]
				var badge_path: String = "res://assets/art/ui/war_unit_%s.png" % str(u.get("unit_type", "infantry"))
				if ResourceLoader.exists(badge_path):
					btn.icon = load(badge_path)
					btn.expand_icon = true
				btn.add_theme_font_size_override("font_size", 11)
				var flank_tip: String = ""
				if str(u["side"]) == "enemy" and not selected_unit.is_empty() and engine.is_flanking_attack(selected_unit, u):
					flank_tip = " | FLANK BONUS +25%!"
				btn.tooltip_text = "%s (%s) HP %d/%d ATK %d DEF %d MOV %d | %s (+%d%% DEF)%s" % [
					str(u["name"]), str(u["unit_type"]), int(u["hp"]), int(u["max_hp"]), int(u["atk"]), int(u["def"]), int(u["mov"]),
					str(t_info["label"]), int(t_info["def_bonus_pct"]), flank_tip
				]
			else:
				var mv_str: String = "Impassable" if bool(t_info["impassable"]) else ("Move %d" % int(t_info["move_cost"]))
				btn.tooltip_text = "%s (%d, %d) — DEF +%d%% | %s" % [str(t_info["label"]), x, y, int(t_info["def_bonus_pct"]), mv_str]
			btn.add_theme_stylebox_override("normal", UITheme.make_panel_style(bg_col, border_col, 3, 2))
			btn.add_theme_stylebox_override("hover", UITheme.make_panel_style(bg_col.lightened(0.15), Color(1, 0.9, 0.5), 3, 2))
			btn.pressed.connect(func() -> void: _on_tile_clicked(pos))
			btn.mouse_entered.connect(func() -> void: _on_tile_hovered(pos))
			btn.focus_entered.connect(func() -> void: _on_tile_hovered(pos))
			_grid_container.add_child(btn)
			_tile_buttons[pos] = btn


func _on_tile_hovered(pos: Vector2i) -> void:
	_hovered_pos = pos
	_update_preview(pos)


func _update_preview(pos: Vector2i) -> void:
	if _preview_title_lbl == null:
		return
	var t_info: Dictionary = engine.get_terrain_info(pos.x, pos.y)
	var t_label: String = str(t_info.get("label", "Plain"))
	var def_pct: int = int(t_info.get("def_bonus_pct", 0))
	var move_cost: int = int(t_info.get("move_cost", 1))
	var move_txt: String = "Impassable" if bool(t_info.get("impassable", false)) else ("Move Cost: %d" % move_cost)
	var cap: Vector2i = engine.get_capture_tile()
	var cap_tag: String = "  ★ OBJECTIVE" if pos == cap else ""

	_preview_title_lbl.text = "%s (%d, %d)%s" % [t_label.to_upper(), pos.x, pos.y, cap_tag]
	_preview_terrain_lbl.text = "DEF Bonus: +%d%%   •   %s" % [def_pct, move_txt]
	_preview_flank_lbl.visible = false

	var hovered_u: Dictionary = engine.get_unit_at(pos.x, pos.y)
	if hovered_u.is_empty():
		if _selected_uid != "":
			_preview_combat_lbl.text = "Reachable tile — click to advance." if pos in _reachable else "Hover an enemy unit to preview attack."
		else:
			_preview_combat_lbl.text = "No unit on tile."
		return

	if str(hovered_u["side"]) == "enemy" and _selected_uid != "":
		var prev: Dictionary = engine.preview_attack(_selected_uid, str(hovered_u["uid"]), _use_skill_next)
		var in_rng: bool = bool(prev.get("in_range", false))
		var flanked: bool = bool(prev.get("flanked", false))
		var est_dmg: int = int(prev.get("dmg_to_def", 0))
		var est_ctr: int = int(prev.get("dmg_to_atk", 0))
		var range_tag: String = "IN RANGE" if in_rng else "OUT OF RANGE"
		_preview_title_lbl.text = "TARGET: %s (%s)" % [str(hovered_u["name"]), str(hovered_u["unit_type"]).capitalize()]
		_preview_combat_lbl.text = "[%s] Est. %d DMG / %d Counter  (HP %d/%d)" % [
			range_tag, est_dmg, est_ctr, int(hovered_u["hp"]), int(hovered_u["max_hp"])
		]
		if flanked:
			_preview_flank_lbl.text = "★ FLANK BONUS +25%! ★" if in_rng else "FLANK BONUS +25%! (Move in range)"
			_preview_flank_lbl.visible = true
	else:
		var side_lbl: String = "Ally" if str(hovered_u["side"]) == "player" else "Enemy"
		_preview_combat_lbl.text = "%s: %s (%s) HP %d/%d | ATK %d DEF %d" % [
			side_lbl, str(hovered_u["name"]), str(hovered_u["unit_type"]).capitalize(),
			int(hovered_u["hp"]), int(hovered_u["max_hp"]), int(hovered_u["atk"]), int(hovered_u["def"])
		]


func _spawn_grid_popup(tile_pos: Vector2i, text: String, col: Color, font_size: int = 19, y_offset: float = 0.0) -> void:
	if _fx_layer == null:
		return
	var world_center: Vector2 = Vector2(640.0, 320.0)
	if _tile_buttons.has(tile_pos):
		var btn: Button = _tile_buttons[tile_pos]
		if is_instance_valid(btn):
			world_center = btn.get_global_rect().get_center()
	elif _grid_container != null and is_instance_valid(_grid_container):
		world_center = _grid_container.get_global_rect().get_center()

	var lbl: Label = UITheme.make_label(text, font_size, col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.06, 0.98))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	lbl.size = Vector2(180.0, 32.0)
	var start_pos: Vector2 = world_center - Vector2(90.0, 26.0 - y_offset)
	lbl.position = start_pos
	lbl.pivot_offset = Vector2(90.0, 16.0)
	_fx_layer.add_child(lbl)

	if _headless:
		lbl.queue_free()
		return

	var tw: Tween = create_tween()
	lbl.scale = Vector2(1.35, 1.35)
	tw.tween_property(lbl, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", start_pos.y - 44.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.60)
	tw.chain().tween_callback(lbl.queue_free)


func _on_tile_clicked(pos: Vector2i) -> void:
	if engine.outcome != "ongoing":
		return
	_hovered_pos = pos
	var clicked_u: Dictionary = engine.get_unit_at(pos.x, pos.y)
	if not clicked_u.is_empty() and str(clicked_u["side"]) == "player" and not bool(clicked_u["acted"]):
		AudioManager.play_sfx("sfx_cursor")
		_selected_uid = str(clicked_u["uid"])
		_reachable = engine.get_reachable_tiles(clicked_u)
		_unit_lbl.text = "Selected: %s (%s) — HP %d/%d | ATK %d DEF %d | War Rune: %s (%d uses)" % [
			str(clicked_u["name"]), str(clicked_u["unit_type"]), int(clicked_u["hp"]), int(clicked_u["max_hp"]),
			int(clicked_u["atk"]), int(clicked_u["def"]), str(clicked_u["skill"]).replace("_", " ").capitalize(), int(clicked_u["skill_uses"])
		]
		if str(clicked_u.get("commander_id", "")) != "":
			_portrait_rect.texture = DataRegistry.get_portrait_texture(str(clicked_u["commander_id"]))
		_render_grid()
		_update_preview(pos)
		return

	if _selected_uid != "":
		if not clicked_u.is_empty() and str(clicked_u["side"]) == "enemy":
			var res: Dictionary = engine.attack_unit(_selected_uid, str(clicked_u["uid"]), _use_skill_next)
			if bool(res.get("ok", false)):
				AudioManager.play_sfx("sfx_cavalry_charge" if _use_skill_next else "sfx_sword_slash")
				var was_flanked: bool = bool(res.get("flanked", false))
				var dealt_dmg: int = int(res.get("dmg_to_def", 0))
				_use_skill_next = false
				_skill_btn.text = "War Rune Attack: OFF"
				_selected_uid = ""
				_reachable.clear()
				_check_end()
				_render_grid()
				if was_flanked:
					_spawn_grid_popup(pos, "FLANK! +25%", Color(1.0, 0.86, 0.22, 1.0), 21, -18.0)
				_spawn_grid_popup(pos, "-%d" % dealt_dmg, Color(1.0, 0.96, 0.90, 1.0), 18, 4.0)
				_update_preview(pos)
				return
		elif pos in _reachable:
			if engine.move_unit(_selected_uid, pos):
				AudioManager.play_sfx("sfx_unit_march")
				_reachable = engine.get_reachable_tiles(engine._find_unit(_selected_uid))
				_check_end()
				_render_grid()
				_update_preview(pos)
				return

	_update_preview(pos)


func _on_support_rune() -> void:
	if _selected_uid == "" or engine.outcome != "ongoing":
		return
	var res: Dictionary = engine.activate_support_war_rune(_selected_uid)
	if bool(res.get("ok", false)):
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
	var ai_events: Array[Dictionary] = engine.end_player_turn()
	_check_end()
	_render_grid()
	for ev in ai_events:
		if bool(ev.get("flanked", false)):
			var tpos: Vector2i = ev.get("target_pos", Vector2i(-1, -1))
			if tpos.x >= 0:
				_spawn_grid_popup(tpos, "FLANK! +25%", Color(1.0, 0.56, 0.22, 1.0), 20, -16.0)
	if _hovered_pos.x >= 0:
		_update_preview(_hovered_pos)


func _check_end() -> void:
	if engine.outcome == "victory":
		AudioManager.play_bgm("bgm_victory", 0.25)
		_end_btn.text = "CAMPAIGN VICTORY! Continue →"
	elif engine.outcome == "defeat":
		AudioManager.play_bgm("bgm_gameover", 0.25)
		_end_btn.text = "Retreat & Regroup →"
