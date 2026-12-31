class_name SimReadyLoader
extends RefCounted

const BASE_DIR: String = "res://models/simready/"

static var _scene_cache: Dictionary = {}
static var _aabb_cache: Dictionary = {}

static func load_scene(rel_name: String) -> PackedScene:
	if _scene_cache.has(rel_name):
		var cached: Variant = _scene_cache.get(rel_name, null)
		if cached is PackedScene:
			return cached as PackedScene
		return null
	var path: String = BASE_DIR + rel_name
	if not ResourceLoader.exists(path):
		_scene_cache[rel_name] = null
		return null
	var res: Resource = ResourceLoader.load(path)
	if res is PackedScene:
		_scene_cache[rel_name] = res
		return res as PackedScene
	_scene_cache[rel_name] = null
	return null

static func compute_local_aabb(root: Node3D) -> AABB:
	var result: AABB = AABB()
	var has_bounds: bool = false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var entry: Array = stack.pop_back()
		var n: Node = entry[0]
		var xf: Transform3D = entry[1]
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n as MeshInstance3D
			if mi.mesh != null:
				var m_aabb: AABB = mi.mesh.get_aabb()
				var corners: Array = [
					m_aabb.position,
					m_aabb.position + Vector3(m_aabb.size.x, 0.0, 0.0),
					m_aabb.position + Vector3(0.0, m_aabb.size.y, 0.0),
					m_aabb.position + Vector3(0.0, 0.0, m_aabb.size.z),
					m_aabb.position + Vector3(m_aabb.size.x, m_aabb.size.y, 0.0),
					m_aabb.position + Vector3(m_aabb.size.x, 0.0, m_aabb.size.z),
					m_aabb.position + Vector3(0.0, m_aabb.size.y, m_aabb.size.z),
					m_aabb.position + m_aabb.size
				]
				for ci in range(corners.size()):
					var pt: Vector3 = xf * (corners[ci] as Vector3)
					if not has_bounds:
						result = AABB(pt, Vector3.ZERO)
						has_bounds = true
					else:
						result = result.expand(pt)
		var count: int = n.get_child_count()
		for i in range(count):
			var ch: Node = n.get_child(i)
			if ch is Node3D:
				var ch3: Node3D = ch as Node3D
				stack.append([ch3, xf * ch3.transform])
	if not has_bounds:
		return AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	return result

static func _get_cached_aabb(rel_name: String, inst: Node3D) -> AABB:
	if _aabb_cache.has(rel_name):
		var v: Variant = _aabb_cache.get(rel_name)
		if v is AABB:
			return v as AABB
	var box: AABB = compute_local_aabb(inst)
	_aabb_cache[rel_name] = box
	return box

static func _apply_mobile_flags(node: Node, vis_end: float, cast_shadows: bool) -> void:
	var stack: Array = [node]
	while stack.size() > 0:
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			if not cast_shadows:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if vis_end > 0.0:
				mi.visibility_range_end = vis_end
				mi.visibility_range_end_margin = 0.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		var c: int = cur.get_child_count()
		for i in range(c):
			stack.append(cur.get_child(i))

static func _axis_extent(box: AABB, axis: String) -> float:
	if axis == "x":
		return maxf(box.size.x, 0.001)
	if axis == "z":
		return maxf(box.size.z, 0.001)
	if axis == "max":
		return maxf(box.size.x, maxf(box.size.y, maxf(box.size.z, 0.001)))
	return maxf(box.size.y, 0.001)

static func spawn_prop(parent: Node3D, rel_name: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, target_size: float = 1.0, axis: String = "y", vis_end: float = 0.0, cast_shadows: bool = false, prop_name: String = "") -> Node3D:
	var scene: PackedScene = load_scene(rel_name)
	if scene == null:
		return null
	var inst_raw: Node = scene.instantiate()
	if not (inst_raw is Node3D):
		inst_raw.queue_free()
		return null
	var inner: Node3D = inst_raw as Node3D
	var box: AABB = _get_cached_aabb(rel_name, inner)
	var ref_dim: float = _axis_extent(box, axis)
	var s: float = target_size / ref_dim
	var center: Vector3 = box.position + box.size * 0.5
	inner.scale = Vector3(s, s, s)
	inner.position = Vector3(-center.x * s, -box.position.y * s, -center.z * s)
	_apply_mobile_flags(inner, vis_end, cast_shadows)
	var wrapper: Node3D = Node3D.new()
	if prop_name != "":
		wrapper.name = prop_name
	wrapper.position = pos
	wrapper.rotation_degrees = rot_deg
	wrapper.add_child(inner)
	parent.add_child(wrapper)
	return wrapper

static func spawn_part_centered(parent: Node3D, rel_name: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, target_size: float = 0.5, axis: String = "max", cast_shadows: bool = false, prop_name: String = "") -> Node3D:
	var scene: PackedScene = load_scene(rel_name)
	if scene == null:
		return null
	var inst_raw: Node = scene.instantiate()
	if not (inst_raw is Node3D):
		inst_raw.queue_free()
		return null
	var inner: Node3D = inst_raw as Node3D
	var box: AABB = _get_cached_aabb(rel_name, inner)
	var ref_dim: float = _axis_extent(box, axis)
	var s: float = target_size / ref_dim
	var center: Vector3 = box.position + box.size * 0.5
	inner.scale = Vector3(s, s, s)
	inner.position = Vector3(-center.x * s, -center.y * s, -center.z * s)
	_apply_mobile_flags(inner, 0.0, cast_shadows)
	var wrapper: Node3D = Node3D.new()
	if prop_name != "":
		wrapper.name = prop_name
	wrapper.position = pos
	wrapper.rotation_degrees = rot_deg
	wrapper.add_child(inner)
	parent.add_child(wrapper)
	return wrapper
