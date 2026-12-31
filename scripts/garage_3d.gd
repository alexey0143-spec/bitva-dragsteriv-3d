extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const UITheme = preload("res://scripts/ui_theme.gd")
const BeamNG = preload("res://scripts/beamng_hud.gd")
const UIHelpers = preload("res://scripts/ui_helpers.gd")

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
@onready var right_scroll: ScrollContainer = $UI/Root/RightPanel/RightVBox/Scroll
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
var tab_styling: Button = null
var garage_fps_lbl: Label = null
var dev_panel: PanelContainer = null
var dev_free_btn: Button = null
var dev_status_lbl: Label = null

func _ready() -> void:
	if cam != null:
		cam.near = 0.05
	sub_bar.columns = 5
	UIHelpers.setup_mobile_scroll(right_scroll)
	_build_styling_tab_button()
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
	if tab_styling != null:
		tab_styling.pressed.connect(_switch_tab.bind("styling"))
	tab_cars.pressed.connect(_switch_tab.bind("cars"))
	tab_tourneys.pressed.connect(_switch_tab.bind("tourneys"))

	_build_category_buttons()
	_refresh_all(true)
	SoundManager.stop_vehicle_audio()
	if GameManager._fps_label != null:
		GameManager._fps_label.visible = false

func _exit_tree() -> void:
	if GameManager._fps_label != null:
		GameManager._fps_label.visible = GameManager.show_fps

func _build_styling_tab_button() -> void:
	var tabs_bar: HBoxContainer = tab_parts.get_parent() as HBoxContainer
	if tabs_bar == null:
		return
	tab_styling = Button.new()
	tab_styling.name = "TabStyling"
	tab_styling.text = "Стайлінг"
	tab_styling.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_styling.custom_minimum_size = tab_tuning.custom_minimum_size
	tab_styling.add_theme_font_size_override("font_size", 13)
	tabs_bar.add_child(tab_styling)
	tabs_bar.move_child(tab_styling, 2)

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

	var cbtn: Button = Button.new()
	cbtn.name = "CircuitRaceBtn"
	cbtn.text = "ПЕРЕГОНИ"
	cbtn.custom_minimum_size = Vector2(96.0, 32.0)
	cbtn.add_theme_font_size_override("font_size", 13)
	BeamNG.style_btn_active(cbtn, BeamNG.ORANGE, 5)
	cbtn.pressed.connect(_on_open_circuit_race)
	top_hbox.add_child(cbtn)
	top_hbox.move_child(cbtn, 1)

func _on_back_to_menu() -> void:
	SoundManager.play_ui_click()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")

func _on_open_circuit_race() -> void:
	SoundManager.play_ui_click()
	GameManager.circuit_return_scene = "res://scenes/garage_3d.tscn"
	get_tree().change_scene_to_file.call_deferred("res://scenes/circuit_race_3d.tscn")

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
			dbtn.custom_minimum_size = Vector2(0.0, 26.0)
			dbtn.add_theme_font_size_override("font_size", 13)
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
			mbtn.custom_minimum_size = Vector2(0.0, 26.0)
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

static var _epoxy_rough_tex: NoiseTexture2D = null
static var _epoxy_norm_tex: NoiseTexture2D = null
static var _dust_mote_tex: Texture2D = null

static func _get_epoxy_rough_tex() -> NoiseTexture2D:
	if _epoxy_rough_tex != null:
		return _epoxy_rough_tex
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.045
	fn.seed = 412
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(0.32, 0.32, 0.32, 1.0))
	ramp.set_color(1, Color(0.86, 0.86, 0.86, 1.0))
	var nt: NoiseTexture2D = NoiseTexture2D.new()
	nt.width = 128
	nt.height = 128
	nt.seamless = true
	nt.noise = fn
	nt.color_ramp = ramp
	_epoxy_rough_tex = nt
	return nt

static func _get_epoxy_norm_tex() -> NoiseTexture2D:
	if _epoxy_norm_tex != null:
		return _epoxy_norm_tex
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.075
	fn.seed = 917
	var nt: NoiseTexture2D = NoiseTexture2D.new()
	nt.width = 128
	nt.height = 128
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 1.6
	nt.noise = fn
	_epoxy_norm_tex = nt
	return nt

static func _get_dust_mote_tex() -> Texture2D:
	if _dust_mote_tex != null:
		return _dust_mote_tex
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in range(32):
		var dy: float = (float(y) / 31.0) * 2.0 - 1.0
		for x: int in range(32):
			var dx: float = (float(x) / 31.0) * 2.0 - 1.0
			var d: float = clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.97, 0.90, d * d))
	_dust_mote_tex = ImageTexture.create_from_image(img)
	return _dust_mote_tex

func _build_3d_showroom_props() -> void:
	# Прибираємо старі плоскі підлоги зі сцени, щоб уникнути Z-fighting, і вимикаємо тіні на другорядних лампах
	var we: WorldEnvironment = null
	var key_light: DirectionalLight3D = null
	for c: Node in get_children():
		if c is WorldEnvironment and we == null:
			we = c as WorldEnvironment
		elif c is DirectionalLight3D and key_light == null:
			key_light = c as DirectionalLight3D
		elif c is Light3D:
			(c as Light3D).shadow_enabled = false
		elif c is MeshInstance3D:
			var ex_mi: MeshInstance3D = c as MeshInstance3D
			if ex_mi.position.y <= 0.15 and ex_mi.get_aabb().size.x >= 4.0:
				ex_mi.visible = false

	for sc: Node in studio_root.get_children():
		if sc is Light3D:
			(sc as Light3D).shadow_enabled = false
		elif sc is MeshInstance3D:
			var smi: MeshInstance3D = sc as MeshInstance3D
			if smi.position.y <= 0.15 and smi.get_aabb().size.x >= 4.0:
				smi.visible = false

	if we == null:
		we = WorldEnvironment.new()
		we.name = "StudioWorldEnv"
		add_child(we)
	if key_light == null:
		key_light = DirectionalLight3D.new()
		key_light.name = "StudioKeyLight"
		add_child(key_light)

	key_light.light_color = Color(1.0, 0.97, 0.93)
	key_light.light_energy = 1.15
	key_light.rotation_degrees = Vector3(-44.0, -34.0, 0.0)

	# Полірована епоксидна/бетонна підлога шоуруму з NoiseTexture2D roughness та normal_map
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.072, 0.078, 0.094)
	floor_mat.metallic = 0.28
	floor_mat.roughness = 0.26
	floor_mat.roughness_texture = _get_epoxy_rough_tex()
	floor_mat.normal_enabled = true
	floor_mat.normal_scale = 0.18
	floor_mat.normal_texture = _get_epoxy_norm_tex()
	floor_mat.clearcoat_enabled = true
	floor_mat.clearcoat = 0.65
	floor_mat.clearcoat_roughness = 0.14
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_scale = Vector3(0.32, 0.32, 0.32)

	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var floor_cyl: CylinderMesh = CylinderMesh.new()
	floor_cyl.top_radius = 16.0
	floor_cyl.bottom_radius = 16.0
	floor_cyl.height = 0.06
	floor_cyl.radial_segments = 48
	floor_cyl.rings = 1
	floor_mi.mesh = floor_cyl
	floor_mi.material_override = floor_mat
	floor_mi.position = Vector3(0.0, -0.032, 0.0)
	floor_mi.layers = 3
	studio_root.add_child(floor_mi)

	var pillar_mat: StandardMaterial3D = StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.10, 0.11, 0.14)
	pillar_mat.metallic = 0.60
	pillar_mat.roughness = 0.32

	var neon_cyan: StandardMaterial3D = StandardMaterial3D.new()
	neon_cyan.albedo_color = Color(0.22, 0.86, 1.0)
	neon_cyan.emission_enabled = true
	neon_cyan.emission = Color(0.18, 0.80, 1.0)
	neon_cyan.emission_energy_multiplier = 2.6

	var neon_amber: StandardMaterial3D = StandardMaterial3D.new()
	neon_amber.albedo_color = Color(1.0, 0.52, 0.12)
	neon_amber.emission_enabled = true
	neon_amber.emission = Color(1.0, 0.44, 0.06)
	neon_amber.emission_energy_multiplier = 2.5

	var softbox_warm: StandardMaterial3D = StandardMaterial3D.new()
	softbox_warm.albedo_color = Color(1.0, 0.98, 0.94)
	softbox_warm.emission_enabled = true
	softbox_warm.emission = Color(1.0, 0.96, 0.90)
	softbox_warm.emission_energy_multiplier = 2.8

	var softbox_cool: StandardMaterial3D = StandardMaterial3D.new()
	softbox_cool.albedo_color = Color(0.90, 0.96, 1.0)
	softbox_cool.emission_enabled = true
	softbox_cool.emission = Color(0.84, 0.93, 1.0)
	softbox_cool.emission_energy_multiplier = 2.3

	# Кільце подіуму навколо авто
	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 2.90
	torus.outer_radius = 2.95
	torus.rings = 40
	torus.ring_segments = 8
	ring_mi.mesh = torus
	ring_mi.material_override = neon_amber
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_mi.position = Vector3(0.0, 0.002, 0.0)
	ring_mi.layers = 3
	studio_root.add_child(ring_mi)

	# Студійні HDR-софтбокси над машиною (дають реалістичні світлові смуги на лаку та склі!)
	_add_studio_box(Vector3(0.0, 4.45, 0.0), Vector3(1.55, 0.07, 5.8), softbox_warm)
	_add_studio_box(Vector3(0.0, 4.52, 0.0), Vector3(1.72, 0.06, 6.0), pillar_mat)
	for sx: float in [-1.0, 1.0]:
		_add_studio_box(Vector3(sx * 2.55, 3.95, 0.0), Vector3(0.85, 0.06, 5.2), softbox_cool, Vector3(0.0, 0.0, sx * 22.0))
		_add_studio_box(Vector3(sx * 2.58, 4.01, 0.0), Vector3(0.96, 0.05, 5.35), pillar_mat, Vector3(0.0, 0.0, sx * 22.0))

	# Неонові акцентні стійки по колу шоуруму
	for i: int in range(6):
		var ang: float = PI * 0.70 + float(i) * (PI * 0.32)
		var px: float = cos(ang) * 9.2
		var pz: float = sin(ang) * 9.2
		var nmat: StandardMaterial3D = neon_amber if (i % 2 == 0) else neon_cyan
		_add_studio_box(Vector3(px, 2.2, pz), Vector3(0.52, 4.4, 0.52), pillar_mat)
		_add_studio_box(Vector3(px * 0.96, 2.2, pz * 0.96), Vector3(0.09, 3.8, 0.09), nmat)

	# Контрове світло (RimLight) та м'яке заповнююче світло (суворо без тіней для 60 FPS)
	var rim_light: SpotLight3D = SpotLight3D.new()
	rim_light.name = "StudioRimLight"
	rim_light.shadow_enabled = false
	rim_light.light_color = Color(0.72, 0.86, 1.0)
	rim_light.light_energy = 1.45
	rim_light.spot_range = 13.0
	rim_light.spot_angle = 44.0
	rim_light.position = Vector3(-3.4, 3.5, -5.0)
	rim_light.rotation_degrees = Vector3(-28.0, -146.0, 0.0)
	studio_root.add_child(rim_light)

	var fill_light: OmniLight3D = OmniLight3D.new()
	fill_light.name = "StudioFillLight"
	fill_light.shadow_enabled = false
	fill_light.light_color = Color(1.0, 0.93, 0.84)
	fill_light.light_energy = 0.85
	fill_light.omni_range = 12.0
	fill_light.position = Vector3(3.2, 2.3, 3.6)
	studio_root.add_child(fill_light)

	var wl_list: Array = [
		[Vector3(-5.8, 3.5, -4.0), Color(0.95, 0.97, 1.0), 1.45, 14.0],
		[Vector3(5.8, 3.5, -3.5), Color(1.0, 0.93, 0.84), 1.45, 14.0],
		[Vector3(0.0, 3.3, -6.2), Color(0.90, 0.95, 1.0), 1.30, 14.0]
	]
	for wl_var: Variant in wl_list:
		var wl_cfg: Array = wl_var as Array
		var wl: OmniLight3D = OmniLight3D.new()
		wl.shadow_enabled = false
		wl.position = wl_cfg[0] as Vector3
		wl.light_color = wl_cfg[1] as Color
		wl.light_energy = float(wl_cfg[2])
		wl.omni_range = float(wl_cfg[3])
		studio_root.add_child(wl)

	# ReflectionProbe (UPDATE_ONCE, box_projection, cull_mask = 2 тільки на студійне світло без самовідбиття авто)
	var probe: ReflectionProbe = ReflectionProbe.new()
	probe.name = "StudioReflectionProbe"
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.box_projection = true
	probe.enable_shadows = false
	probe.cull_mask = 2
	probe.size = Vector3(22.0, 10.0, 22.0)
	probe.position = Vector3(0.0, 2.4, 0.0)
	probe.origin_offset = Vector3(0.0, -1.4, 0.0)
	studio_root.add_child(probe)

	# Кінематографічне середовище ACES + HDR Bloom
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.06, 0.08, 0.11)
	sky_mat.sky_horizon_color = Color(0.16, 0.19, 0.24)
	sky_mat.ground_bottom_color = Color(0.04, 0.05, 0.07)
	sky_mat.ground_horizon_color = Color(0.13, 0.15, 0.19)
	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.25
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.11, 0.15)
	env.fog_density = 0.0020
	GameManager.configure_cinematic_environment(env, key_light, probe, 1.12)
	we.environment = env

	# Легкі порошинки у промені студійного світла (GPUParticles3D, 5-10 частинок)
	var dust: GPUParticles3D = GPUParticles3D.new()
	dust.name = "StudioDust"
	dust.amount = GameManager.get_particle_amount(10)
	dust.lifetime = 5.5
	dust.position = Vector3(0.0, 2.1, 0.0)
	var dp: ParticleProcessMaterial = ParticleProcessMaterial.new()
	dp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dp.emission_box_extents = Vector3(3.0, 1.3, 3.0)
	dp.direction = Vector3(0.2, -1.0, 0.1)
	dp.spread = 180.0
	dp.initial_velocity_min = 0.02
	dp.initial_velocity_max = 0.08
	dp.gravity = Vector3(0.01, -0.015, 0.005)
	dp.scale_min = 0.45
	dp.scale_max = 1.15
	dust.process_material = dp

	var dqm: QuadMesh = QuadMesh.new()
	dqm.size = Vector2(0.032, 0.032)
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dmat.albedo_color = Color(1.0, 0.96, 0.88, 0.30)
	dmat.albedo_texture = _get_dust_mote_tex()
	dqm.material = dmat
	dust.draw_pass_1 = dqm
	studio_root.add_child(dust)

	SimReadyLoader.reset_counter()
	_build_simready_workshop()
	GameManager.simready_loaded_count = SimReadyLoader.loaded_count

func _build_simready_workshop() -> void:
	var ws: Node3D = Node3D.new()
	ws.name = "SimReadyWorkshop"
	studio_root.add_child(ws)

	# Задньо-ліва зона: верстак, інструментальний візок, діагностика, вогнегасник, мастило
	SimReadyLoader.spawn_prop(ws, "garage_workbench_std.glb", Vector3(-6.2, 0.0, -4.6), Vector3(0.0, 32.0, 0.0), 0.92, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_bench_vise.glb", Vector3(-5.7, 0.88, -4.3), Vector3(0.0, 32.0, 0.0), 0.24, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_toolbox_d.glb", Vector3(-6.5, 0.88, -4.8), Vector3(0.0, 48.0, 0.0), 0.28, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_tool_chest.glb", Vector3(-7.4, 0.0, -2.5), Vector3(0.0, 74.0, 0.0), 1.48, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_diag_cart.glb", Vector3(-6.5, 0.0, -0.4), Vector3(0.0, 88.0, 0.0), 1.18, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_stool.glb", Vector3(-5.3, 0.0, -3.5), Vector3(0.0, 15.0, 0.0), 0.54, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_extinguisher.glb", Vector3(-7.6, 0.0, -3.8), Vector3(0.0, 45.0, 0.0), 0.68, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_oil_can.glb", Vector3(-5.5, 0.0, -4.9), Vector3(0.0, 20.0, 0.0), 0.34, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_oil_can.glb", Vector3(-5.2, 0.0, -4.7), Vector3(0.0, -15.0, 0.0), 0.34, "y", 0.0, false)

	# Задня стіна: стелажі з запчастинами, ящики, шафа безпеки, бак для відпрацьованого мастила
	SimReadyLoader.spawn_prop(ws, "garage_rack_bulk.glb", Vector3(-2.6, 0.0, -7.2), Vector3(0.0, 0.0, 0.0), 2.35, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_shelf_c.glb", Vector3(0.2, 0.0, -7.4), Vector3(0.0, 0.0, 0.0), 1.95, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_shelf_b.glb", Vector3(2.8, 0.0, -7.2), Vector3(0.0, -12.0, 0.0), 1.85, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_flammable_cab.glb", Vector3(-4.5, 0.0, -6.4), Vector3(0.0, 18.0, 0.0), 1.65, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_waste_oil.glb", Vector3(-1.1, 0.0, -6.3), Vector3(0.0, 10.0, 0.0), 1.25, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "prop_crate_plywood_a.glb", Vector3(1.5, 0.0, -6.3), Vector3(0.0, 8.0, 0.0), 0.72, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "prop_crate_blue.glb", Vector3(1.5, 0.72, -6.3), Vector3(0.0, -14.0, 0.0), 0.38, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "prop_crate_gray.glb", Vector3(-3.4, 0.0, -6.1), Vector3(0.0, 24.0, 0.0), 0.42, "y", 0.0, false)

	# Задньо-права зона: стійки для шин, стопки гуми, компресор, бочки, прожектор
	SimReadyLoader.spawn_prop(ws, "garage_tire_rack_a.glb", Vector3(5.6, 0.0, -5.2), Vector3(0.0, -35.0, 0.0), 1.85, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_tire_rack_b.glb", Vector3(7.1, 0.0, -3.4), Vector3(0.0, -62.0, 0.0), 1.65, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "tire_drag.glb", Vector3(5.2, 0.0, -3.6), Vector3(90.0, 0.0, 0.0), 0.70, "max", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "tire_sport.glb", Vector3(5.2, 0.28, -3.6), Vector3(90.0, 22.0, 0.0), 0.68, "max", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_compressor.glb", Vector3(7.4, 0.0, -1.0), Vector3(0.0, -85.0, 0.0), 1.15, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "prop_drum_blue.glb", Vector3(6.8, 0.0, 0.9), Vector3(0.0, 15.0, 0.0), 0.90, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "prop_drum_black.glb", Vector3(7.5, 0.0, 1.6), Vector3(0.0, -25.0, 0.0), 0.90, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_floodlight.glb", Vector3(5.6, 0.0, 2.8), Vector3(0.0, -125.0, 0.0), 1.75, "y", 0.0, false)

	# Передні бокові акценти майстерні (поза радіусом 5.2 м камери)
	SimReadyLoader.spawn_prop(ws, "garage_floor_jack.glb", Vector3(-5.4, 0.0, 2.4), Vector3(0.0, 128.0, 0.0), 0.36, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_jack_stand.glb", Vector3(-5.1, 0.0, 3.2), Vector3(0.0, 20.0, 0.0), 0.44, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_jack_stand.glb", Vector3(-5.7, 0.0, 3.4), Vector3(0.0, -15.0, 0.0), 0.44, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_wheel_chock.glb", Vector3(5.2, 0.0, 1.8), Vector3(0.0, -40.0, 0.0), 0.22, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_trolley.glb", Vector3(-6.2, 0.0, 4.4), Vector3(0.0, 135.0, 0.0), 0.95, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_toolbox_b.glb", Vector3(-6.2, 0.92, 4.4), Vector3(0.0, 140.0, 0.0), 0.26, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "prop_handtruck.glb", Vector3(6.2, 0.0, 4.4), Vector3(0.0, -140.0, 0.0), 1.28, "y", 0.0, false)
	SimReadyLoader.spawn_prop(ws, "garage_floodlight.glb", Vector3(-6.4, 0.0, -6.2), Vector3(0.0, 42.0, 0.0), 1.80, "y", 0.0, false)

func _add_studio_box(pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.layers = 3
	studio_root.add_child(mi)

func _apply_static_ui_theme() -> void:
	BeamNG.style_panel(top_bar, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_panel(stats_box, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_panel(right_panel, Color(0.07, 0.08, 0.10, 0.88), BeamNG.BORDER_SUBTLE, 5)

	var lb_par: Node = left_bottom.get_parent()
	if lb_par != null and not (lb_par is PanelContainer):
		var lb_panel: PanelContainer = PanelContainer.new()
		lb_panel.name = "LeftBottomPanel"
		lb_panel.anchor_left = 0.0
		lb_panel.anchor_right = 0.0
		lb_panel.anchor_top = 1.0
		lb_panel.anchor_bottom = 1.0
		lb_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		lb_panel.offset_left = 10.0
		lb_panel.offset_right = maxf(left_bottom.offset_right + 8.0, 456.0)
		lb_panel.offset_top = -10.0
		lb_panel.offset_bottom = -8.0
		BeamNG.style_panel(lb_panel, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
		var lb_sb: StyleBoxFlat = lb_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if lb_sb != null:
			lb_sb.content_margin_top = 5.0
			lb_sb.content_margin_bottom = 5.0
			lb_sb.content_margin_left = 8.0
			lb_sb.content_margin_right = 8.0
		lb_par.add_child(lb_panel)
		lb_par.remove_child(left_bottom)
		left_bottom.add_theme_constant_override("separation", 3)
		left_bottom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_bottom.size_flags_vertical = Control.SIZE_SHRINK_END
		lb_panel.add_child(left_bottom)

	var st_sb: StyleBoxFlat = stats_box.get_theme_stylebox("panel") as StyleBoxFlat
	if st_sb != null:
		st_sb.content_margin_top = 5.0
		st_sb.content_margin_bottom = 5.0

	var top_hbox: HBoxContainer = money_lbl.get_parent() as HBoxContainer
	if top_hbox != null and garage_fps_lbl == null:
		garage_fps_lbl = Label.new()
		garage_fps_lbl.name = "GarageFpsLbl"
		garage_fps_lbl.text = "FPS: 60"
		garage_fps_lbl.add_theme_font_size_override("font_size", 12)
		garage_fps_lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
		garage_fps_lbl.visible = GameManager.show_fps
		top_hbox.add_child(garage_fps_lbl)
		top_hbox.move_child(garage_fps_lbl, money_lbl.get_index())

		var dev_btn: Button = Button.new()
		dev_btn.name = "DevMenuBtn"
		dev_btn.text = "DEV"
		dev_btn.custom_minimum_size = Vector2(48.0, 28.0)
		dev_btn.add_theme_font_size_override("font_size", 12)
		BeamNG.style_btn(dev_btn, Color(0.18, 0.11, 0.06, 0.92), BeamNG.ORANGE, 4)
		dev_btn.pressed.connect(_toggle_dev_panel)
		top_hbox.add_child(dev_btn)

	_build_dev_panel()

	var ui_root: Node = get_node_or_null("UI/Root")
	if ui_root != null:
		for ch: Node in ui_root.get_children():
			if ch is Label and (ch as Label).text.contains("Свайпай"):
				var hl: Label = ch as Label
				hl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.95))
				hl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
				hl.add_theme_constant_override("shadow_offset_x", 1)
				hl.add_theme_constant_override("shadow_offset_y", 2)
				hl.add_theme_constant_override("shadow_outline_size", 3)
				var hsb: StyleBoxFlat = StyleBoxFlat.new()
				hsb.bg_color = Color(0.05, 0.06, 0.08, 0.72)
				hsb.set_corner_radius_all(4)
				hsb.content_margin_left = 8.0
				hsb.content_margin_right = 8.0
				hsb.content_margin_top = 2.0
				hsb.content_margin_bottom = 2.0
				hl.add_theme_stylebox_override("normal", hsb)

	tier_badge.add_theme_color_override("font_color", BeamNG.ORANGE)
	car_title_lbl.add_theme_color_override("font_color", BeamNG.TEXT_WHITE)
	tourney_badge.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
	money_lbl.add_theme_color_override("font_color", BeamNG.TEXT_WHITE)

	BeamNG.style_btn(cam_reset_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_btn(zoom_in_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	BeamNG.style_btn(zoom_out_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	race_btn.custom_minimum_size = Vector2(0.0, 34.0)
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
	if tab_styling != null:
		tabs.append({"id": "styling", "btn": tab_styling})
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
	orbit_dist = clampf(orbit_dist - 0.7, 2.65, 9.5)

func _on_zoom_out() -> void:
	orbit_dist = clampf(orbit_dist + 0.7, 2.65, 9.5)

func _on_start_race() -> void:
	if not GameManager.start_selected_tournament():
		_refresh_all(false)
		return
	var td: Dictionary = GameManager.get_selected_tournament()
	if str(td.get("mode", "drag")) == "circuit":
		var trks: Array = td.get("tracks", ["circuit_ring"]) as Array
		if not trks.is_empty():
			var idx: int = clampi(GameManager.tournament_round - 1, 0, trks.size() - 1)
			GameManager.selected_circuit_track = str(trks[idx])
		GameManager.circuit_return_scene = "res://scenes/garage_3d.tscn"
		get_tree().change_scene_to_file.call_deferred("res://scenes/circuit_race_3d.tscn")
		return
	get_tree().change_scene_to_file.call_deferred("res://scenes/race_3d.tscn")

func _build_category_buttons() -> void:
	for c: Node in sub_bar.get_children():
		sub_bar.remove_child(c)
		c.queue_free()
	var short_names: Dictionary = {
		"engine": "Свап",
		"block": "Блок",
		"pistons": "Поршні",
		"cams": "Вали",
		"valves": "Клапани",
		"turbo": "Наддув",
		"cooling": "Охолодж.",
		"fuel": "Паливо",
		"nos": "NOS",
		"ecu": "Електрон.",
		"drivetrain": "Привід",
		"gearbox": "КПП",
		"diff": "Дифер.",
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
	if dev_panel != null and dev_panel.visible and dev_panel.get_global_rect().has_point(pos):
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
	if garage_fps_lbl != null:
		garage_fps_lbl.visible = GameManager.show_fps
		if garage_fps_lbl.visible:
			garage_fps_lbl.text = "FPS: %d" % Engine.get_frames_per_second()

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
			orbit_dist = 2.85
			orbit_yaw = 1.65
			orbit_pitch = -0.15
	orbit_dist = maxf(2.65, orbit_dist)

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

func _refresh_all(rebuild_3d: bool, rebuild_right: bool = true) -> void:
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
			var q_prize: int = GameManager.get_quick_race_reward(int(round(GameManager.selected_distance_m)))
			race_btn.text = "Звичайний заїзд (%s)  •  Приз: +$%d  ->" % [dist_lbl, q_prize]
		elif already_paid:
			race_btn.text = "ПРОДОВЖИТИ ТУРНІР (%s)  •  Раунд %d/%d  ->" % [dist_lbl, GameManager.tournament_round, rnds_total]
		else:
			race_btn.text = "УВІЙТИ В ТУРНІР (%s)  •  Внесок $%d (%d суперн.)  ->" % [dist_lbl, fee_req, rnds_total]

	if rebuild_right:
		_rebuild_right_list(specs)

func _on_buy_part(cat: String, pid: String) -> void:
	GameManager.buy_or_equip_part(cat, pid)
	SoundManager.play_ui_buy()
	if xray_enabled and cat == "turbo":
		_focus_on_category("turbo")
	var visual_cat: bool = (cat == "engine" or cat == "turbo" or cat == "nos" or cat == "drivetrain" or cat == "tires" or cat == "chassis") or xray_enabled
	_refresh_all(visual_cat)

func _on_set_boost_filter(flt: String) -> void:
	active_boost_filter = flt
	_refresh_all(false)

func _on_select_paint(idx: int) -> void:
	GameManager.set_paint_index(idx)
	car_anchor.update_styling_live(GameManager.compile_specs())
	_refresh_all(false)

func _on_final_drive_changed(v: float, lbl: Label) -> void:
	var tuning: Dictionary = GameManager.get_current_config()["tuning"] as Dictionary
	GameManager.set_tuning(v, float(tuning["tire_psi"]))
	lbl.text = "Головна пара КПП: %.2f" % v

func _on_tire_psi_changed(v: float, lbl: Label) -> void:
	var tuning: Dictionary = GameManager.get_current_config()["tuning"] as Dictionary
	GameManager.set_tuning(float(tuning["final_drive"]), v)
	lbl.text = "Тиск у шинах: %.1f PSI  (нижче = старт, вище = максималка)" % v

func _on_boost_ctrl_changed(v: float, lbl: Label) -> void:
	var tuning: Dictionary = GameManager.get_current_config()["tuning"] as Dictionary
	GameManager.set_tuning(float(tuning["final_drive"]), float(tuning["tire_psi"]), v)
	var pct: int = int(round(v * 100.0))
	var warn: String = " [ЧЕРВОНА ЗОНА!]" if v > 1.05 else ""
	lbl.text = "Буст-контролер: %d%%%s" % [pct, warn]
	_refresh_all(false, false)

func _on_wing_angle_changed(v: float, lbl: Label) -> void:
	var tuning: Dictionary = GameManager.get_current_config()["tuning"] as Dictionary
	GameManager.set_tuning(float(tuning["final_drive"]), float(tuning["tire_psi"]), float(tuning.get("boost_ctrl", 1.0)), v / 15.0)
	lbl.text = "Кут антикрила: %d°  (Менший опір <-> Більший притиск)" % int(round(v))
	if car_anchor != null:
		car_anchor.set_wing_angle(v / 15.0)

func _on_reset_tuning() -> void:
	GameManager.reset_tuning_to_default()
	if car_anchor != null:
		car_anchor.set_wing_angle(0.40)
	_refresh_all(false)

func _on_set_styling_opt(key: String, val: Variant) -> void:
	GameManager.set_styling_value(key, val)
	if key == "paint_finish" or key == "headlight_idx":
		car_anchor.update_styling_live(GameManager.compile_specs())
		_refresh_all(false)
	else:
		_refresh_all(true)

func _on_toggle_styling_bool(key: String) -> void:
	var cur: bool = bool(GameManager.get_current_styling().get(key, false))
	GameManager.set_styling_value(key, not cur)
	_refresh_all(true)

func _on_tint_changed(v: float, lbl: Label) -> void:
	GameManager.set_styling_value("window_tint", v / 100.0)
	lbl.text = "Тонування скла: %d%%" % int(round(v))
	car_anchor.update_styling_live(GameManager.compile_specs())

func _on_ride_height_changed(v: float, lbl: Label) -> void:
	GameManager.set_styling_value("ride_height", v / 1000.0)
	lbl.text = "Кліренс (койловери): %+d мм" % int(round(v))
	car_anchor.update_styling_live(GameManager.compile_specs())

func _on_camber_changed(v: float, lbl: Label) -> void:
	GameManager.set_styling_value("camber_deg", v)
	lbl.text = "Розвал коліс (Camber): %.1f°" % v
	car_anchor.update_styling_live(GameManager.compile_specs())

func _on_reset_styling() -> void:
	GameManager.reset_styling_to_default()
	_refresh_all(true)

func _add_section_header(txt: String) -> void:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
	content_vbox.add_child(lbl)

func _on_reset_all() -> void:
	GameManager.reset_all()
	_reset_camera()
	_refresh_all(true)

func _on_select_car(cid: String) -> void:
	GameManager.buy_or_select_car(cid)
	SoundManager.play_ui_buy()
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
	if active_boost_filter == "itb":
		return btype == "na" or btype == "itb"
	if active_boost_filter == "turbo":
		return btype == "turbo"
	if active_boost_filter == "twin_turbo":
		return btype == "twin_turbo"
	if active_boost_filter == "supercharger":
		return btype == "centrifugal" or btype == "screw" or btype == "roots"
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
				{"id": "itb", "label": "Атмо ITB"},
				{"id": "turbo", "label": "Single"},
				{"id": "twin_turbo", "label": "Twin"},
				{"id": "supercharger", "label": "Компресор"}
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
			var price: int = 0 if GameManager.free_shop else int(p["price"])
			var owned: bool = GameManager.is_part_owned(pid)
			var equipped: bool = (pid == installed_id)
			var can_buy: bool = GameManager.free_shop or GameManager.money >= price

			var badge: String = "ВСТАНОВЛЕНО" if equipped else ("ПОСТАВИТИ" if owned else "$%d" % price)
			var kind: String = "equipped" if equipped else ("owned" if owned else ("affordable" if can_buy else "locked"))
			var dis: bool = equipped or (not owned and not can_buy)
			var btn: Button = _make_card_button(str(p["name"]), str(p.get("desc", "")), badge, kind, dis)
			btn.pressed.connect(_on_buy_part.bind(active_part_cat, pid))
			content_vbox.add_child(btn)

	elif active_tab == "tuning":
		_add_section_header("ТОНКА НАСТРОЙКА ХОДОВОЇ ТА БУСТУ")
		var lbl1: Label = Label.new()
		lbl1.text = "Головна пара КПП: %.2f  (тяга зі старту <-> максималка)" % float(specs["final_drive"])
		lbl1.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(lbl1)
		var fd_sl: HSlider = HSlider.new()
		fd_sl.min_value = 2.50
		fd_sl.max_value = 5.20
		fd_sl.step = 0.05
		fd_sl.value = float(specs["final_drive"])
		UIHelpers.style_mobile_slider(fd_sl)
		fd_sl.value_changed.connect(_on_final_drive_changed.bind(lbl1))
		content_vbox.add_child(fd_sl)

		var lbl2: Label = Label.new()
		lbl2.text = "Тиск у шинах: %.1f PSI  (нижче = старт, вище = максималка)" % float(specs["tire_psi"])
		lbl2.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(lbl2)
		var psi_sl: HSlider = HSlider.new()
		psi_sl.min_value = 10.0
		psi_sl.max_value = 35.0
		psi_sl.step = 0.5
		psi_sl.value = float(specs["tire_psi"])
		UIHelpers.style_mobile_slider(psi_sl)
		psi_sl.value_changed.connect(_on_tire_psi_changed.bind(lbl2))
		content_vbox.add_child(psi_sl)

		var bc_val: float = float(specs.get("boost_ctrl", 1.0))
		var lbl3: Label = Label.new()
		var bc_warn: String = " [ЧЕРВОНА ЗОНА!]" if bc_val > 1.05 else ""
		lbl3.text = "Буст-контролер: %d%%%s  (тиск наддуву)" % [int(round(bc_val * 100.0)), bc_warn]
		lbl3.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(lbl3)
		var bc_sl: HSlider = HSlider.new()
		bc_sl.min_value = 0.60
		bc_sl.max_value = 1.35
		bc_sl.step = 0.05
		bc_sl.value = bc_val
		UIHelpers.style_mobile_slider(bc_sl)
		bc_sl.value_changed.connect(_on_boost_ctrl_changed.bind(lbl3))
		content_vbox.add_child(bc_sl)

		if bool(specs.get("has_wing", true)):
			var w_deg: float = float(specs.get("wing_angle", 0.40)) * 15.0
			var lbl4: Label = Label.new()
			lbl4.text = "Кут антикрила: %d°  (Менший опір <-> Більший притиск)" % int(round(w_deg))
			lbl4.add_theme_font_size_override("font_size", 13)
			content_vbox.add_child(lbl4)
			var w_sl: HSlider = HSlider.new()
			w_sl.min_value = 0.0
			w_sl.max_value = 15.0
			w_sl.step = 1.0
			w_sl.value = w_deg
			UIHelpers.style_mobile_slider(w_sl)
			w_sl.value_changed.connect(_on_wing_angle_changed.bind(lbl4))
			content_vbox.add_child(w_sl)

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

	elif active_tab == "styling":
		# 1. Фарбування кузова + Тип покриття
		_add_section_header("ФАРБУВАННЯ КУЗОВА ТА ПОКРИТТЯ")
		var pgrid: GridContainer = GridContainer.new()
		pgrid.columns = 4
		pgrid.add_theme_constant_override("h_separation", 5)
		pgrid.add_theme_constant_override("v_separation", 5)
		var cur_car: Dictionary = GameManager.get_current_car_data()
		for i: int in range(GameData.PAINT_PRESETS.size()):
			var pr: Dictionary = GameData.PAINT_PRESETS[i] as Dictionary
			var pname: String = str(pr["name"])
			var sw_col: Color = (cur_car["default_paint"] as Color) if i == 0 else (pr["color"] as Color)
			var pbtn: Button = Button.new()
			pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pbtn.custom_minimum_size = Vector2(0.0, 34.0)
			pbtn.add_theme_font_size_override("font_size", 12)
			var is_sel: bool = int(specs["paint_idx"]) == i
			pbtn.text = ("✓ " + pname) if is_sel else pname
			var bg_c: Color = Color(sw_col.r * 0.48 + 0.06, sw_col.g * 0.48 + 0.06, sw_col.b * 0.48 + 0.07, 0.94)
			BeamNG.style_btn(pbtn, bg_c, BeamNG.ORANGE if is_sel else BeamNG.BORDER_SUBTLE, 4)
			pbtn.pressed.connect(_on_select_paint.bind(i))
			pgrid.add_child(pbtn)
		content_vbox.add_child(pgrid)

		var fgrid: GridContainer = GridContainer.new()
		fgrid.columns = 3
		fgrid.add_theme_constant_override("h_separation", 5)
		fgrid.add_theme_constant_override("v_separation", 5)
		var cur_fin: String = str(specs.get("paint_finish", "metallic"))
		for fin_v: Variant in GameData.PAINT_FINISHES:
			var fd: Dictionary = fin_v as Dictionary
			var fid_p: String = str(fd["id"])
			var fb: Button = Button.new()
			fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fb.custom_minimum_size = Vector2(0.0, 34.0)
			fb.add_theme_font_size_override("font_size", 12)
			fb.text = str(fd["name"])
			if cur_fin == fid_p:
				BeamNG.style_btn_active(fb, BeamNG.ORANGE, 4)
			else:
				BeamNG.style_btn(fb, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
			fb.pressed.connect(_on_set_styling_opt.bind("paint_finish", fid_p))
			fgrid.add_child(fb)
		content_vbox.add_child(fgrid)

		# 2. Тонування, Фари, Супорти, Неон
		_add_section_header("СКЛО, ОПТИКА, СУПОРТИ ТА НЕОН")
		var tint_pct: int = int(round(float(specs.get("window_tint", 0.75)) * 100.0))
		var t_lbl: Label = Label.new()
		t_lbl.text = "Тонування скла: %d%%" % tint_pct
		t_lbl.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(t_lbl)
		var t_sl: HSlider = HSlider.new()
		t_sl.min_value = 0.0
		t_sl.max_value = 90.0
		t_sl.step = 5.0
		t_sl.value = float(tint_pct)
		UIHelpers.style_mobile_slider(t_sl)
		t_sl.value_changed.connect(_on_tint_changed.bind(t_lbl))
		content_vbox.add_child(t_sl)

		var hl_lbl: Label = Label.new()
		hl_lbl.text = "Колір фар:"
		hl_lbl.add_theme_font_size_override("font_size", 12)
		hl_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
		content_vbox.add_child(hl_lbl)
		var hl_grid: GridContainer = GridContainer.new()
		hl_grid.columns = 3
		hl_grid.add_theme_constant_override("h_separation", 5)
		hl_grid.add_theme_constant_override("v_separation", 5)
		var cur_hl: int = int(specs.get("headlight_idx", 0))
		for hi: int in range(GameData.HEADLIGHT_PRESETS.size()):
			var hd: Dictionary = GameData.HEADLIGHT_PRESETS[hi] as Dictionary
			var hc: Color = hd["color"] as Color
			var hb: Button = Button.new()
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.custom_minimum_size = Vector2(0.0, 32.0)
			hb.add_theme_font_size_override("font_size", 12)
			hb.text = ("✓ " if cur_hl == hi else "") + str(hd["name"])
			BeamNG.style_btn(hb, Color(hc.r * 0.35 + 0.07, hc.g * 0.35 + 0.07, hc.b * 0.35 + 0.08, 0.92), BeamNG.ORANGE if cur_hl == hi else BeamNG.BORDER_SUBTLE, 4)
			hb.pressed.connect(_on_set_styling_opt.bind("headlight_idx", hi))
			hl_grid.add_child(hb)
		content_vbox.add_child(hl_grid)

		var cal_lbl: Label = Label.new()
		cal_lbl.text = "Колір гальмівних супортів:"
		cal_lbl.add_theme_font_size_override("font_size", 12)
		cal_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
		content_vbox.add_child(cal_lbl)
		var cal_grid: GridContainer = GridContainer.new()
		cal_grid.columns = 3
		cal_grid.add_theme_constant_override("h_separation", 5)
		cal_grid.add_theme_constant_override("v_separation", 5)
		var cur_cal: int = int(specs.get("caliper_idx", 0))
		for ci: int in range(GameData.CALIPER_PRESETS.size()):
			var cd_p: Dictionary = GameData.CALIPER_PRESETS[ci] as Dictionary
			var cc: Color = cd_p["color"] as Color
			var cb: Button = Button.new()
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.custom_minimum_size = Vector2(0.0, 32.0)
			cb.add_theme_font_size_override("font_size", 12)
			cb.text = ("✓ " if cur_cal == ci else "") + str(cd_p["name"])
			BeamNG.style_btn(cb, Color(cc.r * 0.42 + 0.06, cc.g * 0.42 + 0.06, cc.b * 0.42 + 0.07, 0.92), BeamNG.ORANGE if cur_cal == ci else BeamNG.BORDER_SUBTLE, 4)
			cb.pressed.connect(_on_set_styling_opt.bind("caliper_idx", ci))
			cal_grid.add_child(cb)
		content_vbox.add_child(cal_grid)

		var neon_lbl: Label = Label.new()
		neon_lbl.text = "Неон під днищем (яскраво вночі):"
		neon_lbl.add_theme_font_size_override("font_size", 12)
		neon_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
		content_vbox.add_child(neon_lbl)
		var n_grid: GridContainer = GridContainer.new()
		n_grid.columns = 3
		n_grid.add_theme_constant_override("h_separation", 5)
		n_grid.add_theme_constant_override("v_separation", 5)
		var cur_neon: int = int(specs.get("neon_idx", 0))
		for ni: int in range(GameData.NEON_PRESETS.size()):
			var nd: Dictionary = GameData.NEON_PRESETS[ni] as Dictionary
			var nc: Color = nd["color"] as Color
			var nb: Button = Button.new()
			nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nb.custom_minimum_size = Vector2(0.0, 32.0)
			nb.add_theme_font_size_override("font_size", 12)
			nb.text = ("✓ " if cur_neon == ni else "") + str(nd["name"])
			var nbg: Color = BeamNG.BG_BTN if ni == 0 else Color(nc.r * 0.36 + 0.06, nc.g * 0.36 + 0.06, nc.b * 0.36 + 0.08, 0.92)
			BeamNG.style_btn(nb, nbg, BeamNG.ORANGE if cur_neon == ni else BeamNG.BORDER_SUBTLE, 4)
			nb.pressed.connect(_on_set_styling_opt.bind("neon_idx", ni))
			n_grid.add_child(nb)
		content_vbox.add_child(n_grid)

		# 3. Диски, Кліренс, Розвал
		_add_section_header("ДИСКИ, КОЙЛОВЕРИ ТА РОЗВАЛ")
		var r_grid: GridContainer = GridContainer.new()
		r_grid.columns = 3
		r_grid.add_theme_constant_override("h_separation", 5)
		r_grid.add_theme_constant_override("v_separation", 5)
		var cur_rim: int = int(specs.get("rim_style", 0))
		for rv: Variant in GameData.RIM_STYLES:
			var rd: Dictionary = rv as Dictionary
			var rid: int = int(rd["id"])
			var rb: Button = Button.new()
			rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rb.custom_minimum_size = Vector2(0.0, 34.0)
			rb.add_theme_font_size_override("font_size", 12)
			rb.text = str(rd["name"])
			if cur_rim == rid:
				BeamNG.style_btn_active(rb, BeamNG.ORANGE, 4)
			else:
				BeamNG.style_btn(rb, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
			rb.pressed.connect(_on_set_styling_opt.bind("rim_style", rid))
			r_grid.add_child(rb)
		content_vbox.add_child(r_grid)

		var rh_mm: float = float(specs.get("ride_height", 0.0)) * 1000.0
		var rh_lbl: Label = Label.new()
		rh_lbl.text = "Кліренс (койловери): %+d мм" % int(round(rh_mm))
		rh_lbl.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(rh_lbl)
		var rh_sl: HSlider = HSlider.new()
		rh_sl.min_value = -55.0
		rh_sl.max_value = 45.0
		rh_sl.step = 5.0
		rh_sl.value = rh_mm
		UIHelpers.style_mobile_slider(rh_sl)
		rh_sl.value_changed.connect(_on_ride_height_changed.bind(rh_lbl))
		content_vbox.add_child(rh_sl)

		var cam_deg: float = float(specs.get("camber_deg", 0.0))
		var cm_lbl: Label = Label.new()
		cm_lbl.text = "Розвал коліс (Camber): %.1f°" % cam_deg
		cm_lbl.add_theme_font_size_override("font_size", 13)
		content_vbox.add_child(cm_lbl)
		var cm_sl: HSlider = HSlider.new()
		cm_sl.min_value = -10.0
		cm_sl.max_value = 2.0
		cm_sl.step = 0.5
		cm_sl.value = cam_deg
		UIHelpers.style_mobile_slider(cm_sl)
		cm_sl.value_changed.connect(_on_camber_changed.bind(cm_lbl))
		content_vbox.add_child(cm_sl)

		# 4. Навісні деталі по AABB
		_add_section_header("ОБВІС ТА ДРАГ-ДЕТАЛІ (AABB)")
		var sp_grid: GridContainer = GridContainer.new()
		sp_grid.columns = 3
		sp_grid.add_theme_constant_override("h_separation", 5)
		sp_grid.add_theme_constant_override("v_separation", 5)
		var cur_sp: int = int(specs.get("spoiler_style", 0))
		for sv: Variant in GameData.SPOILER_STYLES:
			var sd: Dictionary = sv as Dictionary
			var sid: int = int(sd["id"])
			var sb: Button = Button.new()
			sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb.custom_minimum_size = Vector2(0.0, 34.0)
			sb.add_theme_font_size_override("font_size", 12)
			sb.text = str(sd["name"])
			if cur_sp == sid:
				BeamNG.style_btn_active(sb, BeamNG.ORANGE, 4)
			else:
				BeamNG.style_btn(sb, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
			sb.pressed.connect(_on_set_styling_opt.bind("spoiler_style", sid))
			sp_grid.add_child(sb)
		content_vbox.add_child(sp_grid)

		var sc_info: Label = Label.new()
		var has_sc_hood: bool = bool(specs.get("hood_charger", false))
		sc_info.text = "Чарджер з капота: АКТИВНИЙ (встановлено Компресор)" if has_sc_hood else "Чарджер з капота: з'явиться автоматично з Компресором"
		sc_info.add_theme_font_size_override("font_size", 12)
		sc_info.add_theme_color_override("font_color", BeamNG.GREEN if has_sc_hood else BeamNG.TEXT_MUTED)
		content_vbox.add_child(sc_info)

		var toggles: Array[Dictionary] = [
			{"key": "hood_exit", "title": "Вихлоп у капот (Hood Exit)", "desc": "Вогонь та іскри з капота при 2-Step і перемиканнях"},
			{"key": "wheelie_bar_vis", "title": "Вілі-бар (рамка з роликами)", "desc": "Тримає ніс авто на старті 1000+ к.с."},
			{"key": "parachute_vis", "title": "Гальмівний парашут", "desc": "Розкривається за авто після фінішу на 260+ км/год"}
		]
		for tg: Dictionary in toggles:
			var tkey: String = str(tg["key"])
			var is_on: bool = bool(specs.get(tkey, false))
			var tbtn: Button = _make_card_button(str(tg["title"]), str(tg["desc"]), "УВІМК" if is_on else "ВИМК", "equipped" if is_on else "affordable", false)
			tbtn.pressed.connect(_on_toggle_styling_bool.bind(tkey))
			content_vbox.add_child(tbtn)

		var rst_s: Button = Button.new()
		rst_s.custom_minimum_size = Vector2(0.0, 40.0)
		rst_s.text = "Скинути стайлінг цього авто"
		BeamNG.style_btn(rst_s, BeamNG.BG_BTN, BeamNG.BORDER_BRIGHT, 5)
		rst_s.pressed.connect(_on_reset_styling)
		content_vbox.add_child(rst_s)

	elif active_tab == "cars":
		for c_var: Variant in GameData.CARS:
			var c: Dictionary = c_var as Dictionary
			var cid: String = str(c["id"])
			var price: int = 0 if GameManager.free_shop else int(c["price"])
			var owned: bool = GameManager.owned_cars.has(cid)
			var current: bool = (cid == GameManager.current_car_id)
			var can_buy: bool = GameManager.free_shop or GameManager.money >= price

			var dt_str: String = str(c.get("drivetrain", "RWD"))
			var title_s: String = "[Тир %d • %s] %s (%.1fL)" % [int(c["tier"]), dt_str, str(c["name"]), float(c.get("base_disp", 2.0))]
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

func _build_dev_panel() -> void:
	if dev_panel != null:
		return
	var ui_root: Control = get_node_or_null("UI/Root") as Control
	if ui_root == null:
		return
	dev_panel = PanelContainer.new()
	dev_panel.name = "DevCheatPanel"
	dev_panel.visible = false
	dev_panel.anchor_left = 0.5
	dev_panel.anchor_right = 0.5
	dev_panel.anchor_top = 0.5
	dev_panel.anchor_bottom = 0.5
	dev_panel.offset_left = -168.0
	dev_panel.offset_right = 168.0
	dev_panel.offset_top = -175.0
	dev_panel.offset_bottom = 175.0
	dev_panel.z_index = 40
	BeamNG.style_panel(dev_panel, Color(0.06, 0.07, 0.09, 0.96), BeamNG.ORANGE, 6)
	ui_root.add_child(dev_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	dev_panel.add_child(vb)

	var hdr: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr)
	var title: Label = Label.new()
	title.text = "DEV МЕНЮ (ТЕСТ)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", BeamNG.ORANGE)
	hdr.add_child(title)
	var xbtn: Button = Button.new()
	xbtn.text = "✕"
	xbtn.custom_minimum_size = Vector2(30.0, 26.0)
	BeamNG.style_btn(xbtn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
	xbtn.pressed.connect(_toggle_dev_panel)
	hdr.add_child(xbtn)

	var mrow: HBoxContainer = HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 6)
	vb.add_child(mrow)
	var b100k: Button = Button.new()
	b100k.text = "+$100,000"
	b100k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b100k.custom_minimum_size = Vector2(0.0, 34.0)
	BeamNG.style_btn(b100k, BeamNG.BG_BTN, BeamNG.ORANGE, 4)
	b100k.pressed.connect(_on_dev_money.bind(100000))
	mrow.add_child(b100k)
	var b1m: Button = Button.new()
	b1m.text = "+$1,000,000"
	b1m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1m.custom_minimum_size = Vector2(0.0, 34.0)
	BeamNG.style_btn(b1m, BeamNG.BG_BTN, BeamNG.ORANGE, 4)
	b1m.pressed.connect(_on_dev_money.bind(1000000))
	mrow.add_child(b1m)

	var bcars: Button = Button.new()
	bcars.text = "Відкрити всі авто"
	bcars.custom_minimum_size = Vector2(0.0, 34.0)
	BeamNG.style_btn(bcars, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
	bcars.pressed.connect(_on_dev_unlock_cars)
	vb.add_child(bcars)

	var bmods: Button = Button.new()
	bmods.text = "Відкрити всі модифікації"
	bmods.custom_minimum_size = Vector2(0.0, 34.0)
	BeamNG.style_btn(bmods, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
	bmods.pressed.connect(_on_dev_unlock_mods)
	vb.add_child(bmods)

	dev_free_btn = Button.new()
	dev_free_btn.custom_minimum_size = Vector2(0.0, 34.0)
	dev_free_btn.pressed.connect(_on_dev_toggle_free_shop)
	vb.add_child(dev_free_btn)

	var bmax: Button = Button.new()
	bmax.text = "Макс. тюнінг авто"
	bmax.custom_minimum_size = Vector2(0.0, 36.0)
	BeamNG.style_btn_cta(bmax, BeamNG.ORANGE, 4)
	bmax.pressed.connect(_on_dev_max_tune)
	vb.add_child(bmax)

	dev_status_lbl = Label.new()
	dev_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev_status_lbl.add_theme_font_size_override("font_size", 12)
	dev_status_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
	vb.add_child(dev_status_lbl)
	_refresh_dev_panel()

func _refresh_dev_panel() -> void:
	GameManager.simready_loaded_count = SimReadyLoader.loaded_count
	if dev_free_btn != null:
		dev_free_btn.text = "Безкоштовний магазин: " + ("УВІМК" if GameManager.free_shop else "ВИМК")
		BeamNG.style_btn(dev_free_btn, Color(0.12, 0.24, 0.14, 0.95) if GameManager.free_shop else BeamNG.BG_BTN, BeamNG.ORANGE if GameManager.free_shop else BeamNG.BORDER_SUBTLE, 4)
	if dev_status_lbl != null:
		dev_status_lbl.text = "SimReady: завантажено %d моделей" % GameManager.simready_loaded_count

func _toggle_dev_panel() -> void:
	SoundManager.play_ui_click()
	if dev_panel != null:
		dev_panel.visible = not dev_panel.visible
		if dev_panel.visible:
			_refresh_dev_panel()

func _on_dev_money(amount: int) -> void:
	SoundManager.play_ui_buy()
	GameManager.dev_add_money(amount)
	_refresh_all(false)
	_refresh_dev_panel()

func _on_dev_unlock_cars() -> void:
	SoundManager.play_ui_buy()
	GameManager.dev_unlock_all_cars()
	_refresh_all(false)
	_refresh_dev_panel()

func _on_dev_unlock_mods() -> void:
	SoundManager.play_ui_buy()
	GameManager.dev_unlock_all_mods_current()
	_refresh_all(false)
	_refresh_dev_panel()

func _on_dev_toggle_free_shop() -> void:
	SoundManager.play_ui_click()
	GameManager.free_shop = not GameManager.free_shop
	_refresh_all(false)
	_refresh_dev_panel()

func _on_dev_max_tune() -> void:
	SoundManager.play_ui_buy()
	GameManager.dev_max_tune_current()
	_refresh_all(true)
	_refresh_dev_panel()
