class_name UITheme
extends RefCounted
## Shared Suikoden II-inspired dark-slate, crimson & antique-gold styling helper for Godot UI nodes.

const BG_DARK := Color(0.08, 0.07, 0.12, 0.94)
const BG_CARD := Color(0.12, 0.10, 0.17, 0.92)
const BORDER_GOLD := Color(0.85, 0.70, 0.34, 1.0)
const BORDER_CRIMSON := Color(0.58, 0.14, 0.19, 1.0)
const TEXT_CREAM := Color(0.96, 0.93, 0.85, 1.0)
const TEXT_GOLD := Color(0.96, 0.82, 0.44, 1.0)
const TEXT_MUTED := Color(0.72, 0.69, 0.65, 1.0)
const HP_GREEN := Color(0.28, 0.78, 0.42, 1.0)
const HP_WARN := Color(0.90, 0.64, 0.20, 1.0)
const HP_DANGER := Color(0.86, 0.24, 0.26, 1.0)


static func make_panel_style(bg: Color = BG_DARK, border: Color = BORDER_GOLD, radius: int = 6, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func style_panel(panel: PanelContainer, border: Color = BORDER_GOLD) -> void:
	panel.add_theme_stylebox_override("panel", make_panel_style(BG_DARK, border, 6, 2))


static func style_button(btn: Button, accent: Color = BORDER_GOLD) -> void:
	var normal := make_panel_style(Color(0.14, 0.11, 0.19, 0.95), accent, 5, 2)
	var hover := make_panel_style(Color(0.32, 0.12, 0.17, 0.98), Color(0.98, 0.85, 0.48, 1.0), 5, 2)
	var pressed := make_panel_style(Color(0.46, 0.14, 0.20, 1.0), Color(1.0, 0.92, 0.65, 1.0), 5, 2)
	var disabled := make_panel_style(Color(0.10, 0.09, 0.13, 0.65), Color(0.35, 0.33, 0.38, 0.8), 5, 1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", TEXT_GOLD)
	btn.add_theme_font_size_override("font_size", 17)


static func make_label(text: String, size: int = 16, col: Color = TEXT_CREAM) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	return lbl
