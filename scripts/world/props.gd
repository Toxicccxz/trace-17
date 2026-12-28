class_name Props
extends RefCounted
## glTF 模型摆放工具：支持只保留多变体文件中的部分子网格、自动落地居中、盒体碰撞。

static var _scenes := {}


static func scene(id: String) -> PackedScene:
	if _scenes.has(id):
		return _scenes[id]
	var path := "res://assets/models/%s/%s_1k.gltf" % [id, id]
	var ps: PackedScene = null
	if ResourceLoader.exists(path):
		ps = load(path)
	else:
		push_warning("缺少模型: " + path)
	_scenes[id] = ps
	return ps


## 摆放模型。keep: 只保留这些名字的网格节点；center: 以保留部分的包围盒底面中心为原点
static func spawn(parent: Node, id: String, pos: Vector3, rot_deg := Vector3.ZERO, scl := 1.0,
		keep: Array = [], collide := true, center := true) -> Node3D:
	var ps := scene(id)
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	if keep.size() > 0:
		_filter(inst, keep)
	var holder := Node3D.new()
	holder.name = id
	holder.add_child(inst)
	var box := aabb_of(inst, Transform3D.IDENTITY)
	if center:
		inst.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
		box.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	parent.add_child(holder)
	holder.position = pos
	holder.rotation_degrees = rot_deg
	holder.scale = Vector3.ONE * scl
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = box.size
		cs.shape = bs
		cs.position = box.get_center()
		body.add_child(cs)
		holder.add_child(body)
	return holder


static func _filter(n: Node, keep: Array) -> void:
	var kill := []
	for c in n.get_children():
		if c is MeshInstance3D and not keep.has(String(c.name)):
			kill.append(c)
		else:
			_filter(c, keep)
	for c in kill:
		n.remove_child(c)
		c.free()


static func aabb_of(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var stack := [[n, xf]]
	while stack.size() > 0:
		var it: Array = stack.pop_back()
		var node: Node = it[0]
		var t: Transform3D = it[1]
		if node is Node3D:
			t = t * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var b := t * (node as MeshInstance3D).mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for c in node.get_children():
			stack.append([c, t])
	return out


## 取出某个子网格（用于 MultiMesh 批量实例化）
static func find_mesh(id: String, mesh_name: String) -> Mesh:
	var ps := scene(id)
	if ps == null:
		return null
	var inst := ps.instantiate()
	var found: Mesh = null
	var stack := [inst]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and (mesh_name == "" or String(node.name) == mesh_name):
			found = (node as MeshInstance3D).mesh
			break
		stack.append_array(node.get_children())
	inst.free()
	return found


static func set_shadows(n: Node, on: bool) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
