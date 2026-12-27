extends Node3D
class_name CarAssembler3D

const XRAY_SHADER: Shader = preload("res://shaders/xray_body.gdshader")
const HIGHLIGHT_SHADER: Shader = preload("res://shaders/highlight_part.gdshader")

const WHEEL_SLICK_PATH: String = "res://models/parts/wheel_drag_slick.glb"
const WHEEL_SKINNY_PATH: String = "res://models/parts/wheel_front_skinny.glb"
const WHEELIE_BAR_PATH: String = "res://models/parts/chassis_wheelie_bar.glb"
const PARACHUTE_PATH: String = "res://models/parts/chassis_parachute.glb"

const ENGINE_INTERNAL_CATS: Array[String] = ["pistons", "valves", "block"]

var car_root: Node3D = null
var body_meshes: Array[MeshInstance3D] = []
var shell_meshes: Array[MeshInstance3D] = []
var engine_shell_meshes: Array[MeshInstance3D] = []
var part_nodes: Dictionary = {}
var spin_wheels: Array[Dictionary] = []

var _xray_mat: ShaderMaterial
var _highlight_mat: ShaderMaterial
var _current_specs: Dictionary = {}
var _xray_active: bool = false
var _highlight_cat: String = ""

var _parachute_canopy: Node3D = null
var _nos_flames: Array[MeshInstance3D] = []

func _init() -> void:
	_xray_mat = ShaderMaterial.new()
	_xray_mat.shader = XRAY_SHADER
	_highlight_mat = ShaderMaterial.new()
	_highlight_mat.shader = HIGHLIGHT_SHADER

func build_car(specs: Dictionary) -> void:
	_current_specs = specs
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	body_meshes.clear()
	shell_meshes.clear()
	engine_shell_meshes.clear()
	part_nodes.clear()
	spin_wheels.clear()
	_nos_flames.clear()
	_parachute_canopy = null
	car_root = null

	var model_path: String = str(specs.get("car_model", "res://models/cars/car_01_vaz_2107.glb"))
	car_root = _instantiate_glb(model_path)
	if car_root == null:
		push_warning("Не вдалося завантажити 3D-модель авто: " + model_path)
		return
	add_child(car_root)

	# Збираємо вузли кузова для фарбування та X-Ray
	var body_node: Node = car_root.find_child("BodyShell", true, false)
	var glass_node: Node = car_root.find_child("Glass", true, false)
	var trim_node: Node = car_root.find_child("Trim", true, false)
	var stock_wheels: Node3D = car_root.find_child("Wheels_Stock", true, false) as Node3D

	_collect_meshes(body_node, body_meshes)
	_collect_meshes(body_node, shell_meshes)
	_collect_meshes(glass_node, shell_meshes)
	_collect_meshes(trim_node, shell_meshes)

	# Фарбуємо кузов, якщо обраний не заводський колір
	if int(specs.get("paint_idx", 0)) > 0:
		var pcol: Variant = specs.get("paint_color", Color.RED)
		if pcol is Color:
			_apply_custom_paint(pcol as Color)

	# --- 1. БАЗОВИЙ ДВИГУН АВТО + ВНУТРІШНІ МОДИФІКАЦІЇ (ПОРШНІ / КЛАПАНИ / БЛОК) ---
	var eng_scale: float = float(specs.get("eng_scale", 0.85))
	var eng_path: String = str(specs.get("engine_model", ""))
	if not eng_path.is_empty():
		var m_eng: Node3D = _mount_part("Mount_Engine", eng_path, Vector3.ONE * eng_scale)
		if m_eng != null:
			_collect_meshes(m_eng, engine_shell_meshes)

	var pis_path: String = str(specs.get("pistons_model", ""))
	if not pis_path.is_empty():
		var m_pis: Node3D = _mount_part("Mount_Engine", pis_path, Vector3.ONE * (eng_scale * 0.96))
		if m_pis != null:
			part_nodes["pistons"] = [m_pis]

	var val_path: String = str(specs.get("valves_model", ""))
	if not val_path.is_empty():
		var m_val: Node3D = _mount_part("Mount_Engine", val_path, Vector3.ONE * (eng_scale * 0.98))
		if m_val != null:
			part_nodes["valves"] = [m_val]

	var blk_path: String = str(specs.get("block_model", ""))
	if not blk_path.is_empty():
		var m_blk: Node3D = _mount_part("Mount_Engine", blk_path, Vector3.ONE * (eng_scale * 1.01))
		if m_blk != null:
			part_nodes["block"] = [m_blk]

	# --- 2. ТУРБІНИ / ПОДВІЙНЕ ТУРБО / НАГНІТАЧІ ---
	var trb_path: String = str(specs.get("turbo_model", ""))
	if not trb_path.is_empty():
		var trb_mount: String = str(specs.get("turbo_mount", "Mount_Turbo"))
		var trb_s: float = eng_scale * (0.95 if trb_mount == "Mount_Blower" else 0.84)
		var m_trb: Node3D = _mount_part(trb_mount, trb_path, Vector3.ONE * trb_s)
		if m_trb != null:
			part_nodes["turbo"] = [m_trb]

	# --- 3. NOS ---
	var nos_path: String = str(specs.get("nos_model", ""))
	if not nos_path.is_empty():
		var m_nos: Node3D = _mount_part("Mount_NOS", nos_path, Vector3.ONE * 0.90)
		if m_nos != null:
			part_nodes["nos"] = [m_nos]

	# --- 4. КПП ---
	var gb_path: String = str(specs.get("gearbox_model", ""))
	if not gb_path.is_empty():
		var m_gb: Node3D = _mount_part("Mount_Gearbox", gb_path, Vector3.ONE * eng_scale)
		if m_gb != null:
			part_nodes["gearbox"] = [m_gb]

	# --- 5. КОЛЕСА / ДРАГ-СЛІКИ ---
	var use_drag_wheels: bool = bool(specs.get("use_drag_wheels", false))
	var wheel_list: Array[Node3D] = []
	if use_drag_wheels:
		if stock_wheels != null:
			stock_wheels.visible = false
		var wheel_specs: Array[Dictionary] = [
			{"mount": "Mount_Wheel_FL", "path": WHEEL_SKINNY_PATH, "base_r": 0.335, "dir": 1.0},
			{"mount": "Mount_Wheel_FR", "path": WHEEL_SKINNY_PATH, "base_r": 0.335, "dir": -1.0},
			{"mount": "Mount_Wheel_RL", "path": WHEEL_SLICK_PATH,  "base_r": 0.365, "dir": 1.0},
			{"mount": "Mount_Wheel_RR", "path": WHEEL_SLICK_PATH,  "base_r": 0.365, "dir": -1.0}
		]
		for ws: Dictionary in wheel_specs:
			var m_name: String = str(ws["mount"])
			var w_path: String = str(ws["path"])
			var marker: Node3D = _find_mount(m_name)
			if marker != null:
				var target_r: float = maxf(0.22, marker.position.y)
				var sc: float = target_r / float(ws["base_r"])
				var w_inst: Node3D = _mount_part(m_name, w_path, Vector3.ONE * sc)
				if w_inst != null:
					wheel_list.append(w_inst)
					spin_wheels.append({"node": w_inst, "dir": float(ws["dir"])})
	else:
		if stock_wheels != null:
			stock_wheels.visible = true
			wheel_list.append(stock_wheels)
	part_nodes["tires"] = wheel_list

	# --- 6. ШАСІ (ВІЛЛІ-БАР + ПАРАШУТ) ---
	var ch_list: Array[Node3D] = []
	if bool(specs.get("wheelie_bar", false)):
		var wb_marker: Node3D = _find_mount("Mount_WheelieBar")
		if wb_marker != null:
			var wb_inst: Node3D = _mount_part("Mount_WheelieBar", WHEELIE_BAR_PATH, Vector3.ONE * 0.92)
			if wb_inst != null:
				wb_inst.position.y = -wb_marker.position.y + 0.04
				ch_list.append(wb_inst)
	if bool(specs.get("parachute", false)):
		var para_inst: Node3D = _mount_part("Mount_Parachute", PARACHUTE_PATH, Vector3.ONE * 0.92)
		if para_inst != null:
			ch_list.append(para_inst)
			_create_deployable_parachute(para_inst)
	part_nodes["chassis"] = ch_list

	_create_nos_flames()

	if _xray_active:
		set_xray_mode(true, _highlight_cat)
	else:
		_update_internal_part_visibility(false, "")

func _instantiate_glb(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res is PackedScene:
		var packed: PackedScene = res as PackedScene
		var inst: Node = packed.instantiate()
		if inst is Node3D:
			return inst as Node3D
		if inst != null:
			inst.queue_free()
	return null

func _find_mount(mount_name: String) -> Node3D:
	if car_root == null:
		return null
	var n: Node = car_root.find_child(mount_name, true, false)
	return n as Node3D

func _mount_part(mount_name: String, part_path: String, scale_vec: Vector3) -> Node3D:
	var marker: Node3D = _find_mount(mount_name)
	if marker == null:
		return null
	var inst: Node3D = _instantiate_glb(part_path)
	if inst == null:
		return null
	inst.scale = scale_vec
	marker.add_child(inst)
	return inst

func _collect_meshes(root: Node, out: Array[MeshInstance3D]) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for c: Node in root.get_children():
		_collect_meshes(c, out)

func _apply_custom_paint(col: Color) -> void:
	for mi: MeshInstance3D in body_meshes:
		if mi.mesh == null:
			continue
		for surf_i: int in range(mi.mesh.get_surface_count()):
			var orig_mat: Material = mi.mesh.surface_get_material(surf_i)
			if orig_mat is StandardMaterial3D:
				var std_mat: StandardMaterial3D = orig_mat as StandardMaterial3D
				var mname: String = std_mat.resource_name
				if mname.begins_with("paint_") or surf_i == 0:
					var new_mat: StandardMaterial3D = std_mat.duplicate() as StandardMaterial3D
					if new_mat != null:
						new_mat.albedo_color = col
						new_mat.clearcoat_enabled = true
						new_mat.clearcoat = 0.85
						new_mat.clearcoat_roughness = 0.12
						mi.set_surface_override_material(surf_i, new_mat)

func _update_internal_part_visibility(xray_on: bool, highlight_category: String) -> void:
	var inspecting_internals: bool = xray_on and ENGINE_INTERNAL_CATS.has(highlight_category)
	# Робимо корпус двигуна напівпрозорим у режимі X-Ray при огляді поршнів, клапанів або блоку!
	for emi: MeshInstance3D in engine_shell_meshes:
		if is_instance_valid(emi):
			emi.material_override = _xray_mat if inspecting_internals else null

	# Щоб внутрішні вузли не перекривали зовнішній вигляд мотора поза X-Ray, показуємо активний вузол чітко
	for icat: String in ENGINE_INTERNAL_CATS:
		if not (part_nodes.get(icat) is Array):
			continue
		var show_node: bool = (not inspecting_internals and icat == "block" and xray_on) or (inspecting_internals and icat == highlight_category)
		var arr: Array = part_nodes[icat] as Array
		for n_var: Variant in arr:
			if n_var is Node3D and is_instance_valid(n_var):
				(n_var as Node3D).visible = show_node

func set_xray_mode(enabled: bool, highlight_category: String = "") -> void:
	_xray_active = enabled
	_highlight_cat = highlight_category

	for mi: MeshInstance3D in shell_meshes:
		if is_instance_valid(mi):
			mi.material_override = _xray_mat if enabled else null

	_update_internal_part_visibility(enabled, highlight_category)

	for cat_key: Variant in part_nodes.keys():
		var cat: String = str(cat_key)
		var is_hl: bool = enabled and (cat == highlight_category)
		# Для внутрішніх деталей (поршні, клапани, блок) залишаємо їхні реальні металеві матеріали
		# (чавун, алюміній, золото магнію, синій титан) видимими крізь X-Ray корпус двигуна,
		# або підсвічуємо решту зовнішніх вузлів пульсацією!
		var use_hl_shader: bool = is_hl and not ENGINE_INTERNAL_CATS.has(cat)
		if not (part_nodes[cat] is Array):
			continue
		var nodes_arr: Array = part_nodes[cat] as Array
		for root_n: Variant in nodes_arr:
			if root_n is Node and is_instance_valid(root_n):
				var mlist: Array[MeshInstance3D] = []
				_collect_meshes(root_n as Node, mlist)
				for mi: MeshInstance3D in mlist:
					mi.material_override = _highlight_mat if use_hl_shader else null

func get_focus_world_pos(category: String) -> Vector3:
	var mount_name: String = "Mount_Engine"
	match category:
		"pistons", "valves", "block":
			mount_name = "Mount_Engine"
		"turbo":
			mount_name = str(_current_specs.get("turbo_mount", "Mount_Turbo"))
		"nos":
			mount_name = "Mount_NOS"
		"gearbox":
			mount_name = "Mount_Gearbox"
		"tires":
			mount_name = "Mount_Wheel_RL"
		"chassis":
			mount_name = "Mount_WheelieBar"
	var m: Node3D = _find_mount(mount_name)
	if m != null:
		if category == "valves":
			return m.global_position + Vector3(0.0, 0.18, 0.0)
		return m.global_position
	return global_position + Vector3(0.0, 0.7, 0.0)

func spin_wheels_step(speed_mps: float, slip_ratio: float, delta: float) -> void:
	var ang_step: float = (speed_mps / 0.34) * (1.0 + slip_ratio * 0.9) * delta
	for item: Dictionary in spin_wheels:
		var n: Node3D = item["node"] as Node3D
		if n != null and is_instance_valid(n):
			n.rotate_x(ang_step * float(item["dir"]))

func _create_nos_flames() -> void:
	var m_wb: Node3D = _find_mount("Mount_WheelieBar")
	var base_z: float = m_wb.position.z - 0.15 if m_wb != null else -2.2
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.25, 0.78, 1.0, 0.92)
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.78, 1.0)
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var x_offsets: Array[float] = [-0.42, 0.42]
	for sx: float in x_offsets:
		var cone: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.005
		cyl.bottom_radius = 0.065
		cyl.height = 0.75
		cone.mesh = cyl
		cone.material_override = mat
		cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		cone.position = Vector3(sx, 0.28, base_z - 0.35)
		cone.visible = false
		add_child(cone)
		_nos_flames.append(cone)

func set_nos_flames(active: bool) -> void:
	for f: MeshInstance3D in _nos_flames:
		if is_instance_valid(f):
			f.visible = active
			if active:
				f.scale = Vector3(1.0, randf_range(0.75, 1.35), 1.0)

func _create_deployable_parachute(parent_mount: Node3D) -> void:
	_parachute_canopy = Node3D.new()
	_parachute_canopy.visible = false
	parent_mount.add_child(_parachute_canopy)

	var dome: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.95
	sm.height = 1.15
	sm.is_hemisphere = true
	dome.mesh = sm
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.albedo_color = Color(0.92, 0.16, 0.10)
	dmat.roughness = 0.85
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome.material_override = dmat
	dome.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	dome.position = Vector3(0.0, 0.25, -3.4)
	_parachute_canopy.add_child(dome)

	var line_mat: StandardMaterial3D = StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.9, 0.9, 0.9)
	var rope_offsets: Array[Vector3] = [
		Vector3(-0.65, 0.65, -3.1),
		Vector3(0.65, 0.65, -3.1),
		Vector3(-0.65, -0.25, -3.1),
		Vector3(0.65, -0.25, -3.1)
	]
	for off: Vector3 in rope_offsets:
		var line: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.012
		cm.height = off.length()
		line.mesh = cm
		line.material_override = line_mat
		var look_basis: Basis = Basis.looking_at(off.normalized(), Vector3.UP)
		line.transform = Transform3D(look_basis, off * 0.5)
		line.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		_parachute_canopy.add_child(line)

func set_parachute_deployed(progress: float) -> void:
	if _parachute_canopy == null or not is_instance_valid(_parachute_canopy):
		return
	_parachute_canopy.visible = progress > 0.04
	if _parachute_canopy.visible:
		var s: float = clampf(progress, 0.05, 1.0)
		_parachute_canopy.scale = Vector3(s, s, s)
