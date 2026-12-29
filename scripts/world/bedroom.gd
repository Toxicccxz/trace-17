extends RefCounted
## tools/bedroom.mjs 和 tools/bedding.mjs 离线装配卧室。保留床品原作的褶皱法线。

const ROOM := preload("res://assets/bedroom/bedroom.glb")
const CLOTH := preload("res://shaders/bedroom_cloth.gdshader")
const WOOD := preload("res://shaders/bedroom_wood.gdshader")


func _fabric(dye: Color, pattern: int, metres: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CLOTH
	mat.set_shader_parameter("cloth", preload("res://assets/textures/cotton_jersey/cotton_jersey_diff_2k.jpg"))
	mat.set_shader_parameter("weave", preload("res://assets/textures/cotton_jersey/cotton_jersey_nor_gl_2k.jpg"))
	mat.set_shader_parameter("arm", preload("res://assets/textures/cotton_jersey/cotton_jersey_arm_2k.jpg"))
	mat.set_shader_parameter("dye", dye)
	mat.set_shader_parameter("pattern", pattern)
	mat.set_shader_parameter("metres", metres)
	return mat


func _linen(scan: String, tint: Color, repeats: float, yarn_mean: float, swatch: float, nap: float) -> ShaderMaterial:
	var path := "res://assets/bedroom/cloth/" + scan + "_"
	return Mats.shader_mat("res://shaders/bedroom_linen.gdshader", {
		"folds": preload("res://assets/bedroom/cloth/bedding_normal.png"),
		"stitched": preload("res://assets/bedroom/cloth/bedding_dye.png"),
		"pockets": preload("res://assets/bedroom/cloth/bedding_arm.png"),
		"yarn": Mats.tex(path + "diff_1k.jpg"),
		"thread_normals": Mats.tex(path + "nor_gl_1k.jpg"),
		"fibre_response": Mats.tex(path + "arm_1k.jpg"),
		"tint": tint, "repeat_count": repeats,
		"yarn_mean": yarn_mean, "swatch_mean": swatch, "nap": nap
	})


func _veneer(stain: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WOOD
	mat.set_shader_parameter("veneer", preload("res://assets/textures/romantic_veneer/romantic_veneer_diff_2k.jpg"))
	mat.set_shader_parameter("pores", preload("res://assets/textures/romantic_veneer/romantic_veneer_nor_gl_2k.jpg"))
	mat.set_shader_parameter("arm", preload("res://assets/textures/romantic_veneer/romantic_veneer_arm_2k.jpg"))
	mat.set_shader_parameter("grain", preload("res://assets/textures/wood_table_001/wood_table_001_diff_2k.jpg"))
	mat.set_shader_parameter("stain", stain)
	return mat


func _block(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.position = center
	body.add_child(collider)


func build(root: Node3D) -> void:
	var room := ROOM.instantiate() as Node3D
	room.name = "BedroomFurnishings"
	# The inner sill reaches x=6.729. Keep the slatted headboard and
	# bedside lamp clear of it while moving the original collision group.
	room.position.x -= .048
	root.add_child(room)
	var shade := Mats.shader_mat("res://shaders/bedroom_shade.gdshader", {
		"linen": preload("res://assets/bedroom/cloth/rough_linen_diff_1k.jpg"),
		"relief": preload("res://assets/bedroom/cloth/rough_linen_nor_gl_1k.jpg")
	})
	var finishes := {
		"cases": _linen("rough_linen",Color("d5cfc2"),19.8,.423,.081,.065),
		"fitted": _linen("rough_linen",Color("c1bcb3"),19.2,.423,.043,.064),
		"comforter": _linen("waffle_pique_cotton",Color("697b79"),15.4,.376,.101,.075),
		"coverlet": _linen("poly_wool_herringbone",Color("74685e"),15.8,.184,.058,.126),
		"ash": _veneer(Color("976749")),
		"walnut": _veneer(Color("694331")),
		"cotton": _fabric(Color("e4ded0"), 0, 0.42),
		"ticking": _fabric(Color("a5aaa2"), 1, 0.52),
		"quilt": _fabric(Color("657774"), 2, 0.58),
		"flannel": _fabric(Color("8c3d2c"), 4, 0.45),
		"denim": _fabric(Color("414e5f"), 0, 0.59),
		"ivory": shade,
	}
	for child in room.find_children("*", "MeshInstance3D", true, false):
		var surface := child as MeshInstance3D
		var id := String(surface.name).trim_prefix("bedroom_")
		if finishes.has(id):
			surface.material_override = finishes[id]
		if id in ["cases", "fitted", "comforter", "coverlet"]:
			surface.lod_bias = 4.0
		if id == "ivory" or id == "filament":
			surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lamp := OmniLight3D.new()
	lamp.name = "ReadingLamp"
	lamp.position = Vector3(6.542, 1.394, -1.292)
	lamp.light_color = Color("ffce8a")
	lamp.light_energy = 0.29
	lamp.light_size = 0.09
	lamp.light_specular = .27
	lamp.omni_range = 1.16
	lamp.omni_attenuation = 1.24
	room.add_child(lamp)

	# 地面衣物与 11 号标记留在通行区。抽屉的碰撞只覆盖实际拉出的部分。
	var body := StaticBody3D.new()
	body.name = "Furniture"
	room.add_child(body)
	_block(body, Vector3(5.72, 0.82, -0.25), Vector3(2.12, 0.64, 1.632))
	# At shin height the scanned cover extends beyond the end rail.
	_block(body, Vector3(4.595, .703, -.25), Vector3(.216, .396, 1.706))
	_block(body, Vector3(6.735, 1.31, -0.25), Vector3(0.072, 0.65, 1.655))
	for z in [-1.381, 0.931]:
		_block(body, Vector3(6.445, 0.78, z), Vector3(0.452, 0.556, 0.501))
	_block(body, Vector3(4.0, 0.93, 1.22), Vector3(1.326, 0.86, 0.5))
	_block(body, Vector3(3.694, 0.962, 0.813), Vector3(0.582, 0.214, 0.314))
	_block(body, Vector3(4.306, 0.738, 0.865), Vector3(0.582, 0.214, 0.21))
	_block(body, Vector3(4.306, 1.186, 0.84), Vector3(0.582, 0.214, 0.26))
