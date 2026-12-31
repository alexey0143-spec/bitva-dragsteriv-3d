extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const BeamNG = preload("res://scripts/beamng_hud.gd")
const UIHelpers = preload("res://scripts/ui_helpers.gd")
const CarAssemblerScript = preload("res://scripts/car_assembler_3d.gd")

const GEAR_RATIOS: Array[float] = [3.10, 2.15, 1.56, 1.18, 0.92, 0.74]
const CAM_NAMES: Array[String] = ["Ззаду", "Далеко", "Капот"]
const BOT_NAMES: Array[String] = ["АПЕКС", "ШТОРМ", "ТУРБО"]

const CIRCUIT_TRACKS: Array = [
	{
		"id": "circuit_ring",
		"name": "Кільцевий трек",
		"desc": "2 кола • швидкі зв'язки та шпилька",
		"is_loop": true,
		"laps": 2,
		"road_w": 16.0,
		"theme": "day",
		"reward_mult": 1.0,
		"points": [
			Vector2(0.0, 0.0), Vector2(0.0, 130.0), Vector2(35.0, 225.0),
			Vector2(125.0, 265.0), Vector2(215.0, 220.0), Vector2(235.0, 120.0),
			Vector2(165.0, 55.0), Vector2(215.0, -35.0), Vector2(205.0, -140.0),
			Vector2(115.0, -185.0), Vector2(25.0, -135.0), Vector2(0.0, -65.0)
		]
	},
	{
		"id": "night_sprint",
		"name": "Нічний спринт",
		"desc": "Спринт А→Б • нічне шосе та шикани",
		"is_loop": false,
		"laps": 1,
		"road_w": 15.0,
		"theme": "night",
		"reward_mult": 1.15,
		"points": [
			Vector2(0.0, 0.0), Vector2(0.0, 140.0), Vector2(45.0, 250.0),
			Vector2(130.0, 320.0), Vector2(95.0, 440.0), Vector2(15.0, 530.0),
			Vector2(-65.0, 630.0), Vector2(-30.0, 755.0), Vector2(75.0, 845.0),
			Vector2(180.0, 915.0), Vector2(245.0, 1030.0), Vector2(210.0, 1170.0),
			Vector2(135.0, 1280.0)
		]
	},
	{
		"id": "desert_circuit",
		"name": "Пустельне кільце",
		"desc": "2 кола • швидкісна пустеля",
		"is_loop": true,
		"laps": 2,
		"road_w": 17.5,
		"theme": "desert",
		"reward_mult": 1.10,
		"points": [
			Vector2(0.0, 0.0), Vector2(0.0, 160.0), Vector2(-70.0, 275.0),
			Vector2(-190.0, 305.0), Vector2(-280.0, 210.0), Vector2(-260.0, 80.0),
			Vector2(-165.0, -10.0), Vector2(-225.0, -125.0), Vector2(-150.0, -215.0),
			Vector2(-35.0, -175.0), Vector2(0.0, -85.0)
		]
	},
	{
		"id": "touge_pass",
		"name": "Гірський серпантин (Тоге)",
		"desc": "Спринт • нічні шпильки, вирішує зачіп і притиск",
		"is_loop": false,
		"laps": 1,
		"road_w": 13.5,
		"theme": "touge",
		"reward_mult": 1.35,
		"points": [
			Vector2(0.0, 0.0), Vector2(0.0, 115.0), Vector2(95.0, 185.0),
			Vector2(165.0, 140.0), Vector2(120.0, 265.0), Vector2(10.0, 325.0),
			Vector2(-95.0, 365.0), Vector2(-120.0, 465.0), Vector2(15.0, 520.0),
			Vector2(130.0, 565.0), Vector2(155.0, 675.0), Vector2(30.0, 745.0),
			Vector2(-85.0, 825.0), Vector2(-55.0, 945.0), Vector2(65.0, 1020.0),
			Vector2(145.0, 1135.0)
		]
	},
	{
		"id": "port_docks",
		"name": "Портові доки",
		"desc": "2 кола • 90° повороти серед контейнерів і кранів",
		"is_loop": true,
		"laps": 2,
		"road_w": 15.0,
		"theme": "docks",
		"reward_mult": 1.25,
		"points": [
			Vector2(0.0, 0.0), Vector2(0.0, 120.0), Vector2(10.0, 195.0),
			Vector2(95.0, 205.0), Vector2(185.0, 200.0), Vector2(195.0, 115.0),
			Vector2(115.0, 105.0), Vector2(105.0, 15.0), Vector2(195.0, 5.0),
			Vector2(205.0, -95.0), Vector2(120.0, -110.0), Vector2(15.0, -105.0),
			Vector2(0.0, -55.0)
		]
	},
	{
		"id": "night_autobahn",
		"name": "Швидкісний автобан",
		"desc": "Спринт • широка нічна траса, максималка та сліпстрім",
		"is_loop": false,
		"laps": 1,
		"road_w": 19.5,
		"theme": "autobahn",
		"reward_mult": 1.30,
		"points": [
			Vector2(0.0, 0.0), Vector2(0.0, 230.0), Vector2(35.0, 470.0),
			Vector2(125.0, 700.0), Vector2(185.0, 950.0), Vector2(155.0, 1210.0),
			Vector2(55.0, 1460.0), Vector2(-65.0, 1710.0), Vector2(-115.0, 1970.0),
			Vector2(-45.0, 2230.0), Vector2(65.0, 2480.0)
		]
	},
	{
		"id": "sunset_canyon",
		"name": "Пустельний каньйон",
		"desc": "2 кола • захід сонця, стіни каньйону та S-зв'язки",
		"is_loop": true,
		"laps": 2,
		"road_w": 16.5,
		"theme": "canyon",
		"reward_mult": 1.40,
		"points": [
			Vector2(0.0, 0.0), Vector2(0.0, 145.0), Vector2(75.0, 255.0),
			Vector2(185.0, 315.0), Vector2(285.0, 240.0), Vector2(230.0, 130.0),
			Vector2(305.0, 20.0), Vector2(265.0, -110.0), Vector2(150.0, -175.0),
			Vector2(65.0, -115.0), Vector2(0.0, -65.0)
		]
	}
]

var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var track_root: Node3D = null
var cam: Camera3D = null

var car_body: CharacterBody3D = null
var car_pivot: Node3D = null
var car_mesh: CarAssembler3D = null
var smoke_l: CPUParticles3D = null
var smoke_r: CPUParticles3D = null

var track_cfg: Dictionary = {}
var spline_pts: Array[Vector3] = []
var spline_dirs: Array[Vector3] = []
var spline_curv: Array[float] = []
var checkpoint_indices: Array[int] = []
var checkpoint_meshes: Array[MeshInstance3D] = []
var road_w: float = 16.0
var is_loop: bool = true
var total_laps: int = 2

var bots: Array[Dictionary] = []

var p_specs: Dictionary = {}
var p_hp: float = 150.0
var p_weight: float = 1150.0
var p_grip: float = 1.0
var p_boost_max: float = 0.0
var p_redline: float = 6500.0
var p_cd: float = 0.34
var p_area: float = 2.05
var p_downforce: float = 0.16
var p_drivetrain: String = "RWD"
var p_nos_hp: float = 0.0
var p_nos_max_t: float = 3.0
var p_nos_left: float = 0.0
var wbar_col: CollisionShape3D = null

var rpm: float = 950.0
var boost: float = 0.0
var gear: int = 1
var steer_cur: float = 0.0
var slip_val: float = 0.0
var pitch_vis: float = 0.0
var roll_vis: float = 0.0
var prev_fwd: float = 0.0
var cam_mode: int = 0

var p_seg: int = 0
var p_lap: int = 1
var p_progress: float = 0.0
var p_next_cp: int = 0
var p_slipstream: bool = false
var p_finished: bool = false
var p_finish_time: float = 0.0
var p_finish_place: int = 1

var countdown_t: float = 3.4
var race_started: bool = false
var race_time: float = 0.0
var finished_count: int = 0

var ui_layer: CanvasLayer = null
var tacho: BeamNG.TachoWidget = null
var minimap: MinimapWidget = null
var wind_overlay: WindOverlay = null
var pos_lbl: Label = null
var lap_lbl: Label = null
var time_lbl: Label = null
var arrow_lbl: Label = null
var slip_lbl: Label = null
var count_lbl: Label = null
var cam_btn: Button = null
var shift_up_btn: Button = null
var shift_dn_btn: Button = null
var popup_bg: ColorRect = null
var popup_title: Label = null
var popup_list: VBoxContainer = null
var finish_panel: PanelContainer = null
var finish_title: Label = null
var finish_info: Label = null
var touch_btns: Dictionary = {}
var touch_active: Dictionary = {}
var mouse_btns: Dictionary = {}

func _ready() -> void:
	world_env = WorldEnvironment.new()
	add_child(world_env)
	sun_light = DirectionalLight3D.new()
	add_child(sun_light)
	track_root = Node3D.new()
	add_child(track_root)
	cam = Camera3D.new()
	cam.fov = 66.0
	cam.far = 950.0
	add_child(cam)
	cam.current = true

	_setup_player_body()
	_build_ui()
	_start_track(GameManager.selected_circuit_track)

func _get_track_cfg(tid: String) -> Dictionary:
	for tv: Variant in CIRCUIT_TRACKS:
		if tv is Dictionary and str((tv as Dictionary)["id"]) == tid:
			return tv as Dictionary
	return CIRCUIT_TRACKS[0] as Dictionary

func _setup_player_body() -> void:
	car_body = CharacterBody3D.new()
	car_body.collision_layer = 2
	car_body.collision_mask = 1
	car_body.floor_max_angle = deg_to_rad(45.0)
	add_child(car_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(1.85, 1.15, 4.2)
	col.shape = sh
	col.position = Vector3(0.0, 0.62, 0.0)
	car_body.add_child(col)

	wbar_col = CollisionShape3D.new()
	var wsh: BoxShape3D = BoxShape3D.new()
	wsh.size = Vector3(0.68, 0.24, 1.05)
	wbar_col.shape = wsh
	wbar_col.position = Vector3(0.0, 0.22, -2.55)
	wbar_col.disabled = true
	car_body.add_child(wbar_col)

	car_pivot = Node3D.new()
	car_body.add_child(car_pivot)

	car_mesh = CarAssemblerScript.new()
	car_pivot.add_child(car_mesh)

	smoke_l = _make_smoke(Vector3(-0.78, 0.22, -1.35))
	smoke_r = _make_smoke(Vector3(0.78, 0.22, -1.35))
	car_pivot.add_child(smoke_l)
	car_pivot.add_child(smoke_r)

func _make_smoke(pos: Vector3) -> CPUParticles3D:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.amount = GameManager.get_particle_amount(14)
	p.lifetime = 0.50
	p.local_coords = false
	p.direction = Vector3(0.0, 0.6, -1.0)
	p.spread = 28.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0.0, 1.2, 0.0)
	p.scale_amount_min = 0.30
	p.scale_amount_max = 0.85
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	sm.radial_segments = 6
	sm.rings = 4
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.84, 0.86, 0.90, 0.40)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.mesh = sm
	return p

func _load_player_specs() -> void:
	p_specs = GameManager.compile_specs()
	p_hp = float(p_specs.get("hp", 150.0))
	p_weight = float(p_specs.get("weight", 1150.0))
	p_grip = float(p_specs.get("grip", 1.0))
	p_boost_max = float(p_specs.get("boost_max", 0.0))
	p_redline = float(p_specs.get("redline", 6500.0))
	p_cd = float(p_specs.get("drag_cd", 0.34))
	p_area = float(p_specs.get("frontal_area", 2.05))
	p_downforce = float(p_specs.get("downforce_coeff", 0.16))
	p_drivetrain = str(p_specs.get("drivetrain", "RWD"))
	p_nos_hp = float(p_specs.get("nos_hp", 0.0))
	p_nos_max_t = maxf(0.0, float(p_specs.get("nos_time", 0.0)))
	p_nos_left = p_nos_max_t
	if wbar_col != null:
		wbar_col.disabled = not bool(p_specs.get("wheelie_bar", false))
	car_mesh.build_car(p_specs)
	var th: String = str(track_cfg.get("theme", "day"))
	car_mesh.set_night_headlights(th == "night" or th == "touge" or th == "autobahn", true)
	SoundManager.start_vehicle_audio(SoundManager.detect_engine_profile(p_specs), SoundManager.detect_boost_type(p_specs))

func _exit_tree() -> void:
	SoundManager.fade_out_engine(0.25)

func _start_track(tid: String) -> void:
	GameManager.selected_circuit_track = tid
	track_cfg = _get_track_cfg(tid)
	road_w = float(track_cfg["road_w"])
	is_loop = bool(track_cfg["is_loop"])
	total_laps = int(track_cfg["laps"])
	_build_track_geometry()
	_load_player_specs()
	_spawn_bots()
	_reset_race_state()
	if minimap != null:
		minimap.set_track(spline_pts, is_loop)

func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

func _build_spline() -> void:
	spline_pts.clear()
	spline_dirs.clear()
	spline_curv.clear()
	var ctrl: Array = track_cfg["points"] as Array
	var n: int = ctrl.size()
	var sub: int = 12
	var segs: int = n if is_loop else (n - 1)
	for i: int in range(segs):
		var i0: int = (i - 1 + n) % n if is_loop else clampi(i - 1, 0, n - 1)
		var i1: int = i
		var i2: int = (i + 1) % n if is_loop else clampi(i + 1, 0, n - 1)
		var i3: int = (i + 2) % n if is_loop else clampi(i + 2, 0, n - 1)
		var p0: Vector2 = ctrl[i0] as Vector2
		var p1: Vector2 = ctrl[i1] as Vector2
		var p2: Vector2 = ctrl[i2] as Vector2
		var p3: Vector2 = ctrl[i3] as Vector2
		for s: int in range(sub):
			var t: float = float(s) / float(sub)
			var pt2: Vector2 = _catmull(p0, p1, p2, p3, t)
			spline_pts.append(Vector3(pt2.x, 0.0, pt2.y))
	if not is_loop:
		var last2: Vector2 = ctrl[n - 1] as Vector2
		spline_pts.append(Vector3(last2.x, 0.0, last2.y))

	var m: int = spline_pts.size()
	for i: int in range(m):
		var nxt: int = (i + 1) % m if is_loop else clampi(i + 1, 0, m - 1)
		var prv: int = (i - 1 + m) % m if is_loop else clampi(i - 1, 0, m - 1)
		var d: Vector3 = spline_pts[nxt] - spline_pts[prv]
		d.y = 0.0
		if d.length_squared() < 0.0001:
			d = Vector3(0.0, 0.0, 1.0)
		spline_dirs.append(d.normalized())

	for i: int in range(m):
		var a: int = (i - 2 + m) % m if is_loop else clampi(i - 2, 0, m - 1)
		var b: int = (i + 2) % m if is_loop else clampi(i + 2, 0, m - 1)
		var dot_v: float = clampf(spline_dirs[a].dot(spline_dirs[b]), -1.0, 1.0)
		spline_curv.append(acos(dot_v))

func _make_road_tex(theme: String) -> ImageTexture:
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGB8)
	var is_dark: bool = (theme == "night" or theme == "touge" or theme == "autobahn")
	var base: Color = Color(0.10, 0.11, 0.13) if is_dark else (Color(0.24, 0.21, 0.19) if (theme == "desert" or theme == "canyon") else (Color(0.21, 0.22, 0.24) if theme == "docks" else Color(0.17, 0.18, 0.20)))
	for y: int in range(64):
		for x: int in range(64):
			var n: float = float((x * 37 + y * 91) % 19) / 19.0 * 0.035 - 0.017
			var c: Color = Color(clampf(base.r + n, 0.0, 1.0), clampf(base.g + n, 0.0, 1.0), clampf(base.b + n, 0.0, 1.0))
			if x <= 2 or x >= 61:
				c = Color(0.92, 0.92, 0.94)
			elif theme == "autobahn" and (absf(float(x) - 21.0) < 1.1 or absf(float(x) - 42.0) < 1.1) and (y % 16) < 8:
				c = Color(0.90, 0.92, 0.96)
			elif absf(float(x) - 31.5) < 1.2 and (y % 16) < 9:
				c = Color(0.95, 0.78, 0.18) if (theme != "day" and theme != "autobahn") else Color(0.86, 0.88, 0.90)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _build_track_geometry() -> void:
	for c: Node in track_root.get_children():
		track_root.remove_child(c)
		c.queue_free()
	checkpoint_indices.clear()
	checkpoint_meshes.clear()

	_build_spline()
	var theme: String = str(track_cfg.get("theme", "day"))
	_apply_environment(theme)

	# Dynamic ground bounds so long sprints like Autobahn never leave the floor
	var mn_x: float = 1e9
	var mx_x: float = -1e9
	var mn_z: float = 1e9
	var mx_z: float = -1e9
	for sp: Vector3 in spline_pts:
		mn_x = minf(mn_x, sp.x)
		mx_x = maxf(mx_x, sp.x)
		mn_z = minf(mn_z, sp.z)
		mx_z = maxf(mx_z, sp.z)
	var gw: float = maxf(1800.0, (mx_x - mn_x) + 1200.0)
	var gl: float = maxf(2200.0, (mx_z - mn_z) + 1200.0)
	var g_body: StaticBody3D = StaticBody3D.new()
	g_body.position = Vector3((mn_x + mx_x) * 0.5, -0.52, (mn_z + mx_z) * 0.5)
	var g_col: CollisionShape3D = CollisionShape3D.new()
	var g_sh: BoxShape3D = BoxShape3D.new()
	g_sh.size = Vector3(gw, 1.0, gl)
	g_col.shape = g_sh
	g_body.add_child(g_col)
	var g_mi: MeshInstance3D = MeshInstance3D.new()
	var g_bm: BoxMesh = BoxMesh.new()
	g_bm.size = Vector3(gw, 1.0, gl)
	var g_mat: StandardMaterial3D = StandardMaterial3D.new()
	if theme == "night" or theme == "touge" or theme == "autobahn":
		g_mat.albedo_color = Color(0.035, 0.045, 0.07)
	elif theme == "desert":
		g_mat.albedo_color = Color(0.74, 0.58, 0.36)
	elif theme == "canyon":
		g_mat.albedo_color = Color(0.62, 0.32, 0.18)
	elif theme == "docks":
		g_mat.albedo_color = Color(0.24, 0.26, 0.28)
	else:
		g_mat.albedo_color = Color(0.15, 0.24, 0.13)
	g_mat.roughness = 0.96
	g_mi.mesh = g_bm
	g_mi.material_override = g_mat
	g_body.add_child(g_mi)
	track_root.add_child(g_body)

	# Road, curbs, and guardrail meshes via SurfaceTool
	var st_road: SurfaceTool = SurfaceTool.new()
	st_road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_curb: SurfaceTool = SurfaceTool.new()
	st_curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_rail: SurfaceTool = SurfaceTool.new()
	st_rail.begin(Mesh.PRIMITIVE_TRIANGLES)

	var m: int = spline_pts.size()
	var seg_count: int = m if is_loop else (m - 1)
	var hw: float = road_w * 0.5
	var curb_w: float = 1.15
	var rail_off: float = hw + curb_w + 1.15
	var rail_h: float = 1.05
	var v_accum: float = 0.0

	var wall_body: StaticBody3D = StaticBody3D.new()
	track_root.add_child(wall_body)

	var yel_curb: bool = (theme == "desert" or theme == "touge" or theme == "canyon")
	var curb_a: Color = Color(0.95, 0.72, 0.10) if yel_curb else Color(0.88, 0.12, 0.12)
	var curb_b: Color = Color(0.12, 0.12, 0.14) if yel_curb else Color(0.95, 0.95, 0.96)
	var prop_xf_a: Array[Transform3D] = []
	var prop_xf_b: Array[Transform3D] = []
	var prop_xf_c: Array[Transform3D] = []

	for i: int in range(seg_count):
		var j: int = (i + 1) % m if is_loop else (i + 1)
		var p0: Vector3 = spline_pts[i]
		var p1: Vector3 = spline_pts[j]
		var d0: Vector3 = spline_dirs[i]
		var d1: Vector3 = spline_dirs[j]
		var r0: Vector3 = Vector3(d0.z, 0.0, -d0.x).normalized()
		var r1: Vector3 = Vector3(d1.z, 0.0, -d1.x).normalized()
		var seg_len: float = p0.distance_to(p1)
		var v0: float = v_accum * 0.12
		var v1: float = (v_accum + seg_len) * 0.12
		v_accum += seg_len

		# Road quad
		var rl0: Vector3 = p0 - r0 * hw + Vector3(0.0, 0.02, 0.0)
		var rr0: Vector3 = p0 + r0 * hw + Vector3(0.0, 0.02, 0.0)
		var rl1: Vector3 = p1 - r1 * hw + Vector3(0.0, 0.02, 0.0)
		var rr1: Vector3 = p1 + r1 * hw + Vector3(0.0, 0.02, 0.0)
		_add_quad_uv(st_road, rl0, rr0, rr1, rl1, v0, v1)

		# Curbs (both sides, alternating colors)
		var ccol: Color = curb_a if (i % 2 == 0) else curb_b
		var cl_in0: Vector3 = p0 - r0 * hw + Vector3(0.0, 0.04, 0.0)
		var cl_out0: Vector3 = p0 - r0 * (hw + curb_w) + Vector3(0.0, 0.09, 0.0)
		var cl_in1: Vector3 = p1 - r1 * hw + Vector3(0.0, 0.04, 0.0)
		var cl_out1: Vector3 = p1 - r1 * (hw + curb_w) + Vector3(0.0, 0.09, 0.0)
		_add_quad_col(st_curb, cl_out0, cl_in0, cl_in1, cl_out1, ccol)

		var cr_in0: Vector3 = p0 + r0 * hw + Vector3(0.0, 0.04, 0.0)
		var cr_out0: Vector3 = p0 + r0 * (hw + curb_w) + Vector3(0.0, 0.09, 0.0)
		var cr_in1: Vector3 = p1 + r1 * hw + Vector3(0.0, 0.04, 0.0)
		var cr_out1: Vector3 = p1 + r1 * (hw + curb_w) + Vector3(0.0, 0.09, 0.0)
		_add_quad_col(st_curb, cr_in0, cr_out0, cr_out1, cr_in1, ccol)

		# Guardrails (visible ribbons + colliders)
		for side: float in [-1.0, 1.0]:
			var gb0: Vector3 = p0 + r0 * (side * rail_off)
			var gb1: Vector3 = p1 + r1 * (side * rail_off)
			var gt0: Vector3 = gb0 + Vector3(0.0, rail_h, 0.0)
			var gt1: Vector3 = gb1 + Vector3(0.0, rail_h, 0.0)
			var rcol: Color = Color(0.68, 0.72, 0.78) if (i % 3 != 0) else BeamNG.ORANGE
			if side > 0.0:
				_add_quad_col(st_rail, gb0, gt0, gt1, gb1, rcol)
				_add_quad_col(st_rail, gb1, gt1, gt0, gb0, rcol)
			else:
				_add_quad_col(st_rail, gb1, gt1, gt0, gb0, rcol)
				_add_quad_col(st_rail, gb0, gt0, gt1, gb1, rcol)

			var r_mid: Vector3 = (r0 + r1).normalized()
			var mid: Vector3 = (gb0 + gb1) * 0.5 + r_mid * (side * 0.65) + Vector3(0.0, 1.3, 0.0)
			var wdir: Vector3 = (gb1 - gb0)
			var wlen: float = maxf(0.5, wdir.length())
			var wyaw: float = atan2(wdir.x, wdir.z)
			var cs: CollisionShape3D = CollisionShape3D.new()
			var bs: BoxShape3D = BoxShape3D.new()
			bs.size = Vector3(1.8, 2.8, wlen + 0.8)
			cs.shape = bs
			cs.transform = Transform3D(Basis(Vector3.UP, wyaw), mid)
			wall_body.add_child(cs)

		# Trackside props via MultiMesh
		if i % 6 == 0:
			var yaw_p: float = atan2(d0.x, d0.z)
			var bas_p: Basis = Basis(Vector3.UP, yaw_p)
			if theme == "night" or theme == "touge":
				prop_xf_a.append(Transform3D(bas_p, p0 - r0 * (rail_off + 1.2) + Vector3(0.0, 4.2, 0.0)))
				prop_xf_a.append(Transform3D(bas_p, p0 + r0 * (rail_off + 1.2) + Vector3(0.0, 4.2, 0.0)))
				prop_xf_b.append(Transform3D(bas_p, p0 - r0 * (rail_off - 0.5) + Vector3(0.0, 8.3, 0.0)))
				prop_xf_b.append(Transform3D(bas_p, p0 + r0 * (rail_off - 0.5) + Vector3(0.0, 8.3, 0.0)))
				if theme == "touge":
					var ch: float = 1.1 + float(i % 4) * 0.45
					prop_xf_c.append(Transform3D(bas_p.scaled(Vector3(1.0, ch, 1.0)), p0 - r0 * (rail_off + 14.0) + Vector3(0.0, 7.5 * ch, 0.0)))
					prop_xf_c.append(Transform3D(bas_p.scaled(Vector3(1.0, ch * 0.85, 1.0)), p0 + r0 * (rail_off + 16.0) + Vector3(0.0, 6.5 * ch, 0.0)))
			elif theme == "autobahn":
				prop_xf_a.append(Transform3D(bas_p, p0 - r0 * (rail_off + 1.4) + Vector3(0.0, 4.8, 0.0)))
				prop_xf_a.append(Transform3D(bas_p, p0 + r0 * (rail_off + 1.4) + Vector3(0.0, 4.8, 0.0)))
				prop_xf_b.append(Transform3D(bas_p, p0 - r0 * (rail_off - 1.2) + Vector3(0.0, 9.5, 0.0)))
				prop_xf_b.append(Transform3D(bas_p, p0 + r0 * (rail_off - 1.2) + Vector3(0.0, 9.5, 0.0)))
				if i % 18 == 0:
					prop_xf_c.append(Transform3D(bas_p, p0 + Vector3(0.0, 8.8, 0.0)))
			elif theme == "docks":
				var side_d: float = -1.0 if ((i / 6) % 2 == 0) else 1.0
				var c_pos: Vector3 = p0 + r0 * (side_d * (rail_off + 6.5)) + Vector3(0.0, 2.2, 0.0)
				if (i / 6) % 3 == 0:
					prop_xf_a.append(Transform3D(bas_p, c_pos))
					prop_xf_b.append(Transform3D(bas_p, c_pos + Vector3(0.0, 4.4, 0.0)))
				else:
					prop_xf_b.append(Transform3D(bas_p, c_pos))
				if i % 18 == 0:
					prop_xf_c.append(Transform3D(bas_p, p0 - r0 * (side_d * (rail_off + 16.0)) + Vector3(0.0, 14.0, 0.0)))
			elif theme == "canyon":
				var ch_c: float = 1.2 + float(i % 4) * 0.45
				prop_xf_a.append(Transform3D(bas_p.scaled(Vector3(1.1, ch_c, 1.3)), p0 - r0 * (rail_off + 14.0) + Vector3(0.0, 9.0 * ch_c, 0.0)))
				prop_xf_a.append(Transform3D(bas_p.scaled(Vector3(1.1, ch_c * 0.9, 1.3)), p0 + r0 * (rail_off + 14.0) + Vector3(0.0, 8.0 * ch_c, 0.0)))
			elif theme == "desert":
				var sc: float = 0.8 + float(i % 5) * 0.35
				prop_xf_a.append(Transform3D(bas_p.scaled(Vector3(sc, sc * 1.2, sc)), p0 + r0 * (rail_off + 18.0) + Vector3(0.0, 4.5 * sc, 0.0)))
			else:
				prop_xf_a.append(Transform3D(bas_p, p0 + r0 * (rail_off + 9.0) + Vector3(0.0, 2.2, 0.0)))

	st_road.generate_normals()
	var road_mi: MeshInstance3D = MeshInstance3D.new()
	road_mi.mesh = st_road.commit()
	var road_mat: StandardMaterial3D = StandardMaterial3D.new()
	road_mat.albedo_texture = _make_road_tex(theme)
	var glossy_road: bool = (theme == "night" or theme == "touge" or theme == "autobahn")
	road_mat.roughness = 0.26 if glossy_road else 0.84
	road_mat.metallic = 0.14 if glossy_road else 0.02
	road_mi.material_override = road_mat
	track_root.add_child(road_mi)

	st_curb.generate_normals()
	var curb_mi: MeshInstance3D = MeshInstance3D.new()
	curb_mi.mesh = st_curb.commit()
	var curb_mat: StandardMaterial3D = StandardMaterial3D.new()
	curb_mat.vertex_color_use_as_albedo = true
	curb_mat.roughness = 0.72
	curb_mi.material_override = curb_mat
	track_root.add_child(curb_mi)

	st_rail.generate_normals()
	var rail_mi: MeshInstance3D = MeshInstance3D.new()
	rail_mi.mesh = st_rail.commit()
	var rail_mat: StandardMaterial3D = StandardMaterial3D.new()
	rail_mat.vertex_color_use_as_albedo = true
	rail_mat.metallic = 0.45
	rail_mat.roughness = 0.45
	rail_mi.material_override = rail_mat
	track_root.add_child(rail_mi)

	# Add MultiMesh props
	if theme == "night" or theme == "touge":
		var pm: StandardMaterial3D = StandardMaterial3D.new()
		pm.albedo_color = Color(0.18, 0.20, 0.26)
		var lm: StandardMaterial3D = StandardMaterial3D.new()
		lm.albedo_color = Color(1.0, 0.82, 0.22) if theme == "touge" else Color(1.0, 0.74, 0.30)
		lm.emission_enabled = true
		lm.emission = Color(1.0, 0.74, 0.14) if theme == "touge" else Color(1.0, 0.65, 0.20)
		lm.emission_energy_multiplier = 3.8
		_add_mm_boxes(Vector3(0.24, 8.4, 0.24), pm, prop_xf_a)
		_add_mm_boxes(Vector3(2.8, 0.24, 0.55), lm, prop_xf_b)
		if theme == "touge":
			var cm: StandardMaterial3D = StandardMaterial3D.new()
			cm.albedo_color = Color(0.08, 0.09, 0.12)
			cm.roughness = 0.96
			_add_mm_boxes(Vector3(14.0, 15.0, 18.0), cm, prop_xf_c)
	elif theme == "autobahn":
		var pm_a: StandardMaterial3D = StandardMaterial3D.new()
		pm_a.albedo_color = Color(0.20, 0.22, 0.28)
		var lm_a: StandardMaterial3D = StandardMaterial3D.new()
		lm_a.albedo_color = Color(0.76, 0.92, 1.0)
		lm_a.emission_enabled = true
		lm_a.emission = Color(0.65, 0.88, 1.0)
		lm_a.emission_energy_multiplier = 3.8
		var gm_a: StandardMaterial3D = StandardMaterial3D.new()
		gm_a.albedo_color = Color(0.14, 0.36, 0.72)
		gm_a.emission_enabled = true
		gm_a.emission = Color(0.18, 0.45, 0.88)
		gm_a.emission_energy_multiplier = 1.4
		_add_mm_boxes(Vector3(0.28, 9.6, 0.28), pm_a, prop_xf_a)
		_add_mm_boxes(Vector3(3.6, 0.24, 0.65), lm_a, prop_xf_b)
		_add_mm_boxes(Vector3(road_w + 4.5, 1.6, 0.6), gm_a, prop_xf_c)
	elif theme == "docks":
		var c1: StandardMaterial3D = StandardMaterial3D.new()
		c1.albedo_color = Color(0.78, 0.22, 0.14)
		c1.roughness = 0.72
		var c2: StandardMaterial3D = StandardMaterial3D.new()
		c2.albedo_color = Color(0.14, 0.42, 0.72)
		c2.roughness = 0.72
		var cr: StandardMaterial3D = StandardMaterial3D.new()
		cr.albedo_color = Color(0.88, 0.56, 0.12)
		cr.metallic = 0.45
		cr.roughness = 0.48
		_add_mm_boxes(Vector3(4.2, 4.2, 12.0), c1, prop_xf_a)
		_add_mm_boxes(Vector3(4.2, 4.2, 12.0), c2, prop_xf_b)
		_add_mm_boxes(Vector3(4.5, 28.0, 4.5), cr, prop_xf_c)
	elif theme == "canyon":
		var cym: StandardMaterial3D = StandardMaterial3D.new()
		cym.albedo_color = Color(0.58, 0.26, 0.14)
		cym.roughness = 0.96
		_add_mm_boxes(Vector3(16.0, 18.0, 22.0), cym, prop_xf_a)
	elif theme == "desert":
		var rm: StandardMaterial3D = StandardMaterial3D.new()
		rm.albedo_color = Color(0.56, 0.34, 0.20)
		rm.roughness = 0.95
		_add_mm_boxes(Vector3(12.0, 9.0, 14.0), rm, prop_xf_a)
	else:
		var sm: StandardMaterial3D = StandardMaterial3D.new()
		sm.albedo_color = Color(0.32, 0.35, 0.40)
		_add_mm_boxes(Vector3(6.0, 4.4, 14.0), sm, prop_xf_a)

	# Start/Finish arch & Checkpoints
	_build_arch(0, Color(1.0, 0.42, 0.0), true)
	if not is_loop:
		_build_arch(m - 2, Color(0.18, 0.92, 0.42), true)

	var cp_count: int = 8
	for k: int in range(1, cp_count):
		var idx: int = clampi(int(float(k) * float(m - 2) / float(cp_count)), 2, m - 3)
		checkpoint_indices.append(idx)
		var cp_mi: MeshInstance3D = _build_checkpoint_gate(idx)
		checkpoint_meshes.append(cp_mi)
	if is_loop:
		checkpoint_indices.append(0)
		checkpoint_meshes.append(null)
	else:
		checkpoint_indices.append(m - 2)
		checkpoint_meshes.append(null)

	SimReadyLoader.reset_counter()
	_build_simready_circuit_props(theme, rail_off)
	GameManager.simready_loaded_count = SimReadyLoader.loaded_count

func _build_simready_circuit_props(theme: String, rail_off: float) -> void:
	var sr: Node3D = Node3D.new()
	sr.name = "SimReadyCircuitProps"
	track_root.add_child(sr)
	var m: int = spline_pts.size()
	if m < 6:
		return
	var step: int = maxi(8, int(float(m) / 18.0))
	var idx: int = 2
	var k: int = 0
	while idx < m - 2:
		var p0: Vector3 = spline_pts[idx]
		var p1: Vector3 = spline_pts[(idx + 1) % m]
		var fwd: Vector3 = p1 - p0
		fwd.y = 0.0
		if fwd.length_squared() < 0.001:
			idx += step
			continue
		fwd = fwd.normalized()
		var right: Vector3 = Vector3(fwd.z, 0.0, -fwd.x)
		var yaw: float = rad_to_deg(atan2(fwd.x, fwd.z))
		var side: float = -1.0 if (k % 2 == 0) else 1.0
		var base_pos: Vector3 = p0 + right * (side * (rail_off + 3.4))
		base_pos.y = 0.0

		if theme == "docks":
			var slot: int = k % 5
			if slot == 0:
				SimReadyLoader.spawn_prop(sr, "prop_forklift_orange.glb", base_pos + right * (side * 1.4), Vector3(0.0, yaw + 25.0, 0.0), 2.25, "y", 280.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_pallet_stack.glb", base_pos + fwd * 3.0, Vector3(0.0, yaw, 0.0), 1.30, "y", 160.0, false)
			elif slot == 1:
				SimReadyLoader.spawn_prop(sr, "prop_crate_plywood_b.glb", base_pos, Vector3(0.0, yaw, 0.0), 1.35, "y", 220.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_crate_blue.glb", base_pos + Vector3(0.0, 1.35, 0.0), Vector3(0.0, yaw + 12.0, 0.0), 0.45, "y", 120.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_drum_blue.glb", base_pos + fwd * 2.1, Vector3.ZERO, 0.92, "y", 110.0, false)
			elif slot == 2:
				SimReadyLoader.spawn_prop(sr, "prop_forklift_blue.glb", base_pos + right * (side * 1.5), Vector3(0.0, yaw - 35.0, 0.0), 2.25, "y", 280.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_ibc_tank.glb", base_pos - fwd * 2.4, Vector3(0.0, yaw, 0.0), 1.20, "y", 180.0, false)
			elif slot == 3:
				SimReadyLoader.spawn_prop(sr, "prop_barrier_fence_a.glb", base_pos - right * (side * 1.2), Vector3(0.0, yaw + 90.0, 0.0), 1.20, "y", 130.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_pallet_jack.glb", base_pos + fwd * 2.2, Vector3(0.0, yaw + 45.0, 0.0), 1.15, "y", 120.0, false)
			else:
				SimReadyLoader.spawn_prop(sr, "prop_drum_black.glb", base_pos, Vector3.ZERO, 0.92, "y", 110.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_drum_blue.glb", base_pos + fwd * 1.1, Vector3.ZERO, 0.92, "y", 110.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_crate_plywood_a.glb", base_pos + right * (side * 1.4), Vector3(0.0, yaw + 18.0, 0.0), 0.95, "y", 150.0, false)
		elif theme == "day":
			var ds: int = k % 4
			if ds == 0:
				SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", base_pos - right * (side * 1.0), Vector3(0.0, yaw + 90.0, 0.0), 0.95, "y", 130.0, false)
				SimReadyLoader.spawn_prop(sr, "garage_tire_rack_a.glb", base_pos + right * (side * 1.5), Vector3(0.0, yaw, 0.0), 1.85, "y", 220.0, false)
			elif ds == 1:
				SimReadyLoader.spawn_prop(sr, "prop_barrier_fence_b.glb", base_pos - right * (side * 1.0), Vector3(0.0, yaw + 90.0, 0.0), 1.15, "y", 130.0, false)
				SimReadyLoader.spawn_prop(sr, "garage_floodlight.glb", base_pos + right * (side * 1.2), Vector3(0.0, yaw - side * 90.0, 0.0), 2.1, "y", 180.0, false)
			elif ds == 2:
				SimReadyLoader.spawn_prop(sr, "garage_compressor.glb", base_pos + right * (side * 1.4), Vector3(0.0, yaw, 0.0), 1.2, "y", 140.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_drum_blue.glb", base_pos + fwd * 1.6, Vector3.ZERO, 0.92, "y", 110.0, false)
			else:
				SimReadyLoader.spawn_prop(sr, "prop_sign_warning.glb", base_pos - right * (side * 0.8), Vector3(0.0, yaw + 90.0, 0.0), 1.45, "y", 115.0, false)
				SimReadyLoader.spawn_prop(sr, "tire_drag.glb", base_pos + fwd * 1.4, Vector3(90.0, yaw, 0.0), 0.72, "max", 100.0, false)
		elif theme == "night" or theme == "touge" or theme == "autobahn":
			var ns: int = k % 3
			if ns == 0:
				SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", base_pos - right * (side * 1.1), Vector3(0.0, yaw + 90.0, 0.0), 0.95, "y", 125.0, false)
			elif ns == 1:
				SimReadyLoader.spawn_prop(sr, "garage_floodlight.glb", base_pos, Vector3(0.0, yaw - side * 90.0, 0.0), 2.15, "y", 180.0, false)
			else:
				SimReadyLoader.spawn_prop(sr, "prop_sign_warning.glb", base_pos - right * (side * 0.9), Vector3(0.0, yaw + 90.0, 0.0), 1.45, "y", 115.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_drum_black.glb", base_pos + fwd * 1.5, Vector3.ZERO, 0.92, "y", 110.0, false)
		else:
			var cs: int = k % 3
			if cs == 0:
				SimReadyLoader.spawn_prop(sr, "prop_ibc_tank.glb", base_pos + right * (side * 1.2), Vector3(0.0, yaw, 0.0), 1.2, "y", 200.0, false)
			elif cs == 1:
				SimReadyLoader.spawn_prop(sr, "prop_crate_plywood_a.glb", base_pos, Vector3(0.0, yaw + 15.0, 0.0), 1.0, "y", 150.0, false)
				SimReadyLoader.spawn_prop(sr, "prop_barrel_plastic.glb", base_pos + fwd * 1.5, Vector3.ZERO, 0.92, "y", 110.0, false)
			else:
				SimReadyLoader.spawn_prop(sr, "prop_barrier_orange.glb", base_pos - right * (side * 1.0), Vector3(0.0, yaw + 90.0, 0.0), 0.95, "y", 125.0, false)
		idx += step
		k += 1

func _add_quad_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, v0: float, v1: float) -> void:
	st.set_uv(Vector2(0.0, v0))
	st.add_vertex(a)
	st.set_uv(Vector2(1.0, v0))
	st.add_vertex(b)
	st.set_uv(Vector2(1.0, v1))
	st.add_vertex(c)
	st.set_uv(Vector2(0.0, v0))
	st.add_vertex(a)
	st.set_uv(Vector2(1.0, v1))
	st.add_vertex(c)
	st.set_uv(Vector2(0.0, v1))
	st.add_vertex(d)

func _add_quad_col(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(c)
	st.set_color(col)
	st.add_vertex(d)

func _add_mm_boxes(sz: Vector3, mat: Material, transforms: Array[Transform3D]) -> void:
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
	mmi.visibility_range_end = 420.0
	track_root.add_child(mmi)

func _build_arch(idx: int, accent: Color, is_start: bool) -> void:
	var p: Vector3 = spline_pts[idx]
	var d: Vector3 = spline_dirs[idx]
	var yaw: float = atan2(d.x, d.z)
	var holder: Node3D = Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	track_root.add_child(holder)

	var pm: StandardMaterial3D = StandardMaterial3D.new()
	pm.albedo_color = Color(0.20, 0.22, 0.26)
	var bm_mat: StandardMaterial3D = StandardMaterial3D.new()
	bm_mat.albedo_color = accent
	bm_mat.emission_enabled = true
	bm_mat.emission = accent
	bm_mat.emission_energy_multiplier = 2.0

	var hw: float = road_w * 0.5 + 1.2
	for sx: float in [-hw, hw]:
		var post: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(0.7, 7.2, 0.7)
		post.mesh = pbm
		post.material_override = pm
		post.position = Vector3(sx, 3.6, 0.0)
		holder.add_child(post)

	var bar: MeshInstance3D = MeshInstance3D.new()
	var bbm: BoxMesh = BoxMesh.new()
	bbm.size = Vector3(hw * 2.0 + 0.8, 1.1, 0.9)
	bar.mesh = bbm
	bar.material_override = bm_mat
	bar.position = Vector3(0.0, 6.8, 0.0)
	holder.add_child(bar)

	if is_start:
		var line_mi: MeshInstance3D = MeshInstance3D.new()
		var lbm: BoxMesh = BoxMesh.new()
		lbm.size = Vector3(road_w, 0.04, 1.4)
		line_mi.mesh = lbm
		var lmat: StandardMaterial3D = StandardMaterial3D.new()
		lmat.albedo_color = Color(0.96, 0.96, 0.98)
		line_mi.material_override = lmat
		line_mi.position = Vector3(0.0, 0.04, 0.0)
		holder.add_child(line_mi)

func _build_checkpoint_gate(idx: int) -> MeshInstance3D:
	var p: Vector3 = spline_pts[idx]
	var d: Vector3 = spline_dirs[idx]
	var yaw: float = atan2(d.x, d.z)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(road_w, 4.2, 0.35)
	mi.mesh = bm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.25, 0.82, 1.0, 0.12)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0.0, 2.2, 0.0))
	track_root.add_child(mi)
	return mi

func _apply_environment(theme: String) -> void:
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true

	if theme == "night" or theme == "touge" or theme == "autobahn":
		sky_mat.sky_top_color = Color(0.015, 0.025, 0.065)
		sky_mat.sky_horizon_color = Color(0.07, 0.06, 0.12) if theme == "touge" else Color(0.05, 0.08, 0.16)
		sky_mat.ground_bottom_color = Color(0.015, 0.02, 0.03)
		sky_mat.ground_horizon_color = Color(0.04, 0.06, 0.12)
		env.ambient_light_energy = 0.48
		env.fog_light_color = Color(0.07, 0.06, 0.11) if theme == "touge" else Color(0.05, 0.07, 0.14)
		env.fog_density = 0.0024 if theme == "touge" else 0.0016
		sun_light.light_color = Color(0.88, 0.78, 0.56) if theme == "touge" else Color(0.62, 0.76, 1.0)
		sun_light.light_energy = 0.48
		sun_light.rotation_degrees = Vector3(-42.0, 25.0, 0.0)
	elif theme == "canyon":
		sky_mat.sky_top_color = Color(0.24, 0.18, 0.36)
		sky_mat.sky_horizon_color = Color(0.98, 0.48, 0.18)
		sky_mat.ground_bottom_color = Color(0.32, 0.14, 0.08)
		sky_mat.ground_horizon_color = Color(0.82, 0.38, 0.16)
		env.ambient_light_energy = 0.78
		env.fog_light_color = Color(0.94, 0.48, 0.22)
		env.fog_density = 0.0018
		sun_light.light_color = Color(1.0, 0.62, 0.28)
		sun_light.light_energy = 1.38
		sun_light.rotation_degrees = Vector3(-16.0, -35.0, 0.0)
	elif theme == "docks":
		sky_mat.sky_top_color = Color(0.34, 0.44, 0.56)
		sky_mat.sky_horizon_color = Color(0.70, 0.76, 0.82)
		sky_mat.ground_bottom_color = Color(0.16, 0.18, 0.20)
		sky_mat.ground_horizon_color = Color(0.46, 0.50, 0.54)
		env.ambient_light_energy = 0.84
		env.fog_light_color = Color(0.66, 0.72, 0.78)
		env.fog_density = 0.0014
		sun_light.light_color = Color(0.96, 0.96, 0.94)
		sun_light.light_energy = 1.18
		sun_light.rotation_degrees = Vector3(-44.0, 42.0, 0.0)
	elif theme == "desert":
		sky_mat.sky_top_color = Color(0.22, 0.54, 0.86)
		sky_mat.sky_horizon_color = Color(0.92, 0.80, 0.58)
		sky_mat.ground_bottom_color = Color(0.52, 0.38, 0.22)
		sky_mat.ground_horizon_color = Color(0.82, 0.68, 0.46)
		env.ambient_light_energy = 0.88
		env.fog_light_color = Color(0.88, 0.75, 0.54)
		env.fog_density = 0.0012
		sun_light.light_color = Color(1.0, 0.94, 0.80)
		sun_light.light_energy = 1.45
		sun_light.rotation_degrees = Vector3(-52.0, 22.0, 0.0)
	else:
		sky_mat.sky_top_color = Color(0.20, 0.48, 0.84)
		sky_mat.sky_horizon_color = Color(0.66, 0.80, 0.94)
		sky_mat.ground_bottom_color = Color(0.14, 0.17, 0.12)
		sky_mat.ground_horizon_color = Color(0.46, 0.56, 0.64)
		env.ambient_light_energy = 0.82
		env.fog_light_color = Color(0.66, 0.78, 0.90)
		env.fog_density = 0.0010
		sun_light.light_color = Color(1.0, 0.97, 0.90)
		sun_light.light_energy = 1.25
		sun_light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	world_env.environment = env
	GameManager.configure_cinematic_environment(env, sun_light, null, 1.04)

func _spawn_bots() -> void:
	for b_dict: Dictionary in bots:
		var root_n: Node3D = b_dict["node"] as Node3D
		if root_n != null and is_instance_valid(root_n):
			root_n.queue_free()
	bots.clear()

	var p_cd: Dictionary = GameManager.get_current_car_data()
	var p_tier: int = clampi(int(p_cd.get("tier", 1)), 1, 5)
	var pool: Array = []
	for cv: Variant in GameData.CARS:
		if cv is Dictionary:
			var cd: Dictionary = cv as Dictionary
			if absf(float(cd.get("tier", 1)) - float(p_tier)) <= 1.0:
				pool.append(cd)
	if pool.is_empty():
		pool = GameData.CARS

	var th_b: String = str(track_cfg.get("theme", "day"))
	var is_night: bool = (th_b == "night" or th_b == "touge" or th_b == "autobahn")
	var pace_mults: Array[float] = [0.94, 1.00, 1.06]
	var lane_offs: Array[float] = [-2.8, 2.8, -2.8]
	var colors: Array[Color] = [Color(0.15, 0.55, 0.95), Color(0.92, 0.18, 0.18), Color(0.18, 0.82, 0.42)]

	for i: int in range(3):
		var cd: Dictionary = pool[(i * 3 + p_tier) % pool.size()] as Dictionary
		var holder: Node3D = Node3D.new()
		add_child(holder)
		var piv: Node3D = Node3D.new()
		holder.add_child(piv)
		var cm: CarAssembler3D = CarAssemblerScript.new()
		piv.add_child(cm)
		var b_specs: Dictionary = {
			"car_model": str(cd["model"]),
			"paint_idx": i + 1,
			"paint_color": colors[i],
			"eng_scale": float(cd.get("eng_scale", 0.85)),
			"engine_model": str(cd.get("stock_eng", "")),
			"turbo_model": "",
			"turbo_mount": "Mount_Turbo",
			"nos_model": "",
			"gearbox_model": "",
			"drag_wheels": p_tier >= 4,
			"wheelie_bar": false,
			"parachute": false
		}
		cm.build_car(b_specs)
		cm.set_night_headlights(is_night, false)

		var p_ratio: float = p_hp / maxf(650.0, p_weight)
		var max_spd: float = clampf(40.0 + sqrt(maxf(0.08, p_ratio)) * 78.0, 44.0, 96.0) * pace_mults[i]
		var accel_v: float = clampf(10.0 + p_ratio * 24.0, 11.0, 28.0) * pace_mults[i]
		var corner_spd: float = clampf(20.0 + p_grip * 10.5 + p_downforce * 9.0, 22.0, 46.0) * pace_mults[i]

		bots.append({
			"name": BOT_NAMES[i],
			"node": holder,
			"pivot": piv,
			"mesh": cm,
			"speed": 0.0,
			"max_speed": max_spd,
			"accel": accel_v,
			"corner_speed": corner_spd,
			"lane": lane_offs[i],
			"seg": 0,
			"lap": 1,
			"progress": 0.0,
			"finished": false,
			"finish_time": 0.0,
			"yaw": 0.0,
			"roll": 0.0
		})

func _reset_race_state() -> void:
	var p0: Vector3 = spline_pts[0]
	var d0: Vector3 = spline_dirs[0]
	var r0: Vector3 = Vector3(d0.z, 0.0, -d0.x).normalized()
	var yaw0: float = atan2(d0.x, d0.z)

	# 2x2 grid: player starts P4 (back right), 3 bots ahead
	car_body.position = p0 + r0 * 2.8 - d0 * 6.0 + Vector3(0.0, 0.15, 0.0)
	car_body.rotation = Vector3(0.0, yaw0, 0.0)
	car_body.velocity = Vector3.ZERO
	car_pivot.rotation = Vector3.ZERO
	rpm = 950.0
	boost = 0.0
	gear = 1
	steer_cur = 0.0
	prev_fwd = 0.0
	p_nos_left = p_nos_max_t
	p_seg = 0
	p_lap = 1
	p_progress = 0.0
	p_next_cp = 0
	p_slipstream = false
	p_finished = false
	p_finish_time = 0.0
	p_finish_place = 1

	var grid_off: Array[Vector2] = [Vector2(-2.8, 4.0), Vector2(2.8, 0.5), Vector2(-2.8, -3.0)]
	for i: int in range(bots.size()):
		var b: Dictionary = bots[i]
		var n: Node3D = b["node"] as Node3D
		var go: Vector2 = grid_off[i]
		n.position = p0 + r0 * go.x + d0 * go.y
		n.rotation = Vector3(0.0, yaw0, 0.0)
		b["speed"] = 0.0
		b["seg"] = 0
		b["lap"] = 1
		b["progress"] = 0.0
		b["finished"] = false
		b["finish_time"] = 0.0
		b["yaw"] = yaw0
		b["roll"] = 0.0

	countdown_t = 3.2
	race_started = false
	race_time = 0.0
	finished_count = 0
	if finish_panel != null:
		finish_panel.visible = false
	_highlight_checkpoint()

func _reset_to_track() -> void:
	var idx: int = clampi(p_seg, 0, spline_pts.size() - 1)
	var p: Vector3 = spline_pts[idx]
	var d: Vector3 = spline_dirs[idx]
	car_body.position = p + Vector3(0.0, 0.25, 0.0)
	car_body.rotation = Vector3(0.0, atan2(d.x, d.z), 0.0)
	car_body.velocity = Vector3.ZERO
	car_pivot.rotation = Vector3.ZERO
	steer_cur = 0.0
	prev_fwd = 0.0

func _highlight_checkpoint() -> void:
	for i: int in range(checkpoint_meshes.size()):
		var mi: MeshInstance3D = checkpoint_meshes[i]
		if mi == null:
			continue
		var mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
		if mat == null:
			continue
		if i == p_next_cp:
			mat.albedo_color = Color(1.0, 0.45, 0.05, 0.34)
		else:
			mat.albedo_color = Color(0.25, 0.82, 1.0, 0.09)

# ==============================================================================
# UI (BeamNG.drive стиль + мультитач + міні-карта + стрілка напрямку)
# ==============================================================================
func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root)

	wind_overlay = WindOverlay.new()
	wind_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	wind_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wind_overlay)

	# Top-left buttons
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.position = Vector2(12.0, 10.0)
	top_bar.add_theme_constant_override("separation", 6)
	root.add_child(top_bar)
	_add_top_btn(top_bar, "ТРАСА", _open_track_popup)
	cam_btn = _add_top_btn(top_bar, "КАМЕРА: " + CAM_NAMES[0], _cycle_cam)
	_add_top_btn(top_bar, "СКИНУТИ", _reset_to_track)
	_add_top_btn(top_bar, "НАЗАД", _go_back)

	# Top-center race info (Position, Lap, Timer, Direction Arrow)
	var hud_panel: PanelContainer = PanelContainer.new()
	hud_panel.anchor_left = 0.5
	hud_panel.anchor_right = 0.5
	hud_panel.offset_left = -165.0
	hud_panel.offset_right = 165.0
	hud_panel.offset_top = 8.0
	hud_panel.offset_bottom = 86.0
	BeamNG.style_panel(hud_panel, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	root.add_child(hud_panel)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	hud_panel.add_child(hv)

	var hrow: HBoxContainer = HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	hv.add_child(hrow)

	pos_lbl = Label.new()
	pos_lbl.text = "4/4"
	pos_lbl.add_theme_font_size_override("font_size", 24)
	pos_lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
	hrow.add_child(pos_lbl)

	lap_lbl = Label.new()
	lap_lbl.text = "КОЛО 1/2"
	lap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lap_lbl.add_theme_font_size_override("font_size", 16)
	lap_lbl.add_theme_color_override("font_color", Color.WHITE)
	hrow.add_child(lap_lbl)

	time_lbl = Label.new()
	time_lbl.text = "00:00.0"
	time_lbl.add_theme_font_size_override("font_size", 16)
	time_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
	hrow.add_child(time_lbl)

	arrow_lbl = Label.new()
	arrow_lbl.text = "↑ ПРЯМО"
	arrow_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow_lbl.add_theme_font_size_override("font_size", 14)
	arrow_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	hv.add_child(arrow_lbl)

	# Slipstream badge
	slip_lbl = Label.new()
	slip_lbl.text = "СЛІПСТРІМ  -35% ОПІР"
	slip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip_lbl.anchor_left = 0.5
	slip_lbl.anchor_right = 0.5
	slip_lbl.offset_left = -110.0
	slip_lbl.offset_right = 110.0
	slip_lbl.offset_top = 92.0
	slip_lbl.offset_bottom = 120.0
	slip_lbl.add_theme_font_size_override("font_size", 14)
	slip_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	var ssb: StyleBoxFlat = StyleBoxFlat.new()
	ssb.bg_color = Color(0.04, 0.14, 0.22, 0.84)
	ssb.border_color = Color(0.35, 0.85, 1.0, 0.85)
	ssb.set_border_width_all(1)
	ssb.set_corner_radius_all(5)
	slip_lbl.add_theme_stylebox_override("normal", ssb)
	slip_lbl.visible = false
	root.add_child(slip_lbl)

	# Countdown banner
	count_lbl = Label.new()
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_lbl.anchor_left = 0.5
	count_lbl.anchor_right = 0.5
	count_lbl.anchor_top = 0.35
	count_lbl.anchor_bottom = 0.35
	count_lbl.offset_left = -140.0
	count_lbl.offset_right = 140.0
	count_lbl.offset_top = -36.0
	count_lbl.offset_bottom = 36.0
	count_lbl.add_theme_font_size_override("font_size", 46)
	count_lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
	count_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	count_lbl.add_theme_constant_override("outline_size", 5)
	root.add_child(count_lbl)

	# Top-right Minimap
	var mm_panel: PanelContainer = PanelContainer.new()
	mm_panel.anchor_left = 1.0
	mm_panel.anchor_right = 1.0
	mm_panel.offset_left = -158.0
	mm_panel.offset_right = -12.0
	mm_panel.offset_top = 10.0
	mm_panel.offset_bottom = 156.0
	BeamNG.style_panel(mm_panel, Color(0.05, 0.06, 0.08, 0.80), BeamNG.BORDER_SUBTLE, 5)
	root.add_child(mm_panel)

	minimap = MinimapWidget.new()
	minimap.custom_minimum_size = Vector2(132.0, 132.0)
	mm_panel.add_child(minimap)

	# TachoWidget
	tacho = BeamNG.TachoWidget.new()
	tacho.anchor_left = 0.5
	tacho.anchor_right = 0.5
	tacho.anchor_top = 1.0
	tacho.anchor_bottom = 1.0
	tacho.offset_left = -92.0
	tacho.offset_right = 92.0
	tacho.offset_top = -188.0
	tacho.offset_bottom = -8.0
	root.add_child(tacho)

	# Multitouch Controls
	_add_touch_btn(root, "left", "◄", 0.0, 1.0, Rect2(14.0, -138.0, 106.0, 118.0), BeamNG.ORANGE, 34)
	_add_touch_btn(root, "right", "►", 0.0, 1.0, Rect2(130.0, -138.0, 106.0, 118.0), BeamNG.ORANGE, 34)
	_add_touch_btn(root, "gas", "ГАЗ", 1.0, 1.0, Rect2(-118.0, -144.0, 104.0, 126.0), BeamNG.GREEN, 20)
	_add_touch_btn(root, "brake", "ГАЛЬМО\n/ R", 1.0, 1.0, Rect2(-228.0, -126.0, 100.0, 108.0), BeamNG.RED, 16)
	_add_touch_btn(root, "handbrake", "РУЧНИК", 1.0, 1.0, Rect2(-228.0, -186.0, 100.0, 52.0), BeamNG.BLUE, 14)
	_add_touch_btn(root, "nos", "NOS", 1.0, 1.0, Rect2(-118.0, -206.0, 104.0, 54.0), BeamNG.ORANGE, 18)

	shift_up_btn = _make_shift_btn(root, "+", Rect2(14.0, -202.0, 58.0, 54.0), 1)
	shift_dn_btn = _make_shift_btn(root, "-", Rect2(80.0, -202.0, 58.0, 54.0), -1)
	var man: bool = GameManager.freeroam_gearbox == "manual"
	shift_up_btn.visible = man
	shift_dn_btn.visible = man

	# Finish Panel
	finish_panel = PanelContainer.new()
	finish_panel.anchor_left = 0.5
	finish_panel.anchor_right = 0.5
	finish_panel.anchor_top = 0.5
	finish_panel.anchor_bottom = 0.5
	finish_panel.offset_left = -210.0
	finish_panel.offset_right = 210.0
	finish_panel.offset_top = -130.0
	finish_panel.offset_bottom = 130.0
	finish_panel.visible = false
	BeamNG.style_panel(finish_panel, Color(0.06, 0.07, 0.09, 0.96), BeamNG.ORANGE, 6)
	root.add_child(finish_panel)

	var fv: VBoxContainer = VBoxContainer.new()
	fv.add_theme_constant_override("separation", 10)
	finish_panel.add_child(fv)

	finish_title = Label.new()
	finish_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_title.add_theme_font_size_override("font_size", 28)
	finish_title.add_theme_color_override("font_color", BeamNG.ORANGE)
	fv.add_child(finish_title)

	finish_info = Label.new()
	finish_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_info.add_theme_font_size_override("font_size", 16)
	finish_info.add_theme_color_override("font_color", Color.WHITE)
	fv.add_child(finish_info)

	var fbtns: HBoxContainer = HBoxContainer.new()
	fbtns.add_theme_constant_override("separation", 8)
	fv.add_child(fbtns)

	var retry_b: Button = Button.new()
	retry_b.text = "ЩЕ РАЗ"
	retry_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_b.custom_minimum_size = Vector2(0.0, 44.0)
	BeamNG.style_btn_cta(retry_b, BeamNG.ORANGE, 5)
	retry_b.pressed.connect(_on_retry)
	fbtns.add_child(retry_b)

	var tr_b: Button = Button.new()
	tr_b.text = "ТРАСА"
	tr_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_b.custom_minimum_size = Vector2(0.0, 44.0)
	BeamNG.style_btn(tr_b, BeamNG.BG_BTN, BeamNG.BORDER_BRIGHT, 5)
	tr_b.pressed.connect(_open_track_popup)
	fbtns.add_child(tr_b)

	var back_b: Button = Button.new()
	back_b.text = "НАЗАД"
	back_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_b.custom_minimum_size = Vector2(0.0, 44.0)
	BeamNG.style_btn(back_b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	back_b.pressed.connect(_go_back)
	fbtns.add_child(back_b)

	# Track Selection Popup
	popup_bg = ColorRect.new()
	popup_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_bg.color = Color(0.02, 0.025, 0.035, 0.72)
	popup_bg.visible = false
	root.add_child(popup_bg)

	var pop: PanelContainer = PanelContainer.new()
	pop.anchor_left = 0.5
	pop.anchor_right = 0.5
	pop.anchor_top = 0.5
	pop.anchor_bottom = 0.5
	pop.offset_left = -240.0
	pop.offset_right = 240.0
	pop.offset_top = -180.0
	pop.offset_bottom = 180.0
	BeamNG.style_panel(pop, Color(0.07, 0.08, 0.10, 0.96), BeamNG.BORDER_BRIGHT, 5)
	popup_bg.add_child(pop)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pop.add_child(pv)

	var ph: HBoxContainer = HBoxContainer.new()
	popup_title = Label.new()
	popup_title.text = "ВИБІР ТРАСИ"
	popup_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_title.add_theme_font_size_override("font_size", 18)
	popup_title.add_theme_color_override("font_color", BeamNG.ORANGE)
	ph.add_child(popup_title)

	var cb: Button = Button.new()
	cb.text = "✕"
	cb.custom_minimum_size = Vector2(36.0, 32.0)
	BeamNG.style_btn(cb, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
	cb.pressed.connect(_close_popup)
	ph.add_child(cb)
	pv.add_child(ph)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(sc)
	popup_list = VBoxContainer.new()
	popup_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_list.add_theme_constant_override("separation", 8)
	sc.add_child(popup_list)
	UIHelpers.setup_mobile_scroll(sc)

func _add_top_btn(parent: HBoxContainer, txt: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(72.0, 34.0)
	b.add_theme_font_size_override("font_size", 13)
	BeamNG.style_btn(b, BeamNG.BG_PANEL, BeamNG.BORDER_BRIGHT, 5)
	b.pressed.connect(cb)
	parent.add_child(b)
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
				_reset_to_track()
			elif ek.keycode == KEY_C:
				_cycle_cam()
			elif GameManager.freeroam_gearbox == "manual":
				if ek.keycode == KEY_E:
					_shift_gear(1)
				elif ek.keycode == KEY_Q:
					_shift_gear(-1)

func _hit_touch_btn(pos: Vector2) -> String:
	if popup_bg.visible or finish_panel.visible:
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

func _go_back() -> void:
	SoundManager.fade_out_engine(0.3)
	var target: String = GameManager.circuit_return_scene
	if target.is_empty() or not ResourceLoader.exists(target):
		target = "res://scenes/main_menu.tscn"
	get_tree().change_scene_to_file.call_deferred(target)

func _on_retry() -> void:
	if GameManager.selected_circuit_track != str(track_cfg.get("id", "")):
		_start_track(GameManager.selected_circuit_track)
		return
	_reset_race_state()
	SoundManager.start_vehicle_audio(SoundManager.detect_engine_profile(p_specs), SoundManager.detect_boost_type(p_specs))

func _open_track_popup() -> void:
	popup_bg.visible = true
	touch_active.clear()
	mouse_btns.clear()
	SoundManager.fade_out_engine(0.35)
	for c: Node in popup_list.get_children():
		popup_list.remove_child(c)
		c.queue_free()
	for tv: Variant in CIRCUIT_TRACKS:
		if tv is Dictionary:
			var td: Dictionary = tv as Dictionary
			var tid: String = str(td["id"])
			var sel: bool = (tid == str(track_cfg.get("id", "")))
			var rm: float = float(td.get("reward_mult", 1.0))
			var best_t: float = GameManager.get_circuit_best_time(tid)
			var best_s: String = (" • Рекорд: %02d:%05.2f" % [int(best_t / 60.0), fmod(best_t, 60.0)]) if best_t > 0.0 else ""
			var b: Button = Button.new()
			b.custom_minimum_size = Vector2(0.0, 62.0)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = "%s%s  (Приз ×%.2f)\n%s%s" % [str(td["name"]), "  [ОБРАНО]" if sel else "", rm, str(td["desc"]), best_s]
			if sel:
				BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
			else:
				BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
			b.pressed.connect(_pick_track.bind(tid))
			popup_list.add_child(b)

func _close_popup() -> void:
	popup_bg.visible = false
	if not p_finished:
		SoundManager.start_vehicle_audio(SoundManager.detect_engine_profile(p_specs), SoundManager.detect_boost_type(p_specs))

func _pick_track(tid: String) -> void:
	popup_bg.visible = false
	_start_track(tid)

# ==============================================================================
# ФІЗИКА ГРАВЦЯ, БОТІВ, СЛІПСТРІМУ ТА ПРОГРЕСУ
# ==============================================================================
func _physics_process(delta: float) -> void:
	if not race_started:
		countdown_t -= delta
		if countdown_t > 2.2:
			count_lbl.text = "3"
		elif countdown_t > 1.2:
			count_lbl.text = "2"
		elif countdown_t > 0.2:
			count_lbl.text = "1"
		else:
			race_started = true
			count_lbl.text = "СТАРТ!"
	else:
		if not p_finished:
			race_time += delta
		if race_time > 0.9 and count_lbl.visible:
			count_lbl.visible = false

	_step_player(delta)
	_step_bots(delta)
	_resolve_car_collisions()
	_update_progress_and_hud(delta)
	_update_camera(delta)

func _step_player(delta: float) -> void:
	var blocked: bool = (not race_started) or popup_bg.visible or p_finished
	var gas: float = 0.0 if blocked else (1.0 if (_is_act("gas") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0)
	var brk: float = 0.0 if blocked else (1.0 if (_is_act("brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0)
	var hbrk: bool = (not blocked) and (_is_act("handbrake") or Input.is_key_pressed(KEY_SPACE))
	var nos_on: bool = (not blocked) and (_is_act("nos") or Input.is_key_pressed(KEY_SHIFT)) and gas > 0.1 and p_nos_left > 0.02 and p_nos_hp > 1.0
	var steer_in: float = 0.0 if blocked else ((1.0 if (_is_act("left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0) - (1.0 if (_is_act("right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0))

	var fwd: Vector3 = car_body.global_transform.basis.z.normalized()
	var right: Vector3 = car_body.global_transform.basis.x.normalized()
	var vel: Vector3 = car_body.velocity
	var v_fwd: float = vel.dot(fwd)
	var v_lat: float = vel.dot(right)
	var spd: float = absf(v_fwd)
	var on_floor: bool = car_body.is_on_floor()

	# Check slipstream behind any bot (within 2..28m ahead, lateral < 3.8m, speed >= 115 km/h)
	p_slipstream = false
	if race_started and not p_finished and (v_fwd * 3.6) >= 115.0:
		for b: Dictionary in bots:
			var bn: Node3D = b["node"] as Node3D
			var rel: Vector3 = bn.position - car_body.position
			var along: float = rel.dot(fwd)
			var side: float = absf(rel.dot(right))
			if along > 2.0 and along <= 28.0 and side < 3.8:
				p_slipstream = true
				break

	if nos_on:
		p_nos_left = maxf(0.0, p_nos_left - delta)

	var target_boost: float = p_boost_max * gas * clampf((rpm - 1800.0) / maxf(1000.0, p_redline - 1800.0), 0.15, 1.0)
	boost = lerpf(boost, target_boost, clampf(delta * (3.5 if gas > 0.1 else 6.0), 0.0, 1.0))

	var gr: float = GEAR_RATIOS[clampi(gear - 1, 0, GEAR_RATIOS.size() - 1)]
	var target_rpm: float = clampf(950.0 + spd * gr * 145.0 + (1200.0 if (gas > 0.5 and spd < 10.0) else 0.0), 950.0, p_redline)
	rpm = lerpf(rpm, target_rpm, clampf(delta * 10.0, 0.0, 1.0))
	if GameManager.freeroam_gearbox != "manual" and race_started:
		if rpm > p_redline * 0.91 and gear < GEAR_RATIOS.size() and v_fwd > 2.0:
			gear += 1
			car_mesh.trigger_backfire(0.10)
			SoundManager.play_shift(boost > 0.25)
			SoundManager.play_backfire()
		elif rpm < p_redline * 0.42 and gear > 1:
			gear -= 1
			SoundManager.play_shift(false)

	var steer_lim: float = 2.25 / (1.0 + pow(spd * 0.042, 1.65))
	steer_cur = lerpf(steer_cur, steer_in * steer_lim, clampf(delta * 9.0, 0.0, 1.0))

	var launch_slip: float = 0.0
	if on_floor:
		var eff_hp: float = p_hp * (1.0 + boost * 0.18) + (p_nos_hp if nos_on else 0.0)
		var power_scale: float = eff_hp / maxf(650.0, p_weight)
		var raw_accel: float = gas * power_scale * (11.2 + gr * 4.5) * (1.05 if p_slipstream else 1.0)
		var dt_grip_m: float = 1.18 if p_drivetrain == "AWD" else (0.86 if p_drivetrain == "FWD" else 0.96)
		var df_ratio: float = clampf((0.5 * 1.225 * p_downforce * p_area * spd * spd) / maxf(5000.0, p_weight * 9.81), 0.0, 0.55)
		var max_long_acc: float = p_grip * dt_grip_m * (1.0 + df_ratio * 0.7) * 18.0
		if raw_accel > max_long_acc:
			launch_slip = clampf((raw_accel - max_long_acc) / maxf(4.0, max_long_acc), 0.0, 1.0)
		var accel: float = minf(raw_accel, max_long_acc)
		if p_finished:
			v_fwd = lerpf(v_fwd, 0.0, clampf(delta * 2.5, 0.0, 1.0))
		else:
			if v_fwd > 0.8:
				accel -= brk * 32.0
			elif brk > 0.1:
				accel -= brk * 13.0
			if hbrk:
				v_fwd = lerpf(v_fwd, 0.0, clampf(delta * 3.5, 0.0, 1.0))
			v_fwd += accel * delta

		# Aerodynamic drag (v^2) + 35% slipstream reduction
		var aero_mult: float = 0.65 if p_slipstream else 1.0
		var aero_dec: float = (0.5 * 1.225 * p_cd * p_area * spd * spd * aero_mult) / maxf(600.0, p_weight)
		var drag_sign: float = 1.0 if v_fwd >= 0.0 else -1.0
		v_fwd -= (aero_dec * drag_sign + (0.15 * drag_sign if spd > 0.2 else 0.0)) * delta
		v_fwd = clampf(v_fwd, -20.0, 110.0 + p_hp * 0.02)

		var turn_sign: float = -1.0 if v_fwd < -0.5 else 1.0
		var turn_fac: float = clampf(spd / 3.8, 0.0, 1.0)
		var drift_boost: float = 1.32 if hbrk else 1.0
		var fwd_under: float = (1.0 - 0.30 * gas * clampf(spd / 28.0, 0.0, 1.0)) if p_drivetrain == "FWD" else 1.0
		car_body.rotate_y(steer_cur * fwd_under * turn_fac * turn_sign * drift_boost * delta)

		# Downforce + tire grip + FWD/RWD/AWD cornering balance
		var total_grip: float = p_grip * (1.0 + df_ratio)
		var lat_demand: float = absf(steer_cur) * spd * 0.26
		var rwd_power_os: float = (gas * (0.20 + launch_slip * 0.35) * clampf(absf(steer_cur) * 1.2, 0.0, 1.0)) if p_drivetrain == "RWD" else 0.0
		var awd_stab: float = 0.72 if p_drivetrain == "AWD" else (0.55 if p_drivetrain == "FWD" else 1.0)
		var oversteer: float = clampf(((lat_demand - total_grip * 6.5) / 14.0) * awd_stab + rwd_power_os, 0.0, 0.65)
		var lat_grip: float = total_grip * (1.5 if hbrk else (6.6 * (1.0 - oversteer)))
		v_lat = lerpf(v_lat, 0.0, clampf(lat_grip * delta, 0.0, 1.0))
		vel.y = -0.5
	else:
		vel.y -= 18.0 * delta

	var new_fwd: Vector3 = car_body.global_transform.basis.z.normalized()
	var new_right: Vector3 = car_body.global_transform.basis.x.normalized()
	car_body.velocity = new_fwd * v_fwd + new_right * v_lat + Vector3(0.0, vel.y, 0.0)
	car_body.move_and_slide()

	# Smooth wall-slide & yaw alignment so car glides off guardrails instead of sticking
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

	if car_body.position.y < -8.0:
		_reset_to_track()

	var fwd_acc: float = clampf((v_fwd - prev_fwd) / maxf(0.005, delta), -25.0, 25.0)
	prev_fwd = v_fwd
	pitch_vis = lerpf(pitch_vis, clampf(-fwd_acc * 0.0032, -0.065, 0.065), clampf(delta * 8.0, 0.0, 1.0))
	var lat_g: float = clampf((steer_cur * v_fwd * 0.16) - (v_lat * 0.06), -2.5, 2.5)
	roll_vis = lerpf(roll_vis, clampf(lat_g * 0.042, -0.10, 0.10), clampf(delta * 8.0, 0.0, 1.0))
	car_pivot.rotation = Vector3(pitch_vis, 0.0, roll_vis)

	slip_val = clampf((absf(v_lat) / 11.0) + launch_slip * 0.65 + (0.45 if (hbrk and spd > 4.0) else 0.0), 0.0, 1.0)
	car_mesh.spin_wheels(delta, v_fwd, slip_val, clampf(steer_cur * 0.24, -0.52, 0.52))
	car_mesh.set_nos_flames(nos_on)
	var smoking: bool = on_floor and slip_val > 0.28 and spd > 3.5
	smoke_l.emitting = smoking
	smoke_r.emitting = smoking
	if popup_bg.visible or p_finished:
		SoundManager.update_vehicle_audio(950.0, p_redline, 0.0, 0.0, false, 0.0)
	else:
		SoundManager.update_vehicle_audio(rpm, p_redline, gas, boost / maxf(0.1, p_boost_max), nos_on, slip_val if on_floor else 0.0)

func _step_bots(delta: float) -> void:
	if not race_started:
		return
	var m: int = spline_pts.size()
	for b: Dictionary in bots:
		var bn: Node3D = b["node"] as Node3D
		var bpiv: Node3D = b["pivot"] as Node3D
		var bmesh: CarAssembler3D = b["mesh"] as CarAssembler3D
		var seg: int = int(b["seg"])
		var lap: int = int(b["lap"])
		var b_spd: float = float(b["speed"])
		var lane: float = float(b["lane"])

		# Advance waypoint index smoothly (never teleports)
		var next_seg: int = (seg + 1) % m if is_loop else clampi(seg + 1, 0, m - 1)
		if bn.position.distance_to(spline_pts[next_seg]) < 15.0:
			if is_loop:
				if next_seg < seg:
					lap += 1
				seg = next_seg
			else:
				seg = next_seg
				if seg >= m - 2 and not bool(b["finished"]):
					b["finished"] = true
					finished_count += 1
					b["finish_time"] = race_time
			if is_loop and lap > total_laps and not bool(b["finished"]):
				b["finished"] = true
				finished_count += 1
				b["finish_time"] = race_time
			b["seg"] = seg
			b["lap"] = lap

		# Lookahead target point + upcoming corner braking
		var look_idx: int = (seg + 3) % m if is_loop else clampi(seg + 3, 0, m - 1)
		var ld: Vector3 = spline_dirs[look_idx]
		var lr: Vector3 = Vector3(ld.z, 0.0, -ld.x).normalized()
		var target_pt: Vector3 = spline_pts[look_idx] + lr * lane

		var max_curv: float = 0.0
		for k: int in range(1, 11):
			var ci: int = (seg + k) % m if is_loop else clampi(seg + k, 0, m - 1)
			max_curv = maxf(max_curv, spline_curv[ci])

		var desired_spd: float = float(b["max_speed"])
		if bool(b["finished"]):
			desired_spd = 12.0
		elif max_curv > 0.12:
			var c_fac: float = clampf((max_curv - 0.12) / 0.50, 0.0, 1.0)
			var hairpin_spd: float = float(b["corner_speed"]) * (0.68 if max_curv > 0.45 else 1.0)
			desired_spd = lerpf(desired_spd, hairpin_spd, c_fac)

		if b_spd < desired_spd:
			b_spd = minf(desired_spd, b_spd + float(b["accel"]) * delta)
		else:
			b_spd = maxf(desired_spd, b_spd - 32.0 * delta)
		b["speed"] = b_spd

		var to_t: Vector3 = target_pt - bn.position
		to_t.y = 0.0
		var target_yaw: float = atan2(to_t.x, to_t.z) if to_t.length_squared() > 0.1 else float(b["yaw"])
		var cur_yaw: float = float(b["yaw"])
		var diff_yaw: float = wrapf(target_yaw - cur_yaw, -PI, PI)
		var max_turn: float = clampf(3.2 * delta, 0.0, 1.0)
		var new_yaw: float = cur_yaw + clampf(diff_yaw, -max_turn, max_turn)
		b["yaw"] = new_yaw

		var move_dir: Vector3 = Vector3(sin(new_yaw), 0.0, cos(new_yaw))
		bn.position += move_dir * b_spd * delta
		bn.position.y = 0.0
		bn.rotation = Vector3(0.0, new_yaw, 0.0)

		var roll_b: float = lerpf(float(b["roll"]), clampf(diff_yaw * 0.25, -0.08, 0.08), clampf(delta * 6.0, 0.0, 1.0))
		b["roll"] = roll_b
		bpiv.rotation = Vector3(0.0, 0.0, roll_b)
		bmesh.spin_wheels(delta, b_spd, 0.0, clampf(diff_yaw * 0.4, -0.45, 0.45))

		b["progress"] = float((lap - 1) * m + seg)

func _resolve_car_collisions() -> void:
	var min_d: float = 2.65
	for b: Dictionary in bots:
		var bn: Node3D = b["node"] as Node3D
		var diff: Vector3 = car_body.position - bn.position
		diff.y = 0.0
		var d: float = diff.length()
		if d > 0.01 and d < min_d:
			var nrm: Vector3 = diff / d
			var overlap: float = min_d - d
			car_body.velocity += nrm * minf(9.0, overlap * 12.0)
			bn.position -= nrm * overlap * 0.55

func _update_progress_and_hud(delta: float) -> void:
	var m: int = spline_pts.size()
	# Find nearest spline segment around p_seg
	var best_i: int = p_seg
	var best_d2: float = 1e12
	for off: int in range(-6, 14):
		var idx: int = (p_seg + off + m) % m if is_loop else clampi(p_seg + off, 0, m - 1)
		var d2: float = car_body.position.distance_squared_to(spline_pts[idx])
		if d2 < best_d2:
			best_d2 = d2
			best_i = idx

	if is_loop:
		if p_seg > m - 18 and best_i < 18 and p_next_cp >= checkpoint_indices.size() - 1:
			p_lap += 1
			p_next_cp = 0
			_highlight_checkpoint()
			if p_lap > total_laps and not p_finished:
				_finish_player_race()
	else:
		if best_i >= m - 3 and not p_finished:
			_finish_player_race()
	p_seg = best_i
	p_progress = float((p_lap - 1) * m + p_seg)

	# Checkpoint check
	if p_next_cp < checkpoint_indices.size():
		var cp_seg: int = checkpoint_indices[p_next_cp]
		if car_body.position.distance_to(spline_pts[cp_seg]) < road_w * 0.85:
			if p_next_cp < checkpoint_indices.size() - 1:
				p_next_cp += 1
				_highlight_checkpoint()

	# Position calculation (1..4)
	var place: int = 1
	for b: Dictionary in bots:
		if float(b["progress"]) > p_progress:
			place += 1
	if not p_finished:
		p_finish_place = place

	pos_lbl.text = "%d/4" % p_finish_place
	if is_loop:
		lap_lbl.text = "КОЛО %d/%d" % [clampi(p_lap, 1, total_laps), total_laps]
	else:
		var pct: int = clampi(int(float(p_seg) / float(maxf(1.0, float(m - 2))) * 100.0), 0, 100)
		lap_lbl.text = "СПРИНТ %d%%" % pct

	var mins: int = int(race_time / 60.0)
	var secs: float = fmod(race_time, 60.0)
	time_lbl.text = "%02d:%04.1f" % [mins, secs]

	# Direction arrow toward upcoming track lookahead
	var lk: int = (p_seg + 5) % m if is_loop else clampi(p_seg + 5, 0, m - 1)
	var to_lk: Vector3 = (spline_pts[lk] - car_body.position)
	to_lk.y = 0.0
	var fwd: Vector3 = car_body.global_transform.basis.z.normalized()
	var right: Vector3 = car_body.global_transform.basis.x.normalized()
	if to_lk.length_squared() > 1.0:
		var tn: Vector3 = to_lk.normalized()
		var side_v: float = tn.dot(right)
		var front_v: float = tn.dot(fwd)
		if front_v < -0.2:
			arrow_lbl.text = "↺ РОЗВЕРНИСЬ!"
			arrow_lbl.add_theme_color_override("font_color", BeamNG.RED)
		elif side_v > 0.34:
			arrow_lbl.text = "↖ ПОВОРОТ ЛІВОРУЧ"
			arrow_lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
		elif side_v < -0.34:
			arrow_lbl.text = "↗ ПОВОРОТ ПРАВОРУЧ"
			arrow_lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
		else:
			arrow_lbl.text = "↑ ПРЯМО"
			arrow_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))

	slip_lbl.visible = p_slipstream
	if wind_overlay != null:
		wind_overlay.set_wind(p_slipstream, car_body.velocity.length(), delta)

	var kmh: int = int(car_body.velocity.length() * 3.6)
	var nos_f: float = (p_nos_left / maxf(0.01, p_nos_max_t)) if p_nos_max_t > 0.0 else 0.0
	tacho.set_data(rpm, p_redline, kmh, "%d" % gear, boost, maxf(0.1, p_boost_max), nos_f, false, false)

	if minimap != null:
		var b_pts: Array[Vector3] = []
		for b: Dictionary in bots:
			b_pts.append((b["node"] as Node3D).position)
		minimap.update_cars(car_body.position, car_body.rotation.y, b_pts)

func _finish_player_race() -> void:
	p_finished = true
	SoundManager.play_sfx("finish", 1.0, 0.78)
	SoundManager.fade_out_engine(0.8)
	p_finish_time = race_time
	var final_place: int = clampi(finished_count + 1, 1, 4)
	p_finish_place = final_place
	var tid: String = str(track_cfg.get("id", "circuit_ring"))
	var is_new_rec: bool = GameManager.record_circuit_best_time(tid, p_finish_time)
	var r_mult: float = float(track_cfg.get("reward_mult", 1.0))

	var td: Dictionary = GameManager.get_selected_tournament()
	var in_tourney: bool = GameManager.tournament_fee_paid and str(td.get("mode", "drag")) == "circuit"
	var reward: int = 0
	var tourney_line: String = ""
	if in_tourney:
		var rounds_n: int = clampi(int(td.get("rounds", 4)), 1, 10)
		if final_place <= 2:
			if GameManager.tournament_round >= rounds_n:
				reward = GameManager.complete_tournament_victory()
				tourney_line = "\nТУРНІР ВИГРАНО! ПРИЗ: +$%d" % reward
			else:
				GameManager.advance_tournament_round()
				var trks: Array = td.get("tracks", []) as Array
				if not trks.is_empty():
					var nidx: int = clampi(GameManager.tournament_round - 1, 0, trks.size() - 1)
					GameManager.selected_circuit_track = str(trks[nidx])
				tourney_line = "\nЕтап %d/%d пройдено! Тисни ЩЕ РАЗ для наступного." % [GameManager.tournament_round - 1, rounds_n]
		else:
			GameManager.forfeit_or_lose_tournament()
			tourney_line = "\nВИБУВАННЯ З ТУРНІРУ (потрібен топ-2)"
	else:
		reward = GameManager.get_circuit_reward(final_place, r_mult)
		if reward > 0:
			GameManager.money += reward
			GameManager.save_game()

	var place_txt: String = "%d МІСЦЕ!" % final_place
	finish_title.text = "ПЕРЕМОГА! 1 МІСЦЕ!" if final_place == 1 else place_txt
	var mins: int = int(p_finish_time / 60.0)
	var secs: float = fmod(p_finish_time, 60.0)
	var rec_s: String = "  ★ НОВИЙ РЕКОРД!" if is_new_rec else ""
	var rew_txt: String = ("НАГОРОДА: +$%d (×%.2f)" % [reward, r_mult]) if (not in_tourney and reward > 0) else ("" if in_tourney else "НАГОРОДА: $0 (потрібен топ-3)")
	finish_info.text = "Траса: %s\nЧас: %02d:%05.2f%s\n%s%s\nБаланс: $%d" % [
		str(track_cfg["name"]), mins, secs, rec_s, rew_txt, tourney_line, GameManager.money
	]
	finish_panel.visible = true

func _update_camera(delta: float) -> void:
	var fwd: Vector3 = car_body.global_transform.basis.z.normalized()
	var pos: Vector3 = car_body.global_position
	var dst: Vector3 = pos - fwd * 6.8 + Vector3(0.0, 2.75, 0.0)
	var look_t: Vector3 = pos + fwd * 8.0 + Vector3(0.0, 0.9, 0.0)
	if cam_mode == 1:
		dst = pos - fwd * 10.2 + Vector3(0.0, 4.3, 0.0)
	elif cam_mode == 2:
		dst = pos + fwd * 0.6 + Vector3(0.0, 1.38, 0.0)
		look_t = pos + fwd * 18.0 + Vector3(0.0, 1.15, 0.0)
	var k: float = 1.0 if cam_mode == 2 else clampf(delta * 8.0, 0.0, 1.0)
	cam.global_position = Vector3(
		lerpf(cam.global_position.x, dst.x, k),
		lerpf(cam.global_position.y, dst.y, k),
		lerpf(cam.global_position.z, dst.z, k)
	)
	cam.look_at(look_t, Vector3.UP)
	var target_fov: float = 66.0 + clampf(car_body.velocity.length() * 0.22, 0.0, 14.0) + (4.0 if p_slipstream else 0.0)
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 5.0, 0.0, 1.0))

class MinimapWidget extends Control:
	var pts: Array[Vector2] = []
	var closed: bool = true
	var p_pos: Vector2 = Vector2.ZERO
	var p_yaw: float = 0.0
	var b_pos: Array[Vector2] = []
	var min_b: Vector2 = Vector2.ZERO
	var scale_f: float = 1.0

	func set_track(src: Array[Vector3], is_closed: bool) -> void:
		pts.clear()
		closed = is_closed
		var mn: Vector2 = Vector2(1e9, 1e9)
		var mx: Vector2 = Vector2(-1e9, -1e9)
		for p: Vector3 in src:
			var v: Vector2 = Vector2(p.x, p.z)
			pts.append(v)
			mn.x = minf(mn.x, v.x)
			mn.y = minf(mn.y, v.y)
			mx.x = maxf(mx.x, v.x)
			mx.y = maxf(mx.y, v.y)
		min_b = mn
		var span: float = maxf(10.0, maxf(mx.x - mn.x, mx.y - mn.y))
		scale_f = 108.0 / span
		queue_redraw()

	func update_cars(pp: Vector3, pyaw: float, bps: Array[Vector3]) -> void:
		p_pos = Vector2(pp.x, pp.z)
		p_yaw = pyaw
		b_pos.clear()
		for bp: Vector3 in bps:
			b_pos.append(Vector2(bp.x, bp.z))
		queue_redraw()

	func _to_px(v: Vector2) -> Vector2:
		return Vector2(12.0 + (v.x - min_b.x) * scale_f, 12.0 + (v.y - min_b.y) * scale_f)

	func _draw() -> void:
		if pts.size() < 2:
			return
		var col_t: Color = Color(0.55, 0.60, 0.68, 0.85)
		for i: int in range(pts.size() - 1):
			draw_line(_to_px(pts[i]), _to_px(pts[i + 1]), col_t, 3.0, true)
		if closed:
			draw_line(_to_px(pts[pts.size() - 1]), _to_px(pts[0]), col_t, 3.0, true)
		draw_circle(_to_px(pts[0]), 4.5, Color.WHITE)
		for bp: Vector2 in b_pos:
			draw_circle(_to_px(bp), 4.0, Color(0.35, 0.85, 1.0))
		var pp: Vector2 = _to_px(p_pos)
		draw_circle(pp, 5.0, Color(1.0, 0.42, 0.0))
		var dir2: Vector2 = Vector2(sin(p_yaw), cos(p_yaw)) * 8.0
		draw_line(pp, pp + dir2, Color.WHITE, 2.0, true)

class WindOverlay extends Control:
	var phase: float = 0.0
	var intensity: float = 0.0

	func set_wind(is_on: bool, spd: float, dt: float) -> void:
		var target_i: float = clampf((spd * 3.6 - 110.0) / 140.0, 0.25, 1.0) if is_on else 0.0
		var next_i: float = lerpf(intensity, target_i, clampf(dt * 8.0, 0.0, 1.0))
		var changed: bool = absf(next_i - intensity) > 0.005 or next_i > 0.01
		intensity = next_i
		if intensity > 0.01:
			phase = fmod(phase + dt * (2.6 + spd * 0.045), 1.0)
		if changed:
			queue_redraw()

	func _draw() -> void:
		if intensity <= 0.01:
			return
		var sz: Vector2 = size
		var col: Color = Color(0.70, 0.94, 1.0, 0.26 * intensity)
		for i: int in range(6):
			var fi: float = float(i)
			var y: float = sz.y * (0.14 + fi * 0.145)
			var off: float = fmod(phase + fi * 0.29, 1.0)
			var lpx: float = 48.0 + 64.0 * intensity
			var xl: float = lerpf(sz.x * 0.18, -lpx, off)
			var xr: float = lerpf(sz.x * 0.82, sz.x + lpx, off)
			draw_line(Vector2(xl, y), Vector2(xl + lpx, y + 6.0), col, 1.6, true)
			draw_line(Vector2(xr, y), Vector2(xr - lpx, y + 6.0), col, 1.6, true)
