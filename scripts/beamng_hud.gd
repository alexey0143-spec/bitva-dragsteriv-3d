class_name BeamNGHUD
extends RefCounted

const BG_PANEL: Color = Color(0.07, 0.08, 0.10, 0.84)
const BG_BTN: Color = Color(0.10, 0.11, 0.14, 0.86)
const BG_BTN_HOVER: Color = Color(0.15, 0.17, 0.21, 0.92)
const BG_BTN_PRESSED: Color = Color(0.06, 0.07, 0.09, 0.94)
const BORDER_SUBTLE: Color = Color(1.0, 1.0, 1.0, 0.12)
const BORDER_BRIGHT: Color = Color(1.0, 1.0, 1.0, 0.24)
const ORANGE: Color = Color(1.0, 0.42, 0.0, 1.0)
const ORANGE_DARK: Color = Color(0.76, 0.30, 0.0, 0.94)
const ORANGE_BG: Color = Color(0.24, 0.12, 0.04, 0.92)
const GREEN: Color = Color(0.20, 0.84, 0.40, 1.0)
const RED: Color = Color(0.95, 0.22, 0.18, 1.0)
const BLUE: Color = Color(0.22, 0.64, 1.0, 1.0)
const TEXT_WHITE: Color = Color(0.96, 0.97, 0.99, 1.0)
const TEXT_MUTED: Color = Color(0.62, 0.66, 0.72, 1.0)

static func make_panel(bg: Color = BG_PANEL, border: Color = BORDER_SUBTLE, radius: int = 5, border_w: int = 1, accent_left: int = 0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = accent_left if accent_left > 0 else border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb

static func style_panel(ctrl: Control, bg: Color = BG_PANEL, border: Color = BORDER_SUBTLE, radius: int = 5) -> void:
	ctrl.add_theme_stylebox_override("panel", make_panel(bg, border, radius, 1, 0))

static func style_btn(btn: Button, bg: Color = BG_BTN, border: Color = BORDER_SUBTLE, radius: int = 5) -> void:
	var n: StyleBoxFlat = make_panel(bg, border, radius, 1, 0)
	var h: StyleBoxFlat = make_panel(bg.lightened(0.08), BORDER_BRIGHT, radius, 1, 0)
	var p: StyleBoxFlat = make_panel(BG_BTN_PRESSED, ORANGE, radius, 1, 0)
	var d: StyleBoxFlat = make_panel(Color(0.06, 0.07, 0.09, 0.55), Color(1.0, 1.0, 1.0, 0.06), radius, 1, 0)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", TEXT_WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.46, 0.50, 0.56, 0.85))

static func style_btn_active(btn: Button, accent: Color = ORANGE, radius: int = 5) -> void:
	var bg_a: Color = Color(accent.r * 0.24 + 0.05, accent.g * 0.24 + 0.05, accent.b * 0.24 + 0.06, 0.94)
	var n: StyleBoxFlat = make_panel(bg_a, accent, radius, 1, 3)
	var h: StyleBoxFlat = make_panel(bg_a.lightened(0.08), accent.lightened(0.15), radius, 1, 3)
	var p: StyleBoxFlat = make_panel(accent, accent, radius, 1, 3)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", n)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color.WHITE)

static func style_btn_cta(btn: Button, accent: Color = ORANGE, radius: int = 5) -> void:
	var n: StyleBoxFlat = make_panel(accent, accent.lightened(0.20), radius, 1, 0)
	var h: StyleBoxFlat = make_panel(accent.lightened(0.10), Color.WHITE, radius, 1, 0)
	var p: StyleBoxFlat = make_panel(accent.darkened(0.18), accent, radius, 1, 0)
	var d: StyleBoxFlat = make_panel(Color(0.14, 0.14, 0.16, 0.72), Color(1.0, 1.0, 1.0, 0.10), radius, 1, 0)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.62, 0.90))

static func style_pedal(btn: Button, accent: Color, bg: Color = Color(0.08, 0.09, 0.12, 0.84), radius: int = 6) -> void:
	var n: StyleBoxFlat = make_panel(bg, accent, radius, 2, 0)
	var h: StyleBoxFlat = make_panel(bg.lightened(0.08), accent.lightened(0.15), radius, 2, 0)
	var p: StyleBoxFlat = make_panel(Color(accent.r * 0.55, accent.g * 0.55, accent.b * 0.55, 0.95), Color.WHITE, radius, 2, 0)
	var d: StyleBoxFlat = make_panel(Color(0.06, 0.07, 0.09, 0.52), Color(1.0, 1.0, 1.0, 0.08), radius, 1, 0)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.54, 0.78))


# ==============================================================================
# BeamNG Tacho2 — Круглий процедурний тахометр + передача + швидкість + буст/NOS
# ==============================================================================
class TachoWidget extends Control:
	var rpm: float = 900.0
	var redline: float = 7000.0
	var speed_kmh: int = 0
	var gear_text: String = "1"
	var boost_bar: float = 0.0
	var boost_max: float = 1.0
	var nos_frac: float = 0.0
	var nos_active: bool = false
	var overheat: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(204.0, 204.0)

	func set_data(p_rpm: float, p_redline: float, p_kmh: int, p_gear_txt: String, p_boost: float, p_boost_max: float, p_nos_frac: float, p_nos_on: bool, p_overheat: bool) -> void:
		rpm = p_rpm
		redline = maxf(3000.0, p_redline)
		speed_kmh = p_kmh
		gear_text = p_gear_txt
		boost_bar = p_boost
		boost_max = maxf(0.1, p_boost_max)
		nos_frac = clampf(p_nos_frac, 0.0, 1.0)
		nos_active = p_nos_on
		overheat = p_overheat
		queue_redraw()

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.48
		var center: Vector2 = Vector2(cx, cy)
		var outer_r: float = minf(size.x, size.y) * 0.45

		# Фон циферблату + тонка рамка BeamNG
		draw_circle(center, outer_r, Color(0.06, 0.07, 0.09, 0.86))
		draw_arc(center, outer_r, 0.0, TAU, 56, Color(1.0, 1.0, 1.0, 0.14), 1.5, true)

		var start_a: float = deg_to_rad(135.0)
		var sweep_a: float = deg_to_rad(270.0)
		var arc_r: float = outer_r - 11.0
		var max_disp_rpm: float = maxf(redline * 1.06, 6000.0)
		var rpm_frac: float = clampf(rpm / max_disp_rpm, 0.0, 1.0)
		var red_start_frac: float = clampf((redline * 0.88) / max_disp_rpm, 0.72, 0.94)

		# Темний трек дуги
		draw_arc(center, arc_r, start_a, start_a + sweep_a, 48, Color(1.0, 1.0, 1.0, 0.10), 10.0, true)

		# Червона зона (redline)
		var red_a0: float = start_a + sweep_a * red_start_frac
		var red_a1: float = start_a + sweep_a
		draw_arc(center, arc_r, red_a0, red_a1, 16, Color(0.92, 0.16, 0.12, 0.55), 10.0, true)

		# Заповнення поточних обертів
		if rpm_frac > 0.005:
			var fill_col: Color = BeamNGHUD.ORANGE
			if rpm >= redline * 0.96:
				fill_col = BeamNGHUD.RED
			elif rpm >= redline * 0.86:
				fill_col = Color(1.0, 0.62, 0.12, 1.0)
			draw_arc(center, arc_r, start_a, start_a + sweep_a * rpm_frac, 44, fill_col, 10.0, true)

		# Поділки кожні 1000 RPM
		var max_k: int = int(ceil(max_disp_rpm / 1000.0))
		for k: int in range(0, max_k + 1):
			var kf: float = float(k * 1000) / max_disp_rpm
			if kf > 1.001:
				continue
			var ang: float = start_a + sweep_a * kf
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var is_red: bool = kf >= red_start_frac
			var tick_c: Color = Color(1.0, 0.30, 0.24, 0.92) if is_red else Color(0.88, 0.90, 0.94, 0.72)
			draw_line(center + dir * (arc_r - 8.0), center + dir * (arc_r + 5.0), tick_c, 2.0, true)
			if k % 2 == 0 or max_k <= 9:
				var lbl_pos: Vector2 = center + dir * (arc_r - 19.0) + Vector2(-4.0, 4.0)
				draw_string(font, lbl_pos, "%d" % k, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tick_c)

		# Стрілка тахометра
		var needle_a: float = start_a + sweep_a * rpm_frac
		var n_dir: Vector2 = Vector2(cos(needle_a), sin(needle_a))
		draw_line(center + n_dir * (arc_r - 22.0), center + n_dir * (arc_r + 6.0), Color.WHITE, 2.6, true)

		# Велика передача у центрі
		var gear_col: Color = Color.WHITE
		if rpm >= redline * 0.96:
			gear_col = BeamNGHUD.RED
		elif rpm >= redline * 0.86:
			gear_col = BeamNGHUD.ORANGE
		draw_string(font, Vector2(cx - 28.0, cy - 2.0), gear_text, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 38, gear_col)

		# Цифрова швидкість
		draw_string(font, Vector2(cx - 46.0, cy + 20.0), "%d" % speed_kmh, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 21, Color.WHITE)
		draw_string(font, Vector2(cx - 46.0, cy + 33.0), "км/год", HORIZONTAL_ALIGNMENT_CENTER, 92.0, 11, BeamNGHUD.TEXT_MUTED)

		# Компактна шкала бусту внизу циферблату
		var bar_w: float = outer_r * 1.18
		var bx: float = cx - bar_w * 0.5
		var by: float = cy + 44.0
		var b_frac: float = clampf(boost_bar / boost_max, 0.0, 1.0)
		draw_rect(Rect2(bx, by, bar_w, 6.0), Color(1.0, 1.0, 1.0, 0.12), true)
		if b_frac > 0.01:
			var b_col: Color = BeamNGHUD.RED if overheat else BeamNGHUD.ORANGE
			draw_rect(Rect2(bx, by, bar_w * b_frac, 6.0), b_col, true)
		var boost_psi: float = boost_bar * 14.5038
		draw_string(font, Vector2(bx, by + 18.0), "BOOST %.2f BAR (%.0f PSI)" % [boost_bar, boost_psi], HORIZONTAL_ALIGNMENT_CENTER, bar_w, 10, BeamNGHUD.TEXT_MUTED)

		# Смужка NOS під бустом
		var ny: float = by + 23.0
		draw_rect(Rect2(bx, ny, bar_w, 5.0), Color(1.0, 1.0, 1.0, 0.10), true)
		if nos_frac > 0.005:
			var nos_col: Color = Color(0.28, 0.84, 1.0, 1.0) if nos_active else Color(0.18, 0.54, 0.88, 0.88)
			draw_rect(Rect2(bx, ny, bar_w * nos_frac, 5.0), nos_col, true)


# ==============================================================================
# BeamNG Pedals & Engine — Компактний віджет педалей, буксу та перегріву мотора
# ==============================================================================
class PedalsEngineWidget extends Control:
	var throttle: float = 0.0
	var clutch: float = 0.0
	var slip: float = 0.0
	var heat: float = 0.0
	var wheelie_deg: float = 0.0
	var blink_phase: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(168.0, 108.0)

	func set_data(p_thr: float, p_cl: float, p_slip: float, p_heat: float, p_wheelie_deg: float, dt: float) -> void:
		throttle = clampf(p_thr, 0.0, 1.0)
		clutch = clampf(p_cl, 0.0, 1.0)
		slip = clampf(p_slip, 0.0, 1.0)
		heat = clampf(p_heat, 0.0, 1.0)
		wheelie_deg = p_wheelie_deg
		blink_phase += dt * 10.0
		queue_redraw()

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		var warn_blink: bool = heat > 0.25 and sin(blink_phase) > 0.0
		var border_c: Color = BeamNGHUD.RED if warn_blink else BeamNGHUD.BORDER_SUBTLE
		draw_rect(rect, BeamNGHUD.BG_PANEL, true)
		draw_rect(rect, border_c, false, 1.5 if warn_blink else 1.0)

		# Заголовок
		var hdr: String = "ПЕДАЛІ / ДВИГУН"
		var hdr_c: Color = BeamNGHUD.TEXT_MUTED
		if heat > 0.25:
			hdr = "ПЕРЕДУВ! (-%d%%)" % int(heat * 40.0)
			hdr_c = BeamNGHUD.RED if warn_blink else BeamNGHUD.ORANGE
		elif wheelie_deg > 4.0:
			hdr = "ВІЛЛІ %.0f°" % wheelie_deg
			hdr_c = BeamNGHUD.ORANGE
		elif slip > 0.16:
			hdr = "БУКС ШИН!"
			hdr_c = Color(1.0, 0.72, 0.18, 1.0)
		draw_string(font, Vector2(8.0, 16.0), hdr, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, 11, hdr_c)

		# 4 вертикальні шкали
		var labels: Array[String] = ["ГАЗ", "ЗЧП", "БУКС", "ДВГ"]
		var vals: Array[float] = [throttle, clutch, clampf(slip * 1.6, 0.0, 1.0), clampf(heat, 0.0, 1.0)]
		var slip_col: Color = BeamNGHUD.RED if slip > 0.30 else BeamNGHUD.ORANGE
		var heat_col: Color = (BeamNGHUD.RED if warn_blink else BeamNGHUD.ORANGE) if heat > 0.25 else Color(0.65, 0.70, 0.76, 0.85)
		var cols: Array[Color] = [BeamNGHUD.GREEN, BeamNGHUD.BLUE, slip_col, heat_col]

		var col_w: float = (size.x - 20.0) / 4.0
		var bar_top: float = 24.0
		var bar_h: float = size.y - 44.0
		for i: int in range(4):
			var bx: float = 10.0 + float(i) * col_w + 6.0
			var bw: float = col_w - 12.0
			draw_rect(Rect2(bx, bar_top, bw, bar_h), Color(1.0, 1.0, 1.0, 0.08), true)
			var fh: float = bar_h * vals[i]
			if fh > 1.0:
				draw_rect(Rect2(bx, bar_top + bar_h - fh, bw, fh), cols[i], true)
			draw_string(font, Vector2(10.0 + float(i) * col_w, size.y - 5.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, col_w, 10, BeamNGHUD.TEXT_MUTED)


# ==============================================================================
# BeamNG Garage Specs — Інженерна таблиця характеристик із горизонтальними смугами
# ==============================================================================
class GarageSpecsWidget extends Control:
	var rows: Array[Dictionary] = []
	var footer_text: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(360.0, 148.0)

	func set_specs(hp: float, torque_nm: float, boost_max: float, safe_boost: float, weight_kg: float, grip: float, gears: int, redline: float, nos_hp: float, dist_lbl: String, best_s: String) -> void:
		var overboost: bool = boost_max > safe_boost + 0.05
		var block_col: Color = BeamNGHUD.RED if overboost else BeamNGHUD.GREEN
		var boost_col: Color = BeamNGHUD.RED if overboost else BeamNGHUD.ORANGE
		rows = [
			{"label": "ПОТУЖНІСТЬ", "val": "%.0f к.с." % hp, "frac": clampf(hp / 2200.0, 0.04, 1.0), "col": BeamNGHUD.ORANGE},
			{"label": "КРУТНИЙ МОМЕНТ", "val": "%.0f Нм" % torque_nm, "frac": clampf(torque_nm / 2400.0, 0.04, 1.0), "col": Color(1.0, 0.62, 0.14, 1.0)},
			{"label": "НАДДУВ", "val": "%.1f / %.1f Bar" % [boost_max, safe_boost], "frac": clampf(boost_max / 3.5, 0.0, 1.0), "col": boost_col},
			{"label": "МАСА", "val": "%.0f кг" % weight_kg, "frac": clampf(1.0 - (weight_kg - 650.0) / 1450.0, 0.08, 1.0), "col": Color(0.68, 0.74, 0.82, 1.0)},
			{"label": "ЗАЧІП ШИН", "val": "%.2fx" % grip, "frac": clampf((grip - 0.7) / 2.5, 0.06, 1.0), "col": BeamNGHUD.BLUE},
			{"label": "МІЦНІСТЬ БЛОКУ", "val": "до %.1f Bar" % safe_boost, "frac": clampf(safe_boost / 3.5, 0.08, 1.0), "col": block_col}
		]
		var nos_s: String = ("+%.0f" % nos_hp) if nos_hp > 0.0 else "немає"
		footer_text = "КПП: %d-ст.  •  Відсічка: %.0f RPM  •  NOS: %s  •  Рекорд (%s): %s" % [gears, redline, nos_s, dist_lbl, best_s]
		queue_redraw()

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var row_h: float = 20.0
		var lbl_w: float = 122.0
		var val_w: float = 96.0
		var bar_x: float = lbl_w + 4.0
		var bar_w: float = maxf(60.0, size.x - lbl_w - val_w - 12.0)

		for i: int in range(rows.size()):
			var r: Dictionary = rows[i]
			var y: float = 4.0 + float(i) * row_h
			draw_string(font, Vector2(2.0, y + 13.0), str(r["label"]), HORIZONTAL_ALIGNMENT_LEFT, lbl_w, 11, BeamNGHUD.TEXT_MUTED)
			draw_rect(Rect2(bar_x, y + 4.0, bar_w, 9.0), Color(1.0, 1.0, 1.0, 0.08), true)
			var frac: float = float(r["frac"])
			if frac > 0.005:
				draw_rect(Rect2(bar_x, y + 4.0, bar_w * frac, 9.0), r["col"] as Color, true)
			draw_string(font, Vector2(bar_x + bar_w + 6.0, y + 13.0), str(r["val"]), HORIZONTAL_ALIGNMENT_RIGHT, val_w, 12, BeamNGHUD.TEXT_WHITE)

		var fy: float = 4.0 + float(rows.size()) * row_h + 14.0
		draw_line(Vector2(2.0, fy - 14.0), Vector2(size.x - 2.0, fy - 14.0), BeamNGHUD.BORDER_SUBTLE, 1.0)
		draw_string(font, Vector2(2.0, fy), footer_text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 4.0, 11, BeamNGHUD.TEXT_MUTED)
