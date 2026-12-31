class_name SimReadyLoader
extends RefCounted

const BASE_DIR: String = "res://models/simready/"

static var _scene_cache: Dictionary = {}
static var _aabb_cache: Dictionary = {}
static var loaded_count: int = 0

static func reset_counter() -> void:
	loaded_count = 0

static func _load_via_gltf(path: String) -> PackedScene:
	if not FileAccess.file_exists(path):
		return null
	var buf: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if buf.size() < 20:
		return null
	var doc: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	var err: int = doc.append_from_buffer(buf, "", state)
	if err != OK:
		return null
	var root_n: Node = doc.generate_scene(state)
	if root_n == null:
		return null
	var ps: PackedScene = PackedScene.new()
	if ps.pack(root_n) == OK:
		root_n.queue_free()
		return ps
	root_n.queue_free()
	return null

static func load_scene(rel_name: String) -> PackedScene:
	if _scene_cache.has(rel_name):
		var cached: Variant = _scene_cache.get(rel_name, null)
		if cached is PackedScene:
			return cached as PackedScene
		return null
	var path: String = BASE_DIR + rel_name
	var ps: PackedScene = null
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is PackedScene:
			ps = res as PackedScene
	if ps == null:
		ps = _load_via_gltf(path)
	_scene_cache[rel_name] = ps
	return ps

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

static func compute_world_aabb(root: Node3D) -> AABB:
	var result: AABB = AABB()
	var has_bounds: bool = false
	var use_global: bool = root.is_inside_tree()
	var root_xf: Transform3D = root.global_transform if use_global else root.transform
	var stack: Array = [[root, root_xf]]
	while stack.size() > 0:
		var entry: Array = stack.pop_back()
		var n: Node = entry[0]
		var xf: Transform3D = entry[1]
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n as MeshInstance3D
			if mi.mesh != null:
				var m_xf: Transform3D = mi.global_transform if (use_global and mi.is_inside_tree()) else xf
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
					var pt: Vector3 = m_xf * (corners[ci] as Vector3)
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
				var next_xf: Transform3D = ch3.global_transform if (use_global and ch3.is_inside_tree()) else (xf * ch3.transform)
				stack.append([ch3, next_xf])
	if not has_bounds:
		return AABB(root.position, Vector3.ZERO)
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
		if cur is GeometryInstance3D:
			var gi: GeometryInstance3D = cur as GeometryInstance3D
			gi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if not cast_shadows:
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if vis_end > 0.0:
				gi.visibility_range_end = vis_end
				gi.visibility_range_end_margin = 0.0
				gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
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
	var s: float = clampf(target_size / ref_dim, 0.0005, 500.0)
	var center: Vector3 = box.position + box.size * 0.5
	inner.transform = Transform3D.IDENTITY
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
	var wbox: AABB = compute_world_aabb(wrapper)
	var base_y: float = parent.global_position.y + pos.y if parent.is_inside_tree() else pos.y
	var min_y: float = wbox.position.y - base_y
	wrapper.position.y -= min_y
	loaded_count += 1
	return wrapper
