extends RefCounted
## 餐桌与橱柜在 tools/kitchen.mjs 中按米建模，按表面材质离线合批。
## 餐布及台面标高为 1.310 m、1.400 m，分别承接 9、10 号证物牌。

func build(root: Node3D) -> void:
	var linen := ShaderMaterial.new()
	linen.shader = preload("res://shaders/kitchen_linen.gdshader")
	linen.set_shader_parameter("cloth", Mats.tex(Mats.TEX % ["cotton_jersey", "cotton_jersey", "diff"]))
	linen.set_shader_parameter("fibers", Mats.tex(Mats.TEX % ["cotton_jersey", "cotton_jersey", "nor_gl"]))
	linen.set_shader_parameter("arm", Mats.tex(Mats.TEX % ["cotton_jersey", "cotton_jersey", "arm"]))
	var towel := linen.duplicate() as ShaderMaterial
	towel.set_shader_parameter("hanging", true)
	var counter := ShaderMaterial.new()
	counter.shader = preload("res://shaders/kitchen_slab.gdshader")
	counter.set_shader_parameter("pattern", Mats.tex(Mats.TEX % ["granite_tile", "granite_tile", "diff"]))
	counter.set_shader_parameter("mineral", Mats.tex(Mats.TEX % ["granite_tile", "granite_tile", "nor_gl"]))
	counter.set_shader_parameter("response", Mats.tex(Mats.TEX % ["granite_tile", "granite_tile", "arm"]))
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/kitchen_crystal.gdshader")
	var oak := ShaderMaterial.new()
	oak.shader = preload("res://shaders/kitchen_oak.gdshader")
	oak.set_shader_parameter("veneer", Mats.tex(Mats.TEX % ["romantic_veneer", "romantic_veneer", "diff"]))
	oak.set_shader_parameter("pores", Mats.tex(Mats.TEX % ["romantic_veneer", "romantic_veneer", "nor_gl"]))
	oak.set_shader_parameter("wood_arm", Mats.tex(Mats.TEX % ["romantic_veneer", "romantic_veneer", "arm"]))
	oak.set_shader_parameter("hardwood", Mats.tex(Mats.TEX % ["wood_table_001", "wood_table_001", "diff"]))
	var glaze := Mats.solid(Color(0.905, 0.887, 0.841), 0.32).duplicate() as StandardMaterial3D
	glaze.metallic_specular = 0.31
	var finishes := {
		"oak": oak,
		"white": glaze,
		"walnut": _wood("wood_table_001", 1.21, Color(1.29, 1.49, 1.84), 0.77, 0.42),
		"panel": _wood("romantic_veneer", 1.96, Color(0.80, 0.927, 0.946), 0.96, 0.13),
		"paint": _wood("romantic_veneer", 1.62, Color(0.84, 0.994, 1.015), 0.92, 0.16),
		"linen": linen, "towel": towel, "glass": glass, "stone": counter,
		"wine": Mats.solid(Color(0.293, 0.012, 0.046), 0.095, 0.0, {"clearcoat": 0.91}),
		"bottle": Mats.solid(Color(0.067, 0.103, 0.064), 0.123, 0.08, {"clearcoat": 0.81})
	}
	for section in ["supper", "galley"]:
		var scene: PackedScene = load("res://assets/kitchen/%s.glb" % section)
		var model := scene.instantiate()
		model.name = "Kitchen_" + section
		root.add_child(model)
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var finish := String(mesh.name).trim_prefix(section + "_")
			if finishes.has(finish):
				mesh.material_override = finishes[finish]
			if finish in ["glass", "velvet", "screen"]:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var body := StaticBody3D.new()
	body.name = "KitchenColliders"
	root.add_child(body)
	_collider(body, Vector3(-4.3, 0.904, 1.3), Vector3(2.04, 0.808, 1.072))
	_collider(body, Vector3(-4.475, 0.95, -1.47), Vector3(4.65, 0.90, 0.66))
	_collider(body, Vector3(0.5, 1.39, -1.44), Vector3(0.88, 1.78, 0.72))
	_collider(body, Vector3(-5.75, 2.325, -1.62), Vector3(2.09, 0.786, 0.358))
	_collider(body, Vector3(-2.726, 2.325, -1.62), Vector3(1.15, 0.786, 0.358))

	Props.spawn(root, "dining_chair_02", Vector3(-4.85, 0.5, 0.55))
	Props.spawn(root, "dining_chair_02", Vector3(-3.7, 0.5, 0.6), Vector3(0, -12, 0))
	Props.spawn(root, "dining_chair_02", Vector3(-4.85, 0.5, 2.05), Vector3(0, 180, 0))
	Props.spawn(root, "dining_chair_02", Vector3(-3.65, 0.5, 2.35), Vector3(0, 140, 0))
	Props.spawn(root, "cardboard_box_01", Vector3(-6.3, 0.5, 2.5), Vector3(0, 15, 0), 0.9)


func _wood(id: String, size_m: float, tint: Color, rough: float, detail: float) -> StandardMaterial3D:
	var mat := Mats.pbr(id, size_m, tint, {"normal": detail, "rough": rough})
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_triplanar_sharpness = 4.0
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.23 if rough < 0.8 else 0.11
	mat.clearcoat_roughness = 0.37
	return mat


func _collider(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = center
	body.add_child(collision)

