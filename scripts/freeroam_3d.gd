extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const BeamNG = preload("res://scripts/beamng_hud.gd")
const UIHelpers = preload("res://scripts/ui_helpers.gd")
const CarAssemblerScript = preload("res://scripts/car_assembler_3d.gd")

const MAP_HALF: float = 500.0
const GEAR_RATIOS: Array[float] = [3.10, 2.15, 1.56, 1.18, 0.92, 0.74]
const CAM_NAMES: Array[String] = ["Ззаду", "Далеко", "Капот"]

var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var map_root: Node3D = null
var cam: Camera3D = null
var car_body: CharacterBody3D = null
var car_pivot: Node3D = null
var car_mesh: CarAssembler3D = null
var smoke_l: CPUParticles3D = null
var smoke_r: CPUParticles3D = null

var ui_layer: CanvasLayer = null
var tacho: BeamNG.TachoWidget = null
var pedals: BeamNG.PedalsEngineWidget = null
var cam_btn: Button = null
var popup_bg: ColorRect = null
var popup_title: Label = null
var popup_list: VBoxContainer = null
var shift_up_btn: Button = null
var shift_dn_btn: Button = null
var touch_btns: Dictionary = {}
var touch_active: Dictionary = {}
var mouse_btns: Dictionary = {}

var hp: float = 120.0
var weight_kg: float = 1100.0
var base_grip: float = 1.0
var boost_max: float = 0.0
var redline: float = 6500.0
var car_cd: float = 0.34
var car_area: float = 2.05
var car_downforce: float = 0.18
var car_drivetrain: String = "RWD"
var wbar_col: CollisionShape3D = null

var rpm: float = 950.0
var boost: float = 0.0
var gear: int = 1
var steer_cur: float = 0.0
var nos_frac: float = 1.0
var slip_val: float = 0.0
var pitch_vis: float = 0.0
var roll_vis: float = 0.0
var prev_fwd: float = 0.0
var cam_mode: int = 0
var popup_kind: String = ""

func _ready() -> void:
	world_env = WorldEnvironment.new()
	add_child(world_env)
	sun_light = DirectionalLight3D.new()
	add_child(sun_light)
	map_root = Node3D.new()
	add_child(map_root)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 1400.0
	add_child(cam)

	_create_car_rig()
	_build_ui()
	_build_map(GameManager.selected_map_id)
	_load_car(GameManager.freeroam_car_id, GameManager.freeroam_max_tune)
	_reset_car()

func _create_car_rig() -> void:
	car_body = CharacterBody3D.new()
	car_body.floor_max_angle = deg_to_rad(42.0)
	car_body.floor_snap_length = 0.35
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.9, 1.2, 4.4)
	col.shape = box
	col.position = Vector3(0.0, 0.6, 0.0)
	car_body.add_child(col)
	wbar_col = CollisionShape3D.new()
	var wsh: BoxShape3D = BoxShape3D.new()
	wsh.size = Vector3(0.68, 0.24, 1.05)
	wbar_col.shape = wsh
	wbar_col.position = Vector3(0.0, 0.22, -2.65)
	wbar_col.disabled = true
	car_body.add_child(wbar_col)
	car_pivot = Node3D.new()
	car_body.add_child(car_pivot)
	car_mesh = CarAssemblerScript.new() as CarAssembler3D
	car_pivot.add_child(car_mesh)
	smoke_l = _make_smoke(Vector3(-0.78, 0.25, -1.45))
	smoke_r = _make_smoke(Vector3(0.78, 0.25, -1.45))
	car_pivot.add_child(smoke_l)
	car_pivot.add_child(smoke_r)
	add_child(car_body)

func _make_smoke(pos: Vector3) -> CPUParticles3D:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.position = pos
	p.amount = 24
	p.lifetime = 0.7
	p.emitting = false
	p.direction = Vector3(0.0, 0.4, -1.0)
	p.spread = 28.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0.0, 1.2, 0.0)
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.2
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	sm.radial_segments = 6
	sm.rings = 4
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.84, 0.86, 0.90, 0.42)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.mesh = sm
	return p

func _load_car(car_id: String, max_tune: bool) -> void:
	var cd: Dictionary = GameData.get_car_by_id(car_id)
	var base_hp: float = float(cd.get("base_hp", 120.0))
	hp = (base_hp * 2.4 + 420.0) if max_tune else base_hp
	weight_kg = float(cd.get("base_weight", 1150.0)) * (0.86 if max_tune else 1.0)
	base_grip = float(cd.get("base_grip", 1.0)) * (1.45 if max_tune else 1.0)
	boost_max = (2.4 if max_tune else (0.7 if base_hp >= 280.0 else 0.0))
	redline = float(cd.get("base_redline", 6500.0)) + (1200.0 if max_tune else 0.0)
	car_cd = float(cd.get("drag_cd", 0.34)) + (0.04 if max_tune else 0.0)
	car_area = float(cd.get("frontal_area", 2.05))
	car_downforce = 0.52 if max_tune else 0.16
	car_drivetrain = str(cd.get("drivetrain", "RWD"))
	if wbar_col != null:
		wbar_col.disabled = not max_tune
	nos_frac = 1.0
	var specs: Dictionary = {
		"car_model": str(cd["model"]),
		"paint_idx": 0,
		"paint_color": cd["default_paint"],
		"eng_scale": float(cd.get("eng_scale", 0.85)),
		"engine_model": str(cd.get("stock_eng", "")),
		"turbo_model": "res://models/parts/turbo_twin_kit.glb" if max_tune else "",
		"turbo_mount": "Mount_Turbo",
		"nos_model": "res://models/parts/nos_kit.glb" if max_tune else "",
		"gearbox_model": "",
		"drag_wheels": max_tune,
		"wheelie_bar": max_tune,
		"parachute": max_tune
	}
	car_mesh.build_car(specs)
	car_mesh.set_night_headlights(GameManager.selected_map_id == "night_highway", true)
	var eng_p: String = SoundManager.detect_engine_profile(specs)
	var b_t: String = "turbo" if boost_max > 0.05 else "none"
	SoundManager.start_vehicle_audio(eng_p, b_t)

func _exit_tree() -> void:
	SoundManager.fade_out_engine(0.25)

func _reset_car() -> void:
	car_body.position = Vector3(0.0, 0.2, 0.0)
	car_body.rotation = Vector3.ZERO
	car_body.velocity = Vector3.ZERO
	car_pivot.rotation = Vector3.ZERO
	rpm = 950.0
	boost = 0.0
	gear = 1
	steer_cur = 0.0
	prev_fwd = 0.0

func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, with_col: bool = false) -> void:
	var holder: Node3D = StaticBody3D.new() if with_col else Node3D.new()
	holder.position = pos
	holder.rotation_degrees = rot_deg
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	holder.add_child(mi)
	if with_col:
		var cs: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		holder.add_child(cs)
	parent.add_child(holder)

func _add_mm(parent: Node3D, sz: Vector3, mat: Material, xfs: Array[Transform3D]) -> void:
	if xfs.is_empty():
		return
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	bm.material = mat
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = xfs.size()
	for i: int in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 520.0
	mmi.visibility_range_end_margin = 35.0
	parent.add_child(mmi)

func _mat(col: Color, rough: float = 0.85, met: float = 0.0, emit: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

func _build_map(map_id: String) -> void:
	for c: Node in map_root.get_children():
		map_root.remove_child(c)
		c.queue_free()

	var cfgs: Dictionary = {
		"drag_strip": {
			"top": Color(0.16, 0.32, 0.62), "hor": Color(0.98, 0.64, 0.34), "fog": Color(0.94, 0.66, 0.38), "fd": 0.0009,
			"sun_c": Color(1.0, 0.74, 0.44), "sun_e": 1.40, "sun_r": Vector3(-16.0, 32.0, 0.0), "amb": 0.76,
			"road": Color(0.13, 0.135, 0.15), "rr": 0.76, "gnd": Color(0.18, 0.22, 0.12), "rw": 20.0
		},
		"night_highway": {
			"top": Color(0.008, 0.014, 0.038), "hor": Color(0.035, 0.055, 0.12), "fog": Color(0.04, 0.06, 0.13), "fd": 0.0014,
			"sun_c": Color(0.54, 0.70, 1.0), "sun_e": 0.28, "sun_r": Vector3(-40.0, 28.0, 0.0), "amb": 0.38,
			"road": Color(0.07, 0.075, 0.10), "rr": 0.22, "gnd": Color(0.025, 0.030, 0.048), "rw": 22.0
		},
		"airfield": {
			"top": Color(0.15, 0.44, 0.86), "hor": Color(0.74, 0.85, 0.96), "fog": Color(0.76, 0.85, 0.95), "fd": 0.0007,
			"sun_c": Color(1.0, 0.98, 0.94), "sun_e": 1.44, "sun_r": Vector3(-48.0, -30.0, 0.0), "amb": 0.82,
			"road": Color(0.46, 0.45, 0.43), "rr": 0.85, "gnd": Color(0.24, 0.28, 0.16), "rw": 28.0
		},
		"desert_road": {
			"top": Color(0.20, 0.50, 0.84), "hor": Color(0.95, 0.78, 0.52), "fog": Color(0.92, 0.74, 0.48), "fd": 0.0011,
			"sun_c": Color(1.0, 0.92, 0.74), "sun_e": 1.56, "sun_r": Vector3(-54.0, 24.0, 0.0), "amb": 0.90,
			"road": Color(0.22, 0.20, 0.185), "rr": 0.85, "gnd": Color(0.78, 0.61, 0.38), "rw": 18.0
		}
	}
	var cfg: Dictionary = cfgs.get(map_id, cfgs["drag_strip"]) as Dictionary

	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = cfg["top"] as Color
	sky_mat.sky_horizon_color = cfg["hor"] as Color
	sky_mat.ground_bottom_color = (cfg["gnd"] as Color).darkened(0.35)
	sky_mat.ground_horizon_color = cfg["hor"] as Color
	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(cfg["amb"])
	env.fog_enabled = true
	env.fog_light_color = cfg["fog"] as Color
	env.fog_density = float(cfg["fd"])
	sun_light.light_color = cfg["sun_c"] as Color
	sun_light.light_energy = float(cfg["sun_e"])
	sun_light.rotation_degrees = cfg["sun_r"] as Vector3
	GameManager.configure_cinematic_environment(env, sun_light, null, 1.12 if map_id == "night_highway" else 1.05)
	world_env.environment = env
	if car_mesh != null:
		car_mesh.set_night_headlights(map_id == "night_highway", true)

	var gnd_mat: StandardMaterial3D = _mat(cfg["gnd"] as Color, 0.96)
	var road_mat: StandardMaterial3D = _mat(cfg["road"] as Color, float(cfg["rr"]), 0.08 if map_id == "night_highway" else 0.0)
	var white_mat: StandardMaterial3D = _mat(Color(0.92, 0.92, 0.94), 0.7)
	var yellow_mat: StandardMaterial3D = _mat(Color(0.94, 0.76, 0.14), 0.7)
	var wall_mat: StandardMaterial3D = _mat(Color(0.45, 0.47, 0.52), 0.85)
	var ramp_mat: StandardMaterial3D = _mat(Color(0.28, 0.30, 0.34), 0.75)

	_add_box(map_root, Vector3(0.0, -0.5, 0.0), Vector3(1000.0, 1.0, 1000.0), gnd_mat, Vector3.ZERO, true)
	var rw: float = float(cfg["rw"])
	_add_box(map_root, Vector3(0.0, 0.01, 0.0), Vector3(rw, 0.02, 960.0), road_mat)
	_add_box(map_root, Vector3(0.0, 0.025, 0.0), Vector3(0.24, 0.01, 940.0), yellow_mat if map_id != "airfield" else white_mat)
	_add_box(map_root, Vector3(-rw * 0.45, 0.025, 0.0), Vector3(0.22, 0.01, 940.0), white_mat)
	_add_box(map_root, Vector3(rw * 0.45, 0.025, 0.0), Vector3(0.22, 0.01, 940.0), white_mat)

	var p_lim: float = MAP_HALF - 5.0
	_add_box(map_root, Vector3(0.0, 1.5, p_lim), Vector3(1000.0, 3.0, 2.0), wall_mat, Vector3.ZERO, true)
	_add_box(map_root, Vector3(0.0, 1.5, -p_lim), Vector3(1000.0, 3.0, 2.0), wall_mat, Vector3.ZERO, true)
	_add_box(map_root, Vector3(p_lim, 1.5, 0.0), Vector3(2.0, 3.0, 1000.0), wall_mat, Vector3.ZERO, true)
	_add_box(map_root, Vector3(-p_lim, 1.5, 0.0), Vector3(2.0, 3.0, 1000.0), wall_mat, Vector3.ZERO, true)

	if map_id == "drag_strip":
		_add_box(map_root, Vector3(85.0, 0.012, 120.0), Vector3(130.0, 0.02, 150.0), road_mat)
		_add_box(map_root, Vector3(0.0, 0.9, 130.0), Vector3(8.5, 0.5, 14.0), ramp_mat, Vector3(-11.0, 0.0, 0.0), true)
		_add_box(map_root, Vector3(85.0, 0.9, 160.0), Vector3(9.0, 0.5, 14.0), ramp_mat, Vector3(-11.0, 0.0, 0.0), true)
		var st_m: StandardMaterial3D = _mat(Color(0.30, 0.33, 0.38), 0.82)
		var rf_m: StandardMaterial3D = _mat(Color(0.76, 0.22, 0.14), 0.55)
		var sx: Array[Transform3D] = []
		var rx: Array[Transform3D] = []
		var z: float = -300.0
		while z <= 360.0:
			sx.append(Transform3D(Basis.IDENTITY, Vector3(-22.0, 2.2, z)))
			rx.append(Transform3D(Basis.IDENTITY, Vector3(-22.0, 5.1, z)))
			z += 60.0
		_add_mm(map_root, Vector3(8.0, 4.4, 34.0), st_m, sx)
		_add_mm(map_root, Vector3(8.6, 0.45, 35.0), rf_m, rx)
	elif map_id == "night_highway":
		var pm: StandardMaterial3D = _mat(Color(0.15, 0.17, 0.23), 0.5, 0.75)
		var lm: StandardMaterial3D = _mat(Color(1.0, 0.80, 0.42), 0.2, 0.0, Color(1.0, 0.72, 0.32), 4.0)
		var bm: StandardMaterial3D = _mat(Color(0.05, 0.06, 0.10), 0.85)
		var px: Array[Transform3D] = []
		var lx: Array[Transform3D] = []
		var bx: Array[Transform3D] = []
		var z: float = -420.0
		var bi: int = 0
		while z <= 420.0:
			for s: float in [-13.0, 13.0]:
				px.append(Transform3D(Basis.IDENTITY, Vector3(s, 4.6, z)))
				lx.append(Transform3D(Basis.IDENTITY, Vector3(s * 0.82, 9.0, z)))
			var hs: float = 1.0 + float((bi * 5) % 4) * 0.6
			var bs: Basis = Basis.IDENTITY.scaled(Vector3(1.0, hs, 1.0))
			bx.append(Transform3D(bs, Vector3(-42.0, 8.0 * hs, z)))
			bx.append(Transform3D(bs, Vector3(42.0, 8.0 * hs, z + 20.0)))
			z += 52.0
			bi += 1
		_add_mm(map_root, Vector3(0.26, 9.2, 0.26), pm, px)
		_add_mm(map_root, Vector3(3.4, 0.24, 0.55), lm, lx)
		_add_mm(map_root, Vector3(14.0, 16.0, 20.0), bm, bx)
	elif map_id == "airfield":
		var hm: StandardMaterial3D = _mat(Color(0.36, 0.38, 0.40), 0.78)
		var rm: StandardMaterial3D = _mat(Color(0.45, 0.24, 0.18), 0.72)
		var gm: StandardMaterial3D = _mat(Color(1.0, 0.74, 0.35), 0.2, 0.0, Color(1.0, 0.65, 0.25), 2.2)
		for hz: float in [-60.0, 40.0, 160.0]:
			_add_box(map_root, Vector3(-34.0, 5.0, hz), Vector3(20.0, 10.0, 30.0), hm, Vector3.ZERO, true)
			_add_box(map_root, Vector3(-34.0, 10.8, hz), Vector3(21.0, 1.8, 31.0), rm)
		_add_box(map_root, Vector3(32.0, 8.0, 60.0), Vector3(6.0, 16.0, 6.0), hm, Vector3.ZERO, true)
		_add_box(map_root, Vector3(32.0, 17.5, 60.0), Vector3(8.5, 3.0, 8.5), gm)
		_add_box(map_root, Vector3(0.0, 0.9, 140.0), Vector3(10.0, 0.5, 15.0), ramp_mat, Vector3(-10.0, 0.0, 0.0), true)
		_add_box(map_root, Vector3(0.0, 0.9, -140.0), Vector3(10.0, 0.5, 15.0), ramp_mat, Vector3(10.0, 0.0, 0.0), true)
		var mx: Array[Transform3D] = []
		var z: float = -420.0
		while z <= 420.0:
			mx.append(Transform3D(Basis.IDENTITY, Vector3(-15.5, 0.35, z)))
			mx.append(Transform3D(Basis.IDENTITY, Vector3(15.5, 0.35, z)))
			z += 56.0
		_add_mm(map_root, Vector3(0.45, 0.7, 0.45), gm, mx)
	else:
		var rkm: StandardMaterial3D = _mat(Color(0.56, 0.32, 0.19), 0.94)
		var rx: Array[Transform3D] = []
		var z: float = -420.0
		var ri: int = 0
		while z <= 420.0:
			var hs: float = 0.8 + float((ri * 3) % 4) * 0.65
			var bs: Basis = Basis.IDENTITY.scaled(Vector3(1.0, hs, 1.0))
			rx.append(Transform3D(bs, Vector3(-54.0 - float((ri * 13) % 35), 8.0 * hs, z)))
			rx.append(Transform3D(bs, Vector3(54.0 + float((ri * 17) % 35), 8.0 * hs, z + 24.0)))
			z += 60.0
			ri += 1
		_add_mm(map_root, Vector3(22.0, 16.0, 28.0), rkm, rx)

	SimReadyLoader.reset_counter()
	_build_simready_freeroam_props(map_id)
	GameManager.simready_loaded_count = SimReadyLoader.loaded_count

func _build_simready_freeroam_props(map_id: String) -> void:
	var sr: Node3D = Node3D.new()
	sr.name = "SimReadyFreeroamProps"
	map_root.add_child(sr)
	if map_id == "drag_strip":
		for zi: int in range(-2, 4):
			var z: float = float(zi) * 48.0
			SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", Vector3(-16.5, 0.0, z), Vector3(0.0, 90.0, 0.0), 0.95, "y", 130.0, false)
			SimReadyLoader.spawn_prop(sr, "prop_barrier_fence_a.glb", Vector3(16.5, 0.0, z + 12.0), Vector3(0.0, 90.0, 0.0), 1.15, "y", 130.0, false)
		SimReadyLoader.spawn_prop(sr, "garage_tire_rack_a.glb", Vector3(-20.0, 0.0, -10.0), Vector3(0.0, 90.0, 0.0), 1.85, "y", 220.0, false)
		SimReadyLoader.spawn_prop(sr, "garage_tool_chest.glb", Vector3(-20.5, 0.0, -4.0), Vector3(0.0, 90.0, 0.0), 1.48, "y", 160.0, false)
		SimReadyLoader.spawn_prop(sr, "garage_compressor.glb", Vector3(-20.5, 0.0, 2.0), Vector3(0.0, 90.0, 0.0), 1.25, "y", 150.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_trash_bin.glb", Vector3(18.5, 0.0, 0.0), Vector3.ZERO, 0.95, "y", 110.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_sign_warning.glb", Vector3(18.0, 0.0, 24.0), Vector3(0.0, -90.0, 0.0), 1.45, "y", 115.0, false)
		SimReadyLoader.spawn_prop(sr, "garage_floodlight.glb", Vector3(-19.0, 0.0, 16.0), Vector3(0.0, 75.0, 0.0), 2.15, "y", 180.0, false)
	elif map_id == "airfield":
		SimReadyLoader.spawn_prop(sr, "prop_forklift_orange.glb", Vector3(-22.0, 0.0, -25.0), Vector3(0.0, 45.0, 0.0), 2.25, "y", 300.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_forklift_blue.glb", Vector3(-22.0, 0.0, 75.0), Vector3(0.0, 115.0, 0.0), 2.25, "y", 300.0, false)
		for hz: float in [-45.0, 22.0, 140.0]:
			SimReadyLoader.spawn_prop(sr, "prop_pallet_stack.glb", Vector3(-21.0, 0.0, hz), Vector3(0.0, 10.0, 0.0), 1.35, "y", 190.0, false)
			SimReadyLoader.spawn_prop(sr, "prop_crate_plywood_b.glb", Vector3(-21.5, 0.0, hz + 5.0), Vector3(0.0, -12.0, 0.0), 1.30, "y", 220.0, false)
			SimReadyLoader.spawn_prop(sr, "prop_ibc_tank.glb", Vector3(22.0, 0.0, hz + 8.0), Vector3(0.0, 90.0, 0.0), 1.20, "y", 200.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_pallet_jack.glb", Vector3(-20.0, 0.0, 32.0), Vector3(0.0, 75.0, 0.0), 1.15, "y", 120.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_drum_blue.glb", Vector3(21.0, 0.0, 48.0), Vector3.ZERO, 0.92, "y", 110.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_drum_black.glb", Vector3(22.2, 0.0, 49.0), Vector3.ZERO, 0.92, "y", 110.0, false)
	elif map_id == "night_highway":
		for zi: int in range(-3, 4):
			var z: float = float(zi) * 65.0
			SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", Vector3(-16.5, 0.0, z), Vector3(0.0, 90.0, 0.0), 0.95, "y", 125.0, false)
			SimReadyLoader.spawn_prop(sr, "garage_floodlight.glb", Vector3(17.5, 0.0, z + 20.0), Vector3(0.0, -85.0, 0.0), 2.2, "y", 180.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_sign_warning.glb", Vector3(-17.5, 0.0, 30.0), Vector3(0.0, 90.0, 0.0), 1.5, "y", 115.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_waste_bin.glb", Vector3(17.0, 0.0, -12.0), Vector3.ZERO, 0.95, "y", 110.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_barrier_gate.glb", Vector3(-19.0, 0.0, -30.0), Vector3(0.0, 90.0, 0.0), 1.3, "y", 150.0, false)
	else:
		for zi: int in range(-2, 4):
			var z: float = float(zi) * 70.0
			SimReadyLoader.spawn_prop(sr, "prop_crate_plywood_a.glb", Vector3(-18.5, 0.0, z), Vector3(0.0, 18.0, 0.0), 1.0, "y", 150.0, false)
			SimReadyLoader.spawn_prop(sr, "prop_barrel_plastic.glb", Vector3(18.5, 0.0, z + 18.0), Vector3.ZERO, 0.92, "y", 115.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_ibc_tank.glb", Vector3(-20.0, 0.0, 22.0), Vector3(0.0, 15.0, 0.0), 1.2, "y", 200.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_handtruck.glb", Vector3(-19.0, 0.0, 25.0), Vector3(0.0, 65.0, 0.0), 1.25, "y", 110.0, false)
		SimReadyLoader.spawn_prop(sr, "prop_sign_warning.glb", Vector3(17.5, 0.0, -8.0), Vector3(0.0, -90.0, 0.0), 1.45, "y", 115.0, false)

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root)

	var top_p: PanelContainer = PanelContainer.new()
	top_p.anchor_left = 0.5
	top_p.anchor_right = 0.5
	top_p.offset_left = -280.0
	top_p.offset_right = 280.0
	top_p.offset_top = 10.0
	top_p.offset_bottom = 54.0
	BeamNG.style_panel(top_p, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	root.add_child(top_p)

	var top_h: HBoxContainer = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 6)
	top_p.add_child(top_h)

	var b_car: Button = _top_btn("АВТО")
	b_car.pressed.connect(_open_popup.bind("car"))
	top_h.add_child(b_car)
	var b_map: Button = _top_btn("КАРТА")
	b_map.pressed.connect(_open_popup.bind("map"))
	top_h.add_child(b_map)
	cam_btn = _top_btn("КАМЕРА: " + CAM_NAMES[0])
	cam_btn.pressed.connect(_cycle_cam)
	top_h.add_child(cam_btn)
	var b_rst: Button = _top_btn("СКИНУТИ")
	b_rst.pressed.connect(_reset_car)
	top_h.add_child(b_rst)
	var b_menu: Button = _top_btn("МЕНЮ")
	b_menu.pressed.connect(_go_menu)
	top_h.add_child(b_menu)

	tacho = BeamNG.TachoWidget.new()
	tacho.anchor_left = 0.5
	tacho.anchor_right = 0.5
	tacho.anchor_top = 1.0
	tacho.anchor_bottom = 1.0
	tacho.offset_left = -102.0
	tacho.offset_right = 102.0
	tacho.offset_top = -212.0
	tacho.offset_bottom = -8.0
	root.add_child(tacho)

	pedals = BeamNG.PedalsEngineWidget.new()
	pedals.offset_left = 14.0
	pedals.offset_top = 14.0
	pedals.offset_right = 182.0
	pedals.offset_bottom = 122.0
	root.add_child(pedals)

	_add_touch_btn(root, "left", "◄", 0.0, 1.0, Rect2(18, -118, 108, 96), BeamNG.ORANGE, 28)
	_add_touch_btn(root, "right", "►", 0.0, 1.0, Rect2(138, -118, 108, 96), BeamNG.ORANGE, 28)
	_add_touch_btn(root, "gas", "ГАЗ", 1.0, 1.0, Rect2(-118, -162, 100, 140), BeamNG.GREEN, 20)
	_add_touch_btn(root, "brake", "ГАЛЬМО\n/ R", 1.0, 1.0, Rect2(-228, -124, 98, 102), BeamNG.RED, 15)
	_add_touch_btn(root, "handbrake", "РУЧНИК", 1.0, 1.0, Rect2(-228, -192, 98, 58), BeamNG.ORANGE, 14)
	_add_touch_btn(root, "nos", "NOS", 1.0, 1.0, Rect2(-118, -230, 100, 58), BeamNG.BLUE, 17)

	shift_up_btn = _make_shift_btn(root, "+", Rect2(18, -190, 62, 58), 1)
	shift_dn_btn = _make_shift_btn(root, "-", Rect2(90, -190, 62, 58), -1)
	_sync_gearbox_ui()

	popup_bg = ColorRect.new()
	popup_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_bg.color = Color(0.02, 0.025, 0.035, 0.68)
	popup_bg.visible = false
	root.add_child(popup_bg)

	var pp: PanelContainer = PanelContainer.new()
	pp.anchor_left = 0.5
	pp.anchor_right = 0.5
	pp.anchor_top = 0.5
	pp.anchor_bottom = 0.5
	pp.offset_left = -250.0
	pp.offset_right = 250.0
	pp.offset_top = -220.0
	pp.offset_bottom = 220.0
	BeamNG.style_panel(pp, Color(0.07, 0.08, 0.10, 0.96), BeamNG.BORDER_BRIGHT, 5)
	popup_bg.add_child(pp)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pp.add_child(pv)

	var ph: HBoxContainer = HBoxContainer.new()
	popup_title = Label.new()
	popup_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_title.add_theme_font_size_override("font_size", 18)
	popup_title.add_theme_color_override("font_color", BeamNG.ORANGE)
	ph.add_child(popup_title)
	var xb: Button = Button.new()
	xb.text = "✕"
	xb.custom_minimum_size = Vector2(36.0, 32.0)
	BeamNG.style_btn(xb, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
	xb.pressed.connect(_close_popup)
	ph.add_child(xb)
	pv.add_child(ph)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(sc)
	popup_list = VBoxContainer.new()
	popup_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_list.add_theme_constant_override("separation", 6)
	sc.add_child(popup_list)
	UIHelpers.setup_mobile_scroll(sc)

func _top_btn(txt: String) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 32.0)
	b.add_theme_font_size_override("font_size", 13)
	BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
	return b

func _add_touch_btn(parent: Control, key: String, txt: String, ax: float, ay: float, r: Rect2, accent: Color, fs: int) -> void:
	var b: Button = Button.new()
	b.text = txt
	b.anchor_left = ax
	b.anchor_right = ax
	b.anchor_top = ay
	b.anchor_bottom = ay
	b.offset_left = r.position.x
	b.offset_top = r.position.y
	b.offset_right = r.position.x + r.size.x
	b.offset_bottom = r.position.y + r.size.y
	b.add_theme_font_size_override("font_size", fs)
	BeamNG.style_pedal(b, accent, Color(0.07, 0.08, 0.10, 0.72), 6)
	b.button_down.connect(_set_mouse_btn.bind(key, true))
	b.button_up.connect(_set_mouse_btn.bind(key, false))
	parent.add_child(b)
	touch_btns[key] = b

func _make_shift_btn(parent: Control, txt: String, r: Rect2, dir: int) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.anchor_left = 0.0
	b.anchor_right = 0.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = r.position.x
	b.offset_top = r.position.y
	b.offset_right = r.position.x + r.size.x
	b.offset_bottom = r.position.y + r.size.y
	b.add_theme_font_size_override("font_size", 22)
	BeamNG.style_pedal(b, BeamNG.ORANGE, Color(0.07, 0.08, 0.10, 0.76), 5)
	b.pressed.connect(_shift_gear.bind(dir))
	parent.add_child(b)
	return b

func _sync_gearbox_ui() -> void:
	var man: bool = GameManager.freeroam_gearbox == "manual"
	shift_up_btn.visible = man
	shift_dn_btn.visible = man

func _set_mouse_btn(key: String, down: bool) -> void:
	mouse_btns[key] = down

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			var hit: String = _hit_touch_btn(st.position)
			if not hit.is_empty():
				touch_active[st.index] = hit
		else:
			touch_active.erase(st.index)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		var hit: String = _hit_touch_btn(sd.position)
		if hit.is_empty():
			touch_active.erase(sd.index)
		else:
			touch_active[sd.index] = hit
	elif event is InputEventKey:
		var ek: InputEventKey = event as InputEventKey
		if ek.pressed and not ek.echo:
			if ek.keycode == KEY_R:
				_reset_car()
			elif ek.keycode == KEY_C:
				_cycle_cam()
			elif GameManager.freeroam_gearbox == "manual":
				if ek.keycode == KEY_E:
					_shift_gear(1)
				elif ek.keycode == KEY_Q:
					_shift_gear(-1)

func _hit_touch_btn(pos: Vector2) -> String:
	if popup_bg.visible:
		return ""
	for k_var: Variant in touch_btns.keys():
		var k: String = str(k_var)
		var b: Button = touch_btns[k] as Button
		if b != null and b.visible and b.get_global_rect().has_point(pos):
			return k
	return ""

func _is_act(key: String) -> bool:
	if bool(mouse_btns.get(key, false)):
		return true
	for v: Variant in touch_active.values():
		if str(v) == key:
			return true
	return false

func _shift_gear(delta_g: int) -> void:
	gear = clampi(gear + delta_g, 1, GEAR_RATIOS.size())

func _cycle_cam() -> void:
	cam_mode = (cam_mode + 1) % CAM_NAMES.size()
	cam_btn.text = "КАМЕРА: " + CAM_NAMES[cam_mode]

func _go_menu() -> void:
	SoundManager.fade_out_engine(0.3)
	get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")

func _open_popup(kind: String) -> void:
	popup_kind = kind
	popup_bg.visible = true
	touch_active.clear()
	mouse_btns.clear()
	SoundManager.fade_out_engine(0.35)
	_rebuild_popup()

func _close_popup() -> void:
	popup_kind = ""
	popup_bg.visible = false
	var cd: Dictionary = GameData.get_car_by_id(GameManager.freeroam_car_id)
	var eng_p: String = SoundManager.detect_engine_profile({"car_model": str(cd["model"])})
	var b_t: String = "single_turbo" if boost_max > 0.05 else "none"
	SoundManager.start_vehicle_audio(eng_p, b_t)

func _rebuild_popup() -> void:
	for c: Node in popup_list.get_children():
		popup_list.remove_child(c)
		c.queue_free()

	if popup_kind == "map":
		popup_title.text = "ВИБІР КАРТИ"
		for m_var: Variant in GameData.RACE_MAPS:
			var md: Dictionary = m_var as Dictionary
			var mid: String = str(md["id"])
			var sel: bool = GameManager.selected_map_id == mid
			var b: Button = Button.new()
			b.custom_minimum_size = Vector2(0.0, 50.0)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = ("%s  [ОБРАНО]" % str(md["name"])) if sel else str(md["name"])
			if sel:
				BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
			else:
				BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
			b.pressed.connect(_pick_map.bind(mid))
			popup_list.add_child(b)
	elif popup_kind == "car":
		popup_title.text = "ВИБІР АВТОМОБІЛЯ"
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		for is_max: bool in [false, true]:
			var tb: Button = Button.new()
			tb.text = "Макс. тюнінг" if is_max else "Сток"
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.custom_minimum_size = Vector2(0.0, 36.0)
			if GameManager.freeroam_max_tune == is_max:
				BeamNG.style_btn_active(tb, BeamNG.ORANGE, 5)
			else:
				BeamNG.style_btn(tb, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
			tb.pressed.connect(_pick_tune.bind(is_max))
			row.add_child(tb)
		popup_list.add_child(row)

		for c_var: Variant in GameData.CARS:
			var cd: Dictionary = c_var as Dictionary
			var cid: String = str(cd["id"])
			var sel: bool = GameManager.freeroam_car_id == cid
			var b: Button = Button.new()
			b.custom_minimum_size = Vector2(0.0, 48.0)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = "%s%s  (Тир %d • %s • %.0f к.с.)" % [str(cd["name"]), "  [ОБРАНО]" if sel else "", int(cd["tier"]), str(cd.get("drivetrain", "RWD")), float(cd.get("base_hp", 120.0))]
			if sel:
				BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
			else:
				BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
			b.pressed.connect(_pick_car.bind(cid))
			popup_list.add_child(b)

func _pick_map(mid: String) -> void:
	GameManager.set_selected_map(mid)
	_build_map(mid)
	_reset_car()
	_close_popup()

func _pick_car(cid: String) -> void:
	GameManager.set_freeroam_car(cid, GameManager.freeroam_max_tune)
	_load_car(cid, GameManager.freeroam_max_tune)
	_close_popup()

func _pick_tune(is_max: bool) -> void:
	GameManager.set_freeroam_car(GameManager.freeroam_car_id, is_max)
	_load_car(GameManager.freeroam_car_id, is_max)
	_rebuild_popup()

func _physics_process(delta: float) -> void:
	var gas: float = 1.0 if (_is_act("gas") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0
	var brk: float = 1.0 if (_is_act("brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0
	var hbrk: bool = _is_act("handbrake") or Input.is_key_pressed(KEY_SPACE)
	var nos_on: bool = (_is_act("nos") or Input.is_key_pressed(KEY_SHIFT)) and gas > 0.1 and nos_frac > 0.02
	var steer_in: float = (1.0 if (_is_act("left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0) - (1.0 if (_is_act("right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0)
	if popup_bg.visible:
		gas = 0.0
		brk = 0.0
		hbrk = false
		nos_on = false
		steer_in = 0.0

	var fwd: Vector3 = car_body.global_transform.basis.z.normalized()
	var right: Vector3 = car_body.global_transform.basis.x.normalized()
	var vel: Vector3 = car_body.velocity
	var v_fwd: float = vel.dot(fwd)
	var v_lat: float = vel.dot(right)
	var spd: float = absf(v_fwd)
	var on_floor: bool = car_body.is_on_floor()

	if nos_on:
		nos_frac = maxf(0.0, nos_frac - delta * 0.22)
	else:
		nos_frac = minf(1.0, nos_frac + delta * 0.06)

	var target_boost: float = boost_max * gas * clampf((rpm - 1800.0) / maxf(1000.0, redline - 1800.0), 0.15, 1.0)
	boost = lerpf(boost, target_boost, clampf(delta * (3.5 if gas > 0.1 else 6.0), 0.0, 1.0))

	var g_idx: int = clampi(gear - 1, 0, GEAR_RATIOS.size() - 1)
	var gr: float = GEAR_RATIOS[g_idx]
	var wheel_rpm: float = spd * gr * 31.0
	rpm = lerpf(rpm, clampf(maxf(950.0, wheel_rpm + gas * 420.0), 900.0, redline * 1.02), clampf(delta * 10.0, 0.0, 1.0))

	if GameManager.freeroam_gearbox != "manual":
		if rpm > redline * 0.91 and gear < GEAR_RATIOS.size() and v_fwd > 2.0:
			gear += 1
			car_mesh.trigger_backfire(0.12)
			SoundManager.play_shift(boost > 0.25)
			SoundManager.play_backfire()
		elif rpm < redline * 0.42 and gear > 1:
			gear -= 1
			SoundManager.play_shift(false)

	var steer_lim: float = 2.25 / (1.0 + pow(spd * 0.042, 1.65))
	steer_cur = lerpf(steer_cur, steer_in * steer_lim, clampf(delta * 9.0, 0.0, 1.0))

	var launch_slip: float = 0.0
	if on_floor:
		var power_scale: float = (hp * (1.0 + boost * 0.25) * (1.38 if nos_on else 1.0)) / maxf(650.0, weight_kg)
		var raw_accel: float = gas * power_scale * (11.5 + gr * 4.8)
		var dt_grip_m: float = 1.18 if car_drivetrain == "AWD" else (0.86 if car_drivetrain == "FWD" else 0.96)
		var df_ratio: float = clampf((0.5 * 1.225 * car_downforce * car_area * spd * spd) / maxf(5000.0, weight_kg * 9.81), 0.0, 0.45)
		var max_long_acc: float = base_grip * dt_grip_m * (1.0 + df_ratio * 0.7) * 18.0
		if raw_accel > max_long_acc:
			launch_slip = clampf((raw_accel - max_long_acc) / maxf(4.0, max_long_acc), 0.0, 1.0)
		var accel: float = minf(raw_accel, max_long_acc)
		if v_fwd > 0.8:
			accel -= brk * 28.0
		elif brk > 0.1:
			accel -= brk * 13.0
		if hbrk:
			v_fwd = lerpf(v_fwd, 0.0, clampf(delta * 3.8, 0.0, 1.0))
		v_fwd += accel * delta
		var aero_dec: float = (0.5 * 1.225 * car_cd * car_area * spd * spd) / maxf(600.0, weight_kg)
		var roll_dec: float = 0.16 * (1.0 if v_fwd >= 0.0 else -1.0) if spd > 0.2 else 0.0
		var drag_sign: float = 1.0 if v_fwd >= 0.0 else -1.0
		v_fwd -= (aero_dec * drag_sign + roll_dec) * delta
		v_fwd = clampf(v_fwd, -22.0, 108.0 + hp * 0.025)

		var turn_sign: float = -1.0 if v_fwd < -0.5 else 1.0
		var turn_fac: float = clampf(spd / 4.0, 0.0, 1.0)
		var drift_boost: float = 1.35 if hbrk else 1.0
		var fwd_under: float = (1.0 - 0.30 * gas * clampf(spd / 28.0, 0.0, 1.0)) if car_drivetrain == "FWD" else 1.0
		car_body.rotate_y(steer_cur * fwd_under * turn_fac * turn_sign * drift_boost * delta)

		var rwd_os: float = (gas * (0.18 + launch_slip * 0.35) * clampf(absf(steer_cur) * 1.2, 0.0, 1.0)) if car_drivetrain == "RWD" else 0.0
		var lat_grip: float = base_grip * (1.6 if hbrk else (6.8 * (1.0 - clampf(rwd_os, 0.0, 0.55)))) * (1.0 + df_ratio)
		v_lat = lerpf(v_lat, 0.0, clampf(lat_grip * delta, 0.0, 1.0))
		vel.y = -0.5
	else:
		vel.y -= 18.0 * delta

	var new_fwd: Vector3 = car_body.global_transform.basis.z.normalized()
	var new_right: Vector3 = car_body.global_transform.basis.x.normalized()
	car_body.velocity = new_fwd * v_fwd + new_right * v_lat + Vector3(0.0, vel.y, 0.0)
	car_body.move_and_slide()

	for ci: int in range(car_body.get_slide_collision_count()):
		var kc: KinematicCollision3D = car_body.get_slide_collision(ci)
		var wn: Vector3 = kc.get_normal()
		if absf(wn.y) < 0.35:
			var tang: Vector3 = Vector3(-wn.z, 0.0, wn.x).normalized()
			if tang.dot(new_fwd) < 0.0:
				tang = -tang
			var cur_y: float = car_body.rotation.y
			var tgt_y: float = atan2(tang.x, tang.z)
			var dy: float = wrapf(tgt_y - cur_y, -PI, PI)
			car_body.rotation.y = cur_y + clampf(dy, -2.6 * delta, 2.6 * delta)
			car_body.velocity = tang * (v_fwd * 0.92) + wn * 2.2 + Vector3(0.0, car_body.velocity.y, 0.0)
			break

	if car_body.position.y < -10.0:
		_reset_car()

	var fwd_acc: float = clampf((v_fwd - prev_fwd) / maxf(0.005, delta), -25.0, 25.0)
	prev_fwd = v_fwd
	pitch_vis = lerpf(pitch_vis, clampf(-fwd_acc * 0.0032, -0.065, 0.065), clampf(delta * 8.0, 0.0, 1.0))
	var lat_g: float = clampf((steer_cur * v_fwd * 0.16) - (v_lat * 0.06), -2.5, 2.5)
	roll_vis = lerpf(roll_vis, clampf(lat_g * 0.042, -0.10, 0.10), clampf(delta * 8.0, 0.0, 1.0))
	car_pivot.rotation = Vector3(pitch_vis, 0.0, roll_vis)

	slip_val = clampf((absf(v_lat) / 14.0) + launch_slip * 0.65 + (0.45 if (hbrk and spd > 4.0) else 0.0), 0.0, 1.0)
	var vis_steer: float = clampf(steer_cur * 0.24, -0.52, 0.52)
	car_mesh.spin_wheels(delta, v_fwd, slip_val, vis_steer)
	car_mesh.set_nos_flames(nos_on)
	var smoking: bool = on_floor and slip_val > 0.28 and spd > 2.5
	smoke_l.emitting = smoking
	smoke_r.emitting = smoking
	if popup_bg.visible:
		SoundManager.update_vehicle_audio(950.0, redline, 0.0, 0.0, false, 0.0)
	else:
		SoundManager.update_vehicle_audio(rpm, redline, gas, boost / maxf(0.1, boost_max), nos_on, slip_val if on_floor else 0.0)

	_update_cam(delta, new_fwd)
	_update_hud(spd, v_fwd, gas, brk, hbrk, nos_on, delta)

func _update_cam(delta: float, fwd: Vector3) -> void:
	var p: Vector3 = car_body.global_position
	var dst: Vector3 = p - fwd * 6.4 + Vector3(0.0, 2.4, 0.0)
	var look: Vector3 = p + fwd * 4.0 + Vector3(0.0, 1.0, 0.0)
	if cam_mode == 1:
		dst = p - fwd * 10.5 + Vector3(0.0, 4.0, 0.0)
		look = p + fwd * 6.0 + Vector3(0.0, 1.1, 0.0)
	elif cam_mode == 2:
		dst = p + fwd * 0.8 + Vector3(0.0, 1.38, 0.0)
		look = p + fwd * 25.0 + Vector3(0.0, 1.15, 0.0)
	var k: float = clampf(delta * (18.0 if cam_mode == 2 else 7.5), 0.0, 1.0)
	cam.global_position = cam.global_position.lerp(dst, k)
	cam.look_at(look, Vector3.UP)

func _update_hud(spd: float, v_fwd: float, gas: float, brk: float, hbrk: bool, nos_on: bool, delta: float) -> void:
	var g_txt: String = "R" if v_fwd < -0.5 else ("%d" % gear)
	tacho.set_data(rpm, redline, int(spd * 3.6), g_txt, boost, maxf(0.1, boost_max), nos_frac, nos_on, false)
	pedals.set_data(gas, 1.0 if hbrk else brk, slip_val, 0.0, 0.0, delta)
