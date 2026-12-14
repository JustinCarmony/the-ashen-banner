class_name FishingMiniGame
extends CanvasLayer
## Interactive Silver-Weir Fishing Mini-Game & 16-Species Angler's Log for The Ashen Banner.

signal fishing_closed
signal fish_caught(result: Dictionary)

enum State {
	IDLE,
	WAITING,
	REELING,
	RESULT,
}

const SPECIES_DATA_PATH: String = "res://data/castle/fishing_species.json"
const FISHING_KOI_EMBLEM_PATH: String = "res://assets/art/ui/icon_fishing_koi.png"
const DEFAULT_SPOT_ID: String = "fortress_docks_garden"

const RARITY_WEIGHTS: Dictionary = {
	"common": 52.0,
	"uncommon": 30.0,
	"rare": 14.0,
	"legendary": 4.0,
}

const RARITY_COLORS: Dictionary = {
	"common": Color(0.76, 0.82, 0.88, 1.0),
	"uncommon": Color(0.36, 0.88, 0.62, 1.0),
	"rare": Color(0.38, 0.78, 1.0, 1.0),
	"legendary": Color(1.0, 0.82, 0.30, 1.0),
}

const RARITY_BG_COLORS: Dictionary = {
	"common": Color(0.16, 0.19, 0.24, 0.94),
	"uncommon": Color(0.10, 0.24, 0.18, 0.94),
	"rare": Color(0.10, 0.20, 0.34, 0.94),
	"legendary": Color(0.30, 0.21, 0.07, 0.96),
}

var _data_loaded: bool = false
var _species_list: Array[Dictionary] = []
var _species_by_id: Dictionary = {}
var _spots_meta: Dictionary = {}

var current_spot_id: String = DEFAULT_SPOT_ID
var current_state: State = State.IDLE
var _active_tab: String = "fish" # "fish" | "log"

# Active Fishing Simulation State
var _anim_t: float = 0.0
var _wait_timer: float = 0.0
var _wait_duration: float = 2.0
var _bite_active: bool = false
var _bite_window_left: float = 0.0
var _bite_flash_t: float = 0.0
var _status_message: String = ""

var _hooked_species: Dictionary = {}
var _reel_progress: float = 0.0
var _tension: float = 0.45
var _sweet_center: float = 0.50
var _sweet_width: float = 0.30
var _sweet_phase: float = 0.0
var _line_strain: float = 0.0
var _in_sweet_spot: bool = true
var _holding_reel_key: bool = false
var _holding_reel_mouse: bool = false
var _holding_reel_btn: bool = false
var _splash_rings: Array[Dictionary] = []
var _last_result: Dictionary = {}

# UI Node References
var _ui_built: bool = false
var _spot_title_lbl: Label = null
var _spot_sub_lbl: Label = null
var _spot_progress_lbl: Label = null
var _tab_fish_btn: Button = null
var _tab_log_btn: Button = null
var _close_btn: Button = null

var _fish_view: VBoxContainer = null
var _water_canvas: FishingWaterCanvas = null
var _status_lbl: Label = null
var _action_bar: HBoxContainer = null
var _primary_btn: Button = null
var _secondary_btn: Button = null

var _result_panel: PanelContainer = null
var _result_icon: FishIconCanvas = null
var _result_rarity_panel: PanelContainer = null
var _result_rarity_lbl: Label = null
var _result_new_species_badge: PanelContainer = null
var _result_new_record_badge: PanelContainer = null
var _result_name_lbl: Label = null
var _result_size_lbl: Label = null
var _result_reward_lbl: Label = null
var _result_desc_lbl: Label = null
var _result_chef_lbl: RichTextLabel = null

var _log_view: VBoxContainer = null
var _log_summary_lbl: Label = null
var _log_scroll: ScrollContainer = null
var _log_grid: GridContainer = null


class FishIconCanvas extends Control:
	var species_kind: String = "fish"
	var body_color: Color = Color(0.75, 0.82, 0.88, 1.0)
	var fin_color: Color = Color(0.88, 0.68, 0.34, 1.0)
	var rarity: String = "common"
	var silhouette_only: bool = false

	func configure_from_species(sp: Dictionary, is_caught: bool) -> void:
		species_kind = str(sp.get("kind", "fish"))
		rarity = str(sp.get("rarity", "common"))
		body_color = Color.from_string(str(sp.get("body_color", "#b8c7d4")), Color(0.72, 0.78, 0.83, 1.0))
		fin_color = Color.from_string(str(sp.get("fin_color", "#d4a65a")), Color(0.83, 0.65, 0.35, 1.0))
		silhouette_only = not is_caught
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var c: Vector2 = Vector2(w * 0.5, h * 0.5)
		var r: float = minf(w, h) * 0.38

		# Subtle water medallion backdrop
		var bg_col: Color = Color(0.06, 0.09, 0.13, 0.94) if silhouette_only else Color(0.06, 0.16, 0.24, 0.95)
		draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
		var border_col: Color = Color(0.28, 0.30, 0.36, 0.75) if silhouette_only else (RARITY_COLORS.get(rarity, UITheme.BORDER_GOLD) as Color)
		if not silhouette_only:
			draw_circle(c, r * 1.15, Color(border_col.r, border_col.g, border_col.b, 0.14))
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), border_col, false, 1.8)

		var bcol: Color = Color(0.14, 0.16, 0.22, 0.96) if silhouette_only else body_color
		var fcol: Color = Color(0.18, 0.20, 0.26, 0.96) if silhouette_only else fin_color
		var outline: Color = Color(0.32, 0.36, 0.44, 0.85) if silhouette_only else Color(0.08, 0.10, 0.14, 0.82)

		if species_kind == "eel":
			var pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 1.15, r * 0.20),
				c + Vector2(-r * 0.65, -r * 0.35),
				c + Vector2(-r * 0.10, r * 0.25),
				c + Vector2(r * 0.45, -r * 0.30),
				c + Vector2(r * 1.05, 0.0),
			])
			draw_polyline(pts, bcol, maxf(6.0, r * 0.38), true)
			draw_polyline(pts, fcol, maxf(2.0, r * 0.12), true)
			draw_circle(c + Vector2(r * 1.02, 0.0), maxf(4.0, r * 0.24), bcol)
			if not silhouette_only:
				draw_circle(c + Vector2(r * 1.08, -r * 0.06), maxf(1.8, r * 0.08), Color(0.95, 1.0, 0.85, 1.0))
				for i in range(4):
					var gx: float = lerpf(-r * 0.7, r * 0.55, float(i) / 3.0)
					var gy: float = sin(float(i) * 2.1) * r * 0.14
					draw_circle(c + Vector2(gx, gy), maxf(2.0, r * 0.08), fcol)
		elif species_kind == "ray":
			var wings: PackedVector2Array = PackedVector2Array([
				c + Vector2(r * 1.05, 0.0),
				c + Vector2(r * 0.10, -r * 0.85),
				c + Vector2(-r * 0.55, -r * 0.22),
				c + Vector2(-r * 0.55, r * 0.22),
				c + Vector2(r * 0.10, r * 0.85),
			])
			draw_colored_polygon(wings, bcol)
			draw_polyline(PackedVector2Array([wings[0], wings[1], wings[2], wings[3], wings[4], wings[0]]), fcol, 1.8)
			draw_line(c + Vector2(-r * 0.50, 0.0), c + Vector2(-r * 1.25, r * 0.12), fcol, maxf(2.2, r * 0.10))
			if not silhouette_only:
				draw_circle(c + Vector2(r * 0.48, -r * 0.18), maxf(2.0, r * 0.09), Color(1.0, 0.96, 0.85, 1.0))
				draw_circle(c + Vector2(r * 0.48, r * 0.18), maxf(2.0, r * 0.09), Color(1.0, 0.96, 0.85, 1.0))
		elif species_kind == "treasure":
			# Ornate sunken relic (amphora / compass silhouette)
			var body_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.48, r * 0.72),
				c + Vector2(-r * 0.72, 0.0),
				c + Vector2(-r * 0.42, -r * 0.56),
				c + Vector2(r * 0.42, -r * 0.56),
				c + Vector2(r * 0.72, 0.0),
				c + Vector2(r * 0.48, r * 0.72),
			])
			draw_colored_polygon(body_pts, bcol)
			draw_polyline(PackedVector2Array([body_pts[0], body_pts[1], body_pts[2], body_pts[3], body_pts[4], body_pts[5], body_pts[0]]), outline, 1.8)
			draw_circle(c, r * 0.34, fcol)
			if not silhouette_only:
				draw_arc(c, r * 0.48, 0.0, TAU, 24, Color(1.0, 0.94, 0.65, 0.9), 1.6)
				draw_circle(c + Vector2(-r * 0.18, -r * 0.18), r * 0.12, Color(1.0, 1.0, 1.0, 0.75))
		else:
			# Classic expressive JRPG fish body + dorsal/pectoral/tail fins
			var tail: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.65, 0.0),
				c + Vector2(-r * 1.18, -r * 0.52),
				c + Vector2(-r * 0.98, 0.0),
				c + Vector2(-r * 1.18, r * 0.52),
			])
			draw_colored_polygon(tail, fcol)
			var dorsal: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.38, -r * 0.35),
				c + Vector2(r * 0.05, -r * 0.82),
				c + Vector2(r * 0.42, -r * 0.38),
			])
			draw_colored_polygon(dorsal, fcol)
			var ventral: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.22, r * 0.35),
				c + Vector2(-r * 0.05, r * 0.68),
				c + Vector2(r * 0.24, r * 0.38),
			])
			draw_colored_polygon(ventral, fcol)
			var body_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(r * 1.05, 0.0),
				c + Vector2(r * 0.58, -r * 0.44),
				c + Vector2(-r * 0.08, -r * 0.50),
				c + Vector2(-r * 0.72, -r * 0.18),
				c + Vector2(-r * 0.72, r * 0.18),
				c + Vector2(-r * 0.08, r * 0.50),
				c + Vector2(r * 0.58, r * 0.44),
			])
			draw_colored_polygon(body_pts, bcol)
			draw_polyline(PackedVector2Array([body_pts[0], body_pts[1], body_pts[2], body_pts[3], body_pts[4], body_pts[5], body_pts[6], body_pts[0]]), outline, 1.5)
			if not silhouette_only:
				# Shimmer belly highlight & crisp eye
				draw_line(c + Vector2(-r * 0.35, -r * 0.12), c + Vector2(r * 0.45, -r * 0.12), Color(1.0, 1.0, 1.0, 0.35), 2.0)
				draw_circle(c + Vector2(r * 0.62, -r * 0.10), maxf(2.6, r * 0.13), Color(0.98, 0.98, 0.94, 1.0))
				draw_circle(c + Vector2(r * 0.65, -r * 0.10), maxf(1.4, r * 0.07), Color(0.06, 0.08, 0.12, 1.0))

		if silhouette_only:
			var font: Font = ThemeDB.fallback_font
			if font != null:
				draw_string(font, c + Vector2(-6.0, 7.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(clampf(r * 0.95, 16.0, 32.0)), Color(0.62, 0.68, 0.78, 0.85))


class FishingWaterCanvas extends Control:
	var owner_game: FishingMiniGame = null

	func _draw() -> void:
		if owner_game == null:
			return
		var w: float = size.x
		var h: float = size.y
		if w <= 10.0 or h <= 10.0:
			return

		var t: float = owner_game._anim_t
		var spot_d: Dictionary = owner_game._get_current_spot_meta()
		var water_top: Color = Color.from_string(str(spot_d.get("water_top", "#1c6b82")), Color(0.11, 0.42, 0.51, 1.0))
		var water_bot: Color = Color.from_string(str(spot_d.get("water_bottom", "#0c2f44")), Color(0.05, 0.18, 0.27, 1.0))
		var accent_col: Color = Color.from_string(str(spot_d.get("accent", "#4ee2ec")), Color(0.30, 0.88, 0.92, 1.0))

		var horizon_y: float = h * 0.22
		var dock_y: float = h * 0.83

		# 1. Warm storybook twilight/afternoon sky & distant bank silhouette
		var sky_steps: int = 8
		for s in range(sky_steps):
			var frac: float = float(s) / float(sky_steps)
			var y0: float = horizon_y * frac
			var y1: float = horizon_y * (float(s + 1) / float(sky_steps))
			var scol: Color = Color(0.13, 0.17, 0.28, 1.0).lerp(Color(0.32, 0.34, 0.42, 1.0), frac)
			draw_rect(Rect2(0.0, y0, w, y1 - y0 + 1.0), scol, true)

		# Soft sunset / lantern reflection glow along horizon
		draw_circle(Vector2(w * 0.26, horizon_y - 4.0), 42.0, Color(1.0, 0.84, 0.46, 0.14))
		draw_circle(Vector2(w * 0.26, horizon_y - 4.0), 18.0, Color(1.0, 0.90, 0.58, 0.28))

		# Distant riverbank hills
		var hill_pts: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, horizon_y),
			Vector2(w * 0.12, horizon_y - 16.0),
			Vector2(w * 0.28, horizon_y - 8.0),
			Vector2(w * 0.48, horizon_y - 22.0),
			Vector2(w * 0.68, horizon_y - 12.0),
			Vector2(w * 0.86, horizon_y - 19.0),
			Vector2(w, horizon_y - 8.0),
			Vector2(w, horizon_y),
		])
		draw_colored_polygon(hill_pts, Color(0.08, 0.14, 0.19, 0.92))

		# 2. Layered turquoise river water gradient
		var water_h: float = dock_y - horizon_y
		var bands: int = 16
		for b in range(bands):
			var f0: float = float(b) / float(bands)
			var f1: float = float(b + 1) / float(bands)
			var col: Color = water_top.lerp(water_bot, f0)
			draw_rect(Rect2(0.0, horizon_y + water_h * f0, w, water_h * (f1 - f0) + 1.5), col, true)

		# Horizon sunlit reflection shimmer column
		for r_i in range(9):
			var ry: float = horizon_y + 8.0 + float(r_i) * (water_h / 10.0)
			var rw: float = 28.0 + float(r_i) * 5.0 + sin(t * 2.2 + float(r_i)) * 7.0
			var rx: float = w * 0.26 + sin(t * 1.5 + float(r_i) * 0.9) * 8.0
			draw_line(Vector2(rx - rw * 0.5, ry), Vector2(rx + rw * 0.5, ry), Color(1.0, 0.92, 0.65, 0.20 - float(r_i) * 0.015), 2.0)

		# 3. Animated rippling turquoise water crests
		for row in range(7):
			var base_y: float = horizon_y + 18.0 + float(row) * (water_h / 7.5)
			var alpha: float = 0.14 + float(row) * 0.02
			var wave_col: Color = Color(accent_col.r, accent_col.g, accent_col.b, alpha)
			for seg in range(7):
				var sx: float = fmod(float(seg) * (w / 6.0) + t * (16.0 + float(row) * 4.5) + float(row) * 43.0, w + 80.0) - 40.0
				var sy: float = base_y + sin(t * 2.1 + float(seg) + float(row)) * 2.5
				draw_line(Vector2(sx, sy), Vector2(sx + 34.0, sy), wave_col, 2.0)

		# 4. Compute bobber & rod geometry
		var bobber_base: Vector2 = Vector2(w * 0.46, horizon_y + water_h * 0.47)
		var rod_base: Vector2 = Vector2(w * 0.86, h + 10.0)
		var rod_tip: Vector2 = Vector2(w * 0.67, h * 0.24)
		var bobber_pos: Vector2 = bobber_base
		var st: State = owner_game.current_state

		if st == State.WAITING:
			if owner_game._bite_active:
				var plunge: float = 11.0 + sin(t * 28.0) * 4.5
				bobber_pos = bobber_base + Vector2(sin(t * 22.0) * 3.5, plunge)
				rod_tip += Vector2(-8.0, 12.0)
			else:
				bobber_pos = bobber_base + Vector2(sin(t * 1.4) * 5.0, sin(t * 3.2) * 3.5)
				# Subtle approaching fish shadow during last 0.8s before bite
				var approach: float = clampf(1.0 - (owner_game._wait_duration - owner_game._wait_timer) / 0.85, 0.0, 1.0)
				if approach > 0.0:
					var sh_pos: Vector2 = bobber_base.lerp(bobber_base + Vector2(-95.0, 26.0), 1.0 - approach)
					draw_circle(sh_pos, 14.0, Color(0.03, 0.10, 0.16, 0.34 * approach))
					draw_circle(sh_pos + Vector2(-12.0, 3.0), 9.0, Color(0.03, 0.10, 0.16, 0.26 * approach))
		elif st == State.REELING:
			var prog_frac: float = clampf(owner_game._reel_progress / 100.0, 0.0, 1.0)
			var fight_x: float = sin(t * (7.0 + owner_game._tension * 8.0)) * (56.0 * (1.0 - prog_frac * 0.45))
			var fight_y: float = cos(t * 9.5) * 10.0
			var pull_start: Vector2 = Vector2(w * 0.40, horizon_y + water_h * 0.34)
			var pull_end: Vector2 = Vector2(w * 0.56, dock_y - 26.0)
			bobber_pos = pull_start.lerp(pull_end, prog_frac) + Vector2(fight_x, fight_y)
			# Dynamic rod bend under tension
			var bend: float = owner_game._tension * 34.0
			rod_tip += Vector2(-bend * 0.85, bend * 1.15)

			# Thrashing underwater fish shadow + foam spray
			draw_circle(bobber_pos + Vector2(0.0, 10.0), 22.0 + sin(t * 16.0) * 4.0, Color(0.04, 0.12, 0.20, 0.45))
			draw_arc(bobber_pos, 18.0 + fmod(t * 48.0, 28.0), 0.0, TAU, 28, Color(0.82, 0.98, 1.0, 0.55), 2.2)
			draw_arc(bobber_pos, 10.0 + fmod(t * 36.0 + 14.0, 24.0), 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.45), 1.8)

		# 5. Expanding splash ripple rings
		for ring in owner_game._splash_rings:
			var r_pos: Vector2 = ring["pos"] as Vector2
			var r_age: float = float(ring["age"])
			var r_max: float = float(ring["max_age"])
			var frac: float = clampf(r_age / maxf(0.01, r_max), 0.0, 1.0)
			var rad: float = lerpf(8.0, float(ring["max_radius"]), frac)
			var r_col: Color = ring["color"] as Color
			var alpha: float = (1.0 - frac) * r_col.a
			draw_arc(r_pos, rad, 0.0, TAU, 32, Color(r_col.r, r_col.g, r_col.b, alpha), 2.4 * (1.0 - frac * 0.5))

		# 6. Bobber & Fishing Line (drawn in WAITING & REELING)
		if st == State.WAITING or st == State.REELING:
			# Ripple rings around bobber
			var idle_r: float = 12.0 + fmod(t * 18.0, 24.0)
			var idle_a: float = clampf(1.0 - (idle_r - 12.0) / 24.0, 0.0, 1.0) * 0.42
			draw_arc(bobber_pos + Vector2(0.0, 4.0), idle_r, 0.0, TAU, 28, Color(0.75, 0.96, 1.0, idle_a), 1.6)

			# Line from rod tip to bobber (slight sag when slack, razor straight when tense)
			var line_col: Color = Color(0.92, 0.96, 1.0, 0.82)
			if st == State.REELING:
				if owner_game._line_strain > 0.25 or owner_game._tension > 0.88:
					line_col = Color(1.0, 0.36, 0.32, 0.96)
				elif owner_game._in_sweet_spot:
					line_col = Color(0.96, 0.92, 0.52, 0.92)
			var mid: Vector2 = rod_tip.lerp(bobber_pos, 0.5)
			var sag: float = 22.0 if st == State.WAITING else maxf(0.0, (1.0 - owner_game._tension) * 18.0)
			mid.y += sag
			draw_polyline(PackedVector2Array([rod_tip, mid, bobber_pos]), line_col, 1.8, true)

			# Classic Red-and-White Bobber
			var bob_r: float = 9.0
			draw_circle(bobber_pos + Vector2(0.0, 3.0), bob_r, Color(0.96, 0.95, 0.92, 0.98))
			draw_arc(bobber_pos, bob_r, PI, TAU, 20, Color(0.92, 0.20, 0.22, 1.0), bob_r * 0.85)
			draw_circle(bobber_pos + Vector2(0.0, -3.0), bob_r * 0.72, Color(0.92, 0.20, 0.22, 1.0))
			draw_line(bobber_pos + Vector2(0.0, -bob_r - 5.0), bobber_pos + Vector2(0.0, -bob_r + 1.0), Color(1.0, 0.94, 0.72, 1.0), 2.4)
			draw_circle(bobber_pos + Vector2(-2.5, -4.5), 2.0, Color(1.0, 1.0, 1.0, 0.80))

		# 7. Wooden Dock Planks Foreground
		draw_rect(Rect2(0.0, dock_y, w, h - dock_y), Color(0.24, 0.16, 0.10, 1.0), true)
		draw_line(Vector2(0.0, dock_y), Vector2(w, dock_y), Color(0.48, 0.34, 0.20, 1.0), 3.0)
		var plank_w: float = w / 12.0
		for p in range(12):
			var px: float = float(p) * plank_w
			draw_line(Vector2(px, dock_y), Vector2(px, h), Color(0.14, 0.09, 0.06, 0.85), 2.0)
			# Plank nail dots
			draw_circle(Vector2(px + 10.0, dock_y + 10.0), 2.0, Color(0.12, 0.09, 0.07, 0.85))
			draw_circle(Vector2(px + plank_w - 10.0, dock_y + 10.0), 2.0, Color(0.12, 0.09, 0.07, 0.85))
		# Left mooring post
		draw_rect(Rect2(24.0, dock_y - 24.0, 20.0, 44.0), Color(0.32, 0.22, 0.14, 1.0), true)
		draw_rect(Rect2(24.0, dock_y - 24.0, 20.0, 44.0), Color(0.56, 0.40, 0.24, 0.9), false, 1.8)

		# 8. Tapered Bamboo Fishing Rod
		var rod_mid: Vector2 = rod_base.lerp(rod_tip, 0.55) + Vector2(18.0, -24.0)
		draw_polyline(PackedVector2Array([rod_base, rod_mid, rod_tip]), Color(0.56, 0.36, 0.16, 1.0), 6.0, true)
		draw_polyline(PackedVector2Array([rod_mid, rod_tip]), Color(0.84, 0.66, 0.34, 1.0), 3.0, true)
		draw_circle(rod_tip, 3.0, Color(0.98, 0.90, 0.56, 1.0))

		# 9. Dramatic BITE! Banner inside canvas
		if st == State.WAITING and owner_game._bite_active:
			var pulse: float = 0.5 + 0.5 * sin(t * 20.0)
			var bw: float = 340.0
			var bh: float = 52.0
			var brect: Rect2 = Rect2(w * 0.5 - bw * 0.5, 22.0, bw, bh)
			draw_rect(brect.grow(4.0 + pulse * 4.0), Color(1.0, 0.78, 0.24, 0.24 + 0.18 * pulse), true)
			draw_rect(brect, Color(0.42, 0.08, 0.12, 0.96), true)
			draw_rect(brect, Color(1.0, 0.86, 0.34, 1.0), false, 2.8)
			var font: Font = ThemeDB.fallback_font
			if font != null:
				draw_string(font, Vector2(brect.position.x + 28.0, brect.position.y + 34.0), "✦ BITE! PRESS [SPACE]!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.95, 0.72, 1.0))

		# 10. Classic Interactive Sweet-Spot Tension Bar & Catch Progress Bar (REELING)
		if st == State.REELING:
			var font: Font = ThemeDB.fallback_font
			var bar_w: float = minf(560.0, w - 80.0)
			var bar_x: float = (w - bar_w) * 0.5

			# Top Catch Progress Bar
			var prog_rect: Rect2 = Rect2(bar_x, 16.0, bar_w, 22.0)
			draw_rect(prog_rect.grow(3.0), Color(0.04, 0.05, 0.09, 0.86), true)
			draw_rect(prog_rect, Color(0.10, 0.15, 0.22, 0.95), true)
			var fill_w: float = bar_w * clampf(owner_game._reel_progress / 100.0, 0.0, 1.0)
			var prog_col: Color = Color(0.32, 0.90, 0.68, 1.0) if owner_game._in_sweet_spot else Color(0.42, 0.72, 0.92, 0.95)
			draw_rect(Rect2(prog_rect.position.x, prog_rect.position.y, fill_w, prog_rect.size.y), prog_col, true)
			draw_rect(prog_rect, UITheme.BORDER_GOLD, false, 2.0)
			if font != null:
				var p_txt: String = "REEL PROGRESS: %d%%" % int(round(owner_game._reel_progress))
				draw_string(font, Vector2(bar_x + 12.0, prog_rect.position.y + 16.0), p_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.98, 0.90, 1.0))

			# Bottom Tension Sweet-Spot Meter (above dock planks)
			var ten_y: float = dock_y - 46.0
			var ten_h: float = 30.0
			var ten_rect: Rect2 = Rect2(bar_x, ten_y, bar_w, ten_h)
			draw_rect(ten_rect.grow(4.0), Color(0.05, 0.04, 0.08, 0.90), true)
			draw_rect(ten_rect, Color(0.12, 0.13, 0.20, 0.96), true)

			# Slack (left) and Snap Danger (right) edge tints
			draw_rect(Rect2(bar_x, ten_y, bar_w * 0.08, ten_h), Color(0.36, 0.44, 0.62, 0.45), true)
			draw_rect(Rect2(bar_x + bar_w * 0.90, ten_y, bar_w * 0.10, ten_h), Color(0.86, 0.20, 0.22, 0.58), true)

			# Glowing Green / Gold Sweet-Spot Zone
			var sw_min: float = clampf(owner_game._sweet_center - owner_game._sweet_width * 0.5, 0.06, 0.90)
			var sw_max: float = clampf(owner_game._sweet_center + owner_game._sweet_width * 0.5, 0.10, 0.94)
			var sw_rect: Rect2 = Rect2(bar_x + bar_w * sw_min, ten_y + 2.0, bar_w * (sw_max - sw_min), ten_h - 4.0)
			var sw_fill: Color = Color(0.24, 0.84, 0.48, 0.72) if owner_game._in_sweet_spot else Color(0.88, 0.74, 0.26, 0.46)
			var sw_border: Color = Color(0.75, 1.0, 0.68, 1.0) if owner_game._in_sweet_spot else Color(1.0, 0.88, 0.42, 0.92)
			draw_rect(sw_rect, sw_fill, true)
			draw_rect(sw_rect, sw_border, false, 2.2)

			# Tension Marker Needle
			var needle_x: float = bar_x + bar_w * clampf(owner_game._tension, 0.0, 1.0)
			var needle_col: Color = Color(1.0, 0.34, 0.30, 1.0) if owner_game._tension >= 0.90 else (Color(0.95, 1.0, 0.75, 1.0) if owner_game._in_sweet_spot else Color(1.0, 0.90, 0.56, 1.0))
			draw_rect(Rect2(needle_x - 4.0, ten_y - 5.0, 8.0, ten_h + 10.0), Color(0.04, 0.03, 0.06, 0.95), true)
			draw_rect(Rect2(needle_x - 2.5, ten_y - 3.0, 5.0, ten_h + 6.0), needle_col, true)

			# Outer Tension Frame (flashes red if line straining!)
			var frame_col: Color = Color(1.0, 0.26, 0.24, 1.0) if owner_game._line_strain > 0.15 else UITheme.BORDER_GOLD
			draw_rect(ten_rect, frame_col, false, 2.2)

			if font != null:
				var guide: String = "LINE STRAINING! RELEASE!" if owner_game._line_strain > 0.18 else ("★ SWEET SPOT! REELING FAST!" if owner_game._in_sweet_spot else "HOLD [SPACE] to raise tension · RELEASE to lower")
				var gcol: Color = Color(1.0, 0.46, 0.42, 1.0) if owner_game._line_strain > 0.18 else (Color(0.72, 1.0, 0.72, 1.0) if owner_game._in_sweet_spot else Color(0.98, 0.92, 0.74, 1.0))
				draw_string(font, Vector2(bar_x, ten_y - 8.0), guide, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, gcol)

		# Border frame around the entire water viewport
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), UITheme.BORDER_GOLD, false, 2.0)


func _ready() -> void:
	layer = 48
	visible = false
	_ensure_data_loaded()
	_build_ui()


func _ensure_data_loaded() -> void:
	if _data_loaded:
		return
	_data_loaded = true
	_species_list.clear()
	_species_by_id.clear()
	_spots_meta.clear()

	if not FileAccess.file_exists(SPECIES_DATA_PATH):
		return
	var raw: String = FileAccess.get_file_as_string(SPECIES_DATA_PATH)
	if raw.is_empty():
		return
	var parser: JSON = JSON.new()
	if parser.parse(raw) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return
	var root: Dictionary = parser.data as Dictionary

	var spots_v: Variant = root.get("spots", {})
	if typeof(spots_v) == TYPE_DICTIONARY:
		_spots_meta = (spots_v as Dictionary).duplicate(true)

	var sp_v: Variant = root.get("species", [])
	if typeof(sp_v) == TYPE_ARRAY:
		var sp_arr: Array = sp_v as Array
		for entry_v in sp_arr:
			if typeof(entry_v) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = (entry_v as Dictionary).duplicate(true)
			var sid: String = str(entry.get("id", ""))
			if sid == "":
				continue
			_species_list.append(entry)
			_species_by_id[sid] = entry


func _get_current_spot_meta() -> Dictionary:
	_ensure_data_loaded()
	if _spots_meta.has(current_spot_id):
		var sm_v: Variant = _spots_meta[current_spot_id]
		if typeof(sm_v) == TYPE_DICTIONARY:
			return sm_v as Dictionary
	return {
		"name": "Silver-Weir Waterfront",
		"subtitle": "Clear river waters alive with darting silver fins.",
		"water_top": "#1c6b82",
		"water_bottom": "#0c2f44",
		"accent": "#4ee2ec",
	}


func get_all_species() -> Array[Dictionary]:
	_ensure_data_loaded()
	return _species_list


func get_spot_species(spot_id: String) -> Array[Dictionary]:
	_ensure_data_loaded()
	var out: Array[Dictionary] = []
	for sp in _species_list:
		var spots_v: Variant = sp.get("spots", [])
		if typeof(spots_v) == TYPE_ARRAY:
			var sp_spots: Array = spots_v as Array
			if sp_spots.has(spot_id):
				out.append(sp)
	if out.is_empty():
		return _species_list.duplicate()
	return out


func get_caught_count() -> int:
	_ensure_data_loaded()
	var cnt: int = 0
	for sp in _species_list:
		var sid: String = str(sp.get("id", ""))
		if sid != "" and GameState.has_flag("fish_caught_" + sid):
			cnt += 1
	return cnt


func get_best_length_cm(species_id: String) -> float:
	if species_id == "":
		return 0.0
	var val_v: Variant = GameState.flags.get("fish_best_cm_" + species_id, 0.0)
	if typeof(val_v) == TYPE_FLOAT or typeof(val_v) == TYPE_INT:
		return float(val_v)
	return 0.0


func start_fishing(spot_id: String) -> void:
	_ensure_data_loaded()
	if not _ui_built:
		_build_ui()
	current_spot_id = spot_id if spot_id != "" else DEFAULT_SPOT_ID
	_active_tab = "fish"
	_reset_to_idle("Cast your line into %s when ready!" % str(_get_current_spot_meta().get("name", "the Silver-Weir")))
	visible = true
	AudioManager.play_sfx("sfx_menu_open")
	_refresh_header()
	_refresh_tabs()
	call_deferred("_focus_primary_action")


func close_fishing() -> void:
	if not visible:
		return
	_holding_reel_key = false
	_holding_reel_mouse = false
	_holding_reel_btn = false
	current_state = State.IDLE
	_bite_active = false
	visible = false
	AudioManager.play_sfx("sfx_cancel")
	fishing_closed.emit()


func simulate_catch_for_test(spot_id: String, forced_species_id: String = "", forced_cm: float = -1.0) -> Dictionary:
	_ensure_data_loaded()
	var target_spot: String = spot_id if spot_id != "" else DEFAULT_SPOT_ID
	current_spot_id = target_spot
	var chosen: Dictionary = {}
	if forced_species_id != "" and _species_by_id.has(forced_species_id):
		chosen = _species_by_id[forced_species_id] as Dictionary
	else:
		chosen = _roll_species_for_spot(target_spot)
	if chosen.is_empty():
		return {"ok": false, "reason": "no_species"}
	var min_cm: float = float(chosen.get("min_cm", 20.0))
	var max_cm: float = float(chosen.get("max_cm", 45.0))
	var length_cm: float = forced_cm if forced_cm > 0.0 else _roll_length_cm(min_cm, max_cm)
	length_cm = snappedf(length_cm, 0.1)
	var result: Dictionary = _record_catch(chosen, length_cm)
	if _ui_built and visible:
		_show_result_card(result)
	return result


func _roll_species_for_spot(spot_id: String) -> Dictionary:
	var pool: Array[Dictionary] = get_spot_species(spot_id)
	if pool.is_empty():
		return {}
	var total_w: float = 0.0
	for sp in pool:
		var rar: String = str(sp.get("rarity", "common"))
		total_w += float(RARITY_WEIGHTS.get(rar, 20.0))
	var roll: float = randf() * maxf(0.01, total_w)
	var acc: float = 0.0
	for sp in pool:
		var rar: String = str(sp.get("rarity", "common"))
		acc += float(RARITY_WEIGHTS.get(rar, 20.0))
		if roll <= acc:
			return sp
	return pool[pool.size() - 1]


func _roll_length_cm(min_cm: float, max_cm: float) -> float:
	# Slightly bell-curved distribution so record-breakers feel genuinely exciting!
	var u: float = (randf() + randf()) * 0.5
	return snappedf(lerpf(min_cm, max_cm, u), 0.1)


func _record_catch(species: Dictionary, length_cm: float) -> Dictionary:
	var sid: String = str(species.get("id", ""))
	var sname: String = str(species.get("name", sid))
	var rarity: String = str(species.get("rarity", "common"))
	var min_cm: float = float(species.get("min_cm", 15.0))
	var max_cm: float = float(species.get("max_cm", 50.0))
	var base_potch: int = int(species.get("potch_value", 100))
	var size_ratio: float = clampf((length_cm - min_cm) / maxf(1.0, max_cm - min_cm), 0.0, 1.0)
	var potch_payout: int = int(round(float(base_potch) * (1.0 + size_ratio * 0.25)))

	var caught_flag: String = "fish_caught_" + sid
	var best_flag: String = "fish_best_cm_" + sid
	var is_new_species: bool = not GameState.has_flag(caught_flag)
	var prev_best: float = get_best_length_cm(sid)
	var is_new_record: bool = is_new_species or (length_cm > prev_best)

	GameState.set_flag(caught_flag, true)
	if is_new_record:
		GameState.set_flag(best_flag, length_cm)
	GameState.add_potch(potch_payout)

	var item_drop: String = str(species.get("item_drop", ""))
	var item_drop_name: String = ""
	if item_drop != "" and DataRegistry.items.has(item_drop):
		GameState.add_item(item_drop, 1)
		var it_def: Dictionary = DataRegistry.items[item_drop] as Dictionary
		item_drop_name = str(it_def.get("name", item_drop))
	else:
		item_drop = ""

	var result: Dictionary = {
		"ok": true,
		"species_id": sid,
		"name": sname,
		"rarity": rarity,
		"length_cm": length_cm,
		"prev_best_cm": prev_best,
		"best_cm": length_cm if is_new_record else prev_best,
		"potch_awarded": potch_payout,
		"item_drop": item_drop,
		"item_drop_name": item_drop_name,
		"is_new_species": is_new_species,
		"is_new_record": is_new_record,
		"caught_count": get_caught_count(),
		"total_species": _species_list.size(),
		"spot_id": current_spot_id,
		"description": str(species.get("description", "")),
		"chef_note": str(species.get("chef_note", "")),
		"species": species,
	}
	_last_result = result
	fish_caught.emit(result)
	return result


func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.04, 0.08, 0.80)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(center)

	var modal: PanelContainer = PanelContainer.new()
	modal.custom_minimum_size = Vector2(960, 620)
	var modal_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.09, 0.14, 0.98), UITheme.BORDER_GOLD, 10, 3)
	modal_sb.content_margin_left = 22
	modal_sb.content_margin_right = 22
	modal_sb.content_margin_top = 16
	modal_sb.content_margin_bottom = 16
	modal.add_theme_stylebox_override("panel", modal_sb)
	center.add_child(modal)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	modal.add_child(root_vb)

	# --- HEADER ROW ---
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(head_hb)

	var dock_emblem: TextureRect = TextureRect.new()
	dock_emblem.custom_minimum_size = Vector2(40.0, 40.0)
	dock_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dock_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dock_emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dock_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ResourceLoader.exists(FISHING_KOI_EMBLEM_PATH):
		var koi_res: Resource = load(FISHING_KOI_EMBLEM_PATH)
		if koi_res is Texture2D:
			dock_emblem.texture = koi_res as Texture2D
	head_hb.add_child(dock_emblem)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	head_hb.add_child(title_vb)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_theme_constant_override("separation", 8)
	title_vb.add_child(title_row)

	_spot_title_lbl = UITheme.make_label("Silver-Weir Fishing", 19, UITheme.TEXT_GOLD)
	_spot_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spot_title_lbl.clip_text = true
	_spot_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_row.add_child(_spot_title_lbl)

	_spot_progress_lbl = UITheme.make_label("", 12, Color(0.48, 0.94, 1.0, 1.0))
	_spot_progress_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(_spot_progress_lbl)

	_spot_sub_lbl = UITheme.make_label("", 12, UITheme.TEXT_CREAM)
	_spot_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spot_sub_lbl.clip_text = true
	_spot_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_vb.add_child(_spot_sub_lbl)

	_tab_fish_btn = Button.new()
	_tab_fish_btn.text = "▶ Cast & Reel"
	_tab_fish_btn.focus_mode = Control.FOCUS_ALL
	UITheme.style_button(_tab_fish_btn, Color(0.38, 0.88, 0.96, 1.0))
	_tab_fish_btn.add_theme_font_size_override("font_size", 13)
	_tab_fish_btn.pressed.connect(func() -> void:
		_switch_tab("fish")
	)
	head_hb.add_child(_tab_fish_btn)

	_tab_log_btn = Button.new()
	_tab_log_btn.text = "◈ Angler's Log (0/16)"
	_tab_log_btn.focus_mode = Control.FOCUS_ALL
	UITheme.style_button(_tab_log_btn, UITheme.BORDER_GOLD)
	_tab_log_btn.add_theme_font_size_override("font_size", 13)
	_tab_log_btn.pressed.connect(func() -> void:
		_switch_tab("log")
	)
	head_hb.add_child(_tab_log_btn)

	_close_btn = Button.new()
	_close_btn.text = "Leave [ESC]"
	_close_btn.focus_mode = Control.FOCUS_ALL
	UITheme.style_button(_close_btn, UITheme.BORDER_CRIMSON)
	_close_btn.add_theme_font_size_override("font_size", 13)
	_close_btn.pressed.connect(close_fishing)
	head_hb.add_child(_close_btn)

	var rule: ColorRect = ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.84, 0.70, 0.34, 0.65)
	root_vb.add_child(rule)

	# --- TAB 1: CAST & REEL VIEW ---
	_fish_view = VBoxContainer.new()
	_fish_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fish_view.add_theme_constant_override("separation", 10)
	root_vb.add_child(_fish_view)

	var stage_stack: Control = Control.new()
	stage_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_stack.custom_minimum_size = Vector2(910, 388)
	_fish_view.add_child(stage_stack)

	_water_canvas = FishingWaterCanvas.new()
	_water_canvas.owner_game = self
	_water_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_water_canvas.gui_input.connect(_on_water_canvas_gui_input)
	stage_stack.add_child(_water_canvas)

	_build_result_card(stage_stack)

	var status_panel: PanelContainer = PanelContainer.new()
	var st_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.06, 0.09, 0.14, 0.94), Color(0.32, 0.70, 0.82, 0.85), 6, 1)
	st_sb.content_margin_left = 14
	st_sb.content_margin_right = 14
	st_sb.content_margin_top = 8
	st_sb.content_margin_bottom = 8
	status_panel.add_theme_stylebox_override("panel", st_sb)
	_fish_view.add_child(status_panel)

	_status_lbl = UITheme.make_label("Cast your line into the Silver-Weir when ready!", 16, Color(0.96, 0.94, 0.86, 1.0))
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_panel.add_child(_status_lbl)

	_action_bar = HBoxContainer.new()
	_action_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_bar.add_theme_constant_override("separation", 14)
	_fish_view.add_child(_action_bar)

	_primary_btn = Button.new()
	_primary_btn.custom_minimum_size = Vector2(260, 46)
	_primary_btn.focus_mode = Control.FOCUS_ALL
	UITheme.style_button(_primary_btn, UITheme.BORDER_GOLD)
	_primary_btn.add_theme_font_size_override("font_size", 15)
	_primary_btn.pressed.connect(_on_primary_btn_pressed)
	_primary_btn.button_down.connect(_on_primary_btn_down)
	_primary_btn.button_up.connect(_on_primary_btn_up)
	_action_bar.add_child(_primary_btn)

	_secondary_btn = Button.new()
	_secondary_btn.custom_minimum_size = Vector2(220, 46)
	_secondary_btn.focus_mode = Control.FOCUS_ALL
	UITheme.style_button(_secondary_btn, Color(0.38, 0.84, 0.94, 1.0))
	_secondary_btn.pressed.connect(_on_secondary_btn_pressed)
	_action_bar.add_child(_secondary_btn)

	# --- TAB 2: ANGLER'S LOG VIEW ---
	_log_view = VBoxContainer.new()
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_view.add_theme_constant_override("separation", 10)
	_log_view.visible = false
	root_vb.add_child(_log_view)

	_log_summary_lbl = UITheme.make_label("", 15, UITheme.TEXT_GOLD)
	_log_view.add_child(_log_summary_lbl)

	_log_scroll = ScrollContainer.new()
	_log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_scroll.custom_minimum_size = Vector2(900, 450)
	_log_view.add_child(_log_scroll)

	_log_grid = GridContainer.new()
	_log_grid.columns = 2
	_log_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_grid.add_theme_constant_override("h_separation", 12)
	_log_grid.add_theme_constant_override("v_separation", 10)
	_log_scroll.add_child(_log_grid)

	_wire_fishing_focus_neighbors()


func _build_result_card(parent_stack: Control) -> void:
	_result_panel = PanelContainer.new()
	_result_panel.set_anchors_preset(Control.PRESET_CENTER)
	_result_panel.offset_left = -360
	_result_panel.offset_right = 360
	_result_panel.offset_top = -176
	_result_panel.offset_bottom = 176
	var r_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.09, 0.08, 0.14, 0.98), UITheme.BORDER_GOLD, 10, 3)
	r_sb.content_margin_left = 22
	r_sb.content_margin_right = 22
	r_sb.content_margin_top = 18
	r_sb.content_margin_bottom = 16
	_result_panel.add_theme_stylebox_override("panel", r_sb)
	_result_panel.visible = false
	parent_stack.add_child(_result_panel)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 10)
	_result_panel.add_child(rvb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 16)
	rvb.add_child(top_hb)

	_result_icon = FishIconCanvas.new()
	_result_icon.custom_minimum_size = Vector2(148, 114)
	top_hb.add_child(_result_icon)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 5)
	top_hb.add_child(info_vb)

	var badges_hb: HBoxContainer = HBoxContainer.new()
	badges_hb.add_theme_constant_override("separation", 8)
	info_vb.add_child(badges_hb)

	_result_rarity_panel = PanelContainer.new()
	badges_hb.add_child(_result_rarity_panel)
	_result_rarity_lbl = UITheme.make_label("COMMON", 12, UITheme.TEXT_CREAM)
	_result_rarity_panel.add_child(_result_rarity_lbl)

	_result_new_species_badge = _make_badge_pill("★ NEW SPECIES!", Color(0.08, 0.25, 0.34, 0.98), Color(0.45, 0.96, 1.0, 1.0))
	badges_hb.add_child(_result_new_species_badge)

	_result_new_record_badge = _make_badge_pill("★ NEW RECORD!", Color(0.32, 0.20, 0.06, 0.98), Color(1.0, 0.86, 0.34, 1.0))
	badges_hb.add_child(_result_new_record_badge)

	_result_name_lbl = UITheme.make_label("", 25, UITheme.TEXT_GOLD)
	info_vb.add_child(_result_name_lbl)

	_result_size_lbl = UITheme.make_label("", 16, Color(0.74, 0.96, 1.0, 1.0))
	info_vb.add_child(_result_size_lbl)

	_result_reward_lbl = UITheme.make_label("", 15, Color(0.55, 0.96, 0.62, 1.0))
	info_vb.add_child(_result_reward_lbl)

	_result_desc_lbl = UITheme.make_label("", 14, UITheme.TEXT_CREAM)
	_result_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(_result_desc_lbl)

	var chef_box: PanelContainer = PanelContainer.new()
	var c_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.11, 0.08, 0.96), Color(0.86, 0.64, 0.32, 0.92), 6, 2)
	c_sb.content_margin_left = 14
	c_sb.content_margin_right = 14
	c_sb.content_margin_top = 8
	c_sb.content_margin_bottom = 8
	chef_box.add_theme_stylebox_override("panel", c_sb)
	rvb.add_child(chef_box)

	_result_chef_lbl = RichTextLabel.new()
	_result_chef_lbl.bbcode_enabled = true
	_result_chef_lbl.fit_content = true
	_result_chef_lbl.scroll_active = false
	_result_chef_lbl.custom_minimum_size = Vector2(640, 44)
	_result_chef_lbl.add_theme_font_size_override("normal_font_size", 14)
	_result_chef_lbl.add_theme_color_override("default_color", Color(0.96, 0.91, 0.80, 1.0))
	chef_box.add_child(_result_chef_lbl)


func _make_badge_pill(text: String, bg: Color, border: Color) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = UITheme.make_panel_style(bg, border, 6, 2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	var lbl: Label = UITheme.make_label(text, 12, border)
	pc.add_child(lbl)
	return pc


func _refresh_header() -> void:
	if not _ui_built:
		return
	var sm: Dictionary = _get_current_spot_meta()
	_spot_title_lbl.text = str(sm.get("name", "Silver-Weir Docks"))
	_spot_sub_lbl.text = str(sm.get("subtitle", ""))

	var spot_pool: Array[Dictionary] = get_spot_species(current_spot_id)
	var spot_caught: int = 0
	for sp in spot_pool:
		if GameState.has_flag("fish_caught_" + str(sp.get("id", ""))):
			spot_caught += 1
	_spot_progress_lbl.text = "Local: %d/%d" % [spot_caught, spot_pool.size()]
	_tab_log_btn.text = "◈ Angler's Log (%d/%d)" % [get_caught_count(), _species_list.size()]


func _switch_tab(tab_name: String) -> void:
	if current_state == State.WAITING or current_state == State.REELING:
		_reset_to_idle("Line reeled back in.")
	_active_tab = tab_name
	AudioManager.play_sfx("sfx_page_turn")
	_refresh_tabs()
	if visible:
		if _active_tab == "fish":
			call_deferred("_focus_primary_action")
		else:
			call_deferred("_focus_log_tab_header")


func _refresh_tabs() -> void:
	if not _ui_built:
		return
	var on_log: bool = (_active_tab == "log")
	_fish_view.visible = not on_log
	_log_view.visible = on_log
	UITheme.style_button(_tab_fish_btn, Color(0.45, 0.96, 1.0, 1.0) if not on_log else Color(0.42, 0.44, 0.50, 0.85))
	_tab_fish_btn.add_theme_font_size_override("font_size", 13)
	UITheme.style_button(_tab_log_btn, UITheme.BORDER_GOLD if on_log else Color(0.42, 0.44, 0.50, 0.85))
	_tab_log_btn.add_theme_font_size_override("font_size", 13)
	if on_log:
		_rebuild_anglers_log()
	_refresh_header()
	_wire_fishing_focus_neighbors()


func _rebuild_anglers_log() -> void:
	if _log_grid == null:
		return
	for child in _log_grid.get_children():
		child.queue_free()

	var total_caught: int = get_caught_count()
	var total_all: int = _species_list.size()
	var rar_caught: Dictionary = {"common": 0, "uncommon": 0, "rare": 0, "legendary": 0}
	var rar_total: Dictionary = {"common": 0, "uncommon": 0, "rare": 0, "legendary": 0}

	for sp in _species_list:
		var sid: String = str(sp.get("id", ""))
		var rar: String = str(sp.get("rarity", "common"))
		var is_caught: bool = GameState.has_flag("fish_caught_" + sid)
		rar_total[rar] = int(rar_total.get(rar, 0)) + 1
		if is_caught:
			rar_caught[rar] = int(rar_caught.get(rar, 0)) + 1

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rar_col: Color = RARITY_COLORS.get(rar, UITheme.BORDER_GOLD) as Color
		var border_c: Color = rar_col if is_caught else Color(0.28, 0.30, 0.38, 0.78)
		var bg_c: Color = Color(0.11, 0.11, 0.17, 0.95) if is_caught else Color(0.08, 0.08, 0.12, 0.88)
		var csb: StyleBoxFlat = UITheme.make_panel_style(bg_c, border_c, 8, 2 if is_caught else 1)
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 8
		csb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", csb)
		_log_grid.add_child(card)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var icon: FishIconCanvas = FishIconCanvas.new()
		icon.custom_minimum_size = Vector2(76, 62)
		icon.configure_from_species(sp, is_caught)
		hb.add_child(icon)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var top_line: HBoxContainer = HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 8)
		vb.add_child(top_line)

		var nm_lbl: Label = UITheme.make_label(str(sp.get("name", sid)) if is_caught else "???", 15, UITheme.TEXT_GOLD if is_caught else UITheme.TEXT_MUTED)
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_line.add_child(nm_lbl)

		var r_lbl: Label = UITheme.make_label(rar.to_upper(), 11, rar_col)
		top_line.add_child(r_lbl)

		var best_cm: float = get_best_length_cm(sid)
		var stat_txt: String = ""
		if is_caught:
			var drop_id: String = str(sp.get("item_drop", ""))
			var drop_str: String = ""
			if drop_id != "" and DataRegistry.items.has(drop_id):
				var it_d: Dictionary = DataRegistry.items[drop_id] as Dictionary
				drop_str = "  ·  Drop: %s" % str(it_d.get("name", drop_id))
			stat_txt = "Best: %.1f cm  ·  ~%d Potch%s" % [best_cm, int(sp.get("potch_value", 0)), drop_str]
		else:
			stat_txt = "Uncaught  ·  Size Range: %d–%d cm" % [int(sp.get("min_cm", 0)), int(sp.get("max_cm", 0))]
		var stat_lbl: Label = UITheme.make_label(stat_txt, 12, Color(0.56, 0.94, 1.0, 0.95) if is_caught else UITheme.TEXT_MUTED)
		vb.add_child(stat_lbl)

		var spot_names: Array[String] = []
		var spots_v: Variant = sp.get("spots", [])
		if typeof(spots_v) == TYPE_ARRAY:
			for sp_id_v in (spots_v as Array):
				var sp_id: String = str(sp_id_v)
				if _spots_meta.has(sp_id):
					var sm_d: Dictionary = _spots_meta[sp_id] as Dictionary
					spot_names.append(str(sm_d.get("name", sp_id)))
				else:
					spot_names.append(sp_id)
		var loc_lbl: Label = UITheme.make_label("Waters: %s" % ", ".join(spot_names), 11, Color(0.76, 0.80, 0.86, 0.86))
		loc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(loc_lbl)

		if is_caught:
			var chef_lbl: Label = UITheme.make_label("Chef Rowan: \"%s\"" % str(sp.get("chef_note", "")), 11, Color(0.95, 0.85, 0.65, 0.92))
			chef_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(chef_lbl)

	var master_note: String = "  ★ MASTER ANGLER OF THE SILVER-WEIR!" if (total_caught >= total_all and total_all > 0) else ""
	_log_summary_lbl.text = "Caught %d / %d Species  •  Common %d/%d  ·  Uncommon %d/%d  ·  Rare %d/%d  ·  Legendary %d/%d%s" % [
		total_caught, total_all,
		int(rar_caught["common"]), int(rar_total["common"]),
		int(rar_caught["uncommon"]), int(rar_total["uncommon"]),
		int(rar_caught["rare"]), int(rar_total["rare"]),
		int(rar_caught["legendary"]), int(rar_total["legendary"]),
		master_note,
	]


func _reset_to_idle(msg: String) -> void:
	current_state = State.IDLE
	_bite_active = false
	_holding_reel_key = false
	_holding_reel_mouse = false
	_holding_reel_btn = false
	_line_strain = 0.0
	_status_message = msg
	if _result_panel != null:
		_result_panel.visible = false
	_refresh_controls()
	if visible and _active_tab == "fish":
		call_deferred("_focus_primary_action")


func _begin_cast() -> void:
	_active_tab = "fish"
	if _fish_view != null:
		_fish_view.visible = true
	if _log_view != null:
		_log_view.visible = false
	if _result_panel != null:
		_result_panel.visible = false

	current_state = State.WAITING
	_bite_active = false
	_wait_timer = 0.0
	_wait_duration = randf_range(1.2, 2.8)
	_hooked_species = _roll_species_for_spot(current_spot_id)
	_status_message = "Line cast! Watch the bobber closely for ripples..."
	AudioManager.play_sfx("sfx_miss_whoosh")
	AudioManager.play_sfx("sfx_magic_water", -4.0)
	_spawn_splash(Vector2(455.0 * 0.92, 195.0), 46.0, Color(0.66, 0.96, 1.0, 0.85))
	_refresh_controls()
	if visible:
		call_deferred("_focus_primary_action")


func _trigger_bite() -> void:
	_bite_active = true
	_bite_flash_t = 0.0
	var diff: float = float(_hooked_species.get("difficulty", 0.30))
	_bite_window_left = clampf(1.70 - diff * 0.45, 1.15, 1.75)
	_status_message = "✦ BITE! PRESS [SPACE] or CLICK NOW!"
	AudioManager.play_sfx("sfx_magic_water")
	AudioManager.play_sfx("sfx_confirm")
	if _water_canvas != null:
		var w: float = _water_canvas.size.x
		var h: float = _water_canvas.size.y
		var bp: Vector2 = Vector2(w * 0.46, h * 0.22 + (h * 0.61) * 0.47)
		_spawn_splash(bp, 78.0, Color(1.0, 0.94, 0.62, 0.96))
		_spawn_splash(bp, 52.0, Color(0.45, 0.96, 1.0, 0.95))
	_refresh_controls()


func _begin_reeling() -> void:
	current_state = State.REELING
	_bite_active = false
	var diff: float = float(_hooked_species.get("difficulty", 0.30))
	_reel_progress = 18.0
	_tension = 0.48
	_sweet_center = 0.50
	_sweet_width = clampf(0.36 - diff * 0.14, 0.21, 0.35)
	_sweet_phase = randf() * TAU
	_line_strain = 0.0
	_in_sweet_spot = true
	_holding_reel_key = false
	_holding_reel_mouse = false
	_holding_reel_btn = false
	_status_message = "Hooked! Hold [SPACE] or Click to reel—keep tension in the glowing sweet zone!"
	AudioManager.play_sfx("sfx_crit_hit", -3.0)
	_refresh_controls()
	if visible:
		call_deferred("_focus_primary_action")


func _show_result_card(res: Dictionary) -> void:
	current_state = State.RESULT
	_holding_reel_key = false
	_holding_reel_mouse = false
	_holding_reel_btn = false
	_status_message = "Landed %s (%.1f cm)! +%d Potch!" % [str(res.get("name", "Catch")), float(res.get("length_cm", 0.0)), int(res.get("potch_awarded", 0))]

	var rar: String = str(res.get("rarity", "common"))
	var rar_col: Color = RARITY_COLORS.get(rar, UITheme.BORDER_GOLD) as Color
	var rar_bg: Color = RARITY_BG_COLORS.get(rar, Color(0.14, 0.14, 0.20, 0.94)) as Color
	if rar == "legendary" or rar == "rare" or bool(res.get("is_new_species", false)):
		AudioManager.play_sfx("sfx_level_up")
	else:
		AudioManager.play_sfx("sfx_coin")
		AudioManager.play_sfx("sfx_magic_water", -5.0)

	if _result_panel != null:
		var sp_d: Dictionary = res.get("species", {}) as Dictionary
		_result_icon.configure_from_species(sp_d, true)

		var rp_sb: StyleBoxFlat = UITheme.make_panel_style(rar_bg, rar_col, 6, 2)
		rp_sb.content_margin_left = 10
		rp_sb.content_margin_right = 10
		rp_sb.content_margin_top = 2
		rp_sb.content_margin_bottom = 2
		_result_rarity_panel.add_theme_stylebox_override("panel", rp_sb)
		_result_rarity_lbl.text = rar.to_upper()
		_result_rarity_lbl.add_theme_color_override("font_color", rar_col)

		_result_new_species_badge.visible = bool(res.get("is_new_species", false))
		_result_new_record_badge.visible = bool(res.get("is_new_record", false))
		_result_name_lbl.text = str(res.get("name", ""))

		var prev_b: float = float(res.get("prev_best_cm", 0.0))
		var cur_len: float = float(res.get("length_cm", 0.0))
		if prev_b > 0.0:
			_result_size_lbl.text = "Length: %.1f cm  (Previous Best: %.1f cm)" % [cur_len, prev_b]
		else:
			_result_size_lbl.text = "Length: %.1f cm  (First specimen logged!)" % cur_len

		var drop_name: String = str(res.get("item_drop_name", ""))
		var reward_str: String = "+%d Potch" % int(res.get("potch_awarded", 0))
		if drop_name != "":
			reward_str += "   •   Bonus Item: +1 %s" % drop_name
		_result_reward_lbl.text = reward_str
		_result_desc_lbl.text = str(res.get("description", ""))
		_result_chef_lbl.text = "[color=#f5d070][b]Chef Rowan Emberkettle:[/b][/color] [i]\"%s\"[/i]" % str(res.get("chef_note", ""))
		_result_panel.visible = true

	_refresh_header()
	_refresh_controls()
	if visible and _active_tab == "fish":
		call_deferred("_focus_primary_action")


func _refresh_controls() -> void:
	if not _ui_built:
		return
	_status_lbl.text = _status_message
	match current_state:
		State.IDLE:
			_primary_btn.text = "▶ Cast Line [SPACE]"
			UITheme.style_button(_primary_btn, UITheme.BORDER_GOLD)
			_secondary_btn.text = "◈ Angler's Log (%d/%d)" % [get_caught_count(), _species_list.size()]
			_secondary_btn.visible = true
		State.WAITING:
			if _bite_active:
				_primary_btn.text = "★ HOOK NOW! [SPACE]"
				UITheme.style_button(_primary_btn, Color(1.0, 0.84, 0.28, 1.0))
			else:
				_primary_btn.text = "• Waiting for Bite..."
				UITheme.style_button(_primary_btn, Color(0.40, 0.72, 0.86, 1.0))
			_secondary_btn.text = "Pull Back Line [ESC]"
			_secondary_btn.visible = true
		State.REELING:
			_primary_btn.text = "▶ HOLD TO REEL [SPACE]"
			UITheme.style_button(_primary_btn, Color(0.32, 0.90, 0.62, 1.0))
			_primary_btn.add_theme_font_size_override("font_size", 15)
			_secondary_btn.text = "Cut Line [ESC]"
			_secondary_btn.visible = true
		State.RESULT:
			_primary_btn.text = "▶ Cast Again [SPACE]"
			UITheme.style_button(_primary_btn, UITheme.BORDER_GOLD)
			_secondary_btn.text = "◈ View Angler's Log"
			_secondary_btn.visible = true


func _spawn_splash(pos: Vector2, max_radius: float, col: Color) -> void:
	_splash_rings.append({
		"pos": pos,
		"age": 0.0,
		"max_age": 0.75,
		"max_radius": max_radius,
		"color": col,
	})


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta

	# Advance ripple rings
	for i in range(_splash_rings.size() - 1, -1, -1):
		var ring: Dictionary = _splash_rings[i]
		var next_age: float = float(ring["age"]) + delta
		ring["age"] = next_age
		if next_age >= float(ring["max_age"]):
			_splash_rings.remove_at(i)

	if current_state == State.WAITING:
		if not _bite_active:
			_wait_timer += delta
			if _wait_timer >= _wait_duration:
				_trigger_bite()
		else:
			_bite_flash_t += delta
			_bite_window_left -= delta
			if _bite_window_left <= 0.0:
				AudioManager.play_sfx("sfx_flee")
				_reset_to_idle("Too slow! The catch slipped off the hook—cast again!")
	elif current_state == State.REELING:
		_step_reeling(delta)

	if _water_canvas != null and _active_tab == "fish":
		_water_canvas.queue_redraw()


func _step_reeling(delta: float) -> void:
	var diff: float = float(_hooked_species.get("difficulty", 0.30))
	var t_spd: float = float(_hooked_species.get("tension_speed", 1.0))

	# Smoothly oscillating fish movement of the sweet zone
	_sweet_phase += delta * (1.25 + t_spd * 0.85)
	var wave: float = sin(_sweet_phase) * 0.20 + sin(_sweet_phase * 2.3 + 1.1) * (0.09 + diff * 0.07)
	_sweet_center = clampf(0.50 + wave, 0.22, 0.78)

	var reeling_held: bool = _holding_reel_key or _holding_reel_mouse or _holding_reel_btn
	var surge_pull: float = maxf(0.0, sin(_sweet_phase * 1.7)) * (0.14 + diff * 0.16)
	if reeling_held:
		_tension += (0.58 + t_spd * 0.14 + surge_pull) * delta
	else:
		_tension -= (0.52 + t_spd * 0.08) * delta
	_tension = clampf(_tension, 0.0, 1.0)

	var sw_min: float = _sweet_center - _sweet_width * 0.5
	var sw_max: float = _sweet_center + _sweet_width * 0.5
	_in_sweet_spot = (_tension >= sw_min and _tension <= sw_max)

	if _in_sweet_spot:
		var gain_rate: float = (27.0 if reeling_held else 20.0) - diff * 7.5
		_reel_progress += maxf(11.0, gain_rate) * delta
		_line_strain = maxf(0.0, _line_strain - delta * 0.85)
	else:
		if _tension >= 0.90:
			_line_strain += (0.72 + diff * 0.42) * delta
			_reel_progress += 5.0 * delta
		elif _tension <= 0.08:
			_reel_progress -= (11.0 + diff * 6.0) * delta
			_line_strain = maxf(0.0, _line_strain - delta * 0.6)
		else:
			# Outside sweet spot but safe tension: steady slow progress
			_reel_progress += 4.5 * delta
			_line_strain = maxf(0.0, _line_strain - delta * 0.35)

	if _line_strain >= 1.0:
		AudioManager.play_sfx("sfx_error")
		_reset_to_idle("SNAP! The line broke under tension—ease off when the bar turns red!")
		return
	if _reel_progress <= 0.0:
		AudioManager.play_sfx("sfx_flee")
		_reset_to_idle("The line went slack and the fish darted away! Cast again!")
		return
	if _reel_progress >= 100.0:
		_reel_progress = 100.0
		var min_cm: float = float(_hooked_species.get("min_cm", 20.0))
		var max_cm: float = float(_hooked_species.get("max_cm", 50.0))
		var length_cm: float = _roll_length_cm(min_cm, max_cm)
		var res: Dictionary = _record_catch(_hooked_species, length_cm)
		_show_result_card(res)


func _on_water_canvas_gui_input(event: InputEvent) -> void:
	if not visible or _active_tab != "fish":
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_action_press(true)
			else:
				_holding_reel_mouse = false


func _on_primary_btn_pressed() -> void:
	if current_state == State.REELING:
		return
	_handle_action_press(false)


func _on_primary_btn_down() -> void:
	if current_state == State.REELING:
		_holding_reel_btn = true


func _on_primary_btn_up() -> void:
	_holding_reel_btn = false


func _on_secondary_btn_pressed() -> void:
	match current_state:
		State.IDLE, State.RESULT:
			_switch_tab("log")
		State.WAITING, State.REELING:
			AudioManager.play_sfx("sfx_cancel")
			_reset_to_idle("Reeled the empty line back to the dock.")


func _handle_action_press(from_mouse: bool) -> void:
	match current_state:
		State.IDLE:
			_begin_cast()
		State.WAITING:
			if _bite_active:
				_begin_reeling()
			else:
				AudioManager.play_sfx("sfx_cancel")
				_reset_to_idle("Pulled too early! Wait for the bobber to plunge and flash BITE!")
		State.REELING:
			if from_mouse:
				_holding_reel_mouse = true
			else:
				_holding_reel_key = true
		State.RESULT:
			_begin_cast()


func _wire_fishing_focus_neighbors() -> void:
	if not _ui_built:
		return
	var header_btns: Array[Button] = [_tab_fish_btn, _tab_log_btn, _close_btn]
	var hcount: int = header_btns.size()
	var on_log: bool = (_active_tab == "log")
	for i in range(hcount):
		var cur: Button = header_btns[i]
		if cur == null or not is_instance_valid(cur):
			continue
		var prev_b: Button = header_btns[(i - 1 + hcount) % hcount]
		var next_b: Button = header_btns[(i + 1) % hcount]
		cur.focus_neighbor_left = cur.get_path_to(prev_b)
		cur.focus_neighbor_right = cur.get_path_to(next_b)
		if on_log:
			cur.focus_neighbor_top = cur.get_path_to(cur)
			cur.focus_neighbor_bottom = cur.get_path_to(cur)
		elif _primary_btn != null and is_instance_valid(_primary_btn):
			cur.focus_neighbor_top = cur.get_path_to(_primary_btn)
			cur.focus_neighbor_bottom = cur.get_path_to(_primary_btn)

	if _primary_btn != null and is_instance_valid(_primary_btn) and _secondary_btn != null and is_instance_valid(_secondary_btn):
		_primary_btn.focus_neighbor_left = _primary_btn.get_path_to(_secondary_btn)
		_primary_btn.focus_neighbor_right = _primary_btn.get_path_to(_secondary_btn)
		_primary_btn.focus_neighbor_top = _primary_btn.get_path_to(_tab_fish_btn)
		_primary_btn.focus_neighbor_bottom = _primary_btn.get_path_to(_primary_btn)

		_secondary_btn.focus_neighbor_left = _secondary_btn.get_path_to(_primary_btn)
		_secondary_btn.focus_neighbor_right = _secondary_btn.get_path_to(_primary_btn)
		_secondary_btn.focus_neighbor_top = _secondary_btn.get_path_to(_tab_log_btn)
		_secondary_btn.focus_neighbor_bottom = _secondary_btn.get_path_to(_secondary_btn)


func _focus_primary_action() -> void:
	if not is_inside_tree() or not visible or _active_tab != "fish":
		return
	if _primary_btn != null and is_instance_valid(_primary_btn) and _primary_btn.is_inside_tree() and _primary_btn.is_visible_in_tree():
		_primary_btn.grab_focus()


func _focus_log_tab_header() -> void:
	if not is_inside_tree() or not visible or _active_tab != "log":
		return
	if _tab_log_btn != null and is_instance_valid(_tab_log_btn) and _tab_log_btn.is_inside_tree() and _tab_log_btn.is_visible_in_tree():
		_tab_log_btn.grab_focus()


func _mark_input_handled() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _get_focus_owner_safe() -> Control:
	if not is_inside_tree() or get_viewport() == null:
		return null
	var owner_ctrl: Control = get_viewport().gui_get_focus_owner()
	if owner_ctrl != null and is_instance_valid(owner_ctrl):
		return owner_ctrl
	return null


func _is_key_pressed(event: InputEvent, key_code: Key, allow_modifiers: bool = false) -> bool:
	if not (event is InputEventKey):
		return false
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed:
		return false
	if not allow_modifiers and (ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed):
		return false
	return ke.keycode == key_code or ke.physical_keycode == key_code


func _is_joy_pressed(event: InputEvent, btn: JoyButton) -> bool:
	if not (event is InputEventJoypadButton):
		return false
	var jb: InputEventJoypadButton = event as InputEventJoypadButton
	return jb.pressed and jb.button_index == btn


func _scroll_log_by(delta_y: int) -> void:
	if _log_scroll == null or not is_instance_valid(_log_scroll):
		return
	_log_scroll.scroll_vertical = maxi(0, _log_scroll.scroll_vertical + delta_y)


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return

	# 1. Primary Accept / Cast / Hook / Hold-to-Reel (Keyboard + Gamepad A + ui_accept)
	var is_accept_event: bool = false
	var is_accept_pressed: bool = false
	var is_accept_released: bool = false
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if (
			ke.keycode == KEY_SPACE
			or ke.physical_keycode == KEY_SPACE
			or ke.keycode == KEY_ENTER
			or ke.physical_keycode == KEY_ENTER
			or ke.keycode == KEY_KP_ENTER
			or ke.physical_keycode == KEY_KP_ENTER
			or ke.keycode == KEY_Z
			or ke.physical_keycode == KEY_Z
		):
			is_accept_event = true
			is_accept_pressed = ke.pressed
			is_accept_released = not ke.pressed
	elif event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if jb.button_index == JOY_BUTTON_A:
			is_accept_event = true
			is_accept_pressed = jb.pressed
			is_accept_released = not jb.pressed
	if not is_accept_event:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			is_accept_event = true
			is_accept_pressed = true
		elif event.is_action_released("ui_accept") or event.is_action_released("interact"):
			is_accept_event = true
			is_accept_released = true

	if is_accept_event:
		if is_accept_released:
			_holding_reel_key = false
		elif is_accept_pressed and not event.is_echo():
			var focus_owner: Control = _get_focus_owner_safe()
			if _active_tab == "log":
				if focus_owner == _close_btn:
					close_fishing()
				else:
					_switch_tab("fish")
			elif current_state == State.WAITING or current_state == State.REELING:
				# Never focus-trap active bite/reel timing!
				_handle_action_press(false)
			else:
				if focus_owner == _secondary_btn:
					_on_secondary_btn_pressed()
				elif focus_owner == _tab_log_btn:
					_switch_tab("log")
				elif focus_owner == _close_btn:
					close_fishing()
				else:
					_handle_action_press(false)
		_mark_input_handled()
		return

	# 2. Cancel / Pull Line / Leave Dock (Esc / Backspace / X / ui_cancel / Gamepad B)
	var is_cancel: bool = (
		not event.is_echo()
		and (
			event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("cancel")
			or _is_key_pressed(event, KEY_ESCAPE, true)
			or _is_key_pressed(event, KEY_BACKSPACE, true)
			or _is_key_pressed(event, KEY_X, false)
			or _is_joy_pressed(event, JOY_BUTTON_B)
		)
	)
	if is_cancel:
		if current_state == State.WAITING or current_state == State.REELING:
			AudioManager.play_sfx("sfx_cancel")
			_reset_to_idle("Reeled the line back in.")
		elif _active_tab == "log":
			_switch_tab("fish")
		else:
			close_fishing()
		_mark_input_handled()
		return

	# 3. Toggle Cast & Reel <-> Angler's Log (L / Tab / Gamepad Y / LB / RB)
	if (
		not event.is_echo()
		and (
			_is_key_pressed(event, KEY_L, false)
			or _is_key_pressed(event, KEY_TAB, true)
			or _is_joy_pressed(event, JOY_BUTTON_Y)
			or _is_joy_pressed(event, JOY_BUTTON_LEFT_SHOULDER)
			or _is_joy_pressed(event, JOY_BUTTON_RIGHT_SHOULDER)
		)
	):
		_switch_tab("log" if _active_tab == "fish" else "fish")
		_mark_input_handled()
		return

	# 4. Angler's Log keyboard & gamepad scrolling
	if _active_tab == "log":
		if _is_key_pressed(event, KEY_UP, true) or _is_key_pressed(event, KEY_W, false) or _is_joy_pressed(event, JOY_BUTTON_DPAD_UP) or event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
			_scroll_log_by(-64)
			_mark_input_handled()
			return
		if _is_key_pressed(event, KEY_DOWN, true) or _is_key_pressed(event, KEY_S, false) or _is_joy_pressed(event, JOY_BUTTON_DPAD_DOWN) or event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
			_scroll_log_by(64)
			_mark_input_handled()
			return
		if _is_key_pressed(event, KEY_PAGEUP, true):
			_scroll_log_by(-240)
			_mark_input_handled()
			return
		if _is_key_pressed(event, KEY_PAGEDOWN, true):
			_scroll_log_by(240)
			_mark_input_handled()
			return

	# 5. Prevent focus wandering during active waiting/reeling & recover lost focus when idle
	if (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
	):
		if _active_tab == "fish" and (current_state == State.WAITING or current_state == State.REELING):
			_mark_input_handled()
			return
		var cur_focus: Control = _get_focus_owner_safe()
		if cur_focus == null or not cur_focus.is_visible_in_tree() or not is_ancestor_of(cur_focus):
			if _active_tab == "fish":
				_focus_primary_action()
			else:
				_focus_log_tab_header()
			_mark_input_handled()
			return

	if event is InputEventKey:
		var ke_map: InputEventKey = event as InputEventKey
		if ke_map.pressed and not ke_map.echo:
			if ke_map.keycode in [KEY_F, KEY_M, KEY_H]:
				_mark_input_handled()
				return
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_holding_reel_mouse = false
			_holding_reel_btn = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return
	# Swallow remaining overworld movement/menu/map actions while the dock modal is open
	if (
		event.is_action_pressed("move_up")
		or event.is_action_pressed("move_down")
		or event.is_action_pressed("move_left")
		or event.is_action_pressed("move_right")
		or event.is_action_pressed("menu")
		or event.is_action_pressed("map_toggle")
	):
		_mark_input_handled()
