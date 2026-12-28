extends RefCounted
## 信箱和邻居门窗。既可搭配离线的 Birchwood，也可接入现场生成的同一街区。

var paint := Mats.solid(Color("384347"), 0.33, 0.35, {"clearcoat": 0.26})
var iron := Mats.solid(Color("242830"), 0.44, 0.55)
var zinc := Mats.solid(Color("a6a396"), 0.37, 0.72)
var trim := Mats.solid(Color("c7bfae"), 0.62)
var bronze := Mats.solid(Color("99805a"), 0.39, 0.69)
var b := MeshBuilder.new()


func build(root: Node3D, cache: Node3D = null) -> void:
	b.collide = false
	if cache: _mailbox(cache)
	elif not root.has_node("StaticArrival"): _mailbox(root)
	var neighborhood := root.get_node_or_null("Birchwood")
	if neighborhood == null:
		return
	_resurface(neighborhood.get_node("Ground"))
	_match_foundations(neighborhood)
	if root.has_node("StaticArrival"): return
	for node in neighborhood.get_children():
		var label := String(node.name)
		if not (label.begins_with("Windows") or label == "NeighborWindows"):
			continue
		var group := node as MeshInstance3D
		if group == null or group.mesh == null:
			continue
		var bounds := group.get_aabb()
		if bounds.end.x < -62.0 or bounds.position.x > 62.0 or bounds.end.z < -15.0 or bounds.position.z > 57.0:
			continue
		_frames(group)
		if not b.is_empty():
			var details := b.commit(cache if cache else neighborhood, "Joinery_" + label)
			if cache: details.position.z = 6.
			details.visibility_range_end = 78.0
			details.visibility_range_end_margin = 7.0
			details.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _resurface(ground: MeshInstance3D) -> void:
	for i in ground.mesh.get_surface_count():
		var mat := ground.get_active_material(i) as StandardMaterial3D
		if mat == null or mat.albedo_texture == null: continue
		var path := mat.albedo_texture.resource_path
		var road := path.contains("asphalt_02")
		if not road and not path.contains("concrete_pavement"): continue
		var wear := "asphalt_04" if road else "brushed_concrete_03"
		var patch := Mats.shader_mat("res://shaders/paving.gdshader",{
			"base_map":mat.albedo_texture,"base_n":mat.normal_texture,"base_arm":mat.roughness_texture,
			"wear_map":Mats.tex(Mats.TEX % [wear,wear,"diff"]),
			"wear_n":Mats.tex(Mats.TEX % [wear,wear,"nor_gl"]),
			"wear_arm":Mats.tex(Mats.TEX % [wear,wear,"arm"]),"roadway":road})
		ground.set_surface_override_material(i,patch)


# 烘焙街区保存的是旧的地基颜色，运行时与 HouseKit.foundation 对齐。
func _match_foundations(neighborhood: Node) -> void:
	var tint := Color(.88,.958,1.076)
	var veneer := preload("res://scripts/world/field_house.gd").boards(true)
	var tiles := preload("res://scripts/world/field_house.gd").roof()
	for node in neighborhood.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.name == &"Ground" or part.mesh == null: continue
		for i in part.mesh.get_surface_count():
			var outer := part.mesh.surface_get_material(i) as ShaderMaterial
			if outer and outer.shader == preload("res://shaders/exterior.gdshader"):
				var texture := outer.get_shader_parameter("alb") as Texture2D
				if texture and texture.resource_path.contains("WoodSiding008"):
					part.set_surface_override_material(i,veneer)
				elif texture and texture.resource_path.contains("RoofingTiles003"):
					part.set_surface_override_material(i,tiles)
			var mat := part.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.albedo_texture and mat.albedo_texture.resource_path.contains("concrete_pavement"):
				mat.albedo_color = tint


func _collision(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	cs.position = center
	cs.shape = bounds
	body.add_child(cs)


# 折弯钢板由平底、侧壁与半圆筒组成，前盖与箱身之间留暗缝。
func _shell(material: Material, rear: float, front: float, radius: float) -> void:
	var back_face := []
	var face := []
	var rim: Array[Vector2] = [Vector2(radius, 1.116 - radius)]
	for i in 33:
		var angle := i * PI / 32.0
		rim.append(Vector2(radius * cos(angle), 1.214 + radius * sin(angle)))
	rim.append(Vector2(-radius, 1.116 - radius))
	for point in rim:
		face.append(Vector3(point.x, point.y, front))
		back_face.append(Vector3(point.x, point.y, rear))
	b.poly(material, face, Vector3.BACK)
	b.poly(material, back_face, Vector3.FORWARD)
	for i in rim.size():
		var j := (i + 1) % rim.size()
		var normal_a := Vector3(rim[i].x, rim[i].y - 1.214, 0).normalized()
		var normal_b := Vector3(rim[j].x, rim[j].y - 1.214, 0).normalized()
		if j == 0:
			normal_a = Vector3.DOWN
			normal_b = normal_a
		elif i == 0 or j == rim.size() - 1:
			normal_a = Vector3.RIGHT if i == 0 else Vector3.LEFT
			normal_b = normal_a
		b.quad(material, face[i], face[j], back_face[j], back_face[i], normal_a,
			Color.WHITE, PackedVector2Array(), PackedVector2Array(), [normal_a, normal_b, normal_b, normal_a])


func _mailbox(root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "RuralMailbox"
	body.position = Vector3(-8.6, 0, 23.7)
	root.add_child(body)
	_collision(body, Vector3(0, 0.52, -0.10), Vector3(0.114, 1.04, 0.114))
	_collision(body, Vector3(0, 1.145, 0), Vector3(0.238, 0.356, 0.57))
	var cedar := Mats.pbr("romantic_veneer", 0.72, Color("946549"), {"normal": 0.8})
	var signal_red := Mats.solid(Color("b23020"), 0.34, 0.21, {"clearcoat": 0.55})
	var enamel := Mats.solid(Color("e1dfcd"), 0.44, 0.13)
	var pin_axis := Basis(Vector3.BACK, -PI * 0.5)
	b.bevel = 0.003
	b.box(cedar, Vector3(0, 0.474, -0.10), Vector3(0.106, 0.994, 0.106))
	b.box(cedar, Vector3(0, 0.957, 0), Vector3(0.11, 0.088, 0.485))
	b.beam(cedar, Vector3(0, 0.708, -0.083), Vector3(0, 0.939, 0.151), 0.079, 0.066)
	b.box(iron, Vector3(0, 0.057, -0.10), Vector3(0.111, 0.116, 0.111))
	b.box(iron, Vector3(0, 1.007, 0), Vector3(0.197, 0.019, 0.489))
	_shell(paint, -0.264, 0.244, 0.108)
	_shell(iron, -0.273, -0.262, 0.111)
	_shell(iron, 0.244, 0.249, 0.106)
	_shell(paint, 0.249, 0.263, 0.1115)
	_shell(iron, 0.263, 0.265, 0.095)
	_shell(paint, 0.265, 0.268, 0.091)
	b.box(zinc, Vector3(0, 1.325, 0.226), Vector3(0.025, 0.008, 0.097))
	b.box(zinc, Vector3(0, 1.307, 0.273), Vector3(0.025, 0.038, 0.008))
	b.box(iron, Vector3(0, 1.284, 0.292), Vector3(0.063, 0.014, 0.053))
	b.box(zinc, Vector3(0, 1.28, 0.317), Vector3(0.064, 0.022, 0.006))
	b.cylinder(zinc, Vector3(-0.111, 1.017, 0.248), 0.0064, 0.222, 16, pin_axis)
	for s in [-1.0, 1.0]:
		var x := float(s)
		b.box(iron, Vector3(x * 0.109, 1.03, -0.004), Vector3(0.004, 0.006, 0.495))
		b.box(enamel, Vector3(x * 0.11, 1.141, 0.046), Vector3(0.005, 0.103, 0.252))
		for z in [-0.209, 0.19]:
			b.cylinder(zinc, Vector3(0.107 * x, 1.054, z), 0.005, 0.004, 12, Basis(Vector3.BACK, -PI * x * 0.5))
		for z in [-0.062, 0.154]:
			b.cylinder(zinc, Vector3(0.112 * x, 1.14, z), 0.004, 0.002, 12, Basis(Vector3.BACK, -PI * x * 0.5))
		var numbers := TextMesh.new()
		numbers.text = "238"
		numbers.font_size = 64
		numbers.pixel_size = 0.00129
		numbers.depth = 0.0014
		b.append_arrays(iron, numbers.get_mesh_arrays(), Transform3D(Basis(Vector3.UP, PI * x * 0.5), Vector3(0.1133 * x, 1.144, 0.046)))
	# 邮递信号旗的轴座、止动销和冲压翻边。
	b.cylinder(iron, Vector3(0.107, 1.136, -0.149), 0.03, 0.014, 28, pin_axis)
	b.box(signal_red, Vector3(0.124, 1.255, -0.149), Vector3(0.008, 0.257, 0.025))
	b.box(signal_red, Vector3(0.124, 1.349, -0.112), Vector3(0.008, 0.069, 0.096))
	b.cylinder(zinc, Vector3(0.128, 1.136, -0.149), 0.011, 0.005, 8, pin_axis)
	b.cylinder(zinc, Vector3(0.108, 1.158, -0.17), 0.005, 0.022, 12, pin_axis)
	b.commit(body, "CedarPostAndBox")
	b.bevel = 0.0


# 保留烘焙网格的随机种子。只从原始四边形读取窗洞，几何层不重建房屋。
func _frames(group: MeshInstance3D) -> void:
	var seen := {}
	for surface in group.mesh.get_surface_count():
		var material := group.mesh.surface_get_material(surface)
		var arrays := group.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if material is ShaderMaterial and arrays[Mesh.ARRAY_TEX_UV2] != null:
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var scale_m: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in vertices.size():
				if uv[i].length_squared() > 0.001 or seen.has(vertices[i]):
					continue
				seen[vertices[i]] = true
				var normal := normals[i].snapped(Vector3.ONE)
				var horizontal := Vector3.UP.cross(normal)
				var center := group.transform * (vertices[i] + 0.5 * (horizontal * scale_m[i].x + Vector3.UP * scale_m[i].y))
				if absf(center.x) > 57.0 or absf(center.z - 22.0) > 25.0:
					continue
				b.xf = Transform3D(Basis(horizontal, Vector3.UP, normal), center)
				_sash(scale_m[i])
		elif material is StandardMaterial3D and material.emission_enabled:
			# 一个门灯含六面、每面六顶点。入口和车库的发光面大小不同。
			for first in range(0, vertices.size() - 35, 36):
				var volume := AABB(vertices[first], Vector3.ZERO)
				for i in range(first + 1, first + 36):
					volume = volume.expand(vertices[i])
				var center := group.transform * volume.get_center()
				if absf(center.x) > 57.0 or absf(center.z - 22.0) > 15.0:
					continue
				var direction := 1.0 if center.z < 22.0 else -1.0
				var orientation := Basis(Vector3.RIGHT * direction, Vector3.UP, Vector3.BACK * direction)
				if absf(volume.size.y - 0.24) < 0.01:
					b.xf = Transform3D(orientation, center - orientation * Vector3(0.75, 2.4, 0.08))
					_porch(roundi(absf(center.x) * 0.05) + (1 if direction < 0 else 0))
				elif absf(volume.size.y - 0.2) < 0.01:
					b.xf = Transform3D(orientation, center - orientation * Vector3(2.8, 2.35, 0.08))
					_garage()
	b.xf = Transform3D.IDENTITY


func _sash(size_m: Vector2) -> void:
	var width := size_m.x
	var height := size_m.y
	for s in [-1.0, 1.0]:
		var side := float(s)
		b.box(trim, Vector3((width * 0.5 - 0.018) * side, 0, 0.017), Vector3(0.036, height, 0.034))
		b.box(trim, Vector3(0, (height * 0.5 - 0.02) * side, 0.015), Vector3(width - 0.072, 0.04, 0.03))
		b.box(trim, Vector3(0, height * 0.25 * side, 0.009), Vector3(0.027, height * 0.5 - 0.048, 0.023))
	b.box(trim, Vector3(0, 0, 0.022), Vector3(width - 0.059, 0.05, 0.044))
	b.box(trim, Vector3(0, -height * 0.5 - 0.068, 0.053), Vector3(width + 0.288, 0.049, 0.106))


func _light_case(p: Vector3) -> void:
	b.box(iron, p - Vector3(0, 0, 0.064), Vector3(0.213, 0.33, 0.047))
	for s in [-1.0, 1.0]:
		var side := float(s)
		b.box(iron, p + Vector3(0, 0.122 * side, 0), Vector3(0.197, 0.034, 0.171))
		b.box(iron, p + Vector3(side * 0.067, 0, 0.053), Vector3(0.016, 0.227, 0.017))
	b.box(iron, p + Vector3(0, 0, 0.053), Vector3(0.164, 0.013, 0.018))


func _porch(style: int) -> void:
	var fascia := Mats.solid(Color("e6dfca"), 0.62)
	var graphite := Mats.solid(Color("414548"), 0.48, 0.18)
	var slab := Mats.pbr("grooved_concrete_driveway", 3.2, Color("c5bca9"), {"normal": 0.5})
	var mat := Mats.pbr("dirty_carpet", 0.59, Color("a9987d"))
	var cedar := Mats.solid(Color("6a503b"), 0.56)
	var rail := trim if style % 3 != 1 else iron
	_light_case(Vector3(0.75, 2.4, 0.08))
	# 踏步、橡胶门垫、黄铜锁与猫眼。
	b.box(slab, Vector3(0, 0.449, 0.614), Vector3(1.644, 0.046, 1.226))
	b.box(slab, Vector3(0, 0.228, 1.363), Vector3(1.646, 0.044, 0.347))
	b.box(iron, Vector3(0, 0.476, 0.397), Vector3(0.84, 0.008, 0.522))
	b.box(mat, Vector3(0, 0.484, 0.397), Vector3(0.787, 0.013, 0.477))
	b.box(zinc, Vector3(0, 0.492, 0.066), Vector3(1.02, 0.032, 0.123))
	var axis := Basis(Vector3.RIGHT, PI * 0.5)
	for y in [1.44, 1.596]:
		b.cylinder(bronze, Vector3(0.385, y, 0.022), 0.04, 0.026, 14, axis)
	b.cylinder(bronze, Vector3(0.385, 1.44, 0.039), 0.016, 0.073, 12, axis)
	b.cylinder(bronze, Vector3(0.385, 1.44, 0.082), 0.034, 0.048, 16, axis)
	b.cylinder(bronze, Vector3(0, 1.986, 0.018), 0.019, 0.025, 12, axis)
	var freestanding := style % 3 != 0
	var run := 1.45 if freestanding else 0.82
	var fall := 0.19 if freestanding else 0.11
	var rise := Basis(Vector3.RIGHT, atan(fall / run))
	b.box(graphite, Vector3(0, 3.118 - fall * 0.5, run * 0.5), Vector3(2.074, 0.081, run + 0.081), rise)
	b.box(fascia, Vector3(0, 3.033 - fall, run - 0.041), Vector3(2.005, 0.134, 0.088))
	b.box(fascia, Vector3(0, 2.755, 0.056), Vector3(1.314, 0.092, 0.109))
	if freestanding:
		b.box(trim, Vector3(0, 2.812, 1.058), Vector3(1.81, 0.108, 0.145))
	for s in [-1.0, 1.0]:
		var side := float(s)
		b.box(trim, Vector3(0.957 * side, 3.039 - fall * 0.5, run * 0.5), Vector3(0.061, 0.113, run), rise)
		var x := 0.713 * side
		var post_x := 0.884 * side
		b.box(trim, Vector3(post_x, 3.009 - fall * 0.5, run * 0.5), Vector3(0.066, 0.145, run - 0.05), rise)
		if freestanding:
			b.box(trim, Vector3(x, 1.682, 1.058), Vector3(0.119, 2.448, 0.119))
			b.box(fascia, Vector3(x, 0.716, 1.058), Vector3(0.176, 0.488, 0.176))
			for h in [0.525, 0.967, 2.771]:
				b.box(fascia, Vector3(x, h, 1.058), Vector3(0.203, 0.071, 0.203))
		else:
			b.beam(cedar, Vector3(post_x, 2.428, 0.025), Vector3(post_x, 2.949, 0.608), 0.077, 0.075)
			b.box(rail, Vector3(x, 0.916, 1.058), Vector3(0.082, 0.89, 0.082))
			b.box(trim, Vector3(x, 1.37, 1.058), Vector3(0.112, 0.033, 0.112))
		for h in [0.588, 1.292]:
			b.box(rail, Vector3(x, h, 0.535), Vector3(0.059, 0.061, 1.007))
		for picket in 6:
			b.box(rail, Vector3(x, 0.931, 0.134 + picket * 0.151), Vector3(0.032, 0.688, 0.032))


func _garage() -> void:
	_light_case(Vector3(2.8, 2.35, 0.08))
	# A split concrete apron slopes from the sill down to the flat drive.
	var cement := Mats.pbr("brushed_concrete_03", 2.48, Color(1.31,1.345,1.34), {"normal": .62})
	var slope := Basis(Vector3.RIGHT, atan(.203 / 1.465))
	for side in [-1.0, 1.0]:
		b.box(cement, Vector3(1.251*side,.012,.717), Vector3(2.493,.203,1.487), slope)
	b.box(zinc, Vector3(0,.216,.051), Vector3(4.915,.018,.099))
	for side in [-1.0, 1.0]:
		b.box(trim, Vector3(2.507*side,1.281,.055), Vector3(.101,2.237,.08))
	b.box(trim, Vector3(0,2.453,.056), Vector3(5.15,.116,.101))
	var finish := Mats.solid(Color("d6cdbb"), 0.65)
	for column in 6:
		var x := (column - 2.5) * 0.79
		for row in 4:
			var y := 0.484 + 0.546 * row
			b.box(finish, Vector3(x, y, 0.044), Vector3(0.733, 0.412, 0.023))
			b.box(trim, Vector3(x, y, 0.061), Vector3(0.654, 0.339, 0.016))
	b.box(iron, Vector3(0, 0.242, 0.058), Vector3(4.853, 0.056, 0.038))
