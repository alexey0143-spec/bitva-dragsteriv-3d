extends RefCounted

const DRAG_THRESHOLD_PX: int = 14
const SCROLLBAR_THICKNESS: float = 20.0
const ORANGE: Color = Color(1.0, 0.42, 0.0, 1.0)
const ORANGE_BRIGHT: Color = Color(1.0, 0.56, 0.18, 1.0)
const TRACK_BG: Color = Color(0.08, 0.09, 0.11, 0.92)
const TRACK_BORDER: Color = Color(1.0, 1.0, 1.0, 0.14)

static var _grabber_tex: ImageTexture = null
static var _grabber_hl_tex: ImageTexture = null

static func setup_mobile_scroll(sc: ScrollContainer) -> void:
	if sc == null:
		return
	sc.scroll_deadzone = DRAG_THRESHOLD_PX
	sc.follow_focus = false

	var vbar: VScrollBar = sc.get_v_scroll_bar()
	if vbar != null:
		vbar.custom_minimum_size = Vector2(SCROLLBAR_THICKNESS, 0.0)
		_style_scrollbar(vbar)

	var hbar: HScrollBar = sc.get_h_scroll_bar()
	if hbar != null:
		hbar.custom_minimum_size = Vector2(0.0, SCROLLBAR_THICKNESS)
		_style_scrollbar(hbar)

	for ch: Node in sc.get_children():
		if ch is ScrollBar:
			continue
		apply_pass_filter_recursive(ch)
		if not ch.child_entered_tree.is_connected(_on_scroll_child_added):
			ch.child_entered_tree.connect(_on_scroll_child_added)

static func _on_scroll_child_added(node: Node) -> void:
	apply_pass_filter_recursive(node)

static func apply_pass_filter_recursive(node: Node) -> void:
	if node == null or node is ScrollBar or node is HSlider:
		return
	if node is Control:
		var ctrl: Control = node as Control
		if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for ch: Node in node.get_children():
		apply_pass_filter_recursive(ch)

static func _style_scrollbar(bar: ScrollBar) -> void:
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = TRACK_BG
	track.border_color = TRACK_BORDER
	track.set_border_width_all(1)
	track.set_corner_radius_all(8)
	track.content_margin_left = 3.0
	track.content_margin_right = 3.0
	track.content_margin_top = 3.0
	track.content_margin_bottom = 3.0

	var grab: StyleBoxFlat = StyleBoxFlat.new()
	grab.bg_color = ORANGE
	grab.set_corner_radius_all(7)
	grab.content_margin_left = 2.0
	grab.content_margin_right = 2.0
	grab.content_margin_top = 2.0
	grab.content_margin_bottom = 2.0

	var grab_hl: StyleBoxFlat = StyleBoxFlat.new()
	grab_hl.bg_color = ORANGE_BRIGHT
	grab_hl.set_corner_radius_all(7)
	grab_hl.content_margin_left = 2.0
	grab_hl.content_margin_right = 2.0
	grab_hl.content_margin_top = 2.0
	grab_hl.content_margin_bottom = 2.0

	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hl)
	bar.add_theme_stylebox_override("grabber_pressed", grab_hl)

static func _get_grabber_tex(highlight: bool) -> ImageTexture:
	if highlight and _grabber_hl_tex != null:
		return _grabber_hl_tex
	if not highlight and _grabber_tex != null:
		return _grabber_tex

	var sz: int = 32
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center: float = float(sz) * 0.5
	var r_outer: float = 14.5
	var r_inner: float = 11.0
	var fill_col: Color = ORANGE_BRIGHT if highlight else ORANGE
	var rim_col: Color = Color(1.0, 1.0, 1.0, 0.92)
	for y: int in range(sz):
		for x: int in range(sz):
			var dx: float = float(x) + 0.5 - center
			var dy: float = float(y) + 0.5 - center
			var d: float = sqrt(dx * dx + dy * dy)
			if d <= r_inner:
				img.set_pixel(x, y, fill_col)
			elif d <= r_outer:
				var a: float = clampf((r_outer - d) * 1.4, 0.0, 1.0)
				img.set_pixel(x, y, Color(rim_col.r, rim_col.g, rim_col.b, a))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	if highlight:
		_grabber_hl_tex = tex
	else:
		_grabber_tex = tex
	return tex

static func style_mobile_slider(sl: HSlider) -> void:
	if sl == null:
		return
	sl.custom_minimum_size = Vector2(sl.custom_minimum_size.x, 48.0)

	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = TRACK_BG
	track.border_color = TRACK_BORDER
	track.set_border_width_all(1)
	track.set_corner_radius_all(6)
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = ORANGE
	fill.set_corner_radius_all(6)
	fill.content_margin_top = 6.0
	fill.content_margin_bottom = 6.0

	var fill_hl: StyleBoxFlat = StyleBoxFlat.new()
	fill_hl.bg_color = ORANGE_BRIGHT
	fill_hl.set_corner_radius_all(6)
	fill_hl.content_margin_top = 6.0
	fill_hl.content_margin_bottom = 6.0

	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_hl)
	sl.add_theme_icon_override("grabber", _get_grabber_tex(false))
	sl.add_theme_icon_override("grabber_highlight", _get_grabber_tex(true))
