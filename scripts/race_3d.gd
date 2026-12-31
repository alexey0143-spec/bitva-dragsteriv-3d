extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const UITheme = preload("res://scripts/ui_theme.gd")
const BeamNG = preload("res://scripts/beamng_hud.gd")
const ASPHALT_SHADER: Shader = preload("res://shaders/asphalt_pbr.gdshader")
const CAM_LABELS: Array[String] = ["КАМ: ЗБОКУ", "КАМ: ЗЗАДУ", "КАМ: КРИЛО"]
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
var p_reaction_time: float = -1.0
var p_finished: bool = false
var p_finish_time: float = 0.0
var p_trap_kmh: float = 0.0
var p_chute_prog: float = 0.0

var b_hp: float = 150.0
var b_weight: float = 1150.0
var b_grip: float = 1.0
var b_cd_area: float = 0.72
var b_speed: float = 0.0
var b_slip_ratio: float = 0.0
var b_finished: bool = false
var b_finish_time: float = 0.0
var b_nos_used: bool = false
var b_nos_left: float = 0.0
var b_nos_hp: float = 0.0

var gas_held: bool = false
var clutch_held: bool = false
var nos_held: bool = false
var cam_mode: int = 0

var stage_timer: float = 0.0
var green_light: bool = false
var race_time: float = 0.0
var feedback_timer: float = 0.0
var _last_ui_dt: float = 0.016
var _staging_pop_cd: float = 0.0
var _tree_beep_step: int = 0

var smoke_left: GPUParticles3D = null
var smoke_right: GPUParticles3D = null
var tacho_widget: BeamNG.TachoWidget = null
var pedals_widget: BeamNG.PedalsEngineWidget = null
var p_slipstream_active: bool = false
var slipstream_lbl: Label = null
var wind_overlay: Control = null
static var _road_tex_cache: Dictionary = {}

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

	var cur_map: String = GameManager.selected_map_id
	_apply_hud_theme()
	_build_track_environment(cur_map, race_distance_m + BRAKE_ZONE_M)
	player_car.build_car(specs)
	_setup_bot()
	var is_night: bool = (cur_map == "night_highway")
	player_car.set_night_headlights(is_night, true)
	bot_car.set_night_headlights(is_night, false)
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
	SoundManager.start_vehicle_audio(SoundManager.detect_engine_profile(specs), SoundManager.detect_boost_type(specs))

func _exit_tree() -> void:
	SoundManager.fade_out_engine(0.25)

func _apply_hud_theme() -> void:
	BeamNG.style_panel(telemetry_bg, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_panel(progress_bg, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 4)
	BeamNG.style_panel(tree_panel, Color(0.06, 0.07, 0.09, 0.90), BeamNG.BORDER_BRIGHT, 5)

	player_dot.color = BeamNG.ORANGE
	bot_dot.color = Color(0.84, 0.88, 0.94, 0.92)
	gear_big_lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
	info_lbl.add_theme_color_override("font_color", BeamNG.TEXT_WHITE)
	finish_tag_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)

	# Сенсорні педалі та кнопки керування у стилі BeamNG (темно-графітові з чіткою оранжевою/семантичною рамкою)
	BeamNG.style_pedal(clutch_btn, BeamNG.BLUE, Color(0.07, 0.09, 0.13, 0.84), 6)
	BeamNG.style_pedal(shift_up_btn, BeamNG.ORANGE, Color(0.14, 0.09, 0.05, 0.88), 6)
	BeamNG.style_pedal(shift_down_btn, Color(0.62, 0.66, 0.74, 0.85), BeamNG.BG_BTN, 5)
	BeamNG.style_pedal(gas_btn, BeamNG.GREEN, Color(0.06, 0.14, 0.09, 0.88), 6)
	BeamNG.style_btn(cam_mode_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_btn(top_garage_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_btn_cta(restart_btn, BeamNG.ORANGE, 5)
	BeamNG.style_btn(garage_btn, BeamNG.BG_BTN, BeamNG.BORDER_BRIGHT, 5)

	# Замінюємо стару прямокутну шкалу на процедурні UI Apps BeamNG (Tacho2 + Pedals & Engine)
	gauges_bg.visible = false
	var hud_root: Control = $HUD/Root as Control
	if hud_root != null:
		if tacho_widget == null:
			tacho_widget = BeamNG.TachoWidget.new()
			tacho_widget.name = "BeamNGTacho"
			tacho_widget.anchor_left = 0.5
			tacho_widget.anchor_right = 0.5
			tacho_widget.anchor_top = 1.0
			tacho_widget.anchor_bottom = 1.0
			tacho_widget.offset_left = -102.0
			tacho_widget.offset_right = 102.0
			tacho_widget.offset_top = -212.0
			tacho_widget.offset_bottom = -8.0
			hud_root.add_child(tacho_widget)
		if pedals_widget == null:
			pedals_widget = BeamNG.PedalsEngineWidget.new()
			pedals_widget.name = "BeamNGPedals"
			pedals_widget.anchor_left = 0.0
			pedals_widget.anchor_right = 0.0
			pedals_widget.anchor_top = 0.0
			pedals_widget.anchor_bottom = 0.0
			pedals_widget.offset_left = 14.0
			pedals_widget.offset_top = 104.0
			pedals_widget.offset_right = 184.0
			pedals_widget.offset_bottom = 212.0
			hud_root.add_child(pedals_widget)
		if wind_overlay == null:
			wind_overlay = WindLinesOverlay.new()
			wind_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
			wind_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hud_root.add_child(wind_overlay)
			hud_root.move_child(wind_overlay, 0)
		if slipstream_lbl == null:
			slipstream_lbl = Label.new()
			slipstream_lbl.text = "СЛІПСТРІМ  -35% ОПІР"
			slipstream_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slipstream_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slipstream_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slipstream_lbl.anchor_left = 0.5
			slipstream_lbl.anchor_right = 0.5
			slipstream_lbl.anchor_top = 0.0
			slipstream_lbl.anchor_bottom = 0.0
			slipstream_lbl.offset_left = -115.0
			slipstream_lbl.offset_right = 115.0
			slipstream_lbl.offset_top = 98.0
			slipstream_lbl.offset_bottom = 128.0
			slipstream_lbl.add_theme_font_size_override("font_size", 15)
			slipstream_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0, 1.0))
			var sb: StyleBoxFlat = StyleBoxFlat.new()
			sb.bg_color = Color(0.04, 0.14, 0.22, 0.82)
			sb.border_color = Color(0.35, 0.85, 1.0, 0.85)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(5)
			slipstream_lbl.add_theme_stylebox_override("normal", sb)
			slipstream_lbl.visible = false
			hud_root.add_child(slipstream_lbl)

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
		BeamNG.style_btn(nos_btn, Color(0.07, 0.08, 0.10, 0.72), BeamNG.BORDER_SUBTLE, 6)
	elif nos_held:
		nos_btn.disabled = false
		nos_btn.text = "NOS\nУВІМК!"
		BeamNG.style_btn_cta(nos_btn, BeamNG.ORANGE, 6)
	else:
		nos_btn.disabled = false
		nos_btn.text = "NOS\nВИМК"
		BeamNG.style_pedal(nos_btn, BeamNG.ORANGE, Color(0.14, 0.09, 0.05, 0.84), 6)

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
	SoundManager.fade_out_engine(0.3)
	# Якщо гравець виходить достроково посеред турніру — внесок згорає, виплата $0
	if GameManager.tournament_fee_paid:
		GameManager.forfeit_or_lose_tournament()
	get_tree().change_scene_to_file.call_deferred("res://scenes/garage_3d.tscn")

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
		cdata = GameData.CARS[clampi(int(b_hp / 140.0), 0, GameData.CARS.size() - 1)] as Dictionary

	b_weight = clampf(float(cdata["base_weight"]) * randf_range(0.88, 1.02), 640.0, 2050.0)
	var bot_dt: String = str(cdata.get("drivetrain", "RWD"))
	var need_slick_grip: float = 0.62 if b_hp > 380.0 else 0.0
	if b_hp > 950.0:
		need_slick_grip = 1.05
	var awd_bot_bonus: float = 0.14 if bot_dt == "AWD" else 0.0
	b_grip = float(cdata["base_grip"]) + need_slick_grip + awd_bot_bonus
	b_cd_area = float(cdata["drag_cd"]) * float(cdata.get("frontal_area", 2.05))
	b_nos_used = false
	b_nos_left = 1.4 if b_hp >= 350.0 else 0.0
	b_nos_hp = b_hp * 0.22 if b_hp >= 350.0 else 0.0

	var bot_specs: Dictionary = {
		"car_model": str(cdata["model"]),
		"drivetrain": bot_dt,
		"eng_scale": float(cdata["eng_scale"]),
		"engine_model": str(cdata["stock_eng"]),
		"paint_idx": 0,
		"paint_color": cdata["default_paint"] as Color,
		"use_drag_wheels": b_hp > 380.0,
		"wheelie_bar": b_hp > 680.0 and bot_dt != "FWD",
		"parachute": b_hp > 1050.0
	}
	bot_car.build_car(bot_specs)

static func _get_smoke_puff_tex() -> Texture2D:
	if _road_tex_cache.has("smoke_puff"):
		return _road_tex_cache["smoke_puff"] as Texture2D
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.08
	fn.seed = 331
	var nimg: Image = fn.get_image(64, 64, false, false, false)
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		var dy: float = (float(y) / 63.0) * 2.0 - 1.0
		for x: int in range(64):
			var dx: float = (float(x) / 63.0) * 2.0 - 1.0
			var rad: float = clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var nv: float = 0.65 + 0.35 * nimg.get_pixel(x, y).r
			var a: float = pow(rad, 1.5) * nv
			img.set_pixel(x, y, Color(0.92, 0.93, 0.96, a))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_road_tex_cache["smoke_puff"] = tex
	return tex

static func _get_halo_tex() -> Texture2D:
	if _road_tex_cache.has("lamp_halo"):
		return _road_tex_cache["lamp_halo"] as Texture2D
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		var dy: float = (float(y) / 63.0) * 2.0 - 1.0
		for x: int in range(64):
			var dx: float = (float(x) / 63.0) * 2.0 - 1.0
			var d: float = clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(d, 2.2) * 0.72))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_road_tex_cache["lamp_halo"] = tex
	return tex

static func _get_pbr_grain_tex() -> Texture2D:
	if _road_tex_cache.has("pbr_grain"):
		return _road_tex_cache["pbr_grain"] as Texture2D
	var fn_fine: FastNoiseLite = FastNoiseLite.new()
	fn_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn_fine.frequency = 0.22
	fn_fine.seed = 701
	var img_f: Image = fn_fine.get_seamless_image(128, 128)

	var fn_mac: FastNoiseLite = FastNoiseLite.new()
	fn_mac.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn_mac.frequency = 0.045
	fn_mac.seed = 1207
	var img_m: Image = fn_mac.get_seamless_image(128, 128)

	var out: Image = Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y: int in range(128):
		var y2: int = (y + 3) % 128
		for x: int in range(128):
			var x2: int = (x + 3) % 128
			var r: float = img_f.get_pixel(x, y).r
			var g: float = img_f.get_pixel(x2, y2).r
			var b: float = img_m.get_pixel(x, y).r
			out.set_pixel(x, y, Color(r, g, b, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(out)
	_road_tex_cache["pbr_grain"] = tex
	return tex

static func _get_sand_normal_tex() -> Texture2D:
	if _road_tex_cache.has("sand_norm"):
		return _road_tex_cache["sand_norm"] as Texture2D
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.085
	fn.seed = 553
	var img: Image = fn.get_seamless_image(128, 128)
	img.bump_map_to_normal_map(2.4)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_road_tex_cache["sand_norm"] = tex
	return tex

func _setup_tire_smoke() -> void:
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.85, 0.85)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = _get_smoke_puff_tex()
	qm.material = mat

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.92, 0.93, 0.96, 0.56))
	grad.set_color(1, Color(0.76, 0.78, 0.84, 0.0))
	var grad_tex: GradientTexture1D = GradientTexture1D.new()
	grad_tex.gradient = grad

	var pmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.16, 0.06, 0.18)
	pmat.direction = Vector3(0.0, 0.55, -1.0)
	pmat.spread = 26.0
	pmat.initial_velocity_min = 2.4
	pmat.initial_velocity_max = 5.6
	pmat.gravity = Vector3(0.0, 1.6, 0.0)
	pmat.damping_min = 1.2
	pmat.damping_max = 2.5
	pmat.scale_min = 0.85
	pmat.scale_max = 2.45
	pmat.color_ramp = grad_tex

	var amt: int = GameManager.get_particle_amount(20)
	var sides: Array[float] = [-0.82, 0.82]
	for side: float in sides:
		var p: GPUParticles3D = GPUParticles3D.new()
		p.draw_pass_1 = qm
		p.process_material = pmat
		p.amount = amt
		p.lifetime = 0.85
		p.emitting = false
		p.local_coords = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = Vector3(side, 0.18, -1.32)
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

static func _get_surface_tex(key: String, lo: float, hi: float, freq: float, grid_step: int = 0) -> Texture2D:
	if _road_tex_cache.has(key):
		return _road_tex_cache[key] as Texture2D
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = freq
	fn.seed = key.hash() % 10000
	var img: Image = fn.get_seamless_image(128, 128)
	for y: int in range(128):
		for x: int in range(128):
			var v: float = img.get_pixel(x, y).r
			var g: float = lerpf(lo, hi, v)
			if grid_step > 0 and (x % grid_step == 0 or y % grid_step == 0):
				g *= 0.78
			img.set_pixel(x, y, Color(g, g, g, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_road_tex_cache[key] = tex
	return tex

func _find_or_create_world_env() -> WorldEnvironment:
	for c: Node in get_children():
		if c is WorldEnvironment:
			return c as WorldEnvironment
	var we: WorldEnvironment = WorldEnvironment.new()
	we.name = "RaceWorldEnv"
	add_child(we)
	return we

func _find_or_create_sun() -> DirectionalLight3D:
	var main_sun: DirectionalLight3D = null
	for c: Node in get_children():
		if c is DirectionalLight3D and main_sun == null:
			main_sun = c as DirectionalLight3D
		elif c is Light3D:
			(c as Light3D).shadow_enabled = false
	if main_sun == null:
		main_sun = DirectionalLight3D.new()
		main_sun.name = "RaceSun"
		add_child(main_sun)
	return main_sun

func _configure_world_lighting(map_id: String) -> void:
	var we: WorldEnvironment = _find_or_create_world_env()
	var sun: DirectionalLight3D = _find_or_create_sun()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	var exposure: float = 1.05

	if map_id == "night_highway":
		# Глибока ніч, вологий асфальт та яскраві ореоли ліхтарів
		sky_mat.sky_top_color = Color(0.008, 0.014, 0.038)
		sky_mat.sky_horizon_color = Color(0.035, 0.055, 0.12)
		sky_mat.ground_bottom_color = Color(0.010, 0.014, 0.024)
		sky_mat.ground_horizon_color = Color(0.030, 0.045, 0.09)
		env.ambient_light_energy = 0.38
		env.fog_light_color = Color(0.04, 0.06, 0.13)
		env.fog_density = 0.00145
		env.fog_sky_affect = 0.25
		sun.light_color = Color(0.54, 0.70, 1.0)
		sun.light_energy = 0.28
		sun.rotation_degrees = Vector3(-40.0, 28.0, 0.0)
		exposure = 1.12
	elif map_id == "airfield":
		# Яскравий контрастний день, бетонні плити та легкий серпанок на горизонті
		sky_mat.sky_top_color = Color(0.15, 0.44, 0.86)
		sky_mat.sky_horizon_color = Color(0.74, 0.85, 0.96)
		sky_mat.ground_bottom_color = Color(0.20, 0.20, 0.16)
		sky_mat.ground_horizon_color = Color(0.62, 0.70, 0.78)
		env.ambient_light_energy = 0.82
		env.fog_light_color = Color(0.76, 0.85, 0.95)
		env.fog_density = 0.00072
		env.fog_sky_affect = 0.24
		sun.light_color = Color(1.0, 0.98, 0.94)
		sun.light_energy = 1.44
		sun.rotation_degrees = Vector3(-48.0, -30.0, 0.0)
		exposure = 1.03
	elif map_id == "desert_road":
		# Спекотне сонце, тепла пилова імла
		sky_mat.sky_top_color = Color(0.20, 0.50, 0.84)
		sky_mat.sky_horizon_color = Color(0.95, 0.78, 0.52)
		sky_mat.ground_bottom_color = Color(0.52, 0.38, 0.22)
		sky_mat.ground_horizon_color = Color(0.86, 0.68, 0.44)
		env.ambient_light_energy = 0.90
		env.fog_light_color = Color(0.92, 0.74, 0.48)
		env.fog_density = 0.00115
		env.fog_sky_affect = 0.38
		sun.light_color = Color(1.0, 0.92, 0.74)
		sun.light_energy = 1.58
		sun.rotation_degrees = Vector3(-54.0, 24.0, 0.0)
		exposure = 1.01
	else:
		# Автодром (Драг-стрип) — «золота година» (низьке тепле сонце, довгі тіні, тепла імла)
		sky_mat.sky_top_color = Color(0.16, 0.32, 0.62)
		sky_mat.sky_horizon_color = Color(0.98, 0.64, 0.34)
		sky_mat.ground_bottom_color = Color(0.14, 0.14, 0.10)
		sky_mat.ground_horizon_color = Color(0.76, 0.48, 0.26)
		env.ambient_light_energy = 0.76
		env.fog_light_color = Color(0.94, 0.66, 0.38)
		env.fog_density = 0.00095
		env.fog_sky_affect = 0.32
		sun.light_color = Color(1.0, 0.74, 0.44)
		sun.light_energy = 1.42
		sun.rotation_degrees = Vector3(-15.0, 32.0, 0.0)
		exposure = 1.06

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	GameManager.configure_cinematic_environment(env, sun, null, exposure)
	we.environment = env

func _make_pbr_road_mat(base_col: Color, rough: float, rubber: float, mark_mode: int, edge_x: float, wetness: float, slabs: float, dust: float = 0.0) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = ASPHALT_SHADER
	sm.set_shader_parameter("grain_tex", _get_pbr_grain_tex())
	sm.set_shader_parameter("base_color", base_col)
	sm.set_shader_parameter("base_roughness", rough)
	sm.set_shader_parameter("rubber_strength", rubber)
	sm.set_shader_parameter("lane_offset", 3.0)
	sm.set_shader_parameter("edge_line_x", edge_x)
	sm.set_shader_parameter("marking_mode", mark_mode)
	sm.set_shader_parameter("wetness", wetness)
	sm.set_shader_parameter("slab_grid", slabs)
	sm.set_shader_parameter("dust_edge", dust)
	if mark_mode == 2:
		sm.set_shader_parameter("line_center_color", Color(0.92, 0.93, 0.95, 1.0))
	else:
		sm.set_shader_parameter("line_center_color", Color(0.94, 0.76, 0.14, 1.0))
	return sm

func _make_road_mat(col: Color, rough: float, met: float, tex_key: String, freq: float, grid_step: int = 0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.22, 0.22, 0.22)
	m.albedo_texture = _get_surface_tex(tex_key, 0.78, 1.0, freq, grid_step)
	return m

func _add_multimesh_boxes(sz: Vector3, mat: Material, transforms: Array[Transform3D], vis_end: float = 0.0, cast_sh: bool = false) -> void:
	if transforms.is_empty():
		return
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	bm.material = mat
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not cast_sh:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mmi.visibility_range_end = vis_end
		mmi.visibility_range_end_margin = 35.0
	track_root.add_child(mmi)

func _add_multimesh_halos(qsize: Vector2, halo_col: Color, energy: float, transforms: Array[Transform3D], vis_end: float = 420.0) -> void:
	if transforms.is_empty():
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = halo_col
	mat.albedo_texture = _get_halo_tex()
	mat.emission_enabled = true
	mat.emission = Color(halo_col.r, halo_col.g, halo_col.b)
	mat.emission_energy_multiplier = energy
	var qm: QuadMesh = QuadMesh.new()
	qm.size = qsize
	qm.material = mat
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = qm
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_end_margin = 35.0
	track_root.add_child(mmi)

func _build_track_environment(map_id: String, track_len: float) -> void:
	for c: Node in track_root.get_children():
		track_root.remove_child(c)
		c.queue_free()

	_configure_world_lighting(map_id)

	var start_back: float = 40.0
	var strip_end: float = maxf(race_distance_m + BRAKE_ZONE_M, track_len)
	var total_len: float = strip_end + start_back
	var center_z: float = (strip_end - start_back) * 0.5

	var white_mat: StandardMaterial3D = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.92, 0.92, 0.94)
	white_mat.roughness = 0.55
	var red_mat: StandardMaterial3D = StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.90, 0.14, 0.10)
	red_mat.emission_enabled = true
	red_mat.emission = Color(0.95, 0.16, 0.08)
	red_mat.emission_energy_multiplier = 1.35
	var arch_pole_mat: StandardMaterial3D = StandardMaterial3D.new()
	arch_pole_mat.albedo_color = Color(0.22, 0.24, 0.28)
	arch_pole_mat.metallic = 0.78
	arch_pole_mat.roughness = 0.28

	if map_id == "night_highway":
		_build_map_night_highway(center_z, total_len, strip_end)
	elif map_id == "airfield":
		_build_map_airfield(center_z, total_len, strip_end, white_mat)
	elif map_id == "desert_road":
		_build_map_desert_road(center_z, total_len, strip_end)
	else:
		_build_map_drag_strip(center_z, total_len, strip_end, arch_pole_mat)

	# Старт та фініш (спільні для всіх карт)
	var mark_w: float = 20.0 if map_id == "airfield" else 13.6
	_add_box_mesh(Vector3(0.0, 0.015, 0.0), Vector3(mark_w, 0.02, 0.45), white_mat, false)
	_add_box_mesh(Vector3(0.0, 0.015, race_distance_m), Vector3(mark_w, 0.02, 1.5), white_mat, false)

	# Арки дистанції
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
		_spawn_distance_arch(float(gm), is_fin, red_mat if is_fin else arch_pole_mat)
		gm += gate_step
	if finish_i % gate_step != 0:
		_spawn_distance_arch(race_distance_m, true, red_mat)

	SimReadyLoader.reset_counter()
	_build_simready_track_props(map_id, strip_end)
	GameManager.simready_loaded_count = SimReadyLoader.loaded_count

func _build_simready_track_props(map_id: String, strip_end: float) -> void:
	var sr: Node3D = Node3D.new()
	sr.name = "SimReadyTrackProps"
	track_root.add_child(sr)
	var edge_x: float = 15.0 if map_id == "airfield" else 11.4

	# Стартовий паддок (поза бар'єрами, паралельно трасі)
	if map_id == "drag_strip":
		for sx: float in [-1.0, 1.0]:
			var bx: float = sx * edge_x
			SimReadyLoader.spawn_prop(sr, "prop_barrier_fence_a.glb", Vector3(bx, 0.0, -8.0), Vector3(0.0, 90.0, 0.0), 1.15, "y", 140.0, false)
			SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", Vector3(bx, 0.0, 6.0), Vector3(0.0, 90.0, 0.0), 0.95, "y", 140.0, false)
			SimReadyLoader.spawn_prop(sr, "garage_tire_rack_a.glb", Vector3(bx + sx * 2.4, 0.0, -2.0), Vector3(0.0, -sx * 90.0, 0.0), 1.85, "y", 220.0, false)
			SimReadyLoader.spawn_prop(sr, "garage_floodlight.glb", Vector3(bx + sx * 1.4, 0.0, 14.0), Vector3(0.0, -sx * 70.0, 0.0), 2.1, "y", 180.0, false)
		SimReadyLoader.spawn_prop(sr, "garage_compressor.glb", Vector3(-edge_x - 2.6, 0.0, 8.0), Vector3(0.0, 90.0, 0.0), 1.25, "y", 140.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_drum_blue.glb", Vector3(edge_x + 2.2, 0.0, 8.0), Vector3.ZERO, 0.92, "y", 115.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_drum_black.glb", Vector3(edge_x + 3.1, 0.0, 9.0), Vector3.ZERO, 0.92, "y", 115.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_sign_warning.glb", Vector3(-edge_x - 1.2, 0.0, 22.0), Vector3(0.0, 90.0, 0.0), 1.45, "y", 115.0, false)
	elif map_id == "airfield":
		SimReadyLoader.spawn_prop(sr, "prop_forklift_orange.glb", Vector3(-edge_x - 4.5, 0.0, 12.0), Vector3(0.0, 65.0, 0.0), 2.25, "y", 300.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_pallet_stack.glb", Vector3(-edge_x - 2.5, 0.0, 4.0), Vector3(0.0, 12.0, 0.0), 1.35, "y", 180.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_crate_plywood_b.glb", Vector3(edge_x + 3.0, 0.0, 6.0), Vector3(0.0, -15.0, 0.0), 1.25, "y", 220.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_ibc_tank.glb", Vector3(edge_x + 3.2, 0.0, 16.0), Vector3(0.0, 90.0, 0.0), 1.20, "y", 180.0, false)
		SimReadyLoader.spawn_prop(sr, "garage_floodlight.glb", Vector3(-edge_x - 1.5, 0.0, 26.0), Vector3(0.0, 75.0, 0.0), 2.2, "y", 180.0, false)
	elif map_id == "night_highway":
		for sx: float in [-1.0, 1.0]:
			SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", Vector3(sx * edge_x, 0.0, 4.0), Vector3(0.0, 90.0, 0.0), 0.95, "y", 130.0, false)
			SimReadyLoader.spawn_prop(sr, "garage_floodlight.glb", Vector3(sx * (edge_x + 1.6), 0.0, 16.0), Vector3(0.0, -sx * 80.0, 0.0), 2.2, "y", 180.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_sign_warning.glb", Vector3(-edge_x - 1.0, 0.0, 28.0), Vector3(0.0, 90.0, 0.0), 1.5, "y", 115.0, false)
	else:
		SimReadyLoader.spawn_prop(sr, "prop_ibc_tank.glb", Vector3(-edge_x - 2.4, 0.0, 8.0), Vector3(0.0, 15.0, 0.0), 1.2, "y", 200.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_drum_fiber.glb", Vector3(edge_x + 2.0, 0.0, 6.0), Vector3.ZERO, 0.92, "y", 115.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_crate_plywood_a.glb", Vector3(edge_x + 2.8, 0.0, 14.0), Vector3(0.0, 22.0, 0.0), 0.95, "y", 150.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", Vector3(-edge_x - 0.8, 0.0, 22.0), Vector3(0.0, 90.0, 0.0), 0.95, "y", 130.0, false)

	# Періодичний декор уздовж траси (обмежений крок для 60 FPS навіть на 2 км)
	var step_z: float = maxf(95.0, strip_end / 10.0)
	var z: float = 85.0
	var idx: int = 0
	while z < strip_end - 80.0:
		var sx: float = -1.0 if (idx % 2 == 0) else 1.0
		var px: float = sx * (edge_x + 1.8)
		if map_id == "drag_strip":
			var prop_n: String = "prop_barrier_orange.glb" if (idx % 3 == 0) else ("prop_barrier_fence_b.glb" if (idx % 3 == 1) else "prop_drum_blue.glb")
			var h: float = 0.95 if (idx % 3 != 1) else 1.15
			SimReadyLoader.spawn_prop(sr, prop_n, Vector3(px, 0.0, z), Vector3(0.0, 90.0, 0.0), h, "y", 115.0, false)
		elif map_id == "airfield":
			var prop_a: String = "prop_crate_plywood_b.glb" if (idx % 3 == 0) else ("prop_pallet_stack.glb" if (idx % 3 == 1) else "prop_ibc_tank.glb")
			SimReadyLoader.spawn_prop(sr, prop_a, Vector3(px + sx * 1.5, 0.0, z), Vector3(0.0, 15.0 * sx, 0.0), 1.30, "y", 240.0, false)
		elif map_id == "night_highway":
			var prop_h: String = "prop_barrier_orange.glb" if (idx % 2 == 0) else "prop_drum_black.glb"
			SimReadyLoader.spawn_prop(sr, prop_h, Vector3(px, 0.0, z), Vector3(0.0, 90.0, 0.0), 0.95, "y", 110.0, false)
		else:
			var prop_d: String = "prop_crate_plywood_a.glb" if (idx % 2 == 0) else "prop_barrel_plastic.glb"
			SimReadyLoader.spawn_prop(sr, prop_d, Vector3(px + sx * 1.2, 0.0, z), Vector3(0.0, 20.0 * sx, 0.0), 0.95, "y", 120.0, false)
		z += step_z
		idx += 1

func _build_map_drag_strip(center_z: float, total_len: float, strip_end: float, pole_mat: Material) -> void:
	# Процедурний PBR-асфальт із липкими гумовими доріжками старту VHT та розміткою
	var road_pbr: ShaderMaterial = _make_pbr_road_mat(Color(0.12, 0.125, 0.14), 0.76, 0.92, 0, 6.8, 0.0, 0.12, 0.0)
	_add_box_mesh(Vector3(0.0, -0.05, center_z), Vector3(16.0, 0.1, total_len), road_pbr, false)

	var ground_mat: StandardMaterial3D = _make_road_mat(Color(0.18, 0.22, 0.12), 0.95, 0.0, "grass_drag", 0.14)
	_add_box_mesh(Vector3(-48.0, -0.10, center_z), Vector3(80.0, 0.1, total_len + 20.0), ground_mat, false)
	_add_box_mesh(Vector3(48.0, -0.10, center_z), Vector3(80.0, 0.1, total_len + 20.0), ground_mat, false)

	# Бетонні бар'єри безпеки
	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.54, 0.55, 0.58)
	wall_mat.roughness = 0.82
	_add_box_mesh(Vector3(-8.4, 0.55, center_z), Vector3(0.7, 1.1, total_len), wall_mat, true)
	_add_box_mesh(Vector3(8.4, 0.55, center_z), Vector3(0.7, 1.1, total_len), wall_mat, true)

	# Світлофорна стартова арка (Christmas Tree gantry)
	_add_box_mesh(Vector3(-8.8, 3.6, 8.0), Vector3(0.45, 7.2, 0.45), pole_mat, true)
	_add_box_mesh(Vector3(8.8, 3.6, 8.0), Vector3(0.45, 7.2, 0.45), pole_mat, true)
	_add_box_mesh(Vector3(0.0, 7.1, 8.0), Vector3(18.2, 0.65, 0.45), pole_mat, true)
	_add_box_mesh(Vector3(0.0, 2.2, 8.0), Vector3(0.32, 3.8, 0.32), pole_mat, true)

	# Трибуни та ліхтарні стовпи через MultiMesh із відсіканням дальності
	var stand_mat: StandardMaterial3D = StandardMaterial3D.new()
	stand_mat.albedo_color = Color(0.30, 0.32, 0.36)
	stand_mat.roughness = 0.80
	var roof_mat: StandardMaterial3D = StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.82, 0.24, 0.14)
	roof_mat.roughness = 0.48
	var lamp_mat: StandardMaterial3D = StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.90, 0.72)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.82, 0.52)
	lamp_mat.emission_energy_multiplier = 2.6

	var stand_xf: Array[Transform3D] = []
	var roof_xf: Array[Transform3D] = []
	var sz_pos: float = 20.0
	var max_stand_z: float = minf(strip_end - 60.0, 620.0)
	while sz_pos <= max_stand_z:
		stand_xf.append(Transform3D(Basis.IDENTITY, Vector3(-16.5, 2.2, sz_pos)))
		stand_xf.append(Transform3D(Basis.IDENTITY, Vector3(16.5, 2.2, sz_pos)))
		roof_xf.append(Transform3D(Basis.IDENTITY, Vector3(-16.5, 5.2, sz_pos)))
		roof_xf.append(Transform3D(Basis.IDENTITY, Vector3(16.5, 5.2, sz_pos)))
		sz_pos += 60.0
	_add_multimesh_boxes(Vector3(7.0, 4.4, 34.0), stand_mat, stand_xf, 720.0, true)
	_add_multimesh_boxes(Vector3(7.6, 0.45, 35.0), roof_mat, roof_xf, 720.0, true)

	var pole_xf: Array[Transform3D] = []
	var lamp_xf: Array[Transform3D] = []
	var pz: float = 0.0
	var pstep: float = 60.0 if race_distance_m >= 1000.0 else 48.0
	while pz <= strip_end - 30.0:
		for sx: float in [-9.4, 9.4]:
			pole_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx, 4.5, pz)))
			lamp_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx * 0.82, 8.8, pz)))
		pz += pstep
	_add_multimesh_boxes(Vector3(0.28, 9.0, 0.28), pole_mat, pole_xf, 460.0, false)
	_add_multimesh_boxes(Vector3(3.0, 0.22, 0.55), lamp_mat, lamp_xf, 480.0, false)

func _build_map_night_highway(center_z: float, total_len: float, strip_end: float) -> void:
	# Вологий нічний PBR-асфальт із калюжами та дзеркальними відблисками ліхтарів і фар
	var road_pbr: ShaderMaterial = _make_pbr_road_mat(Color(0.08, 0.085, 0.11), 0.42, 0.55, 1, 6.8, 0.84, 0.0, 0.0)
	_add_box_mesh(Vector3(0.0, -0.05, center_z), Vector3(16.0, 0.1, total_len), road_pbr, false)

	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.025, 0.030, 0.048)
	ground_mat.roughness = 0.90
	_add_box_mesh(Vector3(-60.0, -0.10, center_z), Vector3(104.0, 0.1, total_len + 20.0), ground_mat, false)
	_add_box_mesh(Vector3(60.0, -0.10, center_z), Vector3(104.0, 0.1, total_len + 20.0), ground_mat, false)

	var rail_mat: StandardMaterial3D = StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.20, 0.23, 0.28)
	rail_mat.metallic = 0.82
	rail_mat.roughness = 0.28
	_add_box_mesh(Vector3(-8.4, 0.55, center_z), Vector3(0.35, 0.85, total_len), rail_mat, false)
	_add_box_mesh(Vector3(8.4, 0.55, center_z), Vector3(0.35, 0.85, total_len), rail_mat, false)

	var neon_rail: StandardMaterial3D = StandardMaterial3D.new()
	neon_rail.albedo_color = Color(0.18, 0.84, 1.0)
	neon_rail.emission_enabled = true
	neon_rail.emission = Color(0.14, 0.76, 1.0)
	neon_rail.emission_energy_multiplier = 3.2
	_add_box_mesh(Vector3(-8.18, 0.72, center_z), Vector3(0.08, 0.09, total_len), neon_rail, false)
	_add_box_mesh(Vector3(8.18, 0.72, center_z), Vector3(0.08, 0.09, total_len), neon_rail, false)

	# Ліхтарні стовпи + яскраві атмосферні ореоли (MultiMesh, 0 тіней)
	var pole_mat: StandardMaterial3D = StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.14, 0.16, 0.22)
	pole_mat.metallic = 0.82
	pole_mat.roughness = 0.30
	var warm_lamp: StandardMaterial3D = StandardMaterial3D.new()
	warm_lamp.albedo_color = Color(1.0, 0.84, 0.52)
	warm_lamp.emission_enabled = true
	warm_lamp.emission = Color(1.0, 0.76, 0.36)
	warm_lamp.emission_energy_multiplier = 4.6
	var cyan_lamp: StandardMaterial3D = StandardMaterial3D.new()
	cyan_lamp.albedo_color = Color(0.35, 0.90, 1.0)
	cyan_lamp.emission_enabled = true
	cyan_lamp.emission = Color(0.22, 0.82, 1.0)
	cyan_lamp.emission_energy_multiplier = 4.4

	var pole_xf: Array[Transform3D] = []
	var warm_xf: Array[Transform3D] = []
	var cyan_xf: Array[Transform3D] = []
	var warm_halo_xf: Array[Transform3D] = []
	var cyan_halo_xf: Array[Transform3D] = []
	var pz: float = 0.0
	var idx_p: int = 0
	var pstep: float = 48.0 if race_distance_m >= 1000.0 else 42.0
	while pz <= strip_end - 20.0:
		for sx: float in [-9.2, 9.2]:
			pole_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx, 4.6, pz)))
			var lamp_pos: Vector3 = Vector3(sx * 0.80, 9.0, pz)
			var lxf: Transform3D = Transform3D(Basis.IDENTITY, lamp_pos)
			var hxf: Transform3D = Transform3D(Basis.IDENTITY, lamp_pos - Vector3(0.0, 0.25, 0.0))
			if idx_p % 2 == 0:
				warm_xf.append(lxf)
				warm_halo_xf.append(hxf)
			else:
				cyan_xf.append(lxf)
				cyan_halo_xf.append(hxf)
		pz += pstep
		idx_p += 1
	_add_multimesh_boxes(Vector3(0.24, 9.2, 0.24), pole_mat, pole_xf, 460.0, false)
	_add_multimesh_boxes(Vector3(3.4, 0.22, 0.55), warm_lamp, warm_xf, 520.0, false)
	_add_multimesh_boxes(Vector3(3.4, 0.22, 0.55), cyan_lamp, cyan_xf, 520.0, false)
	_add_multimesh_halos(Vector2(5.4, 3.6), Color(1.0, 0.72, 0.30, 0.34), 2.2, warm_halo_xf, 440.0)
	_add_multimesh_halos(Vector2(5.4, 3.6), Color(0.22, 0.84, 1.0, 0.32), 2.1, cyan_halo_xf, 440.0)

	# Силуети нічного міста по боках (MultiMesh)
	var bldg_mat: StandardMaterial3D = StandardMaterial3D.new()
	bldg_mat.albedo_color = Color(0.045, 0.055, 0.095)
	bldg_mat.roughness = 0.72
	var win_mat: StandardMaterial3D = StandardMaterial3D.new()
	win_mat.albedo_color = Color(1.0, 0.86, 0.55)
	win_mat.emission_enabled = true
	win_mat.emission = Color(0.95, 0.72, 0.35)
	win_mat.emission_energy_multiplier = 3.0

	var bldg_xf: Array[Transform3D] = []
	var win_xf: Array[Transform3D] = []
	var bz: float = 10.0
	var bi: int = 0
	while bz <= strip_end:
		for side_i: int in [-1, 1]:
			var h_scale: float = 1.0 + float((bi * 7 + (side_i + 2) * 3) % 5) * 0.55
			var bx: float = float(side_i) * (34.0 + float((bi * 5) % 16))
			var bh: float = 14.0 * h_scale
			var b_basis: Basis = Basis.IDENTITY.scaled(Vector3(1.0, h_scale, 1.0))
			bldg_xf.append(Transform3D(b_basis, Vector3(bx, bh * 0.5, bz)))
			win_xf.append(Transform3D(Basis.IDENTITY, Vector3(bx - float(side_i) * 6.2, bh * 0.72, bz)))
		bz += 55.0
		bi += 1
	_add_multimesh_boxes(Vector3(12.0, 14.0, 18.0), bldg_mat, bldg_xf, 850.0, false)
	_add_multimesh_boxes(Vector3(0.3, 1.2, 14.0), win_mat, win_xf, 620.0, false)

func _build_map_airfield(center_z: float, total_len: float, strip_end: float, white_mat: Material) -> void:
	# Широка бетонна злітна смуга зі швами плит, слідами шин та розміткою в PBR-шейдері
	var concrete_pbr: ShaderMaterial = _make_pbr_road_mat(Color(0.46, 0.45, 0.43), 0.84, 0.45, 2, 10.6, 0.0, 1.0, 0.0)
	_add_box_mesh(Vector3(0.0, -0.05, center_z), Vector3(24.0, 0.1, total_len), concrete_pbr, false)

	var ground_mat: StandardMaterial3D = _make_road_mat(Color(0.24, 0.28, 0.16), 0.95, 0.0, "grass_airfield", 0.15)
	_add_box_mesh(Vector3(-64.0, -0.10, center_z), Vector3(104.0, 0.1, total_len + 20.0), ground_mat, false)
	_add_box_mesh(Vector3(64.0, -0.10, center_z), Vector3(104.0, 0.1, total_len + 20.0), ground_mat, false)

	# Стартова «зебра» порогу ЗПС через один MultiMesh
	var zebra_xf: Array[Transform3D] = []
	for pk: int in range(-4, 5):
		if pk == 0:
			continue
		zebra_xf.append(Transform3D(Basis.IDENTITY, Vector3(float(pk) * 2.1, 0.013, -12.0)))
	_add_multimesh_boxes(Vector3(0.95, 0.02, 12.0), white_mat, zebra_xf, 320.0, false)

	# Ангари та диспетчерська вежа збоку
	var hangar_mat: StandardMaterial3D = StandardMaterial3D.new()
	hangar_mat.albedo_color = Color(0.38, 0.40, 0.43)
	hangar_mat.metallic = 0.28
	hangar_mat.roughness = 0.68
	var hangar_roof: StandardMaterial3D = StandardMaterial3D.new()
	hangar_roof.albedo_color = Color(0.44, 0.25, 0.18)
	hangar_roof.roughness = 0.68
	var tower_glass: StandardMaterial3D = StandardMaterial3D.new()
	tower_glass.albedo_color = Color(0.75, 0.90, 1.0)
	tower_glass.metallic = 0.45
	tower_glass.roughness = 0.12
	tower_glass.emission_enabled = true
	tower_glass.emission = Color(0.75, 0.88, 1.0)
	tower_glass.emission_energy_multiplier = 1.4

	var hangar_zs: Array[float] = [35.0, 120.0, minf(race_distance_m * 0.55, 380.0)]
	for hz: float in hangar_zs:
		_add_box_mesh(Vector3(-28.0, 5.0, hz), Vector3(18.0, 10.0, 28.0), hangar_mat, true)
		_add_box_mesh(Vector3(-28.0, 10.8, hz), Vector3(19.0, 1.8, 29.0), hangar_roof, true)

	_add_box_mesh(Vector3(24.0, 8.0, 52.0), Vector3(5.0, 16.0, 5.0), hangar_mat, true)
	_add_box_mesh(Vector3(24.0, 17.5, 52.0), Vector3(7.4, 3.0, 7.4), tower_glass, false)
	_add_box_mesh(Vector3(24.0, 19.4, 52.0), Vector3(8.2, 0.8, 8.2), hangar_roof, true)

	# Вогні краю смуги через MultiMesh із відсіканням дальності
	var edge_lamp: StandardMaterial3D = StandardMaterial3D.new()
	edge_lamp.albedo_color = Color(1.0, 0.78, 0.28)
	edge_lamp.emission_enabled = true
	edge_lamp.emission = Color(1.0, 0.70, 0.22)
	edge_lamp.emission_energy_multiplier = 3.0
	var marker_xf: Array[Transform3D] = []
	var mz: float = 0.0
	while mz <= strip_end - 20.0:
		marker_xf.append(Transform3D(Basis.IDENTITY, Vector3(-12.4, 0.35, mz)))
		marker_xf.append(Transform3D(Basis.IDENTITY, Vector3(12.4, 0.35, mz)))
		mz += 55.0
	_add_multimesh_boxes(Vector3(0.45, 0.70, 0.45), edge_lamp, marker_xf, 380.0, false)

func _build_map_desert_road(center_z: float, total_len: float, strip_end: float) -> void:
	# Випалене пустельне PBR-шосе з піщаним напиленням узбіч та подвійною жовтою віссю
	var road_pbr: ShaderMaterial = _make_pbr_road_mat(Color(0.22, 0.20, 0.185), 0.85, 0.48, 3, 6.6, 0.0, 0.0, 0.78)
	_add_box_mesh(Vector3(0.0, -0.05, center_z), Vector3(15.2, 0.1, total_len), road_pbr, false)

	# Текстурований пісок із рельєфною картою нормалей барханів
	var sand_mat: StandardMaterial3D = _make_road_mat(Color(0.78, 0.61, 0.38), 0.94, 0.0, "sand_desert", 0.12)
	sand_mat.normal_enabled = true
	sand_mat.normal_scale = 0.85
	sand_mat.normal_texture = _get_sand_normal_tex()
	_add_box_mesh(Vector3(-78.0, -0.10, center_z), Vector3(141.0, 0.1, total_len + 40.0), sand_mat, false)
	_add_box_mesh(Vector3(78.0, -0.10, center_z), Vector3(141.0, 0.1, total_len + 40.0), sand_mat, false)

	# Придорожні стовпчики через MultiMesh із відсіканням дальності 340 м
	var post_mat: StandardMaterial3D = StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.48, 0.34, 0.22)
	post_mat.roughness = 0.92
	var post_xf: Array[Transform3D] = []
	var pz: float = 0.0
	while pz <= strip_end - 20.0:
		post_xf.append(Transform3D(Basis.IDENTITY, Vector3(-9.2, 0.65, pz)))
		post_xf.append(Transform3D(Basis.IDENTITY, Vector3(9.2, 0.65, pz)))
		pz += 50.0
	_add_multimesh_boxes(Vector3(0.22, 1.3, 0.22), post_mat, post_xf, 340.0, false)

	# Піщані бархани, скелі та столові гори каньйону через MultiMesh
	var rock_mat: StandardMaterial3D = StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.60, 0.35, 0.20)
	rock_mat.roughness = 0.92
	var mesa_mat: StandardMaterial3D = StandardMaterial3D.new()
	mesa_mat.albedo_color = Color(0.48, 0.26, 0.16)
	mesa_mat.roughness = 0.94

	var dune_xf: Array[Transform3D] = []
	var rock_xf: Array[Transform3D] = []
	var mesa_xf: Array[Transform3D] = []
	var rz: float = 20.0
	var ri: int = 0
	while rz <= strip_end + 60.0:
		for side_i: int in [-1, 1]:
			var dx: float = float(side_i) * (17.5 + float((ri * 5) % 9))
			var db: Basis = Basis.from_euler(Vector3(0.0, float(ri % 3) * 0.35, float(side_i) * 0.08))
			dune_xf.append(Transform3D(db, Vector3(dx, 0.55, rz - 12.0)))
			var h_sc: float = 0.8 + float((ri * 3 + (side_i + 2) * 5) % 4) * 0.55
			var rx: float = float(side_i) * (36.0 + float((ri * 7) % 24))
			var rb: Basis = Basis.IDENTITY.scaled(Vector3(1.0, h_sc, 1.0))
			rock_xf.append(Transform3D(rb, Vector3(rx, 5.5 * h_sc, rz)))
			var mx: float = float(side_i) * (68.0 + float((ri * 11) % 22))
			var mb: Basis = Basis.IDENTITY.scaled(Vector3(1.2, h_sc * 1.15, 1.2))
			mesa_xf.append(Transform3D(mb, Vector3(mx, 11.0 * h_sc * 1.15, rz + 25.0)))
		rz += 60.0
		ri += 1
	_add_multimesh_boxes(Vector3(14.0, 1.6, 36.0), sand_mat, dune_xf, 520.0, false)
	_add_multimesh_boxes(Vector3(16.0, 11.0, 24.0), rock_mat, rock_xf, 820.0, true)
	_add_multimesh_boxes(Vector3(26.0, 22.0, 36.0), mesa_mat, mesa_xf, 1100.0, false)

func _spawn_distance_arch(z: float, is_finish: bool, arch_mat: Material) -> void:
	_add_box_mesh(Vector3(0.0, 6.6, z), Vector3(18.6, 0.85, 0.35), arch_mat, true)
	var lbl3d: Label3D = Label3D.new()
	lbl3d.text = ("ФІНІШ %s" % dist_label) if is_finish else ("%d м" % int(round(z)))
	lbl3d.pixel_size = 0.018
	lbl3d.font_size = 48
	lbl3d.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl3d.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	lbl3d.position = Vector3(0.0, 6.6, z - 0.22)
	if not is_finish:
		lbl3d.visibility_range_end = 450.0
	track_root.add_child(lbl3d)

func _add_box_mesh(pos: Vector3, sz: Vector3, mat: Material, cast_sh: bool = true) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	if not cast_sh:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	track_root.add_child(mi)

func _build_gearbox() -> void:
	gear_ratios.clear()
	var raw_arr: Array = specs.get("gear_ratios_raw", [3.25, 2.08, 1.44, 1.06, 0.84]) as Array
	for r_v: Variant in raw_arr:
		gear_ratios.append(float(r_v))

func _on_cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	cam_mode_btn.text = CAM_LABELS[cam_mode]

func _physics_process(delta: float) -> void:
	_last_ui_dt = delta
	if _staging_pop_cd > 0.0:
		_staging_pop_cd = maxf(0.0, _staging_pop_cd - delta)
	_update_lights(delta)

	if not green_light:
		_handle_staging(delta)
		var warmup_spin: float = 0.85 if (gas_held and not clutch_held and p_rpm > 2400.0) else 0.0
		player_car.spin_wheels(delta, 0.0, warmup_spin, 0.0)
		bot_car.spin_wheels(delta, 0.0, 0.0, 0.0)
		var b_norm_s: float = p_boost / maxf(0.1, float(specs["boost_max"]))
		SoundManager.update_vehicle_audio(p_rpm, float(specs["redline"]), 1.0 if gas_held else 0.0, b_norm_s, false, warmup_spin)
		_update_camera(delta)
		_update_ui()
		return

	race_time += delta
	if p_reaction_time < 0.0 and gas_held and not clutch_held:
		p_reaction_time = race_time
	if feedback_timer > 0.0:
		feedback_timer -= delta
		if feedback_timer <= 0.0 and not p_finished:
			status_lbl.text = ""

	var sub_dt: float = delta / float(PHYSICS_SUBSTEPS)
	for _s: int in range(PHYSICS_SUBSTEPS):
		_substep_player(sub_dt)
		_substep_bot(sub_dt)

	var nos_firing: bool = nos_held and gas_held and p_nos_left > 0.0 and not clutch_held and not p_finished
	player_car.set_nos_flames(nos_firing)
	bot_car.set_nos_flames(b_nos_used and b_nos_left > 0.0 and not b_finished)
	if not p_finished and gas_held and p_rpm >= float(specs["redline"]) - 50.0 and _staging_pop_cd <= 0.0:
		_staging_pop_cd = 0.18
		player_car.trigger_backfire(0.06)
		SoundManager.play_backfire()

	player_car.spin_wheels(delta, p_speed, 0.0 if p_finished else p_slip_ratio, 0.0)
	bot_car.spin_wheels(delta, b_speed, 0.0 if b_finished else b_slip_ratio, 0.0)
	_set_smoke(not p_finished and p_slip_ratio > 0.14)
	var b_norm: float = p_boost / maxf(0.1, float(specs["boost_max"]))
	SoundManager.update_vehicle_audio(p_rpm, float(specs["redline"]), 1.0 if (gas_held and not p_finished) else 0.0, b_norm, nos_firing, 0.0 if p_finished else clampf(p_slip_ratio, 0.0, 1.0))
	_update_camera(delta)
	_update_ui()

func _update_lights(delta: float) -> void:
	if green_light:
		return
	stage_timer += delta
	l1.color = Color(1.0, 0.82, 0.1) if stage_timer >= 0.7 else Color(0.25, 0.22, 0.08)
	l2.color = Color(1.0, 0.82, 0.1) if stage_timer >= 1.4 else Color(0.25, 0.22, 0.08)
	l3.color = Color(1.0, 0.82, 0.1) if stage_timer >= 2.1 else Color(0.25, 0.22, 0.08)
	if stage_timer >= 0.7 and _tree_beep_step == 0:
		_tree_beep_step = 1
		SoundManager.play_sfx("light_yellow", 1.0, 0.62)
	elif stage_timer >= 1.4 and _tree_beep_step == 1:
		_tree_beep_step = 2
		SoundManager.play_sfx("light_yellow", 1.0, 0.62)
	elif stage_timer >= 2.1 and _tree_beep_step == 2:
		_tree_beep_step = 3
		SoundManager.play_sfx("light_yellow", 1.0, 0.62)
	if stage_timer >= 2.8:
		green_light = true
		_tree_beep_step = 4
		SoundManager.play_sfx("light_green", 1.0, 0.72)
		l_green.color = Color(0.15, 1.0, 0.35)
		status_lbl.text = "ЗЕЛЕНИЙ! ГАЗ!"
		feedback_timer = 0.8
		var tw: Tween = create_tween()
		tw.tween_property(tree_panel, "modulate:a", 0.0, 1.2)

func _step_boost_pressure(dt: float, rpm: float, redline: float, throttle: float, load_factor: float) -> void:
	var max_b: float = float(specs["boost_max"])
	var btype: String = str(specs.get("boost_type", "na"))
	if max_b <= 0.0 or btype == "na" or btype == "itb":
		p_boost = 0.0
		return

	if throttle <= 0.05:
		# Скидання тиску через BOV / байпас при закритті дроселя або перемиканні
		var dump_rate: float = 5.5 if (btype == "turbo" or btype == "twin_turbo") else 9.0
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
		# Single Turbo / Twin-Turbo: реальний турболаг — спул залежить від потоку вихлопу
		var spool_min: float = float(specs.get("spool_rpm_min", 3000.0))
		var low_cut: float = 0.64 if btype == "twin_turbo" else 0.72
		if rpm < spool_min * low_cut:
			p_boost = maxf(0.0, p_boost - 1.6 * dt)
		else:
			var flow_norm: float = clampf((rpm - spool_min * 0.62) / maxf(1200.0, redline - spool_min * 0.62), 0.08, 1.15)
			var target_trb: float = max_b * clampf(flow_norm * (1.25 if btype == "twin_turbo" else 1.15), 0.18, 1.0)
			var spool_spd: float = float(specs["spool_rate"]) * flow_norm * (0.50 + 0.50 * load_factor)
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

	# Передув і тривалий нагрів на довгій дистанції (1000–2000 м) з урахуванням охолодження та пального
	var safe_b: float = float(specs.get("max_safe_boost", 2.0))
	var cool_mult: float = float(specs.get("cool_mult", 1.0))
	var heat_res: float = float(specs.get("heat_resist", 1.0))
	if p_boost > safe_b + 0.03:
		var excess: float = p_boost - safe_b
		p_engine_heat = clampf(p_engine_heat + excess * (0.28 + 0.45 * rpm_norm) * heat_res * dt, 0.0, 1.0)
		if p_engine_heat > 0.35 and not p_overheat_warned:
			p_overheat_warned = true
			status_lbl.text = "ДЕТОНАЦІЯ! ПЕРЕДУВ МОТОРА!"
			feedback_timer = 1.1
	else:
		var long_heat: float = (p_boost * 0.022 + (0.018 if rpm_norm > 0.82 else 0.0)) * heat_res if race_distance_m >= 900.0 else 0.0
		var cool_rate: float = 0.09 * cool_mult
		p_engine_heat = clampf(p_engine_heat + (long_heat - cool_rate) * dt, 0.0, 1.0)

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
	var has_two_step: bool = bool(specs.get("two_step", false))
	var has_transbrake: bool = bool(specs.get("transbrake", false))
	var launch_rpm_cap: float = redline * (0.68 if has_transbrake else 0.62)
	if gas_held:
		var hold_launch: bool = has_transbrake or (has_two_step and clutch_held)
		var cap: float = launch_rpm_cap if hold_launch else (redline - 60.0)
		p_rpm = minf(cap, p_rpm + 10500.0 * delta)
		var staging_load: float = 0.92 if hold_launch else (0.55 if clutch_held else 0.22)
		_step_boost_pressure(delta, p_rpm, redline, 1.0, staging_load)
		if hold_launch and p_rpm >= launch_rpm_cap * 0.92 and _staging_pop_cd <= 0.0:
			_staging_pop_cd = 0.13
			player_car.trigger_backfire(0.08)
			SoundManager.play_backfire()
	else:
		p_rpm = maxf(950.0, p_rpm - 7200.0 * delta)
		_step_boost_pressure(delta, p_rpm, redline, 0.0, 0.0)
	p_clutch_engage = 1.0 if (has_transbrake and gas_held) else (0.0 if clutch_held else 1.0)
	_set_smoke(gas_held and not clutch_held and not has_transbrake and p_rpm > 2600.0)

func _substep_player(dt: float) -> void:
	var redline: float = float(specs["redline"])
	var mass: float = float(specs["weight"])
	var wheel_r: float = maxf(0.24, float(specs.get("wheel_radius", 0.33)))
	var cd_area: float = float(specs["drag_cd"]) * float(specs.get("frontal_area", 2.05))
	var gap_z: float = bot_car.position.z - player_car.position.z
	p_slipstream_active = (gap_z > 1.5 and gap_z <= 25.0 and (p_speed * 3.6) >= 130.0 and not p_finished and not b_finished)
	var aero_mult: float = 0.65 if p_slipstream_active else 1.0
	var aero_force: float = 0.5 * AIR_DENSITY * cd_area * p_speed * p_speed * aero_mult
	var rolling_force: float = mass * GRAVITY * 0.015 * float(specs.get("tire_roll_mult", 1.0))

	if p_finished:
		var has_chute: bool = bool(specs["parachute"]) and p_trap_kmh >= 260.0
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
		return

	if p_shift_lock > 0.0:
		p_shift_lock = maxf(0.0, p_shift_lock - dt)

	# Плавне але швидке замикання зчеплення після відпускання педалі (Трансбрейк миттєво замикає старт)
	var has_tb: bool = bool(specs.get("transbrake", false))
	if clutch_held:
		p_clutch_engage = 0.0
	else:
		p_clutch_engage = minf(1.0, p_clutch_engage + dt * (24.0 if has_tb else 7.5))

	var cur_gear_ratio: float = gear_ratios[p_gear - 1]
	var final_drive: float = float(specs["final_drive"])
	var total_ratio: float = cur_gear_ratio * final_drive
	var dt_eff: float = float(specs.get("drivetrain_eff", 0.90))

	# Оберти коліс, перераховані до валу двигуна: RPM_sync = (v / (2*pi*R)) * 60 * total_ratio
	var wheel_sync_rpm: float = (p_speed / (TAU * wheel_r)) * 60.0 * total_ratio

	var throttle: float = 1.0 if (gas_held and p_shift_lock <= 0.0) else 0.0
	# Кулачкова КПП (Dogbox) та Powerglide тримають буст при перемиканні (no-lift shift)
	var no_lift: bool = bool(specs.get("no_lift_shift", false))
	var boost_throttle: float = 1.0 if (gas_held and (p_shift_lock <= 0.0 or no_lift)) else 0.0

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
		# Динамічний перерозподіл ваги з урахуванням приводу (RWD / FWD / AWD): delta_W = (m * a * h_cg) / L
		var wheelbase: float = maxf(2.1, float(specs.get("wheelbase", 2.65)))
		var cg_h: float = float(specs.get("cg_height", 0.52))
		var p_dt: String = str(specs.get("drivetrain", "RWD"))
		var delta_weight_N: float = clampf((mass * maxf(0.0, p_accel) * cg_h) / wheelbase, 0.0, mass * GRAVITY * 0.42)
		var driven_normal_N: float = mass * GRAVITY * 0.54 + delta_weight_N
		if p_dt == "AWD":
			driven_normal_N = mass * GRAVITY * 0.94
		elif p_dt == "FWD":
			driven_normal_N = maxf(mass * GRAVITY * 0.34, mass * GRAVITY * 0.60 - delta_weight_N * 0.65)
		var downforce_N: float = 0.5 * AIR_DENSITY * float(specs.get("downforce_coeff", 0.14)) * float(specs.get("frontal_area", 2.05)) * p_speed * p_speed
		driven_normal_N += downforce_N * (0.95 if p_dt == "AWD" else 0.72)

		# Максимальна сила зачепу шин: F_max = mu * N_driven
		var mu_static: float = float(specs["grip"]) * 0.96
		var max_grip_force: float = mu_static * driven_normal_N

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
			# Пробуксовка ведучих коліс: динамічний коефіцієнт тертя падає при сильному буксі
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

	# Фізика Віллі (для RWD / потужних AWD; FWD не відриває передню вісь)
	var wheelbase_w: float = maxf(2.1, float(specs.get("wheelbase", 2.65)))
	var cg_hw: float = float(specs.get("cg_height", 0.52))
	var p_dt_w: String = str(specs.get("drivetrain", "RWD"))
	var wheelie_threshold_N: float = (mass * GRAVITY * 0.46 * (wheelbase_w * 0.48)) / maxf(0.32, cg_hw)
	var lift_moment: float = 0.0
	if p_dt_w != "FWD" and drive_force > wheelie_threshold_N * 0.88 and p_speed < 68.0:
		var awd_damp: float = 0.55 if p_dt_w == "AWD" else 1.0
		lift_moment = ((drive_force - wheelie_threshold_N * 0.88) / (mass * GRAVITY)) * 2.35 * awd_damp

	var has_wbar: bool = bool(specs["wheelie_bar"])
	var stop_rad: float = player_car._wheelie_stop_rad if has_wbar else 0.34
	var max_wheelie_rad: float = (stop_rad + 0.014) if has_wbar else 0.36
	var gravity_restore: float = -sin(maxf(0.0, p_wheelie_angle)) * 9.5 - p_wheelie_angle * 8.0 - p_wheelie_vel * 5.2
	var bar_reaction: float = 0.0
	if has_wbar and p_wheelie_angle > stop_rad:
		var pen: float = p_wheelie_angle - stop_rad
		bar_reaction = -pen * 280.0 - p_wheelie_vel * 16.0
	p_wheelie_vel += (lift_moment + gravity_restore + bar_reaction) * dt
	p_wheelie_angle += p_wheelie_vel * dt

	if p_wheelie_angle >= max_wheelie_rad:
		p_wheelie_angle = max_wheelie_rad
		if p_wheelie_vel > 0.0:
			p_wheelie_vel = -p_wheelie_vel * 0.12 if has_wbar else 0.0
	elif p_wheelie_angle <= 0.0:
		p_wheelie_angle = 0.0
		if p_wheelie_vel < 0.0:
			p_wheelie_vel = 0.0

	if not has_wbar and p_wheelie_angle > 0.23:
		var danger_k: float = clampf((p_wheelie_angle - 0.23) / 0.13, 0.0, 1.0)
		drive_force *= (1.0 - 0.72 * danger_k)
		if feedback_timer <= 0.0:
			status_lbl.text = "НЕБЕЗПЕЧНЕ ВІЛЛІ! СКИНЬ ГАЗ АБО ПОСТАВ ВІЛЛІ-БАР!"
			feedback_timer = 0.45

	player_car.rotation.x = -p_wheelie_angle
	player_car.position.y = sin(p_wheelie_angle) * absf(player_car._rear_axle_z)

	# Другий закон Ньютона: a = (F_drive - F_aero - F_roll) / m
	var net_force: float = drive_force - aero_force - (rolling_force if p_speed > 0.05 else 0.0)
	p_accel = net_force / mass
	p_speed = maxf(0.0, p_speed + p_accel * dt)
	player_car.position.z += p_speed * dt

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
		b_slip_ratio = 0.0
		bot_car.position.z += b_speed * dt
		return

	# Незалежний NOS бота (один раз на середині дистанції для середніх/високих тирів)
	if not b_nos_used and b_nos_hp > 0.0 and bot_car.position.z >= race_distance_m * 0.5:
		b_nos_used = true
	var eff_b_hp: float = b_hp
	if b_nos_used and b_nos_left > 0.0:
		eff_b_hp += b_nos_hp
		b_nos_left = maxf(0.0, b_nos_left - dt)

	# Реальна потужносна та зачіпна фізика бота: P_watts = HP * 745.7 * dt_eff -> F = P / v, обмежена F_grip з переносом ваги
	var bot_power_w: float = eff_b_hp * 745.7 * 0.89
	var eff_v: float = maxf(4.2, b_speed)
	var power_force: float = bot_power_w / eff_v
	var grip_force_b: float = b_grip * 0.94 * b_weight * GRAVITY * 0.66
	b_slip_ratio = clampf((power_force - grip_force_b) / maxf(200.0, grip_force_b), 0.0, 0.9) if power_force > grip_force_b else 0.0
	var drive_b: float = minf(grip_force_b, power_force)
	var acc_b: float = (drive_b - aero_b - roll_b) / b_weight
	b_speed = maxf(0.0, b_speed + acc_b * dt)
	bot_car.position.z += b_speed * dt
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

	# Динамічний зум FOV камери при прискоренні та активації закису азоту (NOS)
	var nos_on: bool = nos_held and gas_held and p_nos_left > 0.0 and not clutch_held and not p_finished
	var accel_kick: float = clampf(p_accel * 0.22, -1.5, 3.0) if green_light else 0.0
	var nos_kick: float = 2.5 if nos_on else 0.0
	var target_fov: float = clampf(50.0 + p_speed * 0.16 + accel_kick + nos_kick, 48.0, 74.0)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 6.5, 0.0, 1.0))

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
		player_car.trigger_backfire(0.15)
		var is_t_bov: bool = (str(specs.get("boost_type", "na")) == "turbo" or str(specs.get("boost_type", "na")) == "twin_turbo") and p_boost > 0.25
		SoundManager.play_shift(is_t_bov)
		SoundManager.play_backfire()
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
		player_car.trigger_backfire(0.12)
		SoundManager.play_shift(false)
		SoundManager.play_backfire()
		p_rpm = clampf(p_rpm * (prev_r / maxf(0.1, cur_r)), 1000.0, redline)
		p_shift_lock = float(specs["shift_delay"])

func _finish_player() -> void:
	p_finished = true
	SoundManager.play_sfx("finish", 1.0, 0.78)
	SoundManager.fade_out_engine(0.8)
	p_finish_time = race_time
	p_trap_kmh = p_speed * 3.6
	var prev_best: float = GameManager.get_best_time_for_distance(race_distance_m)
	var is_new_record: bool = (prev_best == 0.0 or p_finish_time < prev_best)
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
		var res_free: String = "ПОРАЗКА — НАГОРОДА: $0"
		if won:
			var base_prize: int = GameManager.get_quick_race_reward(int(round(race_distance_m)))
			var rec_bonus: int = 0
			if is_new_record:
				rec_bonus = int(round((float(base_prize) * 0.20) / 10.0)) * 10
			var total_prize: int = base_prize + rec_bonus
			GameManager.money += total_prize
			GameManager.save_game()
			if rec_bonus > 0:
				res_free = "ПЕРЕМОГА! НАГОРОДА: +$%d (+$%d РЕКОРД!)" % [total_prize, rec_bonus]
			else:
				res_free = "ПЕРЕМОГА! НАГОРОДА: +$%d" % total_prize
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
	var gear_str: String = "N" if (clutch_held and p_speed < 1.5) else ("%d" % p_gear)
	var rt_str: String = ("%.3f с" % p_reaction_time) if p_reaction_time >= 0.0 else "--"

	gear_big_lbl.text = gear_str
	info_lbl.text = "%s  •  RT: %s  •  %d км/год\nДистанція: %d / %d м  •  Час: %.2f с\nТяга: %.0f Нм  •  Суперник: %.0f к.с." % [
		round_banner, rt_str, kmh, int(p_dist), int(race_distance_m), race_time, p_torque_nm, b_hp
	]

	var track_px: float = maxf(120.0, progress_bg.size.x - 96.0)
	player_dot.position.x = 38.0 + (p_dist / race_distance_m) * track_px
	bot_dot.position.x = 38.0 + (b_dist / race_distance_m) * track_px

	var redline: float = float(specs["redline"])
	var boost_max: float = maxf(0.1, float(specs["boost_max"]))
	var nos_total: float = float(specs["nos_time"])
	var nos_frac: float = (p_nos_left / maxf(0.01, nos_total)) if nos_total > 0.0 else 0.0
	var nos_active: bool = nos_held and gas_held and p_nos_left > 0.0 and not clutch_held and not p_finished

	if tacho_widget != null:
		tacho_widget.set_data(p_rpm, redline, kmh, gear_str, p_boost, boost_max, nos_frac, nos_active, p_engine_heat > 0.25)

	if pedals_widget != null:
		var thr_val: float = 1.0 if gas_held else 0.0
		var cl_val: float = 1.0 if clutch_held else clampf(1.0 - p_clutch_engage, 0.0, 1.0)
		pedals_widget.set_data(thr_val, cl_val, p_slip_ratio, p_engine_heat, rad_to_deg(p_wheelie_angle), _last_ui_dt)

	if p_rpm >= redline * 0.96:
		gear_big_lbl.modulate = BeamNG.RED
	elif p_rpm >= redline * 0.86:
		gear_big_lbl.modulate = BeamNG.ORANGE
	else:
		gear_big_lbl.modulate = Color.WHITE

	if slipstream_lbl != null:
		slipstream_lbl.visible = p_slipstream_active
	if wind_overlay != null:
		wind_overlay.set_wind(p_slipstream_active, p_speed, _last_ui_dt)

class WindLinesOverlay extends Control:
	var active: bool = false
	var phase: float = 0.0
	var intensity: float = 0.0

	func set_wind(is_on: bool, speed_mps: float, dt: float) -> void:
		var target_i: float = clampf((speed_mps * 3.6 - 125.0) / 140.0, 0.25, 1.0) if is_on else 0.0
		var next_i: float = lerpf(intensity, target_i, clampf(dt * 8.0, 0.0, 1.0))
		var changed: bool = absf(next_i - intensity) > 0.005 or next_i > 0.01
		intensity = next_i
		active = is_on
		if intensity > 0.01:
			phase = fmod(phase + dt * (2.6 + speed_mps * 0.045), 1.0)
		if changed:
			queue_redraw()

	func _draw() -> void:
		if intensity <= 0.01:
			return
		var sz: Vector2 = size
		var col: Color = Color(0.70, 0.94, 1.0, 0.26 * intensity)
		for i in range(6):
			var fi: float = float(i)
			var y_frac: float = 0.14 + fi * 0.145
			var y: float = sz.y * y_frac
			var offset: float = fmod(phase + fi * 0.29, 1.0)
			var len_px: float = 48.0 + 64.0 * intensity
			var x_l: float = lerpf(sz.x * 0.18, -len_px, offset)
			var x_r: float = lerpf(sz.x * 0.82, sz.x + len_px, offset)
			draw_line(Vector2(x_l, y), Vector2(x_l + len_px, y + 6.0), col, 1.6, true)
			draw_line(Vector2(x_r, y), Vector2(x_r - len_px, y + 6.0), col, 1.6, true)

