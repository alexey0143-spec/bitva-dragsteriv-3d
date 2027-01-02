extends Node3D
class_name CarAssembler3D

const XRAY_SHADER: Shader = preload("res://shaders/xray_body.gdshader")
const HIGHLIGHT_SHADER: Shader = preload("res://shaders/highlight_part.gdshader")

const WHEEL_SLICK_PATH: String = "res://models/parts/wheel_drag_slick.glb"
const WHEEL_SKINNY_PATH: String = "res://models/parts/wheel_front_skinny.glb"
const WHEELIE_BAR_PATH: String = "res://models/parts/chassis_wheelie_bar.glb"
const PARACHUTE_PATH: String = "res://models/parts/chassis_parachute.glb"

const ENGINE_INTERNAL_CATS: Array[String] = ["pistons", "valves", "block"]
const CAR_YAW_OVERRIDES: Dictionary = {}

var car_root: Node3D = null
var _model_wrapper: Node3D = null
var body_meshes: Array[MeshInstance3D] = []
var shell_meshes: Array[MeshInstance3D] = []
var _all_car_meshes: Array[MeshInstance3D] = []
var _saved_mat_overrides: Array[Material] = []
var _saved_cast_shadows: Array[int] = []
var engine_shell_meshes: Array[MeshInstance3D] = []
var part_nodes: Dictionary = {}
var wheel_nodes: Array[Node3D] = []
var _wheel_pivots: Array[Dictionary] = []

var _xray_mat: StandardMaterial3D
var _highlight_mat: ShaderMaterial
var _current_specs: Dictionary = {}
var _xray_active: bool = false
var _is_native_kit: bool = false
var _is_detailed_glb: bool = false
var _is_fallback_car: bool = false
var _paint_targets: Array[Dictionary] = []
var _paint_targets_built: bool = false
var _orig_surface_mats: Dictionary = {}
var _orig_surface_overrides: Dictionary = {}
var _filler_root: Node3D = null
var _internal_bay_root: Node3D = null
var _blob_shadow: MeshInstance3D = null
var _headlight_root: Node3D = null
var _headlight_spot: SpotLight3D = null
var _night_lights_on: bool = false
var _night_spot_on: bool = false
var _highlight_cat: String = ""

var _parachute_canopy: Node3D = null
var _gt_wing_pivot: Node3D = null
var _rear_axle_z: float = -1.25
var _wheelie_stop_rad: float = 0.075
var _nos_flames: Array[MeshInstance3D] = []
var _nos_cores: Array[MeshInstance3D] = []
var _hood_flames: Array[MeshInstance3D] = []
var _backfire_particles: GPUParticles3D = null
var _hood_particles: GPUParticles3D = null
var _styling_root: Node3D = null
var _nos_active: bool = false
var _backfire_timer: float = 0.0
var _flame_phase: float = 0.0

var _loaded_model_path: String = ""
var _cached_body_bb: AABB = AABB()
var _cached_fx_list: Array[MeshInstance3D] = []
var _cached_stock_wheels: Node3D = null
var _cached_static_brakes: Node3D = null
var _mounted_parts: Array[Node3D] = []
var _xray_lights: Array[OmniLight3D] = []
var _applied_ride_h: float = 0.0
var _last_wheel_sig: String = ""

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _split_wheels_cache: Dictionary = {}

static func _get_xray_mat() -> StandardMaterial3D:
	if _mat_cache.has("xray_glass"):
		return _mat_cache["xray_glass"] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.16, 0.58, 0.95, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_cache["xray_glass"] = m
	return m

func _init() -> void:
	_xray_mat = _get_xray_mat()
	_highlight_mat = ShaderMaterial.new()
	_highlight_mat.shader = HIGHLIGHT_SHADER

func _disable_shadows(root_n: Node) -> void:
	if root_n == null:
		return
	var mlist: Array[MeshInstance3D] = []
	_collect_meshes(root_n, mlist)
	for mi: MeshInstance3D in mlist:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED

func _collect_valid_meshes(root_n: Node, out: Array[MeshInstance3D]) -> void:
	if root_n == null:
		return
	if root_n is Node3D and not (root_n as Node3D).visible:
		return
	if root_n is MeshInstance3D:
		var mi: MeshInstance3D = root_n as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var b: AABB = mi.mesh.get_aabb()
			if b.size.length() > 0.00001 and is_finite(b.size.x) and is_finite(b.size.y) and is_finite(b.size.z):
				out.append(mi)
	for c: Node in root_n.get_children():
		_collect_valid_meshes(c, out)

func _is_scene_backdrop_name(nm: String) -> bool:
	var lo: String = nm.to_lower()
	if lo.contains("brake"):
		return false
	return (
		lo.contains("plane") or lo.contains("floor") or lo.contains("ground")
		or lo.contains("circle") or lo.contains("podium") or lo.contains("platform")
		or lo.contains("stage") or lo.contains("backdrop") or lo.contains("shadow")
		or lo.contains("studio") or lo.contains("environment") or lo.contains("turntable")
	)

func _has_backdrop_ancestor(mi: MeshInstance3D, wrapper: Node3D) -> bool:
	var cur: Node = mi
	while cur != null and cur != wrapper:
		if _is_scene_backdrop_name(cur.name):
			return true
		cur = cur.get_parent()
	return false

func _filter_backdrop_meshes(raw_meshes: Array[MeshInstance3D], wrapper: Node3D) -> Array[MeshInstance3D]:
	var pass1: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in raw_meshes:
		if _has_backdrop_ancestor(mi, wrapper):
			mi.visible = false
		else:
			pass1.append(mi)
	if pass1.size() <= 1:
		return pass1 if not pass1.is_empty() else raw_meshes

	var boxes: Array[AABB] = []
	var non_flat_spans: Array[float] = []
	var has_nf: bool = false
	var nf_bb: AABB = AABB()
	for mi2: MeshInstance3D in pass1:
		var b: AABB = _compute_relative_xf(mi2, wrapper) * mi2.mesh.get_aabb()
		boxes.append(b)
		var max_xz: float = maxf(b.size.x, b.size.z)
		if max_xz > 0.0001 and b.size.y >= max_xz * 0.04:
			non_flat_spans.append(max_xz)
			if not has_nf:
				nf_bb = b
				has_nf = true
			else:
				nf_bb = nf_bb.merge(b)

	if not has_nf:
		return pass1

	var nf_max_xz: float = maxf(nf_bb.size.x, nf_bb.size.z)
	var nf_min_y: float = nf_bb.position.y
	var nf_h: float = maxf(nf_bb.size.y, 0.001)
	var kept: Array[MeshInstance3D] = []
	for i: int in range(pass1.size()):
		var mi_k: MeshInstance3D = pass1[i]
		var bk: AABB = boxes[i]
		var mxz: float = maxf(bk.size.x, bk.size.z)
		var is_flat: bool = (mxz > 0.0001 and bk.size.y < mxz * 0.04)
		var is_huge_base: bool = is_flat and (mxz > nf_max_xz * 1.15)
		var is_under_wheels: bool = is_flat and (bk.end.y <= nf_min_y + nf_h * 0.06) and (mxz > nf_max_xz * 0.72)
		if is_huge_base or is_under_wheels:
			mi_k.visible = false
		else:
			kept.append(mi_k)
	return kept if not kept.is_empty() else pass1

func _compute_relative_xf(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xf: Transform3D = Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf

func _compute_meshes_aabb_in(meshes: Array[MeshInstance3D], ancestor: Node3D) -> AABB:
	var has_any: bool = false
	var merged: AABB = AABB()
	var boxes: Array[AABB] = []
	var diags: Array[float] = []
	for mi: MeshInstance3D in meshes:
		if mi == null or not is_instance_valid(mi) or mi.mesh == null:
			continue
		var xf: Transform3D = _compute_relative_xf(mi, ancestor)
		var b: AABB = xf * mi.mesh.get_aabb()
		var d: float = b.size.length()
		if d <= 0.00001 or not is_finite(d):
			continue
		boxes.append(b)
		diags.append(d)
	if boxes.is_empty():
		return AABB()
	# Відсікаємо екстремальні викиди (>15x медіани діагоналі), якщо мешів достатньо
	var max_allowed: float = 1e20
	if diags.size() >= 6:
		var sorted_d: Array[float] = diags.duplicate()
		sorted_d.sort()
		var med: float = sorted_d[int(sorted_d.size() / 2)]
		if med > 0.0001:
			max_allowed = med * 18.0
	for i: int in range(boxes.size()):
		if diags[i] > max_allowed:
			continue
		if not has_any:
			merged = boxes[i]
			has_any = true
		else:
			merged = merged.merge(boxes[i])
	if not has_any:
		merged = boxes[0]
		for j: int in range(1, boxes.size()):
			merged = merged.merge(boxes[j])
	return merged

func _build_procedural_fallback_body(parent: Node3D, specs: Dictionary) -> void:
	var pcol: Color = Color(0.82, 0.14, 0.12)
	if specs.get("paint_color") is Color:
		pcol = specs["paint_color"] as Color
	var paint_m: StandardMaterial3D = StandardMaterial3D.new()
	paint_m.resource_name = "paint_fallback"
	paint_m.albedo_color = pcol
	paint_m.metallic = 0.55
	paint_m.roughness = 0.20
	paint_m.clearcoat_enabled = true
	paint_m.clearcoat = 0.90
	var glass_m: StandardMaterial3D = StandardMaterial3D.new()
	glass_m.resource_name = "glass_tint"
	glass_m.albedo_color = Color(0.04, 0.06, 0.09, 0.85)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.roughness = 0.08
	glass_m.metallic = 0.25
	var dark_m: StandardMaterial3D = _get_shared_mat("dark")
	var is_tf: bool = str(specs.get("car_model", "")).contains("top_fuel")
	var body_len: float = 6.4 if is_tf else 4.5
	var body_w: float = 1.45 if is_tf else 1.88
	var b_node: Node3D = Node3D.new()
	b_node.name = "BodyShell"
	parent.add_child(b_node)
	_add_prim_box(b_node, Vector3(0.0, 0.56, 0.0), Vector3(body_w, 0.52, body_len), paint_m)
	_add_prim_box(b_node, Vector3(0.0, 1.02, -0.18), Vector3(body_w * 0.78, 0.44, body_len * 0.44), paint_m)
	_add_prim_box(b_node, Vector3(0.0, 1.02, -0.18), Vector3(body_w * 0.80, 0.34, body_len * 0.40), glass_m)
	_add_prim_box(b_node, Vector3(0.0, 0.32, body_len * 0.49), Vector3(body_w * 0.96, 0.22, 0.14), dark_m)
	_add_prim_box(b_node, Vector3(0.0, 0.34, -body_len * 0.49), Vector3(body_w * 0.96, 0.24, 0.14), dark_m)
	var wx: float = body_w * 0.44
	var wz_f: float = body_len * 0.31
	var wz_r: float = -body_len * 0.30
	var mounts: Array = [
		["Mount_Wheel_FL", Vector3(wx, 0.33, wz_f)],
		["Mount_Wheel_FR", Vector3(-wx, 0.33, wz_f)],
		["Mount_Wheel_RL", Vector3(wx, 0.34, wz_r)],
		["Mount_Wheel_RR", Vector3(-wx, 0.34, wz_r)],
		["Mount_Engine", Vector3(0.0, 0.55, body_len * 0.26)]
	]
	for mv: Variant in mounts:
		var md: Array = mv as Array
		var m_n: Node3D = Node3D.new()
		m_n.name = str(md[0])
		m_n.position = md[1] as Vector3
		parent.add_child(m_n)

func build_car(specs: Dictionary) -> void:
	var model_path: String = str(specs.get("car_model", "res://models/cars/car_01_vaz_2107.glb"))
	if car_root != null and is_instance_valid(car_root) and _loaded_model_path == model_path:
		_rebuild_dynamic_mods(specs)
		return

	_current_specs = specs
	_loaded_model_path = model_path
	_last_wheel_sig = ""
	_applied_ride_h = 0.0
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	body_meshes.clear()
	shell_meshes.clear()
	_all_car_meshes.clear()
	_saved_mat_overrides.clear()
	_saved_cast_shadows.clear()
	engine_shell_meshes.clear()
	part_nodes.clear()
	wheel_nodes.clear()
	_wheel_pivots.clear()
	_mounted_parts.clear()
	_xray_lights.clear()
	_cached_fx_list.clear()
	_nos_flames.clear()
	_nos_cores.clear()
	_hood_flames.clear()
	_backfire_particles = null
	_hood_particles = null
	_styling_root = null
	_internal_bay_root = null
	_nos_active = false
	_backfire_timer = 0.0
	_parachute_canopy = null
	_gt_wing_pivot = null
	_filler_root = null
	_blob_shadow = null
	_headlight_root = null
	_headlight_spot = null
	_cached_stock_wheels = null
	_cached_static_brakes = null
	_model_wrapper = null
	_is_native_kit = false
	_is_detailed_glb = false
	_is_fallback_car = false
	_paint_targets.clear()
	_paint_targets_built = false
	_orig_surface_mats.clear()
	_orig_surface_overrides.clear()
	car_root = null

	car_root = Node3D.new()
	car_root.name = "CarRoot"
	add_child(car_root)

	_model_wrapper = Node3D.new()
	_model_wrapper.name = "ModelWrapper"
	car_root.add_child(_model_wrapper)

	var glb_inst: Node3D = _instantiate_glb(model_path)
	var raw_meshes: Array[MeshInstance3D] = []
	var raw_bb: AABB = AABB()
	if glb_inst != null:
		_model_wrapper.add_child(glb_inst)
		_collect_valid_meshes(_model_wrapper, raw_meshes)
		var is_native_pre: bool = (_model_wrapper.find_child("BodyShell", true, false) != null and _model_wrapper.find_child("Mount_Wheel_FL", true, false) != null)
		if not is_native_pre and not raw_meshes.is_empty():
			raw_meshes = _filter_backdrop_meshes(raw_meshes, _model_wrapper)
		if not raw_meshes.is_empty():
			raw_bb = _compute_meshes_aabb_in(raw_meshes, _model_wrapper)

	if glb_inst == null or raw_meshes.is_empty() or raw_bb.size.length() < 0.0001:
		push_warning("Broken/empty GLB: " + model_path)
		if glb_inst != null and is_instance_valid(glb_inst):
			glb_inst.queue_free()
		_is_fallback_car = true
		_build_procedural_fallback_body(_model_wrapper, specs)
		raw_meshes.clear()
		_collect_valid_meshes(_model_wrapper, raw_meshes)
		raw_bb = _compute_meshes_aabb_in(raw_meshes, _model_wrapper)

	# Авто-орієнтація: якщо довжина по X > Z (боком), повертаємо на 90°; +180° для Hellcat + CAR_YAW_OVERRIDES
	var car_id: String = str(specs.get("car_id", ""))
	var is_tf: bool = model_path.contains("top_fuel") or car_id == "top_fuel"
	var body_node: Node = _model_wrapper.find_child("BodyShell", true, false)
	var is_native_kit: bool = (body_node != null and _model_wrapper.find_child("Mount_Wheel_FL", true, false) != null)
	_is_native_kit = is_native_kit
	if raw_bb.size.x > raw_bb.size.z * 1.05:
		_model_wrapper.rotation_degrees.y += 90.0
	if CAR_YAW_OVERRIDES.has(car_id):
		_model_wrapper.rotation_degrees.y += float(CAR_YAW_OVERRIDES[car_id])
	elif (not is_native_kit) and (not _is_fallback_car) and (car_id.to_lower().contains("hellcat") or model_path.to_lower().contains("hellcat")):
		_model_wrapper.rotation_degrees.y += 180.0

	# Авто-масштаб і посадка на підлогу (center.x=0, center.z=0, min_y=0.0)
	var oriented_bb: AABB = _compute_meshes_aabb_in(raw_meshes, car_root)
	if not is_native_kit and not _is_fallback_car:
		var target_len: float = 6.5 if is_tf else 4.6
		var cur_len: float = maxf(oriented_bb.size.z, 0.00001)
		var sf: float = clampf(target_len / cur_len, 0.00001, 100000.0)
		_model_wrapper.scale = Vector3(sf, sf, sf)
	var scaled_bb: AABB = _compute_meshes_aabb_in(raw_meshes, car_root)
	if not is_native_kit and not _is_fallback_car:
		var cx: float = scaled_bb.position.x + scaled_bb.size.x * 0.5
		var cz: float = scaled_bb.position.z + scaled_bb.size.z * 0.5
		var min_y: float = scaled_bb.position.y
		_model_wrapper.position -= Vector3(cx, min_y, cz)
		scaled_bb = _compute_meshes_aabb_in(raw_meshes, car_root)

	_cached_body_bb = scaled_bb if scaled_bb.size.length() > 0.2 else AABB(Vector3(-0.95, 0.0, -2.2), Vector3(1.9, 1.35, 4.4))
	_is_detailed_glb = (not _is_fallback_car) and (raw_meshes.size() > 3)

	var glass_node: Node = _model_wrapper.find_child("Glass", true, false)
	var trim_node: Node = _model_wrapper.find_child("Trim", true, false)
	var interior_node: Node = _model_wrapper.find_child("Interior", true, false)
	_cached_stock_wheels = _model_wrapper.find_child("Wheels_Stock", true, false) as Node3D
	_cached_static_brakes = _model_wrapper.find_child("Brakes_Static", true, false) as Node3D

	if (_is_native_kit or _is_fallback_car) and body_node != null:
		_collect_meshes(body_node, body_meshes)
		_collect_meshes(body_node, shell_meshes)
		_collect_meshes(glass_node, shell_meshes)
		_collect_meshes(trim_node, shell_meshes)
		_disable_shadows(interior_node)
		_collect_meshes(body_node, _cached_fx_list)
		_collect_meshes(interior_node, _cached_fx_list)
		_collect_meshes(trim_node, _cached_fx_list)
		_collect_meshes(glass_node, _cached_fx_list)
		_collect_meshes(_cached_static_brakes, _cached_fx_list)
		_enhance_materials(_cached_fx_list)
		_cache_original_surface_materials(_cached_fx_list)
		_cached_body_bb = _build_filler(body_node, model_path)
	else:
		for mi_ext: MeshInstance3D in raw_meshes:
			mi_ext.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			_cached_fx_list.append(mi_ext)
		_cache_original_surface_materials(_cached_fx_list)

	# Повний список мешів авто та їхніх оригінальних material_override для чистого X-Ray
	_all_car_meshes.clear()
	_saved_mat_overrides.clear()
	_saved_cast_shadows.clear()
	_collect_valid_meshes(_model_wrapper, _all_car_meshes)
	for mi_all: MeshInstance3D in _all_car_meshes:
		_saved_mat_overrides.append(mi_all.material_override)
		_saved_cast_shadows.append(int(mi_all.cast_shadow))

	_create_blob_shadow(_cached_body_bb)
	_create_headlight_beams(_cached_body_bb, model_path)
	_create_xray_lights(_cached_body_bb)
	_create_nos_flames(_cached_body_bb)
	_rebuild_dynamic_mods(specs)

func _create_xray_lights(_bb: AABB) -> void:
	_xray_lights.clear()

func update_styling_live(specs: Dictionary) -> void:
	if car_root == null or not is_instance_valid(car_root):
		return
	_current_specs = specs
	if not _cached_fx_list.is_empty():
		_apply_material_styling(_cached_fx_list)
	var ride_h: float = float(specs.get("ride_height", 0.0))
	var camber_rad: float = deg_to_rad(float(specs.get("camber_deg", 0.0)))
	_apply_stance_and_camber(ride_h, camber_rad, _cached_static_brakes)

func _rebuild_dynamic_mods(specs: Dictionary) -> void:
	_current_specs = specs
	var model_path: String = _loaded_model_path
	var body_bb: AABB = _cached_body_bb

	# Clear previous dynamic mounted parts
	for mp: Node3D in _mounted_parts:
		if mp != null and is_instance_valid(mp):
			mp.queue_free()
	_mounted_parts.clear()
	engine_shell_meshes.clear()
	if _styling_root != null and is_instance_valid(_styling_root):
		_styling_root.queue_free()
	_styling_root = null
	_internal_bay_root = null
	_gt_wing_pivot = null
	_parachute_canopy = null
	_hood_flames.clear()
	if _hood_particles != null and is_instance_valid(_hood_particles):
		_hood_particles.queue_free()
	_hood_particles = null

	var eng_scale: float = float(specs.get("eng_scale", 0.85))
	var eng_path: String = str(specs.get("engine_model", ""))
	if not eng_path.is_empty():
		var m_eng: Node3D = _mount_part("Mount_Engine", eng_path, Vector3.ONE * eng_scale)
		if m_eng != null:
			_collect_meshes(m_eng, engine_shell_meshes)
			_enhance_node_materials(m_eng)
			_disable_shadows(m_eng)
			_mounted_parts.append(m_eng)

	var pis_path: String = str(specs.get("pistons_model", ""))
	if not pis_path.is_empty():
		var m_pis: Node3D = _mount_part("Mount_Engine", pis_path, Vector3.ONE * (eng_scale * 0.96))
		if m_pis != null:
			_enhance_node_materials(m_pis)
			_disable_shadows(m_pis)
			part_nodes["pistons"] = [m_pis]
			_mounted_parts.append(m_pis)

	var val_path: String = str(specs.get("valves_model", ""))
	if not val_path.is_empty():
		var m_val: Node3D = _mount_part("Mount_Engine", val_path, Vector3.ONE * (eng_scale * 0.98))
		if m_val != null:
			_enhance_node_materials(m_val)
			_disable_shadows(m_val)
			part_nodes["valves"] = [m_val]
			_mounted_parts.append(m_val)

	var blk_path: String = str(specs.get("block_model", ""))
	if not blk_path.is_empty():
		var m_blk: Node3D = _mount_part("Mount_Engine", blk_path, Vector3.ONE * (eng_scale * 1.01))
		if m_blk != null:
			_enhance_node_materials(m_blk)
			_disable_shadows(m_blk)
			part_nodes["block"] = [m_blk]
			_mounted_parts.append(m_blk)

	var trb_path: String = str(specs.get("turbo_model", ""))
	if not trb_path.is_empty():
		var trb_mount: String = str(specs.get("turbo_mount", "Mount_Turbo"))
		var trb_s: float = eng_scale * (0.95 if trb_mount == "Mount_Blower" else 0.84)
		var m_trb: Node3D = _mount_part(trb_mount, trb_path, Vector3.ONE * trb_s)
		if m_trb != null:
			_enhance_node_materials(m_trb)
			_disable_shadows(m_trb)
			part_nodes["turbo"] = [m_trb]
			_mounted_parts.append(m_trb)

	var nos_path: String = str(specs.get("nos_model", ""))
	if not nos_path.is_empty():
		var m_nos: Node3D = _mount_part("Mount_NOS", nos_path, Vector3.ONE * 0.90)
		if m_nos != null:
			_enhance_node_materials(m_nos)
			_disable_shadows(m_nos)
			part_nodes["nos"] = [m_nos]
			_mounted_parts.append(m_nos)

	var gb_path: String = str(specs.get("gearbox_model", ""))
	if not gb_path.is_empty():
		var m_gb: Node3D = _mount_part("Mount_Gearbox", gb_path, Vector3.ONE * eng_scale)
		if m_gb != null:
			_enhance_node_materials(m_gb)
			_disable_shadows(m_gb)
			part_nodes["gearbox"] = [m_gb]
			_mounted_parts.append(m_gb)

	# Колеса: для детального .glb (>3 мешів) використовуємо рідні колеса з півотами, не спавнимо другі поверх!
	var use_drag_wheels: bool = bool(specs.get("use_drag_wheels", false)) or bool(specs.get("drag_wheels", false))
	var tire_id: String = str(specs.get("tire_id", "tir_pro" if use_drag_wheels else "tir_street"))
	var rim_style: int = int(specs.get("rim_style", 0))
	var ride_h: float = float(specs.get("ride_height", 0.0))
	var camber_rad: float = deg_to_rad(float(specs.get("camber_deg", 0.0)))
	var dtrain: String = str(specs.get("drivetrain", "RWD"))
	var cal_sig: String = str(specs.get("caliper_idx", 0))
	var w_sig: String = "%d|%s|%s|%s|%s|%s" % [rim_style, str(use_drag_wheels), tire_id, dtrain, cal_sig, str(_is_detailed_glb)]
	if w_sig != _last_wheel_sig:
		_last_wheel_sig = w_sig
		if _is_detailed_glb:
			if wheel_nodes.is_empty():
				_setup_glb_wheel_pivots(_model_wrapper, body_bb, dtrain)
				_paint_targets_built = false
		else:
			if part_nodes.get("tires") is Array:
				for old_w: Variant in (part_nodes["tires"] as Array):
					if old_w is Node3D and is_instance_valid(old_w) and old_w != _cached_stock_wheels:
						(old_w as Node3D).queue_free()
			_wheel_pivots.clear()
			wheel_nodes.clear()
			_applied_ride_h = 0.0
			if car_root != null:
				car_root.position.y = 0.0
			var wheel_list: Array[Node3D] = []
			if _cached_stock_wheels != null:
				_cached_stock_wheels.visible = false
			if _cached_static_brakes != null:
				_cached_static_brakes.visible = false
			var eff_rim: int = rim_style if rim_style > 0 else (4 if use_drag_wheels else 1)
			_build_procedural_rim_wheels(eff_rim, use_drag_wheels, tire_id, dtrain, wheel_list)
			_disable_shadows_list(wheel_list)
			part_nodes["tires"] = wheel_list

	_apply_stance_and_camber(ride_h, camber_rad, _cached_static_brakes)

	var ch_list: Array[Node3D] = []
	_build_aabb_styling_attachments(body_bb, model_path, specs, ch_list)
	_disable_shadows(_styling_root)
	part_nodes["chassis"] = ch_list

	_paint_targets_built = false
	if not _cached_fx_list.is_empty():
		_apply_material_styling(_cached_fx_list)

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

func _is_wheel_node_name(nm: String) -> bool:
	var lo: String = nm.to_lower()
	if lo.contains("steering") or lo.contains("steer") or lo.contains("wheelie") or lo.contains("caliper") or lo.contains("brake") or lo.contains("arch") or lo.contains("fender") or lo.contains("well"):
		return false
	return lo.contains("wheel") or lo.contains("tire") or lo.contains("tyre") or lo.contains("rim") or lo.contains("roda") or lo.contains("pneu") or lo.contains("koleso")

func _find_glb_wheel_meshes_by_name(node: Node, out: Array[MeshInstance3D], in_wheel_branch: bool = false) -> void:
	if node == null:
		return
	if node is Node3D and not (node as Node3D).visible:
		return
	var lo: String = node.name.to_lower()
	if lo.contains("steering") or lo.contains("steer") or lo.contains("wheelie") or lo.contains("caliper") or lo.contains("brake"):
		return
	var is_w: bool = in_wheel_branch or (node != _model_wrapper and _is_wheel_node_name(node.name))
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if is_w and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			out.append(mi)
	for c: Node in node.get_children():
		_find_glb_wheel_meshes_by_name(c, out, is_w)

func _setup_glb_wheel_pivots(wrapper: Node3D, body_bb: AABB, dtrain: String) -> void:
	if wrapper == null or car_root == null:
		return
	wheel_nodes.clear()
	_wheel_pivots.clear()

	var w_meshes: Array[MeshInstance3D] = []
	_find_glb_wheel_meshes_by_name(wrapper, w_meshes, false)

	var max_w_span: float = maxf(0.85, body_bb.size.x * 0.50)
	var max_l_span: float = maxf(1.15, body_bb.size.z * 0.42)
	var filtered: Array[MeshInstance3D] = []
	for wm: MeshInstance3D in w_meshes:
		var b_c: AABB = _compute_meshes_aabb_in([wm], car_root)
		if b_c.size.length() >= 0.05 and b_c.size.x <= max_w_span and b_c.size.z <= max_l_span:
			filtered.append(wm)

	# Геометричний фоллбек, якщо за іменем знайдено менше 2 колісних мешів
	if filtered.size() < 2:
		filtered.clear()
		var all_m: Array[MeshInstance3D] = []
		_collect_valid_meshes(wrapper, all_m)
		var min_abs_x: float = body_bb.size.x * 0.24
		for mi: MeshInstance3D in all_m:
			var b_c: AABB = _compute_meshes_aabb_in([mi], car_root)
			var cen: Vector3 = b_c.position + b_c.size * 0.5
			var max_dim: float = maxf(b_c.size.x, maxf(b_c.size.y, b_c.size.z))
			if b_c.position.y <= 0.25 and b_c.end.y <= 0.98 and absf(cen.x) >= min_abs_x and max_dim >= 0.30 and max_dim <= 0.98:
				filtered.append(mi)

	if filtered.is_empty():
		car_root.set_meta("wheel_pivots", wheel_nodes)
		return

	# Групуємо по 4 кутах (FL, FR, RL, RR)
	var car_cz: float = body_bb.position.z + body_bb.size.z * 0.5
	var corners: Array = [[], [], [], []]
	var corner_names: Array[String] = ["FL", "FR", "RL", "RR"]
	for mi_w: MeshInstance3D in filtered:
		var b_c: AABB = _compute_meshes_aabb_in([mi_w], car_root)
		var cen: Vector3 = b_c.position + b_c.size * 0.5
		var qi: int = (0 if cen.x >= 0.0 else 1) + (0 if cen.z >= car_cz else 2)
		(corners[qi] as Array).append(mi_w)

	for qi: int in range(4):
		var grp: Array = corners[qi] as Array
		if grp.is_empty():
			continue
		var typed_grp: Array[MeshInstance3D] = []
		for mv: Variant in grp:
			if mv is MeshInstance3D:
				typed_grp.append(mv as MeshInstance3D)
		var bb_grp: AABB = _compute_meshes_aabb_in(typed_grp, car_root)
		if bb_grp.size.length() < 0.05:
			continue
		var center_car: Vector3 = bb_grp.position + bb_grp.size * 0.5
		var rad: float = maxf(0.18, bb_grp.size.y * 0.5)
		var is_fr: bool = (qi < 2)
		var is_drv: bool = (is_fr if dtrain == "FWD" else (true if dtrain == "AWD" else not is_fr))

		var pivot: Node3D = Node3D.new()
		pivot.name = "WheelPivot_" + corner_names[qi]
		pivot.position = center_car
		car_root.add_child(pivot)

		for mi_c: MeshInstance3D in typed_grp:
			if is_instance_valid(mi_c) and mi_c.get_parent() != null:
				mi_c.reparent(pivot, true)

		wheel_nodes.append(pivot)
		_wheel_pivots.append({
			"steer": null,
			"spin": pivot,
			"radius": rad,
			"is_front": is_fr,
			"is_driven": is_drv
		})

	car_root.set_meta("wheel_pivots", wheel_nodes)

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
		var ang_delta: float = (eff_mps / rad) * delta
		if item.has("axis"):
			var ax: Vector3 = item["axis"] as Vector3
			spin_n.rotate_object_local(ax, ang_delta)
		else:
			spin_n.rotation.x = wrapf(spin_n.rotation.x + ang_delta, -TAU, TAU)
	_step_visual_effects(delta)

func spin_wheels_step(speed_mps: float, slip_ratio: float, delta: float) -> void:
	spin_wheels(delta, speed_mps, slip_ratio, 0.0)

func _step_visual_effects(delta: float) -> void:
	if _blob_shadow != null and is_instance_valid(_blob_shadow):
		_blob_shadow.rotation.x = -PI * 0.5 - rotation.x
		_blob_shadow.position.y = maxf(-0.35, 0.015 - position.y)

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
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is PackedScene:
			var packed: PackedScene = res as PackedScene
			var inst: Node = packed.instantiate()
			if inst is Node3D:
				return inst as Node3D
			if inst != null:
				inst.queue_free()
	if FileAccess.file_exists(path):
		var buf: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if buf.size() >= 20:
			var doc: GLTFDocument = GLTFDocument.new()
			var state: GLTFState = GLTFState.new()
			if doc.append_from_buffer(buf, "", state) == OK:
				var gen: Node = doc.generate_scene(state)
				if gen is Node3D:
					return gen as Node3D
				if gen != null:
					gen.queue_free()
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

const PAINT_STOP_TOKENS: Dictionary = {
	"wheel": true, "wheels": true, "rim": true, "rims": true, "tire": true, "tyre": true,
	"tires": true, "tyres": true, "rubber": true, "tread": true, "brake": true, "caliper": true,
	"rotor": true, "disc": true, "disk": true, "hub": true, "spoke": true, "lug": true,
	"bolt": true, "nut": true, "koles": true, "koleso": true, "shin": true, "diski": true,
	"glass": true, "window": true, "windshield": true, "windscreen": true, "visor": true,
	"lens": true, "steklo": true,
	"light": true, "lights": true, "lamp": true, "headlight": true, "taillight": true,
	"blinker": true, "signal": true, "led": true, "neon": true, "fara": true, "fonar": true,
	"optic": true, "bulb": true, "fog": true, "reflector": true,
	"interior": true, "interier": true, "int": true, "cabin": true, "cockpit": true,
	"salon": true, "seat": true, "seats": true, "dash": true, "dashboard": true,
	"steering": true, "steer": true, "pedal": true, "gear": true, "shifter": true,
	"console": true, "carpet": true, "floor": true, "headliner": true, "gauge": true,
	"speedo": true, "screen": true, "rollcage": true, "rollbar": true, "cage": true,
	"karkas": true, "tube": true, "tubing": true, "harness": true, "belt": true, "doorcard": true,
	"engine": true, "motor": true, "exhaust": true, "muffler": true, "pipe": true,
	"tailpipe": true, "chassis": true, "frame": true, "underbody": true, "undercarriage": true,
	"under": true, "bottom": true, "suspension": true, "spring": true, "shock": true,
	"axle": true, "radiator": true, "intercooler": true, "grille": true, "grill": true,
	"vent": true, "intake": true, "honeycomb": true, "strut": true, "brace": true,
	"chrome": true, "chrom": true, "hrom": true, "aluminum": true, "steel": true,
	"plastic": true, "trim": true, "molding": true, "seal": true, "gasket": true,
	"wiper": true, "antenna": true, "badge": true, "logo": true, "emblem": true,
	"decal": true, "sticker": true, "plate": true, "license": true, "carbon": true,
	"shadow": true, "plane": true, "ground": true, "backdrop": true
}

const PAINT_BODY_TOKENS: Dictionary = {
	"paint": true, "carpaint": true, "body": true, "bodywork": true, "carbody": true,
	"exterior": true, "ext": true, "shell": true, "kuzov": true, "hood": true,
	"bonnet": true, "door": true, "doors": true, "fender": true, "wing": true,
	"roof": true, "trunk": true, "boot": true, "bumper": true, "skirt": true,
	"spoiler": true, "lip": true, "quarter": true, "primary": true, "clearcoat": true,
	"lacquer": true, "varnish": true
}

func _tokenize_name(t: String) -> Array:
	var out: Array = []
	if t.is_empty():
		return out
	var chunks: Array[String] = []
	var cur: String = ""
	var n: int = t.length()
	for i: int in range(n):
		var code: int = t.unicode_at(i)
		var is_lat_up: bool = (code >= 65 and code <= 90)
		var is_lat_lo: bool = (code >= 97 and code <= 122)
		var is_cyr: bool = (code >= 0x0400 and code <= 0x04FF)
		if is_lat_up or is_lat_lo or is_cyr:
			cur += t[i]
		else:
			if not cur.is_empty():
				chunks.append(cur)
				cur = ""
	if not cur.is_empty():
		chunks.append(cur)

	for ch: String in chunks:
		var clen: int = ch.length()
		var sub_start: int = 0
		var had_split: bool = false
		for j: int in range(1, clen):
			var pc: int = ch.unicode_at(j - 1)
			var cc: int = ch.unicode_at(j)
			var p_lo: bool = (pc >= 97 and pc <= 122) or (pc >= 0x0430 and pc <= 0x044F) or pc == 0x0451 or pc == 0x0454 or pc == 0x0456 or pc == 0x0457
			var p_up: bool = (pc >= 65 and pc <= 90) or (pc >= 0x0410 and pc <= 0x042F) or pc == 0x0401 or pc == 0x0404 or pc == 0x0406 or pc == 0x0407
			var c_up: bool = (cc >= 65 and cc <= 90) or (cc >= 0x0410 and cc <= 0x042F) or cc == 0x0401 or cc == 0x0404 or cc == 0x0406 or cc == 0x0407
			var n_lo: bool = false
			if j + 1 < clen:
				var nc: int = ch.unicode_at(j + 1)
				n_lo = (nc >= 97 and nc <= 122) or (nc >= 0x0430 and nc <= 0x044F) or nc == 0x0451 or nc == 0x0454 or nc == 0x0456 or nc == 0x0457
			if (p_lo and c_up) or (p_up and c_up and n_lo):
				var piece: String = ch.substr(sub_start, j - sub_start).to_lower()
				if not piece.is_empty() and not out.has(piece):
					out.append(piece)
				sub_start = j
				had_split = true
		var tail: String = ch.substr(sub_start, clen - sub_start).to_lower()
		if not tail.is_empty() and not out.has(tail):
			out.append(tail)
		if had_split:
			var whole: String = ch.to_lower()
			if not out.has(whole):
				out.append(whole)
	return out

func _surf_cache_key(mi: MeshInstance3D, surf_i: int) -> String:
	return "%d:%d" % [mi.get_instance_id(), surf_i]

func _cache_original_surface_materials(meshes: Array[MeshInstance3D]) -> void:
	for mi: MeshInstance3D in meshes:
		if mi == null or not is_instance_valid(mi) or mi.mesh == null:
			continue
		var sc: int = mi.mesh.get_surface_count()
		for si: int in range(sc):
			var sk: String = _surf_cache_key(mi, si)
			if not _orig_surface_mats.has(sk):
				_orig_surface_overrides[sk] = mi.get_surface_override_material(si)
				_orig_surface_mats[sk] = mi.get_active_material(si)

func _get_original_surface_mat(mi: MeshInstance3D, surf_i: int) -> Material:
	if mi == null or mi.mesh == null:
		return null
	var sk: String = _surf_cache_key(mi, surf_i)
	if _orig_surface_mats.has(sk):
		return _orig_surface_mats[sk] as Material
	var saved_ov: Material = mi.material_override
	var had_xray_ov: bool = (saved_ov == _xray_mat and _xray_mat != null)
	if had_xray_ov:
		mi.material_override = null
	_orig_surface_overrides[sk] = mi.get_surface_override_material(surf_i)
	var act_m: Material = mi.get_active_material(surf_i)
	if had_xray_ov:
		mi.material_override = saved_ov
	_orig_surface_mats[sk] = act_m
	return act_m

func _get_original_surface_override(mi: MeshInstance3D, surf_i: int) -> Material:
	var sk: String = _surf_cache_key(mi, surf_i)
	if _orig_surface_overrides.has(sk):
		return _orig_surface_overrides[sk] as Material
	return null

func _is_ext_wheel_mesh(mi: MeshInstance3D) -> bool:
	var cur: Node = mi
	while cur != null and cur != car_root:
		if wheel_nodes.has(cur) or _is_wheel_node_name(cur.name):
			return true
		cur = cur.get_parent()
	return false

func _is_ext_glass_target(mi_name: String, mat_name: String, base_mat: BaseMaterial3D) -> bool:
	var toks: Array = _tokenize_name(mi_name + " " + mat_name)
	for tv: Variant in toks:
		var tk: String = str(tv)
		if tk == "glass" or tk == "window" or tk == "windshield" or tk == "windscreen" or tk == "steklo":
			return true
	if base_mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or base_mat.albedo_color.a < 0.92:
		return true
	return false

func _compute_surface_aabb_in_car(mi: MeshInstance3D, surf_idx: int) -> AABB:
	if mi == null or mi.mesh == null or surf_idx < 0 or surf_idx >= mi.mesh.get_surface_count():
		return AABB()
	var xf: Transform3D = _compute_relative_xf(mi, car_root)
	var arrays: Array = mi.mesh.surface_get_arrays(surf_idx)
	if arrays.size() <= Mesh.ARRAY_VERTEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return xf * mi.mesh.get_aabb()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var vcount: int = verts.size()
	if vcount <= 0:
		return AABB()
	var p0: Vector3 = xf * verts[0]
	var mn: Vector3 = p0
	var mx: Vector3 = p0
	var step: int = maxi(1, int(vcount / 4096))
	var vi: int = step
	while vi < vcount:
		var p: Vector3 = xf * verts[vi]
		mn.x = minf(mn.x, p.x)
		mn.y = minf(mn.y, p.y)
		mn.z = minf(mn.z, p.z)
		mx.x = maxf(mx.x, p.x)
		mx.y = maxf(mx.y, p.y)
		mx.z = maxf(mx.z, p.z)
		vi += step
	return AABB(mn, mx - mn)

func _collect_excluded_paint_roots() -> Dictionary:
	var roots: Dictionary = {}
	for wn: Node3D in wheel_nodes:
		if wn != null and is_instance_valid(wn):
			roots[wn.get_instance_id()] = true
	for wp: Dictionary in _wheel_pivots:
		var st_v: Variant = wp.get("steer")
		if st_v is Node and is_instance_valid(st_v):
			roots[(st_v as Node).get_instance_id()] = true
		var sp_v: Variant = wp.get("spin")
		if sp_v is Node and is_instance_valid(sp_v):
			roots[(sp_v as Node).get_instance_id()] = true
	if _cached_stock_wheels != null and is_instance_valid(_cached_stock_wheels):
		roots[_cached_stock_wheels.get_instance_id()] = true
	if _cached_static_brakes != null and is_instance_valid(_cached_static_brakes):
		roots[_cached_static_brakes.get_instance_id()] = true
	for mp: Node3D in _mounted_parts:
		if mp != null and is_instance_valid(mp):
			roots[mp.get_instance_id()] = true
	for emi: MeshInstance3D in engine_shell_meshes:
		if emi != null and is_instance_valid(emi):
			roots[emi.get_instance_id()] = true
	if _internal_bay_root != null and is_instance_valid(_internal_bay_root):
		roots[_internal_bay_root.get_instance_id()] = true
	if _styling_root != null and is_instance_valid(_styling_root):
		roots[_styling_root.get_instance_id()] = true
	if _filler_root != null and is_instance_valid(_filler_root):
		roots[_filler_root.get_instance_id()] = true
	if _blob_shadow != null and is_instance_valid(_blob_shadow):
		roots[_blob_shadow.get_instance_id()] = true
	if _headlight_root != null and is_instance_valid(_headlight_root):
		roots[_headlight_root.get_instance_id()] = true
	for pk_var: Variant in part_nodes.keys():
		var p_val: Variant = part_nodes[pk_var]
		if p_val is Array:
			for pn_var: Variant in (p_val as Array):
				if pn_var is Node and is_instance_valid(pn_var):
					roots[(pn_var as Node).get_instance_id()] = true
	return roots

func _is_in_excluded_paint_hierarchy(mi: MeshInstance3D, excluded_roots: Dictionary) -> bool:
	var cur: Node = mi
	var inside_wrapper: bool = false
	while cur != null and cur != car_root:
		if excluded_roots.has(cur.get_instance_id()):
			return true
		if cur == _model_wrapper:
			inside_wrapper = true
		cur = cur.get_parent()
	return not inside_wrapper

func _find_model_branch_trunk() -> Node:
	var trunk: Node = _model_wrapper
	while trunk != null and trunk.get_child_count() == 1 and not (trunk is MeshInstance3D):
		trunk = trunk.get_child(0)
	return trunk

func _tokens_match_dict(tokens: Array, dict_set: Dictionary) -> bool:
	for tv: Variant in tokens:
		if dict_set.has(str(tv)):
			return true
	return false

func _build_ext_paint_targets(all_meshes: Array[MeshInstance3D]) -> void:
	_paint_targets.clear()
	_paint_targets_built = true
	var excluded_roots: Dictionary = _collect_excluded_paint_roots()
	var model_trunk: Node = _find_model_branch_trunk()

	var car_w: float = maxf(0.5, _cached_body_bb.size.x)
	var car_half_w: float = car_w * 0.5
	var car_h: float = maxf(0.4, _cached_body_bb.size.y)
	var car_l: float = maxf(1.0, _cached_body_bb.size.z)
	var car_min_y: float = _cached_body_bb.position.y
	var car_max_y: float = _cached_body_bb.end.y
	var car_min_z: float = _cached_body_bb.position.z
	var car_max_z: float = _cached_body_bb.end.z

	var candidates: Array[Dictionary] = []

	for mi_chk: MeshInstance3D in all_meshes:
		if mi_chk == null or not is_instance_valid(mi_chk) or mi_chk.mesh == null or not mi_chk.visible:
			continue
		if _is_in_excluded_paint_hierarchy(mi_chk, excluded_roots):
			continue

		var mesh_res_name: String = mi_chk.mesh.resource_name
		var node_name_chain: String = mi_chk.name + " " + mesh_res_name
		var par: Node = mi_chk.get_parent()
		while par != null and par != model_trunk and par != _model_wrapper and par != car_root:
			node_name_chain += " " + par.name
			par = par.get_parent()
		var node_tokens: Array = _tokenize_name(node_name_chain)
		if _tokens_match_dict(node_tokens, PAINT_STOP_TOKENS):
			continue

		var sc: int = mi_chk.mesh.get_surface_count()
		for si: int in range(sc):
			var orig_m: Material = _get_original_surface_mat(mi_chk, si)
			if not (orig_m is BaseMaterial3D):
				continue
			var bm: BaseMaterial3D = orig_m as BaseMaterial3D

			if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.albedo_color.a < 0.92:
				continue
			if bm.emission_enabled:
				var em_c: Color = bm.emission
				var em_v: float = maxf(em_c.r, maxf(em_c.g, em_c.b))
				if em_v > 0.15 and bm.emission_energy_multiplier > 0.1:
					continue

			var mat_tokens: Array = _tokenize_name(bm.resource_name)
			if _tokens_match_dict(mat_tokens, PAINT_STOP_TOKENS):
				continue

			var s_aabb: AABB = _compute_surface_aabb_in_car(mi_chk, si)
			var sz: Vector3 = s_aabb.size
			var max_dim: float = maxf(sz.x, maxf(sz.y, sz.z))
			if max_dim < 0.003:
				continue

			var c: Vector3 = s_aabb.position + sz * 0.5
			var rel_cy: float = c.y - car_min_y
			var rel_end_y: float = s_aabb.end.y - car_min_y

			# Колеса за локальним AABB
			var yz_max: float = maxf(sz.y, sz.z)
			if (
				absf(c.x) > car_half_w * 0.45
				and rel_cy < car_h * 0.42
				and sz.x < car_w * 0.30
				and sz.y > 0.25
				and sz.z > 0.25
				and yz_max > 0.001
				and (absf(sz.y - sz.z) / yz_max) < 0.22
			):
				continue

			# Днище
			if rel_end_y < car_h * 0.24:
				continue

			var mat_has_body: bool = _tokens_match_dict(mat_tokens, PAINT_BODY_TOKENS)
			var node_has_body: bool = _tokens_match_dict(node_tokens, PAINT_BODY_TOKENS)
			var all_has_body: bool = mat_has_body or node_has_body
			var own_has_body: bool = all_has_body if sc <= 1 else mat_has_body

			if not own_has_body:
				if bm.metallic >= 0.85 and bm.roughness <= 0.22:
					continue
				if bm.albedo_color.v < 0.14 and bm.roughness >= 0.65 and max_dim < car_l * 0.28:
					continue

			var outer_x: float = maxf(absf(s_aabb.position.x), absf(s_aabb.end.x))
			var touches_shell: bool = (
				max_dim >= car_l * 0.06
				and (
					outer_x >= car_half_w * 0.72
					or s_aabb.position.z <= car_min_z + car_l * 0.18
					or s_aabb.end.z >= car_max_z - car_l * 0.18
					or s_aabb.end.y >= car_max_y - car_h * 0.16
				)
			)
			var extent_area: float = sz.x * sz.y + sz.y * sz.z + sz.x * sz.z

			candidates.append({
				"mesh": mi_chk,
				"surface": si,
				"orig_mat": orig_m,
				"has_body_tok": all_has_body,
				"touches_shell": touches_shell,
				"extent": extent_area
			})

	if candidates.is_empty():
		return

	var included_flags: Array[bool] = []
	included_flags.resize(candidates.size())
	var accepted_mat_ids: Dictionary = {}
	var any_included: bool = false

	for idx: int in range(candidates.size()):
		var cand: Dictionary = candidates[idx]
		var inc: bool = bool(cand["has_body_tok"]) or bool(cand["touches_shell"])
		included_flags[idx] = inc
		if inc:
			any_included = true
			var om: Material = cand["orig_mat"] as Material
			if om != null:
				accepted_mat_ids[om.get_instance_id()] = true

	# Fallback: не-виключені >= 20% від найбільшої панелі
	if not any_included:
		var max_ext: float = 0.0
		for cand_f: Dictionary in candidates:
			var ext_v: float = float(cand_f["extent"])
			if ext_v > max_ext:
				max_ext = ext_v
		var thresh: float = max_ext * 0.20
		for idx_f: int in range(candidates.size()):
			var cand_f2: Dictionary = candidates[idx_f]
			if float(cand_f2["extent"]) >= thresh:
				included_flags[idx_f] = true
				var om_f: Material = cand_f2["orig_mat"] as Material
				if om_f != null:
					accepted_mat_ids[om_f.get_instance_id()] = true

	# Добір деталей з тим самим вихідним матеріалом, що й у доданих панелей
	for idx2: int in range(candidates.size()):
		var cand2: Dictionary = candidates[idx2]
		if not included_flags[idx2]:
			var om2: Material = cand2["orig_mat"] as Material
			if om2 != null and accepted_mat_ids.has(om2.get_instance_id()):
				included_flags[idx2] = true
		if included_flags[idx2]:
			var t_mi: MeshInstance3D = cand2["mesh"] as MeshInstance3D
			var t_si: int = int(cand2["surface"])
			_paint_targets.append({
				"mesh": t_mi,
				"surface": t_si,
				"applied_mat": null
			})

	# Скидаємо збережений material_override для всіх кузовних мешів, щоб X-Ray off повертав null
	var body_mi_ids: Dictionary = {}
	for pt_item: Dictionary in _paint_targets:
		var bmi: MeshInstance3D = pt_item["mesh"] as MeshInstance3D
		if bmi != null and is_instance_valid(bmi):
			body_mi_ids[bmi.get_instance_id()] = true
	for ai: int in range(_all_car_meshes.size()):
		var ami: MeshInstance3D = _all_car_meshes[ai]
		if ami != null and is_instance_valid(ami) and body_mi_ids.has(ami.get_instance_id()):
			if ai < _saved_mat_overrides.size():
				_saved_mat_overrides[ai] = null

func _make_ext_painted_material(orig_mat: Material, paint_color: Color, finish: String) -> BaseMaterial3D:
	var m: BaseMaterial3D = null
	if orig_mat is BaseMaterial3D:
		m = (orig_mat as BaseMaterial3D).duplicate() as BaseMaterial3D
	if m == null:
		m = StandardMaterial3D.new()
	m.albedo_color = paint_color
	m.albedo_texture = null
	m.vertex_color_use_as_albedo = false
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.08
	m.roughness = clampf(m.roughness, 0.16, 0.32)
	m.metallic = clampf(m.metallic, 0.2, 0.5)
	if finish == "matte":
		m.clearcoat_enabled = false
		m.roughness = 0.65
		m.metallic = 0.08
	elif finish == "gloss":
		m.metallic = 0.08
		m.roughness = 0.12
		m.clearcoat_roughness = 0.04
	elif finish == "pearl":
		m.albedo_color = paint_color.lerp(Color(0.95, 0.92, 1.0), 0.16)
		m.metallic = 0.55
		m.roughness = clampf(m.roughness, 0.16, 0.26)
		m.clearcoat_roughness = 0.05
	elif finish == "chrome":
		m.albedo_color = paint_color.lerp(Color(0.92, 0.95, 0.98), 0.55)
		m.metallic = 0.96
		m.roughness = 0.06
		m.clearcoat_roughness = 0.03
	elif finish == "carbon":
		m.albedo_color = paint_color.lerp(Color(0.14, 0.15, 0.17), 0.72)
		m.metallic = 0.26
		m.roughness = 0.22
		m.clearcoat = 0.90
		m.clearcoat_roughness = 0.08
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(2.4, 2.4, 2.4)
		m.albedo_texture = _carbon_tex()
	return m

func _apply_material_styling(all_meshes: Array[MeshInstance3D]) -> void:
	var paint_idx: int = int(_current_specs.get("paint_idx", 0))
	var finish: String = str(_current_specs.get("paint_finish", "metallic"))
	var raw_pcol_v: Variant = _current_specs.get("paint_color")
	var valid_pcol: bool = (raw_pcol_v is Color) and ((raw_pcol_v as Color).r >= 0.0)
	var has_custom_col: bool = valid_pcol and ((not _current_specs.has("paint_idx")) or paint_idx > 0)
	var is_factory_paint: bool = (not has_custom_col) and (finish == "metallic")
	var pcol: Color = (raw_pcol_v as Color) if has_custom_col else Color.WHITE
	var tint_val: float = clampf(float(_current_specs.get("window_tint", 0.75)), 0.0, 0.90)
	var has_hl_col: bool = _current_specs.get("headlight_color") is Color
	var hl_col: Color = (_current_specs["headlight_color"] as Color) if has_hl_col else Color(0.86, 0.95, 1.0)
	var has_cal_col: bool = _current_specs.get("caliper_color") is Color
	var cal_col: Color = (_current_specs["caliper_color"] as Color) if has_cal_col else Color(0.86, 0.10, 0.08)
	var rim_style: int = int(_current_specs.get("rim_style", 0))

	var is_ext_glb: bool = (not _is_native_kit) and (not _is_fallback_car)
	var painted_surf_keys: Dictionary = {}
	if is_ext_glb:
		if not _paint_targets_built:
			_build_ext_paint_targets(all_meshes)
		var dup_by_orig: Dictionary = {}
		for pt: Dictionary in _paint_targets:
			var pt_mi: MeshInstance3D = pt["mesh"] as MeshInstance3D
			var pt_si: int = int(pt["surface"])
			if pt_mi == null or not is_instance_valid(pt_mi) or pt_mi.mesh == null:
				continue
			painted_surf_keys[_surf_cache_key(pt_mi, pt_si)] = true
			var orig_pt_m: Material = _get_original_surface_mat(pt_mi, pt_si)

			if pt_mi.material_override != null and pt_mi.material_override != _xray_mat:
				var prev_ov: Material = pt_mi.material_override
				pt_mi.material_override = null
				for osi: int in range(pt_mi.mesh.get_surface_count()):
					if osi != pt_si and pt_mi.get_active_material(osi) == null:
						pt_mi.set_surface_override_material(osi, prev_ov)
			elif not _xray_active:
				pt_mi.material_override = null

			if is_factory_paint:
				var orig_ov: Material = _get_original_surface_override(pt_mi, pt_si)
				pt_mi.set_surface_override_material(pt_si, orig_ov)
				if (not _xray_active) and pt_mi.get_active_material(pt_si) == null and orig_pt_m != null:
					pt_mi.set_surface_override_material(pt_si, orig_pt_m)
					pt["applied_mat"] = orig_pt_m
				else:
					pt["applied_mat"] = orig_ov
				continue

			var orig_bm: BaseMaterial3D = orig_pt_m as BaseMaterial3D if (orig_pt_m is BaseMaterial3D) else null
			var target_col: Color = pcol
			if not has_custom_col:
				if orig_bm != null and orig_bm.albedo_texture == null:
					target_col = orig_bm.albedo_color
				elif valid_pcol:
					target_col = raw_pcol_v as Color

			var painted_mat: BaseMaterial3D = null
			if has_custom_col and orig_pt_m != null:
				var oid: int = orig_pt_m.get_instance_id()
				if dup_by_orig.has(oid):
					painted_mat = dup_by_orig[oid] as BaseMaterial3D
				else:
					painted_mat = _make_ext_painted_material(orig_pt_m, target_col, finish)
					dup_by_orig[oid] = painted_mat
			else:
				painted_mat = _make_ext_painted_material(orig_pt_m, target_col, finish)

			pt["applied_mat"] = painted_mat
			pt_mi.set_surface_override_material(pt_si, painted_mat)

	for mi: MeshInstance3D in all_meshes:
		if mi == null or not is_instance_valid(mi) or mi.mesh == null or not mi.visible:
			continue
		var is_body_mi: bool = (not is_ext_glb) and body_meshes.has(mi)
		var is_ext_wheel_mi: bool = is_ext_glb and _is_ext_wheel_mesh(mi)
		for surf_i: int in range(mi.mesh.get_surface_count()):
			if is_ext_glb and painted_surf_keys.has(_surf_cache_key(mi, surf_i)):
				continue
			var orig_mat: Material = _get_original_surface_mat(mi, surf_i)
			if not (orig_mat is BaseMaterial3D):
				continue
			var base_mat: BaseMaterial3D = orig_mat as BaseMaterial3D
			var mname: String = base_mat.resource_name
			var mlo: String = (mi.name + " " + mname).to_lower()

			if is_body_mi and (mname.begins_with("paint_") or surf_i == 0):
				if is_factory_paint:
					mi.set_surface_override_material(surf_i, _get_original_surface_override(mi, surf_i))
				elif orig_mat is StandardMaterial3D:
					var new_p: StandardMaterial3D = (orig_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if new_p != null:
						var base_c: Color = pcol if has_custom_col else base_mat.albedo_color
						_configure_paint_finish(new_p, base_c, finish)
						mi.set_surface_override_material(surf_i, new_p)
			elif mname == "glass_tint" or (is_ext_glb and _is_ext_glass_target(mi.name, mname, base_mat)):
				var new_g: StandardMaterial3D = StandardMaterial3D.new()
				var alpha_g: float = lerpf(0.20, 0.94, tint_val / 0.90)
				var lum_g: float = lerpf(0.16, 0.015, tint_val / 0.90)
				new_g.albedo_color = Color(lum_g, lum_g * 1.15, lum_g * 1.35, alpha_g)
				new_g.roughness = 0.06
				new_g.metallic = 0.10
				new_g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				new_g.cull_mode = BaseMaterial3D.CULL_BACK
				mi.set_surface_override_material(surf_i, new_g)
			elif is_ext_wheel_mi and not mlo.contains("tire") and not mlo.contains("tyre") and not mlo.contains("rubber") and not mlo.contains("pneu"):
				if rim_style <= 0:
					mi.set_surface_override_material(surf_i, _get_original_surface_override(mi, surf_i))
				elif orig_mat is StandardMaterial3D:
					var new_r: StandardMaterial3D = (orig_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if new_r != null:
						new_r.metallic = 0.90
						new_r.roughness = 0.16
						if rim_style == 1:
							new_r.albedo_color = Color(0.86, 0.89, 0.94)
						elif rim_style == 2:
							new_r.albedo_color = Color(0.22, 0.24, 0.28)
						elif rim_style == 3:
							new_r.albedo_color = Color(0.78, 0.58, 0.24)
						else:
							new_r.albedo_color = Color(0.12, 0.13, 0.15)
						mi.set_surface_override_material(surf_i, new_r)
			elif mname == "headlight" and has_hl_col and (orig_mat is StandardMaterial3D):
				var new_h: StandardMaterial3D = (orig_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				if new_h != null:
					new_h.albedo_color = hl_col.lerp(Color.WHITE, 0.35)
					new_h.emission_enabled = true
					new_h.emission = hl_col
					new_h.emission_energy_multiplier = 4.0
					mi.set_surface_override_material(surf_i, new_h)
			elif mname.begins_with("caliper") and has_cal_col and (orig_mat is StandardMaterial3D):
				var new_c: StandardMaterial3D = (orig_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				if new_c != null:
					new_c.albedo_color = cal_col
					mi.set_surface_override_material(surf_i, new_c)

static func _brake_rotor_tex() -> Texture2D:
	if _tex_cache.has("brake_rotor"):
		return _tex_cache["brake_rotor"] as Texture2D
	var img: Image = Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y: int in range(128):
		var dy: float = (float(y) - 63.5) / 63.5
		for x: int in range(128):
			var dx: float = (float(x) - 63.5) / 63.5
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var v: float = 0.68 + 0.06 * sin(r * 42.0)
			if r < 0.42:
				v = 0.24
			elif r < 0.94:
				var slot_a: float = fmod(ang + PI + r * 0.55, TAU / 8.0)
				if slot_a < 0.055:
					v = 0.16
			img.set_pixel(x, y, Color(v, v * 1.02, v * 1.06))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["brake_rotor"] = tex
	return tex

static func _hoosier_tire_tex() -> Texture2D:
	if _tex_cache.has("hoosier_sw"):
		return _tex_cache["hoosier_sw"] as Texture2D
	var img: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in range(128):
		var dy: float = (float(y) - 63.5) / 63.5
		for x: int in range(128):
			var dx: float = (float(x) - 63.5) / 63.5
			var r: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx) + PI
			var col: Color = Color(0.0, 0.0, 0.0, 0.0)
			if r >= 0.69 and r <= 0.81:
				var half_a: float = fmod(ang, PI)
				if half_a > 0.35 and half_a < 1.35:
					var seg: int = int(floorf((half_a - 0.35) * 14.0))
					var in_bar: bool = (seg % 2 == 0)
					if in_bar or (r >= 0.785 and r <= 0.805):
						col = Color(0.95, 0.95, 0.96, 0.92)
			elif r >= 0.83 and r <= 0.855:
				col = Color(0.92, 0.92, 0.94, 0.78)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["hoosier_sw"] = tex
	return tex

static func _fmic_core_tex() -> Texture2D:
	if _tex_cache.has("fmic_core"):
		return _tex_cache["fmic_core"] as Texture2D
	var img: Image = Image.create(128, 64, false, Image.FORMAT_RGB8)
	for y: int in range(64):
		var row: int = y % 4
		for x: int in range(128):
			var fin: float = 0.84 if row == 0 else (0.58 if row == 1 else (0.20 if row == 2 else 0.44))
			if (x % 6) == 0 and row >= 2:
				fin *= 0.65
			img.set_pixel(x, y, Color(fin * 0.94, fin * 0.97, fin))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache["fmic_core"] = tex
	return tex

func _get_shared_mat(key: String) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	if key == "chrome":
		m.albedo_color = Color(0.91, 0.94, 0.98)
		m.metallic = 0.96
		m.roughness = 0.08
	elif key == "alu":
		m.albedo_color = Color(0.75, 0.78, 0.82)
		m.metallic = 0.82
		m.roughness = 0.28
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(2.4, 2.4, 2.4)
		m.albedo_texture = _noise_tex("metal", 0.82, 1.0, 0.22)
	elif key == "carbon":
		m.resource_name = "carbon"
		m.albedo_color = Color(0.11, 0.12, 0.14)
		_style_material(m)
	elif key == "dark":
		m.albedo_color = Color(0.09, 0.10, 0.12)
		m.metallic = 0.38
		m.roughness = 0.44
	elif key == "void":
		m.albedo_color = Color(0.012, 0.012, 0.015)
		m.roughness = 0.98
		m.metallic = 0.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif key == "titanium_vc":
		m.vertex_color_use_as_albedo = true
		m.metallic = 0.94
		m.roughness = 0.15
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif key == "rubber":
		m.resource_name = "rubber_tire"
		_style_material(m)
	elif key == "silicone_blue":
		m.albedo_color = Color(0.06, 0.36, 0.92)
		m.metallic = 0.08
		m.roughness = 0.24
		m.clearcoat_enabled = true
		m.clearcoat = 0.65
	elif key == "red":
		m.albedo_color = Color(0.88, 0.10, 0.08)
		m.metallic = 0.44
		m.roughness = 0.22
		m.clearcoat_enabled = true
		m.clearcoat = 0.60
	elif key == "fmic_core":
		m.albedo_texture = _fmic_core_tex()
		m.metallic = 0.78
		m.roughness = 0.34
	elif key == "rotor":
		m.albedo_texture = _brake_rotor_tex()
		m.metallic = 0.88
		m.roughness = 0.24
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif key == "hoosier_sw":
		m.albedo_texture = _hoosier_tire_tex()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.78
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif key == "pack_fabric":
		m.albedo_color = Color(0.14, 0.15, 0.17)
		m.roughness = 0.88
		m.uv1_triplanar = true
		m.albedo_texture = _noise_tex("interior", 0.72, 1.0, 0.35)
	elif key == "cage":
		m.albedo_color = Color(0.92, 0.32, 0.06)
		m.metallic = 0.46
		m.roughness = 0.28
		m.clearcoat_enabled = true
		m.clearcoat = 0.55
	elif key == "canopy_vc":
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.82
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif key == "shroud":
		m.albedo_color = Color(0.88, 0.88, 0.90)
		m.roughness = 0.72
	_mat_cache[key] = m
	return m

func _add_tube_between(parent: Node3D, p0: Vector3, p1: Vector3, r: float, mat: Material, segs: int = 8) -> MeshInstance3D:
	var d: Vector3 = p1 - p0
	var ln: float = d.length()
	if ln < 0.002:
		return null
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = ln
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.set_surface_override_material(0, mat)
	var dir: Vector3 = d / ln
	var up_ref: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x_ax: Vector3 = up_ref.cross(dir).normalized()
	var z_ax: Vector3 = x_ax.cross(dir).normalized()
	mi.transform = Transform3D(Basis(x_ax, dir, z_ax), (p0 + p1) * 0.5)
	parent.add_child(mi)
	return mi

func _make_lathe_x_mesh(profile: Array[Vector2], segs: int, mat: Material) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pc: int = profile.size()
	for i: int in range(pc - 1):
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		for s: int in range(segs):
			var t0: float = TAU * float(s) / float(segs)
			var t1: float = TAU * float(s + 1) / float(segs)
			var c0: float = cos(t0)
			var s0: float = sin(t0)
			var c1: float = cos(t1)
			var s1: float = sin(t1)
			var p00: Vector3 = Vector3(a.x, c0 * a.y, s0 * a.y)
			var p01: Vector3 = Vector3(a.x, c1 * a.y, s1 * a.y)
			var p10: Vector3 = Vector3(b.x, c0 * b.y, s0 * b.y)
			var p11: Vector3 = Vector3(b.x, c1 * b.y, s1 * b.y)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	return mesh

func _make_hollow_bevel_pipe_mesh(r_out: float, r_in: float, length: float, bevel_z: float, segs: int, burnt_tip: bool) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var st_ext: SurfaceTool = SurfaceTool.new()
	st_ext.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_in: SurfaceTool = SurfaceTool.new()
	st_in.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_base: Color = Color(0.84, 0.85, 0.88)
	var col_gold: Color = Color(0.86, 0.70, 0.42) if burnt_tip else Color(0.88, 0.90, 0.92)
	var col_blue: Color = Color(0.32, 0.48, 0.92) if burnt_tip else Color(0.90, 0.92, 0.95)

	var bands: Array[float] = [0.0, 0.62, 0.86, 1.0]
	var cols: Array[Color] = [col_base, col_base, col_gold, col_blue]
	for b_i: int in range(3):
		var f0: float = bands[b_i]
		var f1: float = bands[b_i + 1]
		var c_a: Color = cols[b_i]
		var c_b: Color = cols[b_i + 1]
		for s: int in range(segs):
			var a0: float = TAU * float(s) / float(segs)
			var a1: float = TAU * float(s + 1) / float(segs)
			var cx0: float = cos(a0)
			var sz0: float = sin(a0)
			var cx1: float = cos(a1)
			var sz1: float = sin(a1)
			var y0_top: float = length + sz0 * bevel_z
			var y1_top: float = length + sz1 * bevel_z
			var p00: Vector3 = Vector3(cx0 * r_out, y0_top * f0, sz0 * r_out)
			var p01: Vector3 = Vector3(cx1 * r_out, y1_top * f0, sz1 * r_out)
			var p10: Vector3 = Vector3(cx0 * r_out, y0_top * f1, sz0 * r_out)
			var p11: Vector3 = Vector3(cx1 * r_out, y1_top * f1, sz1 * r_out)
			st_ext.set_color(c_a)
			st_ext.add_vertex(p00)
			st_ext.set_color(c_b)
			st_ext.add_vertex(p10)
			st_ext.set_color(c_b)
			st_ext.add_vertex(p11)
			st_ext.set_color(c_a)
			st_ext.add_vertex(p00)
			st_ext.set_color(c_b)
			st_ext.add_vertex(p11)
			st_ext.set_color(c_a)
			st_ext.add_vertex(p01)

	# Beveled lip rim + dark hollow inner cavity
	for s: int in range(segs):
		var a0: float = TAU * float(s) / float(segs)
		var a1: float = TAU * float(s + 1) / float(segs)
		var cx0: float = cos(a0)
		var sz0: float = sin(a0)
		var cx1: float = cos(a1)
		var sz1: float = sin(a1)
		var y0: float = length + sz0 * bevel_z
		var y1: float = length + sz1 * bevel_z
		var o0: Vector3 = Vector3(cx0 * r_out, y0, sz0 * r_out)
		var o1: Vector3 = Vector3(cx1 * r_out, y1, sz1 * r_out)
		var i0: Vector3 = Vector3(cx0 * r_in, y0, sz0 * r_in)
		var i1: Vector3 = Vector3(cx1 * r_in, y1, sz1 * r_in)
		var ib0: Vector3 = Vector3(cx0 * r_in, length * 0.12, sz0 * r_in)
		var ib1: Vector3 = Vector3(cx1 * r_in, length * 0.12, sz1 * r_in)
		var bot_c: Vector3 = Vector3(0.0, length * 0.12, 0.0)

		st_ext.set_color(col_blue)
		st_ext.add_vertex(o0)
		st_ext.add_vertex(i0)
		st_ext.add_vertex(i1)
		st_ext.add_vertex(o0)
		st_ext.add_vertex(i1)
		st_ext.add_vertex(o1)

		st_in.add_vertex(i0)
		st_in.add_vertex(ib1)
		st_in.add_vertex(ib0)
		st_in.add_vertex(i0)
		st_in.add_vertex(i1)
		st_in.add_vertex(ib1)
		st_in.add_vertex(bot_c)
		st_in.add_vertex(ib0)
		st_in.add_vertex(ib1)

	st_ext.generate_normals()
	st_ext.commit(mesh)
	mesh.surface_set_material(0, _get_shared_mat("titanium_vc"))
	st_in.generate_normals()
	st_in.commit(mesh)
	mesh.surface_set_material(1, _get_shared_mat("void"))
	return mesh

func _make_gt_wing_blade_mesh(span: float, chord: float, thick: float, arch: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof: Array[Vector2] = [
		Vector2(0.50, 0.0),
		Vector2(0.32, 0.55),
		Vector2(0.05, 0.62),
		Vector2(-0.30, 0.36),
		Vector2(-0.50, 0.04),
		Vector2(-0.30, -0.18),
		Vector2(0.10, -0.32),
		Vector2(0.38, -0.22)
	]
	var spans: int = 8
	var pc: int = prof.size()
	for s: int in range(spans):
		var u0: float = float(s) / float(spans)
		var u1: float = float(s + 1) / float(spans)
		var x0: float = (u0 - 0.5) * span
		var x1: float = (u1 - 0.5) * span
		var a0: float = (1.0 - pow((u0 - 0.5) * 2.0, 2.0)) * arch
		var a1: float = (1.0 - pow((u1 - 0.5) * 2.0, 2.0)) * arch
		var sw0: float = pow(absf(u0 - 0.5) * 2.0, 2.0) * 0.045
		var sw1: float = pow(absf(u1 - 0.5) * 2.0, 2.0) * 0.045
		for i: int in range(pc):
			var j: int = (i + 1) % pc
			var pa: Vector2 = prof[i]
			var pb: Vector2 = prof[j]
			var v00: Vector3 = Vector3(x0, pa.y * thick + a0, pa.x * chord - sw0)
			var v01: Vector3 = Vector3(x0, pb.y * thick + a0, pb.x * chord - sw0)
			var v10: Vector3 = Vector3(x1, pa.y * thick + a1, pa.x * chord - sw1)
			var v11: Vector3 = Vector3(x1, pb.y * thick + a1, pb.x * chord - sw1)
			st.add_vertex(v00)
			st.add_vertex(v10)
			st.add_vertex(v11)
			st.add_vertex(v00)
			st.add_vertex(v11)
			st.add_vertex(v01)
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, _get_shared_mat("carbon"))
	return m

func _make_gt_endplate_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poly: Array[Vector2] = [
		Vector2(0.18, 0.06),
		Vector2(0.14, -0.07),
		Vector2(-0.18, -0.10),
		Vector2(-0.21, 0.02),
		Vector2(-0.14, 0.11),
		Vector2(0.06, 0.10)
	]
	var ht: float = 0.008
	var n: int = poly.size()
	for i: int in range(1, n - 1):
		var a: Vector2 = poly[0]
		var b: Vector2 = poly[i]
		var c: Vector2 = poly[i + 1]
		st.add_vertex(Vector3(ht, a.y, a.x))
		st.add_vertex(Vector3(ht, b.y, b.x))
		st.add_vertex(Vector3(ht, c.y, c.x))
		st.add_vertex(Vector3(-ht, a.y, a.x))
		st.add_vertex(Vector3(-ht, c.y, c.x))
		st.add_vertex(Vector3(-ht, b.y, b.x))
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var p0: Vector3 = Vector3(ht, a.y, a.x)
		var p1: Vector3 = Vector3(ht, b.y, b.x)
		var q0: Vector3 = Vector3(-ht, a.y, a.x)
		var q1: Vector3 = Vector3(-ht, b.y, b.x)
		st.add_vertex(p0)
		st.add_vertex(q0)
		st.add_vertex(q1)
		st.add_vertex(p0)
		st.add_vertex(q1)
		st.add_vertex(p1)
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, _get_shared_mat("carbon"))
	return m

func _make_gt_strut_mesh(h: float, sweep_z: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 5
	var ht: float = 0.011
	for i: int in range(steps):
		var u0: float = float(i) / float(steps)
		var u1: float = float(i + 1) / float(steps)
		var y0: float = u0 * h
		var y1: float = u1 * h
		var zc0: float = -sin(u0 * PI * 0.65) * sweep_z
		var zc1: float = -sin(u1 * PI * 0.65) * sweep_z
		var ch0: float = lerpf(0.085, 0.048, u0)
		var ch1: float = lerpf(0.085, 0.048, u1)
		for sx: float in [-1.0, 1.0]:
			var x: float = sx * ht
			var a: Vector3 = Vector3(x, y0, zc0 + ch0)
			var b: Vector3 = Vector3(x, y0, zc0 - ch0)
			var c: Vector3 = Vector3(x, y1, zc1 - ch1)
			var d: Vector3 = Vector3(x, y1, zc1 + ch1)
			if sx > 0.0:
				st.add_vertex(a)
				st.add_vertex(b)
				st.add_vertex(c)
				st.add_vertex(a)
				st.add_vertex(c)
				st.add_vertex(d)
			else:
				st.add_vertex(a)
				st.add_vertex(c)
				st.add_vertex(b)
				st.add_vertex(a)
				st.add_vertex(d)
				st.add_vertex(c)
		# Front & back thin edges
		var fl0: Vector3 = Vector3(-ht, y0, zc0 + ch0)
		var fr0: Vector3 = Vector3(ht, y0, zc0 + ch0)
		var fl1: Vector3 = Vector3(-ht, y1, zc1 + ch1)
		var fr1: Vector3 = Vector3(ht, y1, zc1 + ch1)
		st.add_vertex(fl0)
		st.add_vertex(fr0)
		st.add_vertex(fr1)
		st.add_vertex(fl0)
		st.add_vertex(fr1)
		st.add_vertex(fl1)
		var bl0: Vector3 = Vector3(-ht, y0, zc0 - ch0)
		var br0: Vector3 = Vector3(ht, y0, zc0 - ch0)
		var bl1: Vector3 = Vector3(-ht, y1, zc1 - ch1)
		var br1: Vector3 = Vector3(ht, y1, zc1 - ch1)
		st.add_vertex(br0)
		st.add_vertex(bl0)
		st.add_vertex(bl1)
		st.add_vertex(br0)
		st.add_vertex(bl1)
		st.add_vertex(br1)
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, _get_shared_mat("dark"))
	return m

func set_wing_angle(norm_angle: float) -> void:
	if _gt_wing_pivot != null and is_instance_valid(_gt_wing_pivot):
		_gt_wing_pivot.rotation_degrees.x = -3.0 - clampf(norm_angle, 0.0, 1.0) * 15.0

func _disable_shadows_list(nodes: Array[Node3D]) -> void:
	for n: Node3D in nodes:
		_disable_shadows(n)

func _add_prim_torus(parent: Node3D, pos: Vector3, r_in: float, r_out: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO, rings: int = 24, segs: int = 12) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = maxf(0.01, minf(r_in, r_out - 0.004))
	tm.outer_radius = maxf(tm.inner_radius + 0.004, r_out)
	tm.rings = rings
	tm.ring_segments = segs
	mi.mesh = tm
	mi.set_surface_override_material(0, mat)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _build_procedural_rim_wheels(style_id: int, use_drag_wheels: bool, tire_id: String, dtrain: String, wheel_list: Array[Node3D]) -> void:
	var tire_mat: StandardMaterial3D = StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.08, 0.08, 0.09)
	tire_mat.roughness = 0.88
	tire_mat.metallic = 0.03

	var chrome_mat: StandardMaterial3D = _get_shared_mat("chrome")
	var alu_mat: StandardMaterial3D = _get_shared_mat("alu")
	var dark_mat: StandardMaterial3D = _get_shared_mat("dark")

	var rotor_mat: StandardMaterial3D = StandardMaterial3D.new()
	rotor_mat.albedo_color = Color(0.62, 0.65, 0.70)
	rotor_mat.metallic = 0.88
	rotor_mat.roughness = 0.24

	var stripe_mat: StandardMaterial3D = StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.92, 0.92, 0.94)
	stripe_mat.roughness = 0.72
	stripe_mat.metallic = 0.05

	var spoke_mat: StandardMaterial3D = StandardMaterial3D.new()
	spoke_mat.metallic = 0.90
	spoke_mat.roughness = 0.18
	if style_id == 1:
		spoke_mat.albedo_color = Color(0.85, 0.88, 0.92)
	elif style_id == 2:
		spoke_mat.albedo_color = Color(0.24, 0.26, 0.30)
	elif style_id == 3:
		spoke_mat.albedo_color = Color(0.76, 0.56, 0.24)
	else:
		spoke_mat.albedo_color = Color(0.13, 0.14, 0.16)

	var cal_col: Color = Color(0.86, 0.10, 0.08)
	if _current_specs.get("caliper_color") is Color:
		cal_col = _current_specs["caliper_color"] as Color
	var cal_mat: StandardMaterial3D = StandardMaterial3D.new()
	cal_mat.albedo_color = cal_col
	cal_mat.metallic = 0.44
	cal_mat.roughness = 0.22
	cal_mat.clearcoat_enabled = true
	cal_mat.clearcoat = 0.60

	var is_hoosier: bool = (tire_id == "tir_pro") or (use_drag_wheels and tire_id != "tir_slick")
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
		var is_drv: bool = (is_front if dtrain == "FWD" else (true if dtrain == "AWD" else not is_front))
		var is_meaty_slick: bool = use_drag_wheels and (is_drv or not is_front)
		var is_skinny: bool = use_drag_wheels and is_front and dtrain == "RWD"

		var base_rad: float = maxf(0.22, marker.position.y)
		var rad: float = base_rad * (1.06 if (is_hoosier and is_meaty_slick) else 1.0)
		var width: float = 0.23 if is_front else 0.27
		if is_meaty_slick:
			width = 0.40 if is_hoosier else 0.35
		elif is_skinny:
			width = 0.16
		elif style_id == 4:
			width = 0.19 if is_front else 0.36

		var rim_ratio: float = 0.47 if (is_meaty_slick and is_hoosier) else (0.53 if (style_id == 4 or is_meaty_slick) else 0.64)
		var rim_r: float = rad * rim_ratio
		var hw: float = width * 0.5
		var shoulder_r: float = maxf(0.025, (rad - rim_r) * 0.48)

		# Маточина на висоті rad -> нижня точка шини стоїть рівно на y = 0.0
		var steer_n: Node3D = Node3D.new()
		steer_n.name = "ProcSteer_" + m_name
		steer_n.position = Vector3(marker.position.x, rad, marker.position.z)
		car_root.add_child(steer_n)

		var spin_n: Node3D = Node3D.new()
		spin_n.name = "ProcSpin_" + m_name
		steer_n.add_child(spin_n)

		# 1. Кругла матова гума: протектор CylinderMesh (уздовж осі X) + 2 округлені боковини TorusMesh
		var tread_w: float = maxf(0.06, width - shoulder_r * 0.85)
		_add_prim_cyl(spin_n, Vector3.ZERO, rad, rad, tread_w, tire_mat, Vector3(0.0, 0.0, 90.0), 28)
		_add_prim_cyl(spin_n, Vector3.ZERO, rad * 0.96, rad * 0.96, width * 0.98, tire_mat, Vector3(0.0, 0.0, 90.0), 24)
		for sx_t: float in [-1.0, 1.0]:
			var sw_x: float = sx_t * maxf(0.02, hw - shoulder_r * 0.52)
			_add_prim_torus(spin_n, Vector3(sw_x, 0.0, 0.0), rim_r * 0.96, rad * 0.995, tire_mat, Vector3(0.0, 0.0, 90.0), 28, 12)

		# Тонке біле кільце маркування на боковині для драг-сліків (круглий TorusMesh, жодних квадратних PlaneMesh!)
		if is_hoosier and is_meaty_slick:
			var ring_r: float = lerpf(rim_r, rad, 0.54)
			_add_prim_torus(spin_n, Vector3(side_s * (hw - 0.004), 0.0, 0.0), ring_r - 0.008, ring_r + 0.008, stripe_mat, Vector3(0.0, 0.0, 90.0), 28, 8)

		# 2. Металевий обід диска (барель + зовнішній/внутрішній борт TorusMesh)
		var dish_d: float = clampf(width * (0.34 if (is_meaty_slick or style_id == 4) else 0.22), 0.038, 0.115)
		var x_out: float = side_s * hw * 0.95
		var x_face: float = side_s * (hw * 0.95 - dish_d)
		_add_prim_cyl(spin_n, Vector3(0.0, 0.0, 0.0), rim_r * 0.94, rim_r * 0.94, width * 0.92, dark_mat, Vector3(0.0, 0.0, 90.0), 24)
		_add_prim_torus(spin_n, Vector3(x_out, 0.0, 0.0), rim_r * 0.87, rim_r * 1.01, chrome_mat, Vector3(0.0, 0.0, 90.0), 28, 10)
		_add_prim_torus(spin_n, Vector3(-x_out * 0.94, 0.0, 0.0), rim_r * 0.88, rim_r * 1.00, alu_mat, Vector3(0.0, 0.0, 90.0), 20, 8)

		# 3. Круглий гальмівний диск (CylinderMesh) + ступиця + супорт усередині диска
		var rotor_x: float = x_face - side_s * 0.034
		var rotor_r: float = rim_r * 0.74
		_add_prim_cyl(spin_n, Vector3(rotor_x, 0.0, 0.0), rotor_r, rotor_r, 0.018, rotor_mat, Vector3(0.0, 0.0, 90.0), 24)
		_add_prim_cyl(spin_n, Vector3(rotor_x + side_s * 0.008, 0.0, 0.0), rim_r * 0.30, rim_r * 0.34, 0.024, dark_mat, Vector3(0.0, 0.0, 90.0), 16)

		var cal_z: float = -rotor_r * 0.54 if is_front else rotor_r * 0.54
		_add_prim_box(steer_n, Vector3(rotor_x + side_s * 0.010, rotor_r * 0.32, cal_z), Vector3(0.046, rotor_r * 0.44, rotor_r * 0.25), cal_mat, Vector3(26.0 if is_front else -26.0, 0.0, 0.0))
		_add_prim_box(steer_n, Vector3(rotor_x + side_s * 0.018, rotor_r * 0.32, cal_z * 0.92), Vector3(0.024, rotor_r * 0.24, rotor_r * 0.14), alu_mat, Vector3(26.0 if is_front else -26.0, 0.0, 0.0))

		# 4. Спиці диска + центральний ковпачок + 5 болтів
		var sp_mat_use: Material = chrome_mat if style_id == 1 else spoke_mat
		var hub_x: float = x_face - side_s * 0.010
		var n_spokes: int = 8 if style_id == 1 else (5 if (style_id == 2 or style_id == 4) else 6)
		var sp_w: float = 0.036 if style_id == 4 else (0.028 if style_id == 3 else (0.024 if style_id == 2 else 0.018))
		for si: int in range(n_spokes):
			var ang: float = (TAU * float(si)) / float(n_spokes)
			var p_in: Vector3 = Vector3(hub_x, cos(ang) * rim_r * 0.22, sin(ang) * rim_r * 0.22)
			var p_out: Vector3 = Vector3(x_face + side_s * 0.004, cos(ang) * rim_r * 0.89, sin(ang) * rim_r * 0.89)
			var sp_mi: MeshInstance3D = _add_tube_between(spin_n, p_in, p_out, sp_w * 0.52, sp_mat_use, 8)
			if sp_mi != null:
				sp_mi.scale = Vector3(0.65, 1.0, 1.22)
			if style_id == 2:
				var a_off: float = 0.14
				var p_out2: Vector3 = Vector3(x_face + side_s * 0.004, cos(ang + a_off) * rim_r * 0.89, sin(ang + a_off) * rim_r * 0.89)
				var sp2: MeshInstance3D = _add_tube_between(spin_n, p_in, p_out2, sp_w * 0.42, sp_mat_use, 8)
				if sp2 != null:
					sp2.scale = Vector3(0.65, 1.0, 1.0)

		_add_prim_cyl(spin_n, Vector3(hub_x + side_s * 0.008, 0.0, 0.0), rim_r * 0.23, rim_r * 0.26, 0.028, sp_mat_use, Vector3(0.0, 0.0, 90.0), 16)
		_add_prim_cyl(spin_n, Vector3(hub_x + side_s * 0.021, 0.0, 0.0), rim_r * 0.11, rim_r * 0.12, 0.014, chrome_mat, Vector3(0.0, 0.0, 90.0), 14)
		for li: int in range(5):
			var la: float = TAU * float(li) / 5.0
			_add_prim_cyl(spin_n, Vector3(hub_x + side_s * 0.018, cos(la) * rim_r * 0.17, sin(la) * rim_r * 0.17), 0.009, 0.009, 0.016, chrome_mat, Vector3(0.0, 0.0, 90.0), 6)

		if style_id == 4 or is_meaty_slick:
			for bi: int in range(12):
				var ba: float = TAU * float(bi) / 12.0
				_add_prim_cyl(spin_n, Vector3(x_out + side_s * 0.005, cos(ba) * rim_r * 0.93, sin(ba) * rim_r * 0.93), 0.007, 0.007, 0.010, alu_mat, Vector3(0.0, 0.0, 90.0), 6)

		wheel_list.append(steer_n)
		wheel_nodes.append(spin_n)
		_wheel_pivots.append({
			"steer": steer_n,
			"spin": spin_n,
			"radius": rad,
			"is_front": is_front,
			"is_driven": is_drv
		})

func _apply_stance_and_camber(ride_h: float, camber_rad: float, static_brakes: Node3D) -> void:
	var dh: float = ride_h - _applied_ride_h
	_applied_ride_h = ride_h
	if car_root != null:
		car_root.position.y = ride_h
	for item: Dictionary in _wheel_pivots:
		var st_n: Node3D = item["steer"] as Node3D
		if st_n == null or not is_instance_valid(st_n):
			continue
		if absf(dh) > 0.0001:
			st_n.position.y -= dh
		var side_sign: float = 1.0 if st_n.position.x >= 0.0 else -1.0
		st_n.rotation.z = -side_sign * camber_rad
	if static_brakes != null and static_brakes.visible and absf(dh) > 0.0001:
		static_brakes.position.y -= dh

func _add_prim_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.set_surface_override_material(0, mat)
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
	mi.set_surface_override_material(0, mat)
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
	var carb_m: StandardMaterial3D = _get_shared_mat("carbon")
	var chr_m: StandardMaterial3D = _get_shared_mat("chrome")
	var alu_m: StandardMaterial3D = _get_shared_mat("alu")
	var dark_m: StandardMaterial3D = _get_shared_mat("dark")
	var void_m: StandardMaterial3D = _get_shared_mat("void")
	var red_m: StandardMaterial3D = _get_shared_mat("red")
	var rub_m: StandardMaterial3D = _get_shared_mat("rubber")
	var sil_m: StandardMaterial3D = _get_shared_mat("silicone_blue")
	var fmic_m: StandardMaterial3D = _get_shared_mat("fmic_core")
	var pack_m: StandardMaterial3D = _get_shared_mat("pack_fabric")
	var cage_m: StandardMaterial3D = _get_shared_mat("cage")

	# 1. Неон під днищем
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
		nmi.position = Vector3(0.0, 0.04 - ride_off, cz)
		_styling_root.add_child(nmi)

		var nlight: OmniLight3D = OmniLight3D.new()
		nlight.shadow_enabled = false
		nlight.light_color = ncol
		nlight.light_energy = 1.65
		nlight.omni_range = maxf(2.6, w * 1.75)
		nlight.position = Vector3(0.0, 0.22, cz)
		_styling_root.add_child(nlight)

	var eng_m: Node3D = _find_mount("Mount_Engine")
	var hood_y: float = bb.position.y + bb.size.y * 0.62
	var hood_z: float = cz + bb.size.z * 0.27
	if eng_m != null:
		hood_z = eng_m.position.z
		hood_y = clampf(eng_m.position.y + 0.30, bb.position.y + bb.size.y * 0.54, bb.position.y + bb.size.y * 0.74)
	var deck_y: float = bb.position.y + bb.size.y * 0.64
	var deck_z: float = min_z + 0.22

	# 2. Аеродинаміка: Спойлери (Дактейл, GT-крило з живим кутом, Драг-крило)
	var sp_style: int = int(specs.get("spoiler_style", 0))
	var wing_ang_norm: float = clampf(float(specs.get("wing_angle", 0.40)), 0.0, 1.0)
	if not is_tf and sp_style >= 2:
		var sp_node: Node3D = Node3D.new()
		sp_node.name = "ProceduralSpoiler"
		_styling_root.add_child(sp_node)
		if sp_style == 2:
			_add_prim_box(sp_node, Vector3(0.0, deck_y + 0.055, min_z + 0.09), Vector3(w * 0.84, 0.085, 0.16), paint_m, Vector3(-24.0, 0.0, 0.0))
			_add_prim_box(sp_node, Vector3(0.0, deck_y + 0.092, min_z + 0.03), Vector3(w * 0.82, 0.022, 0.05), carb_m, Vector3(-24.0, 0.0, 0.0))
		elif sp_style == 3:
			var strut_h: float = 0.31
			var strut_mesh: ArrayMesh = _make_gt_strut_mesh(strut_h, 0.065)
			for sx: float in [-1.0, 1.0]:
				var bx: float = sx * w * 0.26
				_add_prim_box(sp_node, Vector3(bx, deck_y - 0.025, deck_z), Vector3(0.052, 0.055, 0.20), dark_m)
				var smi: MeshInstance3D = MeshInstance3D.new()
				smi.mesh = strut_mesh
				smi.position = Vector3(bx, deck_y - 0.01, deck_z)
				sp_node.add_child(smi)
			_gt_wing_pivot = Node3D.new()
			_gt_wing_pivot.name = "GTWingPivot"
			_gt_wing_pivot.position = Vector3(0.0, deck_y + strut_h - 0.01, deck_z - 0.055)
			sp_node.add_child(_gt_wing_pivot)

			var blade_mi: MeshInstance3D = MeshInstance3D.new()
			blade_mi.mesh = _make_gt_wing_blade_mesh(w * 0.98, 0.30, 0.044, 0.024)
			_gt_wing_pivot.add_child(blade_mi)

			var ep_mesh: ArrayMesh = _make_gt_endplate_mesh()
			for sx: float in [-1.0, 1.0]:
				var emi: MeshInstance3D = MeshInstance3D.new()
				emi.mesh = ep_mesh
				emi.position = Vector3(sx * w * 0.495, -0.004, -0.042)
				_gt_wing_pivot.add_child(emi)
			set_wing_angle(wing_ang_norm)
		elif sp_style == 4:
			var dw_w: float = w * 0.88
			var dw_len: float = 0.58
			var dw_z: float = min_z - 0.16
			_add_prim_box(sp_node, Vector3(0.0, deck_y + 0.042, dw_z), Vector3(dw_w, 0.018, dw_len), alu_m, Vector3(-5.0, 0.0, 0.0))
			_add_prim_box(sp_node, Vector3(0.0, deck_y + 0.070, dw_z - dw_len * 0.47), Vector3(dw_w, 0.048, 0.016), alu_m, Vector3(12.0, 0.0, 0.0))
			for ri: int in range(-2, 3):
				_add_prim_box(sp_node, Vector3(float(ri) * dw_w * 0.19, deck_y + 0.053, dw_z), Vector3(0.012, 0.010, dw_len * 0.94), dark_m, Vector3(-5.0, 0.0, 0.0))
			for sx: float in [-1.0, 1.0]:
				var ex: float = sx * dw_w * 0.50
				_add_prim_box(sp_node, Vector3(ex, deck_y + 0.085, dw_z + 0.01), Vector3(0.014, 0.145, dw_len + 0.03), alu_m)
				_add_prim_box(sp_node, Vector3(ex + sx * 0.008, deck_y + 0.085, dw_z + 0.01), Vector3(0.006, 0.12, dw_len * 0.90), carb_m)
				var p_top: Vector3 = Vector3(sx * dw_w * 0.34, deck_y + 0.03, dw_z - 0.16)
				var p_bot: Vector3 = Vector3(sx * dw_w * 0.30, bb.position.y + bb.size.y * 0.36, min_z + 0.04)
				_add_tube_between(sp_node, p_bot, p_top, 0.010, chr_m, 8)
				_add_prim_cyl(sp_node, (p_bot + p_top) * 0.5, 0.016, 0.016, 0.05, dark_m, Vector3(45.0, 0.0, 0.0), 8)

	# 2b. Передній карбоновий спліттер з тягами + задній дифузор (5 плавників)
	var btype_s: String = str(specs.get("boost_type", "na"))
	var has_fmic: bool = bool(specs.get("has_fmic", false)) or btype_s == "turbo" or btype_s == "twin_turbo"
	var has_cage: bool = bool(specs.get("has_roll_cage", false))
	var show_aero_kit: bool = (not is_tf) and (sp_style >= 2 or has_fmic or has_cage or bool(specs.get("use_drag_wheels", false)) or bool(specs.get("hood_exit", false)) or int(specs.get("tier", 1)) >= 3)
	if show_aero_kit:
		var aero_n: Node3D = Node3D.new()
		aero_n.name = "AeroSplitterDiffuser"
		_styling_root.add_child(aero_n)
		var spl_y: float = maxf(0.11, bb.position.y + 0.045)
		_add_prim_box(aero_n, Vector3(0.0, spl_y, max_z - 0.05), Vector3(w * 0.94, 0.022, 0.24), carb_m)
		_add_prim_box(aero_n, Vector3(0.0, spl_y + 0.010, max_z + 0.068), Vector3(w * 0.86, 0.016, 0.03), carb_m)
		for sx: float in [-1.0, 1.0]:
			_add_prim_box(aero_n, Vector3(sx * w * 0.47, spl_y + 0.045, max_z - 0.04), Vector3(0.016, 0.085, 0.20), carb_m)
			var r_bot: Vector3 = Vector3(sx * w * 0.22, spl_y + 0.012, max_z + 0.045)
			var r_top: Vector3 = Vector3(sx * w * 0.20, spl_y + 0.21, max_z - 0.04)
			_add_tube_between(aero_n, r_bot, r_top, 0.007, chr_m, 8)
			_add_prim_box(aero_n, r_bot, Vector3(0.022, 0.022, 0.022), dark_m)
			_add_prim_box(aero_n, r_top, Vector3(0.022, 0.022, 0.022), dark_m)

		var dif_y: float = maxf(0.12, bb.position.y + 0.055)
		_add_prim_box(aero_n, Vector3(0.0, dif_y + 0.02, min_z + 0.08), Vector3(w * 0.78, 0.024, 0.24), carb_m, Vector3(9.0, 0.0, 0.0))
		for fi: int in range(-2, 3):
			var fx: float = float(fi) * w * 0.145
			_add_prim_box(aero_n, Vector3(fx, dif_y + 0.055, min_z + 0.05), Vector3(0.016, 0.11, 0.24), carb_m, Vector3(12.0, 0.0, 0.0))

	# 3. Інтеркулер FMIC у передньому бампері при встановленні Turbo
	if not is_tf and has_fmic:
		var ic_n: Node3D = Node3D.new()
		ic_n.name = "FrontIntercooler"
		_styling_root.add_child(ic_n)
		var ic_w: float = minf(w * 0.38, 0.72)
		var ic_h: float = clampf(bb.size.y * 0.17, 0.18, 0.24)
		var ic_y: float = clampf(bb.position.y + 0.16 + ic_h * 0.45, 0.22, 0.36)
		var ic_z: float = max_z - 0.11
		_add_prim_box(ic_n, Vector3(0.0, ic_y, ic_z), Vector3(ic_w, ic_h, 0.068), fmic_m)
		_add_prim_box(ic_n, Vector3(0.0, ic_y + ic_h * 0.51, ic_z), Vector3(ic_w + 0.03, 0.016, 0.076), alu_m)
		_add_prim_box(ic_n, Vector3(0.0, ic_y - ic_h * 0.51, ic_z), Vector3(ic_w + 0.03, 0.016, 0.076), alu_m)
		for sx: float in [-1.0, 1.0]:
			var tx: float = sx * (ic_w * 0.5 + 0.034)
			_add_prim_box(ic_n, Vector3(tx, ic_y, ic_z - 0.008), Vector3(0.068, ic_h * 0.94, 0.080), alu_m)
			var p_out: Vector3 = Vector3(tx + sx * 0.025, ic_y - 0.015, ic_z - 0.015)
			var p_bend: Vector3 = Vector3(minf(w * 0.36, absf(tx) + 0.085) * sx, ic_y - 0.005, ic_z - 0.06)
			var p_back: Vector3 = Vector3(minf(w * 0.34, absf(tx) + 0.075) * sx, ic_y + 0.05, ic_z - 0.28)
			_add_tube_between(ic_n, p_out, p_bend, 0.026, sil_m, 10)
			_add_tube_between(ic_n, p_bend, p_back, 0.024, chr_m, 10)
			_add_prim_cyl(ic_n, p_bend, 0.030, 0.030, 0.012, chr_m, Vector3(0.0, 0.0, 90.0), 10)

	# 4. Деталізований Чарджер (Supercharger) з капота: ребра, шків + ремінь, bug catcher + 3 червоні заслінки
	if not is_tf and bool(specs.get("hood_charger", false)):
		var blw: Node3D = Node3D.new()
		blw.name = "HoodSupercharger"
		_styling_root.add_child(blw)
		# Базова плита, що щільно входить у капот
		_add_prim_box(blw, Vector3(0.0, hood_y - 0.01, hood_z), Vector3(0.40, 0.12, 0.54), dark_m)
		# Ребристий алюмінієвий корпус нагнітача + два бічні роторні барабани
		_add_prim_box(blw, Vector3(0.0, hood_y + 0.07, hood_z), Vector3(0.32, 0.11, 0.46), alu_m)
		for rx: float in [-0.125, 0.125]:
			_add_prim_cyl(blw, Vector3(rx, hood_y + 0.075, hood_z), 0.068, 0.068, 0.45, alu_m, Vector3(90.0, 0.0, 0.0), 14)
		for fi: int in range(-3, 4):
			_add_prim_box(blw, Vector3(0.0, hood_y + 0.075, hood_z + float(fi) * 0.062), Vector3(0.385, 0.125, 0.014), chr_m)
		# Передній носок приводу, верхній хромований шків, нижній шків та гумовий ремінь
		_add_prim_cyl(blw, Vector3(0.0, hood_y + 0.075, hood_z + 0.27), 0.042, 0.052, 0.10, alu_m, Vector3(90.0, 0.0, 0.0), 12)
		var p_up: Vector3 = Vector3(0.0, hood_y + 0.075, hood_z + 0.335)
		var p_dn: Vector3 = Vector3(0.0, hood_y - 0.11, hood_z + 0.335)
		_add_prim_cyl(blw, p_up, 0.074, 0.074, 0.048, chr_m, Vector3(90.0, 0.0, 0.0), 16)
		_add_prim_cyl(blw, p_up + Vector3(0.0, 0.0, 0.025), 0.038, 0.038, 0.012, dark_m, Vector3(90.0, 0.0, 0.0), 12)
		_add_prim_cyl(blw, p_dn, 0.058, 0.058, 0.046, dark_m, Vector3(90.0, 0.0, 0.0), 14)
		_add_prim_cyl(blw, Vector3(0.078, hood_y - 0.015, hood_z + 0.335), 0.024, 0.024, 0.044, chr_m, Vector3(90.0, 0.0, 0.0), 10)
		for bx_s: float in [-0.068, 0.068]:
			_add_prim_box(blw, Vector3(bx_s, hood_y - 0.018, hood_z + 0.335), Vector3(0.014, 0.19, 0.042), rub_m, Vector3(0.0, 0.0, -bx_s * 55.0))
		# Повітрозабірник "Bug Catcher": верхній/нижній та бічні обводи + темна глибина + 3 червоні заслінки
		var sc_y: float = hood_y + 0.195
		var sc_z: float = hood_z + 0.04
		_add_prim_box(blw, Vector3(0.0, sc_y + 0.052, sc_z), Vector3(0.36, 0.018, 0.38), chr_m, Vector3(5.0, 0.0, 0.0))
		_add_prim_box(blw, Vector3(0.0, sc_y - 0.048, sc_z), Vector3(0.36, 0.018, 0.38), chr_m, Vector3(-3.0, 0.0, 0.0))
		for sx: float in [-0.172, 0.172]:
			_add_prim_box(blw, Vector3(sx, sc_y, sc_z), Vector3(0.018, 0.115, 0.38), chr_m)
		_add_prim_box(blw, Vector3(0.0, sc_y, sc_z - 0.185), Vector3(0.34, 0.105, 0.022), chr_m)
		_add_prim_box(blw, Vector3(0.0, sc_y, sc_z + 0.04), Vector3(0.32, 0.090, 0.28), void_m)
		_add_prim_cyl(blw, Vector3(0.0, sc_y, sc_z + 0.178), 0.006, 0.006, 0.35, chr_m, Vector3(0.0, 0.0, 90.0), 8)
		for vx: float in [-0.10, 0.0, 0.10]:
			_add_prim_cyl(blw, Vector3(vx, sc_y, sc_z + 0.178), 0.039, 0.039, 0.008, red_m, Vector3(72.0, 0.0, 0.0), 14)

	# 5. Порожнистий вихлоп у капот (Hood Exit) з обпаленим титаном і термокільцями
	if not is_tf and bool(specs.get("hood_exit", false)):
		var hex_n: Node3D = Node3D.new()
		hex_n.name = "HoodExitExhaust"
		_styling_root.add_child(hex_n)
		var hz_pipe: float = hood_z + (0.28 if hood_z >= 0.0 else -0.18)
		var bf_mat: StandardMaterial3D = _get_flame_mat("bf_outer", Color(1.0, 0.44, 0.08, 0.90), 4.8)
		var hood_pipe_mesh: ArrayMesh = _make_hollow_bevel_pipe_mesh(0.044, 0.037, 0.145, 0.026, 16, true)
		for sx: float in [-1.0, 1.0]:
			var px: float = sx * w * 0.20
			_add_prim_cyl(hex_n, Vector3(px, hood_y + 0.005, hz_pipe), 0.064, 0.068, 0.018, dark_m, Vector3.ZERO, 14)
			for bi: int in range(4):
				var ba: float = TAU * float(bi) / 4.0 + 0.78
				_add_prim_cyl(hex_n, Vector3(px + cos(ba) * 0.054, hood_y + 0.016, hz_pipe + sin(ba) * 0.054), 0.005, 0.005, 0.008, chr_m, Vector3.ZERO, 6)
			var pmi: MeshInstance3D = MeshInstance3D.new()
			pmi.mesh = hood_pipe_mesh
			pmi.position = Vector3(px, hood_y - 0.01, hz_pipe)
			pmi.rotation_degrees = Vector3(-16.0, 0.0, -sx * 8.0)
			hex_n.add_child(pmi)
			var hcone: MeshInstance3D = _add_prim_cyl(hex_n, Vector3(px, hood_y + 0.28, hz_pipe - 0.05), 0.008, 0.056, 0.42, bf_mat, Vector3(-16.0, 0.0, -sx * 8.0), 10)
			hcone.visible = false
			_hood_flames.append(hcone)

		_hood_particles = GPUParticles3D.new()
		_hood_particles.amount = GameManager.get_particle_amount(8)
		_hood_particles.lifetime = 0.22
		_hood_particles.one_shot = true
		_hood_particles.explosiveness = 0.92
		_hood_particles.emitting = false
		_hood_particles.position = Vector3(0.0, hood_y + 0.14, hz_pipe)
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

	# 5b. Задні порожнисті титанові банки вихлопу (вирівняні з NOS-полум'ям)
	if not is_tf:
		var rex_n: Node3D = Node3D.new()
		rex_n.name = "RearExhaustTips"
		_styling_root.add_child(rex_n)
		var rear_tip_mesh: ArrayMesh = _make_hollow_bevel_pipe_mesh(0.052, 0.044, 0.19, 0.022, 16, true)
		var ex_y: float = maxf(0.18, bb.position.y + 0.10)
		for sx: float in [-0.42, 0.42]:
			_add_prim_cyl(rex_n, Vector3(sx, ex_y, min_z + 0.24), 0.072, 0.072, 0.34, alu_m, Vector3(90.0, 0.0, 0.0), 12)
			var tmi: MeshInstance3D = MeshInstance3D.new()
			tmi.mesh = rear_tip_mesh
			tmi.position = Vector3(sx, ex_y, min_z + 0.08)
			tmi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			rex_n.add_child(tmi)

	# 6. Трубчастий каркас безпеки (Roll Cage) всередині салону
	if not is_tf and has_cage:
		var rc_n: Node3D = Node3D.new()
		rc_n.name = "RollCage"
		_styling_root.add_child(rc_n)
		var cab_x: float = w * 0.29
		var y_fl: float = bb.position.y + 0.22
		var y_mid: float = bb.position.y + bb.size.y * 0.50
		var y_top: float = bb.position.y + bb.size.y * 0.78
		var z_rear: float = cz - bb.size.z * 0.15
		var z_front: float = cz + bb.size.z * 0.09
		var z_dash: float = cz + bb.size.z * 0.16
		var r_tube: float = 0.020
		# Головна дуга + верхні поперечини + задній X-підкіс
		var rl_bot: Vector3 = Vector3(-cab_x, y_fl, z_rear)
		var rr_bot: Vector3 = Vector3(cab_x, y_fl, z_rear)
		var rl_top: Vector3 = Vector3(-cab_x * 0.84, y_top, z_rear + 0.04)
		var rr_top: Vector3 = Vector3(cab_x * 0.84, y_top, z_rear + 0.04)
		var fl_top: Vector3 = Vector3(-cab_x * 0.80, y_top - 0.03, z_front)
		var fr_top: Vector3 = Vector3(cab_x * 0.80, y_top - 0.03, z_front)
		var fl_bot: Vector3 = Vector3(-cab_x, y_fl + 0.08, z_dash)
		var fr_bot: Vector3 = Vector3(cab_x, y_fl + 0.08, z_dash)
		_add_tube_between(rc_n, rl_bot, rl_top, r_tube, cage_m, 8)
		_add_tube_between(rc_n, rr_bot, rr_top, r_tube, cage_m, 8)
		_add_tube_between(rc_n, rl_top, rr_top, r_tube, cage_m, 8)
		_add_tube_between(rc_n, fl_top, fr_top, r_tube, cage_m, 8)
		_add_tube_between(rc_n, rl_top, fl_top, r_tube, cage_m, 8)
		_add_tube_between(rc_n, rr_top, fr_top, r_tube, cage_m, 8)
		_add_tube_between(rc_n, fl_top, fl_bot, r_tube, cage_m, 8)
		_add_tube_between(rc_n, fr_top, fr_bot, r_tube, cage_m, 8)
		# Діагональний X-хрест у головній дузі та дверні бруси
		_add_tube_between(rc_n, rl_bot + Vector3(0.0, 0.06, 0.0), rr_top, r_tube * 0.88, cage_m, 8)
		_add_tube_between(rc_n, rr_bot + Vector3(0.0, 0.06, 0.0), rl_top, r_tube * 0.88, cage_m, 8)
		_add_tube_between(rc_n, Vector3(-cab_x, y_mid, z_rear), Vector3(-cab_x, y_fl + 0.14, z_dash), r_tube * 0.85, cage_m, 8)
		_add_tube_between(rc_n, Vector3(cab_x, y_mid, z_rear), Vector3(cab_x, y_fl + 0.14, z_dash), r_tube * 0.85, cage_m, 8)
		ch_list.append(rc_n)

	# 7. Трубчастий Вілі-бар (Wheelie Bar) з фермою, X-розпірками та гумовими роликами
	var rear_wm: Node3D = _find_mount("Mount_Wheel_RL")
	_rear_axle_z = rear_wm.position.z if rear_wm != null else (min_z + bb.size.z * 0.22)
	_wheelie_stop_rad = 0.075
	if bool(specs.get("wheelie_bar", false)):
		var wb_root: Node3D = Node3D.new()
		wb_root.name = "ProceduralWheelieBar"
		_styling_root.add_child(wb_root)
		var ride_off_w: float = float(specs.get("ride_height", 0.0))
		var roller_r: float = 0.056
		var rest_clear: float = 0.085
		var y_ground: float = roller_r + rest_clear - ride_off_w
		var y_lo: float = maxf(y_ground + 0.08, bb.position.y + 0.10)
		var y_hi: float = y_lo + 0.19
		var z_start: float = min_z + 0.18
		var z_end: float = min_z - 1.08
		var z_mid: float = (z_start + z_end) * 0.52
		var lever_arm: float = maxf(0.85, absf(z_end - _rear_axle_z))
		_wheelie_stop_rad = asin(clampf(rest_clear / lever_arm, 0.035, 0.14))
		var rx_in: float = minf(0.32, w * 0.20)
		var rx_out: float = minf(0.26, w * 0.16)
		for sx: float in [-1.0, 1.0]:
			var p_lo0: Vector3 = Vector3(sx * rx_in, y_lo, z_start)
			var p_hi0: Vector3 = Vector3(sx * rx_in, y_hi, z_start)
			var p_end: Vector3 = Vector3(sx * rx_out, y_ground + 0.01, z_end)
			var p_mid_hi: Vector3 = Vector3(sx * lerpf(rx_in, rx_out, 0.55), lerpf(y_hi, y_ground + 0.05, 0.55), z_mid)
			var p_mid_lo: Vector3 = Vector3(sx * lerpf(rx_in, rx_out, 0.55), lerpf(y_lo, y_ground + 0.01, 0.55), z_mid)
			_add_tube_between(wb_root, p_lo0, p_end, 0.013, chr_m, 8)
			_add_tube_between(wb_root, p_hi0, p_end + Vector3(0.0, 0.025, 0.02), 0.012, chr_m, 8)
			_add_tube_between(wb_root, p_mid_lo, p_mid_hi, 0.009, chr_m, 6)
			# Вилка осі та прогумоване коліщатко на анодованій ступиці
			_add_prim_box(wb_root, p_end + Vector3(0.0, 0.01, 0.03), Vector3(0.062, 0.045, 0.07), dark_m)
			_add_prim_cyl(wb_root, Vector3(sx * rx_out, y_ground, z_end), roller_r, roller_r, 0.038, rub_m, Vector3(0.0, 0.0, 90.0), 16)
			_add_prim_cyl(wb_root, Vector3(sx * rx_out, y_ground, z_end), 0.032, 0.032, 0.042, red_m, Vector3(0.0, 0.0, 90.0), 12)
			_add_prim_cyl(wb_root, Vector3(sx * rx_out, y_ground, z_end), 0.012, 0.012, 0.066, chr_m, Vector3(0.0, 0.0, 90.0), 8)
		# Поперечна розпірка та X-ферма між тягами
		_add_tube_between(wb_root, Vector3(-rx_out, y_ground + 0.035, z_end + 0.16), Vector3(rx_out, y_ground + 0.035, z_end + 0.16), 0.012, chr_m, 8)
		_add_tube_between(wb_root, Vector3(-rx_in * 0.94, y_lo + 0.03, z_start - 0.14), Vector3(rx_out * 0.98, y_ground + 0.04, z_end + 0.22), 0.009, chr_m, 6)
		_add_tube_between(wb_root, Vector3(rx_in * 0.94, y_lo + 0.03, z_start - 0.14), Vector3(-rx_out * 0.98, y_ground + 0.04, z_end + 0.22), 0.009, chr_m, 6)
		ch_list.append(wb_root)

	# 8. Гальмівний парашут: тканинний ранець на кронштейні + об'ємний купол зі стропами
	if bool(specs.get("parachute", false)):
		var pr_root: Node3D = Node3D.new()
		pr_root.name = "ProceduralParachute"
		var py: float = 0.62 if is_tf else (bb.position.y + bb.size.y * 0.45)
		pr_root.position = Vector3(0.0, py, min_z - 0.08)
		_styling_root.add_child(pr_root)
		# Зварний металевий кронштейн + монтажна пластина
		_add_prim_box(pr_root, Vector3(0.0, -0.02, 0.11), Vector3(0.16, 0.12, 0.018), dark_m)
		_add_tube_between(pr_root, Vector3(-0.05, -0.05, 0.10), Vector3(0.0, -0.01, -0.02), 0.012, chr_m, 8)
		_add_tube_between(pr_root, Vector3(0.05, -0.05, 0.10), Vector3(0.0, -0.01, -0.02), 0.012, chr_m, 8)
		_add_tube_between(pr_root, Vector3(0.0, 0.03, 0.10), Vector3(0.0, 0.03, -0.02), 0.012, chr_m, 8)
		# Складений тканинний ранець із перехресними стропами
		_add_prim_box(pr_root, Vector3(0.0, 0.025, -0.09), Vector3(0.25, 0.23, 0.17), pack_m, Vector3(-8.0, 0.0, 0.0))
		_add_prim_box(pr_root, Vector3(0.0, 0.025, -0.178), Vector3(0.23, 0.036, 0.014), red_m, Vector3(-8.0, 0.0, 0.0))
		_add_prim_box(pr_root, Vector3(0.0, 0.025, -0.178), Vector3(0.036, 0.21, 0.014), red_m, Vector3(-8.0, 0.0, 0.0))
		_add_prim_cyl(pr_root, Vector3(0.0, 0.025, -0.188), 0.024, 0.024, 0.016, chr_m, Vector3(82.0, 0.0, 0.0), 10)
		_create_deployable_parachute(pr_root)
		ch_list.append(pr_root)

	# 9. Повна процедурна підкапотка + гоночні ковші салону (жодних SimReady-підмін на авто!)
	if not is_tf:
		_build_procedural_engine_bay_and_cabin(bb, specs, hood_y, hood_z, btype_s)

func _build_procedural_engine_bay_and_cabin(bb: AABB, specs: Dictionary, hood_y: float, hood_z: float, btype_s: String) -> void:
	var carb_m: StandardMaterial3D = _get_shared_mat("carbon")
	var chr_m: StandardMaterial3D = _get_shared_mat("chrome")
	var alu_m: StandardMaterial3D = _get_shared_mat("alu")
	var dark_m: StandardMaterial3D = _get_shared_mat("dark")
	var red_m: StandardMaterial3D = _get_shared_mat("red")
	var rub_m: StandardMaterial3D = _get_shared_mat("rubber")
	var sil_m: StandardMaterial3D = _get_shared_mat("silicone_blue")
	var fmic_m: StandardMaterial3D = _get_shared_mat("fmic_core")
	var pack_m: StandardMaterial3D = _get_shared_mat("pack_fabric")

	var gold_m: StandardMaterial3D = StandardMaterial3D.new()
	gold_m.albedo_color = Color(0.84, 0.64, 0.20)
	gold_m.metallic = 0.85
	gold_m.roughness = 0.24

	var nos_blue_m: StandardMaterial3D = StandardMaterial3D.new()
	nos_blue_m.albedo_color = Color(0.06, 0.34, 0.88)
	nos_blue_m.metallic = 0.65
	nos_blue_m.roughness = 0.20
	nos_blue_m.clearcoat_enabled = true
	nos_blue_m.clearcoat = 0.70

	var min_z: float = bb.position.z
	var max_z: float = bb.position.z + bb.size.z
	var cz: float = bb.position.z + bb.size.z * 0.5
	var w: float = bb.size.x

	var bay_parent: Node3D = Node3D.new()
	bay_parent.name = "InternalBayAndCabin"
	bay_parent.visible = (not _is_detailed_glb) or _xray_active
	_styling_root.add_child(bay_parent)
	_internal_bay_root = bay_parent

	# --- A. Підкапотка (суворо всередині AABB моторного відсіку) ---
	var bay_root: Node3D = Node3D.new()
	bay_root.name = "ProceduralEngineBay"
	bay_parent.add_child(bay_root)

	var eng_m: Node3D = _find_mount("Mount_Engine")
	var car_id_bay: String = str(specs.get("car_id", "")).to_lower()
	var car_mod_bay: String = str(specs.get("car_model", "")).to_lower()
	var is_rear_eng: bool = (
		car_id_bay.contains("porsche_911")
		or car_id_bay.contains("lambo_huracan")
		or car_id_bay.contains("bugatti_chiron")
		or car_id_bay.contains("jesko")
		or car_id_bay.contains("koenigsegg")
		or car_mod_bay.contains("jesko")
		or car_mod_bay.contains("koenigsegg")
		or (eng_m != null and eng_m.position.z < 0.0)
	)
	var bay_w: float = clampf(w * 0.64, 0.76, 1.18)
	var bay_y_lo: float = clampf(bb.position.y + 0.14, 0.35, 0.45)
	var bay_y_top: float = clampf(hood_y - 0.04, 0.68, 0.85)
	var ez: float = clampf(min_z + 0.82 if is_rear_eng else max_z - 0.92, min_z + 0.52, max_z - 0.55)
	var ey: float = clampf((bay_y_lo + bay_y_top) * 0.50, 0.46, 0.70)

	var eng_id: String = str(specs.get("eng_id", "eng_stock"))
	var eng_model_s: String = str(specs.get("engine_model", ""))
	var is_v_type: bool = eng_id.contains("v8") or eng_id.contains("v10") or eng_id.contains("w16") or eng_model_s.contains("v8")
	var is_i6: bool = eng_id.contains("rb26") or eng_id.contains("2jz") or eng_model_s.contains("i6")

	# Підрамник / опори двигуна
	_add_prim_box(bay_root, Vector3(0.0, bay_y_lo + 0.02, ez), Vector3(bay_w * 0.88, 0.035, 0.52), dark_m)
	for sx_m: float in [-1.0, 1.0]:
		_add_prim_box(bay_root, Vector3(sx_m * bay_w * 0.42, ey - 0.02, ez), Vector3(0.045, 0.22, 0.58), dark_m)

	if not is_v_type:
		# Рядний мотор (I4 / I6): картер, блок, ГБЦ, клапанна кришка DOHC, котушки, ресивер з раннерами, колектор
		var blk_len: float = 0.52 if is_i6 else 0.40
		var cyl_cnt: int = 6 if is_i6 else 4
		var vc_mat: Material = red_m if (is_i6 or eng_id != "eng_stock") else alu_m
		_add_prim_box(bay_root, Vector3(0.0, bay_y_lo + 0.05, ez), Vector3(0.22, 0.08, blk_len * 0.94), dark_m)
		_add_prim_box(bay_root, Vector3(0.0, ey - 0.02, ez), Vector3(0.21, 0.16, blk_len), alu_m)
		_add_prim_box(bay_root, Vector3(0.0, ey + 0.09, ez), Vector3(0.23, 0.075, blk_len * 1.02), alu_m)
		_add_prim_box(bay_root, Vector3(0.0, minf(bay_y_top - 0.035, ey + 0.155), ez), Vector3(0.22, 0.055, blk_len * 0.98), vc_mat)
		_add_prim_box(bay_root, Vector3(0.0, minf(bay_y_top - 0.015, ey + 0.182), ez), Vector3(0.065, 0.016, blk_len * 0.92), carb_m)
		_add_prim_cyl(bay_root, Vector3(0.05, minf(bay_y_top - 0.005, ey + 0.192), ez + blk_len * 0.36), 0.024, 0.024, 0.018, gold_m, Vector3.ZERO, 12)
		# Шківи ГРМ та ремінь спереду
		var fz_p: float = ez + blk_len * 0.52
		_add_prim_cyl(bay_root, Vector3(-0.045, ey + 0.13, fz_p), 0.036, 0.036, 0.022, gold_m, Vector3(90.0, 0.0, 0.0), 14)
		_add_prim_cyl(bay_root, Vector3(0.045, ey + 0.13, fz_p), 0.036, 0.036, 0.022, gold_m, Vector3(90.0, 0.0, 0.0), 14)
		_add_prim_cyl(bay_root, Vector3(0.0, ey - 0.05, fz_p), 0.046, 0.046, 0.024, dark_m, Vector3(90.0, 0.0, 0.0), 14)
		_add_prim_box(bay_root, Vector3(0.0, ey + 0.04, fz_p - 0.002), Vector3(0.11, 0.18, 0.016), rub_m)
		# Впускний ресивер зліва (-X) + раннери + дросель
		var plen_x: float = -0.20
		_add_prim_cyl(bay_root, Vector3(plen_x, ey + 0.09, ez), 0.048, 0.048, blk_len * 0.88, alu_m, Vector3(90.0, 0.0, 0.0), 14)
		_add_prim_cyl(bay_root, Vector3(plen_x, ey + 0.09, ez + blk_len * 0.48), 0.036, 0.038, 0.06, chr_m, Vector3(90.0, 0.0, 0.0), 12)
		for ci: int in range(cyl_cnt):
			var t_c: float = (float(ci) / float(maxi(1, cyl_cnt - 1))) - 0.5
			var rz: float = ez + t_c * (blk_len * 0.78)
			_add_tube_between(bay_root, Vector3(-0.10, ey + 0.10, rz), Vector3(plen_x + 0.02, ey + 0.09, rz), 0.018, alu_m, 8)
			_add_tube_between(bay_root, Vector3(0.10, ey + 0.07, rz), Vector3(0.19, ey + 0.01, ez), 0.017, chr_m, 8)
	else:
		# V-подібний мотор (V8 / V10 / W16): розвал блоку, 2 ГБЦ під кутом 45°, клапанні кришки, центральний впуск, колектори
		var v_len: float = 0.54 if eng_id.contains("w16") else (0.48 if eng_id.contains("v10") else 0.44)
		var v_banks: int = 5 if eng_id.contains("v10") else 4
		_add_prim_box(bay_root, Vector3(0.0, bay_y_lo + 0.05, ez), Vector3(0.26, 0.08, v_len * 0.92), dark_m)
		_add_prim_box(bay_root, Vector3(0.0, ey - 0.02, ez), Vector3(0.25, 0.15, v_len), alu_m)
		for sx_v: float in [-1.0, 1.0]:
			_add_prim_box(bay_root, Vector3(sx_v * 0.135, ey + 0.07, ez), Vector3(0.13, 0.09, v_len * 0.98), alu_m, Vector3(0.0, 0.0, -sx_v * 38.0))
			_add_prim_box(bay_root, Vector3(sx_v * 0.175, minf(bay_y_top - 0.04, ey + 0.115), ez), Vector3(0.115, 0.055, v_len * 0.95), red_m, Vector3(0.0, 0.0, -sx_v * 38.0))
			for bi_v: int in range(v_banks):
				var tz: float = ez + ((float(bi_v) / float(maxi(1, v_banks - 1))) - 0.5) * (v_len * 0.78)
				_add_tube_between(bay_root, Vector3(sx_v * 0.21, ey + 0.05, tz), Vector3(sx_v * 0.26, ey - 0.03, ez), 0.017, chr_m, 8)
		if not bool(specs.get("hood_charger", false)):
			_add_prim_box(bay_root, Vector3(0.0, minf(bay_y_top - 0.035, ey + 0.125), ez), Vector3(0.20, 0.07, v_len * 0.88), carb_m)
			_add_prim_cyl(bay_root, Vector3(0.0, minf(bay_y_top - 0.03, ey + 0.13), ez + v_len * 0.48), 0.040, 0.042, 0.06, chr_m, Vector3(90.0, 0.0, 0.0), 12)
		var fz_v: float = ez + v_len * 0.52
		_add_prim_cyl(bay_root, Vector3(0.0, ey - 0.04, fz_v), 0.052, 0.052, 0.026, dark_m, Vector3(90.0, 0.0, 0.0), 14)
		_add_prim_cyl(bay_root, Vector3(-0.11, ey + 0.04, fz_v), 0.034, 0.034, 0.024, chr_m, Vector3(90.0, 0.0, 0.0), 12)
		_add_prim_cyl(bay_root, Vector3(0.11, ey + 0.04, fz_v), 0.034, 0.034, 0.024, chr_m, Vector3(90.0, 0.0, 0.0), 12)

	# Турбіна / Twin-Turbo + конусний нульовик + пайпінг (або атмосферний впуск із фільтром)
	var trb_y: float = minf(bay_y_top - 0.07, ey + 0.06)
	var trb_x: float = minf(bay_w * 0.34, 0.27)
	if btype_s == "turbo" or btype_s == "twin_turbo":
		var sides_t: Array = [-1.0, 1.0] if btype_s == "twin_turbo" else [1.0]
		for st_var: Variant in sides_t:
			var sxt: float = float(st_var)
			var tx_p: float = sxt * trb_x
			var tz_p: float = clampf(ez + 0.12, min_z + 0.35, max_z - 0.36)
			# Холодна алюмінієва та гаряча темна улитки + синя муфта + червоний конусний нульовик
			_add_prim_cyl(bay_root, Vector3(tx_p, trb_y, tz_p), 0.058, 0.058, 0.046, alu_m, Vector3(90.0, 0.0, 0.0), 14)
			_add_prim_cyl(bay_root, Vector3(tx_p, trb_y, tz_p - 0.048), 0.054, 0.054, 0.044, dark_m, Vector3(90.0, 0.0, 0.0), 14)
			_add_prim_cyl(bay_root, Vector3(tx_p, trb_y, tz_p + 0.065), 0.034, 0.046, 0.075, red_m, Vector3(90.0, 0.0, 0.0), 12)
			var ic_dest: Vector3 = Vector3(sxt * minf(bay_w * 0.38, 0.30), bay_y_lo + 0.08, clampf(max_z - 0.26, ez + 0.18, max_z - 0.18))
			_add_tube_between(bay_root, Vector3(tx_p, trb_y - 0.03, tz_p + 0.01), ic_dest, 0.020, chr_m, 8)
			_add_prim_cyl(bay_root, (Vector3(tx_p, trb_y - 0.03, tz_p + 0.01) + ic_dest) * 0.5, 0.024, 0.024, 0.042, sil_m, Vector3(40.0, 0.0, 0.0), 10)
		var in_p0: Vector3 = Vector3(-minf(bay_w * 0.36, 0.28), bay_y_lo + 0.10, clampf(max_z - 0.28, ez + 0.16, max_z - 0.18))
		var in_p1: Vector3 = Vector3(-0.14 if not is_v_type else 0.0, minf(bay_y_top - 0.05, ey + 0.11), ez + 0.20)
		_add_tube_between(bay_root, in_p0, in_p1, 0.021, chr_m, 8)
	elif not bool(specs.get("hood_charger", false)):
		var af_pos: Vector3 = Vector3(-minf(bay_w * 0.34, 0.28), trb_y, clampf(ez + 0.22, min_z + 0.35, max_z - 0.30))
		_add_tube_between(bay_root, Vector3(-0.12 if not is_v_type else 0.0, ey + 0.10, ez + 0.20), af_pos, 0.024, alu_m, 8)
		_add_prim_cyl(bay_root, af_pos, 0.040, 0.054, 0.095, red_m, Vector3(90.0, 20.0, 0.0), 12)

	# Передній радіатор охолодження з 2 вентиляторами, патрубками, акумулятором і розпіркою стаканів (для передньомоторних і середньомоторних у передньому відсіку)
	if not is_rear_eng:
		var rad_z: float = clampf(max_z - 0.24, ez + 0.28, max_z - 0.16)
		var rad_w: float = minf(bay_w * 0.82, 0.68)
		var rad_h: float = clampf(bay_y_top - bay_y_lo - 0.06, 0.18, 0.30)
		var rad_y: float = bay_y_lo + rad_h * 0.5 + 0.02
		_add_prim_box(bay_root, Vector3(0.0, rad_y, rad_z), Vector3(rad_w, rad_h, 0.042), fmic_m)
		_add_prim_box(bay_root, Vector3(0.0, rad_y + rad_h * 0.5, rad_z), Vector3(rad_w + 0.02, 0.024, 0.052), alu_m)
		for fx_s: float in [-0.16, 0.16]:
			if absf(fx_s) < rad_w * 0.42:
				_add_prim_cyl(bay_root, Vector3(fx_s, rad_y, rad_z - 0.028), rad_h * 0.38, rad_h * 0.38, 0.018, dark_m, Vector3(90.0, 0.0, 0.0), 14)
		_add_tube_between(bay_root, Vector3(0.06, ey + 0.10, ez + 0.18), Vector3(rad_w * 0.32, rad_y + rad_h * 0.36, rad_z - 0.02), 0.016, rub_m, 8)
		# Акумулятор та бачок охолоджуючої рідини
		var bat_x: float = -bay_w * 0.38
		var bat_z: float = clampf(ez - 0.16, cz + 0.22, max_z - 0.34)
		_add_prim_box(bay_root, Vector3(bat_x, bay_y_lo + 0.09, bat_z), Vector3(0.15, 0.14, 0.21), dark_m)
		_add_prim_box(bay_root, Vector3(bat_x, bay_y_lo + 0.165, bat_z), Vector3(0.155, 0.016, 0.215), red_m)
		_add_prim_cyl(bay_root, Vector3(bay_w * 0.38, bay_y_lo + 0.11, bat_z), 0.048, 0.048, 0.15, sil_m, Vector3.ZERO, 12)
		# Верхня розпірка стаканів (Strut Tower Bar)
		if not bool(specs.get("hood_charger", false)):
			var sb_y: float = bay_y_top - 0.018
			var sb_z: float = clampf(ez - 0.04, cz + 0.26, max_z - 0.38)
			for sx_sb: float in [-1.0, 1.0]:
				_add_prim_cyl(bay_root, Vector3(sx_sb * bay_w * 0.42, sb_y - 0.015, sb_z), 0.058, 0.062, 0.024, red_m, Vector3.ZERO, 12)
			_add_tube_between(bay_root, Vector3(-bay_w * 0.42, sb_y, sb_z), Vector3(bay_w * 0.42, sb_y, sb_z), 0.014, alu_m, 8)

	# --- B. Салон: 2 анатомічні гоночні ковші (або 1 при полегшенні) + 4-точкові ремені + спортивне кермо + балон NOS ---
	var cab_root: Node3D = Node3D.new()
	cab_root.name = "ProceduralRacingCabin"
	if _internal_bay_root != null:
		_internal_bay_root.add_child(cab_root)
	else:
		_styling_root.add_child(cab_root)

	var ch_id: String = str(specs.get("chassis_id", "ch_stock"))
	var single_seat: bool = (ch_id == "ch_promod" or ch_id == "ch_carbon" or w < 1.35)
	var seat_x_off: float = clampf(w * 0.19, 0.24, 0.36)
	var seat_y0: float = maxf(0.20, bb.position.y + 0.07)
	var seat_z0: float = cz - bb.size.z * 0.04
	var max_seat_top: float = bb.position.y + bb.size.y * 0.76
	var back_h: float = clampf(max_seat_top - (seat_y0 + 0.14), 0.38, 0.54)

	var seat_sides: Array = [-1.0] if single_seat else [-1.0, 1.0]
	for ss_var: Variant in seat_sides:
		var sxs: float = float(ss_var)
		var sx_pos: float = 0.0 if (w < 1.25) else (sxs * seat_x_off)
		var s_node: Node3D = Node3D.new()
		s_node.position = Vector3(sx_pos, seat_y0, seat_z0)
		cab_root.add_child(s_node)

		# Салазки + нижня подушка + високі бічні валики підтримки стегон
		_add_prim_box(s_node, Vector3(-0.14, 0.018, 0.02), Vector3(0.03, 0.032, 0.44), dark_m)
		_add_prim_box(s_node, Vector3(0.14, 0.018, 0.02), Vector3(0.03, 0.032, 0.44), dark_m)
		_add_prim_box(s_node, Vector3(0.0, 0.055, 0.05), Vector3(0.34, 0.065, 0.42), pack_m, Vector3(5.0, 0.0, 0.0))
		for bx_l: float in [-0.175, 0.175]:
			_add_prim_box(s_node, Vector3(bx_l, 0.095, 0.05), Vector3(0.052, 0.105, 0.42), pack_m, Vector3(5.0, 0.0, -bx_l * 45.0))

		# Нахилена спинка ковша + бічні крила підтримки ребер і плечей + підголівник з вікнами під ремені
		var back_piv: Node3D = Node3D.new()
		back_piv.position = Vector3(0.0, 0.075, -0.14)
		back_piv.rotation_degrees = Vector3(-15.0, 0.0, 0.0)
		s_node.add_child(back_piv)

		_add_prim_box(back_piv, Vector3(0.0, back_h * 0.50, -0.022), Vector3(0.35, back_h, 0.042), carb_m)
		_add_prim_box(back_piv, Vector3(0.0, back_h * 0.46, 0.008), Vector3(0.31, back_h * 0.88, 0.045), pack_m)
		for wx: float in [-0.175, 0.175]:
			var sgn_w: float = 1.0 if wx > 0.0 else -1.0
			_add_prim_box(back_piv, Vector3(wx, back_h * 0.36, 0.055), Vector3(0.046, back_h * 0.62, 0.13), pack_m, Vector3(0.0, -sgn_w * 24.0, 0.0))
			_add_prim_box(back_piv, Vector3(wx * 1.06, back_h * 0.72, 0.065), Vector3(0.044, back_h * 0.24, 0.15), pack_m, Vector3(0.0, -sgn_w * 28.0, 0.0))
		# Підголівник та 2 прорізи під ремені з червоною окантовкою
		_add_prim_box(back_piv, Vector3(0.0, back_h + 0.075, 0.005), Vector3(0.24, 0.15, 0.062), pack_m)
		for hx: float in [-0.075, 0.075]:
			_add_prim_box(back_piv, Vector3(hx, back_h * 0.80, 0.032), Vector3(0.052, 0.036, 0.016), dark_m)
			# 4-точкові червоні гоночні ремені безпеки + центральний замок
			_add_prim_box(back_piv, Vector3(hx * 0.92, back_h * 0.44, 0.038), Vector3(0.044, back_h * 0.72, 0.012), red_m)
		_add_prim_cyl(back_piv, Vector3(0.0, back_h * 0.14, 0.046), 0.028, 0.028, 0.016, alu_m, Vector3(90.0, 0.0, 0.0), 10)
		for lx_b: float in [-0.14, 0.14]:
			_add_prim_box(s_node, Vector3(lx_b * 0.6, 0.095, 0.02), Vector3(0.11, 0.012, 0.040), red_m, Vector3(0.0, 0.0, -lx_b * 65.0))

	# Рульова колонка + кругле спортивне 3-спицеве кермо з червоною нульовою міткою зверху
	var drv_x: float = 0.0 if (w < 1.25) else -seat_x_off
	var sw_y: float = clampf(seat_y0 + back_h * 0.68, bb.position.y + 0.38, max_seat_top - 0.08)
	var sw_z: float = seat_z0 + 0.38
	_add_tube_between(cab_root, Vector3(drv_x, sw_y - 0.11, sw_z + 0.24), Vector3(drv_x, sw_y, sw_z), 0.024, dark_m, 10)
	var sw_piv: Node3D = Node3D.new()
	sw_piv.position = Vector3(drv_x, sw_y, sw_z)
	sw_piv.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	cab_root.add_child(sw_piv)
	_add_prim_torus(sw_piv, Vector3.ZERO, 0.125, 0.162, pack_m, Vector3(90.0, 0.0, 0.0), 24, 10)
	_add_prim_torus(sw_piv, Vector3(0.0, 0.143, 0.0), 0.016, 0.023, red_m, Vector3(0.0, 0.0, 90.0), 10, 8)
	_add_prim_cyl(sw_piv, Vector3.ZERO, 0.042, 0.046, 0.032, dark_m, Vector3(90.0, 0.0, 0.0), 12)
	_add_prim_cyl(sw_piv, Vector3(0.0, 0.0, -0.017), 0.018, 0.018, 0.008, red_m, Vector3(90.0, 0.0, 0.0), 10)
	for sp_ang: float in [0.0, 180.0, -90.0]:
		var ar: float = deg_to_rad(sp_ang)
		_add_tube_between(sw_piv, Vector3(cos(ar) * 0.035, sin(ar) * 0.035, 0.0), Vector3(cos(ar) * 0.135, sin(ar) * 0.135, -0.008), 0.012, alu_m, 6)

	# Синій глянцевий балон NOS у салоні/багажнику при встановленій закисі азоту
	if float(specs.get("nos_hp", 0.0)) > 0.0 or not str(specs.get("nos_model", "")).is_empty():
		var nb_x: float = seat_x_off * 0.85 if single_seat else 0.0
		var nb_z: float = seat_z0 + 0.04 if single_seat else clampf(seat_z0 - 0.52, min_z + 0.35, cz - 0.18)
		var nb_piv: Node3D = Node3D.new()
		nb_piv.position = Vector3(nb_x, seat_y0 + 0.11, nb_z)
		nb_piv.rotation_degrees = Vector3(76.0, 0.0, 0.0)
		cab_root.add_child(nb_piv)
		_add_prim_cyl(nb_piv, Vector3.ZERO, 0.072, 0.072, 0.36, nos_blue_m, Vector3.ZERO, 16)
		_add_prim_cyl(nb_piv, Vector3(0.0, 0.20, 0.0), 0.034, 0.070, 0.06, nos_blue_m, Vector3.ZERO, 14)
		_add_prim_cyl(nb_piv, Vector3(0.0, 0.25, 0.0), 0.018, 0.022, 0.055, gold_m, Vector3.ZERO, 10)
		_add_prim_cyl(nb_piv, Vector3(0.0, 0.08, 0.0), 0.076, 0.076, 0.024, chr_m, Vector3.ZERO, 14)
		_add_prim_cyl(nb_piv, Vector3(0.0, -0.08, 0.0), 0.076, 0.076, 0.024, chr_m, Vector3.ZERO, 14)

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

	for i: int in range(_all_car_meshes.size()):
		var mi: MeshInstance3D = _all_car_meshes[i]
		if not is_instance_valid(mi):
			continue
		if enabled:
			mi.material_override = _xray_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var orig_m: Material = _saved_mat_overrides[i] if i < _saved_mat_overrides.size() else null
			mi.material_override = orig_m
			var orig_sh: int = _saved_cast_shadows[i] if i < _saved_cast_shadows.size() else int(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			mi.cast_shadow = orig_sh as GeometryInstance3D.ShadowCastingSetting

	if not enabled and (not _is_native_kit) and (not _is_fallback_car):
		for pt: Dictionary in _paint_targets:
			var pt_mi: MeshInstance3D = pt["mesh"] as MeshInstance3D
			var pt_si: int = int(pt["surface"])
			if pt_mi != null and is_instance_valid(pt_mi) and pt_mi.mesh != null:
				pt_mi.material_override = null
				var app_m: Material = pt.get("applied_mat") as Material
				pt_mi.set_surface_override_material(pt_si, app_m)

	_update_internal_part_visibility(enabled, highlight_category)
	if _filler_root != null and is_instance_valid(_filler_root):
		_filler_root.visible = not enabled
	if _internal_bay_root != null and is_instance_valid(_internal_bay_root):
		_internal_bay_root.visible = enabled or (not _is_detailed_glb)
	if _styling_root != null and is_instance_valid(_styling_root):
		_styling_root.visible = true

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
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.88),
		Color(0.0, 0.0, 0.0, 0.48),
		Color(0.0, 0.0, 0.0, 0.0)
	])
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.width = 128
	gtex.height = 128
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.gradient = grad
	_tex_cache["blob_shadow"] = gtex
	return gtex

static func _beam_cone_tex() -> Texture2D:
	if _tex_cache.has("beam_cone"):
		return _tex_cache["beam_cone"] as Texture2D
	var img: Image = Image.create(16, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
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
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat_cache["blob_shadow_mat"] = mat

	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(bb.size.x * 1.26, bb.size.z * 1.14)
	_blob_shadow = MeshInstance3D.new()
	_blob_shadow.name = "ContactShadow"
	_blob_shadow.mesh = qm
	_blob_shadow.material_override = mat
	_blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blob_shadow.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_blob_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var cz: float = bb.position.z + bb.size.z * 0.5
	_blob_shadow.position = Vector3(0.0, 0.015, cz)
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

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gores: int = 12
	var rings_p: Array[Vector2] = [
		Vector2(-3.05, 0.94),
		Vector2(-3.42, 1.06),
		Vector2(-3.86, 0.92),
		Vector2(-4.18, 0.56),
		Vector2(-4.32, 0.22)
	]
	var col_a: Color = Color(0.92, 0.14, 0.08)
	var col_b: Color = Color(0.95, 0.95, 0.96)
	var y_off: float = 0.26
	for r_i: int in range(rings_p.size() - 1):
		var ra: Vector2 = rings_p[r_i]
		var rb: Vector2 = rings_p[r_i + 1]
		for g: int in range(gores):
			var a0: float = TAU * float(g) / float(gores)
			var a1: float = TAU * float(g + 1) / float(gores)
			var puff: float = 1.05 if (r_i == 1 or r_i == 2) else 1.0
			var c: Color = col_a if (g % 2 == 0) else col_b
			var p00: Vector3 = Vector3(cos(a0) * ra.y * puff, sin(a0) * ra.y * puff + y_off, ra.x)
			var p01: Vector3 = Vector3(cos(a1) * ra.y * puff, sin(a1) * ra.y * puff + y_off, ra.x)
			var p10: Vector3 = Vector3(cos(a0) * rb.y * puff, sin(a0) * rb.y * puff + y_off, rb.x)
			var p11: Vector3 = Vector3(cos(a1) * rb.y * puff, sin(a1) * rb.y * puff + y_off, rb.x)
			st.set_color(c)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var dome_mi: MeshInstance3D = MeshInstance3D.new()
	dome_mi.mesh = st.commit()
	dome_mi.material_override = _get_shared_mat("canopy_vc")
	_parachute_canopy.add_child(dome_mi)

	var line_mat: StandardMaterial3D = _get_shared_mat("shroud")
	var swivel_pt: Vector3 = Vector3(0.0, 0.06, -0.78)
	_add_tube_between(_parachute_canopy, Vector3(0.0, 0.02, -0.05), swivel_pt, 0.011, line_mat, 6)
	for s: int in range(8):
		var a: float = TAU * float(s) / 8.0
		var rim_pt: Vector3 = Vector3(cos(a) * 0.92, sin(a) * 0.92 + y_off, -3.05)
		_add_tube_between(_parachute_canopy, swivel_pt, rim_pt, 0.006, line_mat, 5)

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
			var src: Material = mi.get_active_material(i)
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
