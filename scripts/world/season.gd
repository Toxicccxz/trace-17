extends RefCounted
## 晚秋草坪与枫叶。柏油路、车道、人行道和草坪上的落叶按各自地面标高放置。

const LEAVES := "res://assets/meadow/LeafSet027_2K-JPG_"
const SPARSE := "res://assets/meadow/sparse_grass_"
var rng := RandomNumberGenerator.new()


func build(parent: Node3D) -> void:
	_bind_ground(parent)
	rng.seed = 107
	_windfall(parent)
	rng.seed = 151
	_garden(parent)
	if not Game.opts.has("nograss"): _verges(parent)


# A saved neighbourhood still has the original lawn material. Share the extra
# texture parameters between freshly generated and cached ground surfaces.
func _bind_ground(parent: Node3D) -> void:
	var ground := parent.get_node("Birchwood/Ground") as MeshInstance3D
	for i in ground.mesh.get_surface_count():
		var mat := ground.get_active_material(i) as ShaderMaterial
		if not mat or mat.shader != preload("res://shaders/lawn.gdshader"): continue
		mat.set_shader_parameter("soil_alb", Mats.tex(SPARSE + "diff_2k.jpg"))
		mat.set_shader_parameter("soil_nrm", Mats.tex(SPARSE + "nor_gl_2k.jpg"))
		mat.set_shader_parameter("soil_arm", Mats.tex(SPARSE + "arm_2k.jpg"))
		var sod := "res://assets/textures_acg/Grass004/Grass004_2K-JPG_"
		mat.set_shader_parameter("sod_nrm", Mats.tex(sod + "NormalGL.jpg"))
		mat.set_shader_parameter("sod_ao", Mats.tex(sod + "AmbientOcclusion.jpg"))
		mat.set_shader_parameter("scans_ready", true)


func _windfall(parent: Node3D) -> void:
	var material := Mats.shader_mat("res://shaders/meadow_cover.gdshader", {
		"albedo_map": Mats.tex(LEAVES + "Color.jpg"),
		"normal_map": Mats.tex(LEAVES + "NormalGL.jpg"),
		"opacity_map": Mats.tex(LEAVES + "Opacity.jpg"),
		"deciduous": true, "fade_start": 21.0, "fade_end": 34.0,
	})
	for v in 3:
		var mats: Array[Transform3D] = []
		for i in 270:
			var x := rng.randfn(-5.7, 3.63)
			var z := rng.randfn(12.1, 3.4)
			if i < 87:
				x = -1.0 + (1.0 if i % 2 else -1.0) * rng.randfn(0.63, 0.16)
				z = rng.randf_range(10.57, 15.54)
			elif i < 142:
				x = rng.randfn(4.3, 2.13)
				z = rng.randfn(9.81, 1.24)
			if z < 9.46 or z > 18.30 or x < -12.6 or x > 7.44: continue
			if z < 10.61 and absf(x + 1.0) < 1.06: continue
			if z < 9.88 and absf(x + 1.0) < 1.71: continue
			var path := absf(x + 1.0) < 0.6 and z <= 15.5
			var y := 0.012 if path else rng.randf_range(0.015, 0.046)
			if z > 15.5 and z < 17.0: y = 0.010
			mats.append(_wind_pose(x, y, z))
		# Windrows near street trees. Avoid both curb faces and flat rows of leaves.
		for i in 480:
			var side := 1 if i % 4 == 0 else -1
			var avg: float = [18.88, -15.4, -8.7, 15.25, -23.1, 2.8, -4.7, 15.25][i % 8]
			var x := rng.randfn(avg, 3.17)
			var street := 3.43 - absf(rng.randfn(0.04, 0.158))
			var y := -0.1275
			if i % 5 == 1:
				street = rng.randf_range(5.03, 6.47)
				y = 0.013
			elif i % 5 >= 3:
				street = rng.randf_range(3.71, 4.95)
				y = 0.015 if side == 1 or (x > 7.5 and x < 10.5) or absf(x) > 20.0 else rng.randf_range(0.009, 0.041)
			mats.append(_wind_pose(x, y, 22.0 + street * side))
		# The rear garden has three trees and a more sheltered understory.
		for i in 132:
			var tree: Vector2 = [Vector2(6.42,-11.3), Vector2(-6.3,-17.4), Vector2(2.3,-21.3)][i % 3]
			var pt := tree + Vector2(rng.randfn(0.0, 2.37), rng.randfn(0.0, 2.63))
			if absf(pt.x) < 9.7 and pt.y < -4.5 and pt.y > -25.7:
				mats.append(_wind_pose(pt.x, rng.randf_range(0.01, 0.046), pt.y))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _leaf(material, v)
		mm.instance_count = mats.size()
		for idx in mats.size():
			mm.set_instance_transform(idx, mats[idx])
			mm.set_instance_custom_data(idx, Color(rng.randi_range(0, 8), 0.0, 0.0))
		var inst := MultiMeshInstance3D.new()
		inst.name = "Windfall%d" % v
		inst.multimesh = mm
		inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		inst.visibility_range_end = 70.0
		parent.add_child(inst)


func _wind_pose(x: float, y: float, z: float) -> Transform3D:
	var size := rng.randf_range(0.55, 1.28)
	var scale := Vector3(size, rng.randf_range(0.62, 1.47), size * rng.randf_range(0.87, 1.12))
	var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(scale)
	return Transform3D(basis, Vector3(x, y + rng.randf_range(0.0, 0.002), z))


# Bend each scanned maple leaf along the centre rib and lift its drying tips.
func _leaf(material: Material, variant: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material)
	for j in 5:
		for i in 5:
			var u := i * 0.25
			var v := j * 0.25
			var fold := (u - 0.5) * (u - 0.5) * (0.025 + 0.018 * variant)
			var curl := (v - 0.50) * (v - 0.50) * (0.033 - 0.012 * variant)
			var lift := fold + curl + sin(10.0 * v + variant) * fold * 0.35
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3(-(u - 0.5) * 0.47, 1.0, -(v - 0.5) * 0.35).normalized())
			st.add_vertex(Vector3((u - 0.5) * 0.152, lift, (v - 0.5) * 0.158))
	for j in 4:
		for i in 4:
			var a := j * 5 + i
			for index in [a, a+1, a+5, a+5, a+1, a+6]:
				st.add_index(index)
	st.generate_tangents()
	return st.commit()


func _verges(parent: Node3D) -> void:
	var grass := GrassField.new()
	grass.rng.seed = 9275
	grass.exclude(-21.0, 15.50, 21.0, 17.0)
	grass.exclude(-21.0, 18.35, 21.0, 25.65)
	grass.exclude(-21.0, 9.2, -12.28, 15.50)
	grass.exclude(7.50, 9.2, 21.0, 15.50)
	grass.exclude(-1.60, 9.2, -0.4, 15.50)
	grass.exclude(-2.71, 9.2, 0.71, 9.90)
	grass.exclude(-2.01, 9.2, 0.01, 10.58)
	grass.exclude(7.5, 14.9, 10.5, 18.51)
	grass._tufts(parent, Rect2(-19.0, 9.4, 38.0, 8.95))
	grass.fringe(parent)


func _garden(parent: Node3D) -> void:
	# The live hedge uses the same botanical library as the street.
	var trim := MeshBuilder.new()
	trim.collide = false
	trim.bevel = 0.005
	var stone := Mats.pbr("red_brick_03",1.9,Color("bb9a77"))
	for span in [Vector2(-6.93,-2.62),Vector2(0.62,6.93)]:
		var count := roundi((span.y-span.x)/0.24)
		var step: float = (span.y-span.x)/count
		for k in count:
			trim.box(stone,Vector3(span.x+step*(k+0.5),rng.randf_range(0.025,0.038),9.33),Vector3(step-0.005,0.09,0.11),Basis(Vector3.UP,rng.randf_range(-0.014,0.014)))
	# 将落水管接回檐槽和墙体。
	var zinc := Mats.solid(Color("c6c3b4"),0.58,0.28)
	for side in [-1.0,1.0]:
		for z in [-2.55,8.55]:
			var edge := 8.0 if z > 0 else -2.0
			var direction := 1.0 if z > 0 else -1.0
			trim.beam(zinc, Vector3(side*7.28,0.13,z), Vector3(side*7.28,0.064,z+direction*0.18),0.072,0.065)
			for y in [0.52,2.33]:
				trim.box(zinc,Vector3(side*7.28,y,z),Vector3(0.082,0.048,0.082))
				trim.beam(zinc,Vector3(side*7.28,y,z),Vector3(side*7.0,y,edge),0.023,0.035)
	trim.commit(parent,"GardenEdging")

