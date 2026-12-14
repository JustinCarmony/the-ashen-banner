extends Control
## Iconic 3-Party (18-Hero) Night Raid Boss Battle Scene (Prince Malakor's Iron Vanguard!)
## Features 3 live Squad Tabs, Prince Malakor's 128x128 pixel boss sprite, painted Nano Banana
## portraits for the active 6-hero squad, manual Unite Attacks with cinematic cut-in banner,
## floating damage/crit/heal popups, and Boss Phase transition banners.

var engine: CombatEngine = CombatEngine.new()
var _initial_ctx: Dictionary = {}
var _is_exhibition: bool = false
var _return_map: String = "fortress_courtyard"
var _busy: bool = false
var _in_end_screen: bool = false
var _headless: bool = false
var _in_unite_menu: bool = false

var _squad_alive_cache: Dictionary = {}   # squad_idx -> int
var _triggered_phases: Dictionary = {}    # phase_idx -> bool
var _visual_hp: Dictionary = {}           # uid -> int
var _popup_offsets: Dictionary = {}       # key -> int

var _arena: Control
var _fx_layer: Control
var _spell_vfx_layer: ElementalSpellVFX
var _boss_box: VBoxContainer
var _boss_sprite: TextureRect
var _boss_base_pos: Vector2 = Vector2(118.0, 194.0)
var _boss_name_lbl: Label
var _boss_phase_lbl: Label
var _boss_intel_lbl: Label
var _boss_badge_holder: CenterContainer
var _boss_bar: ProgressBar
var _boss_hp_lbl: Label
var _tactic_btn: Button
var _speed_btn: Button

var _squad_tabs_row: HBoxContainer
var _right_panel: Control = null
var _hero_grid: GridContainer
var _hero_cards: Dictionary = {}          # uid -> {card, portrait, sprite, hp_bar, hp_lbl, badge_row, base_pos, name, id, max_hp}

var _log_lbl: RichTextLabel
var _actions: HBoxContainer
var _unite_bar: HBoxContainer
var _main_action_buttons: Array[Button] = []
var _unite_buttons: Array[Button] = []
var _unite_focus_buttons: Array[Button] = []
var _end_action_btn: Button = null
var _end_triggered: bool = false

var _telegraph_banner: PanelContainer
var _telegraph_lbl: Label
var _telegraph_pulse_tween: Tween = null
var _boss_charge_tween: Tween = null
var _arena_shake_tween: Tween = null

var _battle_banner: PanelContainer
var _battle_banner_title_lbl: Label
var _battle_banner_sub_lbl: Label
var _battle_banner_tween: Tween = null

var _unite_overlay: Control
var _unite_flash: ColorRect
var _unite_strip: PanelContainer
var _unite_portraits_box: HBoxContainer
var _unite_name_lbl: Label
var _unite_callout_lbl: Label
var _unite_bond_pill: PanelContainer
var _unite_bond_lbl: Label
var _unite_tween: Tween = null

var _squad_cutin_overlay: Control
var _squad_cutin_strip: PanelContainer
var _squad_cutin_sprites_box: HBoxContainer
var _squad_cutin_tag_lbl: Label
var _squad_cutin_title_lbl: Label
var _squad_cutin_sub_lbl: Label

var _phase_overlay: Control
var _phase_panel: PanelContainer
var _phase_title_lbl: Label
var _phase_text_lbl: Label

var _boss_idle_tween: Tween = null
var _active_popups: Array[Label] = []
var _active_popup_tweens: Array[Tween] = []
var _active_replay_tweens: Array[Tween] = []
var _breath_t: float = 0.0
var _last_telegraph_warning: String = ""
var _last_phase_signal_num: int = 1


class ElementalSpellVFX extends Control:
	var _headless_mode: bool = false
	var _effects: Array = []
	var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

	func _ready() -> void:
		_headless_mode = DisplayServer.get_name() == "headless"
		_rng.randomize()
		mouse_filter = MOUSE_FILTER_IGNORE

	func get_active_effect_count() -> int:
		return _effects.size()

	func set_speed_scale(speed_scale: float) -> void:
		var playback_rate: float = 1.0 / clampf(speed_scale, 0.25, 2.0)
		for fx_var in _effects:
			if typeof(fx_var) == TYPE_DICTIONARY:
				var fx: Dictionary = fx_var as Dictionary
				fx["rate"] = playback_rate

	func normalize_weapon_type(raw_weapon: String) -> String:
		var w: String = raw_weapon.strip_edges().to_lower()
		if w in ["sword", "greatsword", "blade", "katana", "sabre", "saber"]:
			return "sword"
		if w in ["spear", "lance", "halberd", "polearm", "pike"]:
			return "spear"
		if w in ["bow", "crossbow", "longbow", "shortbow"]:
			return "bow"
		if w in ["axe", "hammer", "greataxe", "mace", "warhammer", "club"]:
			return "axe"
		if w in ["daggers", "dagger", "claws", "claw", "tonfa", "knuckles", "fist"]:
			return "daggers"
		if w in ["staff", "grimoire", "rod", "wand", "tome", "book"]:
			return "staff"
		return "sword"

	func _normalize_element(raw_elem: String) -> String:
		var e: String = raw_elem.strip_edges().to_lower()
		if e in ["fire", "ember", "flame", "ashen", "inferno"]:
			return "fire"
		if e in ["water", "ice", "frost", "glacier", "tide"]:
			return "water"
		if e in ["lightning", "thunder", "storm", "volt"]:
			return "lightning"
		if e in ["wind", "gale", "cyclone", "air"]:
			return "wind"
		if e in ["earth", "stone", "quake", "terra"]:
			return "earth"
		if e in ["light", "crown", "holy", "solar", "radiant", "oath"]:
			return "light"
		if e in ["dark", "void", "shadow", "curse", "plague"]:
			return "dark"
		return "neutral"

	func spawn_spell_vfx(center: Vector2, raw_element: String, scale_mult: float = 1.0, speed_scale: float = 1.0) -> void:
		if _headless_mode:
			return
		var elem: String = _normalize_element(raw_element)
		var duration: float = 0.56 if scale_mult <= 1.1 else 0.78
		var playback_rate: float = 1.0 / clampf(speed_scale, 0.25, 2.0)
		var particles: Array = []
		for i in range(12):
			var ang: float = (TAU / 12.0) * float(i) + _rng.randf_range(-0.18, 0.18)
			particles.append({
				"ang": ang,
				"spd": _rng.randf_range(85.0, 175.0) * scale_mult,
				"size": _rng.randf_range(3.2, 6.0) * scale_mult,
			})
		_effects.append({
			"kind": "spell",
			"elem": elem,
			"center": center,
			"scale": scale_mult,
			"age": 0.0,
			"life": duration,
			"rate": playback_rate,
			"rot": _rng.randf_range(0.0, TAU),
			"particles": particles,
		})
		queue_redraw()

	func spawn_weapon_vfx(center: Vector2, raw_weapon: String, is_crit: bool = false, from_right: bool = true, origin_pos: Vector2 = Vector2.ZERO, speed_scale: float = 1.0) -> void:
		if _headless_mode:
			return
		var weapon: String = normalize_weapon_type(raw_weapon)
		var raw_l: String = raw_weapon.strip_edges().to_lower()
		var base_scale: float = 1.12 if (raw_l in ["greatsword", "hammer"]) else 1.0
		var scale_mult: float = base_scale * (1.35 if is_crit else 1.0)
		var duration: float = 0.48 if is_crit else 0.36
		var playback_rate: float = 1.0 / clampf(speed_scale, 0.25, 2.0)
		var dir_x: float = -1.0 if from_right else 1.0
		var start_origin: Vector2 = origin_pos if origin_pos != Vector2.ZERO else (center + Vector2(-dir_x * 185.0, -24.0))
		var particles: Array = []

		match weapon:
			"sword":
				for i in range(10):
					var ang: float = _rng.randf_range(-1.35, 1.35) + (PI if from_right else 0.0)
					particles.append({
						"ang": ang,
						"spd": _rng.randf_range(95.0, 210.0) * scale_mult,
						"size": _rng.randf_range(2.0, 4.2) * scale_mult,
						"gold": (i % 2 == 0),
					})
			"spear":
				for i in range(10):
					particles.append({
						"vx": dir_x * _rng.randf_range(160.0, 320.0) * scale_mult,
						"vy": _rng.randf_range(-72.0, 72.0) * scale_mult,
						"size": _rng.randf_range(2.0, 3.8) * scale_mult,
						"cyan": (i % 2 == 0),
					})
			"bow":
				for i in range(9):
					var ang: float = (TAU / 9.0) * float(i) + _rng.randf_range(-0.22, 0.22)
					particles.append({
						"ang": ang,
						"spd": _rng.randf_range(90.0, 195.0) * scale_mult,
						"len": _rng.randf_range(10.0, 18.0) * scale_mult,
						"is_feather": (i % 2 == 0),
					})
			"axe":
				for i in range(10):
					var vx: float = _rng.randf_range(-175.0, 175.0) * scale_mult
					var vy: float = _rng.randf_range(-195.0, -70.0) * scale_mult
					particles.append({
						"vx": vx,
						"vy": vy,
						"size": _rng.randf_range(4.2, 8.2) * scale_mult,
						"rot": _rng.randf_range(0.0, TAU),
						"ember": (i % 3 == 0),
					})
			"daggers":
				for i in range(14):
					var ang: float = _rng.randf_range(0.0, TAU)
					var spd: float = _rng.randf_range(115.0, 245.0) * scale_mult
					particles.append({
						"vx": cos(ang) * spd,
						"vy": sin(ang) * spd,
						"size": _rng.randf_range(2.2, 4.4) * scale_mult,
						"is_cyan": (i % 2 == 0),
					})
			"staff":
				for i in range(12):
					var ang: float = (TAU / 12.0) * float(i) + _rng.randf_range(-0.18, 0.18)
					particles.append({
						"ang": ang,
						"spd": _rng.randf_range(85.0, 185.0) * scale_mult,
						"size": _rng.randf_range(3.2, 6.2) * scale_mult,
						"rot": _rng.randf_range(0.0, TAU),
						"tint": i % 3,
					})

		_effects.append({
			"kind": "weapon",
			"weapon": weapon,
			"is_crit": is_crit,
			"dir_x": dir_x,
			"origin": start_origin,
			"elem": "neutral",
			"center": center,
			"scale": scale_mult,
			"age": 0.0,
			"life": duration,
			"rate": playback_rate,
			"rot": _rng.randf_range(0.0, TAU),
			"particles": particles,
		})
		queue_redraw()

	func _process(delta: float) -> void:
		if _headless_mode or _effects.is_empty():
			return
		var next_fx: Array = []
		for fx_var in _effects:
			var fx: Dictionary = fx_var
			var age: float = float(fx["age"]) + delta * float(fx.get("rate", 1.0))
			if age < float(fx["life"]):
				fx["age"] = age
				next_fx.append(fx)
		_effects = next_fx
		queue_redraw()

	func _draw_star_glint(pos: Vector2, radius: float, col: Color, core_col: Color) -> void:
		draw_line(pos + Vector2(-radius, 0.0), pos + Vector2(radius, 0.0), col, maxf(1.5, radius * 0.22), true)
		draw_line(pos + Vector2(0.0, -radius), pos + Vector2(0.0, radius), col, maxf(1.5, radius * 0.22), true)
		var diag: float = radius * 0.56
		draw_line(pos + Vector2(-diag, -diag), pos + Vector2(diag, diag), col, maxf(1.1, radius * 0.14), true)
		draw_line(pos + Vector2(diag, -diag), pos + Vector2(-diag, diag), col, maxf(1.1, radius * 0.14), true)
		draw_circle(pos, maxf(1.8, radius * 0.24), core_col)

	func _draw_tapered_slash(p0: Vector2, p1: Vector2, half_w: float, outer_col: Color, inner_col: Color) -> void:
		var seg: Vector2 = p1 - p0
		var seg_len: float = seg.length()
		if seg_len < 2.0:
			return
		var mid: Vector2 = (p0 + p1) * 0.5
		var perp: Vector2 = Vector2(-seg.y, seg.x) / seg_len
		var outer_poly: PackedVector2Array = PackedVector2Array([
			p0,
			mid + perp * half_w,
			p1,
			mid - perp * half_w,
		])
		draw_colored_polygon(outer_poly, outer_col)
		var inner_poly: PackedVector2Array = PackedVector2Array([
			p0.lerp(mid, 0.12),
			mid + perp * (half_w * 0.44),
			p1.lerp(mid, 0.12),
			mid - perp * (half_w * 0.44),
		])
		draw_colored_polygon(inner_poly, inner_col)

	func _draw_crit_sunburst(center: Vector2, sc: float, t: float, rot_seed: float) -> void:
		var inv_t: float = 1.0 - t
		var ring_r: float = lerpf(24.0, 82.0, 1.0 - pow(inv_t, 2.0)) * sc
		draw_circle(center, ring_r * 0.46, Color(1.0, 0.92, 0.42, inv_t * 0.24))
		draw_arc(center, ring_r, 0.0, TAU, 36, Color(1.0, 0.78, 0.18, inv_t * 0.58), 6.2 * sc * (0.5 + 0.5 * inv_t), true)
		draw_arc(center, ring_r * 0.88, 0.0, TAU, 36, Color(1.0, 0.96, 0.68, inv_t * 0.95), 2.4 * sc, true)
		var ray_count: int = 12
		var base_rot: float = rot_seed + t * 0.75
		for r_idx in range(ray_count):
			var ang: float = base_rot + (TAU / float(ray_count)) * float(r_idx)
			var is_major: bool = (r_idx % 2 == 0)
			var r_inner: float = ring_r * (0.62 if is_major else 0.74)
			var r_outer: float = ring_r * ((1.28 if is_major else 1.06) + 0.12 * sin(t * PI))
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			draw_line(center + dir * r_inner, center + dir * r_outer, Color(1.0, 0.84, 0.24, inv_t * 0.85), (3.4 if is_major else 2.0) * sc, true)
			draw_line(center + dir * (r_inner * 1.05), center + dir * (r_outer * 0.94), Color(1.0, 0.99, 0.88, inv_t), (1.4 if is_major else 0.9) * sc, true)

	func _draw_weapon_vfx(fx: Dictionary) -> void:
		var weapon: String = str(fx.get("weapon", "sword"))
		var center: Vector2 = fx["center"]
		var sc: float = float(fx["scale"])
		var age: float = float(fx["age"])
		var life: float = maxf(0.01, float(fx["life"]))
		var t: float = clampf(age / life, 0.0, 1.0)
		var inv_t: float = 1.0 - t
		var dir_x: float = float(fx.get("dir_x", -1.0))
		var origin: Vector2 = fx.get("origin", center + Vector2(-dir_x * 185.0, -24.0))
		var is_crit: bool = bool(fx.get("is_crit", false))
		var parts: Array = fx["particles"]

		match weapon:
			"sword":
				var sweep_head: float = clampf(t * 2.1, 0.0, 1.0)
				var sweep_tail: float = clampf((t - 0.16) * 1.55, 0.0, 0.92)
				var a_start: float = (-2.35 if dir_x < 0.0 else -0.78)
				var a_end: float = (0.72 if dir_x < 0.0 else 2.30)
				var cur_tail: float = lerpf(a_start, a_end, sweep_tail)
				var cur_head: float = lerpf(a_start, a_end, sweep_head)
				var arc_center: Vector2 = center + Vector2(-dir_x * 12.0 * sc, 6.0 * sc)
				var rad: float = 54.0 * sc
				if absf(cur_head - cur_tail) > 0.05:
					draw_arc(arc_center, rad, cur_tail, cur_head, 22, Color(0.62, 0.84, 1.0, inv_t * 0.46), 14.0 * sc * inv_t, true)
					draw_arc(arc_center, rad, cur_tail, cur_head, 22, Color(0.95, 0.98, 1.0, inv_t * 0.96), 6.2 * sc * (0.45 + 0.55 * inv_t), true)
					draw_arc(arc_center, rad + 3.0 * sc, cur_tail, cur_head, 22, Color(1.0, 0.94, 0.64, inv_t * 0.92), 2.4 * sc, true)
				var tip_pos: Vector2 = arc_center + Vector2(cos(cur_head), sin(cur_head)) * rad
				_draw_star_glint(tip_pos, (18.0 + 8.0 * sin(t * PI)) * sc * inv_t, Color(1.0, 0.92, 0.52, inv_t), Color(1.0, 1.0, 0.96, inv_t))
				for p_var in parts:
					var p: Dictionary = p_var
					var ang: float = float(p["ang"])
					var dist: float = float(p["spd"]) * age
					var pos: Vector2 = center + Vector2(cos(ang) * dist, sin(ang) * dist)
					var scol: Color = Color(1.0, 0.94, 0.60, inv_t) if bool(p["gold"]) else Color(0.86, 0.94, 1.0, inv_t * 0.92)
					draw_circle(pos, float(p["size"]) * inv_t, scol)

			"spear":
				var thrust_t: float = clampf(t * 2.6, 0.0, 1.0)
				var p_tail: Vector2 = center + Vector2(-dir_x * lerpf(118.0, 34.0, t) * sc, 0.0)
				var p_tip: Vector2 = center + Vector2(dir_x * lerpf(-24.0, 74.0, thrust_t) * sc, 0.0)
				_draw_tapered_slash(p_tail, p_tip, 9.5 * sc * inv_t, Color(0.56, 0.88, 1.0, inv_t * 0.62), Color(1.0, 0.99, 0.94, inv_t))
				draw_line(p_tail, p_tip, Color(1.0, 1.0, 0.98, inv_t), 2.6 * sc, true)
				for r_idx in range(2):
					var rt: float = clampf((t - float(r_idx) * 0.12) * 1.45, 0.0, 1.0)
					if rt <= 0.0 or rt >= 1.0:
						continue
					var ring_x: float = center.x + dir_x * (float(r_idx) * 16.0 - 4.0) * sc
					var rx: float = lerpf(5.0, 22.0, rt) * sc
					var ry: float = lerpf(14.0, 58.0, rt) * sc
					var rpts: PackedVector2Array = PackedVector2Array()
					for k in range(25):
						var a: float = (TAU / 24.0) * float(k)
						rpts.append(Vector2(ring_x + cos(a) * rx, center.y + sin(a) * ry))
					draw_polyline(rpts, Color(0.76, 0.95, 1.0, (1.0 - rt) * 0.92), 3.4 * sc * (1.0 - rt * 0.45), true)
				for p_var in parts:
					var p: Dictionary = p_var
					var pos: Vector2 = center + Vector2(float(p["vx"]) * age, float(p["vy"]) * age)
					var scol: Color = Color(0.68, 0.94, 1.0, inv_t) if bool(p["cyan"]) else Color(1.0, 0.96, 0.80, inv_t)
					draw_line(pos, pos - Vector2(dir_x * 10.0 * sc, 0.0), scol, float(p["size"]) * inv_t, true)

			"bow":
				var flight_t: float = clampf(t / 0.34, 0.0, 1.0)
				var arrow_head: Vector2 = origin.lerp(center, flight_t)
				var arrow_tail: Vector2 = origin.lerp(center, maxf(0.0, flight_t - 0.38))
				var arrow_alpha: float = clampf(1.25 - t * 1.35, 0.0, 1.0)
				draw_line(arrow_tail, arrow_head, Color(1.0, 0.86, 0.34, arrow_alpha * 0.52), 7.0 * sc, true)
				draw_line(arrow_tail, arrow_head, Color(1.0, 0.98, 0.84, arrow_alpha), 2.8 * sc, true)
				if flight_t < 0.98:
					_draw_star_glint(arrow_head, 10.0 * sc, Color(1.0, 0.94, 0.56, arrow_alpha), Color(1.0, 1.0, 0.95, arrow_alpha))
				if t >= 0.24:
					var bt: float = clampf((t - 0.24) / 0.76, 0.0, 1.0)
					var b_inv: float = 1.0 - bt
					draw_arc(center, lerpf(10.0, 56.0, bt) * sc, 0.0, TAU, 24, Color(1.0, 0.90, 0.44, b_inv * 0.88), 3.0 * sc, true)
					_draw_star_glint(center, 18.0 * sc * b_inv, Color(1.0, 0.92, 0.48, b_inv), Color(1.0, 1.0, 0.94, b_inv))
					for p_var in parts:
						var p: Dictionary = p_var
						var ang: float = float(p["ang"])
						var dist: float = float(p["spd"]) * (age - life * 0.24)
						var dir_v: Vector2 = Vector2(cos(ang), sin(ang))
						var perp_v: Vector2 = Vector2(-dir_v.y, dir_v.x)
						var p_base: Vector2 = center + dir_v * maxf(0.0, dist)
						var flen: float = float(p["len"]) * b_inv
						if bool(p["is_feather"]):
							var f_tip: Vector2 = p_base + dir_v * flen
							draw_line(p_base, f_tip, Color(1.0, 0.96, 0.82, b_inv), 2.4 * sc, true)
							draw_line(p_base + dir_v * (flen * 0.35), p_base + perp_v * (flen * 0.36), Color(1.0, 0.84, 0.38, b_inv * 0.9), 1.6 * sc, true)
							draw_line(p_base + dir_v * (flen * 0.35), p_base - perp_v * (flen * 0.36), Color(1.0, 0.84, 0.38, b_inv * 0.9), 1.6 * sc, true)
						else:
							draw_circle(p_base, 2.8 * sc * b_inv, Color(1.0, 0.90, 0.45, b_inv))

			"axe":
				var cleave_t: float = clampf(t * 2.4, 0.0, 1.0)
				var top_p: Vector2 = center + Vector2(-dir_x * 26.0 * sc, -74.0 * sc)
				var bot_p: Vector2 = center + Vector2(dir_x * 14.0 * sc, 36.0 * sc)
				var cur_bot: Vector2 = top_p.lerp(bot_p, cleave_t)
				_draw_tapered_slash(top_p, cur_bot, 15.0 * sc * inv_t, Color(0.95, 0.26, 0.14, inv_t * 0.78), Color(1.0, 0.90, 0.44, inv_t))
				var ground_p: Vector2 = center + Vector2(0.0, 26.0 * sc)
				var sw_rx: float = lerpf(18.0, 84.0, 1.0 - pow(inv_t, 2.0)) * sc
				var sw_ry: float = sw_rx * 0.32
				var sw_pts: PackedVector2Array = PackedVector2Array()
				for k in range(25):
					var a: float = (TAU / 24.0) * float(k)
					sw_pts.append(Vector2(ground_p.x + cos(a) * sw_rx, ground_p.y + sin(a) * sw_ry))
				draw_polyline(sw_pts, Color(1.0, 0.44, 0.16, inv_t * 0.86), 5.2 * sc * inv_t, true)
				draw_polyline(sw_pts, Color(1.0, 0.90, 0.42, inv_t * 0.95), 2.0 * sc, true)
				for p_var in parts:
					var p: Dictionary = p_var
					var vx: float = float(p["vx"])
					var vy: float = float(p["vy"])
					var pos: Vector2 = ground_p + Vector2(vx * age, vy * age + 320.0 * age * age)
					var sz: float = float(p["size"]) * (0.45 + 0.55 * inv_t)
					var rot: float = float(p["rot"]) + age * 6.0
					var shard: PackedVector2Array = PackedVector2Array()
					for k in range(4):
						var a: float = rot + (TAU * 0.25) * float(k)
						shard.append(pos + Vector2(cos(a) * sz, sin(a) * sz * 0.72))
					var fcol: Color = Color(1.0, 0.74, 0.24, inv_t) if bool(p["ember"]) else Color(0.84, 0.36, 0.20, inv_t * 0.94)
					draw_colored_polygon(shard, fcol)

			"daggers":
				var s1_t: float = clampf(t / 0.68, 0.0, 1.0)
				if s1_t > 0.0:
					var s1_inv: float = 1.0 - s1_t
					var a0: Vector2 = center + Vector2(-46.0 * sc, -42.0 * sc)
					var a1: Vector2 = center + Vector2(46.0 * sc, 42.0 * sc)
					_draw_tapered_slash(a0, a0.lerp(a1, clampf(s1_t * 2.2, 0.0, 1.0)), 8.5 * sc * s1_inv, Color(0.32, 0.92, 1.0, s1_inv * 0.88), Color(1.0, 1.0, 0.98, s1_inv))
				var s2_t: float = clampf((t - 0.16) / 0.74, 0.0, 1.0)
				if s2_t > 0.0:
					var s2_inv: float = 1.0 - s2_t
					var b0: Vector2 = center + Vector2(48.0 * sc, -40.0 * sc)
					var b1: Vector2 = center + Vector2(-48.0 * sc, 40.0 * sc)
					_draw_tapered_slash(b0, b0.lerp(b1, clampf(s2_t * 2.2, 0.0, 1.0)), 8.5 * sc * s2_inv, Color(1.0, 0.56, 0.18, s2_inv * 0.90), Color(1.0, 0.98, 0.84, s2_inv))
				var s3_t: float = clampf((t - 0.32) / 0.62, 0.0, 1.0)
				if s3_t > 0.0:
					var s3_inv: float = 1.0 - s3_t
					var c0: Vector2 = center + Vector2(-54.0 * sc, 6.0 * sc)
					var c1: Vector2 = center + Vector2(54.0 * sc, -8.0 * sc)
					_draw_tapered_slash(c0, c0.lerp(c1, clampf(s3_t * 2.4, 0.0, 1.0)), 5.8 * sc * s3_inv, Color(0.42, 0.96, 1.0, s3_inv * 0.82), Color(1.0, 1.0, 1.0, s3_inv))
				for p_var in parts:
					var p: Dictionary = p_var
					var pos: Vector2 = center + Vector2(float(p["vx"]) * age, float(p["vy"]) * age)
					var scol: Color = Color(0.38, 0.94, 1.0, inv_t) if bool(p["is_cyan"]) else Color(1.0, 0.64, 0.22, inv_t)
					draw_circle(pos, float(p["size"]) * inv_t, scol)

			"staff":
				var pop_r: float = lerpf(14.0, 62.0, 1.0 - pow(inv_t, 2.0)) * sc
				draw_circle(center, pop_r * 0.68, Color(0.58, 0.44, 1.0, inv_t * 0.34))
				draw_circle(center, pop_r * 0.32, Color(0.86, 0.94, 1.0, inv_t * 0.72))
				draw_arc(center, pop_r, 0.0, TAU, 30, Color(0.72, 0.58, 1.0, inv_t * 0.88), 4.6 * sc * inv_t, true)
				draw_arc(center, pop_r * 0.76, 0.0, TAU, 26, Color(0.62, 0.94, 1.0, inv_t * 0.84), 2.2 * sc, true)
				for p_var in parts:
					var p: Dictionary = p_var
					var ang: float = float(p["ang"]) + t * 0.85
					var dist: float = float(p["spd"]) * age
					var pos: Vector2 = center + Vector2(cos(ang) * dist, sin(ang) * dist)
					var sz: float = float(p["size"]) * (0.45 + 0.55 * inv_t)
					var tint: int = int(p["tint"])
					var scol: Color = Color(0.82, 0.68, 1.0, inv_t) if tint == 0 else (Color(0.56, 0.94, 1.0, inv_t) if tint == 1 else Color(1.0, 0.94, 0.64, inv_t))
					_draw_star_glint(pos, sz * 1.45, scol, Color(1.0, 1.0, 0.98, inv_t))

		if is_crit:
			_draw_crit_sunburst(center, sc, t, float(fx.get("rot", 0.0)))

	func _draw() -> void:
		if _headless_mode:
			return
		for fx_var in _effects:
			var fx: Dictionary = fx_var
			if str(fx.get("kind", "spell")) == "weapon":
				_draw_weapon_vfx(fx)
				continue
			var center: Vector2 = fx["center"]
			var sc: float = float(fx["scale"])
			var age: float = float(fx["age"])
			var life: float = maxf(0.01, float(fx["life"]))
			var t: float = clampf(age / life, 0.0, 1.0)
			var inv_t: float = 1.0 - t
			var elem: String = str(fx.get("elem", "neutral"))
			var col: Color = Color(0.45, 0.92, 1.0, inv_t)
			match elem:
				"fire":
					col = Color(1.0, 0.46, 0.18, inv_t)
				"water":
					col = Color(0.36, 0.92, 1.0, inv_t)
				"lightning":
					col = Color(1.0, 0.92, 0.36, inv_t)
				"wind":
					col = Color(0.36, 0.94, 0.64, inv_t)
				"earth":
					col = Color(0.92, 0.66, 0.24, inv_t)
				"light":
					col = Color(1.0, 0.95, 0.62, inv_t)
				"dark":
					col = Color(0.74, 0.38, 1.0, inv_t)
			var rad: float = lerpf(18.0, 88.0, 1.0 - pow(inv_t, 2.0)) * sc
			draw_circle(center, rad * 0.45, Color(col.r, col.g, col.b, inv_t * 0.26))
			draw_arc(center, rad, 0.0, TAU, 30, col, 4.4 * sc * inv_t, true)
			var parts: Array = fx.get("particles", [])
			for p_var in parts:
				var p: Dictionary = p_var
				var ang: float = float(p["ang"]) + t * 0.7
				var dist: float = float(p["spd"]) * age
				var pos: Vector2 = center + Vector2(cos(ang) * dist, sin(ang) * dist)
				draw_circle(pos, float(p["size"]) * inv_t, col)


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_initial_ctx = SceneRouter.pending_context.duplicate(true)
	var ctx: Dictionary = _initial_ctx
	_is_exhibition = bool(ctx.get("exhibition", false)) or bool(ctx.get("sparring", false))
	var default_ret: String = "fortress_courtyard" if _is_exhibition else GameState.current_map
	_return_map = str(ctx.get("return_map", default_ret))
	if not _is_exhibition and str(ctx.get("scene_id", "")) != "":
		GameState.flags.erase("flag_night_raid_completed")
		GameState.flags.erase("flag_malakor_defeated")
		GameState.flags.erase("flag_duel_05_won")
		GameState.flags.erase("flag_malakor_raid_won")
	var squads: Array = ctx.get("squads", _build_default_three_squads())
	var boss_ids: Array = ctx.get("boss_ids", ["boss_malakor_vanguard"])
	AudioManager.play_bgm("bgm_battle_raid_vanguard", 0.3)
	engine.start_raid_battle(squads, boss_ids)
	engine.boss_telegraph_started.connect(_on_boss_telegraph_started)
	engine.boss_phase_changed.connect(_on_boss_phase_changed)

	for i in range(engine.raid_squads.size()):
		var sq: Array = engine.raid_squads[i]
		_squad_alive_cache[i] = _count_squad_members(sq)
	_triggered_phases[0] = true

	_build_ui()
	if not resized.is_connected(_on_raid_resized):
		resized.connect(_on_raid_resized)
	_relayout_raid_stage()
	_refresh_all()
	_show_main_actions()

	# Show Phase I opening warlord taunt in log
	var boss: Dictionary = _get_primary_boss()
	var phases: Array = boss.get("phases", [])
	if phases.size() > 0:
		var p0: Dictionary = phases[0]
		var dlg: String = str(p0.get("dialogue", ""))
		if dlg != "":
			engine.battle_log.append(dlg)
			_refresh_log()


func _process(delta: float) -> void:
	if _headless:
		return
	_breath_t += delta
	var omega: float = TAU / 2.2
	if _boss_sprite != null and is_instance_valid(_boss_sprite):
		var boss: Dictionary = _get_primary_boss()
		var boss_uid: String = str(boss.get("uid", ""))
		var boss_hp: int = int(_visual_hp.get(boss_uid, int(boss.get("hp", 0))))
		if bool(boss.get("alive", false)) and boss_hp > 0:
			_boss_sprite.position.y = 2.0 + sin(_breath_t * omega) * 1.5
		else:
			_boss_sprite.position.y = 2.0
	for uid_var in _hero_cards.keys():
		var uid: String = str(uid_var)
		var info: Dictionary = _hero_cards[uid]
		var sp_v: Variant = info.get("sprite", null)
		if sp_v is Control and is_instance_valid(sp_v):
			var sp: Control = sp_v as Control
			var cur_hp: int = int(_visual_hp.get(uid, int(info.get("max_hp", 1))))
			if bool(info.get("alive", true)) and cur_hp > 0:
				sp.position.y = sin(_breath_t * omega + float(info.get("breath_phase", 0.0))) * 1.5
			else:
				sp.position.y = 0.0


func _exit_tree() -> void:
	if _unite_tween != null and _unite_tween.is_valid():
		_unite_tween.kill()
	_unite_tween = null
	if _boss_idle_tween != null and _boss_idle_tween.is_valid():
		_boss_idle_tween.kill()
	_boss_idle_tween = null
	if _arena_shake_tween != null and _arena_shake_tween.is_valid():
		_arena_shake_tween.kill()
	_arena_shake_tween = null
	if _battle_banner_tween != null and _battle_banner_tween.is_valid():
		_battle_banner_tween.kill()
	_battle_banner_tween = null
	_cleanup_active_popups()
	_cleanup_replay_tweens()
	_kill_telegraph_tweens()
	_main_action_buttons.clear()
	_unite_buttons.clear()
	_unite_focus_buttons.clear()
	_end_action_btn = null


func _track_replay_tween(tw: Tween) -> Tween:
	if tw == null:
		return null
	var live: Array[Tween] = []
	for prev in _active_replay_tweens:
		if prev != null and prev.is_valid():
			live.append(prev)
	live.append(tw)
	_active_replay_tweens = live
	return tw


func _cleanup_replay_tweens() -> void:
	for tw in _active_replay_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_active_replay_tweens.clear()


func _cleanup_active_popups() -> void:
	for tw in _active_popup_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_active_popup_tweens.clear()
	for lbl in _active_popups:
		if lbl != null and is_instance_valid(lbl):
			var parent: Node = lbl.get_parent()
			if parent != null:
				parent.remove_child(lbl)
			lbl.free()
	_active_popups.clear()


func _on_boss_telegraph_started(boss_name: String, skill_name: String, warning_text: String) -> void:
	_last_telegraph_warning = warning_text
	if _telegraph_lbl != null:
		_telegraph_lbl.text = "▲ %s IS CHARGING %s — USE DEFEND NEXT TURN!" % [boss_name.to_upper(), skill_name.to_upper()]


func _on_boss_phase_changed(_boss_name: String, phase: int, _bark: String) -> void:
	_last_phase_signal_num = maxi(_last_phase_signal_num, phase)
	var ph_idx: int = maxi(1, phase - 1)
	_triggered_phases[ph_idx] = true


func _is_fast_mode() -> bool:
	return bool(GameState.flags.get("battle_fast_mode", false))


func _speed_mult() -> float:
	return 2.0 if _is_fast_mode() else 1.0


func _speed_scale() -> float:
	return 1.0 / _speed_mult()


func _t(base_sec: float) -> float:
	return base_sec / _speed_mult()


func _wait_replay(base_sec: float) -> void:
	if _headless or base_sec <= 0.0 or not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	await tree.create_timer(_t(base_sec)).timeout


func toggle_battle_speed() -> bool:
	var next_fast: bool = not _is_fast_mode()
	GameState.flags["battle_fast_mode"] = next_fast
	if _spell_vfx_layer != null and is_instance_valid(_spell_vfx_layer):
		_spell_vfx_layer.set_speed_scale(_speed_scale())
	_refresh_speed_button()
	AudioManager.play_sfx("sfx_cursor")
	return next_fast


func _refresh_speed_button() -> void:
	if _speed_btn == null or not is_instance_valid(_speed_btn):
		return
	var fast: bool = _is_fast_mode()
	_speed_btn.text = "▶ Speed: 2×" if fast else "▶ Speed: 1×"
	var bdr: Color = Color(1.0, 0.88, 0.34, 1.0) if fast else UITheme.BORDER_GOLD
	var bg: Color = Color(0.32, 0.22, 0.08, 0.96) if fast else Color(0.12, 0.10, 0.18, 0.94)
	var hover_bg: Color = Color(0.42, 0.30, 0.10, 0.98) if fast else Color(0.20, 0.16, 0.28, 0.96)
	_speed_btn.add_theme_stylebox_override("normal", _make_compact_style(bg, bdr, 5, 2 if fast else 1, 10, 3))
	_speed_btn.add_theme_stylebox_override("hover", _make_compact_style(hover_bg, bdr, 5, 2, 10, 3))
	_speed_btn.add_theme_stylebox_override("pressed", _make_compact_style(hover_bg.darkened(0.15), bdr, 5, 2, 10, 3))
	_speed_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.52, 1.0) if fast else UITheme.TEXT_CREAM)
	_speed_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.72, 1.0))


func cycle_auto_tactic() -> int:
	var next_mode: int = CombatEngine.cycle_auto_tactic_mode()
	_refresh_tactic_button()
	AudioManager.play_sfx("sfx_cursor")
	return next_mode


func _get_tactic_accent_color(mode: int) -> Color:
	match mode:
		CombatEngine.AUTO_TACTIC_ALL_OUT:
			return Color(1.0, 0.44, 0.34, 1.0)
		CombatEngine.AUTO_TACTIC_CONSERVE_MP:
			return Color(0.46, 0.84, 1.0, 1.0)
		CombatEngine.AUTO_TACTIC_HEAL_FIRST:
			return Color(0.38, 0.94, 0.56, 1.0)
		_:
			return UITheme.BORDER_GOLD


func _refresh_tactic_button() -> void:
	if _tactic_btn == null or not is_instance_valid(_tactic_btn):
		return
	var mode: int = CombatEngine.get_auto_tactic_mode()
	var lbl: String = CombatEngine.get_auto_tactic_label(mode)
	_tactic_btn.text = "◈ Tactic: %s" % lbl
	var bdr: Color = _get_tactic_accent_color(mode)
	var is_non_default: bool = (mode != CombatEngine.AUTO_TACTIC_BALANCED)
	var bg: Color = bdr.darkened(0.76) if is_non_default else Color(0.12, 0.10, 0.18, 0.94)
	bg.a = 0.96
	var hover_bg: Color = bdr.darkened(0.64) if is_non_default else Color(0.20, 0.16, 0.28, 0.96)
	hover_bg.a = 0.98
	_tactic_btn.add_theme_stylebox_override("normal", _make_compact_style(bg, bdr, 5, 2 if is_non_default else 1, 10, 3))
	_tactic_btn.add_theme_stylebox_override("hover", _make_compact_style(hover_bg, bdr, 5, 2, 10, 3))
	_tactic_btn.add_theme_stylebox_override("pressed", _make_compact_style(hover_bg.darkened(0.15), bdr, 5, 2, 10, 3))
	_tactic_btn.add_theme_color_override("font_color", bdr.lightened(0.32) if is_non_default else UITheme.TEXT_CREAM)
	_tactic_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.80, 1.0))


func _input(event: InputEvent) -> void:
	if _handle_raid_input(event):
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _handle_raid_input(event):
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _is_confirm_action(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		return true
	if InputMap.has_action("confirm") and event.is_action_pressed("confirm"):
		return true
	return false


func _get_enabled_buttons(buttons: Array[Button]) -> Array[Button]:
	var enabled: Array[Button] = []
	for b in buttons:
		if b != null and is_instance_valid(b) and b.visible and not b.disabled:
			enabled.append(b)
	return enabled


func _wire_horizontal_focus_neighbors(buttons: Array[Button], wire_vertical: bool = false) -> void:
	var enabled: Array[Button] = _get_enabled_buttons(buttons)
	var n: int = enabled.size()
	if n == 0:
		return
	for i in range(n):
		var cur_b: Button = enabled[i]
		var prev_b: Button = enabled[(i - 1 + n) % n]
		var next_b: Button = enabled[(i + 1) % n]
		cur_b.focus_neighbor_left = cur_b.get_path_to(prev_b)
		cur_b.focus_neighbor_right = cur_b.get_path_to(next_b)
		cur_b.focus_previous = cur_b.get_path_to(prev_b)
		cur_b.focus_next = cur_b.get_path_to(next_b)
		if wire_vertical:
			cur_b.focus_neighbor_top = cur_b.get_path_to(prev_b)
			cur_b.focus_neighbor_bottom = cur_b.get_path_to(next_b)


func _step_focus_list(buttons: Array[Button], delta_idx: int) -> void:
	var enabled: Array[Button] = _get_enabled_buttons(buttons)
	if enabled.is_empty():
		return
	var vp: Viewport = get_viewport()
	var focused: Control = vp.gui_get_focus_owner() if vp != null else null
	var cur_idx: int = -1
	if focused is Button:
		cur_idx = enabled.find(focused as Button)
	var next_idx: int = 0
	if cur_idx < 0:
		next_idx = 0 if delta_idx >= 0 else enabled.size() - 1
	else:
		next_idx = (cur_idx + delta_idx + enabled.size()) % enabled.size()
	enabled[next_idx].grab_focus()
	AudioManager.play_sfx("sfx_cursor")


func _confirm_focus_list(buttons: Array[Button]) -> void:
	var enabled: Array[Button] = _get_enabled_buttons(buttons)
	if enabled.is_empty():
		return
	var vp: Viewport = get_viewport()
	var focused: Control = vp.gui_get_focus_owner() if vp != null else null
	var target_btn: Button = null
	if focused is Button:
		var fbtn: Button = focused as Button
		if enabled.has(fbtn):
			target_btn = fbtn
	if target_btn == null:
		target_btn = enabled[0]
	target_btn.pressed.emit()


func _trigger_button_slot(buttons: Array[Button], slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= buttons.size():
		return false
	var btn: Button = buttons[slot_idx]
	if btn == null or not is_instance_valid(btn) or not btn.visible:
		return false
	if btn.disabled:
		AudioManager.play_sfx("sfx_cancel")
		return true
	btn.pressed.emit()
	return true


func _digit_key_to_slot(kc: Key) -> int:
	match kc:
		KEY_1, KEY_KP_1:
			return 0
		KEY_2, KEY_KP_2:
			return 1
		KEY_3, KEY_KP_3:
			return 2
		KEY_4, KEY_KP_4:
			return 3
		KEY_5, KEY_KP_5:
			return 4
		KEY_6, KEY_KP_6:
			return 5
		KEY_7, KEY_KP_7:
			return 6
		KEY_8, KEY_KP_8:
			return 7
		KEY_9, KEY_KP_9:
			return 8
		_:
			return -1


func _get_end_screen_buttons() -> Array[Button]:
	var out: Array[Button] = []
	if _actions != null and is_instance_valid(_actions):
		for c in _actions.get_children():
			if c is Button:
				out.append(c as Button)
	return out


func _handle_raid_input(event: InputEvent) -> bool:
	if _in_end_screen:
		if _busy or _end_triggered:
			return false
		var end_btns: Array[Button] = _get_end_screen_buttons()
		if event is InputEventKey:
			var kev_end: InputEventKey = event as InputEventKey
			if not kev_end.pressed or kev_end.echo or kev_end.ctrl_pressed or kev_end.meta_pressed or kev_end.alt_pressed:
				return false
			var kc_end: Key = kev_end.keycode if kev_end.keycode != KEY_NONE else kev_end.physical_keycode
			if kc_end == KEY_LEFT or kc_end == KEY_A or kc_end == KEY_UP or kc_end == KEY_W:
				if end_btns.size() > 1:
					_step_focus_list(end_btns, -1)
					return true
			if kc_end == KEY_RIGHT or kc_end == KEY_D or kc_end == KEY_DOWN or kc_end == KEY_S:
				if end_btns.size() > 1:
					_step_focus_list(end_btns, 1)
					return true
			if kc_end == KEY_ENTER or kc_end == KEY_KP_ENTER or kc_end == KEY_SPACE:
				var vp_end: Viewport = get_viewport()
				var foc_end: Control = vp_end.gui_get_focus_owner() if vp_end != null else null
				if foc_end is Button and foc_end.get_parent() == _actions and not (foc_end as Button).disabled:
					(foc_end as Button).pressed.emit()
					return true
				if _end_action_btn != null and is_instance_valid(_end_action_btn) and not _end_action_btn.disabled:
					_end_action_btn.pressed.emit()
					return true
			return false
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up") or event.is_action_pressed("move_left") or event.is_action_pressed("move_up"):
			if end_btns.size() > 1:
				_step_focus_list(end_btns, -1)
				return true
		if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down") or event.is_action_pressed("move_right") or event.is_action_pressed("move_down"):
			if end_btns.size() > 1:
				_step_focus_list(end_btns, 1)
				return true
		if _is_confirm_action(event):
			var vp_end2: Viewport = get_viewport()
			var foc_end2: Control = vp_end2.gui_get_focus_owner() if vp_end2 != null else null
			if foc_end2 is Button and foc_end2.get_parent() == _actions and not (foc_end2 as Button).disabled:
				(foc_end2 as Button).pressed.emit()
				return true
			if _end_action_btn != null and is_instance_valid(_end_action_btn) and not _end_action_btn.disabled:
				_end_action_btn.pressed.emit()
				return true
		return false

	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return false
		if kev.ctrl_pressed or kev.meta_pressed or kev.alt_pressed:
			return false
		var kc: Key = kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode
		if kc == KEY_TAB:
			toggle_battle_speed()
			return true
		if kc == KEY_T:
			cycle_auto_tactic()
			return true
		if _busy:
			return false
		if _in_unite_menu:
			if kc == KEY_ESCAPE or kc == KEY_BACKSPACE or kev.is_action_pressed("cancel") or kev.is_action_pressed("ui_cancel"):
				AudioManager.play_sfx("sfx_cancel")
				_show_main_actions()
				return true
			var u_slot: int = _digit_key_to_slot(kc)
			if u_slot >= 0:
				return _trigger_button_slot(_unite_buttons, u_slot)
			if kc == KEY_UP or kc == KEY_W or kc == KEY_LEFT or kc == KEY_A:
				_step_focus_list(_unite_focus_buttons, -1)
				return true
			if kc == KEY_DOWN or kc == KEY_S or kc == KEY_RIGHT or kc == KEY_D:
				_step_focus_list(_unite_focus_buttons, 1)
				return true
			if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
				_confirm_focus_list(_unite_focus_buttons)
				return true
			return false

		var m_slot: int = _digit_key_to_slot(kc)
		if m_slot >= 0 and m_slot < 5:
			return _trigger_button_slot(_main_action_buttons, m_slot)
		if kc == KEY_LEFT or kc == KEY_A or kc == KEY_UP or kc == KEY_W:
			_step_focus_list(_main_action_buttons, -1)
			return true
		if kc == KEY_RIGHT or kc == KEY_D or kc == KEY_DOWN or kc == KEY_S:
			_step_focus_list(_main_action_buttons, 1)
			return true
		if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			_confirm_focus_list(_main_action_buttons)
			return true
		return false

	# Non-keyboard inputs (Gamepad RB / LB / D-Pad / Stick / Face Buttons)
	if event.is_action_pressed("quick_speed") or event.is_action_pressed("ui_page_down"):
		toggle_battle_speed()
		return true
	if event.is_action_pressed("ui_page_up"):
		cycle_auto_tactic()
		return true
	if _busy:
		return false
	if _in_unite_menu:
		if event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
			AudioManager.play_sfx("sfx_cancel")
			_show_main_actions()
			return true
		if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left") or event.is_action_pressed("move_up") or event.is_action_pressed("move_left"):
			_step_focus_list(_unite_focus_buttons, -1)
			return true
		if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right") or event.is_action_pressed("move_down") or event.is_action_pressed("move_right"):
			_step_focus_list(_unite_focus_buttons, 1)
			return true
		if _is_confirm_action(event):
			_confirm_focus_list(_unite_focus_buttons)
			return true
		return false

	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up") or event.is_action_pressed("move_left") or event.is_action_pressed("move_up"):
		_step_focus_list(_main_action_buttons, -1)
		return true
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down") or event.is_action_pressed("move_right") or event.is_action_pressed("move_down"):
		_step_focus_list(_main_action_buttons, 1)
		return true
	if _is_confirm_action(event):
		_confirm_focus_list(_main_action_buttons)
		return true
	return false


func _count_squad_members(sq: Array) -> int:
	var count: int = 0
	for sid_v in sq:
		if str(sid_v).strip_edges() != "":
			count += 1
	return count


func _pop_pool_first(pool: Array[String]) -> String:
	if pool.is_empty():
		return ""
	var sid: String = pool[0]
	pool.remove_at(0)
	return sid


func _fill_squad_slots_smart(slots: Array[String], s_pool: Array[String], m_pool: Array[String], l_pool: Array[String]) -> void:
	# First pass: place S/M into Front Row (0..2) and L/M into Back Row (3..5)
	for fi in range(3):
		if slots[fi] == "":
			if not s_pool.is_empty():
				slots[fi] = _pop_pool_first(s_pool)
			elif not m_pool.is_empty():
				slots[fi] = _pop_pool_first(m_pool)
	for bi in range(3, 6):
		if slots[bi] == "":
			if not l_pool.is_empty():
				slots[bi] = _pop_pool_first(l_pool)
			elif not m_pool.is_empty():
				slots[bi] = _pop_pool_first(m_pool)
	# Second pass: overflow only into remaining open slots if pools still have units
	for fi in range(3):
		if slots[fi] == "" and not l_pool.is_empty():
			# Only place L-range into Front Row if Back Row is already full
			var back_full: bool = slots[3] != "" and slots[4] != "" and slots[5] != ""
			if back_full:
				slots[fi] = _pop_pool_first(l_pool)
	for bi in range(3, 6):
		if slots[bi] == "" and not s_pool.is_empty():
			var front_full: bool = slots[0] != "" and slots[1] != "" and slots[2] != ""
			if front_full:
				slots[bi] = _pop_pool_first(s_pool)


func _compact_squad_trailing_empty(slots: Array[String]) -> Array:
	var last_non_empty: int = -1
	for i in range(slots.size()):
		if slots[i] != "":
			last_non_empty = i
	if last_non_empty < 0:
		return []
	var out_sq: Array = []
	for i in range(last_non_empty + 1):
		out_sq.append(slots[i])
	return out_sq


func _build_default_three_squads() -> Array:
	var used: Dictionary = {}
	var sq1: Array[String] = ["", "", "", "", "", ""]

	# 1. Seed Squad 1 directly from GameState.party_formation (preserving player's Front/Back row choices)
	var form_size: int = mini(6, GameState.party_formation.size())
	for slot_i in range(form_size):
		var sid: String = str(GameState.party_formation[slot_i]).strip_edges()
		if sid == "" or used.has(sid):
			continue
		if not GameState.recruited_stars.has(sid):
			continue
		if not bool(DataRegistry.stars.get(sid, {}).get("playable_in_battle", true)):
			continue
		sq1[slot_i] = sid
		used[sid] = true

	# 2. Gather remaining recruited playable stars, sorted by level descending
	var remaining: Array[Dictionary] = []
	var order_idx: int = 0
	for sid_var in GameState.recruited_stars.keys():
		var sid: String = str(sid_var).strip_edges()
		order_idx += 1
		if sid == "" or used.has(sid):
			continue
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		if not bool(sdef.get("playable_in_battle", true)):
			continue
		var st_lv: int = int(GameState.roster_state.get(sid, {}).get("level", 1))
		var wrng: String = str(sdef.get("weapon_range", "S")).strip_edges().to_upper()
		remaining.append({"id": sid, "level": st_lv, "range": wrng, "order": order_idx})

	remaining.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["level"]) != int(b["level"]):
			return int(a["level"]) > int(b["level"])
		return int(a["order"]) < int(b["order"])
	)

	var s_pool: Array[String] = []
	var m_pool: Array[String] = []
	var l_pool: Array[String] = []
	for entry in remaining:
		var sid: String = str(entry["id"])
		var wrng: String = str(entry["range"])
		if wrng == "L":
			l_pool.append(sid)
		elif wrng == "M":
			m_pool.append(sid)
		else:
			s_pool.append(sid)

	# 3. Fill any open slots in Squad 1, then build Squad 2 & Squad 3 with S->Front, L->Back, M->Flexible
	_fill_squad_slots_smart(sq1, s_pool, m_pool, l_pool)
	var sq2: Array[String] = ["", "", "", "", "", ""]
	_fill_squad_slots_smart(sq2, s_pool, m_pool, l_pool)
	var sq3: Array[String] = ["", "", "", "", "", ""]
	_fill_squad_slots_smart(sq3, s_pool, m_pool, l_pool)

	var out: Array = []
	for raw_sq in [sq1, sq2, sq3]:
		var trimmed: Array = _compact_squad_trailing_empty(raw_sq)
		if _count_squad_members(trimmed) > 0:
			out.append(trimmed)
	if out.is_empty():
		var active_ids: Array[String] = GameState.get_active_party_ids()
		if not active_ids.is_empty():
			out.append(active_ids)
	return out


func _build_ui() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cg_tex: Texture2D = DataRegistry.get_cg_texture("cg_night_raid_vanguard")
	bg.texture = cg_tex if cg_tex != null else DataRegistry.get_backdrop_texture("bg_red_lantern_night")
	add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.02, 0.06, 0.56)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)

	# Top Panel: Boss HP Bar + 3 Squad Tabs
	var top: PanelContainer = PanelContainer.new()
	top.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_DARK, UITheme.BORDER_CRIMSON, 6, 2, 16, 10))
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 12
	top.offset_bottom = 148
	add_child(top)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 6)
	top.add_child(tvb)

	var header_hb: HBoxContainer = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 14)
	header_hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	tvb.add_child(header_hb)

	_boss_name_lbl = _make_outlined_label("PRINCE MALAKOR & THE IRON VANGUARD", 19, UITheme.TEXT_GOLD, 4)
	_boss_name_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	_boss_name_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	_boss_name_lbl.custom_minimum_size = Vector2(0, 0)
	_boss_name_lbl.clip_text = true
	_boss_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header_hb.add_child(_boss_name_lbl)

	var header_right: HBoxContainer = HBoxContainer.new()
	header_right.size_flags_horizontal = SIZE_SHRINK_END
	header_right.size_flags_vertical = SIZE_SHRINK_CENTER
	header_right.add_theme_constant_override("separation", 12)
	header_hb.add_child(header_right)

	_boss_hp_lbl = _make_outlined_label("HP 0 / 0", 16, Color(1.0, 0.72, 0.70, 1.0), 3)
	_boss_hp_lbl.size_flags_horizontal = SIZE_SHRINK_END
	_boss_hp_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	_boss_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_boss_hp_lbl.custom_minimum_size = Vector2(180, 0)
	header_right.add_child(_boss_hp_lbl)

	_tactic_btn = Button.new()
	_tactic_btn.focus_mode = Control.FOCUS_NONE
	_tactic_btn.size_flags_horizontal = SIZE_SHRINK_END
	_tactic_btn.custom_minimum_size = Vector2(168, 26)
	_tactic_btn.add_theme_font_size_override("font_size", 12)
	_tactic_btn.tooltip_text = "Cycle Auto-Battle Tactic: Balanced / All-Out / Conserve MP / Heal First [T]"
	_tactic_btn.pressed.connect(func() -> void: cycle_auto_tactic())
	header_right.add_child(_tactic_btn)
	_refresh_tactic_button()

	_speed_btn = Button.new()
	_speed_btn.focus_mode = Control.FOCUS_NONE
	_speed_btn.size_flags_horizontal = SIZE_SHRINK_END
	_speed_btn.custom_minimum_size = Vector2(118, 26)
	_speed_btn.add_theme_font_size_override("font_size", 12)
	_speed_btn.tooltip_text = "Toggle Battle Speed 1× / 2× [Tab]"
	_speed_btn.pressed.connect(func() -> void: toggle_battle_speed())
	header_right.add_child(_speed_btn)
	_refresh_speed_button()

	_boss_bar = _make_hp_bar(100, 100, true)
	_boss_bar.custom_minimum_size = Vector2(0, 20)
	tvb.add_child(_boss_bar)

	_squad_tabs_row = HBoxContainer.new()
	_squad_tabs_row.add_theme_constant_override("separation", 10)
	tvb.add_child(_squad_tabs_row)

	# Arena Layer (Boss on Left, Active 6-Hero Squad on Right)
	_arena = Control.new()
	_arena.set_anchors_preset(PRESET_FULL_RECT)
	_arena.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_arena)

	_build_boss_stage()

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", _make_compact_style(Color(0.08, 0.06, 0.12, 0.80), UITheme.BORDER_GOLD, 8, 2, 12, 6))
	right_panel.position = Vector2(540.0, 194.0)
	right_panel.size = Vector2(716.0, 304.0)
	_arena.add_child(right_panel)
	_right_panel = right_panel

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 4)
	right_panel.add_child(right_vb)

	var squad_hdr: Label = UITheme.make_label("ACTIVE RAID SQUAD  (FRONT ROW  |  BACK ROW)", 13, UITheme.TEXT_GOLD)
	squad_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_vb.add_child(squad_hdr)

	_hero_grid = GridContainer.new()
	_hero_grid.columns = 2
	_hero_grid.size_flags_vertical = SIZE_EXPAND_FILL
	_hero_grid.add_theme_constant_override("h_separation", 10)
	_hero_grid.add_theme_constant_override("v_separation", 5)
	right_vb.add_child(_hero_grid)

	# Floating FX Layer
	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	_spell_vfx_layer = ElementalSpellVFX.new()
	_spell_vfx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.add_child(_spell_vfx_layer)

	# Bottom Panel: Log + Raid Command Buttons
	var bot: PanelContainer = PanelContainer.new()
	bot.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_DARK, UITheme.BORDER_GOLD, 6, 2, 16, 10))
	bot.set_anchors_preset(PRESET_BOTTOM_WIDE)
	bot.offset_left = 24
	bot.offset_right = -24
	bot.offset_top = -204
	bot.offset_bottom = -12
	add_child(bot)

	var bvb: VBoxContainer = VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 8)
	bot.add_child(bvb)

	_log_lbl = RichTextLabel.new()
	_log_lbl.bbcode_enabled = true
	_log_lbl.scroll_following = true
	_log_lbl.size_flags_vertical = SIZE_EXPAND_FILL
	_log_lbl.add_theme_font_size_override("normal_font_size", 15)
	_log_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	bvb.add_child(_log_lbl)

	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 10)
	bvb.add_child(_actions)

	_unite_bar = HBoxContainer.new()
	_unite_bar.add_theme_constant_override("separation", 8)
	_unite_bar.visible = false
	bvb.add_child(_unite_bar)

	var raid_key_hint: Label = UITheme.make_label("[1-5]: Command  •  [T]/LB: Tactic  •  [Tab]/RB: Speed  •  Esc/B: Back", 11, UITheme.TEXT_MUTED)
	raid_key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bvb.add_child(raid_key_hint)

	_build_telegraph_banner()
	_build_battle_banner()
	_build_unite_overlay()
	_build_squad_cutin_overlay()
	_build_phase_overlay()


func _build_boss_stage() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.position = _boss_base_pos
	_boss_box.size = Vector2(360.0, 304.0)
	_boss_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_box.add_theme_constant_override("separation", 4)
	_arena.add_child(_boss_box)

	var boss: Dictionary = _get_primary_boss()
	var boss_id: String = str(boss.get("id", "boss_malakor_vanguard"))

	var wrap: Control = Control.new()
	wrap.custom_minimum_size = Vector2(240.0, 214.0)
	_boss_box.add_child(wrap)

	var aura: Panel = Panel.new()
	aura.size = Vector2(204.0, 30.0)
	aura.position = Vector2(18.0, 178.0)
	var aura_sb: StyleBoxFlat = StyleBoxFlat.new()
	aura_sb.bg_color = Color(0.55, 0.08, 0.12, 0.48)
	aura_sb.border_color = Color(0.95, 0.28, 0.30, 0.65)
	aura_sb.set_border_width_all(2)
	aura_sb.set_corner_radius_all(15)
	aura.add_theme_stylebox_override("panel", aura_sb)
	wrap.add_child(aura)

	_boss_sprite = TextureRect.new()
	var sp_path: String = "res://assets/art/sprites/enemies/%s.png" % boss_id
	if ResourceLoader.exists(sp_path):
		_boss_sprite.texture = load(sp_path)
	elif ResourceLoader.exists("res://assets/art/sprites/enemies/boss_malakor_vanguard.png"):
		_boss_sprite.texture = load("res://assets/art/sprites/enemies/boss_malakor_vanguard.png")
	_boss_sprite.position = Vector2(18.0, 2.0)
	_boss_sprite.size = Vector2(204.0, 204.0)
	_boss_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wrap.add_child(_boss_sprite)

	_boss_phase_lbl = _make_outlined_label("Phase I — The Iron Vanguard Wall", 15, Color(1.0, 0.68, 0.52, 1.0), 4)
	_boss_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_phase_lbl.custom_minimum_size = Vector2(340.0, 22.0)
	_boss_phase_lbl.clip_text = true
	_boss_phase_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_boss_box.add_child(_boss_phase_lbl)

	_boss_intel_lbl = _make_outlined_label("◈ Affinity: Unknown", 12, Color(0.86, 0.78, 0.56, 1.0), 3)
	_boss_intel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intel_lbl.custom_minimum_size = Vector2(340.0, 18.0)
	_boss_intel_lbl.clip_text = true
	_boss_intel_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_boss_box.add_child(_boss_intel_lbl)

	_boss_badge_holder = CenterContainer.new()
	_boss_badge_holder.custom_minimum_size = Vector2(0, 22)
	_boss_box.add_child(_boss_badge_holder)


func _build_telegraph_banner() -> void:
	_telegraph_banner = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.04, 0.04, 0.95)
	sb.border_color = Color(1.0, 0.48, 0.16, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_telegraph_banner.add_theme_stylebox_override("panel", sb)
	_telegraph_banner.set_anchors_preset(PRESET_CENTER_TOP)
	_telegraph_banner.offset_left = -490
	_telegraph_banner.offset_right = 490
	_telegraph_banner.offset_top = 152
	_telegraph_banner.offset_bottom = 192
	_telegraph_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_telegraph_banner.visible = false
	add_child(_telegraph_banner)

	_telegraph_lbl = _make_outlined_label("", 15, Color(1.0, 0.88, 0.40, 1.0), 4)
	_telegraph_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telegraph_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_telegraph_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_telegraph_banner.add_child(_telegraph_lbl)


func _build_battle_banner() -> void:
	_battle_banner = PanelContainer.new()
	_battle_banner.name = "TacticalProclamationBanner"
	_battle_banner.add_theme_stylebox_override("panel", _make_compact_style(Color(0.18, 0.04, 0.06, 0.96), Color(1.0, 0.72, 0.24, 1.0), 8, 3, 24, 10))
	_battle_banner.set_anchors_preset(PRESET_CENTER_TOP)
	_battle_banner.offset_left = -380
	_battle_banner.offset_right = 380
	_battle_banner.offset_top = 196
	_battle_banner.offset_bottom = 270
	_battle_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_battle_banner.visible = false
	add_child(_battle_banner)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = MOUSE_FILTER_IGNORE
	_battle_banner.add_child(vb)

	_battle_banner_title_lbl = _make_outlined_label("", 18, Color(1.0, 0.92, 0.50, 1.0), 4)
	_battle_banner_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_banner_title_lbl.custom_minimum_size = Vector2(700.0, 26.0)
	_battle_banner_title_lbl.clip_text = true
	_battle_banner_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_battle_banner_title_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	vb.add_child(_battle_banner_title_lbl)

	_battle_banner_sub_lbl = _make_outlined_label("", 13, UITheme.TEXT_CREAM, 3)
	_battle_banner_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_banner_sub_lbl.custom_minimum_size = Vector2(700.0, 20.0)
	_battle_banner_sub_lbl.clip_text = true
	_battle_banner_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_battle_banner_sub_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	vb.add_child(_battle_banner_sub_lbl)


func _hide_battle_banner() -> void:
	if _battle_banner_tween != null and _battle_banner_tween.is_valid():
		_battle_banner_tween.kill()
	_battle_banner_tween = null
	if _battle_banner != null and is_instance_valid(_battle_banner):
		_battle_banner.visible = false
		_battle_banner.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_battle_banner.scale = Vector2(1.0, 1.0)


func _show_battle_banner(title: String, subtitle: String, accent: Color = Color(1.0, 0.72, 0.24, 1.0)) -> void:
	if _battle_banner == null or not is_instance_valid(_battle_banner):
		return
	if _battle_banner_tween != null and _battle_banner_tween.is_valid():
		_battle_banner_tween.kill()
	_battle_banner_tween = null

	var bg_col: Color = accent.darkened(0.82)
	bg_col.a = 0.96
	_battle_banner.add_theme_stylebox_override("panel", _make_compact_style(bg_col, accent, 8, 3, 24, 10))
	_battle_banner_title_lbl.text = title
	_battle_banner_title_lbl.add_theme_color_override("font_color", accent.lightened(0.45))
	_battle_banner_sub_lbl.text = subtitle
	_battle_banner_sub_lbl.visible = subtitle.strip_edges() != ""
	_battle_banner.visible = true
	_battle_banner.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_battle_banner.scale = Vector2(1.0, 1.0)

	if _headless:
		return

	_battle_banner.modulate.a = 0.0
	_battle_banner.scale = Vector2(0.92, 0.92)
	_battle_banner.pivot_offset = _battle_banner.size * 0.5
	_battle_banner_tween = create_tween()
	_battle_banner_tween.set_parallel(true)
	_battle_banner_tween.tween_property(_battle_banner, "modulate:a", 1.0, _t(0.18))
	_battle_banner_tween.tween_property(_battle_banner, "scale", Vector2(1.0, 1.0), _t(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_battle_banner_tween.chain().tween_interval(_t(1.65))
	_battle_banner_tween.chain().tween_property(_battle_banner, "modulate:a", 0.0, _t(0.26))
	_battle_banner_tween.chain().tween_callback(func() -> void:
		if _battle_banner != null and is_instance_valid(_battle_banner):
			_battle_banner.visible = false
			_battle_banner.modulate.a = 1.0
	)


func _trigger_unite_proclamation_banner(ev: Dictionary) -> void:
	var uname: String = str(ev.get("name", "Unite Attack")).strip_edges()
	if uname == "":
		uname = "Unite Attack"
	var total_dmg: int = int(ev.get("total_damage", ev.get("damage", 0)))
	var bond_bonus: float = float(ev.get("bond_bonus", 0.0))
	if bond_bonus <= 0.0:
		var stars_v: Variant = ev.get("stars", [])
		if typeof(stars_v) == TYPE_ARRAY:
			for sid_v in (stars_v as Array):
				bond_bonus += GameState.get_bond_bonus(str(sid_v))
	var bond_pct: int = int(round(bond_bonus * 100.0))
	var sub_parts: Array[String] = []
	if total_dmg > 0:
		sub_parts.append("TOTAL BURST: %d DMG" % total_dmg)
	if bond_pct > 0:
		sub_parts.append("★ +%d%% BOND SYNERGY ★" % bond_pct)
	if sub_parts.is_empty():
		var callout_s: String = str(ev.get("callout", "")).strip_edges()
		if callout_s != "":
			sub_parts.append(callout_s)
	_show_battle_banner("✦ UNITE COMBO: %s ✦" % uname.to_upper(), "  •  ".join(sub_parts), Color(1.0, 0.84, 0.28, 1.0))


func _build_squad_cutin_overlay() -> void:
	_squad_cutin_overlay = Control.new()
	_squad_cutin_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_squad_cutin_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_squad_cutin_overlay.visible = false
	add_child(_squad_cutin_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.52)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	_squad_cutin_overlay.add_child(dim)

	_squad_cutin_strip = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.19, 0.97)
	sb.border_color = UITheme.BORDER_GOLD
	sb.border_width_top = 4
	sb.border_width_bottom = 4
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_squad_cutin_strip.add_theme_stylebox_override("panel", sb)
	var cutin_vp: Vector2 = _get_stage_viewport_size()
	_squad_cutin_strip.size = Vector2(cutin_vp.x, 174.0)
	_squad_cutin_strip.position = Vector2(cutin_vp.x, _get_squad_cutin_y(cutin_vp.y))
	_squad_cutin_overlay.add_child(_squad_cutin_strip)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	_squad_cutin_strip.add_child(vb)

	_squad_cutin_tag_lbl = _make_outlined_label("◆  NIGHT RAID SQUAD ROTATION  ◆", 14, Color(1.0, 0.86, 0.44, 1.0), 3)
	_squad_cutin_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_squad_cutin_tag_lbl)

	_squad_cutin_title_lbl = _make_outlined_label("", 28, Color(1.0, 0.94, 0.62, 1.0), 5)
	_squad_cutin_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_squad_cutin_title_lbl)

	_squad_cutin_sprites_box = HBoxContainer.new()
	_squad_cutin_sprites_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_squad_cutin_sprites_box.add_theme_constant_override("separation", 12)
	vb.add_child(_squad_cutin_sprites_box)

	_squad_cutin_sub_lbl = _make_outlined_label("", 14, UITheme.TEXT_CREAM, 3)
	_squad_cutin_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_squad_cutin_sub_lbl)


func _build_unite_overlay() -> void:
	_unite_overlay = Control.new()
	_unite_overlay.name = "UniteCutinOverlay"
	_unite_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_unite_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_overlay.visible = false
	add_child(_unite_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.01, 0.02, 0.56)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_overlay.add_child(dim)

	_unite_flash = ColorRect.new()
	_unite_flash.name = "UniteImpactFlash"
	_unite_flash.set_anchors_preset(PRESET_FULL_RECT)
	_unite_flash.color = Color(1.0, 0.92, 0.65, 0.0)
	_unite_flash.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_overlay.add_child(_unite_flash)

	_unite_strip = PanelContainer.new()
	_unite_strip.name = "UniteCutinStrip"
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.36, 0.04, 0.08, 0.97)
	sb.border_color = Color(1.0, 0.84, 0.32, 1.0)
	sb.border_width_top = 5
	sb.border_width_bottom = 5
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	sb.shadow_size = 12
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_unite_strip.add_theme_stylebox_override("panel", sb)
	var unite_vp: Vector2 = _get_stage_viewport_size()
	_unite_strip.size = Vector2(unite_vp.x, 188.0)
	_unite_strip.position = Vector2(-unite_vp.x, _get_unite_strip_y(unite_vp.y))
	_unite_strip.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_overlay.add_child(_unite_strip)

	var strip_vb: VBoxContainer = VBoxContainer.new()
	strip_vb.add_theme_constant_override("separation", 6)
	strip_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	strip_vb.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_strip.add_child(strip_vb)

	var top_trim: ColorRect = ColorRect.new()
	top_trim.custom_minimum_size = Vector2(0.0, 2.0)
	top_trim.color = Color(1.0, 0.88, 0.44, 0.72)
	top_trim.mouse_filter = MOUSE_FILTER_IGNORE
	strip_vb.add_child(top_trim)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.size_flags_vertical = SIZE_EXPAND_FILL
	hb.mouse_filter = MOUSE_FILTER_IGNORE
	strip_vb.add_child(hb)

	_unite_portraits_box = HBoxContainer.new()
	_unite_portraits_box.name = "UnitePortraitsBox"
	_unite_portraits_box.add_theme_constant_override("separation", 12)
	_unite_portraits_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_unite_portraits_box.mouse_filter = MOUSE_FILTER_IGNORE
	hb.add_child(_unite_portraits_box)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	hdr_hb.add_theme_constant_override("separation", 14)
	hdr_hb.mouse_filter = MOUSE_FILTER_IGNORE
	vb.add_child(hdr_hb)

	var tag: Label = _make_outlined_label("✦  RAID UNITE ASSAULT  ✦", 14, Color(1.0, 0.88, 0.46, 1.0), 3)
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	hdr_hb.add_child(tag)

	_unite_bond_pill = PanelContainer.new()
	_unite_bond_pill.name = "UniteBondSynergyPill"
	_unite_bond_pill.add_theme_stylebox_override("panel", _make_compact_style(Color(0.80, 0.54, 0.08, 0.98), Color(1.0, 0.96, 0.66, 1.0), 10, 2, 12, 3))
	_unite_bond_pill.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_bond_pill.visible = false
	hdr_hb.add_child(_unite_bond_pill)

	_unite_bond_lbl = _make_outlined_label("★ BOND SYNERGY +15%", 13, Color(1.0, 0.98, 0.84, 1.0), 3)
	_unite_bond_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_bond_pill.add_child(_unite_bond_lbl)

	_unite_name_lbl = _make_outlined_label("", 32, Color(1.0, 0.93, 0.54, 1.0), 5)
	_unite_name_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	vb.add_child(_unite_name_lbl)

	_unite_callout_lbl = _make_outlined_label("", 17, UITheme.TEXT_CREAM, 3)
	_unite_callout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unite_callout_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	vb.add_child(_unite_callout_lbl)

	var bot_trim: ColorRect = ColorRect.new()
	bot_trim.custom_minimum_size = Vector2(0.0, 2.0)
	bot_trim.color = Color(1.0, 0.88, 0.44, 0.72)
	bot_trim.mouse_filter = MOUSE_FILTER_IGNORE
	strip_vb.add_child(bot_trim)


func _build_phase_overlay() -> void:
	_phase_overlay = Control.new()
	_phase_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_phase_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_phase_overlay.visible = false
	add_child(_phase_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.12, 0.01, 0.03, 0.46)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	_phase_overlay.add_child(dim)

	_phase_panel = PanelContainer.new()
	var sb: StyleBoxFlat = _make_compact_style(Color(0.20, 0.03, 0.06, 0.97), Color(0.95, 0.30, 0.28, 1.0), 8, 4, 28, 16)
	_phase_panel.add_theme_stylebox_override("panel", sb)
	_phase_panel.set_anchors_preset(PRESET_CENTER)
	_phase_panel.offset_left = -470
	_phase_panel.offset_right = 470
	_phase_panel.offset_top = -90
	_phase_panel.offset_bottom = 60
	_phase_overlay.add_child(_phase_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	_phase_panel.add_child(vb)

	_phase_title_lbl = _make_outlined_label("▲  PHASE TRANSITION  ▲", 19, Color(1.0, 0.45, 0.40, 1.0), 4)
	_phase_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_phase_title_lbl)

	_phase_text_lbl = _make_outlined_label("", 22, UITheme.TEXT_GOLD, 4)
	_phase_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_phase_text_lbl)


func _show_main_actions() -> void:
	_hide_battle_banner()
	_in_unite_menu = false
	_unite_bar.visible = false
	_actions.visible = true
	_clear_button_bar_safe(_actions)
	_main_action_buttons.clear()
	_unite_buttons.clear()
	_unite_focus_buttons.clear()
	_end_action_btn = null

	var boss: Dictionary = _get_primary_boss()
	var boss_charging: bool = bool(boss.get("alive", false)) and bool(boss.get("charging_ultimate", false))

	var b_smart: Button = Button.new()
	b_smart.text = "[1] Smart Volley (Guard)" if boss_charging else "[1] Smart Volley"
	b_smart.tooltip_text = "Execute round using active Auto-Battle Tactic (%s) [1] ([T] to cycle)" % CombatEngine.get_auto_tactic_label()
	b_smart.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(b_smart, UITheme.BORDER_GOLD)
	b_smart.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		_execute_round_mode("smart", {})
	)
	_actions.add_child(b_smart)
	_main_action_buttons.append(b_smart)

	var b_all: Button = Button.new()
	b_all.text = "[2] All-Out Assault!"
	b_all.tooltip_text = "Full physical/magic assault by the active squad [2]"
	b_all.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(b_all, UITheme.BORDER_CRIMSON)
	b_all.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		_execute_round_mode("attack", {})
	)
	_actions.add_child(b_all)
	_main_action_buttons.append(b_all)

	var b_def: Button = Button.new()
	b_def.text = "[3] ◆ DEFEND ALL!" if boss_charging else "[3] ◆ Defend All"
	b_def.tooltip_text = "Brace entire squad to halve incoming damage [3]"
	b_def.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(b_def, Color(0.42, 0.88, 1.0, 1.0) if boss_charging else UITheme.BORDER_GOLD)
	b_def.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_block_clang")
		_execute_round_mode("defend", {})
	)
	_actions.add_child(b_def)
	_main_action_buttons.append(b_def)

	var unites: Array[Dictionary] = engine.get_available_unites()
	var b_unite: Button = Button.new()
	b_unite.size_flags_horizontal = SIZE_EXPAND_FILL
	if unites.is_empty():
		b_unite.text = "[4] Unite (None)"
		b_unite.disabled = true
		UITheme.style_button(b_unite, UITheme.BORDER_GOLD)
	else:
		b_unite.text = "[4] ★ Unite! (%d)" % unites.size()
		b_unite.tooltip_text = "Choose a synchronized Unite Attack [4]"
		UITheme.style_button(b_unite, Color(0.95, 0.65, 0.22, 1.0))
		b_unite.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_confirm")
			_open_unite_selector(unites)
		)
	_actions.add_child(b_unite)
	_main_action_buttons.append(b_unite)

	var has_next_squad: bool = engine.current_raid_squad + 1 < engine.raid_squads.size()
	var b_rot: Button = Button.new()
	b_rot.text = "[5] Rotate Squad %d" % (engine.current_raid_squad + 2) if has_next_squad else "[5] Final Squad"
	b_rot.tooltip_text = "Deploy the next reserve squad [5]" if has_next_squad else "No reserve squads remaining"
	b_rot.size_flags_horizontal = SIZE_EXPAND_FILL
	b_rot.disabled = not has_next_squad
	UITheme.style_button(b_rot, UITheme.BORDER_GOLD)
	b_rot.pressed.connect(func() -> void: _rotate_squad_manually())
	_actions.add_child(b_rot)
	_main_action_buttons.append(b_rot)

	_wire_horizontal_focus_neighbors(_main_action_buttons, false)

	if boss_charging:
		b_def.call_deferred("grab_focus")
	else:
		b_smart.call_deferred("grab_focus")


func _open_unite_selector(unites: Array[Dictionary]) -> void:
	_in_unite_menu = true
	_actions.visible = false
	_unite_bar.visible = true
	_clear_button_bar_safe(_unite_bar)
	_unite_buttons.clear()
	_unite_focus_buttons.clear()

	var first_btn: Button = null
	var shown: int = mini(4, unites.size())
	for i in range(shown):
		var u: Dictionary = unites[i]
		var mult: float = float(u.get("damage_multiplier", u.get("multiplier", 1.8)))
		var u_desc: String = str(u.get("description", u.get("desc", ""))).strip_edges()
		var b: Button = Button.new()
		b.text = "[%d] ★ %s (x%.1f)" % [i + 1, str(u["name"]), mult]
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = u_desc if u_desc != "" else str(u["name"])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(b, UITheme.BORDER_CRIMSON)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_confirm")
			_execute_round_mode("unite", u)
		)
		_unite_bar.add_child(b)
		_unite_buttons.append(b)
		_unite_focus_buttons.append(b)
		if first_btn == null:
			first_btn = b

	var back_b: Button = Button.new()
	back_b.text = "← Back (Esc)"
	UITheme.style_button(back_b, UITheme.BORDER_GOLD)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cancel")
		_show_main_actions()
	)
	_unite_bar.add_child(back_b)
	_unite_focus_buttons.append(back_b)

	_wire_horizontal_focus_neighbors(_unite_focus_buttons, true)

	if first_btn != null:
		first_btn.call_deferred("grab_focus")
	else:
		back_b.call_deferred("grab_focus")


func _rotate_squad_manually() -> void:
	if _busy or _in_end_screen:
		return
	_squad_alive_cache[engine.current_raid_squad] = _count_active_alive()
	if engine.advance_raid_squad():
		_busy = true
		_refresh_all()
		if not _headless:
			await _play_squad_rotation_cutin(engine.current_raid_squad)
		else:
			AudioManager.play_sfx("sfx_war_horn")
		_busy = false
		_show_main_actions()


func _execute_round_mode(mode: String, unite_dict: Dictionary) -> void:
	if _busy or _in_end_screen:
		return
	_busy = true
	_in_unite_menu = false
	_actions.visible = false
	_unite_bar.visible = false

	# Snapshot visual HP before CombatEngine mutates state
	_visual_hp.clear()
	_popup_offsets.clear()
	for a in engine.allies:
		_visual_hp[str(a["uid"])] = int(a["hp"])
	for e in engine.enemies:
		_visual_hp[str(e["uid"])] = int(e["hp"])

	var prev_squad: int = engine.current_raid_squad
	var cmds: Array[Dictionary] = []
	if mode == "defend":
		for a in engine.allies:
			if bool(a.get("alive", false)):
				cmds.append({"actor_uid": str(a["uid"]), "type": "defend"})
	else:
		cmds = engine.build_auto_commands("attack" if mode == "attack" else "smart")

	if mode == "unite" and not unite_dict.is_empty():
		var boss: Dictionary = _get_primary_boss()
		var boss_uid: String = str(boss.get("uid", ""))
		var req_stars: Array = unite_dict.get("required_stars", [])
		var req_star_set: Dictionary = {}
		for rs_v in req_stars:
			var rs_s: String = str(rs_v).strip_edges()
			if rs_s != "":
				req_star_set[rs_s] = true
		var lead_uid: String = ""
		var partner_uids: Dictionary = {}
		for a in engine.allies:
			if bool(a["alive"]) and req_star_set.has(str(a["id"])):
				var a_uid: String = str(a["uid"])
				if lead_uid == "":
					lead_uid = a_uid
				else:
					partner_uids[a_uid] = true
		if lead_uid == "" and engine.allies.size() > 0:
			lead_uid = str(engine.allies[0]["uid"])
		var filtered_cmds: Array[Dictionary] = []
		var replaced: bool = false
		for c_dict in cmds:
			var c_uid: String = str(c_dict.get("actor_uid", ""))
			if partner_uids.has(c_uid):
				continue
			if c_uid == lead_uid:
				filtered_cmds.append({"actor_uid": lead_uid, "type": "unite", "unite": unite_dict, "target_uid": boss_uid})
				replaced = true
			else:
				filtered_cmds.append(c_dict)
		if not replaced and lead_uid != "":
			filtered_cmds.push_front({"actor_uid": lead_uid, "type": "unite", "unite": unite_dict, "target_uid": boss_uid})
		cmds = filtered_cmds

	var events: Array[Dictionary] = engine.execute_round(cmds)

	# If squad auto-rotated during round, cache previous squad as 0 alive
	if engine.current_raid_squad != prev_squad:
		_squad_alive_cache[prev_squad] = 0
	_squad_alive_cache[engine.current_raid_squad] = _count_active_alive()

	await _play_raid_events(events)
	await _check_and_play_boss_phase_banners()

	_refresh_all()
	_busy = false

	var out: String = engine.get_battle_outcome()
	if out == "victory":
		_hide_battle_banner()
		_in_end_screen = true
		_end_triggered = false
		AudioManager.play_bgm("bgm_victory", 0.25)
		_actions.visible = true
		_clear_button_bar_safe(_actions)
		_main_action_buttons.clear()
		var cont: Button = Button.new()
		cont.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(cont, UITheme.BORDER_GOLD)
		if _is_exhibition:
			cont.text = "Sparring Raid Complete! Return to Fortress →"
			var spar_ret: String = str(_initial_ctx.get("return_map", "fortress_courtyard"))
			cont.pressed.connect(func() -> void:
				if _end_triggered:
					return
				_end_triggered = true
				GameState.heal_party_full()
				SceneRouter.goto_map(spar_ret, "return")
			)
		else:
			engine.apply_rewards_and_sync_state()
			GameState.set_flag("flag_malakor_raid_won", true)
			GameState.set_flag("flag_night_raid_completed", true)
			GameState.flags.erase("flag_night_raid_retreated")
			cont.text = "Malakor's Vanguard Shattered! Advance to Final Duel →"
			cont.pressed.connect(func() -> void:
				if _end_triggered:
					return
				_end_triggered = true
				SceneRouter.goto_duel("duel_05", _return_map)
			)
		_actions.add_child(cont)
		_end_action_btn = cont
		cont.call_deferred("grab_focus")
	elif out == "defeat":
		_hide_battle_banner()
		_in_end_screen = true
		_end_triggered = false
		if not _is_exhibition:
			GameState.flags.erase("flag_night_raid_completed")
			GameState.flags.erase("flag_malakor_defeated")
			GameState.flags.erase("flag_duel_05_won")
			GameState.flags.erase("flag_malakor_raid_won")
		AudioManager.play_bgm("bgm_gameover", 0.25)
		_actions.visible = true
		_clear_button_bar_safe(_actions)
		_main_action_buttons.clear()
		var retry: Button = Button.new()
		retry.text = "⚔ Regroup & Retry Night Raid"
		retry.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(retry, UITheme.BORDER_GOLD)
		retry.pressed.connect(func() -> void:
			if _end_triggered:
				return
			_end_triggered = true
			GameState.heal_party_full()
			SceneRouter.goto_raid_battle(_initial_ctx.duplicate(true))
		)
		_actions.add_child(retry)
		var retreat: Button = Button.new()
		retreat.text = "↩ Return to Fortress"
		retreat.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(retreat, UITheme.BORDER_CRIMSON)
		retreat.pressed.connect(func() -> void:
			if _end_triggered:
				return
			_end_triggered = true
			GameState.heal_party_full()
			if _is_exhibition:
				SceneRouter.goto_map(str(_initial_ctx.get("return_map", "fortress_courtyard")), "return")
			else:
				GameState.flags.erase("flag_night_raid_completed")
				GameState.flags.erase("flag_malakor_defeated")
				GameState.flags.erase("flag_duel_05_won")
				GameState.flags.erase("flag_malakor_raid_won")
				GameState.set_flag("flag_night_raid_retreated", true)
				SceneRouter.goto_map("fortress_courtyard", "default")
		)
		_actions.add_child(retreat)
		var defeat_btns: Array[Button] = [retry, retreat]
		_wire_horizontal_focus_neighbors(defeat_btns, false)
		_end_action_btn = retry
		retry.call_deferred("grab_focus")
	else:
		_show_main_actions()


func _play_raid_events(events: Array[Dictionary]) -> void:
	var boss: Dictionary = _get_primary_boss()
	var boss_uid: String = str(boss.get("uid", ""))
	var boss_name: String = str(boss.get("name", "Boss"))

	for ev in events:
		if not is_inside_tree():
			return
		var ev_type: String = str(ev.get("type", ""))
		var txt: String = str(ev.get("text", ""))
		var target_uid: String = str(ev.get("target_uid", ""))
		var target_name: String = str(ev.get("target", ""))
		var actor_name: String = str(ev.get("actor", ""))
		var actor_uid: String = str(ev.get("actor_uid", ""))
		var amount: int = int(ev.get("amount", 0))
		var hits_boss: bool = (target_uid == boss_uid and boss_uid != "") or (target_name == boss_name)
		var is_boss_actor: bool = (actor_uid == boss_uid and boss_uid != "") or (actor_name == boss_name)
		var hero_card_info: Dictionary = _find_hero_card(target_uid, target_name)
		var actor_card_info: Dictionary = _find_hero_card(actor_uid, actor_name)

		_refresh_log()

		match ev_type:
			"unite_banner":
				AudioManager.play_sfx("sfx_unite_activate")
				_shake_arena(9.5, 0.26)
				_trigger_unite_proclamation_banner(ev)
				await _play_unite_cutin(ev)
			"boss_phase":
				var ph_num: int = int(ev.get("phase", 2))
				_triggered_phases[maxi(1, ph_num - 1)] = true
				var bp_name: String = str(ev.get("phase_name", "Phase %d" % ph_num)).strip_edges()
				if bp_name == "":
					bp_name = "Phase %d" % ph_num
				var bp_dlg: String = str(ev.get("phase_dialogue", txt)).strip_edges()
				if _boss_phase_lbl != null and is_instance_valid(_boss_phase_lbl):
					_boss_phase_lbl.text = bp_name
				AudioManager.play_sfx("sfx_war_horn")
				_shake_arena(12.0, 0.36)
				_refresh_boss_badges()
				_show_battle_banner("✦ %s — %s ✦" % [boss_name.to_upper(), bp_name.to_upper()], bp_dlg, Color(1.0, 0.36, 0.16, 1.0))
				await _play_phase_banner("▲  %s — %s  ▲" % [boss_name.to_upper(), bp_name.to_upper()], bp_dlg)
			"boss_telegraph":
				AudioManager.play_sfx("sfx_war_horn")
				_shake_arena(7.5, 0.24)
				_spawn_popup_at(_boss_box.position + Vector2(50.0, 20.0), "CHARGING!", Color(1.0, 0.54, 0.18, 1.0), 26, true, "boss")
				_refresh_telegraph_banner()
				_refresh_boss_badges()
				await _wait_replay(0.32)
			"boss_ultimate_banner":
				_kill_telegraph_tweens()
				if _telegraph_banner != null:
					_telegraph_banner.visible = false
				AudioManager.play_sfx("sfx_war_horn")
				_shake_arena(15.0, 0.38)
				_animate_raid_lunge(true, {})
				if _spell_vfx_layer != null:
					var ult_elem: String = _infer_ultimate_element(str(ev.get("skill_name", "")), boss_name)
					_spell_vfx_layer.spawn_spell_vfx(_get_boss_center(), ult_elem, 1.25, _speed_scale())
					_spell_vfx_layer.spawn_spell_vfx(_get_squad_vfx_target(), ult_elem, 1.70, _speed_scale())
				await _play_phase_banner("★  %s — ULTIMATE  ★" % boss_name.to_upper(), txt)
			"boss_ultimate_hit":
				var was_guarded: bool = bool(ev.get("guarded", false))
				if was_guarded:
					AudioManager.play_sfx("sfx_block_clang")
					_animate_hero_hit(hero_card_info, Color(0.65, 1.75, 2.2, 1.0))
					_spawn_popup_over_hero(hero_card_info, "GUARDED! -%d" % amount, Color(0.48, 0.96, 1.0, 1.0), 21, false)
				else:
					AudioManager.play_sfx("sfx_heavy_strike")
					_animate_hero_hit(hero_card_info, Color(2.2, 0.45, 0.30, 1.0))
					_spawn_popup_over_hero(hero_card_info, "-%d!" % amount, Color(1.0, 0.34, 0.22, 1.0), 25, true)
					_shake_arena(10.0, 0.22)
				_update_visual_hero_hp(hero_card_info, -amount)
				await _wait_replay(0.16)
			"raid_rotate":
				_refresh_squad_tabs()
				_refresh_hero_cards()
				if not _headless:
					await _play_squad_rotation_cutin(engine.current_raid_squad)
				else:
					AudioManager.play_sfx("sfx_war_horn")
			"crit":
				var crit_default_sz: int = 29 if hits_boss else 24
				var crit_style: Dictionary = _resolve_damage_popup_style(ev, Color(1.0, 0.64, 0.20, 1.0), crit_default_sz)
				AudioManager.play_sfx("sfx_crit_hit")
				_animate_raid_lunge(is_boss_actor, actor_card_info)
				if _spell_vfx_layer != null:
					var crit_weapon: String = _resolve_attacker_weapon_type(ev, actor_card_info, is_boss_actor)
					var crit_target_pos: Vector2 = _get_boss_center() if hits_boss else _get_hero_card_center(hero_card_info)
					var crit_origin_pos: Vector2 = _get_boss_center() if is_boss_actor else _get_hero_card_center(actor_card_info)
					_spell_vfx_layer.spawn_weapon_vfx(crit_target_pos, crit_weapon, true, not is_boss_actor, crit_origin_pos, _speed_scale())
				if hits_boss:
					_animate_boss_hit(Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.50, 0.22, 1.0))
					_spawn_popup_at(_boss_box.position + Vector2(50.0, 26.0), str(crit_style["text"]), crit_style["color"] as Color, int(crit_style["font_size"]), bool(crit_style["is_big"]), "boss", crit_style)
					_update_visual_boss_hp(-amount)
				else:
					_animate_hero_hit(hero_card_info, Color(2.8, 2.8, 2.8, 1.0), Color(1.9, 0.45, 0.25, 1.0))
					_spawn_popup_over_hero(hero_card_info, str(crit_style["text"]), crit_style["color"] as Color, int(crit_style["font_size"]), bool(crit_style["is_big"]), crit_style)
					_update_visual_hero_hp(hero_card_info, -amount)
				_shake_arena(13.0 if str(crit_style.get("kind", "")) == "weak_crit" else 12.0, 0.26)
				await _wait_replay(0.18)
			"unite_hit":
				var unite_style: Dictionary = _resolve_damage_popup_style(ev, Color(1.0, 0.78, 0.26, 1.0), 30, "UNITE -%d!" % amount)
				var unite_kind: String = str(unite_style.get("kind", "normal"))
				AudioManager.play_sfx("sfx_heavy_strike")
				if unite_kind in ["crit", "weak_crit"]:
					_animate_boss_hit(Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.45, 0.24, 1.0))
				else:
					_animate_boss_hit(Color(2.5, 2.0, 0.8, 1.0))
				_spawn_popup_at(_boss_box.position + Vector2(50.0, 18.0), str(unite_style["text"]), unite_style["color"] as Color, int(unite_style["font_size"]), bool(unite_style["is_big"]), "boss", unite_style)
				_update_visual_boss_hp(-amount)
				_shake_arena(14.0, 0.30)
				await _wait_replay(0.24)
			"attack":
				var atk_def_col: Color = Color(1.0, 0.96, 0.90, 1.0) if hits_boss else Color(1.0, 0.40, 0.36, 1.0)
				var atk_def_sz: int = 23 if hits_boss else 21
				var atk_style: Dictionary = _resolve_damage_popup_style(ev, atk_def_col, atk_def_sz)
				var atk_kind: String = str(atk_style.get("kind", "normal"))
				var atk_is_crit: bool = atk_kind in ["crit", "weak_crit"]
				AudioManager.play_sfx("sfx_crit_hit" if atk_is_crit else "sfx_sword_slash")
				_animate_raid_lunge(is_boss_actor, actor_card_info)
				if _spell_vfx_layer != null:
					var atk_weapon: String = _resolve_attacker_weapon_type(ev, actor_card_info, is_boss_actor)
					var atk_target_pos: Vector2 = _get_boss_center() if hits_boss else _get_hero_card_center(hero_card_info)
					var atk_origin_pos: Vector2 = _get_boss_center() if is_boss_actor else _get_hero_card_center(actor_card_info)
					_spell_vfx_layer.spawn_weapon_vfx(atk_target_pos, atk_weapon, atk_is_crit, not is_boss_actor, atk_origin_pos, _speed_scale())
				if hits_boss:
					if atk_is_crit:
						_animate_boss_hit(Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.50, 0.22, 1.0))
						_shake_arena(12.0, 0.26)
					elif atk_kind == "weak":
						_animate_boss_hit(Color(2.6, 2.2, 0.95, 1.0), Color(1.75, 1.25, 0.35, 1.0))
						_shake_arena(8.5, 0.20)
					elif atk_kind == "resist":
						_animate_boss_hit(Color(1.32, 1.38, 1.52, 1.0), Color(0.85, 0.90, 1.0, 1.0), 0.45)
					else:
						_animate_boss_hit(Color(2.1, 2.1, 2.1, 1.0))
					_spawn_popup_at(_boss_box.position + Vector2(50.0, 32.0), str(atk_style["text"]), atk_style["color"] as Color, int(atk_style["font_size"]), bool(atk_style["is_big"]), "boss", atk_style)
					_update_visual_boss_hp(-amount)
					_refresh_boss_intel()
				else:
					if atk_is_crit:
						_animate_hero_hit(hero_card_info, Color(2.8, 2.8, 2.8, 1.0), Color(1.9, 0.45, 0.25, 1.0))
						_shake_arena(10.0, 0.22)
					elif atk_kind == "resist":
						_animate_hero_hit(hero_card_info, Color(1.25, 1.32, 1.48, 1.0))
					else:
						_animate_hero_hit(hero_card_info, Color(1.6, 0.35, 0.35, 1.0))
						_shake_arena(5.5, 0.16)
					_spawn_popup_over_hero(hero_card_info, str(atk_style["text"]), atk_style["color"] as Color, int(atk_style["font_size"]), bool(atk_style["is_big"]), atk_style)
					_update_visual_hero_hp(hero_card_info, -amount)
				await _wait_replay(0.18 if atk_is_crit else 0.14)
			"magic":
				var sp_elem: String = str(ev.get("element", "neutral"))
				var elem_col: Color = _get_element_accent_color(sp_elem)
				var mag_def_sz: int = 24 if hits_boss else 21
				var mag_style: Dictionary = _resolve_damage_popup_style(ev, elem_col.lightened(0.22), mag_def_sz)
				var mag_kind: String = str(mag_style.get("kind", "normal"))
				_play_magic_sfx(sp_elem)
				_animate_raid_lunge(is_boss_actor, actor_card_info)
				if _spell_vfx_layer != null:
					var sp_target_pos: Vector2 = _get_boss_center() if hits_boss else _get_hero_card_center(hero_card_info)
					var vfx_sc: float = 1.22 if mag_kind == "weak_crit" else (1.16 if mag_kind == "weak" else (0.82 if mag_kind == "resist" else 1.0))
					_spell_vfx_layer.spawn_spell_vfx(sp_target_pos, sp_elem, vfx_sc, _speed_scale())
				if hits_boss:
					if mag_kind in ["crit", "weak_crit"]:
						_animate_boss_hit(Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.55, 0.25, 1.0))
						_shake_arena(12.5, 0.26)
					elif mag_kind == "weak":
						_animate_boss_hit(Color(2.6, 2.2, 0.95, 1.0), elem_col * 1.45)
						_shake_arena(9.5, 0.22)
					elif mag_kind == "resist":
						_animate_boss_hit(Color(1.32, 1.38, 1.52, 1.0), Color(0.84, 0.90, 1.0, 1.0), 0.45)
					else:
						_animate_boss_hit(elem_col * 1.9, elem_col)
						_shake_arena(6.5, 0.18)
					_spawn_popup_at(_boss_box.position + Vector2(50.0, 28.0), str(mag_style["text"]), mag_style["color"] as Color, int(mag_style["font_size"]), bool(mag_style["is_big"]), "boss", mag_style)
					_update_visual_boss_hp(-amount)
					_refresh_boss_intel()
				else:
					if mag_kind in ["crit", "weak_crit"]:
						_animate_hero_hit(hero_card_info, Color(2.8, 2.8, 2.8, 1.0), Color(1.9, 0.45, 0.25, 1.0))
						_shake_arena(10.5, 0.22)
					elif mag_kind == "weak":
						_animate_hero_hit(hero_card_info, Color(2.5, 2.0, 0.85, 1.0), elem_col * 1.35)
						_shake_arena(8.5, 0.20)
					elif mag_kind == "resist":
						_animate_hero_hit(hero_card_info, Color(1.25, 1.32, 1.48, 1.0))
					else:
						_animate_hero_hit(hero_card_info, elem_col * 1.7)
						_shake_arena(7.0, 0.18)
					_spawn_popup_over_hero(hero_card_info, str(mag_style["text"]), mag_style["color"] as Color, int(mag_style["font_size"]), bool(mag_style["is_big"]), mag_style)
					_update_visual_hero_hp(hero_card_info, -amount)
				await _wait_replay(0.18 if mag_kind in ["weak", "crit", "weak_crit"] else (0.12 if mag_kind == "resist" else 0.14))
			"heal":
				var heal_res: String = str(ev.get("resource", "")).strip_edges().to_lower()
				var mp_amt: int = int(ev.get("mp_amount", 0))
				AudioManager.play_sfx("sfx_magic_heal")
				if heal_res == "mp" or (mp_amt > 0 and amount <= 0):
					var mp_val: int = mp_amt if mp_amt > 0 else amount
					_animate_hero_hit(hero_card_info, Color(0.50, 1.45, 2.1, 1.0))
					if mp_val > 0:
						_spawn_popup_over_hero(hero_card_info, "+%d MP" % mp_val, Color(0.38, 0.80, 1.0, 1.0), 21, false, {
							"outline_color": Color(0.04, 0.14, 0.28, 0.98),
							"gentle_float": true,
						})
				else:
					_animate_hero_hit(hero_card_info, Color(0.55, 1.8, 0.75, 1.0))
					if amount > 0:
						_spawn_popup_over_hero(hero_card_info, "+%d HP" % amount, Color(0.30, 0.96, 0.52, 1.0), 21, false, {
							"outline_color": Color(0.03, 0.20, 0.08, 0.98),
							"gentle_float": true,
						})
						_update_visual_hero_hp(hero_card_info, amount)
					if mp_amt > 0:
						_spawn_popup_over_hero(hero_card_info, "+%d MP" % mp_amt, Color(0.38, 0.80, 1.0, 1.0), 21, false, {
							"outline_color": Color(0.04, 0.14, 0.28, 0.98),
							"gentle_float": true,
						})
				await _wait_replay(0.12)
			"mp_restore", "mp_heal", "restore_mp":
				var mp_restore_amt: int = int(ev.get("mp_amount", amount))
				AudioManager.play_sfx("sfx_magic_heal")
				_animate_hero_hit(hero_card_info, Color(0.50, 1.45, 2.1, 1.0))
				if mp_restore_amt > 0:
					_spawn_popup_over_hero(hero_card_info, "+%d MP" % mp_restore_amt, Color(0.38, 0.80, 1.0, 1.0), 21, false, {
						"outline_color": Color(0.04, 0.14, 0.28, 0.98),
						"gentle_float": true,
					})
				await _wait_replay(0.12)
			"miss":
				AudioManager.play_sfx("sfx_miss_whoosh")
				if hits_boss:
					_spawn_popup_at(_boss_box.position + Vector2(50.0, 36.0), "MISS", Color(0.76, 0.76, 0.80, 0.95), 19, false, "boss")
				else:
					_spawn_popup_over_hero(hero_card_info, "MISS", Color(0.76, 0.76, 0.80, 0.95), 18, false)
				await _wait_replay(0.10)
			"defend":
				AudioManager.play_sfx("sfx_block_clang")
				if not actor_card_info.is_empty():
					_spawn_popup_over_hero(actor_card_info, "GUARD", Color(0.50, 0.92, 1.0, 1.0), 18, false)
				await _wait_replay(0.08)
			"buff":
				AudioManager.play_sfx("sfx_buff_up")
				_animate_hero_hit(hero_card_info, Color(0.85, 1.6, 0.85, 1.0))
				_spawn_popup_over_hero(hero_card_info, "BUFF!", Color(0.98, 0.88, 0.44, 1.0), 18, false)
				await _wait_replay(0.08)
			"dot":
				if hits_boss:
					_animate_boss_hit(Color(1.4, 0.6, 1.8, 1.0))
					_spawn_popup_at(_boss_box.position + Vector2(50.0, 34.0), "-%d" % amount, Color(0.84, 0.44, 0.96, 1.0), 20, false, "boss")
					_update_visual_boss_hp(-amount)
				else:
					_animate_hero_hit(hero_card_info, Color(1.4, 0.6, 1.8, 1.0))
					_spawn_popup_over_hero(hero_card_info, "-%d" % amount, Color(0.84, 0.44, 0.96, 1.0), 19, false)
					_update_visual_hero_hp(hero_card_info, -amount)
				await _wait_replay(0.10)

	await _wait_replay(0.22)


func _check_and_play_boss_phase_banners() -> void:
	var boss: Dictionary = _get_primary_boss()
	if boss.is_empty() or not bool(boss.get("alive", false)):
		return
	var phases: Array = boss.get("phases", [])
	if phases.is_empty():
		return
	var hp_pct: float = float(int(boss["hp"])) / float(maxi(1, int(boss["max_hp"])))
	for pi in range(1, phases.size()):
		if _triggered_phases.has(pi):
			continue
		var ph: Dictionary = phases[pi]
		var thresh: float = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 0.5)))
		if hp_pct <= thresh:
			_triggered_phases[pi] = true
			var ph_name: String = str(ph.get("name", "Phase %d" % (pi + 1)))
			var dlg: String = str(ph.get("dialogue", "%s unleashes full fury!" % str(boss["name"])))
			engine.battle_log.append(dlg)
			_boss_phase_lbl.text = ph_name
			AudioManager.play_sfx("sfx_war_horn")
			_shake_arena(12.0, 0.36)
			_show_battle_banner("✦ %s — %s ✦" % [str(boss["name"]).to_upper(), ph_name.to_upper()], dlg, Color(1.0, 0.36, 0.16, 1.0))
			if not _headless:
				await _play_phase_banner("▲  %s  ▲" % ph_name.to_upper(), dlg)


func _find_unite_definition(unite_name: String) -> Dictionary:
	var target_clean: String = unite_name.strip_edges()
	if target_clean == "":
		return {}
	var target_lower: String = target_clean.to_lower()
	for u_var in DataRegistry.unite_attacks:
		if typeof(u_var) != TYPE_DICTIONARY:
			continue
		var u: Dictionary = u_var as Dictionary
		var u_name: String = str(u.get("name", "")).strip_edges()
		var u_id: String = str(u.get("id", "")).strip_edges()
		if u_name == target_clean or u_id == target_clean or u_name.to_lower() == target_lower or u_id.to_lower() == target_lower:
			return u
	return {}


func _format_quoted_unite_dialogue(raw_text: String) -> String:
	var cleaned: String = raw_text.strip_edges()
	if cleaned == "":
		cleaned = "Together beneath the Ashen Banner!"
	if cleaned.begins_with("\"") and cleaned.ends_with("\"") and cleaned.length() >= 2:
		return cleaned
	return "\"%s\"" % cleaned


func _clear_unite_portraits() -> void:
	if _unite_portraits_box == null or not is_instance_valid(_unite_portraits_box):
		return
	var children: Array[Node] = _unite_portraits_box.get_children()
	for c in children:
		_unite_portraits_box.remove_child(c)
		c.free()


func _hide_unite_cutin() -> void:
	if _unite_tween != null and _unite_tween.is_valid():
		_unite_tween.kill()
	_unite_tween = null
	if _unite_flash != null and is_instance_valid(_unite_flash):
		_unite_flash.color = Color(1.0, 0.92, 0.65, 0.0)
	if _unite_overlay != null and is_instance_valid(_unite_overlay):
		_unite_overlay.visible = false
		_unite_overlay.modulate.a = 1.0


func _show_unite_cutin(unite_name_or_ev: Variant, participants: Array = [], dialogue: String = "") -> void:
	if _unite_overlay == null or not is_instance_valid(_unite_overlay):
		return
	if _unite_tween != null and _unite_tween.is_valid():
		_unite_tween.kill()
		_unite_tween = null

	var unite_name: String = ""
	var raw_parts: Array = []
	var raw_dialogue: String = dialogue.strip_edges()
	var explicit_bond_bonus: float = 0.0

	if typeof(unite_name_or_ev) == TYPE_DICTIONARY:
		var ev: Dictionary = unite_name_or_ev as Dictionary
		unite_name = str(ev.get("unite_name", ev.get("name", "Unite Attack"))).strip_edges()
		if not participants.is_empty():
			raw_parts = participants
		else:
			var ev_parts_v: Variant = ev.get("participants", ev.get("stars", ev.get("required_stars", [])))
			if typeof(ev_parts_v) == TYPE_ARRAY:
				raw_parts = ev_parts_v as Array
		if raw_dialogue == "":
			raw_dialogue = str(ev.get("dialogue", ev.get("callout", ""))).strip_edges()
		explicit_bond_bonus = float(ev.get("bond_bonus", 0.0))
	else:
		unite_name = str(unite_name_or_ev).strip_edges()
		raw_parts = participants

	if unite_name == "":
		unite_name = "Unite Attack"

	var found_unite: Dictionary = _find_unite_definition(unite_name)
	if raw_parts.is_empty():
		var req_v: Variant = found_unite.get("required_stars", [])
		if typeof(req_v) == TYPE_ARRAY:
			raw_parts = req_v as Array

	var star_ids: Array[String] = []
	for p_var in raw_parts:
		var sid: String = ""
		if typeof(p_var) == TYPE_DICTIONARY:
			sid = str((p_var as Dictionary).get("id", "")).strip_edges()
		else:
			sid = str(p_var).strip_edges()
		if sid != "" and not star_ids.has(sid):
			star_ids.append(sid)

	if raw_dialogue == "":
		raw_dialogue = str(found_unite.get("dialogue", found_unite.get("callout", found_unite.get("flavor_dialogue", "")))).strip_edges()
		if raw_dialogue == "" and typeof(unite_name_or_ev) == TYPE_DICTIONARY:
			raw_dialogue = str((unite_name_or_ev as Dictionary).get("text", "")).strip_edges()

	_clear_unite_portraits()

	var total_bond_bonus: float = 0.0
	var any_bonded: bool = false
	for sid in star_ids:
		var star_bond: float = GameState.get_bond_bonus(sid)
		if star_bond > 0.0:
			any_bonded = true
			total_bond_bonus += star_bond

		var frame: PanelContainer = PanelContainer.new()
		frame.name = "UnitePortraitCard_" + sid
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		var border_col: Color = Color(1.0, 0.94, 0.48, 1.0) if star_bond > 0.0 else UITheme.BORDER_GOLD
		frame.add_theme_stylebox_override("panel", _make_compact_style(Color(0.08, 0.05, 0.11, 0.98), border_col, 6, 3, 4, 4))

		var card_vb: VBoxContainer = VBoxContainer.new()
		card_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		card_vb.add_theme_constant_override("separation", 2)
		card_vb.mouse_filter = MOUSE_FILTER_IGNORE
		frame.add_child(card_vb)

		var pt: TextureRect = TextureRect.new()
		pt.name = "Portrait"
		pt.custom_minimum_size = Vector2(96.0, 96.0)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sid)
		pt.mouse_filter = MOUSE_FILTER_IGNORE
		card_vb.add_child(pt)

		var star_meta: Dictionary = DataRegistry.get_star(sid)
		var star_disp: String = str(star_meta.get("name", sid.capitalize()))
		var name_lbl: Label = _make_outlined_label(star_disp, 11, Color(1.0, 0.94, 0.62, 1.0) if star_bond > 0.0 else UITheme.TEXT_CREAM, 2)
		name_lbl.name = "StarName"
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.mouse_filter = MOUSE_FILTER_IGNORE
		card_vb.add_child(name_lbl)

		_unite_portraits_box.add_child(frame)

	if not any_bonded and explicit_bond_bonus > 0.0:
		any_bonded = true
		total_bond_bonus = explicit_bond_bonus

	if _unite_bond_pill != null and is_instance_valid(_unite_bond_pill):
		_unite_bond_pill.visible = any_bonded
		if any_bonded and _unite_bond_lbl != null and is_instance_valid(_unite_bond_lbl):
			var bonus_pct: int = maxi(1, int(round(total_bond_bonus * 100.0)))
			_unite_bond_lbl.text = "★ BOND SYNERGY +%d%%" % bonus_pct

	_unite_name_lbl.text = "★ %s ★" % unite_name.to_upper()
	_unite_callout_lbl.text = _format_quoted_unite_dialogue(raw_dialogue)

	if _unite_flash != null and is_instance_valid(_unite_flash):
		_unite_flash.color = Color(1.0, 0.92, 0.65, 0.0)
	var vp: Vector2 = _get_stage_viewport_size()
	var unite_y: float = _get_unite_strip_y(vp.y)
	_unite_strip.size = Vector2(vp.x, 188.0)
	_unite_overlay.modulate.a = 1.0
	_unite_overlay.visible = true
	_unite_strip.position = Vector2(0.0, unite_y)


func _play_unite_cutin(unite_name_or_ev: Variant, fallback_text: String = "") -> void:
	if typeof(unite_name_or_ev) == TYPE_DICTIONARY:
		_show_unite_cutin(unite_name_or_ev)
	else:
		_show_unite_cutin(str(unite_name_or_ev), [], fallback_text)

	if _headless:
		_hide_unite_cutin()
		return

	if _unite_tween != null and _unite_tween.is_valid():
		_unite_tween.kill()
	var vp: Vector2 = _get_stage_viewport_size()
	var vp_w: float = vp.x
	var unite_y: float = _get_unite_strip_y(vp.y)
	_unite_strip.size = Vector2(vp_w, 188.0)
	_unite_overlay.visible = true
	_unite_overlay.modulate.a = 1.0
	_unite_strip.position = Vector2(-vp_w, unite_y)
	if _unite_flash != null and is_instance_valid(_unite_flash):
		_unite_flash.color = Color(1.0, 0.92, 0.65, 0.52)

	_unite_tween = create_tween()
	_unite_tween.set_parallel(true)
	_unite_tween.tween_property(_unite_strip, "position:x", 0.0, _t(0.22)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _unite_flash != null and is_instance_valid(_unite_flash):
		_unite_tween.tween_property(_unite_flash, "color:a", 0.0, _t(0.28)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _unite_tween.finished
	if not is_inside_tree():
		return

	_shake_arena(9.0, 0.22)
	await _wait_replay(0.95)
	if not is_inside_tree():
		return

	var exit_w: float = _get_stage_viewport_size().x
	_unite_tween = create_tween()
	_unite_tween.set_parallel(true)
	_unite_tween.tween_property(_unite_strip, "position:x", exit_w, _t(0.22)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_unite_tween.tween_property(_unite_overlay, "modulate:a", 0.0, _t(0.22)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _unite_tween.finished
	_hide_unite_cutin()


func _play_phase_banner(title_text: String, body_text: String) -> void:
	if _headless or not is_inside_tree():
		return
	_phase_title_lbl.text = title_text
	_phase_text_lbl.text = body_text
	_phase_overlay.visible = true
	_phase_overlay.modulate.a = 0.0
	_phase_panel.scale = Vector2(0.92, 0.92)
	_phase_panel.pivot_offset = _phase_panel.size * 0.5

	var tw_in: Tween = _track_replay_tween(create_tween())
	tw_in.set_parallel(true)
	tw_in.tween_property(_phase_overlay, "modulate:a", 1.0, _t(0.20))
	tw_in.tween_property(_phase_panel, "scale", Vector2(1.0, 1.0), _t(0.24)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	if not is_inside_tree():
		return
	await _wait_replay(1.10)
	if not is_inside_tree():
		return
	var tw_out: Tween = _track_replay_tween(create_tween())
	tw_out.tween_property(_phase_overlay, "modulate:a", 0.0, _t(0.22))
	await tw_out.finished
	if _phase_overlay != null and is_instance_valid(_phase_overlay):
		_phase_overlay.visible = false


func _refresh_all() -> void:
	var boss: Dictionary = _get_primary_boss()
	var b_hp: int = int(boss.get("hp", 0))
	var b_max: int = maxi(1, int(boss.get("max_hp", 1)))
	_boss_name_lbl.text = "NIGHT RAID — %s" % str(boss.get("name", "Boss")).to_upper()
	_boss_hp_lbl.text = "HP  %d / %d" % [b_hp, b_max]
	_set_hp_bar_value(_boss_bar, b_hp, b_max, false)

	# Update phase subtitle
	var phases: Array = boss.get("phases", [])
	var hp_pct: float = float(b_hp) / float(b_max)
	var active_phase_name: String = "Phase I — Iron Vanguard"
	for pi in range(phases.size()):
		var ph: Dictionary = phases[pi]
		var thresh: float = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 1.0)))
		if hp_pct <= thresh or pi == 0:
			active_phase_name = str(ph.get("name", active_phase_name))
	_boss_phase_lbl.text = active_phase_name

	if b_hp <= 0 and _boss_sprite != null:
		_boss_sprite.modulate = Color(0.45, 0.35, 0.40, 0.45)

	_refresh_squad_tabs()
	_refresh_hero_cards()
	_refresh_boss_intel()
	_refresh_boss_badges()
	_refresh_telegraph_banner()
	_refresh_log()


func _format_element_list(raw_list: Variant) -> String:
	if typeof(raw_list) != TYPE_ARRAY:
		return ""
	var arr: Array = raw_list as Array
	if arr.is_empty():
		return ""
	var names: Array[String] = []
	for item_var in arr:
		var s: String = str(item_var).strip_edges()
		if s != "":
			names.append(s.capitalize())
	if names.is_empty():
		return ""
	return ", ".join(names)


func _refresh_boss_intel() -> void:
	if _boss_intel_lbl == null or not is_instance_valid(_boss_intel_lbl):
		return
	var boss: Dictionary = _get_primary_boss()
	if boss.is_empty():
		_boss_intel_lbl.visible = false
		return
	var scout: Dictionary = engine.get_enemy_scout_summary(boss)
	var w_txt: String = _format_element_list(scout.get("weaknesses", []))
	var r_txt: String = _format_element_list(scout.get("resistances", []))
	var has_hidden: bool = bool(scout.get("has_hidden", false))
	var parts: Array[String] = []
	if w_txt != "":
		parts.append("▲ WEAK: %s" % w_txt)
	if r_txt != "":
		parts.append("◆ RES: %s" % r_txt)
	if parts.is_empty() and has_hidden:
		_boss_intel_lbl.text = "◈ Affinity: Unknown"
		_boss_intel_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.56, 1.0))
		_boss_intel_lbl.visible = true
	elif not parts.is_empty():
		if has_hidden:
			parts.append("◈ ?")
		_boss_intel_lbl.text = "  •  ".join(parts)
		_boss_intel_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.34, 1.0) if w_txt != "" else Color(0.54, 0.84, 1.0, 1.0))
		_boss_intel_lbl.visible = true
	else:
		_boss_intel_lbl.text = ""
		_boss_intel_lbl.visible = false
	if _boss_box != null and is_instance_valid(_boss_box):
		_boss_box.tooltip_text = "%s — %s" % [str(boss.get("name", "Boss")), _boss_intel_lbl.text if _boss_intel_lbl.text != "" else "No elemental affinities"]


func _kill_telegraph_tweens() -> void:
	if _telegraph_pulse_tween != null and _telegraph_pulse_tween.is_valid():
		_telegraph_pulse_tween.kill()
	_telegraph_pulse_tween = null
	if _boss_charge_tween != null and _boss_charge_tween.is_valid():
		_boss_charge_tween.kill()
	_boss_charge_tween = null
	var boss: Dictionary = _get_primary_boss()
	if _boss_sprite != null and is_instance_valid(_boss_sprite) and bool(boss.get("alive", true)):
		_boss_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _refresh_telegraph_banner() -> void:
	_kill_telegraph_tweens()
	var charging_boss: Dictionary = {}
	for e in engine.enemies:
		if bool(e.get("alive", false)) and bool(e.get("charging_ultimate", false)):
			charging_boss = e
			break

	if charging_boss.is_empty():
		if _telegraph_banner != null:
			_telegraph_banner.visible = false
		return

	var b_name: String = str(charging_boss.get("name", "GENERAL MALAKOR")).to_upper()
	var s_name: String = str(charging_boss.get("charged_skill_name", "ASHEN CATACLYSM")).to_upper()
	_telegraph_lbl.text = "▲ %s IS CHARGING %s — USE DEFEND NEXT TURN!" % [b_name, s_name]
	_telegraph_banner.visible = true
	_telegraph_banner.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if not _headless:
		_telegraph_pulse_tween = create_tween()
		_telegraph_pulse_tween.set_loops()
		_telegraph_pulse_tween.tween_property(_telegraph_banner, "modulate", Color(1.25, 0.76, 0.62, 0.92), 0.42)
		_telegraph_pulse_tween.tween_property(_telegraph_banner, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.42)

		if _boss_sprite != null and is_instance_valid(_boss_sprite):
			_boss_sprite.modulate = Color(1.48, 0.68, 0.32, 1.0)
			_boss_charge_tween = create_tween()
			_boss_charge_tween.set_loops()
			_boss_charge_tween.tween_property(_boss_sprite, "modulate", Color(1.78, 0.46, 0.24, 1.0), 0.40)
			_boss_charge_tween.tween_property(_boss_sprite, "modulate", Color(1.28, 0.86, 0.42, 1.0), 0.40)


func _clear_container_immediate(container: Node) -> void:
	if container == null or not is_instance_valid(container):
		return
	for c in container.get_children():
		container.remove_child(c)
		c.free()


var _discard_bin: Node = null


func _clear_button_bar_safe(container: Node) -> void:
	if container == null or not is_instance_valid(container):
		return
	if _discard_bin == null or not is_instance_valid(_discard_bin):
		_discard_bin = Node.new()
		_discard_bin.name = "DiscardBin"
		add_child(_discard_bin)
	for c in container.get_children():
		if c is CanvasItem:
			(c as CanvasItem).visible = false
		container.remove_child(c)
		_discard_bin.add_child(c)
		c.queue_free()


func _refresh_boss_badges() -> void:
	if _boss_badge_holder == null or not is_instance_valid(_boss_badge_holder):
		return
	_clear_container_immediate(_boss_badge_holder)
	var boss: Dictionary = _get_primary_boss()
	if boss.is_empty() or not bool(boss.get("alive", false)):
		return
	var row: HBoxContainer = _make_status_badge_row(boss, 16, 4)
	if row.visible:
		_boss_badge_holder.add_child(row)
	else:
		row.free()


func _populate_status_badges(row: HBoxContainer, badges: Array, icon_px: int = 16, max_badges: int = 4) -> void:
	_clear_container_immediate(row)
	if row == null or not is_instance_valid(row):
		return
	var shown: int = 0
	for b_var in badges:
		if max_badges > 0 and shown >= max_badges:
			break
		var b: Dictionary = b_var
		var lbl_text: String = str(b.get("label", ""))
		var status_id: String = str(b.get("id", b.get("status", lbl_text)))
		var turns: int = int(b.get("turns", 0))
		var col: Color = b.get("color", Color(0.8, 0.8, 0.9, 1.0))
		var pill_text: String = lbl_text
		if turns > 0 and turns < 50 and lbl_text != "CHARGE!":
			pill_text = "%s:%d" % [lbl_text, turns]
		var pill: PanelContainer = PanelContainer.new()
		pill.mouse_filter = MOUSE_FILTER_IGNORE
		pill.add_theme_stylebox_override("panel", _make_compact_style(col.darkened(0.68), col, 5, 1, 4, 1))
		var plbl: Label = _make_outlined_label(pill_text, 10, col.lightened(0.28), 2)
		plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plbl.mouse_filter = MOUSE_FILTER_IGNORE
		var icon_rect: TextureRect = UITheme.make_status_icon_rect(status_id, icon_px)
		if icon_rect != null:
			var hb: HBoxContainer = HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 3)
			hb.mouse_filter = MOUSE_FILTER_IGNORE
			hb.add_child(icon_rect)
			hb.add_child(plbl)
			pill.add_child(hb)
		else:
			pill.add_child(plbl)
		row.add_child(pill)
		shown += 1


func _make_status_badge_row(unit: Dictionary, icon_px: int = 16, max_badges: int = 4) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var badges: Array = engine.get_unit_status_badges(unit)
	row.visible = not badges.is_empty()
	_populate_status_badges(row, badges, icon_px, max_badges)
	return row


func _get_squad_cutin_info(squad_idx: int) -> Dictionary:
	match squad_idx:
		0:
			return {
				"headline": "SQUAD I — THE ASHEN VANGUARD TAKES THE FIELD!",
				"sub": "Kaelen's spearhead charges straight into Malakor's iron line!",
				"accent": UITheme.BORDER_GOLD,
			}
		1:
			return {
				"headline": "SQUAD II — THE CRIMSON FLANK ENTERS THE FRAY!",
				"sub": "Fresh blades crash through the red lantern smoke to relieve the vanguard!",
				"accent": Color(0.95, 0.36, 0.32, 1.0),
			}
		2:
			return {
				"headline": "SQUAD III — THE SILVER GUARD TAKES THE FIELD!",
				"sub": "The final banner surges forward — finish the Scourge of Vaelor!",
				"accent": Color(0.56, 0.86, 1.0, 1.0),
			}
		_:
			return {
				"headline": "SQUAD %d — REINFORCEMENTS ENTER THE FRAY!" % (squad_idx + 1),
				"sub": "Allied Stars surge onto the field beneath the Ashen Banner!",
				"accent": UITheme.BORDER_GOLD,
			}


func _play_squad_rotation_cutin(squad_idx: int) -> void:
	if _headless or not is_inside_tree():
		AudioManager.play_sfx("sfx_war_horn")
		return
	var info: Dictionary = _get_squad_cutin_info(squad_idx)
	var accent: Color = info["accent"]
	_squad_cutin_title_lbl.text = str(info["headline"])
	_squad_cutin_sub_lbl.text = str(info["sub"])
	_squad_cutin_tag_lbl.add_theme_color_override("font_color", accent)

	var sb: StyleBoxFlat = _squad_cutin_strip.get_theme_stylebox("panel")
	if sb != null:
		sb.border_color = accent

	_clear_container_immediate(_squad_cutin_sprites_box)

	for a in engine.allies:
		var sid: String = str(a["id"])
		var frame: PanelContainer = PanelContainer.new()
		frame.add_theme_stylebox_override("panel", _make_compact_style(Color(0.06, 0.05, 0.10, 0.96), accent, 5, 2, 3, 3))
		var sp: TextureRect = TextureRect.new()
		sp.custom_minimum_size = Vector2(56, 56)
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.texture = _load_hero_battle_texture(sid)
		frame.add_child(sp)
		_squad_cutin_sprites_box.add_child(frame)

	AudioManager.play_sfx("sfx_war_horn")
	AudioManager.play_sfx("sfx_cavalry_charge")

	var vp: Vector2 = _get_stage_viewport_size()
	var vp_w: float = vp.x
	var cutin_y: float = _get_squad_cutin_y(vp.y)
	_squad_cutin_strip.size = Vector2(vp_w, 174.0)
	_squad_cutin_overlay.visible = true
	_squad_cutin_strip.position = Vector2(vp_w, cutin_y)
	var tw_in: Tween = _track_replay_tween(create_tween())
	tw_in.tween_property(_squad_cutin_strip, "position:x", 0.0, _t(0.24)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	if not is_inside_tree():
		return
	_shake_arena(9.0, 0.24)
	await _wait_replay(1.10)
	if not is_inside_tree():
		return
	var exit_w: float = _get_stage_viewport_size().x
	var tw_out: Tween = _track_replay_tween(create_tween())
	tw_out.tween_property(_squad_cutin_strip, "position:x", -exit_w, _t(0.24)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw_out.finished
	if _squad_cutin_overlay != null and is_instance_valid(_squad_cutin_overlay):
		_squad_cutin_overlay.visible = false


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


func _load_hero_battle_texture(star_id: String) -> Texture2D:
	var battle_path: String = "res://assets/art/sprites/battle_heroes/%s.png" % star_id
	var btex: Texture2D = _load_texture_safe(battle_path)
	if btex != null:
		return btex
	var sp_path: String = "res://assets/art/sprites/heroes/%s.png" % star_id
	var tex: Texture2D = _load_texture_safe(sp_path)
	if tex != null:
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = tex
		if tex.get_height() == 192:
			atlas.region = Rect2(0, 144, 48, 48)
		else:
			atlas.region = Rect2(0, 128, 32, 32)
		return atlas
	return DataRegistry.get_portrait_texture(star_id)


func _refresh_squad_tabs() -> void:
	_clear_container_immediate(_squad_tabs_row)

	_squad_alive_cache[engine.current_raid_squad] = _count_active_alive()
	var squad_titles: Array[String] = ["SQUAD 1 • VANGUARD", "SQUAD 2 • FLANK", "SQUAD 3 • RESERVE"]
	var total_tabs: int = maxi(3, engine.raid_squads.size())
	for idx in range(total_tabs):
		var exists: bool = idx < engine.raid_squads.size()
		var total_members: int = _count_squad_members(engine.raid_squads[idx] as Array) if exists else 0
		var alive_cnt: int = int(_squad_alive_cache.get(idx, total_members)) if exists else 0
		var is_active: bool = exists and idx == engine.current_raid_squad
		var is_past: bool = exists and idx < engine.current_raid_squad

		var status_str: String = "EMPTY"
		var bdr: Color = Color(0.32, 0.30, 0.36, 0.7)
		var bg: Color = Color(0.08, 0.07, 0.11, 0.75)
		var col: Color = UITheme.TEXT_MUTED
		if is_active:
			status_str = "ACTIVE • %d/%d" % [alive_cnt, total_members]
			bdr = Color(1.0, 0.88, 0.42, 1.0)
			bg = Color(0.28, 0.10, 0.14, 0.96)
			col = UITheme.TEXT_GOLD
		elif is_past:
			status_str = ("FALLEN • 0/%d" % total_members) if alive_cnt == 0 else ("RELIEVED • %d/%d" % [alive_cnt, total_members])
			bdr = UITheme.BORDER_CRIMSON
			bg = Color(0.14, 0.06, 0.08, 0.82)
			col = Color(0.85, 0.56, 0.56)
		elif exists:
			status_str = "STANDBY • %d/%d" % [alive_cnt, total_members]
			bdr = UITheme.BORDER_GOLD
			bg = Color(0.11, 0.10, 0.16, 0.90)
			col = UITheme.TEXT_CREAM

		var tab: PanelContainer = PanelContainer.new()
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.clip_contents = true
		tab.add_theme_stylebox_override("panel", _make_compact_style(bg, bdr, 5, 2 if is_active else 1, 8, 5))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		tab.add_child(hb)

		var label_title: String = squad_titles[idx] if idx < squad_titles.size() else ("SQUAD %d" % (idx + 1))
		var t_lbl: Label = UITheme.make_label(label_title, 12, col)
		t_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		t_lbl.custom_minimum_size = Vector2(0, 0)
		t_lbl.clip_text = true
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hb.add_child(t_lbl)
		var st_lbl: Label = UITheme.make_label(status_str, 11, col)
		st_lbl.size_flags_horizontal = SIZE_SHRINK_END
		st_lbl.custom_minimum_size = Vector2(118, 0)
		st_lbl.clip_text = false
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(st_lbl)
		_squad_tabs_row.add_child(tab)


func _refresh_hero_cards() -> void:
	_clear_container_immediate(_hero_grid)
	_hero_cards.clear()

	# Arrange 2 columns x 3 rows: Left = Front (slots 0,1,2), Right = Back (slots 3,4,5)
	var front_allies: Array[Dictionary] = []
	var back_allies: Array[Dictionary] = []
	for a in engine.allies:
		if int(a.get("slot", 0)) < 3:
			front_allies.append(a)
		else:
			back_allies.append(a)
	var ordered: Array[Dictionary] = []
	var max_rows: int = maxi(front_allies.size(), back_allies.size())
	for r in range(max_rows):
		if r < front_allies.size():
			ordered.append(front_allies[r])
		if r < back_allies.size():
			ordered.append(back_allies[r])

	for card_idx in range(ordered.size()):
		var a: Dictionary = ordered[card_idx]
		var uid: String = str(a["uid"])
		var alive: bool = bool(a["alive"])
		var hp_val: int = int(a["hp"])
		var max_hp_val: int = maxi(1, int(a["max_hp"]))
		var hp_ratio: float = float(hp_val) / float(max_hp_val)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.size_flags_vertical = SIZE_EXPAND_FILL
		var bdr: Color = UITheme.BORDER_GOLD if alive else UITheme.BORDER_CRIMSON
		card.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_CARD, bdr, 6, 2, 8, 4))

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var pt_frame: PanelContainer = PanelContainer.new()
		pt_frame.add_theme_stylebox_override("panel", _make_compact_style(Color(0.06, 0.05, 0.10, 1.0), bdr, 5, 2, 2, 2))
		hb.add_child(pt_frame)

		var sp_wrap: Control = Control.new()
		sp_wrap.custom_minimum_size = Vector2(58.0, 58.0)
		sp_wrap.mouse_filter = MOUSE_FILTER_IGNORE
		pt_frame.add_child(sp_wrap)

		var sp_rect: TextureRect = TextureRect.new()
		sp_rect.position = Vector2.ZERO
		sp_rect.size = Vector2(58.0, 58.0)
		sp_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp_rect.texture = _load_hero_battle_texture(str(a["id"]))
		if not alive:
			sp_rect.modulate = Color(0.42, 0.36, 0.42, 0.55)
		sp_wrap.add_child(sp_rect)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var row_ch: String = str(a["row"]).left(1).to_upper()
		vb.add_child(UITheme.make_label("%s [%s/%s]" % [str(a["name"]), row_ch, str(a["range"])], 14, UITheme.TEXT_GOLD if alive else UITheme.TEXT_MUTED))

		var hp_bar: ProgressBar = _make_hp_bar(max_hp_val, hp_val, false)
		hp_bar.custom_minimum_size = Vector2(0, 7)
		vb.add_child(hp_bar)

		var hp_col: Color = UITheme.HP_GREEN if hp_ratio > 0.45 else (UITheme.HP_WARN if hp_ratio > 0.22 else UITheme.HP_DANGER)
		var hp_lbl: Label = UITheme.make_label("HP %d/%d   MP %d/%d/%d/%d" % [
			hp_val, max_hp_val, int(a["mp"][0]), int(a["mp"][1]), int(a["mp"][2]), int(a["mp"][3])
		], 11, hp_col if alive else UITheme.HP_DANGER)
		vb.add_child(hp_lbl)

		var badge_row: HBoxContainer = _make_status_badge_row(a, 16, 3)
		badge_row.alignment = BoxContainer.ALIGNMENT_BEGIN
		if badge_row.visible:
			vb.add_child(badge_row)
		else:
			badge_row.free()
			badge_row = null

		_hero_grid.add_child(card)
		_hero_cards[uid] = {
			"uid": uid,
			"card": card,
			"portrait": sp_rect,
			"sprite": sp_rect,
			"hp_bar": hp_bar,
			"hp_lbl": hp_lbl,
			"badge_row": badge_row,
			"breath_phase": float(card_idx) * 0.85 + 0.35,
			"alive": alive,
			"name": str(a["name"]),
			"id": str(a["id"]),
			"max_hp": max_hp_val,
			"mp": (a["mp"] as Array).duplicate(),
		}


func _refresh_log() -> void:
	var start_idx: int = maxi(0, engine.battle_log.size() - 4)
	_log_lbl.text = "\n".join(engine.battle_log.slice(start_idx))


func _update_visual_boss_hp(delta: int) -> void:
	var boss: Dictionary = _get_primary_boss()
	if boss.is_empty():
		return
	var uid: String = str(boss["uid"])
	var max_hp_val: int = maxi(1, int(boss["max_hp"]))
	var cur: int = clampi(int(_visual_hp.get(uid, max_hp_val)) + delta, 0, max_hp_val)
	_visual_hp[uid] = cur
	_set_hp_bar_value(_boss_bar, cur, max_hp_val, true)
	_boss_hp_lbl.text = "HP  %d / %d" % [cur, max_hp_val]


func _update_visual_hero_hp(hero_info: Dictionary, delta: int) -> void:
	if hero_info.is_empty():
		return
	var uid: String = str(hero_info.get("uid", ""))
	if uid == "":
		return
	var max_hp_val: int = maxi(1, int(hero_info.get("max_hp", 1)))
	var cur: int = clampi(int(_visual_hp.get(uid, max_hp_val)) + delta, 0, max_hp_val)
	_visual_hp[uid] = cur
	var bar_v: Variant = hero_info.get("hp_bar", null)
	if bar_v is ProgressBar and is_instance_valid(bar_v):
		_set_hp_bar_value(bar_v as ProgressBar, cur, max_hp_val, true)
	var lbl_v: Variant = hero_info.get("hp_lbl", null)
	if lbl_v is Label and is_instance_valid(lbl_v):
		var hp_lbl: Label = lbl_v
		var mp_arr: Array = hero_info.get("mp", [0, 0, 0, 0])
		var hp_ratio: float = float(cur) / float(max_hp_val)
		var hp_col: Color = UITheme.HP_GREEN if hp_ratio > 0.45 else (UITheme.HP_WARN if hp_ratio > 0.22 else UITheme.HP_DANGER)
		hp_lbl.text = "HP %d/%d   MP %d/%d/%d/%d" % [
			cur, max_hp_val, int(mp_arr[0]), int(mp_arr[1]), int(mp_arr[2]), int(mp_arr[3])
		]
		hp_lbl.add_theme_color_override("font_color", hp_col if cur > 0 else UITheme.HP_DANGER)


func _animate_raid_lunge(is_boss_actor: bool, hero_info: Dictionary) -> void:
	if _headless:
		return
	if is_boss_actor and _boss_box != null:
		var tw: Tween = _track_replay_tween(create_tween())
		tw.tween_property(_boss_box, "position:x", _boss_base_pos.x + 48.0, _t(0.09)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_boss_box, "position:x", _boss_base_pos.x, _t(0.14)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif not hero_info.is_empty():
		var pt: Control = hero_info["portrait"]
		if is_instance_valid(pt):
			var tw: Tween = _track_replay_tween(create_tween())
			tw.tween_property(pt, "modulate", Color(1.5, 1.4, 0.9, 1.0), _t(0.08))
			tw.tween_property(pt, "modulate", Color(1.0, 1.0, 1.0, 1.0), _t(0.12))


func _animate_boss_hit(flash_col: Color, tint_col: Color = Color(1.6, 0.35, 0.35, 1.0), recoil_scale: float = 1.0) -> void:
	if _headless or _boss_sprite == null or _boss_box == null:
		return
	var tw: Tween = _track_replay_tween(create_tween())
	tw.set_parallel(true)
	tw.tween_property(_boss_box, "position:x", _boss_base_pos.x - 22.0 * recoil_scale, _t(0.06))
	tw.tween_property(_boss_sprite, "modulate", flash_col, _t(0.06))
	tw.chain().set_parallel(true)
	tw.tween_property(_boss_box, "position:x", _boss_base_pos.x, _t(0.14)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_boss_sprite, "modulate", tint_col, _t(0.08))
	tw.chain().tween_property(_boss_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), _t(0.10))


func _animate_hero_hit(hero_info: Dictionary, flash_col: Color, tint_col: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	if _headless or hero_info.is_empty():
		return
	var card: Control = hero_info["card"]
	if not is_instance_valid(card):
		return
	var tw: Tween = _track_replay_tween(create_tween())
	tw.tween_property(card, "modulate", flash_col, _t(0.06))
	if tint_col.a > 0.01:
		tw.tween_property(card, "modulate", tint_col, _t(0.07))
	tw.tween_property(card, "modulate", Color(1.0, 1.0, 1.0, 1.0), _t(0.14))


func _resolve_damage_popup_style(ev: Dictionary, default_col: Color, default_size: int, default_text: String = "") -> Dictionary:
	var ev_type: String = str(ev.get("type", "")).strip_edges().to_lower()
	var amount: int = int(ev.get("amount", 0))
	var is_crit: bool = ev_type == "crit" or bool(ev.get("crit", false)) or bool(ev.get("is_crit", false))
	var aff: String = str(ev.get("affinity_hit", "")).strip_edges().to_lower()
	var elem_mult: float = float(ev.get("element_mult", 1.0))
	var is_weak: bool = aff == "weak" or bool(ev.get("weakness", false)) or bool(ev.get("is_weak", false)) or elem_mult > 1.05
	var is_resist: bool = (not is_weak) and (aff == "resist" or bool(ev.get("resisted", false)) or bool(ev.get("is_resist", false)) or elem_mult < 0.85)

	if is_weak and is_crit:
		return {
			"kind": "weak_crit",
			"text": "WEAK CRIT! %d" % amount,
			"color": Color(1.0, 0.88, 0.28, 1.0),
			"outline_color": Color(0.58, 0.06, 0.06, 0.98),
			"outline_size": 7,
			"font_size": maxi(default_size, 26),
			"punch_scale": 1.24,
			"rest_scale": 1.0,
			"micro_shake": true,
			"is_big": true,
		}
	if is_crit:
		return {
			"kind": "crit",
			"text": "CRIT! %d" % amount,
			"color": Color(1.0, 0.64, 0.20, 1.0),
			"outline_color": Color(0.52, 0.06, 0.06, 0.98),
			"outline_size": 6,
			"font_size": maxi(default_size, 25),
			"punch_scale": 1.22,
			"rest_scale": 1.0,
			"micro_shake": true,
			"is_big": true,
		}
	if is_weak:
		return {
			"kind": "weak",
			"text": "WEAK! %d" % amount,
			"color": Color(1.0, 0.82, 0.22, 1.0),
			"outline_color": Color(0.32, 0.14, 0.02, 0.98),
			"outline_size": 6,
			"font_size": maxi(default_size, 24),
			"punch_scale": 1.18,
			"rest_scale": 1.0,
			"micro_shake": false,
			"is_big": true,
		}
	if is_resist:
		return {
			"kind": "resist",
			"text": "RES %d" % amount,
			"color": Color(0.72, 0.78, 0.86, 0.96),
			"outline_color": Color(0.10, 0.12, 0.18, 0.96),
			"outline_size": 4,
			"font_size": mini(default_size, 20),
			"punch_scale": 0.90,
			"rest_scale": 0.90,
			"micro_shake": false,
			"is_big": false,
			"float_dist": 34.0,
		}
	return {
		"kind": "normal",
		"text": default_text if default_text != "" else ("-%d" % amount),
		"color": default_col,
		"outline_color": Color(0.04, 0.02, 0.06, 0.98),
		"outline_size": 6 if default_size >= 26 else 5,
		"font_size": default_size,
		"punch_scale": 1.16 if default_size >= 26 else 1.0,
		"rest_scale": 1.0,
		"micro_shake": false,
		"is_big": default_size >= 26,
	}


func _get_element_accent_color(raw_elem: String) -> Color:
	var e: String = raw_elem.strip_edges().to_lower()
	match e:
		"fire", "ember", "flame", "ashen":
			return Color(1.0, 0.46, 0.22, 1.0)
		"water", "ice", "frost", "glacier":
			return Color(0.36, 0.90, 1.0, 1.0)
		"lightning", "thunder", "storm":
			return Color(1.0, 0.92, 0.34, 1.0)
		"wind", "gale":
			return Color(0.34, 0.94, 0.62, 1.0)
		"earth", "stone", "quake":
			return Color(0.92, 0.68, 0.28, 1.0)
		"light", "crown", "holy", "solar":
			return Color(1.0, 0.94, 0.64, 1.0)
		"dark", "void", "shadow", "curse":
			return Color(0.74, 0.40, 1.0, 1.0)
		_:
			return Color(0.64, 0.92, 1.0, 1.0)


func _play_magic_sfx(elem: String) -> void:
	var sfx_map: Dictionary = {
		"fire": "sfx_magic_fire",
		"water": "sfx_magic_water",
		"wind": "sfx_magic_wind",
		"earth": "sfx_magic_earth",
		"lightning": "sfx_magic_lightning",
		"light": "sfx_magic_light",
		"dark": "sfx_magic_dark",
	}
	var sfx_id: String = str(sfx_map.get(elem.strip_edges().to_lower(), "sfx_rune_cast"))
	AudioManager.play_sfx(sfx_id)


func _infer_ultimate_element(skill_name: String, actor_name: String) -> String:
	var combined: String = (skill_name + " " + actor_name).to_lower()
	if combined.contains("frost") or combined.contains("glacier") or combined.contains("ice") or combined.contains("hydra") or combined.contains("leviathan"):
		return "water"
	if combined.contains("thunder") or combined.contains("storm") or combined.contains("lightning"):
		return "lightning"
	if combined.contains("gale") or combined.contains("wind") or combined.contains("tempest"):
		return "wind"
	if combined.contains("quake") or combined.contains("earth") or combined.contains("stone") or combined.contains("colossus"):
		return "earth"
	if combined.contains("crown") or combined.contains("soren") or combined.contains("oath") or combined.contains("radiant"):
		return "crown"
	if combined.contains("void") or combined.contains("shadow") or combined.contains("shade") or combined.contains("plague") or combined.contains("curse") or combined.contains("dark"):
		return "dark"
	return "ember"


func _spawn_popup_over_hero(hero_info: Dictionary, text: String, col: Color, font_size: int, is_big: bool, style_opts: Dictionary = {}) -> void:
	if _headless or hero_info.is_empty():
		return
	var card: Control = hero_info["card"]
	if not is_instance_valid(card):
		return
	var pos: Vector2 = card.global_position + Vector2(card.size.x * 0.5 - 130.0, -4.0)
	_spawn_popup_at(pos, text, col, font_size, is_big, str(hero_info["id"]), style_opts)


func _spawn_popup_at(base_pos: Vector2, text: String, col: Color, font_size: int, is_big: bool, key: String, style_opts: Dictionary = {}) -> void:
	if _headless or _fx_layer == null or not is_instance_valid(_fx_layer):
		return
	var stagger: int = int(_popup_offsets.get(key, 0))
	_popup_offsets[key] = (stagger + 1) % 3
	var start_x: float = clampf(base_pos.x + float((stagger - 1) * 26), 8.0, 1012.0)
	var start_pos: Vector2 = Vector2(start_x, base_pos.y + float(stagger * -14))

	var outline_sz: int = int(style_opts.get("outline_size", 6 if is_big else 5))
	var lbl: Label = _make_outlined_label(text, font_size, col, outline_sz)
	if style_opts.has("outline_color"):
		lbl.add_theme_color_override("font_outline_color", style_opts["outline_color"] as Color)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	lbl.size = Vector2(260.0, 44.0)
	lbl.position = start_pos
	lbl.pivot_offset = Vector2(130.0, 22.0)
	_fx_layer.add_child(lbl)
	_active_popups.append(lbl)

	var punch_scale: float = float(style_opts.get("punch_scale", 1.20 if is_big else 1.0))
	var rest_scale: float = float(style_opts.get("rest_scale", 1.0))
	var do_micro_shake: bool = bool(style_opts.get("micro_shake", false))
	var gentle_float: bool = bool(style_opts.get("gentle_float", false))
	var float_dist: float = float(style_opts.get("float_dist", 64.0 if is_big else (50.0 if gentle_float else 46.0)))
	var float_dur: float = 0.88 if gentle_float else 0.82
	var fade_delay: float = 0.52 if gentle_float else 0.48
	var fade_dur: float = 0.36 if gentle_float else 0.34

	lbl.scale = Vector2(punch_scale, punch_scale)
	var tw: Tween = create_tween()
	_active_popup_tweens.append(tw)
	tw.set_parallel(true)
	if not is_equal_approx(punch_scale, rest_scale):
		tw.tween_property(lbl, "scale", Vector2(rest_scale, rest_scale), _t(0.16)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var move_trans: Tween.TransitionType = Tween.TRANS_SINE if gentle_float else Tween.TRANS_QUAD
	tw.tween_property(lbl, "position:y", start_pos.y - float_dist, _t(float_dur)).set_trans(move_trans).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, _t(fade_dur)).set_delay(_t(fade_delay))
	tw.chain().tween_callback(func() -> void:
		_active_popup_tweens.erase(tw)
		_active_popups.erase(lbl)
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

	if do_micro_shake:
		var shake_tw: Tween = create_tween()
		_active_popup_tweens.append(shake_tw)
		var step_sec: float = _t(0.036)
		shake_tw.tween_property(lbl, "position:x", start_pos.x + 5.0, step_sec)
		shake_tw.tween_property(lbl, "position:x", start_pos.x - 4.2, step_sec)
		shake_tw.tween_property(lbl, "position:x", start_pos.x + 2.6, step_sec)
		shake_tw.tween_property(lbl, "position:x", start_pos.x, step_sec)
		shake_tw.tween_callback(func() -> void:
			_active_popup_tweens.erase(shake_tw)
		)


func _shake_arena(magnitude: float, duration: float) -> void:
	if _headless or _arena == null:
		return
	if _arena_shake_tween != null and _arena_shake_tween.is_valid():
		_arena_shake_tween.kill()
	_arena.position = Vector2.ZERO
	_arena_shake_tween = create_tween()
	var steps: int = 6
	var step_t: float = _t(duration) / float(steps)
	for i in range(steps):
		var decay: float = 1.0 - float(i) / float(steps)
		var sx: float = (magnitude if (i % 2 == 0) else -magnitude) * decay
		var sy: float = (magnitude * 0.45 if (i % 3 == 0) else -magnitude * 0.35) * decay
		_arena_shake_tween.tween_property(_arena, "position", Vector2(sx, sy), step_t)
	_arena_shake_tween.tween_property(_arena, "position", Vector2.ZERO, step_t)


func _resolve_attacker_weapon_type(ev: Dictionary, actor_card_info: Dictionary, is_boss_actor: bool) -> String:
	var explicit_w: String = str(ev.get("weapon_type", "")).strip_edges().to_lower()
	if explicit_w != "" and explicit_w != "none":
		return explicit_w
	if is_boss_actor:
		var boss: Dictionary = _get_primary_boss()
		var boss_id: String = str(boss.get("id", "")).strip_edges()
		if boss_id != "" and DataRegistry.enemies.has(boss_id):
			var enemy_v: Variant = DataRegistry.enemies.get(boss_id, {})
			if typeof(enemy_v) == TYPE_DICTIONARY:
				var arch: String = str((enemy_v as Dictionary).get("archetype", "")).strip_edges().to_lower()
				match arch:
					"archer":
						return "bow"
					"mage", "wraith", "shade", "covenant":
						return "staff"
					"wolf", "beast", "assassin", "hawk", "griffin", "serpent":
						return "claws"
					"golem", "boar", "bear", "colossus", "warlord", "construct", "automaton", "dragon", "wyrm":
						return "axe"
		return "greatsword"
	var actor_id: String = str(actor_card_info.get("id", "")).strip_edges()
	if actor_id == "":
		var actor_uid: String = str(ev.get("actor_uid", ""))
		var actor_name: String = str(ev.get("actor", ""))
		for a in engine.allies:
			if (actor_uid != "" and str(a.get("uid", "")) == actor_uid) or (actor_name != "" and str(a.get("name", "")) == actor_name):
				actor_id = str(a.get("id", ""))
				break
	if actor_id != "" and DataRegistry.stars.has(actor_id):
		var star_v: Variant = DataRegistry.stars.get(actor_id, {})
		if typeof(star_v) == TYPE_DICTIONARY:
			var star_w: String = str((star_v as Dictionary).get("weapon_type", "")).strip_edges().to_lower()
			if star_w != "" and star_w != "none":
				return star_w
	return "sword"


func _get_boss_center() -> Vector2:
	if _boss_box != null and is_instance_valid(_boss_box):
		return _boss_box.position + Vector2(120.0, 118.0)
	return _boss_base_pos + Vector2(120.0, 118.0)


func _get_stage_viewport_size() -> Vector2:
	var vp_w: float = size.x if size.x > 100.0 else 1280.0
	var vp_h: float = size.y if size.y > 100.0 else 720.0
	return Vector2(vp_w, vp_h)


func _get_raid_stage_mid_y(vp_h: float) -> float:
	return clampf((152.0 + (vp_h - 208.0)) * 0.5 - 152.0, 174.0, vp_h - 520.0)


func _get_squad_cutin_y(vp_h: float) -> float:
	return clampf(_get_raid_stage_mid_y(vp_h) + 38.0, 180.0, vp_h - 320.0)


func _get_unite_strip_y(vp_h: float) -> float:
	return clampf(_get_raid_stage_mid_y(vp_h) + 22.0, 170.0, vp_h - 330.0)


func _on_raid_resized() -> void:
	if size.x < 320.0 or size.y < 240.0:
		return
	_relayout_raid_stage()


func _relayout_raid_stage() -> void:
	var vp: Vector2 = _get_stage_viewport_size()
	var vp_w: float = vp.x
	var vp_h: float = vp.y
	var mid_y: float = _get_raid_stage_mid_y(vp_h)

	_boss_base_pos = Vector2(vp_w * 0.092, mid_y)
	var mid_shake: bool = (_arena_shake_tween != null and _arena_shake_tween.is_valid()) or _busy
	if _boss_box != null and is_instance_valid(_boss_box) and not mid_shake:
		_boss_box.position = _boss_base_pos

	if _right_panel != null and is_instance_valid(_right_panel):
		var rp_w: float = minf(820.0, maxf(716.0, vp_w * 0.56))
		_right_panel.size = Vector2(rp_w, 304.0)
		_right_panel.position = Vector2(vp_w - 24.0 - rp_w, mid_y)

	if _squad_cutin_strip != null and is_instance_valid(_squad_cutin_strip):
		var cutin_y: float = _get_squad_cutin_y(vp_h)
		_squad_cutin_strip.size = Vector2(vp_w, 174.0)
		if _squad_cutin_overlay == null or not _squad_cutin_overlay.visible:
			_squad_cutin_strip.position = Vector2(vp_w, cutin_y)
		else:
			_squad_cutin_strip.position.y = cutin_y

	if _unite_strip != null and is_instance_valid(_unite_strip):
		var unite_y: float = _get_unite_strip_y(vp_h)
		_unite_strip.size = Vector2(vp_w, 188.0)
		if _unite_overlay == null or not _unite_overlay.visible:
			_unite_strip.position = Vector2(-vp_w, unite_y)
		else:
			_unite_strip.position.y = unite_y


func _get_squad_vfx_target() -> Vector2:
	if _right_panel != null and is_instance_valid(_right_panel):
		return _right_panel.position + _right_panel.size * 0.5
	return Vector2(898.0, 346.0)


func _get_hero_card_center(hero_info: Dictionary) -> Vector2:
	if not hero_info.is_empty():
		var card_v: Variant = hero_info.get("card", null)
		if card_v is Control and is_instance_valid(card_v):
			var card: Control = card_v as Control
			return card.global_position + Vector2(44.0, card.size.y * 0.5)
	return _get_squad_vfx_target()


func _find_hero_card(uid: String, hname: String) -> Dictionary:
	if uid != "" and _hero_cards.has(uid):
		return _hero_cards[uid]
	if hname != "":
		for k in _hero_cards.keys():
			var info: Dictionary = _hero_cards[k]
			if str(info["name"]) == hname:
				return info
	return {}


func _get_primary_boss() -> Dictionary:
	if engine.enemies.size() > 0:
		return engine.enemies[0]
	return {}


func _count_active_alive() -> int:
	var cnt: int = 0
	for a in engine.allies:
		if bool(a["alive"]):
			cnt += 1
	return cnt


func _make_outlined_label(text: String, size: int, col: Color, outline: int = 4) -> Label:
	var lbl: Label = UITheme.make_label(text, size, col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06, 0.98))
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


func _get_hp_bar_fill_color(cur_val: int, max_val: int, is_boss: bool) -> Color:
	if is_boss:
		return Color(0.86, 0.16, 0.22, 1.0)
	var pct: float = float(cur_val) / float(maxi(1, max_val))
	return UITheme.HP_GREEN if pct > 0.45 else (UITheme.HP_WARN if pct > 0.22 else UITheme.HP_DANGER)


func _make_hp_bar(max_val: int, cur_val: int, is_boss: bool) -> ProgressBar:
	var safe_max: int = maxi(1, max_val)
	var safe_cur: int = clampi(cur_val, 0, safe_max)

	var trail_bar: ProgressBar = ProgressBar.new()
	trail_bar.show_percentage = false
	trail_bar.max_value = safe_max
	trail_bar.value = safe_cur
	trail_bar.mouse_filter = MOUSE_FILTER_IGNORE
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.06, 0.11, 0.94)
	bg.border_color = UITheme.BORDER_GOLD if is_boss else Color(0.45, 0.38, 0.25, 0.85)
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
	fg_fill.bg_color = _get_hp_bar_fill_color(safe_cur, safe_max, is_boss)
	fg_fill.set_corner_radius_all(2)
	fg_bar.add_theme_stylebox_override("background", fg_bg)
	fg_bar.add_theme_stylebox_override("fill", fg_fill)
	trail_bar.add_child(fg_bar)

	trail_bar.set_meta("fg_bar", fg_bar)
	trail_bar.set_meta("fg_fill", fg_fill)
	trail_bar.set_meta("is_boss_bar", is_boss)
	return trail_bar


func _set_hp_bar_value(bar: ProgressBar, new_val: int, max_val: int, animate: bool = true) -> void:
	if bar == null or not is_instance_valid(bar):
		return
	var safe_max: int = maxi(1, max_val)
	var safe_cur: int = clampi(new_val, 0, safe_max)
	var is_boss: bool = bool(bar.get_meta("is_boss_bar")) if bar.has_meta("is_boss_bar") else false
	var fg_v: Variant = bar.get_meta("fg_bar") if bar.has_meta("fg_bar") else null
	var fg_bar: ProgressBar = fg_v if fg_v is ProgressBar else null
	var fg_fill_v: Variant = bar.get_meta("fg_fill") if bar.has_meta("fg_fill") else null
	var fg_fill: StyleBoxFlat = fg_fill_v if fg_fill_v is StyleBoxFlat else null

	bar.max_value = safe_max
	if fg_bar != null and is_instance_valid(fg_bar):
		fg_bar.max_value = safe_max
		fg_bar.value = float(safe_cur)
	if fg_fill != null:
		fg_fill.bg_color = _get_hp_bar_fill_color(safe_cur, safe_max, is_boss)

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
	tw.tween_property(bar, "value", float(safe_cur), _t(0.38)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	bar.set_meta("trail_tween", tw)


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
