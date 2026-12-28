extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const UITheme = preload("res://scripts/ui_theme.gd")
const BRAKE_ZONE_M: float = 350.0
const GRAVITY: float = 9.81
const AIR_DENSITY: float = 1.225
const PHYSICS_SUBSTEPS: int = 4

@onready var track_root: Node3D = $TrackRoot
@onready var player_car: CarAssembler3D = $PlayerCar
@onready var bot_car: CarAssembler3D = $BotCar
@onready var cam: Camera3D = $Camera3D

@onready var telemetry_bg: PanelContainer = $HUD/Root/TelemetryBg
@onready var gear_big_lbl: Label = $HUD/Root/TelemetryBg/TeleHBox/GearBoxV/GearBigLabel
@onready var info_lbl: Label = $HUD/Root/TelemetryBg/TeleHBox/InfoLabel
@onready var status_lbl: Label = $HUD/Root/StatusLabel
@onready var progress_bg: Panel = $HUD/Root/ProgressBg
@onready var finish_tag_lbl: Label = $HUD/Root/ProgressBg/FinishTag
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
var race_distance_m: float = 500.0
var dist_label: String = "500 м"
var is_free_run: bool = true
var cur_round: int = 1
var total_rounds: int = 1
var round_banner: String = "ВІЛЬНИЙ ЗАЇЗД"
var next_action_mode: String = "free_retry"

var p_speed: float = 0.0
var p_accel: float = 0.0
var p_rpm: float = 1000.0
var p_gear: int = 1
var p_boost: float = 0.0
var p_torque_nm: float = 0.0
var p_clutch_engage: float = 1.0
var p_engine_heat: float = 0.0
var p_overheat_warned: bool = false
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
var b_cd_area: float = 0.72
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
	race_distance_m = maxf(100.0, GameManager.selected_distance_m)
	dist_label = GameData.format_distance_label(race_distance_m)
	finish_tag_lbl.text = dist_label

	var tid: String = str(tourney["id"])
	is_free_run = (tid == "free" or int(tourney.get("rounds", 1)) <= 1)
	total_rounds = clampi(int(tourney.get("rounds", 1)), 1, 10)
	cur_round = 1 if is_free_run else clampi(GameManager.tournament_round, 1, total_rounds)
	if is_free_run:
		round_banner = "ВІЛЬНИЙ ЗАЇЗД"
	elif cur_round >= total_rounds:
		round_banner = "ФІНАЛ %d/%d" % [cur_round, total_rounds]
	else:
		round_banner = "РАУНД %d/%d" % [cur_round, total_rounds]

	cam.far = maxf(1600.0, race_distance_m + BRAKE_ZONE_M + 600.0)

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
	nos_btn.pressed.connect(_on_toggle_nos)

	shift_up_btn.pressed.connect(_on_shift_up)
	shift_down_btn.pressed.connect(_on_shift_down)
	cam_mode_btn.pressed.connect(_on_cycle_camera)
	restart_btn.pressed.connect(_on_primary_finish_action)
	garage_btn.pressed.connect(_on_go_garage)
	top_garage_btn.pressed.connect(_on_go_garage)

	finish_actions.visible = false
	_update_nos_btn_visual()
	status_lbl.text = "%s (%s)\nТРИМАЙ ЗЧЕПЛЕННЯ + ГАЗ (2-STEP LAUNCH)!" % [round_banner, dist_label]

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
	if v:
		p_clutch_engage = 0.0

func _on_toggle_nos() -> void:
	if p_nos_left <= 0.0:
		nos_held = false
	else:
		nos_held = not nos_held
	_update_nos_btn_visual()

func _update_nos_btn_visual() -> void:
	if p_nos_left <= 0.0:
		nos_btn.disabled = true
		nos_btn.text = "NOS\nВИМК"
		UITheme.style_button(nos_btn, Color(0.10, 0.12, 0.16, 0.82), Color(0.28, 0.32, 0.38, 0.55), 14)
	elif nos_held:
		nos_btn.disabled = false
		nos_btn.text = "NOS\nУВІМК!"
		UITheme.style_cta_button(nos_btn, Color(0.08, 0.54, 0.96, 0.98), 14)
	else:
		nos_btn.disabled = false
		nos_btn.text = "NOS\nВИМК"
		UITheme.style_accent_button(nos_btn, Color(0.16, 0.68, 1.0, 1.0), 14)

func _on_primary_finish_action() -> void:
	if next_action_mode == "next_round":
		get_tree().reload_current_scene()
		return
	if next_action_mode == "reenter_tourney":
		if GameManager.start_selected_tournament():
			get_tree().reload_current_scene()
		return
	get_tree().reload_current_scene()

func _on_go_garage() -> void:
	# Якщо гравець виходить достроково посеред турніру — внесок згорає, виплата $0
	if GameManager.tournament_fee_paid:
		GameManager.forfeit_or_lose_tournament()
	get_tree().change_scene_to_file("res://scenes/garage_3d.tscn")

func _setup_bot() -> void:
	var min_h: float = float(tourney.get("min_hp", 0))
	var max_h: float = float(tourney.get("max_hp", 99999))
	var player_hp: float = float(specs["hp"])
	var bot_mult: float = float(tourney.get("bot_hp_mult", 0.98))

	if is_free_run:
		b_hp = maxf(70.0, player_hp * bot_mult * randf_range(0.95, 1.01))
	else:
		# Плавне зростання потужності суперників від 1-го раунду до ФІНАЛУ суворо всередині [min_hp, max_hp]
		var round_t: float = 1.0 if total_rounds <= 1 else float(cur_round - 1) / float(total_rounds - 1)
		if max_h < 90000.0:
			var low_anchor: float = maxf(maxf(70.0, min_h), minf(max_h * 0.76, player_hp * 0.88))
			var high_anchor: float = clampf(maxf(player_hp * bot_mult, min_h + (max_h - min_h) * 0.92), low_anchor, max_h)
			var target_hp: float = lerpf(low_anchor, high_anchor, round_t) * randf_range(0.985, 1.015)
			b_hp = clampf(target_hp, maxf(65.0, min_h), max_h)
		else:
			var unlim_mult: float = lerpf(0.90, 1.04, round_t) * bot_mult
			b_hp = maxf(maxf(75.0, min_h), player_hp * unlim_mult * randf_range(0.98, 1.02))

	# Обираємо 3D-кузов бота, що відповідає його класу потужності
	var candidates: Array = []
	for c_var: Variant in GameData.CARS:
		if c_var is Dictionary:
			var cd: Dictionary = c_var as Dictionary
			var base_c_hp: float = float(cd["base_hp"])
			if b_hp >= base_c_hp * 0.70 and b_hp <= base_c_hp * 3.8 + 180.0:
				candidates.append(cd)
	var cdata: Dictionary = GameData.CARS[0] as Dictionary
	if not candidates.is_empty():
		cdata = candidates[randi() % candidates.size()] as Dictionary
	else:
		cdata = GameData.CARS[clampi(int(b_hp / 300.0), 0, GameData.CARS.size() - 1)] as Dictionary

	b_weight = clampf(float(cdata["base_weight"]) * randf_range(0.88, 1.02), 640.0, 1780.0)
	var need_slick_grip: float = 0.62 if b_hp > 380.0 else 0.0
	if b_hp > 950.0:
		need_slick_grip = 1.05
	b_grip = float(cdata["base_grip"]) + need_slick_grip
	b_cd_area = float(cdata["drag_cd"]) * float(cdata.get("frontal_area", 2.05))

	var bot_specs: Dictionary = {
		"car_model": str(cdata["model"]),
		"eng_scale": float(cdata["eng_scale"]),
		"engine_model": str(cdata["stock_eng"]),
		"paint_idx": 0,
		"paint_color": cdata["default_paint"] as Color,
		"use_drag_wheels": b_hp > 380.0,
		"wheelie_bar": b_hp > 680.0,
		"parachute": b_hp > 1050.0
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
		p.amount = 24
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
	var start_back: float = 40.0
	var strip_end: float = race_distance_m + BRAKE_ZONE_M
	var total_len: float = strip_end + start_back
	var center_z: float = (strip_end - start_back) * 0.5

	var asphalt_mat: StandardMaterial3D = StandardMaterial3D.new()
	asphalt_mat.albedo_color = Color(0.11, 0.115, 0.13)
	asphalt_mat.roughness = 0.78
	_add_box_mesh(Vector3(0.0, -0.05, center_z), Vector3(16.0, 0.1, total_len), asphalt_mat)

	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.14, 0.17, 0.12)
	ground_mat.roughness = 0.95
	_add_box_mesh(Vector3(-42.0, -0.10, center_z), Vector3(68.0, 0.1, total_len + 20.0), ground_mat)
	_add_box_mesh(Vector3(42.0, -0.10, center_z), Vector3(68.0, 0.1, total_len + 20.0), ground_mat)

	var yellow_mat: StandardMaterial3D = StandardMaterial3D.new()
	yellow_mat.albedo_color = Color(0.92, 0.76, 0.14)
	var white_mat: StandardMaterial3D = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.92, 0.92, 0.94)
	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.52, 0.54, 0.58)
	wall_mat.roughness = 0.85

	_add_box_mesh(Vector3(0.0, 0.01, center_z), Vector3(0.22, 0.02, total_len - 10.0), yellow_mat)
	_add_box_mesh(Vector3(-6.8, 0.01, center_z), Vector3(0.20, 0.02, total_len - 10.0), white_mat)
	_add_box_mesh(Vector3(6.8, 0.01, center_z), Vector3(0.20, 0.02, total_len - 10.0), white_mat)

	_add_box_mesh(Vector3(0.0, 0.015, 0.0), Vector3(13.6, 0.02, 0.45), white_mat)
	_add_box_mesh(Vector3(0.0, 0.015, race_distance_m), Vector3(13.6, 0.02, 1.5), white_mat)

	_add_box_mesh(Vector3(-8.4, 0.55, center_z), Vector3(0.7, 1.1, total_len), wall_mat)
	_add_box_mesh(Vector3(8.4, 0.55, center_z), Vector3(0.7, 1.1, total_len), wall_mat)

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

	# MultiMesh для ліхтарних стовпів (всього 2 draw calls навіть на трасі 2 км!)
	var pole_step: int = 80 if race_distance_m >= 1000.0 else 50
	var pole_z_list: Array[float] = []
	var cur_pz: int = 0
	var max_pz: int = int(strip_end) - 30
	while cur_pz <= max_pz:
		pole_z_list.append(float(cur_pz))
		cur_pz += pole_step

	var pole_count: int = pole_z_list.size() * 2
	if pole_count > 0:
		var pole_box: BoxMesh = BoxMesh.new()
		pole_box.size = Vector3(0.28, 9.0, 0.28)
		pole_box.material = pole_mat
		var mm_poles: MultiMesh = MultiMesh.new()
		mm_poles.transform_format = MultiMesh.TRANSFORM_3D
		mm_poles.mesh = pole_box
		mm_poles.instance_count = pole_count

		var lamp_box: BoxMesh = BoxMesh.new()
		lamp_box.size = Vector3(3.2, 0.22, 0.55)
		lamp_box.material = lamp_mat
		var mm_lamps: MultiMesh = MultiMesh.new()
		mm_lamps.transform_format = MultiMesh.TRANSFORM_3D
		mm_lamps.mesh = lamp_box
		mm_lamps.instance_count = pole_count

		var idx_m: int = 0
		var pole_sides: Array[float] = [-9.2, 9.2]
		for pz_val: float in pole_z_list:
			for side: float in pole_sides:
				mm_poles.set_instance_transform(idx_m, Transform3D(Basis.IDENTITY, Vector3(side, 4.5, pz_val)))
				mm_lamps.set_instance_transform(idx_m, Transform3D(Basis.IDENTITY, Vector3(side * 0.82, 8.8, pz_val)))
				idx_m += 1

		var mmi_p: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_p.multimesh = mm_poles
		track_root.add_child(mmi_p)

		var mmi_l: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi_l.multimesh = mm_lamps
		track_root.add_child(mmi_l)

	# Арки дистанції (рідкий крок під обрану довжину + обов'язкова фінішна арка)
	var gate_step: int = 50
	if race_distance_m >= 2000.0:
		gate_step = 500
	elif race_distance_m >= 1000.0:
		gate_step = 250
	elif race_distance_m >= 500.0:
		gate_step = 100

	var finish_i: int = int(round(race_distance_m))
	var gm: int = gate_step
	while gm <= finish_i:
		var is_fin: bool = (gm == finish_i)
		_spawn_distance_arch(float(gm), is_fin, red_mat if is_fin else pole_mat)
		gm += gate_step
	if finish_i % gate_step != 0:
		_spawn_distance_arch(race_distance_m, true, red_mat)

func _spawn_distance_arch(z: float, is_finish: bool, arch_mat: Material) -> void:
	_add_box_mesh(Vector3(0.0, 6.6, z), Vector3(18.6, 0.85, 0.35), arch_mat)
	var lbl3d: Label3D = Label3D.new()
	lbl3d.text = ("ФІНІШ %s" % dist_label) if is_finish else ("%d м" % int(round(z)))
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
	gear_ratios.clear()
	var raw_arr: Array = specs.get("gear_ratios_raw", [3.25, 2.08, 1.44, 1.06, 0.84]) as Array
	for r_v: Variant in raw_arr:
		gear_ratios.append(float(r_v))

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

	var sub_dt: float = delta / float(PHYSICS_SUBSTEPS)
	for _s: int in range(PHYSICS_SUBSTEPS):
		_substep_player(sub_dt)
		_substep_bot(sub_dt)

	player_car.set_nos_flames(nos_held and gas_held and p_nos_left > 0.0 and not clutch_held and not p_finished)
	_set_smoke(not p_finished and p_slip_ratio > 0.16)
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

func _step_boost_pressure(dt: float, rpm: float, redline: float, throttle: float, load_factor: float) -> void:
	var max_b: float = float(specs["boost_max"])
	var btype: String = str(specs.get("boost_type", "na"))
	if max_b <= 0.0 or btype == "na":
		p_boost = 0.0
		return

	if throttle <= 0.05:
		# Скидання тиску через BOV / байпас при закритті дроселя або перемиканні
		var dump_rate: float = 5.5 if btype == "turbo" else 9.0
		p_boost = maxf(0.0, p_boost - dump_rate * dt)
		return

	var rpm_ratio: float = clampf(rpm / maxf(2000.0, redline), 0.12, 1.05)
	if btype == "roots" or btype == "screw":
		# Механічний компресор об'ємного типу: майже миттєвий буст з низів, лінійна полиця
		var low_fill: float = 0.78 if btype == "roots" else 0.72
		var target_sc: float = max_b * clampf(low_fill + (1.0 - low_fill) * rpm_ratio, 0.65, 1.0)
		p_boost = lerpf(p_boost, target_sc, clampf(dt * float(specs["spool_rate"]), 0.0, 1.0))
	elif btype == "centrifugal":
		# Відцентровий нагнітач: тиск росте пропорційно квадрату обертів!
		var target_cent: float = max_b * clampf(rpm_ratio * rpm_ratio, 0.06, 1.0)
		p_boost = lerpf(p_boost, target_cent, clampf(dt * float(specs["spool_rate"]), 0.0, 1.0))
	else:
		# Турбіна / Бі-Турбо: реальний турболаг — спул залежить від потоку вихлопу (RPM вище порогу та навантаження)
		var spool_min: float = float(specs.get("spool_rpm_min", 3000.0))
		if rpm < spool_min * 0.72:
			p_boost = maxf(0.0, p_boost - 1.6 * dt)
		else:
			var flow_norm: float = clampf((rpm - spool_min * 0.65) / maxf(1200.0, redline - spool_min * 0.65), 0.05, 1.15)
			var target_trb: float = max_b * clampf(flow_norm * 1.15, 0.15, 1.0)
			var spool_spd: float = float(specs["spool_rate"]) * flow_norm * (0.45 + 0.55 * load_factor)
			if p_boost < target_trb:
				p_boost = minf(target_trb, p_boost + spool_spd * dt)
			else:
				p_boost = maxf(target_trb, p_boost - 1.8 * dt)

func _compute_engine_torque_nm(rpm: float, redline: float, active_nos_hp: float, dt: float) -> float:
	# Крива крутного моменту атмосферної бази залежно від кількості клапанів (2V низи vs 4V/5V верхи)
	var rpm_norm: float = clampf((rpm - 900.0) / maxf(1500.0, redline - 900.0), 0.0, 1.05)
	var peak_pos: float = float(specs.get("peak_rpm_ratio", 0.65))
	var low_m: float = float(specs.get("low_tq_mult", 1.0))
	var high_m: float = float(specs.get("high_tq_mult", 1.0))

	var shape: float = 1.0
	if rpm_norm <= peak_pos:
		var u: float = clampf(rpm_norm / maxf(0.15, peak_pos), 0.0, 1.0)
		shape = lerpf(0.66 * low_m, 1.0, sin(u * PI * 0.5))
	else:
		var v: float = clampf((rpm_norm - peak_pos) / maxf(0.12, 1.0 - peak_pos), 0.0, 1.2)
		shape = lerpf(1.0, 0.78 * high_m, clampf(v * v, 0.0, 1.0))

	var base_tq: float = float(specs["peak_na_torque_nm"]) * shape
	var boost_mult: float = 1.0 + p_boost * float(specs.get("boost_eff", 0.45))
	var tq: float = base_tq * boost_mult

	# Внесок NOS: Tq_nos = (HP_nos * 7127) / RPM
	if active_nos_hp > 0.0:
		tq += (active_nos_hp * 7127.0) / maxf(2200.0, rpm)

	# Передув понад міцність блоку/поршнів -> перегрів/детонація на верхах та втрата потужності
	var safe_b: float = float(specs.get("max_safe_boost", 2.0))
	if p_boost > safe_b + 0.03:
		var excess: float = p_boost - safe_b
		p_engine_heat = clampf(p_engine_heat + excess * (0.28 + 0.45 * rpm_norm) * dt, 0.0, 1.0)
		if p_engine_heat > 0.35 and not p_overheat_warned:
			p_overheat_warned = true
			status_lbl.text = "ДЕТОНАЦІЯ! ПЕРЕДУВ МОТОРА!"
			feedback_timer = 1.1
	else:
		p_engine_heat = maxf(0.0, p_engine_heat - 0.12 * dt)

	if p_engine_heat > 0.15:
		var loss: float = clampf(p_engine_heat * 0.42 * (0.5 + 0.5 * rpm_norm), 0.0, 0.45)
		tq *= (1.0 - loss)

	# Жорстка відсічка обертів (Rev Limiter) — ріже подачу палива при впиранні в redline!
	if rpm >= redline - 45.0:
		tq *= 0.08
	elif rpm >= redline - 160.0:
		tq *= 0.45

	return maxf(0.0, tq)

func _handle_staging(delta: float) -> void:
	var redline: float = float(specs["redline"])
	# 2-Step Launch Control під час утримання зчеплення + газу на старті
	var launch_rpm_cap: float = redline * 0.80
	if gas_held:
		var cap: float = launch_rpm_cap if clutch_held else (redline - 60.0)
		p_rpm = minf(cap, p_rpm + 9800.0 * delta)
		var staging_load: float = 0.78 if clutch_held else 0.22
		_step_boost_pressure(delta, p_rpm, redline, 1.0, staging_load)
	else:
		p_rpm = maxf(950.0, p_rpm - 7200.0 * delta)
		_step_boost_pressure(delta, p_rpm, redline, 0.0, 0.0)
	p_clutch_engage = 0.0 if clutch_held else 1.0
	_set_smoke(false)

func _substep_player(dt: float) -> void:
	var redline: float = float(specs["redline"])
	var mass: float = float(specs["weight"])
	var wheel_r: float = maxf(0.24, float(specs.get("wheel_radius", 0.33)))
	var cd_area: float = float(specs["drag_cd"]) * float(specs.get("frontal_area", 2.05))
	var aero_force: float = 0.5 * AIR_DENSITY * cd_area * p_speed * p_speed
	var rolling_force: float = mass * GRAVITY * 0.015

	if p_finished:
		var has_chute: bool = bool(specs["parachute"])
		var chute_area: float = 0.0
		if has_chute:
			p_chute_prog = minf(1.0, p_chute_prog + dt * 3.2)
			player_car.set_parachute_deployed(p_chute_prog)
			chute_area = 8.5 * p_chute_prog
		var chute_drag: float = 0.5 * AIR_DENSITY * chute_area * p_speed * p_speed
		var mech_brake_force: float = mass * 13.5
		var total_brake_dec: float = (mech_brake_force + aero_force + chute_drag + rolling_force) / mass
		p_speed = maxf(0.0, p_speed - total_brake_dec * dt)
		p_accel = -total_brake_dec
		p_wheelie_angle = lerpf(p_wheelie_angle, 0.0, clampf(dt * 6.0, 0.0, 1.0))
		player_car.rotation.x = -p_wheelie_angle
		player_car.position.y = lerpf(player_car.position.y, 0.0, clampf(dt * 6.0, 0.0, 1.0))
		player_car.position.z += p_speed * dt
		player_car.spin_wheels_step(p_speed, 0.0, dt)
		return

	if p_shift_lock > 0.0:
		p_shift_lock = maxf(0.0, p_shift_lock - dt)

	# Плавне але швидке замикання зчеплення після відпускання педалі (передає ударний імпульс на старті)
	if clutch_held:
		p_clutch_engage = 0.0
	else:
		p_clutch_engage = minf(1.0, p_clutch_engage + dt * 7.5)

	var cur_gear_ratio: float = gear_ratios[p_gear - 1]
	var final_drive: float = float(specs["final_drive"])
	var total_ratio: float = cur_gear_ratio * final_drive
	var dt_eff: float = float(specs.get("drivetrain_eff", 0.90))

	# Оберти коліс, перераховані до валу двигуна: RPM_sync = (v / (2*pi*R)) * 60 * total_ratio
	var wheel_sync_rpm: float = (p_speed / (TAU * wheel_r)) * 60.0 * total_ratio

	var throttle: float = 1.0 if (gas_held and p_shift_lock <= 0.0) else 0.0
	# Під час дуже швидкого перемикання Powerglide буст майже не падає
	var boost_throttle: float = throttle
	if p_shift_lock > 0.0 and gas_held and float(specs["shift_delay"]) <= 0.04:
		boost_throttle = 0.75

	var active_nos_hp: float = 0.0
	if nos_held and throttle > 0.5 and p_nos_left > 0.0 and p_clutch_engage > 0.4:
		active_nos_hp = float(specs["nos_hp"])
		p_nos_left = maxf(0.0, p_nos_left - dt)
		if p_nos_left <= 0.0:
			nos_held = false
			_update_nos_btn_visual()

	var load_f: float = clampf(p_clutch_engage * (0.55 + 0.45 * clampf(p_speed / 35.0, 0.0, 1.0)), 0.15, 1.0)
	_step_boost_pressure(dt, p_rpm, redline, boost_throttle, load_f)

	if throttle > 0.5:
		p_torque_nm = _compute_engine_torque_nm(p_rpm, redline, active_nos_hp, dt)
	else:
		p_torque_nm = 0.0
		p_engine_heat = maxf(0.0, p_engine_heat - 0.14 * dt)

	var drive_force: float = 0.0
	p_slip_ratio = 0.0

	if p_clutch_engage <= 0.02 or p_shift_lock > 0.0:
		# Вижате зчеплення або розрив потоку потужності під час перемикання передачі
		if gas_held and p_shift_lock <= 0.0:
			p_rpm = minf(redline - 30.0, p_rpm + 11500.0 * dt)
		else:
			p_rpm = maxf(950.0, p_rpm - 5200.0 * dt)
	else:
		# Динамічний перерозподіл ваги на задню вісь: delta_W = (m * a * h_cg) / L
		var wheelbase: float = maxf(2.1, float(specs.get("wheelbase", 2.65)))
		var cg_h: float = float(specs.get("cg_height", 0.52))
		var static_rear_N: float = mass * GRAVITY * 0.54
		var delta_weight_N: float = clampf((mass * maxf(0.0, p_accel) * cg_h) / wheelbase, 0.0, mass * GRAVITY * 0.44)
		var rear_normal_N: float = static_rear_N + delta_weight_N

		# Максимальна сила зачепу шин: F_max = mu * N_rear
		var mu_static: float = float(specs["grip"]) * 0.96
		var max_grip_force: float = mu_static * rear_normal_N

		# Момент, що передається через диск зчеплення + інерційний удар при різкому киданні зчеплення!
		var slip_rpm_diff: float = maxf(0.0, p_rpm - wheel_sync_rpm)
		var clutch_shock_nm: float = 0.0
		if p_clutch_engage < 0.95 and slip_rpm_diff > 600.0:
			clutch_shock_nm = minf(p_torque_nm * 0.55 + slip_rpm_diff * 0.09, 950.0)

		var transmitted_tq: float = (p_torque_nm + clutch_shock_nm) * p_clutch_engage
		var engine_braking_force: float = 0.0
		if throttle < 0.1:
			engine_braking_force = (0.022 * p_rpm * total_ratio) / wheel_r

		var wheel_force_demand: float = (transmitted_tq * total_ratio * dt_eff) / wheel_r

		if wheel_force_demand > max_grip_force:
			# Пробуксовка задніх коліс: динамічний коефіцієнт тертя падає при сильному буксі (особливо на дорожній гумі!)
			var excess_ratio: float = (wheel_force_demand - max_grip_force) / maxf(200.0, max_grip_force)
			p_slip_ratio = clampf(excess_ratio, 0.0, 1.8)
			var is_slick: bool = bool(specs["use_drag_wheels"])
			var slip_penalty: float = minf(0.20 if is_slick else 0.42, p_slip_ratio * (0.14 if is_slick else 0.30))
			drive_force = max_grip_force * (1.0 - slip_penalty)
		else:
			drive_force = wheel_force_demand - engine_braking_force

		# Розрахунок RPM з урахуванням пробуксовки коліс та проковзування зчеплення
		var free_rev_rpm: float = minf(redline, wheel_sync_rpm + p_slip_ratio * 1850.0)
		if p_clutch_engage < 0.95:
			p_rpm = lerpf(p_rpm, maxf(950.0, free_rev_rpm), clampf(dt * (4.0 + 14.0 * p_clutch_engage), 0.0, 1.0))
		else:
			p_rpm = clampf(lerpf(p_rpm, maxf(950.0, free_rev_rpm), clampf(dt * 26.0, 0.0, 1.0)), 950.0, redline)

	# Фізика Віллі (відрив передньої осі, коли момент на задній осі піднімає ніс: F_drive * h_cg > W_front * L_front)
	var wheelbase_w: float = maxf(2.1, float(specs.get("wheelbase", 2.65)))
	var cg_hw: float = float(specs.get("cg_height", 0.52))
	var wheelie_threshold_N: float = (mass * GRAVITY * 0.46 * (wheelbase_w * 0.48)) / maxf(0.32, cg_hw)
	var lift_moment: float = 0.0
	if drive_force > wheelie_threshold_N * 0.88 and p_speed < 68.0:
		lift_moment = ((drive_force - wheelie_threshold_N * 0.88) / (mass * GRAVITY)) * 2.35

	var has_wbar: bool = bool(specs["wheelie_bar"])
	var max_wheelie_rad: float = 0.11 if has_wbar else 0.40
	var gravity_restore: float = -sin(maxf(0.0, p_wheelie_angle)) * 9.5 - p_wheelie_angle * 8.0 - p_wheelie_vel * 5.2
	p_wheelie_vel += (lift_moment + gravity_restore) * dt
	p_wheelie_angle += p_wheelie_vel * dt

	if p_wheelie_angle >= max_wheelie_rad:
		p_wheelie_angle = max_wheelie_rad
		if p_wheelie_vel > 0.0:
			p_wheelie_vel = 0.0
	elif p_wheelie_angle <= 0.0:
		p_wheelie_angle = 0.0
		if p_wheelie_vel < 0.0:
			p_wheelie_vel = 0.0

	# Без віллі-бару при небезпечному куті (>14°) машину кренить/шкребе бампером, зачіп і тяга різко падають!
	if not has_wbar and p_wheelie_angle > 0.23:
		var danger_k: float = clampf((p_wheelie_angle - 0.23) / 0.17, 0.0, 1.0)
		drive_force *= (1.0 - 0.72 * danger_k)
		if feedback_timer <= 0.0:
			status_lbl.text = "НЕБЕЗПЕЧНЕ ВІЛЛІ! СКИНЬ ГАЗ АБО ПОСТАВ ВІЛЛІ-БАР!"
			feedback_timer = 0.45

	player_car.rotation.x = -p_wheelie_angle
	player_car.position.y = sin(p_wheelie_angle) * (wheelbase_w * 0.42)

	# Другий закон Ньютона: a = (F_drive - F_aero - F_roll) / m
	var net_force: float = drive_force - aero_force - (rolling_force if p_speed > 0.05 else 0.0)
	p_accel = net_force / mass
	p_speed = maxf(0.0, p_speed + p_accel * dt)
	player_car.position.z += p_speed * dt
	player_car.spin_wheels_step(p_speed, p_slip_ratio, dt)

	if p_time_0_100 == 0.0 and p_speed * 3.6 >= 100.0:
		p_time_0_100 = race_time

	if player_car.position.z >= race_distance_m:
		_finish_player()

func _substep_bot(dt: float) -> void:
	var aero_b: float = 0.5 * AIR_DENSITY * b_cd_area * b_speed * b_speed
	var roll_b: float = b_weight * GRAVITY * 0.015
	if b_finished:
		var dec_b: float = (b_weight * (24.0 if b_hp > 1050.0 else 14.0) + aero_b + roll_b) / b_weight
		b_speed = maxf(0.0, b_speed - dec_b * dt)
		bot_car.position.z += b_speed * dt
		bot_car.spin_wheels_step(b_speed, 0.0, dt)
		return

	# Реальна потужносна та зачіпна фізика бота: P_watts = HP * 745.7 * dt_eff -> F = P / v, обмежена F_grip з переносом ваги
	var bot_power_w: float = b_hp * 745.7 * 0.89
	var eff_v: float = maxf(4.2, b_speed)
	var power_force: float = bot_power_w / eff_v
	var grip_force_b: float = b_grip * 0.94 * b_weight * GRAVITY * 0.66
	var drive_b: float = minf(grip_force_b, power_force)
	var acc_b: float = (drive_b - aero_b - roll_b) / b_weight
	b_speed = maxf(0.0, b_speed + acc_b * dt)
	bot_car.position.z += b_speed * dt
	bot_car.spin_wheels_step(b_speed, 0.0, dt)
	if bot_car.position.z >= race_distance_m:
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
		var cur_r: float = gear_ratios[p_gear - 1]
		var next_r: float = gear_ratios[p_gear]
		if p_rpm >= redline * 0.86 and p_rpm <= redline * 0.985:
			status_lbl.text = "ІДЕАЛЬНЕ ПЕРЕМИКАННЯ!"
			feedback_timer = 0.7
		elif p_rpm < redline * 0.65:
			status_lbl.text = "ЗАРАНО! ПРОВАЛ ОБЕРТІВ!"
			feedback_timer = 0.75
		p_gear += 1
		# Чесне падіння обертів пропорційно передаточним числам: rpm_new = rpm * (next_ratio / cur_ratio)
		p_rpm = clampf(p_rpm * (next_r / maxf(0.1, cur_r)), 1000.0, redline)
		p_shift_lock = float(specs["shift_delay"])
		if str(specs.get("boost_type", "na")) == "turbo" and p_shift_lock > 0.05:
			p_boost *= 0.80

func _on_shift_down() -> void:
	if not green_light or p_finished:
		return
	if p_gear > 1:
		var redline: float = float(specs["redline"])
		var cur_r: float = gear_ratios[p_gear - 1]
		var prev_r: float = gear_ratios[p_gear - 2]
		p_gear -= 1
		p_rpm = clampf(p_rpm * (prev_r / maxf(0.1, cur_r)), 1000.0, redline)
		p_shift_lock = float(specs["shift_delay"])

func _finish_player() -> void:
	p_finished = true
	p_finish_time = race_time
	p_trap_kmh = p_speed * 3.6
	GameManager.record_best_time(p_finish_time)

	var won: bool = (not b_finished) or (p_finish_time <= b_finish_time)
	var t100_s: String = ("%.2f с" % p_time_0_100) if p_time_0_100 > 0.0 else "--"
	var tele_line: String = "%s: %.2f с | Вихід: %.0f км/год | 0-100: %s" % [dist_label, p_finish_time, p_trap_kmh, t100_s]

	if is_free_run:
		GameManager.forfeit_or_lose_tournament()
		next_action_mode = "free_retry"
		restart_btn.visible = true
		restart_btn.disabled = false
		restart_btn.text = "ЩЕ РАЗ ($0)"
		garage_btn.text = "В ГАРАЖ"
		var res_free: String = "ФІНІШ ПЕРШИМ! ($0 — Тренування)" if won else "ПОРАЗКА ($0 — Тренування)"
		status_lbl.text = "%s\n%s" % [res_free, tele_line]
	elif won:
		if cur_round < total_rounds:
			# Проміжний раунд виграно: гроші НЕ видаються, перехід до наступного суперника без внеску
			GameManager.advance_tournament_round()
			next_action_mode = "next_round"
			restart_btn.visible = true
			restart_btn.disabled = false
			restart_btn.text = "Наступний суперник ->"
			garage_btn.text = "Знятися (в гараж)"
			status_lbl.text = "РАУНД %d/%d ПРОЙДЕНО!\n%s" % [cur_round, total_rounds, tele_line]
		else:
			# Перемога у ФІНАЛІ турніру!
			var full_prize: int = GameManager.complete_tournament_victory()
			var fee_again: int = int(tourney.get("entry_fee", 0))
			next_action_mode = "reenter_tourney"
			restart_btn.visible = true
			restart_btn.disabled = GameManager.money < fee_again
			restart_btn.text = "Знову в турнір (-$%d)" % fee_again
			garage_btn.text = "В ГАРАЖ"
			status_lbl.text = "ТУРНІР ВИГРАНО! +$%d\n%s" % [full_prize, tele_line]
	else:
		# Поразка в будь-якому раунді: виліт, $0, внесок згорів
		GameManager.forfeit_or_lose_tournament()
		var fee_retry: int = int(tourney.get("entry_fee", 0))
		next_action_mode = "reenter_tourney"
		restart_btn.visible = fee_retry > 0 and GameManager.money >= fee_retry
		restart_btn.disabled = GameManager.money < fee_retry
		restart_btn.text = "Нова спроба (-$%d)" % fee_retry
		garage_btn.text = "В ГАРАЖ"
		status_lbl.text = "ВИБУВАННЯ (%s) — $0, ВНЕСОК ЗГОРІВ\n%s" % [round_banner, tele_line]

	top_garage_btn.text = "< ЗНЯТИСЯ" if GameManager.tournament_fee_paid else "< ГАРАЖ"
	finish_actions.visible = true

func _update_ui() -> void:
	var kmh: int = int(p_speed * 3.6)
	var p_dist: float = clampf(player_car.position.z, 0.0, race_distance_m)
	var b_dist: float = clampf(bot_car.position.z, 0.0, race_distance_m)

	gear_big_lbl.text = "%d" % p_gear
	info_lbl.text = "[%s]  %d км/год (%.0f Нм)\nДистанція: %d / %d м\nЧас: %.2f с  (Суперник: %.0f к.с.)" % [
		round_banner, kmh, p_torque_nm, int(p_dist), int(race_distance_m), race_time, b_hp
	]

	var track_px: float = maxf(120.0, progress_bg.size.x - 96.0)
	player_dot.position.x = 38.0 + (p_dist / race_distance_m) * track_px
	bot_dot.position.x = 38.0 + (b_dist / race_distance_m) * track_px

	tach_lbl.text = "RPM: %d / %d" % [int(p_rpm), int(float(specs["redline"]))]
	boost_lbl.text = "BOOST: %.2f Bar" % p_boost
	tach_bar.value = p_rpm
	boost_bar.value = p_boost

	var nos_total: float = float(specs["nos_time"])
	var nos_pct: float = (p_nos_left / maxf(0.01, nos_total)) * 100.0 if nos_total > 0.0 else 0.0
	nos_bar.value = nos_pct

	var state_tag: String = "OK"
	if p_engine_heat > 0.25:
		state_tag = "ПЕРЕДУВ / ДЕТОНАЦІЯ! (-%d%%)" % int(p_engine_heat * 40.0)
		heat_lbl.modulate = Color(1.0, 0.32, 0.28)
	elif p_slip_ratio > 0.16:
		state_tag = "БУКС КОЛІС!"
		heat_lbl.modulate = Color(1.0, 0.82, 0.28)
	elif p_wheelie_angle > 0.07:
		state_tag = "ВІЛЛІ (%.0f°)" % rad_to_deg(p_wheelie_angle)
		heat_lbl.modulate = Color(0.38, 0.94, 1.0)
	else:
		heat_lbl.modulate = Color(0.84, 0.90, 0.98)
	heat_lbl.text = "Статус: %s  |  NOS: %d%%" % [state_tag, int(nos_pct)]

	var redline: float = float(specs["redline"])
	if p_rpm >= redline * 0.97:
		tach_bar.modulate = Color(1.0, 0.26, 0.26)
		gear_big_lbl.modulate = Color(1.0, 0.28, 0.28)
	elif p_rpm >= redline * 0.86:
		tach_bar.modulate = Color(0.28, 1.0, 0.48)
		gear_big_lbl.modulate = Color(0.30, 1.0, 0.55)
	else:
		tach_bar.modulate = Color(0.88, 0.94, 1.0)
		gear_big_lbl.modulate = Color(1.0, 1.0, 1.0)
