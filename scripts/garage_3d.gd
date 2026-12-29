extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const UITheme = preload("res://scripts/ui_theme.gd")
const BeamNG = preload("res://scripts/beamng_hud.gd")

@onready var studio_root: Node3D = $StudioRoot
@onready var car_anchor: CarAssembler3D = $CarAnchor
@onready var cam_pivot: Node3D = $CameraPivot
@onready var cam: Camera3D = $CameraPivot/Camera3D

@onready var top_bar: PanelContainer = $UI/Root/TopBar
@onready var tier_badge: Label = $UI/Root/TopBar/TopHBox/TierBadge
@onready var car_title_lbl: Label = $UI/Root/TopBar/TopHBox/CarTitleLabel
@onready var tourney_badge: Label = $UI/Root/TopBar/TopHBox/TourneyBadge
@onready var money_lbl: Label = $UI/Root/TopBar/TopHBox/MoneyLabel

@onready var xray_btn: Button = $UI/Root/ToolsBar/XRayBtn
@onready var cam_reset_btn: Button = $UI/Root/ToolsBar/CamResetBtn
@onready var zoom_in_btn: Button = $UI/Root/ToolsBar/ZoomInBtn
@onready var zoom_out_btn: Button = $UI/Root/ToolsBar/ZoomOutBtn

@onready var left_bottom: VBoxContainer = $UI/Root/LeftBottom
@onready var stats_box: PanelContainer = $UI/Root/LeftBottom/StatsBox
@onready var hp_bar: ProgressBar = $UI/Root/LeftBottom/StatsBox/StatsVBox/HpBarRow/HpBar
@onready var grip_bar: ProgressBar = $UI/Root/LeftBottom/StatsBox/StatsVBox/HpBarRow/GripBar
@onready var stats_lbl: Label = $UI/Root/LeftBottom/StatsBox/StatsVBox/StatsLabel
@onready var warn_lbl: Label = $UI/Root/LeftBottom/StatsBox/StatsVBox/WarningsLabel
@onready var race_btn: Button = $UI/Root/LeftBottom/RaceBtn

@onready var right_panel: PanelContainer = $UI/Root/RightPanel
@onready var tab_parts: Button = $UI/Root/RightPanel/RightVBox/TabsBar/TabParts
@onready var tab_tuning: Button = $UI/Root/RightPanel/RightVBox/TabsBar/TabTuning
@onready var tab_cars: Button = $UI/Root/RightPanel/RightVBox/TabsBar/TabCars
@onready var tab_tourneys: Button = $UI/Root/RightPanel/RightVBox/TabsBar/TabTourneys
@onready var sub_bar: GridContainer = $UI/Root/RightPanel/RightVBox/SubBar
@onready var content_vbox: VBoxContainer = $UI/Root/RightPanel/RightVBox/Scroll/ContentVBox

var orbit_yaw: float = 0.65
var orbit_pitch: float = -0.24
var orbit_dist: float = 5.5
var target_pivot_pos: Vector3 = Vector3(0.45, 0.72, 0.0)
var dragging: bool = false
var drag_touch_idx: int = -1
var auto_rotate: bool = true

var active_tab: String = "parts"
var active_part_cat: String = "engine"
var xray_enabled: bool = false
var active_boost_filter: String = "all"
var dist_buttons: Array[Button] = []
var map_buttons: Array[Button] = []
var specs_widget: BeamNG.GarageSpecsWidget = null

func _ready() -> void:
	sub_bar.columns = 5
	_build_3d_showroom_props()
	_build_menu_button()
	_build_distance_selector()
	_build_map_selector()
	_apply_static_ui_theme()

	xray_btn.pressed.connect(_on_toggle_xray)
	cam_reset_btn.pressed.connect(_reset_camera)
	zoom_in_btn.pressed.connect(_on_zoom_in)
	zoom_out_btn.pressed.connect(_on_zoom_out)
	race_btn.pressed.connect(_on_start_race)

	tab_parts.pressed.connect(_switch_tab.bind("parts"))
	tab_tuning.pressed.connect(_switch_tab.bind("tuning"))
	tab_cars.pressed.connect(_switch_tab.bind("cars"))
	tab_tourneys.pressed.connect(_switch_tab.bind("tourneys"))

	_build_category_buttons()
	_refresh_all(true)

func _build_menu_button() -> void:
	var top_hbox: HBoxContainer = tier_badge.get_parent() as HBoxContainer
	if top_hbox == null:
		return
	var mbtn: Button = Button.new()
	mbtn.name = "BackMenuBtn"
	mbtn.text = "← МЕНЮ"
	mbtn.custom_minimum_size = Vector2(88.0, 32.0)
	mbtn.add_theme_font_size_override("font_size", 13)
	BeamNG.style_btn(mbtn, BeamNG.BG_BTN, BeamNG.BORDER_BRIGHT, 5)
	mbtn.pressed.connect(_on_back_to_menu)
	top_hbox.add_child(mbtn)
	top_hbox.move_child(mbtn, 0)

func _on_back_to_menu() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")

func _build_distance_selector() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var cap: Label = Label.new()
	cap.text = "Дистанція:"
	cap.add_theme_font_size_override("font_size", 14)
	cap.add_theme_color_override("font_color", Color(0.75, 0.85, 0.96, 1.0))
	row.add_child(cap)
	dist_buttons.clear()
	for d_var: Variant in GameData.RACE_DISTANCES:
		if d_var is Dictionary:
			var dd: Dictionary = d_var as Dictionary
			var dm: float = float(dd["meters"])
			var dbtn: Button = Button.new()
			dbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dbtn.custom_minimum_size = Vector2(0.0, 32.0)
			dbtn.add_theme_font_size_override("font_size", 14)
			dbtn.text = str(dd["label"])
			dbtn.pressed.connect(_on_select_distance.bind(dm))
			row.add_child(dbtn)
			dist_buttons.append(dbtn)
	left_bottom.add_child(row)
	left_bottom.move_child(row, 1)

func _on_select_distance(dist_m: float) -> void:
	GameManager.set_selected_distance(dist_m)
	_refresh_all(false)

func _refresh_distance_buttons() -> void:
	var cur_d: float = GameManager.selected_distance_m
	for i: int in range(dist_buttons.size()):
		var dd: Dictionary = GameData.RACE_DISTANCES[i] as Dictionary
		var dm: float = float(dd["meters"])
		var b: Button = dist_buttons[i]
		if is_equal_approx(cur_d, dm):
			BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
		else:
			BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)

func _build_map_selector() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var cap: Label = Label.new()
	cap.text = "Траса:"
	cap.add_theme_font_size_override("font_size", 13)
	cap.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
	row.add_child(cap)
	map_buttons.clear()
	for m_var: Variant in GameData.RACE_MAPS:
		if m_var is Dictionary:
			var md: Dictionary = m_var as Dictionary
			var mid: String = str(md["id"])
			var mbtn: Button = Button.new()
			mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mbtn.custom_minimum_size = Vector2(0.0, 30.0)
			mbtn.add_theme_font_size_override("font_size", 13)
			mbtn.text = str(md["short"])
			mbtn.tooltip_text = str(md["name"])
			mbtn.pressed.connect(_on_select_map.bind(mid))
			row.add_child(mbtn)
			map_buttons.append(mbtn)
	left_bottom.add_child(row)
	left_bottom.move_child(row, 2)

func _on_select_map(map_id: String) -> void:
	GameManager.set_selected_map(map_id)
	_refresh_all(false)

func _refresh_map_buttons() -> void:
	var cur_m: String = GameManager.selected_map_id
	for i: int in range(map_buttons.size()):
		var md: Dictionary = GameData.RACE_MAPS[i] as Dictionary
		var mid: String = str(md["id"])
		var b: Button = map_buttons[i]
		if cur_m == mid:
			BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
		else:
			BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)

func _build_3d_showroom_props() -> void:
	var pillar_mat: StandardMaterial3D = StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.12, 0.14, 0.18)
	pillar_mat.metallic = 0.55
	pillar_mat.roughness = 0.35

	var neon_cyan: StandardMaterial3D = StandardMaterial3D.new()
	neon_cyan.albedo_color = Color(0.22, 0.86, 1.0)
	neon_cyan.emission_enabled = true
	neon_cyan.emission = Color(0.18, 0.78, 1.0)
	neon_cyan.emission_energy_multiplier = 2.0

	var softbox_mat: StandardMaterial3D = StandardMaterial3D.new()
	softbox_mat.albedo_color = Color(0.96, 0.98, 1.0)
	softbox_mat.emission_enabled = true
	softbox_mat.emission = Color(0.92, 0.95, 1.0)
	softbox_mat.emission_energy_multiplier = 1.6

	for z_off: float in [-1.8, 1.8]:
		_add_studio_box(Vector3(0.0, 4.4, z_off), Vector3(5.6, 0.08, 1.15), softbox_mat)
		_add_studio_box(Vector3(0.0, 4.47, z_off), Vector3(5.8, 0.06, 1.30), pillar_mat)

	for i: int in range(6):
		var ang: float = PI * 0.70 + float(i) * (PI * 0.32)
		var px: float = cos(ang) * 9.5
		var pz: float = sin(ang) * 9.5
		_add_studio_box(Vector3(px, 2.2, pz), Vector3(0.55, 4.4, 0.55), pillar_mat)
		_add_studio_box(Vector3(px * 0.96, 2.2, pz * 0.96), Vector3(0.09, 3.8, 0.09), neon_cyan)

func _add_studio_box(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	studio_root.add_child(mi)

func _apply_static_ui_theme() -> void:
	BeamNG.style_panel(top_bar, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_panel(stats_box, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_panel(right_panel, Color(0.07, 0.08, 0.10, 0.88), BeamNG.BORDER_SUBTLE, 5)

	tier_badge.add_theme_color_override("font_color", BeamNG.ORANGE)
	car_title_lbl.add_theme_color_override("font_color", BeamNG.TEXT_WHITE)
	tourney_badge.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
	money_lbl.add_theme_color_override("font_color", BeamNG.TEXT_WHITE)

	BeamNG.style_btn(cam_reset_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_btn(zoom_in_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_btn(zoom_out_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_btn_cta(race_btn, BeamNG.ORANGE, 5)

	# Замінюємо старі 2 смужки і текст на інженерну таблицю характеристик BeamNG
	var stats_vbox: VBoxContainer = stats_lbl.get_parent() as VBoxContainer
	var hp_row: Control = hp_bar.get_parent() as Control
	if hp_row != null:
		hp_row.visible = false
	stats_lbl.visible = false
	if stats_vbox != null and specs_widget == null:
		specs_widget = BeamNG.GarageSpecsWidget.new()
		specs_widget.name = "BeamNGGarageSpecs"
		specs_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_vbox.add_child(specs_widget)
		stats_vbox.move_child(specs_widget, 0)

	_refresh_tab_styles()

func _refresh_tab_styles() -> void:
	var tabs: Array[Dictionary] = [
		{"id": "parts", "btn": tab_parts},
		{"id": "tuning", "btn": tab_tuning},
		{"id": "cars", "btn": tab_cars},
		{"id": "tourneys", "btn": tab_tourneys}
	]
	for item: Dictionary in tabs:
		var tid: String = str(item["id"])
		var b: Button = item["btn"] as Button
		if tid == active_tab:
			BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
			b.modulate = Color(1.0, 1.0, 1.0)
		else:
			BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
			b.modulate = Color(0.84, 0.87, 0.92)

func _on_zoom_in() -> void:
	orbit_dist = clampf(orbit_dist - 0.7, 1.35, 9.5)

func _on_zoom_out() -> void:
	orbit_dist = clampf(orbit_dist + 0.7, 1.35, 9.5)

func _on_start_race() -> void:
	if not GameManager.start_selected_tournament():
		_refresh_all(false)
		return
	get_tree().change_scene_to_file("res://scenes/race_3d.tscn")

func _build_category_buttons() -> void:
	for c: Node in sub_bar.get_children():
		sub_bar.remove_child(c)
		c.queue_free()
	var short_names: Dictionary = {
		"engine": "Двигун",
		"block": "Блок",
		"pistons": "Поршні",
		"valves": "Клапани",
		"turbo": "Наддув",
		"nos": "NOS",
		"gearbox": "КПП",
		"tires": "Гума",
		"chassis": "Шасі"
	}
	for cat: String in GameData.PART_CATEGORIES:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0.0, 32.0)
		btn.add_theme_font_size_override("font_size", 12)
		var label_txt: String = str(short_names.get(cat, cat))
		btn.text = label_txt
		if cat == active_part_cat:
			BeamNG.style_btn_active(btn, BeamNG.ORANGE, 4)
		else:
			BeamNG.style_btn(btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_select_part_category.bind(cat))
		sub_bar.add_child(btn)

func _is_in_orbit_area(pos: Vector2) -> bool:
	if right_panel.get_global_rect().has_point(pos):
		return false
	if top_bar.get_global_rect().has_point(pos):
		return false
	if left_bottom.get_global_rect().has_point(pos):
		return false
	return pos.y > 120.0

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed and drag_touch_idx == -1 and _is_in_orbit_area(te.position):
			dragging = true
			drag_touch_idx = te.index
			auto_rotate = false
		elif not te.pressed and te.index == drag_touch_idx:
			dragging = false
			drag_touch_idx = -1
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		if dragging and de.index == drag_touch_idx:
			orbit_yaw -= de.relative.x * 0.0085
			orbit_pitch = clampf(orbit_pitch - de.relative.y * 0.0065, -1.15, -0.05)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _is_in_orbit_area(mb.position):
				dragging = true
				auto_rotate = false
			elif not mb.pressed:
				dragging = false
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			orbit_dist = clampf(orbit_dist - 0.45, 1.35, 9.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			orbit_dist = clampf(orbit_dist + 0.45, 1.35, 9.5)
	elif event is InputEventMouseMotion and dragging and drag_touch_idx == -1:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		orbit_yaw -= mm.relative.x * 0.0075
		orbit_pitch = clampf(orbit_pitch - mm.relative.y * 0.0055, -1.15, -0.05)

func _process(delta: float) -> void:
	if auto_rotate and not xray_enabled:
		orbit_yaw += delta * 0.18
	cam_pivot.position = cam_pivot.position.lerp(target_pivot_pos, clampf(delta * 6.0, 0.0, 1.0))
	cam_pivot.rotation.y = lerp_angle(cam_pivot.rotation.y, orbit_yaw, clampf(delta * 10.0, 0.0, 1.0))
	cam_pivot.rotation.x = lerpf(cam_pivot.rotation.x, orbit_pitch, clampf(delta * 10.0, 0.0, 1.0))
	cam.position.z = lerpf(cam.position.z, orbit_dist, clampf(delta * 8.0, 0.0, 1.0))

func _switch_tab(tab_name: String) -> void:
	active_tab = tab_name
	sub_bar.visible = (tab_name == "parts")
	_refresh_tab_styles()
	if tab_name != "parts":
		xray_enabled = false
		car_anchor.set_xray_mode(false, "")
		_reset_camera()
	_refresh_all(false)

func _select_part_category(cat: String) -> void:
	active_part_cat = cat
	xray_enabled = true
	auto_rotate = false
	_build_category_buttons()
	car_anchor.set_xray_mode(true, cat)
	_focus_on_category(cat)
	_refresh_all(false)

func _on_toggle_xray() -> void:
	xray_enabled = not xray_enabled
	if xray_enabled:
		auto_rotate = false
		car_anchor.set_xray_mode(true, active_part_cat)
		_focus_on_category(active_part_cat)
	else:
		car_anchor.set_xray_mode(false, "")
		_reset_camera()
	_update_xray_btn_style()

func _update_xray_btn_style() -> void:
	xray_btn.text = "X-RAY: УВІМК" if xray_enabled else "X-RAY: ВИМК"
	if xray_enabled:
		BeamNG.style_btn_active(xray_btn, BeamNG.ORANGE, 5)
	else:
		BeamNG.style_btn(xray_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)

func _focus_on_category(cat: String) -> void:
	var focus_pt: Vector3 = car_anchor.get_focus_world_pos(cat)
	target_pivot_pos = focus_pt + Vector3(0.22, 0.0, 0.0)
	match cat:
		"engine":
			orbit_dist = 2.35
			orbit_yaw = 0.78
			orbit_pitch = -0.34
		"pistons":
			orbit_dist = 1.85
			orbit_yaw = 1.08
			orbit_pitch = -0.26
		"valves":
			orbit_dist = 1.75
			orbit_yaw = 0.85
			orbit_pitch = -0.52
		"block":
			orbit_dist = 2.15
			orbit_yaw = 0.92
			orbit_pitch = -0.30
		"turbo":
			orbit_dist = 2.45
			orbit_yaw = 0.68
			orbit_pitch = -0.34
		"nos", "chassis":
			orbit_dist = 3.25 if cat == "chassis" else 2.65
			orbit_yaw = 2.45
			orbit_pitch = -0.30
		"gearbox":
			orbit_dist = 2.45
			orbit_yaw = 1.45
			orbit_pitch = -0.22
		"tires":
			orbit_dist = 2.55
			orbit_yaw = 1.65
			orbit_pitch = -0.15

func _reset_camera() -> void:
	var is_dragster: bool = (GameManager.current_car_id == "top_fuel")
	target_pivot_pos = Vector3(0.6, 0.75, 0.0)
	orbit_dist = 7.8 if is_dragster else 5.5
	orbit_yaw = 0.65
	orbit_pitch = -0.24
	auto_rotate = not xray_enabled

func _format_hp_corridor(min_h: int, max_h: int) -> String:
	if min_h <= 0 and max_h >= 90000:
		return "Без обмежень"
	if min_h <= 0:
		return "до %d к.с." % max_h
	if max_h >= 90000:
		return "від %d к.с." % min_h
	return "%d–%d к.с." % [min_h, max_h]

func _refresh_all(rebuild_3d: bool) -> void:
	var specs: Dictionary = GameManager.compile_specs()
	var tourney: Dictionary = GameManager.get_selected_tournament()

	if rebuild_3d:
		car_anchor.build_car(specs)
		if xray_enabled:
			car_anchor.set_xray_mode(true, active_part_cat)
		elif GameManager.current_car_id == "top_fuel":
			orbit_dist = 7.8

	var dist_lbl: String = GameData.format_distance_label(GameManager.selected_distance_m)
	var map_dict: Dictionary = GameData.get_map_by_id(GameManager.selected_map_id)
	tier_badge.text = "[ ТИР %d ]" % int(specs["tier"])
	car_title_lbl.text = "%s (%.1fL)" % [str(specs["car_name"]), float(specs["disp_l"])]
	tourney_badge.text = "%s • %s • %s" % [str(tourney["name"]), dist_lbl, str(map_dict["short"])]
	money_lbl.text = "$%d" % GameManager.money
	_update_xray_btn_style()
	_refresh_distance_buttons()
	_refresh_map_buttons()

	var cur_hp: float = float(specs["hp"])
	var best_t: float = float(specs["best_time"])
	var nos_hp: float = float(specs["nos_hp"])
	var best_s: String = ("%.2f с" % best_t) if best_t > 0.0 else "--"
	var peak_tq: float = float(specs["peak_na_torque_nm"]) * (1.0 + float(specs["boost_max"]) * float(specs["boost_eff"]))
	if specs_widget != null:
		specs_widget.set_specs(
			cur_hp,
			peak_tq,
			float(specs["boost_max"]),
			float(specs["max_safe_boost"]),
			float(specs["weight"]),
			float(specs["grip"]),
			int(specs["gears"]),
			float(specs["redline"]),
			nos_hp,
			dist_lbl,
			best_s
		)

	var warns: Array = specs["warnings"] as Array
	if warns.is_empty():
		warn_lbl.modulate = BeamNG.GREEN
		warn_lbl.text = "Стан вузлів: OK — конфігурація збалансована."
	else:
		warn_lbl.modulate = BeamNG.ORANGE
		warn_lbl.text = "\n".join(PackedStringArray(warns))

	var min_hp_req: float = float(tourney.get("min_hp", 0))
	var max_hp_req: float = float(tourney.get("max_hp", 99999))
	var tid_cur: String = str(tourney["id"])
	var fee_req: int = int(tourney.get("entry_fee", 0))
	var rnds_total: int = int(tourney.get("rounds", 1))
	var already_paid: bool = GameManager.tournament_fee_paid and GameManager.active_tournament_id == tid_cur
	if cur_hp < min_hp_req:
		race_btn.disabled = true
		race_btn.text = "МІНІМУМ %d к.с. ДЛЯ ЦЬОГО ТУРНІРУ!" % int(min_hp_req)
	elif cur_hp > max_hp_req:
		race_btn.disabled = true
		race_btn.text = "ЛІМІТ %d к.с. ПЕРЕВИЩЕНО!" % int(max_hp_req)
	elif fee_req > 0 and not already_paid and GameManager.money < fee_req:
		race_btn.disabled = true
		race_btn.text = "НЕДОСТАТНЬО КОШТІВ (Внесок: $%d)" % fee_req
	else:
		race_btn.disabled = false
		if tid_cur == "free":
			race_btn.text = "НА СТАРТ (%s)  •  Вільний заїзд ($0)  ->" % dist_lbl
		elif already_paid:
			race_btn.text = "ПРОДОВЖИТИ ТУРНІР (%s)  •  Раунд %d/%d  ->" % [dist_lbl, GameManager.tournament_round, rnds_total]
		else:
			race_btn.text = "УВІЙТИ В ТУРНІР (%s)  •  Внесок $%d (%d суперн.)  ->" % [dist_lbl, fee_req, rnds_total]

	_rebuild_right_list(specs)

func _on_buy_part(cat: String, pid: String) -> void:
	GameManager.buy_or_equip_part(cat, pid)
	if xray_enabled and cat == "turbo":
		_focus_on_category("turbo")
	_refresh_all(true)

func _on_set_boost_filter(flt: String) -> void:
	active_boost_filter = flt
	_refresh_all(false)

func _on_select_paint(idx: int) -> void:
	GameManager.set_paint_index(idx)
	_refresh_all(true)

func _on_final_drive_changed(v: float, lbl: Label) -> void:
	var tuning: Dictionary = GameManager.get_current_config()["tuning"] as Dictionary
	GameManager.set_tuning(v, float(tuning["tire_psi"]))
	lbl.text = "Головна пара КПП: %.2f" % v

func _on_tire_psi_changed(v: float, lbl: Label) -> void:
	var tuning: Dictionary = GameManager.get_current_config()["tuning"] as Dictionary
	GameManager.set_tuning(float(tuning["final_drive"]), v)
	lbl.text = "Тиск у задніх шинах: %.1f PSI" % v

func _on_reset_tuning() -> void:
	GameManager.reset_tuning_to_default()
	_refresh_all(false)

func _on_reset_all() -> void:
	GameManager.reset_all()
	_reset_camera()
	_refresh_all(true)

func _on_select_car(cid: String) -> void:
	GameManager.buy_or_select_car(cid)
	_reset_camera()
	_refresh_all(true)

func _on_select_tourney(tid: String) -> void:
	if GameManager.selected_tournament_id != tid:
		GameManager.forfeit_or_lose_tournament()
	GameManager.selected_tournament_id = tid
	GameManager.save_game()
	_refresh_all(false)

func _matches_boost_filter(p: Dictionary) -> bool:
	if active_boost_filter == "all":
		return true
	var btype: String = str(p.get("type", "na"))
	if btype == "na":
		return true
	if active_boost_filter == "turbo":
		return btype == "turbo"
	if active_boost_filter == "centrifugal":
		return btype == "centrifugal"
	if active_boost_filter == "positive":
		return btype == "screw" or btype == "roots"
	return true

func _make_card_button(title: String, subtitle: String, badge_text: String, state_kind: String, disabled_flag: bool) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(0.0, 66.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 14)
	if subtitle.is_empty():
		btn.text = "%s\n%s" % [title, badge_text]
	else:
		btn.text = "%s   [%s]\n%s" % [title, badge_text, subtitle]

	if state_kind == "equipped":
		BeamNG.style_btn_active(btn, BeamNG.ORANGE, 5)
		btn.add_theme_color_override("font_disabled_color", Color.WHITE)
	elif state_kind == "owned":
		BeamNG.style_btn(btn, Color(0.11, 0.13, 0.17, 0.90), BeamNG.BORDER_BRIGHT, 5)
	elif state_kind == "affordable":
		BeamNG.style_btn(btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	else:
		BeamNG.style_btn(btn, Color(0.06, 0.07, 0.09, 0.68), Color(1.0, 1.0, 1.0, 0.06), 5)
		btn.add_theme_color_override("font_disabled_color", Color(0.46, 0.50, 0.56, 0.85))
	btn.disabled = disabled_flag
	return btn

func _rebuild_right_list(specs: Dictionary) -> void:
	for c: Node in content_vbox.get_children():
		content_vbox.remove_child(c)
		c.queue_free()

	if active_tab == "parts":
		if active_part_cat == "turbo":
			var fbar: HBoxContainer = HBoxContainer.new()
			fbar.add_theme_constant_override("separation", 5)
			var filters: Array[Dictionary] = [
				{"id": "all", "label": "Усі"},
				{"id": "turbo", "label": "Турбо / Бі-Турбо"},
				{"id": "centrifugal", "label": "Відцентровий"},
				{"id": "positive", "label": "Roots / Гвинт"}
			]
			for f_info: Dictionary in filters:
				var fid: String = str(f_info["id"])
				var fbtn: Button = Button.new()
				fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				fbtn.custom_minimum_size = Vector2(0.0, 32.0)
				fbtn.add_theme_font_size_override("font_size", 12)
				fbtn.text = str(f_info["label"])
				if active_boost_filter == fid:
					BeamNG.style_btn_active(fbtn, BeamNG.ORANGE, 4)
				else:
					BeamNG.style_btn(fbtn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
				fbtn.pressed.connect(_on_set_boost_filter.bind(fid))
				fbar.add_child(fbtn)
			content_vbox.add_child(fbar)

		var installed_id: String = str(GameManager.get_installed_part(active_part_cat)["id"])
		var part_list: Array = GameData.PARTS[active_part_cat] as Array
		for p_var: Variant in part_list:
			var p: Dictionary = p_var as Dictionary
			if active_part_cat == "turbo" and not _matches_boost_filter(p):
				continue
			var pid: String = str(p["id"])
			var price: int = int(p["price"])
			var owned: bool = GameManager.is_part_owned(pid)
			var equipped: bool = (pid == installed_id)
			var can_buy: bool = GameManager.money >= price

			var badge: String = "ВСТАНОВЛЕНО" if equipped else ("ПОСТАВИТИ" if owned else "$%d" % price)
			var kind: String = "equipped" if equipped else ("owned" if owned else ("affordable" if can_buy else "locked"))
			var dis: bool = equipped or (not owned and not can_buy)
			var btn: Button = _make_card_button(str(p["name"]), str(p.get("desc", "")), badge, kind, dis)
			btn.pressed.connect(_on_buy_part.bind(active_part_cat, pid))
			content_vbox.add_child(btn)

	elif active_tab == "tuning":
		var plbl: Label = Label.new()
		plbl.text = "Фарбування кузова (3D Clearcoat Лак):"
		plbl.add_theme_font_size_override("font_size", 14)
		plbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
		content_vbox.add_child(plbl)

		var grid: GridContainer = GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		var cur_car: Dictionary = GameManager.get_current_car_data()
		for i: int in range(GameData.PAINT_PRESETS.size()):
			var pr: Dictionary = GameData.PAINT_PRESETS[i] as Dictionary
			var pname: String = str(pr["name"])
			var sw_col: Color = (cur_car["default_paint"] as Color) if i == 0 else (pr["color"] as Color)
			var pbtn: Button = Button.new()
			pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pbtn.custom_minimum_size = Vector2(0.0, 36.0)
			var is_sel: bool = int(specs["paint_idx"]) == i
			pbtn.text = ("✓ " + pname) if is_sel else pname
			var bg_c: Color = Color(sw_col.r * 0.48 + 0.06, sw_col.g * 0.48 + 0.06, sw_col.b * 0.48 + 0.07, 0.94)
			var br_c: Color = BeamNG.ORANGE if is_sel else BeamNG.BORDER_SUBTLE
			BeamNG.style_btn(pbtn, bg_c, br_c, 4)
			pbtn.pressed.connect(_on_select_paint.bind(i))
			grid.add_child(pbtn)
		content_vbox.add_child(grid)

		var lbl1: Label = Label.new()
		lbl1.text = "Головна пара КПП: %.2f  (тяга зі старту <-> максималка)" % float(specs["final_drive"])
		lbl1.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(lbl1)
		var fd_sl: HSlider = HSlider.new()
		fd_sl.min_value = 2.50
		fd_sl.max_value = 5.20
		fd_sl.step = 0.05
		fd_sl.value = float(specs["final_drive"])
		fd_sl.custom_minimum_size = Vector2(0.0, 38.0)
		fd_sl.value_changed.connect(_on_final_drive_changed.bind(lbl1))
		content_vbox.add_child(fd_sl)

		var lbl2: Label = Label.new()
		lbl2.text = "Тиск у задніх шинах: %.1f PSI  (нижче = кращий зачіп)" % float(specs["tire_psi"])
		lbl2.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(lbl2)
		var psi_sl: HSlider = HSlider.new()
		psi_sl.min_value = 10.0
		psi_sl.max_value = 35.0
		psi_sl.step = 0.5
		psi_sl.value = float(specs["tire_psi"])
		psi_sl.custom_minimum_size = Vector2(0.0, 38.0)
		psi_sl.value_changed.connect(_on_tire_psi_changed.bind(lbl2))
		content_vbox.add_child(psi_sl)

		var rst_t: Button = Button.new()
		rst_t.custom_minimum_size = Vector2(0.0, 42.0)
		rst_t.text = "Скинути налаштування на заводські"
		BeamNG.style_btn(rst_t, BeamNG.BG_BTN, BeamNG.BORDER_BRIGHT, 5)
		rst_t.pressed.connect(_on_reset_tuning)
		content_vbox.add_child(rst_t)

		var rst_all: Button = Button.new()
		rst_all.custom_minimum_size = Vector2(0.0, 40.0)
		rst_all.text = "Скинути весь прогрес гри"
		BeamNG.style_btn(rst_all, Color(0.22, 0.08, 0.08, 0.90), BeamNG.RED, 5)
		rst_all.pressed.connect(_on_reset_all)
		content_vbox.add_child(rst_all)

	elif active_tab == "cars":
		for c_var: Variant in GameData.CARS:
			var c: Dictionary = c_var as Dictionary
			var cid: String = str(c["id"])
			var price: int = int(c["price"])
			var owned: bool = GameManager.owned_cars.has(cid)
			var current: bool = (cid == GameManager.current_car_id)
			var can_buy: bool = GameManager.money >= price

			var title_s: String = "[Тир %d] %s (%.1fL)" % [int(c["tier"]), str(c["name"]), float(c.get("base_disp", 2.0))]
			var sub_s: String = "База: %.0f к.с.  |  Вага: %.0f кг  |  Зачіп: %.2fx" % [float(c["base_hp"]), float(c["base_weight"]), float(c["base_grip"])]
			var badge_s: String = "У ГАРАЖІ (АКТИВНЕ)" if current else ("ОБРАТИ" if owned else "$%d" % price)
			var kind_s: String = "equipped" if current else ("owned" if owned else ("affordable" if can_buy else "locked"))
			var dis_c: bool = current or (not owned and not can_buy)
			var btn: Button = _make_card_button(title_s, sub_s, badge_s, kind_s, dis_c)
			btn.pressed.connect(_on_select_car.bind(cid))
			content_vbox.add_child(btn)

	if active_tab == "tourneys":
		var cur_hp_val: float = float(specs["hp"])
		for t_var: Variant in GameData.TOURNAMENTS:
			var t: Dictionary = t_var as Dictionary
			var tid: String = str(t["id"])
			var sel: bool = (tid == GameManager.selected_tournament_id)
			var min_h: int = int(t.get("min_hp", 0))
			var max_h: int = int(t.get("max_hp", 99999))
			var fee: int = int(t.get("entry_fee", 0))
			var rnds: int = int(t.get("rounds", 1))
			var prize: int = int(t.get("prize", 0))
			var corr_s: String = _format_hp_corridor(min_h, max_h)
			var fit_ok: bool = (cur_hp_val >= float(min_h) and cur_hp_val <= float(max_h))
			var fee_ok: bool = GameManager.money >= fee
			var sub_t: String = ""
			if tid == "free":
				sub_t = "Коридор: %s  |  Внесок: $0  |  1 заїзд  |  Нагорода: $0 (тренування)" % corr_s
			else:
				var fit_tag: String = "ДОПУСК Є" if (fit_ok and fee_ok) else ("БРАКУЄ $" if not fee_ok else "НЕ ПРОХОДИТЬ ПО К.С.")
				sub_t = "Коридор: %s (%s)  |  Внесок: $%d  |  Суперників: %d  |  Приз: +$%d" % [corr_s, fit_tag, fee, rnds, prize]
			var badge_t: String = "ОБРАНО" if sel else "ОБРАТИ"
			var kind_t: String = "equipped" if sel else ("owned" if (fit_ok and fee_ok) else "affordable")
			var btn: Button = _make_card_button(str(t["name"]), sub_t, badge_t, kind_t, sel)
			btn.pressed.connect(_on_select_tourney.bind(tid))
			content_vbox.add_child(btn)
