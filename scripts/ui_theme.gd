extends RefCounted
class_name UITheme

static func make_panel_style(bg: Color, border: Color, radius: int = 10, border_w: int = 1) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	return sb

static func style_button(btn: Button, bg: Color, border: Color, radius: int = 8) -> void:
	var normal: StyleBoxFlat = make_panel_style(bg, border, radius, 1)
	var hover: StyleBoxFlat = make_panel_style(bg.lightened(0.10), border.lightened(0.18), radius, 1)
	var pressed: StyleBoxFlat = make_panel_style(bg.darkened(0.16), border.lightened(0.28), radius, 2)
	var disabled: StyleBoxFlat = make_panel_style(Color(bg.r * 0.55, bg.g * 0.55, bg.b * 0.58, 0.72), Color(border.r, border.g, border.b, 0.30), radius, 1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

static func style_accent_button(btn: Button, accent: Color, radius: int = 9) -> void:
	var bg: Color = Color(accent.r * 0.24, accent.g * 0.26, accent.b * 0.30, 0.96)
	style_button(btn, bg, accent, radius)

static func style_cta_button(btn: Button, col: Color, radius: int = 10) -> void:
	var normal: StyleBoxFlat = make_panel_style(col, col.lightened(0.30), radius, 2)
	var hover: StyleBoxFlat = make_panel_style(col.lightened(0.08), col.lightened(0.38), radius, 2)
	var pressed: StyleBoxFlat = make_panel_style(col.darkened(0.15), col.lightened(0.20), radius, 2)
	var disabled: StyleBoxFlat = make_panel_style(Color(0.22, 0.14, 0.14, 0.85), Color(0.75, 0.25, 0.22, 0.65), radius, 1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

static func style_progress_bar(bar: ProgressBar, bg_col: Color, fill_col: Color, radius: int = 6) -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.border_color = Color(0.25, 0.32, 0.42, 0.65)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)
	var fg: StyleBoxFlat = StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(radius)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
