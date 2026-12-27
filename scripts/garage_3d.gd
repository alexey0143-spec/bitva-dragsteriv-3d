extends Node3D

const GameData = preload("res://scripts/game_data.gd")

@onready var car_anchor: CarAssembler3D = $CarAnchor
@onready var cam_pivot: Node3D = $CameraPivot
@onready var cam: Camera3D = $CameraPivot/Camera3D

@onready var car_title_lbl: Label = $UI/TopBar/CarTitleLabel
@onready var money_lbl: Label = $UI/TopBar/MoneyLabel
@onready var xray_btn: Button = $UI/XRayBtn
@onready var cam_reset_btn: Button = $UI/CamResetBtn
@onready var zoom_in_btn: Button = $UI/ZoomInBtn
@onready var zoom_out_btn: Button = $UI/ZoomOutBtn
@onready var stats_lbl: Label = $UI/StatsBox/StatsLabel
@onready var warn_lbl: Label = $UI/StatsBox/WarningsLabel
@onready var race_btn: Button = $UI/RaceBtn

@onready var right_panel: ColorRect = $UI/RightPanel
@onready var tab_parts: Button = $UI/RightPanel/TabsBar/TabParts
@onready var tab_tuning: Button = $UI/RightPanel/TabsBar/TabTuning
@onready var tab_cars: Button = $UI/RightPanel/TabsBar/TabCars
@onready var tab_tourneys: Button = $UI/RightPanel/TabsBar/TabTourneys
@onready var sub_bar: GridContainer = $UI/RightPanel/SubBar
@onready var content_vbox: VBoxContainer = $UI/RightPanel/Scroll/ContentVBox

var orbit_yaw: float = 0.65
var orbit_pitch: float = -0.26
var orbit_dist: float = 5.6
var target_pivot_pos: Vector3 = Vector3(0.4, 0.72, 0.0)
var dragging: bool = false
var drag_touch_idx: int = -1
var auto_rotate: bool = true

var active_tab: String = "parts"
var active_part_cat: String = "pistons"
var xray_enabled: bool = false
var active_boost_filter: String = "all"

func _ready() -> void:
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

func _on_zoom_in() -> void:
	orbit_dist = clampf(orbit_dist - 0.7, 1.35, 9.5)

func _on_zoom_out() -> void:
	orbit_dist = clampf(orbit_dist + 0.7, 1.35, 9.5)

func _on_start_race() -> void:
	get_tree().change_scene_to_file("res://scenes/race_3d.tscn")

func _build_category_buttons() -> void:
	for c: Node in sub_bar.get_children():
		sub_bar.remove_child(c)
		c.queue_free()
	var short_names: Dictionary = {
		"pistons": "Поршні",
		"valves": "Клапани",
		"block": "Блок",
		"turbo": "Наддув",
		"nos": "NOS",
		"gearbox": "КПП",
		"tires": "Гума",
		"chassis": "Шасі"
	}
	for cat: String in GameData.PART_CATEGORIES:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0.0, 34.0)
		btn.add_theme_font_size_override("font_size", 15)
		var label_txt: String = str(short_names.get(cat, cat))
		if cat == active_part_cat:
			btn.text = "> " + label_txt
			btn.modulate = Color(0.55, 1.0, 0.72)
		else:
			btn.text = label_txt
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_select_part_category.bind(cat))
		sub_bar.add_child(btn)

func _is_in_orbit_area(pos: Vector2) -> bool:
	if right_panel.get_global_rect().has_point(pos):
		return false
	return pos.y > 66.0 and pos.y < 488.0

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
	xray_btn.text = "X-RAY: УВІМК" if xray_enabled else "X-RAY: ВИМК"

func _focus_on_category(cat: String) -> void:
	var focus_pt: Vector3 = car_anchor.get_focus_world_pos(cat)
	target_pivot_pos = focus_pt + Vector3(0.22, 0.0, 0.0)
	match cat:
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
	target_pivot_pos = Vector3(0.6, 0.78, 0.0)
	orbit_dist = 7.8 if is_dragster else 5.6
	orbit_yaw = 0.65
	orbit_pitch = -0.26
	auto_rotate = not xray_enabled

func _refresh_all(rebuild_3d: bool) -> void:
	var specs: Dictionary = GameManager.compile_specs()
	var tourney: Dictionary = GameManager.get_selected_tournament()

	if rebuild_3d:
		car_anchor.build_car(specs)
		if xray_enabled:
			car_anchor.set_xray_mode(true, active_part_cat)
		elif GameManager.current_car_id == "top_fuel":
			orbit_dist = 7.8

	car_title_lbl.text = "%s [Тир %d]" % [str(specs["car_name"]), int(specs["tier"])]
	money_lbl.text = "$%d" % GameManager.money
	xray_btn.text = "X-RAY: УВІМК" if xray_enabled else "X-RAY: ВИМК"

	var best_t: float = float(specs["best_time"])
	var nos_hp: float = float(specs["nos_hp"])
	var best_s: String = ("%.2f с" % best_t) if best_t > 0.0 else "--"
	var nos_s: String = ("+%.0f к.с." % nos_hp) if nos_hp > 0.0 else "немає"
	stats_lbl.text = "Потужність: %.0f к.с. (NOS: %s)\nВага: %.0f кг | Зачіп: %.2fx | Відсічка: %.0f RPM\nНаддув: %.1f / %.1f Bar | КПП: %d-ст.\nРекорд 400м: %s" % [
		float(specs["hp"]),
		nos_s,
		float(specs["weight"]),
		float(specs["grip"]),
		float(specs["redline"]),
		float(specs["boost_max"]),
		float(specs["max_safe_boost"]),
		int(specs["gears"]),
		best_s
	]

	var warns: Array = specs["warnings"] as Array
	if warns.is_empty():
		warn_lbl.modulate = Color(0.4, 0.96, 0.55)
		warn_lbl.text = "Конфігурація збалансована.\nРежим: %s" % str(tourney["name"])
	else:
		warn_lbl.modulate = Color(1.0, 0.78, 0.25)
		warn_lbl.text = "\n".join(PackedStringArray(warns))

	var allowed: bool = float(specs["hp"]) <= float(tourney["max_hp"])
	race_btn.disabled = not allowed
	race_btn.text = ("НА 3D-ЗАЇЗД: %s ->" % str(tourney["name"])) if allowed else ("ЛІМІТ %d к.с. ПЕРЕВИЩЕНО!" % int(tourney["max_hp"]))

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
	GameManager.selected_tournament_id = tid
	GameManager.save_game()
	_refresh_all(false)

func _matches_boost_filter(p: Dictionary) -> bool:
	if active_boost_filter == "all":
		return true
	var btype: String = str(p.get("boost_type", "na"))
	if btype == "na":
		return true
	if active_boost_filter == "turbo":
		return btype == "turbo"
	if active_boost_filter == "twin":
		return btype == "twin_turbo"
	if active_boost_filter == "sc":
		return btype == "supercharger"
	return true

func _rebuild_right_list(specs: Dictionary) -> void:
	for c: Node in content_vbox.get_children():
		content_vbox.remove_child(c)
		c.queue_free()

	if active_tab == "parts":
		if active_part_cat == "turbo":
			var fbar: HBoxContainer = HBoxContainer.new()
			fbar.add_theme_constant_override("separation", 4)
			var filters: Array[Dictionary] = [
				{"id": "all", "label": "Усі"},
				{"id": "turbo", "label": "Турбіни (3)"},
				{"id": "twin", "label": "Бі-Турбо"},
				{"id": "sc", "label": "Нагнітачі (3)"}
			]
			for f_info: Dictionary in filters:
				var fid: String = str(f_info["id"])
				var fbtn: Button = Button.new()
				fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				fbtn.custom_minimum_size = Vector2(0.0, 32.0)
				fbtn.add_theme_font_size_override("font_size", 13)
				fbtn.text = ("* " if active_boost_filter == fid else "") + str(f_info["label"])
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
			var owned: bool = GameManager.is_part_owned(pid)
			var equipped: bool = (pid == installed_id)
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(0.0, 74.0)
			btn.add_theme_font_size_override("font_size", 15)
			var st: String = "[ВСТАНОВЛЕНО]" if equipped else ("[У ГАРАЖІ — ПОСТАВИТИ]" if owned else "КУПИТИ: $%d" % int(p["price"]))
			var desc: String = str(p.get("desc", ""))
			if desc.is_empty():
				btn.text = "%s\n%s" % [str(p["name"]), st]
			else:
				btn.text = "%s\n%s | %s" % [str(p["name"]), desc, st]
			btn.disabled = equipped or (not owned and GameManager.money < int(p["price"]))
			btn.pressed.connect(_on_buy_part.bind(active_part_cat, pid))
			content_vbox.add_child(btn)

	elif active_tab == "tuning":
		var plbl: Label = Label.new()
		plbl.text = "Фарбування кузова (3D Clearcoat):"
		content_vbox.add_child(plbl)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		for i: int in range(GameData.PAINT_PRESETS.size()):
			var pr: Dictionary = GameData.PAINT_PRESETS[i] as Dictionary
			var pname: String = str(pr["name"])
			var pbtn: Button = Button.new()
			pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pbtn.custom_minimum_size = Vector2(0.0, 38.0)
			pbtn.text = ("* " + pname) if int(specs["paint_idx"]) == i else pname
			pbtn.pressed.connect(_on_select_paint.bind(i))
			grid.add_child(pbtn)
		content_vbox.add_child(grid)

		var lbl1: Label = Label.new()
		lbl1.text = "Головна пара КПП: %.2f" % float(specs["final_drive"])
		content_vbox.add_child(lbl1)
		var fd_sl: HSlider = HSlider.new()
		fd_sl.min_value = 2.50
		fd_sl.max_value = 5.20
		fd_sl.step = 0.05
		fd_sl.value = float(specs["final_drive"])
		fd_sl.custom_minimum_size = Vector2(0.0, 40.0)
		fd_sl.value_changed.connect(_on_final_drive_changed.bind(lbl1))
		content_vbox.add_child(fd_sl)

		var lbl2: Label = Label.new()
		lbl2.text = "Тиск у задніх шинах: %.1f PSI" % float(specs["tire_psi"])
		content_vbox.add_child(lbl2)
		var psi_sl: HSlider = HSlider.new()
		psi_sl.min_value = 10.0
		psi_sl.max_value = 35.0
		psi_sl.step = 0.5
		psi_sl.value = float(specs["tire_psi"])
		psi_sl.custom_minimum_size = Vector2(0.0, 40.0)
		psi_sl.value_changed.connect(_on_tire_psi_changed.bind(lbl2))
		content_vbox.add_child(psi_sl)

		var rst_t: Button = Button.new()
		rst_t.custom_minimum_size = Vector2(0.0, 48.0)
		rst_t.text = "Скинути налаштування на заводські"
		rst_t.pressed.connect(_on_reset_tuning)
		content_vbox.add_child(rst_t)

		var rst_all: Button = Button.new()
		rst_all.custom_minimum_size = Vector2(0.0, 44.0)
		rst_all.text = "Скинути весь прогрес гри"
		rst_all.pressed.connect(_on_reset_all)
		content_vbox.add_child(rst_all)

	elif active_tab == "cars":
		for c_var: Variant in GameData.CARS:
			var c: Dictionary = c_var as Dictionary
			var cid: String = str(c["id"])
			var owned: bool = GameManager.owned_cars.has(cid)
			var current: bool = (cid == GameManager.current_car_id)
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(0.0, 62.0)
			btn.add_theme_font_size_override("font_size", 16)
			var st: String = "[ОБРАНО]" if current else ("[У ГАРАЖІ]" if owned else "КУПИТИ: $%d" % int(c["price"]))
			btn.text = "[Тир %d] %s (%.0f к.с., %.0f кг)\n%s" % [int(c["tier"]), str(c["name"]), float(c["base_hp"]), float(c["base_weight"]), st]
			btn.disabled = current or (not owned and GameManager.money < int(c["price"]))
			btn.pressed.connect(_on_select_car.bind(cid))
			content_vbox.add_child(btn)

	elif active_tab == "tourneys":
		for t_var: Variant in GameData.TOURNAMENTS:
			var t: Dictionary = t_var as Dictionary
			var tid: String = str(t["id"])
			var sel: bool = (tid == GameManager.selected_tournament_id)
			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(0.0, 64.0)
			btn.add_theme_font_size_override("font_size", 16)
			btn.text = "%s%s\nПеремога: +$%d | Втішний: +$%d" % ["[ОБРАНО] " if sel else "", str(t["name"]), int(t["win_prize"]), int(t["lose_prize"])]
			btn.disabled = sel
			btn.pressed.connect(_on_select_tourney.bind(tid))
			content_vbox.add_child(btn)
