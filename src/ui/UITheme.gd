class_name UITheme
extends RefCounted
## Shared Suikoden II-inspired dark-slate, crimson & antique-gold styling helper with 5 customizable Window Frame & Palette Themes.

const BG_DARK := Color(0.08, 0.07, 0.12, 0.94)
const BG_CARD := Color(0.12, 0.10, 0.17, 0.92)
const BORDER_GOLD := Color(0.85, 0.70, 0.34, 1.0)
const BORDER_CRIMSON := Color(0.58, 0.14, 0.19, 1.0)
const TEXT_CREAM := Color(0.96, 0.93, 0.85, 1.0)
const TEXT_GOLD := Color(0.96, 0.82, 0.44, 1.0)
const TEXT_MUTED := Color(0.72, 0.69, 0.65, 1.0)
const HP_GREEN := Color(0.28, 0.78, 0.42, 1.0)
const HP_WARN := Color(0.90, 0.64, 0.20, 1.0)
const HP_DANGER := Color(1.0, 0.44, 0.44, 1.0)

const UI_SETTINGS_PATH: String = "user://ui_settings.json"
const DEFAULT_THEME_ID: String = "alabaster_classic"

const ELEMENT_ICON_PATHS: Dictionary = {
	"fire": "res://assets/art/ui/icon_elem_fire.png",
	"ice": "res://assets/art/ui/icon_elem_ice.png",
	"lightning": "res://assets/art/ui/icon_elem_lightning.png",
	"wind": "res://assets/art/ui/icon_elem_wind.png",
	"earth": "res://assets/art/ui/icon_elem_earth.png",
	"water": "res://assets/art/ui/icon_elem_water.png",
	"radiant": "res://assets/art/ui/icon_elem_radiant.png",
	"shadow": "res://assets/art/ui/icon_elem_shadow.png",
}

const STATUS_ICON_PATHS: Dictionary = {
	"poison": "res://assets/art/ui/icon_status_poison.png",
	"burn": "res://assets/art/ui/icon_status_burn.png",
	"freeze": "res://assets/art/ui/icon_status_freeze.png",
	"stun": "res://assets/art/ui/icon_status_stun.png",
	"regen": "res://assets/art/ui/icon_status_regen.png",
	"shield": "res://assets/art/ui/icon_status_shield.png",
	"atk_up": "res://assets/art/ui/icon_status_atk_up.png",
	"def_up": "res://assets/art/ui/icon_status_def_up.png",
}

const WINDOW_THEMES: Array[Dictionary] = [
	{
		"id": "alabaster_classic",
		"name": "Alabaster Classic",
		"subtitle": "Deep Slate & Antique Gold",
		"bg_dark": Color(0.08, 0.07, 0.12, 0.94),
		"bg_card": Color(0.12, 0.10, 0.17, 0.92),
		"border": Color(0.85, 0.70, 0.34, 1.0),
		"btn_normal": Color(0.14, 0.11, 0.19, 0.95),
		"btn_hover": Color(0.32, 0.12, 0.17, 0.98),
		"btn_pressed": Color(0.46, 0.14, 0.20, 1.0),
		"hover_border": Color(0.98, 0.85, 0.48, 1.0),
		"pressed_border": Color(1.0, 0.92, 0.65, 1.0),
		"disabled_bg": Color(0.10, 0.09, 0.13, 0.65),
		"disabled_border": Color(0.35, 0.33, 0.38, 0.80),
	},
	{
		"id": "ashen_crimson",
		"name": "Ashen Banner Crimson",
		"subtitle": "Burgundy Obsidian & Burnished Brass",
		"bg_dark": Color(0.13, 0.05, 0.07, 0.95),
		"bg_card": Color(0.18, 0.07, 0.10, 0.93),
		"border": Color(0.86, 0.64, 0.30, 1.0),
		"btn_normal": Color(0.20, 0.08, 0.11, 0.96),
		"btn_hover": Color(0.38, 0.13, 0.15, 0.98),
		"btn_pressed": Color(0.50, 0.17, 0.18, 1.0),
		"hover_border": Color(0.98, 0.80, 0.44, 1.0),
		"pressed_border": Color(1.0, 0.90, 0.60, 1.0),
		"disabled_bg": Color(0.12, 0.06, 0.08, 0.65),
		"disabled_border": Color(0.38, 0.28, 0.26, 0.80),
	},
	{
		"id": "silverweir_azure",
		"name": "Silver-Weir Azure",
		"subtitle": "Midnight River Indigo & Moonlight Silver",
		"bg_dark": Color(0.06, 0.09, 0.16, 0.95),
		"bg_card": Color(0.09, 0.13, 0.22, 0.93),
		"border": Color(0.74, 0.84, 0.95, 1.0),
		"btn_normal": Color(0.10, 0.15, 0.26, 0.96),
		"btn_hover": Color(0.16, 0.26, 0.42, 0.98),
		"btn_pressed": Color(0.22, 0.35, 0.54, 1.0),
		"hover_border": Color(0.88, 0.94, 1.0, 1.0),
		"pressed_border": Color(0.96, 0.98, 1.0, 1.0),
		"disabled_bg": Color(0.07, 0.09, 0.15, 0.65),
		"disabled_border": Color(0.28, 0.34, 0.44, 0.80),
	},
	{
		"id": "willow_parchment",
		"name": "Willow Parchment",
		"subtitle": "Warm Aged Cedar-Vellum & Emerald Trim",
		"bg_dark": Color(0.14, 0.11, 0.08, 0.95),
		"bg_card": Color(0.19, 0.15, 0.11, 0.93),
		"border": Color(0.38, 0.78, 0.54, 1.0),
		"btn_normal": Color(0.21, 0.17, 0.12, 0.96),
		"btn_hover": Color(0.17, 0.30, 0.22, 0.98),
		"btn_pressed": Color(0.22, 0.40, 0.28, 1.0),
		"hover_border": Color(0.56, 0.92, 0.68, 1.0),
		"pressed_border": Color(0.74, 0.98, 0.82, 1.0),
		"disabled_bg": Color(0.12, 0.10, 0.08, 0.65),
		"disabled_border": Color(0.32, 0.38, 0.32, 0.80),
	},
	{
		"id": "obsidian_crown",
		"name": "Obsidian Crown",
		"subtitle": "Imperial Slate-Black & Frost Sapphire",
		"bg_dark": Color(0.05, 0.06, 0.09, 0.96),
		"bg_card": Color(0.08, 0.10, 0.15, 0.94),
		"border": Color(0.42, 0.76, 0.98, 1.0),
		"btn_normal": Color(0.09, 0.12, 0.19, 0.96),
		"btn_hover": Color(0.14, 0.24, 0.38, 0.98),
		"btn_pressed": Color(0.19, 0.34, 0.52, 1.0),
		"hover_border": Color(0.64, 0.88, 1.0, 1.0),
		"pressed_border": Color(0.82, 0.95, 1.0, 1.0),
		"disabled_bg": Color(0.06, 0.07, 0.10, 0.65),
		"disabled_border": Color(0.24, 0.32, 0.42, 0.80),
	},
]

static var current_theme_id: String = DEFAULT_THEME_ID
static var _theme_loaded: bool = false


static func get_window_themes() -> Array:
	var out: Array = []
	for tdef in WINDOW_THEMES:
		out.append(tdef.duplicate(true))
	return out


static func _find_window_theme(theme_id: String) -> Dictionary:
	for tdef in WINDOW_THEMES:
		if str(tdef.get("id", "")) == theme_id:
			return tdef
	return {}


static func _ensure_theme_loaded() -> void:
	if not _theme_loaded:
		load_window_theme()


static func get_active_window_theme() -> Dictionary:
	_ensure_theme_loaded()
	var found: Dictionary = _find_window_theme(current_theme_id)
	if not found.is_empty():
		return found
	return WINDOW_THEMES[0]


static func _parse_json_dict(raw_txt: String) -> Dictionary:
	if raw_txt.strip_edges().is_empty():
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(raw_txt) != OK:
		return {}
	if typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	return parser.data as Dictionary


static func load_window_theme() -> void:
	_theme_loaded = true
	if not FileAccess.file_exists(UI_SETTINGS_PATH):
		if _find_window_theme(current_theme_id).is_empty():
			current_theme_id = DEFAULT_THEME_ID
		return
	var raw_txt: String = FileAccess.get_file_as_string(UI_SETTINGS_PATH)
	var pdict: Dictionary = _parse_json_dict(raw_txt)
	if pdict.is_empty():
		current_theme_id = DEFAULT_THEME_ID
		return
	var loaded_id: String = str(pdict.get("window_theme", pdict.get("theme_id", DEFAULT_THEME_ID)))
	if not _find_window_theme(loaded_id).is_empty():
		current_theme_id = loaded_id
	else:
		current_theme_id = DEFAULT_THEME_ID


static func set_window_theme(theme_id: String) -> bool:
	if _find_window_theme(theme_id).is_empty():
		return false
	current_theme_id = theme_id
	_theme_loaded = true
	_save_window_theme()
	return true


static func _save_window_theme() -> void:
	var payload: Dictionary = {}
	if FileAccess.file_exists(UI_SETTINGS_PATH):
		var prev_txt: String = FileAccess.get_file_as_string(UI_SETTINGS_PATH)
		var prev_dict: Dictionary = _parse_json_dict(prev_txt)
		if not prev_dict.is_empty():
			payload = prev_dict.duplicate(true)
	payload["window_theme"] = current_theme_id
	var f: FileAccess = FileAccess.open(UI_SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "  "))
		f.close()


static func make_panel_style(bg: Color = BG_DARK, border: Color = BORDER_GOLD, radius: int = 6, border_w: int = 2) -> StyleBoxFlat:
	var theme_def: Dictionary = get_active_window_theme()
	var resolved_bg: Color = bg
	var resolved_border: Color = border
	if bg.is_equal_approx(BG_DARK):
		resolved_bg = theme_def.get("bg_dark", BG_DARK) as Color
	elif bg.is_equal_approx(BG_CARD):
		resolved_bg = theme_def.get("bg_card", BG_CARD) as Color
	if border.is_equal_approx(BORDER_GOLD):
		resolved_border = theme_def.get("border", BORDER_GOLD) as Color
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = resolved_bg
	sb.border_color = resolved_border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func make_button_style(accent: Color = BORDER_GOLD, state: String = "normal") -> StyleBoxFlat:
	var theme_def: Dictionary = get_active_window_theme()
	var resolved_accent: Color = (theme_def.get("border", BORDER_GOLD) as Color) if accent.is_equal_approx(BORDER_GOLD) else accent
	match state:
		"hover", "focus":
			var h_bg: Color = theme_def.get("btn_hover", Color(0.32, 0.12, 0.17, 0.98)) as Color
			var h_border: Color = theme_def.get("hover_border", Color(0.98, 0.85, 0.48, 1.0)) as Color
			return make_panel_style(h_bg, h_border, 5, 2)
		"pressed":
			var p_bg: Color = theme_def.get("btn_pressed", Color(0.46, 0.14, 0.20, 1.0)) as Color
			var p_border: Color = theme_def.get("pressed_border", Color(1.0, 0.92, 0.65, 1.0)) as Color
			return make_panel_style(p_bg, p_border, 5, 2)
		"disabled":
			var d_bg: Color = theme_def.get("disabled_bg", Color(0.10, 0.09, 0.13, 0.65)) as Color
			var d_border: Color = theme_def.get("disabled_border", Color(0.35, 0.33, 0.38, 0.80)) as Color
			return make_panel_style(d_bg, d_border, 5, 1)
		_:
			var n_bg: Color = theme_def.get("btn_normal", Color(0.14, 0.11, 0.19, 0.95)) as Color
			return make_panel_style(n_bg, resolved_accent, 5, 2)


static func style_panel(panel: PanelContainer, border: Color = BORDER_GOLD) -> void:
	panel.add_theme_stylebox_override("panel", make_panel_style(BG_DARK, border, 6, 2))


static func style_button(btn: Button, accent: Color = BORDER_GOLD) -> void:
	var normal: StyleBoxFlat = make_button_style(accent, "normal")
	var hover: StyleBoxFlat = make_button_style(accent, "hover")
	var pressed: StyleBoxFlat = make_button_style(accent, "pressed")
	var disabled: StyleBoxFlat = make_button_style(accent, "disabled")
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", TEXT_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.64, 0.61, 0.68, 1.0))
	btn.add_theme_font_size_override("font_size", 17)


static func make_label(text: String, size: int = 16, col: Color = TEXT_CREAM) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


static func normalize_element_key(raw_element: String) -> String:
	var key: String = raw_element.strip_edges().to_lower()
	if key == "":
		return ""
	match key:
		"fire", "flame", "ember", "inferno":
			return "fire"
		"ice", "frost", "cold", "glacier":
			return "ice"
		"lightning", "thunder", "bolt", "storm", "volt":
			return "lightning"
		"wind", "gale", "air", "cyclone":
			return "wind"
		"earth", "stone", "rock", "terra":
			return "earth"
		"water", "tide", "aqua":
			return "water"
		"radiant", "holy", "light", "sun", "solar", "starlight":
			return "radiant"
		"shadow", "dark", "void", "abyss":
			return "shadow"
		_:
			return ""


static func get_element_icon_path(raw_element: String) -> String:
	var canonical: String = normalize_element_key(raw_element)
	if canonical == "":
		return ""
	return str(ELEMENT_ICON_PATHS.get(canonical, ""))


static func get_element_icon(raw_element: String) -> Texture2D:
	var path: String = get_element_icon_path(raw_element)
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res as Texture2D
	return null


static func make_element_icon_rect(raw_element: String, size_px: int = 20) -> TextureRect:
	var tex: Texture2D = get_element_icon(raw_element)
	if tex == null:
		return null
	var tr: TextureRect = TextureRect.new()
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.custom_minimum_size = Vector2(float(size_px), float(size_px))
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func normalize_status_key(raw_status: String) -> String:
	var key: String = raw_status.strip_edges().to_lower()
	if key == "":
		return ""
	match key:
		"poison", "venom", "toxic", "bleed", "psn":
			return "poison"
		"burn", "scorch", "ignite", "burning", "brn":
			return "burn"
		"freeze", "frozen", "chill", "frz":
			return "freeze"
		"stun", "daze", "paralyze", "shock", "stunned":
			return "stun"
		"regen", "vitality", "hot", "regeneration":
			return "regen"
		"shield", "barrier", "ward", "aegis", "damage_shield", "party_damage_shield", "shld":
			return "shield"
		"atk_up", "might", "fury", "valor", "str_up", "buff_atk", "atk+", "enrage":
			return "atk_up"
		"def_up", "guard", "iron", "fortify", "buff_def", "def+", "defending":
			return "def_up"
		_:
			return ""


static func get_status_icon_path(raw_status: String) -> String:
	var canonical: String = normalize_status_key(raw_status)
	if canonical == "":
		return ""
	return str(STATUS_ICON_PATHS.get(canonical, ""))


static func get_status_icon(raw_status: String) -> Texture2D:
	var path: String = get_status_icon_path(raw_status)
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res as Texture2D
	return null


static func make_status_icon_rect(raw_status: String, size_px: int = 18) -> TextureRect:
	var tex: Texture2D = get_status_icon(raw_status)
	if tex == null:
		return null
	var tr: TextureRect = TextureRect.new()
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.custom_minimum_size = Vector2(float(size_px), float(size_px))
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
