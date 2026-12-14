extends Control
## Interactive Tactical Grid Army War Battle Scene with Capture Tiles, Commander Cut-Ins, War Runes & Painted Portraits.

const TERRAIN_COLORS: Dictionary = {
	"plain": Color(0.36, 0.52, 0.28),
	"forest": Color(0.16, 0.36, 0.20),
	"hill": Color(0.54, 0.44, 0.30),
	"bridge": Color(0.62, 0.44, 0.24),
	"fort": Color(0.60, 0.56, 0.48),
	"river": Color(0.14, 0.38, 0.64),
	"mountain": Color(0.34, 0.32, 0.38),
	"wall": Color(0.26, 0.24, 0.30),
}

const TERRAIN_BORDER_COLORS: Dictionary = {
	"plain": Color(0.25, 0.38, 0.20),
	"forest": Color(0.22, 0.62, 0.32),
	"hill": Color(0.76, 0.62, 0.40),
	"bridge": Color(0.86, 0.66, 0.36),
	"fort": Color(0.88, 0.82, 0.64),
	"river": Color(0.32, 0.68, 0.92),
	"mountain": Color(0.56, 0.54, 0.62),
	"wall": Color(0.46, 0.44, 0.52),
}

const TERRAIN_GLYPHS: Dictionary = {
	"plain": "",
	"forest": "♣",
	"hill": "▲",
	"bridge": "═",
	"fort": "♜",
	"river": "≈",
	"mountain": "△",
	"wall": "▪",
}

const TERRAIN_GLYPH_COLORS: Dictionary = {
	"plain": Color(0.84, 0.92, 0.78, 0.75),
	"forest": Color(0.72, 0.98, 0.74, 0.94),
	"hill": Color(0.98, 0.90, 0.68, 0.94),
	"bridge": Color(1.0, 0.92, 0.68, 0.94),
	"fort": Color(1.0, 0.96, 0.82, 0.98),
	"river": Color(0.76, 0.94, 1.0, 0.92),
	"mountain": Color(0.88, 0.88, 0.94, 0.92),
	"wall": Color(0.76, 0.74, 0.82, 0.86),
}


class TerrainTileArt extends Control:
	var terrain_type: String = "plain"
	var has_unit: bool = false
	var is_capture: bool = false
	var is_reachable: bool = false
	var is_cursor: bool = false

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 8.0 or h < 8.0:
			return
		var inset: float = 2.0
		var motif_alpha: float = 0.14 if has_unit else 0.34

		# Subtle carved tabletop inner bevel (top-left light catch + bottom-right depth shade)
		var hi_col: Color = Color(1.0, 0.98, 0.92, 0.16 if not has_unit else 0.12)
		var lo_col: Color = Color(0.02, 0.02, 0.04, 0.26)
		draw_line(Vector2(inset, inset + 0.5), Vector2(w - inset, inset + 0.5), hi_col, 1.2)
		draw_line(Vector2(inset + 0.5, inset), Vector2(inset + 0.5, h - inset), hi_col, 1.2)
		draw_line(Vector2(inset, h - inset - 0.5), Vector2(w - inset, h - inset - 0.5), lo_col, 1.4)
		draw_line(Vector2(w - inset - 0.5, inset), Vector2(w - inset - 0.5, h - inset), lo_col, 1.4)

		match terrain_type:
			"forest":
				var c_dark: Color = Color(0.06, 0.22, 0.10, motif_alpha * 1.15)
				var c_light: Color = Color(0.36, 0.76, 0.42, motif_alpha * 0.95)
				draw_circle(Vector2(w * 0.22, h * 0.24), w * 0.13, c_dark)
				draw_circle(Vector2(w * 0.78, h * 0.24), w * 0.12, c_dark)
				draw_circle(Vector2(w * 0.20, h * 0.76), w * 0.12, c_light)
				draw_circle(Vector2(w * 0.80, h * 0.74), w * 0.13, c_light)
			"hill":
				var ridge_col: Color = Color(0.92, 0.80, 0.56, motif_alpha)
				var shade_col: Color = Color(0.28, 0.20, 0.10, motif_alpha)
				draw_arc(Vector2(w * 0.5, h * 0.92), w * 0.42, PI * 1.15, PI * 1.85, 12, ridge_col, 1.5)
				draw_arc(Vector2(w * 0.5, h * 0.96), w * 0.28, PI * 1.15, PI * 1.85, 10, shade_col, 1.3)
			"fort":
				var stone_hi: Color = Color(0.98, 0.92, 0.76, motif_alpha * 1.25)
				var merlon: float = maxf(3.0, w * 0.11)
				draw_rect(Rect2(inset + 1.0, inset + 1.0, merlon, merlon), stone_hi, true)
				draw_rect(Rect2(w - inset - merlon - 1.0, inset + 1.0, merlon, merlon), stone_hi, true)
				draw_rect(Rect2(inset + 1.0, h - inset - merlon - 1.0, merlon, merlon), stone_hi, true)
				draw_rect(Rect2(w - inset - merlon - 1.0, h - inset - merlon - 1.0, merlon, merlon), stone_hi, true)
				draw_rect(Rect2(inset + 3.0, inset + 3.0, w - (inset + 3.0) * 2.0, h - (inset + 3.0) * 2.0), Color(0.95, 0.86, 0.62, motif_alpha * 0.85), false, 1.0)
			"bridge":
				var rail_col: Color = Color(0.32, 0.18, 0.08, motif_alpha * 1.45)
				var plank_col: Color = Color(0.94, 0.78, 0.50, motif_alpha * 0.95)
				draw_line(Vector2(inset + 2.0, inset + 3.0), Vector2(w - inset - 2.0, inset + 3.0), rail_col, 2.0)
				draw_line(Vector2(inset + 2.0, h - inset - 3.0), Vector2(w - inset - 2.0, h - inset - 3.0), rail_col, 2.0)
				for idx in range(1, 4):
					var px: float = w * (float(idx) * 0.25)
					draw_line(Vector2(px, inset + 5.0), Vector2(px, h - inset - 5.0), plank_col, 1.0)
			"river":
				var wave_col: Color = Color(0.68, 0.92, 1.0, motif_alpha * 1.05)
				draw_line(Vector2(w * 0.16, h * 0.28), Vector2(w * 0.44, h * 0.28), wave_col, 1.3)
				draw_line(Vector2(w * 0.54, h * 0.52), Vector2(w * 0.84, h * 0.52), wave_col, 1.3)
				draw_line(Vector2(w * 0.22, h * 0.76), Vector2(w * 0.56, h * 0.76), wave_col, 1.3)
			"mountain":
				var peak_col: Color = Color(0.84, 0.86, 0.94, motif_alpha * 1.1)
				var peak_pts: PackedVector2Array = PackedVector2Array([
					Vector2(w * 0.14, h * 0.80),
					Vector2(w * 0.38, h * 0.30),
					Vector2(w * 0.56, h * 0.64),
					Vector2(w * 0.72, h * 0.36),
					Vector2(w * 0.88, h * 0.80),
				])
				draw_polyline(peak_pts, peak_col, 1.5)
			"wall":
				var mortar_col: Color = Color(0.10, 0.09, 0.14, motif_alpha * 1.35)
				draw_line(Vector2(inset + 1.0, h * 0.34), Vector2(w - inset - 1.0, h * 0.34), mortar_col, 1.2)
				draw_line(Vector2(inset + 1.0, h * 0.67), Vector2(w - inset - 1.0, h * 0.67), mortar_col, 1.2)
				draw_line(Vector2(w * 0.50, inset + 1.0), Vector2(w * 0.50, h * 0.34), mortar_col, 1.2)
				draw_line(Vector2(w * 0.30, h * 0.34), Vector2(w * 0.30, h * 0.67), mortar_col, 1.2)
				draw_line(Vector2(w * 0.70, h * 0.34), Vector2(w * 0.70, h * 0.67), mortar_col, 1.2)
			_:
				var tuft_col: Color = Color(0.68, 0.84, 0.52, motif_alpha * 0.70)
				draw_line(Vector2(w * 0.22, h * 0.76), Vector2(w * 0.26, h * 0.68), tuft_col, 1.1)
				draw_line(Vector2(w * 0.74, h * 0.28), Vector2(w * 0.78, h * 0.20), tuft_col, 1.1)

		if is_capture:
			var gold_col: Color = Color(1.0, 0.88, 0.30, 0.85)
			var corner_len: float = maxf(5.0, w * 0.18)
			draw_line(Vector2(inset + 1.0, inset + 1.0), Vector2(inset + 1.0 + corner_len, inset + 1.0), gold_col, 2.0)
			draw_line(Vector2(inset + 1.0, inset + 1.0), Vector2(inset + 1.0, inset + 1.0 + corner_len), gold_col, 2.0)
			draw_line(Vector2(w - inset - 1.0, inset + 1.0), Vector2(w - inset - 1.0 - corner_len, inset + 1.0), gold_col, 2.0)
			draw_line(Vector2(w - inset - 1.0, inset + 1.0), Vector2(w - inset - 1.0, inset + 1.0 + corner_len), gold_col, 2.0)
			draw_line(Vector2(inset + 1.0, h - inset - 1.0), Vector2(inset + 1.0 + corner_len, h - inset - 1.0), gold_col, 2.0)
			draw_line(Vector2(inset + 1.0, h - inset - 1.0), Vector2(inset + 1.0, h - inset - 1.0 - corner_len), gold_col, 2.0)
			draw_line(Vector2(w - inset - 1.0, h - inset - 1.0), Vector2(w - inset - 1.0 - corner_len, h - inset - 1.0), gold_col, 2.0)
			draw_line(Vector2(w - inset - 1.0, h - inset - 1.0), Vector2(w - inset - 1.0, h - inset - 1.0 - corner_len), gold_col, 2.0)
		elif is_reachable and not has_unit:
			draw_rect(Rect2(inset + 1.0, inset + 1.0, w - (inset + 1.0) * 2.0, h - (inset + 1.0) * 2.0), Color(0.56, 0.88, 1.0, 0.58), false, 1.5)

		if is_cursor:
			draw_rect(Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0), Color(1.0, 0.90, 0.36, 0.18), true)
			draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(1.0, 0.94, 0.44, 0.96), false, 2.2)
			var cl: float = maxf(7.0, w * 0.24)
			var cr_col: Color = Color(1.0, 0.99, 0.78, 1.0)
			draw_line(Vector2(1.5, 1.5), Vector2(1.5 + cl, 1.5), cr_col, 3.0)
			draw_line(Vector2(1.5, 1.5), Vector2(1.5, 1.5 + cl), cr_col, 3.0)
			draw_line(Vector2(w - 1.5, 1.5), Vector2(w - 1.5 - cl, 1.5), cr_col, 3.0)
			draw_line(Vector2(w - 1.5, 1.5), Vector2(w - 1.5, 1.5 + cl), cr_col, 3.0)
			draw_line(Vector2(1.5, h - 1.5), Vector2(1.5 + cl, h - 1.5), cr_col, 3.0)
			draw_line(Vector2(1.5, h - 1.5), Vector2(1.5, h - 1.5 - cl), cr_col, 3.0)
			draw_line(Vector2(w - 1.5, h - 1.5), Vector2(w - 1.5 - cl, h - 1.5), cr_col, 3.0)
			draw_line(Vector2(w - 1.5, h - 1.5), Vector2(w - 1.5, h - 1.5 - cl), cr_col, 3.0)

var engine: ArmyEngine = ArmyEngine.new()
var _initial_ctx: Dictionary = {}
var _return_map: String = "fortress_great_hall"
var _advance_chapter: bool = false
var _sand_table_replay: bool = false
var _selected_uid: String = ""
var _use_skill_next: bool = false
var _reachable: Array[Vector2i] = []
var _hovered_pos: Vector2i = Vector2i(-1, -1)
var _cursor_pos: Vector2i = Vector2i(0, 0)
var _tile_buttons: Dictionary = {}       # Vector2i -> Button
var _tile_arts: Dictionary = {}          # Vector2i -> TerrainTileArt
var _pending_move_undo: Dictionary = {}  # {uid, from_x, from_y}
var _headless: bool = false
var _turn_busy: bool = false
var _end_triggered: bool = false
var _ui_ready: bool = false
var _last_grid_tile_sz: int = 0

var _grid_container: GridContainer
var _discard_bin: Node = null
var _fx_layer: Control
var _info_lbl: Label
var _unit_lbl: Label
var _portrait_rect: TextureRect
var _log_lbl: RichTextLabel
var _undo_btn: Button
var _wait_btn: Button
var _skill_btn: Button
var _rally_btn: Button
var _end_btn: Button

var _preview_panel: PanelContainer
var _preview_title_lbl: Label
var _preview_terrain_lbl: Label
var _preview_combat_lbl: Label
var _preview_flank_lbl: Label

var _briefing_overlay: Control = null
var _briefing_card: PanelContainer = null
var _briefing_begin_btn: Button = null
var _briefing_active: bool = false
var _briefing_tween: Tween = null


static func format_terrain_tactical_summary(terrain: String) -> String:
	var raw: String = terrain.strip_edges().to_lower()
	var key: String = raw
	match raw:
		"plains":
			key = "plain"
		"hills":
			key = "hill"
		"fortress":
			key = "fort"
		"water":
			key = "river"
	var td_v: Variant = ArmyEngine.TERRAIN_DATA.get(key, {})
	var td: Dictionary = td_v as Dictionary if typeof(td_v) == TYPE_DICTIONARY else {}
	if td.is_empty():
		var fallback_label: String = raw.capitalize() if raw != "" else "Plains"
		return "%s (+0%% DEF)" % fallback_label
	var def_bonus: int = int(td.get("def_bonus", 0))
	var def_pct: int = def_bonus * 5
	var move_cost: int = int(td.get("move_cost", 1))
	var display_name: String = key.capitalize()
	if key == "plain":
		display_name = "Plains"
	elif key == "fort":
		display_name = "Fortress"
	if key == "bridge":
		return "%s (+%d%% DEF · Chokepoint)" % [display_name, def_pct]
	if move_cost >= 99:
		return "%s (+%d%% DEF · Impassable)" % [display_name, def_pct]
	return "%s (+%d%% DEF)" % [display_name, def_pct]


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	var ctx: Dictionary = SceneRouter.pending_context
	_initial_ctx = ctx.duplicate(true)
	var war_id: String = str(ctx.get("war_id", "war_01"))
	_return_map = str(ctx.get("return_map", GameState.current_map))
	_advance_chapter = bool(ctx.get("advance_chapter", false))
	_sand_table_replay = bool(ctx.get("sand_table_replay", false)) or bool(ctx.get("is_replay", false))
	if not _sand_table_replay and str(ctx.get("scene_id", "")) != "" and war_id != "":
		GameState.flags.erase("flag_" + war_id + "_completed")
		GameState.flags.erase("flag_" + war_id + "_won")
	engine.start_war_battle(war_id, _sand_table_replay)
	for u in engine.units:
		u["moved"] = false
	_pending_move_undo.clear()
	AudioManager.play_bgm(str(engine.war_data.get("bgm", "bgm_war_drums")), 0.35)
	_build_ui()
	_update_undo_button()
	_update_action_buttons()
	_render_grid()
	_snap_cursor_to_first_ready_ally()
	_ui_ready = true
	if not resized.is_connected(_on_army_resized):
		resized.connect(_on_army_resized)
	if _headless:
		dismiss_briefing()
	else:
		show_briefing()


func _exit_tree() -> void:
	if _briefing_tween != null and _briefing_tween.is_valid():
		_briefing_tween.kill()
	_briefing_tween = null
	_tile_buttons.clear()
	_tile_arts.clear()


func _is_confirm_action(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		return true
	if InputMap.has_action("confirm") and event.is_action_pressed("confirm"):
		return true
	return false


func _clamp_grid_pos(pos: Vector2i) -> Vector2i:
	var max_x: int = maxi(0, engine.width - 1)
	var max_y: int = maxi(0, engine.height - 1)
	return Vector2i(clampi(pos.x, 0, max_x), clampi(pos.y, 0, max_y))


func _find_ready_player_units() -> Array[Dictionary]:
	var ready: Array[Dictionary] = []
	for u in engine.units:
		if str(u.get("side", "")) == "player" and bool(u.get("alive", false)) and not bool(u.get("acted", false)):
			ready.append(u)
	return ready


func _find_alive_player_units() -> Array[Dictionary]:
	var alive_units: Array[Dictionary] = []
	for u in engine.units:
		if str(u.get("side", "")) == "player" and bool(u.get("alive", false)):
			alive_units.append(u)
	return alive_units


func _set_cursor_pos(pos: Vector2i, play_sfx: bool = false) -> void:
	var next_pos: Vector2i = _clamp_grid_pos(pos)
	var prev_pos: Vector2i = _cursor_pos
	_cursor_pos = next_pos
	_hovered_pos = next_pos
	if _tile_arts.has(prev_pos):
		var old_art_v: Variant = _tile_arts[prev_pos]
		if old_art_v is TerrainTileArt and is_instance_valid(old_art_v):
			var old_art: TerrainTileArt = old_art_v as TerrainTileArt
			if old_art.is_cursor:
				old_art.is_cursor = false
				old_art.queue_redraw()
	if _tile_arts.has(next_pos):
		var new_art_v: Variant = _tile_arts[next_pos]
		if new_art_v is TerrainTileArt and is_instance_valid(new_art_v):
			var new_art: TerrainTileArt = new_art_v as TerrainTileArt
			if not new_art.is_cursor:
				new_art.is_cursor = true
				new_art.queue_redraw()
	if play_sfx:
		AudioManager.play_sfx("sfx_cursor")
	_update_preview(next_pos)


func _move_cursor(delta: Vector2i) -> void:
	var target: Vector2i = _clamp_grid_pos(_cursor_pos + delta)
	if target != _cursor_pos:
		_set_cursor_pos(target, true)
	else:
		_update_preview(_cursor_pos)


func _snap_cursor_to_first_ready_ally() -> void:
	var ready: Array[Dictionary] = _find_ready_player_units()
	var pool: Array[Dictionary] = ready if not ready.is_empty() else _find_alive_player_units()
	if not pool.is_empty():
		var first_u: Dictionary = pool[0]
		_set_cursor_pos(Vector2i(int(first_u.get("x", 0)), int(first_u.get("y", 0))), false)
	else:
		_set_cursor_pos(Vector2i(0, 0), false)


func _cycle_ready_ally(step: int) -> void:
	var ready: Array[Dictionary] = _find_ready_player_units()
	if ready.is_empty():
		AudioManager.play_sfx("sfx_cancel")
		if _unit_lbl != null and engine.outcome == "ongoing":
			_unit_lbl.text = "All allied battalions have acted — press [E] to End Turn."
		return
	var cur_idx: int = -1
	for i in range(ready.size()):
		var u: Dictionary = ready[i]
		if Vector2i(int(u.get("x", -1)), int(u.get("y", -1))) == _cursor_pos:
			cur_idx = i
			break
	var next_idx: int = 0
	if cur_idx < 0:
		next_idx = 0 if step >= 0 else ready.size() - 1
	else:
		next_idx = (cur_idx + step + ready.size()) % ready.size()
	var target_u: Dictionary = ready[next_idx]
	_set_cursor_pos(Vector2i(int(target_u.get("x", 0)), int(target_u.get("y", 0))), true)


func _refresh_skill_button_text() -> void:
	if _skill_btn == null or not is_instance_valid(_skill_btn):
		return
	_skill_btn.text = "Rune [R]: %s" % ("ON (+50%)" if _use_skill_next else "OFF")


func _toggle_war_rune() -> void:
	if _briefing_active or _turn_busy or engine.outcome != "ongoing":
		return
	if _selected_uid != "":
		var sel: Dictionary = engine._find_unit(_selected_uid)
		if not sel.is_empty() and (not engine.is_offensive_war_rune(str(sel.get("skill", ""))) or int(sel.get("skill_uses", 0)) <= 0):
			_use_skill_next = false
			_refresh_skill_button_text()
			AudioManager.play_sfx("sfx_cancel")
			return
	_use_skill_next = not _use_skill_next
	_refresh_skill_button_text()
	AudioManager.play_sfx("sfx_cursor")
	_update_preview(_cursor_pos)


func _deselect_current_unit() -> bool:
	if _selected_uid == "":
		return false
	_selected_uid = ""
	_reachable.clear()
	AudioManager.play_sfx("sfx_cancel")
	_update_action_buttons()
	_render_grid()
	_update_preview(_cursor_pos)
	return true


func _unhandled_input(event: InputEvent) -> void:
	var vp: Viewport = get_viewport()
	if _briefing_active:
		if event is InputEventKey:
			var kev: InputEventKey = event as InputEventKey
			if kev.pressed and not kev.echo and not kev.ctrl_pressed and not kev.meta_pressed and not kev.alt_pressed:
				var kc: Key = kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode
				if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE or kc == KEY_ESCAPE:
					AudioManager.play_sfx("sfx_war_horn")
					dismiss_briefing()
					if vp != null:
						vp.set_input_as_handled()
		elif _is_confirm_action(event) or event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
			AudioManager.play_sfx("sfx_war_horn")
			dismiss_briefing()
			if vp != null:
				vp.set_input_as_handled()
		return

	if _turn_busy:
		return

	if engine.outcome != "ongoing":
		if _end_triggered:
			return
		if event is InputEventKey:
			var kev_end: InputEventKey = event as InputEventKey
			if kev_end.pressed and not kev_end.echo and not kev_end.ctrl_pressed and not kev_end.meta_pressed and not kev_end.alt_pressed:
				var kc_end: Key = kev_end.keycode if kev_end.keycode != KEY_NONE else kev_end.physical_keycode
				if kc_end == KEY_ENTER or kc_end == KEY_KP_ENTER or kc_end == KEY_SPACE:
					_on_end_turn()
					if vp != null:
						vp.set_input_as_handled()
		elif _is_confirm_action(event):
			_on_end_turn()
			if vp != null:
				vp.set_input_as_handled()
		return

	if event is InputEventKey:
		var kev2: InputEventKey = event as InputEventKey
		if not kev2.pressed or kev2.echo or kev2.ctrl_pressed or kev2.meta_pressed or kev2.alt_pressed:
			return
		var kc2: Key = kev2.keycode if kev2.keycode != KEY_NONE else kev2.physical_keycode
		match kc2:
			KEY_UP, KEY_W:
				_move_cursor(Vector2i(0, -1))
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_DOWN, KEY_S:
				_move_cursor(Vector2i(0, 1))
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_LEFT, KEY_A:
				_move_cursor(Vector2i(-1, 0))
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_RIGHT, KEY_D:
				_move_cursor(Vector2i(1, 0))
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				_on_tile_clicked(_cursor_pos)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_TAB:
				_cycle_ready_ally(-1 if kev2.shift_pressed else 1)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_R:
				_toggle_war_rune()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_H:
				if _rally_btn != null and not _rally_btn.disabled:
					_on_support_rune()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_F:
				if _wait_btn != null and not _wait_btn.disabled:
					wait_selected_unit()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_E:
				if _end_btn != null and not _end_btn.disabled:
					_on_end_turn()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_Z, KEY_ESCAPE, KEY_BACKSPACE:
				if can_undo_move():
					undo_last_move()
				else:
					_deselect_current_unit()
				if vp != null:
					vp.set_input_as_handled()
				return
		return

	# Non-keyboard inputs (Gamepad D-Pad / Left Stick / Face Buttons / Shoulders / Right-Click)
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_move_cursor(Vector2i(0, -1))
		if vp != null:
			vp.set_input_as_handled()
		return
	if event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_move_cursor(Vector2i(0, 1))
		if vp != null:
			vp.set_input_as_handled()
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		_move_cursor(Vector2i(-1, 0))
		if vp != null:
			vp.set_input_as_handled()
		return
	if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		_move_cursor(Vector2i(1, 0))
		if vp != null:
			vp.set_input_as_handled()
		return
	if _is_confirm_action(event):
		_on_tile_clicked(_cursor_pos)
		if vp != null:
			vp.set_input_as_handled()
		return
	if event.is_action_pressed("quick_speed") or event.is_action_pressed("ui_page_down"):
		_cycle_ready_ally(1)
		if vp != null:
			vp.set_input_as_handled()
		return
	if event.is_action_pressed("ui_page_up"):
		_cycle_ready_ally(-1)
		if vp != null:
			vp.set_input_as_handled()
		return
	if event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
		if can_undo_move():
			undo_last_move()
		else:
			_deselect_current_unit()
		if vp != null:
			vp.set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if jb.pressed:
			match jb.button_index:
				JOY_BUTTON_X:
					_toggle_war_rune()
					if vp != null:
						vp.set_input_as_handled()
					return
				JOY_BUTTON_Y:
					if _rally_btn != null and not _rally_btn.disabled:
						_on_support_rune()
					if vp != null:
						vp.set_input_as_handled()
					return
				JOY_BUTTON_START:
					if _end_btn != null and not _end_btn.disabled:
						_on_end_turn()
					if vp != null:
						vp.set_input_as_handled()
					return


func _style_top_action_button(btn: Button, accent: Color = UITheme.BORDER_GOLD) -> void:
	UITheme.style_button(btn, accent)
	btn.add_theme_font_size_override("font_size", 15)
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBox = btn.get_theme_stylebox(state_name)
		if sb is StyleBoxFlat:
			var flat: StyleBoxFlat = sb as StyleBoxFlat
			flat.content_margin_left = 10
			flat.content_margin_right = 10
			flat.content_margin_top = 6
			flat.content_margin_bottom = 6


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color(0.07, 0.07, 0.11, 1.0)
	add_child(bg)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.set_anchors_preset(PRESET_FULL_RECT)
	main_vb.offset_left = 18
	main_vb.offset_right = -18
	main_vb.offset_top = 12
	main_vb.offset_bottom = -12
	main_vb.add_theme_constant_override("separation", 8)
	add_child(main_vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 6)
	main_vb.add_child(top_hb)
	_info_lbl = UITheme.make_label("", 16, UITheme.TEXT_GOLD)
	_info_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_info_lbl.clip_text = true
	_info_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_info_lbl.custom_minimum_size = Vector2(0, 0)
	top_hb.add_child(_info_lbl)

	_undo_btn = Button.new()
	_undo_btn.name = "UndoMoveButton"
	_undo_btn.text = "↩ Undo [Z]"
	_undo_btn.tooltip_text = "Undo last move or deselect unit [Z / Esc / B]"
	_undo_btn.focus_mode = Control.FOCUS_NONE
	_undo_btn.disabled = true
	_style_top_action_button(_undo_btn, UITheme.BORDER_GOLD)
	_undo_btn.pressed.connect(func() -> void: undo_last_move())
	top_hb.add_child(_undo_btn)

	_wait_btn = Button.new()
	_wait_btn.name = "WaitUnitButton"
	_wait_btn.text = "Wait [F]"
	_wait_btn.tooltip_text = "Hold position and end selected unit's turn [F]"
	_wait_btn.focus_mode = Control.FOCUS_NONE
	_wait_btn.disabled = true
	_style_top_action_button(_wait_btn, UITheme.BORDER_GOLD)
	_wait_btn.pressed.connect(func() -> void: wait_selected_unit())
	top_hb.add_child(_wait_btn)

	_skill_btn = Button.new()
	_skill_btn.text = "Rune [R]: OFF"
	_skill_btn.tooltip_text = "Toggle War Rune (+50% Strike) [R / Gamepad X]"
	_skill_btn.focus_mode = Control.FOCUS_NONE
	_skill_btn.custom_minimum_size = Vector2(140, 0)
	_style_top_action_button(_skill_btn)
	_skill_btn.pressed.connect(_toggle_war_rune)
	top_hb.add_child(_skill_btn)

	_rally_btn = Button.new()
	_rally_btn.text = "Rally [H]"
	_rally_btn.tooltip_text = "Cast Rally / Heal War Rune with selected unit [H / Gamepad Y]"
	_rally_btn.focus_mode = Control.FOCUS_NONE
	_style_top_action_button(_rally_btn)
	_rally_btn.pressed.connect(_on_support_rune)
	top_hb.add_child(_rally_btn)

	_end_btn = Button.new()
	_end_btn.text = "End [E] →"
	_end_btn.tooltip_text = "End Allied Turn [E / Gamepad Start]"
	_end_btn.focus_mode = Control.FOCUS_NONE
	_style_top_action_button(_end_btn, UITheme.BORDER_CRIMSON)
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

	var bvb: VBoxContainer = VBoxContainer.new()
	bvb.size_flags_horizontal = SIZE_EXPAND_FILL
	bvb.clip_contents = true
	bvb.custom_minimum_size = Vector2(0, 0)
	bhb.add_child(bvb)
	_unit_lbl = UITheme.make_label("Select a blue allied unit to move or strike.", 14, UITheme.TEXT_GOLD)
	_unit_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_unit_lbl.clip_text = true
	_unit_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_unit_lbl.custom_minimum_size = Vector2(0, 0)
	bvb.add_child(_unit_lbl)
	_log_lbl = RichTextLabel.new()
	_log_lbl.bbcode_enabled = false
	_log_lbl.size_flags_vertical = SIZE_EXPAND_FILL
	_log_lbl.add_theme_font_size_override("normal_font_size", 14)
	_log_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	bvb.add_child(_log_lbl)

	# Tactical Tile & Attack Preview Box
	_preview_panel = PanelContainer.new()
	UITheme.style_panel(_preview_panel, UITheme.BORDER_GOLD)
	_preview_panel.custom_minimum_size = Vector2(345, 96)
	bhb.add_child(_preview_panel)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.size_flags_horizontal = SIZE_EXPAND_FILL
	pvb.clip_contents = true
	pvb.custom_minimum_size = Vector2(0, 0)
	pvb.add_theme_constant_override("separation", 3)
	_preview_panel.add_child(pvb)

	_preview_title_lbl = UITheme.make_label("TACTICAL PREVIEW", 14, UITheme.TEXT_GOLD)
	_preview_title_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_preview_title_lbl.clip_text = true
	_preview_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_preview_title_lbl.custom_minimum_size = Vector2(0, 0)
	pvb.add_child(_preview_title_lbl)

	_preview_terrain_lbl = UITheme.make_label("Hover any tile for terrain & DEF %.", 12, UITheme.TEXT_CREAM)
	_preview_terrain_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_preview_terrain_lbl.clip_text = true
	_preview_terrain_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_preview_terrain_lbl.custom_minimum_size = Vector2(0, 0)
	pvb.add_child(_preview_terrain_lbl)

	_preview_combat_lbl = UITheme.make_label("Select an ally & hover enemy for strike preview.", 12, Color(0.75, 0.88, 1.0, 1.0))
	_preview_combat_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_preview_combat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_combat_lbl.custom_minimum_size = Vector2(0, 0)
	pvb.add_child(_preview_combat_lbl)

	_preview_flank_lbl = UITheme.make_label("⚔ FLANKING PINCER (+25% DMG)", 13, Color(1.0, 0.86, 0.24, 1.0))
	_preview_flank_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_preview_flank_lbl.clip_text = true
	_preview_flank_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_preview_flank_lbl.custom_minimum_size = Vector2(0, 0)
	_preview_flank_lbl.visible = false
	pvb.add_child(_preview_flank_lbl)

	# Floating callout VFX overlay above the grid
	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	_build_briefing_overlay()


func _make_briefing_box(bg: Color, border: Color, radius: int, border_w: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _format_act_label(act_num: int) -> String:
	match act_num:
		1:
			return "ACT I"
		2:
			return "ACT II"
		3:
			return "ACT III"
		4:
			return "ACT IV"
		_:
			return "ACT %d" % act_num


func _format_victory_condition() -> String:
	var vc_v: Variant = engine.war_data.get("victory_condition", {})
	var vc: Dictionary = vc_v as Dictionary if typeof(vc_v) == TYPE_DICTIONARY else {}
	var vtype: String = str(vc.get("type", "defeat_commander"))
	var target_uid: String = str(vc.get("target_unit", ""))
	var target_u: Dictionary = engine._find_unit(target_uid) if target_uid != "" else {}
	var target_name: String = str(target_u.get("name", "Enemy Commander"))
	var cap: Vector2i = engine.get_capture_tile()
	match vtype:
		"defeat_commander_or_capture":
			if cap.x >= 0:
				return "Defeat %s OR capture the objective fort at (%d, %d)." % [target_name, cap.x, cap.y]
			return "Defeat %s or capture the target fort." % target_name
		"capture_fort_or_defeat_commander":
			if cap.x >= 0:
				return "Capture the target fort at (%d, %d) OR defeat %s." % [cap.x, cap.y, target_name]
			return "Capture the fortified objective or defeat %s." % target_name
		"survive_turns_or_defeat_commander":
			var turns_needed: int = int(vc.get("survive_turns", engine.war_data.get("survive_turns", 6)))
			return "Hold the line for %d turns OR defeat %s." % [turns_needed, target_name]
		_:
			return "Defeat %s on the battlefield." % target_name


func _format_defeat_condition() -> String:
	var dc_v: Variant = engine.war_data.get("defeat_condition", {})
	var dc: Dictionary = dc_v as Dictionary if typeof(dc_v) == TYPE_DICTIONARY else {}
	var dtype: String = str(dc.get("type", "commander_defeated"))
	var target_uid: String = str(dc.get("target_unit", ""))
	var target_u: Dictionary = engine._find_unit(target_uid) if target_uid != "" else {}
	var target_name: String = str(target_u.get("name", "Kaelen's Vanguard"))
	if dtype == "commander_defeated":
		return "%s falls in battle, or all allied battalions are routed." % target_name
	return "All allied battalions are defeated."


func _get_briefing_elena_note() -> String:
	var trigs_v: Variant = engine.war_data.get("mid_battle_triggers", [])
	if typeof(trigs_v) == TYPE_ARRAY:
		var trigs: Array = trigs_v as Array
		for trig_v in trigs:
			if typeof(trig_v) == TYPE_DICTIONARY:
				var trig: Dictionary = trig_v as Dictionary
				if int(trig.get("turn", -1)) == 1 and str(trig.get("speaker", "")) == "elena":
					var t_txt: String = str(trig.get("text", "")).strip_edges()
					if t_txt != "":
						return t_txt
	var vc_v: Variant = engine.war_data.get("victory_condition", {})
	var vc: Dictionary = vc_v as Dictionary if typeof(vc_v) == TYPE_DICTIONARY else {}
	var vtype: String = str(vc.get("type", "defeat_commander"))
	match vtype:
		"survive_turns_or_defeat_commander":
			return "Anchor our shieldwall on bridges and forts—make every step across the river cost them dearly."
		"capture_fort_or_defeat_commander", "defeat_commander_or_capture":
			return "Pin their vanguard with allied flanks, then drive a spearhead straight onto the objective fort."
		_:
			return "Coordinate two battalions on each target for flanking pincers, and hold War Runes for the decisive push."


func _count_battalions(side: String) -> int:
	var count: int = 0
	for u in engine.units:
		if str(u.get("side", "")) == side and bool(u.get("alive", false)):
			count += 1
	return count


func _build_briefing_overlay() -> void:
	_briefing_overlay = Control.new()
	_briefing_overlay.name = "WarCouncilBriefingOverlay"
	_briefing_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_briefing_overlay.mouse_filter = MOUSE_FILTER_STOP
	_briefing_overlay.visible = false
	add_child(_briefing_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.06, 0.78)
	dim.mouse_filter = MOUSE_FILTER_STOP
	_briefing_overlay.add_child(dim)

	var parchment_bg: Color = Color(0.93, 0.87, 0.74, 0.98)
	var vellum_card: Color = Color(0.87, 0.80, 0.65, 0.96)
	var gold_border: Color = Color(0.78, 0.58, 0.18, 1.0)
	var ink_dark: Color = Color(0.16, 0.11, 0.07, 1.0)
	var ink_muted: Color = Color(0.36, 0.27, 0.18, 1.0)
	var crimson_wax: Color = Color(0.54, 0.12, 0.14, 1.0)
	var navy_ink: Color = Color(0.13, 0.28, 0.52, 1.0)

	_briefing_card = PanelContainer.new()
	_briefing_card.name = "WarCouncilBriefingCard"
	_briefing_card.add_theme_stylebox_override("panel", _make_briefing_box(parchment_bg, gold_border, 10, 4, 26, 20))
	_briefing_card.set_anchors_preset(PRESET_CENTER)
	_briefing_card.offset_left = -430
	_briefing_card.offset_right = 430
	_briefing_card.offset_top = -268
	_briefing_card.offset_bottom = 268
	_briefing_overlay.add_child(_briefing_card)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	_briefing_card.add_child(root_vb)

	# Header Ribbon: Act + War Council Title
	var act_num: int = int(engine.war_data.get("act", 1))
	var act_banner: PanelContainer = PanelContainer.new()
	act_banner.add_theme_stylebox_override("panel", _make_briefing_box(Color(0.22, 0.08, 0.10, 0.96), gold_border, 6, 2, 16, 8))
	root_vb.add_child(act_banner)

	var hdr_vb: VBoxContainer = VBoxContainer.new()
	hdr_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_vb.add_theme_constant_override("separation", 2)
	act_banner.add_child(hdr_vb)

	var act_lbl: Label = UITheme.make_label("✦  WAR COUNCIL BRIEFING  ·  %s  ✦" % _format_act_label(act_num), 13, UITheme.TEXT_GOLD)
	act_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr_vb.add_child(act_lbl)

	var title_lbl: Label = UITheme.make_label(engine.get_battle_title(), 26, UITheme.TEXT_CREAM)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr_vb.add_child(title_lbl)

	var subtitle_txt: String = str(engine.war_data.get("subtitle", "")).strip_edges()
	if subtitle_txt != "":
		var sub_lbl: Label = UITheme.make_label(subtitle_txt, 14, Color(0.92, 0.84, 0.66, 1.0))
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hdr_vb.add_child(sub_lbl)

	# Body: Elena Maris Portrait (Left) + Briefing Ledger (Right)
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_vertical = SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 18)
	root_vb.add_child(body_hb)

	var elena_col: VBoxContainer = VBoxContainer.new()
	elena_col.custom_minimum_size = Vector2(180, 0)
	elena_col.alignment = BoxContainer.ALIGNMENT_CENTER
	elena_col.add_theme_constant_override("separation", 6)
	body_hb.add_child(elena_col)

	var portrait_frame: PanelContainer = PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", _make_briefing_box(Color(0.14, 0.10, 0.08, 1.0), gold_border, 8, 3, 4, 4))
	elena_col.add_child(portrait_frame)

	var elena_pt: TextureRect = TextureRect.new()
	elena_pt.custom_minimum_size = Vector2(154, 154)
	elena_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	elena_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	elena_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	elena_pt.texture = DataRegistry.get_portrait_texture("elena")
	portrait_frame.add_child(elena_pt)

	var elena_name: Label = UITheme.make_label("Elena Maris", 16, crimson_wax)
	elena_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elena_col.add_child(elena_name)

	var elena_role: Label = UITheme.make_label("Chief Strategist", 12, ink_muted)
	elena_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elena_col.add_child(elena_role)

	# Right Ledger Column
	var ledger_vb: VBoxContainer = VBoxContainer.new()
	ledger_vb.size_flags_horizontal = SIZE_EXPAND_FILL
	ledger_vb.size_flags_vertical = SIZE_EXPAND_FILL
	ledger_vb.add_theme_constant_override("separation", 10)
	body_hb.add_child(ledger_vb)

	# Elena's Tactical Dispatch Quote
	var quote_card: PanelContainer = PanelContainer.new()
	quote_card.add_theme_stylebox_override("panel", _make_briefing_box(vellum_card, gold_border, 6, 2, 12, 8))
	ledger_vb.add_child(quote_card)

	var quote_lbl: Label = UITheme.make_label("\"%s\"" % _get_briefing_elena_note(), 14, ink_dark)
	quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_card.add_child(quote_lbl)

	# Victory & Defeat Conditions Box
	var cond_card: PanelContainer = PanelContainer.new()
	cond_card.add_theme_stylebox_override("panel", _make_briefing_box(vellum_card, Color(0.62, 0.48, 0.22, 0.90), 6, 2, 14, 10))
	ledger_vb.add_child(cond_card)

	var cond_vb: VBoxContainer = VBoxContainer.new()
	cond_vb.add_theme_constant_override("separation", 6)
	cond_card.add_child(cond_vb)

	var vc_hdr: Label = UITheme.make_label("VICTORY CONDITION", 12, navy_ink)
	cond_vb.add_child(vc_hdr)
	var vc_lbl: Label = UITheme.make_label(_format_victory_condition(), 14, ink_dark)
	vc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cond_vb.add_child(vc_lbl)

	var dc_hdr: Label = UITheme.make_label("DEFEAT CONDITION", 12, crimson_wax)
	cond_vb.add_child(dc_hdr)
	var dc_lbl: Label = UITheme.make_label(_format_defeat_condition(), 14, ink_dark)
	dc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cond_vb.add_child(dc_lbl)

	# Allied vs. Enemy Battalion Counts
	var ally_count: int = _count_battalions("player")
	var enemy_count: int = _count_battalions("enemy")
	var counts_hb: HBoxContainer = HBoxContainer.new()
	counts_hb.add_theme_constant_override("separation", 12)
	ledger_vb.add_child(counts_hb)

	var ally_box: PanelContainer = PanelContainer.new()
	ally_box.size_flags_horizontal = SIZE_EXPAND_FILL
	ally_box.add_theme_stylebox_override("panel", _make_briefing_box(Color(0.14, 0.28, 0.50, 0.96), gold_border, 6, 2, 12, 8))
	var ally_lbl: Label = UITheme.make_label("ALLIED BATTALIONS:  %d" % ally_count, 15, UITheme.TEXT_CREAM)
	ally_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ally_box.add_child(ally_lbl)
	counts_hb.add_child(ally_box)

	var enemy_box: PanelContainer = PanelContainer.new()
	enemy_box.size_flags_horizontal = SIZE_EXPAND_FILL
	enemy_box.add_theme_stylebox_override("panel", _make_briefing_box(Color(0.52, 0.13, 0.16, 0.96), gold_border, 6, 2, 12, 8))
	var enemy_lbl: Label = UITheme.make_label("ENEMY BATTALIONS:  %d" % enemy_count, 15, UITheme.TEXT_CREAM)
	enemy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_box.add_child(enemy_lbl)
	counts_hb.add_child(enemy_box)

	# Tactical Tip Strip
	var tip_panel: PanelContainer = PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", _make_briefing_box(Color(0.20, 0.15, 0.10, 0.95), gold_border, 6, 2, 14, 7))
	root_vb.add_child(tip_panel)

	var tip_lbl: Label = UITheme.make_label("TACTICAL TIP:  FLANKING +25% · BRIDGE/FORT DEFENSE · WAR RUNES", 13, UITheme.TEXT_GOLD)
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_panel.add_child(tip_lbl)

	# Sound the Horn Button
	_briefing_begin_btn = Button.new()
	_briefing_begin_btn.name = "BriefingBeginButton"
	_briefing_begin_btn.text = "⚔ Sound the Horn — Begin Battle!"
	_briefing_begin_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	_briefing_begin_btn.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(_briefing_begin_btn, UITheme.BORDER_CRIMSON)
	_briefing_begin_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_war_horn")
		dismiss_briefing()
	)
	root_vb.add_child(_briefing_begin_btn)


func show_briefing() -> void:
	if _briefing_overlay == null or not is_instance_valid(_briefing_overlay):
		return
	if _briefing_tween != null and _briefing_tween.is_valid():
		_briefing_tween.kill()
		_briefing_tween = null
	_briefing_active = true
	_briefing_overlay.visible = true
	_briefing_overlay.modulate.a = 1.0
	if not _headless and _briefing_card != null and is_instance_valid(_briefing_card):
		_briefing_overlay.modulate.a = 0.0
		_briefing_card.scale = Vector2(0.95, 0.95)
		_briefing_card.pivot_offset = _briefing_card.size * 0.5
		_briefing_tween = create_tween()
		_briefing_tween.set_parallel(true)
		_briefing_tween.tween_property(_briefing_overlay, "modulate:a", 1.0, 0.22)
		_briefing_tween.tween_property(_briefing_card, "scale", Vector2(1.0, 1.0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _briefing_begin_btn != null and is_instance_valid(_briefing_begin_btn):
		_briefing_begin_btn.call_deferred("grab_focus")


func dismiss_briefing() -> void:
	if _briefing_tween != null and _briefing_tween.is_valid():
		_briefing_tween.kill()
		_briefing_tween = null
	_briefing_active = false
	if _briefing_begin_btn != null and is_instance_valid(_briefing_begin_btn):
		_briefing_begin_btn.release_focus()
	if _briefing_overlay == null or not is_instance_valid(_briefing_overlay):
		_snap_cursor_to_first_ready_ally()
		return
	if _headless or not _briefing_overlay.visible:
		_briefing_overlay.visible = false
		_snap_cursor_to_first_ready_ally()
		return
	_briefing_tween = create_tween()
	_briefing_tween.tween_property(_briefing_overlay, "modulate:a", 0.0, 0.18)
	_briefing_tween.tween_callback(func() -> void:
		if _briefing_overlay != null and is_instance_valid(_briefing_overlay):
			_briefing_overlay.visible = false
	)
	_snap_cursor_to_first_ready_ally()


func _make_tile_style(bg_col: Color, border_col: Color, bottom_pad: int = 2) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_width_bottom = 3
	sb.border_width_right = 3
	sb.border_blend = true
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 2
	sb.content_margin_bottom = bottom_pad
	sb.shadow_color = Color(0.02, 0.02, 0.04, 0.38)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0, 1)
	return sb


func _compute_tile_size() -> int:
	if engine.width <= 0 or engine.height <= 0:
		return 48
	var vp_w: float = size.x if size.x > 100.0 else 1280.0
	var vp_h: float = size.y if size.y > 100.0 else 720.0
	var avail_w: float = maxf(960.0, vp_w - 320.0)
	var avail_h: float = maxf(485.0, vp_h - 235.0)
	return clampi(int(min(avail_w / float(engine.width), avail_h / float(engine.height))), 34, 66)


func _on_army_resized() -> void:
	if not _ui_ready or _grid_container == null or not is_instance_valid(_grid_container):
		return
	if size.x < 320.0 or size.y < 240.0:
		return
	var next_sz: int = _compute_tile_size()
	if next_sz != _last_grid_tile_sz:
		_render_grid()


func _render_grid() -> void:
	if _discard_bin == null or not is_instance_valid(_discard_bin):
		_discard_bin = Node.new()
		_discard_bin.name = "DiscardBin"
		add_child(_discard_bin)
	for c in _grid_container.get_children():
		if c is CanvasItem:
			(c as CanvasItem).visible = false
		_grid_container.remove_child(c)
		_discard_bin.add_child(c)
		c.queue_free()
	_tile_buttons.clear()
	_tile_arts.clear()
	_cursor_pos = _clamp_grid_pos(_cursor_pos)

	var replay_prefix: String = "⚔ SAND-TABLE REPLAY  |  " if _sand_table_replay else ""
	_info_lbl.text = "%s%s  |  Turn %d  |  %s" % [replay_prefix, engine.get_battle_title(), engine.turn_number, engine.get_objective_text()]
	_log_lbl.text = "\n".join(engine.battle_log.slice(max(0, engine.battle_log.size() - 4)))
	if engine.pending_cutins.size() > 0:
		var ci: Dictionary = engine.pending_cutins[-1]
		_portrait_rect.texture = DataRegistry.get_portrait_texture(str(ci["speaker"]))
		engine.pending_cutins.clear()

	var selected_unit: Dictionary = engine._find_unit(_selected_uid) if _selected_uid != "" else {}
	var cap: Vector2i = engine.get_capture_tile()
	var undo_origin: Vector2i = Vector2i(int(_pending_move_undo.get("from_x", -1)), int(_pending_move_undo.get("from_y", -1))) if can_undo_move() else Vector2i(-1, -1)
	var tile_sz: int = _compute_tile_size()
	_last_grid_tile_sz = tile_sz
	var glyph_font_sz: int = 15 if tile_sz >= 44 else 12
	var def_font_sz: int = 9 if tile_sz >= 44 else 8
	for y in range(engine.height):
		for x in range(engine.width):
			var pos: Vector2i = Vector2i(x, y)
			var t_name: String = engine.get_terrain_at(x, y)
			var t_info: Dictionary = engine.get_terrain_info(x, y)
			var u: Dictionary = engine.get_unit_at(x, y)
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(tile_sz, tile_sz)
			btn.clip_text = true
			btn.focus_mode = Control.FOCUS_NONE
			var bg_col_v: Variant = TERRAIN_COLORS.get(t_name, Color(0.4, 0.5, 0.4))
			var bg_col: Color = bg_col_v as Color if typeof(bg_col_v) == TYPE_COLOR else Color(0.4, 0.5, 0.4)
			var is_reach: bool = pos in _reachable
			if is_reach:
				bg_col = bg_col.lerp(Color(0.25, 0.65, 1.0), 0.45)
			var border_col_v: Variant = TERRAIN_BORDER_COLORS.get(t_name, Color(0.22, 0.24, 0.28))
			var border_col: Color = border_col_v as Color if typeof(border_col_v) == TYPE_COLOR else Color(0.22, 0.24, 0.28)
			if is_reach and u.is_empty():
				border_col = Color(0.48, 0.84, 1.0)
			var def_pct: int = int(t_info.get("def_bonus_pct", 0))
			var is_impassable: bool = bool(t_info.get("impassable", false))
			var show_def_badge: bool = false
			var tile_bottom_pad: int = 2

			if pos == cap:
				border_col = Color(1.0, 0.85, 0.25)
				if u.is_empty():
					btn.text = "★"
					btn.add_theme_font_size_override("font_size", glyph_font_sz + 1)
					btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36, 1.0))
					btn.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 0.95))
					btn.add_theme_constant_override("outline_size", 2)
			if pos == undo_origin and u.is_empty():
				bg_col = bg_col.lerp(Color(0.95, 0.78, 0.28), 0.35)
				border_col = Color(1.0, 0.88, 0.38)
				if btn.text == "":
					btn.text = "↩"
					btn.add_theme_font_size_override("font_size", glyph_font_sz)
					btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.74, 1.0))
					btn.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 0.95))
					btn.add_theme_constant_override("outline_size", 2)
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
					flank_tip = " | ⚔ FLANKING PINCER (+25% DMG)"
				btn.tooltip_text = "%s (%s) HP %d/%d ATK %d DEF %d MOV %d | %s%s" % [
					str(u["name"]), str(u["unit_type"]), int(u["hp"]), int(u["max_hp"]), int(u["atk"]), int(u["def"]), int(u["mov"]),
					format_terrain_tactical_summary(t_name), flank_tip
				]
			else:
				if btn.text == "":
					var glyph_str: String = str(TERRAIN_GLYPHS.get(t_name, ""))
					if glyph_str != "":
						btn.text = glyph_str
						btn.add_theme_font_size_override("font_size", glyph_font_sz)
						var gcol_v: Variant = TERRAIN_GLYPH_COLORS.get(t_name, UITheme.TEXT_CREAM)
						var gcol: Color = gcol_v as Color if typeof(gcol_v) == TYPE_COLOR else UITheme.TEXT_CREAM
						btn.add_theme_color_override("font_color", gcol)
						btn.add_theme_color_override("font_hover_color", gcol.lightened(0.20))
						btn.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.90))
						btn.add_theme_constant_override("outline_size", 2)
				if pos != undo_origin and def_pct >= 15 and not is_impassable:
					show_def_badge = true
					tile_bottom_pad = 12 if tile_sz >= 44 else 10
				var mv_str: String = "Impassable" if is_impassable else ("Move %d" % int(t_info["move_cost"]))
				btn.tooltip_text = "%s (%d, %d) — %s" % [format_terrain_tactical_summary(t_name), x, y, mv_str]

			btn.add_theme_stylebox_override("normal", _make_tile_style(bg_col, border_col, tile_bottom_pad))
			btn.add_theme_stylebox_override("hover", _make_tile_style(bg_col.lightened(0.15), Color(1.0, 0.90, 0.50), tile_bottom_pad))
			btn.add_theme_stylebox_override("focus", _make_tile_style(bg_col.lightened(0.12), Color(1.0, 0.92, 0.56), tile_bottom_pad))
			btn.add_theme_stylebox_override("pressed", _make_tile_style(bg_col.darkened(0.08), Color(1.0, 0.86, 0.36), tile_bottom_pad))

			var tile_art: TerrainTileArt = TerrainTileArt.new()
			tile_art.terrain_type = t_name
			tile_art.has_unit = not u.is_empty()
			tile_art.is_capture = (pos == cap)
			tile_art.is_reachable = is_reach
			tile_art.is_cursor = (pos == _cursor_pos)
			tile_art.set_anchors_preset(Control.PRESET_FULL_RECT)
			tile_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(tile_art)
			_tile_arts[pos] = tile_art

			if show_def_badge:
				var def_col: Color = Color(1.0, 0.93, 0.56, 0.98) if def_pct >= 30 else Color(0.82, 0.98, 0.82, 0.96)
				var def_lbl: Label = UITheme.make_label("+%d%%" % def_pct, def_font_sz, def_col)
				def_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
				def_lbl.offset_top = -13.0 if tile_sz >= 44 else -11.0
				def_lbl.offset_bottom = -1.0
				def_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				def_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
				def_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				def_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.95))
				def_lbl.add_theme_constant_override("outline_size", 2)
				btn.add_child(def_lbl)

			btn.pressed.connect(func() -> void: _on_tile_clicked(pos))
			btn.mouse_entered.connect(func() -> void: _on_tile_hovered(pos))
			btn.focus_entered.connect(func() -> void: _on_tile_hovered(pos))
			_grid_container.add_child(btn)
			_tile_buttons[pos] = btn


func _on_tile_hovered(pos: Vector2i) -> void:
	_set_cursor_pos(pos, false)


func _set_preview_border_accent(is_flanking: bool) -> void:
	if _preview_panel == null or not is_instance_valid(_preview_panel):
		return
	var sb: StyleBox = _preview_panel.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		var flat: StyleBoxFlat = sb as StyleBoxFlat
		flat.border_color = Color(1.0, 0.82, 0.24, 1.0) if is_flanking else UITheme.BORDER_GOLD


func _update_preview(pos: Vector2i) -> void:
	if _preview_title_lbl == null:
		return
	var t_name: String = engine.get_terrain_at(pos.x, pos.y)
	var t_info: Dictionary = engine.get_terrain_info(pos.x, pos.y)
	var t_label: String = str(t_info.get("label", "Plain"))
	var def_pct: int = int(t_info.get("def_bonus_pct", 0))
	var move_cost: int = int(t_info.get("move_cost", 1))
	var is_impassable: bool = bool(t_info.get("impassable", false))
	var t_summary: String = format_terrain_tactical_summary(t_name)
	var cap: Vector2i = engine.get_capture_tile()
	var cap_tag: String = "  ★ OBJECTIVE" if pos == cap else ""

	_preview_title_lbl.text = "%s (%d, %d)%s" % [t_label.to_upper(), pos.x, pos.y, cap_tag]
	if is_impassable:
		_preview_terrain_lbl.text = "Terrain: %s" % t_summary
	else:
		_preview_terrain_lbl.text = "Terrain: %s  •  Move %d" % [t_summary, move_cost]
	var terrain_col: Color = Color(0.68, 0.96, 0.72, 1.0) if def_pct >= 15 else UITheme.TEXT_CREAM
	_preview_terrain_lbl.add_theme_color_override("font_color", terrain_col)
	_preview_flank_lbl.visible = false
	_set_preview_border_accent(false)

	var hovered_u: Dictionary = engine.get_unit_at(pos.x, pos.y)
	if _selected_uid == "" and engine.outcome == "ongoing" and _unit_lbl != null:
		if hovered_u.is_empty():
			_unit_lbl.text = "Tile (%d, %d): %s — Select a blue allied unit to move or strike." % [pos.x, pos.y, t_summary]
		else:
			var side_tag: String = "Ally" if str(hovered_u["side"]) == "player" else "Enemy"
			_unit_lbl.text = "%s: %s (%s) [%s] — HP %d/%d | ATK %d DEF %d" % [
				side_tag, str(hovered_u["name"]), str(hovered_u["unit_type"]).capitalize(), t_summary,
				int(hovered_u["hp"]), int(hovered_u["max_hp"]), int(hovered_u["atk"]), int(hovered_u["def"])
			]

	if hovered_u.is_empty():
		if _selected_uid != "":
			_preview_combat_lbl.text = "Reachable tile — confirm or click to advance." if pos in _reachable else "Move cursor onto an enemy unit to preview attack."
		else:
			_preview_combat_lbl.text = "No unit on tile. [Tab/RB] Next Squad"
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
			_preview_flank_lbl.text = "⚔ FLANKING PINCER (+25% DMG)" if in_rng else "⚔ FLANKING PINCER (+25% DMG) — Move in range"
			_preview_flank_lbl.visible = true
			_set_preview_border_accent(true)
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


func can_undo_move() -> bool:
	if _briefing_active or engine.outcome != "ongoing":
		return false
	if _pending_move_undo.is_empty():
		return false
	var uid: String = str(_pending_move_undo.get("uid", ""))
	if uid == "":
		return false
	var u: Dictionary = engine._find_unit(uid)
	if u.is_empty() or not bool(u.get("alive", false)) or bool(u.get("acted", false)):
		return false
	return true


func _update_undo_button() -> void:
	if _undo_btn == null or not is_instance_valid(_undo_btn):
		return
	var enabled: bool = can_undo_move()
	_undo_btn.disabled = not enabled
	_undo_btn.text = "↩ Undo [Z]"


func _update_action_buttons() -> void:
	var has_sel: bool = false
	var sel: Dictionary = {}
	if _selected_uid != "" and engine.outcome == "ongoing" and not _briefing_active:
		sel = engine._find_unit(_selected_uid)
		has_sel = not sel.is_empty() and bool(sel.get("alive", false)) and not bool(sel.get("acted", false))

	if _wait_btn != null and is_instance_valid(_wait_btn):
		_wait_btn.disabled = not has_sel

	var can_rally: bool = false
	var can_off_rune: bool = true
	if has_sel:
		var sk: String = str(sel.get("skill", ""))
		var uses: int = int(sel.get("skill_uses", 0))
		can_rally = uses > 0 and engine.is_support_war_rune(sk)
		can_off_rune = uses > 0 and engine.is_offensive_war_rune(sk)
		if not can_off_rune and _use_skill_next:
			_use_skill_next = false
	else:
		can_rally = false
		can_off_rune = (engine.outcome == "ongoing" and not _briefing_active)

	if _rally_btn != null and is_instance_valid(_rally_btn):
		_rally_btn.disabled = not can_rally
	if _skill_btn != null and is_instance_valid(_skill_btn):
		_skill_btn.disabled = not can_off_rune
		_refresh_skill_button_text()


func undo_last_move() -> bool:
	if not can_undo_move():
		return false
	var uid: String = str(_pending_move_undo.get("uid", ""))
	var from_x: int = int(_pending_move_undo.get("from_x", 0))
	var from_y: int = int(_pending_move_undo.get("from_y", 0))
	var u: Dictionary = engine._find_unit(uid)
	if u.is_empty():
		_pending_move_undo.clear()
		_update_undo_button()
		return false
	var occ: Dictionary = engine.get_unit_at(from_x, from_y)
	if not occ.is_empty() and str(occ.get("uid", "")) != uid:
		_pending_move_undo.clear()
		_update_undo_button()
		return false
	u["x"] = from_x
	u["y"] = from_y
	u["moved"] = false
	_pending_move_undo.clear()
	_selected_uid = uid
	_reachable = engine.get_reachable_tiles(u)
	var orig_pos: Vector2i = Vector2i(from_x, from_y)
	_cursor_pos = orig_pos
	_hovered_pos = orig_pos
	AudioManager.play_sfx("sfx_cancel")
	var orig_terrain_txt: String = format_terrain_tactical_summary(engine.get_terrain_at(from_x, from_y))
	_unit_lbl.text = "Move undone: %s returned to (%d, %d) [%s] — Select a tile or target." % [
		str(u.get("name", uid)), from_x, from_y, orig_terrain_txt
	]
	_update_undo_button()
	_update_action_buttons()
	_render_grid()
	_update_preview(orig_pos)
	return true


func wait_selected_unit() -> bool:
	if _briefing_active or _selected_uid == "" or engine.outcome != "ongoing":
		return false
	var u: Dictionary = engine._find_unit(_selected_uid)
	if u.is_empty() or not bool(u.get("alive", false)) or bool(u.get("acted", false)):
		return false
	u["acted"] = true
	_pending_move_undo.clear()
	_selected_uid = ""
	_reachable.clear()
	AudioManager.play_sfx("sfx_confirm")
	_update_undo_button()
	_update_action_buttons()
	_render_grid()
	if _hovered_pos.x >= 0:
		_update_preview(_hovered_pos)
	return true


static func _format_unit_type_code(unit_type: String) -> String:
	match unit_type.strip_edges().to_lower():
		"infantry": return "INF"
		"cavalry": return "CAV"
		"archer": return "ARC"
		"mage": return "MAG"
		"navy": return "NAV"
		"support": return "SUP"
		_: return unit_type.substr(0, 3).to_upper()


func _on_tile_clicked(pos: Vector2i) -> void:
	if _briefing_active or _turn_busy or engine.outcome != "ongoing":
		return
	_set_cursor_pos(pos, false)
	var clicked_u: Dictionary = engine.get_unit_at(pos.x, pos.y)
	if not clicked_u.is_empty() and str(clicked_u["side"]) == "player" and not bool(clicked_u["acted"]):
		var clicked_uid: String = str(clicked_u["uid"])
		if clicked_uid == _selected_uid and bool(clicked_u.get("moved", false)):
			wait_selected_unit()
			return
		if not _pending_move_undo.is_empty() and str(_pending_move_undo.get("uid", "")) != clicked_uid:
			_pending_move_undo.clear()
		AudioManager.play_sfx("sfx_cursor")
		_selected_uid = clicked_uid
		if bool(clicked_u.get("moved", false)):
			_reachable.clear()
		else:
			_reachable = engine.get_reachable_tiles(clicked_u)
		var undo_hint: String = " | [Z] Undo" if can_undo_move() else ""
		var skill_name: String = str(clicked_u["skill"]).replace("_", " ").capitalize()
		_unit_lbl.text = "%s [%s] | HP %d/%d ATK %d DEF %d MOV %d | Rune: %s (%d)%s" % [
			str(clicked_u["name"]), _format_unit_type_code(str(clicked_u["unit_type"])),
			int(clicked_u["hp"]), int(clicked_u["max_hp"]),
			int(clicked_u["atk"]), int(clicked_u["def"]), int(clicked_u.get("mov", 3)),
			skill_name, int(clicked_u["skill_uses"]), undo_hint
		]
		if str(clicked_u.get("commander_id", "")) != "":
			_portrait_rect.texture = DataRegistry.get_portrait_texture(str(clicked_u["commander_id"]))
		_update_undo_button()
		_update_action_buttons()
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
				_refresh_skill_button_text()
				_pending_move_undo.clear()
				_selected_uid = ""
				_reachable.clear()
				_update_undo_button()
				_update_action_buttons()
				_check_end()
				_render_grid()
				if was_flanked:
					_spawn_grid_popup(pos, "FLANK! +25%", Color(1.0, 0.86, 0.22, 1.0), 21, -18.0)
				_spawn_grid_popup(pos, "-%d" % dealt_dmg, Color(1.0, 0.96, 0.90, 1.0), 18, 4.0)
				_update_preview(pos)
				return
		elif pos in _reachable:
			var moving_u: Dictionary = engine._find_unit(_selected_uid)
			if not moving_u.is_empty() and not bool(moving_u.get("moved", false)):
				var from_x: int = int(moving_u.get("x", 0))
				var from_y: int = int(moving_u.get("y", 0))
				if pos != Vector2i(from_x, from_y) and engine.move_unit(_selected_uid, pos):
					AudioManager.play_sfx("sfx_unit_march")
					moving_u["moved"] = true
					_reachable.clear()
					if engine.outcome == "ongoing":
						_pending_move_undo = {
							"uid": _selected_uid,
							"from_x": from_x,
							"from_y": from_y,
						}
						var dest_terrain_txt: String = format_terrain_tactical_summary(engine.get_terrain_at(pos.x, pos.y))
						_unit_lbl.text = "%s advanced to (%d, %d) [%s] — Attack, [F/Space] Wait, or [Z/Esc] Undo Move." % [
							str(moving_u.get("name", _selected_uid)), pos.x, pos.y, dest_terrain_txt
						]
					else:
						_pending_move_undo.clear()
					_update_undo_button()
					_update_action_buttons()
					_check_end()
					_render_grid()
					_update_preview(pos)
					return

	_update_preview(pos)


func _on_support_rune() -> void:
	if _briefing_active or _turn_busy or _selected_uid == "" or engine.outcome != "ongoing":
		return
	var res: Dictionary = engine.activate_support_war_rune(_selected_uid)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("sfx_war_horn")
		_pending_move_undo.clear()
		_selected_uid = ""
		_reachable.clear()
		_update_undo_button()
		_update_action_buttons()
		_render_grid()
		_update_preview(_cursor_pos)


func _on_end_turn() -> void:
	if _briefing_active or _turn_busy:
		return
	if engine.outcome != "ongoing":
		if _end_triggered:
			return
		_end_triggered = true
		if engine.outcome == "defeat" and not _sand_table_replay:
			var retry_ctx: Dictionary = _initial_ctx.duplicate(true)
			retry_ctx.erase("war_id")
			retry_ctx.erase("return_map")
			SceneRouter.goto_war_battle(engine.war_id, _return_map, retry_ctx)
		else:
			SceneRouter.goto_map(_return_map, "return")
		return
	_turn_busy = true
	AudioManager.play_sfx("sfx_war_horn")
	_pending_move_undo.clear()
	_selected_uid = ""
	_reachable.clear()
	_update_undo_button()
	_update_action_buttons()
	var ai_events: Array[Dictionary] = engine.end_player_turn()
	for pu in engine.units:
		if str(pu.get("side", "")) == "player" and bool(pu.get("alive", false)):
			pu["moved"] = false
	_check_end()
	_render_grid()
	for ev in ai_events:
		if bool(ev.get("flanked", false)):
			var tpos: Vector2i = ev.get("target_pos", Vector2i(-1, -1))
			if tpos.x >= 0:
				_spawn_grid_popup(tpos, "FLANK! +25%", Color(1.0, 0.56, 0.22, 1.0), 20, -16.0)
	_turn_busy = false
	if engine.outcome == "ongoing":
		_snap_cursor_to_first_ready_ally()
	elif _hovered_pos.x >= 0:
		_update_preview(_hovered_pos)


func _check_end() -> void:
	if engine.outcome == "victory":
		_pending_move_undo.clear()
		_update_undo_button()
		_update_action_buttons()
		if not _sand_table_replay and engine.war_id != "":
			GameState.set_flag("flag_" + engine.war_id + "_won", true)
			GameState.set_flag("flag_" + engine.war_id + "_completed", true)
		AudioManager.play_bgm("bgm_victory", 0.25)
		_end_btn.text = "SAND-TABLE VICTORY! (+%dP) Return →" % ArmyEngine.REPLAY_DRILL_STIPEND if _sand_table_replay else "CAMPAIGN VICTORY! Continue →"
		_end_btn.focus_mode = Control.FOCUS_ALL
		_end_btn.call_deferred("grab_focus")
	elif engine.outcome == "defeat":
		_pending_move_undo.clear()
		_update_undo_button()
		_update_action_buttons()
		if not _sand_table_replay and engine.war_id != "":
			GameState.flags.erase("flag_" + engine.war_id + "_completed")
			GameState.flags.erase("flag_" + engine.war_id + "_won")
		AudioManager.play_bgm("bgm_gameover", 0.25)
		_end_btn.text = "SAND-TABLE DEFEAT — Return →" if _sand_table_replay else "⚔ Retry War Battle"
		_end_btn.focus_mode = Control.FOCUS_ALL
		_end_btn.call_deferred("grab_focus")
