extends Node2D
## Playable 2D Tilemap Exploration Scene for all 34 maps (Overworld, Towns, Dungeons, 4-Tier Fortress Alabaster).

const TILE_SIZE: int = 48
const MOVE_SPEED: float = 220.0
const SPRINT_MULT: float = 1.38

const SOLID_TILES: Array[int] = [4, 8, 9, 10, 12, 13, 14, 16, 17, 22, 24, 25, 27]
const PATH_TILES: Array[int] = [2, 3, 5, 6, 7, 11, 15]
# Retro Diffusion 4x4 48x48 layout: row 0=Up, 1=Right, 2=Down, 3=Left.
# Internal _facing encoding: 0=Down, 1=Left, 2=Right, 3=Up.
const RD_FACING_ROWS: Array[int] = [2, 3, 1, 0]

const FORTRESS_WINGS: Array[String] = [
	"fortress_courtyard",
	"fortress_great_hall",
	"fortress_market_wing",
	"fortress_docks_garden",
]
const FORTRESS_ATMO_FLAG: String = "fortress_atmosphere_mode"
const FORTRESS_ATMO_DAWN: int = 0
const FORTRESS_ATMO_NOON: int = 1
const FORTRESS_ATMO_DUSK: int = 2
const SNOW_MAPS: Array[String] = [
	"frostwatch_village",
	"wolf_ridge_trail",
	"glacier_sanctum",
	"ironcrown_outskirts",
]
const EMBER_MAPS: Array[String] = [
	"red_lantern_camp",
	"cinderpeak_mines",
	"ember_foundry_depths",
]
const FIREFLY_MAPS: Array[String] = [
	"willow_shrine",
	"whispering_woods",
	"fortress_docks_garden",
	"mirefen_outpost",
	"mist_marsh_ruins",
]
const ATMO_EMBER_MAPS: Array[String] = [
	"red_lantern_camp",
	"cinderpeak_mines",
	"ember_foundry_depths",
]
const ATMO_GOLDEN_MAPS: Array[String] = [
	"willow_shrine",
	"fortress_docks_garden",
]
const ATMO_ALPINE_MAPS: Array[String] = [
	"frostwatch_village",
	"wolf_ridge_trail",
	"glacier_sanctum",
	"ironcrown_outskirts",
]
const ATMO_TWILIGHT_MAPS: Array[String] = [
	"mirefen_outpost",
	"mist_marsh_ruins",
	"plague_catacombs",
	"ironcrown_palace",
	"vault_of_covenants",
]
const WAR_FRONTLINE_MAPS: Array[String] = [
	"iron_pass_fort",
	"brassgate_citadel",
	"ironcrown_outskirts",
	"emerald_bridge",
]
const FISHING_MAPS: Array[String] = [
	"fortress_docks_garden",
	"sunhaven_docks",
	"silverweir_ferry_crossing",
	"corsair_cove",
]
const WILDLIFE_GULL_MAPS: Array[String] = [
	"sunhaven_port",
	"sunhaven_docks",
	"fortress_courtyard",
	"fortress_docks_garden",
	"corsair_cove",
	"silverweir_ferry_crossing",
]
const WILDLIFE_FIREFLY_MAPS: Array[String] = [
	"willow_shrine",
	"whispering_woods",
	"mist_marsh_ruins",
]
const WILDLIFE_LEAF_MAPS: Array[String] = [
	"greenhollow_village",
	"cedarvale_town",
	"border_watch_road",
]
const NPC_STROLL_MAP_TYPES: Array[String] = [
	"town",
	"village",
	"city",
	"port",
	"outpost",
	"camp",
	"castle",
	"fortress",
	"palace",
	"shrine",
]
const NPC_STATIONARY_ROLES: Array[String] = [
	"guard",
	"sentry",
	"warden",
	"lore",
	"echo",
	"dockmaster",
	"teleporter",
	"ferryman",
	"quartermaster",
	"archivist",
	"caretaker",
	"lockkeeper",
	"clerk",
	"cook",
	"smith",
	"watcher",
	"recruiter",
]
const FishingMiniGameScript = preload("res://src/castle/FishingMiniGame.gd")

const MAX_FOLLOWERS: int = 3
const TRAIL_SAMPLE_DIST: float = 4.0
const FOLLOWER_SAMPLE_STEP: int = 9
const MAX_TRAIL_SAMPLES: int = 96

const FADE_CURTAIN_LAYER: int = 90
const PORTAL_FADE_OUT_SEC: float = 0.16
const PORTAL_FADE_IN_SEC: float = 0.22

const MEDAL_TOAST_LAYER: int = 65
const MEDAL_TOAST_SLIDE_IN_SEC: float = 0.32
const MEDAL_TOAST_HOLD_SEC: float = 2.48
const MEDAL_TOAST_FADE_OUT_SEC: float = 0.40

const LOCATION_RIBBON_LAYER: int = 24
const LOCATION_RIBBON_FADE_IN_SEC: float = 0.30
const LOCATION_RIBBON_HOLD_SEC: float = 1.40
const LOCATION_RIBBON_FADE_OUT_SEC: float = 0.30

const AMBIENT_BARK_LAYER: int = 18
const AMBIENT_BARK_RADIUS_TILES: float = 3.5
const AMBIENT_BARK_GLOBAL_COOLDOWN_SEC: float = 6.5
const AMBIENT_BARK_STAR_COOLDOWN_SEC: float = 22.0
const AMBIENT_BARK_FADE_IN_SEC: float = 0.25
const AMBIENT_BARK_HOLD_SEC: float = 2.80
const AMBIENT_BARK_FADE_OUT_SEC: float = 0.35
const AMBIENT_BARK_MAX_WIDTH: float = 340.0
const AMBIENT_BARK_VIEWPORT_W: float = 1280.0
const AMBIENT_BARK_VIEWPORT_H: float = 720.0

const FOOTSTEP_INTERVAL_SEC: float = 0.34
const SPRINT_FOOTSTEP_INTERVAL_SEC: float = 0.24
const FOOTSTEP_VOLUME_OFFSET_DB: float = -7.0
const STONE_FOOTSTEP_TILES: Array[int] = [3, 5, 6, 7, 11, 15]
const STONE_FOOTSTEP_BIOMES: Array[String] = ["castle", "ruins", "city", "palace", "mountain", "port"]
const WARM_LIT_MAP_TYPES: Array[String] = ["dungeon", "castle", "fortress", "palace", "shrine", "camp"]
const TOWN_LIT_MAP_TYPES: Array[String] = ["town", "village", "city", "port", "outpost"]

const CHAPTER_CAMPFIRE_SCENES: Dictionary = {
	"ch00_prologue": "dlg_ch00_prologue_campfire",
	"ch01_willow_pact": "dlg_ch01_willow_pact_campfire",
	"ch02_sunken_seals": "dlg_ch02_sunken_seals_campfire",
	"ch03_sunhaven_betrayal": "dlg_ch03_sunhaven_betrayal_campfire",
	"ch04_the_ashen_banner": "dlg_ch04_the_ashen_banner_campfire",
	"ch05_senate_of_vipers": "dlg_ch05_senate_of_vipers_campfire",
	"ch06_mist_of_mirefen": "dlg_ch06_mist_of_mirefen_campfire",
	"ch07_bell_of_highspire": "dlg_ch07_bell_of_highspire_campfire",
	"ch08_iron_and_ember": "dlg_ch08_iron_and_ember_campfire",
	"ch09_crown_of_blood": "dlg_ch09_crown_of_blood_campfire",
	"ch10_scourge_of_malakor": "dlg_ch10_campfire_council",
	"ch16_eve_of_ironcrown": "dlg_ch16_stargazers_vigil",
}

const DUNGEON_LOW_HP_WARN_RATIO: float = 0.60
const ENCOUNTER_SAFE_RADIUS_PX: float = 192.0  # 4 tiles around portals & Save Crystals
const PEACEFUL_HUB_MAPS: Array[String] = [
	"red_lantern_camp",
	"corsair_cove",
	"silverweir_ferry_crossing",
]

# Inner-chamber sanctum trigger bounds for boss dungeons so entering a dungeon lets Kaelen
# explore the outer hall, loot chests, and touch the Save Crystal (◇) before the boss fires.
const DUNGEON_BOSS_SANCTUMS: Dictionary = {
	"sunken_reliquary": {
		"chapter_id": "ch02_sunken_seals",
		"dialogue_id": "dlg_ch02_sunken_seals",
		"min_x": 16,
		"max_x": 25,
		"min_y": 8,
		"max_y": 15,
		"warn_title": "⚠ Sunken Reliquary — Wounded Party",
		"warn_body": "A powerful guardian waits east past the Save Crystal (◇). Heal & save before entering the central sanctum!",
		"arrive_title": "✦ Sunken Reliquary",
		"arrive_body": "Explore the outer ruins and touch the Save Crystal (◇) before stepping east into the central sanctum.",
	},
	"glacier_sanctum": {
		"chapter_id": "ch14_glacier_sanctum",
		"dialogue_id": "dlg_ch14_glacier_sanctum",
		"min_x": 12,
		"max_x": 23,
		"min_y": 4,
		"max_y": 6,
		"warn_title": "⚠ Glacier Sanctum — Wounded Party",
		"warn_body": "The Glacier Archon awaits at the northern inner altar. Restore at the Save Crystal (◇) before ascending!",
		"arrive_title": "✦ Glacier Sanctum",
		"arrive_body": "Explore the frozen halls and touch the Save Crystal (◇) to the north before stepping onto the inner altar.",
	},
	"vault_of_covenants": {
		"chapter_id": "ch18_vault_of_covenants",
		"dialogue_id": "dlg_ch18_covenant_confrontation",
		"min_x": 10,
		"max_x": 25,
		"min_y": 2,
		"max_y": 5,
		"warn_title": "⚠ Vault of Covenants — Final Battle Ahead",
		"warn_body": "The Shattered Covenant awaits at the northern altar. Touch the Save Crystal (◇) at the altar steps first!",
		"arrive_title": "✦ Vault of Covenants",
		"arrive_body": "Ascend the starlit causeway, restore at the Save Crystal (◇), and step onto the northern altar to face the Covenant.",
	},
}

const WORLD_MAP_PINS: Array[String] = [
	"red_lantern_camp",
	"willow_shrine",
	"greenhollow_village",
	"sunhaven_port",
	"silverweir_ferry_crossing",
	"corsair_cove",
	"fortress_courtyard",
	"cedarvale_town",
	"orenthia_senate_city",
	"emerald_bridge",
	"mirefen_outpost",
	"highspire_abbey",
	"brassgate_citadel",
	"iron_pass_fort",
	"frostwatch_village",
	"ironcrown_outskirts",
]

const WORLD_MAP_SHORT_LABELS: Dictionary = {
	"orenthia_senate_city": "Orenthia",
	"emerald_bridge": "Emerald Bridge",
	"red_lantern_camp": "Red Lantern",
	"greenhollow_village": "Greenhollow",
	"silverweir_ferry_crossing": "Ferry Crossing",
	"sunhaven_port": "Sunhaven",
	"corsair_cove": "Corsair Cove",
	"willow_shrine": "Willow Shrine",
	"fortress_courtyard": "Fortress Alabaster",
	"mirefen_outpost": "Mirefen",
	"cedarvale_town": "Cedarvale",
	"highspire_abbey": "Highspire",
	"brassgate_citadel": "Brassgate",
	"iron_pass_fort": "Iron Pass",
	"frostwatch_village": "Frostwatch",
	"ironcrown_outskirts": "Ironcrown",
}

var map_id: String = "red_lantern_camp"
var map_meta: Dictionary = {}
var blueprint: Dictionary = {}
var width: int = 24
var height: int = 18
var collision_grid: Array = []   # [y][x] bool (true = blocked)
var ground_grid: Array = []      # [y][x] int tile index
var prop_grid: Array = []        # [y][x] int prop tile index (-1 if none)

var _tile_layer: Node2D
var _depth_overlay: MapDepthOverlay = null
var _fortress_decor_layer: Node2D
var _entity_layer: Node2D
var _ambient_glow_layer: AmbientGlowLayer = null
var _ambient_wildlife_layer: AmbientWildlifeLayer = null
var _fortress_atmo_overlay: FortressAtmosphereOverlay = null
var _fortress_world_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var _restore_pulse_node: Node2D = null
var _restore_pulse_tween: Tween = null
var _npc_breath_t: float = 0.0
var _fortress_lantern_tiles: Array[Vector2i] = []
var _current_biome: String = "meadow"
var _tileset_texture: Texture2D = null
var _water_shimmer_mat: ShaderMaterial = null
var _atmosphere_layer: CanvasLayer = null
var _atmosphere_rect: ColorRect = null
var _atmosphere_profile: String = "default"
var _active_particle_mode: String = ""
var _player_node: Node2D
var _player_sprite: Sprite2D
var _camera: Camera2D
var _player_pos: Vector2 = Vector2(480, 480)
var _last_stepped_tile: Vector2i = Vector2i(-1, -1)
var _facing: int = 0   # 0=down, 1=left, 2=right, 3=up
var _anim_t: float = 0.0
var _step_counter: float = 0.0
var _encounter_threshold: float = 420.0
var _footstep_timer: float = 0.0
var _last_footstep_sfx: String = ""
var _ui_locked: bool = false
var _ending_transitioning: bool = false

# Top-Layer Obsidian Portal Fade Curtain
var _fade_curtain_layer: CanvasLayer = null
var _fade_curtain_rect: ColorRect = null
var _fade_curtain_tween: Tween = null
var _map_transitioning: bool = false

# Active Party Follower Train (up to 3 companions behind leader)
var _followers: Array[Dictionary] = []
var _trail_positions: Array[Vector2] = []
var _trail_facings: Array[int] = []
var _last_trail_pos: Vector2 = Vector2.ZERO
var _last_safe_pos: Vector2 = Vector2.ZERO
var _portal_lock_toast_cooldown: float = 0.0
var _dungeon_sanctum_notice_shown: bool = false
var _last_leader_id: String = ""

# Dynamic Entities
var _npcs: Array[Dictionary] = []
var _portals: Array[Dictionary] = []
var _chests: Array[Dictionary] = []
var _facilities: Array[Dictionary] = []
var _quest_markers: Array[Dictionary] = []
var _puzzles: Array[Dictionary] = []
var _puzzle_switches: Array[Dictionary] = []
var _secret_chests: Array[Dictionary] = []
var _plaques: Array[Dictionary] = []
var _base_occupied_tiles: Dictionary = {}
var _talk_counts: Dictionary = {}

# HUD & Overlays
var _hud_layer: CanvasLayer
var _loc_lbl: Label
var _obj_lbl: Label
var _stats_lbl: Label
var _interact_pill: PanelContainer = null
var _interact_pill_style: StyleBoxFlat = null
var _interact_hint: Label
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_serial: int = 0
var _minimap_panel: PanelContainer
var _minimap: MinimapCanvas
var _minimap_legend_lbl: RichTextLabel = null
var _minimap_visible: bool = true
var _top_right_hud_stack: VBoxContainer = null
var _quest_tracker_pill: PanelContainer = null
var _quest_tracker_title_lbl: Label = null
var _quest_tracker_hint_lbl: Label = null
var _chatter_panel: PanelContainer
var _chatter_portrait: TextureRect
var _chatter_portrait_frame: PanelContainer
var _chatter_speaker_lbl: Label
var _chatter_sub_lbl: Label
var _chatter_body_lbl: RichTextLabel
var _dialogue_box: DialogueBox
var _pause_menu: PauseMenu
var _facility_ui: CastleFacilityUI
var _fishing_ui: FishingMiniGameScript = null
var _particles_node: CPUParticles2D
var _hearth_btn: Button
var _fish_btn: Button = null
var _atmosphere_btn: Button = null
var _map_btn: Button
var _help_btn: Button = null

# Quick Controls & Adventurer's Guide Modal ([F1] / "? [F1]")
var _controls_modal_layer: CanvasLayer = null
var _controls_modal_panel: PanelContainer = null
var _controls_close_btn: Button = null
var _controls_modal_visible: bool = false

# Cinematic Chapter Title Card
var _title_card_layer: CanvasLayer
var _title_card_panel: PanelContainer
var _title_card_act_lbl: Label
var _title_card_main_lbl: Label
var _title_card_sub_lbl: Label
var _title_card_tween: Tween
var _title_card_active: bool = false

# Sleek Non-Blocking Map Entry Location Ribbon
var _location_ribbon_layer: CanvasLayer = null
var _location_ribbon_panel: PanelContainer = null
var _location_ribbon_lbl: Label = null
var _location_ribbon_tween: Tween = null

# Fortress Alabaster Living Ambient Parchment Whisper Bubble
var _ambient_bark_layer: CanvasLayer = null
var _ambient_bark_bubble: PanelContainer = null
var _ambient_bark_speaker_lbl: Label = null
var _ambient_bark_text_lbl: Label = null
var _ambient_bark_tween: Tween = null
var _ambient_bark_clock: float = 0.0
var _ambient_bark_global_cd: float = 1.5
var _ambient_bark_star_last_time: Dictionary = {}
var _ambient_bark_active_star_id: String = ""
var _ambient_bark_world_pos: Vector2 = Vector2.ZERO
var _ambient_bark_active_node: Node2D = null
var _ambient_bark_herald_idx: int = 0

# Live Hall of Embers Medal Unlocked Toast Banner
var _medal_toast_layer: CanvasLayer = null
var _medal_toast_anchor: CenterContainer = null
var _medal_toast_panel: PanelContainer = null
var _medal_toast_title_lbl: Label = null
var _medal_toast_sub_lbl: Label = null
var _medal_toast_tween: Tween = null
var _medal_toast_queue: Array[Dictionary] = []
var _medal_toast_active: bool = false

# Interactive Illustrated World Map Overlay
var _world_map_layer: CanvasLayer
var _world_map_visible: bool = false
var _world_map_pin_layer: Control
var _world_map_selected_id: String = ""
var _world_map_pin_buttons: Dictionary = {}
var _world_map_pin_ids: Array[String] = []
var _world_map_pin_meta: Dictionary = {}
var _world_map_info_title: Label
var _world_map_info_region: Label
var _world_map_info_desc: Label
var _world_map_info_intel: Label
var _world_map_atlas_card: PanelContainer
var _world_map_atlas_region: Label
var _world_map_atlas_faction: Label
var _world_map_atlas_trade: Label
var _world_map_atlas_progress: Label
var _world_map_atlas_note: RichTextLabel
var _world_map_travel_btn: Button
var _world_map_overworld_btn: Button

# Stone Inscription Plaque Modal & Gold Puzzle Flash Overlay
var _plaque_modal_layer: CanvasLayer = null
var _plaque_modal_panel: PanelContainer = null
var _plaque_title_lbl: Label = null
var _plaque_body_lbl: RichTextLabel = null
var _plaque_modal_visible: bool = false
var _gold_flash_layer: CanvasLayer = null
var _gold_flash_rect: ColorRect = null
var _gold_flash_tween: Tween = null

# Side-Quest Event Card / Spoken Exchange Modal
var _sq_modal_layer: CanvasLayer = null
var _sq_modal_panel: PanelContainer = null
var _sq_eyebrow_lbl: Label = null
var _sq_stage_badge_panel: PanelContainer = null
var _sq_stage_badge_lbl: Label = null
var _sq_portrait_frame: PanelContainer = null
var _sq_portrait_tex: TextureRect = null
var _sq_crest_icon: Control = null
var _sq_speaker_lbl: Label = null
var _sq_speaker_sub_lbl: Label = null
var _sq_title_lbl: Label = null
var _sq_body_lbl: RichTextLabel = null
var _sq_footer_panel: PanelContainer = null
var _sq_footer_title_lbl: Label = null
var _sq_footer_body_lbl: RichTextLabel = null
var _sq_modal_visible: bool = false
var _suppress_next_sq_toast: bool = false


class QuestCrestVisual extends Control:
	var accent_color: Color = Color(0.92, 0.76, 0.36, 1.0)
	var core_color: Color = Color(0.42, 0.94, 1.0, 1.0)

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.42
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.11, 0.09, 0.08, 1.0), true)
		# Soft outer halo
		draw_circle(c, r * 1.08, Color(accent_color.r, accent_color.g, accent_color.b, 0.14))
		draw_arc(c, r, 0.0, TAU, 36, accent_color, 2.4)
		draw_arc(c, r * 0.78, 0.0, TAU, 32, Color(accent_color.r, accent_color.g, accent_color.b, 0.55), 1.4)
		# Ornate 4-point compass banner star
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(0.0, -r * 0.88),
			c + Vector2(r * 0.24, -r * 0.24),
			c + Vector2(r * 0.88, 0.0),
			c + Vector2(r * 0.24, r * 0.24),
			c + Vector2(0.0, r * 0.88),
			c + Vector2(-r * 0.24, r * 0.24),
			c + Vector2(-r * 0.88, 0.0),
			c + Vector2(-r * 0.24, -r * 0.24),
		])
		draw_colored_polygon(pts, Color(accent_color.r, accent_color.g, accent_color.b, 0.88))
		# Center glowing cyan-gold diamond
		var dr: float = r * 0.32
		var dia: PackedVector2Array = PackedVector2Array([
			c + Vector2(0.0, -dr),
			c + Vector2(dr, 0.0),
			c + Vector2(0.0, dr),
			c + Vector2(-dr, 0.0),
		])
		draw_colored_polygon(dia, Color(0.06, 0.22, 0.30, 0.96))
		draw_polyline(PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]]), core_color, 2.0)
		draw_circle(c, dr * 0.32, core_color)


class QuestMarkerVisual extends Node2D:
	var pulse_t: float = 0.0

	func _process(delta: float) -> void:
		pulse_t += delta * 4.0
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(pulse_t)
		var bob_y: float = -8.0 + sin(pulse_t * 1.1) * 4.0
		var center := Vector2(0.0, bob_y)
		# Soft ground cyan glow ring
		draw_circle(Vector2(0.0, 10.0), 14.0 + 3.0 * pulse, Color(0.18, 0.88, 1.0, 0.16 + 0.14 * pulse))
		draw_arc(Vector2(0.0, 10.0), 12.0 + 2.0 * pulse, 0.0, TAU, 24, Color(0.38, 0.94, 1.0, 0.55 + 0.35 * pulse), 2.0)
		# Outer pulsing aura around beacon
		draw_circle(center, 18.0 + 4.0 * pulse, Color(0.20, 0.90, 1.0, 0.18 + 0.16 * pulse))
		# Cyan diamond badge
		var r: float = 12.0
		var pts := PackedVector2Array([
			center + Vector2(0.0, -r),
			center + Vector2(r, 0.0),
			center + Vector2(0.0, r),
			center + Vector2(-r, 0.0),
		])
		draw_colored_polygon(pts, Color(0.06, 0.24, 0.34, 0.94))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.45, 0.96, 1.0, 1.0), 2.2)
		# Crisp bright '!' exclamation mark inside diamond
		draw_line(center + Vector2(0.0, -6.5), center + Vector2(0.0, 1.5), Color(0.92, 1.0, 1.0, 1.0), 3.0)
		draw_circle(center + Vector2(0.0, 5.2), 1.9, Color(0.92, 1.0, 1.0, 1.0))


class FortressDecorVisual extends Node2D:
	var kind: String = "urn"
	var phase: float = 0.0
	var pulse_t: float = 0.0
	var animate: bool = true

	func _process(delta: float) -> void:
		if not animate:
			return
		pulse_t += delta * 2.6
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(pulse_t + phase)
		if kind == "urn":
			# Soft ground shadow
			draw_circle(Vector2(0.0, 13.0), 12.0, Color(0.05, 0.04, 0.08, 0.34))
			# Alabaster pedestal base
			draw_rect(Rect2(-10.0, 7.0, 20.0, 6.0), Color(0.84, 0.80, 0.72, 1.0), true)
			draw_rect(Rect2(-10.0, 7.0, 20.0, 6.0), Color(0.45, 0.38, 0.28, 0.9), false, 1.2)
			# Golden amphora urn body
			var urn_pts: PackedVector2Array = PackedVector2Array([
				Vector2(-7.0, 7.0),
				Vector2(-10.0, -2.0),
				Vector2(-7.0, -8.0),
				Vector2(7.0, -8.0),
				Vector2(10.0, -2.0),
				Vector2(7.0, 7.0),
			])
			draw_colored_polygon(urn_pts, Color(0.86, 0.68, 0.24, 1.0))
			draw_rect(Rect2(-8.0, -9.0, 16.0, 3.0), Color(0.98, 0.86, 0.44, 1.0), true)
			draw_line(Vector2(-5.0, -5.0), Vector2(-5.0, 4.0), Color(1.0, 0.94, 0.65, 0.75), 2.0)
			# Emerald foliage crown
			draw_circle(Vector2(-7.0, -11.0), 5.5, Color(0.18, 0.54, 0.28, 1.0))
			draw_circle(Vector2(7.0, -11.0), 5.5, Color(0.18, 0.54, 0.28, 1.0))
			draw_circle(Vector2(0.0, -13.0), 6.5, Color(0.24, 0.64, 0.32, 1.0))
			# Crimson & golden blossoms with subtle sunlit shimmer
			draw_circle(Vector2(-6.0, -13.5), 3.2, Color(0.92, 0.24, 0.28, 1.0))
			draw_circle(Vector2(6.0, -13.0), 3.2, Color(0.92, 0.24, 0.28, 1.0))
			draw_circle(Vector2(0.0, -16.5), 3.6, Color(1.0, 0.84, 0.32, 1.0))
			draw_circle(Vector2(-2.5, -11.0), 2.4, Color(1.0, 0.92, 0.62, 0.9 + 0.1 * pulse))
			draw_circle(Vector2(3.0, -11.5), 2.4, Color(0.96, 0.38, 0.32, 0.95))
		elif kind == "lantern_glow":
			# Warm amber lantern glow halo layered gently over tile 20
			var r_outer: float = 24.0 + 4.0 * pulse
			var r_inner: float = 12.0 + 2.0 * pulse
			draw_circle(Vector2(0.0, -4.0), r_outer, Color(1.0, 0.72, 0.28, 0.14 + 0.08 * pulse))
			draw_circle(Vector2(0.0, -4.0), r_inner, Color(1.0, 0.88, 0.46, 0.20 + 0.10 * pulse))
		elif kind == "boat_pennant":
			# Tier 3/4 crimson & gold sovereign mast pennant on docked armada boats
			var sway: float = sin(pulse_t * 1.4 + phase) * 2.5
			draw_line(Vector2(0.0, 2.0), Vector2(0.0, -18.0), Color(0.54, 0.38, 0.22, 1.0), 2.2)
			var flag_pts: PackedVector2Array = PackedVector2Array([
				Vector2(1.0, -17.0),
				Vector2(14.0, -13.5 + sway),
				Vector2(1.0, -9.5),
			])
			draw_colored_polygon(flag_pts, Color(0.84, 0.18, 0.22, 0.96))
			draw_line(Vector2(1.0, -17.0), Vector2(14.0, -13.5 + sway), Color(0.98, 0.84, 0.40, 0.95), 1.4)


class RuneSwitchVisual extends Node2D:
	var activated: bool = false
	var phase: float = 0.0
	var pulse_t: float = 0.0
	var animate: bool = true

	func _process(delta: float) -> void:
		if not animate:
			return
		pulse_t += delta * 3.6
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(pulse_t + phase)
		# Carved stone floor pedestal base
		draw_circle(Vector2.ZERO, 17.0, Color(0.10, 0.11, 0.15, 0.86))
		draw_arc(Vector2.ZERO, 16.5, 0.0, TAU, 24, Color(0.48, 0.46, 0.42, 0.88), 2.0)

		if activated:
			# Warm golden-amber ignited sigil
			draw_circle(Vector2.ZERO, 20.0 + 3.0 * pulse, Color(1.0, 0.76, 0.24, 0.18 + 0.12 * pulse))
			draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.34, 0.92), 2.2)
			var r_out: float = 10.5
			var dia: PackedVector2Array = PackedVector2Array([
				Vector2(0.0, -r_out),
				Vector2(r_out, 0.0),
				Vector2(0.0, r_out),
				Vector2(-r_out, 0.0),
			])
			draw_colored_polygon(dia, Color(1.0, 0.80, 0.26, 0.92))
			draw_circle(Vector2.ZERO, 4.5 + 0.8 * pulse, Color(1.0, 0.98, 0.82, 1.0))
		else:
			# Pulsing cyan unlit rune floor sigil
			draw_circle(Vector2.ZERO, 19.0 + 3.5 * pulse, Color(0.18, 0.86, 1.0, 0.14 + 0.16 * pulse))
			draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, Color(0.32, 0.92, 1.0, 0.65 + 0.30 * pulse), 2.0)
			var r_in: float = 9.5
			var dia_c: PackedVector2Array = PackedVector2Array([
				Vector2(0.0, -r_in),
				Vector2(r_in, 0.0),
				Vector2(0.0, r_in),
				Vector2(-r_in, 0.0),
			])
			draw_colored_polygon(dia_c, Color(0.08, 0.32, 0.44, 0.90))
			draw_polyline(PackedVector2Array([dia_c[0], dia_c[1], dia_c[2], dia_c[3], dia_c[0]]), Color(0.45, 0.96, 1.0, 0.95), 2.0)
			draw_circle(Vector2.ZERO, 3.2 + 0.8 * pulse, Color(0.75, 0.99, 1.0, 0.90 + 0.10 * pulse))


class SecretVaultChestVisual extends Node2D:
	var pulse_t: float = 0.0
	var animate: bool = true

	func _process(delta: float) -> void:
		if not animate:
			return
		pulse_t += delta * 4.2
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(pulse_t)
		# Radiant golden floor aura
		draw_circle(Vector2(0.0, 2.0), 22.0 + 4.5 * pulse, Color(1.0, 0.84, 0.30, 0.22 + 0.16 * pulse))
		draw_arc(Vector2(0.0, 2.0), 18.0 + 2.0 * pulse, 0.0, TAU, 24, Color(1.0, 0.92, 0.52, 0.68 + 0.25 * pulse), 2.0)
		# Ornate reliquary chest body
		draw_rect(Rect2(-14.0, -9.0, 28.0, 20.0), Color(0.58, 0.38, 0.12, 1.0), true)
		draw_rect(Rect2(-14.0, -9.0, 28.0, 8.0), Color(0.86, 0.66, 0.22, 1.0), true)
		draw_rect(Rect2(-14.0, -9.0, 28.0, 20.0), Color(1.0, 0.90, 0.48, 1.0), false, 2.2)
		# Gold clasp & starlight gem
		draw_rect(Rect2(-4.0, -4.0, 8.0, 8.0), Color(1.0, 0.92, 0.54, 1.0), true)
		draw_circle(Vector2(0.0, 0.0), 2.4, Color(0.45, 0.96, 1.0, 0.90 + 0.10 * pulse))


class LorePlaqueVisual extends Node2D:
	func _draw() -> void:
		# Subtle carved limestone plinth & antique brass tablet
		draw_circle(Vector2(0.0, 12.0), 12.0, Color(0.04, 0.03, 0.06, 0.34))
		draw_rect(Rect2(-12.0, 5.0, 24.0, 7.0), Color(0.56, 0.54, 0.50, 1.0), true)
		draw_rect(Rect2(-12.0, 5.0, 24.0, 7.0), Color(0.28, 0.26, 0.24, 0.92), false, 1.4)
		# Upright stone stele
		draw_rect(Rect2(-10.0, -13.0, 20.0, 19.0), Color(0.74, 0.71, 0.65, 1.0), true)
		draw_rect(Rect2(-10.0, -13.0, 20.0, 19.0), Color(0.36, 0.32, 0.26, 0.95), false, 1.6)
		# Inlaid antique brass inscription plate
		draw_rect(Rect2(-7.0, -10.0, 14.0, 12.0), Color(0.76, 0.58, 0.24, 1.0), true)
		draw_rect(Rect2(-7.0, -10.0, 14.0, 12.0), Color(0.98, 0.86, 0.46, 0.95), false, 1.2)
		# Tiny carved text lines
		draw_line(Vector2(-4.5, -6.5), Vector2(4.5, -6.5), Color(0.32, 0.22, 0.10, 0.9), 1.4)
		draw_line(Vector2(-4.5, -3.5), Vector2(3.5, -3.5), Color(0.32, 0.22, 0.10, 0.9), 1.4)
		draw_line(Vector2(-4.5, -0.5), Vector2(4.0, -0.5), Color(0.32, 0.22, 0.10, 0.9), 1.4)


class MinimapCanvas extends Control:
	var owner_map: Node = null
	var pulse_t: float = 0.0

	func _process(delta: float) -> void:
		pulse_t += delta * 3.8
		queue_redraw()

	func _draw() -> void:
		if owner_map == null:
			return
		var mw: int = int(owner_map.get("width"))
		var mh: int = int(owner_map.get("height"))
		if mw <= 0 or mh <= 0:
			return
		var cw: float = size.x
		var ch: float = size.y
		var cell_w: float = cw / float(mw)
		var cell_h: float = ch / float(mh)

		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.05, 0.09, 0.86), true)

		var g_grid: Array = owner_map.get("ground_grid")
		var c_grid: Array = owner_map.get("collision_grid")
		var mid: String = str(owner_map.get("map_id"))
		var is_lava_map: bool = mid in ["cinderpeak_mines", "ember_foundry_depths"]

		for y in range(mh):
			if y >= g_grid.size() or y >= c_grid.size():
				continue
			var grow: Array = g_grid[y]
			var crow: Array = c_grid[y]
			for x in range(mw):
				if x >= grow.size() or x >= crow.size():
					continue
				var g_idx: int = int(grow[x])
				var blocked: bool = bool(crow[x])
				var col: Color
				if g_idx == 4:
					col = Color(0.82, 0.28, 0.14, 0.92) if is_lava_map else Color(0.16, 0.42, 0.72, 0.92)
				elif blocked:
					col = Color(0.13, 0.12, 0.18, 0.92)
				elif g_idx in [2, 3, 5, 6, 7, 11, 15]:
					col = Color(0.56, 0.50, 0.39, 0.88)
				else:
					col = Color(0.28, 0.36, 0.30, 0.85)
				draw_rect(Rect2(float(x) * cell_w, float(y) * cell_h, ceilf(cell_w), ceilf(cell_h)), col, true)

		var dot_r: float = clampf(minf(cell_w, cell_h) * 0.62, 2.2, 4.2)

		# Facilities (soft cyan squares; Save Crystals render as crisp hollow diamonds ◇ below)
		var facs: Array = owner_map.get("_facilities")
		var has_sc_check: bool = owner_map.has_method("_is_save_crystal_facility")
		for fac_v in facs:
			var fac: Dictionary = fac_v
			if has_sc_check and bool(owner_map.call("_is_save_crystal_facility", fac)):
				continue
			var fpos: Vector2 = Vector2((float(int(fac.get("x", 0))) + 0.5) * cell_w, (float(int(fac.get("y", 0))) + 0.5) * cell_h)
			draw_rect(Rect2(fpos - Vector2(dot_r * 0.8, dot_r * 0.8), Vector2(dot_r * 1.6, dot_r * 1.6)), Color(0.42, 0.86, 1.0, 0.95), true)

		# Portals (gold dots)
		var portals: Array = owner_map.get("_portals")
		for p_v in portals:
			var p: Dictionary = p_v
			var ppos: Vector2 = Vector2((float(int(p.get("x", 0))) + 0.5) * cell_w, (float(int(p.get("y", 0))) + 0.5) * cell_h)
			draw_circle(ppos, dot_r * 1.05, Color(1.0, 0.82, 0.22, 0.98))

		# Save / Sanctum Crystals (crisp ice-cyan hollow diamonds ◇ — strictly real Save Crystal facilities)
		if has_sc_check:
			for fac_sc_v in facs:
				var fac_sc: Dictionary = fac_sc_v
				if not bool(owner_map.call("_is_save_crystal_facility", fac_sc)):
					continue
				var cpos_cr: Vector2 = Vector2((float(int(fac_sc.get("x", 0))) + 0.5) * cell_w, (float(int(fac_sc.get("y", 0))) + 0.5) * cell_h)
				var cr_r: float = dot_r * 1.15
				var cr_pts: PackedVector2Array = PackedVector2Array([
					cpos_cr + Vector2(0.0, -cr_r),
					cpos_cr + Vector2(cr_r, 0.0),
					cpos_cr + Vector2(0.0, cr_r),
					cpos_cr + Vector2(-cr_r, 0.0),
					cpos_cr + Vector2(0.0, -cr_r),
				])
				draw_polyline(cr_pts, Color(0.62, 0.95, 1.0, 0.98), 1.6)

		# Unopened Chests (amber dots)
		var chests: Array = owner_map.get("_chests")
		for ch_v in chests:
			var cd: Dictionary = ch_v
			var cpos := Vector2((float(int(cd.get("x", 0))) + 0.5) * cell_w, (float(int(cd.get("y", 0))) + 0.5) * cell_h)
			draw_circle(cpos, dot_r * 0.92, Color(0.98, 0.58, 0.14, 0.98))

		# Dungeon Rune Switches (cyan unlit / gold lit) & Secret Vault Chests
		var psw_v: Variant = owner_map.get("_puzzle_switches")
		var pulse_sw: float = 0.5 + 0.5 * sin(pulse_t)
		if typeof(psw_v) == TYPE_ARRAY:
			for sw_v in (psw_v as Array):
				var sw: Dictionary = sw_v
				var swpos := Vector2((float(int(sw.get("x", 0))) + 0.5) * cell_w, (float(int(sw.get("y", 0))) + 0.5) * cell_h)
				var sw_lit: bool = bool(sw.get("activated", false))
				var sw_col: Color = Color(1.0, 0.84, 0.30, 0.96) if sw_lit else Color(0.28, 0.94, 1.0, 0.72 + 0.28 * pulse_sw)
				draw_arc(swpos, dot_r * 1.05, 0.0, TAU, 16, sw_col, 1.6)
				draw_circle(swpos, dot_r * 0.45, sw_col)

		var sch_v: Variant = owner_map.get("_secret_chests")
		if typeof(sch_v) == TYPE_ARRAY:
			for sc_v in (sch_v as Array):
				var sc: Dictionary = sc_v
				var scpos := Vector2((float(int(sc.get("x", 0))) + 0.5) * cell_w, (float(int(sc.get("y", 0))) + 0.5) * cell_h)
				var scr: float = dot_r * (1.1 + 0.35 * pulse_sw)
				draw_circle(scpos, scr * 1.4, Color(1.0, 0.86, 0.28, 0.36 + 0.35 * pulse_sw))
				draw_circle(scpos, dot_r * 0.95, Color(1.0, 0.92, 0.45, 1.0))

		# Monument Lore Plaques (warm bronze squares)
		var plq_v: Variant = owner_map.get("_plaques")
		if typeof(plq_v) == TYPE_ARRAY:
			for pl_v in (plq_v as Array):
				var pl: Dictionary = pl_v
				var plpos := Vector2((float(int(pl.get("x", 0))) + 0.5) * cell_w, (float(int(pl.get("y", 0))) + 0.5) * cell_h)
				draw_rect(Rect2(plpos - Vector2(dot_r * 0.7, dot_r * 0.7), Vector2(dot_r * 1.4, dot_r * 1.4)), Color(0.88, 0.74, 0.42, 0.94), true)

		# NPCs: Recruitable Stars (bright pulsing stars) & Fortress Stars (soft warm dots)
		var npcs: Array = owner_map.get("_npcs")
		var pulse: float = 0.5 + 0.5 * sin(pulse_t)
		for npc_v in npcs:
			var npc: Dictionary = npc_v
			var npos := Vector2((float(int(npc.get("x", 0))) + 0.5) * cell_w, (float(int(npc.get("y", 0))) + 0.5) * cell_h)
			if bool(npc.get("is_recruitable_star", false)):
				var star_r: float = dot_r * (1.1 + 0.45 * pulse)
				var glow_col := Color(1.0, 0.92, 0.36, 0.35 + 0.45 * pulse)
				draw_circle(npos, star_r * 1.45, glow_col)
				draw_line(npos - Vector2(star_r, 0), npos + Vector2(star_r, 0), Color(1.0, 0.95, 0.52, 1.0), 1.6)
				draw_line(npos - Vector2(0, star_r), npos + Vector2(0, star_r), Color(1.0, 0.95, 0.52, 1.0), 1.6)
				draw_circle(npos, dot_r * 0.55, Color(1.0, 1.0, 0.85, 1.0))
			elif bool(npc.get("is_fortress_star", false)):
				var has_banter: bool = bool(npc.get("has_banter", false))
				var fcol := Color(1.0, 0.88, 0.42, 0.8 + 0.2 * pulse) if has_banter else Color(0.92, 0.88, 0.76, 0.78)
				draw_circle(npos, dot_r * (0.95 if has_banter else 0.72), fcol)

		# Side Quest Stage Markers (pulsing bright cyan diamonds)
		var qmarkers: Array = owner_map.get("_quest_markers")
		for qm_v in qmarkers:
			var qm: Dictionary = qm_v
			var qpos := Vector2((float(int(qm.get("x", 0))) + 0.5) * cell_w, (float(int(qm.get("y", 0))) + 0.5) * cell_h)
			var qr: float = dot_r * (1.15 + 0.4 * pulse)
			draw_circle(qpos, qr * 1.4, Color(0.22, 0.92, 1.0, 0.32 + 0.40 * pulse))
			var dpts := PackedVector2Array([
				qpos + Vector2(0.0, -qr),
				qpos + Vector2(qr, 0.0),
				qpos + Vector2(0.0, qr),
				qpos + Vector2(-qr, 0.0),
			])
			draw_colored_polygon(dpts, Color(0.42, 0.96, 1.0, 1.0))

		# Player dot (crisp white with dark ring)
		var p_world: Vector2 = owner_map.get("_player_pos")
		var pl_pos := Vector2((p_world.x / float(TILE_SIZE)) * cell_w, (p_world.y / float(TILE_SIZE)) * cell_h)
		draw_circle(pl_pos, dot_r * 1.25, Color(0.05, 0.04, 0.08, 0.95))
		draw_circle(pl_pos, dot_r * 0.95, Color(1.0, 1.0, 1.0, 1.0))


class AmbientGlowLayer extends Node2D:
	var owner_map: Node = null
	var glow_sources: Array[Dictionary] = []
	var anim_t: float = 0.0
	var animate: bool = true

	func _ready() -> void:
		if DisplayServer.get_name() != "headless":
			var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
			add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = add_mat

	func _process(delta: float) -> void:
		if not animate:
			return
		anim_t += delta
		queue_redraw()

	func get_glow_source_count() -> int:
		return glow_sources.size()

	func get_crystal_beacon_count() -> int:
		var cnt: int = 0
		for src in glow_sources:
			if str(src.get("kind", "")) == "crystal":
				cnt += 1
		return cnt

	func get_star_aura_positions() -> Array[Vector2]:
		var out: Array[Vector2] = []
		if owner_map == null:
			return out
		var npcs_v: Variant = owner_map.get("_npcs")
		if typeof(npcs_v) != TYPE_ARRAY:
			return out
		var npcs_arr: Array = npcs_v as Array
		for npc_v in npcs_arr:
			if typeof(npc_v) != TYPE_DICTIONARY:
				continue
			var npc: Dictionary = npc_v as Dictionary
			if not bool(npc.get("is_recruitable_star", false)):
				continue
			var sid: String = str(npc.get("star_id", ""))
			if sid != "" and GameState.recruited_stars.has(sid):
				continue
			var tx: int = int(npc.get("x", 0))
			var ty: int = int(npc.get("y", 0))
			out.append(Vector2(float(tx * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(ty * TILE_SIZE) + float(TILE_SIZE) * 0.72))
		return out

	func _draw() -> void:
		# 1. Soft, gently flickering amber-gold radial halos around lanterns, braziers & save crystals
		for src in glow_sources:
			var pos_v: Variant = src.get("pos", Vector2.ZERO)
			var pos: Vector2 = pos_v as Vector2 if pos_v is Vector2 else Vector2.ZERO
			var kind: String = str(src.get("kind", "lantern"))
			var phase: float = float(src.get("phase", 0.0))
			var intensity: float = float(src.get("intensity", 1.0))
			var flick: float = 0.5 + 0.34 * sin(anim_t * 3.1 + phase) + 0.16 * sin(anim_t * 7.4 + phase * 1.9)

			if kind == "brazier":
				var r0: float = 64.0 + 6.5 * flick
				var r1: float = 43.0 + 4.2 * flick
				var r2: float = 25.0 + 2.6 * flick
				var r3: float = 12.0 + 1.4 * flick
				draw_circle(pos, r0, Color(1.0, 0.54, 0.14, (0.08 + 0.04 * flick) * intensity))
				draw_circle(pos, r1, Color(1.0, 0.68, 0.22, (0.12 + 0.05 * flick) * intensity))
				draw_circle(pos, r2, Color(1.0, 0.82, 0.36, (0.16 + 0.06 * flick) * intensity))
				draw_circle(pos, r3, Color(1.0, 0.94, 0.62, (0.20 + 0.06 * flick) * intensity))
			elif kind == "crystal":
				var pulse: float = 0.5 + 0.5 * sin(anim_t * 2.4 + phase)
				var beacon_str: float = maxf(intensity, 0.78)
				var cr0: float = 58.0 + 5.0 * pulse
				var cr1: float = 36.0 + 3.0 * pulse
				var cr2: float = 20.0 + 2.0 * pulse
				draw_circle(pos, cr0, Color(0.28, 0.88, 1.0, (0.075 + 0.04 * pulse) * beacon_str))
				draw_circle(pos, cr1, Color(0.62, 0.95, 1.0, (0.12 + 0.05 * pulse) * beacon_str))
				draw_circle(pos, cr2, Color(0.88, 0.99, 1.0, (0.18 + 0.06 * pulse) * beacon_str))

				# Concentric pulsing cyan-white Sanctum Rest Beacon Rings
				for w_idx in range(2):
					var wave_t: float = fmod(anim_t * 0.52 + phase * 0.35 + float(w_idx) * 0.5, 1.0)
					var ring_r: float = lerpf(14.0, 46.0, wave_t)
					var wave_alpha: float = sin(wave_t * PI) * beacon_str
					draw_arc(pos, ring_r, 0.0, TAU, 36, Color(0.32, 0.94, 1.0, wave_alpha * 0.44), 3.4, true)
					draw_arc(pos, ring_r, 0.0, TAU, 36, Color(0.88, 0.99, 1.0, wave_alpha * 0.72), 1.5, true)

				var inner_r: float = 19.0 + 2.5 * pulse
				draw_arc(pos, inner_r, 0.0, TAU, 32, Color(0.58, 0.97, 1.0, (0.48 + 0.24 * pulse) * beacon_str), 2.0, true)
				draw_arc(pos, inner_r * 0.78, 0.0, TAU, 28, Color(0.94, 1.0, 1.0, (0.40 + 0.22 * pulse) * beacon_str), 1.2, true)

				# Slowly orbiting sanctum light motes
				var c_rot: float = anim_t * 0.95 + phase
				for m_idx in range(4):
					var mang: float = c_rot + float(m_idx) * (TAU * 0.25)
					var mpos: Vector2 = pos + Vector2(cos(mang) * (24.0 + 2.0 * pulse), sin(mang) * (20.0 + 2.0 * pulse))
					draw_circle(mpos, 2.2 + 0.7 * pulse, Color(0.88, 0.99, 1.0, (0.62 + 0.26 * pulse) * beacon_str))
			else:
				# Warm lantern amber-gold halo
				var lpos: Vector2 = pos + Vector2(0.0, -4.0)
				var lr0: float = 52.0 + 4.5 * flick
				var lr1: float = 33.0 + 3.0 * flick
				var lr2: float = 17.0 + 1.6 * flick
				draw_circle(lpos, lr0, Color(1.0, 0.66, 0.20, (0.075 + 0.035 * flick) * intensity))
				draw_circle(lpos, lr1, Color(1.0, 0.78, 0.30, (0.115 + 0.045 * flick) * intensity))
				draw_circle(lpos, lr2, Color(1.0, 0.90, 0.52, (0.16 + 0.055 * flick) * intensity))

		# 2. Rotating/pulsing golden Star-of-Destiny halo shimmer beneath unrecruited recruitable Stars
		var star_positions: Array[Vector2] = get_star_aura_positions()
		for i in range(star_positions.size()):
			var center: Vector2 = star_positions[i]
			var sp: float = float(i) * 1.15
			var pulse: float = 0.5 + 0.5 * sin(anim_t * 3.0 + sp)
			var rot: float = anim_t * 1.25 + sp

			# Soft golden floor pool beneath Star's feet
			draw_circle(center, 26.0 + 4.0 * pulse, Color(1.0, 0.82, 0.26, 0.11 + 0.07 * pulse))
			draw_circle(center, 16.0 + 2.5 * pulse, Color(1.0, 0.90, 0.44, 0.16 + 0.08 * pulse))
			draw_arc(center, 19.0 + 2.0 * pulse, 0.0, TAU, 28, Color(1.0, 0.88, 0.36, 0.42 + 0.24 * pulse), 1.8)

			# Subtle rotating 4-point primary + 4-point secondary celestial star rays
			for r_idx in range(8):
				var ang: float = rot + float(r_idx) * (TAU / 8.0)
				var ray_len: float = (23.0 + 3.5 * pulse) if (r_idx % 2 == 0) else (15.0 + 2.0 * pulse)
				var p_start: Vector2 = center + Vector2(cos(ang) * 7.0, sin(ang) * 4.2)
				var p_end: Vector2 = center + Vector2(cos(ang) * ray_len, sin(ang) * ray_len * 0.60)
				var ray_col: Color = Color(1.0, 0.94, 0.56, 0.52 + 0.26 * pulse) if (r_idx % 2 == 0) else Color(1.0, 0.82, 0.34, 0.34 + 0.18 * pulse)
				draw_line(p_start, p_end, ray_col, 1.8 if (r_idx % 2 == 0) else 1.2)

			# Four orbiting golden starlight motes
			for m_idx in range(4):
				var mang: float = -rot * 1.35 + float(m_idx) * (TAU * 0.25)
				var mpos: Vector2 = center + Vector2(cos(mang) * 20.5, sin(mang) * 12.2 - 3.0 * pulse)
				draw_circle(mpos, 2.2 + 0.8 * pulse, Color(1.0, 0.97, 0.72, 0.75 + 0.22 * pulse))


class MapDepthOverlay extends Node2D:
	## Fast precomputed 32-bit HD-2D architectural depth, shoreline, drop-shadow,
	## bridge railing, carpet gold trim, path/plaza bevel, and grounded character shadow layer.
	const TALL_GROUND_TILES: Array[int] = [8, 9, 10, 11, 12, 13, 14]
	const TALL_PROP_TILES: Array[int] = [12, 13]
	const SHADOW_RECEIVER_TILES: Array[int] = [0, 1, 2, 3, 5, 6, 7, 15]
	const ROOF_OVERHANG_TARGETS: Array[int] = [8, 9, 11, 13]
	const MAX_WATER_SPARKLES: int = 90

	var owner_map: Node = null
	var anim_t: float = 0.0
	var animate: bool = true

	var static_rects: Array[Rect2] = []
	var static_colors: Array[Color] = []
	var foam_rects: Array[Rect2] = []
	var foam_phases: Array[float] = []
	var foam_colors: Array[Color] = []
	var water_sparkles: Array[Dictionary] = []
	var is_lava_biome: bool = false
	var is_moonlit_biome: bool = false

	func _process(delta: float) -> void:
		if not animate:
			return
		anim_t += delta
		queue_redraw()

	func get_rect_count() -> int:
		return static_rects.size()

	func get_foam_count() -> int:
		return foam_rects.size()

	func get_water_sparkle_count() -> int:
		return water_sparkles.size()

	func get_character_shadow_count() -> int:
		return _collect_character_shadow_positions().size()

	func _add_rect(r: Rect2, c: Color) -> void:
		static_rects.append(r)
		static_colors.append(c)

	func _add_foam(r: Rect2, c: Color, phase: float) -> void:
		foam_rects.append(r)
		foam_colors.append(c)
		foam_phases.append(phase)

	func _grid_val(grid: Array, mw: int, mh: int, x: int, y: int, fallback: int) -> int:
		if x < 0 or x >= mw or y < 0 or y >= mh:
			return fallback
		if y >= grid.size():
			return fallback
		var row_v: Variant = grid[y]
		if typeof(row_v) != TYPE_ARRAY:
			return fallback
		var row: Array = row_v as Array
		if x >= row.size():
			return fallback
		return int(row[x])

	func _is_tall_caster(g_grid: Array, p_grid: Array, mw: int, mh: int, x: int, y: int) -> bool:
		if x < 0 or x >= mw or y < 0 or y >= mh:
			return false
		var gi: int = _grid_val(g_grid, mw, mh, x, y, -1)
		if gi in TALL_GROUND_TILES:
			return true
		var pi: int = _grid_val(p_grid, mw, mh, x, y, -1)
		return pi in TALL_PROP_TILES

	func _is_shadow_receiver(g_grid: Array, p_grid: Array, mw: int, mh: int, x: int, y: int) -> bool:
		if x < 0 or x >= mw or y < 0 or y >= mh:
			return false
		var gi: int = _grid_val(g_grid, mw, mh, x, y, -1)
		if not (gi in SHADOW_RECEIVER_TILES):
			return false
		var pi: int = _grid_val(p_grid, mw, mh, x, y, -1)
		return not (pi in TALL_PROP_TILES)

	func rebuild(mw: int, mh: int, g_grid: Array, p_grid: Array, biome: String) -> void:
		static_rects.clear()
		static_colors.clear()
		foam_rects.clear()
		foam_phases.clear()
		foam_colors.clear()
		water_sparkles.clear()

		if mw <= 0 or mh <= 0:
			queue_redraw()
			return

		var s: float = float(TILE_SIZE)
		var is_lava: bool = (biome == "mountain")
		is_lava_biome = is_lava
		var cur_mid: String = str(owner_map.get("map_id")) if owner_map != null else ""
		is_moonlit_biome = (biome in ["ruins", "marsh", "dungeon", "palace"]) or (cur_mid in ATMO_TWILIGHT_MAPS)

		# Palette constants matching HD-2D spec
		var bank_south_col: Color = Color(0.08, 0.03, 0.04, 0.64) if is_lava else Color(0.06, 0.08, 0.14, 0.55)
		var bank_lip_edge: Color = Color(0.04, 0.02, 0.02, 0.42) if is_lava else Color(0.03, 0.04, 0.09, 0.36)
		var bank_side_w: Color = Color(0.08, 0.03, 0.04, 0.52) if is_lava else Color(0.06, 0.08, 0.14, 0.44)
		var bank_side_e: Color = Color(0.08, 0.03, 0.04, 0.42) if is_lava else Color(0.06, 0.08, 0.14, 0.36)
		var bank_bottom_col: Color = Color(0.08, 0.03, 0.04, 0.44) if is_lava else Color(0.06, 0.08, 0.14, 0.38)
		var bank_depth_fade: Color = Color(0.18, 0.05, 0.03, 0.22) if is_lava else Color(0.04, 0.08, 0.16, 0.18)
		var foam_main_col: Color = Color(1.0, 0.64, 0.22, 0.46) if is_lava else Color(0.84, 0.95, 1.0, 0.38)
		var foam_side_col: Color = Color(1.0, 0.58, 0.18, 0.40) if is_lava else Color(0.84, 0.95, 1.0, 0.34)
		var bridge_water_sh: Color = Color(0.04, 0.05, 0.11, 0.44)
		var bridge_water_side: Color = Color(0.04, 0.05, 0.11, 0.28)

		var amb_shadow_s: Color = Color(0.04, 0.03, 0.09, 0.28)
		var core_shadow_s: Color = Color(0.04, 0.03, 0.09, 0.22)
		var contact_shadow_s: Color = Color(0.02, 0.02, 0.06, 0.20)
		var amb_shadow_w: Color = Color(0.04, 0.03, 0.09, 0.24)
		var core_shadow_w: Color = Color(0.04, 0.03, 0.09, 0.18)
		var corner_shadow_out: Color = Color(0.04, 0.03, 0.09, 0.16)
		var corner_shadow_in: Color = Color(0.04, 0.03, 0.09, 0.14)

		var roof_ridge_col: Color = Color(1.0, 0.96, 0.86, 0.24)
		var roof_crest_col: Color = Color(1.0, 0.98, 0.90, 0.20)
		var roof_gable_l: Color = Color(1.0, 0.96, 0.86, 0.16)
		var roof_gable_r: Color = Color(0.04, 0.03, 0.09, 0.24)
		var roof_eave_lip: Color = Color(0.05, 0.04, 0.10, 0.44)
		var roof_eave_shadow: Color = Color(0.04, 0.03, 0.09, 0.50)
		var roof_eave_soft: Color = Color(0.04, 0.03, 0.09, 0.20)
		var wall_top_bevel: Color = Color(1.0, 0.97, 0.90, 0.18)

		var rail_timber: Color = Color(0.20, 0.12, 0.06, 0.95)
		var rail_highlight: Color = Color(0.68, 0.49, 0.26, 0.90)
		var rail_post_cap: Color = Color(0.82, 0.64, 0.36, 0.95)

		var carpet_hem: Color = Color(0.24, 0.06, 0.08, 0.56)
		var carpet_gold: Color = Color(0.86, 0.70, 0.28, 0.72)
		var carpet_thread: Color = Color(0.92, 0.78, 0.38, 0.38)
		var carpet_corner: Color = Color(0.98, 0.86, 0.44, 0.88)

		var path_bevel_n: Color = Color(0.06, 0.05, 0.08, 0.24)
		var path_bevel_s: Color = Color(0.08, 0.07, 0.10, 0.20)
		var path_bevel_w: Color = Color(0.06, 0.05, 0.08, 0.22)
		var path_bevel_e: Color = Color(0.06, 0.05, 0.08, 0.18)
		var path_seam_out: Color = Color(0.05, 0.06, 0.05, 0.14)
		var plaza_lip_hi: Color = Color(1.0, 0.96, 0.86, 0.14)
		var curb_dark: Color = Color(0.08, 0.07, 0.10, 0.18)

		# Pass 1: Path & Plaza recessed border bevels (lowest ground seam softening)
		for y in range(mh):
			var py: float = float(y) * s
			for x in range(mw):
				var gi: int = _grid_val(g_grid, mw, mh, x, y, 0)
				if gi != 2 and gi != 3:
					continue
				var pi: int = _grid_val(p_grid, mw, mh, x, y, -1)
				if pi in TALL_PROP_TILES:
					continue
				var px: float = float(x) * s
				var gn: int = _grid_val(g_grid, mw, mh, x, y - 1, -1)
				var gs: int = _grid_val(g_grid, mw, mh, x, y + 1, -1)
				var gw: int = _grid_val(g_grid, mw, mh, x - 1, y, -1)
				var ge: int = _grid_val(g_grid, mw, mh, x + 1, y, -1)

				if gn == 0 or gn == 1:
					_add_rect(Rect2(px, py, s, 4.0), path_bevel_n)
					_add_rect(Rect2(px, py - 2.0, s, 2.0), path_seam_out)
				elif gi == 3 and gn == 2:
					_add_rect(Rect2(px, py, s, 2.0), curb_dark)
					_add_rect(Rect2(px, py + 2.0, s, 1.0), plaza_lip_hi)

				if gs == 0 or gs == 1:
					_add_rect(Rect2(px, py + s - 4.0, s, 4.0), path_bevel_s)
					if gi == 3:
						_add_rect(Rect2(px, py + s - 5.0, s, 2.0), plaza_lip_hi)
					_add_rect(Rect2(px, py + s, s, 2.0), path_seam_out)
				elif gi == 3 and gs == 2:
					_add_rect(Rect2(px, py + s - 2.0, s, 2.0), curb_dark)

				if gw == 0 or gw == 1:
					_add_rect(Rect2(px, py, 4.0, s), path_bevel_w)
					_add_rect(Rect2(px - 2.0, py, 2.0, s), path_seam_out)
				elif gi == 3 and gw == 2:
					_add_rect(Rect2(px, py, 2.0, s), curb_dark)

				if ge == 0 or ge == 1:
					_add_rect(Rect2(px + s - 4.0, py, 4.0, s), path_bevel_e)
					_add_rect(Rect2(px + s, py, 2.0, s), path_seam_out)
				elif gi == 3 and ge == 2:
					_add_rect(Rect2(px + s - 2.0, py, 2.0, s), curb_dark)

		# Pass 2: Water Shorelines, Bank Depth & Bridge Overhang Shadows onto Water
		var water_tiles: Array[Vector2i] = []
		for y in range(mh):
			var py: float = float(y) * s
			for x in range(mw):
				var gi: int = _grid_val(g_grid, mw, mh, x, y, 0)
				if gi != 4:
					continue
				var pi_w: int = _grid_val(p_grid, mw, mh, x, y, -1)
				if pi_w < 0:
					water_tiles.append(Vector2i(x, y))
				var px: float = float(x) * s
				var phase: float = float((x * 7 + y * 13) % 23) * 0.28
				var gn: int = _grid_val(g_grid, mw, mh, x, y - 1, 4)
				var gs: int = _grid_val(g_grid, mw, mh, x, y + 1, 4)
				var gw: int = _grid_val(g_grid, mw, mh, x - 1, y, 4)
				var ge: int = _grid_val(g_grid, mw, mh, x + 1, y, 4)

				# North land -> 6px recessed dark bank lip + 3px shimmering foam + soft depth
				if gn != 4 and gn != 5:
					_add_rect(Rect2(px, py, s, 6.0), bank_south_col)
					_add_rect(Rect2(px, py, s, 2.0), bank_lip_edge)
					_add_rect(Rect2(px, py + 9.0, s, 4.0), bank_depth_fade)
					_add_foam(Rect2(px, py + 6.0, s, 3.0), foam_main_col, phase)
				elif gn == 5:
					# Bridge overhanging water to its South
					_add_rect(Rect2(px, py, s, 7.0), bridge_water_sh)

				# South land -> 3px shoreline rim + 3px shimmering foam
				if gs != 4 and gs != 5:
					_add_rect(Rect2(px, py + s - 3.0, s, 3.0), bank_bottom_col)
					_add_foam(Rect2(px, py + s - 6.0, s, 3.0), foam_side_col, phase + 1.1)

				# West land -> 4px recessed side bank + 3px shimmering foam
				if gw != 4 and gw != 5:
					_add_rect(Rect2(px, py, 4.0, s), bank_side_w)
					_add_foam(Rect2(px + 4.0, py, 3.0, s), foam_side_col, phase + 0.5)
				elif gw == 5:
					_add_rect(Rect2(px, py, 5.0, s), bridge_water_side)

				# East land -> 3px side bank rim + 3px shimmering foam
				if ge != 4 and ge != 5:
					_add_rect(Rect2(px + s - 3.0, py, 3.0, s), bank_side_e)
					_add_foam(Rect2(px + s - 6.0, py, 3.0, s), foam_side_col, phase + 1.8)

		# Precompute sampled T_WATER (4) sparkle / magma ember points (capped at <= 90)
		var total_water: int = water_tiles.size()
		if total_water > 0:
			var sample_count: int = mini(total_water, MAX_WATER_SPARKLES)
			var stride: float = float(total_water) / float(sample_count)
			for i in range(sample_count):
				var idx: int = mini(total_water - 1, int(floor(float(i) * stride)))
				var wt: Vector2i = water_tiles[idx]
				var h1: int = (wt.x * 37 + wt.y * 73 + i * 19) % 29
				var h2: int = (wt.x * 53 + wt.y * 41 + i * 23) % 29
				var ox: float = 9.0 + (float(h1) / 28.0) * (s - 18.0)
				var oy: float = 10.0 + (float(h2) / 28.0) * (s - 20.0)
				water_sparkles.append({
					"pos": Vector2(float(wt.x) * s + ox, float(wt.y) * s + oy),
					"phase": float((wt.x * 17 + wt.y * 31 + i * 11) % 62) * 0.10,
					"speed": 1.65 + float((wt.x + wt.y * 3 + i) % 7) * 0.24,
					"size": 2.2 + float((wt.x * 5 + wt.y + i) % 4) * 0.45,
					"wide": ((wt.x + wt.y + i) % 3 != 0),
				})

		# Pass 3: Crimson Carpet Antique-Gold Woven Border
		for y in range(mh):
			var py: float = float(y) * s
			for x in range(mw):
				if _grid_val(g_grid, mw, mh, x, y, 0) != 7:
					continue
				var px: float = float(x) * s
				var edge_n: bool = _grid_val(g_grid, mw, mh, x, y - 1, 7) != 7
				var edge_s: bool = _grid_val(g_grid, mw, mh, x, y + 1, 7) != 7
				var edge_w: bool = _grid_val(g_grid, mw, mh, x - 1, y, 7) != 7
				var edge_e: bool = _grid_val(g_grid, mw, mh, x + 1, y, 7) != 7

				if edge_n:
					_add_rect(Rect2(px, py, s, 1.0), carpet_hem)
					_add_rect(Rect2(px, py + 1.0, s, 3.0), carpet_gold)
					_add_rect(Rect2(px, py + 5.0, s, 1.0), carpet_thread)
				if edge_s:
					_add_rect(Rect2(px, py + s - 1.0, s, 1.0), carpet_hem)
					_add_rect(Rect2(px, py + s - 4.0, s, 3.0), carpet_gold)
					_add_rect(Rect2(px, py + s - 6.0, s, 1.0), carpet_thread)
				if edge_w:
					_add_rect(Rect2(px, py, 1.0, s), carpet_hem)
					_add_rect(Rect2(px + 1.0, py, 3.0, s), carpet_gold)
					_add_rect(Rect2(px + 5.0, py, 1.0, s), carpet_thread)
				if edge_e:
					_add_rect(Rect2(px + s - 1.0, py, 1.0, s), carpet_hem)
					_add_rect(Rect2(px + s - 4.0, py, 3.0, s), carpet_gold)
					_add_rect(Rect2(px + s - 6.0, py, 1.0, s), carpet_thread)

				# Ornate corner gold medallions where two carpet edges meet
				if edge_n and edge_w:
					_add_rect(Rect2(px + 1.0, py + 1.0, 4.0, 4.0), carpet_corner)
				if edge_n and edge_e:
					_add_rect(Rect2(px + s - 5.0, py + 1.0, 4.0, 4.0), carpet_corner)
				if edge_s and edge_w:
					_add_rect(Rect2(px + 1.0, py + s - 5.0, 4.0, 4.0), carpet_corner)
				if edge_s and edge_e:
					_add_rect(Rect2(px + s - 5.0, py + s - 5.0, 4.0, 4.0), carpet_corner)

		# Pass 4: Architectural Drop Shadows on Walkable Ground (14px ambient + 6px core)
		for y in range(mh):
			var py: float = float(y) * s
			for x in range(mw):
				if not _is_shadow_receiver(g_grid, p_grid, mw, mh, x, y):
					continue
				var px: float = float(x) * s
				var tall_n: bool = _is_tall_caster(g_grid, p_grid, mw, mh, x, y - 1)
				var tall_w: bool = _is_tall_caster(g_grid, p_grid, mw, mh, x - 1, y)

				if tall_n:
					_add_rect(Rect2(px, py, s, 14.0), amb_shadow_s)
					_add_rect(Rect2(px, py, s, 6.0), core_shadow_s)
					_add_rect(Rect2(px, py, s, 2.0), contact_shadow_s)

				if tall_w:
					# Avoid harshly double-darkening the inside NW corner when both N and W cast
					var y_amb: float = 14.0 if tall_n else 0.0
					var y_core: float = 6.0 if tall_n else 0.0
					if s - y_amb > 0.0:
						_add_rect(Rect2(px, py + y_amb, 14.0, s - y_amb), amb_shadow_w)
					if s - y_core > 0.0:
						_add_rect(Rect2(px, py + y_core, 6.0, s - y_core), core_shadow_w)

				if not tall_n and not tall_w and _is_tall_caster(g_grid, p_grid, mw, mh, x - 1, y - 1):
					_add_rect(Rect2(px, py, 10.0, 10.0), corner_shadow_out)
					_add_rect(Rect2(px, py, 5.0, 5.0), corner_shadow_in)

		# Pass 5: Roof Sunlit Ridge Bevels, Gable Trim, Roof-Eave Shadows & Exposed Wall Top Bevels
		for y in range(mh):
			var py: float = float(y) * s
			for x in range(mw):
				var gi: int = _grid_val(g_grid, mw, mh, x, y, 0)
				var px: float = float(x) * s
				if gi == 10:
					var gn: int = _grid_val(g_grid, mw, mh, x, y - 1, -1)
					var gs: int = _grid_val(g_grid, mw, mh, x, y + 1, -1)
					var gw: int = _grid_val(g_grid, mw, mh, x - 1, y, -1)
					var ge: int = _grid_val(g_grid, mw, mh, x + 1, y, -1)

					if gn != 10:
						_add_rect(Rect2(px, py, s, 3.0), roof_ridge_col)
						_add_rect(Rect2(px, py, s, 1.0), roof_crest_col)
					if gw != 10:
						_add_rect(Rect2(px, py, 2.0, s), roof_gable_l)
					if ge != 10:
						_add_rect(Rect2(px + s - 3.0, py, 3.0, s), roof_gable_r)
					if gs in ROOF_OVERHANG_TARGETS:
						_add_rect(Rect2(px, py + s - 2.0, s, 2.0), roof_eave_lip)
						_add_rect(Rect2(px, py + s, s, 4.0), roof_eave_shadow)
						_add_rect(Rect2(px, py + s + 4.0, s, 3.0), roof_eave_soft)
				elif gi == 8 or gi == 14:
					var gn_wall: int = _grid_val(g_grid, mw, mh, x, y - 1, gi)
					if not (gn_wall in TALL_GROUND_TILES):
						_add_rect(Rect2(px, py, s, 2.0), wall_top_bevel)

		# Pass 6: Bridge Timber Guardrails along 5=bridge edges bordering 4=water
		for y in range(mh):
			var py: float = float(y) * s
			for x in range(mw):
				if _grid_val(g_grid, mw, mh, x, y, 0) != 5:
					continue
				var px: float = float(x) * s
				if _grid_val(g_grid, mw, mh, x - 1, y, 5) == 4:
					_add_rect(Rect2(px, py, 4.0, s), rail_timber)
					_add_rect(Rect2(px + 1.0, py, 2.0, s), rail_highlight)
					_add_rect(Rect2(px, py + 6.0, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + 1.0, py + 7.0, 3.0, 3.0), rail_post_cap)
					_add_rect(Rect2(px, py + s - 11.0, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + 1.0, py + s - 10.0, 3.0, 3.0), rail_post_cap)
				if _grid_val(g_grid, mw, mh, x + 1, y, 5) == 4:
					_add_rect(Rect2(px + s - 4.0, py, 4.0, s), rail_timber)
					_add_rect(Rect2(px + s - 3.0, py, 2.0, s), rail_highlight)
					_add_rect(Rect2(px + s - 5.0, py + 6.0, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + s - 4.0, py + 7.0, 3.0, 3.0), rail_post_cap)
					_add_rect(Rect2(px + s - 5.0, py + s - 11.0, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + s - 4.0, py + s - 10.0, 3.0, 3.0), rail_post_cap)
				if _grid_val(g_grid, mw, mh, x, y - 1, 5) == 4:
					_add_rect(Rect2(px, py, s, 4.0), rail_timber)
					_add_rect(Rect2(px, py + 1.0, s, 2.0), rail_highlight)
					_add_rect(Rect2(px + 6.0, py, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + 7.0, py + 1.0, 3.0, 3.0), rail_post_cap)
					_add_rect(Rect2(px + s - 11.0, py, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + s - 10.0, py + 1.0, 3.0, 3.0), rail_post_cap)
				if _grid_val(g_grid, mw, mh, x, y + 1, 5) == 4:
					_add_rect(Rect2(px, py + s - 4.0, s, 4.0), rail_timber)
					_add_rect(Rect2(px, py + s - 3.0, s, 2.0), rail_highlight)
					_add_rect(Rect2(px + 6.0, py + s - 5.0, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + 7.0, py + s - 4.0, 3.0, 3.0), rail_post_cap)
					_add_rect(Rect2(px + s - 11.0, py + s - 5.0, 5.0, 5.0), rail_timber)
					_add_rect(Rect2(px + s - 10.0, py + s - 4.0, 3.0, 3.0), rail_post_cap)

		queue_redraw()

	func _collect_character_shadow_positions() -> Array[Vector2]:
		var out: Array[Vector2] = []
		if owner_map == null:
			return out

		# 1. Kaelen / active party leader
		var pnode_v: Variant = owner_map.get("_player_node")
		if pnode_v is Node2D and is_instance_valid(pnode_v):
			var pnode: Node2D = pnode_v as Node2D
			out.append(pnode.position + Vector2(0.0, 20.0))

		# 2. All 3 active party followers
		var fols_v: Variant = owner_map.get("_followers")
		if typeof(fols_v) == TYPE_ARRAY:
			var fols: Array = fols_v as Array
			for f_v in fols:
				if typeof(f_v) != TYPE_DICTIONARY:
					continue
				var fd: Dictionary = f_v as Dictionary
				var fnode_v: Variant = fd.get("node", null)
				if fnode_v is Node2D and is_instance_valid(fnode_v):
					var fnode: Node2D = fnode_v as Node2D
					out.append(fnode.position + Vector2(0.0, 19.0))

		# 3. Every NPC, Fortress Star & Recruitable Star that has a rendered character sprite
		var npcs_v: Variant = owner_map.get("_npcs")
		if typeof(npcs_v) == TYPE_ARRAY:
			var npcs_arr: Array = npcs_v as Array
			for npc_v in npcs_arr:
				if typeof(npc_v) != TYPE_DICTIONARY:
					continue
				var npc: Dictionary = npc_v as Dictionary
				var nnode_v: Variant = npc.get("node", null)
				if nnode_v is Node2D and is_instance_valid(nnode_v):
					var nnode: Node2D = nnode_v as Node2D
					if bool(nnode.get_meta("has_char_sprite", false)):
						out.append(nnode.position + Vector2(0.0, 20.0))

		# 4. Every Facility NPC with a character sprite
		var facs_v: Variant = owner_map.get("_facilities")
		if typeof(facs_v) == TYPE_ARRAY:
			var facs_arr: Array = facs_v as Array
			for fac_v in facs_arr:
				if typeof(fac_v) != TYPE_DICTIONARY:
					continue
				var fac: Dictionary = fac_v as Dictionary
				var fac_node_v: Variant = fac.get("node", null)
				if fac_node_v is Node2D and is_instance_valid(fac_node_v):
					var fac_node: Node2D = fac_node_v as Node2D
					if bool(fac_node.get_meta("has_char_sprite", false)):
						out.append(fac_node.position + Vector2(0.0, 20.0))

		return out

	func _draw() -> void:
		# 1. Precomputed architectural depth, shorelines, drop shadows, eaves, rails & trim
		var count: int = mini(static_rects.size(), static_colors.size())
		for i in range(count):
			draw_rect(static_rects[i], static_colors[i], true)

		# 2. Animated shimmering shoreline foam / magma crust
		var fcount: int = mini(foam_rects.size(), foam_colors.size())
		for i in range(fcount):
			var phase: float = foam_phases[i] if i < foam_phases.size() else 0.0
			var pulse: float = 0.78 + 0.22 * sin(anim_t * 2.4 + phase)
			var fc: Color = foam_colors[i]
			fc.a *= pulse
			draw_rect(foam_rects[i], fc, true)

		# 2b. Animated water sunlight/moonlight shimmer glints or mountain magma embers
		if animate and not water_sparkles.is_empty():
			if is_lava_biome:
				for sp in water_sparkles:
					var base_p: Vector2 = sp["pos"] as Vector2
					var ph: float = float(sp["phase"])
					var spd: float = float(sp["speed"])
					var sz: float = float(sp["size"])
					var cycle: float = fmod(anim_t * (0.42 + spd * 0.14) + ph * 0.22, 1.0)
					var alpha: float = sin(cycle * PI)
					if alpha < 0.06:
						continue
					var drift_x: float = sin(anim_t * 2.1 + ph) * 3.4
					var drift_y: float = -cycle * 14.0
					var p: Vector2 = base_p + Vector2(drift_x, drift_y)
					draw_circle(p, sz * 1.9, Color(1.0, 0.36, 0.08, alpha * 0.34))
					draw_circle(p, sz * 0.95, Color(1.0, 0.76, 0.24, alpha * 0.88))
					if alpha > 0.55:
						draw_circle(p, sz * 0.45, Color(1.0, 0.97, 0.76, alpha * 0.95))
			else:
				var soft_tint: Color = Color(0.76, 0.92, 1.0, 1.0) if is_moonlit_biome else Color(1.0, 0.97, 0.84, 1.0)
				var peak_tint: Color = Color(0.92, 0.98, 1.0, 1.0) if is_moonlit_biome else Color(1.0, 0.99, 0.94, 1.0)
				for sp in water_sparkles:
					var base_p: Vector2 = sp["pos"] as Vector2
					var ph: float = float(sp["phase"])
					var spd: float = float(sp["speed"])
					var sz: float = float(sp["size"])
					var raw_tw: float = sin(anim_t * spd + ph)
					if raw_tw <= 0.08:
						continue
					var tw: float = pow(raw_tw, 2.2)
					var p: Vector2 = base_p + Vector2(cos(anim_t * 0.85 + ph) * 2.2, 0.0)
					var bar_w: float = sz * (2.6 if bool(sp["wide"]) else 1.7) * (0.55 + 0.45 * tw)
					draw_line(p - Vector2(bar_w, 0.0), p + Vector2(bar_w, 0.0), Color(soft_tint.r, soft_tint.g, soft_tint.b, tw * 0.58), 2.0)
					if tw > 0.32:
						var star_r: float = sz * 1.35 * tw
						draw_line(p - Vector2(star_r, 0.0), p + Vector2(star_r, 0.0), Color(peak_tint.r, peak_tint.g, peak_tint.b, tw * 0.92), 1.3)
						draw_line(p - Vector2(0.0, star_r * 0.85), p + Vector2(0.0, star_r * 0.85), Color(peak_tint.r, peak_tint.g, peak_tint.b, tw * 0.85), 1.3)
						draw_circle(p, 1.35, Color(1.0, 1.0, 1.0, tw))

		# 3. Grounded elliptical character shadows under Kaelen, followers, NPCs & Stars
		var shadow_positions: Array[Vector2] = _collect_character_shadow_positions()
		if not shadow_positions.is_empty():
			var outer_col: Color = Color(0.03, 0.02, 0.07, 0.16)
			var core_col: Color = Color(0.03, 0.02, 0.07, 0.34)
			for spos in shadow_positions:
				draw_set_transform(spos, 0.0, Vector2(1.0, 0.40))
				draw_circle(Vector2.ZERO, 16.5, outer_col)
				draw_circle(Vector2.ZERO, 12.5, core_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class AmbientWildlifeLayer extends Node2D:
	## Lightweight procedural regional wildlife overlay (z_index = 12, above buildings & trees):
	## Gliding White River-Gulls on coastal/harbor/island maps, Warm Golden Fireflies on shrine/woods/marsh maps,
	## and Drifting Autumn Cedar Leaves on Greenhollow, Cedarvale & Border Watch Road.
	var wildlife_mode: String = ""
	var map_pixel_size: Vector2 = Vector2(1152.0, 864.0)
	var actors: Array[Dictionary] = []
	var anim_t: float = 0.0
	var animate: bool = true

	func get_wildlife_mode() -> String:
		return wildlife_mode

	func get_actor_count() -> int:
		return actors.size()

	func configure(mode: String, mw: int, mh: int, density_mult: float = 1.0) -> void:
		wildlife_mode = mode
		map_pixel_size = Vector2(float(maxi(1, mw) * TILE_SIZE), float(maxi(1, mh) * TILE_SIZE))
		actors.clear()
		anim_t = 0.0
		if mode == "":
			visible = false
			queue_redraw()
			return
		visible = true
		var px_w: float = map_pixel_size.x
		var px_h: float = map_pixel_size.y

		if mode == "gulls":
			var gull_count: int = clampi(int(px_w / 240.0) + 2, 5, 8)
			for i in range(gull_count):
				var fx: float = fmod(float(i * 211 + 85), maxf(240.0, px_w))
				var fy: float = fmod(float(i * 157 + 60), maxf(180.0, px_h))
				var dir_x: float = 1.0 if (i % 3 != 0) else -1.0
				var speed: float = 34.0 + float((i * 11) % 19)
				var vy: float = -10.0 + float((i * 7) % 21)
				actors.append({
					"pos": Vector2(fx, fy),
					"vel": Vector2(dir_x * speed, vy),
					"phase": float(i) * 1.15,
					"wing_speed": 3.2 + float(i % 4) * 0.45,
					"scale": 0.88 + float(i % 4) * 0.11,
				})
		elif mode == "fireflies":
			var base_ff: int = clampi(int((px_w * px_h) / 48000.0) + 12, 16, 26)
			var ff_count: int = clampi(int(round(float(base_ff) * maxf(1.0, density_mult))), 16, 46)
			for i in range(ff_count):
				var hx: float = 48.0 + fmod(float(i * 193 + 47), maxf(120.0, px_w - 96.0))
				var hy: float = 48.0 + fmod(float(i * 139 + 31), maxf(120.0, px_h - 96.0))
				actors.append({
					"home": Vector2(hx, hy),
					"pos": Vector2(hx, hy),
					"phase": float(i) * 0.83,
					"drift_rx": 20.0 + float((i * 13) % 34),
					"drift_ry": 14.0 + float((i * 17) % 26),
					"speed_x": 0.42 + float(i % 5) * 0.11,
					"speed_y": 0.58 + float((i + 2) % 4) * 0.13,
					"blink_speed": 1.6 + float(i % 5) * 0.32,
					"size": 2.0 + float(i % 3) * 0.45,
				})
		elif mode == "leaves":
			var leaf_palette: Array[Color] = [
				Color(0.80, 0.30, 0.16, 0.94),
				Color(0.88, 0.48, 0.18, 0.94),
				Color(0.92, 0.70, 0.22, 0.92),
				Color(0.68, 0.20, 0.18, 0.92),
			]
			var leaf_count: int = clampi(int((px_w * px_h) / 52000.0) + 10, 14, 24)
			for i in range(leaf_count):
				var lx: float = fmod(float(i * 173 + 35), maxf(160.0, px_w))
				var ly: float = fmod(float(i * 127 + 25), maxf(160.0, px_h))
				actors.append({
					"pos": Vector2(lx, ly),
					"vx": 18.0 + float((i * 9) % 16),
					"vy": 14.0 + float((i * 7) % 12),
					"sway_amp": 12.0 + float((i * 5) % 16),
					"sway_speed": 1.8 + float(i % 4) * 0.35,
					"rot_speed": 1.9 + float(i % 5) * 0.42,
					"phase": float(i) * 0.95,
					"color": leaf_palette[i % leaf_palette.size()],
					"size": 3.4 + float(i % 3) * 0.65,
				})
		queue_redraw()

	func _process(delta: float) -> void:
		if not animate or wildlife_mode == "":
			return
		anim_t += delta
		var margin: float = 84.0
		var max_x: float = map_pixel_size.x + margin
		var max_y: float = map_pixel_size.y + margin

		if wildlife_mode == "gulls":
			for a in actors:
				var p: Vector2 = a.get("pos", Vector2.ZERO) as Vector2
				var v: Vector2 = a.get("vel", Vector2(36.0, 0.0)) as Vector2
				var ph: float = float(a.get("phase", 0.0))
				p += v * delta
				p.y += sin(anim_t * 1.1 + ph) * 6.0 * delta
				if p.x > max_x:
					p.x = -margin
				elif p.x < -margin:
					p.x = max_x
				if p.y > max_y:
					p.y = -margin
				elif p.y < -margin:
					p.y = max_y
				a["pos"] = p
		elif wildlife_mode == "fireflies":
			for a in actors:
				var home: Vector2 = a.get("home", Vector2.ZERO) as Vector2
				var ph: float = float(a.get("phase", 0.0))
				var rx: float = float(a.get("drift_rx", 24.0))
				var ry: float = float(a.get("drift_ry", 18.0))
				var sx: float = float(a.get("speed_x", 0.5))
				var sy: float = float(a.get("speed_y", 0.7))
				var nx: float = home.x + sin(anim_t * sx + ph) * rx
				var ny: float = home.y + cos(anim_t * sy + ph * 1.3) * ry
				a["pos"] = Vector2(nx, ny)
		elif wildlife_mode == "leaves":
			for a in actors:
				var p: Vector2 = a.get("pos", Vector2.ZERO) as Vector2
				var vx: float = float(a.get("vx", 22.0))
				var vy: float = float(a.get("vy", 18.0))
				var sway_s: float = float(a.get("sway_speed", 2.0))
				var sway_a: float = float(a.get("sway_amp", 14.0))
				var ph: float = float(a.get("phase", 0.0))
				p.x += (vx + cos(anim_t * sway_s + ph) * sway_a) * delta
				p.y += vy * delta
				if p.x > max_x:
					p.x = -margin * 0.5
				if p.y > max_y:
					p.y = -margin * 0.5
				a["pos"] = p

		queue_redraw()

	func _draw() -> void:
		if wildlife_mode == "" or actors.is_empty():
			return

		if wildlife_mode == "gulls":
			var shadow_col: Color = Color(0.04, 0.06, 0.12, 0.16)
			var wing_tip_col: Color = Color(0.56, 0.65, 0.76, 0.92)
			var body_col: Color = Color(0.97, 0.97, 0.95, 0.96)
			var beak_col: Color = Color(0.95, 0.74, 0.28, 0.96)
			for a in actors:
				var p: Vector2 = a.get("pos", Vector2.ZERO) as Vector2
				var v: Vector2 = a.get("vel", Vector2(36.0, 0.0)) as Vector2
				var ph: float = float(a.get("phase", 0.0))
				var ws: float = float(a.get("wing_speed", 3.6))
				var sc: float = float(a.get("scale", 1.0))
				var flap_raw: float = sin(anim_t * ws + ph)
				var flap: float = clampf(flap_raw * 1.25, -0.85, 0.95)
				var wing_lift: float = flap * 5.2 * sc
				var facing_x: float = 1.0 if v.x >= 0.0 else -1.0

				# Soft altitude ground shadow
				var sh_pos: Vector2 = p + Vector2(14.0 * sc, 30.0 * sc)
				draw_set_transform(sh_pos, 0.0, Vector2(1.0, 0.45))
				draw_circle(Vector2.ZERO, 8.5 * sc, shadow_col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

				# 32-bit pixel gliding river-gull silhouette (swept M/V wings + crisp body)
				var nose: Vector2 = p + Vector2(facing_x * 7.0 * sc, 0.0)
				var tail: Vector2 = p + Vector2(-facing_x * 6.0 * sc, 1.0 * sc)
				var left_mid: Vector2 = p + Vector2(-facing_x * 1.0 * sc, -4.5 * sc - wing_lift * 0.45)
				var left_tip: Vector2 = p + Vector2(-facing_x * 9.5 * sc, -7.5 * sc - wing_lift)
				var right_mid: Vector2 = p + Vector2(facing_x * 1.0 * sc, 4.5 * sc - wing_lift * 0.35)
				var right_tip: Vector2 = p + Vector2(-facing_x * 7.5 * sc, 8.0 * sc - wing_lift * 0.85)

				draw_line(p, left_mid, body_col, 2.8 * sc)
				draw_line(left_mid, left_tip, wing_tip_col, 2.2 * sc)
				draw_line(p, right_mid, body_col, 2.8 * sc)
				draw_line(right_mid, right_tip, wing_tip_col, 2.2 * sc)
				draw_line(tail, nose, body_col, 3.0 * sc)
				draw_rect(Rect2(nose.x - 1.2 * sc, nose.y - 1.2 * sc, 2.6 * sc, 2.4 * sc), beak_col, true)
		elif wildlife_mode == "fireflies":
			for a in actors:
				var p: Vector2 = a.get("pos", Vector2.ZERO) as Vector2
				var ph: float = float(a.get("phase", 0.0))
				var bs: float = float(a.get("blink_speed", 2.0))
				var sz: float = float(a.get("size", 2.4))
				var glow: float = pow(0.5 + 0.5 * sin(anim_t * bs + ph), 1.6)
				draw_circle(p, sz * 3.8, Color(1.0, 0.80, 0.22, 0.09 + 0.16 * glow))
				draw_circle(p, sz * 1.9, Color(1.0, 0.92, 0.42, 0.22 + 0.38 * glow))
				draw_rect(Rect2(p.x - 1.5, p.y - 1.5, 3.0, 3.0), Color(1.0, 0.99, 0.78, 0.52 + 0.48 * glow), true)
		elif wildlife_mode == "leaves":
			var leaf_shadow: Color = Color(0.06, 0.04, 0.05, 0.12)
			for a in actors:
				var p: Vector2 = a.get("pos", Vector2.ZERO) as Vector2
				var ph: float = float(a.get("phase", 0.0))
				var rs: float = float(a.get("rot_speed", 2.4))
				var sz: float = float(a.get("size", 4.0))
				var col: Color = a.get("color", Color(0.86, 0.45, 0.18, 0.94)) as Color
				var tumble: float = cos(anim_t * rs + ph)
				var ang: float = sin(anim_t * rs * 0.65 + ph) * 0.9
				var sx: float = maxf(0.28, absf(tumble))

				# Subtle ground shadow below drifting leaf
				draw_circle(p + Vector2(6.0, 14.0), sz * 0.55, leaf_shadow)

				draw_set_transform(p, ang, Vector2(sx, 1.0))
				var pts: PackedVector2Array = PackedVector2Array([
					Vector2(0.0, -sz),
					Vector2(sz * 0.72, -sz * 0.1),
					Vector2(0.0, sz),
					Vector2(-sz * 0.72, sz * 0.1),
				])
				draw_colored_polygon(pts, col)
				draw_line(Vector2(0.0, -sz * 0.75), Vector2(0.0, sz * 0.75), Color(1.0, 0.88, 0.52, 0.55), 1.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class FortressAtmosphereOverlay extends Node2D:
	## Lightweight Fortress Alabaster time-of-day atmospheric pass (z_index = 11):
	## Mode 0 (Golden Dawn): soft apricot-gold morning shimmer + diagonal sunbeam washes.
	## Mode 1 (Sunlit Noon): hidden (zero draw overhead).
	## Mode 2 (Lantern Dusk): warm amber lantern, brazier, window & save-crystal light halos.
	var mode: int = FORTRESS_ATMO_NOON
	var map_pixel_size: Vector2 = Vector2(1152.0, 864.0)
	var dusk_lights: Array[Dictionary] = []
	var anim_t: float = 0.0
	var animate: bool = true

	func _ready() -> void:
		if DisplayServer.get_name() != "headless":
			var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
			add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = add_mat

	func get_atmosphere_mode() -> int:
		return mode

	func get_dusk_light_count() -> int:
		return dusk_lights.size()

	func configure(target_mode: int, mw: int, mh: int, g_grid: Array, p_grid: Array, extra_lanterns: Array[Vector2i]) -> void:
		mode = clampi(target_mode, FORTRESS_ATMO_DAWN, FORTRESS_ATMO_DUSK)
		map_pixel_size = Vector2(float(maxi(1, mw) * TILE_SIZE), float(maxi(1, mh) * TILE_SIZE))
		dusk_lights.clear()
		if mode == FORTRESS_ATMO_NOON or g_grid.is_empty():
			visible = false
			queue_redraw()
			return
		visible = true
		if mode == FORTRESS_ATMO_DUSK:
			var seen: Dictionary = {}
			var s: float = float(TILE_SIZE)
			for y in range(mini(mh, p_grid.size())):
				var prow_v: Variant = p_grid[y]
				if typeof(prow_v) != TYPE_ARRAY:
					continue
				var prow: Array = prow_v as Array
				for x in range(mini(mw, prow.size())):
					var pi: int = int(prow[x])
					var lkind: String = ""
					if pi == 20:
						lkind = "lantern"
					elif pi == 23:
						lkind = "brazier"
					elif pi == 29:
						lkind = "crystal"
					if lkind != "":
						var tv: Vector2i = Vector2i(x, y)
						seen[tv] = true
						dusk_lights.append({
							"pos": Vector2(float(x) * s + s * 0.5, float(y) * s + s * 0.5),
							"kind": lkind,
							"phase": float((x * 17 + y * 31) % 41) * 0.15,
						})
			for i in range(extra_lanterns.size()):
				var ltv: Vector2i = extra_lanterns[i]
				if seen.has(ltv):
					continue
				seen[ltv] = true
				dusk_lights.append({
					"pos": Vector2(float(ltv.x) * s + s * 0.5, float(ltv.y) * s + s * 0.5),
					"kind": "lantern",
					"phase": float(i) * 0.91,
				})
			for y in range(mini(mh, g_grid.size())):
				var grow_v: Variant = g_grid[y]
				if typeof(grow_v) != TYPE_ARRAY:
					continue
				var grow: Array = grow_v as Array
				for x in range(mini(mw, grow.size())):
					var gi: int = int(grow[x])
					if gi == 9 or gi == 11:
						var wtv: Vector2i = Vector2i(x, y)
						if seen.has(wtv):
							continue
						seen[wtv] = true
						dusk_lights.append({
							"pos": Vector2(float(x) * s + s * 0.5, float(y) * s + s * 0.5),
							"kind": "window",
							"phase": float((x * 11 + y * 23) % 37) * 0.18,
						})
		queue_redraw()

	func _process(delta: float) -> void:
		if not animate or not visible:
			return
		anim_t += delta
		queue_redraw()

	func _draw() -> void:
		if not visible:
			return
		if mode == FORTRESS_ATMO_DAWN:
			var shimmer: float = 0.048 + 0.018 * sin(anim_t * 1.15)
			draw_rect(Rect2(Vector2.ZERO, map_pixel_size), Color(1.0, 0.88, 0.66, shimmer), true)
			var beam_count: int = 6
			var span_x: float = map_pixel_size.x + 260.0
			var step_x: float = span_x / float(beam_count)
			var h: float = map_pixel_size.y
			for i in range(beam_count):
				var bx: float = -160.0 + float(i) * step_x
				var bw: float = 78.0 + float(i % 3) * 26.0
				var slant: float = h * 0.42
				var wave: float = 0.5 + 0.5 * sin(anim_t * 0.85 + float(i) * 1.1)
				var alpha: float = 0.045 + 0.038 * wave
				var poly: PackedVector2Array = PackedVector2Array([
					Vector2(bx, 0.0),
					Vector2(bx + bw, 0.0),
					Vector2(bx + bw + slant, h),
					Vector2(bx + slant, h),
				])
				draw_colored_polygon(poly, Color(1.0, 0.90, 0.64, alpha))
		elif mode == FORTRESS_ATMO_DUSK:
			for light in dusk_lights:
				var pos_v: Variant = light.get("pos", Vector2.ZERO)
				var pos: Vector2 = pos_v as Vector2 if pos_v is Vector2 else Vector2.ZERO
				var kind: String = str(light.get("kind", "lantern"))
				var ph: float = float(light.get("phase", 0.0))
				var flick: float = 0.5 + 0.35 * sin(anim_t * 2.8 + ph) + 0.15 * sin(anim_t * 6.4 + ph * 1.7)
				if kind == "brazier":
					draw_circle(pos, 74.0 + 6.0 * flick, Color(1.0, 0.58, 0.16, 0.11 + 0.05 * flick))
					draw_circle(pos, 46.0 + 4.0 * flick, Color(1.0, 0.74, 0.28, 0.16 + 0.06 * flick))
					draw_circle(pos, 22.0 + 2.0 * flick, Color(1.0, 0.90, 0.54, 0.22 + 0.08 * flick))
				elif kind == "window":
					draw_circle(pos, 44.0 + 3.0 * flick, Color(1.0, 0.70, 0.24, 0.09 + 0.04 * flick))
					draw_circle(pos, 22.0 + 2.0 * flick, Color(1.0, 0.84, 0.42, 0.15 + 0.05 * flick))
					draw_rect(Rect2(pos.x - 8.0, pos.y - 10.0, 16.0, 18.0), Color(1.0, 0.88, 0.50, 0.18 + 0.06 * flick), true)
				elif kind == "crystal":
					draw_circle(pos, 58.0 + 4.5 * flick, Color(0.96, 0.84, 0.44, 0.08 + 0.04 * flick))
					draw_circle(pos, 34.0 + 3.0 * flick, Color(0.56, 0.94, 1.0, 0.14 + 0.06 * flick))
				else:
					var lpos: Vector2 = pos + Vector2(0.0, -4.0)
					draw_circle(lpos, 62.0 + 5.0 * flick, Color(1.0, 0.66, 0.20, 0.10 + 0.05 * flick))
					draw_circle(lpos, 38.0 + 3.5 * flick, Color(1.0, 0.80, 0.34, 0.15 + 0.06 * flick))
					draw_circle(lpos, 18.0 + 2.0 * flick, Color(1.0, 0.92, 0.56, 0.22 + 0.07 * flick))


class SaveCrystalPulseVisual extends Node2D:
	## Brief golden radial aura pulse & starburst motes spawned over the player tile on Save Crystal restore.
	var progress: float = 0.0:
		set(value):
			progress = clampf(value, 0.0, 1.0)
			queue_redraw()

	func _ready() -> void:
		if DisplayServer.get_name() != "headless":
			var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
			add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = add_mat

	func _draw() -> void:
		var t: float = clampf(progress, 0.0, 1.0)
		var env: float = sin(t * PI)
		if env <= 0.01:
			return
		var outer_r: float = lerpf(12.0, 62.0, t)
		var inner_r: float = lerpf(8.0, 42.0, t)
		draw_circle(Vector2.ZERO, outer_r, Color(1.0, 0.84, 0.30, 0.22 * env))
		draw_circle(Vector2.ZERO, inner_r, Color(1.0, 0.94, 0.62, 0.30 * env))
		draw_arc(Vector2.ZERO, outer_r, 0.0, TAU, 40, Color(1.0, 0.90, 0.42, 0.82 * env), 3.2, true)
		draw_arc(Vector2.ZERO, inner_r, 0.0, TAU, 36, Color(1.0, 0.98, 0.78, 0.90 * env), 1.8, true)
		for i in range(8):
			var ang: float = float(i) * (TAU / 8.0) + t * 1.4
			var dist: float = lerpf(10.0, 46.0, t)
			var mpos: Vector2 = Vector2(cos(ang) * dist, sin(ang) * dist * 0.72 - t * 18.0)
			var mr: float = lerpf(3.2, 1.4, t)
			draw_circle(mpos, mr * 1.6, Color(1.0, 0.82, 0.28, 0.36 * env))
			draw_circle(mpos, mr, Color(1.0, 0.98, 0.78, 0.92 * env))


func _ready() -> void:
	var ctx: Dictionary = SceneRouter.pending_context
	map_id = str(ctx.get("map_id", GameState.current_map))
	var spawn_id: String = str(ctx.get("spawn_id", "default"))

	_tile_layer = Node2D.new()
	add_child(_tile_layer)
	_depth_overlay = MapDepthOverlay.new()
	_depth_overlay.owner_map = self
	_depth_overlay.z_index = 2
	_depth_overlay.animate = DisplayServer.get_name() != "headless"
	add_child(_depth_overlay)
	_fortress_decor_layer = Node2D.new()
	_fortress_decor_layer.z_index = 2
	add_child(_fortress_decor_layer)
	_entity_layer = Node2D.new()
	_entity_layer.y_sort_enabled = true
	_entity_layer.z_index = 5
	add_child(_entity_layer)
	_ambient_glow_layer = AmbientGlowLayer.new()
	_ambient_glow_layer.owner_map = self
	_ambient_glow_layer.z_index = 6
	_ambient_glow_layer.animate = DisplayServer.get_name() != "headless"
	add_child(_ambient_glow_layer)
	_fortress_atmo_overlay = FortressAtmosphereOverlay.new()
	_fortress_atmo_overlay.z_index = 11
	_fortress_atmo_overlay.animate = DisplayServer.get_name() != "headless"
	add_child(_fortress_atmo_overlay)
	_ambient_wildlife_layer = AmbientWildlifeLayer.new()
	_ambient_wildlife_layer.z_index = 12
	_ambient_wildlife_layer.animate = DisplayServer.get_name() != "headless"
	add_child(_ambient_wildlife_layer)

	_load_map_world(map_id, spawn_id)
	_build_hud()
	_build_fade_curtain()

	_connect_global_signals()
	_apply_ng_plus_carryover_if_needed()

	if _check_ending_transition():
		return

	_show_current_map_location_ribbon()
	_check_chapter_auto_scene()
	_maybe_show_chapter_title_card(GameState.current_chapter)
	check_and_show_new_medals()


func _build_fade_curtain() -> void:
	if _fade_curtain_layer != null and is_instance_valid(_fade_curtain_layer):
		return
	_fade_curtain_layer = CanvasLayer.new()
	_fade_curtain_layer.layer = FADE_CURTAIN_LAYER
	add_child(_fade_curtain_layer)

	_fade_curtain_rect = ColorRect.new()
	_fade_curtain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_curtain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_curtain_rect.color = Color(0.03, 0.02, 0.05, 0.0)
	_fade_curtain_rect.visible = false
	_fade_curtain_layer.add_child(_fade_curtain_rect)


func _clear_layer_children(layer: Node) -> void:
	if layer == null or not is_instance_valid(layer):
		return
	var kids: Array[Node] = layer.get_children()
	for child in kids:
		layer.remove_child(child)
		child.queue_free()


func _load_map_world(target_map_id: String, spawn_id: String = "default") -> void:
	map_id = target_map_id
	GameState.current_map = map_id
	GameState.discovered_maps[map_id] = true
	SceneRouter.pending_context = {"map_id": map_id, "spawn_id": spawn_id}
	SceneRouter.current_scene_name = "map"

	map_meta = DataRegistry.maps.get(map_id, {"id": map_id, "name": map_id.capitalize(), "biome": "meadow", "bgm": "bgm_town_peaceful"})
	blueprint = DataRegistry.map_blueprints.get(map_id, _build_fallback_blueprint())

	# Dynamic castle tier & Act III/IV wartime overworld BGM!
	AudioManager.play_bgm(_resolve_map_bgm(), 0.5)

	_clear_layer_children(_tile_layer)
	_clear_layer_children(_fortress_decor_layer)
	_clear_layer_children(_entity_layer)
	_cleanup_restore_pulse()
	clear_ambient_bark()
	_ambient_bark_global_cd = 1.5
	_ambient_bark_star_last_time.clear()
	_particles_node = null
	_player_node = null
	_player_sprite = null
	_camera = null
	_followers.clear()
	_fortress_lantern_tiles.clear()
	_talk_counts.clear()
	_step_counter = 0.0
	_encounter_threshold = _roll_encounter_threshold()
	_footstep_timer = 0.0
	_npc_breath_t = 0.0
	_dungeon_sanctum_notice_shown = false

	_build_map_visuals()
	_spawn_player(spawn_id)
	_rebuild_party_train()
	_spawn_entities()
	_apply_fortress_atmosphere_layers()
	if _depth_overlay != null and is_instance_valid(_depth_overlay):
		_depth_overlay.queue_redraw()
	_rebuild_ambient_glow_layer()
	_rebuild_ambient_wildlife_layer()
	_spawn_biome_particles()
	_build_biome_atmosphere()


func load_map(target_map_id: String, spawn_id: String = "default") -> void:
	if target_map_id == "":
		return
	_load_map_world(target_map_id, spawn_id)

	if _loc_lbl != null and is_instance_valid(_loc_lbl):
		_loc_lbl.text = str(map_meta.get("name", map_id))
	if _minimap_panel != null and is_instance_valid(_minimap_panel) and _minimap != null and is_instance_valid(_minimap):
		var aspect: float = float(maxi(1, width)) / float(maxi(1, height))
		var map_w: float = 220.0
		var map_h: float = clampf(map_w / aspect, 100.0, 152.0)
		_minimap_panel.custom_minimum_size = Vector2(map_w + 12.0, map_h + 32.0)
		_minimap.custom_minimum_size = Vector2(map_w, map_h)
		_minimap_panel.visible = _minimap_visible
		_minimap.queue_redraw()
	_refresh_hud()
	_update_interact_hint()

	if _check_ending_transition():
		return
	_show_current_map_location_ribbon()
	_check_chapter_auto_scene()
	_maybe_show_chapter_title_card(GameState.current_chapter)
	check_and_show_new_medals()


func _has_blocking_overlay_open() -> bool:
	if _ending_transitioning:
		return true
	if _dialogue_box != null and is_instance_valid(_dialogue_box) and _dialogue_box.visible:
		return true
	if _facility_ui != null and is_instance_valid(_facility_ui) and _facility_ui.visible:
		return true
	if _fishing_ui != null and is_instance_valid(_fishing_ui) and _fishing_ui.visible:
		return true
	if _pause_menu != null and is_instance_valid(_pause_menu) and _pause_menu.visible:
		return true
	if _world_map_visible or _plaque_modal_visible or _sq_modal_visible or _controls_modal_visible:
		return true
	if _chatter_panel != null and is_instance_valid(_chatter_panel) and _chatter_panel.visible:
		return true
	return false


func _transition_to_map(target_map_id: String, spawn_id: String = "default") -> void:
	if target_map_id == "" or _map_transitioning:
		return
	if DisplayServer.get_name() == "headless" or _fade_curtain_rect == null or not is_instance_valid(_fade_curtain_rect):
		load_map(target_map_id, spawn_id)
		return

	_map_transitioning = true
	_ui_locked = true
	if _fade_curtain_tween != null and _fade_curtain_tween.is_running():
		_fade_curtain_tween.kill()
	_fade_curtain_rect.visible = true
	_fade_curtain_rect.color = Color(0.03, 0.02, 0.05, 0.0)

	_fade_curtain_tween = create_tween()
	_fade_curtain_tween.tween_property(_fade_curtain_rect, "color:a", 1.0, PORTAL_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fade_curtain_tween.tween_callback(func() -> void:
		load_map(target_map_id, spawn_id)
	)
	_fade_curtain_tween.tween_property(_fade_curtain_rect, "color:a", 0.0, PORTAL_FADE_IN_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade_curtain_tween.tween_callback(func() -> void:
		if is_instance_valid(_fade_curtain_rect):
			_fade_curtain_rect.visible = false
		_map_transitioning = false
		if not _has_blocking_overlay_open():
			_ui_locked = false
	)


func resolve_footstep_sfx(tx: int, ty: int) -> String:
	var g_idx: int = 0
	if ty >= 0 and ty < ground_grid.size():
		var grow: Array = ground_grid[ty]
		if tx >= 0 and tx < grow.size():
			g_idx = int(grow[tx])
	if g_idx in STONE_FOOTSTEP_TILES:
		return "sfx_footstep_stone"
	if map_id == "world_overworld":
		return "sfx_footstep_grass"
	if map_id in FORTRESS_WINGS:
		return "sfx_footstep_stone"
	var mtype: String = str(map_meta.get("map_type", ""))
	if mtype in ["castle", "fortress", "palace", "city"]:
		return "sfx_footstep_stone"
	if _current_biome in STONE_FOOTSTEP_BIOMES:
		return "sfx_footstep_stone"
	return "sfx_footstep_grass"


func _get_ambient_glow_intensity() -> float:
	if map_id in FORTRESS_WINGS:
		var fmode: int = get_fortress_atmosphere_mode()
		if fmode == FORTRESS_ATMO_DUSK:
			return 1.45
		if fmode == FORTRESS_ATMO_DAWN:
			return 0.78
		return 1.0
	var mtype: String = str(map_meta.get("map_type", ""))
	if (map_id in ATMO_EMBER_MAPS) or (map_id in ATMO_TWILIGHT_MAPS) or (map_id in WAR_FRONTLINE_MAPS) or (mtype in WARM_LIT_MAP_TYPES):
		return 1.0
	if mtype in TOWN_LIT_MAP_TYPES:
		return 0.68
	return 0.45


func _rebuild_ambient_glow_layer() -> void:
	if _ambient_glow_layer == null or not is_instance_valid(_ambient_glow_layer):
		return
	var sources: Array[Dictionary] = []
	var seen_tiles: Dictionary = {}
	var intensity: float = _get_ambient_glow_intensity()
	var prop_rows_v: Variant = blueprint.get("props", [])
	if typeof(prop_rows_v) == TYPE_ARRAY:
		var prop_rows: Array = prop_rows_v as Array
		for y in range(mini(height, prop_rows.size())):
			var pr_v: Variant = prop_rows[y]
			if typeof(pr_v) != TYPE_ARRAY:
				continue
			var pr: Array = pr_v as Array
			for x in range(mini(width, pr.size())):
				var p_idx: int = int(pr[x])
				var kind: String = ""
				if p_idx == 20:
					kind = "lantern"
				elif p_idx == 23:
					kind = "brazier"
				elif p_idx == 29:
					kind = "crystal"
				if kind != "":
					var tv: Vector2i = Vector2i(x, y)
					seen_tiles[tv] = true
					var wpos: Vector2 = Vector2(float(x * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(y * TILE_SIZE) + float(TILE_SIZE) * 0.5)
					var phase: float = float((x * 13 + y * 29) % 37) * 0.17
					sources.append({
						"pos": wpos,
						"tile": tv,
						"kind": kind,
						"phase": phase,
						"intensity": intensity,
					})

	# Include tier-unlocked Fortress Alabaster festival lanterns
	for i in range(_fortress_lantern_tiles.size()):
		var ltv: Vector2i = _fortress_lantern_tiles[i]
		if seen_tiles.has(ltv):
			continue
		seen_tiles[ltv] = true
		var lwpos: Vector2 = Vector2(float(ltv.x * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(ltv.y * TILE_SIZE) + float(TILE_SIZE) * 0.5)
		sources.append({
			"pos": lwpos,
			"tile": ltv,
			"kind": "lantern",
			"phase": float(i) * 0.85,
			"intensity": intensity,
		})

	_ambient_glow_layer.glow_sources = sources
	_ambient_glow_layer.queue_redraw()


func _resolve_wildlife_mode(target_map_id: String = "") -> String:
	var mid: String = target_map_id if target_map_id != "" else map_id
	if (mid in FORTRESS_WINGS) and get_fortress_atmosphere_mode() == FORTRESS_ATMO_DUSK:
		return "fireflies"
	if mid in WILDLIFE_GULL_MAPS:
		return "gulls"
	if mid in WILDLIFE_FIREFLY_MAPS:
		return "fireflies"
	if mid in WILDLIFE_LEAF_MAPS:
		return "leaves"
	return ""


func _rebuild_ambient_wildlife_layer() -> void:
	if _ambient_wildlife_layer == null or not is_instance_valid(_ambient_wildlife_layer):
		return
	var mode: String = _resolve_wildlife_mode(map_id)
	var density_mult: float = 1.65 if ((map_id in FORTRESS_WINGS) and get_fortress_atmosphere_mode() == FORTRESS_ATMO_DUSK) else 1.0
	_ambient_wildlife_layer.configure(mode, width, height, density_mult)


func get_ambient_wildlife_layer() -> Node2D:
	return _ambient_wildlife_layer


func get_depth_overlay() -> Node2D:
	return _depth_overlay


func get_ambient_glow_layer() -> Node2D:
	return _ambient_glow_layer


func get_fortress_atmosphere_overlay() -> Node2D:
	return _fortress_atmo_overlay


static func _get_game_state_node() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var st: SceneTree = ml as SceneTree
		if st.root != null:
			return st.root.get_node_or_null("GameState")
	return null


static func get_fortress_atmosphere_mode() -> int:
	var gs: Node = _get_game_state_node()
	if gs == null:
		return FORTRESS_ATMO_NOON
	var flags_v: Variant = gs.get("flags")
	if typeof(flags_v) != TYPE_DICTIONARY:
		return FORTRESS_ATMO_NOON
	var flags_d: Dictionary = flags_v as Dictionary
	var raw: Variant = flags_d.get(FORTRESS_ATMO_FLAG, FORTRESS_ATMO_NOON)
	var mode: int = FORTRESS_ATMO_NOON
	if typeof(raw) == TYPE_INT or typeof(raw) == TYPE_FLOAT:
		mode = int(raw)
	return clampi(mode, FORTRESS_ATMO_DAWN, FORTRESS_ATMO_DUSK)


static func get_fortress_atmosphere_label(mode: int = -1) -> String:
	var m: int = get_fortress_atmosphere_mode() if mode < 0 else clampi(mode, FORTRESS_ATMO_DAWN, FORTRESS_ATMO_DUSK)
	match m:
		FORTRESS_ATMO_DAWN:
			return "✦ Dawn"
		FORTRESS_ATMO_DUSK:
			return "☾ Dusk"
		_:
			return "☀ Noon"


static func get_fortress_atmosphere_tint(mode: int = -1) -> Color:
	var m: int = get_fortress_atmosphere_mode() if mode < 0 else clampi(mode, FORTRESS_ATMO_DAWN, FORTRESS_ATMO_DUSK)
	match m:
		FORTRESS_ATMO_DAWN:
			return Color(1.06, 0.96, 0.88, 1.0)
		FORTRESS_ATMO_DUSK:
			return Color(0.76, 0.78, 0.94, 1.0)
		_:
			return Color(1.0, 1.0, 1.0, 1.0)


static func _get_fortress_atmosphere_full_name(mode: int) -> String:
	match clampi(mode, FORTRESS_ATMO_DAWN, FORTRESS_ATMO_DUSK):
		FORTRESS_ATMO_DAWN:
			return "Golden Dawn"
		FORTRESS_ATMO_DUSK:
			return "Lantern Dusk"
		_:
			return "Sunlit Noon"


func is_fortress_map(target_map_id: String = "") -> bool:
	var mid: String = target_map_id if target_map_id != "" else map_id
	return mid in FORTRESS_WINGS


func set_fortress_atmosphere_mode(mode: int) -> int:
	var clamped: int = clampi(mode, FORTRESS_ATMO_DAWN, FORTRESS_ATMO_DUSK)
	GameState.set_flag(FORTRESS_ATMO_FLAG, clamped)
	_apply_fortress_atmosphere_visuals()
	return clamped


func cycle_fortress_atmosphere() -> int:
	var next_mode: int = (get_fortress_atmosphere_mode() + 1) % 3
	var applied: int = set_fortress_atmosphere_mode(next_mode)
	AudioManager.play_sfx("sfx_cursor")
	if is_fortress_map():
		_show_toast(
			"Fortress Alabaster Lighting",
			"%s — %s  (Press [V] to cycle)" % [get_fortress_atmosphere_label(applied), _get_fortress_atmosphere_full_name(applied)],
			"info"
		)
	return applied


func _apply_fortress_atmosphere_layers() -> void:
	var on_fortress: bool = is_fortress_map()
	var fmode: int = get_fortress_atmosphere_mode()
	var tint: Color = get_fortress_atmosphere_tint(fmode) if on_fortress else Color(1.0, 1.0, 1.0, 1.0)
	_fortress_world_tint = tint
	if _tile_layer != null and is_instance_valid(_tile_layer):
		_tile_layer.modulate = tint
	if _depth_overlay != null and is_instance_valid(_depth_overlay):
		_depth_overlay.modulate = tint
		if on_fortress:
			_depth_overlay.is_moonlit_biome = (fmode == FORTRESS_ATMO_DUSK)
			_depth_overlay.queue_redraw()
	if _fortress_decor_layer != null and is_instance_valid(_fortress_decor_layer):
		_fortress_decor_layer.modulate = tint
	if _entity_layer != null and is_instance_valid(_entity_layer):
		_entity_layer.modulate = tint
	if _fortress_atmo_overlay != null and is_instance_valid(_fortress_atmo_overlay):
		if on_fortress:
			_fortress_atmo_overlay.configure(fmode, width, height, ground_grid, prop_grid, _fortress_lantern_tiles)
		else:
			_fortress_atmo_overlay.configure(FORTRESS_ATMO_NOON, width, height, [], [], [])


func _apply_fortress_atmosphere_visuals() -> void:
	_apply_fortress_atmosphere_layers()
	_rebuild_ambient_glow_layer()
	_rebuild_ambient_wildlife_layer()
	if _player_node != null and is_instance_valid(_player_node):
		_spawn_biome_particles()
	_build_biome_atmosphere()
	_refresh_atmosphere_button()


func _refresh_atmosphere_button() -> void:
	if _atmosphere_btn == null or not is_instance_valid(_atmosphere_btn):
		return
	var on_fortress: bool = is_fortress_map()
	_atmosphere_btn.visible = on_fortress
	if not on_fortress:
		return
	var fmode: int = get_fortress_atmosphere_mode()
	_atmosphere_btn.text = "%s [V]" % get_fortress_atmosphere_label(fmode)
	var border_col: Color = UITheme.BORDER_GOLD
	if fmode == FORTRESS_ATMO_DAWN:
		border_col = Color(1.0, 0.80, 0.44, 1.0)
	elif fmode == FORTRESS_ATMO_DUSK:
		border_col = Color(1.0, 0.68, 0.28, 1.0)
	_style_hud_button(_atmosphere_btn, border_col)


func _style_hud_button(btn: Button, accent: Color = UITheme.BORDER_GOLD) -> void:
	UITheme.style_button(btn, accent)
	btn.add_theme_font_size_override("font_size", 14)
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBox = btn.get_theme_stylebox(state_name)
		if sb is StyleBoxFlat:
			var flat: StyleBoxFlat = sb as StyleBoxFlat
			flat.content_margin_left = 8
			flat.content_margin_right = 8
			flat.content_margin_top = 5
			flat.content_margin_bottom = 5


func _exit_tree() -> void:
	if EventBus.notification_banner.is_connected(_show_toast):
		EventBus.notification_banner.disconnect(_show_toast)
	if EventBus.party_changed.is_connected(_on_party_changed):
		EventBus.party_changed.disconnect(_on_party_changed)
	if EventBus.chapter_advanced.is_connected(_on_chapter_advanced):
		EventBus.chapter_advanced.disconnect(_on_chapter_advanced)
	if EventBus.potch_changed.is_connected(_on_potch_changed):
		EventBus.potch_changed.disconnect(_on_potch_changed)
	if EventBus.star_recruited.is_connected(_on_star_recruited):
		EventBus.star_recruited.disconnect(_on_star_recruited)
	if EventBus.castle_tier_upgraded.is_connected(_on_castle_tier_upgraded):
		EventBus.castle_tier_upgraded.disconnect(_on_castle_tier_upgraded)
	if EventBus.ending_triggered.is_connected(_on_ending_triggered):
		EventBus.ending_triggered.disconnect(_on_ending_triggered)
	if EventBus.story_flag_changed.is_connected(_on_story_flag_changed):
		EventBus.story_flag_changed.disconnect(_on_story_flag_changed)
	if _medal_toast_tween != null and _medal_toast_tween.is_running():
		_medal_toast_tween.kill()
	_medal_toast_tween = null
	_medal_toast_queue.clear()
	_medal_toast_active = false
	if _title_card_tween != null and _title_card_tween.is_running():
		_title_card_tween.kill()
	_title_card_tween = null
	if _fade_curtain_tween != null and _fade_curtain_tween.is_running():
		_fade_curtain_tween.kill()
	_fade_curtain_tween = null
	if _gold_flash_tween != null and _gold_flash_tween.is_running():
		_gold_flash_tween.kill()
	_gold_flash_tween = null
	if _location_ribbon_tween != null and _location_ribbon_tween.is_running():
		_location_ribbon_tween.kill()
	_location_ribbon_tween = null
	if _restore_pulse_tween != null and _restore_pulse_tween.is_running():
		_restore_pulse_tween.kill()
	_restore_pulse_tween = null
	_restore_pulse_node = null
	clear_ambient_bark()
	_ambient_bark_star_last_time.clear()
	_ambient_bark_bubble = null
	_ambient_bark_speaker_lbl = null
	_ambient_bark_text_lbl = null
	_ambient_bark_layer = null
	_interact_pill = null
	_interact_pill_style = null


func _connect_global_signals() -> void:
	EventBus.notification_banner.connect(_show_toast)
	EventBus.party_changed.connect(_on_party_changed)
	EventBus.chapter_advanced.connect(_on_chapter_advanced)
	EventBus.potch_changed.connect(_on_potch_changed)
	EventBus.star_recruited.connect(_on_star_recruited)
	EventBus.castle_tier_upgraded.connect(_on_castle_tier_upgraded)
	EventBus.ending_triggered.connect(_on_ending_triggered)
	EventBus.story_flag_changed.connect(_on_story_flag_changed)


func _on_story_flag_changed(flag_name: String, _value: Variant) -> void:
	if flag_name == SideQuestEngine.TRACKED_QUEST_FLAG or flag_name.begins_with("flag_sq") or flag_name.begins_with(SideQuestEngine.DONE_FLAG_PREFIX):
		_refresh_quest_tracker_pill()


func _on_party_changed() -> void:
	_rebuild_party_train()
	if _depth_overlay != null and is_instance_valid(_depth_overlay):
		_depth_overlay.queue_redraw()
	_refresh_hud()


func _is_wartime_act(chapter_id: String = "") -> bool:
	var cid: String = chapter_id if chapter_id != "" else GameState.current_chapter
	if cid == "ch19_epilogue":
		return false
	for num in range(10, 19):
		var prefix: String = "ch%02d" % num
		if cid.begins_with(prefix):
			return true
	var ch_v: Variant = DataRegistry.chapters.get(cid, {})
	if typeof(ch_v) == TYPE_DICTIONARY:
		var ch_d: Dictionary = ch_v as Dictionary
		var ch_num: int = int(ch_d.get("chapter_number", -1))
		if ch_num >= 10 and ch_num <= 18:
			return true
	return false


func _resolve_map_bgm(chapter_id: String = "") -> String:
	var bgm_id: String = str(map_meta.get("bgm", "bgm_town_peaceful"))
	if map_id.begins_with("fortress_"):
		var t: int = clampi(maxi(1, GameState.castle_tier), 1, 4)
		bgm_id = "bgm_castle_t%d" % t
	elif map_id == "world_overworld" and _is_wartime_act(chapter_id):
		bgm_id = "bgm_overworld_war"
	return bgm_id


func _on_chapter_advanced(new_chapter_id: String) -> void:
	var next_bgm: String = _resolve_map_bgm(new_chapter_id)
	if next_bgm != "" and next_bgm != AudioManager.current_bgm_id:
		AudioManager.play_bgm(next_bgm, 0.7)
	if map_id in WAR_FRONTLINE_MAPS:
		_build_biome_atmosphere()
		_spawn_biome_particles()
	_spawn_side_quest_markers()
	_refresh_hud()
	_maybe_show_chapter_title_card(new_chapter_id)
	check_and_show_new_medals()
	if new_chapter_id == "ch19_epilogue":
		if map_id == "willow_shrine" and not GameState.has_flag("played_scene_dlg_ch19_epilogue") and DataRegistry.dialogues.has("dlg_ch19_epilogue"):
			_check_chapter_auto_scene()
		else:
			_trigger_epilogue_deferred(QuestGraphEngine.resolve_ending())


func _on_potch_changed(_new_amount: int) -> void:
	_refresh_hud()


func _on_star_recruited(star_id: String, _total: int) -> void:
	# Remove recruited Star marker if currently standing as an unrecruited Star on this map
	for i in range(_npcs.size() - 1, -1, -1):
		var npc: Dictionary = _npcs[i]
		if bool(npc.get("is_recruitable_star", false)) and str(npc.get("star_id", "")) == star_id:
			if npc.has("node") and is_instance_valid(npc["node"]):
				var old_node: Node = npc["node"]
				old_node.queue_free()
			_npcs.remove_at(i)
	if _ambient_glow_layer != null and is_instance_valid(_ambient_glow_layer):
		_ambient_glow_layer.queue_redraw()
	if _depth_overlay != null and is_instance_valid(_depth_overlay):
		_depth_overlay.queue_redraw()
	_refresh_hud()
	check_and_show_new_medals()


func _on_castle_tier_upgraded(new_tier: int) -> void:
	if map_id.begins_with("fortress_"):
		AudioManager.play_bgm("bgm_castle_t%d" % clampi(new_tier, 1, 4), 0.6)
		_rebuild_fortress_tier_decorations()
		_apply_fortress_atmosphere_layers()
		_rebuild_ambient_glow_layer()
	_refresh_hud()


func _on_ending_triggered(ending_id: String) -> void:
	var target: String = ending_id if ending_id != "" else QuestGraphEngine.resolve_ending()
	_trigger_epilogue_deferred(target)


func _check_ending_transition() -> bool:
	if _ending_transitioning:
		return true
	if GameState.has_flag("flag_fled_burden") or GameState.has_flag("flag_game_completed"):
		_trigger_epilogue_deferred(QuestGraphEngine.resolve_ending())
		return true
	if GameState.current_chapter == "ch19_epilogue":
		var epilogue_dlg: String = "dlg_ch19_epilogue"
		if map_id == "willow_shrine" and DataRegistry.dialogues.has(epilogue_dlg) and not GameState.has_flag("played_scene_" + epilogue_dlg):
			return false
		_trigger_epilogue_deferred(QuestGraphEngine.resolve_ending())
		return true
	return false


func _trigger_epilogue_deferred(ending_id: String) -> void:
	if _ending_transitioning:
		return
	_ending_transitioning = true
	_ui_locked = true
	call_deferred("_goto_epilogue_now", ending_id)


func _goto_epilogue_now(ending_id: String) -> void:
	SceneRouter.goto_epilogue(ending_id)


func _build_fallback_blueprint() -> Dictionary:
	var w: int = 24
	var h: int = 16
	var ground: Array = []
	var props: Array = []
	for y in range(h):
		var gr: Array = []
		var pr: Array = []
		for x in range(w):
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				gr.append(8)
				pr.append(-1)
			elif y == int(h / 2) or x == int(w / 2):
				gr.append(2)
				pr.append(-1)
			else:
				gr.append(0 if (x + y) % 3 != 0 else 1)
				pr.append(-1)
		ground.append(gr)
		props.append(pr)
	var portals: Array = []
	var conns: Array = map_meta.get("connections", [])
	var spots: Array[Vector2i] = [
		Vector2i(int(w / 2), h - 2),
		Vector2i(int(w / 2), 1),
		Vector2i(w - 2, int(h / 2)),
		Vector2i(1, int(h / 2)),
	]
	for i in range(mini(conns.size(), spots.size())):
		var c: Dictionary = conns[i]
		portals.append({
			"x": spots[i].x,
			"y": spots[i].y,
			"target_map": str(c.get("target_map", "world_overworld")),
			"label": str(c.get("label", c.get("target_map", "Exit"))),
			"spawn_id": "default",
		})
	return {
		"id": map_id,
		"width": w,
		"height": h,
		"ground": ground,
		"props": props,
		"portals": portals,
		"npcs": [],
		"chests": [],
		"facilities": [],
		"spawns": {"default": [int(w / 2), int(h / 2)]},
	}


func _build_map_visuals() -> void:
	width = int(blueprint.get("width", 24))
	height = int(blueprint.get("height", 16))
	var biome: String = str(map_meta.get("biome", blueprint.get("biome", "meadow")))
	_current_biome = biome
	_water_shimmer_mat = null
	var ts_path: String = "res://assets/art/tilesets/tileset_%s.png" % biome
	var ts_tex: Texture2D = load(ts_path) as Texture2D if ResourceLoader.exists(ts_path) else null
	_tileset_texture = ts_tex

	collision_grid.clear()
	ground_grid.clear()
	prop_grid.clear()
	var ground_rows: Array = blueprint.get("ground", [])
	var prop_rows: Array = blueprint.get("props", [])

	for y in range(height):
		var col_row: Array = []
		var g_row: Array = []
		var p_row: Array = []
		for x in range(width):
			var g_idx: int = 0
			if y < ground_rows.size():
				var gr: Array = ground_rows[y]
				if x < gr.size():
					g_idx = int(gr[x])
			var p_idx: int = -1
			if y < prop_rows.size():
				var pr: Array = prop_rows[y]
				if x < pr.size():
					p_idx = int(pr[x])
			var blocked: bool = (g_idx in SOLID_TILES) or (p_idx in SOLID_TILES)
			col_row.append(blocked)
			g_row.append(g_idx)
			p_row.append(p_idx)
			if ts_tex != null:
				_place_tile_sprite(_tile_layer, ts_tex, g_idx, x, y, 0)
				if p_idx >= 0:
					_place_tile_sprite(_tile_layer, ts_tex, p_idx, x, y, 1)
		collision_grid.append(col_row)
		ground_grid.append(g_row)
		prop_grid.append(p_row)

	if _depth_overlay != null and is_instance_valid(_depth_overlay):
		_depth_overlay.rebuild(width, height, ground_grid, prop_grid, _current_biome)

	if map_id in FORTRESS_WINGS:
		_rebuild_fortress_tier_decorations()


func _get_water_shimmer_material() -> ShaderMaterial:
	if _water_shimmer_mat != null:
		return _water_shimmer_mat
	var sh_path: String = "res://assets/shaders/water_shimmer.gdshader"
	if not ResourceLoader.exists(sh_path):
		return null
	var sh: Shader = load(sh_path) as Shader
	if sh == null:
		return null
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ripple_speed", 1.35)
	mat.set_shader_parameter("ripple_amplitude", 0.006)
	mat.set_shader_parameter("ripple_frequency", 22.0)
	mat.set_shader_parameter("pixel_snap", 48.0)
	if _current_biome == "marsh":
		mat.set_shader_parameter("water_tint", Color(0.84, 0.96, 0.90, 1.0))
		mat.set_shader_parameter("glint_color", Color(0.76, 0.95, 0.88, 0.85))
		mat.set_shader_parameter("glint_strength", 0.16)
	elif _current_biome == "snow":
		mat.set_shader_parameter("water_tint", Color(0.90, 0.96, 1.0, 1.0))
		mat.set_shader_parameter("glint_color", Color(0.94, 0.99, 1.0, 0.95))
		mat.set_shader_parameter("glint_strength", 0.26)
	else:
		mat.set_shader_parameter("water_tint", Color(1.0, 1.0, 1.0, 1.0))
		mat.set_shader_parameter("glint_color", Color(0.90, 0.97, 1.0, 1.0))
		mat.set_shader_parameter("glint_strength", 0.24)
	_water_shimmer_mat = mat
	return _water_shimmer_mat


func _place_tile_sprite(parent: Node2D, tex: Texture2D, tile_idx: int, tx: int, ty: int, z: int) -> void:
	var cell: int = max(32, int(tex.get_width() / 8))
	var sp := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2((tile_idx % 8) * cell, int(tile_idx / 8) * cell, cell, cell)
	sp.texture = at
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.scale = Vector2(float(TILE_SIZE) / float(cell), float(TILE_SIZE) / float(cell))
	sp.position = Vector2(tx * TILE_SIZE, ty * TILE_SIZE)
	sp.z_index = z
	if tile_idx == 4 and _current_biome != "mountain" and DisplayServer.get_name() != "headless":
		var shimmer: ShaderMaterial = _get_water_shimmer_material()
		if shimmer != null:
			sp.material = shimmer
	parent.add_child(sp)


func _build_biome_atmosphere() -> void:
	if _atmosphere_layer == null or not is_instance_valid(_atmosphere_layer):
		_atmosphere_layer = CanvasLayer.new()
		_atmosphere_layer.layer = 10
		add_child(_atmosphere_layer)

	if _atmosphere_rect == null or not is_instance_valid(_atmosphere_rect):
		_atmosphere_rect = ColorRect.new()
		_atmosphere_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_atmosphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_atmosphere_rect.color = Color(1.0, 1.0, 1.0, 1.0)
		_atmosphere_layer.add_child(_atmosphere_rect)

	var is_war_front: bool = _is_wartime_act() and (map_id in WAR_FRONTLINE_MAPS)
	var on_fortress: bool = map_id in FORTRESS_WINGS
	var fortress_mode: int = get_fortress_atmosphere_mode() if on_fortress else FORTRESS_ATMO_NOON
	if is_war_front:
		_atmosphere_profile = "war_front_dusk"
	elif on_fortress and fortress_mode == FORTRESS_ATMO_DAWN:
		_atmosphere_profile = "fortress_dawn"
	elif on_fortress and fortress_mode == FORTRESS_ATMO_DUSK:
		_atmosphere_profile = "fortress_dusk"
	elif map_id in ATMO_EMBER_MAPS:
		_atmosphere_profile = "ember"
	elif map_id in ATMO_GOLDEN_MAPS:
		_atmosphere_profile = "golden"
	elif map_id in ATMO_ALPINE_MAPS or _current_biome == "snow":
		_atmosphere_profile = "alpine"
	elif map_id in ATMO_TWILIGHT_MAPS:
		_atmosphere_profile = "twilight"
	else:
		_atmosphere_profile = "storybook"

	# Headless-safe: never attach screen-reading shaders when running headless
	if DisplayServer.get_name() == "headless":
		_atmosphere_rect.material = null
		_atmosphere_rect.visible = false
		return

	var sh_path: String = "res://assets/shaders/warm_atmosphere.gdshader"
	if not ResourceLoader.exists(sh_path):
		_atmosphere_rect.visible = false
		return
	var sh: Shader = load(sh_path) as Shader
	if sh == null:
		_atmosphere_rect.visible = false
		return

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	if is_war_front:
		# Dramatic Act III/IV wartime frontline dusk tint
		mat.set_shader_parameter("tint_color", Color(0.96, 0.70, 0.54, 0.30))
		mat.set_shader_parameter("vignette_strength", 0.42)
		mat.set_shader_parameter("vignette_radius", 0.48)
		mat.set_shader_parameter("vignette_softness", 0.58)
		mat.set_shader_parameter("vignette_color", Color(0.18, 0.06, 0.05, 1.0))
		mat.set_shader_parameter("warm_lift", 0.035)
		mat.set_shader_parameter("dusk_gradient", 0.14)
		mat.set_shader_parameter("lantern_pulse", 0.18)
	elif on_fortress and fortress_mode == FORTRESS_ATMO_DAWN:
		# Fortress Alabaster Golden Dawn apricot-gold morning shimmer
		mat.set_shader_parameter("tint_color", Color(1.0, 0.91, 0.78, 0.24))
		mat.set_shader_parameter("vignette_strength", 0.18)
		mat.set_shader_parameter("vignette_radius", 0.58)
		mat.set_shader_parameter("vignette_softness", 0.65)
		mat.set_shader_parameter("vignette_color", Color(0.22, 0.14, 0.08, 1.0))
		mat.set_shader_parameter("warm_lift", 0.045)
		mat.set_shader_parameter("dusk_gradient", 0.09)
		mat.set_shader_parameter("lantern_pulse", 0.025)
	elif on_fortress and fortress_mode == FORTRESS_ATMO_DUSK:
		# Fortress Alabaster Lantern Dusk twilight indigo-amber mood
		mat.set_shader_parameter("tint_color", Color(0.76, 0.78, 0.94, 0.30))
		mat.set_shader_parameter("vignette_strength", 0.42)
		mat.set_shader_parameter("vignette_radius", 0.48)
		mat.set_shader_parameter("vignette_softness", 0.60)
		mat.set_shader_parameter("vignette_color", Color(0.06, 0.05, 0.14, 1.0))
		mat.set_shader_parameter("warm_lift", 0.02)
		mat.set_shader_parameter("dusk_gradient", 0.13)
		mat.set_shader_parameter("lantern_pulse", 0.10)
	elif map_id in ATMO_EMBER_MAPS:
		# Warm amber lantern dusk
		mat.set_shader_parameter("tint_color", Color(1.0, 0.84, 0.62, 0.28))
		mat.set_shader_parameter("vignette_strength", 0.36)
		mat.set_shader_parameter("vignette_radius", 0.52)
		mat.set_shader_parameter("vignette_softness", 0.60)
		mat.set_shader_parameter("vignette_color", Color(0.16, 0.07, 0.04, 1.0))
		mat.set_shader_parameter("warm_lift", 0.04)
		mat.set_shader_parameter("dusk_gradient", 0.09)
		mat.set_shader_parameter("lantern_pulse", 0.25)
	elif map_id in ATMO_GOLDEN_MAPS:
		# Golden afternoon glow
		mat.set_shader_parameter("tint_color", Color(1.0, 0.94, 0.78, 0.24))
		mat.set_shader_parameter("vignette_strength", 0.20)
		mat.set_shader_parameter("vignette_radius", 0.60)
		mat.set_shader_parameter("vignette_softness", 0.65)
		mat.set_shader_parameter("vignette_color", Color(0.18, 0.13, 0.06, 1.0))
		mat.set_shader_parameter("warm_lift", 0.05)
		mat.set_shader_parameter("dusk_gradient", 0.06)
		mat.set_shader_parameter("lantern_pulse", 0.03)
	elif map_id in ATMO_ALPINE_MAPS or _current_biome == "snow":
		# Crisp cool alpine tint
		mat.set_shader_parameter("tint_color", Color(0.84, 0.93, 1.0, 0.26))
		mat.set_shader_parameter("vignette_strength", 0.28)
		mat.set_shader_parameter("vignette_radius", 0.56)
		mat.set_shader_parameter("vignette_softness", 0.62)
		mat.set_shader_parameter("vignette_color", Color(0.06, 0.10, 0.18, 1.0))
		mat.set_shader_parameter("warm_lift", 0.015)
		mat.set_shader_parameter("dusk_gradient", 0.07)
		mat.set_shader_parameter("lantern_pulse", 0.01)
	elif map_id in ATMO_TWILIGHT_MAPS:
		# Dramatic twilight vignette
		mat.set_shader_parameter("tint_color", Color(0.76, 0.78, 0.94, 0.30))
		mat.set_shader_parameter("vignette_strength", 0.48)
		mat.set_shader_parameter("vignette_radius", 0.44)
		mat.set_shader_parameter("vignette_softness", 0.58)
		mat.set_shader_parameter("vignette_color", Color(0.05, 0.04, 0.11, 1.0))
		mat.set_shader_parameter("warm_lift", 0.01)
		mat.set_shader_parameter("dusk_gradient", 0.11)
		mat.set_shader_parameter("lantern_pulse", 0.02)
	else:
		# Gentle nostalgic storybook warmth for towns, ports, and meadows
		mat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.89, 0.12))
		mat.set_shader_parameter("vignette_strength", 0.14)
		mat.set_shader_parameter("vignette_radius", 0.62)
		mat.set_shader_parameter("vignette_softness", 0.65)
		mat.set_shader_parameter("vignette_color", Color(0.10, 0.08, 0.07, 1.0))
		mat.set_shader_parameter("warm_lift", 0.015)
		mat.set_shader_parameter("dusk_gradient", 0.04)
		mat.set_shader_parameter("lantern_pulse", 0.015)

	_atmosphere_rect.material = mat
	_atmosphere_rect.visible = true


func _rebuild_fortress_tier_decorations() -> void:
	if _fortress_decor_layer == null or not is_instance_valid(_fortress_decor_layer):
		return
	for child in _fortress_decor_layer.get_children():
		child.queue_free()
	if not (map_id in FORTRESS_WINGS):
		return
	var tier: int = clampi(GameState.castle_tier, 0, 4)
	if tier <= 0:
		return

	var banners: Array[Vector2i] = []
	var lanterns: Array[Vector2i] = []
	var urns: Array[Vector2i] = []
	var boats: Array[Vector2i] = []

	if map_id == "fortress_courtyard":
		if tier >= 1:
			banners.append_array([Vector2i(15, 5), Vector2i(18, 5)])
			lanterns.append_array([Vector2i(15, 19), Vector2i(18, 19)])
			boats.append_array([Vector2i(12, 22)])
		if tier >= 2:
			banners.append_array([Vector2i(10, 4), Vector2i(23, 4), Vector2i(6, 2), Vector2i(27, 2)])
			lanterns.append_array([Vector2i(14, 12), Vector2i(19, 12), Vector2i(14, 15), Vector2i(19, 15)])
			urns.append_array([Vector2i(15, 6), Vector2i(18, 6)])
			boats.append_array([Vector2i(21, 22)])
		if tier >= 3:
			banners.append_array([Vector2i(4, 2), Vector2i(29, 2), Vector2i(8, 4), Vector2i(25, 4)])
			lanterns.append_array([Vector2i(14, 8), Vector2i(19, 8), Vector2i(14, 17), Vector2i(19, 17), Vector2i(9, 12), Vector2i(24, 15)])
			urns.append_array([Vector2i(15, 9), Vector2i(18, 9), Vector2i(15, 16), Vector2i(18, 16)])
			boats.append_array([Vector2i(8, 22), Vector2i(25, 22), Vector2i(0, 10), Vector2i(33, 10)])
		if tier >= 4:
			banners.append_array([Vector2i(12, 4), Vector2i(21, 4), Vector2i(15, 4), Vector2i(18, 4)])
			lanterns.append_array([Vector2i(5, 12), Vector2i(28, 12), Vector2i(5, 15), Vector2i(28, 15), Vector2i(15, 20), Vector2i(18, 20)])
			urns.append_array([Vector2i(12, 6), Vector2i(21, 6), Vector2i(12, 19), Vector2i(21, 19), Vector2i(15, 12), Vector2i(18, 12)])
			boats.append_array([Vector2i(4, 22), Vector2i(29, 22), Vector2i(0, 17), Vector2i(33, 17), Vector2i(10, 1), Vector2i(23, 1)])
	elif map_id == "fortress_great_hall":
		if tier >= 1:
			lanterns.append_array([Vector2i(13, 18), Vector2i(18, 18)])
		if tier >= 2:
			banners.append_array([Vector2i(5, 8), Vector2i(9, 8), Vector2i(22, 8), Vector2i(26, 8)])
			lanterns.append_array([Vector2i(13, 14), Vector2i(18, 14)])
			urns.append_array([Vector2i(11, 7), Vector2i(20, 7)])
		if tier >= 3:
			banners.append_array([Vector2i(5, 16), Vector2i(9, 16), Vector2i(22, 16), Vector2i(26, 16)])
			lanterns.append_array([Vector2i(13, 10), Vector2i(18, 10), Vector2i(8, 4), Vector2i(23, 4)])
			urns.append_array([Vector2i(13, 12), Vector2i(18, 12), Vector2i(13, 16), Vector2i(18, 16)])
		if tier >= 4:
			banners.append_array([Vector2i(4, 20), Vector2i(8, 20), Vector2i(12, 20), Vector2i(19, 20), Vector2i(23, 20), Vector2i(27, 20)])
			lanterns.append_array([Vector2i(4, 6), Vector2i(27, 6), Vector2i(4, 18), Vector2i(27, 18)])
			urns.append_array([Vector2i(9, 3), Vector2i(22, 3), Vector2i(11, 18), Vector2i(20, 18), Vector2i(13, 7), Vector2i(18, 7)])
	elif map_id == "fortress_market_wing":
		if tier >= 1:
			lanterns.append_array([Vector2i(13, 10), Vector2i(22, 10)])
		if tier >= 2:
			banners.append_array([Vector2i(5, 9), Vector2i(10, 9), Vector2i(25, 9), Vector2i(30, 9)])
			lanterns.append_array([Vector2i(13, 13), Vector2i(22, 13)])
			urns.append_array([Vector2i(13, 7), Vector2i(22, 7)])
		if tier >= 3:
			banners.append_array([Vector2i(5, 14), Vector2i(10, 14), Vector2i(25, 14), Vector2i(30, 14)])
			lanterns.append_array([Vector2i(6, 10), Vector2i(29, 10), Vector2i(6, 13), Vector2i(29, 13), Vector2i(13, 4), Vector2i(22, 4)])
			urns.append_array([Vector2i(13, 16), Vector2i(22, 16), Vector2i(13, 19), Vector2i(22, 19)])
		if tier >= 4:
			banners.append_array([Vector2i(4, 1), Vector2i(9, 1), Vector2i(15, 1), Vector2i(20, 1), Vector2i(26, 1), Vector2i(31, 1)])
			lanterns.append_array([Vector2i(10, 10), Vector2i(25, 10), Vector2i(10, 13), Vector2i(25, 13), Vector2i(13, 20), Vector2i(22, 20)])
			urns.append_array([Vector2i(15, 3), Vector2i(20, 3), Vector2i(4, 10), Vector2i(31, 10), Vector2i(4, 13), Vector2i(31, 13)])
	elif map_id == "fortress_docks_garden":
		if tier >= 1:
			lanterns.append_array([Vector2i(12, 10), Vector2i(12, 13)])
			boats.append_array([Vector2i(2, 8)])
		if tier >= 2:
			banners.append_array([Vector2i(13, 1), Vector2i(17, 1), Vector2i(21, 1)])
			lanterns.append_array([Vector2i(11, 7), Vector2i(11, 15)])
			urns.append_array([Vector2i(15, 9), Vector2i(19, 9)])
			boats.append_array([Vector2i(5, 15), Vector2i(2, 11)])
		if tier >= 3:
			banners.append_array([Vector2i(24, 1), Vector2i(28, 1), Vector2i(24, 8), Vector2i(29, 8)])
			lanterns.append_array([Vector2i(22, 10), Vector2i(22, 13), Vector2i(15, 15), Vector2i(19, 15)])
			urns.append_array([Vector2i(23, 15), Vector2i(29, 15), Vector2i(23, 19), Vector2i(29, 19)])
			boats.append_array([Vector2i(4, 4), Vector2i(6, 5), Vector2i(4, 17), Vector2i(7, 20)])
		if tier >= 4:
			banners.append_array([Vector2i(11, 1), Vector2i(15, 1), Vector2i(19, 1), Vector2i(26, 1), Vector2i(30, 1)])
			lanterns.append_array([Vector2i(27, 10), Vector2i(27, 13), Vector2i(16, 2), Vector2i(20, 2), Vector2i(24, 21), Vector2i(29, 21)])
			urns.append_array([Vector2i(13, 6), Vector2i(19, 6), Vector2i(24, 13), Vector2i(29, 13), Vector2i(24, 17), Vector2i(29, 17)])
			boats.append_array([Vector2i(2, 3), Vector2i(6, 2), Vector2i(2, 14), Vector2i(3, 19), Vector2i(9, 19), Vector2i(18, 21)])

	var is_headless: bool = DisplayServer.get_name() == "headless"

	# Place tier-unlocked Ashen Banner standards (non-blocking)
	if _tileset_texture != null:
		for pos in banners:
			if pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height:
				_place_tile_sprite(_fortress_decor_layer, _tileset_texture, 13, pos.x, pos.y, 1)

	# Place glowing festival lanterns (tile 20 + warm lantern aura)
	_fortress_lantern_tiles.clear()
	for i in range(lanterns.size()):
		var pos: Vector2i = lanterns[i]
		if pos.x < 0 or pos.x >= width or pos.y < 0 or pos.y >= height:
			continue
		_fortress_lantern_tiles.append(pos)
		if _tileset_texture != null:
			_place_tile_sprite(_fortress_decor_layer, _tileset_texture, 20, pos.x, pos.y, 1)
		if not is_headless:
			var glow: FortressDecorVisual = FortressDecorVisual.new()
			glow.kind = "lantern_glow"
			glow.phase = float(i) * 0.85
			glow.position = Vector2(float(pos.x) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5, float(pos.y) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5)
			glow.z_index = 2
			_fortress_decor_layer.add_child(glow)

	# Place ornate golden flower urns (non-blocking custom pixel-crisp decor)
	for i in range(urns.size()):
		var pos: Vector2i = urns[i]
		if pos.x < 0 or pos.x >= width or pos.y < 0 or pos.y >= height:
			continue
		var urn: FortressDecorVisual = FortressDecorVisual.new()
		urn.kind = "urn"
		urn.phase = float(i) * 0.65
		urn.animate = not is_headless
		urn.position = Vector2(float(pos.x) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5, float(pos.y) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5)
		urn.z_index = 1
		_fortress_decor_layer.add_child(urn)

	# Place docked river boats & allied armada on water tiles (tile 28 + Tier 3/4 sovereign pennants)
	for i in range(boats.size()):
		var pos: Vector2i = boats[i]
		if pos.x < 0 or pos.x >= width or pos.y < 0 or pos.y >= height:
			continue
		if pos.y < ground_grid.size():
			var grow: Array = ground_grid[pos.y]
			if pos.x >= grow.size() or int(grow[pos.x]) != 4:
				continue
		if _tileset_texture != null:
			_place_tile_sprite(_fortress_decor_layer, _tileset_texture, 28, pos.x, pos.y, 1)
		if tier >= 3 and not is_headless:
			var pen: FortressDecorVisual = FortressDecorVisual.new()
			pen.kind = "boat_pennant"
			pen.phase = float(i) * 1.1
			pen.position = Vector2(float(pos.x) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5, float(pos.y) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5)
			pen.z_index = 2
			_fortress_decor_layer.add_child(pen)


func _setup_character_sprite(sp: Sprite2D, char_id: String, scale_48: float = 1.15, scale_32: float = 1.5) -> bool:
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if char_id == "":
		return false
	var sp_path: String = "res://assets/art/sprites/heroes/%s.png" % char_id
	if not ResourceLoader.exists(sp_path):
		return false
	var tex: Texture2D = load(sp_path) as Texture2D
	if tex == null:
		return false
	var at := AtlasTexture.new()
	at.atlas = tex
	if tex.get_height() == 192:
		at.region = Rect2(0, 96, 48, 48) # Retro Diffusion 4x4 48x48 (Row 2 = Down)
		sp.scale = Vector2(scale_48, scale_48)
	else:
		at.region = Rect2(0, 0, 32, 32)
		sp.scale = Vector2(scale_32, scale_32)
	sp.texture = at
	return true


func _set_character_sprite_frame(sp: Sprite2D, facing: int, step: int) -> void:
	if sp == null or not (sp.texture is AtlasTexture):
		return
	var at: AtlasTexture = sp.texture as AtlasTexture
	if at.atlas == null:
		return
	var safe_facing: int = clampi(facing, 0, 3)
	if at.atlas.get_height() == 192:
		var rd_row: int = RD_FACING_ROWS[safe_facing]
		at.region = Rect2((step % 4) * 48, rd_row * 48, 48, 48)
	else:
		at.region = Rect2((step % 3) * 32, safe_facing * 32, 32, 32)


func _get_party_leader_id() -> String:
	if GameState.party_formation.size() > 0 and GameState.party_formation[0] != "":
		return GameState.party_formation[0]
	var active: Array[String] = GameState.get_active_party_ids()
	if active.size() > 0:
		return active[0]
	return "kaelen"


func _get_active_follower_ids() -> Array[String]:
	var leader_id: String = _get_party_leader_id()
	var out: Array[String] = []
	for sid in GameState.get_active_party_ids():
		if sid != "" and sid != leader_id:
			out.append(sid)
			if out.size() >= MAX_FOLLOWERS:
				break
	return out


func _spawn_player(spawn_id: String) -> void:
	var spawns: Dictionary = blueprint.get("spawns", {})
	var def_arr: Array = spawns.get("default", [int(width / 2), int(height / 2)])
	var tile_arr: Array = spawns.get(spawn_id, def_arr)
	var tx: int = clampi(int(tile_arr[0]), 1, width - 2)
	var ty: int = clampi(int(tile_arr[1]), 1, height - 2)
	if spawn_id == "load" or spawn_id == "return":
		var saved_x: int = clampi(GameState.player_tile.x, 1, width - 2)
		var saved_y: int = clampi(GameState.player_tile.y, 1, height - 2)
		if not _is_blocked_tile(saved_x, saved_y):
			tx = saved_x
			ty = saved_y
	if _is_blocked_tile(tx, ty):
		var safe_t: Vector2i = _find_nearest_walkable_tile(tx, ty)
		tx = safe_t.x
		ty = safe_t.y
	_player_pos = Vector2(tx * TILE_SIZE + TILE_SIZE * 0.5, ty * TILE_SIZE + TILE_SIZE * 0.5)
	_last_safe_pos = _player_pos
	GameState.player_tile = Vector2i(tx, ty)

	_player_node = Node2D.new()
	_player_node.position = _player_pos
	_entity_layer.add_child(_player_node)

	_player_sprite = Sprite2D.new()
	_last_leader_id = _get_party_leader_id()
	_setup_character_sprite(_player_sprite, _last_leader_id, 1.15, 1.5)
	_player_node.add_child(_player_sprite)

	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = width * TILE_SIZE
	_camera.limit_bottom = height * TILE_SIZE
	_camera.position_smoothing_enabled = true
	_player_node.add_child(_camera)

	_reset_trail_history()


func _reset_trail_history() -> void:
	_trail_positions.clear()
	_trail_facings.clear()
	_last_trail_pos = _player_pos
	for _i in range(MAX_TRAIL_SAMPLES):
		_trail_positions.append(_player_pos)
		_trail_facings.append(_facing)


func _rebuild_party_train() -> void:
	if _player_sprite == null or _entity_layer == null:
		return
	var leader_id: String = _get_party_leader_id()
	if leader_id != _last_leader_id:
		_last_leader_id = leader_id
		_setup_character_sprite(_player_sprite, leader_id, 1.15, 1.5)
		_set_character_sprite_frame(_player_sprite, _facing, 0)

	# Clear previous follower nodes
	for f in _followers:
		if f.has("node") and is_instance_valid(f["node"]):
			var old_n: Node = f["node"]
			old_n.queue_free()
	_followers.clear()

	var fids: Array[String] = _get_active_follower_ids()
	for i in range(fids.size()):
		var fid: String = fids[i]
		var fnode := Node2D.new()
		var sample_idx: int = clampi((i + 1) * FOLLOWER_SAMPLE_STEP, 0, maxi(0, _trail_positions.size() - 1))
		var start_pos: Vector2 = _trail_positions[sample_idx] if _trail_positions.size() > 0 else _player_pos
		var start_facing: int = _trail_facings[sample_idx] if _trail_facings.size() > 0 else _facing
		fnode.position = start_pos
		_entity_layer.add_child(fnode)

		var fsp := Sprite2D.new()
		_setup_character_sprite(fsp, fid, 1.12, 1.45)
		_set_character_sprite_frame(fsp, start_facing, 0)
		fnode.add_child(fsp)

		_followers.append({
			"star_id": fid,
			"node": fnode,
			"sprite": fsp,
			"pos": start_pos,
			"facing": start_facing,
			"anim_t": float(i) * 0.7,
		})


func _record_trail_sample() -> void:
	var dist: float = _player_pos.distance_to(_last_trail_pos)
	if dist < TRAIL_SAMPLE_DIST:
		return
	var steps: int = clampi(int(dist / TRAIL_SAMPLE_DIST), 1, 8)
	for s in range(1, steps + 1):
		var t: float = float(s) / float(steps)
		var p: Vector2 = _last_trail_pos.lerp(_player_pos, t)
		_trail_positions.push_front(p)
		_trail_facings.push_front(_facing)
		if _trail_positions.size() > MAX_TRAIL_SAMPLES:
			_trail_positions.pop_back()
			_trail_facings.pop_back()
	_last_trail_pos = _player_pos


func _update_followers(delta: float, player_moving: bool, is_sprinting: bool = false) -> void:
	if _followers.is_empty() or _trail_positions.is_empty():
		return
	var follow_rate: float = 17.5 if is_sprinting else 14.0
	var stride_rate: float = 11.2 if (player_moving and is_sprinting) else (9.5 if player_moving else 7.5)
	for i in range(_followers.size()):
		var f: Dictionary = _followers[i]
		var fnode: Node2D = f["node"] as Node2D
		var fsp: Sprite2D = f["sprite"] as Sprite2D
		if not is_instance_valid(fnode) or not is_instance_valid(fsp):
			continue
		var sample_idx: int = clampi((i + 1) * FOLLOWER_SAMPLE_STEP, 0, _trail_positions.size() - 1)
		var target_pos: Vector2 = _trail_positions[sample_idx]
		var target_facing: int = _trail_facings[sample_idx]
		var cur_pos: Vector2 = f["pos"]
		var diff: Vector2 = target_pos - cur_pos
		var dist: float = diff.length()
		if dist > 1.2:
			var next_pos: Vector2 = cur_pos.lerp(target_pos, minf(1.0, delta * follow_rate))
			f["pos"] = next_pos
			fnode.position = next_pos
			var move_facing: int = target_facing
			if absf(diff.x) > absf(diff.y):
				move_facing = 1 if diff.x < 0.0 else 2
			elif absf(diff.y) > 0.2:
				move_facing = 3 if diff.y < 0.0 else 0
			f["facing"] = move_facing
			var fa: float = float(f["anim_t"]) + delta * stride_rate
			f["anim_t"] = fa
			_set_character_sprite_frame(fsp, move_facing, int(fa))
		else:
			f["facing"] = target_facing
			_set_character_sprite_frame(fsp, target_facing, 0)


func _spawn_entities() -> void:
	_portals.clear()
	_npcs.clear()
	_chests.clear()
	_facilities.clear()
	_puzzles.clear()
	_puzzle_switches.clear()
	_secret_chests.clear()
	_plaques.clear()
	_last_stepped_tile = Vector2i(int(_player_pos.x / float(TILE_SIZE)), int(_player_pos.y / float(TILE_SIZE)))

	var occupied_tiles: Dictionary = {}
	var p_tile := Vector2i(int(_player_pos.x / float(TILE_SIZE)), int(_player_pos.y / float(TILE_SIZE)))
	occupied_tiles[p_tile] = true

	# Portals
	for p_v in blueprint.get("portals", []):
		var pd: Dictionary = (p_v as Dictionary).duplicate(true)
		_portals.append(pd)
		var ptx: int = int(pd.get("x", 0))
		var pty: int = int(pd.get("y", 0))
		occupied_tiles[Vector2i(ptx, pty)] = true
		var lbl := UITheme.make_label("▸ " + str(pd.get("label", pd.get("target_map", ""))), 12, UITheme.TEXT_GOLD)
		_style_world_label(lbl)
		lbl.position = Vector2(ptx * TILE_SIZE - 12, pty * TILE_SIZE - 18)
		_tile_layer.add_child(lbl)

	# Chests
	for ch_v in blueprint.get("chests", []):
		var ch: Dictionary = ch_v
		var cid: String = "%s:%s" % [map_id, str(ch.get("id", "c"))]
		if GameState.opened_chests.has(cid):
			continue
		var cd: Dictionary = ch.duplicate(true)
		cd["uid"] = cid
		var cx: int = int(cd.get("x", 0))
		var cy: int = int(cd.get("y", 0))
		occupied_tiles[Vector2i(cx, cy)] = true
		var node := _create_marker_node(cx, cy, "Chest", Color(0.95, 0.78, 0.28), "")
		cd["node"] = node
		_chests.append(cd)

	# Castle / Town Facilities
	var present_sprite_ids: Dictionary = {}
	for fac_v in blueprint.get("facilities", []):
		var fd: Dictionary = (fac_v as Dictionary).duplicate(true)
		var fx: int = int(fd.get("x", 0))
		var fy: int = int(fd.get("y", 0))
		var npc_id: String = str(fd.get("npc_id", ""))
		if npc_id != "":
			present_sprite_ids[npc_id] = true
		occupied_tiles[Vector2i(fx, fy)] = true
		var node := _create_marker_node(fx, fy, str(fd.get("label", "Facility")), Color(0.45, 0.85, 1.0), npc_id)
		fd["node"] = node
		_facilities.append(fd)

	# Blueprint NPCs
	var is_fortress: bool = map_id in FORTRESS_WINGS
	for n_v in blueprint.get("npcs", []):
		var nd: Dictionary = (n_v as Dictionary).duplicate(true)
		var nx: int = int(nd.get("x", 0))
		var ny: int = int(nd.get("y", 0))
		var sp_id: String = str(nd.get("sprite_id", ""))
		if sp_id != "":
			present_sprite_ids[sp_id] = true
			if is_fortress and GameState.recruited_stars.has(sp_id):
				nd["fortress_star_id"] = sp_id
				nd["is_fortress_star"] = true
				nd["has_banter"] = _find_unplayed_banter_for_star(sp_id) != ""
		occupied_tiles[Vector2i(nx, ny)] = true
		var lbl_text: String = str(nd.get("name", "Traveler"))
		if bool(nd.get("has_banter", false)):
			lbl_text = "✦ " + lbl_text
		var lbl_col: Color = UITheme.TEXT_GOLD if bool(nd.get("has_banter", false)) else UITheme.TEXT_CREAM
		var node := _create_marker_node(nx, ny, lbl_text, lbl_col, sp_id)
		nd["node"] = node
		_npcs.append(nd)

	# Interactive Dungeon Rune Switch Puzzles & Secret Treasure Vaults
	_spawn_dungeon_puzzles(occupied_tiles)

	# Interactive Monument & Lore Plaques
	_spawn_lore_plaques(occupied_tiles)

	# Dynamic Recruitable Stars currently located on this map (respecting available_act)!
	var cur_act: int = int(QuestGraphEngine.get_current_chapter_data().get("act", 0))
	var rec_stars: Array[Dictionary] = QuestGraphEngine.get_recruitable_stars_on_map(map_id)
	var spawned_star_idx: int = 0
	for i in range(rec_stars.size()):
		var rnode: Dictionary = rec_stars[i]
		if int(rnode.get("available_act", 0)) > cur_act:
			continue
		var sid: String = str(rnode.get("star_id", ""))
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var sx: int = clampi(4 + (spawned_star_idx * 3) % maxi(4, width - 8), 2, width - 3)
		var sy: int = clampi(3 + int((spawned_star_idx * 3) / maxi(4, width - 8)) * 2, 2, height - 3)
		spawned_star_idx += 1
		if _is_blocked_tile(sx, sy) or occupied_tiles.has(Vector2i(sx, sy)):
			var alt: Vector2i = _find_nearest_walkable_tile(sx, sy, occupied_tiles)
			sx = alt.x
			sy = alt.y
		occupied_tiles[Vector2i(sx, sy)] = true
		var star_npc: Dictionary = {
			"x": sx,
			"y": sy,
			"name": "★ " + str(sdef.get("name", sid)),
			"star_id": sid,
			"is_recruitable_star": true,
			"dialogue_id": "recruit_" + sid,
		}
		star_npc["node"] = _create_marker_node(sx, sy, str(star_npc["name"]), Color(1.0, 0.88, 0.32), sid)
		_npcs.append(star_npc)

	# Recruited Stars Physically Populate Fortress Alabaster!
	if is_fortress:
		_spawn_fortress_stars(occupied_tiles, present_sprite_ids)

	_base_occupied_tiles = occupied_tiles.duplicate()
	_spawn_side_quest_markers()
	_init_living_npcs()


func _find_node_sprite(node_v: Variant) -> Sprite2D:
	if not (node_v is Node2D) or not is_instance_valid(node_v):
		return null
	var n: Node2D = node_v as Node2D
	for child in n.get_children():
		if child is Sprite2D:
			return child as Sprite2D
	return null


func _is_tile_near_portal_or_facility(tx: int, ty: int, radius: int = 1) -> bool:
	for p in _portals:
		var px: int = int(p.get("x", -10))
		var py: int = int(p.get("y", -10))
		if absi(px - tx) <= radius and absi(py - ty) <= radius:
			return true
	for fac in _facilities:
		var fx: int = int(fac.get("x", -10))
		var fy: int = int(fac.get("y", -10))
		if absi(fx - tx) <= radius and absi(fy - ty) <= radius:
			return true
	return false


func _is_chokepoint_tile(tx: int, ty: int) -> bool:
	var blocked_w: bool = _is_blocked_tile(tx - 1, ty)
	var blocked_e: bool = _is_blocked_tile(tx + 1, ty)
	var blocked_n: bool = _is_blocked_tile(tx, ty - 1)
	var blocked_s: bool = _is_blocked_tile(tx, ty + 1)
	if blocked_w and blocked_e:
		return true
	if blocked_n and blocked_s:
		return true
	var open_neighbors: int = 0
	if not blocked_w:
		open_neighbors += 1
	if not blocked_e:
		open_neighbors += 1
	if not blocked_n:
		open_neighbors += 1
	if not blocked_s:
		open_neighbors += 1
	return open_neighbors < 2


func _init_living_npcs() -> void:
	var mtype: String = str(map_meta.get("map_type", "")).to_lower()
	var map_allows_stroll: bool = (map_id in FORTRESS_WINGS) or (mtype in NPC_STROLL_MAP_TYPES)
	for i in range(_npcs.size()):
		var nd: Dictionary = _npcs[i]
		_init_entity_living_state(nd, i, false, map_allows_stroll)
	for j in range(_facilities.size()):
		var fd: Dictionary = _facilities[j]
		_init_entity_living_state(fd, j + 100, true, false)


func _init_entity_living_state(nd: Dictionary, idx: int, is_facility: bool, map_allows_stroll: bool) -> void:
	var nx: int = int(nd.get("x", 0))
	var ny: int = int(nd.get("y", 0))
	var sp: Sprite2D = _find_node_sprite(nd.get("node", null))
	var role_l: String = str(nd.get("role", "")).to_lower()
	var is_living: bool = not (role_l in ["lore", "echo"])
	var seed_val: int = absi(str(nd.get("name", nd.get("label", "npc"))).hash() + idx * 37 + nx * 13 + ny * 29)
	var default_facing: int = [0, 0, 1, 2][seed_val % 4]
	if is_facility:
		default_facing = 0
	var init_facing: int = int(nd.get("facing", default_facing))
	if sp != null and is_instance_valid(sp):
		_set_character_sprite_frame(sp, init_facing, 0)

	var can_stroll: bool = false
	if map_allows_stroll and not is_facility and is_living:
		var is_rec_star: bool = bool(nd.get("is_recruitable_star", false))
		var stationary_role: bool = role_l in NPC_STATIONARY_ROLES
		if not is_rec_star and not stationary_role:
			if not _is_tile_near_portal_or_facility(nx, ny, 1) and not _is_chokepoint_tile(nx, ny):
				can_stroll = true

	var tile_center: Vector2 = Vector2(float(nx * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(ny * TILE_SIZE) + float(TILE_SIZE) * 0.5)
	nd["sprite"] = sp
	nd["base_scale"] = sp.scale if (sp != null and is_instance_valid(sp)) else Vector2.ONE
	nd["is_living"] = is_living
	nd["home_x"] = nx
	nd["home_y"] = ny
	nd["prev_x"] = nx
	nd["prev_y"] = ny
	nd["facing"] = init_facing
	nd["breath_phase"] = float(seed_val % 37) * 0.17
	nd["look_timer"] = 2.4 + float((seed_val * 7) % 31) * 0.11
	nd["look_seq"] = seed_val % 6
	nd["can_stroll"] = can_stroll
	nd["stroll_timer"] = 4.0 + float((seed_val * 11) % 31) * 0.1
	nd["stroll_seq"] = seed_val % 16
	nd["moving"] = false
	nd["move_from"] = tile_center
	nd["move_to"] = tile_center
	nd["move_t"] = 0.0
	nd["walk_anim_t"] = 0.0


func is_safe_stroll_tile(tx: int, ty: int, npc_idx: int) -> bool:
	if tx < 1 or ty < 1 or tx > width - 2 or ty > height - 2:
		return false
	if _is_blocked_tile(tx, ty):
		return false
	if ty < ground_grid.size():
		var grow: Array = ground_grid[ty]
		if tx < grow.size():
			var g_idx: int = int(grow[tx])
			if (g_idx in SOLID_TILES) or g_idx == 11:
				return false
	if ty < prop_grid.size():
		var prow: Array = prop_grid[ty]
		if tx < prow.size():
			var p_idx: int = int(prow[tx])
			if p_idx >= 0:
				return false
	if _is_chokepoint_tile(tx, ty):
		return false
	if _is_tile_near_portal_or_facility(tx, ty, 1):
		return false

	if npc_idx >= 0 and npc_idx < _npcs.size():
		var self_npc: Dictionary = _npcs[npc_idx]
		var hx: int = int(self_npc.get("home_x", tx))
		var hy: int = int(self_npc.get("home_y", ty))
		if absi(tx - hx) + absi(ty - hy) > 2:
			return false

	for ch in _chests:
		if int(ch.get("x", -1)) == tx and int(ch.get("y", -1)) == ty:
			return false
	for sc in _secret_chests:
		if int(sc.get("x", -1)) == tx and int(sc.get("y", -1)) == ty:
			return false
	for sw in _puzzle_switches:
		if int(sw.get("x", -1)) == tx and int(sw.get("y", -1)) == ty:
			return false
	for pl in _plaques:
		if int(pl.get("x", -1)) == tx and int(pl.get("y", -1)) == ty:
			return false
	for qm in _quest_markers:
		if int(qm.get("x", -1)) == tx and int(qm.get("y", -1)) == ty:
			return false

	var tv: Vector2i = Vector2i(tx, ty)
	if tv in _fortress_lantern_tiles:
		return false

	var ptx: int = int(_player_pos.x / float(TILE_SIZE))
	var pty: int = int(_player_pos.y / float(TILE_SIZE))
	if tx == ptx and ty == pty:
		return false
	for f in _followers:
		var fpos: Vector2 = f.get("pos", Vector2.ZERO) as Vector2
		if int(fpos.x / float(TILE_SIZE)) == tx and int(fpos.y / float(TILE_SIZE)) == ty:
			return false

	for j in range(_npcs.size()):
		if j == npc_idx:
			continue
		var other: Dictionary = _npcs[j]
		if int(other.get("x", -1)) == tx and int(other.get("y", -1)) == ty:
			return false
		if bool(other.get("moving", false)):
			if int(other.get("prev_x", -1)) == tx and int(other.get("prev_y", -1)) == ty:
				return false
	return true


func turn_entity_to_face_player(entity: Dictionary) -> void:
	var nnode_v: Variant = entity.get("node", null)
	if not (nnode_v is Node2D) or not is_instance_valid(nnode_v):
		return
	var nnode: Node2D = nnode_v as Node2D
	var diff: Vector2 = _player_pos - nnode.position
	var new_facing: int = 0
	if absf(diff.x) > absf(diff.y):
		new_facing = 1 if diff.x < 0.0 else 2
	else:
		new_facing = 3 if diff.y < 0.0 else 0
	entity["facing"] = new_facing
	entity["look_timer"] = 4.2
	if bool(entity.get("can_stroll", false)):
		entity["stroll_timer"] = 5.5
	var sp_v: Variant = entity.get("sprite", null)
	if sp_v is Sprite2D and is_instance_valid(sp_v):
		var sp: Sprite2D = sp_v as Sprite2D
		var base_sc: Vector2 = entity.get("base_scale", sp.scale) as Vector2
		sp.scale = base_sc
		_set_character_sprite_frame(sp, new_facing, 0)


func step_npc_living_world(delta: float) -> void:
	if delta <= 0.0:
		return
	_npc_breath_t += delta
	var is_headless: bool = DisplayServer.get_name() == "headless"
	var glance_cycle: Array[int] = [0, 1, 0, 2, 0, 1]
	var dirs: Array[Vector2i] = [
		Vector2i(0, 1),
		Vector2i(-1, 0),
		Vector2i(1, 0),
		Vector2i(0, -1),
	]
	var dir_facings: Array[int] = [0, 1, 2, 3]

	# 1. Update NPCs (gentle plaza strolling + idle breathing & looking cadence)
	for i in range(_npcs.size()):
		var nd: Dictionary = _npcs[i]
		if not bool(nd.get("is_living", true)):
			continue
		var nnode_v: Variant = nd.get("node", null)
		if not (nnode_v is Node2D) or not is_instance_valid(nnode_v):
			continue
		var nnode: Node2D = nnode_v as Node2D
		var sp_v: Variant = nd.get("sprite", null)
		var sp: Sprite2D = sp_v as Sprite2D if (sp_v is Sprite2D and is_instance_valid(sp_v)) else null
		var base_sc: Vector2 = nd.get("base_scale", Vector2.ONE) as Vector2

		if bool(nd.get("moving", false)):
			var step_dur: float = 0.52
			var mt: float = float(nd.get("move_t", 0.0)) + delta / step_dur
			var from_p: Vector2 = nd.get("move_from", nnode.position) as Vector2
			var to_p: Vector2 = nd.get("move_to", nnode.position) as Vector2
			if mt >= 1.0:
				nd["moving"] = false
				nd["move_t"] = 0.0
				nd["prev_x"] = int(nd.get("x", 0))
				nd["prev_y"] = int(nd.get("y", 0))
				nnode.position = to_p
				if sp != null:
					sp.scale = base_sc
					_set_character_sprite_frame(sp, int(nd.get("facing", 0)), 0)
			else:
				nd["move_t"] = mt
				nnode.position = from_p.lerp(to_p, mt)
				var wat: float = float(nd.get("walk_anim_t", 0.0)) + delta * 6.5
				nd["walk_anim_t"] = wat
				if sp != null:
					_set_character_sprite_frame(sp, int(nd.get("facing", 0)), int(wat))
			continue

		# Subtle idle breathing motion on living character sprites
		if sp != null and not is_headless:
			var b_wave: float = sin(_npc_breath_t * 2.3 + float(nd.get("breath_phase", 0.0)))
			sp.scale = Vector2(base_sc.x * (1.0 - 0.008 * b_wave), base_sc.y * (1.0 + 0.016 * b_wave))

		# Periodic idle looking cadence (glancing left/right/down)
		var lt: float = float(nd.get("look_timer", 3.0)) - delta
		if lt <= 0.0:
			var lseq: int = (int(nd.get("look_seq", 0)) + 1) % glance_cycle.size()
			nd["look_seq"] = lseq
			var next_f: int = glance_cycle[lseq]
			nd["facing"] = next_f
			nd["look_timer"] = 2.8 + float((lseq * 7 + int(nd.get("home_x", 0)) * 3 + i * 5) % 28) * 0.1
			if sp != null:
				_set_character_sprite_frame(sp, next_f, 0)
		else:
			nd["look_timer"] = lt

		# Gentle 1-tile plaza strolling every 4-7 seconds for eligible ambient NPCs
		if bool(nd.get("can_stroll", false)):
			var st: float = float(nd.get("stroll_timer", 5.0)) - delta
			if st <= 0.0:
				var cur_x: int = int(nd.get("x", 0))
				var cur_y: int = int(nd.get("y", 0))
				var hx: int = int(nd.get("home_x", cur_x))
				var hy: int = int(nd.get("home_y", cur_y))
				var sseq: int = int(nd.get("stroll_seq", 0))
				var chosen_dir_idx: int = -1

				# Prefer stepping back toward home if already 2 tiles away
				var dist_home: int = absi(cur_x - hx) + absi(cur_y - hy)
				for attempt in range(4):
					var d_idx: int = (sseq + attempt) % 4
					var dvec: Vector2i = dirs[d_idx]
					var cx: int = cur_x + dvec.x
					var cy: int = cur_y + dvec.y
					if dist_home >= 2 and (absi(cx - hx) + absi(cy - hy)) >= dist_home:
						continue
					if is_safe_stroll_tile(cx, cy, i):
						chosen_dir_idx = d_idx
						break
				if chosen_dir_idx < 0:
					for attempt in range(4):
						var d_idx: int = (sseq + attempt) % 4
						var dvec: Vector2i = dirs[d_idx]
						if is_safe_stroll_tile(cur_x + dvec.x, cur_y + dvec.y, i):
							chosen_dir_idx = d_idx
							break

				var next_sseq: int = (sseq + 1) % 16
				nd["stroll_seq"] = next_sseq
				nd["stroll_timer"] = 4.0 + float((next_sseq * 9 + i * 5) % 31) * 0.1
				if chosen_dir_idx >= 0:
					var dv: Vector2i = dirs[chosen_dir_idx]
					var tx: int = cur_x + dv.x
					var ty: int = cur_y + dv.y
					var mf: int = dir_facings[chosen_dir_idx]
					nd["prev_x"] = cur_x
					nd["prev_y"] = cur_y
					nd["x"] = tx
					nd["y"] = ty
					nd["facing"] = mf
					nd["moving"] = true
					nd["move_from"] = nnode.position
					nd["move_to"] = Vector2(float(tx * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(ty * TILE_SIZE) + float(TILE_SIZE) * 0.5)
					nd["move_t"] = 0.0
					nd["walk_anim_t"] = 0.0
					nd["look_timer"] = 3.6
					if sp != null:
						sp.scale = base_sc
						_set_character_sprite_frame(sp, mf, 1)
			else:
				nd["stroll_timer"] = st

	# 2. Subtle idle breathing & occasional glances for stationary facility keepers
	for j in range(_facilities.size()):
		var fd: Dictionary = _facilities[j]
		var fsp_v: Variant = fd.get("sprite", null)
		if not (fsp_v is Sprite2D) or not is_instance_valid(fsp_v):
			continue
		var fsp: Sprite2D = fsp_v as Sprite2D
		var fbase: Vector2 = fd.get("base_scale", Vector2.ONE) as Vector2
		if not is_headless:
			var fb: float = sin(_npc_breath_t * 2.1 + float(fd.get("breath_phase", 0.0)))
			fsp.scale = Vector2(fbase.x * (1.0 - 0.007 * fb), fbase.y * (1.0 + 0.014 * fb))
		var flt: float = float(fd.get("look_timer", 4.0)) - delta
		if flt <= 0.0:
			var flseq: int = (int(fd.get("look_seq", 0)) + 1) % glance_cycle.size()
			fd["look_seq"] = flseq
			var fnext: int = glance_cycle[flseq]
			fd["facing"] = fnext
			fd["look_timer"] = 3.6 + float((flseq * 5 + j * 7) % 24) * 0.1
			_set_character_sprite_frame(fsp, fnext, 0)
		else:
			fd["look_timer"] = flt


func _spawn_side_quest_markers() -> void:
	for qm in _quest_markers:
		if qm.has("node") and is_instance_valid(qm["node"]):
			var old_qnode: Node = qm["node"]
			old_qnode.queue_free()
	_quest_markers.clear()

	if _entity_layer == null:
		return

	var active_stages: Array[Dictionary] = SideQuestEngine.get_active_stages_on_map(map_id)
	if active_stages.is_empty():
		return

	var used_tiles: Dictionary = _base_occupied_tiles.duplicate()
	var p_tile := Vector2i(int(_player_pos.x / float(TILE_SIZE)), int(_player_pos.y / float(TILE_SIZE)))
	used_tiles[p_tile] = true
	for npc in _npcs:
		used_tiles[Vector2i(int(npc.get("x", 0)), int(npc.get("y", 0)))] = true

	var span_x: int = maxi(4, width - 6)
	for i in range(active_stages.size()):
		var entry: Dictionary = active_stages[i]
		var qid: String = str(entry.get("quest_id", ""))
		var title: String = str(entry.get("title", qid))
		var stage_idx: int = int(entry.get("stage_index", 0))
		var total_stages: int = int(entry.get("total_stages", 1))
		var objective: String = str(entry.get("objective", ""))
		var giver_star_id: String = str(entry.get("giver_star_id", ""))

		var qx: int = clampi(width - 4 - ((i * 3) % span_x), 2, width - 3)
		var qy: int = clampi(4 + int((i * 3) / span_x) * 3 + (i % 2) * 2, 2, height - 3)
		if _is_blocked_tile(qx, qy) or used_tiles.has(Vector2i(qx, qy)):
			var alt: Vector2i = _find_nearest_walkable_tile(qx, qy, used_tiles)
			qx = alt.x
			qy = alt.y
		used_tiles[Vector2i(qx, qy)] = true

		var marker_node := _create_side_quest_marker_node(qx, qy, title, stage_idx, total_stages)
		_quest_markers.append({
			"x": qx,
			"y": qy,
			"quest_id": qid,
			"title": title,
			"objective": objective,
			"stage_index": stage_idx,
			"total_stages": total_stages,
			"giver_star_id": giver_star_id,
			"name": "! " + title,
			"node": marker_node,
		})


func _create_side_quest_marker_node(tx: int, ty: int, title: String, stage_idx: int, total_stages: int) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(tx * TILE_SIZE + TILE_SIZE * 0.5, ty * TILE_SIZE + TILE_SIZE * 0.5)
	var visual := QuestMarkerVisual.new()
	n.add_child(visual)
	var lbl := UITheme.make_label("! %s (%d/%d)" % [title, stage_idx + 1, total_stages], 12, Color(0.45, 0.96, 1.0, 1.0))
	_style_world_label(lbl)
	lbl.position = Vector2(-58, -42)
	n.add_child(lbl)
	_entity_layer.add_child(n)
	return n


func _spawn_fortress_stars(occupied_tiles: Dictionary, present_sprite_ids: Dictionary) -> void:
	# Exclude leader & visible follower train so they don't appear duplicated right beside Kaelen
	var skip_ids: Dictionary = present_sprite_ids.duplicate()
	skip_ids[_get_party_leader_id()] = true
	for fid in _get_active_follower_ids():
		skip_ids[fid] = true

	# Collect recruited Stars whose castle_wing matches this wing
	var wing_stars: Array[Dictionary] = []
	for s_v in DataRegistry.stars_ordered:
		var sdef: Dictionary = s_v
		var sid: String = str(sdef.get("id", ""))
		if sid == "" or not GameState.recruited_stars.has(sid):
			continue
		if skip_ids.has(sid):
			continue
		if str(sdef.get("castle_wing", "")) == map_id:
			wing_stars.append(sdef)

	if wing_stars.is_empty():
		return

	# Collect all candidate walkable floor tiles away from portals & spawns
	var blocked_margin: Dictionary = occupied_tiles.duplicate()
	for p in _portals:
		var px: int = int(p.get("x", 0))
		var py: int = int(p.get("y", 0))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				blocked_margin[Vector2i(px + dx, py + dy)] = true

	var candidates: Array[Vector2i] = []
	for y in range(2, height - 2):
		for x in range(2, width - 2):
			var tv := Vector2i(x, y)
			if _is_blocked_tile(x, y) or blocked_margin.has(tv):
				continue
			candidates.append(tv)

	if candidates.is_empty():
		return

	# Deterministically spread Stars across the wing with comfortable spacing
	var chosen_spots: Array[Vector2i] = []
	var stride: int = maxi(1, int(candidates.size() / maxi(1, wing_stars.size())))
	var used_cand: Dictionary = {}

	for idx in range(wing_stars.size()):
		var sdef: Dictionary = wing_stars[idx]
		var sid: String = str(sdef.get("id", ""))
		var star_num: int = int(sdef.get("star_number", idx + 1))
		var start_idx: int = (idx * stride + (star_num * 7)) % candidates.size()
		var spot := Vector2i(-1, -1)

		# Pass 1: prefer >= 2 tiles from other spawned Fortress Stars
		for offset in range(candidates.size()):
			var ci: int = (start_idx + offset) % candidates.size()
			if used_cand.has(ci):
				continue
			var cand: Vector2i = candidates[ci]
			var too_close: bool = false
			for prev in chosen_spots:
				if absi(prev.x - cand.x) + absi(prev.y - cand.y) < 3:
					too_close = true
					break
			if not too_close:
				spot = cand
				used_cand[ci] = true
				break

		# Pass 2: fallback to any free walkable candidate tile
		if spot.x < 0:
			for offset in range(candidates.size()):
				var ci: int = (start_idx + offset) % candidates.size()
				if not used_cand.has(ci):
					spot = candidates[ci]
					used_cand[ci] = true
					break

		if spot.x < 0:
			break

		chosen_spots.append(spot)
		var banter_id: String = _find_unplayed_banter_for_star(sid)
		var has_banter: bool = banter_id != ""
		var display_name: String = str(sdef.get("name", sid))
		var lbl_text: String = ("✦ " + display_name) if has_banter else display_name
		var lbl_col: Color = UITheme.TEXT_GOLD if has_banter else Color(0.95, 0.92, 0.82, 0.95)
		var node := _create_marker_node(spot.x, spot.y, lbl_text, lbl_col, sid)
		# Give natural idle facing (mostly down, some left/right)
		var idle_facing: int = [0, 0, 1, 2][star_num % 4]
		for child in node.get_children():
			if child is Sprite2D:
				_set_character_sprite_frame(child as Sprite2D, idle_facing, 0)

		var castle_npc: Dictionary = {
			"x": spot.x,
			"y": spot.y,
			"name": display_name,
			"fortress_star_id": sid,
			"is_fortress_star": true,
			"has_banter": has_banter,
			"node": node,
		}
		_npcs.append(castle_npc)


func _find_unplayed_banter_for_star(star_id: String) -> String:
	var cur_tier: int = maxi(1, GameState.castle_tier)
	var fallback_banter: String = ""
	for dlg_id_v in DataRegistry.dialogues.keys():
		var dlg_id: String = str(dlg_id_v)
		if not dlg_id.begins_with("banter_"):
			continue
		if GameState.has_flag("played_banter_" + dlg_id):
			continue
		var sc: Dictionary = DataRegistry.dialogues[dlg_id]
		var req_stars: Array = sc.get("required_stars", [])
		if not req_stars.has(star_id):
			continue
		if cur_tier < int(sc.get("min_castle_tier", 1)):
			continue
		var all_recruited: bool = true
		for rs_v in req_stars:
			if not GameState.recruited_stars.has(str(rs_v)):
				all_recruited = false
				break
		if not all_recruited:
			continue
		if str(sc.get("wing", "")) == map_id:
			return dlg_id
		if fallback_banter == "":
			fallback_banter = dlg_id
	return fallback_banter


func _refresh_fortress_banter_badges() -> void:
	for npc in _npcs:
		if not bool(npc.get("is_fortress_star", false)):
			continue
		var fsid: String = str(npc.get("fortress_star_id", ""))
		var has_b: bool = _find_unplayed_banter_for_star(fsid) != ""
		npc["has_banter"] = has_b
		if npc.has("node") and is_instance_valid(npc["node"]):
			var n: Node2D = npc["node"] as Node2D
			for child in n.get_children():
				if child is Label:
					var lbl: Label = child as Label
					var base_name: String = str(npc.get("name", fsid))
					lbl.text = ("✦ " + base_name) if has_b else base_name
					lbl.add_theme_color_override("font_color", UITheme.TEXT_GOLD if has_b else Color(0.95, 0.92, 0.82, 0.95))


func _build_fortress_star_line(star_id: String) -> Dictionary:
	var sdef: Dictionary = DataRegistry.stars.get(star_id, {})
	var sname: String = str(sdef.get("name", star_id))
	var title: String = str(sdef.get("title", "Star of Destiny"))
	var constellation: String = str(sdef.get("constellation", ""))
	var role: String = str(sdef.get("castle_role", "ally")).capitalize()
	var bio: String = str(sdef.get("bio", ""))
	var star_count: int = GameState.get_star_count()
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var act: int = int(ch.get("act", 1))
	var ch_title: String = str(ch.get("title", "The War of the Silver-Weir"))

	var war_lines: Array[String] = []
	if star_count >= 108:
		war_lines.append("\"All one hundred and eight Stars shine above Fortress Alabaster, Commander! Whatever awaits us at Ironcrown, our oaths will not break.\"")
	elif act >= 4:
		war_lines.append("\"The final march on Ironcrown is upon us (%s). Say the word, Commander, and I'll stand beside the Ashen Banner to the very end.\"" % ch_title)
	elif act == 3:
		war_lines.append("\"Fortress Alabaster grows stronger by the day—%d Stars gathered under our roof. Malakor's vanguard won't frighten us off the Silver-Weir.\"" % star_count)
	else:
		war_lines.append("\"Good to see you taking a breath around the castle, Commander. With %d allies now rallied at Fortress Alabaster, hope finally has a home.\"" % star_count)

	if bio != "":
		war_lines.append(bio)
	war_lines.append("\"%s — serving Fortress Alabaster as %s. Whenever you need me in the 6-hero formation or on the war table, just call.\"" % [title, role])

	var count: int = int(_talk_counts.get(star_id, 0))
	_talk_counts[star_id] = count + 1
	var chosen: String = war_lines[count % war_lines.size()]
	return {
		"speaker": sname,
		"subtitle": "%s  •  %s" % [title, constellation],
		"text": chosen,
	}


func _find_nearest_walkable_tile(start_x: int, start_y: int, occupied: Dictionary = {}) -> Vector2i:
	for radius in range(0, maxi(width, height)):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if absi(dx) != radius and absi(dy) != radius:
					continue
				var tx: int = clampi(start_x + dx, 1, width - 2)
				var ty: int = clampi(start_y + dy, 1, height - 2)
				if not _is_blocked_tile(tx, ty) and not occupied.has(Vector2i(tx, ty)):
					return Vector2i(tx, ty)
	return Vector2i(clampi(int(width / 2), 1, width - 2), clampi(int(height / 2), 1, height - 2))


func _style_world_label(lbl: Label) -> void:
	if lbl == null:
		return
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 0.96))
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.05, 0.88))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.add_theme_constant_override("shadow_outline_size", 2)


func _create_marker_node(tx: int, ty: int, label_text: String, col: Color, sprite_id: String) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(tx * TILE_SIZE + TILE_SIZE * 0.5, ty * TILE_SIZE + TILE_SIZE * 0.5)
	if sprite_id != "":
		var sp := Sprite2D.new()
		if _setup_character_sprite(sp, sprite_id, 1.15, 1.45):
			n.add_child(sp)
			n.set_meta("has_char_sprite", true)
		else:
			sp.queue_free()
	var lbl := UITheme.make_label(label_text, 12, col)
	_style_world_label(lbl)
	lbl.position = Vector2(-46, -38)
	n.add_child(lbl)
	_entity_layer.add_child(n)
	return n


func _spawn_biome_particles() -> void:
	if _particles_node != null and is_instance_valid(_particles_node):
		_particles_node.queue_free()
		_particles_node = null

	var biome: String = str(map_meta.get("biome", blueprint.get("biome", "meadow")))
	var is_fortress_dusk: bool = (map_id in FORTRESS_WINGS) and (get_fortress_atmosphere_mode() == FORTRESS_ATMO_DUSK)
	var mode: String = ""
	if _is_wartime_act() and (map_id in WAR_FRONTLINE_MAPS):
		mode = "war_embers"
	elif is_fortress_dusk:
		mode = "fireflies"
	elif map_id in EMBER_MAPS:
		mode = "embers"
	elif biome == "snow" or map_id in SNOW_MAPS:
		mode = "snow"
	elif biome == "marsh" or map_id in FIREFLY_MAPS:
		mode = "fireflies"
	_active_particle_mode = mode
	if mode == "" or _player_node == null or not is_instance_valid(_player_node):
		return

	var p := CPUParticles2D.new()
	p.z_index = 40
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(680.0, 400.0)
	p.local_coords = false
	p.preprocess = 1.5

	var is_headless: bool = DisplayServer.get_name() == "headless"
	p.emitting = not is_headless

	if not is_headless:
		p.texture = _create_soft_particle_texture(6)

	var grad := Gradient.new()
	if mode == "snow":
		p.amount = 64
		p.lifetime = 4.6
		p.direction = Vector2(-0.22, 1.0)
		p.spread = 18.0
		p.gravity = Vector2(-10.0, 26.0)
		p.initial_velocity_min = 24.0
		p.initial_velocity_max = 52.0
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.45
		grad.colors = PackedColorArray([
			Color(0.94, 0.98, 1.0, 0.0),
			Color(0.94, 0.98, 1.0, 0.85),
			Color(0.86, 0.93, 1.0, 0.75),
			Color(0.86, 0.93, 1.0, 0.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.15, 0.82, 1.0])
	elif mode == "war_embers":
		# Drifting golden-orange war-front ember sparks across active Act III/IV siege fronts
		p.amount = 54
		p.lifetime = 3.6
		p.direction = Vector2(0.42, -0.88)
		p.spread = 28.0
		p.gravity = Vector2(18.0, -24.0)
		p.initial_velocity_min = 22.0
		p.initial_velocity_max = 54.0
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.5
		grad.colors = PackedColorArray([
			Color(1.0, 0.90, 0.42, 0.0),
			Color(1.0, 0.72, 0.22, 0.95),
			Color(0.96, 0.42, 0.12, 0.84),
			Color(0.62, 0.14, 0.08, 0.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.16, 0.70, 1.0])
	elif mode == "embers":
		p.amount = 42
		p.lifetime = 3.2
		p.direction = Vector2(0.15, -1.0)
		p.spread = 32.0
		p.gravity = Vector2(12.0, -28.0)
		p.initial_velocity_min = 18.0
		p.initial_velocity_max = 46.0
		p.scale_amount_min = 0.65
		p.scale_amount_max = 1.35
		grad.colors = PackedColorArray([
			Color(1.0, 0.84, 0.34, 0.0),
			Color(1.0, 0.62, 0.18, 0.92),
			Color(0.92, 0.24, 0.12, 0.78),
			Color(0.55, 0.10, 0.08, 0.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.18, 0.72, 1.0])
	else:
		# Soft golden fireflies (boosted at Fortress Alabaster Lantern Dusk)
		p.amount = 46 if is_fortress_dusk else 30
		p.lifetime = 4.2
		p.direction = Vector2(0.0, -1.0)
		p.spread = 180.0
		p.gravity = Vector2(0.0, -4.0)
		p.initial_velocity_min = 6.0
		p.initial_velocity_max = 18.0
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.5
		grad.colors = PackedColorArray([
			Color(0.98, 0.92, 0.44, 0.0),
			Color(0.98, 0.92, 0.46, 0.90),
			Color(0.76, 0.96, 0.42, 0.75),
			Color(0.98, 0.92, 0.44, 0.0),
		])
		grad.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])

	p.color_ramp = grad
	_particles_node = p
	_player_node.add_child(p)


func _create_soft_particle_texture(sz: int) -> Texture2D:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half) / maxf(1.0, half)
			var dy: float = (float(y) - half) / maxf(1.0, half)
			var d: float = sqrt(dx * dx + dy * dy)
			var alpha: float = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha * alpha))
	return ImageTexture.create_from_image(img)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 20
	add_child(_hud_layer)

	var top_bar: PanelContainer = PanelContainer.new()
	var top_sb: StyleBoxFlat = UITheme.make_panel_style(UITheme.BG_DARK, UITheme.BORDER_GOLD, 6, 2)
	top_sb.content_margin_left = 12
	top_sb.content_margin_right = 12
	top_sb.content_margin_top = 7
	top_sb.content_margin_bottom = 7
	top_bar.add_theme_stylebox_override("panel", top_sb)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 14
	top_bar.offset_right = -14
	top_bar.offset_top = 10
	top_bar.offset_bottom = 66
	_hud_layer.add_child(top_bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	top_bar.add_child(hb)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.clip_contents = true
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.custom_minimum_size = Vector2(200, 0)
	left_vb.add_theme_constant_override("separation", 1)
	hb.add_child(left_vb)
	_loc_lbl = UITheme.make_label(str(map_meta.get("name", map_id)), 17, UITheme.TEXT_GOLD)
	_loc_lbl.clip_text = true
	_loc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_loc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loc_lbl.custom_minimum_size = Vector2(0, 0)
	left_vb.add_child(_loc_lbl)
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var ch_title: String = _resolve_chapter_display_title(GameState.current_chapter, ch)
	_obj_lbl = UITheme.make_label("Chapter: %s — %s" % [ch_title, str(ch.get("objective", "Explore Orenthia"))], 13, UITheme.TEXT_CREAM)
	_obj_lbl.clip_text = true
	_obj_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_obj_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_obj_lbl.custom_minimum_size = Vector2(0, 0)
	left_vb.add_child(_obj_lbl)

	_stats_lbl = UITheme.make_label("", 13, UITheme.TEXT_GOLD)
	_stats_lbl.custom_minimum_size = Vector2(190, 0)
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_lbl.size_flags_horizontal = Control.SIZE_SHRINK_END
	_stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(_stats_lbl)
	var stats_spacer: Control = Control.new()
	stats_spacer.custom_minimum_size = Vector2(8, 0)
	stats_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(stats_spacer)

	_hearth_btn = Button.new()
	_hearth_btn.text = "✦ Hearth [H]"
	_style_hud_button(_hearth_btn, UITheme.BORDER_GOLD)
	_hearth_btn.visible = false
	_hearth_btn.pressed.connect(_trigger_chapter_campfire_scene)
	hb.add_child(_hearth_btn)

	_fish_btn = Button.new()
	_fish_btn.text = "◈ Fish [F]"
	_style_hud_button(_fish_btn, Color(0.38, 0.88, 0.96, 1.0))
	_fish_btn.visible = false
	_fish_btn.pressed.connect(func() -> void:
		open_fishing_mini_game()
	)
	hb.add_child(_fish_btn)

	_atmosphere_btn = Button.new()
	_atmosphere_btn.text = "%s [V]" % get_fortress_atmosphere_label()
	_style_hud_button(_atmosphere_btn, UITheme.BORDER_GOLD)
	_atmosphere_btn.visible = false
	_atmosphere_btn.pressed.connect(func() -> void:
		if _atmosphere_btn != null and is_instance_valid(_atmosphere_btn):
			_atmosphere_btn.release_focus()
		if is_fortress_map() and not _ui_locked and not _has_blocking_overlay_open():
			cycle_fortress_atmosphere()
	)
	hb.add_child(_atmosphere_btn)

	_map_btn = Button.new()
	_map_btn.text = "Map [M]"
	_style_hud_button(_map_btn, UITheme.BORDER_GOLD)
	_map_btn.pressed.connect(_toggle_world_map)
	hb.add_child(_map_btn)

	_help_btn = Button.new()
	_help_btn.text = "? [F1]"
	_style_hud_button(_help_btn)
	_help_btn.pressed.connect(_toggle_controls_modal)
	hb.add_child(_help_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Menu [Esc]"
	_style_hud_button(menu_btn)
	menu_btn.pressed.connect(_toggle_pause_menu)
	hb.add_child(menu_btn)

	# Top-Right HUD Stack (Active Side-Quest Tracker Pill + Corner Minimap)
	_build_top_right_hud_stack()
	_build_quest_tracker_pill()
	_build_minimap()

	# Contextual Floating Interact Signpost Pill (single reusable prompt, hidden when moving away or in modals)
	_interact_pill = PanelContainer.new()
	_interact_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_pill.visible = false
	_interact_pill.anchor_left = 0.0
	_interact_pill.anchor_top = 0.0
	_interact_pill.anchor_right = 0.0
	_interact_pill.anchor_bottom = 0.0
	_interact_pill.custom_minimum_size = Vector2(120.0, 30.0)
	_interact_pill_style = StyleBoxFlat.new()
	_interact_pill_style.bg_color = Color(0.08, 0.07, 0.12, 0.92)
	_interact_pill_style.border_color = UITheme.BORDER_GOLD
	_interact_pill_style.set_border_width_all(2)
	_interact_pill_style.set_corner_radius_all(12)
	_interact_pill_style.content_margin_left = 14
	_interact_pill_style.content_margin_right = 14
	_interact_pill_style.content_margin_top = 5
	_interact_pill_style.content_margin_bottom = 5
	_interact_pill_style.shadow_color = Color(0.02, 0.01, 0.04, 0.55)
	_interact_pill_style.shadow_size = 5
	_interact_pill.add_theme_stylebox_override("panel", _interact_pill_style)
	_hud_layer.add_child(_interact_pill)

	_interact_hint = UITheme.make_label("", 14, UITheme.TEXT_GOLD)
	_interact_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_interact_pill.add_child(_interact_hint)

	# Toast Notification Banner
	_toast_panel = PanelContainer.new()
	UITheme.style_panel(_toast_panel, UITheme.BORDER_GOLD)
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_panel.offset_left = 260
	_toast_panel.offset_right = -260
	_toast_panel.offset_top = 78
	_toast_panel.offset_bottom = 146
	_toast_panel.visible = false
	_hud_layer.add_child(_toast_panel)
	_toast_lbl = UITheme.make_label("", 16, UITheme.TEXT_GOLD)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_lbl)

	# Suikoden-style Portrait Chatter Popup (for Fortress Alabaster Stars & Town NPCs)
	_build_chatter_box()

	_dialogue_box = DialogueBox.new()
	_dialogue_box.dialogue_completed.connect(_on_dialogue_completed)
	_dialogue_box.visibility_changed.connect(_sync_top_right_hud_stack_visibility)
	add_child(_dialogue_box)

	_pause_menu = PauseMenu.new()
	_pause_menu.closed.connect(_on_sub_overlay_closed)
	_pause_menu.side_quest_advanced.connect(_on_side_quest_advanced)
	add_child(_pause_menu)

	_facility_ui = CastleFacilityUI.new()
	_facility_ui.closed.connect(_on_sub_overlay_closed)
	_facility_ui.campfire_scene_requested.connect(_on_campfire_scene_requested)
	add_child(_facility_ui)

	_fishing_ui = FishingMiniGameScript.new()
	_fishing_ui.fishing_closed.connect(_on_fishing_closed)
	add_child(_fishing_ui)

	_build_chapter_title_card()
	_build_location_ribbon()
	_build_ambient_bark_bubble()
	_build_medal_toast_banner()
	_build_world_map_overlay()
	_build_plaque_modal()
	_build_side_quest_modal()
	_build_controls_modal()
	_build_gold_flash_overlay()

	_refresh_hud()


func _prune_recruited_star_npcs() -> void:
	var removed_any: bool = false
	for i in range(_npcs.size() - 1, -1, -1):
		var npc: Dictionary = _npcs[i]
		if bool(npc.get("is_recruitable_star", false)):
			var sid: String = str(npc.get("star_id", ""))
			if sid != "" and GameState.recruited_stars.has(sid):
				if npc.has("node") and is_instance_valid(npc["node"]):
					var old_node: Node = npc["node"]
					old_node.queue_free()
				_npcs.remove_at(i)
				removed_any = true
	if removed_any:
		if _ambient_glow_layer != null and is_instance_valid(_ambient_glow_layer):
			_ambient_glow_layer.queue_redraw()
		if _depth_overlay != null and is_instance_valid(_depth_overlay):
			_depth_overlay.queue_redraw()


func _on_side_quest_advanced(_quest_id: String, _result: Dictionary) -> void:
	_prune_recruited_star_npcs()
	_spawn_side_quest_markers()
	_refresh_hud()


func _on_sub_overlay_closed() -> void:
	_ui_locked = false
	_prune_recruited_star_npcs()
	_rebuild_party_train()
	_spawn_side_quest_markers()
	_refresh_hud()
	check_and_show_new_medals()
	AudioManager.play_bgm(_resolve_map_bgm(), 0.5)


func _build_top_right_hud_stack() -> void:
	_top_right_hud_stack = VBoxContainer.new()
	_top_right_hud_stack.anchor_left = 1.0
	_top_right_hud_stack.anchor_right = 1.0
	_top_right_hud_stack.anchor_top = 0.0
	_top_right_hud_stack.anchor_bottom = 0.0
	_top_right_hud_stack.offset_left = -332.0
	_top_right_hud_stack.offset_right = -14.0
	_top_right_hud_stack.offset_top = 74.0
	_top_right_hud_stack.offset_bottom = 360.0
	_top_right_hud_stack.add_theme_constant_override("separation", 8)
	_top_right_hud_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_top_right_hud_stack)


func _build_quest_tracker_pill() -> void:
	_quest_tracker_pill = PanelContainer.new()
	var pill_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.07, 0.08, 0.14, 0.88), UITheme.BORDER_GOLD, 10, 2)
	pill_sb.content_margin_left = 12
	pill_sb.content_margin_right = 12
	pill_sb.content_margin_top = 7
	pill_sb.content_margin_bottom = 7
	_quest_tracker_pill.add_theme_stylebox_override("panel", pill_sb)
	_quest_tracker_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	_quest_tracker_pill.custom_minimum_size = Vector2(228.0, 0.0)
	_quest_tracker_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_tracker_pill.visible = false
	_top_right_hud_stack.add_child(_quest_tracker_pill)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 2)
	pvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_tracker_pill.add_child(pvb)

	_quest_tracker_title_lbl = UITheme.make_label("", 13, UITheme.TEXT_GOLD)
	_quest_tracker_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest_tracker_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvb.add_child(_quest_tracker_title_lbl)

	_quest_tracker_hint_lbl = UITheme.make_label("", 12, Color(0.56, 0.94, 1.0, 0.96))
	_quest_tracker_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest_tracker_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvb.add_child(_quest_tracker_hint_lbl)


func _refresh_quest_tracker_pill() -> void:
	if _quest_tracker_pill == null or not is_instance_valid(_quest_tracker_pill):
		return
	var summary: Dictionary = SideQuestEngine.get_tracked_quest_summary()
	if summary.is_empty():
		_quest_tracker_pill.visible = false
		return
	var q_title: String = str(summary.get("title", ""))
	var target_mname: String = str(summary.get("target_map_name", ""))
	var st_num: int = int(summary.get("stage_number", 1))
	var st_tot: int = int(summary.get("total_stages", 1))
	var is_here: bool = bool(summary.get("is_on_current_map", false))

	_quest_tracker_title_lbl.text = "◆ %s" % q_title
	_quest_tracker_hint_lbl.text = "-> %s · Stage %d/%d" % [target_mname, st_num, st_tot]
	var border_col: Color = Color(0.38, 0.92, 1.0, 0.96) if is_here else UITheme.BORDER_GOLD
	var pill_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.07, 0.08, 0.14, 0.88), border_col, 10, 2)
	pill_sb.content_margin_left = 12
	pill_sb.content_margin_right = 12
	pill_sb.content_margin_top = 7
	pill_sb.content_margin_bottom = 7
	_quest_tracker_pill.add_theme_stylebox_override("panel", pill_sb)
	_quest_tracker_pill.visible = true


func _build_minimap() -> void:
	_minimap_panel = PanelContainer.new()
	var sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.82), UITheme.BORDER_GOLD, 6, 2)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_minimap_panel.add_theme_stylebox_override("panel", sb)
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.size_flags_horizontal = Control.SIZE_SHRINK_END

	var aspect: float = float(maxi(1, width)) / float(maxi(1, height))
	var map_w: float = 220.0
	var map_h: float = clampf(map_w / aspect, 100.0, 152.0)

	_minimap_panel.custom_minimum_size = Vector2(map_w + 12.0, map_h + 32.0)
	_minimap_panel.visible = _minimap_visible
	_top_right_hud_stack.add_child(_minimap_panel)

	var mvb: VBoxContainer = VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 3)
	mvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.add_child(mvb)

	_minimap = MinimapCanvas.new()
	_minimap.owner_map = self
	_minimap.custom_minimum_size = Vector2(map_w, map_h)
	_minimap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mvb.add_child(_minimap)

	_minimap_legend_lbl = RichTextLabel.new()
	_minimap_legend_lbl.bbcode_enabled = true
	_minimap_legend_lbl.fit_content = true
	_minimap_legend_lbl.scroll_active = false
	_minimap_legend_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_minimap_legend_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_legend_lbl.add_theme_font_size_override("normal_font_size", 11)
	_minimap_legend_lbl.add_theme_color_override("default_color", UITheme.TEXT_MUTED)
	_minimap_legend_lbl.text = "[center][color=#ffd138]●[/color]Portal [color=#6beeff]◆[/color]Quest [color=#fff284]★[/color]Star [color=#9eefff]◇[/color]Crystal[/center]"
	mvb.add_child(_minimap_legend_lbl)


func is_minimap_visible() -> bool:
	return _minimap_visible


func get_minimap_legend_text() -> String:
	if _minimap_legend_lbl != null and is_instance_valid(_minimap_legend_lbl):
		return _minimap_legend_lbl.get_parsed_text()
	return ""


func _sync_top_right_hud_stack_visibility() -> void:
	var dialogue_open: bool = _dialogue_box != null and is_instance_valid(_dialogue_box) and _dialogue_box.visible
	if dialogue_open and _title_card_active:
		_dismiss_chapter_title_card(true)
	if _top_right_hud_stack == null or not is_instance_valid(_top_right_hud_stack):
		return
	_top_right_hud_stack.visible = not dialogue_open
	if not dialogue_open and _minimap_panel != null and is_instance_valid(_minimap_panel):
		_minimap_panel.visible = _minimap_visible


func toggle_minimap() -> bool:
	_minimap_visible = not _minimap_visible
	_sync_top_right_hud_stack_visibility()
	AudioManager.play_sfx("sfx_cursor")
	var status_word: String = "Shown" if _minimap_visible else "Hidden"
	_show_toast("Minimap %s" % status_word, "Press [N] anytime to toggle the corner minimap.", "info")
	return _minimap_visible


func _build_chatter_box() -> void:
	_chatter_panel = PanelContainer.new()
	UITheme.style_panel(_chatter_panel, UITheme.BORDER_GOLD)
	_chatter_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_chatter_panel.offset_left = 56
	_chatter_panel.offset_right = -56
	_chatter_panel.offset_top = -204
	_chatter_panel.offset_bottom = -20
	_chatter_panel.visible = false
	_hud_layer.add_child(_chatter_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_chatter_panel.add_child(hb)

	_chatter_portrait_frame = PanelContainer.new()
	UITheme.style_panel(_chatter_portrait_frame, UITheme.BORDER_GOLD)
	_chatter_portrait_frame.custom_minimum_size = Vector2(148, 148)
	hb.add_child(_chatter_portrait_frame)

	_chatter_portrait = TextureRect.new()
	_chatter_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chatter_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chatter_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_chatter_portrait_frame.add_child(_chatter_portrait)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	hb.add_child(vb)

	_chatter_speaker_lbl = UITheme.make_label("", 21, UITheme.TEXT_GOLD)
	vb.add_child(_chatter_speaker_lbl)

	_chatter_sub_lbl = UITheme.make_label("", 13, UITheme.TEXT_MUTED)
	vb.add_child(_chatter_sub_lbl)

	_chatter_body_lbl = RichTextLabel.new()
	_chatter_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chatter_body_lbl.bbcode_enabled = true
	_chatter_body_lbl.add_theme_font_size_override("normal_font_size", 18)
	_chatter_body_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	vb.add_child(_chatter_body_lbl)

	var hint := UITheme.make_label("Press SPACE / ENTER / ESC to close", 12, UITheme.TEXT_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(hint)


func _show_chatter(portrait_id: String, speaker_name: String, subtitle: String, body_text: String) -> void:
	clear_ambient_bark()
	_hide_interact_pill()
	AudioManager.play_sfx("sfx_confirm")
	_ui_locked = true
	_chatter_speaker_lbl.text = speaker_name
	_chatter_sub_lbl.text = subtitle
	_chatter_sub_lbl.visible = subtitle != ""
	_chatter_body_lbl.text = body_text
	if portrait_id != "":
		var tex: Texture2D = DataRegistry.get_portrait_texture(portrait_id)
		_chatter_portrait.texture = tex
		_chatter_portrait_frame.visible = tex != null
	else:
		_chatter_portrait_frame.visible = false
	_chatter_panel.visible = true


func _close_chatter() -> void:
	if not _chatter_panel.visible:
		return
	AudioManager.play_sfx("sfx_cancel")
	_chatter_panel.visible = false
	_ui_locked = false


func _resolve_chapter_display_title(chapter_id: String, ch_data: Dictionary = {}) -> String:
	var ch: Dictionary = ch_data
	if ch.is_empty() and chapter_id != "":
		var reg_v: Variant = DataRegistry.chapters.get(chapter_id, {})
		if typeof(reg_v) == TYPE_DICTIONARY:
			ch = reg_v as Dictionary
	var raw_title: String = str(ch.get("title", "")).strip_edges()
	if raw_title != "":
		return raw_title
	if chapter_id == "":
		return "The Ashen Banner"
	var parts: PackedStringArray = chapter_id.split("_", false)
	var words: Array[String] = []
	for idx in range(parts.size()):
		var token: String = parts[idx].strip_edges()
		if token == "":
			continue
		if idx == 0 and token.begins_with("ch") and token.length() >= 3 and token.substr(2).is_valid_int():
			continue
		words.append(token.capitalize())
	if words.is_empty():
		return chapter_id.capitalize()
	return " ".join(words)


func _refresh_hud() -> void:
	if _stats_lbl == null or _obj_lbl == null:
		return
	_stats_lbl.text = "Stars: %d/108 • T%d • %dP" % [GameState.get_star_count(), GameState.castle_tier, GameState.potch]
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var ch_title: String = _resolve_chapter_display_title(GameState.current_chapter, ch)
	_obj_lbl.text = "Chapter: %s — %s" % [ch_title, str(ch.get("objective", "Explore Orenthia"))]
	_refresh_quest_tracker_pill()
	if _hearth_btn != null:
		_hearth_btn.visible = _has_unplayed_chapter_campfire()
	if _fish_btn != null:
		_fish_btn.visible = is_fishing_map()
	_refresh_atmosphere_button()
	_sync_top_right_hud_stack_visibility()


func _show_toast(title: String, subtitle: String, icon_type: String) -> void:
	if _suppress_next_sq_toast and (icon_type == "quest_stage" or icon_type == "quest_complete"):
		_suppress_next_sq_toast = false
		_refresh_hud()
		return
	if icon_type == "star":
		AudioManager.play_sfx("sfx_star_recruited")
		UITheme.style_panel(_toast_panel, UITheme.BORDER_GOLD)
	elif icon_type == "castle":
		AudioManager.play_sfx("sfx_castle_upgrade")
		UITheme.style_panel(_toast_panel, UITheme.BORDER_GOLD)
	elif icon_type == "quest_complete":
		AudioManager.play_sfx("sfx_level_up")
		UITheme.style_panel(_toast_panel, Color(0.35, 0.94, 1.0, 1.0))
	elif icon_type == "quest_stage":
		AudioManager.play_sfx("sfx_save_chime")
		UITheme.style_panel(_toast_panel, Color(0.35, 0.94, 1.0, 1.0))
	elif icon_type == "rune":
		UITheme.style_panel(_toast_panel, Color(0.35, 0.94, 1.0, 1.0))
	elif icon_type == "puzzle_solved":
		UITheme.style_panel(_toast_panel, UITheme.BORDER_GOLD)
	elif icon_type == "warn":
		UITheme.style_panel(_toast_panel, Color(0.96, 0.42, 0.24, 1.0))
	else:
		UITheme.style_panel(_toast_panel, UITheme.BORDER_GOLD)
	_toast_lbl.text = "%s\n%s" % [title, subtitle]
	_toast_panel.visible = true
	_toast_serial += 1
	var my_serial: int = _toast_serial
	_refresh_hud()
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	await get_tree().create_timer(3.2).timeout
	if is_instance_valid(_toast_panel) and _toast_serial == my_serial:
		_toast_panel.visible = false


func _physics_process(delta: float) -> void:
	_sync_top_right_hud_stack_visibility()
	if _ui_locked:
		if _ambient_bark_bubble != null and is_instance_valid(_ambient_bark_bubble) and _ambient_bark_bubble.visible:
			clear_ambient_bark()
		_hide_interact_pill()
		_footstep_timer = minf(_footstep_timer, 0.06)
		_update_followers(delta, false, false)
		return
	var input_dir: Vector2 = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_dir == Vector2.ZERO:
		input_dir = Vector2(
			Input.get_axis("ui_left", "ui_right"),
			Input.get_axis("ui_up", "ui_down")
		)

	if _portal_lock_toast_cooldown > 0.0:
		_portal_lock_toast_cooldown = maxf(0.0, _portal_lock_toast_cooldown - delta)
	var is_sprinting: bool = Input.is_action_pressed("sprint")
	var moved: bool = false
	if input_dir != Vector2.ZERO:
		var prev_pos: Vector2 = _player_pos
		var dir: Vector2 = input_dir.normalized()
		if absf(dir.x) > absf(dir.y):
			_facing = 1 if dir.x < 0.0 else 2
		else:
			_facing = 3 if dir.y < 0.0 else 0
		var spd: float = MOVE_SPEED * (SPRINT_MULT if is_sprinting else 1.0)
		var next_pos: Vector2 = _player_pos + dir * spd * delta
		if not _is_blocked_pixel(next_pos):
			_player_pos = next_pos
			moved = true
		else:
			# Axis-separated sliding so corners feel buttery smooth
			var slide_x: Vector2 = Vector2(next_pos.x, _player_pos.y)
			var slide_y: Vector2 = Vector2(_player_pos.x, next_pos.y)
			if not _is_blocked_pixel(slide_x):
				_player_pos = slide_x
				moved = true
			elif not _is_blocked_pixel(slide_y):
				_player_pos = slide_y
				moved = true

		if moved:
			_last_safe_pos = prev_pos
			_player_node.position = _player_pos
			GameState.player_tile = Vector2i(int(_player_pos.x / float(TILE_SIZE)), int(_player_pos.y / float(TILE_SIZE)))
			_record_trail_sample()
			_anim_t += delta * (11.2 if is_sprinting else 8.0)
			_update_player_frame(int(_anim_t))
			var step_interval: float = SPRINT_FOOTSTEP_INTERVAL_SEC if is_sprinting else FOOTSTEP_INTERVAL_SEC
			if _footstep_timer > step_interval:
				_footstep_timer = step_interval
			_footstep_timer -= delta
			if _footstep_timer <= 0.0:
				_last_footstep_sfx = resolve_footstep_sfx(GameState.player_tile.x, GameState.player_tile.y)
				AudioManager.play_sfx(_last_footstep_sfx, FOOTSTEP_VOLUME_OFFSET_DB)
				_footstep_timer = step_interval
			var moved_dist: float = (_player_pos - prev_pos).length()
			_check_step_portal_and_encounters(moved_dist)
		else:
			_footstep_timer = minf(_footstep_timer, 0.06)
			_update_player_frame(0)
	else:
		_footstep_timer = minf(_footstep_timer, 0.06)
		_update_player_frame(0)

	_update_followers(delta, moved, is_sprinting)
	if DisplayServer.get_name() != "headless":
		step_npc_living_world(delta)
	_update_ambient_barks(delta, moved)
	_update_interact_hint()


func _update_player_frame(step: int) -> void:
	_set_character_sprite_frame(_player_sprite, _facing, step)


func _is_blocked_tile(tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx >= width or ty >= height:
		return true
	return bool(collision_grid[ty][tx])


func _is_blocked_pixel(pos: Vector2) -> bool:
	var tx: int = int(pos.x / float(TILE_SIZE))
	var ty: int = int(pos.y / float(TILE_SIZE))
	return _is_blocked_tile(tx, ty)


func _check_step_portal_and_encounters(dist: float) -> void:
	var pt := Vector2i(int(_player_pos.x / float(TILE_SIZE)), int(_player_pos.y / float(TILE_SIZE)))
	if pt != _last_stepped_tile:
		_last_stepped_tile = pt
		for sw in _puzzle_switches:
			if not bool(sw.get("activated", false)) and int(sw.get("x", -1)) == pt.x and int(sw.get("y", -1)) == pt.y:
				_activate_puzzle_switch(sw, false)
				break
		if _has_pending_dungeon_boss_sanctum() and _is_in_dungeon_boss_sanctum_zone(map_id, pt):
			_check_chapter_auto_scene()
			return

		for p in _portals:
			if int(p.get("x", -1)) == pt.x and int(p.get("y", -1)) == pt.y:
				var target_map: String = str(p.get("target_map", "world_overworld"))
				var req_flag: String = str(p.get("unlock_flag", ""))
				if req_flag != "" and not GameState.has_flag(req_flag):
					var cur_ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
					var cur_primary_map: String = str(cur_ch.get("primary_map", ""))
					if target_map != cur_primary_map:
						_bounce_player_off_locked_portal(pt)
						if _portal_lock_toast_cooldown <= 0.0:
							_portal_lock_toast_cooldown = 1.6
							AudioManager.play_sfx("sfx_error")
							_show_toast("Path Sealed", "The way ahead is sealed — advance the main story first.", "info")
						return
				AudioManager.play_sfx("sfx_door_open")
				_transition_to_map(target_map, str(p.get("spawn_id", "default")))
				return

	var zone: String = str(map_meta.get("encounter_zone", ""))
	if zone != "" and not (map_id in PEACEFUL_HUB_MAPS) and DataRegistry.encounters.has(zone):
		if dist > 0.0 and not _is_in_encounter_safe_zone(_player_pos):
			_step_counter += dist
			if _step_counter >= _encounter_threshold:
				_step_counter = 0.0
				_encounter_threshold = _roll_encounter_threshold()
				var zdict: Dictionary = DataRegistry.encounters[zone]
				var groups: Array = zdict.get("groups", [])
				if groups.size() > 0:
					var grp: Dictionary = _pick_weighted_encounter_group(groups)
					if not grp.is_empty():
						var grp_enemies_v: Variant = grp.get("enemies", [])
						var grp_enemies: Array = grp_enemies_v as Array if typeof(grp_enemies_v) == TYPE_ARRAY else []
						if _is_encounter_warded_by_champion_rune(grp_enemies):
							return
						_ui_locked = true
						SceneRouter.goto_battle({
							"enemies": grp_enemies,
							"is_boss": false,
							"return_map": map_id,
							"backdrop": str(map_meta.get("backdrop", "bg_meadow_border")),
						})


func _is_encounter_warded_by_champion_rune(zone_enemy_ids: Array) -> bool:
	var has_ward: bool = false
	for sid in GameState.party_formation:
		if sid == "":
			continue
		var rune_ids: Array[String] = []
		var checked_runes_field: bool = false
		var st_v: Variant = GameState.roster_state.get(sid, null)
		if typeof(st_v) == TYPE_DICTIONARY:
			var st: Dictionary = st_v as Dictionary
			if st.has("runes"):
				checked_runes_field = true
				var runes_v: Variant = st.get("runes", {})
				if typeof(runes_v) == TYPE_DICTIONARY:
					for rv in (runes_v as Dictionary).values():
						var rid: String = str(rv)
						if rid != "":
							rune_ids.append(rid)
				elif typeof(runes_v) == TYPE_ARRAY:
					for rv in (runes_v as Array):
						var rid: String = str(rv)
						if rid != "":
							rune_ids.append(rid)
			var w_rid: String = str(st.get("weapon_rune", ""))
			if w_rid != "":
				rune_ids.append(w_rid)
		if not checked_runes_field:
			var sdef_v: Variant = DataRegistry.stars.get(sid, {})
			if typeof(sdef_v) == TYPE_DICTIONARY:
				var innate_v: Variant = (sdef_v as Dictionary).get("innate_rune", null)
				if innate_v != null and str(innate_v) != "":
					rune_ids.append(str(innate_v))
		for rid in rune_ids:
			var rdef_v: Variant = DataRegistry.runes.get(rid, {})
			if typeof(rdef_v) != TYPE_DICTIONARY:
				continue
			var pe_v: Variant = (rdef_v as Dictionary).get("passive_effects", {})
			if typeof(pe_v) == TYPE_DICTIONARY:
				var ward_v: Variant = (pe_v as Dictionary).get("ward_weak_encounters", false)
				if typeof(ward_v) == TYPE_BOOL and (ward_v as bool):
					has_ward = true
					break
		if has_ward:
			break
	if not has_ward:
		return false

	var max_enemy_lv: int = 0
	for eid_v in zone_enemy_ids:
		var eid: String = str(eid_v)
		if eid == "" or not DataRegistry.enemies.has(eid):
			continue
		var edef_v: Variant = DataRegistry.enemies.get(eid, {})
		if typeof(edef_v) == TYPE_DICTIONARY:
			var elv: int = int((edef_v as Dictionary).get("level", 0))
			if elv > max_enemy_lv:
				max_enemy_lv = elv
	if max_enemy_lv <= 0:
		var zone: String = str(map_meta.get("encounter_zone", ""))
		if zone != "" and DataRegistry.encounters.has(zone):
			var zdict_v: Variant = DataRegistry.encounters.get(zone, {})
			if typeof(zdict_v) == TYPE_DICTIONARY:
				max_enemy_lv = int((zdict_v as Dictionary).get("recommended_level", 0))
	if max_enemy_lv <= 0:
		max_enemy_lv = int(map_meta.get("recommended_level", 1))
	max_enemy_lv = maxi(1, max_enemy_lv)

	var party_avg_lv: int = GameState._get_average_party_level()
	return party_avg_lv >= max_enemy_lv + 5


func _roll_encounter_threshold() -> float:
	var zone: String = str(map_meta.get("encounter_zone", ""))
	var is_overworld: bool = map_id == "world_overworld" or str(map_meta.get("map_type", "")).to_lower() == "overworld"
	var rate: float = 0.08 if is_overworld else 0.11
	if zone != "" and DataRegistry.encounters.has(zone):
		var zdict_v: Variant = DataRegistry.encounters.get(zone, {})
		if typeof(zdict_v) == TYPE_DICTIONARY:
			var zdict: Dictionary = zdict_v as Dictionary
			rate = clampf(float(zdict.get("encounter_rate", rate)), 0.04, 0.25)
	if is_overworld:
		var ow_scale: float = clampf(0.08 / rate, 0.75, 1.35)
		return randf_range(22.0, 32.0) * float(TILE_SIZE) * ow_scale
	var dgn_scale: float = clampf(0.11 / rate, 0.85, 1.25)
	return randf_range(16.0, 24.0) * float(TILE_SIZE) * dgn_scale


func _pick_weighted_encounter_group(groups: Array) -> Dictionary:
	if groups.is_empty():
		return {}
	var total_weight: float = 0.0
	for g_v in groups:
		if typeof(g_v) == TYPE_DICTIONARY:
			var gd: Dictionary = g_v as Dictionary
			total_weight += maxf(1.0, float(gd.get("weight", 1.0)))
	if total_weight <= 0.0:
		var first_v: Variant = groups[0]
		return first_v as Dictionary if typeof(first_v) == TYPE_DICTIONARY else {}
	var roll: float = randf_range(0.0, total_weight)
	var accum: float = 0.0
	for g_v in groups:
		if typeof(g_v) != TYPE_DICTIONARY:
			continue
		var gd: Dictionary = g_v as Dictionary
		accum += maxf(1.0, float(gd.get("weight", 1.0)))
		if roll <= accum:
			return gd
	var last_v: Variant = groups[groups.size() - 1]
	return last_v as Dictionary if typeof(last_v) == TYPE_DICTIONARY else {}


func _is_in_encounter_safe_zone(pos: Vector2) -> bool:
	for p in _portals:
		var p_center: Vector2 = Vector2(
			(float(int(p.get("x", -100))) + 0.5) * float(TILE_SIZE),
			(float(int(p.get("y", -100))) + 0.5) * float(TILE_SIZE)
		)
		if pos.distance_to(p_center) <= ENCOUNTER_SAFE_RADIUS_PX:
			return true
	for fac in _facilities:
		if _is_save_crystal_facility(fac):
			var f_center: Vector2 = Vector2(
				(float(int(fac.get("x", -100))) + 0.5) * float(TILE_SIZE),
				(float(int(fac.get("y", -100))) + 0.5) * float(TILE_SIZE)
			)
			if pos.distance_to(f_center) <= ENCOUNTER_SAFE_RADIUS_PX:
				return true
	return false


func _bounce_player_off_locked_portal(portal_tile: Vector2i) -> void:
	var fallback_pos: Vector2 = _last_safe_pos
	var fallback_tile: Vector2i = Vector2i(int(fallback_pos.x / float(TILE_SIZE)), int(fallback_pos.y / float(TILE_SIZE)))
	if fallback_pos != Vector2.ZERO and fallback_tile != portal_tile and not _is_blocked_tile(fallback_tile.x, fallback_tile.y):
		_player_pos = fallback_pos
	else:
		var offsets: Array = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]
		for off_v in offsets:
			var off: Vector2i = off_v as Vector2i
			var nx: int = portal_tile.x + off.x
			var ny: int = portal_tile.y + off.y
			if _is_blocked_tile(nx, ny):
				continue
			var on_portal: bool = false
			for pr in _portals:
				if int(pr.get("x", -1)) == nx and int(pr.get("y", -1)) == ny:
					on_portal = true
					break
			if not on_portal:
				_player_pos = Vector2((float(nx) + 0.5) * float(TILE_SIZE), (float(ny) + 0.5) * float(TILE_SIZE))
				break
	if _player_node != null and is_instance_valid(_player_node):
		_player_node.position = _player_pos
	var safe_tile: Vector2i = Vector2i(int(_player_pos.x / float(TILE_SIZE)), int(_player_pos.y / float(TILE_SIZE)))
	GameState.player_tile = safe_tile
	_last_stepped_tile = safe_tile
	_last_safe_pos = _player_pos


func _unhandled_input(event: InputEvent) -> void:
	if _controls_modal_visible:
		if event is InputEventKey:
			var ke_cm: InputEventKey = event as InputEventKey
			if ke_cm.pressed and not ke_cm.echo:
				if ke_cm.keycode == KEY_F1 or ke_cm.physical_keycode == KEY_F1 or ke_cm.keycode == KEY_ESCAPE or ke_cm.physical_keycode == KEY_ESCAPE or ke_cm.keycode == KEY_SPACE or ke_cm.keycode == KEY_ENTER or ke_cm.keycode == KEY_KP_ENTER or ke_cm.keycode == KEY_BACKSPACE:
					close_controls_modal()
					get_viewport().set_input_as_handled()
					return
		elif event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			close_controls_modal()
			get_viewport().set_input_as_handled()
		return

	if _world_map_visible:
		if event.is_action_pressed("map_toggle") or event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
			_close_world_map()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey:
			var ke_wm: InputEventKey = event as InputEventKey
			if ke_wm.pressed and not ke_wm.echo:
				if ke_wm.keycode == KEY_M or ke_wm.physical_keycode == KEY_M or ke_wm.keycode == KEY_ESCAPE or ke_wm.physical_keycode == KEY_ESCAPE or ke_wm.keycode == KEY_BACKSPACE:
					_close_world_map()
					get_viewport().set_input_as_handled()
					return
				if ke_wm.keycode == KEY_LEFT or ke_wm.keycode == KEY_A or ke_wm.keycode == KEY_UP or ke_wm.keycode == KEY_W:
					_cycle_world_map_pin(-1)
					get_viewport().set_input_as_handled()
					return
				if ke_wm.keycode == KEY_RIGHT or ke_wm.keycode == KEY_D or ke_wm.keycode == KEY_DOWN or ke_wm.keycode == KEY_S:
					_cycle_world_map_pin(1)
					get_viewport().set_input_as_handled()
					return
				if ke_wm.keycode == KEY_ENTER or ke_wm.keycode == KEY_KP_ENTER or ke_wm.keycode == KEY_SPACE:
					if _world_map_travel_btn != null and not _world_map_travel_btn.disabled:
						_on_world_map_travel_pressed()
						get_viewport().set_input_as_handled()
					return
		else:
			if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
				_cycle_world_map_pin(-1)
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
				_cycle_world_map_pin(1)
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
				if _world_map_travel_btn != null and not _world_map_travel_btn.disabled:
					_on_world_map_travel_pressed()
					get_viewport().set_input_as_handled()
				return
		return

	if _sq_modal_visible:
		var is_sq_click: bool = (event is InputEventMouseButton) and (event as InputEventMouseButton).pressed
		if event.is_action_pressed("interact") or event.is_action_pressed("cancel") or event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or is_sq_click:
			_close_side_quest_modal()
			get_viewport().set_input_as_handled()
		return

	if _plaque_modal_visible:
		var is_plaque_click: bool = (event is InputEventMouseButton) and (event as InputEventMouseButton).pressed
		if event.is_action_pressed("interact") or event.is_action_pressed("cancel") or event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or is_plaque_click:
			_close_plaque_modal()
			get_viewport().set_input_as_handled()
		return

	if _chatter_panel != null and _chatter_panel.visible:
		var is_click: bool = (event is InputEventMouseButton) and (event as InputEventMouseButton).pressed
		if event.is_action_pressed("interact") or event.is_action_pressed("cancel") or event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or is_click:
			_close_chatter()
			get_viewport().set_input_as_handled()
		return

	# Check [F1] Controls Guide, [M / X] Illustrated World Map, [H] Hearthside Talk, [F] Fishing, [N] Minimap, [V] Atmosphere
	if event.is_action_pressed("map_toggle"):
		if not _dialogue_box.visible and not _facility_ui.visible and not _pause_menu.visible and not is_fishing_open():
			_toggle_world_map()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_F1 or ke.physical_keycode == KEY_F1:
				if not _has_blocking_overlay_open():
					open_controls_modal()
					get_viewport().set_input_as_handled()
					return
			if ke.keycode == KEY_M or ke.physical_keycode == KEY_M:
				if not _dialogue_box.visible and not _facility_ui.visible and not _pause_menu.visible and not is_fishing_open():
					_toggle_world_map()
					get_viewport().set_input_as_handled()
					return
			if ke.keycode == KEY_H or ke.physical_keycode == KEY_H:
				if not _ui_locked and not _dialogue_box.visible and not _facility_ui.visible and not _pause_menu.visible and not is_fishing_open():
					if _get_current_chapter_campfire_scene() != "":
						_trigger_chapter_campfire_scene()
						get_viewport().set_input_as_handled()
						return
			if ke.keycode == KEY_F or ke.physical_keycode == KEY_F:
				if is_fishing_map() and not _ui_locked and not _has_blocking_overlay_open():
					open_fishing_mini_game()
					get_viewport().set_input_as_handled()
					return
			if ke.keycode == KEY_N or ke.physical_keycode == KEY_N:
				if not _ui_locked and not _has_blocking_overlay_open():
					toggle_minimap()
					get_viewport().set_input_as_handled()
					return
			if ke.keycode == KEY_V or ke.physical_keycode == KEY_V:
				if is_fortress_map() and not _ui_locked and not _has_blocking_overlay_open():
					cycle_fortress_atmosphere()
					get_viewport().set_input_as_handled()
					return

	if event.is_action_pressed("menu"):
		if not _dialogue_box.visible and not _facility_ui.visible and not is_fishing_open():
			_toggle_pause_menu()
			get_viewport().set_input_as_handled()
			return
	if _ui_locked:
		return
	if _title_card_active and event.is_action_pressed("interact"):
		_dismiss_chapter_title_card()
		# Still allow normal interaction if standing next to an NPC/chest; otherwise mark handled
		if _find_nearby_interactable().is_empty():
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("interact"):
		_try_interact()
		get_viewport().set_input_as_handled()


func _toggle_pause_menu() -> void:
	if _pause_menu.visible:
		_pause_menu.close_menu()
		_ui_locked = false
	else:
		clear_ambient_bark()
		_hide_interact_pill()
		_ui_locked = true
		_pause_menu.open_menu()


func _get_facing_vector() -> Vector2:
	match _facing:
		1:
			return Vector2(-1.0, 0.0)
		2:
			return Vector2(1.0, 0.0)
		3:
			return Vector2(0.0, -1.0)
		_:
			return Vector2(0.0, 1.0)


func _score_interactable_distance(target_pos: Vector2, facing_vec: Vector2, max_range: float) -> float:
	var raw_d: float = _player_pos.distance_to(target_pos)
	if raw_d >= max_range:
		return 1e9
	var align: float = 1.0
	if raw_d > 1.0:
		align = (target_pos - _player_pos).normalized().dot(facing_vec)
	var facing_bonus: float = 14.0 if align > 0.35 else 0.0
	return raw_d - facing_bonus


func _find_nearby_interactable() -> Dictionary:
	var facing_vec: Vector2 = _get_facing_vector()
	var max_range: float = float(TILE_SIZE) * 1.45
	var best: Dictionary = {}
	var best_score: float = max_range + 1.0
	for ch in _chests:
		var pos: Vector2 = Vector2(float(int(ch.get("x", 0)) * TILE_SIZE + 24), float(int(ch.get("y", 0)) * TILE_SIZE + 24))
		var sc_d: float = _score_interactable_distance(pos, facing_vec, max_range)
		if sc_d < best_score:
			best_score = sc_d
			best = {"kind": "chest", "data": ch, "world_pos": pos}
	for sc in _secret_chests:
		var pos: Vector2 = Vector2(float(int(sc.get("x", 0)) * TILE_SIZE + 24), float(int(sc.get("y", 0)) * TILE_SIZE + 24))
		var sc_d: float = _score_interactable_distance(pos, facing_vec, max_range)
		if sc_d < best_score:
			best_score = sc_d
			best = {"kind": "secret_chest", "data": sc, "world_pos": pos}
	for sw in _puzzle_switches:
		var pos: Vector2 = Vector2(float(int(sw.get("x", 0)) * TILE_SIZE + 24), float(int(sw.get("y", 0)) * TILE_SIZE + 24))
		var sc_d: float = _score_interactable_distance(pos, facing_vec, max_range)
		if sc_d < best_score:
			best_score = sc_d
			best = {"kind": "puzzle_switch", "data": sw, "world_pos": pos}
	for pl in _plaques:
		var pos: Vector2 = Vector2(float(int(pl.get("x", 0)) * TILE_SIZE + 24), float(int(pl.get("y", 0)) * TILE_SIZE + 24))
		var sc_d: float = _score_interactable_distance(pos, facing_vec, max_range)
		if sc_d < best_score:
			best_score = sc_d
			best = {"kind": "plaque", "data": pl, "world_pos": pos}
	for fac in _facilities:
		var pos: Vector2 = Vector2(float(int(fac.get("x", 0)) * TILE_SIZE + 24), float(int(fac.get("y", 0)) * TILE_SIZE + 24))
		var sc_d: float = _score_interactable_distance(pos, facing_vec, max_range)
		if sc_d < best_score:
			best_score = sc_d
			best = {"kind": "facility", "data": fac, "world_pos": pos}
	for npc in _npcs:
		var pos: Vector2 = Vector2(float(int(npc.get("x", 0)) * TILE_SIZE + 24), float(int(npc.get("y", 0)) * TILE_SIZE + 24))
		if npc.has("node") and is_instance_valid(npc["node"]):
			var nnode: Node2D = npc["node"] as Node2D
			pos = nnode.position
		var sc_d: float = _score_interactable_distance(pos, facing_vec, max_range)
		if sc_d < best_score:
			best_score = sc_d
			best = {"kind": "npc", "data": npc, "world_pos": pos}
	for qm in _quest_markers:
		var pos: Vector2 = Vector2(float(int(qm.get("x", 0)) * TILE_SIZE + 24), float(int(qm.get("y", 0)) * TILE_SIZE + 24))
		var sc_d: float = _score_interactable_distance(pos, facing_vec, max_range)
		if sc_d < best_score:
			best_score = sc_d
			best = {"kind": "side_quest", "data": qm, "world_pos": pos}
	if best.is_empty() and _is_near_water_edge():
		best = {
			"kind": "fishing_spot",
			"data": {"spot_id": map_id, "name": str(map_meta.get("name", "Silver-Weir Dock Pier"))},
			"world_pos": _player_pos + facing_vec * (float(TILE_SIZE) * 0.55),
		}
	return best


func is_fishing_map(target_map_id: String = "") -> bool:
	var mid: String = target_map_id if target_map_id != "" else map_id
	return mid in FISHING_MAPS


func is_fishing_open() -> bool:
	return _fishing_ui != null and is_instance_valid(_fishing_ui) and _fishing_ui.visible


func _is_near_water_edge() -> bool:
	if not is_fishing_map() or ground_grid.is_empty():
		return false
	var ptx: int = int(_player_pos.x / float(TILE_SIZE))
	var pty: int = int(_player_pos.y / float(TILE_SIZE))
	var offsets: Array[Vector2i] = [
		Vector2i(0, -1),
		Vector2i(0, 1),
		Vector2i(-1, 0),
		Vector2i(1, 0),
	]
	for off in offsets:
		var nx: int = ptx + off.x
		var ny: int = pty + off.y
		if ny >= 0 and ny < ground_grid.size():
			var grow: Array = ground_grid[ny]
			if nx >= 0 and nx < grow.size() and int(grow[nx]) == 4:
				return true
	return false


func open_fishing_mini_game(spot_override: String = "") -> bool:
	var target_spot: String = spot_override if spot_override != "" else map_id
	if not is_fishing_map(target_spot):
		return false
	if _fishing_ui == null or not is_instance_valid(_fishing_ui):
		return false
	if _has_blocking_overlay_open():
		return false
	clear_ambient_bark()
	_hide_interact_pill()
	_ui_locked = true
	_fishing_ui.start_fishing(target_spot)
	return true


func close_fishing_mini_game() -> void:
	if _fishing_ui != null and is_instance_valid(_fishing_ui) and _fishing_ui.visible:
		_fishing_ui.close_fishing()


func _on_fishing_closed() -> void:
	_ui_locked = false
	var vp: Viewport = get_viewport()
	if vp != null:
		var fo: Control = vp.gui_get_focus_owner()
		if fo != null:
			fo.release_focus()
	_refresh_hud()
	_update_interact_hint()
	AudioManager.play_bgm(_resolve_map_bgm(), 0.5)


func _hide_interact_pill() -> void:
	if _interact_pill != null and is_instance_valid(_interact_pill):
		_interact_pill.visible = false


func _position_interact_pill(world_pos: Vector2) -> void:
	if _interact_pill == null or not is_instance_valid(_interact_pill):
		return
	var vp: Viewport = get_viewport()
	var vp_w: float = AMBIENT_BARK_VIEWPORT_W
	var vp_h: float = AMBIENT_BARK_VIEWPORT_H
	var screen_pos: Vector2 = world_pos
	if vp != null:
		var vrect: Rect2 = vp.get_visible_rect()
		if vrect.size.x >= 320.0 and vrect.size.y >= 240.0:
			vp_w = vrect.size.x
			vp_h = vrect.size.y
		screen_pos = vp.get_canvas_transform() * world_pos

	_interact_pill.reset_size()
	var min_sz: Vector2 = _interact_pill.get_combined_minimum_size()
	var max_w: float = maxf(140.0, minf(420.0, vp_w - 32.0))
	var bw: float = clampf(maxf(min_sz.x, _interact_pill.size.x), 120.0, max_w)
	var bh: float = clampf(maxf(min_sz.y, _interact_pill.size.y), 30.0, 48.0)
	_interact_pill.size = Vector2(bw, bh)

	var desired_x: float = screen_pos.x - bw * 0.5
	var desired_y: float = screen_pos.y - bh - 34.0
	var margin_x: float = 16.0
	var top_safe_y: float = 74.0
	var bottom_safe_y: float = 16.0
	var max_x: float = maxf(margin_x, vp_w - bw - margin_x)
	var max_y: float = maxf(top_safe_y, vp_h - bh - bottom_safe_y)
	_interact_pill.position = Vector2(
		clampf(desired_x, margin_x, max_x),
		clampf(desired_y, top_safe_y, max_y)
	)


func _update_interact_hint() -> void:
	if _interact_pill == null or not is_instance_valid(_interact_pill) or _interact_hint == null or not is_instance_valid(_interact_hint):
		return
	if _ui_locked or _has_blocking_overlay_open():
		_hide_interact_pill()
		return
	var near: Dictionary = _find_nearby_interactable()
	if near.is_empty():
		_hide_interact_pill()
		return

	var key_tag: String = "[A]" if GamepadBinder.is_gamepad_connected() else "[Space]"
	var kind: String = str(near.get("kind", ""))
	var d: Dictionary = near["data"]
	var accent: Color = UITheme.BORDER_GOLD
	var prompt_text: String = ""

	match kind:
		"npc":
			var npc_name: String = str(d.get("name", "Traveler"))
			if _is_ch16_ponr_herald(d):
				accent = Color(0.98, 0.48, 0.24, 1.0)
				prompt_text = "%s Order Dawn March (Point of No Return)" % key_tag
			elif bool(d.get("has_banter", false)):
				prompt_text = "%s Talk: %s ✦" % [key_tag, npc_name]
			else:
				prompt_text = "%s Talk: %s" % [key_tag, npc_name]
		"chest":
			prompt_text = "%s Open Chest" % key_tag
		"secret_chest":
			prompt_text = "%s Open Vault Chest" % key_tag
		"plaque":
			prompt_text = "%s Read Plaque" % key_tag
		"puzzle_switch":
			accent = Color(0.38, 0.92, 1.0, 1.0)
			if bool(d.get("activated", false)):
				prompt_text = "%s Switch Ignited" % key_tag
			else:
				prompt_text = "%s Activate Switch" % key_tag
		"facility":
			if _is_save_crystal_facility(d):
				accent = Color(0.42, 0.94, 1.0, 1.0)
				prompt_text = "%s Save Crystal" % key_tag
			else:
				var fac_lbl: String = str(d.get("label", d.get("name", "Counter")))
				prompt_text = "%s %s" % [key_tag, fac_lbl]
		"side_quest":
			accent = Color(0.42, 0.94, 1.0, 1.0)
			prompt_text = "%s Quest: %s" % [key_tag, str(d.get("title", "Side Quest"))]
		"fishing_spot":
			accent = Color(0.38, 0.88, 0.96, 1.0)
			prompt_text = "%s Cast Line" % key_tag
		_:
			var fallback_lbl: String = str(d.get("name", d.get("label", "Interact")))
			prompt_text = "%s %s" % [key_tag, fallback_lbl]

	if _interact_pill_style != null:
		_interact_pill_style.border_color = accent
	_interact_hint.text = prompt_text
	_interact_pill.visible = true
	var anchor_pos: Vector2 = near.get("world_pos", _player_pos)
	_position_interact_pill(anchor_pos)


func _try_interact() -> void:
	var near: Dictionary = _find_nearby_interactable()
	if near.is_empty():
		return
	match str(near.get("kind", "")):
		"chest":
			var ch: Dictionary = near["data"]
			GameState.opened_chests[str(ch["uid"])] = true
			AudioManager.play_sfx("sfx_chest_open")
			if ch.has("potch"):
				var amt: int = int(ch["potch"])
				GameState.add_potch(amt)
				_show_toast("Treasure Found!", "+%d Potch" % amt, "item")
			if ch.has("item_id"):
				var iid: String = str(ch["item_id"])
				GameState.add_item(iid, int(ch.get("qty", 1)))
				var iname: String = _resolve_reward_display_name(iid)
				_show_toast("Treasure Found!", "Obtained %s" % iname, "item")
			if ch.has("node") and is_instance_valid(ch["node"]):
				var cnode: Node = ch["node"]
				cnode.queue_free()
			_chests.erase(ch)
		"secret_chest":
			var sc: Dictionary = near["data"]
			_loot_secret_vault_chest(sc)
		"puzzle_switch":
			var sw: Dictionary = near["data"]
			_activate_puzzle_switch(sw, true)
		"plaque":
			var pl: Dictionary = near["data"]
			_open_plaque_modal(pl)
		"facility":
			var fac: Dictionary = near["data"]
			turn_entity_to_face_player(fac)
			if _is_save_crystal_facility(fac):
				_interact_with_save_crystal(fac)
			else:
				clear_ambient_bark()
				_hide_interact_pill()
				_ui_locked = true
				_facility_ui.open_facility(str(fac.get("facility_type", "inn")), fac)
		"fishing_spot":
			open_fishing_mini_game()
		"side_quest":
			var qm: Dictionary = near["data"]
			var qid: String = str(qm.get("quest_id", ""))
			_suppress_next_sq_toast = true
			var res: Dictionary = SideQuestEngine.advance_stage(qid)
			_suppress_next_sq_toast = false
			if bool(res.get("ok", false)):
				_prune_recruited_star_npcs()
				_spawn_side_quest_markers()
				_refresh_hud()
				_open_side_quest_modal(res, qm)
		"npc":
			var npc: Dictionary = near["data"]
			turn_entity_to_face_player(npc)
			if _is_ch16_ponr_herald(npc):
				var ponr_dlg: String = "dlg_ch16_eve_of_ironcrown"
				if DataRegistry.dialogues.has(ponr_dlg):
					GameState.set_flag("played_scene_" + ponr_dlg, true)
					clear_ambient_bark()
					_hide_interact_pill()
					_ui_locked = true
					_dialogue_box.play_scene(ponr_dlg)
					return
			var dlg_id: String = str(npc.get("dialogue_id", ""))
			if bool(npc.get("is_recruitable_star", false)) and npc.has("star_id"):
				var sid: String = str(npc["star_id"])
				if GameState.recruited_stars.has(sid):
					_prune_recruited_star_npcs()
					return
				if not QuestGraphEngine.is_star_recruitable_now(sid):
					var sdef: Dictionary = DataRegistry.stars.get(sid, {})
					var rnode: Dictionary = DataRegistry.star_recruitment.get(sid, {})
					var hint: String = str(sdef.get("recruitment_hint", str(rnode.get("summary", "Come back later when your army grows stronger.")))).strip_edges()
					if hint == "":
						hint = "Come back later when your army grows stronger."
					var missing_req: String = QuestGraphEngine.describe_missing_star_requirements(sid)
					if missing_req != "":
						hint = "%s\n[%s]" % [hint, missing_req]
					_show_chatter(sid, str(sdef.get("name", npc["name"])), str(sdef.get("constellation", "Star of Destiny")), hint)
				elif dlg_id != "" and DataRegistry.dialogues.has(dlg_id):
					clear_ambient_bark()
					_hide_interact_pill()
					_ui_locked = true
					_dialogue_box.play_scene(dlg_id)
				else:
					GameState.recruit_star(sid, true)
					if npc.has("node") and is_instance_valid(npc["node"]):
						var nnode: Node = npc["node"]
						nnode.queue_free()
					_npcs.erase(npc)
					if _ambient_glow_layer != null and is_instance_valid(_ambient_glow_layer):
						_ambient_glow_layer.queue_redraw()
			elif bool(npc.get("is_fortress_star", false)):
				var fsid: String = str(npc.get("fortress_star_id", ""))
				var banter_id: String = _find_unplayed_banter_for_star(fsid)
				if banter_id != "" and DataRegistry.dialogues.has(banter_id):
					clear_ambient_bark()
					_hide_interact_pill()
					GameState.set_flag("played_banter_" + banter_id, true)
					_ui_locked = true
					_dialogue_box.play_scene(banter_id)
				else:
					var line_info: Dictionary = _build_fortress_star_line(fsid)
					_show_chatter(fsid, str(line_info["speaker"]), str(line_info["subtitle"]), str(line_info["text"]))
			elif dlg_id != "" and DataRegistry.dialogues.has(dlg_id):
				clear_ambient_bark()
				_hide_interact_pill()
				_ui_locked = true
				_dialogue_box.play_scene(dlg_id)
			elif str(npc.get("chatter", "")) != "":
				var sp_id: String = str(npc.get("sprite_id", ""))
				var role_txt: String = str(npc.get("role", "")).capitalize()
				_show_chatter(sp_id, str(npc.get("name", "Traveler")), role_txt, str(npc.get("chatter", "")))


func _is_save_crystal_facility(fac: Dictionary) -> bool:
	var ftype: String = str(fac.get("facility_type", ""))
	if ftype == "save_crystal" or ftype == "save_point":
		return true
	var lbl_l: String = str(fac.get("label", "")).to_lower()
	if lbl_l.contains("save") and lbl_l.contains("crystal"):
		return true
	if ftype == "inn":
		var fx: int = int(fac.get("x", -1))
		var fy: int = int(fac.get("y", -1))
		if fy >= 0 and fy < prop_grid.size():
			var prow_v: Variant = prop_grid[fy]
			if typeof(prow_v) == TYPE_ARRAY:
				var prow: Array = prow_v as Array
				if fx >= 0 and fx < prow.size() and int(prow[fx]) == 29:
					return true
	return false


func _interact_with_save_crystal(_fac: Dictionary) -> void:
	GameState.heal_party_full()
	SaveManager.save_game(0, true)
	AudioManager.play_sfx("sfx_magic_heal")
	_ui_locked = true
	trigger_save_crystal_restore_pulse(true)
	_show_toast("✦ Sanctum Save Crystal", "Party HP & MP fully restored! Autosaved & Chronicle ready.", "info")
	_refresh_hud()


func _open_save_menu_from_crystal() -> void:
	if _pause_menu == null or not is_instance_valid(_pause_menu):
		_ui_locked = false
		return
	_ui_locked = true
	_pause_menu.open_menu()
	if _pause_menu.has_method("_switch_tab"):
		_pause_menu.call("_switch_tab", "save", false)


func _cleanup_restore_pulse() -> void:
	if _restore_pulse_tween != null and _restore_pulse_tween.is_running():
		_restore_pulse_tween.kill()
	_restore_pulse_tween = null
	if _restore_pulse_node != null and is_instance_valid(_restore_pulse_node):
		_restore_pulse_node.visible = false
		_restore_pulse_node.queue_free()
	_restore_pulse_node = null


func trigger_save_crystal_restore_pulse(open_save_menu: bool = false) -> Node2D:
	_cleanup_restore_pulse()
	var pulse_root: Node2D = Node2D.new()
	pulse_root.name = "SaveCrystalRestorePulse"
	pulse_root.z_index = 16
	pulse_root.position = _player_pos
	add_child(pulse_root)
	_restore_pulse_node = pulse_root

	var vis: SaveCrystalPulseVisual = SaveCrystalPulseVisual.new()
	vis.name = "GoldenAuraPulse"
	pulse_root.add_child(vis)

	var lbl: Label = UITheme.make_label("✦ HP & MP RESTORED ✦", 14, Color(1.0, 0.94, 0.56, 1.0))
	lbl.name = "RestoredLabel"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.custom_minimum_size = Vector2(220.0, 24.0)
	lbl.position = Vector2(-110.0, -46.0)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02, 0.95))
	pulse_root.add_child(lbl)

	if DisplayServer.get_name() == "headless":
		vis.progress = 0.5
		if open_save_menu:
			_open_save_menu_from_crystal()
		return pulse_root

	_restore_pulse_tween = create_tween()
	_restore_pulse_tween.set_parallel(true)
	_restore_pulse_tween.tween_property(vis, "progress", 1.0, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_restore_pulse_tween.tween_property(lbl, "position:y", -82.0, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_restore_pulse_tween.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.70)
	if open_save_menu:
		_restore_pulse_tween.tween_callback(_open_save_menu_from_crystal).set_delay(0.55)
	_restore_pulse_tween.chain().tween_callback(_cleanup_restore_pulse)
	return pulse_root


func _get_active_party_hp_ratio() -> float:
	var party_ids: Array[String] = GameState.get_active_party_ids()
	if party_ids.is_empty():
		return 1.0
	var cur_total: int = 0
	var max_total: int = 0
	for sid in party_ids:
		if not GameState.roster_state.has(sid):
			continue
		var st_v: Variant = GameState.roster_state[sid]
		if typeof(st_v) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = st_v as Dictionary
		var mhp: int = maxi(1, int(st.get("max_hp", 1)))
		cur_total += clampi(int(st.get("hp", mhp)), 0, mhp)
		max_total += mhp
	if max_total <= 0:
		return 1.0
	return float(cur_total) / float(max_total)


func _get_pending_dungeon_sanctum() -> Dictionary:
	if not DUNGEON_BOSS_SANCTUMS.has(map_id):
		return {}
	var sanctum_v: Variant = DUNGEON_BOSS_SANCTUMS[map_id]
	if typeof(sanctum_v) != TYPE_DICTIONARY:
		return {}
	var sanctum: Dictionary = sanctum_v as Dictionary
	if str(sanctum.get("chapter_id", "")) != GameState.current_chapter:
		return {}
	var dlg_id: String = str(sanctum.get("dialogue_id", ""))
	if dlg_id == "" or GameState.has_flag("played_scene_" + dlg_id) or not DataRegistry.dialogues.has(dlg_id):
		return {}
	return sanctum


func _has_pending_dungeon_boss_sanctum() -> bool:
	return not _get_pending_dungeon_sanctum().is_empty()


func _is_in_dungeon_boss_sanctum_zone(mid: String, tile: Vector2i) -> bool:
	if not DUNGEON_BOSS_SANCTUMS.has(mid):
		return true
	var sanctum_v: Variant = DUNGEON_BOSS_SANCTUMS[mid]
	if typeof(sanctum_v) != TYPE_DICTIONARY:
		return true
	var sanctum: Dictionary = sanctum_v as Dictionary
	var min_x: int = int(sanctum.get("min_x", 0))
	var max_x: int = int(sanctum.get("max_x", 999))
	var min_y: int = int(sanctum.get("min_y", 0))
	var max_y: int = int(sanctum.get("max_y", 999))
	return tile.x >= min_x and tile.x <= max_x and tile.y >= min_y and tile.y <= max_y


func _maybe_show_dungeon_sanctum_arrival_toast(sanctum: Dictionary) -> void:
	if _dungeon_sanctum_notice_shown:
		return
	_dungeon_sanctum_notice_shown = true
	var hp_ratio: float = _get_active_party_hp_ratio()
	if hp_ratio < DUNGEON_LOW_HP_WARN_RATIO:
		_show_toast(
			str(sanctum.get("warn_title", "⚠ Danger Ahead")),
			str(sanctum.get("warn_body", "Party HP is below 60% — touch the Save Crystal (◇) before entering the inner sanctum!")),
			"warn"
		)
	else:
		_show_toast(
			str(sanctum.get("arrive_title", "✦ Inner Sanctum Ahead")),
			str(sanctum.get("arrive_body", "Explore and touch the Save Crystal (◇) before crossing into the inner sanctum.")),
			"info"
		)


func _is_ch16_ponr_herald(npc: Dictionary) -> bool:
	return map_id == "fortress_courtyard" \
		and GameState.current_chapter == "ch16_eve_of_ironcrown" \
		and not GameState.has_flag("played_scene_dlg_ch16_eve_of_ironcrown") \
		and str(npc.get("name", "")) == "Ashen Banner Herald"


func _check_chapter_auto_scene() -> void:
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	if ch.is_empty():
		return

	# Secondary story trigger: Corsair Cove duel intro during Ch.3
	if map_id == "corsair_cove" and GameState.current_chapter == "ch03_sunhaven_betrayal":
		var corsair_dlg: String = "dlg_ch03_corsair_duel"
		if not GameState.has_flag("played_scene_" + corsair_dlg) and DataRegistry.dialogues.has(corsair_dlg):
			GameState.set_flag("played_scene_" + corsair_dlg, true)
			clear_ambient_bark()
			_ui_locked = true
			_dialogue_box.play_scene(corsair_dlg)
			return

	# Ch.3 ordering guard: do not prematurely fire dlg_ch03_sunhaven_betrayal (which advances to Ch.4
	# and launches war_01) before the player walks sunhaven_port -> sunhaven_docks -> corsair_cove
	# and completes Brennan Oakhart's duel (duel_02 from dlg_ch03_corsair_duel).
	if map_id == "sunhaven_port" and GameState.current_chapter == "ch03_sunhaven_betrayal":
		var corsair_duel_done: bool = GameState.completed_duels.has("duel_02")
		if not corsair_duel_done:
			_show_toast("Sunhaven Port", "Head through Sunhaven Docks to Corsair Cove to duel Captain Brennan Oakhart and win the corsair fleet!", "info")
			return

	# Ch.16 Point-of-No-Return guard: let Kaelen check the Stone Tablet, watch the Stargazer's Vigil [H],
	# and finish recruiting all 108 Stars before talking to the Ashen Banner Herald to order the dawn march.
	if map_id == "fortress_courtyard" and GameState.current_chapter == "ch16_eve_of_ironcrown":
		if not GameState.has_flag("played_scene_dlg_ch16_eve_of_ironcrown"):
			if not _dungeon_sanctum_notice_shown:
				_dungeon_sanctum_notice_shown = true
				_show_toast(
					"⚠ Eve of Ironcrown — Point of No Return",
					"Recruit remaining Stars (%d/108) & watch the Stargazer's Vigil [H], then speak to the Ashen Banner Herald to march!" % GameState.get_star_count(),
					"warn"
				)
			return

	# Dungeon Boss Sanctum pacing: on boss dungeons (sunken_reliquary, glacier_sanctum, vault_of_covenants),
	# let Kaelen explore the entrance hall and touch the interior Save Crystal (◇) before crossing into
	# the inner sanctum chamber to trigger the boss cutscene.
	var pending_sanctum: Dictionary = _get_pending_dungeon_sanctum()
	if not pending_sanctum.is_empty():
		var cur_tile: Vector2i = Vector2i(int(_player_pos.x / float(TILE_SIZE)), int(_player_pos.y / float(TILE_SIZE)))
		if not _is_in_dungeon_boss_sanctum_zone(map_id, cur_tile):
			_maybe_show_dungeon_sanctum_arrival_toast(pending_sanctum)
			return
		var sanctum_dlg: String = str(pending_sanctum.get("dialogue_id", ""))
		if sanctum_dlg != "" and not GameState.has_flag("played_scene_" + sanctum_dlg) and DataRegistry.dialogues.has(sanctum_dlg):
			GameState.set_flag("played_scene_" + sanctum_dlg, true)
			clear_ambient_bark()
			_ui_locked = true
			_dialogue_box.play_scene(sanctum_dlg)
			return

	var target_map: String = str(ch.get("primary_map", ch.get("location_map", "")))
	if target_map == map_id:
		var dlg_id: String = str(ch.get("dialogue_scene_id", "dlg_" + str(ch.get("id", ""))))
		var played_flag: String = "played_scene_" + dlg_id
		if dlg_id != "" and not GameState.has_flag(played_flag) and DataRegistry.dialogues.has(dlg_id):
			GameState.set_flag(played_flag, true)
			clear_ambient_bark()
			_ui_locked = true
			_dialogue_box.play_scene(dlg_id)


func _on_dialogue_completed(scene_id: String, outcome: Dictionary) -> void:
	_ui_locked = false
	_refresh_fortress_banter_badges()
	_refresh_hud()

	# Clean up any recruitable star markers recruited during dialogue
	var recruited_list: Array = outcome.get("recruited", [])
	for rsid_v in recruited_list:
		var rsid: String = str(rsid_v)
		for i in range(_npcs.size() - 1, -1, -1):
			var npc: Dictionary = _npcs[i]
			if bool(npc.get("is_recruitable_star", false)) and str(npc.get("star_id", "")) == rsid:
				if npc.has("node") and is_instance_valid(npc["node"]):
					var old_n: Node = npc["node"]
					old_n.queue_free()
				_npcs.remove_at(i)
	if not recruited_list.is_empty() and _ambient_glow_layer != null and is_instance_valid(_ambient_glow_layer):
		_ambient_glow_layer.queue_redraw()

	# Trigger battle/duel/war/raid outcomes before checking epilogue
	if outcome.has("trigger_raid") and bool(outcome["trigger_raid"]):
		_ui_locked = true
		SceneRouter.goto_raid_battle({
			"return_map": map_id,
			"boss_ids": ["boss_malakor_vanguard"],
			"scene_id": scene_id,
		})
		return
	elif outcome.has("trigger_duel") and str(outcome["trigger_duel"]) != "":
		_ui_locked = true
		var duel_id: String = str(outcome["trigger_duel"])
		var duel_return_map: String = "willow_shrine" if duel_id == "duel_01" else map_id
		SceneRouter.goto_duel(duel_id, duel_return_map, {"scene_id": scene_id})
		return
	elif outcome.has("trigger_war") and str(outcome["trigger_war"]) != "":
		_ui_locked = true
		SceneRouter.goto_war_battle(str(outcome["trigger_war"]), map_id, {"scene_id": scene_id})
		return
	elif outcome.has("trigger_boss") and str(outcome["trigger_boss"]) != "":
		_ui_locked = true
		SceneRouter.goto_battle({
			"enemies": [str(outcome["trigger_boss"])],
			"is_boss": true,
			"return_map": map_id,
			"scene_id": scene_id,
			"backdrop": str(map_meta.get("backdrop", "bg_meadow_border")),
			"advance_chapter": str(outcome.get("next_chapter", "")) == "" and scene_id != "dlg_ch18_covenant_confrontation",
		})
		return

	# Check seamless transition to Epilogue when campaign finishes or ch19_epilogue is reached
	if scene_id == "dlg_ch19_epilogue" or str(outcome.get("next_chapter", "")) == "ch19_epilogue":
		_trigger_epilogue_deferred(QuestGraphEngine.resolve_ending())
		return
	if _check_ending_transition():
		return

	# If chapter advanced on the same map, auto-play its scene if present
	if str(outcome.get("next_chapter", "")) != "":
		_check_chapter_auto_scene()

	# Restore map BGM after non-transition dialogues (unless a follow-up dialogue opened)
	if _dialogue_box == null or not is_instance_valid(_dialogue_box) or not _dialogue_box.visible:
		AudioManager.play_bgm(_resolve_map_bgm(), 0.5)


# =============================================================================
# NEW GAME+ CARRY-OVER, HEARTHSIDE CAMPFIRES, CHAPTER TITLE CARDS & WORLD MAP
# =============================================================================

const NG_PLUS_META_PATH: String = "user://ng_plus_meta.json"
const NG_PLUS_VETERAN_POTCH: int = 5000


func _load_ng_plus_meta() -> Dictionary:
	if not FileAccess.file_exists(NG_PLUS_META_PATH):
		return {}
	var raw_txt: String = FileAccess.get_file_as_string(NG_PLUS_META_PATH)
	if raw_txt.is_empty():
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(raw_txt) == OK:
		var parsed: Variant = parser.data
		if typeof(parsed) == TYPE_DICTIONARY:
			return parsed as Dictionary
	return {}


func _apply_ng_plus_carryover_if_needed() -> void:
	if GameState.has_flag("ng_plus_fresh_run"):
		return
	if GameState.has_flag("ng_plus_bonus_applied") and GameState.has_flag("ng_plus_pending_welcome_toast") and GameState.current_chapter == "ch00_prologue":
		GameState.set_flag("ng_plus_pending_welcome_toast", false)
		var meta_applied: Dictionary = _load_ng_plus_meta()
		var applied_bonus: int = int(meta_applied.get("veteran_potch_bonus", NG_PLUS_VETERAN_POTCH))
		if applied_bonus > 0 and DisplayServer.get_name() != "headless":
			_show_toast("New Game+ Veteran Bonus!", "+%d Potch & Bestiary/Codex/CG/Old Books/Music Archives Carried Over" % applied_bonus, "star")


func _get_current_chapter_campfire_scene() -> String:
	var cf_id: String = str(CHAPTER_CAMPFIRE_SCENES.get(GameState.current_chapter, ""))
	if cf_id != "" and DataRegistry.dialogues.has(cf_id):
		return cf_id
	return ""


func _has_unplayed_chapter_campfire() -> bool:
	var cf_id: String = _get_current_chapter_campfire_scene()
	return cf_id != "" and not GameState.has_flag("played_scene_" + cf_id)


func _trigger_chapter_campfire_scene() -> void:
	var cf_id: String = _get_current_chapter_campfire_scene()
	if cf_id == "" or not DataRegistry.dialogues.has(cf_id):
		return
	_on_campfire_scene_requested(cf_id)


func _on_campfire_scene_requested(scene_id: String) -> void:
	if scene_id == "" or not DataRegistry.dialogues.has(scene_id):
		return
	clear_ambient_bark()
	GameState.set_flag("played_scene_" + scene_id, true)
	_ui_locked = true
	_refresh_hud()
	_dialogue_box.play_scene(scene_id)


func _roman_act_label(act_num: int) -> String:
	match act_num:
		0:
			return "PROLOGUE"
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


func _build_chapter_title_card() -> void:
	_title_card_layer = CanvasLayer.new()
	_title_card_layer.layer = 45
	add_child(_title_card_layer)

	var anchor_box: CenterContainer = CenterContainer.new()
	anchor_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	anchor_box.offset_top = 112
	anchor_box.offset_bottom = 320
	anchor_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_layer.add_child(anchor_box)

	_title_card_panel = PanelContainer.new()
	_title_card_panel.custom_minimum_size = Vector2(680, 148)
	_title_card_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.10, 0.07, 0.08, 0.94), UITheme.BORDER_GOLD, 8, 3)
	card_sb.content_margin_left = 34
	card_sb.content_margin_right = 34
	card_sb.content_margin_top = 20
	card_sb.content_margin_bottom = 18
	_title_card_panel.add_theme_stylebox_override("panel", card_sb)
	_title_card_panel.visible = false
	_title_card_panel.modulate.a = 0.0
	anchor_box.add_child(_title_card_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_panel.add_child(vb)

	var top_rule: ColorRect = ColorRect.new()
	top_rule.custom_minimum_size = Vector2(0, 2)
	top_rule.color = Color(0.86, 0.70, 0.34, 0.85)
	top_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_rule)

	_title_card_act_lbl = UITheme.make_label("PROLOGUE · CHAPTER 0", 14, Color(0.95, 0.82, 0.46, 0.96))
	_title_card_act_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_act_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_title_card_act_lbl)

	_title_card_main_lbl = UITheme.make_label("THE ASHEN BANNER", 30, Color(0.99, 0.94, 0.82, 1.0))
	_title_card_main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_main_lbl.add_theme_color_override("font_shadow_color", Color(0.08, 0.03, 0.04, 0.95))
	_title_card_main_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_title_card_main_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_title_card_main_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_title_card_main_lbl)

	_title_card_sub_lbl = UITheme.make_label("", 15, Color(0.88, 0.81, 0.68, 0.94))
	_title_card_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_title_card_sub_lbl)

	var bot_rule: ColorRect = ColorRect.new()
	bot_rule.custom_minimum_size = Vector2(0, 2)
	bot_rule.color = Color(0.86, 0.70, 0.34, 0.85)
	bot_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bot_rule)


func _maybe_show_chapter_title_card(chapter_id: String) -> void:
	if chapter_id == "":
		return
	if _dialogue_box != null and is_instance_valid(_dialogue_box) and _dialogue_box.visible:
		return
	var seen_flag: String = "seen_title_card_" + chapter_id
	if GameState.has_flag(seen_flag):
		return
	GameState.set_flag(seen_flag, true)
	_show_chapter_title_card(chapter_id)


func _show_chapter_title_card(chapter_id: String) -> void:
	if _title_card_panel == null or not is_instance_valid(_title_card_panel):
		return
	if _dialogue_box != null and is_instance_valid(_dialogue_box) and _dialogue_box.visible:
		_title_card_panel.visible = false
		_title_card_active = false
		return
	var ch: Dictionary = DataRegistry.chapters.get(chapter_id, {})
	if ch.is_empty():
		return
	var act_num: int = int(ch.get("act", 0))
	var ch_num: int = int(ch.get("chapter_number", 0))
	var ch_title: String = _resolve_chapter_display_title(chapter_id, ch).to_upper()
	var ch_sub: String = str(ch.get("subtitle", ""))

	_title_card_act_lbl.text = "%s  ·  CHAPTER %d" % [_roman_act_label(act_num), ch_num]
	_title_card_main_lbl.text = ch_title
	_title_card_sub_lbl.text = ch_sub
	_title_card_sub_lbl.visible = ch_sub != ""

	if DisplayServer.get_name() == "headless":
		_title_card_panel.visible = false
		_title_card_active = false
		return

	if _title_card_tween != null and _title_card_tween.is_running():
		_title_card_tween.kill()

	_title_card_panel.visible = true
	_title_card_panel.modulate.a = 0.0
	_title_card_active = true

	_title_card_tween = create_tween()
	_title_card_tween.tween_property(_title_card_panel, "modulate:a", 1.0, 0.45)
	_title_card_tween.tween_interval(1.85)
	_title_card_tween.tween_property(_title_card_panel, "modulate:a", 0.0, 0.50)
	_title_card_tween.tween_callback(func() -> void:
		if is_instance_valid(_title_card_panel):
			_title_card_panel.visible = false
		_title_card_active = false
	)


func _dismiss_chapter_title_card(immediate: bool = false) -> void:
	if not _title_card_active:
		return
	_title_card_active = false
	if _title_card_tween != null and _title_card_tween.is_running():
		_title_card_tween.kill()
	_title_card_tween = null
	if _title_card_panel != null and is_instance_valid(_title_card_panel):
		if immediate:
			_title_card_panel.modulate.a = 0.0
			_title_card_panel.visible = false
			return
		_title_card_tween = create_tween()
		_title_card_tween.tween_property(_title_card_panel, "modulate:a", 0.0, 0.20)
		_title_card_tween.tween_callback(func() -> void:
			if is_instance_valid(_title_card_panel):
				_title_card_panel.visible = false
		)


func _build_location_ribbon() -> void:
	_location_ribbon_layer = CanvasLayer.new()
	_location_ribbon_layer.layer = LOCATION_RIBBON_LAYER
	add_child(_location_ribbon_layer)

	_location_ribbon_panel = PanelContainer.new()
	_location_ribbon_panel.anchor_left = 0.0
	_location_ribbon_panel.anchor_right = 0.0
	_location_ribbon_panel.anchor_top = 1.0
	_location_ribbon_panel.anchor_bottom = 1.0
	_location_ribbon_panel.offset_left = 20.0
	_location_ribbon_panel.offset_right = 20.0
	_location_ribbon_panel.offset_top = -86.0
	_location_ribbon_panel.offset_bottom = -44.0
	_location_ribbon_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_location_ribbon_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_location_ribbon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var rsb: StyleBoxFlat = UITheme.make_panel_style(
		Color(0.05, 0.04, 0.08, 0.88),
		Color(0.88, 0.72, 0.34, 0.94),
		6,
		1
	)
	rsb.border_width_left = 4
	rsb.content_margin_left = 18
	rsb.content_margin_right = 20
	rsb.content_margin_top = 8
	rsb.content_margin_bottom = 8
	rsb.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	rsb.shadow_size = 6
	_location_ribbon_panel.add_theme_stylebox_override("panel", rsb)
	_location_ribbon_panel.visible = false
	_location_ribbon_panel.modulate.a = 0.0
	_location_ribbon_layer.add_child(_location_ribbon_panel)

	_location_ribbon_lbl = UITheme.make_label("", 15, Color(0.98, 0.86, 0.48, 1.0))
	_location_ribbon_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.05, 0.94))
	_location_ribbon_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_location_ribbon_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_location_ribbon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_location_ribbon_panel.add_child(_location_ribbon_lbl)


func _show_current_map_location_ribbon() -> void:
	var mname: String = str(map_meta.get("name", map_id))
	var mregion: String = str(map_meta.get("region", ""))
	show_location_ribbon(mname, mregion)


func show_location_ribbon(map_name: String, region_name: String = "") -> String:
	var upper_name: String = map_name.strip_edges().to_upper()
	var clean_region: String = region_name.strip_edges()
	var ribbon_text: String = ("✦ %s · %s" % [upper_name, clean_region]) if clean_region != "" else ("✦ %s" % upper_name)

	if _location_ribbon_panel == null or not is_instance_valid(_location_ribbon_panel) or _location_ribbon_lbl == null or not is_instance_valid(_location_ribbon_lbl):
		return ribbon_text

	_location_ribbon_lbl.text = ribbon_text
	if _location_ribbon_tween != null and _location_ribbon_tween.is_running():
		_location_ribbon_tween.kill()
	_location_ribbon_tween = null

	if DisplayServer.get_name() == "headless":
		_location_ribbon_panel.visible = false
		_location_ribbon_panel.modulate.a = 0.0
		return ribbon_text

	_location_ribbon_panel.visible = true
	_location_ribbon_panel.modulate.a = 0.0
	_location_ribbon_tween = create_tween()
	_location_ribbon_tween.tween_property(_location_ribbon_panel, "modulate:a", 1.0, LOCATION_RIBBON_FADE_IN_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_location_ribbon_tween.tween_interval(LOCATION_RIBBON_HOLD_SEC)
	_location_ribbon_tween.tween_property(_location_ribbon_panel, "modulate:a", 0.0, LOCATION_RIBBON_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_location_ribbon_tween.tween_callback(func() -> void:
		if is_instance_valid(_location_ribbon_panel):
			_location_ribbon_panel.visible = false
	)
	return ribbon_text


func _build_ambient_bark_bubble() -> void:
	if _ambient_bark_layer != null and is_instance_valid(_ambient_bark_layer):
		return
	_ambient_bark_layer = CanvasLayer.new()
	_ambient_bark_layer.layer = AMBIENT_BARK_LAYER
	add_child(_ambient_bark_layer)

	_ambient_bark_bubble = PanelContainer.new()
	_ambient_bark_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_bark_bubble.visible = false
	_ambient_bark_bubble.modulate.a = 0.0
	_ambient_bark_bubble.anchor_left = 0.0
	_ambient_bark_bubble.anchor_top = 0.0
	_ambient_bark_bubble.anchor_right = 0.0
	_ambient_bark_bubble.anchor_bottom = 0.0

	var parchment_sb: StyleBoxFlat = StyleBoxFlat.new()
	parchment_sb.bg_color = Color(0.95, 0.91, 0.80, 0.95)
	parchment_sb.border_color = Color(0.64, 0.45, 0.19, 0.96)
	parchment_sb.set_border_width_all(2)
	parchment_sb.border_width_left = 4
	parchment_sb.set_corner_radius_all(8)
	parchment_sb.content_margin_left = 12
	parchment_sb.content_margin_right = 12
	parchment_sb.content_margin_top = 7
	parchment_sb.content_margin_bottom = 8
	parchment_sb.shadow_color = Color(0.04, 0.02, 0.05, 0.44)
	parchment_sb.shadow_size = 6
	_ambient_bark_bubble.add_theme_stylebox_override("panel", parchment_sb)
	_ambient_bark_layer.add_child(_ambient_bark_bubble)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	_ambient_bark_bubble.add_child(vb)

	_ambient_bark_speaker_lbl = UITheme.make_label("", 12, Color(0.48, 0.14, 0.16, 1.0))
	_ambient_bark_speaker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_ambient_bark_speaker_lbl)

	_ambient_bark_text_lbl = UITheme.make_label("", 13, Color(0.16, 0.11, 0.07, 1.0))
	_ambient_bark_text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_bark_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ambient_bark_text_lbl.custom_minimum_size = Vector2(220.0, 0.0)
	vb.add_child(_ambient_bark_text_lbl)


func _get_current_story_act() -> int:
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	return clampi(int(ch.get("act", 1)), 1, 4)


func _position_ambient_bark_bubble(world_pos: Vector2) -> void:
	if _ambient_bark_bubble == null or not is_instance_valid(_ambient_bark_bubble):
		return
	var vp: Viewport = get_viewport()
	var screen_pos: Vector2 = world_pos
	var vp_w: float = AMBIENT_BARK_VIEWPORT_W
	var vp_h: float = AMBIENT_BARK_VIEWPORT_H
	if vp != null:
		var vrect: Rect2 = vp.get_visible_rect()
		if vrect.size.x >= 320.0 and vrect.size.y >= 240.0:
			vp_w = vrect.size.x
			vp_h = vrect.size.y
		screen_pos = vp.get_canvas_transform() * world_pos

	_ambient_bark_bubble.reset_size()
	var min_sz: Vector2 = _ambient_bark_bubble.get_combined_minimum_size()
	var bw: float = clampf(maxf(min_sz.x, _ambient_bark_bubble.size.x), 200.0, AMBIENT_BARK_MAX_WIDTH + 28.0)
	var bh: float = clampf(maxf(min_sz.y, _ambient_bark_bubble.size.y), 44.0, 140.0)
	_ambient_bark_bubble.size = Vector2(bw, bh)

	var desired_x: float = screen_pos.x - bw * 0.5
	var desired_y: float = screen_pos.y - bh - 46.0
	var margin_x: float = 16.0
	var top_safe_y: float = 74.0
	var bottom_safe_y: float = 46.0
	var max_x: float = maxf(margin_x, vp_w - bw - margin_x)
	var max_y: float = maxf(top_safe_y, vp_h - bh - bottom_safe_y)
	_ambient_bark_bubble.position = Vector2(
		clampf(desired_x, margin_x, max_x),
		clampf(desired_y, top_safe_y, max_y)
	)


func clear_ambient_bark() -> void:
	if _ambient_bark_tween != null and _ambient_bark_tween.is_running():
		_ambient_bark_tween.kill()
	_ambient_bark_tween = null
	_ambient_bark_active_star_id = ""
	_ambient_bark_active_node = null
	if _ambient_bark_bubble != null and is_instance_valid(_ambient_bark_bubble):
		_ambient_bark_bubble.visible = false
		_ambient_bark_bubble.modulate.a = 0.0


func trigger_ambient_bark_for_star(star_id: String, world_pos: Vector2) -> String:
	var act: int = _get_current_story_act()
	var bark_text: String = ""
	var speaker_name: String = ""

	if star_id == "act_herald":
		var heralds: Array = DataRegistry.get_act_herald_barks(act)
		if heralds.is_empty():
			return ""
		bark_text = str(heralds[_ambient_bark_herald_idx % heralds.size()])
		_ambient_bark_herald_idx += 1
		speaker_name = "Fortress Alabaster"
	else:
		bark_text = DataRegistry.get_ambient_bark(star_id, act)
		if bark_text == "":
			return ""
		var sdef: Dictionary = DataRegistry.get_star(star_id)
		speaker_name = str(sdef.get("name", star_id.capitalize()))

	if _ambient_bark_bubble == null or not is_instance_valid(_ambient_bark_bubble):
		_build_ambient_bark_bubble()
	if _ambient_bark_bubble == null or not is_instance_valid(_ambient_bark_bubble):
		return bark_text

	if _ambient_bark_tween != null and _ambient_bark_tween.is_running():
		_ambient_bark_tween.kill()
	_ambient_bark_tween = null

	_ambient_bark_active_star_id = star_id
	_ambient_bark_world_pos = world_pos
	_ambient_bark_global_cd = AMBIENT_BARK_GLOBAL_COOLDOWN_SEC
	_ambient_bark_star_last_time[star_id] = _ambient_bark_clock

	if _ambient_bark_speaker_lbl != null and is_instance_valid(_ambient_bark_speaker_lbl):
		_ambient_bark_speaker_lbl.text = "✦ %s" % speaker_name
	if _ambient_bark_text_lbl != null and is_instance_valid(_ambient_bark_text_lbl):
		var target_w: float = clampf(float(bark_text.length()) * 4.4, 210.0, AMBIENT_BARK_MAX_WIDTH - 24.0)
		_ambient_bark_text_lbl.custom_minimum_size = Vector2(target_w, 0.0)
		_ambient_bark_text_lbl.text = bark_text

	_ambient_bark_bubble.visible = true
	_position_ambient_bark_bubble(world_pos)

	if DisplayServer.get_name() == "headless":
		_ambient_bark_bubble.modulate.a = 1.0
		return bark_text

	_ambient_bark_bubble.modulate.a = 0.0
	_ambient_bark_tween = create_tween()
	_ambient_bark_tween.tween_property(_ambient_bark_bubble, "modulate:a", 1.0, AMBIENT_BARK_FADE_IN_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ambient_bark_tween.tween_interval(AMBIENT_BARK_HOLD_SEC)
	_ambient_bark_tween.tween_property(_ambient_bark_bubble, "modulate:a", 0.0, AMBIENT_BARK_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_ambient_bark_tween.tween_callback(func() -> void:
		if is_instance_valid(_ambient_bark_bubble):
			_ambient_bark_bubble.visible = false
		_ambient_bark_active_star_id = ""
		_ambient_bark_active_node = null
		_ambient_bark_tween = null
	)
	return bark_text


func _update_ambient_barks(delta: float, player_moved: bool) -> void:
	_ambient_bark_clock += delta
	if _ambient_bark_global_cd > 0.0:
		_ambient_bark_global_cd = maxf(0.0, _ambient_bark_global_cd - delta)

	if _ui_locked or _map_transitioning or _has_blocking_overlay_open():
		if _ambient_bark_bubble != null and is_instance_valid(_ambient_bark_bubble) and _ambient_bark_bubble.visible:
			clear_ambient_bark()
		return

	if not is_fortress_map():
		return

	if _ambient_bark_bubble != null and is_instance_valid(_ambient_bark_bubble) and _ambient_bark_bubble.visible:
		if _ambient_bark_active_node != null and is_instance_valid(_ambient_bark_active_node):
			_ambient_bark_world_pos = _ambient_bark_active_node.position
		_position_ambient_bark_bubble(_ambient_bark_world_pos)
		return

	if not player_moved or _ambient_bark_global_cd > 0.0:
		return

	var max_dist: float = AMBIENT_BARK_RADIUS_TILES * float(TILE_SIZE)
	var best_star_id: String = ""
	var best_pos: Vector2 = Vector2.ZERO
	var best_node: Node2D = null
	var best_dist: float = max_dist + 1.0

	for npc in _npcs:
		if not bool(npc.get("is_fortress_star", false)):
			continue
		var sid: String = str(npc.get("fortress_star_id", ""))
		if sid == "" or not GameState.recruited_stars.has(sid):
			continue
		if not DataRegistry.ambient_barks.has(sid):
			continue
		if _ambient_bark_star_last_time.has(sid):
			var elapsed_star: float = _ambient_bark_clock - float(_ambient_bark_star_last_time[sid])
			if elapsed_star < AMBIENT_BARK_STAR_COOLDOWN_SEC:
				continue
		var npos: Vector2 = Vector2(
			float(int(npc.get("x", 0))) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5,
			float(int(npc.get("y", 0))) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5
		)
		var nnode: Node2D = null
		var n_v: Variant = npc.get("node", null)
		if n_v is Node2D and is_instance_valid(n_v):
			nnode = n_v as Node2D
			npos = nnode.position
		var dist: float = _player_pos.distance_to(npos)
		if dist <= max_dist and dist < best_dist:
			best_dist = dist
			best_star_id = sid
			best_pos = npos
			best_node = nnode

	for fac in _facilities:
		var fid: String = str(fac.get("npc_id", ""))
		if fid == "" or not GameState.recruited_stars.has(fid):
			continue
		if not DataRegistry.ambient_barks.has(fid):
			continue
		if _ambient_bark_star_last_time.has(fid):
			var elapsed_fac: float = _ambient_bark_clock - float(_ambient_bark_star_last_time[fid])
			if elapsed_fac < AMBIENT_BARK_STAR_COOLDOWN_SEC:
				continue
		var fpos: Vector2 = Vector2(
			float(int(fac.get("x", 0))) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5,
			float(int(fac.get("y", 0))) * float(TILE_SIZE) + float(TILE_SIZE) * 0.5
		)
		var fnode: Node2D = null
		var f_v: Variant = fac.get("node", null)
		if f_v is Node2D and is_instance_valid(f_v):
			fnode = f_v as Node2D
			fpos = fnode.position
		var dist_f: float = _player_pos.distance_to(fpos)
		if dist_f <= max_dist and dist_f < best_dist:
			best_dist = dist_f
			best_star_id = fid
			best_pos = fpos
			best_node = fnode

	if best_star_id != "":
		_ambient_bark_active_node = best_node
		trigger_ambient_bark_for_star(best_star_id, best_pos)


func _build_medal_toast_banner() -> void:
	_medal_toast_layer = CanvasLayer.new()
	_medal_toast_layer.layer = MEDAL_TOAST_LAYER
	add_child(_medal_toast_layer)

	_medal_toast_anchor = CenterContainer.new()
	_medal_toast_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_medal_toast_anchor.offset_top = 66.0
	_medal_toast_anchor.offset_bottom = 174.0
	_medal_toast_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medal_toast_layer.add_child(_medal_toast_anchor)

	_medal_toast_panel = PanelContainer.new()
	_medal_toast_panel.custom_minimum_size = Vector2(640.0, 76.0)
	_medal_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = UITheme.make_panel_style(
		Color(0.06, 0.05, 0.08, 0.96),
		Color(0.95, 0.78, 0.34, 1.0),
		10,
		3
	)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 11
	sb.content_margin_bottom = 11
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	sb.shadow_size = 8
	_medal_toast_panel.add_theme_stylebox_override("panel", sb)
	_medal_toast_panel.visible = false
	_medal_toast_panel.modulate.a = 0.0
	_medal_toast_anchor.add_child(_medal_toast_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medal_toast_panel.add_child(vb)

	var top_rule: ColorRect = ColorRect.new()
	top_rule.custom_minimum_size = Vector2(0.0, 2.0)
	top_rule.color = Color(0.95, 0.80, 0.38, 0.88)
	top_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_rule)

	_medal_toast_title_lbl = UITheme.make_label("", 17, Color(1.0, 0.90, 0.48, 1.0))
	_medal_toast_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medal_toast_title_lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.02, 0.96))
	_medal_toast_title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_medal_toast_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_medal_toast_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_medal_toast_title_lbl)

	_medal_toast_sub_lbl = UITheme.make_label("", 13, Color(0.94, 0.90, 0.80, 0.96))
	_medal_toast_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medal_toast_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_medal_toast_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_medal_toast_sub_lbl)

	var bot_rule: ColorRect = ColorRect.new()
	bot_rule.custom_minimum_size = Vector2(0.0, 2.0)
	bot_rule.color = Color(0.95, 0.80, 0.38, 0.88)
	bot_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bot_rule)


func _apply_medal_toast_content(ach: Dictionary) -> void:
	if _medal_toast_title_lbl == null or not is_instance_valid(_medal_toast_title_lbl):
		return
	var tier_str: String = str(ach.get("tier", "bronze")).to_upper()
	var title_str: String = str(ach.get("title", str(ach.get("id", ""))))
	var desc_str: String = str(ach.get("description", ""))
	_medal_toast_title_lbl.text = "★ MEDAL EARNED · %s: %s" % [tier_str, title_str]
	if _medal_toast_sub_lbl != null and is_instance_valid(_medal_toast_sub_lbl):
		_medal_toast_sub_lbl.text = desc_str
		_medal_toast_sub_lbl.visible = desc_str != ""


func check_and_show_new_medals() -> Array[String]:
	var newly_unlocked: Array[String] = []
	var achs: Array = DataRegistry.achievements
	for a_v in achs:
		if typeof(a_v) != TYPE_DICTIONARY:
			continue
		var ach: Dictionary = a_v as Dictionary
		var ach_id: String = str(ach.get("id", ""))
		if ach_id == "":
			continue
		var seen_flag: String = "toast_seen_" + ach_id
		if GameState.has_flag(seen_flag):
			continue
		if CastleFacilityUI.is_achievement_unlocked(ach_id):
			GameState.set_flag(seen_flag, true)
			newly_unlocked.append(ach_id)
			_medal_toast_queue.append(ach.duplicate(true))
	if not newly_unlocked.is_empty():
		_drain_medal_toast_queue()
	return newly_unlocked


func _is_medal_toast_suppressed_by_modal() -> bool:
	return _world_map_visible or _controls_modal_visible


func _sync_medal_toast_modal_visibility() -> void:
	var suppressed: bool = _is_medal_toast_suppressed_by_modal()
	if _medal_toast_layer != null and is_instance_valid(_medal_toast_layer):
		_medal_toast_layer.visible = not suppressed
	if not suppressed and not _medal_toast_active and not _medal_toast_queue.is_empty():
		_drain_medal_toast_queue()


func _drain_medal_toast_queue() -> void:
	if _medal_toast_panel == null or not is_instance_valid(_medal_toast_panel):
		_medal_toast_queue.clear()
		_medal_toast_active = false
		return
	if _is_medal_toast_suppressed_by_modal():
		if _medal_toast_layer != null and is_instance_valid(_medal_toast_layer):
			_medal_toast_layer.visible = false
		return
	if _medal_toast_layer != null and is_instance_valid(_medal_toast_layer):
		_medal_toast_layer.visible = true
	if DisplayServer.get_name() == "headless":
		while not _medal_toast_queue.is_empty():
			var head_v: Variant = _medal_toast_queue.pop_front()
			if typeof(head_v) == TYPE_DICTIONARY:
				_apply_medal_toast_content(head_v as Dictionary)
				AudioManager.play_sfx("sfx_star_recruited")
		_medal_toast_panel.visible = true
		_medal_toast_panel.modulate.a = 1.0
		_medal_toast_active = false
		return
	if _medal_toast_active or _medal_toast_queue.is_empty():
		return
	var next_v: Variant = _medal_toast_queue.pop_front()
	if typeof(next_v) != TYPE_DICTIONARY:
		_drain_medal_toast_queue()
		return
	var ach: Dictionary = next_v as Dictionary
	_medal_toast_active = true
	_apply_medal_toast_content(ach)
	AudioManager.play_sfx("sfx_star_recruited")

	if _medal_toast_tween != null and _medal_toast_tween.is_running():
		_medal_toast_tween.kill()
	_medal_toast_panel.visible = true
	_medal_toast_panel.modulate.a = 0.0
	if _medal_toast_anchor != null and is_instance_valid(_medal_toast_anchor):
		_medal_toast_anchor.offset_top = 42.0
		_medal_toast_anchor.offset_bottom = 150.0

	_medal_toast_tween = create_tween()
	_medal_toast_tween.set_parallel(true)
	_medal_toast_tween.tween_property(_medal_toast_panel, "modulate:a", 1.0, MEDAL_TOAST_SLIDE_IN_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _medal_toast_anchor != null and is_instance_valid(_medal_toast_anchor):
		_medal_toast_tween.tween_property(_medal_toast_anchor, "offset_top", 66.0, MEDAL_TOAST_SLIDE_IN_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_medal_toast_tween.tween_property(_medal_toast_anchor, "offset_bottom", 174.0, MEDAL_TOAST_SLIDE_IN_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_medal_toast_tween.set_parallel(false)
	_medal_toast_tween.tween_interval(MEDAL_TOAST_HOLD_SEC)
	_medal_toast_tween.set_parallel(true)
	_medal_toast_tween.tween_property(_medal_toast_panel, "modulate:a", 0.0, MEDAL_TOAST_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if _medal_toast_anchor != null and is_instance_valid(_medal_toast_anchor):
		_medal_toast_tween.tween_property(_medal_toast_anchor, "offset_top", 48.0, MEDAL_TOAST_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_medal_toast_tween.tween_property(_medal_toast_anchor, "offset_bottom", 156.0, MEDAL_TOAST_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_medal_toast_tween.set_parallel(false)
	_medal_toast_tween.tween_callback(func() -> void:
		if is_instance_valid(_medal_toast_panel):
			_medal_toast_panel.visible = false
		_medal_toast_active = false
		if not _medal_toast_queue.is_empty():
			_drain_medal_toast_queue()
	)


func _build_world_map_overlay() -> void:
	_world_map_layer = CanvasLayer.new()
	_world_map_layer.layer = 42
	_world_map_layer.visible = false
	add_child(_world_map_layer)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.05, 0.88)
	_world_map_layer.add_child(bg)

	var frame: PanelContainer = PanelContainer.new()
	var frame_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.09, 0.07, 0.09, 0.97), UITheme.BORDER_GOLD, 10, 3)
	frame_sb.content_margin_left = 18
	frame_sb.content_margin_right = 18
	frame_sb.content_margin_top = 14
	frame_sb.content_margin_bottom = 14
	frame.add_theme_stylebox_override("panel", frame_sb)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 28
	frame.offset_right = -28
	frame.offset_top = 24
	frame.offset_bottom = -24
	_world_map_layer.add_child(frame)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	frame.add_child(root_vb)

	# Header Row
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_vb.add_child(hdr)

	var hdr_left: VBoxContainer = VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.add_theme_constant_override("separation", 2)
	hdr.add_child(hdr_left)
	hdr_left.add_child(UITheme.make_label("THE SILVER-WEIR BASIN — ILLUSTRATED WORLD MAP", 22, UITheme.TEXT_GOLD))
	hdr_left.add_child(UITheme.make_label("● Current Location   •   ★ Chapter Objective   •   ✦ Fast Travel Ready   •   ○ Undiscovered   •   Arrows/Click to Select", 12, UITheme.TEXT_MUTED))

	var close_btn: Button = Button.new()
	close_btn.text = "Close Map [M / Esc]"
	UITheme.style_button(close_btn, UITheme.BORDER_CRIMSON)
	close_btn.pressed.connect(_close_world_map)
	hdr.add_child(close_btn)

	# Main Content: Illustrated Map Canvas + Parchment Inspector Sidebar
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(body_hb)

	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_stretch_ratio = 2.7
	var map_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.05, 0.04, 0.06, 1.0), UITheme.BORDER_GOLD, 6, 2)
	map_sb.content_margin_left = 4
	map_sb.content_margin_right = 4
	map_sb.content_margin_top = 4
	map_sb.content_margin_bottom = 4
	map_frame.add_theme_stylebox_override("panel", map_sb)
	body_hb.add_child(map_frame)

	var aspect_box: AspectRatioContainer = AspectRatioContainer.new()
	aspect_box.ratio = 1000.0 / 700.0
	aspect_box.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aspect_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(aspect_box)

	var map_canvas: Control = Control.new()
	map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aspect_box.add_child(map_canvas)

	var map_img: TextureRect = TextureRect.new()
	map_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_img.stretch_mode = TextureRect.STRETCH_SCALE
	map_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var wm_tex: Texture2D = DataRegistry.get_cg_texture("cg_world_map")
	if wm_tex == null and ResourceLoader.exists("res://assets/art/cgs/cg_world_map.png"):
		wm_tex = load("res://assets/art/cgs/cg_world_map.png") as Texture2D
	map_img.texture = wm_tex
	map_canvas.add_child(map_img)

	_world_map_pin_layer = Control.new()
	_world_map_pin_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_map_pin_layer.resized.connect(_layout_world_map_pins)
	map_canvas.add_child(_world_map_pin_layer)

	# Inspector Sidebar
	var side: PanelContainer = PanelContainer.new()
	side.custom_minimum_size = Vector2(368, 0)
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.11, 0.08, 0.10, 0.96), UITheme.BORDER_GOLD, 6, 2)
	side_sb.content_margin_left = 14
	side_sb.content_margin_right = 14
	side_sb.content_margin_top = 12
	side_sb.content_margin_bottom = 12
	side.add_theme_stylebox_override("panel", side_sb)
	body_hb.add_child(side)

	var svb: VBoxContainer = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	side.add_child(svb)

	_world_map_info_title = UITheme.make_label("Select a Location", 20, UITheme.TEXT_GOLD)
	_world_map_info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	svb.add_child(_world_map_info_title)

	_world_map_info_region = UITheme.make_label("", 12, Color(0.68, 0.88, 0.98, 1.0))
	_world_map_info_region.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	svb.add_child(_world_map_info_region)

	var side_scroll: ScrollContainer = ScrollContainer.new()
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	svb.add_child(side_scroll)

	var side_content: VBoxContainer = VBoxContainer.new()
	side_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_content.add_theme_constant_override("separation", 8)
	side_scroll.add_child(side_content)

	_world_map_info_desc = UITheme.make_label("", 13, UITheme.TEXT_CREAM)
	_world_map_info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_content.add_child(_world_map_info_desc)

	_world_map_info_intel = UITheme.make_label("", 12, UITheme.TEXT_GOLD)
	_world_map_info_intel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_content.add_child(_world_map_info_intel)

	# Clara Meridian's Live Regional Intelligence Card
	_world_map_atlas_card = PanelContainer.new()
	_world_map_atlas_card.name = "WorldMapRegionalAtlasCard"
	var atlas_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.07, 0.12, 0.95), UITheme.BORDER_GOLD, 6, 1)
	atlas_sb.content_margin_left = 10
	atlas_sb.content_margin_right = 10
	atlas_sb.content_margin_top = 8
	atlas_sb.content_margin_bottom = 8
	_world_map_atlas_card.add_theme_stylebox_override("panel", atlas_sb)
	side_content.add_child(_world_map_atlas_card)

	var atlas_vb: VBoxContainer = VBoxContainer.new()
	atlas_vb.add_theme_constant_override("separation", 5)
	_world_map_atlas_card.add_child(atlas_vb)

	var atlas_hdr: HBoxContainer = HBoxContainer.new()
	atlas_hdr.add_theme_constant_override("separation", 8)
	atlas_vb.add_child(atlas_hdr)

	var clara_frame: PanelContainer = PanelContainer.new()
	clara_frame.custom_minimum_size = Vector2(44, 44)
	clara_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.98), UITheme.BORDER_GOLD, 4, 1))
	var clara_pt: TextureRect = TextureRect.new()
	clara_pt.custom_minimum_size = Vector2(38, 38)
	clara_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clara_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clara_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clara_pt.texture = DataRegistry.get_portrait_texture("clara_chart")
	clara_frame.add_child(clara_pt)
	atlas_hdr.add_child(clara_frame)

	var atlas_hdr_vb: VBoxContainer = VBoxContainer.new()
	atlas_hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atlas_hdr_vb.add_theme_constant_override("separation", 1)
	atlas_hdr.add_child(atlas_hdr_vb)
	atlas_hdr_vb.add_child(UITheme.make_label("◈ CLARA MERIDIAN'S REGIONAL INTEL", 10, Color(0.68, 0.88, 0.98, 1.0)))
	_world_map_atlas_region = UITheme.make_label("", 14, UITheme.TEXT_GOLD)
	_world_map_atlas_region.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	atlas_hdr_vb.add_child(_world_map_atlas_region)

	_world_map_atlas_faction = UITheme.make_label("", 11, UITheme.TEXT_CREAM)
	_world_map_atlas_faction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	atlas_vb.add_child(_world_map_atlas_faction)

	_world_map_atlas_trade = UITheme.make_label("", 11, Color(0.96, 0.86, 0.56, 1.0))
	_world_map_atlas_trade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	atlas_vb.add_child(_world_map_atlas_trade)

	var prog_box: PanelContainer = PanelContainer.new()
	var prog_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.05, 0.06, 0.10, 0.92), Color(0.42, 0.58, 0.72, 0.82), 5, 1)
	prog_sb.content_margin_left = 8
	prog_sb.content_margin_right = 8
	prog_sb.content_margin_top = 5
	prog_sb.content_margin_bottom = 5
	prog_box.add_theme_stylebox_override("panel", prog_sb)
	atlas_vb.add_child(prog_box)

	_world_map_atlas_progress = UITheme.make_label("", 12, Color(0.76, 0.95, 0.82, 1.0))
	_world_map_atlas_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prog_box.add_child(_world_map_atlas_progress)

	_world_map_atlas_note = RichTextLabel.new()
	_world_map_atlas_note.bbcode_enabled = true
	_world_map_atlas_note.fit_content = true
	_world_map_atlas_note.scroll_active = false
	_world_map_atlas_note.add_theme_font_size_override("normal_font_size", 11)
	_world_map_atlas_note.add_theme_font_size_override("italics_font_size", 11)
	_world_map_atlas_note.add_theme_color_override("default_color", UITheme.TEXT_MUTED)
	atlas_vb.add_child(_world_map_atlas_note)

	_world_map_travel_btn = Button.new()
	_world_map_travel_btn.text = "✦ Fast Travel"
	UITheme.style_button(_world_map_travel_btn, UITheme.BORDER_GOLD)
	_world_map_travel_btn.pressed.connect(_on_world_map_travel_pressed)
	svb.add_child(_world_map_travel_btn)

	_world_map_overworld_btn = Button.new()
	_world_map_overworld_btn.text = "Return to Silver-Weir Overworld"
	UITheme.style_button(_world_map_overworld_btn)
	_world_map_overworld_btn.pressed.connect(func() -> void:
		_close_world_map()
		AudioManager.play_sfx("sfx_door_open")
		_transition_to_map("world_overworld", "default")
	)
	svb.add_child(_world_map_overworld_btn)


func _toggle_world_map() -> void:
	if _world_map_visible:
		_close_world_map()
	else:
		_open_world_map()


func _open_world_map() -> void:
	if _world_map_layer == null:
		return
	clear_ambient_bark()
	_hide_interact_pill()
	AudioManager.play_sfx("sfx_menu_open")
	_world_map_visible = true
	_ui_locked = true
	_sync_medal_toast_modal_visibility()
	_world_map_layer.visible = true
	_populate_world_map_pins()


func _close_world_map() -> void:
	if not _world_map_visible:
		return
	AudioManager.play_sfx("sfx_cancel")
	_world_map_visible = false
	_ui_locked = false
	if _world_map_layer != null:
		_world_map_layer.visible = false
	_sync_medal_toast_modal_visibility()


func _world_map_effective_current_id() -> String:
	if map_id in FORTRESS_WINGS:
		return "fortress_courtyard"
	return map_id


func _can_fast_travel_to(target_id: String) -> bool:
	if target_id == "" or target_id == map_id:
		return false
	if target_id == "world_overworld":
		return true
	if GameState.discovered_maps.has(target_id):
		return true
	if target_id == "fortress_courtyard" and (GameState.castle_tier >= 1 or GameState.has_flag("flag_fortress_claimed") or GameState.has_flag("flag_fortress_alabaster_claimed")):
		return true
	if map_id == "world_overworld":
		var ow_meta: Dictionary = DataRegistry.maps.get("world_overworld", {})
		var conns: Array = ow_meta.get("connections", [])
		for c_v in conns:
			if typeof(c_v) != TYPE_DICTIONARY:
				continue
			var c: Dictionary = c_v
			if str(c.get("target_map", "")) == target_id:
				var uflag_v: Variant = c.get("unlock_flag", null)
				if uflag_v == null or str(uflag_v) == "" or GameState.has_flag(str(uflag_v)):
					return true
	return false


func _make_world_map_pin_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = UITheme.make_panel_style(bg_color, border_color, 5, 2)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


func _populate_world_map_pins() -> void:
	for child in _world_map_pin_layer.get_children():
		child.queue_free()
	_world_map_pin_buttons.clear()
	_world_map_pin_ids.clear()
	_world_map_pin_meta.clear()

	var eff_cur: String = _world_map_effective_current_id()
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var obj_map: String = str(ch.get("primary_map", ch.get("location_map", "")))
	if obj_map in FORTRESS_WINGS:
		obj_map = "fortress_courtyard"

	var pin_set: Dictionary = {}
	for pid in WORLD_MAP_PINS:
		if DataRegistry.maps.has(pid):
			pin_set[pid] = true
			_world_map_pin_ids.append(pid)
	if eff_cur != "" and eff_cur != "world_overworld" and DataRegistry.maps.has(eff_cur) and not pin_set.has(eff_cur):
		pin_set[eff_cur] = true
		_world_map_pin_ids.append(eff_cur)
	if obj_map != "" and obj_map != "world_overworld" and DataRegistry.maps.has(obj_map) and not pin_set.has(obj_map):
		pin_set[obj_map] = true
		_world_map_pin_ids.append(obj_map)

	var vp_w: float = get_viewport_rect().size.x
	var compact_mode: bool = vp_w <= 1366.0
	var pin_font_size: int = 10 if compact_mode else 11

	for pid in _world_map_pin_ids:
		var m: Dictionary = DataRegistry.maps.get(pid, {})
		var wp_v: Variant = m.get("world_pos", [500, 350])
		var wp: Array = wp_v if typeof(wp_v) == TYPE_ARRAY else [500, 350]
		var nx: float = clampf(float(wp[0]) / 1000.0, 0.05, 0.95)
		var ny: float = clampf(float(wp[1]) / 700.0, 0.06, 0.94)

		var is_cur: bool = (pid == eff_cur)
		var is_obj: bool = (pid == obj_map)
		var discovered: bool = GameState.discovered_maps.has(pid) or _can_fast_travel_to(pid) or is_cur

		var glyph: String = "○"
		if is_cur and is_obj:
			glyph = "●★"
		elif is_cur:
			glyph = "●"
		elif is_obj:
			glyph = "★"
		elif discovered:
			glyph = "✦"

		var full_nm: String = str(m.get("name", pid)).replace("Fortress Alabaster — Courtyard", "Fortress Alabaster")
		var short_nm: String = str(WORLD_MAP_SHORT_LABELS.get(pid, full_nm))
		var disp_nm: String = short_nm if compact_mode else full_nm
		var btn: Button = Button.new()
		btn.text = "%s %s" % [glyph, disp_nm]
		btn.custom_minimum_size = Vector2(0.0, 24.0)
		btn.anchor_left = nx
		btn.anchor_right = nx
		btn.anchor_top = ny
		btn.anchor_bottom = ny
		btn.offset_left = -56
		btn.offset_right = 56
		btn.offset_top = -12
		btn.offset_bottom = 12
		btn.add_theme_font_size_override("font_size", pin_font_size)
		var border_c: Color = Color(0.45, 0.96, 1.0, 1.0) if is_cur else (UITheme.BORDER_CRIMSON if is_obj else (UITheme.BORDER_GOLD if discovered else Color(0.42, 0.42, 0.50, 0.85)))
		var bg_c: Color = Color(0.14, 0.24, 0.30, 0.94) if is_cur else (Color(0.28, 0.10, 0.12, 0.94) if is_obj else (Color(0.14, 0.11, 0.09, 0.92) if discovered else Color(0.10, 0.10, 0.14, 0.82)))
		btn.add_theme_stylebox_override("normal", _make_world_map_pin_style(bg_c, border_c))
		btn.add_theme_stylebox_override("hover", _make_world_map_pin_style(Color(0.24, 0.19, 0.14, 0.98), UITheme.BORDER_GOLD))
		btn.add_theme_stylebox_override("focus", _make_world_map_pin_style(Color(0.26, 0.20, 0.14, 0.98), Color(1.0, 0.92, 0.48, 1.0)))
		btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.84, 1.0) if discovered or is_obj else UITheme.TEXT_MUTED)
		var cap_pid: String = pid
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_select_world_map_pin(cap_pid)
		)
		btn.mouse_entered.connect(func() -> void:
			_update_world_map_inspector(cap_pid, false)
		)
		btn.mouse_exited.connect(func() -> void:
			if _world_map_selected_id != "" and _world_map_selected_id != cap_pid:
				_update_world_map_inspector(_world_map_selected_id, false)
		)
		_world_map_pin_layer.add_child(btn)
		_world_map_pin_buttons[pid] = btn
		_world_map_pin_meta[pid] = {
			"nx": nx,
			"ny": ny,
			"glyph": glyph,
			"full_nm": full_nm,
			"short_nm": short_nm,
		}

	_layout_world_map_pins()
	call_deferred("_layout_world_map_pins")

	var initial_pick: String = eff_cur if _world_map_pin_buttons.has(eff_cur) else (obj_map if _world_map_pin_buttons.has(obj_map) else (_world_map_pin_ids[0] if not _world_map_pin_ids.is_empty() else ""))
	if initial_pick != "":
		_select_world_map_pin(initial_pick)
	if _world_map_overworld_btn != null:
		_world_map_overworld_btn.visible = map_id != "world_overworld"


func _layout_world_map_pins() -> void:
	if not _world_map_visible or _world_map_pin_layer == null or not is_instance_valid(_world_map_pin_layer):
		return
	if _world_map_pin_ids.is_empty():
		return

	var vp_sz: Vector2 = get_viewport_rect().size
	var compact_mode: bool = vp_sz.x <= 1366.0
	var pin_font_size: int = 10 if compact_mode else 11
	var layer_sz: Vector2 = _world_map_pin_layer.size
	if layer_sz.x < 100.0 or layer_sz.y < 100.0:
		var avail_w: float = maxf(320.0, vp_sz.x - 56.0 - 36.0 - 368.0 - 14.0 - 8.0)
		var avail_h: float = maxf(240.0, vp_sz.y - 48.0 - 28.0 - 64.0 - 8.0)
		var aspect: float = 1000.0 / 700.0
		if avail_w / avail_h > aspect:
			layer_sz = Vector2(avail_h * aspect, avail_h)
		else:
			layer_sz = Vector2(avail_w, avail_w / aspect)

	var margin: float = 4.0
	var gap_x: float = 4.0
	var gap_y: float = 4.0
	var items: Array[Dictionary] = []

	for pid in _world_map_pin_ids:
		var btn_v: Variant = _world_map_pin_buttons.get(pid, null)
		if not (btn_v is Button):
			continue
		var btn: Button = btn_v as Button
		if not is_instance_valid(btn) or btn.is_queued_for_deletion():
			continue
		var meta_v: Variant = _world_map_pin_meta.get(pid, {})
		if typeof(meta_v) != TYPE_DICTIONARY:
			continue
		var meta: Dictionary = meta_v as Dictionary
		var glyph: String = str(meta.get("glyph", "○"))
		var disp_nm: String = str(meta.get("short_nm", pid)) if compact_mode else str(meta.get("full_nm", pid))
		btn.text = "%s %s" % [glyph, disp_nm]
		btn.add_theme_font_size_override("font_size", pin_font_size)

		var msz: Vector2 = btn.get_combined_minimum_size()
		var bw: float = ceilf(maxf(msz.x, 48.0))
		var bh: float = ceilf(maxf(msz.y, 24.0))
		var nx: float = float(meta.get("nx", 0.5))
		var ny: float = float(meta.get("ny", 0.5))
		var min_cx: float = bw * 0.5 + margin
		var max_cx: float = maxf(min_cx, layer_sz.x - bw * 0.5 - margin)
		var min_cy: float = bh * 0.5 + margin
		var max_cy: float = maxf(min_cy, layer_sz.y - bh * 0.5 - margin)
		items.append({
			"btn": btn,
			"cx": clampf(nx * layer_sz.x, min_cx, max_cx),
			"cy": clampf(ny * layer_sz.y, min_cy, max_cy),
			"w": bw,
			"h": bh,
			"min_x": min_cx,
			"max_x": max_cx,
			"min_y": min_cy,
			"max_y": max_cy,
		})

	# Deterministic bounding-box repulsion pass so zero pin buttons overlap at 1280x720 or 1920x1080
	var count: int = items.size()
	for _iter in range(24):
		var moved: bool = false
		for i in range(count):
			var a: Dictionary = items[i]
			for j in range(i + 1, count):
				var b: Dictionary = items[j]
				var dx: float = float(b["cx"]) - float(a["cx"])
				var dy: float = float(b["cy"]) - float(a["cy"])
				var min_sep_x: float = (float(a["w"]) + float(b["w"])) * 0.5 + gap_x
				var min_sep_y: float = (float(a["h"]) + float(b["h"])) * 0.5 + gap_y
				var ov_x: float = min_sep_x - absf(dx)
				var ov_y: float = min_sep_y - absf(dy)
				if ov_x > 0.0 and ov_y > 0.0:
					moved = true
					if ov_y <= ov_x:
						var sgn_y: float = 1.0 if dy >= 0.0 else -1.0
						var need_y: float = ov_y + 1.0
						var old_ay: float = float(a["cy"])
						var old_by: float = float(b["cy"])
						var new_ay: float = clampf(old_ay - sgn_y * need_y * 0.5, float(a["min_y"]), float(a["max_y"]))
						var new_by: float = clampf(old_by + sgn_y * need_y * 0.5, float(b["min_y"]), float(b["max_y"]))
						var rem_y: float = need_y - (absf(new_ay - old_ay) + absf(new_by - old_by))
						if rem_y > 0.01:
							new_ay = clampf(new_ay - sgn_y * rem_y, float(a["min_y"]), float(a["max_y"]))
							new_by = clampf(new_by + sgn_y * rem_y, float(b["min_y"]), float(b["max_y"]))
						a["cy"] = new_ay
						b["cy"] = new_by
					else:
						var sgn_x: float = 1.0 if dx >= 0.0 else -1.0
						var need_x: float = ov_x + 1.0
						var old_ax: float = float(a["cx"])
						var old_bx: float = float(b["cx"])
						var new_ax: float = clampf(old_ax - sgn_x * need_x * 0.5, float(a["min_x"]), float(a["max_x"]))
						var new_bx: float = clampf(old_bx + sgn_x * need_x * 0.5, float(b["min_x"]), float(b["max_x"]))
						var rem_x: float = need_x - (absf(new_ax - old_ax) + absf(new_bx - old_bx))
						if rem_x > 0.01:
							new_ax = clampf(new_ax - sgn_x * rem_x, float(a["min_x"]), float(a["max_x"]))
							new_bx = clampf(new_bx + sgn_x * rem_x, float(b["min_x"]), float(b["max_x"]))
						a["cx"] = new_ax
						b["cx"] = new_bx
		if not moved:
			break

	for item in items:
		var btn: Button = item["btn"] as Button
		var bw: float = float(item["w"])
		var bh: float = float(item["h"])
		var left_px: float = roundf(float(item["cx"]) - bw * 0.5)
		var top_px: float = roundf(float(item["cy"]) - bh * 0.5)
		btn.anchor_left = 0.0
		btn.anchor_right = 0.0
		btn.anchor_top = 0.0
		btn.anchor_bottom = 0.0
		btn.offset_left = left_px
		btn.offset_top = top_px
		btn.offset_right = left_px + bw
		btn.offset_bottom = top_px + bh


func _cycle_world_map_pin(step: int) -> void:
	if _world_map_pin_ids.is_empty():
		return
	var idx: int = _world_map_pin_ids.find(_world_map_selected_id)
	if idx < 0:
		idx = 0
	else:
		idx = (idx + step + _world_map_pin_ids.size()) % _world_map_pin_ids.size()
	AudioManager.play_sfx("sfx_cursor")
	_select_world_map_pin(_world_map_pin_ids[idx])


func get_world_map_region_progress(target_map_id: String) -> Dictionary:
	var dossier: Dictionary = DataRegistry.get_region_dossier_for_map(target_map_id)
	var map_set: Dictionary = {}
	var mids_v: Variant = dossier.get("map_ids", [])
	if typeof(mids_v) == TYPE_ARRAY:
		for mid_v in (mids_v as Array):
			map_set[str(mid_v)] = true
	if map_set.is_empty() and target_map_id != "":
		map_set[target_map_id] = true

	var stars_recruited: int = 0
	var stars_total: int = 0
	for sid_v in DataRegistry.star_recruitment.keys():
		var sid: String = str(sid_v)
		var node_v: Variant = DataRegistry.star_recruitment.get(sid, {})
		if typeof(node_v) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_v as Dictionary
		var nmap: String = str(node.get("map_id", ""))
		if map_set.has(nmap):
			stars_total += 1
			if GameState.recruited_stars.has(sid):
				stars_recruited += 1

	var quests_cleared: int = 0
	var quests_total: int = 0
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_v as Dictionary
		var qid: String = str(q.get("id", ""))
		if qid == "":
			continue
		var q_map: String = str(q.get("giver_map", ""))
		var stages_v: Variant = q.get("stages", [])
		if typeof(stages_v) == TYPE_ARRAY and not (stages_v as Array).is_empty():
			var st0_v: Variant = (stages_v as Array)[0]
			if typeof(st0_v) == TYPE_DICTIONARY:
				var s0_map: String = str((st0_v as Dictionary).get("map_id", ""))
				if s0_map != "":
					q_map = s0_map
		if map_set.has(q_map):
			quests_total += 1
			if SideQuestEngine.get_quest_status(qid) == "completed":
				quests_cleared += 1

	var puzzles_solved: int = 0
	var puzzles_total: int = 0
	for mid_k_v in map_set.keys():
		var mid_k: String = str(mid_k_v)
		var bp_v: Variant = DataRegistry.map_blueprints.get(mid_k, {})
		if typeof(bp_v) != TYPE_DICTIONARY:
			continue
		var bp: Dictionary = bp_v as Dictionary
		var pzs_v: Variant = bp.get("puzzles", [])
		if typeof(pzs_v) != TYPE_ARRAY:
			continue
		for pz_v in (pzs_v as Array):
			if typeof(pz_v) != TYPE_DICTIONARY:
				continue
			var pz: Dictionary = pz_v as Dictionary
			var pz_id: String = str(pz.get("id", "puzzle_" + mid_k))
			var pz_flag: String = str(pz.get("flag", "flag_" + pz_id + "_solved"))
			puzzles_total += 1
			if GameState.has_flag(pz_flag):
				puzzles_solved += 1

	return {
		"dossier": dossier,
		"stars_recruited": stars_recruited,
		"stars_total": stars_total,
		"quests_cleared": quests_cleared,
		"quests_total": quests_total,
		"puzzles_solved": puzzles_solved,
		"puzzles_total": puzzles_total,
	}


func _update_world_map_inspector(target_id: String, update_travel_target: bool = true) -> void:
	var m_v: Variant = DataRegistry.maps.get(target_id, {})
	var m: Dictionary = m_v as Dictionary if typeof(m_v) == TYPE_DICTIONARY else {}
	var eff_cur: String = _world_map_effective_current_id()
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var obj_map: String = str(ch.get("primary_map", ch.get("location_map", "")))
	if obj_map in FORTRESS_WINGS:
		obj_map = "fortress_courtyard"

	var mname: String = str(m.get("name", target_id))
	var region: String = str(m.get("region", "Silver-Weir Basin"))
	var rec_lv: int = int(m.get("recommended_level", 1))
	var mtype: String = str(m.get("map_type", "region")).capitalize()
	var desc: String = str(m.get("description", "A landmark across Orenthia and Vaelor."))

	_world_map_info_title.text = mname
	var status_bits: Array[String] = [region, mtype, "Rec. Lv.%d" % rec_lv]
	if target_id == eff_cur:
		status_bits.append("● YOU ARE HERE")
	if target_id == obj_map:
		status_bits.append("★ STORY OBJECTIVE")
	_world_map_info_region.text = "  •  ".join(status_bits)
	_world_map_info_desc.text = desc

	var intel_lines: Array[String] = []
	if target_id == obj_map:
		intel_lines.append("★ Chapter Objective: %s" % str(ch.get("objective", "")))
	var rec_stars_here: Array[Dictionary] = QuestGraphEngine.get_recruitable_stars_on_map(target_id)
	if not rec_stars_here.is_empty():
		intel_lines.append("★ Unrecruited Stars Here: %d" % rec_stars_here.size())
	var sq_here: Array[Dictionary] = SideQuestEngine.get_active_stages_on_map(target_id)
	if not sq_here.is_empty():
		intel_lines.append("! Active Side Quests Here: %d" % sq_here.size())
	_world_map_info_intel.text = "\n".join(intel_lines)
	_world_map_info_intel.visible = not intel_lines.is_empty()

	# Populate Clara Meridian's Live Regional Intelligence Card
	var reg_prog: Dictionary = get_world_map_region_progress(target_id)
	var dossier_v: Variant = reg_prog.get("dossier", {})
	var dossier: Dictionary = dossier_v as Dictionary if typeof(dossier_v) == TYPE_DICTIONARY else {}
	if _world_map_atlas_card != null:
		if dossier.is_empty():
			_world_map_atlas_card.visible = false
		else:
			_world_map_atlas_card.visible = true
			var d_name: String = str(dossier.get("name", region))
			var d_faction: String = str(dossier.get("faction_control", ""))
			var d_trade: String = str(dossier.get("trade_specialty", ""))
			var d_summary: String = str(dossier.get("strategic_summary", ""))
			var d_note: String = str(dossier.get("traveler_note", ""))
			_world_map_atlas_region.text = d_name
			_world_map_atlas_faction.text = "⚑ Control: %s" % d_faction
			_world_map_atlas_trade.text = "⚖ Trade: %s" % d_trade
			var sr: int = int(reg_prog.get("stars_recruited", 0))
			var st: int = int(reg_prog.get("stars_total", 0))
			var qc: int = int(reg_prog.get("quests_cleared", 0))
			var qt: int = int(reg_prog.get("quests_total", 0))
			var ps: int = int(reg_prog.get("puzzles_solved", 0))
			var pt: int = int(reg_prog.get("puzzles_total", 0))
			_world_map_atlas_progress.text = "★ Stars in Region: %d / %d Recruited\n! Side Quests: %d / %d Cleared\n◆ Dungeon Puzzles: %d / %d Solved" % [
				sr, st, qc, qt, ps, pt
			]
			var note_bb: String = d_note if d_note != "" else d_summary
			if d_summary != "" and d_note != "":
				note_bb = "%s\n%s" % [d_summary, d_note]
			_world_map_atlas_note.text = note_bb

	if update_travel_target:
		var can_travel: bool = _can_fast_travel_to(target_id)
		if target_id == eff_cur:
			_world_map_travel_btn.text = "● Currently At This Location"
			_world_map_travel_btn.disabled = true
		elif can_travel:
			_world_map_travel_btn.text = "✦ Fast Travel to %s" % mname.replace("Fortress Alabaster — Courtyard", "Fortress Alabaster")
			_world_map_travel_btn.disabled = false
		else:
			_world_map_travel_btn.text = "◆ Undiscovered (Visit on Foot or via Overworld)"
			_world_map_travel_btn.disabled = true


func _select_world_map_pin(target_id: String) -> void:
	_world_map_selected_id = target_id
	_update_world_map_inspector(target_id, true)
	if _world_map_pin_buttons.has(target_id):
		var pbtn: Button = _world_map_pin_buttons[target_id] as Button
		if is_instance_valid(pbtn):
			pbtn.grab_focus()


func _on_world_map_travel_pressed() -> void:
	if _world_map_selected_id == "" or not _can_fast_travel_to(_world_map_selected_id):
		return
	var dest: String = _world_map_selected_id
	_close_world_map()
	AudioManager.play_sfx("sfx_door_open")
	_transition_to_map(dest, "default")


# =============================================================================
# INTERACTIVE DUNGEON RUNE SWITCHES, SECRET TREASURE VAULTS & LORE PLAQUES
# =============================================================================

func _resolve_reward_display_name(reward_id: String) -> String:
	if DataRegistry.items.has(reward_id):
		var it: Dictionary = DataRegistry.items[reward_id]
		return str(it.get("name", reward_id))
	if DataRegistry.runes.has(reward_id):
		var rn: Dictionary = DataRegistry.runes[reward_id]
		return str(rn.get("name", reward_id))
	return reward_id


func _spawn_dungeon_puzzles(occupied_tiles: Dictionary) -> void:
	var puzzles_v: Variant = blueprint.get("puzzles", [])
	if typeof(puzzles_v) != TYPE_ARRAY:
		return
	var is_headless: bool = DisplayServer.get_name() == "headless"
	var p_arr: Array = puzzles_v as Array
	for pz_v in p_arr:
		if typeof(pz_v) != TYPE_DICTIONARY:
			continue
		var pz_raw: Dictionary = (pz_v as Dictionary).duplicate(true)
		var pz_id: String = str(pz_raw.get("id", "puzzle_" + map_id))
		var pz_title: String = str(pz_raw.get("title", "Ancient Rune Seal"))
		var pz_flag: String = str(pz_raw.get("flag", "flag_" + pz_id + "_solved"))
		var already_solved: bool = GameState.has_flag(pz_flag)

		var puzzle_state: Dictionary = {
			"id": pz_id,
			"title": pz_title,
			"flag": pz_flag,
			"solved": already_solved,
			"switches": [],
			"reward_chest": pz_raw.get("reward_chest", {}),
			"chest_spawned": false,
		}

		var raw_switches_v: Variant = pz_raw.get("switches", [])
		var sw_list: Array = []
		if typeof(raw_switches_v) == TYPE_ARRAY:
			var raw_switches: Array = raw_switches_v as Array
			for idx in range(raw_switches.size()):
				var sw_v: Variant = raw_switches[idx]
				if typeof(sw_v) != TYPE_DICTIONARY:
					continue
				var sw_raw: Dictionary = sw_v as Dictionary
				var sx: int = int(sw_raw.get("x", 0))
				var sy: int = int(sw_raw.get("y", 0))
				var slabel: String = str(sw_raw.get("label", "Rune Switch %d" % (idx + 1)))
				var sw_flag: String = "sw_%s_%d" % [pz_id, idx]
				var is_lit: bool = already_solved or GameState.has_flag(sw_flag)
				occupied_tiles[Vector2i(sx, sy)] = true

				var sw_node: Node2D = Node2D.new()
				sw_node.position = Vector2(float(sx * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(sy * TILE_SIZE) + float(TILE_SIZE) * 0.5)
				sw_node.z_index = 1

				var vis: RuneSwitchVisual = RuneSwitchVisual.new()
				vis.activated = is_lit
				vis.phase = float(idx) * 1.35
				vis.animate = not is_headless
				sw_node.add_child(vis)

				var lbl_col: Color = UITheme.TEXT_GOLD if is_lit else Color(0.45, 0.96, 1.0, 1.0)
				var lbl: Label = UITheme.make_label(("✦ " if is_lit else "◈ ") + slabel, 11, lbl_col)
				_style_world_label(lbl)
				lbl.position = Vector2(-52, -34)
				sw_node.add_child(lbl)

				_tile_layer.add_child(sw_node)

				var sw_entry: Dictionary = {
					"puzzle": puzzle_state,
					"index": idx,
					"x": sx,
					"y": sy,
					"label": slabel,
					"sw_flag": sw_flag,
					"activated": is_lit,
					"node": sw_node,
					"visual": vis,
					"lbl": lbl,
				}
				sw_list.append(sw_entry)
				_puzzle_switches.append(sw_entry)

		puzzle_state["switches"] = sw_list

		var rc_v: Variant = puzzle_state.get("reward_chest", {})
		if typeof(rc_v) == TYPE_DICTIONARY:
			var rc_d: Dictionary = rc_v as Dictionary
			if rc_d.has("x") and rc_d.has("y"):
				occupied_tiles[Vector2i(int(rc_d["x"]), int(rc_d["y"]))] = true

		_puzzles.append(puzzle_state)

		if already_solved:
			_spawn_secret_vault_chest(puzzle_state)


func _spawn_secret_vault_chest(puzzle: Dictionary) -> void:
	if bool(puzzle.get("chest_spawned", false)):
		return
	var rc_v: Variant = puzzle.get("reward_chest", {})
	if typeof(rc_v) != TYPE_DICTIONARY:
		return
	var rc: Dictionary = rc_v as Dictionary
	if rc.is_empty():
		return
	var pz_id: String = str(puzzle.get("id", "puzzle"))
	var uid: String = "%s:vault_%s" % [map_id, pz_id]
	if GameState.opened_chests.has(uid):
		puzzle["chest_spawned"] = true
		return

	var cx: int = int(rc.get("x", 0))
	var cy: int = int(rc.get("y", 0))
	var is_headless: bool = DisplayServer.get_name() == "headless"

	var node: Node2D = Node2D.new()
	node.position = Vector2(float(cx * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(cy * TILE_SIZE) + float(TILE_SIZE) * 0.5)
	var vis: SecretVaultChestVisual = SecretVaultChestVisual.new()
	vis.animate = not is_headless
	node.add_child(vis)

	var lbl: Label = UITheme.make_label("✦ Secret Vault Chest", 12, UITheme.TEXT_GOLD)
	_style_world_label(lbl)
	lbl.position = Vector2(-58, -38)
	node.add_child(lbl)

	_entity_layer.add_child(node)
	puzzle["chest_spawned"] = true

	var chest_entry: Dictionary = {
		"uid": uid,
		"puzzle_id": pz_id,
		"x": cx,
		"y": cy,
		"item_id": str(rc.get("item_id", "")),
		"qty": int(rc.get("qty", 1)),
		"potch": int(rc.get("potch", 0)),
		"description": str(rc.get("description", "A glowing reliquary chest.")),
		"node": node,
	}
	_secret_chests.append(chest_entry)


func _activate_puzzle_switch(sw: Dictionary, from_interact: bool = false) -> void:
	var label: String = str(sw.get("label", "Rune Switch"))
	if bool(sw.get("activated", false)):
		if from_interact:
			AudioManager.play_sfx("sfx_cursor")
			_show_toast("Ancient Rune Switch", "%s is already ignited." % label, "rune")
		return

	sw["activated"] = true
	var sw_flag: String = str(sw.get("sw_flag", ""))
	if sw_flag != "":
		GameState.set_flag(sw_flag, true)

	var vis_v: Variant = sw.get("visual", null)
	if vis_v is RuneSwitchVisual:
		var rvis: RuneSwitchVisual = vis_v as RuneSwitchVisual
		rvis.activated = true
		rvis.queue_redraw()
	var lbl_v: Variant = sw.get("lbl", null)
	if lbl_v is Label:
		var rlbl: Label = lbl_v as Label
		rlbl.text = "✦ " + label
		rlbl.add_theme_color_override("font_color", UITheme.TEXT_GOLD)

	AudioManager.play_sfx("sfx_rune_cast")

	var pz_v: Variant = sw.get("puzzle", {})
	if typeof(pz_v) != TYPE_DICTIONARY:
		return
	var puzzle: Dictionary = pz_v as Dictionary
	var sw_list_v: Variant = puzzle.get("switches", [])
	var lit_count: int = 0
	var total_count: int = 0
	if typeof(sw_list_v) == TYPE_ARRAY:
		var sw_arr: Array = sw_list_v as Array
		total_count = sw_arr.size()
		for item_v in sw_arr:
			if typeof(item_v) == TYPE_DICTIONARY and bool((item_v as Dictionary).get("activated", false)):
				lit_count += 1

	if lit_count >= total_count and total_count > 0 and not bool(puzzle.get("solved", false)):
		puzzle["solved"] = true
		var pz_flag: String = str(puzzle.get("flag", ""))
		if pz_flag != "":
			GameState.set_flag(pz_flag, true)
		AudioManager.play_sfx("sfx_castle_upgrade")
		_trigger_gold_camera_pulse()
		_spawn_secret_vault_chest(puzzle)
		_show_toast(
			"✦ Secret Vault Unsealed!",
			"%s ignited! (%d/%d) — A glowing reliquary chest has materialized!" % [label, lit_count, total_count],
			"puzzle_solved"
		)
	else:
		_show_toast(
			"Ancient Rune Ignited!",
			"%s ignited! (%d/%d)" % [label, lit_count, maxi(1, total_count)],
			"rune"
		)


func _loot_secret_vault_chest(sc: Dictionary) -> void:
	var uid: String = str(sc.get("uid", ""))
	if uid != "":
		GameState.opened_chests[uid] = true
	AudioManager.play_sfx("sfx_chest_open")

	var reward_parts: Array[String] = []
	var iid: String = str(sc.get("item_id", ""))
	var qty: int = int(sc.get("qty", 1))
	if iid != "":
		GameState.add_item(iid, qty)
		var iname: String = _resolve_reward_display_name(iid)
		reward_parts.append("%s%s" % [iname, (" x%d" % qty) if qty > 1 else ""])

	var amt: int = int(sc.get("potch", 0))
	if amt > 0:
		GameState.add_potch(amt)
		reward_parts.append("+%d Potch" % amt)

	var summary: String = "  •  ".join(reward_parts) if not reward_parts.is_empty() else "Ancient Reliquary Claimed"
	_show_toast("✦ Secret Vault Treasure!", "Obtained %s" % summary, "item")

	if sc.has("node") and is_instance_valid(sc["node"]):
		var cnode: Node = sc["node"] as Node
		cnode.queue_free()
	_secret_chests.erase(sc)
	_refresh_hud()


func _build_gold_flash_overlay() -> void:
	_gold_flash_layer = CanvasLayer.new()
	_gold_flash_layer.layer = 55
	add_child(_gold_flash_layer)

	_gold_flash_rect = ColorRect.new()
	_gold_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gold_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_flash_rect.color = Color(1.0, 0.86, 0.36, 0.0)
	_gold_flash_rect.visible = false
	_gold_flash_layer.add_child(_gold_flash_rect)


func _trigger_gold_camera_pulse() -> void:
	if _gold_flash_rect == null or not is_instance_valid(_gold_flash_rect):
		return
	if DisplayServer.get_name() == "headless":
		return
	if _gold_flash_tween != null and _gold_flash_tween.is_running():
		_gold_flash_tween.kill()
	_gold_flash_rect.visible = true
	_gold_flash_rect.color = Color(1.0, 0.86, 0.36, 0.42)
	_gold_flash_tween = create_tween()
	_gold_flash_tween.tween_property(_gold_flash_rect, "color:a", 0.0, 0.70)
	_gold_flash_tween.tween_callback(func() -> void:
		if is_instance_valid(_gold_flash_rect):
			_gold_flash_rect.visible = false
	)


func _spawn_lore_plaques(occupied_tiles: Dictionary) -> void:
	var plaques_v: Variant = blueprint.get("plaques", [])
	if typeof(plaques_v) != TYPE_ARRAY:
		return
	for pl_v in (plaques_v as Array):
		if typeof(pl_v) != TYPE_DICTIONARY:
			continue
		var pl: Dictionary = (pl_v as Dictionary).duplicate(true)
		var px: int = int(pl.get("x", 0))
		var py: int = int(pl.get("y", 0))
		occupied_tiles[Vector2i(px, py)] = true

		var node: Node2D = Node2D.new()
		node.position = Vector2(float(px * TILE_SIZE) + float(TILE_SIZE) * 0.5, float(py * TILE_SIZE) + float(TILE_SIZE) * 0.5)
		var vis: LorePlaqueVisual = LorePlaqueVisual.new()
		node.add_child(vis)

		var lbl: Label = UITheme.make_label("❖ Plaque", 11, Color(0.92, 0.80, 0.50, 0.94))
		_style_world_label(lbl)
		lbl.position = Vector2(-28, -32)
		node.add_child(lbl)

		_entity_layer.add_child(node)
		pl["node"] = node
		_plaques.append(pl)


func _build_plaque_modal() -> void:
	_plaque_modal_layer = CanvasLayer.new()
	_plaque_modal_layer.layer = 45
	_plaque_modal_layer.visible = false
	add_child(_plaque_modal_layer)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.02, 0.04, 0.72)
	_plaque_modal_layer.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plaque_modal_layer.add_child(center)

	_plaque_modal_panel = PanelContainer.new()
	_plaque_modal_panel.custom_minimum_size = Vector2(700, 360)
	var sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.13, 0.10, 0.97), Color(0.86, 0.70, 0.36, 1.0), 10, 3)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 26
	sb.content_margin_bottom = 22
	_plaque_modal_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_plaque_modal_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_plaque_modal_panel.add_child(vb)

	var eyebrow: Label = UITheme.make_label("❖  STONE INSCRIPTION  ❖", 13, Color(0.86, 0.72, 0.42, 0.92))
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(eyebrow)

	_plaque_title_lbl = UITheme.make_label("", 24, UITheme.TEXT_GOLD)
	_plaque_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plaque_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_plaque_title_lbl)

	var top_rule: ColorRect = ColorRect.new()
	top_rule.custom_minimum_size = Vector2(0, 2)
	top_rule.color = Color(0.76, 0.60, 0.30, 0.75)
	vb.add_child(top_rule)

	_plaque_body_lbl = RichTextLabel.new()
	_plaque_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_plaque_body_lbl.custom_minimum_size = Vector2(620, 175)
	_plaque_body_lbl.bbcode_enabled = false
	_plaque_body_lbl.fit_content = false
	_plaque_body_lbl.add_theme_font_size_override("normal_font_size", 17)
	_plaque_body_lbl.add_theme_color_override("default_color", Color(0.96, 0.91, 0.80, 1.0))
	vb.add_child(_plaque_body_lbl)

	var bot_rule: ColorRect = ColorRect.new()
	bot_rule.custom_minimum_size = Vector2(0, 1)
	bot_rule.color = Color(0.76, 0.60, 0.30, 0.55)
	vb.add_child(bot_rule)

	var hint_lbl: Label = UITheme.make_label("Press [SPACE / ENTER / ESC] or Click to close", 12, UITheme.TEXT_MUTED)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint_lbl)


func _open_plaque_modal(pl: Dictionary) -> void:
	if _plaque_modal_layer == null:
		return
	clear_ambient_bark()
	_hide_interact_pill()
	AudioManager.play_sfx("sfx_page_turn")
	var pl_id: String = str(pl.get("id", ""))
	if pl_id != "":
		GameState.set_flag("read_plaque_" + pl_id, true)
	_plaque_title_lbl.text = str(pl.get("title", "Monument Inscription"))
	_plaque_body_lbl.text = str(pl.get("inscription", ""))
	_plaque_modal_visible = true
	_ui_locked = true
	_plaque_modal_layer.visible = true


func _close_plaque_modal() -> void:
	if not _plaque_modal_visible:
		return
	AudioManager.play_sfx("sfx_cancel")
	_plaque_modal_visible = false
	_ui_locked = false
	if _plaque_modal_layer != null:
		_plaque_modal_layer.visible = false


# =============================================================================
# SIDE-QUEST EVENT CARD / SPOKEN EXCHANGE MODAL
# =============================================================================

func _build_side_quest_modal() -> void:
	_sq_modal_layer = CanvasLayer.new()
	_sq_modal_layer.layer = 46
	_sq_modal_layer.visible = false
	add_child(_sq_modal_layer)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.02, 0.05, 0.76)
	_sq_modal_layer.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sq_modal_layer.add_child(center)

	_sq_modal_panel = PanelContainer.new()
	_sq_modal_panel.custom_minimum_size = Vector2(780, 420)
	var card_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.13, 0.09, 0.98), Color(0.90, 0.74, 0.36, 1.0), 10, 3)
	card_sb.content_margin_left = 28
	card_sb.content_margin_right = 28
	card_sb.content_margin_top = 20
	card_sb.content_margin_bottom = 18
	_sq_modal_panel.add_theme_stylebox_override("panel", card_sb)
	center.add_child(_sq_modal_panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	_sq_modal_panel.add_child(root_vb)

	# Top Eyebrow + Stage Badge Row
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(top_hb)

	_sq_eyebrow_lbl = UITheme.make_label("❖  REGIONAL SIDE QUEST", 13, Color(0.92, 0.78, 0.44, 0.96))
	_sq_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(_sq_eyebrow_lbl)

	_sq_stage_badge_panel = PanelContainer.new()
	var badge_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.19, 0.26, 0.96), Color(0.42, 0.92, 1.0, 0.96), 8, 2)
	badge_sb.content_margin_left = 12
	badge_sb.content_margin_right = 12
	badge_sb.content_margin_top = 3
	badge_sb.content_margin_bottom = 3
	_sq_stage_badge_panel.add_theme_stylebox_override("panel", badge_sb)
	top_hb.add_child(_sq_stage_badge_panel)

	_sq_stage_badge_lbl = UITheme.make_label("Stage 1 of 3", 13, Color(0.75, 0.98, 1.0, 1.0))
	_sq_stage_badge_panel.add_child(_sq_stage_badge_lbl)

	var top_rule: ColorRect = ColorRect.new()
	top_rule.custom_minimum_size = Vector2(0, 2)
	top_rule.color = Color(0.84, 0.68, 0.34, 0.78)
	root_vb.add_child(top_rule)

	# Middle Row: Portrait / Crest + Narrative Spoken Exchange
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 18)
	root_vb.add_child(mid_hb)

	var port_vb: VBoxContainer = VBoxContainer.new()
	port_vb.add_theme_constant_override("separation", 5)
	port_vb.custom_minimum_size = Vector2(158, 0)
	mid_hb.add_child(port_vb)

	_sq_portrait_frame = PanelContainer.new()
	var p_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.09, 0.07, 0.08, 1.0), UITheme.BORDER_GOLD, 6, 2)
	p_sb.content_margin_left = 4
	p_sb.content_margin_right = 4
	p_sb.content_margin_top = 4
	p_sb.content_margin_bottom = 4
	_sq_portrait_frame.add_theme_stylebox_override("panel", p_sb)
	_sq_portrait_frame.custom_minimum_size = Vector2(148, 148)
	port_vb.add_child(_sq_portrait_frame)

	_sq_portrait_tex = TextureRect.new()
	_sq_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sq_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sq_portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sq_portrait_frame.add_child(_sq_portrait_tex)

	_sq_crest_icon = QuestCrestVisual.new()
	_sq_crest_icon.custom_minimum_size = Vector2(140, 140)
	_sq_crest_icon.visible = false
	_sq_portrait_frame.add_child(_sq_crest_icon)

	_sq_speaker_lbl = UITheme.make_label("", 13, UITheme.TEXT_GOLD)
	_sq_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sq_speaker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	port_vb.add_child(_sq_speaker_lbl)

	_sq_speaker_sub_lbl = UITheme.make_label("", 11, UITheme.TEXT_MUTED)
	_sq_speaker_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sq_speaker_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	port_vb.add_child(_sq_speaker_sub_lbl)

	var text_vb: VBoxContainer = VBoxContainer.new()
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_vb.add_theme_constant_override("separation", 8)
	mid_hb.add_child(text_vb)

	_sq_title_lbl = UITheme.make_label("", 24, Color(0.99, 0.90, 0.56, 1.0))
	_sq_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_vb.add_child(_sq_title_lbl)

	_sq_body_lbl = RichTextLabel.new()
	_sq_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sq_body_lbl.custom_minimum_size = Vector2(520, 140)
	_sq_body_lbl.bbcode_enabled = true
	_sq_body_lbl.fit_content = false
	_sq_body_lbl.add_theme_font_size_override("normal_font_size", 16)
	_sq_body_lbl.add_theme_font_size_override("italics_font_size", 17)
	_sq_body_lbl.add_theme_color_override("default_color", Color(0.96, 0.91, 0.80, 1.0))
	text_vb.add_child(_sq_body_lbl)

	# Bottom Showcase Panel: Next Objective OR Glowing QUEST COMPLETE! Rewards
	_sq_footer_panel = PanelContainer.new()
	var foot_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.07, 0.12, 0.16, 0.96), Color(0.34, 0.88, 0.98, 0.95), 8, 2)
	foot_sb.content_margin_left = 16
	foot_sb.content_margin_right = 16
	foot_sb.content_margin_top = 10
	foot_sb.content_margin_bottom = 10
	_sq_footer_panel.add_theme_stylebox_override("panel", foot_sb)
	root_vb.add_child(_sq_footer_panel)

	var foot_vb: VBoxContainer = VBoxContainer.new()
	foot_vb.add_theme_constant_override("separation", 4)
	_sq_footer_panel.add_child(foot_vb)

	_sq_footer_title_lbl = UITheme.make_label("", 15, Color(0.56, 0.96, 1.0, 1.0))
	_sq_footer_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot_vb.add_child(_sq_footer_title_lbl)

	_sq_footer_body_lbl = RichTextLabel.new()
	_sq_footer_body_lbl.bbcode_enabled = true
	_sq_footer_body_lbl.fit_content = true
	_sq_footer_body_lbl.scroll_active = false
	_sq_footer_body_lbl.add_theme_font_size_override("normal_font_size", 15)
	_sq_footer_body_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	foot_vb.add_child(_sq_footer_body_lbl)

	var hint_lbl: Label = UITheme.make_label("Press [SPACE / ENTER / ESC] or Click to continue", 12, UITheme.TEXT_MUTED)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(hint_lbl)


func _open_side_quest_modal(res: Dictionary, marker_data: Dictionary = {}) -> void:
	if _sq_modal_layer == null:
		return
	clear_ambient_bark()
	_hide_interact_pill()
	var qtitle: String = str(res.get("title", marker_data.get("title", "Side Quest")))
	var region_name: String = str(res.get("region", ""))
	var giver_id: String = str(res.get("giver_star_id", marker_data.get("giver_star_id", "")))
	var completed_stage_v: Variant = res.get("completed_stage", {})
	var completed_stage: Dictionary = completed_stage_v as Dictionary if typeof(completed_stage_v) == TYPE_DICTIONARY else {}
	var stage_num: int = int(res.get("stage_number", int(marker_data.get("stage_index", 0)) + 1))
	var total_stages: int = maxi(1, int(res.get("total_stages", marker_data.get("total_stages", 1))))
	var is_complete: bool = bool(res.get("quest_completed", false))
	var auto_tracked: bool = bool(res.get("auto_tracked", false))

	var giver_info: Dictionary = SideQuestEngine.get_giver_info(giver_id)
	var speaker_name: String = str(completed_stage.get("speaker", ""))
	if speaker_name == "":
		speaker_name = str(giver_info.get("name", "Regional Chronicle"))
	var speaker_title: String = str(giver_info.get("title", ""))
	var spoken_line: String = str(completed_stage.get("spoken_line", ""))
	var stage_obj: String = str(completed_stage.get("objective", marker_data.get("objective", "")))

	# Portrait (Star portrait if available, otherwise atmospheric Quest Crest icon)
	var ptex: Texture2D = SideQuestEngine.get_giver_portrait_texture(giver_id)
	if ptex != null:
		_sq_portrait_tex.texture = ptex
		_sq_portrait_tex.visible = true
		_sq_crest_icon.visible = false
	else:
		_sq_portrait_tex.texture = null
		_sq_portrait_tex.visible = false
		_sq_crest_icon.visible = true
		_sq_crest_icon.queue_redraw()

	_sq_speaker_lbl.text = speaker_name
	_sq_speaker_sub_lbl.text = speaker_title
	_sq_speaker_sub_lbl.visible = speaker_title != ""
	_sq_title_lbl.text = qtitle

	var body_parts: Array[String] = []
	if spoken_line != "":
		body_parts.append("[color=#fff5dc][i]\"%s\"[/i][/color]" % spoken_line)

	if is_complete:
		var epilogue: String = str(res.get("lore_epilogue", ""))
		if epilogue != "":
			body_parts.append("[color=#e8dcc2]%s[/color]" % epilogue)
		elif stage_obj != "":
			body_parts.append("[color=#e8dcc2]%s[/color]" % stage_obj)
		_sq_body_lbl.text = "\n\n".join(body_parts)

		# Glowing Sovereign Gold Completion Theme
		var done_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.18, 0.14, 0.08, 0.98), Color(1.0, 0.86, 0.36, 1.0), 10, 3)
		done_sb.content_margin_left = 28
		done_sb.content_margin_right = 28
		done_sb.content_margin_top = 20
		done_sb.content_margin_bottom = 18
		_sq_modal_panel.add_theme_stylebox_override("panel", done_sb)

		_sq_eyebrow_lbl.text = "★  QUEST COMPLETE!%s" % (("  •  " + region_name.to_upper()) if region_name != "" else "")
		_sq_eyebrow_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44, 1.0))

		var b_done_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.30, 0.22, 0.06, 0.98), Color(1.0, 0.88, 0.40, 1.0), 8, 2)
		b_done_sb.content_margin_left = 12
		b_done_sb.content_margin_right = 12
		b_done_sb.content_margin_top = 3
		b_done_sb.content_margin_bottom = 3
		_sq_stage_badge_panel.add_theme_stylebox_override("panel", b_done_sb)
		_sq_stage_badge_lbl.text = "Stage %d of %d · COMPLETE" % [total_stages, total_stages]
		_sq_stage_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62, 1.0))

		var f_done_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.20, 0.14, 0.06, 0.98), Color(1.0, 0.88, 0.42, 1.0), 8, 2)
		f_done_sb.content_margin_left = 16
		f_done_sb.content_margin_right = 16
		f_done_sb.content_margin_top = 10
		f_done_sb.content_margin_bottom = 10
		_sq_footer_panel.add_theme_stylebox_override("panel", f_done_sb)

		_sq_footer_title_lbl.text = "★  QUEST COMPLETE!  —  REWARDS CLAIMED"
		_sq_footer_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44, 1.0))

		var rew_chips: Array[String] = []
		var r_potch: int = int(res.get("reward_potch", 0))
		if r_potch > 0:
			rew_chips.append("[color=#ffe07a]+%d Potch[/color]" % r_potch)
		var r_inames_v: Variant = res.get("reward_item_names", [])
		if typeof(r_inames_v) == TYPE_ARRAY:
			var r_inames: Array = r_inames_v as Array
			for nm_v in r_inames:
				var nm: String = str(nm_v)
				if nm != "":
					rew_chips.append("[color=#8ef4d8]+%s[/color]" % nm)
		var star_recruited: bool = bool(res.get("star_recruited", false))
		var r_star_name: String = str(res.get("reward_star_name", ""))
		if star_recruited and r_star_name != "":
			rew_chips.append("[color=#ffea78]★ Star Recruited: %s![/color]" % r_star_name)
		elif r_star_name != "":
			rew_chips.append("[color=#f5d270]★ Star Ally: %s[/color]" % r_star_name)

		_sq_footer_body_lbl.text = "   •   ".join(rew_chips) if not rew_chips.is_empty() else "[color=#f5d270]Regional Chronicle Honored[/color]"

		# Celebratory SFX fanfare + subtle gold flash
		if star_recruited:
			AudioManager.play_sfx("sfx_star_recruited")
		else:
			AudioManager.play_sfx("sfx_chest_open")
		_trigger_gold_camera_pulse()
	else:
		if stage_obj != "":
			body_parts.append("[color=#d8ccb4]▸ Completed: %s[/color]" % stage_obj)
		_sq_body_lbl.text = "\n\n".join(body_parts)

		# Parchment-and-Gold Active Stage Theme
		var act_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.13, 0.09, 0.98), Color(0.90, 0.74, 0.36, 1.0), 10, 3)
		act_sb.content_margin_left = 28
		act_sb.content_margin_right = 28
		act_sb.content_margin_top = 20
		act_sb.content_margin_bottom = 18
		_sq_modal_panel.add_theme_stylebox_override("panel", act_sb)

		_sq_eyebrow_lbl.text = "❖  REGIONAL SIDE QUEST%s" % (("  •  " + region_name.to_upper()) if region_name != "" else "")
		_sq_eyebrow_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.44, 0.96))

		var b_act_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.19, 0.26, 0.96), Color(0.42, 0.92, 1.0, 0.96), 8, 2)
		b_act_sb.content_margin_left = 12
		b_act_sb.content_margin_right = 12
		b_act_sb.content_margin_top = 3
		b_act_sb.content_margin_bottom = 3
		_sq_stage_badge_panel.add_theme_stylebox_override("panel", b_act_sb)
		_sq_stage_badge_lbl.text = "Stage %d of %d" % [stage_num, total_stages]
		_sq_stage_badge_lbl.add_theme_color_override("font_color", Color(0.75, 0.98, 1.0, 1.0))

		var f_act_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.07, 0.12, 0.16, 0.96), Color(0.34, 0.88, 0.98, 0.95), 8, 2)
		f_act_sb.content_margin_left = 16
		f_act_sb.content_margin_right = 16
		f_act_sb.content_margin_top = 10
		f_act_sb.content_margin_bottom = 10
		_sq_footer_panel.add_theme_stylebox_override("panel", f_act_sb)

		var nxt_v: Variant = res.get("next_stage", {})
		var nxt: Dictionary = nxt_v as Dictionary if typeof(nxt_v) == TYPE_DICTIONARY else {}
		var nxt_mid: String = str(res.get("next_map_id", nxt.get("map_id", "")))
		var nxt_mname: String = str(res.get("next_map_name", ""))
		if nxt_mname == "" and nxt_mid != "":
			var nxt_meta: Dictionary = DataRegistry.maps.get(nxt_mid, {})
			nxt_mname = str(nxt_meta.get("name", nxt_mid))
		var nxt_obj: String = str(nxt.get("objective", ""))
		var verb: String = "Continue in" if nxt_mid == map_id else "Travel to"
		var track_note: String = "   •   ◆ Tracking in HUD" if auto_tracked else ""
		_sq_footer_title_lbl.text = "▸ Next: %s %s%s" % [verb, nxt_mname, track_note]
		_sq_footer_title_lbl.add_theme_color_override("font_color", Color(0.56, 0.96, 1.0, 1.0))
		_sq_footer_body_lbl.text = "[color=#e8f6ff]%s[/color]" % nxt_obj

		AudioManager.play_sfx("sfx_save_chime")

	_sq_modal_visible = true
	_ui_locked = true
	_sq_modal_layer.visible = true


func _close_side_quest_modal() -> void:
	if not _sq_modal_visible:
		return
	AudioManager.play_sfx("sfx_cancel")
	_sq_modal_visible = false
	_ui_locked = false
	if _sq_modal_layer != null:
		_sq_modal_layer.visible = false
	_refresh_hud()


# =============================================================================
# QUICK CONTROLS & ADVENTURER'S GUIDE MODAL ([F1] / "? [F1]")
# =============================================================================

func is_controls_modal_open() -> bool:
	return _controls_modal_visible


func _toggle_controls_modal() -> void:
	if _controls_modal_visible:
		close_controls_modal()
	else:
		open_controls_modal()


func open_controls_modal() -> void:
	if _controls_modal_layer == null or not is_instance_valid(_controls_modal_layer):
		return
	clear_ambient_bark()
	_hide_interact_pill()
	AudioManager.play_sfx("sfx_menu_open")
	_controls_modal_visible = true
	_ui_locked = true
	_sync_medal_toast_modal_visibility()
	_controls_modal_layer.visible = true
	if _controls_close_btn != null and is_instance_valid(_controls_close_btn):
		_controls_close_btn.call_deferred("grab_focus")


func close_controls_modal() -> void:
	if not _controls_modal_visible:
		return
	AudioManager.play_sfx("sfx_cancel")
	_controls_modal_visible = false
	if _controls_modal_layer != null and is_instance_valid(_controls_modal_layer):
		_controls_modal_layer.visible = false
	if not _has_blocking_overlay_open():
		_ui_locked = false
	_sync_medal_toast_modal_visibility()
	var vp: Viewport = get_viewport()
	if vp != null:
		var fo: Control = vp.gui_get_focus_owner()
		if fo != null:
			fo.release_focus()


func _add_controls_row(parent: VBoxContainer, key_text: String, desc_text: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var pill: PanelContainer = PanelContainer.new()
	var pill_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.13, 0.21, 0.96), UITheme.BORDER_GOLD, 5, 1)
	pill_sb.content_margin_left = 8
	pill_sb.content_margin_right = 8
	pill_sb.content_margin_top = 3
	pill_sb.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", pill_sb)
	pill.custom_minimum_size = Vector2(168, 0)
	row.add_child(pill)

	var klbl: Label = UITheme.make_label(key_text, 12, UITheme.TEXT_GOLD)
	klbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(klbl)

	var dlbl: Label = UITheme.make_label(desc_text, 13, UITheme.TEXT_CREAM)
	dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(dlbl)


func _build_controls_modal() -> void:
	_controls_modal_layer = CanvasLayer.new()
	_controls_modal_layer.layer = 48
	_controls_modal_layer.visible = false
	add_child(_controls_modal_layer)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.02, 0.05, 0.80)
	_controls_modal_layer.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_modal_layer.add_child(center)

	_controls_modal_panel = PanelContainer.new()
	_controls_modal_panel.custom_minimum_size = Vector2(880, 540)
	var card_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.10, 0.08, 0.13, 0.98), UITheme.BORDER_GOLD, 10, 3)
	card_sb.content_margin_left = 26
	card_sb.content_margin_right = 26
	card_sb.content_margin_top = 18
	card_sb.content_margin_bottom = 16
	_controls_modal_panel.add_theme_stylebox_override("panel", card_sb)
	center.add_child(_controls_modal_panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	_controls_modal_panel.add_child(root_vb)

	var title_lbl: Label = UITheme.make_label("❖  CONTROLS & ADVENTURER'S GUIDE  ❖", 22, UITheme.TEXT_GOLD)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(title_lbl)

	var sub_lbl: Label = UITheme.make_label("Keyboard, Mouse & Gamepad Reference  •  The Ashen Banner", 12, UITheme.TEXT_MUTED)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_vb.add_child(sub_lbl)

	var top_rule: ColorRect = ColorRect.new()
	top_rule.custom_minimum_size = Vector2(0, 2)
	top_rule.color = Color(0.85, 0.70, 0.34, 0.72)
	root_vb.add_child(top_rule)

	var cols_hb: HBoxContainer = HBoxContainer.new()
	cols_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(cols_hb)

	# Left Column: Exploration & World
	var left_card: PanelContainer = PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.13, 0.11, 0.18, 0.94), Color(0.68, 0.55, 0.28, 0.85), 8, 1)
	col_sb.content_margin_left = 14
	col_sb.content_margin_right = 14
	col_sb.content_margin_top = 12
	col_sb.content_margin_bottom = 12
	left_card.add_theme_stylebox_override("panel", col_sb)
	cols_hb.add_child(left_card)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 7)
	left_card.add_child(lvb)
	lvb.add_child(UITheme.make_label("EXPLORATION & WORLD", 14, Color(0.98, 0.86, 0.48, 1.0)))

	_add_controls_row(lvb, "WASD / Arrows / D-Pad", "Move (Hold Shift / B to Sprint)")
	_add_controls_row(lvb, "Space / Enter / A", "Interact, Talk & Confirm")
	_add_controls_row(lvb, "Esc / Start / Y", "Pause Menu (Backspace / B: Back)")
	_add_controls_row(lvb, "M / X (Square)", "Illustrated World Map & Fast Travel")
	_add_controls_row(lvb, "N", "Toggle Corner Minimap On / Off")
	_add_controls_row(lvb, "V", "Fortress Lighting (Dawn / Noon / Dusk)")
	_add_controls_row(lvb, "H", "Chapter Hearthside Campfire Talk")
	_add_controls_row(lvb, "F", "Silver-Weir Fishing at Docks")
	_add_controls_row(lvb, "F1", "Toggle Controls & Guide")

	# Right Column: Menus, Dialogue & Combat
	var right_card: PanelContainer = PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", col_sb.duplicate())
	cols_hb.add_child(right_card)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 7)
	right_card.add_child(rvb)
	rvb.add_child(UITheme.make_label("MENUS, DIALOGUE & BATTLE", 14, Color(0.56, 0.94, 1.0, 1.0)))

	_add_controls_row(rvb, "L", "Dialogue Backlog (In Cutscenes)")
	_add_controls_row(rvb, "Q / E / L1 / R1", "Switch Menu & Facility Tabs")
	_add_controls_row(rvb, "Tab / RB", "Battle 2× Speed Toggle (T / LB: Tactic)")
	_add_controls_row(rvb, "1-6 / A / R", "Battle Commands, Auto & Repeat Turn")
	_add_controls_row(rvb, "Mouse Click", "Select Pins, Tabs, Targets & Menus")
	_add_controls_row(rvb, "Start / Select", "Gamepad Pause & Quick Navigation")

	# Spoiler-Free 108 Stars Tip Banner
	var tip_panel: PanelContainer = PanelContainer.new()
	var tip_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.18, 0.14, 0.08, 0.96), UITheme.BORDER_GOLD, 8, 2)
	tip_sb.content_margin_left = 16
	tip_sb.content_margin_right = 16
	tip_sb.content_margin_top = 10
	tip_sb.content_margin_bottom = 10
	tip_panel.add_theme_stylebox_override("panel", tip_sb)
	root_vb.add_child(tip_panel)

	var tip_vb: VBoxContainer = VBoxContainer.new()
	tip_vb.add_theme_constant_override("separation", 3)
	tip_panel.add_child(tip_vb)
	tip_vb.add_child(UITheme.make_label("★  ADVENTURER'S CHRONICLE TIP — THE 108 STARS OF DESTINY", 13, Color(1.0, 0.90, 0.48, 1.0)))
	var tip_body: Label = UITheme.make_label(
		"Recruit all 108 Stars of Destiny before Chapter 16 begins to unlock the True Ending! Check Cedric's Stone Tablet in Fortress Alabaster or open the Illustrated World Map [M] to spot towns, shrines, and side quests with allies awaiting your banner.",
		13,
		Color(0.96, 0.92, 0.82, 0.98)
	)
	tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_vb.add_child(tip_body)

	var btn_center: CenterContainer = CenterContainer.new()
	root_vb.add_child(btn_center)
	_controls_close_btn = Button.new()
	_controls_close_btn.text = "Close Guide [F1 / Esc]"
	_controls_close_btn.custom_minimum_size = Vector2(240, 0)
	UITheme.style_button(_controls_close_btn, UITheme.BORDER_GOLD)
	_controls_close_btn.pressed.connect(close_controls_modal)
	btn_center.add_child(_controls_close_btn)
