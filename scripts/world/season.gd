extends RefCounted
## 晚秋草坪与枫叶。柏油路、车道、人行道和草坪上的落叶按各自地面标高放置。

const LEAVES := "res://assets/meadow/LeafSet027_2K-JPG_"
const TURF := "res://assets/yard_grass/"
const SPARSE := "res://assets/meadow/sparse_grass_"
var rng := RandomNumberGenerator.new()


func build(parent: Node3D, vegetation: Node3D) -> void:
	_bind_ground(parent)
	rng.seed = 107
	_windfall(vegetation)
	rng.seed = 151
	_garden(vegetation)
	var lane := parent.find_child("WestPassage",true,false)
	if lane: _side_garden(lane)
	if not Game.opts.has("nograss"):
		await _verges(parent.get_node("Birchwood") as Node3D, vegetation)


# A saved neighbourhood still has the original lawn material. Share the extra
# texture parameters between freshly generated and cached ground surfaces.
func _bind_ground(parent: Node3D) -> void:
	var ground := parent.get_node("Birchwood/Ground") as MeshInstance3D
	for i in ground.mesh.get_surface_count():
		var mat := ground.get_active_material(i) as ShaderMaterial
		if not mat or mat.shader != preload("res://shaders/lawn.gdshader"): continue
		mat.set_shader_parameter("grass_alb", Mats.tex(TURF + "grass_ground_diff_2k.jpg"))
		mat.set_shader_parameter("grass_nrm", Mats.tex(TURF + "grass_ground_nor_gl_2k.jpg"))
		mat.set_shader_parameter("grass_arm", Mats.tex(TURF + "grass_ground_arm_2k.jpg"))
		mat.set_shader_parameter("moss_alb", Mats.tex(TURF + "Ground037_2K-JPG_Color.jpg"))
		mat.set_shader_parameter("moss_nrm", Mats.tex(TURF + "Ground037_2K-JPG_NormalGL.jpg"))
		mat.set_shader_parameter("moss_ao", Mats.tex(TURF + "Ground037_2K-JPG_AmbientOcclusion.jpg"))
		mat.set_shader_parameter("soil_alb", Mats.tex(SPARSE + "diff_2k.jpg"))
		mat.set_shader_parameter("soil_nrm", Mats.tex(SPARSE + "nor_gl_2k.jpg"))
		mat.set_shader_parameter("soil_arm", Mats.tex(SPARSE + "arm_2k.jpg"))
		var sod := "res://assets/textures_acg/Grass004/Grass004_2K-JPG_"
		mat.set_shader_parameter("sod_nrm", Mats.tex(sod + "NormalGL.jpg"))
		mat.set_shader_parameter("sod_ao", Mats.tex(sod + "AmbientOcclusion.jpg"))
		mat.set_shader_parameter("scans_ready", true)
		mat.set_shader_parameter("period_yard", true)


func _windfall(parent: Node3D) -> void:
	var rear := preload("res://scripts/world/landscape.gd").garden_tree()
	var material := Mats.shader_mat("res://shaders/meadow_cover.gdshader", {
		"albedo_map": Mats.tex(LEAVES + "Color.jpg"),
		"normal_map": Mats.tex(LEAVES + "NormalGL.jpg"),
		"opacity_map": Mats.tex(LEAVES + "Opacity.jpg"),
		"deciduous": true, "fade_start": 21.0, "fade_end": 34.0,
	})
	var contact := Mats.shader_mat("res://shaders/leaf_contact.gdshader", {
		"mask": Mats.tex(LEAVES+"Opacity.jpg")
	})
	for v in 3:
		var mats: Array[Transform3D] = []
		for i in 270:
			var x := rng.randfn(-5.7, 3.63)
			var z := rng.randfn(12.1, 3.4)
			if i < 87:
				x = 2.96 + (1.0 if i % 2 else -1.0) * rng.randfn(0.74, 0.16)
				z = rng.randf_range(11.96, 15.45)
			elif i < 142:
				x = rng.randfn(4.9, 1.9)
				z = rng.randfn(9.81, 1.24)
			if z < 9.46 or z > 18.30 or x < -12.6 or x > 7.44: continue
			if z < 10.84 and x > 1.6 and x < 7.: continue
			var walk := absf(x - 2.96) < .71 and z <= 15.5
			var landing := x > 1.55 and x < 4.67 and z < 11.89
			var drive := x > -3.26-.24*(z-8.)/10.5 and x < 1.50+.30*(z-8.)/10.5
			var y := rng.randf_range(0.009, 0.031)
			if z > 15.5 and z < 17.0: y = .010
			if drive: y = .014
			if walk: y = .015
			if landing: y = .018
			mats.append(_wind_pose(x, y, z))
		# Windrows near street trees. Avoid both curb faces and flat rows of leaves.
		for i in 480:
			var side := 1 if i % 4 == 0 else -1
			var avg: float = [17.6, -8.2, -5.7, 11.9, -11.8, 7.7, -1.1, -29.0][i % 8]
			var x := rng.randfn(avg, 3.17)
			var street := 3.43 - absf(rng.randfn(0.04, 0.158))
			var y := -0.1275
			if i % 5 == 1:
				street = rng.randf_range(5.03, 6.47)
				y = 0.013
			elif i % 5 >= 3:
				street = rng.randf_range(3.71, 4.95)
				y = 0.015 if side == 1 or absf(x) > 20.0 else rng.randf_range(0.009, 0.041)
			var z := 22.0 + street * side
			if z < 18.5 and x > -3.26-.24*(z-8.)/10.5 and x < 1.50+.30*(z-8.)/10.5:
				y = .014
			mats.append(_wind_pose(x, y, z))
		# Blown against the doors of the neighbouring drives.
		for i in 92:
			var x := rng.randf_range(-15.5,-10.0) if i % 2 == 0 else rng.randf_range(8.9,13.7)
			var z := (10.0 if i % 2 == 0 else 8.4)+absf(rng.randfn(0.,1.9))
			if z < 15.4: mats.append(_wind_pose(x,.014,z))
		# Damp drifts packed into the gutter pan on both sides.
		for i in 210:
			var side := -1. if i % 3 else 1.
			var x := rng.randf_range(-21.,21.)
			var drift := .5+.5*sin(x*.9+v)*sin(x*.37)
			if rng.randf() > .25+drift*.75: continue
			mats.append(_wind_pose(x,-.1275+rng.randf()*.012,22.+side*(3.46-absf(rng.randfn(0.,.07)))))
		# The rear garden has three trees and a more sheltered understory.
		for i in 132:
			var tree: Vector2 = [Vector2(rear.x,rear.z), Vector2(-3.4,-17.4), Vector2(3.4,-22.3)][i % 3]
			var pt := tree + Vector2(rng.randfn(0.0, 2.37), rng.randfn(0.0, 2.63))
			if pt.x < 9.7 and pt.x > -4.9 and pt.y < -4.5 and pt.y > -25.7:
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
		# The leaves stir in the wind. On the common layer that would make every
		# lamp within reach, indoors as well, redraw its shadows each frame.
		inst.layers = 16
		inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		inst.visibility_range_end = 70.0
		parent.add_child(inst)
		# Project the same leaf atlas and poses onto the concrete and turf.
		var imprint := MultiMeshInstance3D.new()
		imprint.name = "LeafContact%d" % v
		imprint.multimesh = mm
		imprint.material_override = contact
		imprint.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		imprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		imprint.visibility_range_end = 42.
		parent.add_child(imprint)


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


func _verges(district: Node3D, vegetation: Node3D) -> void:
	var grass := GrassField.new()
	grass.update_baked_grass(district)
	grass.rng.seed = 9275
	grass.exclude(-21.0, 15.50, 21.0, 17.0)
	grass.exclude(-21.0, 18.35, 21.0, 25.65)
	grass.exclude(-21.0, 9.2, -9.78, 15.50)
	grass.exclude(7.50, 9.2, 21.0, 15.50)
	grass.exclude(-3.56,7.9,1.83,18.59)
	grass.exclude(1.6,8.,7.05,10.99)
	grass.exclude(1.5,9.7,4.71,11.91)
	grass.exclude(2.21,10.4,3.72,15.6)
	await grass._tufts(vegetation, Rect2(-19.0, 9.4, 38.0, 8.95))
	grass.fringe(vegetation)


func _garden(parent: Node3D) -> void:
	# The live hedge uses the same botanical library as the street.
	var trim := MeshBuilder.new()
	trim.collide = false
	trim.bevel = 0.005
	var stone := Mats.pbr("red_brick_03",1.9,Color("bb9a77"))
	for span in [Vector2(4.74,6.93)]:
		var count := roundi((span.y-span.x)/0.24)
		var step: float = (span.y-span.x)/count
		for k in count:
			trim.box(stone,Vector3(span.x+step*(k+0.5),rng.randf_range(0.025,0.038),10.92),Vector3(step-0.005,0.09,0.11),Basis(Vector3.UP,rng.randf_range(-0.014,0.014)))
	trim.commit(parent,"GardenEdging")


func _side_garden(lane:Node3D) -> void:
	preload("res://scripts/world/helen_lane.gd").new().scatter_gravel(lane)
	const AXIS := -7.83
	const LEVEL := .092
	rng.seed = 81113
	# The game's captured maple atlas has nine different leaves. Windblown
	# piles gather by the downspouts, with only a few leaves on the slabs.
	var material := Mats.shader_mat("res://shaders/meadow_cover.gdshader", {
		"albedo_map": Mats.tex(LEAVES+"Color.jpg"),
		"normal_map": Mats.tex(LEAVES+"NormalGL.jpg"),
		"opacity_map": Mats.tex(LEAVES+"Opacity.jpg"),
		"deciduous":true, "fade_start":16., "fade_end":23.
	})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _leaf(material,1)
	mm.instance_count = 187
	for i in mm.instance_count:
		var x := AXIS + rng.randf_range(-.71,.71)
		var z := rng.randf_range(-1.02,13.03)
		var y := LEVEL+.012 if absf(x-AXIS)<.4 else LEVEL+.006
		if i<87:
			z = rng.randf_range(14.52,17.36)
			y = .016 + rng.randf()*.017
		elif i<120:
			x = AXIS + (.67 if i%2 else -.67) + rng.randf_range(-.051,.051)
			z = rng.randf_range(11.77,13.02)
			y = LEVEL+.008
		elif i>=154:
			# A few leaves settle in the border joints of the block paving.
			# Local to the lane, which is itself moved east.
			x = rng.randf_range(-8.45,2.9)
			z = rng.randf_range(-8.55,-8.32) if i%4 else rng.randf_range(-7.75,-6.32)
			y = .074
		mm.set_instance_transform(i,_wind_pose(x,y,z))
		mm.set_instance_custom_data(i,Color(rng.randi_range(0,8),0.,0.))
	var cluster:=MultiMeshInstance3D.new()
	cluster.name="Maples"
	cluster.multimesh=mm
	cluster.visibility_range_end=24.
	cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cluster.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	lane.add_child(cluster)
	var grass := GrassField.new()
	grass.rng.seed = 1961
	var tuft := grass._tuft_mesh()
	tuft.surface_set_material(0,grass._blade_material())
	var roots:Array[Transform3D] = []
	for i in 238:
		var x := rng.randf_range(-8.691,-7.023)
		var z := rng.randf_range(14.56,15.327)
		if x< -8.365 and z<14.879: continue
		var shape := Vector3(1.,rng.randf_range(.81,1.58),1.)
		roots.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(shape),Vector3(x,0,z)))
	grass._add_mm(lane,tuft,roots,16.,false)
