extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const UITheme = preload("res://scripts/ui_theme.gd")
const RACE_DISTANCE_M: float = 400.0

@onready var track_root: Node3D = $TrackRoot
@onready var player_car: CarAssembler3D = $PlayerCar
@onready var bot_car: CarAssembler3D = $BotCar
@onready var cam: Camera3D = $Camera3D

@onready var telemetry_bg: PanelContainer = $HUD/Root/TelemetryBg
@onready var gear_big_lbl: Label = $HUD/Root/TelemetryBg/TeleHBox/GearBoxV/GearBigLabel
@onready var info_lbl: Label = $HUD/Root/TelemetryBg/TeleHBox/InfoLabel
@onready var status_lbl: Label = $HUD/Root/StatusLabel
@onready var progress_bg: Panel = $HUD/Root/ProgressBg
@onready var player_dot: ColorRect = $HUD/Root/ProgressBg/PlayerDot
@onready var bot_dot: ColorRect = $HUD/Root/ProgressBg/BotDot

@onready var tree_panel: Panel = $HUD/Root/TreePanel
@onready var l1: ColorRect = $HUD/Root/TreePanel/Light1
@onready var l2: ColorRect = $HUD/Root/TreePanel/Light2
@onready var l3: ColorRect = $HUD/Root/TreePanel/Light3
@onready var l_green: ColorRect = $HUD/Root/TreePanel/LightGreen

@onready var gauges_bg: PanelContainer = $HUD/Root/GaugesBg
@onready var tach_lbl: Label = $HUD/Root/GaugesBg/GaugesVBox/TopLabels/TachLabel
@onready var boost_lbl: Label = $HUD/Root/GaugesBg/GaugesVBox/TopLabels/BoostLabel
@onready var tach_bar: ProgressBar = $HUD/Root/GaugesBg/GaugesVBox/TachBar
@onready var boost_bar: ProgressBar = $HUD/Root/GaugesBg/GaugesVBox/SubBars/BoostBar
@onready var nos_bar: ProgressBar = $HUD/Root/GaugesBg/GaugesVBox/SubBars/NosBar
@onready var heat_lbl: Label = $HUD/Root/GaugesBg/GaugesVBox/HeatLabel

@onready var clutch_btn: Button = $HUD/Root/ClutchBtn
@onready var shift_up_btn: Button = $HUD/Root/ShiftUpBtn
@onready var shift_down_btn: Button = $HUD/Root/ShiftDownBtn
@onready var nos_btn: Button = $HUD/Root/NosBtn
@onready var gas_btn: Button = $HUD/Root/GasBtn
@onready var cam_mode_btn: Button = $HUD/Root/TopRightBar/CamModeBtn
@onready var top_garage_btn: Button = $HUD/Root/TopRightBar/TopGarageBtn
@onready var finish_actions: HBoxContainer = $HUD/Root/FinishActions
@onready var restart_btn: Button = $HUD/Root/FinishActions/RestartBtn
@onready var garage_btn: Button = $HUD/Root/FinishActions/GarageBtn

var specs: Dictionary = {}
var tourney: Dictionary = {}
var gear_ratios: Array[float] = []

var p_speed: float = 0.0
var p_rpm: float = 1000.0
var p_gear: int = 1
var p_boost: float = 0.0
var p_nos_left: float = 0.0
var p_shift_lock: float = 0.0
var p_wheelie_angle: float = 0.0
var p_wheelie_vel: float = 0.0
var p_slip_ratio: float = 0.0
var p_time_0_100: float = 0.0
var p_finished: bool = false
var p_finish_time: float = 0.0
var p_trap_kmh: float = 0.0
var p_chute_prog: float = 0.0

var b_hp: float = 150.0
var b_weight: float = 1150.0
var b_grip: float = 1.0
var b_speed: float = 0.0
var b_finished: bool = false
var b_finish_time: float = 0.0

var gas_held: bool = false
var clutch_held: bool = false
var nos_held: bool = false
var cam_mode: int = 0

var stage_timer: float = 0.0
var green_light: bool = false
var race_time: float = 0.0
var feedback_timer: float = 0.0

var smoke_left: CPUParticles3D = null
var smoke_right: CPUParticles3D = null

func _ready() -> void:
	specs = GameManager.compile_specs()
	tourney = GameManager.get_selected_tournament()

	_apply_hud_theme()
	_build_3d_drag_strip()
	player_car.build_car(specs)
	_setup_bot()
	_setup_tire_smoke()
	_build_gearbox()

	p_nos_left = float(specs["nos_time"])
	tach_bar.max_value = float(specs["redline"])
	boost_bar.max_value = maxf(1.0, float(specs["boost_max"]))
	nos_btn.disabled = p_nos_left <= 0.0

	gas_btn.button_down.connect(_set_gas.bind(true))
	gas_btn.button_up.connect(_set_gas.bind(false))
	clutch_btn.button_down.connect(_set_clutch.bind(true))
	clutch_btn.button_up.connect(_set_clutch.bind(false))
	nos_btn.button_down.connect(_set_nos.bind(true))
	nos_btn.button_up.connect(_set_nos.bind(false))

	shift_up_btn.pressed.connect(_on_shift_up)
	shift_down_btn.pressed.connect(_on_shift_down)
	cam_mode_btn.pressed.connect(_on_cycle_camera)
	restart_btn.pressed.connect(_on_restart)
	garage_btn.pressed.connect(_on_go_garage)
	top_garage_btn.pressed.connect(_on_go_garage)

	finish_actions.visible = false
	status_lbl.text = "ТРИМАЙ ЗЧЕПЛЕННЯ + ГАЗ ДЛЯ ЛАУНЧА!"

func _apply_hud_theme() -> void:
	var panel_bg: Color = Color(0.05, 0.07, 0.11, 0.88)
	var border_c: Color = Color(0.22, 0.44, 0.68, 0.72)
	telemetry_bg.add_theme_stylebox_override("panel", UITheme.make_panel_style(panel_bg, border_c, 12, 1))
	progress_bg.add_theme_stylebox_override("panel", UITheme.make_panel_style(panel_bg, border_c, 10, 1))
	tree_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.07, 0.09, 0.92), Color(0.35, 0.40, 0.48, 0.85), 12, 2))
	gauges_bg.add_theme_stylebox_override("panel", UITheme.make_panel_style(panel_bg, border_c, 12, 1))

	UITheme.style_button(clutch_btn, Color(0.16, 0.18, 0.25, 0.90), Color(0.45, 0.56, 0.74, 0.9), 12)
	UITheme.style_accent_button(shift_up_btn, Color(0.25, 0.88, 1.0, 1.0), 12)
	UITheme.style_button(shift_down_btn, Color(0.12, 0.15, 0.22, 0.90), Color(0.34, 0.46, 0.64, 0.85), 10)
	UITheme.style_accent_button(nos_btn, Color(0.16, 0.68, 1.0, 1.0), 14)
	UITheme.style_cta_button(gas_btn, Color(0.14, 0.66, 0.30, 0.94), 14)
	UITheme.style_button(cam_mode_btn, Color(0.10, 0.13, 0.20, 0.90), border_c, 9)
	UITheme.style_button(top_garage_btn, Color(0.14, 0.12, 0.18, 0.90), Color(0.55, 0.42, 0.68, 0.8), 9)
	UITheme.style_cta_button(restart_btn, Color(0.14, 0.60, 0.32, 0.96), 11)
	UITheme.style_button(garage_btn, Color(0.14, 0.18, 0.28, 0.96), border_c, 11)

	UITheme.style_progress_bar(tach_bar, Color(0.04, 0.05, 0.08, 0.95), Color(0.24, 0.86, 0.52, 1.0), 6)
	UITheme.style_progress_bar(boost_bar, Color(0.04, 0.05, 0.08, 0.95), Color(0.22, 0.78, 1.0, 1.0), 5)
	UITheme.style_progress_bar(nos_bar, Color(0.04, 0.05, 0.08, 0.95), Color(0.28, 0.54, 1.0, 1.0), 5)

func _set_gas(v: bool) -> void:
	gas_held = v

func _set_clutch(v: bool) -> void:
	clutch_held = v

func _set_nos(v: bool) -> void:
	nos_held = v

func _on_restart() -> void:
	get_tree().reload_current_scene()

func _on_go_garage() -> void:
	get_tree().change_scene_to_file("res://scenes/garage_3d.tscn")

func _setup_bot() -> void:
	var bot_mult: float = float(tourney["bot_hp_mult"])
	b_hp = minf(float(tourney["max_hp"]), float(specs["hp"]) * bot_mult)
	b_weight = float(specs["weight"]) * randf_range(0.96, 1.05)
	b_grip = float(specs["grip"]) * randf_range(0.95, 1.03)

	var cdata: Dictionary = GameData.CARS[randi() % GameData.CARS.size()] as Dictionary
	var bot_specs: Dictionary = {
		"car_model": str(cdata["model"]),
		"eng_scale": float(cdata["eng_scale"]),
		"engine_model": str(cdata["stock_eng"]),
		"paint_idx": 0,
		"paint_color": cdata["default_paint"] as Color,
		"use_drag_wheels": b_hp > 450.0,
		"wheelie_bar": b_hp > 700.0,
		"parachute": b_hp > 1100.0
	}
	bot_car.build_car(bot_specs)

func _setup_tire_smoke() -> void:
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	sm.radial_segments = 6
	sm.rings = 4
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.86, 0.86, 0.90, 0.55)
	sm.material = mat

	var grad: Gradient = Gradient.new()
	grad.add_point(0.0, Color(0.9, 0.9, 0.92, 0.55))
	grad.add_point(1.0, Color(0.75, 0.75, 0.8, 0.0))

	var sides: Array[float] = [-0.9, 0.9]
	for side: float in sides:
		var p: CPUParticles3D = CPUParticles3D.new()
		p.mesh = sm
		p.amount = 22
		p.lifetime = 0.65
		p.emitting = false
		p.local_coords = false
		p.direction = Vector3(0.0, 0.65, -1.0)
		p.spread = 28.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 4.5
		p.gravity = Vector3(0.0, 1.4, 0.0)
		p.scale_amount_min = 0.7
		p.scale_amount_max = 2.2
		p.color_ramp = grad
		p.position = Vector3(side, 0.18, -1.35)
		player_car.add_child(p)
		if side < 0.0:
			smoke_right = p
		else:
			smoke_left = p

func _set_smoke(active: bool) -> void:
	if smoke_left != null:
		smoke_left.emitting = active
	if smoke_right != null:
		smoke_right.emitting = active

func _build_3d_drag_strip() -> void:
	var asphalt_mat: StandardMaterial3D = StandardMaterial3D.new()
	asphalt_mat.albedo_color = Color(0.11, 0.115, 0.13)
	asphalt_mat.roughness = 0.78
	_add_box_mesh(Vector3(0.0, -0.05, 340.0), Vector3(16.0, 0.1, 760.0), asphalt_mat)

	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.14, 0.17, 0.12)
	ground_mat.roughness = 0.95
	_add_box_mesh(Vector3(-42.0, -0.10, 340.0), Vector3(68.0, 0.1, 780.0), ground_mat)
	_add_box_mesh(Vector3(42.0, -0.10, 340.0), Vector3(68.0, 0.1, 780.0), ground_mat)

	var yellow_mat: StandardMaterial3D = StandardMaterial3D.new()
	yellow_mat.albedo_color = Color(0.92, 0.76, 0.14)
	var white_mat: StandardMaterial3D = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.92, 0.92, 0.94)
	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.52, 0.54, 0.58)
	wall_mat.roughness = 0.85

	_add_box_mesh(Vector3(0.0, 0.01, 340.0), Vector3(0.22, 0.02, 740.0), yellow_mat)
	_add_box_mesh(Vector3(-6.8, 0.01, 340.0), Vector3(0.20, 0.02, 740.0), white_mat)
	_add_box_mesh(Vector3(6.8, 0.01, 340.0), Vector3(0.20, 0.02, 740.0), white_mat)

	_add_box_mesh(Vector3(0.0, 0.015, 0.0), Vector3(13.6, 0.02, 0.45), white_mat)
	_add_box_mesh(Vector3(0.0, 0.015, RACE_DISTANCE_M), Vector3(13.6, 0.02, 1.4), white_mat)

	_add_box_mesh(Vector3(-8.4, 0.55, 340.0), Vector3(0.7, 1.1, 760.0), wall_mat)
	_add_box_mesh(Vector3(8.4, 0.55, 340.0), Vector3(0.7, 1.1, 760.0), wall_mat)

	var pole_mat: StandardMaterial3D = StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.24, 0.26, 0.30)
	pole_mat.metallic = 0.7
	var lamp_mat: StandardMaterial3D = StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.95, 0.82)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.90, 0.65)
	lamp_mat.emission_energy_multiplier = 2.5
	var red_mat: StandardMaterial3D = StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.88, 0.14, 0.10)

	var pole_sides: Array[float] = [-9.2, 9.2]
	for m: int in range(0, 650, 50):
		var z: float = float(m)
		for side: float in pole_sides:
			_add_box_mesh(Vector3(side, 4.5, z), Vector3(0.28, 9.0, 0.28), pole_mat)
			_add_box_mesh(Vector3(side * 0.82, 8.8, z), Vector3(3.2, 0.22, 0.55), lamp_mat)
		if m > 0 and m <= 400 and m % 100 == 0:
			_add_box_mesh(Vector3(0.0, 6.6, z), Vector3(18.6, 0.85, 0.35), red_mat if m == 400 else pole_mat)
			var lbl3d: Label3D = Label3D.new()
			lbl3d.text = "ФІНІШ 400м" if m == 400 else "%d м" % m
			lbl3d.pixel_size = 0.018
			lbl3d.font_size = 48
			lbl3d.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			lbl3d.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			lbl3d.position = Vector3(0.0, 6.6, z - 0.22)
			track_root.add_child(lbl3d)

func _add_box_mesh(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	track_root.add_child(mi)

func _build_gearbox() -> void:
	var g_count: int = int(specs["gears"])
	var fd: float = float(specs["final_drive"])
	gear_ratios.clear()
	var raw_ratios: Array[float] = [3.20, 2.05, 1.42, 1.05, 0.82]
	if g_count == 3:
		raw_ratios = [2.45, 1.50, 1.00]
	elif g_count == 6:
		raw_ratios = [3.40, 2.25, 1.62, 1.24, 0.98, 0.80]
	for r: float in raw_ratios:
		gear_ratios.append(r * fd)

func _on_cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	var labels: Array[String] = ["КАМ: ЗБОКУ", "КАМ: ЗЗАДУ", "КАМ: КРИЛО"]
	cam_mode_btn.text = labels[cam_mode]

func _physics_process(delta: float) -> void:
	_update_lights(delta)

	if not green_light:
		_handle_staging(delta)
		_update_camera(delta)
		_update_ui()
		return

	race_time += delta
	if feedback_timer > 0.0:
		feedback_timer -= delta
		if feedback_timer <= 0.0 and not p_finished:
			status_lbl.text = ""

	_step_player(delta)
	_step_bot(delta)
	_update_camera(delta)
	_update_ui()

func _update_lights(delta: float) -> void:
	if green_light:
		return
	stage_timer += delta
	l1.color = Color(1.0, 0.82, 0.1) if stage_timer >= 0.7 else Color(0.25, 0.22, 0.08)
	l2.color = Color(1.0, 0.82, 0.1) if stage_timer >= 1.4 else Color(0.25, 0.22, 0.08)
	l3.color = Color(1.0, 0.82, 0.1) if stage_timer >= 2.1 else Color(0.25, 0.22, 0.08)
	if stage_timer >= 2.8:
		green_light = true
		l_green.color = Color(0.15, 1.0, 0.35)
		status_lbl.text = "ЗЕЛЕНИЙ! ГАЗ!"
		feedback_timer = 0.8
		var tw: Tween = create_tween()
		tw.tween_property(tree_panel, "modulate:a", 0.0, 1.2)

func _handle_staging(delta: float) -> void:
	var redline: float = float(specs["redline"])
	var max_b: float = float(specs["boost_max"])
	var btype: String = str(specs.get("boost_type", "na"))
	if gas_held:
		p_rpm = minf(redline - 150.0, p_rpm + 9500.0 * delta)
		if clutch_held and max_b > 0.0:
			var launch_cap: float = max_b * (0.92 if btype == "supercharger" else 0.75)
			p_boost = minf(launch_cap, p_boost + float(specs["spool_rate"]) * 0.85 * delta)
	else:
		p_rpm = maxf(1000.0, p_rpm - 7000.0 * delta)
		p_boost = maxf(0.0, p_boost - 2.5 * delta)
	_set_smoke(false)

func _step_player(delta: float) -> void:
	var redline: float = float(specs["redline"])

	if p_finished:
		var has_chute: bool = bool(specs["parachute"])
		var brake_dec: float = 34.0 if has_chute else 18.0
		if has_chute:
			p_chute_prog = minf(1.0, p_chute_prog + delta * 3.0)
			player_car.set_parachute_deployed(p_chute_prog)
		p_speed = maxf(0.0, p_speed - brake_dec * delta)
		p_wheelie_angle = lerpf(p_wheelie_angle, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		player_car.rotation.x = -p_wheelie_angle
		player_car.position.y = lerpf(player_car.position.y, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		player_car.position.z += p_speed * delta
		player_car.spin_wheels_step(p_speed, 0.0, delta)
		player_car.set_nos_flames(false)
		_set_smoke(false)
		return

	if p_shift_lock > 0.0:
		p_shift_lock -= delta

	var ratio: float = gear_ratios[p_gear - 1]
	var max_gear_speed: float = (redline / ratio) * 0.036

	var active_nos_hp: float = 0.0
	if nos_held and gas_held and p_nos_left > 0.0 and not clutch_held:
		active_nos_hp = float(specs["nos_hp"])
		p_nos_left = maxf(0.0, p_nos_left - delta)
		player_car.set_nos_flames(true)
	else:
		player_car.set_nos_flames(false)

	var max_b: float = float(specs["boost_max"])
	var btype: String = str(specs.get("boost_type", "na"))
	if gas_held and max_b > 0.0:
		if btype == "supercharger":
			var belt_target: float = max_b * clampf(0.35 + 0.65 * (p_rpm / redline), 0.35, 1.0)
			p_boost = lerpf(p_boost, belt_target, clampf(delta * float(specs["spool_rate"]) * 2.2, 0.0, 1.0))
		else:
			var spool_spd: float = float(specs["spool_rate"]) * (0.4 + 0.6 * (p_rpm / redline))
			p_boost = minf(max_b, p_boost + spool_spd * delta)
	else:
		p_boost = maxf(0.0, p_boost - 3.2 * delta)

	var rpm_norm: float = clampf((p_rpm - 1000.0) / (redline - 1000.0), 0.0, 1.0)
	var torque_curve: float = 0.55 + 0.55 * sin(rpm_norm * PI * 0.88)
	var boost_factor: float = 1.0
	if max_b > 0.0:
		var target_mult: float = float(specs["hp"]) / maxf(1.0, float(specs["base_hp_no_boost"]))
		boost_factor = lerpf(1.0, target_mult, p_boost / max_b)

	var cur_hp: float = float(specs["base_hp_no_boost"]) * boost_factor * torque_curve + active_nos_hp
	if bool(specs["turbo_overboost"]) and p_boost > max_b * 0.85:
		cur_hp *= 0.88

	var accel: float = 0.0
	p_slip_ratio = 0.0

	if clutch_held:
		if gas_held:
			p_rpm = minf(redline - 100.0, p_rpm + 11000.0 * delta)
		else:
			p_rpm = maxf(1000.0, p_rpm - 7000.0 * delta)
		p_speed = maxf(0.0, p_speed - 3.0 * delta)
	else:
		if gas_held and p_shift_lock <= 0.0:
			if p_speed < max_gear_speed:
				var wheel_force_accel: float = (cur_hp / float(specs["weight"])) * ratio * 10.5
				var max_grip_accel: float = float(specs["grip"]) * 12.8
				if wheel_force_accel > max_grip_accel:
					p_slip_ratio = clampf((wheel_force_accel - max_grip_accel) / max_grip_accel, 0.0, 1.5)
					accel = max_grip_accel * (1.0 - minf(0.28, p_slip_ratio * 0.22))
				else:
					accel = wheel_force_accel
			else:
				p_speed = max_gear_speed
		else:
			accel = -4.5

		var aero_drag: float = float(specs["drag_cd"]) * 0.0042 * p_speed * p_speed
		p_speed = maxf(0.0, p_speed + (accel - aero_drag) * delta)

		var target_rpm: float = 1000.0 + (p_speed / maxf(1.0, max_gear_speed)) * (redline - 1000.0)
		target_rpm += p_slip_ratio * 900.0
		p_rpm = clampf(lerpf(p_rpm, target_rpm, clampf(delta * 14.0, 0.0, 1.0)), 1000.0, redline)

	_set_smoke(p_slip_ratio > 0.14)

	var wheelie_torque: float = maxf(0.0, accel - 12.5) * 0.042
	if p_speed > 38.0:
		wheelie_torque *= 0.35
	var max_wheelie: float = 0.12 if bool(specs["wheelie_bar"]) else 0.36
	var spring_back: float = -p_wheelie_angle * 14.0 - p_wheelie_vel * 5.0
	p_wheelie_vel += (wheelie_torque + spring_back) * delta
	p_wheelie_angle = clampf(p_wheelie_angle + p_wheelie_vel * delta, 0.0, max_wheelie)
	player_car.rotation.x = -p_wheelie_angle
	player_car.position.y = sin(p_wheelie_angle) * 1.15

	if p_wheelie_angle > 0.27:
		p_speed = maxf(0.0, p_speed - 5.0 * delta)

	player_car.position.z += p_speed * delta
	player_car.spin_wheels_step(p_speed, p_slip_ratio, delta)

	if p_time_0_100 == 0.0 and p_speed * 3.6 >= 100.0:
		p_time_0_100 = race_time

	if player_car.position.z >= RACE_DISTANCE_M:
		_finish_player()

func _step_bot(delta: float) -> void:
	if b_finished:
		b_speed = maxf(0.0, b_speed - 22.0 * delta)
		bot_car.position.z += b_speed * delta
		bot_car.spin_wheels_step(b_speed, 0.0, delta)
		return
	var bot_accel: float = minf(b_grip * 12.2, (b_hp / b_weight) * 34.0)
	var drag: float = 0.0014 * b_speed * b_speed
	b_speed = maxf(0.0, b_speed + (bot_accel - drag) * delta)
	bot_car.position.z += b_speed * delta
	bot_car.spin_wheels_step(b_speed, 0.0, delta)
	if bot_car.position.z >= RACE_DISTANCE_M:
		b_finished = true
		b_finish_time = race_time

func _update_camera(delta: float) -> void:
	var pz: float = player_car.position.z
	var target_pos: Vector3 = Vector3.ZERO
	var look_pt: Vector3 = Vector3.ZERO

	if cam_mode == 0:
		target_pos = Vector3(11.8, 2.75, pz + 1.8)
		look_pt = Vector3(0.3, 0.95, pz + 3.2)
	elif cam_mode == 1:
		target_pos = Vector3(player_car.position.x + 0.6, 2.3, pz - 6.4)
		look_pt = Vector3(player_car.position.x - 0.5, 1.0, pz + 14.0)
	else:
		target_pos = Vector3(player_car.position.x + 2.6, 1.15, pz - 1.2)
		look_pt = Vector3(0.0, 0.85, pz + 16.0)

	cam.position = cam.position.lerp(target_pos, clampf(delta * 12.0, 0.0, 1.0))
	if not cam.position.is_equal_approx(look_pt):
		cam.look_at(look_pt, Vector3.UP)
	var target_fov: float = clampf(50.0 + p_speed * 0.22, 50.0, 74.0)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 5.0, 0.0, 1.0))

func _on_shift_up() -> void:
	if not green_light or p_finished:
		return
	if p_gear < gear_ratios.size():
		var redline: float = float(specs["redline"])
		if p_rpm >= redline * 0.82 and p_rpm <= redline * 0.95:
			p_speed += 2.2
			status_lbl.text = "ІДЕАЛЬНЕ ПЕРЕМИКАННЯ!"
			feedback_timer = 0.7
		elif p_rpm < redline * 0.60:
			status_lbl.text = "ЗАРАНО!"
			feedback_timer = 0.5
		p_gear += 1
		p_shift_lock = float(specs["shift_delay"])

func _on_shift_down() -> void:
	if not green_light or p_finished:
		return
	if p_gear > 1:
		p_gear -= 1
		p_shift_lock = float(specs["shift_delay"])

func _finish_player() -> void:
	p_finished = true
	p_finish_time = race_time
	p_trap_kmh = p_speed * 3.6
	GameManager.record_best_time(p_finish_time)

	var won: bool = (not b_finished) or (p_finish_time <= b_finish_time)
	var prize: int = int(tourney["win_prize"]) if won else int(tourney["lose_prize"])
	GameManager.add_money(prize)

	var t100_s: String = ("%.2f с" % p_time_0_100) if p_time_0_100 > 0.0 else "--"
	status_lbl.text = "%s (+$%d)\n400м: %.2f с | Фініш: %.0f км/год | 0-100: %s" % [
		"ПЕРЕМОГА!" if won else "ПОРАЗКА", prize, p_finish_time, p_trap_kmh, t100_s
	]
	finish_actions.visible = true

func _update_ui() -> void:
	var kmh: int = int(p_speed * 3.6)
	var p_dist: float = clampf(player_car.position.z, 0.0, RACE_DISTANCE_M)
	var b_dist: float = clampf(bot_car.position.z, 0.0, RACE_DISTANCE_M)

	gear_big_lbl.text = "%d" % p_gear
	info_lbl.text = "%d км/год\nДистанція: %d / 400 м\nЧас: %.2f с  (%d/%d пер.)" % [
		kmh, int(p_dist), race_time, p_gear, gear_ratios.size()
	]

	var track_px: float = maxf(120.0, progress_bg.size.x - 96.0)
	player_dot.position.x = 38.0 + (p_dist / RACE_DISTANCE_M) * track_px
	bot_dot.position.x = 38.0 + (b_dist / RACE_DISTANCE_M) * track_px

	tach_lbl.text = "RPM: %d" % int(p_rpm)
	boost_lbl.text = "BOOST: %.2f Bar" % p_boost
	tach_bar.value = p_rpm
	boost_bar.value = p_boost

	var nos_total: float = float(specs["nos_time"])
	var nos_pct: float = (p_nos_left / maxf(0.01, nos_total)) * 100.0 if nos_total > 0.0 else 0.0
	nos_bar.value = nos_pct

	var grip_s: String = "БУКС!" if p_slip_ratio > 0.15 else ("ВІЛЛІ!" if p_wheelie_angle > 0.07 else "OK")
	heat_lbl.text = "Зачіп: %s  |  NOS: %d%%" % [grip_s, int(nos_pct)]

	var redline: float = float(specs["redline"])
	if p_rpm >= redline * 0.96:
		tach_bar.modulate = Color(1.0, 0.28, 0.28)
		gear_big_lbl.modulate = Color(1.0, 0.30, 0.30)
	elif p_rpm >= redline * 0.82:
		tach_bar.modulate = Color(0.28, 1.0, 0.48)
		gear_big_lbl.modulate = Color(0.30, 1.0, 0.55)
	else:
		tach_bar.modulate = Color(0.88, 0.94, 1.0)
		gear_big_lbl.modulate = Color(1.0, 1.0, 1.0)
