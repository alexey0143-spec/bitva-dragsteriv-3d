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
var _wheel_pivots: Array[Dictionary] = []

var _xray_mat: ShaderMaterial
var _highlight_mat: ShaderMaterial
var _current_specs: Dictionary = {}
var _xray_active: bool = false
var _filler_root: Node3D = null
var _blob_shadow: MeshInstance3D = null
var _headlight_root: Node3D = null
var _headlight_spot: SpotLight3D = null
var _night_lights_on: bool = false
var _night_spot_on: bool = false
var _highlight_cat: String = ""

var _parachute_canopy: Node3D = null
var _nos_flames: Array[MeshInstance3D] = []
var _nos_cores: Array[MeshInstance3D] = []
var _hood_flames: Array[MeshInstance3D] = []
var _backfire_particles: GPUParticles3D = null
var _hood_particles: GPUParticles3D = null
var _styling_root: Node3D = null
var _nos_active: bool = false
var _backfire_timer: float = 0.0
var _flame_phase: float = 0.0

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _split_wheels_cache: Dictionary = {}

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
	_wheel_pivots.clear()
	_nos_flames.clear()
	_nos_cores.clear()
	_hood_flames.clear()
	_backfire_particles = null
	_hood_particles = null
	_styling_root = null
	_nos_active = false
	_backfire_timer = 0.0
	_parachute_canopy = null
	_filler_root = null
	_blob_shadow = null
	_headlight_root = null
	_headlight_spot = null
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
	var interior_node: Node = car_root.find_child("Interior", true, false)
	var stock_wheels: Node3D = car_root.find_child("Wheels_Stock", true, false) as Node3D
	var static_brakes: Node3D = car_root.find_child("Brakes_Static", true, false) as Node3D

	_collect_meshes(body_node, body_meshes)
	_collect_meshes(body_node, shell_meshes)
	_collect_meshes(glass_node, shell_meshes)
	_collect_meshes(trim_node, shell_meshes)

	# Покращені автомобільні матеріали, оптика, наповнювач та контактна тінь
	var fx_list: Array[MeshInstance3D] = []
	_collect_meshes(body_node, fx_list)
	_collect_meshes(interior_node, fx_list)
	_collect_meshes(trim_node, fx_list)
	_collect_meshes(glass_node, fx_list)
	_collect_meshes(static_brakes, fx_list)
	_enhance_materials(fx_list)
	var body_bb: AABB = _build_filler(body_node, model_path)
	_create_blob_shadow(body_bb)
	_create_headlight_beams(body_bb, model_path)
	_apply_material_styling(fx_list)

	# --- 1. БАЗОВИЙ ДВИГУН АВТО + ВНУТРІШНІ МОДИФІКАЦІЇ (ПОРШНІ / КЛАПАНИ / БЛОК) ---
	var eng_scale: float = float(specs.get("eng_scale", 0.85))
	var eng_path: String = str(specs.get("engine_model", ""))
	if not eng_path.is_empty():
		var m_eng: Node3D = _mount_part("Mount_Engine", eng_path, Vector3.ONE * eng_scale)
		if m_eng != null:
			_collect_meshes(m_eng, engine_shell_meshes)
			_enhance_node_materials(m_eng)

	var pis_path: String = str(specs.get("pistons_model", ""))
	if not pis_path.is_empty():
		var m_pis: Node3D = _mount_part("Mount_Engine", pis_path, Vector3.ONE * (eng_scale * 0.96))
		if m_pis != null:
			_enhance_node_materials(m_pis)
			part_nodes["pistons"] = [m_pis]

	var val_path: String = str(specs.get("valves_model", ""))
	if not val_path.is_empty():
		var m_val: Node3D = _mount_part("Mount_Engine", val_path, Vector3.ONE * (eng_scale * 0.98))
		if m_val != null:
			_enhance_node_materials(m_val)
			part_nodes["valves"] = [m_val]

	var blk_path: String = str(specs.get("block_model", ""))
	if not blk_path.is_empty():
		var m_blk: Node3D = _mount_part("Mount_Engine", blk_path, Vector3.ONE * (eng_scale * 1.01))
		if m_blk != null:
			_enhance_node_materials(m_blk)
			part_nodes["block"] = [m_blk]

	# --- 2. ТУРБІНИ / ПОДВІЙНЕ ТУРБО / НАГНІТАЧІ ---
	var trb_path: String = str(specs.get("turbo_model", ""))
	if not trb_path.is_empty():
		var trb_mount: String = str(specs.get("turbo_mount", "Mount_Turbo"))
		var trb_s: float = eng_scale * (0.95 if trb_mount == "Mount_Blower" else 0.84)
		var m_trb: Node3D = _mount_part(trb_mount, trb_path, Vector3.ONE * trb_s)
		if m_trb != null:
			_enhance_node_materials(m_trb)
			part_nodes["turbo"] = [m_trb]

	# --- 3. NOS ---
	var nos_path: String = str(specs.get("nos_model", ""))
	if not nos_path.is_empty():
		var m_nos: Node3D = _mount_part("Mount_NOS", nos_path, Vector3.ONE * 0.90)
		if m_nos != null:
			_enhance_node_materials(m_nos)
			part_nodes["nos"] = [m_nos]

	# --- 4. КПП ---
	var gb_path: String = str(specs.get("gearbox_model", ""))
	if not gb_path.is_empty():
		var m_gb: Node3D = _mount_part("Mount_Gearbox", gb_path, Vector3.ONE * eng_scale)
		if m_gb != null:
			_enhance_node_materials(m_gb)
			part_nodes["gearbox"] = [m_gb]

	# --- 5. КОЛЕСА / ДРАГ-СЛІКИ / ПРОЦЕДУРНІ ДИСКИ (З КЛІРЕНСОМ І РОЗВАЛОМ) ---
	var use_drag_wheels: bool = bool(specs.get("use_drag_wheels", false)) or bool(specs.get("drag_wheels", false))
	var rim_style: int = int(specs.get("rim_style", 0))
	var ride_h: float = float(specs.get("ride_height", 0.0))
	var camber_rad: float = deg_to_rad(float(specs.get("camber_deg", 0.0)))
	var dtrain: String = str(specs.get("drivetrain", "RWD"))
	var wheel_list: Array[Node3D] = []
	if rim_style > 0:
		if stock_wheels != null:
			stock_wheels.visible = false
		if static_brakes != null:
			static_brakes.visible = false
		_build_procedural_rim_wheels(rim_style, dtrain, wheel_list)
	elif use_drag_wheels:
		if stock_wheels != null:
			stock_wheels.visible = false
		if static_brakes != null:
			static_brakes.visible = false
		var wheel_specs: Array[Dictionary] = []
		if dtrain == "FWD":
			wheel_specs = [
				{"mount": "Mount_Wheel_FL", "path": WHEEL_SLICK_PATH,  "base_r": 0.365, "front": true},
				{"mount": "Mount_Wheel_FR", "path": WHEEL_SLICK_PATH,  "base_r": 0.365, "front": true},
				{"mount": "Mount_Wheel_RL", "path": WHEEL_SKINNY_PATH, "base_r": 0.335, "front": false},
				{"mount": "Mount_Wheel_RR", "path": WHEEL_SKINNY_PATH, "base_r": 0.335, "front": false}
			]
		elif dtrain == "AWD":
			wheel_specs = [
				{"mount": "Mount_Wheel_FL", "path": WHEEL_SLICK_PATH, "base_r": 0.365, "front": true},
				{"mount": "Mount_Wheel_FR", "path": WHEEL_SLICK_PATH, "base_r": 0.365, "front": true},
				{"mount": "Mount_Wheel_RL", "path": WHEEL_SLICK_PATH, "base_r": 0.365, "front": false},
				{"mount": "Mount_Wheel_RR", "path": WHEEL_SLICK_PATH, "base_r": 0.365, "front": false}
			]
		else:
			wheel_specs = [
				{"mount": "Mount_Wheel_FL", "path": WHEEL_SKINNY_PATH, "base_r": 0.335, "front": true},
				{"mount": "Mount_Wheel_FR", "path": WHEEL_SKINNY_PATH, "base_r": 0.335, "front": true},
				{"mount": "Mount_Wheel_RL", "path": WHEEL_SLICK_PATH,  "base_r": 0.365, "front": false},
				{"mount": "Mount_Wheel_RR", "path": WHEEL_SLICK_PATH,  "base_r": 0.365, "front": false}
			]
		for ws: Dictionary in wheel_specs:
			var m_name: String = str(ws["mount"])
			var w_path: String = str(ws["path"])
			var is_front: bool = bool(ws["front"])
			var is_drv: bool = (is_front if dtrain == "FWD" else (true if dtrain == "AWD" else not is_front))
			var marker: Node3D = _find_mount(m_name)
			if marker != null:
				var target_r: float = maxf(0.22, marker.position.y)
				var sc: float = target_r / float(ws["base_r"])
				var w_inst: Node3D = _instantiate_glb(w_path)
				if w_inst != null:
					_enhance_node_materials(w_inst)
					var local_bb: AABB = _local_subtree_aabb(w_inst)
					var local_c: Vector3 = Vector3.ZERO
					var real_r: float = target_r
					if local_bb.size.length() > 0.02:
						local_c = local_bb.position + local_bb.size * 0.5
						if local_bb.size.y > 0.08:
							real_r = local_bb.size.y * 0.5 * sc
					var steer_n: Node3D = Node3D.new()
					steer_n.name = "Steer_" + m_name
					steer_n.position = marker.position
					car_root.add_child(steer_n)

					var spin_n: Node3D = Node3D.new()
					spin_n.name = "Spin_" + m_name
					steer_n.add_child(spin_n)

					w_inst.rotation = marker.rotation
					w_inst.scale = Vector3.ONE * sc
					w_inst.position = -(w_inst.transform.basis * local_c)
					spin_n.add_child(w_inst)

					wheel_list.append(steer_n)
					_wheel_pivots.append({
						"steer": steer_n,
						"spin": spin_n,
						"radius": maxf(0.18, real_r),
						"is_front": is_front,
						"is_driven": is_drv
					})
	else:
		if stock_wheels != null:
			_setup_stock_wheel_pivots(stock_wheels, model_path, wheel_list, dtrain)
	part_nodes["tires"] = wheel_list

	_apply_stance_and_camber(ride_h, camber_rad, static_brakes)

	# --- 6. ШАСІ ТА СТИЛІНГОВІ НАВІСНІ ДЕТАЛІ ПО AABB ---
	var ch_list: Array[Node3D] = []
	_build_aabb_styling_attachments(body_bb, model_path, specs, ch_list)
	part_nodes["chassis"] = ch_list

	_create_nos_flames(body_bb)
	set_night_headlights(_night_lights_on, _night_spot_on)

	if _xray_active:
		set_xray_mode(true, _highlight_cat)
	else:
		_update_internal_part_visibility(false, "")

# ---------- Розбиття та центрування півотів стокових коліс ----------
func _local_subtree_aabb(root_n: Node3D) -> AABB:
	var mlist: Array[MeshInstance3D] = []
	_collect_meshes(root_n, mlist)
	if mlist.is_empty():
		return AABB()
	var has_any: bool = false
	var merged: AABB = AABB()
	for mi: MeshInstance3D in mlist:
		if mi.mesh == null:
			continue
		var xf: Transform3D = Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != root_n:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var b: AABB = xf * mi.get_aabb()
		if not has_any:
			merged = b
			has_any = true
		else:
			merged = merged.merge(b)
	return merged

func _setup_stock_wheel_pivots(stock_wheels: Node3D, model_path: String, wheel_list: Array[Node3D], dtrain: String = "RWD") -> void:
	var sw_meshes: Array[MeshInstance3D] = []
	_collect_meshes(stock_wheels, sw_meshes)
	if sw_meshes.is_empty():
		return
	_enhance_materials(sw_meshes)

	# Якщо колеса вже є 4 окремими центрованими мешами — обертаємо кожне строго навколо осі маточини
	var is_merged: bool = sw_meshes.size() < 4
	if not is_merged:
		for mi_chk: MeshInstance3D in sw_meshes:
			if _mesh_aabb_in_root(mi_chk).size.x > 0.75:
				is_merged = true
				break

	if not is_merged:
		stock_wheels.visible = false
		for idx: int in range(sw_meshes.size()):
			var src_mi: MeshInstance3D = sw_meshes[idx]
			var xf_root: Transform3D = Transform3D.IDENTITY
			var cur_n: Node = src_mi
			while cur_n != null and cur_n != car_root:
				if cur_n is Node3D:
					xf_root = (cur_n as Node3D).transform * xf_root
				cur_n = cur_n.get_parent()
			var local_bb: AABB = src_mi.get_aabb()
			var local_c: Vector3 = local_bb.position + local_bb.size * 0.5
			# Якщо меш уже центрований на маточині по Y/Z (як у новому генераторі), беремо точний центр обертання (local_c.x, 0, 0)
			if absf(local_c.y) < 0.015 and absf(local_c.z) < 0.015:
				local_c = Vector3(0.0, 0.0, 0.0)
			var pivot_pos: Vector3 = xf_root * local_c
			var r_w: float = maxf(0.18, local_bb.size.y * 0.5 * xf_root.basis.get_scale().y)
			var is_fr: bool = pivot_pos.z >= 0.0
			var is_drv_s: bool = (is_fr if dtrain == "FWD" else (true if dtrain == "AWD" else not is_fr))
			var st_n: Node3D = Node3D.new()
			st_n.name = "StockSteer_%d" % idx
			st_n.position = pivot_pos
			car_root.add_child(st_n)
			var sp_n: Node3D = Node3D.new()
			sp_n.name = "StockSpin_%d" % idx
			st_n.add_child(sp_n)
			var dup_mi: MeshInstance3D = src_mi.duplicate() as MeshInstance3D
			if dup_mi != null:
				dup_mi.transform = Transform3D(xf_root.basis, -(xf_root.basis * local_c))
				sp_n.add_child(dup_mi)
			wheel_list.append(st_n)
			_wheel_pivots.append({
				"steer": st_n,
				"spin": sp_n,
				"radius": r_w,
				"is_front": is_fr,
				"is_driven": is_drv_s
			})
		return

	# Злитий меш 4 коліс у (0,0,0) — розбиваємо по 4 квадрантах із кешуванням ArrayMesh
	var cached: Dictionary = {}
	if _split_wheels_cache.has(model_path):
		cached = _split_wheels_cache[model_path] as Dictionary
	else:
		cached = _build_split_stock_wheels_data(sw_meshes)
		if not cached.is_empty():
			_split_wheels_cache[model_path] = cached

	if cached.is_empty():
		stock_wheels.visible = true
		wheel_list.append(stock_wheels)
		return

	stock_wheels.visible = false
	var centers: Array = cached["centers"] as Array
	var radii: Array = cached["radii"] as Array
	var spin_meshes: Array = cached["spin_meshes"] as Array
	var cal_meshes: Array = cached["cal_meshes"] as Array
	var q_names: Array[String] = ["FL", "FR", "RL", "RR"]

	for q: int in range(4):
		var smesh: ArrayMesh = spin_meshes[q] as ArrayMesh
		if smesh == null or smesh.get_surface_count() == 0:
			continue
		var c_pos: Vector3 = centers[q] as Vector3
		var rad: float = maxf(0.18, float(radii[q]))
		var is_front_q: bool = (q < 2)

		var steer_n: Node3D = Node3D.new()
		steer_n.name = "StockSteer_" + q_names[q]
		steer_n.position = c_pos
		car_root.add_child(steer_n)

		var spin_n: Node3D = Node3D.new()
		spin_n.name = "StockSpin_" + q_names[q]
		steer_n.add_child(spin_n)

		var w_mi: MeshInstance3D = MeshInstance3D.new()
		w_mi.mesh = smesh
		spin_n.add_child(w_mi)

		var cmesh: ArrayMesh = cal_meshes[q] as ArrayMesh
		if cmesh != null and cmesh.get_surface_count() > 0:
			var cal_mi: MeshInstance3D = MeshInstance3D.new()
			cal_mi.mesh = cmesh
			steer_n.add_child(cal_mi)

		wheel_list.append(steer_n)
		_wheel_pivots.append({
			"steer": steer_n,
			"spin": spin_n,
			"radius": rad,
			"is_front": is_front_q,
			"is_driven": not is_front_q
		})

func _build_split_stock_wheels_data(sw_meshes: Array[MeshInstance3D]) -> Dictionary:
	var q_min: Array[Vector3] = [
		Vector3(999.0, 999.0, 999.0),
		Vector3(999.0, 999.0, 999.0),
		Vector3(999.0, 999.0, 999.0),
		Vector3(999.0, 999.0, 999.0)
	]
	var q_max: Array[Vector3] = [
		Vector3(-999.0, -999.0, -999.0),
		Vector3(-999.0, -999.0, -999.0),
		Vector3(-999.0, -999.0, -999.0),
		Vector3(-999.0, -999.0, -999.0)
	]
	var q_has: Array[bool] = [false, false, false, false]
	var entries: Array[Dictionary] = []

	for mi: MeshInstance3D in sw_meshes:
		if mi.mesh == null:
			continue
		var xf: Transform3D = Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != car_root:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var nrm_basis: Basis = xf.basis.orthonormalized()

		for s: int in range(mi.mesh.get_surface_count()):
			var arrs: Array = mi.mesh.surface_get_arrays(s)
			if arrs.size() <= Mesh.ARRAY_VERTEX:
				continue
			var v_var: Variant = arrs[Mesh.ARRAY_VERTEX]
			if not (v_var is PackedVector3Array):
				continue
			var verts: PackedVector3Array = v_var as PackedVector3Array
			if verts.size() < 3:
				continue

			var has_nrm: bool = arrs.size() > Mesh.ARRAY_NORMAL and (arrs[Mesh.ARRAY_NORMAL] is PackedVector3Array)
			var norms: PackedVector3Array = (arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array) if has_nrm else PackedVector3Array()
			if has_nrm and norms.size() != verts.size():
				has_nrm = false

			var has_idx: bool = arrs.size() > Mesh.ARRAY_INDEX and (arrs[Mesh.ARRAY_INDEX] is PackedInt32Array)
			var indices: PackedInt32Array = (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array) if has_idx else PackedInt32Array()
			if has_idx and indices.size() < 3:
				has_idx = false

			var act_mat: Material = mi.get_active_material(s)
			var m_name: String = act_mat.resource_name if act_mat != null else ""
			var is_caliper: bool = m_name.begins_with("caliper")

			var q_verts: Array[PackedVector3Array] = [
				PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()
			]
			var q_norms: Array[PackedVector3Array] = [
				PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()
			]

			var tri_limit: int = (indices.size() - 2) if has_idx else (verts.size() - 2)
			var t: int = 0
			while t < tri_limit:
				var i0: int = indices[t] if has_idx else t
				var i1: int = indices[t + 1] if has_idx else (t + 1)
				var i2: int = indices[t + 2] if has_idx else (t + 2)
				t += 3

				var p0: Vector3 = xf * verts[i0]
				var p1: Vector3 = xf * verts[i1]
				var p2: Vector3 = xf * verts[i2]
				var cen: Vector3 = (p0 + p1 + p2) * 0.3333333
				var q: int = (0 if cen.x >= 0.0 else 1) + (0 if cen.z >= 0.0 else 2)

				q_verts[q].append(p0)
				q_verts[q].append(p1)
				q_verts[q].append(p2)
				if has_nrm:
					q_norms[q].append(nrm_basis * norms[i0])
					q_norms[q].append(nrm_basis * norms[i1])
					q_norms[q].append(nrm_basis * norms[i2])

				if not is_caliper:
					q_has[q] = true
					q_min[q] = Vector3(
						minf(q_min[q].x, minf(p0.x, minf(p1.x, p2.x))),
						minf(q_min[q].y, minf(p0.y, minf(p1.y, p2.y))),
						minf(q_min[q].z, minf(p0.z, minf(p1.z, p2.z)))
					)
					q_max[q] = Vector3(
						maxf(q_max[q].x, maxf(p0.x, maxf(p1.x, p2.x))),
						maxf(q_max[q].y, maxf(p0.y, maxf(p1.y, p2.y))),
						maxf(q_max[q].z, maxf(p0.z, maxf(p1.z, p2.z)))
					)

			entries.append({
				"mat": act_mat,
				"caliper": is_caliper,
				"has_nrm": has_nrm,
				"qv": q_verts,
				"qn": q_norms
			})

	if not (q_has[0] or q_has[1] or q_has[2] or q_has[3]):
		return {}

	var centers_out: Array[Vector3] = []
	var radii_out: Array[float] = []
	var spin_out: Array[ArrayMesh] = []
	var cal_out: Array[ArrayMesh] = []

	for q: int in range(4):
		var c_q: Vector3 = (q_min[q] + q_max[q]) * 0.5 if q_has[q] else Vector3.ZERO
		var r_q: float = maxf(0.18, (q_max[q].y - q_min[q].y) * 0.5) if q_has[q] else 0.32
		var sm: ArrayMesh = ArrayMesh.new()
		var cm: ArrayMesh = ArrayMesh.new()

		for ent: Dictionary in entries:
			var qv_list: Array = ent["qv"] as Array
			var pv_src: PackedVector3Array = qv_list[q] as PackedVector3Array
			if pv_src.size() < 3:
				continue
			var pv: PackedVector3Array = pv_src.duplicate()
			for vi: int in range(pv.size()):
				pv[vi] = pv[vi] - c_q

			var s_arr: Array = []
			s_arr.resize(Mesh.ARRAY_MAX)
			s_arr[Mesh.ARRAY_VERTEX] = pv
			if bool(ent["has_nrm"]):
				var qn_list: Array = ent["qn"] as Array
				s_arr[Mesh.ARRAY_NORMAL] = qn_list[q] as PackedVector3Array

			var dst_mesh: ArrayMesh = cm if bool(ent["caliper"]) else sm
			var s_idx: int = dst_mesh.get_surface_count()
			dst_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s_arr)
			var m_ref: Material = ent["mat"] as Material
			if m_ref != null:
				dst_mesh.surface_set_material(s_idx, m_ref)

		centers_out.append(c_q)
		radii_out.append(r_q)
		spin_out.append(sm)
		cal_out.append(cm)

	return {
		"centers": centers_out,
		"radii": radii_out,
		"spin_meshes": spin_out,
		"cal_meshes": cal_out
	}

func spin_wheels(delta: float, speed_mps: float, wheelspin: float = 0.0, steer_angle: float = 0.0) -> void:
	var clamped_steer: float = clampf(steer_angle, -0.55, 0.55)
	var slip_extra_mps: float = maxf(0.0, wheelspin) * 14.0
	for item: Dictionary in _wheel_pivots:
		var spin_n: Node3D = item["spin"] as Node3D
		if spin_n == null or not is_instance_valid(spin_n):
			continue
		if bool(item["is_front"]):
			var steer_n: Node3D = item["steer"] as Node3D
			if steer_n != null and is_instance_valid(steer_n):
				steer_n.rotation.y = clamped_steer
		var rad: float = maxf(0.18, float(item["radius"]))
		var eff_mps: float = speed_mps + (slip_extra_mps if bool(item["is_driven"]) else 0.0)
		spin_n.rotation.x = wrapf(spin_n.rotation.x + (eff_mps / rad) * delta, -TAU, TAU)
	_step_visual_effects(delta)

func spin_wheels_step(speed_mps: float, slip_ratio: float, delta: float) -> void:
	spin_wheels(delta, speed_mps, slip_ratio, 0.0)

func _step_visual_effects(delta: float) -> void:
	if _blob_shadow != null and is_instance_valid(_blob_shadow):
		_blob_shadow.rotation.x = -rotation.x
		_blob_shadow.position.y = maxf(-0.35, 0.008 - position.y)

	if _backfire_timer > 0.0:
		_backfire_timer = maxf(0.0, _backfire_timer - delta)
		if _backfire_timer <= 0.0 and not _nos_active:
			_refresh_flame_visibility()

	if _nos_active or _backfire_timer > 0.0:
		_flame_phase += delta * 46.0
		var flick: float = 0.88 + 0.34 * absf(sin(_flame_phase))
		var len_mul: float = flick * (1.22 if _nos_active else 0.85)
		for i: int in range(_nos_flames.size()):
			var f: MeshInstance3D = _nos_flames[i]
			if is_instance_valid(f):
				f.scale = Vector3(1.0, len_mul, 1.0)
		for j: int in range(_nos_cores.size()):
			var c: MeshInstance3D = _nos_cores[j]
			if is_instance_valid(c):
				c.scale = Vector3(1.0, len_mul * 0.78, 1.0)
		for k: int in range(_hood_flames.size()):
			var hf: MeshInstance3D = _hood_flames[k]
			if is_instance_valid(hf):
				hf.scale = Vector3(1.0, len_mul * 0.92, 1.0)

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

func _enhance_node_materials(root: Node) -> void:
	var mlist: Array[MeshInstance3D] = []
	_collect_meshes(root, mlist)
	if not mlist.is_empty():
		_enhance_materials(mlist)

func _configure_paint_finish(mat: StandardMaterial3D, base_col: Color, finish: String) -> void:
	mat.albedo_color = base_col
	mat.roughness_texture = null
	mat.uv1_triplanar = true
	if finish == "matte":
		mat.metallic = 0.08
		mat.roughness = 0.68
		mat.clearcoat_enabled = false
		mat.uv1_scale = Vector3(4.0, 4.0, 4.0)
		mat.albedo_texture = _noise_tex("paint_flake", 0.92, 1.0, 0.25)
	elif finish == "gloss":
		mat.metallic = 0.06
		mat.roughness = 0.10
		mat.clearcoat_enabled = true
		mat.clearcoat = 1.0
		mat.clearcoat_roughness = 0.03
		mat.albedo_texture = null
	elif finish == "pearl":
		mat.albedo_color = base_col.lerp(Color(0.95, 0.92, 1.0), 0.16)
		mat.metallic = 0.68
		mat.roughness = 0.14
		mat.clearcoat_enabled = true
		mat.clearcoat = 1.0
		mat.clearcoat_roughness = 0.04
		mat.uv1_scale = Vector3(5.0, 5.0, 5.0)
		mat.albedo_texture = _noise_tex("paint_flake", 0.90, 1.0, 0.30)
	elif finish == "chrome":
		mat.albedo_color = base_col.lerp(Color(0.92, 0.95, 0.98), 0.55)
		mat.metallic = 0.98
		mat.roughness = 0.05
		mat.clearcoat_enabled = true
		mat.clearcoat = 1.0
		mat.clearcoat_roughness = 0.02
		mat.albedo_texture = null
	elif finish == "carbon":
		mat.albedo_color = base_col.lerp(Color(0.14, 0.15, 0.17), 0.72)
		mat.metallic = 0.26
		mat.roughness = 0.22
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.90
		mat.clearcoat_roughness = 0.08
		mat.uv1_scale = Vector3(2.4, 2.4, 2.4)
		mat.albedo_texture = _carbon_tex()
	else:
		mat.metallic = 0.55
		mat.roughness = 0.16
		mat.clearcoat_enabled = true
		mat.clearcoat = 1.0
		mat.clearcoat_roughness = 0.06
		mat.uv1_scale = Vector3(3.5, 3.5, 3.5)
		mat.albedo_texture = _noise_tex("paint_flake", 0.94, 1.0, 0.22)

func _get_body_paint_material() -> StandardMaterial3D:
	var pcol: Color = Color(0.8, 0.12, 0.12)
	if _current_specs.get("paint_color") is Color:
		pcol = _current_specs["paint_color"] as Color
	var finish: String = str(_current_specs.get("paint_finish", "metallic"))
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_configure_paint_finish(m, pcol, finish)
	return m

func _apply_material_styling(all_meshes: Array[MeshInstance3D]) -> void:
	var paint_idx: int = int(_current_specs.get("paint_idx", 0))
	var finish: String = str(_current_specs.get("paint_finish", "metallic"))
	var has_custom_col: bool = paint_idx > 0 and (_current_specs.get("paint_color") is Color)
	var pcol: Color = (_current_specs["paint_color"] as Color) if has_custom_col else Color.WHITE
	var tint_val: float = clampf(float(_current_specs.get("window_tint", 0.75)), 0.0, 0.90)
	var has_hl_col: bool = _current_specs.get("headlight_color") is Color
	var hl_col: Color = (_current_specs["headlight_color"] as Color) if has_hl_col else Color(0.86, 0.95, 1.0)
	var has_cal_col: bool = _current_specs.get("caliper_color") is Color
	var cal_col: Color = (_current_specs["caliper_color"] as Color) if has_cal_col else Color(0.86, 0.10, 0.08)

	for mi: MeshInstance3D in all_meshes:
		if mi.mesh == null:
			continue
		var is_body_mi: bool = body_meshes.has(mi)
		for surf_i: int in range(mi.mesh.get_surface_count()):
			var orig_mat: Material = mi.get_active_material(surf_i)
			if not (orig_mat is StandardMaterial3D):
				continue
			var std_mat: StandardMaterial3D = orig_mat as StandardMaterial3D
			var mname: String = std_mat.resource_name
			if is_body_mi and (mname.begins_with("paint_") or surf_i == 0):
				if has_custom_col or finish != "metallic":
					var new_p: StandardMaterial3D = std_mat.duplicate() as StandardMaterial3D
					if new_p != null:
						var base_c: Color = pcol if has_custom_col else std_mat.albedo_color
						_configure_paint_finish(new_p, base_c, finish)
						mi.set_surface_override_material(surf_i, new_p)
			elif mname == "glass_tint":
				var new_g: StandardMaterial3D = std_mat.duplicate() as StandardMaterial3D
				if new_g != null:
					var alpha_g: float = lerpf(0.20, 0.94, tint_val / 0.90)
					var lum_g: float = lerpf(0.16, 0.015, tint_val / 0.90)
					new_g.albedo_color = Color(lum_g, lum_g * 1.15, lum_g * 1.35, alpha_g)
					new_g.albedo_texture = null
					new_g.roughness_texture = null
					new_g.uv1_triplanar = false
					new_g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					new_g.cull_mode = BaseMaterial3D.CULL_BACK
					mi.set_surface_override_material(surf_i, new_g)
			elif mname == "headlight" and has_hl_col:
				var new_h: StandardMaterial3D = std_mat.duplicate() as StandardMaterial3D
				if new_h != null:
					new_h.albedo_color = hl_col.lerp(Color.WHITE, 0.35)
					new_h.emission_enabled = true
					new_h.emission = hl_col
					new_h.emission_energy_multiplier = 4.0
					mi.set_surface_override_material(surf_i, new_h)
			elif mname.begins_with("caliper") and has_cal_col:
				var new_c: StandardMaterial3D = std_mat.duplicate() as StandardMaterial3D
				if new_c != null:
					new_c.albedo_color = cal_col
					mi.set_surface_override_material(surf_i, new_c)

func _build_procedural_rim_wheels(style_id: int, dtrain: String, wheel_list: Array[Node3D]) -> void:
	var tire_mat: StandardMaterial3D = StandardMaterial3D.new()
	tire_mat.resource_name = "rubber_tire"
	_style_material(tire_mat)

	var chrome_mat: StandardMaterial3D = StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.90, 0.92, 0.96)
	chrome_mat.metallic = 0.96
	chrome_mat.roughness = 0.10

	var spoke_mat: StandardMaterial3D = StandardMaterial3D.new()
	spoke_mat.metallic = 0.90
	spoke_mat.roughness = 0.16
	if style_id == 1:
		spoke_mat.albedo_color = Color(0.88, 0.90, 0.94)
	elif style_id == 2:
		spoke_mat.albedo_color = Color(0.24, 0.26, 0.30)
	elif style_id == 3:
		spoke_mat.albedo_color = Color(0.72, 0.52, 0.22)
	else:
		spoke_mat.albedo_color = Color(0.10, 0.11, 0.13)

	var disc_mat: StandardMaterial3D = StandardMaterial3D.new()
	disc_mat.albedo_color = Color(0.62, 0.65, 0.70)
	disc_mat.metallic = 0.88
	disc_mat.roughness = 0.24

	var cal_col: Color = Color(0.86, 0.10, 0.08)
	if _current_specs.get("caliper_color") is Color:
		cal_col = _current_specs["caliper_color"] as Color
	var cal_mat: StandardMaterial3D = StandardMaterial3D.new()
	cal_mat.albedo_color = cal_col
	cal_mat.metallic = 0.42
	cal_mat.roughness = 0.20

	var mounts_cfg: Array[Dictionary] = [
		{"m": "Mount_Wheel_FL", "front": true,  "side": 1.0},
		{"m": "Mount_Wheel_FR", "front": true,  "side": -1.0},
		{"m": "Mount_Wheel_RL", "front": false, "side": 1.0},
		{"m": "Mount_Wheel_RR", "front": false, "side": -1.0}
	]
	for mc: Dictionary in mounts_cfg:
		var m_name: String = str(mc["m"])
		var is_front: bool = bool(mc["front"])
		var side_s: float = float(mc["side"])
		var marker: Node3D = _find_mount(m_name)
		if marker == null:
			continue
		var rad: float = maxf(0.22, marker.position.y)
		var width: float = (0.17 if is_front else 0.34) if style_id == 4 else (0.24 if is_front else 0.28)
		var rim_r: float = rad * (0.54 if style_id == 4 else 0.64)
		var is_drv: bool = (is_front if dtrain == "FWD" else (true if dtrain == "AWD" else not is_front))

		var steer_n: Node3D = Node3D.new()
		steer_n.name = "ProcSteer_" + m_name
		steer_n.position = marker.position
		car_root.add_child(steer_n)

		var spin_n: Node3D = Node3D.new()
		spin_n.name = "ProcSpin_" + m_name
		steer_n.add_child(spin_n)

		# Шина (зовнішній протектор + 2 боковини)
		var tread_mi: MeshInstance3D = MeshInstance3D.new()
		var tread_cyl: CylinderMesh = CylinderMesh.new()
		tread_cyl.top_radius = rad
		tread_cyl.bottom_radius = rad
		tread_cyl.height = width
		tread_cyl.radial_segments = 24
		tread_cyl.rings = 1
		tread_mi.mesh = tread_cyl
		tread_mi.material_override = tire_mat
		tread_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		spin_n.add_child(tread_mi)

		# Полірована полиця обода
		var barrel_mi: MeshInstance3D = MeshInstance3D.new()
		var barrel_cyl: CylinderMesh = CylinderMesh.new()
		barrel_cyl.top_radius = rim_r
		barrel_cyl.bottom_radius = rim_r
		barrel_cyl.height = width * 1.02
		barrel_cyl.radial_segments = 22
		barrel_cyl.rings = 1
		barrel_mi.mesh = barrel_cyl
		barrel_mi.material_override = chrome_mat
		barrel_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		spin_n.add_child(barrel_mi)

		# Внутрішній темний барабан + гальмівний диск
		var hub_mi: MeshInstance3D = MeshInstance3D.new()
		var hub_cyl: CylinderMesh = CylinderMesh.new()
		hub_cyl.top_radius = rim_r * 0.26
		hub_cyl.bottom_radius = rim_r * 0.26
		hub_cyl.height = width * 1.05
		hub_cyl.radial_segments = 12
		hub_mi.mesh = hub_cyl
		hub_mi.material_override = spoke_mat
		hub_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		spin_n.add_child(hub_mi)

		var disc_mi: MeshInstance3D = MeshInstance3D.new()
		var disc_cyl: CylinderMesh = CylinderMesh.new()
		disc_cyl.top_radius = rim_r * 0.74
		disc_cyl.bottom_radius = rim_r * 0.74
		disc_cyl.height = 0.024
		disc_cyl.radial_segments = 18
		disc_mi.mesh = disc_cyl
		disc_mi.material_override = disc_mat
		disc_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		disc_mi.position = Vector3(side_s * width * 0.10, 0.0, 0.0)
		spin_n.add_child(disc_mi)

		# Нерухомий супорт на поворотному кулаці
		var cal_mi: MeshInstance3D = MeshInstance3D.new()
		var cal_bm: BoxMesh = BoxMesh.new()
		cal_bm.size = Vector3(0.05, rim_r * 0.36, rim_r * 0.24)
		cal_mi.mesh = cal_bm
		cal_mi.material_override = cal_mat
		cal_mi.position = Vector3(side_s * width * 0.14, rim_r * 0.28, -rim_r * 0.36)
		steer_n.add_child(cal_mi)

		# Процедурні спиці під обраний стиль
		var face_x: float = side_s * width * 0.44
		var n_spokes: int = 8 if style_id == 1 else (5 if (style_id == 2 or style_id == 4) else 6)
		var sp_thick: float = 0.036 if style_id == 4 else (0.026 if style_id == 3 else 0.020)
		for si: int in range(n_spokes):
			var ang: float = (TAU * float(si)) / float(n_spokes)
			var sp_mi: MeshInstance3D = MeshInstance3D.new()
			var sp_bm: BoxMesh = BoxMesh.new()
			sp_bm.size = Vector3(0.022, rim_r * 0.78, sp_thick)
			sp_mi.mesh = sp_bm
			sp_mi.material_override = chrome_mat if style_id == 1 else spoke_mat
			sp_mi.position = Vector3(face_x, cos(ang) * rim_r * 0.48, sin(ang) * rim_r * 0.48)
			sp_mi.rotation.x = -ang
			spin_n.add_child(sp_mi)

		if style_id == 1:
			# Класичний хромований центральний ковпак
			var cap_mi: MeshInstance3D = MeshInstance3D.new()
			var cap_cyl: CylinderMesh = CylinderMesh.new()
			cap_cyl.top_radius = rim_r * 0.40
			cap_cyl.bottom_radius = rim_r * 0.44
			cap_cyl.height = 0.032
			cap_cyl.radial_segments = 16
			cap_mi.mesh = cap_cyl
			cap_mi.material_override = chrome_mat
			cap_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			cap_mi.position = Vector3(side_s * width * 0.49, 0.0, 0.0)
			spin_n.add_child(cap_mi)

		wheel_list.append(steer_n)
		_wheel_pivots.append({
			"steer": steer_n,
			"spin": spin_n,
			"radius": rad,
			"is_front": is_front,
			"is_driven": is_drv
		})

func _apply_stance_and_camber(ride_h: float, camber_rad: float, static_brakes: Node3D) -> void:
	if absf(ride_h) > 0.0005 and car_root != null:
		car_root.position.y = ride_h
	for item: Dictionary in _wheel_pivots:
		var st_n: Node3D = item["steer"] as Node3D
		if st_n == null or not is_instance_valid(st_n):
			continue
		# Колеса залишаються притиснутими до асфальту Y=0 при заниженні кузова койловерами!
		st_n.position.y -= ride_h
		var side_sign: float = 1.0 if st_n.position.x >= 0.0 else -1.0
		st_n.rotation.z = -side_sign * camber_rad
	if static_brakes != null and static_brakes.visible:
		static_brakes.position.y -= ride_h

func _add_prim_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _add_prim_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _build_aabb_styling_attachments(bb: AABB, model_path: String, specs: Dictionary, ch_list: Array[Node3D]) -> void:
	_styling_root = Node3D.new()
	_styling_root.name = "ProceduralStyling"
	car_root.add_child(_styling_root)

	var is_tf: bool = model_path.contains("top_fuel")
	var min_z: float = bb.position.z
	var max_z: float = bb.position.z + bb.size.z
	var cz: float = bb.position.z + bb.size.z * 0.5
	var w: float = bb.size.x
	var paint_m: StandardMaterial3D = _get_body_paint_material()

	var carb_m: StandardMaterial3D = StandardMaterial3D.new()
	carb_m.resource_name = "carbon"
	carb_m.albedo_color = Color(0.10, 0.11, 0.12)
	_style_material(carb_m)

	var chr_m: StandardMaterial3D = StandardMaterial3D.new()
	chr_m.albedo_color = Color(0.90, 0.93, 0.97)
	chr_m.metallic = 0.96
	chr_m.roughness = 0.09

	var dark_m: StandardMaterial3D = StandardMaterial3D.new()
	dark_m.albedo_color = Color(0.08, 0.09, 0.11)
	dark_m.metallic = 0.35
	dark_m.roughness = 0.48

	var red_m: StandardMaterial3D = StandardMaterial3D.new()
	red_m.albedo_color = Color(0.86, 0.10, 0.08)
	red_m.metallic = 0.35
	red_m.roughness = 0.28

	# 1. Неон під днищем (яскрава емісійна площина + OmniLight3D без тіней)
	var neon_idx: int = int(specs.get("neon_idx", 0))
	if neon_idx > 0 and (specs.get("neon_color") is Color):
		var ncol: Color = specs["neon_color"] as Color
		var nmat: StandardMaterial3D = StandardMaterial3D.new()
		nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		nmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		nmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		nmat.albedo_texture = _blob_shadow_tex()
		nmat.albedo_color = Color(ncol.r, ncol.g, ncol.b, 0.72)
		nmat.emission_enabled = true
		nmat.emission = ncol
		nmat.emission_energy_multiplier = 3.2

		var npm: PlaneMesh = PlaneMesh.new()
		npm.size = Vector2(w * 1.18, bb.size.z * 0.86)
		var nmi: MeshInstance3D = MeshInstance3D.new()
		nmi.mesh = npm
		nmi.material_override = nmat
		nmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ride_off: float = float(specs.get("ride_height", 0.0))
		nmi.position = Vector3(0.0, 0.014 - ride_off, cz)
		_styling_root.add_child(nmi)

		var nlight: OmniLight3D = OmniLight3D.new()
		nlight.shadow_enabled = false
		nlight.light_color = ncol
		nlight.light_energy = 1.65
		nlight.omni_range = maxf(2.6, w * 1.75)
		nlight.position = Vector3(0.0, 0.22, cz)
		_styling_root.add_child(nlight)

	# Оцінка висоти капота та багажника по AABB кузова (працює рівно на всіх 20 авто)
	var eng_m: Node3D = _find_mount("Mount_Engine")
	var hood_y: float = bb.position.y + bb.size.y * 0.62
	var hood_z: float = cz + bb.size.z * 0.27
	if eng_m != null:
		hood_z = eng_m.position.z
		hood_y = clampf(eng_m.position.y + 0.30, bb.position.y + bb.size.y * 0.54, bb.position.y + bb.size.y * 0.74)
	var deck_y: float = bb.position.y + bb.size.y * 0.64
	var deck_z: float = min_z + 0.20

	# 2. Спойлер по AABB (0=Сток, 1=Немає, 2=Дактейл, 3=GT-крило, 4=Драг-крило)
	var sp_style: int = int(specs.get("spoiler_style", 0))
	if not is_tf and sp_style >= 2:
		var sp_node: Node3D = Node3D.new()
		sp_node.name = "ProceduralSpoiler"
		_styling_root.add_child(sp_node)
		if sp_style == 2:
			_add_prim_box(sp_node, Vector3(0.0, deck_y + 0.055, min_z + 0.09), Vector3(w * 0.84, 0.09, 0.17), paint_m, Vector3(-24.0, 0.0, 0.0))
		elif sp_style == 3:
			for sx: float in [-1.0, 1.0]:
				_add_prim_box(sp_node, Vector3(sx * w * 0.28, deck_y + 0.16, deck_z), Vector3(0.028, 0.28, 0.19), dark_m, Vector3(-8.0, 0.0, 0.0))
				_add_prim_box(sp_node, Vector3(sx * w * 0.48, deck_y + 0.30, deck_z - 0.03), Vector3(0.022, 0.15, 0.30), paint_m)
			_add_prim_box(sp_node, Vector3(0.0, deck_y + 0.30, deck_z - 0.03), Vector3(w * 0.96, 0.038, 0.27), carb_m, Vector3(-11.0, 0.0, 0.0))
		elif sp_style == 4:
			_add_prim_box(sp_node, Vector3(0.0, deck_y + 0.045, min_z - 0.16), Vector3(w * 0.86, 0.028, 0.56), carb_m, Vector3(-6.0, 0.0, 0.0))
			for sx: float in [-1.0, 1.0]:
				_add_prim_box(sp_node, Vector3(sx * w * 0.43, deck_y + 0.10, min_z - 0.15), Vector3(0.020, 0.16, 0.58), paint_m)
				_add_prim_cyl(sp_node, Vector3(sx * w * 0.30, deck_y - 0.03, min_z - 0.12), 0.012, 0.012, 0.34, chr_m, Vector3(52.0, 0.0, 0.0), 8)

	# 3. Чарджер з капота (автоматично з'являється, якщо встановлений Компресор)
	if not is_tf and bool(specs.get("hood_charger", false)):
		var blw: Node3D = Node3D.new()
		blw.name = "HoodSupercharger"
		_styling_root.add_child(blw)
		_add_prim_box(blw, Vector3(0.0, hood_y + 0.04, hood_z), Vector3(0.36, 0.11, 0.52), chr_m)
		for rx: float in [-0.11, 0.11]:
			_add_prim_cyl(blw, Vector3(rx, hood_y + 0.08, hood_z), 0.075, 0.075, 0.50, chr_m, Vector3(90.0, 0.0, 0.0), 14)
		# Повітрозабірник Bugcatcher з 3 червоними дросельними заслінками
		_add_prim_box(blw, Vector3(0.0, hood_y + 0.17, hood_z + 0.03), Vector3(0.34, 0.11, 0.34), chr_m)
		_add_prim_box(blw, Vector3(0.0, hood_y + 0.17, hood_z + 0.201), Vector3(0.30, 0.08, 0.015), dark_m)
		for bx: float in [-0.095, 0.0, 0.095]:
			_add_prim_cyl(blw, Vector3(bx, hood_y + 0.17, hood_z + 0.208), 0.036, 0.036, 0.016, red_m, Vector3(90.0, 0.0, 0.0), 12)
		# Ремінний шків спереду
		_add_prim_cyl(blw, Vector3(0.0, hood_y + 0.06, hood_z + 0.29), 0.065, 0.065, 0.04, dark_m, Vector3(90.0, 0.0, 0.0), 14)

	# 4. Вихлоп у капот (Hood Exit) + труби та полум'я/іскри при перемиканнях і 2-Step
	if not is_tf and bool(specs.get("hood_exit", false)):
		var hex_n: Node3D = Node3D.new()
		hex_n.name = "HoodExitExhaust"
		_styling_root.add_child(hex_n)
		var hz_pipe: float = hood_z + (0.28 if hood_z >= 0.0 else -0.18)
		var bf_mat: StandardMaterial3D = _get_flame_mat("bf_outer", Color(1.0, 0.44, 0.08, 0.90), 4.8)
		for sx: float in [-1.0, 1.0]:
			var px: float = sx * w * 0.20
			_add_prim_cyl(hex_n, Vector3(px, hood_y + 0.015, hz_pipe), 0.058, 0.062, 0.02, dark_m, Vector3.ZERO, 12)
			_add_prim_cyl(hex_n, Vector3(px, hood_y + 0.055, hz_pipe), 0.042, 0.040, 0.13, chr_m, Vector3(-16.0, 0.0, -sx * 8.0), 12)
			var hcone: MeshInstance3D = _add_prim_cyl(hex_n, Vector3(px, hood_y + 0.26, hz_pipe - 0.05), 0.008, 0.058, 0.42, bf_mat, Vector3(-16.0, 0.0, -sx * 8.0), 10)
			hcone.visible = false
			_hood_flames.append(hcone)

		_hood_particles = GPUParticles3D.new()
		_hood_particles.amount = GameManager.get_particle_amount(8)
		_hood_particles.lifetime = 0.22
		_hood_particles.one_shot = true
		_hood_particles.explosiveness = 0.92
		_hood_particles.emitting = false
		_hood_particles.position = Vector3(0.0, hood_y + 0.12, hz_pipe)
		var hpmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
		hpmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		hpmat.emission_box_extents = Vector3(w * 0.22, 0.02, 0.03)
		hpmat.direction = Vector3(0.0, 1.0, -0.35)
		hpmat.spread = 24.0
		hpmat.initial_velocity_min = 5.0
		hpmat.initial_velocity_max = 11.0
		hpmat.gravity = Vector3(0.0, -5.0, 0.0)
		hpmat.scale_min = 0.5
		hpmat.scale_max = 1.1
		_hood_particles.process_material = hpmat
		var hqm: QuadMesh = QuadMesh.new()
		hqm.size = Vector2(0.065, 0.065)
		var hsmat: StandardMaterial3D = _get_flame_mat("spark_quad", Color(1.0, 0.58, 0.14, 0.92), 4.5)
		hsmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		hqm.material = hsmat
		_hood_particles.draw_pass_1 = hqm
		add_child(_hood_particles)

	# 5. Процедурний Вілі-бар по AABB (трубчаста рамка з роликами ззаду)
	if bool(specs.get("wheelie_bar", false)):
		var wb_root: Node3D = Node3D.new()
		wb_root.name = "ProceduralWheelieBar"
		_styling_root.add_child(wb_root)
		var ride_off_w: float = float(specs.get("ride_height", 0.0))
		var y_ground: float = 0.055 - ride_off_w
		var y_axle: float = maxf(y_ground + 0.14, bb.position.y + 0.12)
		var z_start: float = min_z + 0.14
		var bar_len: float = 1.05
		var z_end: float = min_z - bar_len
		var z_mid: float = (z_start + z_end) * 0.5
		for sx: float in [-1.0, 1.0]:
			var rx_b: float = sx * 0.24
			# Нижня та верхня хромовані тяги ферми
			_add_prim_cyl(wb_root, Vector3(rx_b, (y_axle + y_ground) * 0.5 - 0.04, z_mid), 0.014, 0.014, bar_len + 0.16, chr_m, Vector3(84.0, 0.0, 0.0), 8)
			_add_prim_cyl(wb_root, Vector3(rx_b, (y_axle + y_ground) * 0.5 + 0.05, z_mid), 0.013, 0.013, bar_len + 0.18, chr_m, Vector3(77.0, 0.0, 0.0), 8)
			# Опорне коліщатко
			_add_prim_cyl(wb_root, Vector3(rx_b, y_ground, z_end), 0.055, 0.055, 0.036, dark_m, Vector3(0.0, 0.0, 90.0), 14)
			_add_prim_cyl(wb_root, Vector3(rx_b, y_ground, z_end), 0.028, 0.028, 0.042, red_m, Vector3(0.0, 0.0, 90.0), 10)
		# Поперечна розпірка
		_add_prim_cyl(wb_root, Vector3(0.0, y_ground + 0.04, z_end + 0.18), 0.013, 0.013, 0.48, chr_m, Vector3(0.0, 0.0, 90.0), 8)
		ch_list.append(wb_root)

	# 6. Процедурний Гальмівний парашут по AABB (сумка на кормі + купол, що розкривається на 260+ км/год)
	if bool(specs.get("parachute", false)):
		var pr_root: Node3D = Node3D.new()
		pr_root.name = "ProceduralParachute"
		var py: float = bb.position.y + bb.size.y * 0.46
		if is_tf:
			py = 0.62
		pr_root.position = Vector3(0.0, py, min_z - 0.10)
		_styling_root.add_child(pr_root)
		# Кронштейн + пак-сумка парашута з червоними стропами
		_add_prim_cyl(pr_root, Vector3(0.0, -0.04, 0.08), 0.016, 0.016, 0.18, chr_m, Vector3(75.0, 0.0, 0.0), 8)
		_add_prim_box(pr_root, Vector3(0.0, 0.02, -0.02), Vector3(0.28, 0.24, 0.20), carb_m, Vector3(-10.0, 0.0, 0.0))
		_add_prim_box(pr_root, Vector3(0.0, 0.02, -0.122), Vector3(0.26, 0.045, 0.015), red_m)
		_add_prim_box(pr_root, Vector3(0.0, 0.02, -0.122), Vector3(0.045, 0.22, 0.015), red_m)
		_create_deployable_parachute(pr_root)
		ch_list.append(pr_root)

func _update_internal_part_visibility(xray_on: bool, highlight_category: String) -> void:
	var inspecting_internals: bool = xray_on and ENGINE_INTERNAL_CATS.has(highlight_category)
	for emi: MeshInstance3D in engine_shell_meshes:
		if is_instance_valid(emi):
			emi.material_override = _xray_mat if inspecting_internals else null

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
	if _filler_root != null and is_instance_valid(_filler_root):
		_filler_root.visible = not enabled
	if _styling_root != null and is_instance_valid(_styling_root):
		_styling_root.visible = (not enabled) or highlight_category == "chassis"

	for cat_key: Variant in part_nodes.keys():
		var cat: String = str(cat_key)
		var is_hl: bool = enabled and (cat == highlight_category)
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

# ---------- Вихлоп: NOS-полум'я + відстріли Backfire ----------
static func _get_flame_mat(key: String, col: Color, energy: float) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = Color(col.r, col.g, col.b)
	mat.emission_energy_multiplier = energy
	_mat_cache[key] = mat
	return mat

func _create_nos_flames(bb: AABB) -> void:
	var m_wb: Node3D = _find_mount("Mount_WheelieBar")
	var base_z: float = bb.position.z - 0.12 if bb.size.length() > 0.2 else (m_wb.position.z - 0.15 if m_wb != null else -2.2)
	var nos_outer: StandardMaterial3D = _get_flame_mat("nos_outer", Color(0.18, 0.68, 1.0, 0.85), 4.2)
	var core_mat: StandardMaterial3D = _get_flame_mat("flame_core", Color(0.88, 0.96, 1.0, 0.95), 5.0)
	var x_offsets: Array[float] = [-0.42, 0.42]
	for sx: float in x_offsets:
		var cone: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.006
		cyl.bottom_radius = 0.072
		cyl.height = 0.82
		cyl.radial_segments = 10
		cyl.rings = 1
		cone.mesh = cyl
		cone.material_override = nos_outer
		cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		cone.position = Vector3(sx, 0.28, base_z - 0.36)
		cone.visible = false
		add_child(cone)
		_nos_flames.append(cone)

		var core: MeshInstance3D = MeshInstance3D.new()
		var ccyl: CylinderMesh = CylinderMesh.new()
		ccyl.top_radius = 0.004
		ccyl.bottom_radius = 0.036
		ccyl.height = 0.48
		ccyl.radial_segments = 8
		ccyl.rings = 1
		core.mesh = ccyl
		core.material_override = core_mat
		core.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		core.position = Vector3(sx, 0.28, base_z - 0.22)
		core.visible = false
		add_child(core)
		_nos_cores.append(core)

	# Легкі іскри відстрілу вихлопу (GPUParticles3D, 4-8 частинок, one_shot)
	_backfire_particles = GPUParticles3D.new()
	_backfire_particles.amount = GameManager.get_particle_amount(8)
	_backfire_particles.lifetime = 0.24
	_backfire_particles.one_shot = true
	_backfire_particles.explosiveness = 0.92
	_backfire_particles.emitting = false
	_backfire_particles.position = Vector3(0.0, 0.28, base_z - 0.12)

	var pmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.44, 0.03, 0.03)
	pmat.direction = Vector3(0.0, 0.15, -1.0)
	pmat.spread = 22.0
	pmat.initial_velocity_min = 6.0
	pmat.initial_velocity_max = 13.0
	pmat.gravity = Vector3(0.0, -4.0, 0.0)
	pmat.scale_min = 0.5
	pmat.scale_max = 1.2
	_backfire_particles.process_material = pmat

	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.07, 0.07)
	var smat: StandardMaterial3D = _get_flame_mat("spark_quad", Color(1.0, 0.58, 0.14, 0.92), 4.5)
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = smat
	_backfire_particles.draw_pass_1 = qm
	add_child(_backfire_particles)

func _refresh_flame_visibility() -> void:
	var show_any: bool = _nos_active or _backfire_timer > 0.0
	var has_hood_ex: bool = not _hood_flames.is_empty()
	var show_rear: bool = show_any and (not has_hood_ex or _nos_active)
	var outer_mat: StandardMaterial3D = _get_flame_mat("nos_outer", Color(0.18, 0.68, 1.0, 0.85), 4.2) if _nos_active else _get_flame_mat("bf_outer", Color(1.0, 0.44, 0.08, 0.90), 4.8)
	for f: MeshInstance3D in _nos_flames:
		if is_instance_valid(f):
			f.visible = show_rear
			if show_rear:
				f.material_override = outer_mat
	for c: MeshInstance3D in _nos_cores:
		if is_instance_valid(c):
			c.visible = show_rear
	for hf: MeshInstance3D in _hood_flames:
		if is_instance_valid(hf):
			hf.visible = show_any
			if show_any:
				hf.material_override = outer_mat

func set_nos_flames(active: bool) -> void:
	if _nos_active == active:
		return
	_nos_active = active
	_refresh_flame_visibility()

func trigger_backfire(duration: float = 0.14) -> void:
	_backfire_timer = maxf(_backfire_timer, duration)
	_refresh_flame_visibility()
	if not _hood_flames.is_empty() and _hood_particles != null and is_instance_valid(_hood_particles):
		_hood_particles.restart()
	elif _backfire_particles != null and is_instance_valid(_backfire_particles):
		_backfire_particles.restart()

# ---------- Контактна тінь під днищем та нічні конуси фар ----------
static func _blob_shadow_tex() -> Texture2D:
	if _tex_cache.has("blob_shadow"):
		return _tex_cache["blob_shadow"] as Texture2D
	var img: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in range(128):
		var ny: float = (float(y) / 127.0) * 2.0 - 1.0
		for x: int in range(128):
			var nx: float = (float(x) / 127.0) * 2.0 - 1.0
			# Супер-плавний прямокутно-овальний профіль під днищем авто без різких країв
			var dx: float = pow(absf(nx), 2.4)
			var dy: float = pow(absf(ny), 3.2)
			var falloff: float = clampf(1.0 - (dx + dy), 0.0, 1.0)
			var a: float = pow(falloff, 1.55) * 0.84
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["blob_shadow"] = tex
	return tex

static func _beam_cone_tex() -> Texture2D:
	if _tex_cache.has("beam_cone"):
		return _tex_cache["beam_cone"] as Texture2D
	var img: Image = Image.create(16, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		# У CylinderMesh UV.y йде вздовж висоти конуса (від фари до далекого краю)
		var v: float = float(y) / 63.0
		var fade_len: float = pow(clampf(1.0 - v, 0.0, 1.0), 1.8) * smoothstep(0.0, 0.10, v)
		for x: int in range(16):
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, fade_len * 0.22))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["beam_cone"] = tex
	return tex

func _create_blob_shadow(bb: AABB) -> void:
	if bb.size.length() < 0.1:
		return
	var mat: StandardMaterial3D = null
	if _mat_cache.has("blob_shadow_mat"):
		mat = _mat_cache["blob_shadow_mat"] as StandardMaterial3D
	else:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = _blob_shadow_tex()
		mat.cull_mode = BaseMaterial3D.CULL_BACK
		_mat_cache["blob_shadow_mat"] = mat

	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(bb.size.x * 1.24, bb.size.z * 1.12)
	_blob_shadow = MeshInstance3D.new()
	_blob_shadow.name = "ContactShadow"
	_blob_shadow.mesh = pm
	_blob_shadow.material_override = mat
	_blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cz: float = bb.position.z + bb.size.z * 0.5
	_blob_shadow.position = Vector3(0.0, 0.008, cz)
	add_child(_blob_shadow)

func _create_headlight_beams(bb: AABB, model_path: String) -> void:
	if bb.size.length() < 0.1:
		return
	_headlight_root = Node3D.new()
	_headlight_root.name = "NightHeadlights"
	_headlight_root.visible = false
	car_root.add_child(_headlight_root)

	var hl_col: Color = Color(0.84, 0.94, 1.0)
	if _current_specs.get("headlight_color") is Color:
		hl_col = _current_specs["headlight_color"] as Color

	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bmat.albedo_texture = _beam_cone_tex()
	bmat.albedo_color = hl_col
	bmat.emission_enabled = true
	bmat.emission = hl_col
	bmat.emission_energy_multiplier = 1.6

	var front_z: float = bb.position.z + bb.size.z
	var half_x: float = 0.16 if model_path.contains("top_fuel") else (bb.size.x * 0.31)
	var lens_y: float = 0.36 if model_path.contains("top_fuel") else 0.62
	var cone_len: float = 6.4

	for sx: float in [-1.0, 1.0]:
		var cone_mi: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.82
		cm.height = cone_len
		cm.radial_segments = 10
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		cone_mi.mesh = cm
		cone_mi.material_override = bmat
		cone_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone_mi.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
		cone_mi.position = Vector3(sx * half_x, lens_y - 0.30, front_z + cone_len * 0.48)
		_headlight_root.add_child(cone_mi)

	_headlight_spot = SpotLight3D.new()
	_headlight_spot.shadow_enabled = false
	_headlight_spot.light_color = hl_col
	_headlight_spot.light_energy = 2.1
	_headlight_spot.spot_range = 28.0
	_headlight_spot.spot_angle = 32.0
	_headlight_spot.rotation_degrees = Vector3(-7.0, 180.0, 0.0)
	_headlight_spot.position = Vector3(0.0, lens_y + 0.08, front_z + 0.15)
	_headlight_spot.visible = false
	_headlight_root.add_child(_headlight_spot)

func set_night_headlights(enabled: bool, with_spot: bool = false) -> void:
	_night_lights_on = enabled
	_night_spot_on = with_spot
	if _headlight_root != null and is_instance_valid(_headlight_root):
		_headlight_root.visible = enabled
	if _headlight_spot != null and is_instance_valid(_headlight_spot):
		_headlight_spot.visible = enabled and with_spot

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


# ---------- Процедурні текстури та автомобільні PBR-матеріали ----------
static func _noise_tex(key: String, lo: float, hi: float, freq: float) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = freq
	fn.seed = key.hash() % 10000
	var img: Image = fn.get_seamless_image(128, 128)
	for y: int in range(128):
		for x: int in range(128):
			var v: float = img.get_pixel(x, y).r
			var g: float = lerpf(lo, hi, v)
			img.set_pixel(x, y, Color(g, g, g, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func _carbon_tex() -> Texture2D:
	if _tex_cache.has("carbon"):
		return _tex_cache["carbon"] as Texture2D
	var img: Image = Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y: int in range(128):
		for x: int in range(128):
			var cx: int = ((x + y) / 8) % 2
			var cy: int = ((x - y + 128) / 8) % 2
			var g: float = 0.30 if (cx + cy) % 2 == 0 else 0.62
			img.set_pixel(x, y, Color(g, g, g, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["carbon"] = tex
	return tex

func _style_material(m: StandardMaterial3D) -> void:
	var n: String = m.resource_name
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	if n.begins_with("paint_"):
		m.metallic = 0.55
		m.roughness = 0.16
		m.roughness_texture = null
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.06
		m.uv1_scale = Vector3(3.5, 3.5, 3.5)
		m.albedo_texture = _noise_tex("paint_flake", 0.94, 1.0, 0.22)
	elif n == "chrome" or n.begins_with("rim_") or n == "exhaust_tip" or n == "stainless_exhaust" or n == "billet_alu" or n == "titanium_blue" or n == "gold_cad" or n == "gold_anodized":
		m.metallic = 0.95
		m.roughness = 0.12
		m.albedo_texture = null
		m.uv1_triplanar = false
	elif n.begins_with("caliper_"):
		m.metallic = 0.42
		m.roughness = 0.20
		m.clearcoat_enabled = true
		m.clearcoat = 0.75
		m.clearcoat_roughness = 0.08
		m.albedo_texture = null
		m.uv1_triplanar = false
	elif n == "brake_disc":
		m.metallic = 0.88
		m.roughness = 0.22
		m.albedo_texture = null
		m.uv1_triplanar = false
	elif n == "headlight":
		m.albedo_color = Color(0.92, 0.97, 1.0)
		m.roughness = 0.08
		m.emission_enabled = true
		m.emission = Color(0.82, 0.94, 1.0)
		m.emission_energy_multiplier = 4.0
		m.albedo_texture = null
		m.uv1_triplanar = false
	elif n == "taillight":
		m.albedo_color = Color(0.95, 0.06, 0.05)
		m.roughness = 0.10
		m.emission_enabled = true
		m.emission = Color(1.0, 0.08, 0.05)
		m.emission_energy_multiplier = 3.0
		m.albedo_texture = null
		m.uv1_triplanar = false
	elif n == "amber_light":
		m.albedo_color = Color(1.0, 0.56, 0.08)
		m.roughness = 0.14
		m.emission_enabled = true
		m.emission = Color(1.0, 0.50, 0.05)
		m.emission_energy_multiplier = 2.0
		m.albedo_texture = null
		m.uv1_triplanar = false
	elif n == "gauge_glow":
		m.emission_enabled = true
		m.emission = Color(1.0, 0.46, 0.10)
		m.emission_energy_multiplier = 2.2
		m.albedo_texture = null
		m.uv1_triplanar = false
	elif n == "carbon":
		m.metallic = 0.22
		m.roughness = 0.24
		m.clearcoat_enabled = true
		m.clearcoat = 0.85
		m.clearcoat_roughness = 0.10
		m.uv1_scale = Vector3(2.0, 2.0, 2.0)
		m.albedo_texture = _carbon_tex()
	elif n == "rubber_tire" or n == "rubber_seal" or n == "rubber_belt":
		m.albedo_color = Color(0.07, 0.07, 0.08)
		m.roughness = 0.85
		m.metallic = 0.04
		m.uv1_scale = Vector3(3.5, 3.5, 3.5)
		m.albedo_texture = _noise_tex("rubber_fine", 0.84, 1.0, 0.35)
	elif n == "interior_dark" or n.begins_with("seat_"):
		m.roughness = 0.88
		m.uv1_scale = Vector3(3.0, 3.0, 3.0)
		m.albedo_texture = _noise_tex("interior", 0.68, 1.0, 0.3)
	elif n == "chassis_steel" or n == "dark_trim" or n == "cast_alu":
		m.metallic = 0.45 if n != "dark_trim" else 0.18
		m.roughness = 0.42 if n != "dark_trim" else 0.52
		m.uv1_scale = Vector3(2.0, 2.0, 2.0)
		m.albedo_texture = _noise_tex("metal", 0.78, 1.0, 0.2)
	elif n == "glass_tint":
		m.albedo_texture = null
		m.roughness_texture = null
		m.uv1_triplanar = false
		m.albedo_color = Color(0.03, 0.04, 0.06, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.06
		m.metallic = 0.25
		m.cull_mode = BaseMaterial3D.CULL_BACK

func _enhance_materials(meshes: Array[MeshInstance3D]) -> void:
	var done: Dictionary = {}
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		for i: int in range(mi.mesh.get_surface_count()):
			var src: Material = mi.mesh.surface_get_material(i)
			if not (src is StandardMaterial3D):
				continue
			var dup: StandardMaterial3D = null
			if done.has(src):
				dup = done[src] as StandardMaterial3D
			else:
				dup = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				if dup == null:
					continue
				dup.resource_name = (src as StandardMaterial3D).resource_name
				_style_material(dup)
				done[src] = dup
			mi.set_surface_override_material(i, dup)

# ---------- Темний «наповнювач» кузова ----------
func _mesh_aabb_in_root(mi: MeshInstance3D) -> AABB:
	var xf: Transform3D = Transform3D.IDENTITY
	var n: Node = mi
	while n != null and n != car_root:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf * mi.get_aabb()

func _add_filler_box(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_filler_root.add_child(mi)

func _build_filler(body_node: Node, model_path: String) -> AABB:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(body_node, meshes)
	if meshes.is_empty():
		return AABB(Vector3(-0.9, 0.0, -2.1), Vector3(1.8, 1.3, 4.2))
	var bb: AABB = _mesh_aabb_in_root(meshes[0])
	for k: int in range(1, meshes.size()):
		bb = bb.merge(_mesh_aabb_in_root(meshes[k]))
	_filler_root = Node3D.new()
	_filler_root.name = "BodyFiller"
	car_root.add_child(_filler_root)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.07, 0.08)
	mat.roughness = 0.92
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_triplanar = true
	mat.albedo_texture = _noise_tex("interior", 0.65, 1.0, 0.3)
	var minp: Vector3 = bb.position
	var maxp: Vector3 = bb.position + bb.size
	var cz: float = (minp.z + maxp.z) * 0.5
	var floor_y: float = minp.y + 0.08
	if model_path.contains("top_fuel"):
		_add_filler_box(Vector3(0.0, 0.16, cz * 0.8), Vector3(0.32, 0.04, bb.size.z * 0.68), mat)
		return bb
	var w: float = bb.size.x
	_add_filler_box(Vector3(0.0, floor_y, cz), Vector3(w * 0.68, 0.035, bb.size.z * 0.72), mat)
	var eng: Node3D = _find_mount("Mount_Engine")
	if eng != null:
		var fz: float = eng.position.z - 0.56 if eng.position.z >= 0.0 else eng.position.z + 0.56
		_add_filler_box(Vector3(0.0, floor_y + 0.14, fz), Vector3(w * 0.60, 0.26, 0.04), mat)
	for wn: String in ["Mount_Wheel_FL", "Mount_Wheel_FR", "Mount_Wheel_RL", "Mount_Wheel_RR"]:
		var wm: Node3D = _find_mount(wn)
		if wm == null:
			continue
		var sx: float = 1.0 if wm.position.x > 0.0 else -1.0
		var wx: float = wm.position.x - sx * 0.30
		_add_filler_box(Vector3(wx, wm.position.y * 0.92, wm.position.z), Vector3(0.04, 0.26, 0.62), mat)
	_add_filler_box(Vector3(0.0, floor_y + 0.10, minp.z + bb.size.z * 0.18), Vector3(w * 0.62, 0.18, bb.size.z * 0.14), mat)
	return bb
