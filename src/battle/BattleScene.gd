extends Control
## Interactive 6-member Suikoden II-style Battle Scene with Nano Banana backdrops, pixel sprites,
## floating damage/crit/heal/miss popups, sprite lunge/recoil/flash, Unite & Boss Phase cut-ins,
## turn order preview bar, and full keyboard/mouse controls.

var engine: CombatEngine = CombatEngine.new()
var _initial_ctx: Dictionary = {}
var _trigger_scene_id: String = ""
var _return_map: String = ""
var _on_victory_flag: String = ""
var _on_victory_chapter_advance: bool = false
var _selected_ally_idx: int = 0
var _queued_commands: Array[Dictionary] = []
var _last_round_commands: Dictionary = {} # star_id -> {type, rune_id, spell_id, unite_id, item_id, target_uid}
var _busy: bool = false
var _in_end_screen: bool = false
var _end_triggered: bool = false
var _headless: bool = false
var _suppress_focus_sfx: bool = false

var _bg_rect: TextureRect
var _arena: Control
var _fx_layer: Control
var _spell_vfx_layer: ElementalSpellVFX
var _enemy_nodes: Dictionary = {}      # uid -> {box, sprite, hp_bar, hp_lbl, base_pos, side, name, id, max_hp}
var _ally_nodes: Dictionary = {}       # uid -> {box, sprite, cursor_lbl, name_lbl, status_lbl, base_pos, side, name, id, max_hp}
var _visual_hp: Dictionary = {}        # uid -> int (animated HP during round playback)
var _popup_offsets: Dictionary = {}    # uid -> int (stagger multiple popups per target)
var _low_hp_barked: Dictionary = {}    # star_id -> bool (fired low-HP determination callout)

var _log_lbl: RichTextLabel
var _turn_order_title: Label
var _turn_order_row: HBoxContainer
var _tactic_btn: Button
var _speed_btn: Button
var _cmd_panel: PanelContainer
var _cmd_title: Label
var _cmd_scroll: ScrollContainer = null
var _cmd_list: VBoxContainer
var _cmd_menu_mode: String = "none"      # "none", "main", "target", "rune", "unite", "item"
var _active_cmd_buttons: Array[Button] = []
var _main_cmd_actions: Dictionary = {}   # int/String hotkey -> Callable
var _party_hud: GridContainer
var _party_cards: Dictionary = {}      # uid -> {card, hp_bar, hp_lbl, max_hp}

var _intel_strip: PanelContainer
var _intel_name_lbl: Label
var _intel_hp_lbl: Label
var _intel_weak_group: HBoxContainer
var _intel_weak_icons: HBoxContainer
var _intel_weak_lbl: Label
var _intel_resist_group: HBoxContainer
var _intel_resist_icons: HBoxContainer
var _intel_resist_lbl: Label
var _intel_status_box: HBoxContainer

var _unite_overlay: Control
var _unite_flash: ColorRect
var _unite_strip: PanelContainer
var _unite_portraits_box: HBoxContainer
var _unite_name_lbl: Label
var _unite_callout_lbl: Label
var _unite_bond_pill: PanelContainer
var _unite_bond_lbl: Label
var _unite_tween: Tween = null

var _boss_overlay: Control
var _boss_panel: PanelContainer
var _boss_actor_lbl: Label
var _boss_text_lbl: Label

var _victory_overlay: Control
var _victory_panel: PanelContainer
var _victory_content: VBoxContainer

var _telegraph_banner: PanelContainer
var _telegraph_lbl: Label
var _telegraph_pulse_tween: Tween = null
var _boss_charge_tweens: Array = []

var _battle_banner: PanelContainer
var _battle_banner_title_lbl: Label
var _battle_banner_sub_lbl: Label
var _battle_banner_tween: Tween = null

var _back_action: Callable = Callable()
var _active_pulse_tween: Tween = null
var _arena_shake_tween: Tween = null
var _active_popups: Array[Label] = []
var _active_popup_tweens: Array[Tween] = []
var _active_replay_tweens: Array[Tween] = []
var _breath_t: float = 0.0


class ElementalSpellVFX extends Control:
	var _headless_mode: bool = false
	var _effects: Array = []
	var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

	func _ready() -> void:
		_headless_mode = DisplayServer.get_name() == "headless"
		_rng.randomize()
		mouse_filter = MOUSE_FILTER_IGNORE

	func spawn_spell_vfx(center: Vector2, raw_element: String, scale_mult: float = 1.0, speed_scale: float = 1.0) -> void:
		if _headless_mode:
			return
		var elem: String = _normalize_element(raw_element)
		var duration: float = 0.56 if scale_mult <= 1.1 else 0.78
		var playback_rate: float = 1.0 / clampf(speed_scale, 0.25, 2.0)
		var particles: Array = []
		var bolts: Array = []
		var seed_rot: float = _rng.randf_range(0.0, TAU)

		match elem:
			"fire":
				for _i in range(18):
					var ang: float = _rng.randf_range(0.0, TAU)
					var dist: float = _rng.randf_range(8.0, 44.0) * scale_mult
					particles.append({
						"ox": cos(ang) * dist,
						"oy": sin(ang) * dist * 0.65,
						"vx": _rng.randf_range(-38.0, 38.0) * scale_mult,
						"vy": _rng.randf_range(-175.0, -78.0) * scale_mult,
						"size": _rng.randf_range(3.0, 6.2) * scale_mult,
					})
			"water":
				for i in range(10):
					var ang: float = (TAU / 10.0) * float(i) + _rng.randf_range(-0.18, 0.18)
					particles.append({
						"ang": ang,
						"spd": _rng.randf_range(85.0, 165.0) * scale_mult,
						"size": _rng.randf_range(5.0, 9.5) * scale_mult,
					})
			"lightning":
				var bolt_count: int = 3 if scale_mult <= 1.1 else 5
				for b in range(bolt_count):
					var pts: PackedVector2Array = PackedVector2Array()
					var start_p: Vector2 = center + Vector2(_rng.randf_range(-52.0, 52.0) * scale_mult, -110.0 * scale_mult)
					var end_p: Vector2 = center + Vector2(_rng.randf_range(-42.0, 42.0) * scale_mult, 42.0 * scale_mult)
					var segs: int = 7
					for s in range(segs + 1):
						var frac: float = float(s) / float(segs)
						var p: Vector2 = start_p.lerp(end_p, frac)
						if s > 0 and s < segs:
							p.x += _rng.randf_range(-24.0, 24.0) * scale_mult
							p.y += _rng.randf_range(-8.0, 8.0) * scale_mult
						pts.append(p)
					bolts.append(pts)
				for _i in range(14):
					var ang: float = _rng.randf_range(0.0, TAU)
					var spd: float = _rng.randf_range(110.0, 250.0) * scale_mult
					particles.append({
						"vx": cos(ang) * spd,
						"vy": sin(ang) * spd,
						"size": _rng.randf_range(2.2, 4.5) * scale_mult,
					})
			"wind":
				for i in range(8):
					particles.append({
						"ang": (TAU / 8.0) * float(i),
						"rad": _rng.randf_range(24.0, 74.0) * scale_mult,
						"span": _rng.randf_range(0.75, 1.35),
					})
			"earth":
				for i in range(14):
					var ang: float = (TAU / 14.0) * float(i) + _rng.randf_range(-0.15, 0.15)
					var spd: float = _rng.randf_range(95.0, 210.0) * scale_mult
					particles.append({
						"vx": cos(ang) * spd,
						"vy": sin(ang) * spd - 65.0 * scale_mult,
						"size": _rng.randf_range(5.0, 10.0) * scale_mult,
						"rot": _rng.randf_range(0.0, TAU),
					})
			"light":
				for i in range(12):
					particles.append({
						"ang": (TAU / 12.0) * float(i),
						"len": _rng.randf_range(68.0, 118.0) * scale_mult,
						"w": _rng.randf_range(3.0, 6.5) * scale_mult,
					})
			"dark":
				for i in range(12):
					var ang: float = (TAU / 12.0) * float(i)
					particles.append({
						"ang": ang,
						"r0": _rng.randf_range(92.0, 136.0) * scale_mult,
						"size": _rng.randf_range(3.5, 6.5) * scale_mult,
					})
			_:
				for i in range(10):
					var ang: float = (TAU / 10.0) * float(i)
					particles.append({
						"ang": ang,
						"spd": _rng.randf_range(80.0, 160.0) * scale_mult,
						"size": _rng.randf_range(3.0, 5.5) * scale_mult,
					})

		_effects.append({
			"kind": "spell",
			"elem": elem,
			"center": center,
			"scale": scale_mult,
			"age": 0.0,
			"life": duration,
			"rate": playback_rate,
			"rot": seed_rot,
			"particles": particles,
			"bolts": bolts,
		})
		queue_redraw()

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
		var start_origin: Vector2 = origin_pos if origin_pos != Vector2.ZERO else (center + Vector2(-dir_x * 165.0, -24.0))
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
			"bolts": [],
		})
		queue_redraw()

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

	func _draw() -> void:
		if _headless_mode:
			return
		for fx_var in _effects:
			var fx: Dictionary = fx_var
			if str(fx.get("kind", "spell")) == "weapon":
				_draw_weapon_vfx(fx)
				continue
			var elem: String = str(fx["elem"])
			var center: Vector2 = fx["center"]
			var sc: float = float(fx["scale"])
			var age: float = float(fx["age"])
			var life: float = maxf(0.01, float(fx["life"]))
			var t: float = clampf(age / life, 0.0, 1.0)
			var inv_t: float = 1.0 - t
			var parts: Array = fx["particles"]

			match elem:
				"fire":
					# Rising crimson-orange flame rings & sparks
					draw_circle(center, (34.0 + t * 28.0) * sc, Color(1.0, 0.36, 0.12, inv_t * 0.28))
					for r_idx in range(3):
						var rt: float = clampf(t * 1.25 - float(r_idx) * 0.14, 0.0, 1.0)
						if rt <= 0.0 or rt >= 1.0:
							continue
						var ry: float = center.y + 18.0 * sc - rt * 78.0 * sc
						var rx_rad: float = lerpf(24.0, 68.0, rt) * sc
						var ry_rad: float = rx_rad * 0.42
						var pts: PackedVector2Array = PackedVector2Array()
						for k in range(25):
							var a: float = (TAU / 24.0) * float(k)
							pts.append(Vector2(center.x + cos(a) * rx_rad, ry + sin(a) * ry_rad))
						var rcol: Color = Color(1.0, 0.56 - rt * 0.26, 0.14, (1.0 - rt) * 0.92)
						draw_polyline(pts, rcol, 4.5 * sc * (1.0 - rt * 0.5), true)
					for p_var in parts:
						var p: Dictionary = p_var
						var pos: Vector2 = center + Vector2(float(p["ox"]) + float(p["vx"]) * age, float(p["oy"]) + float(p["vy"]) * age)
						var sz: float = float(p["size"]) * (1.0 - t * 0.45)
						draw_circle(pos, sz * 1.7, Color(1.0, 0.32, 0.08, inv_t * 0.35))
						draw_circle(pos, sz, Color(1.0, 0.84, 0.30, inv_t))

				"water":
					# Expanding cyan ripple rings & frost shards
					for r_idx in range(3):
						var rt: float = clampf(t * 1.25 - float(r_idx) * 0.15, 0.0, 1.0)
						if rt <= 0.0 or rt >= 1.0:
							continue
						var rad: float = lerpf(16.0, 96.0, 1.0 - pow(1.0 - rt, 2.0)) * sc
						var rcol: Color = Color(0.32, 0.92, 1.0, (1.0 - rt) * 0.88)
						draw_arc(center, rad, 0.0, TAU, 32, rcol, 4.0 * sc * (1.0 - rt * 0.4), true)
					for p_var in parts:
						var p: Dictionary = p_var
						var ang: float = float(p["ang"]) + t * 0.65
						var dist: float = float(p["spd"]) * age
						var pos: Vector2 = center + Vector2(cos(ang) * dist, sin(ang) * dist)
						var sz: float = float(p["size"]) * (1.0 - t * 0.35)
						var dpts: PackedVector2Array = PackedVector2Array([
							pos + Vector2(0.0, -sz),
							pos + Vector2(sz * 0.65, 0.0),
							pos + Vector2(0.0, sz),
							pos + Vector2(-sz * 0.65, 0.0),
						])
						draw_colored_polygon(dpts, Color(0.70, 0.97, 1.0, inv_t * 0.92))

				"lightning":
					# Jagged electric-gold lightning bolts across the target
					draw_circle(center, (44.0 + t * 24.0) * sc, Color(1.0, 0.94, 0.42, inv_t * 0.34))
					var bolts: Array = fx["bolts"]
					var flicker: float = 1.0 if (int(age * 45.0) % 2 == 0) else 0.62
					for b_var in bolts:
						var pts: PackedVector2Array = b_var
						draw_polyline(pts, Color(1.0, 0.82, 0.18, inv_t * 0.45 * flicker), 10.0 * sc, true)
						draw_polyline(pts, Color(1.0, 0.95, 0.50, inv_t * 0.95 * flicker), 4.2 * sc, true)
						draw_polyline(pts, Color(1.0, 1.0, 0.96, inv_t * flicker), 1.8 * sc, true)
					for p_var in parts:
						var p: Dictionary = p_var
						var pos: Vector2 = center + Vector2(float(p["vx"]) * age, float(p["vy"]) * age)
						draw_circle(pos, float(p["size"]) * inv_t, Color(1.0, 0.96, 0.62, inv_t))

				"wind":
					# Sweeping emerald gale arcs
					var base_rot: float = float(fx["rot"]) + t * 5.4
					for p_var in parts:
						var p: Dictionary = p_var
						var a0: float = base_rot + float(p["ang"])
						var span: float = float(p["span"])
						var rad: float = float(p["rad"]) * (0.65 + t * 0.68)
						var col_outer: Color = Color(0.24, 0.88, 0.56, inv_t * 0.45)
						var col_inner: Color = Color(0.68, 1.0, 0.82, inv_t * 0.92)
						draw_arc(center, rad, a0, a0 + span, 16, col_outer, 7.5 * sc * inv_t, true)
						draw_arc(center, rad, a0, a0 + span, 16, col_inner, 3.0 * sc * inv_t, true)

				"earth":
					# Shattering ochre-amber shockwave diamonds
					for r_idx in range(2):
						var rt: float = clampf(t * 1.2 - float(r_idx) * 0.16, 0.0, 1.0)
						if rt <= 0.0 or rt >= 1.0:
							continue
						var rad: float = lerpf(18.0, 92.0, rt) * sc
						var dpts: PackedVector2Array = PackedVector2Array([
							center + Vector2(0.0, -rad * 0.88),
							center + Vector2(rad, 0.0),
							center + Vector2(0.0, rad * 0.88),
							center + Vector2(-rad, 0.0),
							center + Vector2(0.0, -rad * 0.88),
						])
						draw_polyline(dpts, Color(0.92, 0.64, 0.24, (1.0 - rt) * 0.92), 5.0 * sc * (1.0 - rt * 0.4), true)
					for p_var in parts:
						var p: Dictionary = p_var
						var vx: float = float(p["vx"])
						var vy: float = float(p["vy"])
						var pos: Vector2 = center + Vector2(vx * age, vy * age + 210.0 * age * age)
						var sz: float = float(p["size"]) * (1.0 - t * 0.35)
						var rot: float = float(p["rot"]) + age * 4.0
						var shard: PackedVector2Array = PackedVector2Array()
						for k in range(4):
							var a: float = rot + (TAU * 0.25) * float(k)
							shard.append(pos + Vector2(cos(a) * sz, sin(a) * sz * 0.72))
						draw_colored_polygon(shard, Color(0.84, 0.56, 0.22, inv_t * 0.92))

				"light":
					# Radiant golden-white starburst beams
					var halo_r: float = lerpf(20.0, 88.0, 1.0 - pow(1.0 - t, 2.0)) * sc
					draw_circle(center, halo_r * 0.62, Color(1.0, 0.96, 0.72, inv_t * 0.38))
					draw_arc(center, halo_r, 0.0, TAU, 32, Color(1.0, 0.94, 0.56, inv_t * 0.92), 4.5 * sc, true)
					var rot_off: float = float(fx["rot"]) + t * 1.2
					for p_var in parts:
						var p: Dictionary = p_var
						var ang: float = float(p["ang"]) + rot_off
						var length: float = float(p["len"]) * (0.4 + 0.85 * sin(t * PI))
						var dir: Vector2 = Vector2(cos(ang), sin(ang))
						var p0: Vector2 = center + dir * (10.0 * sc)
						var p1: Vector2 = center + dir * length
						draw_line(p0, p1, Color(1.0, 0.90, 0.44, inv_t * 0.55), float(p["w"]) * 2.0, true)
						draw_line(p0, p1, Color(1.0, 0.99, 0.92, inv_t), float(p["w"]) * 0.75, true)

				"dark":
					# Contracting deep-violet void concentric sigils
					var sigil_rot: float = float(fx["rot"]) - t * 2.8
					draw_circle(center, lerpf(62.0, 18.0, t) * sc, Color(0.18, 0.04, 0.30, inv_t * 0.52))
					for r_idx in range(3):
						var rt: float = clampf(t * 1.2 - float(r_idx) * 0.14, 0.0, 1.0)
						var rad: float = lerpf(104.0, 14.0, rt) * sc
						var sides: int = 6 if (r_idx % 2 == 0) else 24
						var pts: PackedVector2Array = PackedVector2Array()
						for k in range(sides + 1):
							var a: float = sigil_rot + (TAU / float(sides)) * float(k)
							pts.append(center + Vector2(cos(a) * rad, sin(a) * rad))
						draw_polyline(pts, Color(0.66, 0.28, 0.98, (1.0 - rt * 0.75) * 0.92), 3.8 * sc, true)
					for p_var in parts:
						var p: Dictionary = p_var
						var ang: float = float(p["ang"]) - t * 2.2
						var rad: float = lerpf(float(p["r0"]), 6.0 * sc, t)
						var pos: Vector2 = center + Vector2(cos(ang) * rad, sin(ang) * rad)
						draw_circle(pos, float(p["size"]) * (1.0 - t * 0.4), Color(0.76, 0.42, 1.0, inv_t * 0.9))

				_:
					var rad: float = lerpf(18.0, 82.0, t) * sc
					draw_arc(center, rad, 0.0, TAU, 28, Color(0.88, 0.92, 1.0, inv_t * 0.88), 3.8 * sc, true)
					for p_var in parts:
						var p: Dictionary = p_var
						var ang: float = float(p["ang"])
						var dist: float = float(p["spd"]) * age
						var pos: Vector2 = center + Vector2(cos(ang) * dist, sin(ang) * dist)
						draw_circle(pos, float(p["size"]) * inv_t, Color(1.0, 0.95, 0.72, inv_t))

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
		var origin: Vector2 = fx.get("origin", center + Vector2(-dir_x * 165.0, -24.0))
		var is_crit: bool = bool(fx.get("is_crit", false))
		var parts: Array = fx["particles"]

		match weapon:
			"sword":
				# Sweeping metallic crescent slash arc + white-gold tip spark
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
				# Piercing horizontal lance thrust streak + concentric shock ring
				var thrust_t: float = clampf(t * 2.6, 0.0, 1.0)
				var p_tail: Vector2 = center + Vector2(-dir_x * lerpf(118.0, 34.0, t) * sc, 0.0)
				var p_tip: Vector2 = center + Vector2(dir_x * lerpf(-24.0, 74.0, thrust_t) * sc, 0.0)
				_draw_tapered_slash(p_tail, p_tip, 9.5 * sc * inv_t, Color(0.56, 0.88, 1.0, inv_t * 0.62), Color(1.0, 0.99, 0.94, inv_t))
				draw_line(p_tail, p_tip, Color(1.0, 1.0, 0.98, inv_t), 2.6 * sc, true)
				# Concentric foreshortened shock rings perpendicular to lance thrust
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
				# Fast sunlit arrow flight line + feathered impact burst
				var flight_t: float = clampf(t / 0.34, 0.0, 1.0)
				var arrow_head: Vector2 = origin.lerp(center, flight_t)
				var arrow_tail: Vector2 = origin.lerp(center, maxf(0.0, flight_t - 0.38))
				var arrow_dir: Vector2 = (center - origin).normalized()
				if arrow_dir.length_squared() < 0.01:
					arrow_dir = Vector2(dir_x, 0.0)
				var arrow_alpha: float = clampf(1.25 - t * 1.35, 0.0, 1.0)
				draw_line(arrow_tail, arrow_head, Color(1.0, 0.86, 0.34, arrow_alpha * 0.52), 7.0 * sc, true)
				draw_line(arrow_tail, arrow_head, Color(1.0, 0.98, 0.84, arrow_alpha), 2.8 * sc, true)
				# Arrowhead glint
				if flight_t < 0.98:
					_draw_star_glint(arrow_head, 10.0 * sc, Color(1.0, 0.94, 0.56, arrow_alpha), Color(1.0, 1.0, 0.95, arrow_alpha))
				# Feathered impact burst on arrival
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
				# Heavy downward crimson-gold cleave shockwave + ground impact fragments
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
				# Rapid twin X-cross flurry slashes + orange/cyan sparks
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
				# Luminous arcane orb pop & starlight scatter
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


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_in_end_screen = false
	_end_triggered = false
	_initial_ctx = SceneRouter.pending_context.duplicate(true)
	var ctx: Dictionary = _initial_ctx
	_return_map = str(ctx.get("return_map", GameState.current_map))
	_on_victory_flag = str(ctx.get("victory_flag", ""))
	_on_victory_chapter_advance = bool(ctx.get("advance_chapter", false))
	_trigger_scene_id = str(ctx.get("scene_id", ""))
	var enemy_ids: Array = ctx.get("enemies", ["enemy_vaelor_footman", "enemy_vaelor_archer"])
	var is_boss: bool = bool(ctx.get("is_boss", false))
	var bgm: String = str(ctx.get("bgm", "bgm_battle_boss" if is_boss else "bgm_battle_normal"))
	var map_meta: Dictionary = DataRegistry.maps.get(_return_map, {})
	var backdrop: String = str(ctx.get("backdrop", map_meta.get("backdrop", "bg_meadow_border")))

	_low_hp_barked.clear()
	AudioManager.play_bgm(bgm, 0.35)
	engine.start_battle(GameState.party_formation, enemy_ids, is_boss)
	engine.boss_phase_changed.connect(_on_boss_phase_changed)
	engine.boss_telegraph_started.connect(_on_boss_telegraph_started)
	_apply_difficulty_scaling()
	_build_ui(backdrop)
	if not resized.is_connected(_on_battle_resized):
		resized.connect(_on_battle_resized)
	if is_boss:
		_log_boss_intro_bark()
	_refresh_sprites()
	_refresh_party_hud()
	_refresh_turn_order()
	_begin_command_phase()


func _process(delta: float) -> void:
	if _headless:
		return
	_breath_t += delta
	var omega: float = TAU / 2.2
	for uid_var in _ally_nodes.keys():
		var uid: String = str(uid_var)
		var info: Dictionary = _ally_nodes[uid]
		var sp_v: Variant = info.get("sprite", null)
		if sp_v is Control and is_instance_valid(sp_v):
			var sp: Control = sp_v as Control
			var cur_hp: int = int(_visual_hp.get(uid, int(info.get("max_hp", 1))))
			if cur_hp > 0:
				sp.position.y = sin(_breath_t * omega + float(info.get("breath_phase", 0.0))) * 1.5
			else:
				sp.position.y = 0.0
	for uid_var in _enemy_nodes.keys():
		var uid: String = str(uid_var)
		var info: Dictionary = _enemy_nodes[uid]
		var sp_v: Variant = info.get("sprite", null)
		if sp_v is Control and is_instance_valid(sp_v):
			var sp: Control = sp_v as Control
			var cur_hp: int = int(_visual_hp.get(uid, int(info.get("max_hp", 1))))
			if cur_hp > 0:
				sp.position.y = sin(_breath_t * omega + float(info.get("breath_phase", 0.0))) * 1.5
			else:
				sp.position.y = 0.0


func _exit_tree() -> void:
	if _unite_tween != null and _unite_tween.is_valid():
		_unite_tween.kill()
	_unite_tween = null
	if _active_pulse_tween != null and _active_pulse_tween.is_valid():
		_active_pulse_tween.kill()
	_active_pulse_tween = null
	if _arena_shake_tween != null and _arena_shake_tween.is_valid():
		_arena_shake_tween.kill()
	_arena_shake_tween = null
	if _battle_banner_tween != null and _battle_banner_tween.is_valid():
		_battle_banner_tween.kill()
	_battle_banner_tween = null
	_cleanup_active_popups()
	_cleanup_replay_tweens()
	_active_cmd_buttons.clear()
	_main_cmd_actions.clear()
	_back_action = Callable()
	_kill_telegraph_tweens()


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


func _on_boss_phase_changed(_boss_name: String, _phase: int, _bark: String) -> void:
	# Playback handled in sequence during _play_round_events
	pass


func _on_boss_telegraph_started(_boss_name: String, _skill_name: String, _warning_text: String) -> void:
	# Banner & glow refreshed immediately after event playback and during _play_round_events
	pass


func _apply_difficulty_scaling() -> void:
	# Difficulty scaling (story 0.72x / classic 1.0x / tactician 1.28x) is now applied
	# natively inside CombatEngine._build_enemy_combatant() across all battle & raid modes.
	pass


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
	_speed_btn.add_theme_stylebox_override("normal", _make_compact_style(bg, bdr, 5, 2 if fast else 1, 8, 2))
	_speed_btn.add_theme_stylebox_override("hover", _make_compact_style(hover_bg, bdr, 5, 2, 8, 2))
	_speed_btn.add_theme_stylebox_override("pressed", _make_compact_style(hover_bg.darkened(0.15), bdr, 5, 2, 8, 2))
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
	_tactic_btn.add_theme_stylebox_override("normal", _make_compact_style(bg, bdr, 5, 2 if is_non_default else 1, 8, 2))
	_tactic_btn.add_theme_stylebox_override("hover", _make_compact_style(hover_bg, bdr, 5, 2, 8, 2))
	_tactic_btn.add_theme_stylebox_override("pressed", _make_compact_style(hover_bg.darkened(0.15), bdr, 5, 2, 8, 2))
	_tactic_btn.add_theme_color_override("font_color", bdr.lightened(0.32) if is_non_default else UITheme.TEXT_CREAM)
	_tactic_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.80, 1.0))


func _input(event: InputEvent) -> void:
	if _handle_battle_input(event):
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _handle_battle_input(event):
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _handle_battle_input(event: InputEvent) -> bool:
	if _in_end_screen:
		return _handle_end_screen_input(event)

	# Always-available Battle Speed ([Tab] / RB) & Auto-Battle Tactic ([T] / LB)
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
		if kc == KEY_R:
			if not _last_round_commands.is_empty():
				AudioManager.play_sfx("sfx_confirm")
				trigger_repeat_last_turn()
				return true
			return false
		if kc == KEY_ESCAPE or kc == KEY_BACKSPACE or kev.is_action_pressed("cancel") or kev.is_action_pressed("ui_cancel"):
			if _back_action.is_valid():
				AudioManager.play_sfx("sfx_cancel")
				_back_action.call()
				return true
			return false
		if _cmd_menu_mode == "main":
			var hotkey_id: Variant = null
			match kc:
				KEY_1, KEY_KP_1:
					hotkey_id = 1
				KEY_2, KEY_KP_2:
					hotkey_id = 2
				KEY_3, KEY_KP_3:
					hotkey_id = 3
				KEY_4, KEY_KP_4:
					hotkey_id = 4
				KEY_5, KEY_KP_5:
					hotkey_id = 5
				KEY_6, KEY_KP_6:
					hotkey_id = 6
				KEY_A:
					hotkey_id = "A"
			if hotkey_id != null and _main_cmd_actions.has(hotkey_id):
				var cb_v: Variant = _main_cmd_actions[hotkey_id]
				if cb_v is Callable and (cb_v as Callable).is_valid():
					AudioManager.play_sfx("sfx_confirm")
					(cb_v as Callable).call()
					return true
			if kc in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_S, KEY_D]:
				return _recover_main_cmd_focus()
			return false
		if _cmd_menu_mode in ["target", "rune", "unite", "item"]:
			if kc == KEY_UP or kc == KEY_W:
				_step_submenu_focus(-1)
				return true
			if kc == KEY_DOWN or kc == KEY_S:
				_step_submenu_focus(1)
				return true
			if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
				_confirm_submenu_focus()
				return true
		return false

	# Non-keyboard inputs (Gamepad / Right-Click comfort)
	if event.is_action_pressed("quick_speed") or event.is_action_pressed("ui_page_down"):
		toggle_battle_speed()
		return true
	if event.is_action_pressed("ui_page_up"):
		cycle_auto_tactic()
		return true
	if _busy:
		return false
	if event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
		if _back_action.is_valid():
			AudioManager.play_sfx("sfx_cancel")
			_back_action.call()
			return true
		return false
	if _cmd_menu_mode == "main":
		if (
			event.is_action_pressed("ui_up")
			or event.is_action_pressed("ui_down")
			or event.is_action_pressed("ui_left")
			or event.is_action_pressed("ui_right")
		):
			return _recover_main_cmd_focus()
		return false
	if _cmd_menu_mode in ["target", "rune", "unite", "item"]:
		if event.is_action_pressed("ui_up"):
			_step_submenu_focus(-1)
			return true
		if event.is_action_pressed("ui_down"):
			_step_submenu_focus(1)
			return true
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			_confirm_submenu_focus()
			return true
	return false


func _get_end_screen_buttons() -> Array[Button]:
	var enabled: Array[Button] = []
	for b in _active_cmd_buttons:
		if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree() and not b.disabled:
			enabled.append(b)
	return enabled


func _recover_main_cmd_focus() -> bool:
	var enabled: Array[Button] = _get_enabled_cmd_buttons()
	if enabled.is_empty():
		return false
	var vp: Viewport = get_viewport()
	var focused: Control = vp.gui_get_focus_owner() if vp != null else null
	if focused == null or not (focused is Button) or not enabled.has(focused as Button):
		enabled[0].grab_focus()
		return true
	return false


func _handle_end_screen_input(event: InputEvent) -> bool:
	if _end_triggered:
		return false
	var end_btns: Array[Button] = _get_end_screen_buttons()
	if end_btns.is_empty():
		return false
	var vp: Viewport = get_viewport()
	var focused: Control = vp.gui_get_focus_owner() if vp != null else null
	var cur_idx: int = end_btns.find(focused as Button) if focused is Button else -1

	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo or kev.ctrl_pressed or kev.meta_pressed or kev.alt_pressed:
			return false
		var kc: Key = kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode
		if kc in [KEY_UP, KEY_W, KEY_LEFT, KEY_A]:
			if cur_idx < 0:
				end_btns[0].grab_focus()
				return true
			if end_btns.size() > 1:
				end_btns[(cur_idx - 1 + end_btns.size()) % end_btns.size()].grab_focus()
				return true
			return false
		if kc in [KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D]:
			if cur_idx < 0:
				end_btns[0].grab_focus()
				return true
			if end_btns.size() > 1:
				end_btns[(cur_idx + 1) % end_btns.size()].grab_focus()
				return true
			return false
		if kc in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			var target_k: Button = end_btns[cur_idx] if cur_idx >= 0 else end_btns[0]
			if cur_idx < 0:
				target_k.grab_focus()
			target_k.pressed.emit()
			return true
		return false

	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left") or event.is_action_pressed("move_up") or event.is_action_pressed("move_left"):
		if cur_idx < 0:
			end_btns[0].grab_focus()
		elif end_btns.size() > 1:
			end_btns[(cur_idx - 1 + end_btns.size()) % end_btns.size()].grab_focus()
		return true
	if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right") or event.is_action_pressed("move_down") or event.is_action_pressed("move_right"):
		if cur_idx < 0:
			end_btns[0].grab_focus()
		elif end_btns.size() > 1:
			end_btns[(cur_idx + 1) % end_btns.size()].grab_focus()
		return true
	var is_pad_a: bool = (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A)
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or is_pad_a:
		var target_g: Button = end_btns[cur_idx] if cur_idx >= 0 else end_btns[0]
		if cur_idx < 0:
			target_g.grab_focus()
		target_g.pressed.emit()
		return true
	return false


func _get_enabled_cmd_buttons() -> Array[Button]:
	var enabled: Array[Button] = []
	for b in _active_cmd_buttons:
		if is_instance_valid(b) and not b.disabled and b.visible:
			enabled.append(b)
	return enabled


func _step_submenu_focus(delta_idx: int) -> void:
	var enabled: Array[Button] = _get_enabled_cmd_buttons()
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
	var target_btn: Button = enabled[next_idx]
	target_btn.grab_focus()
	if _cmd_scroll != null and is_instance_valid(_cmd_scroll):
		_cmd_scroll.ensure_control_visible(target_btn)


func _confirm_submenu_focus() -> void:
	var enabled: Array[Button] = _get_enabled_cmd_buttons()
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


func _build_ui(backdrop: String) -> void:
	_bg_rect = TextureRect.new()
	_bg_rect.set_anchors_preset(PRESET_FULL_RECT)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg_rect.texture = DataRegistry.get_backdrop_texture(backdrop)
	add_child(_bg_rect)

	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.07, 0.22)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)

	_arena = Control.new()
	_arena.set_anchors_preset(PRESET_FULL_RECT)
	_arena.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_arena)

	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	_spell_vfx_layer = ElementalSpellVFX.new()
	_spell_vfx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.add_child(_spell_vfx_layer)

	# Top Left: Battle Log Panel
	var top_panel: PanelContainer = PanelContainer.new()
	UITheme.style_panel(top_panel, UITheme.BORDER_GOLD)
	top_panel.set_anchors_preset(PRESET_TOP_WIDE)
	top_panel.offset_left = 20
	top_panel.offset_right = -532
	top_panel.offset_top = 12
	top_panel.offset_bottom = 92
	add_child(top_panel)

	_log_lbl = RichTextLabel.new()
	_log_lbl.bbcode_enabled = true
	_log_lbl.scroll_following = true
	_log_lbl.add_theme_font_size_override("normal_font_size", 15)
	_log_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	if GameState.difficulty != "classic":
		_log_lbl.text = "Battle joined! [%s Mode] Select commands for your 6-member formation." % GameState.difficulty.capitalize()
	else:
		_log_lbl.text = "Battle joined! Select commands for your 6-member formation."
	top_panel.add_child(_log_lbl)

	# Top Right: Turn Order Preview Bar
	var turn_panel: PanelContainer = PanelContainer.new()
	turn_panel.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_DARK, UITheme.BORDER_GOLD, 6, 2, 10, 6))
	turn_panel.set_anchors_preset(PRESET_TOP_RIGHT)
	turn_panel.offset_left = -520
	turn_panel.offset_right = -20
	turn_panel.offset_top = 12
	turn_panel.offset_bottom = 92
	add_child(turn_panel)

	var turn_vb: VBoxContainer = VBoxContainer.new()
	turn_vb.add_theme_constant_override("separation", 4)
	turn_panel.add_child(turn_vb)

	var turn_hdr: HBoxContainer = HBoxContainer.new()
	turn_hdr.add_theme_constant_override("separation", 6)
	turn_vb.add_child(turn_hdr)

	_turn_order_title = UITheme.make_label("TURN ORDER  •  ROUND 1", 12, UITheme.TEXT_GOLD)
	_turn_order_title.size_flags_horizontal = SIZE_EXPAND_FILL
	turn_hdr.add_child(_turn_order_title)

	_tactic_btn = Button.new()
	_tactic_btn.focus_mode = Control.FOCUS_NONE
	_tactic_btn.custom_minimum_size = Vector2(148, 22)
	_tactic_btn.add_theme_font_size_override("font_size", 11)
	_tactic_btn.tooltip_text = "Cycle Auto-Battle Tactic: Balanced / All-Out / Conserve MP / Heal First [T]"
	_tactic_btn.pressed.connect(func() -> void: cycle_auto_tactic())
	turn_hdr.add_child(_tactic_btn)
	_refresh_tactic_button()

	_speed_btn = Button.new()
	_speed_btn.focus_mode = Control.FOCUS_NONE
	_speed_btn.custom_minimum_size = Vector2(96, 22)
	_speed_btn.add_theme_font_size_override("font_size", 11)
	_speed_btn.tooltip_text = "Toggle Battle Speed 1× / 2× [Tab]"
	_speed_btn.pressed.connect(func() -> void: toggle_battle_speed())
	turn_hdr.add_child(_speed_btn)
	_refresh_speed_button()

	_turn_order_row = HBoxContainer.new()
	_turn_order_row.add_theme_constant_override("separation", 4)
	_turn_order_row.clip_contents = true
	turn_vb.add_child(_turn_order_row)

	# Bottom HUD: Left = Command Panel, Right = 6-Hero Status Grid
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.set_anchors_preset(PRESET_BOTTOM_WIDE)
	bottom.offset_left = 20
	bottom.offset_right = -20
	bottom.offset_top = -238
	bottom.offset_bottom = -14
	bottom.add_theme_constant_override("separation", 12)
	add_child(bottom)

	_cmd_panel = PanelContainer.new()
	UITheme.style_panel(_cmd_panel, UITheme.BORDER_GOLD)
	_cmd_panel.custom_minimum_size = Vector2(442, 220)
	bottom.add_child(_cmd_panel)

	var cmd_vb: VBoxContainer = VBoxContainer.new()
	cmd_vb.add_theme_constant_override("separation", 5)
	_cmd_panel.add_child(cmd_vb)
	_cmd_title = UITheme.make_label("Command", 18, UITheme.TEXT_GOLD)
	cmd_vb.add_child(_cmd_title)

	_cmd_scroll = ScrollContainer.new()
	_cmd_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	cmd_vb.add_child(_cmd_scroll)
	_cmd_list = VBoxContainer.new()
	_cmd_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_cmd_list.add_theme_constant_override("separation", 5)
	_cmd_scroll.add_child(_cmd_list)

	var key_hint: Label = UITheme.make_label("[1-6/A]: Cmd  •  [R]: Repeat  •  [T]: Tactic  •  [Tab]: Speed  •  Esc: Back", 11, UITheme.TEXT_MUTED)
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cmd_vb.add_child(key_hint)

	var party_panel: PanelContainer = PanelContainer.new()
	UITheme.style_panel(party_panel, UITheme.BORDER_GOLD)
	party_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	bottom.add_child(party_panel)

	_party_hud = GridContainer.new()
	_party_hud.columns = 3
	_party_hud.add_theme_constant_override("h_separation", 8)
	_party_hud.add_theme_constant_override("v_separation", 8)
	party_panel.add_child(_party_hud)

	_build_intel_strip()
	_build_telegraph_banner()
	_build_battle_banner()
	_build_unite_overlay()
	_build_boss_phase_overlay()
	_build_victory_overlay()


func _build_intel_strip() -> void:
	_intel_strip = PanelContainer.new()
	_intel_strip.add_theme_stylebox_override("panel", _make_compact_style(Color(0.08, 0.06, 0.13, 0.96), UITheme.BORDER_GOLD, 6, 2, 14, 6))
	_intel_strip.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_intel_strip.offset_left = 20
	_intel_strip.offset_right = -20
	_intel_strip.offset_top = -284
	_intel_strip.offset_bottom = -244
	_intel_strip.mouse_filter = MOUSE_FILTER_IGNORE
	_intel_strip.visible = false
	add_child(_intel_strip)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = MOUSE_FILTER_IGNORE
	_intel_strip.add_child(row)

	_intel_name_lbl = _make_outlined_label("", 14, UITheme.TEXT_GOLD, 3)
	_intel_name_lbl.custom_minimum_size = Vector2(215.0, 22.0)
	_intel_name_lbl.clip_text = true
	_intel_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_intel_name_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_intel_name_lbl)

	_intel_hp_lbl = _make_outlined_label("", 13, UITheme.HP_GREEN, 3)
	_intel_hp_lbl.custom_minimum_size = Vector2(130.0, 22.0)
	_intel_hp_lbl.clip_text = true
	_intel_hp_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_intel_hp_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_intel_hp_lbl)

	_intel_weak_group = HBoxContainer.new()
	_intel_weak_group.add_theme_constant_override("separation", 5)
	_intel_weak_group.alignment = BoxContainer.ALIGNMENT_BEGIN
	_intel_weak_group.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_intel_weak_group)

	_intel_weak_icons = HBoxContainer.new()
	_intel_weak_icons.add_theme_constant_override("separation", 3)
	_intel_weak_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	_intel_weak_icons.mouse_filter = MOUSE_FILTER_IGNORE
	_intel_weak_icons.visible = false
	_intel_weak_group.add_child(_intel_weak_icons)

	_intel_weak_lbl = _make_outlined_label("", 13, Color(1.0, 0.62, 0.28, 1.0), 3)
	_intel_weak_lbl.custom_minimum_size = Vector2(170.0, 22.0)
	_intel_weak_lbl.clip_text = true
	_intel_weak_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_intel_weak_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_intel_weak_group.add_child(_intel_weak_lbl)

	_intel_resist_group = HBoxContainer.new()
	_intel_resist_group.add_theme_constant_override("separation", 5)
	_intel_resist_group.alignment = BoxContainer.ALIGNMENT_BEGIN
	_intel_resist_group.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_intel_resist_group)

	_intel_resist_icons = HBoxContainer.new()
	_intel_resist_icons.add_theme_constant_override("separation", 3)
	_intel_resist_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	_intel_resist_icons.mouse_filter = MOUSE_FILTER_IGNORE
	_intel_resist_icons.visible = false
	_intel_resist_group.add_child(_intel_resist_icons)

	_intel_resist_lbl = _make_outlined_label("", 13, Color(0.54, 0.84, 1.0, 1.0), 3)
	_intel_resist_lbl.custom_minimum_size = Vector2(170.0, 22.0)
	_intel_resist_lbl.clip_text = true
	_intel_resist_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_intel_resist_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_intel_resist_group.add_child(_intel_resist_lbl)

	_intel_status_box = HBoxContainer.new()
	_intel_status_box.add_theme_constant_override("separation", 4)
	_intel_status_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_intel_status_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_intel_status_box.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(_intel_status_box)


func _clear_container_immediate(container: Node) -> void:
	if container == null or not is_instance_valid(container):
		return
	for c in container.get_children():
		container.remove_child(c)
		c.free()


func _clear_hbox_immediate(box: HBoxContainer) -> void:
	_clear_container_immediate(box)


func _populate_intel_element_icons(box: HBoxContainer, elements: Array) -> void:
	_clear_hbox_immediate(box)
	if box == null or not is_instance_valid(box):
		return
	var seen: Dictionary = {}
	var added: int = 0
	for elem_v in elements:
		if added >= 4:
			break
		var key: String = UITheme.normalize_element_key(str(elem_v))
		if key == "" or seen.has(key):
			continue
		var icon_rect: TextureRect = UITheme.make_element_icon_rect(key, 18)
		if icon_rect != null:
			seen[key] = true
			box.add_child(icon_rect)
			added += 1
	box.visible = added > 0


func show_enemy_intel(enemy: Dictionary) -> void:
	if _intel_strip == null or not is_instance_valid(_intel_strip):
		return
	if enemy.is_empty():
		_hide_enemy_intel()
		return
	var ename: String = str(enemy.get("name", "Enemy"))
	var eid: String = str(enemy.get("id", "")).strip_edges()
	var elv: int = int(enemy.get("level", 1))
	var ehp: int = int(enemy.get("hp", 0))
	var emax: int = maxi(1, int(enemy.get("max_hp", 1)))
	var hp_ratio: float = float(ehp) / float(emax)
	var hp_col: Color = UITheme.HP_GREEN if hp_ratio > 0.45 else (UITheme.HP_WARN if hp_ratio > 0.22 else UITheme.HP_DANGER)

	_intel_name_lbl.text = "◆ %s  Lv.%d" % [ename, elv]
	_intel_hp_lbl.text = "HP %d / %d" % [ehp, emax]
	_intel_hp_lbl.add_theme_color_override("font_color", hp_col)

	var scout: Dictionary = engine.get_enemy_scout_summary(enemy)
	var known_all: bool = bool(scout.get("known_all", false))
	var has_hidden: bool = bool(scout.get("has_hidden", false))
	var weak_arr: Array = scout.get("weaknesses", []) as Array
	var resist_arr: Array = scout.get("resistances", []) as Array

	# Ad-hoc/unregistered enemies (not in DataRegistry.enemies) display directly-assigned affinities
	var is_registered_enemy: bool = eid != "" and DataRegistry.enemies.has(eid)
	if not is_registered_enemy and not known_all and weak_arr.is_empty() and resist_arr.is_empty():
		var direct_w: Variant = enemy.get("weaknesses", [])
		var direct_r: Variant = enemy.get("resistances", [])
		if typeof(direct_w) == TYPE_ARRAY:
			weak_arr = direct_w as Array
		if typeof(direct_r) == TYPE_ARRAY:
			resist_arr = direct_r as Array
		has_hidden = false

	var weak_list: String = _format_element_list(weak_arr)
	var resist_list: String = _format_element_list(resist_arr)

	if weak_list != "":
		_populate_intel_element_icons(_intel_weak_icons, weak_arr)
		_intel_weak_lbl.text = ("WEAK: %s" % weak_list) if _intel_weak_icons.get_child_count() > 0 else ("▲ WEAK: %s" % weak_list)
		_intel_weak_lbl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.28, 1.0))
		_intel_weak_lbl.visible = true
	elif has_hidden:
		_clear_hbox_immediate(_intel_weak_icons)
		_intel_weak_icons.visible = false
		_intel_weak_lbl.text = "◈ Affinity: Unknown"
		_intel_weak_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.56, 1.0))
		_intel_weak_lbl.visible = true
	else:
		_clear_hbox_immediate(_intel_weak_icons)
		_intel_weak_icons.visible = false
		_intel_weak_lbl.text = ""
		_intel_weak_lbl.visible = false
	_intel_weak_group.visible = _intel_weak_lbl.visible or _intel_weak_icons.visible

	if resist_list != "":
		_populate_intel_element_icons(_intel_resist_icons, resist_arr)
		_intel_resist_lbl.text = ("RES: %s" % resist_list) if _intel_resist_icons.get_child_count() > 0 else ("◆ RES: %s" % resist_list)
		_intel_resist_lbl.add_theme_color_override("font_color", Color(0.54, 0.84, 1.0, 1.0))
		_intel_resist_lbl.visible = true
	elif has_hidden and weak_list != "":
		_clear_hbox_immediate(_intel_resist_icons)
		_intel_resist_icons.visible = false
		_intel_resist_lbl.text = "◈ More affinities hidden"
		_intel_resist_lbl.add_theme_color_override("font_color", Color(0.76, 0.72, 0.62, 1.0))
		_intel_resist_lbl.visible = true
	else:
		_clear_hbox_immediate(_intel_resist_icons)
		_intel_resist_icons.visible = false
		_intel_resist_lbl.text = ""
		_intel_resist_lbl.visible = false
	_intel_resist_group.visible = _intel_resist_lbl.visible or _intel_resist_icons.visible

	_clear_hbox_immediate(_intel_status_box)
	var badges: Array = engine.get_unit_status_badges(enemy)
	_intel_status_box.visible = not badges.is_empty()
	_populate_status_badges(_intel_status_box, badges, 16, 4)

	_intel_strip.visible = true


func _hide_enemy_intel() -> void:
	if _intel_strip != null and is_instance_valid(_intel_strip):
		_intel_strip.visible = false


func _build_telegraph_banner() -> void:
	_telegraph_banner = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.04, 0.04, 0.94)
	sb.border_color = Color(1.0, 0.48, 0.16, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_telegraph_banner.add_theme_stylebox_override("panel", sb)
	_telegraph_banner.set_anchors_preset(PRESET_CENTER_TOP)
	_telegraph_banner.offset_left = -460
	_telegraph_banner.offset_right = 460
	_telegraph_banner.offset_top = 100
	_telegraph_banner.offset_bottom = 148
	_telegraph_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_telegraph_banner.visible = false
	add_child(_telegraph_banner)

	_telegraph_lbl = _make_outlined_label("", 16, Color(1.0, 0.88, 0.40, 1.0), 4)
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
	_battle_banner.offset_top = 152
	_battle_banner.offset_bottom = 226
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
	var init_vp: Vector2 = _get_stage_viewport_size()
	_unite_strip.size = Vector2(init_vp.x, 188.0)
	_unite_strip.position = Vector2(-init_vp.x, _get_unite_strip_y(init_vp.y))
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

	var text_vb: VBoxContainer = VBoxContainer.new()
	text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	text_vb.size_flags_horizontal = SIZE_EXPAND_FILL
	text_vb.add_theme_constant_override("separation", 6)
	text_vb.mouse_filter = MOUSE_FILTER_IGNORE
	hb.add_child(text_vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	hdr_hb.add_theme_constant_override("separation", 14)
	hdr_hb.mouse_filter = MOUSE_FILTER_IGNORE
	text_vb.add_child(hdr_hb)

	var tag: Label = _make_outlined_label("✦  UNITE ATTACK  ✦", 14, Color(1.0, 0.88, 0.46, 1.0), 3)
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
	text_vb.add_child(_unite_name_lbl)

	_unite_callout_lbl = _make_outlined_label("", 17, UITheme.TEXT_CREAM, 3)
	_unite_callout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unite_callout_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	text_vb.add_child(_unite_callout_lbl)

	var bot_trim: ColorRect = ColorRect.new()
	bot_trim.custom_minimum_size = Vector2(0.0, 2.0)
	bot_trim.color = Color(1.0, 0.88, 0.44, 0.72)
	bot_trim.mouse_filter = MOUSE_FILTER_IGNORE
	strip_vb.add_child(bot_trim)


func _build_boss_phase_overlay() -> void:
	_boss_overlay = Control.new()
	_boss_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_boss_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_boss_overlay.visible = false
	add_child(_boss_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.12, 0.01, 0.03, 0.42)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	_boss_overlay.add_child(dim)

	_boss_panel = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.03, 0.06, 0.96)
	sb.border_color = Color(0.92, 0.24, 0.26, 1.0)
	sb.border_width_top = 4
	sb.border_width_bottom = 4
	sb.border_width_left = 4
	sb.border_width_right = 4
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_boss_panel.add_theme_stylebox_override("panel", sb)
	_boss_panel.set_anchors_preset(PRESET_CENTER)
	_boss_panel.offset_left = -460
	_boss_panel.offset_right = 460
	_boss_panel.offset_top = -120
	_boss_panel.offset_bottom = 20
	_boss_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_boss_overlay.add_child(_boss_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	_boss_panel.add_child(vb)

	_boss_actor_lbl = _make_outlined_label("▲  BOSS PHASE SHIFT  ▲", 18, Color(1.0, 0.45, 0.40, 1.0), 4)
	_boss_actor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_boss_actor_lbl)

	_boss_text_lbl = _make_outlined_label("", 22, UITheme.TEXT_GOLD, 4)
	_boss_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_boss_text_lbl)


func _build_victory_overlay() -> void:
	_victory_overlay = Control.new()
	_victory_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_victory_overlay.visible = false
	add_child(_victory_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.66)
	_victory_overlay.add_child(dim)

	_victory_panel = PanelContainer.new()
	var sb: StyleBoxFlat = _make_compact_style(Color(0.08, 0.06, 0.13, 0.97), UITheme.BORDER_GOLD, 10, 3, 24, 18)
	_victory_panel.add_theme_stylebox_override("panel", sb)
	_victory_panel.set_anchors_preset(PRESET_CENTER)
	_victory_panel.offset_left = -395
	_victory_panel.offset_right = 395
	_victory_panel.offset_top = -278
	_victory_panel.offset_bottom = 278
	_victory_overlay.add_child(_victory_panel)

	_victory_content = VBoxContainer.new()
	_victory_content.add_theme_constant_override("separation", 8)
	_victory_panel.add_child(_victory_content)


func _get_stage_viewport_size() -> Vector2:
	var vp_w: float = size.x if size.x > 100.0 else 1280.0
	var vp_h: float = size.y if size.y > 100.0 else 720.0
	return Vector2(vp_w, vp_h)


func _get_stage_y_shift(vp_h: float) -> float:
	var stage_top: float = 96.0
	var stage_bot: float = vp_h - 288.0
	return clampf(((stage_bot - stage_top) - 336.0) * 0.55, -20.0, 220.0)


func _get_unite_strip_y(vp_h: float) -> float:
	return clampf(206.0 + _get_stage_y_shift(vp_h), 156.0, vp_h - 300.0)


func _on_battle_resized() -> void:
	if size.x < 320.0 or size.y < 240.0:
		return
	_layout_arena_positions(false)


func _layout_arena_positions(force_snap: bool = true) -> void:
	var vp: Vector2 = _get_stage_viewport_size()
	var vp_w: float = vp.x
	var vp_h: float = vp.y
	var y_shift: float = _get_stage_y_shift(vp_h)

	var acting_uid: String = ""
	if not _busy and not _in_end_screen and _selected_ally_idx >= 0 and _selected_ally_idx < engine.allies.size():
		var acting_ally: Dictionary = engine.allies[_selected_ally_idx]
		if bool(acting_ally.get("alive", false)):
			acting_uid = str(acting_ally.get("uid", ""))

	for uid_v in _enemy_nodes.keys():
		var info: Dictionary = _enemy_nodes[uid_v]
		var is_boss: bool = bool(info.get("is_boss", false))
		var is_single_boss: bool = bool(info.get("single_boss", false))
		var col: int = int(info.get("col", 0))
		var row: int = int(info.get("row", 0))
		var base_x: float = vp_w * 0.15 if is_single_boss else (vp_w * 0.10 + float(col) * (vp_w * 0.165) - float(row) * 20.0)
		var raw_y: float = 196.0 if is_single_boss else (minf(152.0 + float(row) * 44.0, 240.0) if is_boss else (152.0 + float(row) * 76.0))
		var new_pos: Vector2 = Vector2(base_x, raw_y + y_shift)
		info["base_pos"] = new_pos
		var box_v: Variant = info.get("box", null)
		if box_v is Control and is_instance_valid(box_v) and (force_snap or not _busy):
			(box_v as Control).position = new_pos

	for uid_v in _ally_nodes.keys():
		var uid: String = str(uid_v)
		var info: Dictionary = _ally_nodes[uid_v]
		var col: int = int(info.get("col", 0))
		var row: int = int(info.get("row", 0))
		var ally_x: float = vp_w * (0.60 if col == 0 else 0.755) + float(row) * 28.0
		var ally_y: float = 186.0 + float(row) * 74.0 + y_shift
		var new_pos: Vector2 = Vector2(ally_x, ally_y)
		info["base_pos"] = new_pos
		var box_v: Variant = info.get("box", null)
		if box_v is Control and is_instance_valid(box_v) and (force_snap or not _busy):
			var draw_pos: Vector2 = new_pos + Vector2(-14.0, 0.0) if (not force_snap and uid == acting_uid) else new_pos
			(box_v as Control).position = draw_pos

	if _unite_strip != null and is_instance_valid(_unite_strip):
		var strip_y: float = _get_unite_strip_y(vp_h)
		_unite_strip.size = Vector2(vp_w, 188.0)
		if _unite_overlay == null or not _unite_overlay.visible:
			_unite_strip.position = Vector2(-vp_w, strip_y)
		else:
			_unite_strip.position.y = strip_y


func _refresh_sprites() -> void:
	if _active_pulse_tween != null and _active_pulse_tween.is_valid():
		_active_pulse_tween.kill()
		_active_pulse_tween = null
	_kill_telegraph_tweens()

	_clear_container_immediate(_arena)
	_enemy_nodes.clear()
	_ally_nodes.clear()
	_visual_hp.clear()

	# Enemies on left half with Suikoden II diagonal perspective stagger (all rows clear above y=428)
	for i in range(engine.enemies.size()):
		var e: Dictionary = engine.enemies[i]
		var uid: String = str(e["uid"])
		_visual_hp[uid] = int(e["hp"])
		if not bool(e["alive"]):
			continue
		var is_boss: bool = bool(e.get("is_boss", false))
		var col: int = 0 if str(e["row"]) == "back" else 1
		var row: int = i % 3
		var base_x: float = 128.0 + float(col) * 212.0 - float(row) * 20.0
		var base_y: float = minf(152.0 + float(row) * 44.0, 240.0) if is_boss else (152.0 + float(row) * 76.0)
		if is_boss and engine.enemies.size() == 1:
			base_x = 192.0
			base_y = 196.0

		var sz: int = 132 if is_boss else 72
		var box_min_w: float = maxf(float(sz) + 116.0, 252.0) if is_boss else maxf(float(sz) + 72.0, 168.0)

		var box: VBoxContainer = VBoxContainer.new()
		box.position = Vector2(base_x, base_y)
		box.custom_minimum_size = Vector2(box_min_w, 0.0)
		box.z_index = row
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 1)

		var sprite_wrap: Control = Control.new()
		sprite_wrap.custom_minimum_size = Vector2(sz, sz)
		sprite_wrap.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(sprite_wrap)

		var shadow: Panel = _make_ground_shadow(float(sz) * 0.72, 12.0 if not is_boss else 14.0)
		shadow.position = Vector2(float(sz) * 0.14, float(sz) - 12.0)
		sprite_wrap.add_child(shadow)

		var tex_rect: TextureRect = TextureRect.new()
		var sp_path: String = "res://assets/art/sprites/enemies/%s.png" % str(e["id"])
		if ResourceLoader.exists(sp_path):
			tex_rect.texture = load(sp_path)
		tex_rect.position = Vector2.ZERO
		tex_rect.size = Vector2(float(sz), float(sz))
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite_wrap.add_child(tex_rect)

		var hp_bar: ProgressBar = _make_hp_bar(int(e["max_hp"]), int(e["hp"]), is_boss)
		hp_bar.custom_minimum_size = Vector2(maxf(float(sz), 116.0), 10 if is_boss else 7)
		hp_bar.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(hp_bar)

		var hp_lbl: Label = _make_outlined_label("%s (%d/%d)" % [str(e["name"]), int(e["hp"]), int(e["max_hp"])], 12, Color(1.0, 0.92, 0.88, 1.0), 3)
		hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hp_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		hp_lbl.clip_text = false
		hp_lbl.custom_minimum_size = Vector2(box_min_w, 0.0)
		box.add_child(hp_lbl)

		var enemy_badges: HBoxContainer = _make_status_badge_row(e, 14, 3)
		box.add_child(enemy_badges)

		var weak_text: String = _format_weaknesses(e)
		if weak_text != "":
			var is_unknown_tag: bool = weak_text.begins_with("◈")
			var weak_col: Color = Color(0.84, 0.78, 0.60, 0.95) if is_unknown_tag else Color(1.0, 0.78, 0.32, 1.0)
			var weak_lbl: Label = _make_outlined_label(weak_text, 11, weak_col, 3)
			weak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			weak_lbl.custom_minimum_size = Vector2(box_min_w, 16.0)
			weak_lbl.clip_text = true
			weak_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			box.add_child(weak_lbl)
		box.tooltip_text = _format_enemy_scout_tooltip(e)

		_arena.add_child(box)
		_enemy_nodes[uid] = {
			"uid": uid,
			"box": box,
			"sprite": tex_rect,
			"hp_bar": hp_bar,
			"hp_lbl": hp_lbl,
			"badge_row": enemy_badges,
			"base_pos": box.position,
			"breath_phase": float(i) * 0.92,
			"side": "enemy",
			"name": str(e["name"]),
			"id": str(e["id"]),
			"max_hp": int(e["max_hp"]),
			"is_boss": is_boss,
			"single_boss": is_boss and engine.enemies.size() == 1,
			"col": col,
			"row": row,
		}

	# Allies on right half with Suikoden II diagonal perspective stagger (Front x=768+row*28, Back x=968+row*28, y=186+row*74)
	for i in range(engine.allies.size()):
		var a: Dictionary = engine.allies[i]
		var uid: String = str(a["uid"])
		_visual_hp[uid] = int(a["hp"])
		var col: int = 0 if str(a["row"]) == "front" else 1
		var row: int = int(a["slot"]) % 3
		var ally_x: float = (768.0 if col == 0 else 968.0) + float(row) * 28.0
		var ally_y: float = 186.0 + float(row) * 74.0
		var box: VBoxContainer = VBoxContainer.new()
		box.position = Vector2(ally_x, ally_y)
		box.z_index = row
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 0)

		var ally_sz: int = 72
		var sprite_wrap: Control = Control.new()
		sprite_wrap.custom_minimum_size = Vector2(ally_sz, ally_sz)
		sprite_wrap.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(sprite_wrap)

		var cursor_lbl: Label = _make_outlined_label("▼ ACTING", 11, UITheme.TEXT_GOLD, 3)
		cursor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cursor_lbl.position = Vector2(-12.0, -16.0)
		cursor_lbl.size = Vector2(float(ally_sz) + 24.0, 16.0)
		cursor_lbl.mouse_filter = MOUSE_FILTER_IGNORE
		cursor_lbl.modulate.a = 0.0
		sprite_wrap.add_child(cursor_lbl)

		var shadow: Panel = _make_ground_shadow(float(ally_sz) * 0.72, 11.0)
		shadow.position = Vector2(float(ally_sz) * 0.14, float(ally_sz) - 11.0)
		sprite_wrap.add_child(shadow)

		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.texture = _load_hero_battle_texture(str(a["id"]))
		tex_rect.position = Vector2.ZERO
		tex_rect.size = Vector2(float(ally_sz), float(ally_sz))
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not bool(a["alive"]):
			tex_rect.modulate = Color(0.4, 0.35, 0.4, 0.50)
		sprite_wrap.add_child(tex_rect)

		var nm_col: Color = UITheme.TEXT_GOLD if bool(a["alive"]) else UITheme.TEXT_MUTED
		var nm: Label = _make_outlined_label(str(a["name"]), 12, nm_col, 3)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(nm)

		_arena.add_child(box)
		_ally_nodes[uid] = {
			"uid": uid,
			"box": box,
			"sprite": tex_rect,
			"cursor_lbl": cursor_lbl,
			"name_lbl": nm,
			"base_pos": box.position,
			"breath_phase": float(i) * 0.85 + 0.40,
			"side": "ally",
			"name": str(a["name"]),
			"id": str(a["id"]),
			"max_hp": int(a["max_hp"]),
			"col": col,
			"row": row,
		}

	_layout_arena_positions(true)
	_refresh_telegraph_banner()


func _kill_telegraph_tweens() -> void:
	if _telegraph_pulse_tween != null and _telegraph_pulse_tween.is_valid():
		_telegraph_pulse_tween.kill()
	_telegraph_pulse_tween = null
	for tw_var in _boss_charge_tweens:
		var tw: Tween = tw_var
		if tw != null and tw.is_valid():
			tw.kill()
	_boss_charge_tweens.clear()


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

	var b_name: String = str(charging_boss.get("name", "BOSS")).to_upper()
	var s_name: String = str(charging_boss.get("charged_skill_name", "ULTIMATE")).to_upper()
	_telegraph_lbl.text = "▲ %s IS CHARGING %s — USE DEFEND NEXT TURN!" % [b_name, s_name]
	_telegraph_banner.visible = true
	_telegraph_banner.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if not _headless:
		_telegraph_pulse_tween = create_tween()
		_telegraph_pulse_tween.set_loops()
		_telegraph_pulse_tween.tween_property(_telegraph_banner, "modulate", Color(1.22, 0.78, 0.64, 0.92), 0.45)
		_telegraph_pulse_tween.tween_property(_telegraph_banner, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.45)

	# Tint every charging boss sprite with an amber/crimson pulsing glow
	for e in engine.enemies:
		if not bool(e.get("alive", false)) or not bool(e.get("charging_ultimate", false)):
			continue
		var uid: String = str(e["uid"])
		if not _enemy_nodes.has(uid):
			continue
		var info: Dictionary = _enemy_nodes[uid]
		var sp: CanvasItem = info.get("sprite", null)
		if sp == null or not is_instance_valid(sp):
			continue
		sp.modulate = Color(1.45, 0.70, 0.34, 1.0)
		if not _headless:
			var glow_tw: Tween = create_tween()
			glow_tw.set_loops()
			glow_tw.tween_property(sp, "modulate", Color(1.75, 0.48, 0.24, 1.0), 0.42)
			glow_tw.tween_property(sp, "modulate", Color(1.25, 0.85, 0.42, 1.0), 0.42)
			_boss_charge_tweens.append(glow_tw)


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
		var plbl: Label = _make_outlined_label(pill_text, 11, col.lightened(0.28), 2)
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


func _has_dedicated_battle_sprite(star_id: String) -> bool:
	var battle_path: String = "res://assets/art/sprites/battle_heroes/%s.png" % star_id
	return ResourceLoader.exists(battle_path) or FileAccess.file_exists(battle_path)


func _load_hero_battle_texture(star_id: String) -> Texture2D:
	var battle_path: String = "res://assets/art/sprites/battle_heroes/%s.png" % star_id
	var btex: Texture2D = _load_texture_safe(battle_path)
	if btex != null:
		return btex
	var sp_path: String = "res://assets/art/sprites/heroes/%s.png" % star_id
	var tex: Texture2D = _load_texture_safe(sp_path)
	if tex == null:
		return null
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = tex
	if tex.get_height() == 192:
		# Retro Diffusion 4x4 48x48: Row 3 = Left-facing battle stance!
		atlas.region = Rect2(0, 144, 48, 48)
	else:
		atlas.region = Rect2(0, 128, 32, 32)
	return atlas


func _format_element_list(raw_list: Variant) -> String:
	if typeof(raw_list) != TYPE_ARRAY:
		return ""
	var arr: Array = raw_list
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


func _format_weaknesses(enemy: Dictionary) -> String:
	var scout: Dictionary = engine.get_enemy_scout_summary(enemy)
	var weak_text: String = _format_element_list(scout.get("weaknesses", []))
	var res_text: String = _format_element_list(scout.get("resistances", []))
	var has_hidden: bool = bool(scout.get("has_hidden", false))
	if weak_text != "":
		return "WEAK: %s" % weak_text
	if res_text != "":
		return "RES: %s" % res_text
	if has_hidden:
		return "◈ Unknown"
	return ""


func _format_enemy_scout_tooltip(enemy: Dictionary) -> String:
	var ename: String = str(enemy.get("name", "Enemy"))
	var scout: Dictionary = engine.get_enemy_scout_summary(enemy)
	var parts: Array[String] = [ename]
	var w_txt: String = _format_element_list(scout.get("weaknesses", []))
	var r_txt: String = _format_element_list(scout.get("resistances", []))
	if w_txt != "":
		parts.append("WEAK: %s" % w_txt)
	if r_txt != "":
		parts.append("RES: %s" % r_txt)
	if bool(scout.get("has_hidden", false)):
		parts.append("◈ Unscouted affinities remain")
	return "  •  ".join(parts)


func _refresh_party_hud() -> void:
	_clear_container_immediate(_party_hud)
	_party_cards.clear()

	for i in range(engine.allies.size()):
		var a: Dictionary = engine.allies[i]
		var uid: String = str(a["uid"])
		var alive: bool = bool(a["alive"])
		var is_active: bool = (not _busy and not _in_end_screen and i == _selected_ally_idx and alive)
		var card: PanelContainer = PanelContainer.new()
		var border_col: Color = Color(1.0, 0.92, 0.45, 1.0) if is_active else (UITheme.BORDER_GOLD if alive else UITheme.BORDER_CRIMSON)
		var bg_col: Color = Color(0.18, 0.14, 0.24, 0.96) if is_active else UITheme.BG_CARD
		card.add_theme_stylebox_override("panel", _make_compact_style(bg_col, border_col, 6, 3 if is_active else 2, 8, 6))
		card.size_flags_horizontal = SIZE_EXPAND_FILL

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(46, 46)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(str(a["id"]))
		if not alive:
			pt.modulate = Color(0.45, 0.4, 0.45, 0.6)
		hb.add_child(pt)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var row_ch: String = str(a["row"]).left(1).to_upper()
		var name_text: String = "%s [%s/%s]" % [str(a["name"]), row_ch, str(a["range"])]
		vb.add_child(UITheme.make_label(name_text, 13, UITheme.TEXT_GOLD if alive else UITheme.TEXT_MUTED))

		var hp_val: int = int(a["hp"])
		var max_hp_val: int = maxi(1, int(a["max_hp"]))
		var hp_ratio: float = float(hp_val) / float(max_hp_val)
		var hp_bar: ProgressBar = _make_hp_bar(max_hp_val, hp_val, false)
		hp_bar.custom_minimum_size = Vector2(0, 6)
		vb.add_child(hp_bar)

		var hp_col: Color = UITheme.HP_GREEN if hp_ratio > 0.45 else (UITheme.HP_WARN if hp_ratio > 0.22 else UITheme.HP_DANGER)
		var hp_lbl: Label = UITheme.make_label("HP %d/%d" % [hp_val, max_hp_val], 12, hp_col)
		vb.add_child(hp_lbl)

		var mp_arr: Array = a["mp"]
		var mp_lbl: Label = UITheme.make_label("MP %d/%d/%d/%d" % [int(mp_arr[0]), int(mp_arr[1]), int(mp_arr[2]), int(mp_arr[3])], 11, Color(0.68, 0.85, 1.0))
		mp_lbl.tooltip_text = "Rune Spell Charges (Tier 1 / Tier 2 / Tier 3 / Tier 4)"
		mp_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
		vb.add_child(mp_lbl)

		var card_badges: HBoxContainer = _make_status_badge_row(a, 16, 3)
		card_badges.alignment = BoxContainer.ALIGNMENT_BEGIN
		if card_badges.visible:
			card.add_theme_stylebox_override("panel", _make_compact_style(bg_col, border_col, 6, 3 if is_active else 2, 8, 4))
			vb.add_theme_constant_override("separation", 1)
			vb.add_child(card_badges)
		else:
			card_badges.free()

		_party_hud.add_child(card)
		_party_cards[uid] = {
			"card": card,
			"hp_bar": hp_bar,
			"hp_lbl": hp_lbl,
			"max_hp": max_hp_val,
		}


func _refresh_turn_order() -> void:
	for c in _turn_order_row.get_children():
		c.queue_free()
	_turn_order_title.text = "TURN ORDER  •  ROUND %d" % (engine.turn_number + 1)

	var alive_units: Array[Dictionary] = []
	for a in engine.allies:
		if bool(a["alive"]):
			alive_units.append(a)
	for e in engine.enemies:
		if bool(e["alive"]):
			alive_units.append(e)

	alive_units.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x.get("spd", 10)) > int(y.get("spd", 10))
	)

	var active_uid: String = ""
	if not _busy and not _in_end_screen and _selected_ally_idx >= 0 and _selected_ally_idx < engine.allies.size():
		active_uid = str(engine.allies[_selected_ally_idx]["uid"])

	var shown_count: int = mini(7, alive_units.size())
	for idx in range(shown_count):
		var u: Dictionary = alive_units[idx]
		var is_ally: bool = str(u["side"]) == "ally"
		var is_sel: bool = str(u["uid"]) == active_uid
		var chip: PanelContainer = PanelContainer.new()
		var bg: Color = Color(0.24, 0.18, 0.08, 0.95) if is_sel else (Color(0.11, 0.15, 0.22, 0.92) if is_ally else Color(0.24, 0.08, 0.11, 0.92))
		var bdr: Color = Color(1.0, 0.92, 0.45, 1.0) if is_sel else (UITheme.BORDER_GOLD if is_ally else UITheme.BORDER_CRIMSON)
		chip.add_theme_stylebox_override("panel", _make_compact_style(bg, bdr, 4, 2 if is_sel else 1, 5, 3))

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		chip.add_child(vb)

		var raw_name: String = str(u["name"])
		var short_name: String = raw_name.split(" ")[0]
		if short_name.length() > 7:
			short_name = short_name.left(6) + "."
		var lbl: Label = UITheme.make_label(short_name, 11, UITheme.TEXT_GOLD if is_ally else Color(1.0, 0.72, 0.72))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(lbl)

		var spd_lbl: Label = UITheme.make_label("S%d" % int(u.get("spd", 10)), 11, UITheme.TEXT_MUTED)
		spd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(spd_lbl)

		_turn_order_row.add_child(chip)


func _highlight_active_ally() -> void:
	if _active_pulse_tween != null and _active_pulse_tween.is_valid():
		_active_pulse_tween.kill()
		_active_pulse_tween = null

	for uid in _ally_nodes.keys():
		var info: Dictionary = _ally_nodes[uid]
		var clbl: Label = info["cursor_lbl"]
		clbl.modulate.a = 0.0
		var box: Control = info["box"]
		box.position = info["base_pos"]

	if _busy or _in_end_screen:
		return
	if _selected_ally_idx < 0 or _selected_ally_idx >= engine.allies.size():
		return
	var ally: Dictionary = engine.allies[_selected_ally_idx]
	if not bool(ally["alive"]):
		return
	var uid: String = str(ally["uid"])
	if not _ally_nodes.has(uid):
		return
	var info: Dictionary = _ally_nodes[uid]
	var clbl: Label = info["cursor_lbl"]
	clbl.modulate.a = 1.0
	var box: Control = info["box"]
	var base_pos: Vector2 = info["base_pos"]
	box.position = base_pos + Vector2(-14.0, 0.0)
	if not _headless:
		_active_pulse_tween = create_tween()
		_active_pulse_tween.set_loops()
		_active_pulse_tween.tween_property(clbl, "modulate:a", 0.35, 0.45)
		_active_pulse_tween.tween_property(clbl, "modulate:a", 1.0, 0.45)


func _begin_command_phase() -> void:
	_hide_battle_banner()
	_queued_commands.clear()
	_selected_ally_idx = 0
	_advance_to_next_ally()


func _advance_to_next_ally() -> void:
	while _selected_ally_idx < engine.allies.size() and not bool(engine.allies[_selected_ally_idx]["alive"]):
		_selected_ally_idx += 1
	if _selected_ally_idx >= engine.allies.size():
		_run_round()
		return
	_refresh_party_hud()
	_refresh_turn_order()
	_highlight_active_ally()
	_show_main_commands(engine.allies[_selected_ally_idx])


func _step_back_to_prev_ally() -> void:
	if _queued_commands.is_empty():
		return
	var prev_idx: int = _selected_ally_idx - 1
	while prev_idx >= 0 and not bool(engine.allies[prev_idx]["alive"]):
		prev_idx -= 1
	if prev_idx >= 0:
		_queued_commands.pop_back()
		_selected_ally_idx = prev_idx
		_refresh_party_hud()
		_refresh_turn_order()
		_highlight_active_ally()
		_show_main_commands(engine.allies[_selected_ally_idx])


func _disable_controls_recursive(node: Node) -> void:
	if node is BaseButton:
		var btn: BaseButton = node as BaseButton
		btn.disabled = true
		btn.focus_mode = Control.FOCUS_NONE
	for ch in node.get_children():
		_disable_controls_recursive(ch)


func _clear_cmd_list() -> void:
	for b in _active_cmd_buttons:
		if is_instance_valid(b):
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
	_active_cmd_buttons.clear()
	_main_cmd_actions.clear()
	for c in _cmd_list.get_children():
		_disable_controls_recursive(c)
		if c is CanvasItem:
			(c as CanvasItem).visible = false
		_cmd_list.remove_child(c)
		c.queue_free()


func _focus_first_enabled(buttons: Array[Button]) -> void:
	for b in buttons:
		if is_instance_valid(b) and not b.disabled:
			call_deferred("_grab_focus_silently", b)
			return


func _grab_focus_silently(btn: Button) -> void:
	if btn == null or not is_instance_valid(btn) or not btn.is_inside_tree():
		return
	_suppress_focus_sfx = true
	btn.grab_focus()
	_suppress_focus_sfx = false


func _show_main_commands(ally: Dictionary) -> void:
	_hide_enemy_intel()
	_clear_cmd_list()
	_cmd_menu_mode = "main"
	_cmd_title.text = "Order for %s (%s Row, %s-Range)" % [str(ally["name"]), str(ally["row"]).capitalize(), str(ally["range"])]
	if _queued_commands.size() > 0:
		_back_action = func() -> void: _step_back_to_prev_ally()
	else:
		_back_action = Callable()

	var attack_cb: Callable = func() -> void: _show_target_picker(ally, "attack", {}, func() -> void: _show_main_commands(ally))
	var rune_cb: Callable = func() -> void: _show_rune_picker(ally)
	var unite_cb: Callable = func() -> void: _show_unite_picker(ally)
	var item_cb: Callable = func() -> void: _show_item_picker(ally)
	var defend_cb: Callable = func() -> void:
		_queued_commands.append({"actor_uid": str(ally["uid"]), "type": "defend"})
		_selected_ally_idx += 1
		_advance_to_next_ally()
	var auto_cb: Callable = func() -> void:
		_queued_commands = engine.build_auto_commands("smart")
		_run_round()

	_main_cmd_actions[1] = attack_cb
	_main_cmd_actions[2] = rune_cb
	_main_cmd_actions[3] = unite_cb
	_main_cmd_actions[4] = item_cb
	_main_cmd_actions[5] = defend_cb
	_main_cmd_actions[6] = auto_cb
	_main_cmd_actions["A"] = auto_cb

	var btns: Array[Button] = []
	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	_cmd_list.add_child(row1)
	btns.append(_add_cmd_btn(row1, "[1] Attack", attack_cb))
	btns.append(_add_cmd_btn(row1, "[2] Rune", rune_cb))
	var unite_btn: Button = _add_cmd_btn(row1, "[3] Unite", unite_cb)
	var avail_unites: Array[Dictionary] = engine.get_available_unites()
	if not avail_unites.is_empty():
		unite_btn.text = "[3] Unite (%d)" % avail_unites.size()
		UITheme.style_button(unite_btn, UITheme.BORDER_CRIMSON)
	btns.append(unite_btn)

	var row2: HBoxContainer = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	_cmd_list.add_child(row2)
	btns.append(_add_cmd_btn(row2, "[4] Item", item_cb))
	btns.append(_add_cmd_btn(row2, "[5] Defend", defend_cb))
	var flee_btn: Button = _add_cmd_btn(row2, "Flee", func() -> void:
		_queued_commands.append({"actor_uid": str(ally["uid"]), "type": "flee"})
		_run_round()
	)
	if engine.is_boss_battle:
		flee_btn.disabled = true
	btns.append(flee_btn)

	var row3: HBoxContainer = HBoxContainer.new()
	row3.add_theme_constant_override("separation", 6)
	_cmd_list.add_child(row3)
	var auto_btn: Button = _add_cmd_btn(row3, "[6] Auto [A]", auto_cb)
	auto_btn.tooltip_text = "Run Auto-Battle using active Tactic (%s) [Press 6 or A; T to cycle]" % CombatEngine.get_auto_tactic_label()
	btns.append(auto_btn)
	var repeat_btn: Button = _add_cmd_btn(row3, "↩ Repeat [R]", func() -> void:
		trigger_repeat_last_turn()
	)
	repeat_btn.disabled = _last_round_commands.is_empty()
	if not repeat_btn.disabled:
		UITheme.style_button(repeat_btn, Color(0.46, 0.86, 1.0, 1.0))
	btns.append(repeat_btn)
	btns.append(_add_cmd_btn(row3, "All-Out", func() -> void:
		_queued_commands = engine.build_auto_commands("all_out")
		_run_round()
	))
	if _queued_commands.size() > 0:
		btns.append(_add_cmd_btn(row3, "← Undo", func() -> void: _step_back_to_prev_ally()))

	_active_cmd_buttons = btns
	_focus_first_enabled(btns)


func _find_ally_by_uid(uid: String) -> Dictionary:
	for a in engine.allies:
		if str(a.get("uid", "")) == uid:
			return a
	return {}


func _find_enemy_by_uid(uid: String) -> Dictionary:
	for e in engine.enemies:
		if str(e.get("uid", "")) == uid:
			return e
	return {}


func _pick_living_enemy_uid(ally: Dictionary, preferred_uid: String, check_melee: bool) -> String:
	if preferred_uid != "":
		var pref: Dictionary = _find_enemy_by_uid(preferred_uid)
		if not pref.is_empty() and bool(pref.get("alive", false)):
			if not check_melee or engine.can_target_melee(ally, pref):
				return preferred_uid
	var first_alive_uid: String = ""
	for e in engine.enemies:
		if not bool(e.get("alive", false)):
			continue
		var e_uid: String = str(e.get("uid", ""))
		if first_alive_uid == "":
			first_alive_uid = e_uid
		if not check_melee or engine.can_target_melee(ally, e):
			return e_uid
	return first_alive_uid


func _pick_living_ally_uid(preferred_uid: String, revive_mode: bool) -> String:
	if preferred_uid != "":
		var pref: Dictionary = _find_ally_by_uid(preferred_uid)
		if not pref.is_empty():
			var pref_alive: bool = bool(pref.get("alive", false))
			if (revive_mode and not pref_alive) or (not revive_mode and pref_alive):
				return preferred_uid
	if revive_mode:
		for a in engine.allies:
			if not bool(a.get("alive", false)):
				return str(a.get("uid", ""))
	var lowest_uid: String = ""
	var lowest_ratio: float = 2.0
	for a in engine.allies:
		if not bool(a.get("alive", false)):
			continue
		var ratio: float = float(int(a.get("hp", 0))) / float(maxi(1, int(a.get("max_hp", 1))))
		if ratio < lowest_ratio:
			lowest_ratio = ratio
			lowest_uid = str(a.get("uid", ""))
	return lowest_uid


func _record_last_round_commands(cmds: Array[Dictionary]) -> void:
	if cmds.is_empty():
		return
	if cmds.size() == 1 and str(cmds[0].get("type", "")) == "flee":
		return
	var recorded: Dictionary = {}
	for cmd in cmds:
		var actor_uid: String = str(cmd.get("actor_uid", ""))
		var actor: Dictionary = _find_ally_by_uid(actor_uid)
		if actor.is_empty():
			continue
		var star_id: String = str(actor.get("id", ""))
		if star_id == "":
			continue
		var ctype: String = str(cmd.get("type", "attack"))
		if ctype == "flee":
			continue
		var rune_id: String = ""
		var spell_id: String = ""
		var unite_id: String = ""
		var item_id: String = str(cmd.get("item_id", ""))
		if ctype == "rune":
			var sp_v: Variant = cmd.get("spell", {})
			if typeof(sp_v) == TYPE_DICTIONARY:
				var sp: Dictionary = sp_v
				rune_id = str(sp.get("rune_id", ""))
				spell_id = str(sp.get("id", sp.get("name", "")))
		elif ctype == "unite":
			var u_v: Variant = cmd.get("unite", {})
			if typeof(u_v) == TYPE_DICTIONARY:
				var u: Dictionary = u_v
				unite_id = str(u.get("id", u.get("name", "")))
		recorded[star_id] = {
			"type": ctype,
			"rune_id": rune_id,
			"spell_id": spell_id,
			"unite_id": unite_id,
			"item_id": item_id,
			"target_uid": str(cmd.get("target_uid", "")),
		}
	if not recorded.is_empty():
		_last_round_commands = recorded


func build_repeat_commands() -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	if _last_round_commands.is_empty():
		return cmds
	var avail_unites: Array[Dictionary] = engine.get_available_unites()
	var used_unite_stars: Dictionary = {}
	var reserved_items: Dictionary = {}

	for ally in engine.allies:
		if not bool(ally.get("alive", false)):
			continue
		var actor_uid: String = str(ally.get("uid", ""))
		var star_id: String = str(ally.get("id", ""))
		var prev_v: Variant = _last_round_commands.get(star_id, {})
		var prev: Dictionary = prev_v if typeof(prev_v) == TYPE_DICTIONARY else {}
		var ctype: String = str(prev.get("type", "attack"))
		var prev_tgt: String = str(prev.get("target_uid", ""))

		match ctype:
			"defend":
				cmds.append({"actor_uid": actor_uid, "type": "defend"})
			"attack":
				var tgt_uid: String = _pick_living_enemy_uid(ally, prev_tgt, true)
				cmds.append({"actor_uid": actor_uid, "type": "attack", "target_uid": tgt_uid})
			"rune":
				var wanted_rune: String = str(prev.get("rune_id", ""))
				var wanted_spell: String = str(prev.get("spell_id", ""))
				var found_sp: Dictionary = {}
				for sp in engine.get_available_spells(ally):
					var sp_rune: String = str(sp.get("rune_id", ""))
					var sp_id: String = str(sp.get("id", ""))
					var sp_name: String = str(sp.get("name", ""))
					var rune_ok: bool = wanted_rune == "" or sp_rune == wanted_rune
					var spell_ok: bool = (wanted_spell != "" and (sp_id == wanted_spell or sp_name == wanted_spell))
					if rune_ok and spell_ok:
						found_sp = sp
						break
				if not found_sp.is_empty() and bool(found_sp.get("can_cast", false)):
					var eff: String = str(found_sp.get("effect", ""))
					var tmode: String = str(found_sp.get("target", ""))
					var resolved_uid: String = ""
					if tmode in ["all_allies", "all_enemies", "row_enemy", "all", "self"] or eff in ["heal_all", "damage_all", "buff_all", "full_heal_and_revive_all", "party_damage_shield", "party_magic_barrier"]:
						resolved_uid = ""
					elif tmode == "single_ally" or eff in ["heal", "revive", "revive_and_heal", "heal_and_cleanse", "full_heal_and_regen"]:
						resolved_uid = _pick_living_ally_uid(prev_tgt, eff.contains("revive"))
					else:
						resolved_uid = _pick_living_enemy_uid(ally, prev_tgt, false)
					cmds.append({"actor_uid": actor_uid, "type": "rune", "spell": found_sp, "target_uid": resolved_uid})
				else:
					var fallback_uid: String = _pick_living_enemy_uid(ally, prev_tgt, true)
					cmds.append({"actor_uid": actor_uid, "type": "attack", "target_uid": fallback_uid})
			"unite":
				var wanted_unite: String = str(prev.get("unite_id", ""))
				var found_u: Dictionary = {}
				for u in avail_unites:
					var u_id: String = str(u.get("id", ""))
					var u_name: String = str(u.get("name", ""))
					if wanted_unite != "" and (u_id == wanted_unite or u_name == wanted_unite):
						var reqs_v: Variant = u.get("required_stars", [])
						var conflict: bool = false
						if typeof(reqs_v) == TYPE_ARRAY:
							for req_v in (reqs_v as Array):
								if used_unite_stars.has(str(req_v)):
									conflict = true
									break
						if not conflict:
							found_u = u
							break
				if not found_u.is_empty():
					var reqs_v2: Variant = found_u.get("required_stars", [])
					if typeof(reqs_v2) == TYPE_ARRAY:
						for req_v2 in (reqs_v2 as Array):
							used_unite_stars[str(req_v2)] = true
					var u_mode: String = str(found_u.get("target_mode", found_u.get("target", "single")))
					var u_tgt: String = "" if u_mode in ["all", "all_enemies"] else _pick_living_enemy_uid(ally, prev_tgt, false)
					cmds.append({"actor_uid": actor_uid, "type": "unite", "unite": found_u, "target_uid": u_tgt})
				else:
					var fallback_uid: String = _pick_living_enemy_uid(ally, prev_tgt, true)
					cmds.append({"actor_uid": actor_uid, "type": "attack", "target_uid": fallback_uid})
			"item":
				var iid: String = str(prev.get("item_id", ""))
				var inv_qty: int = int(GameState.inventory.get(iid, 0))
				var used_qty: int = int(reserved_items.get(iid, 0))
				if iid != "" and inv_qty - used_qty > 0:
					reserved_items[iid] = used_qty + 1
					var it_v: Variant = DataRegistry.items.get(iid, {})
					var it: Dictionary = it_v if typeof(it_v) == TYPE_DICTIONARY else {}
					var eff_v: Variant = it.get("effect", {})
					var eff_d: Dictionary = eff_v if typeof(eff_v) == TYPE_DICTIONARY else {}
					var is_revive: bool = bool(it.get("revive", false)) or str(eff_d.get("type", "")).contains("revive")
					var ally_tgt: String = _pick_living_ally_uid(prev_tgt, is_revive)
					if ally_tgt == "":
						ally_tgt = actor_uid
					cmds.append({"actor_uid": actor_uid, "type": "item", "item_id": iid, "target_uid": ally_tgt})
				else:
					var fallback_uid: String = _pick_living_enemy_uid(ally, "", true)
					cmds.append({"actor_uid": actor_uid, "type": "attack", "target_uid": fallback_uid})
			_:
				var fallback_uid: String = _pick_living_enemy_uid(ally, prev_tgt, true)
				cmds.append({"actor_uid": actor_uid, "type": "attack", "target_uid": fallback_uid})
	return cmds


func trigger_repeat_last_turn() -> bool:
	if _busy or _in_end_screen or _last_round_commands.is_empty():
		return false
	var cmds: Array[Dictionary] = build_repeat_commands()
	if cmds.is_empty():
		return false
	_queued_commands = cmds
	_run_round()
	return true


func _add_cmd_btn(parent: Container, text: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(b)
	b.focus_entered.connect(func() -> void:
		if not _suppress_focus_sfx:
			AudioManager.play_sfx("sfx_cursor")
	)
	b.pressed.connect(func() -> void:
		if b.disabled or b.is_queued_for_deletion() or not b.is_inside_tree():
			return
		AudioManager.play_sfx("sfx_confirm")
		cb.call()
	)
	parent.add_child(b)
	return b


func _show_target_picker(ally: Dictionary, action_type: String, payload: Dictionary, back_cb: Callable) -> void:
	_clear_cmd_list()
	_cmd_menu_mode = "target"
	_cmd_title.text = "Select Target for %s" % str(ally["name"])
	_back_action = back_cb

	var btns: Array[Button] = []
	var effect_str: String = str(payload.get("effect", ""))
	var target_mode_str: String = str(payload.get("target", ""))
	var allows_dead: bool = effect_str.contains("revive") or bool(payload.get("revive", false))
	var is_ally_target: bool = false
	if action_type == "item":
		is_ally_target = not (target_mode_str in ["single_enemy", "row_enemy", "all_enemies"] or effect_str == "spell_damage")
	elif action_type == "rune":
		is_ally_target = (target_mode_str == "single_ally" or effect_str in ["heal", "revive", "revive_and_heal", "heal_and_cleanse", "full_heal_and_regen"])
	if is_ally_target:
		_hide_enemy_intel()
	var pool: Array[Dictionary] = engine.allies if is_ally_target else engine.enemies
	var valid_count: int = 0
	var first_enemy_target: Dictionary = {}
	for t in pool:
		if not bool(t["alive"]) and not allows_dead:
			continue
		if action_type == "attack" and not engine.can_target_melee(ally, t):
			continue
		valid_count += 1
		var tgt_dict: Dictionary = t
		var tgt_uid: String = str(t["uid"])
		var row_tag: String = str(t["row"]).left(1).to_upper()
		var ko_suffix: String = " [KO]" if not bool(t["alive"]) else ""
		var btn_label: String = "[%s] %s%s  (HP %d/%d)" % [row_tag, str(t["name"]), ko_suffix, int(t["hp"]), int(t["max_hp"])]
		var is_weak_match: bool = false
		if not is_ally_target:
			if first_enemy_target.is_empty():
				first_enemy_target = tgt_dict
			var weak_text: String = _format_weaknesses(t)
			if weak_text != "":
				btn_label += "  •  %s" % weak_text
			if action_type == "rune" or (action_type == "item" and effect_str == "spell_damage"):
				var spell_elem: String = str(payload.get("element", "")).to_lower()
				var scout_t: Dictionary = engine.get_enemy_scout_summary(t)
				var raw_w: Variant = scout_t.get("weaknesses", [])
				if spell_elem != "" and typeof(raw_w) == TYPE_ARRAY:
					var w_arr: Array = raw_w
					if w_arr.has(spell_elem):
						is_weak_match = true
		var tgt_btn: Button = _add_cmd_btn(_cmd_list, btn_label, func() -> void:
			_hide_enemy_intel()
			var cmd: Dictionary = {"actor_uid": str(ally["uid"]), "type": action_type, "target_uid": tgt_uid}
			if action_type == "rune":
				cmd["spell"] = payload
			elif action_type == "unite":
				cmd["unite"] = payload
			elif action_type == "item":
				cmd["item_id"] = str(payload.get("id", ""))
			_queued_commands.append(cmd)
			_selected_ally_idx += 1
			_advance_to_next_ally()
		)
		if not is_ally_target:
			tgt_btn.focus_entered.connect(func() -> void: show_enemy_intel(tgt_dict))
			tgt_btn.mouse_entered.connect(func() -> void: show_enemy_intel(tgt_dict))
		if is_weak_match:
			UITheme.style_button(tgt_btn, Color(1.0, 0.78, 0.32, 1.0))
		btns.append(tgt_btn)
	if valid_count == 0:
		_hide_enemy_intel()
		_cmd_list.add_child(UITheme.make_label("No targets in melee range from Back Row (use Rune or Defend).", 13, UITheme.TEXT_MUTED))
	elif not is_ally_target and not first_enemy_target.is_empty():
		show_enemy_intel(first_enemy_target)
	btns.append(_add_cmd_btn(_cmd_list, "← Back (Esc)", back_cb))
	_active_cmd_buttons = btns
	_focus_first_enabled(btns)


func _configure_picker_button(b: Button, tooltip: String) -> void:
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.tooltip_text = tooltip
	b.add_theme_font_size_override("font_size", 13)
	b.custom_minimum_size.y = 32
	for st_name: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBox = b.get_theme_stylebox(st_name)
		if sb is StyleBoxFlat:
			var compact_sb: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			compact_sb.content_margin_top = 4
			compact_sb.content_margin_bottom = 4
			compact_sb.content_margin_left = 10
			compact_sb.content_margin_right = 10
			b.add_theme_stylebox_override(st_name, compact_sb)


func _get_equipped_passive_rune_names(ally: Dictionary) -> Array[String]:
	var seen: Dictionary = {}
	var names: Array[String] = []
	var candidate_ids: Array[String] = []

	var actor_runes_v: Variant = ally.get("runes", [])
	if typeof(actor_runes_v) == TYPE_ARRAY:
		for rid_v in (actor_runes_v as Array):
			var rid: String = str(rid_v).strip_edges()
			if rid != "":
				candidate_ids.append(rid)
	elif typeof(actor_runes_v) == TYPE_DICTIONARY:
		for rid_v in (actor_runes_v as Dictionary).values():
			var rid: String = str(rid_v).strip_edges()
			if rid != "":
				candidate_ids.append(rid)

	var sid: String = str(ally.get("id", "")).strip_edges()
	if sid != "" and GameState.roster_state.has(sid):
		var st_v: Variant = GameState.roster_state.get(sid, {})
		if typeof(st_v) == TYPE_DICTIONARY:
			var rmap_v: Variant = (st_v as Dictionary).get("runes", {})
			if typeof(rmap_v) == TYPE_DICTIONARY:
				for rid_v in (rmap_v as Dictionary).values():
					var rid: String = str(rid_v).strip_edges()
					if rid != "":
						candidate_ids.append(rid)
			elif typeof(rmap_v) == TYPE_ARRAY:
				for rid_v in (rmap_v as Array):
					var rid: String = str(rid_v).strip_edges()
					if rid != "":
						candidate_ids.append(rid)

	for rid in candidate_ids:
		if seen.has(rid):
			continue
		seen[rid] = true
		var r_v: Variant = DataRegistry.runes.get(rid, {})
		if typeof(r_v) == TYPE_DICTIONARY and not (r_v as Dictionary).is_empty():
			var r_dict: Dictionary = r_v as Dictionary
			var r_spells_v: Variant = r_dict.get("spells", [])
			if typeof(r_spells_v) == TYPE_ARRAY and not (r_spells_v as Array).is_empty():
				continue
			var r_name: String = str(r_dict.get("name", rid)).strip_edges()
			names.append(r_name if r_name != "" else rid)
		else:
			names.append(rid)
	return names


func _show_rune_picker(ally: Dictionary) -> void:
	_hide_enemy_intel()
	_clear_cmd_list()
	_cmd_menu_mode = "rune"
	_cmd_title.text = "%s — Rune Spells" % str(ally["name"])
	var back_cb: Callable = func() -> void: _show_main_commands(ally)
	_back_action = back_cb

	var btns: Array[Button] = []
	var spells: Array[Dictionary] = engine.get_available_spells(ally)
	if spells.is_empty():
		var passive_names: Array[String] = _get_equipped_passive_rune_names(ally)
		if not passive_names.is_empty():
			var passive_lbl: Label = UITheme.make_label(
				"Passive Rune(s) active: %s (auto-active in battle)" % ", ".join(passive_names),
				14,
				UITheme.TEXT_GOLD
			)
			passive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_cmd_list.add_child(passive_lbl)
		else:
			_cmd_list.add_child(UITheme.make_label("No Runes inscribed on %s." % str(ally["name"]), 14, UITheme.TEXT_MUTED))
	for sp in spells:
		var sp_copy: Dictionary = sp
		var eff: String = str(sp_copy.get("effect", ""))
		var tmode: String = str(sp_copy.get("target", ""))
		var sp_desc: String = str(sp.get("description", sp.get("desc", ""))).strip_edges()
		var sp_label: String = "[T%d (%d)] %s — %s" % [int(sp["tier"]), int(sp["charges_left"]), str(sp["name"]), sp_desc] if sp_desc != "" else "[T%d (%d)] %s" % [int(sp["tier"]), int(sp["charges_left"]), str(sp["name"])]
		var b: Button = _add_cmd_btn(_cmd_list, sp_label, func() -> void:
			if tmode in ["all_allies", "all_enemies", "row_enemy", "all", "self"] or eff in ["heal_all", "damage_all", "buff_all", "full_heal_and_revive_all", "party_damage_shield", "party_magic_barrier"]:
				_queued_commands.append({"actor_uid": str(ally["uid"]), "type": "rune", "spell": sp_copy, "target_uid": ""})
				_selected_ally_idx += 1
				_advance_to_next_ally()
			else:
				_show_target_picker(ally, "rune", sp_copy, func() -> void: _show_rune_picker(ally))
		)
		_configure_picker_button(b, sp_desc)
		b.disabled = not bool(sp["can_cast"])
		btns.append(b)
	btns.append(_add_cmd_btn(_cmd_list, "← Back (Esc)", back_cb))
	_active_cmd_buttons = btns
	_focus_first_enabled(btns)


func _show_unite_picker(ally: Dictionary) -> void:
	_hide_enemy_intel()
	_clear_cmd_list()
	_cmd_menu_mode = "unite"
	_cmd_title.text = "Available Unite Attacks"
	var back_cb: Callable = func() -> void: _show_main_commands(ally)
	_back_action = back_cb

	var btns: Array[Button] = []
	var unites: Array[Dictionary] = engine.get_available_unites()
	if unites.is_empty():
		_cmd_list.add_child(UITheme.make_label("No Unite Attacks available with current active party.", 14, UITheme.TEXT_MUTED))
	for u in unites:
		var u_copy: Dictionary = u
		var mult: float = float(u.get("damage_multiplier", u.get("multiplier", 1.8)))
		var tmode: String = str(u.get("target_mode", "single"))
		var u_desc: String = str(u.get("description", u.get("desc", ""))).strip_edges()
		var unbalances: bool = bool(u.get("unbalances_users", u.get("unbalances_caster", false)))
		var u_meta: String = "x%.2f, %s, Unbal." % [mult, tmode.capitalize()] if unbalances else "x%.2f, %s" % [mult, tmode.capitalize()]
		var u_label: String = "★ %s (%s) — %s" % [str(u["name"]), u_meta, u_desc] if u_desc != "" else "★ %s (%s)" % [str(u["name"]), u_meta]
		var u_tip: String = "%s (%s) — %s" % [str(u["name"]), u_meta, u_desc] if u_desc != "" else "%s (%s)" % [str(u["name"]), u_meta]
		var b: Button = _add_cmd_btn(_cmd_list, u_label, func() -> void:
			if tmode == "all":
				_queued_commands.append({"actor_uid": str(ally["uid"]), "type": "unite", "unite": u_copy, "target_uid": ""})
				_selected_ally_idx += 1
				_advance_to_next_ally()
			else:
				_show_target_picker(ally, "unite", u_copy, func() -> void: _show_unite_picker(ally))
		)
		UITheme.style_button(b, UITheme.BORDER_CRIMSON)
		_configure_picker_button(b, u_tip)
		btns.append(b)
	btns.append(_add_cmd_btn(_cmd_list, "← Back (Esc)", back_cb))
	_active_cmd_buttons = btns
	_focus_first_enabled(btns)


static func _format_item_effect_summary(eff_d: Dictionary) -> String:
	var eff_type: String = str(eff_d.get("type", ""))
	var eff_target: String = str(eff_d.get("target", "single_ally"))
	var ally_scope: String = "All" if eff_target in ["all_allies", "party"] else "Ally"
	match eff_type:
		"heal_hp":
			return "+%d HP (%s)" % [int(eff_d.get("amount", 0)), ally_scope]
		"full_heal_and_cleanse":
			return "Full HP & Cure All (%s)" % ally_scope
		"restore_mp_tier":
			return "+%d Rune MP (%s)" % [int(eff_d.get("amount", 1)), ally_scope]
		"cure_status":
			var st_raw: Variant = eff_d.get("statuses", [])
			var st_parts: Array[String] = []
			if typeof(st_raw) == TYPE_ARRAY:
				for sv in (st_raw as Array):
					st_parts.append(str(sv).capitalize())
			var st_txt: String = "/".join(st_parts) if not st_parts.is_empty() else "Ailment"
			var extra_heal: int = int(eff_d.get("heal", 0))
			var heal_txt: String = ", +%d HP" % extra_heal if extra_heal > 0 else ""
			return "Cure %s%s (%s)" % [st_txt, heal_txt, ally_scope]
		"cure_all_status":
			return "Cure All Ailments (%s)" % ally_scope
		"revive":
			var pct: int = int(round(float(eff_d.get("hp_pct", 0.5)) * 100.0))
			return "Revive %d%% HP (KO Ally)" % pct
		"revive_all":
			var pct_all: int = int(round(float(eff_d.get("hp_pct", 0.5)) * 100.0))
			return "Revive All %d%% HP (Party)" % pct_all
		"spell_damage":
			var elem: String = str(eff_d.get("element", "Arcane")).capitalize()
			var pwr: int = int(eff_d.get("power", 0))
			var foe_scope: String = "Row" if eff_target == "row_enemy" else ("All" if eff_target == "all_enemies" else "Foe")
			var status_name: String = str(eff_d.get("status", "")).strip_edges()
			var status_txt: String = ", %s" % status_name.capitalize() if status_name != "" else ""
			return "%s %d (%s%s)" % [elem, pwr, foe_scope, status_txt]
		"magic_barrier":
			var hits: int = int(eff_d.get("shield_hits", 1))
			return "%d-Hit Magic Barrier (%s)" % [hits, ally_scope]
		"flee_battle":
			return "Flee Battle"
		_:
			return ""


func _show_item_picker(ally: Dictionary) -> void:
	_hide_enemy_intel()
	_clear_cmd_list()
	_cmd_menu_mode = "item"
	_cmd_title.text = "Use Item from Convoy"
	var back_cb: Callable = func() -> void: _show_main_commands(ally)
	_back_action = back_cb

	var btns: Array[Button] = []
	var item_count: int = 0
	for iid_var in GameState.inventory.keys():
		var iid: String = str(iid_var)
		var it: Dictionary = DataRegistry.items.get(iid, {})
		if str(it.get("category", "")) != "consumable":
			continue
		if not bool(it.get("usable_in_battle", true)):
			continue
		var qty: int = int(GameState.inventory[iid])
		if qty <= 0:
			continue
		item_count += 1
		var it_name: String = str(it.get("name", iid))
		var it_desc: String = str(it.get("description", it.get("desc", ""))).strip_edges()
		var eff_raw: Variant = it.get("effect", {})
		var eff_d: Dictionary = eff_raw as Dictionary if typeof(eff_raw) == TYPE_DICTIONARY else {}
		var eff_type: String = str(eff_d.get("type", ""))
		var eff_target: String = str(eff_d.get("target", "single_ally"))
		var mech_summary: String = _format_item_effect_summary(eff_d)
		var lead_txt: String = mech_summary if mech_summary != "" else it_desc
		var it_label: String = "%s x%d — %s" % [it_name, qty, lead_txt] if lead_txt != "" else "%s x%d" % [it_name, qty]
		var it_tip: String = "%s x%d — %s\n%s" % [it_name, qty, mech_summary, it_desc] if (mech_summary != "" and it_desc != "") else (it_desc if it_desc != "" else it_label)
		var is_revive_it: bool = bool(it.get("revive", false)) or eff_type.contains("revive")
		var is_auto_target_it: bool = (
			eff_target in ["all_allies", "all_enemies", "party", "self"]
			or eff_type in ["revive_all", "flee_battle", "magic_barrier"]
		)
		var item_payload: Dictionary = {
			"id": iid,
			"effect": eff_type,
			"target": eff_target,
			"element": str(eff_d.get("element", "")),
			"revive": is_revive_it,
		}
		var it_btn: Button = _add_cmd_btn(_cmd_list, it_label, func() -> void:
			if is_auto_target_it:
				var auto_tuid: String = str(ally["uid"]) if eff_target == "self" else ""
				_queued_commands.append({"actor_uid": str(ally["uid"]), "type": "item", "item_id": iid, "target_uid": auto_tuid})
				_selected_ally_idx += 1
				_advance_to_next_ally()
			else:
				_show_target_picker(ally, "item", item_payload, func() -> void: _show_item_picker(ally))
		)
		_configure_picker_button(it_btn, it_tip)
		btns.append(it_btn)
	if item_count == 0:
		_cmd_list.add_child(UITheme.make_label("No consumable items in Convoy.", 14, UITheme.TEXT_MUTED))
	btns.append(_add_cmd_btn(_cmd_list, "← Back (Esc)", back_cb))
	_active_cmd_buttons = btns
	_focus_first_enabled(btns)


func _run_round() -> void:
	if _busy:
		return
	_busy = true
	_cmd_menu_mode = "none"
	_hide_enemy_intel()
	_back_action = Callable()
	_highlight_active_ally()
	_refresh_party_hud()
	_clear_cmd_list()
	_cmd_title.text = "Resolving Round %d..." % (engine.turn_number + 1)

	_record_last_round_commands(_queued_commands)

	# Snapshot pre-round HP so animations decrement live over existing sprites
	for a in engine.allies:
		_visual_hp[str(a["uid"])] = int(a["hp"])
	for e in engine.enemies:
		_visual_hp[str(e["uid"])] = int(e["hp"])
	_popup_offsets.clear()

	var events: Array[Dictionary] = engine.execute_round(_queued_commands)
	await _play_round_events(events)

	_refresh_sprites()
	_refresh_party_hud()
	_refresh_turn_order()
	_busy = false

	var outcome: String = engine.get_battle_outcome()
	if outcome == "ongoing":
		_begin_command_phase()
	elif outcome == "victory":
		_in_end_screen = true
		var rewards: Dictionary = engine.apply_rewards_and_sync_state()
		AudioManager.play_bgm("bgm_victory", 0.2)
		if _on_victory_flag != "":
			GameState.set_flag(_on_victory_flag, true)
		if _on_victory_chapter_advance:
			QuestGraphEngine.complete_current_chapter()
		var lv_ups: Array = rewards.get("level_ups", [])
		if lv_ups.size() > 0:
			AudioManager.play_sfx("sfx_level_up")
		_show_victory_summary(rewards, func() -> void: SceneRouter.goto_map(_return_map, "return"))
	elif outcome == "fled":
		_in_end_screen = true
		AudioManager.play_sfx("sfx_flee")
		engine.apply_rewards_and_sync_state()
		SceneRouter.goto_map(_return_map, "return")
	else:
		_in_end_screen = true
		AudioManager.play_bgm("bgm_gameover", 0.2)
		if engine.is_boss_battle or _trigger_scene_id != "":
			_show_boss_defeat_panel()
		else:
			_show_end_panel("DEFEAT", "Your banner has fallen. Regroup at the last safe haven.", func() -> void:
				GameState.heal_party_full()
				SceneRouter.goto_map(_return_map, "return")
			)


func _play_round_events(events: Array[Dictionary]) -> void:
	var recent_lines: Array[String] = []
	for ev in events:
		if not is_inside_tree():
			return
		var ev_type: String = str(ev.get("type", ""))
		var txt: String = str(ev.get("text", ""))
		if txt != "":
			recent_lines.append(_format_log_line(ev_type, txt))
			var start_idx: int = maxi(0, recent_lines.size() - 3)
			_log_lbl.text = "\n".join(recent_lines.slice(start_idx))

		var actor_node: Dictionary = _find_node_by_uid_or_name(str(ev.get("actor_uid", "")), str(ev.get("actor", "")))
		var target_node: Dictionary = _find_node_by_uid_or_name(str(ev.get("target_uid", "")), str(ev.get("target", "")))
		var amount: int = int(ev.get("amount", 0))

		match ev_type:
			"unite_banner":
				AudioManager.play_sfx("sfx_unite_activate")
				_shake_arena(9.5, 0.26)
				_trigger_unite_proclamation_banner(ev)
				await _play_unite_cutin(ev)
			"boss_phase":
				AudioManager.play_sfx("sfx_war_horn")
				_shake_arena(11.0, 0.36)
				var bp_actor: String = str(ev.get("actor", "Boss"))
				var bp_phase: int = int(ev.get("phase", 2))
				var bp_name: String = str(ev.get("phase_name", "Phase %d" % bp_phase)).strip_edges()
				if bp_name == "":
					bp_name = "Phase %d" % bp_phase
				var bp_dlg: String = str(ev.get("phase_dialogue", txt)).strip_edges()
				_show_battle_banner("✦ %s — %s ✦" % [bp_actor.to_upper(), bp_name.to_upper()], bp_dlg, Color(1.0, 0.36, 0.16, 1.0))
				await _play_boss_phase_cutin(bp_actor, bp_dlg, bp_name)
			"boss_telegraph":
				AudioManager.play_sfx("sfx_war_horn")
				_shake_arena(6.5, 0.24)
				_spawn_floating_popup(actor_node, "CHARGING!", Color(1.0, 0.56, 0.18, 1.0), 24, true)
				_refresh_telegraph_banner()
				await _wait_replay(0.32)
			"boss_ultimate_banner":
				_kill_telegraph_tweens()
				if _telegraph_banner != null:
					_telegraph_banner.visible = false
				AudioManager.play_sfx("sfx_war_horn")
				_shake_arena(14.5, 0.38)
				_animate_lunge(actor_node)
				if _spell_vfx_layer != null:
					var ult_elem: String = _infer_ultimate_element(str(ev.get("skill_name", "")), str(ev.get("actor", "")))
					if not actor_node.is_empty():
						_spell_vfx_layer.spawn_spell_vfx(_get_node_center(actor_node), ult_elem, 1.25, _speed_scale())
					_spell_vfx_layer.spawn_spell_vfx(Vector2(870.0, 355.0), ult_elem, 1.70, _speed_scale())
				await _play_boss_phase_cutin(str(ev.get("actor", "Boss")), txt)
			"boss_ultimate_hit":
				var was_guarded: bool = bool(ev.get("guarded", false))
				if was_guarded:
					AudioManager.play_sfx("sfx_block_clang")
					_animate_hit_recoil(target_node, Color(0.75, 1.85, 2.2, 1.0), Color(0.55, 1.0, 1.35, 1.0))
					_spawn_floating_popup(target_node, "GUARDED! -%d" % amount, Color(0.48, 0.96, 1.0, 1.0), 22, false)
				else:
					AudioManager.play_sfx("sfx_heavy_strike")
					_animate_hit_recoil(target_node, Color(2.5, 0.9, 0.5, 1.0), Color(1.9, 0.25, 0.20, 1.0))
					_shake_arena(10.0, 0.24)
					_spawn_floating_popup(target_node, "-%d!" % amount, Color(1.0, 0.36, 0.22, 1.0), 27, true)
				_apply_visual_hp_delta(target_node, -amount)
				if amount > 0:
					_check_low_hp_bark(target_node, recent_lines)
				await _wait_replay(0.18)
			"crit":
				var crit_style: Dictionary = _resolve_damage_popup_style(ev, Color(1.0, 0.64, 0.20, 1.0), 28)
				AudioManager.play_sfx("sfx_crit_hit")
				_animate_lunge(actor_node)
				if _spell_vfx_layer != null and not target_node.is_empty():
					var crit_weapon: String = _resolve_attacker_weapon_type(ev, actor_node)
					var crit_from_right: bool = str(actor_node.get("side", "ally")) == "ally" if not actor_node.is_empty() else (str(target_node.get("side", "enemy")) == "enemy")
					var crit_origin: Vector2 = _get_node_center(actor_node) if not actor_node.is_empty() else Vector2.ZERO
					_spell_vfx_layer.spawn_weapon_vfx(_get_node_center(target_node), crit_weapon, true, crit_from_right, crit_origin, _speed_scale())
				_animate_hit_recoil(target_node, Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.50, 0.22, 1.0))
				_shake_arena(13.0 if str(crit_style.get("kind", "")) == "weak_crit" else 12.0, 0.28)
				_spawn_floating_popup(target_node, str(crit_style["text"]), crit_style["color"] as Color, int(crit_style["font_size"]), bool(crit_style["is_big"]), crit_style)
				_apply_visual_hp_delta(target_node, -amount)
				if amount > 0:
					_check_low_hp_bark(target_node, recent_lines)
				await _wait_replay(0.26)
			"attack":
				var dmg_col: Color = Color(1.0, 0.38, 0.34, 1.0) if str(target_node.get("side", "")) == "ally" else Color(1.0, 0.96, 0.92, 1.0)
				var atk_style: Dictionary = _resolve_damage_popup_style(ev, dmg_col, 23)
				var atk_kind: String = str(atk_style.get("kind", "normal"))
				var atk_is_crit: bool = atk_kind in ["crit", "weak_crit"]
				AudioManager.play_sfx("sfx_crit_hit" if atk_is_crit else "sfx_sword_slash")
				_animate_lunge(actor_node)
				if _spell_vfx_layer != null and not target_node.is_empty():
					var atk_weapon: String = _resolve_attacker_weapon_type(ev, actor_node)
					var atk_from_right: bool = str(actor_node.get("side", "ally")) == "ally" if not actor_node.is_empty() else (str(target_node.get("side", "enemy")) == "enemy")
					var atk_origin: Vector2 = _get_node_center(actor_node) if not actor_node.is_empty() else Vector2.ZERO
					_spell_vfx_layer.spawn_weapon_vfx(_get_node_center(target_node), atk_weapon, atk_is_crit, atk_from_right, atk_origin, _speed_scale())
				if atk_is_crit:
					_animate_hit_recoil(target_node, Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.50, 0.22, 1.0))
					_shake_arena(12.0, 0.28)
				elif atk_kind == "weak":
					_animate_hit_recoil(target_node, Color(2.6, 2.2, 0.95, 1.0), Color(1.75, 1.25, 0.35, 1.0))
					_shake_arena(8.5, 0.22)
				elif atk_kind == "resist":
					_animate_hit_recoil(target_node, Color(1.32, 1.38, 1.52, 1.0), Color(0.85, 0.90, 1.0, 1.0), 0.45)
				else:
					_animate_hit_recoil(target_node, Color(2.2, 2.2, 2.2, 1.0), Color(1.6, 0.35, 0.35, 1.0))
					var is_heavy: bool = not target_node.is_empty() and float(amount) >= float(maxi(1, int(target_node.get("max_hp", 100)))) * 0.22
					if is_heavy:
						_shake_arena(6.5, 0.20)
				_spawn_floating_popup(target_node, str(atk_style["text"]), atk_style["color"] as Color, int(atk_style["font_size"]), bool(atk_style["is_big"]), atk_style)
				_apply_visual_hp_delta(target_node, -amount)
				if amount > 0:
					_check_low_hp_bark(target_node, recent_lines)
				await _wait_replay(0.24 if atk_is_crit else 0.20)
			"magic":
				var elem: String = str(ev.get("element", "neutral"))
				var elem_col: Color = _get_element_accent_color(elem)
				var mag_style: Dictionary = _resolve_damage_popup_style(ev, elem_col.lightened(0.22), 24)
				var mag_kind: String = str(mag_style.get("kind", "normal"))
				_play_magic_sfx(elem)
				_animate_lunge(actor_node)
				if _spell_vfx_layer != null and not target_node.is_empty():
					var vfx_sc: float = 1.22 if mag_kind == "weak_crit" else (1.16 if mag_kind == "weak" else (0.82 if mag_kind == "resist" else 1.0))
					_spell_vfx_layer.spawn_spell_vfx(_get_node_center(target_node), elem, vfx_sc, _speed_scale())
				if mag_kind in ["crit", "weak_crit"]:
					_animate_hit_recoil(target_node, Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.55, 0.25, 1.0))
					_shake_arena(12.5, 0.28)
				elif mag_kind == "weak":
					_animate_hit_recoil(target_node, Color(2.6, 2.2, 0.95, 1.0), elem_col * 1.45)
					_shake_arena(9.5, 0.24)
				elif mag_kind == "resist":
					_animate_hit_recoil(target_node, Color(1.32, 1.38, 1.52, 1.0), Color(0.84, 0.90, 1.0, 1.0), 0.45)
				else:
					_animate_hit_recoil(target_node, elem_col * 1.9, elem_col)
					_shake_arena(7.5, 0.22)
				_spawn_floating_popup(target_node, str(mag_style["text"]), mag_style["color"] as Color, int(mag_style["font_size"]), bool(mag_style["is_big"]), mag_style)
				_apply_visual_hp_delta(target_node, -amount)
				if amount > 0:
					_check_low_hp_bark(target_node, recent_lines)
				await _wait_replay(0.26 if mag_kind in ["weak", "crit", "weak_crit"] else (0.18 if mag_kind == "resist" else 0.22))
			"unite_hit":
				var unite_style: Dictionary = _resolve_damage_popup_style(ev, Color(1.0, 0.78, 0.26, 1.0), 27, "-%d!" % amount)
				var unite_kind: String = str(unite_style.get("kind", "normal"))
				AudioManager.play_sfx("sfx_heavy_strike")
				if unite_kind in ["crit", "weak_crit"]:
					_animate_hit_recoil(target_node, Color(2.9, 2.9, 2.9, 1.0), Color(1.9, 0.45, 0.24, 1.0))
				else:
					_animate_hit_recoil(target_node, Color(2.5, 2.0, 0.9, 1.0), Color(1.8, 0.28, 0.28, 1.0))
				_shake_arena(12.5 if unite_kind in ["weak", "crit", "weak_crit"] else 11.5, 0.26)
				_spawn_floating_popup(target_node, str(unite_style["text"]), unite_style["color"] as Color, int(unite_style["font_size"]), bool(unite_style["is_big"]), unite_style)
				_apply_visual_hp_delta(target_node, -amount)
				if amount > 0:
					_check_low_hp_bark(target_node, recent_lines)
				await _wait_replay(0.18)
			"heal":
				var heal_res: String = str(ev.get("resource", "")).strip_edges().to_lower()
				var mp_amt: int = int(ev.get("mp_amount", 0))
				AudioManager.play_sfx("sfx_magic_heal")
				if heal_res == "mp" or (mp_amt > 0 and amount <= 0):
					var mp_val: int = mp_amt if mp_amt > 0 else amount
					_animate_heal_flash(target_node, Color(0.50, 1.45, 2.1, 1.0))
					if mp_val > 0:
						_spawn_floating_popup(target_node, "+%d MP" % mp_val, Color(0.38, 0.80, 1.0, 1.0), 22, false, {
							"outline_color": Color(0.04, 0.14, 0.28, 0.98),
							"gentle_float": true,
						})
				else:
					_animate_heal_flash(target_node, Color(0.55, 1.9, 0.75, 1.0))
					if amount > 0:
						_spawn_floating_popup(target_node, "+%d HP" % amount, Color(0.30, 0.96, 0.52, 1.0), 23, false, {
							"outline_color": Color(0.03, 0.20, 0.08, 0.98),
							"gentle_float": true,
						})
						_apply_visual_hp_delta(target_node, amount)
					if mp_amt > 0:
						_spawn_floating_popup(target_node, "+%d MP" % mp_amt, Color(0.38, 0.80, 1.0, 1.0), 22, false, {
							"outline_color": Color(0.04, 0.14, 0.28, 0.98),
							"gentle_float": true,
						})
				await _wait_replay(0.18)
			"mp_restore", "mp_heal", "restore_mp":
				var mp_restore_amt: int = int(ev.get("mp_amount", amount))
				AudioManager.play_sfx("sfx_magic_heal")
				_animate_heal_flash(target_node, Color(0.50, 1.45, 2.1, 1.0))
				if mp_restore_amt > 0:
					_spawn_floating_popup(target_node, "+%d MP" % mp_restore_amt, Color(0.38, 0.80, 1.0, 1.0), 22, false, {
						"outline_color": Color(0.04, 0.14, 0.28, 0.98),
						"gentle_float": true,
					})
				await _wait_replay(0.18)
			"miss":
				AudioManager.play_sfx("sfx_miss_whoosh")
				_animate_lunge(actor_node)
				_spawn_floating_popup(target_node, "MISS", Color(0.74, 0.74, 0.78, 0.95), 19, false)
				await _wait_replay(0.16)
			"dot":
				_animate_hit_recoil(target_node, Color(1.4, 0.6, 1.8, 1.0), Color(1.1, 0.4, 1.4, 1.0))
				_spawn_floating_popup(target_node, "-%d" % amount, Color(0.84, 0.44, 0.96, 1.0), 20, false)
				_apply_visual_hp_delta(target_node, -amount)
				if amount > 0:
					_check_low_hp_bark(target_node, recent_lines)
				await _wait_replay(0.14)
			"defend":
				AudioManager.play_sfx("sfx_block_clang")
				_spawn_floating_popup(actor_node, "GUARD", Color(0.95, 0.85, 0.46, 1.0), 18, false)
				await _wait_replay(0.12)
			"buff":
				AudioManager.play_sfx("sfx_buff_up")
				_animate_heal_flash(target_node)
				_spawn_floating_popup(target_node, "BUFF!", Color(0.98, 0.88, 0.44, 1.0), 19, false)
				await _wait_replay(0.12)
			"flee_ok":
				AudioManager.play_sfx("sfx_flee")
				await _wait_replay(0.25)
			_:
				await _wait_replay(0.10)

	await _wait_replay(0.28)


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
	var strip_y: float = _get_unite_strip_y(vp.y)
	_unite_strip.size = Vector2(vp.x, 188.0)
	_unite_overlay.modulate.a = 1.0
	_unite_overlay.visible = true
	_unite_strip.position = Vector2(0.0, strip_y)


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
	var strip_y: float = _get_unite_strip_y(vp.y)
	_unite_strip.size = Vector2(vp_w, 188.0)
	_unite_overlay.visible = true
	_unite_overlay.modulate.a = 1.0
	_unite_strip.position = Vector2(-vp_w, strip_y)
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

	_shake_arena(8.5, 0.22)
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


func _play_boss_phase_cutin(actor_name: String, taunt_text: String, phase_name: String = "") -> void:
	if _headless or not is_inside_tree():
		return
	var clean_pn: String = phase_name.strip_edges()
	if clean_pn != "":
		_boss_actor_lbl.text = "▲  %s — %s  ▲" % [actor_name.to_upper(), clean_pn.to_upper()]
	else:
		_boss_actor_lbl.text = "▲  %s — PHASE SHIFT  ▲" % actor_name.to_upper()
	_boss_text_lbl.text = taunt_text
	_boss_overlay.visible = true
	_boss_overlay.modulate.a = 0.0
	_boss_panel.scale = Vector2(0.92, 0.92)
	_boss_panel.pivot_offset = _boss_panel.size * 0.5

	var tw_in: Tween = _track_replay_tween(create_tween())
	tw_in.set_parallel(true)
	tw_in.tween_property(_boss_overlay, "modulate:a", 1.0, _t(0.20))
	tw_in.tween_property(_boss_panel, "scale", Vector2(1.0, 1.0), _t(0.24)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	if not is_inside_tree():
		return

	await _wait_replay(1.15)
	if not is_inside_tree():
		return

	var tw_out: Tween = _track_replay_tween(create_tween())
	tw_out.tween_property(_boss_overlay, "modulate:a", 0.0, _t(0.22))
	await tw_out.finished
	if _boss_overlay != null and is_instance_valid(_boss_overlay):
		_boss_overlay.visible = false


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
			"font_size": maxi(default_size, 29),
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
			"font_size": maxi(default_size, 28),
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
			"font_size": maxi(default_size, 27),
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
			"font_size": mini(default_size, 21),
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


func _spawn_floating_popup(node_info: Dictionary, text: String, col: Color, font_size: int, is_big: bool, style_opts: Dictionary = {}) -> void:
	if _headless or node_info.is_empty() or _fx_layer == null or not is_instance_valid(_fx_layer):
		return
	var box: Control = node_info.get("box", null)
	if box == null or not is_instance_valid(box):
		return

	var uid: String = str(node_info.get("id", "")) + "_" + str(node_info.get("side", ""))
	var stagger: int = int(_popup_offsets.get(uid, 0))
	_popup_offsets[uid] = (stagger + 1) % 3
	var x_jitter: float = float((stagger - 1) * 24)
	var y_jitter: float = float(stagger * -14)

	var outline_sz: int = int(style_opts.get("outline_size", 6 if is_big else 5))
	var lbl: Label = _make_outlined_label(text, font_size, col, outline_sz)
	if style_opts.has("outline_color"):
		lbl.add_theme_color_override("font_outline_color", style_opts["outline_color"] as Color)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	lbl.size = Vector2(260.0, 44.0)
	var start_x: float = clampf(box.position.x + box.size.x * 0.5 - 130.0 + x_jitter, 8.0, 1012.0)
	var start_pos: Vector2 = Vector2(start_x, box.position.y - 12.0 + y_jitter)
	lbl.position = start_pos
	lbl.pivot_offset = Vector2(130.0, 22.0)
	_fx_layer.add_child(lbl)
	_active_popups.append(lbl)

	var punch_scale: float = float(style_opts.get("punch_scale", 1.20 if is_big else 1.0))
	var rest_scale: float = float(style_opts.get("rest_scale", 1.0))
	var do_micro_shake: bool = bool(style_opts.get("micro_shake", false))
	var gentle_float: bool = bool(style_opts.get("gentle_float", false))
	var float_dist: float = float(style_opts.get("float_dist", 64.0 if is_big else (52.0 if gentle_float else 48.0)))
	var float_dur: float = 0.90 if gentle_float else 0.85
	var fade_delay: float = 0.54 if gentle_float else 0.50
	var fade_dur: float = 0.36 if gentle_float else 0.35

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


func _animate_lunge(node_info: Dictionary) -> void:
	if _headless or node_info.is_empty():
		return
	var box: Control = node_info.get("box", null)
	if box == null or not is_instance_valid(box):
		return
	var base_pos: Vector2 = node_info["base_pos"]
	var dir: float = -44.0 if str(node_info.get("side", "ally")) == "ally" else 44.0
	var tw: Tween = _track_replay_tween(create_tween())
	tw.tween_property(box, "position", base_pos + Vector2(dir, 0.0), _t(0.09)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "position", base_pos, _t(0.14)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate_hit_recoil(node_info: Dictionary, flash_col: Color, tint_col: Color, recoil_scale: float = 1.0) -> void:
	if _headless or node_info.is_empty():
		return
	var box: Control = node_info.get("box", null)
	var sp: CanvasItem = node_info.get("sprite", null)
	if box == null or not is_instance_valid(box) or sp == null or not is_instance_valid(sp):
		return
	var base_pos: Vector2 = node_info["base_pos"]
	var recoil_x: float = (20.0 if str(node_info.get("side", "enemy")) == "ally" else -20.0) * recoil_scale
	var recoil_y: float = -4.0 * recoil_scale
	var tw: Tween = _track_replay_tween(create_tween())
	tw.set_parallel(true)
	tw.tween_property(box, "position", base_pos + Vector2(recoil_x, recoil_y), _t(0.06)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate", flash_col, _t(0.05))
	tw.chain().set_parallel(true)
	tw.tween_property(box, "position", base_pos, _t(0.14)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate", tint_col, _t(0.08))
	tw.chain().tween_property(sp, "modulate", Color(1.0, 1.0, 1.0, 1.0), _t(0.10))


func _animate_heal_flash(node_info: Dictionary, flash_col: Color = Color(0.55, 1.9, 0.75, 1.0)) -> void:
	if _headless or node_info.is_empty():
		return
	var sp: CanvasItem = node_info.get("sprite", null)
	if sp == null or not is_instance_valid(sp):
		return
	var tw: Tween = _track_replay_tween(create_tween())
	tw.tween_property(sp, "modulate", flash_col, _t(0.10))
	tw.tween_property(sp, "modulate", Color(1.0, 1.0, 1.0, 1.0), _t(0.20))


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


func _resolve_attacker_weapon_type(ev: Dictionary, actor_node: Dictionary) -> String:
	var explicit_w: String = str(ev.get("weapon_type", "")).strip_edges().to_lower()
	if explicit_w != "" and explicit_w != "none":
		return explicit_w
	var actor_id: String = str(actor_node.get("id", "")).strip_edges()
	if actor_id == "":
		var actor_uid: String = str(ev.get("actor_uid", ""))
		var actor_name: String = str(ev.get("actor", ""))
		for a in engine.allies:
			if (actor_uid != "" and str(a.get("uid", "")) == actor_uid) or (actor_name != "" and str(a.get("name", "")) == actor_name):
				actor_id = str(a.get("id", ""))
				break
		if actor_id == "":
			for e in engine.enemies:
				if (actor_uid != "" and str(e.get("uid", "")) == actor_uid) or (actor_name != "" and str(e.get("name", "")) == actor_name):
					actor_id = str(e.get("id", ""))
					break
	if actor_id != "" and DataRegistry.stars.has(actor_id):
		var star_v: Variant = DataRegistry.stars.get(actor_id, {})
		if typeof(star_v) == TYPE_DICTIONARY:
			var star_w: String = str((star_v as Dictionary).get("weapon_type", "")).strip_edges().to_lower()
			if star_w != "" and star_w != "none":
				return star_w
	if actor_id != "" and DataRegistry.enemies.has(actor_id):
		var enemy_v: Variant = DataRegistry.enemies.get(actor_id, {})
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
	return "sword"


func _get_node_center(node_info: Dictionary) -> Vector2:
	var box: Control = node_info.get("box", null)
	if box != null and is_instance_valid(box):
		var sz: Vector2 = box.size
		if sz.x < 10.0 or sz.y < 10.0:
			sz = Vector2(96.0, 96.0)
		return box.position + Vector2(sz.x * 0.5, sz.y * 0.42)
	var bp: Vector2 = node_info.get("base_pos", Vector2(640.0, 340.0))
	return bp + Vector2(48.0, 44.0)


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


func _apply_visual_hp_delta(node_info: Dictionary, delta: int) -> void:
	if node_info.is_empty():
		return
	var target_uid: String = ""
	for k in _enemy_nodes.keys():
		if _enemy_nodes[k] == node_info:
			target_uid = str(k)
			break
	if target_uid == "":
		for k in _ally_nodes.keys():
			if _ally_nodes[k] == node_info:
				target_uid = str(k)
				break
	if target_uid == "":
		return
	var max_hp_val: int = maxi(1, int(node_info.get("max_hp", 1)))
	var cur_hp: int = clampi(int(_visual_hp.get(target_uid, max_hp_val)) + delta, 0, max_hp_val)
	_visual_hp[target_uid] = cur_hp

	if node_info.has("hp_bar") and is_instance_valid(node_info["hp_bar"]):
		var bar: ProgressBar = node_info["hp_bar"]
		_set_hp_bar_value(bar, cur_hp, max_hp_val, true)
	if node_info.has("hp_lbl") and is_instance_valid(node_info["hp_lbl"]):
		var lbl: Label = node_info["hp_lbl"]
		lbl.text = "%s (%d/%d)" % [str(node_info["name"]), cur_hp, max_hp_val]

	if _party_cards.has(target_uid):
		var pinfo_v: Variant = _party_cards[target_uid]
		if typeof(pinfo_v) == TYPE_DICTIONARY:
			var pinfo: Dictionary = pinfo_v
			var p_bar_v: Variant = pinfo.get("hp_bar", null)
			if p_bar_v is ProgressBar and is_instance_valid(p_bar_v):
				_set_hp_bar_value(p_bar_v as ProgressBar, cur_hp, max_hp_val, true)
			var p_lbl_v: Variant = pinfo.get("hp_lbl", null)
			if p_lbl_v is Label and is_instance_valid(p_lbl_v):
				var p_lbl: Label = p_lbl_v
				var p_ratio: float = float(cur_hp) / float(max_hp_val)
				var p_col: Color = UITheme.HP_GREEN if p_ratio > 0.45 else (UITheme.HP_WARN if p_ratio > 0.22 else UITheme.HP_DANGER)
				p_lbl.text = "HP %d/%d" % [cur_hp, max_hp_val]
				p_lbl.add_theme_color_override("font_color", p_col)

	if cur_hp <= 0:
		var sp: CanvasItem = node_info.get("sprite", null)
		if sp != null and is_instance_valid(sp):
			if str(node_info.get("side", "")) == "enemy":
				AudioManager.play_sfx("sfx_enemy_death")
				if not _headless:
					var box: Control = node_info["box"]
					var tw: Tween = _track_replay_tween(create_tween())
					tw.tween_property(box, "modulate:a", 0.0, _t(0.28))
			else:
				sp.modulate = Color(0.4, 0.35, 0.4, 0.50)


func _find_node_by_uid_or_name(uid: String, combatant_name: String) -> Dictionary:
	if uid != "":
		if _enemy_nodes.has(uid):
			return _enemy_nodes[uid]
		if _ally_nodes.has(uid):
			return _ally_nodes[uid]
	return _find_node_by_name(combatant_name)


func _find_node_by_name(combatant_name: String) -> Dictionary:
	if combatant_name == "":
		return {}
	for k in _enemy_nodes.keys():
		var info: Dictionary = _enemy_nodes[k]
		if str(info["name"]) == combatant_name:
			return info
	for k in _ally_nodes.keys():
		var info: Dictionary = _ally_nodes[k]
		if str(info["name"]) == combatant_name:
			return info
	return {}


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
	var sfx_id: String = str(sfx_map.get(elem, "sfx_rune_cast"))
	AudioManager.play_sfx(sfx_id)


func _format_log_line(ev_type: String, txt: String) -> String:
	match ev_type:
		"crit":
			return "[color=#ffe055][b]%s[/b][/color]" % txt
		"unite_banner", "unite_hit":
			return "[color=#ffb84d][b]%s[/b][/color]" % txt
		"heal":
			return "[color=#62f088]%s[/color]" % txt
		"magic":
			return "[color=#66ebff]%s[/color]" % txt
		"boss_phase":
			return "[color=#ff6b6b][b]%s[/b][/color]" % txt
		"boss_telegraph":
			return "[color=#ffaa38][b]%s[/b][/color]" % txt
		"boss_ultimate_banner":
			return "[color=#ff4747][b]%s[/b][/color]" % txt
		"boss_ultimate_hit":
			if txt.contains("GUARDED!"):
				return "[color=#66f2ff][b]%s[/b][/color]" % txt
			return "[color=#ff6842][b]%s[/b][/color]" % txt
		"miss":
			return "[color=#b5b5c0]%s[/color]" % txt
		_:
			return txt


func _format_status_tags(c: Dictionary) -> String:
	var tags: Array[String] = []
	if bool(c.get("defending", false)):
		tags.append("[DEF]")
	var st: Dictionary = c.get("statuses", {})
	if st.has("poison"):
		tags.append("[PSN]")
	if st.has("regen"):
		tags.append("[REG]")
	if st.has("unbalanced"):
		tags.append("[UNBAL]")
	if st.has("stun"):
		tags.append("[STUN]")
	return " ".join(tags)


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
		return Color(0.84, 0.18, 0.22, 1.0)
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
	bg.bg_color = Color(0.08, 0.06, 0.11, 0.92)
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


func _make_ground_shadow(w: float, h: float) -> Panel:
	var p: Panel = Panel.new()
	p.custom_minimum_size = Vector2(w, h)
	p.size = Vector2(w, h)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.01, 0.04, 0.46)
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


func _pick_boss_intro_hero() -> Dictionary:
	if not engine.allies.is_empty():
		var leader: Dictionary = engine.allies[0]
		if bool(leader.get("alive", false)):
			return leader
	for a in engine.allies:
		if str(a.get("id", "")) == "kaelen" and bool(a.get("alive", false)):
			return a
	for a in engine.allies:
		if bool(a.get("alive", false)):
			return a
	return {}


func _log_boss_intro_bark() -> void:
	var hero: Dictionary = _pick_boss_intro_hero()
	if hero.is_empty():
		return
	var sid: String = str(hero.get("id", ""))
	var hname: String = str(hero.get("name", sid.capitalize()))
	var bark: String = DataRegistry.get_star_bark(sid, "boss_intro")
	if bark == "":
		return
	var formatted: String = "[color=#ffd466][b]%s:[/b][/color] [i]\"%s\"[/i]" % [hname, bark]
	if _log_lbl != null and is_instance_valid(_log_lbl):
		if _log_lbl.text != "":
			_log_lbl.text += "\n" + formatted
		else:
			_log_lbl.text = formatted
	engine.battle_log.append("%s: \"%s\"" % [hname, bark])


func _check_low_hp_bark(node_info: Dictionary, recent_lines: Array[String]) -> void:
	if node_info.is_empty() or str(node_info.get("side", "")) != "ally":
		return
	var sid: String = str(node_info.get("id", ""))
	if sid == "" or bool(_low_hp_barked.get(sid, false)):
		return
	var uid: String = str(node_info.get("uid", ""))
	if uid == "":
		return
	var cur_hp: int = int(_visual_hp.get(uid, 0))
	var max_hp_val: int = maxi(1, int(node_info.get("max_hp", 1)))
	if cur_hp <= 0 or float(cur_hp) >= float(max_hp_val) * 0.25:
		return
	_low_hp_barked[sid] = true
	var bark: String = DataRegistry.get_star_bark(sid, "low_hp")
	if bark == "":
		return
	var hname: String = str(node_info.get("name", sid.capitalize()))
	var bark_line: String = "[color=#ff9e5e][b]%s:[/b][/color] [i]\"%s\"[/i]" % [hname, bark]
	recent_lines.append(bark_line)
	var start_idx: int = maxi(0, recent_lines.size() - 3)
	if _log_lbl != null and is_instance_valid(_log_lbl):
		_log_lbl.text = "\n".join(recent_lines.slice(start_idx))
	engine.battle_log.append("%s: \"%s\"" % [hname, bark])


func _pick_victory_quip_hero() -> Dictionary:
	var survivors: Array[Dictionary] = []
	for a in engine.allies:
		if bool(a.get("alive", false)) and int(a.get("hp", 0)) > 0:
			survivors.append(a)
	if not survivors.is_empty():
		return survivors[randi() % survivors.size()]
	if not engine.allies.is_empty():
		return engine.allies[0]
	return {}


func _show_victory_summary(rewards: Dictionary, cb: Callable) -> void:
	_end_triggered = false
	_hide_enemy_intel()
	_hide_battle_banner()
	var potch_gained: int = int(rewards.get("potch", 0))
	var xp_gained: int = int(rewards.get("xp", 0))
	var raw_drops: Array = rewards.get("drops", [])
	var lv_ups: Array = rewards.get("level_ups", [])

	_clear_cmd_list()
	_cmd_title.text = "VICTORY!"
	_log_lbl.text = "[color=#ffe066][b]VICTORY![/b][/color] Gained %d Potch, %d base XP, %d item drop(s), %d level-up(s)!" % [
		potch_gained, xp_gained, raw_drops.size(), lv_ups.size()
	]

	for c in _victory_content.get_children():
		_disable_controls_recursive(c)
		_victory_content.remove_child(c)
		c.queue_free()

	var hdr: Label = _make_outlined_label("★  VICTORY  ★", 28, UITheme.TEXT_GOLD, 5)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_content.add_child(hdr)

	# Hero Victory Quip Card
	var quip_hero: Dictionary = _pick_victory_quip_hero()
	if not quip_hero.is_empty():
		var quip_sid: String = str(quip_hero.get("id", "kaelen"))
		var quip_name: String = str(quip_hero.get("name", quip_sid.capitalize()))
		var quip_text: String = DataRegistry.get_star_bark(quip_sid, "victory_quip")
		if quip_text != "":
			var quip_card: PanelContainer = PanelContainer.new()
			quip_card.name = "HeroVictoryQuipCard"
			quip_card.add_theme_stylebox_override("panel", _make_compact_style(Color(0.16, 0.11, 0.14, 0.96), UITheme.BORDER_GOLD, 7, 2, 12, 8))
			_victory_content.add_child(quip_card)

			var qhb: HBoxContainer = HBoxContainer.new()
			qhb.add_theme_constant_override("separation", 12)
			qhb.alignment = BoxContainer.ALIGNMENT_BEGIN
			quip_card.add_child(qhb)

			var qframe: PanelContainer = PanelContainer.new()
			qframe.add_theme_stylebox_override("panel", _make_compact_style(Color(0.08, 0.06, 0.10, 1.0), UITheme.BORDER_GOLD, 5, 2, 2, 2))
			qhb.add_child(qframe)

			var qpt: TextureRect = TextureRect.new()
			qpt.custom_minimum_size = Vector2(54, 54)
			qpt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			qpt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			qpt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			qpt.texture = DataRegistry.get_portrait_texture(quip_sid)
			qframe.add_child(qpt)

			var qvb: VBoxContainer = VBoxContainer.new()
			qvb.size_flags_horizontal = SIZE_EXPAND_FILL
			qvb.alignment = BoxContainer.ALIGNMENT_CENTER
			qvb.add_theme_constant_override("separation", 2)
			qhb.add_child(qvb)

			var qname_lbl: Label = UITheme.make_label("✦ %s" % quip_name, 14, UITheme.TEXT_GOLD)
			qvb.add_child(qname_lbl)

			var qtxt_lbl: Label = UITheme.make_label("\"%s\"" % quip_text, 14, UITheme.TEXT_CREAM)
			qtxt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			qvb.add_child(qtxt_lbl)

	var spoils_hb: HBoxContainer = HBoxContainer.new()
	spoils_hb.add_theme_constant_override("separation", 12)
	_victory_content.add_child(spoils_hb)

	var potch_card: PanelContainer = PanelContainer.new()
	potch_card.size_flags_horizontal = SIZE_EXPAND_FILL
	potch_card.add_theme_stylebox_override("panel", _make_compact_style(Color(0.16, 0.12, 0.06, 0.94), UITheme.BORDER_GOLD, 6, 2, 14, 8))
	var potch_lbl: Label = _make_outlined_label("◆  POTCH GAINED:   +%d" % potch_gained, 17, Color(1.0, 0.90, 0.45, 1.0), 3)
	potch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	potch_card.add_child(potch_lbl)
	spoils_hb.add_child(potch_card)

	var xp_card: PanelContainer = PanelContainer.new()
	xp_card.size_flags_horizontal = SIZE_EXPAND_FILL
	xp_card.add_theme_stylebox_override("panel", _make_compact_style(Color(0.08, 0.13, 0.20, 0.94), Color(0.45, 0.80, 1.0, 1.0), 6, 2, 14, 8))
	var xp_lbl: Label = _make_outlined_label("✦  BASE XP:   +%d" % xp_gained, 17, Color(0.72, 0.92, 1.0, 1.0), 3)
	xp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_card.add_child(xp_lbl)
	spoils_hb.add_child(xp_card)

	# Item Drops panel
	var drops_panel: PanelContainer = PanelContainer.new()
	drops_panel.add_theme_stylebox_override("panel", _make_compact_style(Color(0.10, 0.08, 0.15, 0.92), Color(0.55, 0.46, 0.28, 0.85), 6, 1, 12, 8))
	_victory_content.add_child(drops_panel)

	var drops_vb: VBoxContainer = VBoxContainer.new()
	drops_vb.add_theme_constant_override("separation", 5)
	drops_panel.add_child(drops_vb)

	var drops_hdr: Label = UITheme.make_label("ITEM DROPS", 12, UITheme.TEXT_GOLD)
	drops_vb.add_child(drops_hdr)

	var drops_flow: HBoxContainer = HBoxContainer.new()
	drops_flow.add_theme_constant_override("separation", 8)
	drops_vb.add_child(drops_flow)

	if raw_drops.is_empty():
		drops_flow.add_child(UITheme.make_label("No spoils recovered from this skirmish.", 13, UITheme.TEXT_MUTED))
	else:
		var drop_counts: Dictionary = {}
		var drop_order: Array[String] = []
		for d_var in raw_drops:
			var iid: String = str(d_var)
			if not drop_counts.has(iid):
				drop_counts[iid] = 0
				drop_order.append(iid)
			drop_counts[iid] = int(drop_counts[iid]) + 1
		for iid in drop_order:
			var item_meta: Dictionary = DataRegistry.items.get(iid, {})
			var item_name: String = str(item_meta.get("name", iid.capitalize()))
			var qty: int = int(drop_counts[iid])
			var chip: PanelContainer = PanelContainer.new()
			chip.add_theme_stylebox_override("panel", _make_compact_style(Color(0.18, 0.13, 0.08, 0.96), UITheme.BORDER_GOLD, 5, 1, 10, 4))
			var chip_txt: String = "%s x%d" % [item_name, qty] if qty > 1 else item_name
			chip.add_child(UITheme.make_label("◆ %s" % chip_txt, 13, UITheme.TEXT_CREAM))
			drops_flow.add_child(chip)

	# Party Experience & Highlighted +LV! Badges
	var lv_map: Dictionary = {}
	for lu_var in lv_ups:
		var lu: Dictionary = lu_var
		lv_map[str(lu.get("id", ""))] = int(lu.get("new_level", 1))

	var party_hdr: Label = UITheme.make_label("ACTIVE PARTY  %s" % ("—  LEVEL UP!" if not lv_ups.is_empty() else ""), 12, Color(1.0, 0.90, 0.44, 1.0) if not lv_ups.is_empty() else UITheme.TEXT_GOLD)
	_victory_content.add_child(party_hdr)

	var party_grid: GridContainer = GridContainer.new()
	party_grid.columns = 2
	party_grid.size_flags_vertical = SIZE_EXPAND_FILL
	party_grid.add_theme_constant_override("h_separation", 10)
	party_grid.add_theme_constant_override("v_separation", 6)
	_victory_content.add_child(party_grid)

	for a in engine.allies:
		var sid: String = str(a["id"])
		var did_lv: bool = lv_map.has(sid)
		var cur_lv: int = int(lv_map.get(sid, int(GameState.roster_state.get(sid, {}).get("level", int(a.get("level", 1))))))
		var hcard: PanelContainer = PanelContainer.new()
		hcard.size_flags_horizontal = SIZE_EXPAND_FILL
		var card_bg: Color = Color(0.22, 0.16, 0.07, 0.96) if did_lv else Color(0.11, 0.09, 0.16, 0.92)
		var card_bdr: Color = Color(1.0, 0.90, 0.36, 1.0) if did_lv else Color(0.42, 0.36, 0.24, 0.85)
		hcard.add_theme_stylebox_override("panel", _make_compact_style(card_bg, card_bdr, 6, 2 if did_lv else 1, 8, 5))

		var hhb: HBoxContainer = HBoxContainer.new()
		hhb.add_theme_constant_override("separation", 8)
		hcard.add_child(hhb)

		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(36, 36)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sid)
		hhb.add_child(pt)

		var hname: Label = UITheme.make_label(str(a["name"]), 14, UITheme.TEXT_GOLD if did_lv else UITheme.TEXT_CREAM)
		hname.size_flags_horizontal = SIZE_EXPAND_FILL
		hhb.add_child(hname)

		var hlv: Label = UITheme.make_label("LV %d" % cur_lv, 13, Color(0.84, 0.88, 0.96, 1.0))
		hhb.add_child(hlv)

		if did_lv:
			var lv_badge: PanelContainer = PanelContainer.new()
			lv_badge.add_theme_stylebox_override("panel", _make_compact_style(Color(0.86, 0.62, 0.10, 1.0), Color(1.0, 0.96, 0.68, 1.0), 5, 2, 7, 2))
			var lv_lbl: Label = _make_outlined_label("+LV!", 12, Color(1.0, 0.98, 0.86, 1.0), 3)
			lv_badge.add_child(lv_lbl)
			hhb.add_child(lv_badge)

		party_grid.add_child(hcard)

	var cont_btn: Button = Button.new()
	cont_btn.text = "Continue →"
	cont_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(cont_btn, UITheme.BORDER_GOLD)
	cont_btn.pressed.connect(func() -> void:
		if _end_triggered or cont_btn.disabled or cont_btn.is_queued_for_deletion() or not cont_btn.is_inside_tree():
			return
		_end_triggered = true
		cont_btn.disabled = true
		AudioManager.play_sfx("sfx_confirm")
		cb.call()
	)
	_victory_content.add_child(cont_btn)
	_active_cmd_buttons = [cont_btn]

	_victory_overlay.visible = true
	if not _headless:
		_victory_overlay.modulate.a = 0.0
		_victory_panel.scale = Vector2(0.94, 0.94)
		_victory_panel.pivot_offset = _victory_panel.size * 0.5
		var tw: Tween = _track_replay_tween(create_tween())
		tw.set_parallel(true)
		tw.tween_property(_victory_overlay, "modulate:a", 1.0, _t(0.22))
		tw.tween_property(_victory_panel, "scale", Vector2(1.0, 1.0), _t(0.24)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	cont_btn.call_deferred("grab_focus")


func _show_boss_defeat_panel() -> void:
	_end_triggered = false
	_hide_enemy_intel()
	_hide_battle_banner()
	_clear_cmd_list()
	_cmd_title.text = "DEFEAT"
	_log_lbl.text = "Your banner has fallen. Rally for an immediate rematch, or retreat to prepare."
	var btns: Array[Button] = []
	var retry_btn: Button = _add_cmd_btn(_cmd_list, "⚔ Retry Battle", func() -> void:
		if _end_triggered:
			return
		_end_triggered = true
		GameState.heal_party_full()
		SceneRouter.goto_battle(_initial_ctx.duplicate(true))
	)
	UITheme.style_button(retry_btn, UITheme.BORDER_GOLD)
	btns.append(retry_btn)
	var retreat_btn: Button = _add_cmd_btn(_cmd_list, "↩ Return to Map", func() -> void:
		if _end_triggered:
			return
		_end_triggered = true
		GameState.heal_party_full()
		if _trigger_scene_id != "":
			GameState.flags.erase("played_scene_" + _trigger_scene_id)
		SceneRouter.goto_map(_return_map, "default")
	)
	UITheme.style_button(retreat_btn, UITheme.BORDER_CRIMSON)
	btns.append(retreat_btn)
	_active_cmd_buttons = btns
	_focus_first_enabled(btns)


func _show_end_panel(title: String, desc: String, cb: Callable) -> void:
	_end_triggered = false
	_hide_enemy_intel()
	_hide_battle_banner()
	_clear_cmd_list()
	_cmd_title.text = title
	_log_lbl.text = desc
	var b: Button = _add_cmd_btn(_cmd_list, "Continue →", func() -> void:
		if _end_triggered:
			return
		_end_triggered = true
		cb.call()
	)
	_active_cmd_buttons = [b]
	_focus_first_enabled(_active_cmd_buttons)
