extends Control
## Dramatic 1v1 Suikoden II Tactical Duel Scene with full-height side-by-side clash staging,
## Kaelen & opponent sprites + portraits, opening/victory/defeat/mercy dialogue,
## animated clash flash & screen shake, stance-triangle reminder, and subtle Twin Seals ember pulse.

var engine: DuelEngine = DuelEngine.new()
var _ctx: Dictionary = {}
var _is_exhibition: bool = false
var _return_map: String = "fortress_courtyard"
var _busy: bool = false
var _headless: bool = false
var _in_opening: bool = false

var _stage: Control
var _fx_layer: Control
var _vfx_layer: DuelVFXLayer
var _clash_flash: ColorRect
var _stage_shake_tween: Tween = null
var _p_idle_tween: Tween = null
var _e_idle_tween: Tween = null
var _flash_tween: Tween = null
var _active_tweens: Array[Tween] = []


class DuelVFXLayer extends Control:
	var _headless_mode: bool = false
	var _slashes: Array = []
	var _rings: Array = []
	var _sparks: Array = []
	var _embers: Array = []
	var _mercy_level: int = 0
	var _ember_accum: float = 0.0
	var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

	func _ready() -> void:
		_headless_mode = DisplayServer.get_name() == "headless"
		_rng.randomize()
		mouse_filter = MOUSE_FILTER_IGNORE

	func set_mercy_ember_level(level: int) -> void:
		_mercy_level = clampi(level, 0, 3)
		if _headless_mode:
			_embers.clear()
			return
		if _mercy_level == 0:
			_embers.clear()
			queue_redraw()
		else:
			var burst_n: int = 10 + _mercy_level * 8
			for _i in range(burst_n):
				_spawn_single_ember(true)
			queue_redraw()

	func spawn_clash_burst(center: Vector2, is_wild: bool, is_counter: bool) -> void:
		if _headless_mode:
			return
		var slash_col: Color = Color(1.0, 0.45, 0.22, 1.0) if is_wild else (Color(0.55, 0.94, 1.0, 1.0) if is_counter else Color(1.0, 0.94, 0.65, 1.0))
		var slash_len: float = 152.0 if is_wild else 118.0
		_slashes.append({
			"pos": center,
			"angle": -0.62,
			"length": slash_len,
			"width": 7.0 if is_wild else 5.0,
			"color": slash_col,
			"age": 0.0,
			"life": 0.30,
		})
		_slashes.append({
			"pos": center + Vector2(8.0, -6.0),
			"angle": 0.56,
			"length": slash_len * 0.86,
			"width": 5.5 if is_wild else 4.0,
			"color": Color(1.0, 0.98, 0.90, 1.0),
			"age": 0.0,
			"life": 0.26,
		})
		var spark_count: int = 24 if is_wild else 16
		for _i in range(spark_count):
			var ang: float = _rng.randf_range(0.0, TAU)
			var spd: float = _rng.randf_range(160.0, 440.0 if is_wild else 320.0)
			var scol: Color = Color(1.0, 0.62, 0.24, 1.0) if (is_wild and _rng.randf() < 0.5) else (Color(0.65, 0.95, 1.0, 1.0) if (is_counter and _rng.randf() < 0.45) else Color(1.0, 0.95, 0.62, 1.0))
			_sparks.append({
				"pos": center + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 10.0)),
				"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 40.0),
				"size": _rng.randf_range(2.5, 5.2),
				"color": scol,
				"age": 0.0,
				"life": _rng.randf_range(0.24, 0.46),
			})
		queue_redraw()

	func spawn_shield_ring(center: Vector2, is_parry: bool) -> void:
		if _headless_mode:
			return
		_rings.append({
			"pos": center,
			"r0": 26.0,
			"r1": 108.0 if is_parry else 86.0,
			"width": 5.0 if is_parry else 3.5,
			"color": Color(0.45, 0.92, 1.0, 0.95),
			"sides": 6,
			"age": 0.0,
			"life": 0.38,
		})
		if is_parry:
			_rings.append({
				"pos": center,
				"r0": 18.0,
				"r1": 134.0,
				"width": 3.5,
				"color": Color(1.0, 0.90, 0.44, 0.95),
				"sides": 24,
				"age": 0.0,
				"life": 0.44,
			})
			for i in range(12):
				var ang: float = (TAU / 12.0) * float(i)
				_sparks.append({
					"pos": center + Vector2(cos(ang) * 28.0, sin(ang) * 28.0),
					"vel": Vector2(cos(ang) * 240.0, sin(ang) * 240.0),
					"size": 3.8,
					"color": Color(0.75, 0.98, 1.0, 1.0),
					"age": 0.0,
					"life": 0.34,
				})
		queue_redraw()

	func spawn_mercy_burst(center: Vector2) -> void:
		if _headless_mode:
			return
		_rings.append({
			"pos": center,
			"r0": 24.0,
			"r1": 280.0,
			"width": 6.0,
			"color": Color(1.0, 0.90, 0.46, 0.95),
			"sides": 32,
			"age": 0.0,
			"life": 0.78,
		})
		_rings.append({
			"pos": center,
			"r0": 12.0,
			"r1": 190.0,
			"width": 4.0,
			"color": Color(1.0, 0.98, 0.80, 0.95),
			"sides": 8,
			"age": 0.0,
			"life": 0.65,
		})
		for _i in range(42):
			var ang: float = _rng.randf_range(0.0, TAU)
			var spd: float = _rng.randf_range(90.0, 310.0)
			_sparks.append({
				"pos": center,
				"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 35.0),
				"size": _rng.randf_range(3.0, 6.2),
				"color": Color(1.0, _rng.randf_range(0.80, 0.96), _rng.randf_range(0.32, 0.64), 1.0),
				"age": 0.0,
				"life": _rng.randf_range(0.55, 0.95),
			})
		queue_redraw()

	func _spawn_single_ember(initial: bool) -> void:
		var band_x: float = _rng.randf_range(220.0, 1060.0)
		if _mercy_level == 1 and _rng.randf() < 0.65:
			band_x = _rng.randf_range(240.0, 760.0)
		var start_y: float = _rng.randf_range(270.0, 480.0) if initial else _rng.randf_range(440.0, 495.0)
		_embers.append({
			"pos": Vector2(band_x, start_y),
			"vx": _rng.randf_range(-18.0, 18.0),
			"vy": _rng.randf_range(-68.0, -34.0) * (1.0 + float(_mercy_level - 1) * 0.22),
			"phase": _rng.randf_range(0.0, TAU),
			"size": _rng.randf_range(2.2, 4.4 + float(_mercy_level) * 0.7),
			"age": _rng.randf_range(0.0, 0.6) if initial else 0.0,
			"life": _rng.randf_range(1.4, 2.5),
		})

	func _process(delta: float) -> void:
		if _headless_mode:
			return
		var dirty: bool = false
		if _mercy_level > 0:
			var rate: float = 10.0 if _mercy_level == 1 else (22.0 if _mercy_level == 2 else 36.0)
			_ember_accum += delta * rate
			while _ember_accum >= 1.0:
				_ember_accum -= 1.0
				if _embers.size() < 90:
					_spawn_single_ember(false)
			dirty = true

		var next_slashes: Array = []
		for s_var in _slashes:
			var s: Dictionary = s_var
			s["age"] = float(s["age"]) + delta
			if float(s["age"]) < float(s["life"]):
				next_slashes.append(s)
				dirty = true
		if next_slashes.size() != _slashes.size():
			dirty = true
		_slashes = next_slashes

		var next_rings: Array = []
		for r_var in _rings:
			var r: Dictionary = r_var
			r["age"] = float(r["age"]) + delta
			if float(r["age"]) < float(r["life"]):
				next_rings.append(r)
				dirty = true
		if next_rings.size() != _rings.size():
			dirty = true
		_rings = next_rings

		var next_sparks: Array = []
		for sp_var in _sparks:
			var sp: Dictionary = sp_var
			var age: float = float(sp["age"]) + delta
			if age < float(sp["life"]):
				var vel: Vector2 = sp["vel"]
				vel.y += 320.0 * delta
				sp["vel"] = vel
				var pos: Vector2 = sp["pos"]
				sp["pos"] = pos + vel * delta
				sp["age"] = age
				next_sparks.append(sp)
				dirty = true
		if next_sparks.size() != _sparks.size():
			dirty = true
		_sparks = next_sparks

		var next_embers: Array = []
		for em_var in _embers:
			var em: Dictionary = em_var
			var age: float = float(em["age"]) + delta
			if age < float(em["life"]):
				var pos: Vector2 = em["pos"]
				var sway: float = sin(age * 3.4 + float(em["phase"])) * 18.0
				pos.x += (float(em["vx"]) + sway) * delta
				pos.y += float(em["vy"]) * delta
				em["pos"] = pos
				em["age"] = age
				next_embers.append(em)
				dirty = true
		if next_embers.size() != _embers.size():
			dirty = true
		_embers = next_embers

		if dirty:
			queue_redraw()

	func _draw() -> void:
		if _headless_mode:
			return
		for em_var in _embers:
			var em: Dictionary = em_var
			var t: float = clampf(float(em["age"]) / maxf(0.01, float(em["life"])), 0.0, 1.0)
			var alpha: float = sin(t * PI) * (0.55 if _mercy_level == 1 else 0.88)
			var pos: Vector2 = em["pos"]
			var sz: float = float(em["size"])
			draw_circle(pos, sz * 1.9, Color(1.0, 0.72, 0.24, alpha * 0.28))
			draw_circle(pos, sz, Color(1.0, 0.90, 0.48, alpha))
			draw_circle(pos, sz * 0.45, Color(1.0, 0.98, 0.85, alpha))

		for r_var in _rings:
			var r: Dictionary = r_var
			var t: float = clampf(float(r["age"]) / maxf(0.01, float(r["life"])), 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 2.2)
			var rad: float = lerpf(float(r["r0"]), float(r["r1"]), ease_t)
			var col: Color = r["color"]
			col.a *= (1.0 - t)
			var pos: Vector2 = r["pos"]
			var sides: int = int(r["sides"])
			var w: float = maxf(1.2, float(r["width"]) * (1.0 - t * 0.55))
			var pts: PackedVector2Array = PackedVector2Array()
			for i in range(sides + 1):
				var a: float = (TAU / float(sides)) * float(i) + t * 0.4
				pts.append(pos + Vector2(cos(a) * rad, sin(a) * rad))
			draw_polyline(pts, col, w, true)
			var glow_col: Color = col
			glow_col.a *= 0.35
			draw_polyline(pts, glow_col, w * 2.4, true)

		for s_var in _slashes:
			var s: Dictionary = s_var
			var t: float = clampf(float(s["age"]) / maxf(0.01, float(s["life"])), 0.0, 1.0)
			var alpha: float = 1.0 - t
			var pos: Vector2 = s["pos"]
			var ang: float = float(s["angle"])
			var half_len: float = float(s["length"]) * (0.45 + 0.65 * minf(1.0, t * 3.0)) * 0.5
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var p0: Vector2 = pos - dir * half_len
			var p1: Vector2 = pos + dir * half_len
			var col: Color = s["color"]
			var glow: Color = Color(col.r, col.g, col.b, alpha * 0.45)
			var core: Color = Color(1.0, 0.99, 0.94, alpha)
			draw_line(p0, p1, glow, float(s["width"]) * 3.0 * (1.0 - t * 0.4), true)
			draw_line(p0, p1, Color(col.r, col.g, col.b, alpha), float(s["width"]) * (1.0 - t * 0.45), true)
			draw_line(p0.lerp(p1, 0.15), p0.lerp(p1, 0.85), core, maxf(1.5, float(s["width"]) * 0.45), true)

		for sp_var in _sparks:
			var sp: Dictionary = sp_var
			var t: float = clampf(float(sp["age"]) / maxf(0.01, float(sp["life"])), 0.0, 1.0)
			var alpha: float = 1.0 - t
			var pos: Vector2 = sp["pos"]
			var vel: Vector2 = sp["vel"]
			var col: Color = sp["color"]
			col.a = alpha
			var tail: Vector2 = pos - vel.normalized() * minf(22.0, vel.length() * 0.045)
			draw_line(tail, pos, col, maxf(1.4, float(sp["size"]) * 0.72), true)
			draw_circle(pos, float(sp["size"]) * 0.55, Color(1.0, 1.0, 0.95, alpha))

var _p_bar: ProgressBar
var _p_hp_lbl: Label
var _e_bar: ProgressBar
var _e_hp_lbl: Label
var _round_lbl: Label

var _p_sprite_box: Control
var _p_sprite: TextureRect
var _p_base_pos: Vector2 = Vector2(210.0, 290.0)

var _e_sprite_box: Control
var _e_sprite: TextureRect
var _e_base_pos: Vector2 = Vector2(900.0, 290.0)

var _mercy_aura_root: Control
var _mercy_ring_outer: Panel
var _mercy_ring_inner: Panel
var _mercy_whisper_lbl: Label
var _mercy_pulse_tween: Tween = null

var _tell_panel: PanelContainer
var _tell_speaker_lbl: Label
var _tell_lbl: Label
var _flawless_badge_panel: PanelContainer
var _flawless_badge_lbl: Label
var _flawless_badge_tween: Tween = null
var _stance_banner: Label
var _clash_banner_panel: PanelContainer
var _clash_banner_lbl: Label
var _clash_banner_tween: Tween = null

var _clash_lbl: Label
var _btn_box: HBoxContainer
var _prelude_btn: Button = null
var _conclusion_btn: Button = null
var _stance_buttons: Array[Button] = []
var _last_stance_idx: int = 0
var _conclusion_triggered: bool = false


func _exit_tree() -> void:
	_stance_buttons.clear()
	_prelude_btn = null
	_conclusion_btn = null
	_kill_tween(_stage_shake_tween)
	_stage_shake_tween = null
	_kill_tween(_p_idle_tween)
	_p_idle_tween = null
	_kill_tween(_e_idle_tween)
	_e_idle_tween = null
	_kill_tween(_mercy_pulse_tween)
	_mercy_pulse_tween = null
	_kill_tween(_flawless_badge_tween)
	_flawless_badge_tween = null
	_kill_tween(_clash_banner_tween)
	_clash_banner_tween = null
	_kill_tween(_flash_tween)
	_flash_tween = null
	for tw: Tween in _active_tweens:
		_kill_tween(tw)
	_active_tweens.clear()
	_kill_bar_trail_tween(_p_bar)
	_kill_bar_trail_tween(_e_bar)


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()


func _track_tween(tw: Tween) -> Tween:
	var pruned: Array[Tween] = []
	for existing: Tween in _active_tweens:
		if existing != null and existing.is_valid():
			pruned.append(existing)
	_active_tweens = pruned
	if tw != null:
		_active_tweens.append(tw)
	return tw


func _kill_bar_trail_tween(bar: ProgressBar) -> void:
	if bar != null and is_instance_valid(bar) and bar.has_meta("trail_tween"):
		var prev_tw_v: Variant = bar.get_meta("trail_tween")
		if prev_tw_v is Tween:
			_kill_tween(prev_tw_v as Tween)
		bar.remove_meta("trail_tween")


static func get_clash_callout_info(p_stance: String, e_stance: String, is_mercy_finale: bool = false) -> Dictionary:
	if is_mercy_finale:
		return {
			"text": "✦ MERCY UNDER THE WILLOW ✦",
			"accent": Color(1.0, 0.92, 0.44, 1.0),
			"bg": Color(0.24, 0.16, 0.04, 0.95),
		}
	if (p_stance == "attack" and e_stance == "wild") or (e_stance == "attack" and p_stance == "wild"):
		var p_won: bool = p_stance == "attack"
		return {
			"text": "★ STEEL COUNTER! ★",
			"accent": Color(1.0, 0.88, 0.34, 1.0) if p_won else Color(1.0, 0.56, 0.34, 1.0),
			"bg": Color(0.18, 0.13, 0.05, 0.94) if p_won else Color(0.22, 0.08, 0.08, 0.94),
		}
	if (p_stance == "defend" and e_stance == "attack") or (e_stance == "defend" and p_stance == "attack"):
		var p_won: bool = p_stance == "defend"
		return {
			"text": "◈ IRON PARRY! ◈",
			"accent": Color(0.46, 0.92, 1.0, 1.0) if p_won else Color(0.68, 0.80, 1.0, 1.0),
			"bg": Color(0.06, 0.15, 0.22, 0.94) if p_won else Color(0.14, 0.10, 0.20, 0.94),
		}
	if (p_stance == "wild" and e_stance == "defend") or (e_stance == "wild" and p_stance == "defend"):
		var p_won: bool = p_stance == "wild"
		return {
			"text": "◆ GUARD BREAKER! ◆",
			"accent": Color(1.0, 0.54, 0.24, 1.0) if p_won else Color(1.0, 0.36, 0.32, 1.0),
			"bg": Color(0.24, 0.09, 0.04, 0.95) if p_won else Color(0.26, 0.05, 0.07, 0.95),
		}
	return {
		"text": "⚔ BLADE LOCK! ⚔",
		"accent": Color(0.92, 0.88, 0.98, 1.0),
		"bg": Color(0.12, 0.10, 0.18, 0.94),
	}


static func get_clash_callout_text(p_stance: String, e_stance: String, is_mercy_finale: bool = false) -> String:
	var info: Dictionary = get_clash_callout_info(p_stance, e_stance, is_mercy_finale)
	return str(info.get("text", "⚔ BLADE LOCK! ⚔"))


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_ctx = SceneRouter.pending_context.duplicate(true)
	var duel_id: String = str(_ctx.get("duel_id", "duel_01"))
	_is_exhibition = bool(_ctx.get("exhibition", false)) or bool(_ctx.get("sparring", false))
	var default_ret: String = "fortress_courtyard" if _is_exhibition else GameState.current_map
	_return_map = str(_ctx.get("return_map", default_ret))
	if not _is_exhibition and str(_ctx.get("scene_id", "")) != "":
		_clear_duel_story_flags(duel_id)
	engine.start_duel(duel_id, _is_exhibition)
	AudioManager.play_bgm(str(engine.duel_data.get("bgm", "bgm_duel_oath")), 0.3)
	_build_ui()
	if not resized.is_connected(_on_duel_resized):
		resized.connect(_on_duel_resized)
	_relayout_duel_stage()
	_refresh_bars()

	var opening: String = str(engine.duel_data.get("opening_dialogue", ""))
	if opening != "":
		_show_opening_state(opening)
	else:
		_enter_fighting_state()


func _clear_duel_story_flags(did: String) -> void:
	match did:
		"duel_03":
			GameState.flags.erase("flag_duel_03_won")
		"duel_04":
			GameState.flags.erase("flag_duel_04_parley_completed")
		"duel_05":
			GameState.flags.erase("flag_malakor_defeated")
			GameState.flags.erase("flag_duel_05_won")
			GameState.flags.erase("flag_night_raid_completed")
		"duel_06":
			GameState.flags.erase("flag_duel_06_cassian_honored")
		"duel_07":
			GameState.flags.erase("flag_duel_07_resolved")
			GameState.flags.erase("flag_duel_07_curse_shattered")


func _apply_duel_victory_flags(did: String) -> void:
	match did:
		"duel_03":
			GameState.set_flag("flag_duel_03_won", true)
		"duel_04":
			GameState.set_flag("flag_duel_04_parley_completed", true)
		"duel_05":
			GameState.set_flag("flag_malakor_defeated", true)
			GameState.set_flag("flag_duel_05_won", true)
			GameState.set_flag("flag_night_raid_completed", true)
			if GameState.current_chapter == "ch11_night_raid_vanguard":
				QuestGraphEngine.complete_current_chapter()
		"duel_06":
			GameState.set_flag("flag_duel_06_cassian_honored", true)
		"duel_07":
			GameState.set_flag("flag_duel_07_resolved", true)


func _is_confirm_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo or kev.ctrl_pressed or kev.meta_pressed or kev.alt_pressed:
			return false
		var kc: Key = kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode
		if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			return true
		if InputMap.has_action("confirm") and event.is_action_pressed("confirm"):
			return true
		return event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")
	if InputMap.has_action("confirm") and event.is_action_pressed("confirm"):
		return true
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	var vp: Viewport = get_viewport()
	if _in_opening:
		if _is_confirm_event(event):
			_begin_duel_from_prelude()
			if vp != null:
				vp.set_input_as_handled()
		return
	if engine.outcome != "ongoing":
		if _is_confirm_event(event):
			_trigger_conclusion_action()
			if vp != null:
				vp.set_input_as_handled()
		return

	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and not kev.ctrl_pressed and not kev.meta_pressed and not kev.alt_pressed:
			var kc: Key = kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode
			match kc:
				KEY_1, KEY_KP_1:
					_last_stance_idx = 0
					_choose_stance("attack")
					if vp != null:
						vp.set_input_as_handled()
					return
				KEY_2, KEY_KP_2:
					_last_stance_idx = 1
					_choose_stance("defend")
					if vp != null:
						vp.set_input_as_handled()
					return
				KEY_3, KEY_KP_3:
					_last_stance_idx = 2
					_choose_stance("wild")
					if vp != null:
						vp.set_input_as_handled()
					return

	if not _stance_buttons.is_empty():
		var is_nav: bool = (
			event.is_action_pressed("ui_left")
			or event.is_action_pressed("ui_right")
			or event.is_action_pressed("move_left")
			or event.is_action_pressed("move_right")
		)
		if is_nav and vp != null:
			var owner_ctrl: Control = vp.gui_get_focus_owner()
			var has_stance_focus: bool = owner_ctrl is Button and _stance_buttons.has(owner_ctrl as Button)
			if not has_stance_focus:
				var idx: int = clampi(_last_stance_idx, 0, _stance_buttons.size() - 1)
				var target_b: Button = _stance_buttons[idx]
				if is_instance_valid(target_b) and not target_b.disabled:
					target_b.grab_focus()
					vp.set_input_as_handled()


func _clear_btn_box() -> void:
	_stance_buttons.clear()
	_prelude_btn = null
	_conclusion_btn = null
	if _btn_box == null or not is_instance_valid(_btn_box):
		return
	for c in _btn_box.get_children():
		if c is CanvasItem:
			(c as CanvasItem).visible = false
		c.queue_free()


func _safe_grab_focus(btn: Button) -> void:
	if not is_inside_tree():
		return
	if btn != null and is_instance_valid(btn) and btn.is_inside_tree() and btn.visible and not btn.disabled:
		btn.grab_focus()


func _begin_duel_from_prelude() -> void:
	if not _in_opening or _busy:
		return
	AudioManager.play_sfx("sfx_duel_clash")
	_enter_fighting_state()


func _trigger_conclusion_action() -> void:
	if _busy or _conclusion_triggered or engine.outcome == "ongoing":
		return
	if _conclusion_btn != null and is_instance_valid(_conclusion_btn) and not _conclusion_btn.disabled:
		_conclusion_btn.pressed.emit()


func _build_ui() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.texture = DataRegistry.get_backdrop_texture(str(engine.duel_data.get("backdrop", "bg_willow_shrine")))
	add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.03, 0.08, 0.38)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)

	# Full-height Clash Stage (shakes on impact)
	_stage = Control.new()
	_stage.set_anchors_preset(PRESET_FULL_RECT)
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_stage)

	_build_twin_seals_aura()
	_build_fighter_sprites()

	# Top HP Bars + Portraits + Center Duel Crest (framed cleanly beneath 28px letterbox bar)
	var top: HBoxContainer = HBoxContainer.new()
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_right = -28
	top.offset_top = 34
	top.offset_bottom = 136
	top.add_theme_constant_override("separation", 16)
	add_child(top)

	var p_card: PanelContainer = _make_duelist_card(
		"Kaelen Vance",
		"Bearer of the Seal of Ember",
		DataRegistry.get_portrait_texture("kaelen"),
		true
	)
	top.add_child(p_card)

	var crest: PanelContainer = PanelContainer.new()
	crest.custom_minimum_size = Vector2(210, 0)
	crest.add_theme_stylebox_override("panel", _make_compact_style(Color(0.11, 0.07, 0.14, 0.94), UITheme.BORDER_GOLD, 6, 2, 10, 8))
	top.add_child(crest)

	var crest_vb: VBoxContainer = VBoxContainer.new()
	crest_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	crest_vb.add_theme_constant_override("separation", 4)
	crest.add_child(crest_vb)

	var duel_title_lbl: Label = UITheme.make_label(str(engine.duel_data.get("title", "1v1 Duel")), 14, UITheme.TEXT_GOLD)
	duel_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	duel_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crest_vb.add_child(duel_title_lbl)

	_round_lbl = _make_outlined_label("PRELUDE", 18, UITheme.TEXT_CREAM, 3)
	_round_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crest_vb.add_child(_round_lbl)

	var opp_id: String = str(engine.duel_data.get("opponent_id", "soren"))
	var opp_name: String = str(engine.duel_data.get("opponent_name", "Rival"))
	var opp_title: String = str(engine.duel_data.get("opponent_title", "Duelist"))
	var e_card: PanelContainer = _make_duelist_card(
		opp_name,
		opp_title,
		_load_opponent_portrait(opp_id),
		false
	)
	top.add_child(e_card)

	# Upper-Center Spoken Tell / Dialogue Box (leaves full side-by-side fighter stage visible!)
	_tell_panel = PanelContainer.new()
	UITheme.style_panel(_tell_panel, UITheme.BORDER_CRIMSON)
	_tell_panel.set_anchors_preset(PRESET_TOP_WIDE)
	_tell_panel.offset_left = 190
	_tell_panel.offset_right = -190
	_tell_panel.offset_top = 144
	_tell_panel.offset_bottom = 258
	add_child(_tell_panel)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.alignment = BoxContainer.ALIGNMENT_CENTER
	tvb.add_theme_constant_override("separation", 6)
	_tell_panel.add_child(tvb)

	_tell_speaker_lbl = UITheme.make_label("%s speaks before striking:" % opp_name, 14, UITheme.TEXT_MUTED)
	_tell_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tvb.add_child(_tell_speaker_lbl)

	_tell_lbl = _make_outlined_label("", 21, UITheme.TEXT_GOLD, 3)
	_tell_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tell_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(_tell_lbl)

	# Gleaming Gold Flawless Victory Honor Badge (shown on Duel Victory with >=80% HP or True Oath mercy)
	_flawless_badge_panel = PanelContainer.new()
	_flawless_badge_panel.name = "FlawlessVictoryBadge"
	_flawless_badge_panel.add_theme_stylebox_override("panel", _make_compact_style(Color(0.26, 0.17, 0.03, 0.96), Color(1.0, 0.88, 0.34, 1.0), 14, 2, 18, 5))
	_flawless_badge_panel.set_anchors_preset(PRESET_TOP_WIDE)
	_flawless_badge_panel.offset_left = 370
	_flawless_badge_panel.offset_right = -370
	_flawless_badge_panel.offset_top = 262
	_flawless_badge_panel.offset_bottom = 298
	_flawless_badge_panel.visible = false
	_flawless_badge_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_flawless_badge_panel)

	_flawless_badge_lbl = _make_outlined_label("★ FLAWLESS VICTORY ★", 16, Color(1.0, 0.92, 0.42, 1.0), 3)
	_flawless_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flawless_badge_panel.add_child(_flawless_badge_lbl)

	# Center Stance Matchup Flash Banner
	_stance_banner = _make_outlined_label("", 24, Color(1.0, 0.92, 0.56, 1.0), 5)
	_stance_banner.set_anchors_preset(PRESET_CENTER)
	_stance_banner.offset_left = -360
	_stance_banner.offset_right = 360
	_stance_banner.offset_top = -24
	_stance_banner.offset_bottom = 24
	_stance_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stance_banner.visible = false
	_stance_banner.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_stance_banner)

	# Bounded Floating Round Clash Callout Banner (centered cleanly inside 1280x720)
	_clash_banner_panel = PanelContainer.new()
	_clash_banner_panel.name = "RoundClashCalloutBanner"
	_clash_banner_panel.add_theme_stylebox_override("panel", _make_compact_style(Color(0.14, 0.10, 0.20, 0.94), UITheme.BORDER_GOLD, 12, 2, 18, 8))
	_clash_banner_panel.set_anchors_preset(PRESET_TOP_WIDE)
	_clash_banner_panel.offset_left = 350
	_clash_banner_panel.offset_right = -350
	_clash_banner_panel.offset_top = 390
	_clash_banner_panel.offset_bottom = 442
	_clash_banner_panel.visible = false
	_clash_banner_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clash_banner_panel)

	_clash_banner_lbl = _make_outlined_label("", 20, UITheme.TEXT_GOLD, 4)
	_clash_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clash_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clash_banner_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_clash_banner_panel.add_child(_clash_banner_lbl)

	# Floating FX Layer, Procedural Clash VFX Layer & Full-Screen Clash Flash
	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	_vfx_layer = DuelVFXLayer.new()
	_vfx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.add_child(_vfx_layer)

	_clash_flash = ColorRect.new()
	_clash_flash.set_anchors_preset(PRESET_FULL_RECT)
	_clash_flash.color = Color(1.0, 0.96, 0.85, 0.0)
	_clash_flash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clash_flash)

	# Bottom Command + Stance Triangle + Clash Result Panel (framed cleanly above 28px letterbox bar)
	var bot: PanelContainer = PanelContainer.new()
	bot.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_DARK, UITheme.BORDER_GOLD, 6, 2, 18, 12))
	bot.set_anchors_preset(PRESET_BOTTOM_WIDE)
	bot.offset_left = 48
	bot.offset_right = -48
	bot.offset_top = -208
	bot.offset_bottom = -34
	add_child(bot)

	var bvb: VBoxContainer = VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 8)
	bot.add_child(bvb)

	_clash_lbl = UITheme.make_label("", 17, UITheme.TEXT_CREAM)
	_clash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clash_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bvb.add_child(_clash_lbl)

	# Crisp Stance-Triangle Reminder Strip
	var tri_panel: PanelContainer = PanelContainer.new()
	tri_panel.add_theme_stylebox_override("panel", _make_compact_style(Color(0.10, 0.08, 0.15, 0.90), Color(0.55, 0.45, 0.25, 0.8), 4, 1, 10, 4))
	bvb.add_child(tri_panel)

	var tri_lbl: Label = UITheme.make_label("⚔ ATTACK beats WILD    •    ◆ WILD breaks DEFEND    •    ◈ DEFEND counters ATTACK", 13, UITheme.TEXT_GOLD)
	tri_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tri_panel.add_child(tri_lbl)

	_btn_box = HBoxContainer.new()
	_btn_box.add_theme_constant_override("separation", 14)
	bvb.add_child(_btn_box)

	_build_letterbox_bars()


func _on_duel_resized() -> void:
	if size.x < 320.0 or size.y < 240.0:
		return
	_relayout_duel_stage()


func _relayout_duel_stage() -> void:
	var vp_w: float = size.x if size.x > 100.0 else 1280.0
	var vp_h: float = size.y if size.y > 100.0 else 720.0
	var stage_y: float = clampf((240.0 + (vp_h - 216.0)) * 0.5 - 102.0, 250.0, vp_h - 320.0)

	_p_base_pos = Vector2(vp_w * 0.165, stage_y)
	_e_base_pos = Vector2(vp_w * 0.835 - 196.0, stage_y)

	if not _busy:
		if _p_sprite_box != null and is_instance_valid(_p_sprite_box):
			_p_sprite_box.position = _p_base_pos
		if _e_sprite_box != null and is_instance_valid(_e_sprite_box):
			_e_sprite_box.position = _e_base_pos

	if _mercy_aura_root != null and is_instance_valid(_mercy_aura_root):
		_mercy_aura_root.position = Vector2(vp_w * 0.5 - 100.0, stage_y)

	if _clash_banner_panel != null and is_instance_valid(_clash_banner_panel):
		var banner_w: float = minf(580.0, vp_w - 120.0)
		var banner_h: float = 52.0
		var half_w: float = banner_w * 0.5
		var cy: float = stage_y + 90.0
		_clash_banner_panel.set_anchors_preset(PRESET_TOP_LEFT)
		_clash_banner_panel.offset_left = vp_w * 0.5 - half_w
		_clash_banner_panel.offset_right = vp_w * 0.5 + half_w
		_clash_banner_panel.offset_top = cy - banner_h * 0.5
		_clash_banner_panel.offset_bottom = cy + banner_h * 0.5


func _build_letterbox_bars() -> void:
	# Crisp 28px PS1 Suikoden II cinematic letterbox framing with 1px gold hairline borders
	var top_bar: ColorRect = ColorRect.new()
	top_bar.set_anchors_preset(PRESET_TOP_WIDE)
	top_bar.offset_top = 0
	top_bar.offset_bottom = 28
	top_bar.color = Color(0.03, 0.02, 0.05, 0.96)
	top_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(top_bar)

	var top_line: ColorRect = ColorRect.new()
	top_line.set_anchors_preset(PRESET_BOTTOM_WIDE)
	top_line.offset_top = -1
	top_line.offset_bottom = 0
	top_line.color = UITheme.BORDER_GOLD
	top_line.mouse_filter = MOUSE_FILTER_IGNORE
	top_bar.add_child(top_line)

	var bot_bar: ColorRect = ColorRect.new()
	bot_bar.set_anchors_preset(PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -28
	bot_bar.offset_bottom = 0
	bot_bar.color = Color(0.03, 0.02, 0.05, 0.96)
	bot_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bot_bar)

	var bot_line: ColorRect = ColorRect.new()
	bot_line.set_anchors_preset(PRESET_TOP_WIDE)
	bot_line.offset_top = 0
	bot_line.offset_bottom = 1
	bot_line.color = UITheme.BORDER_GOLD
	bot_line.mouse_filter = MOUSE_FILTER_IGNORE
	bot_bar.add_child(bot_line)


func _build_fighter_sprites() -> void:
	# Left Fighter: Kaelen Vance facing right
	_p_sprite_box = Control.new()
	_p_sprite_box.position = _p_base_pos
	_p_sprite_box.size = Vector2(184.0, 204.0)
	_stage.add_child(_p_sprite_box)

	var p_shadow: Panel = _make_ground_shadow(136.0, 24.0)
	p_shadow.position = Vector2(24.0, 166.0)
	_p_sprite_box.add_child(p_shadow)

	_p_sprite = TextureRect.new()
	var p_tex_info: Dictionary = _load_hero_duel_sprite("kaelen", true)
	_p_sprite.texture = p_tex_info["texture"]
	_p_sprite.flip_h = bool(p_tex_info["flip_h"])
	_p_sprite.position = Vector2(8.0, 8.0)
	_p_sprite.size = Vector2(168.0, 168.0)
	_p_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_p_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_p_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_p_sprite_box.add_child(_p_sprite)

	var p_tag: Label = _make_outlined_label("KAELEN", 14, UITheme.TEXT_GOLD, 3)
	p_tag.position = Vector2(0.0, 182.0)
	p_tag.size = Vector2(184.0, 22.0)
	p_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p_sprite_box.add_child(p_tag)

	# Right Fighter: Opponent facing left
	var opp_id: String = str(engine.duel_data.get("opponent_id", "soren"))
	var opp_name: String = str(engine.duel_data.get("opponent_name", "Rival"))
	_e_sprite_box = Control.new()
	_e_sprite_box.position = _e_base_pos
	_e_sprite_box.size = Vector2(196.0, 204.0)
	_stage.add_child(_e_sprite_box)

	var e_shadow: Panel = _make_ground_shadow(142.0, 24.0)
	e_shadow.position = Vector2(26.0, 166.0)
	_e_sprite_box.add_child(e_shadow)

	_e_sprite = TextureRect.new()
	var opp_tex_info: Dictionary = _load_opponent_sprite(opp_id)
	_e_sprite.texture = opp_tex_info["texture"]
	_e_sprite.flip_h = bool(opp_tex_info["flip_h"])
	var opp_sz: float = 186.0 if bool(opp_tex_info["is_boss_sprite"]) else 168.0
	var opp_off: float = (196.0 - opp_sz) * 0.5
	_e_sprite.position = Vector2(opp_off, 176.0 - opp_sz)
	_e_sprite.size = Vector2(opp_sz, opp_sz)
	_e_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_e_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_e_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_e_sprite_box.add_child(_e_sprite)

	var e_tag: Label = _make_outlined_label(opp_name.to_upper(), 14, Color(1.0, 0.72, 0.70, 1.0), 3)
	e_tag.position = Vector2(-24.0, 182.0)
	e_tag.size = Vector2(244.0, 22.0)
	e_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_e_sprite_box.add_child(e_tag)

	# Subtle stance-breathing idle bob when live
	if not _headless:
		var p_y0: float = _p_sprite.position.y
		_p_idle_tween = create_tween()
		_p_idle_tween.set_loops()
		_p_idle_tween.tween_property(_p_sprite, "position:y", p_y0 - 4.0, 0.85).set_trans(Tween.TRANS_SINE)
		_p_idle_tween.tween_property(_p_sprite, "position:y", p_y0 + 1.0, 0.85).set_trans(Tween.TRANS_SINE)

		var e_y0: float = _e_sprite.position.y
		_e_idle_tween = create_tween()
		_e_idle_tween.set_loops()
		_e_idle_tween.tween_property(_e_sprite, "position:y", e_y0 + 1.0, 0.92).set_trans(Tween.TRANS_SINE)
		_e_idle_tween.tween_property(_e_sprite, "position:y", e_y0 - 4.0, 0.92).set_trans(Tween.TRANS_SINE)


func _build_twin_seals_aura() -> void:
	# Subtle poetic ember pulse around the Twin Seals on duel_07 when Kaelen defends (unspoiled!)
	_mercy_aura_root = Control.new()
	_mercy_aura_root.position = Vector2(540.0, 290.0)
	_mercy_aura_root.size = Vector2(200.0, 200.0)
	_mercy_aura_root.modulate.a = 0.0
	_mercy_aura_root.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.add_child(_mercy_aura_root)

	_mercy_ring_outer = Panel.new()
	_mercy_ring_outer.position = Vector2(24.0, 18.0)
	_mercy_ring_outer.size = Vector2(152.0, 152.0)
	var sb_out: StyleBoxFlat = StyleBoxFlat.new()
	sb_out.bg_color = Color(0.95, 0.62, 0.20, 0.14)
	sb_out.border_color = Color(1.0, 0.80, 0.36, 0.75)
	sb_out.set_border_width_all(3)
	sb_out.set_corner_radius_all(76)
	_mercy_ring_outer.add_theme_stylebox_override("panel", sb_out)
	_mercy_aura_root.add_child(_mercy_ring_outer)

	_mercy_ring_inner = Panel.new()
	_mercy_ring_inner.position = Vector2(52.0, 46.0)
	_mercy_ring_inner.size = Vector2(96.0, 96.0)
	var sb_in: StyleBoxFlat = StyleBoxFlat.new()
	sb_in.bg_color = Color(1.0, 0.85, 0.42, 0.18)
	sb_in.border_color = Color(1.0, 0.92, 0.64, 0.85)
	sb_in.set_border_width_all(2)
	sb_in.set_corner_radius_all(48)
	_mercy_ring_inner.add_theme_stylebox_override("panel", sb_in)
	_mercy_aura_root.add_child(_mercy_ring_inner)

	var sigil: Label = _make_outlined_label("✦  ✦", 26, Color(1.0, 0.90, 0.56, 0.95), 4)
	sigil.position = Vector2(0.0, 74.0)
	sigil.size = Vector2(200.0, 40.0)
	sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mercy_aura_root.add_child(sigil)

	_mercy_whisper_lbl = _make_outlined_label("", 13, Color(1.0, 0.88, 0.58, 0.95), 3)
	_mercy_whisper_lbl.position = Vector2(-120.0, 174.0)
	_mercy_whisper_lbl.size = Vector2(440.0, 26.0)
	_mercy_whisper_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mercy_aura_root.add_child(_mercy_whisper_lbl)


func _make_duelist_card(dname: String, dtitle: String, portrait_tex: Texture2D, is_player: bool) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	var bdr: Color = UITheme.BORDER_GOLD if is_player else UITheme.BORDER_CRIMSON
	pc.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_DARK, bdr, 6, 2, 12, 8))
	pc.size_flags_horizontal = SIZE_EXPAND_FILL

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pc.add_child(hb)

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.add_theme_stylebox_override("panel", _make_compact_style(Color(0.06, 0.05, 0.10, 1.0), bdr, 5, 2, 2, 2))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(82, 82)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = portrait_tex
	pt_frame.add_child(pt)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)

	var name_lbl: Label = UITheme.make_label(dname, 20, UITheme.TEXT_GOLD if is_player else Color(1.0, 0.78, 0.72))
	var title_lbl: Label = UITheme.make_label(dtitle, 12, UITheme.TEXT_MUTED)
	var bar: ProgressBar = _make_hp_bar(100, 100, not is_player)
	bar.custom_minimum_size = Vector2(0, 18)
	var hp_lbl: Label = UITheme.make_label("HP 0 / 0", 13, UITheme.TEXT_CREAM)

	if not is_player:
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	vb.add_child(name_lbl)
	vb.add_child(title_lbl)
	vb.add_child(bar)
	vb.add_child(hp_lbl)

	if is_player:
		hb.add_child(pt_frame)
		hb.add_child(vb)
		_p_bar = bar
		_p_hp_lbl = hp_lbl
	else:
		hb.add_child(vb)
		hb.add_child(pt_frame)
		_e_bar = bar
		_e_hp_lbl = hp_lbl
	return pc


func _show_opening_state(opening_text: String) -> void:
	_in_opening = true
	_round_lbl.text = "PRELUDE"
	UITheme.style_panel(_tell_panel, UITheme.BORDER_GOLD)
	_tell_speaker_lbl.text = str(engine.duel_data.get("title", "Before the Clash"))
	_tell_lbl.text = opening_text
	_clash_lbl.text = "Study your rival's stance and words. Every tell reveals their next move."

	_clear_btn_box()
	var start_btn: Button = Button.new()
	start_btn.text = "Draw Weapons — Begin Duel →"
	start_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(start_btn, UITheme.BORDER_GOLD)
	start_btn.pressed.connect(_begin_duel_from_prelude)
	_btn_box.add_child(start_btn)
	_prelude_btn = start_btn
	call_deferred("_safe_grab_focus", start_btn)


func _enter_fighting_state() -> void:
	_in_opening = false
	if _clash_banner_panel != null:
		_clash_banner_panel.visible = false
	var opp_name: String = str(engine.duel_data.get("opponent_name", "Rival"))
	UITheme.style_panel(_tell_panel, UITheme.BORDER_CRIMSON)
	_tell_speaker_lbl.text = "%s speaks before striking:" % opp_name
	var special_v: Variant = engine.duel_data.get("special_flags", {})
	var special_flags: Dictionary = special_v as Dictionary if typeof(special_v) == TYPE_DICTIONARY else {}
	if bool(special_flags.get("tutorial_hints", false)):
		_clash_lbl.text = "Tip: ALL-CAPS fury = WILD (use Attack) • Taunt/wait = DEFEND (use Wild) • Direct strike = ATTACK (use Defend)."
	else:
		_clash_lbl.text = "Read your opponent's tell and choose your stance!"
	_build_stance_buttons()
	_refresh_bars()
	_refresh_tell()


func _build_stance_buttons() -> void:
	_clear_btn_box()

	var defs: Array = [
		["[1] ⚔ ATTACK (Beats Wild)", "attack", UITheme.BORDER_GOLD],
		["[2] ◈ DEFEND (Counters Attack)", "defend", Color(0.42, 0.78, 0.96, 1.0)],
		["[3] ◆ WILD (Breaks Defend)", "wild", UITheme.BORDER_CRIMSON],
	]
	for i in range(defs.size()):
		var entry: Array = defs[i]
		var b: Button = Button.new()
		b.text = str(entry[0])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		var accent: Color = entry[2]
		UITheme.style_button(b, accent)
		var stance: String = str(entry[1])
		var stance_idx: int = i
		b.pressed.connect(func() -> void:
			_last_stance_idx = stance_idx
			_choose_stance(stance)
		)
		_btn_box.add_child(b)
		_stance_buttons.append(b)

	var n: int = _stance_buttons.size()
	for i in range(n):
		var cur_b: Button = _stance_buttons[i]
		var prev_b: Button = _stance_buttons[(i - 1 + n) % n]
		var next_b: Button = _stance_buttons[(i + 1) % n]
		cur_b.focus_neighbor_left = cur_b.get_path_to(prev_b)
		cur_b.focus_neighbor_right = cur_b.get_path_to(next_b)
		cur_b.focus_previous = cur_b.get_path_to(prev_b)
		cur_b.focus_next = cur_b.get_path_to(next_b)

	if not _stance_buttons.is_empty():
		var init_idx: int = clampi(_last_stance_idx, 0, _stance_buttons.size() - 1)
		call_deferred("_safe_grab_focus", _stance_buttons[init_idx])


func _choose_stance(stance: String) -> void:
	if _busy or _in_opening or engine.outcome != "ongoing":
		return
	_busy = true
	_set_buttons_disabled(true)

	var res: Dictionary = engine.resolve_round(stance)
	var enemy_stance: String = str(res.get("enemy_stance", "attack"))
	var p_dmg: int = int(res.get("player_damage_taken", 0))
	var e_dmg: int = int(res.get("enemy_damage_taken", 0))
	var clash_text: String = str(res.get("clash_text", ""))
	var is_mercy_finale: bool = engine.outcome == "mercy_true_ending"
	var is_decisive_finisher: bool = engine.outcome != "ongoing"

	if is_decisive_finisher:
		AudioManager.duck_bgm_briefly(1.2, -7.0)

	if is_mercy_finale:
		AudioManager.play_sfx("sfx_true_rune_ember")
	elif stance == "wild" or enemy_stance == "wild":
		AudioManager.play_sfx("sfx_duel_wild")
	elif stance == "defend" and enemy_stance == "attack":
		AudioManager.play_sfx("sfx_duel_parry")
	else:
		AudioManager.play_sfx("sfx_duel_clash")

	_clash_lbl.text = clash_text
	_show_clash_callout(stance, enemy_stance, is_mercy_finale)
	_update_mercy_aura()

	if not _headless:
		await _play_clash_animation(stance, enemy_stance, p_dmg, e_dmg, is_mercy_finale)
		if not is_inside_tree():
			return
	else:
		_refresh_bars(false)

	if engine.outcome != "ongoing":
		_show_conclusion()
	else:
		_refresh_tell()
		_set_buttons_disabled(false)
		if not _stance_buttons.is_empty():
			var restore_idx: int = clampi(_last_stance_idx, 0, _stance_buttons.size() - 1)
			var restore_b: Button = _stance_buttons[restore_idx]
			if is_instance_valid(restore_b):
				call_deferred("_safe_grab_focus", restore_b)
	_busy = false


func _show_clash_callout(p_stance: String, e_stance: String, is_mercy_finale: bool) -> void:
	if _clash_banner_panel == null or _clash_banner_lbl == null:
		return
	var info: Dictionary = get_clash_callout_info(p_stance, e_stance, is_mercy_finale)
	var callout_text: String = str(info.get("text", "⚔ BLADE LOCK! ⚔"))
	var accent_col: Color = info.get("accent", UITheme.BORDER_GOLD) as Color
	var bg_col: Color = info.get("bg", Color(0.14, 0.10, 0.20, 0.94)) as Color

	_clash_banner_lbl.text = callout_text
	_clash_banner_lbl.add_theme_color_override("font_color", accent_col)
	_clash_banner_panel.add_theme_stylebox_override("panel", _make_compact_style(bg_col, accent_col, 12, 2, 18, 8))
	_clash_banner_panel.visible = true
	_clash_banner_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_clash_banner_panel.scale = Vector2(1.0, 1.0)

	_kill_tween(_clash_banner_tween)
	_clash_banner_tween = null
	if _headless or not is_inside_tree():
		return

	_clash_banner_panel.pivot_offset = _clash_banner_panel.size * 0.5
	_clash_banner_panel.scale = Vector2(0.78, 0.78)
	var hold_sec: float = 1.15 if is_mercy_finale else 0.72
	var tw: Tween = create_tween()
	tw.tween_property(_clash_banner_panel, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_sec)
	tw.tween_property(_clash_banner_panel, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if _clash_banner_panel != null and is_instance_valid(_clash_banner_panel):
			_clash_banner_panel.visible = false
			_clash_banner_panel.modulate.a = 1.0
	)
	_clash_banner_tween = tw


func _play_clash_animation(p_stance: String, e_stance: String, p_dmg: int, e_dmg: int, is_mercy_finale: bool) -> void:
	if is_mercy_finale:
		_stance_banner.text = "✦  THE TWIN SEALS RESONATE  ✦"
		_stance_banner.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0))
		_stance_banner.visible = true
		if _vfx_layer != null:
			_vfx_layer.set_mercy_ember_level(3)
			var mercy_center: Vector2 = _mercy_aura_root.position + Vector2(100.0, 90.0) if (_mercy_aura_root != null and is_instance_valid(_mercy_aura_root)) else Vector2(640.0, 380.0)
			_vfx_layer.spawn_mercy_burst(mercy_center)
		_flash_screen(Color(1.0, 0.92, 0.55, 0.78), 0.55)
		_shake_stage(9.0, 0.40)
		_refresh_bars(true)
		await get_tree().create_timer(0.85).timeout
		if not is_inside_tree():
			return
		_stance_banner.visible = false
		return

	var p_label: String = p_stance.to_upper()
	var e_label: String = e_stance.to_upper()
	_stance_banner.text = "%s   ⚔   %s" % [p_label, e_label]
	_stance_banner.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50, 1.0))
	_stance_banner.visible = true

	# Lunge both duelists toward center!
	var p_lunge: float = 42.0 if p_stance == "defend" else (150.0 if p_stance == "wild" else 112.0)
	var e_lunge: float = -42.0 if e_stance == "defend" else (-150.0 if e_stance == "wild" else -112.0)

	var tw_in: Tween = _track_tween(create_tween())
	tw_in.set_parallel(true)
	tw_in.tween_property(_p_sprite_box, "position:x", _p_base_pos.x + p_lunge, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw_in.tween_property(_e_sprite_box, "position:x", _e_base_pos.x + e_lunge, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw_in.finished
	if not is_inside_tree():
		return

	var is_wild_impact: bool = p_stance == "wild" or e_stance == "wild"
	var is_p_counter: bool = p_stance == "defend" and e_stance == "attack"
	var is_e_counter: bool = e_stance == "defend" and p_stance == "attack"
	var is_heavy_clash: bool = is_wild_impact or is_p_counter or is_e_counter or (p_dmg > 0 and e_dmg > 0)

	# Shield-ring flash on Defend / Counter & weapon slash spark bursts at clash point
	var p_center: Vector2 = _p_sprite_box.position + Vector2(92.0, 92.0)
	var e_center: Vector2 = _e_sprite_box.position + Vector2(98.0, 92.0)
	var clash_mid: Vector2 = p_center.lerp(e_center, 0.5)
	if _vfx_layer != null:
		if p_stance == "defend":
			_vfx_layer.spawn_shield_ring(p_center, is_p_counter)
		if e_stance == "defend":
			_vfx_layer.spawn_shield_ring(e_center, is_e_counter)
		if p_dmg > 0 or e_dmg > 0:
			var burst_pos: Vector2 = clash_mid
			if e_dmg > 0 and p_dmg == 0:
				burst_pos = clash_mid.lerp(e_center, 0.45)
			elif p_dmg > 0 and e_dmg == 0:
				burst_pos = clash_mid.lerp(p_center, 0.45)
			_vfx_layer.spawn_clash_burst(burst_pos, is_wild_impact, is_p_counter or is_e_counter)

	# Crisp hit-freeze pause on heavy clashes for unmistakable impact weight
	if is_heavy_clash:
		await get_tree().create_timer(0.065).timeout
		if not is_inside_tree():
			return

	# Impact Clash Flash & Screen Shake!
	var flash_col: Color = Color(1.0, 0.52, 0.28, 0.55) if is_wild_impact else (Color(0.58, 0.94, 1.0, 0.46) if (is_p_counter or is_e_counter) else Color(1.0, 0.96, 0.82, 0.50))
	_flash_screen(flash_col, 0.24)
	_shake_stage(16.0 if is_wild_impact else (12.0 if is_heavy_clash else 9.0), 0.30 if is_wild_impact else 0.24)

	# Hit flashes & floating damage/parry popups
	if e_dmg > 0:
		var is_big_e: bool = (p_stance == "wild" and e_stance == "defend") or (p_stance == "defend" and e_stance == "attack")
		var e_pop: String = ("COUNTER! -%d" % e_dmg) if (p_stance == "defend" and e_stance == "attack") else (("BREAK! -%d" % e_dmg) if (p_stance == "wild" and e_stance == "defend") else ("-%d" % e_dmg))
		var e_col: Color = Color(1.0, 0.86, 0.26, 1.0) if is_big_e else Color(1.0, 0.94, 0.90, 1.0)
		_spawn_duel_popup(_e_base_pos + Vector2(20.0, -10.0), e_pop, e_col, 28 if is_big_e else 24, is_big_e)
		_flash_sprite(_e_sprite, Color(2.4, 2.2, 2.0, 1.0), Color(1.7, 0.35, 0.35, 1.0))
	elif p_stance == "defend" and e_stance == "defend":
		var lock_pos: Vector2 = Vector2((_p_base_pos.x + _e_base_pos.x) * 0.5 + 30.0, _p_base_pos.y)
		_spawn_duel_popup(lock_pos, "LOCKED", Color(0.88, 0.86, 0.92, 1.0), 21, false)

	if p_dmg > 0:
		var is_big_p: bool = (e_stance == "wild" and p_stance == "defend") or (e_stance == "defend" and p_stance == "attack")
		var p_pop: String = ("BROKEN! -%d" % p_dmg) if (e_stance == "wild" and p_stance == "defend") else ("-%d" % p_dmg)
		_spawn_duel_popup(_p_base_pos + Vector2(10.0, -10.0), p_pop, Color(1.0, 0.36, 0.32, 1.0), 27 if is_big_p else 23, is_big_p)
		_flash_sprite(_p_sprite, Color(2.4, 2.2, 2.0, 1.0), Color(1.7, 0.32, 0.32, 1.0))
	elif p_stance == "defend" and e_stance == "attack":
		_spawn_duel_popup(_p_base_pos + Vector2(10.0, -14.0), "PARRY!", Color(0.46, 0.92, 1.0, 1.0), 23, false)

	_refresh_bars(true)

	# Recoil back to stance
	var tw_out: Tween = _track_tween(create_tween())
	tw_out.set_parallel(true)
	tw_out.tween_property(_p_sprite_box, "position:x", _p_base_pos.x - (24.0 if p_dmg > 0 else 0.0), 0.12)
	tw_out.tween_property(_e_sprite_box, "position:x", _e_base_pos.x + (24.0 if e_dmg > 0 else 0.0), 0.12)
	tw_out.chain().set_parallel(true)
	tw_out.tween_property(_p_sprite_box, "position:x", _p_base_pos.x, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_out.tween_property(_e_sprite_box, "position:x", _e_base_pos.x, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw_out.finished
	if not is_inside_tree():
		return

	await get_tree().create_timer(0.18).timeout
	if not is_inside_tree():
		return
	_stance_banner.visible = false


func _update_mercy_aura() -> void:
	if _mercy_pulse_tween != null and _mercy_pulse_tween.is_valid():
		_mercy_pulse_tween.kill()
		_mercy_pulse_tween = null

	if engine.mercy_threshold <= 0 or _is_exhibition or GameState.get_star_count() < 108:
		if _vfx_layer != null:
			_vfx_layer.set_mercy_ember_level(0)
		if _mercy_whisper_lbl != null:
			_mercy_whisper_lbl.text = ""
		if _mercy_aura_root != null:
			_mercy_aura_root.modulate.a = 0.0
		return

	var cnt: int = engine.consecutive_mercy_defends
	if _vfx_layer != null:
		_vfx_layer.set_mercy_ember_level(cnt)
	if cnt <= 0:
		_mercy_whisper_lbl.text = ""
		if _headless:
			_mercy_aura_root.modulate.a = 0.0
		else:
			var tw_fade: Tween = _track_tween(create_tween())
			tw_fade.tween_property(_mercy_aura_root, "modulate:a", 0.0, 0.25)
		return

	if cnt == 1:
		_mercy_whisper_lbl.text = "A faint ember warmth stirs between the Twin Seals..."
		if not _headless:
			_mercy_pulse_tween = create_tween()
			_mercy_pulse_tween.set_loops()
			_mercy_pulse_tween.tween_property(_mercy_aura_root, "modulate:a", 0.50, 0.90).set_trans(Tween.TRANS_SINE)
			_mercy_pulse_tween.tween_property(_mercy_aura_root, "modulate:a", 0.24, 0.90).set_trans(Tween.TRANS_SINE)
	elif cnt == 2:
		_mercy_whisper_lbl.text = "The Twin Seals pulse softly—warm light answers your steady guard..."
		if not _headless:
			_mercy_pulse_tween = create_tween()
			_mercy_pulse_tween.set_loops()
			_mercy_pulse_tween.tween_property(_mercy_aura_root, "modulate:a", 0.92, 0.65).set_trans(Tween.TRANS_SINE)
			_mercy_pulse_tween.tween_property(_mercy_aura_root, "modulate:a", 0.52, 0.65).set_trans(Tween.TRANS_SINE)
	else:
		_mercy_whisper_lbl.text = "One hundred and eight oaths shine as one!"
		_mercy_aura_root.modulate.a = 1.0


func is_flawless_victory() -> bool:
	if engine.outcome == "mercy_true_ending":
		return true
	if engine.outcome == "victory":
		var safe_max: int = maxi(1, engine.player_max_hp)
		return engine.player_hp * 5 >= safe_max * 4
	return false


func _apply_flawless_honors() -> bool:
	var flawless: bool = is_flawless_victory()
	if _flawless_badge_tween != null and _flawless_badge_tween.is_valid():
		_flawless_badge_tween.kill()
		_flawless_badge_tween = null
	if flawless:
		if not _is_exhibition and engine.duel_id != "":
			GameState.set_flag("flag_duel_flawless_" + engine.duel_id, true)
		if _flawless_badge_lbl != null:
			if engine.outcome == "mercy_true_ending":
				_flawless_badge_lbl.text = "★ FLAWLESS VICTORY ★  •  TRUE OATH"
			else:
				var hp_pct: int = int(round(float(engine.player_hp) * 100.0 / float(maxi(1, engine.player_max_hp))))
				_flawless_badge_lbl.text = "★ FLAWLESS VICTORY ★  •  %d%% HP" % hp_pct
		if _flawless_badge_panel != null:
			_flawless_badge_panel.visible = true
			if not _headless:
				_flawless_badge_panel.scale = Vector2(0.75, 0.75)
				_flawless_badge_panel.pivot_offset = _flawless_badge_panel.size * 0.5
				_flawless_badge_tween = create_tween()
				_flawless_badge_tween.tween_property(_flawless_badge_panel, "scale", Vector2(1.0, 1.0), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		if _flawless_badge_panel != null:
			_flawless_badge_panel.visible = false
	return flawless


func _show_conclusion() -> void:
	_clear_btn_box()
	_conclusion_triggered = false

	var cont: Button = Button.new()
	cont.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(cont, UITheme.BORDER_GOLD)

	if _is_exhibition:
		if _flawless_badge_tween != null and _flawless_badge_tween.is_valid():
			_flawless_badge_tween.kill()
			_flawless_badge_tween = null
		if _flawless_badge_panel != null:
			_flawless_badge_panel.visible = false
		var spar_ret_map: String = str(_ctx.get("return_map", "fortress_courtyard"))
		if engine.outcome == "victory" or engine.outcome == "mercy_true_ending":
			_round_lbl.text = "SPARRING VICTORY"
			AudioManager.play_bgm("bgm_victory", 0.25)
			UITheme.style_panel(_tell_panel, UITheme.BORDER_GOLD)
			_tell_speaker_lbl.text = "Training Hall Sparring — Victory"
			_tell_lbl.text = str(engine.duel_data.get("victory_dialogue", "Your sparring partner drops to one knee and salutes."))
			if _e_sprite != null:
				_e_sprite.modulate = Color(0.55, 0.50, 0.55, 0.65)
			cont.text = "Sparring Victory! Return →"
		else:
			_round_lbl.text = "SPARRING DEFEAT"
			AudioManager.play_bgm("bgm_gameover", 0.25)
			UITheme.style_panel(_tell_panel, UITheme.BORDER_CRIMSON)
			_tell_speaker_lbl.text = "Training Hall Sparring — Defeat"
			_tell_lbl.text = str(engine.duel_data.get("defeat_dialogue", "Kaelen yields the sparring match."))
			if _p_sprite != null:
				_p_sprite.modulate = Color(0.45, 0.35, 0.40, 0.60)
			UITheme.style_button(cont, UITheme.BORDER_CRIMSON)
			cont.text = "Sparring Defeat — Return →"
		cont.pressed.connect(func() -> void:
			if _conclusion_triggered:
				return
			_conclusion_triggered = true
			SceneRouter.goto_map(spar_ret_map, "return")
		)
		_btn_box.add_child(cont)
		_conclusion_btn = cont
		call_deferred("_safe_grab_focus", cont)
		return

	var is_tragic_final_victory: bool = (engine.outcome == "victory" and engine.duel_id == "duel_07")
	var flawless: bool = false
	if is_tragic_final_victory:
		if _flawless_badge_tween != null and _flawless_badge_tween.is_valid():
			_flawless_badge_tween.kill()
			_flawless_badge_tween = null
		if _flawless_badge_panel != null:
			_flawless_badge_panel.visible = false
	else:
		flawless = _apply_flawless_honors()

	if engine.outcome == "mercy_true_ending":
		GameState.set_flag("flag_duel_07_curse_shattered", true)
		GameState.set_flag("flag_duel_07_resolved", true)
		_round_lbl.text = "★ FLAWLESS DUEL!"
		AudioManager.duck_bgm_briefly(1.2, -7.0)
		UITheme.style_panel(_tell_panel, Color(1.0, 0.88, 0.42, 1.0))
		_tell_speaker_lbl.text = "THE TWIN SEALS — TRUE ENDING  •  ★ FLAWLESS VICTORY ★"
		_tell_lbl.text = str(engine.duel_data.get("mercy_dialogue", _clash_lbl.text))
		cont.text = "The 108 Oaths Shatter the Curse — Witness the True Ending →"
		cont.pressed.connect(func() -> void:
			if _conclusion_triggered:
				return
			_conclusion_triggered = true
			SceneRouter.goto_epilogue("ending_true_108")
		)
	elif engine.outcome == "victory":
		_apply_duel_victory_flags(engine.duel_id)
		var opp_name_v: String = str(engine.duel_data.get("opponent_name", "Rival"))
		if is_tragic_final_victory:
			_round_lbl.text = "DUEL ENDED"
			AudioManager.play_bgm("bgm_tragedy", 0.9)
			UITheme.style_panel(_tell_panel, UITheme.BORDER_CRIMSON)
			_tell_speaker_lbl.text = "Beneath the Weeping Willow — The Duel Ends"
			_tell_lbl.text = str(engine.duel_data.get("victory_dialogue", "Your opponent drops to one knee in defeat."))
			if _e_sprite != null:
				_e_sprite.modulate = Color(0.55, 0.50, 0.55, 0.65)
			UITheme.style_button(cont, UITheme.BORDER_CRIMSON)
			cont.text = "The Final Duel Ends — Enter Epilogue →"
			cont.pressed.connect(func() -> void:
				if _conclusion_triggered:
					return
				_conclusion_triggered = true
				SceneRouter.goto_epilogue(QuestGraphEngine.resolve_ending())
			)
		else:
			_round_lbl.text = "★ FLAWLESS DUEL!" if flawless else "VICTORY"
			AudioManager.play_bgm("bgm_victory", 0.25)
			if flawless:
				AudioManager.duck_bgm_briefly(1.2, -7.0)
				AudioManager.play_sfx("sfx_level_up")
			UITheme.style_panel(_tell_panel, Color(1.0, 0.88, 0.34, 1.0) if flawless else UITheme.BORDER_GOLD)
			_tell_speaker_lbl.text = ("%s yields  •  ★ FLAWLESS VICTORY ★" % opp_name_v) if flawless else ("%s yields:" % opp_name_v)
			_tell_lbl.text = str(engine.duel_data.get("victory_dialogue", "Your opponent drops to one knee in defeat."))
			if _e_sprite != null:
				_e_sprite.modulate = Color(0.55, 0.50, 0.55, 0.65)
			cont.text = "★ Flawless Duel Won! Return →" if flawless else "Duel Won! Return →"
			cont.pressed.connect(func() -> void:
				if _conclusion_triggered:
					return
				_conclusion_triggered = true
				SceneRouter.goto_map(_return_map, "return")
			)
	else:
		_clear_duel_story_flags(engine.duel_id)
		_round_lbl.text = "DEFEAT"
		AudioManager.play_bgm("bgm_gameover", 0.25)
		UITheme.style_panel(_tell_panel, UITheme.BORDER_CRIMSON)
		_tell_speaker_lbl.text = "%s stands victorious:" % str(engine.duel_data.get("opponent_name", "Rival"))
		_tell_lbl.text = str(engine.duel_data.get("defeat_dialogue", "Kaelen falls to the ground..."))
		if _p_sprite != null:
			_p_sprite.modulate = Color(0.45, 0.35, 0.40, 0.60)
		UITheme.style_button(cont, UITheme.BORDER_CRIMSON)
		cont.text = "Defeated — Retry Duel"
		cont.pressed.connect(func() -> void:
			if _conclusion_triggered:
				return
			_conclusion_triggered = true
			var retry_ctx: Dictionary = _ctx.duplicate(true)
			retry_ctx.erase("duel_id")
			retry_ctx.erase("return_map")
			SceneRouter.goto_duel(engine.duel_id, _return_map, retry_ctx)
		)

	_btn_box.add_child(cont)
	_conclusion_btn = cont
	call_deferred("_safe_grab_focus", cont)


func _refresh_bars(animate: bool = false) -> void:
	_set_hp_bar_value(_p_bar, engine.player_hp, engine.player_max_hp, animate)
	_p_hp_lbl.text = "HP  %d / %d" % [engine.player_hp, engine.player_max_hp]

	_set_hp_bar_value(_e_bar, engine.enemy_hp, engine.enemy_max_hp, animate)
	_e_hp_lbl.text = "HP  %d / %d" % [engine.enemy_hp, engine.enemy_max_hp]


func _refresh_tell() -> void:
	_round_lbl.text = "ROUND %d" % engine.round_num
	_tell_lbl.text = "\"%s\"" % engine.next_enemy_tell


func _set_buttons_disabled(dis: bool) -> void:
	for c in _btn_box.get_children():
		if c is Button:
			var b: Button = c
			b.disabled = dis


func _load_opponent_portrait(opp_id: String) -> Texture2D:
	var portrait_file: String = str(engine.duel_data.get("portrait", ""))
	if portrait_file != "":
		var full_path: String = "res://assets/art/portraits/%s" % portrait_file
		if ResourceLoader.exists(full_path):
			return load(full_path)
	return DataRegistry.get_portrait_texture(opp_id)


func _load_texture_safe(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res_tex: Texture2D = load(path)
		if res_tex != null:
			return res_tex
	if FileAccess.file_exists(path):
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _load_hero_duel_sprite(star_id: String, face_right: bool) -> Dictionary:
	var battle_path: String = "res://assets/art/sprites/battle_heroes/%s.png" % star_id
	var btex: Texture2D = _load_texture_safe(battle_path)
	if btex != null:
		# Dedicated 64x64 battle sprites face left; flip horizontally when facing right.
		return {
			"texture": btex,
			"flip_h": face_right,
			"is_boss_sprite": false,
		}
	return {
		"texture": _load_hero_duel_texture(star_id, face_right),
		"flip_h": false,
		"is_boss_sprite": false,
	}


func _load_hero_duel_texture(star_id: String, face_right: bool) -> Texture2D:
	var sp_path: String = "res://assets/art/sprites/heroes/%s.png" % star_id
	var tex: Texture2D = _load_texture_safe(sp_path)
	if tex == null:
		return null
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = tex
	if tex.get_height() == 192:
		# Retro Diffusion 4x4 48x48: Row 1 = Right (y=48), Row 3 = Left (y=144)
		atlas.region = Rect2(0, 48 if face_right else 144, 48, 48)
	else:
		atlas.region = Rect2(0, 64 if face_right else 128, 32, 32)
	return atlas


func _load_opponent_sprite(opp_id: String) -> Dictionary:
	# 1. Dedicated 64x64 Retro Diffusion battle hero sprites (face left by default)
	var battle_path: String = "res://assets/art/sprites/battle_heroes/%s.png" % opp_id
	var btex: Texture2D = _load_texture_safe(battle_path)
	if btex != null:
		return {
			"texture": btex,
			"flip_h": false,
			"is_boss_sprite": false,
		}
	# 2. Dedicated boss sprites (res://assets/art/sprites/bosses/<id>.png)
	var boss_dir_path: String = "res://assets/art/sprites/bosses/%s.png" % opp_id
	var boss_dir_tex: Texture2D = _load_texture_safe(boss_dir_path)
	if boss_dir_tex != null:
		return {
			"texture": boss_dir_tex,
			"flip_h": true,
			"is_boss_sprite": true,
		}
	# 3. Dedicated 128x128 boss/enemy sprites (including duel boss aliases like malakor & cassian)
	var boss_aliases: Dictionary = {
		"malakor": "boss_malakor_vanguard",
		"cassian": "boss_cassian_falk",
	}
	var enemy_sprite_id: String = str(boss_aliases.get(opp_id, opp_id))
	var enemy_path: String = "res://assets/art/sprites/enemies/%s.png" % enemy_sprite_id
	var etex: Texture2D = _load_texture_safe(enemy_path)
	if etex != null:
		return {
			"texture": etex,
			"flip_h": true,
			"is_boss_sprite": true,
		}
	# 4. Walk sprite sheet fallback (left-facing row)
	var hero_path: String = "res://assets/art/sprites/heroes/%s.png" % opp_id
	if ResourceLoader.exists(hero_path) or FileAccess.file_exists(hero_path):
		return {
			"texture": _load_hero_duel_texture(opp_id, false),
			"flip_h": false,
			"is_boss_sprite": false,
		}
	return _load_hero_duel_sprite("soren", false)


func _flash_screen(col: Color, duration: float) -> void:
	if _headless or _clash_flash == null:
		return
	_kill_tween(_flash_tween)
	_clash_flash.color = col
	_flash_tween = create_tween()
	_flash_tween.tween_property(_clash_flash, "color:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _flash_sprite(sp: CanvasItem, flash_col: Color, tint_col: Color) -> void:
	if _headless or sp == null:
		return
	var tw: Tween = _track_tween(create_tween())
	tw.tween_property(sp, "modulate", flash_col, 0.05)
	tw.tween_property(sp, "modulate", tint_col, 0.09)
	tw.tween_property(sp, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.12)


func _shake_stage(magnitude: float, duration: float) -> void:
	if _headless or _stage == null:
		return
	if _stage_shake_tween != null and _stage_shake_tween.is_valid():
		_stage_shake_tween.kill()
	_stage.position = Vector2.ZERO
	_stage_shake_tween = create_tween()
	var steps: int = 6
	var step_t: float = duration / float(steps)
	for i in range(steps):
		var decay: float = 1.0 - float(i) / float(steps)
		var sx: float = (magnitude if (i % 2 == 0) else -magnitude) * decay
		var sy: float = (magnitude * 0.45 if (i % 3 == 0) else -magnitude * 0.35) * decay
		_stage_shake_tween.tween_property(_stage, "position", Vector2(sx, sy), step_t)
	_stage_shake_tween.tween_property(_stage, "position", Vector2.ZERO, step_t)


func _spawn_duel_popup(pos: Vector2, text: String, col: Color, font_size: int, is_big: bool) -> void:
	var lbl: Label = _make_outlined_label(text, font_size, col, 6 if is_big else 5)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(200.0, 44.0)
	lbl.position = pos
	lbl.pivot_offset = Vector2(100.0, 22.0)
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_fx_layer.add_child(lbl)

	if _headless:
		lbl.queue_free()
		return

	var tw: Tween = _track_tween(create_tween())
	if is_big:
		lbl.scale = Vector2(1.45, 1.45)
		tw.tween_property(lbl, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - (58.0 if is_big else 44.0), 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.34).set_delay(0.50)
	tw.chain().tween_callback(lbl.queue_free)


func _make_outlined_label(text: String, size: int, col: Color, outline: int = 4) -> Label:
	var lbl: Label = UITheme.make_label(text, size, col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06, 0.98))
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


func _get_hp_bar_fill_color(cur_val: int, max_val: int, is_enemy: bool) -> Color:
	if is_enemy:
		return Color(0.86, 0.20, 0.24, 1.0)
	var pct: float = float(cur_val) / float(maxi(1, max_val))
	return UITheme.HP_GREEN if pct > 0.45 else (UITheme.HP_WARN if pct > 0.22 else UITheme.HP_DANGER)


func _make_hp_bar(max_val: int, cur_val: int, is_enemy: bool) -> ProgressBar:
	var safe_max: int = maxi(1, max_val)
	var safe_cur: int = clampi(cur_val, 0, safe_max)

	var trail_bar: ProgressBar = ProgressBar.new()
	trail_bar.show_percentage = false
	trail_bar.max_value = safe_max
	trail_bar.value = safe_cur
	trail_bar.mouse_filter = MOUSE_FILTER_IGNORE
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.06, 0.11, 0.94)
	bg.border_color = UITheme.BORDER_CRIMSON if is_enemy else UITheme.BORDER_GOLD
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var trail_fill: StyleBoxFlat = StyleBoxFlat.new()
	trail_fill.bg_color = Color(1.0, 0.80, 0.28, 0.95)
	trail_fill.set_corner_radius_all(2)
	trail_bar.add_theme_stylebox_override("background", bg)
	trail_bar.add_theme_stylebox_override("fill", trail_fill)

	var fg_bar: ProgressBar = ProgressBar.new()
	fg_bar.name = "FgHpBar"
	fg_bar.show_percentage = false
	fg_bar.max_value = safe_max
	fg_bar.value = safe_cur
	fg_bar.mouse_filter = MOUSE_FILTER_IGNORE
	fg_bar.set_anchors_preset(PRESET_FULL_RECT)
	var fg_bg: StyleBoxEmpty = StyleBoxEmpty.new()
	var fg_fill: StyleBoxFlat = StyleBoxFlat.new()
	fg_fill.bg_color = _get_hp_bar_fill_color(safe_cur, safe_max, is_enemy)
	fg_fill.set_corner_radius_all(2)
	fg_bar.add_theme_stylebox_override("background", fg_bg)
	fg_bar.add_theme_stylebox_override("fill", fg_fill)
	trail_bar.add_child(fg_bar)

	trail_bar.set_meta("fg_bar", fg_bar)
	trail_bar.set_meta("fg_fill", fg_fill)
	trail_bar.set_meta("is_enemy_bar", is_enemy)
	return trail_bar


func _set_hp_bar_value(bar: ProgressBar, new_val: int, max_val: int, animate: bool = true) -> void:
	if bar == null or not is_instance_valid(bar):
		return
	var safe_max: int = maxi(1, max_val)
	var safe_cur: int = clampi(new_val, 0, safe_max)
	var is_enemy: bool = bool(bar.get_meta("is_enemy_bar")) if bar.has_meta("is_enemy_bar") else false
	var fg_v: Variant = bar.get_meta("fg_bar") if bar.has_meta("fg_bar") else null
	var fg_bar: ProgressBar = fg_v if fg_v is ProgressBar else null
	var fg_fill_v: Variant = bar.get_meta("fg_fill") if bar.has_meta("fg_fill") else null
	var fg_fill: StyleBoxFlat = fg_fill_v if fg_fill_v is StyleBoxFlat else null

	bar.max_value = safe_max
	if fg_bar != null and is_instance_valid(fg_bar):
		fg_bar.max_value = safe_max
		fg_bar.value = float(safe_cur)
	if fg_fill != null:
		fg_fill.bg_color = _get_hp_bar_fill_color(safe_cur, safe_max, is_enemy)

	if bar.has_meta("trail_tween"):
		var prev_tw_v: Variant = bar.get_meta("trail_tween")
		if prev_tw_v is Tween:
			var prev_tw: Tween = prev_tw_v
			if prev_tw.is_valid():
				prev_tw.kill()
		bar.remove_meta("trail_tween")

	if _headless or not animate or float(safe_cur) >= bar.value:
		bar.value = float(safe_cur)
		return

	var tw: Tween = create_tween()
	tw.tween_property(bar, "value", float(safe_cur), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	bar.set_meta("trail_tween", tw)


func _make_ground_shadow(w: float, h: float) -> Panel:
	var p: Panel = Panel.new()
	p.custom_minimum_size = Vector2(w, h)
	p.size = Vector2(w, h)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.01, 0.04, 0.52)
	sb.set_corner_radius_all(int(h * 0.5))
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_compact_style(bg: Color, border: Color, radius: int, border_w: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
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
