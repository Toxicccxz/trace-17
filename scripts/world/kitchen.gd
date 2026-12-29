extends RefCounted
const Regroup := preload("res://scripts/world/regroup.gd")
## 餐桌与橱柜在 tools/kitchen.mjs 中按米建模，按表面材质离线合批。
## 餐布及台面标高分别为 1.310 m、1.400 m。
## The counter was drawn against the rear wall and the table lengthwise in a
## wider room. Both keep their own numbers and are turned as a whole: the run
## stands on the west wall with the sink under the window, the table along it.
const RUN := Transform3D(Vector3(0,0,-1),Vector3.UP,Vector3(1,0,0),Vector3(-1.4,0,-3.8))
const TABLE := Vector3(-4.3,0,1.3)
const SEAT := Vector3(-.76,0,1.05)

const SOURCE := "res://assets/kitchen/sources/"
const OAK := "res://assets/kitchen/red_oak_veneer_"
const PATINA := "res://assets/kitchen/wood_cabinet_worn_long_"


func _joinery(value: float, inset := false, bead := false) -> ShaderMaterial:
	return Mats.shader_mat("res://shaders/kitchen_joinery.gdshader", {
		"veneer": Mats.tex(OAK + "diff_2k.jpg"),
		"pores": Mats.tex(OAK + "nor_gl_2k.jpg"),
		"oak_arm": Mats.tex(OAK + "arm_2k.jpg"),
		"worn": Mats.tex(PATINA + "diff_2k.jpg"),
		"scuff": Mats.tex(PATINA + "nor_gl_2k.jpg"),
		"worn_arm": Mats.tex(PATINA + "arm_2k.jpg"),
		"value":value, "recessed":inset, "relief":bead
	})


func _metal(tint: String, rough: float) -> ShaderMaterial:
	return Mats.shader_mat("res://shaders/kitchen_steel.gdshader",{
		"residue": Mats.tex("res://assets/autos/surface_dust.jpg"),
		"scuff": Mats.tex(PATINA + "nor_gl_2k.jpg"),
		"alloy":Color(tint), "finish":rough
	})


func _fixture(root: Node3D, asset: String, at: Vector3, yaw: float, size := Vector3.ONE) -> void:
	var scene := load(SOURCE + asset + "/" + asset + ".gltf") as PackedScene
	var fixture := scene.instantiate() as Node3D
	fixture.position = at
	fixture.rotation_degrees.y = yaw
	fixture.scale = size
	root.add_child(fixture)
	for mesh in fixture.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var original := mesh.get_active_material(surface) as StandardMaterial3D
			if not original: continue
			var mat := original.duplicate() as StandardMaterial3D
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				# Poly Haven's JPEG export has no alpha channel in the glazing.
				mat.albedo_texture = null
				mat.albedo_color = Color(0.18,0.21,0.20,0.52 if asset == "electric_stove" else .23)
				mat.roughness = .15
				mat.metallic = .24
			mesh.set_surface_override_material(surface,mat)


func build(root: Node3D) -> void:
	var linen := ShaderMaterial.new()
	linen.shader = preload("res://shaders/kitchen_linen.gdshader")
	linen.set_shader_parameter("cloth", Mats.tex(Mats.TEX % ["cotton_jersey", "cotton_jersey", "diff"]))
	linen.set_shader_parameter("fibers", Mats.tex(Mats.TEX % ["cotton_jersey", "cotton_jersey", "nor_gl"]))
	linen.set_shader_parameter("arm", Mats.tex(Mats.TEX % ["cotton_jersey", "cotton_jersey", "arm"]))
	var towel := linen.duplicate() as ShaderMaterial
	towel.set_shader_parameter("hanging", true)
	linen.set_shader_parameter("period_table", true)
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
		"frame": _joinery(1.0),
		"centre": _joinery(.95,true),
		"carcass": _joinery(.76),
		"moulding": _joinery(.85,false,true),
		"steel": _metal("b8b7b0",.29),
		"basin": _metal("a2a9a4",.27),
		"splash": Mats.shader_mat("res://shaders/kitchen_glaze.gdshader",{
			"porcelain": Mats.tex("res://assets/kitchen/long_white_tiles_diff_2k.jpg"),
			"contour": Mats.tex("res://assets/kitchen/long_white_tiles_nor_gl_2k.jpg"),
			"response": Mats.tex("res://assets/kitchen/long_white_tiles_arm_2k.jpg"),
		}),
		"chrome": _metal("dedfdf",.115),
		"trim": _metal("73593b",.36),
		"satin": _metal("c4a26a",.29),
		"linen": linen, "towel": towel, "glass": glass, "stone": counter,
		"wine": Mats.solid(Color(0.293, 0.012, 0.046), 0.095, 0.0, {"clearcoat": 0.91}),
		"bottle": Mats.solid(Color(0.067, 0.103, 0.064), 0.123, 0.08, {"clearcoat": 0.81})
	}
	var run := Node3D.new()
	run.name = "KitchenRun"
	run.transform = RUN
	root.add_child(run)
	var table := Node3D.new()
	table.name = "SupperTable"
	table.transform = Transform3D(Basis.IDENTITY,SEAT)*Regroup.turn(-90.,Vector3.ZERO)*Transform3D(Basis.IDENTITY,-TABLE)
	root.add_child(table)
	for section in ["supper", "galley", "fridge"]:
		var scene: PackedScene = load("res://assets/kitchen/%s.glb" % ("supper" if section == "supper" else "galley"))
		var model := scene.instantiate()
		model.name = "Kitchen_" + section
		(table if section == "supper" else (run if section == "galley" else root)).add_child(model)
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var finish := String(mesh.name).trim_prefix("supper_").trim_prefix("galley_")
			# The refrigerator stays by the bay, on its own wall.
			if section != "supper":
				Regroup.apply(mesh,[[Rect2(-1,-9,20,20) if section == "galley" else Rect2(-20,-9,19,20),null]])
				if mesh.mesh.get_surface_count() == 0:
					mesh.queue_free()
					continue
			if section == "supper":
				# Remove the scripted 2017 bottle, wine, label and cutlery as one set.
				# The table base and cork details share the walnut surface.
				if finish not in ["oak", "walnut", "linen", "seams"]:
					mesh.visible = false
					continue
				if finish == "walnut":
					_table_base(mesh)
			if finishes.has(finish):
				mesh.material_override = finishes[finish]
			if finish in ["glass", "velvet", "screen"]:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Range body is fitted to a 570 mm opening. Access to the oven is
	# visual only. The original counter's collision still bounds the aisle.
	_fixture(run,"electric_stove",Vector3(-5.62,.502,-1.47),0.,Vector3(1.116,1.052,1.07))
	_fixture(run,"pot_enamel_01",Vector3(-5.736,1.40423,-1.538),-14.)
	_fixture(run,"vintage_electric_kettle",Vector3(-6.56,1.40,-1.569),-16.,Vector3.ONE*.96)
	_fixture(run,"wooden_cutting_board",Vector3(-4.672,1.40,-1.346),-6.,Vector3.ONE*.93)
	_fixture(run,"wooden_spoon",Vector3(-4.632,1.4511,-1.346),76.)
	var body := StaticBody3D.new()
	body.name = "KitchenColliders"
	root.add_child(body)
	_collider(body, table.transform, Vector3(-4.3, 0.904, 1.3), Vector3(2.04, 0.808, 1.072))
	_collider(body, RUN, Vector3(-4.475, 0.95, -1.47), Vector3(4.65, 0.90, 0.66))
	_collider(body, Transform3D.IDENTITY, Vector3(0.5, 1.39, -1.44), Vector3(0.88, 1.78, 0.72))
	_collider(body, RUN, Vector3(-5.75, 2.325, -1.62), Vector3(2.09, 0.786, 0.358))
	_collider(body, RUN, Vector3(-2.726, 2.325, -1.62), Vector3(1.15, 0.786, 0.358))

	Props.spawn(table, "dining_chair_02", Vector3(-4.85, 0.502, 0.57))
	Props.spawn(table, "dining_chair_02", Vector3(-3.7, 0.502, 0.62), Vector3(0, -12, 0))
	Props.spawn(table, "dining_chair_02", Vector3(-4.85, 0.502, 2.03), Vector3(0, 180, 0))
	Props.spawn(table, "dining_chair_02", Vector3(-3.72, 0.502, 2.12), Vector3(0, 157, 0))
	Props.spawn(root, "cardboard_box_01", Vector3(-.60, 0.502, 2.70), Vector3(0, 12, 0), 0.9)
	await preload("res://scripts/world/kitchen_period.gd").new().build(table)


func _table_base(part: MeshInstance3D) -> void:
	# Work on an instance-local index buffer, never mutate the cached scene.
	var data := part.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i in range(0,indices.size(),3):
		if vertices[indices[i]].y < 1.305:
			kept.append(indices[i])
			kept.append(indices[i+1])
			kept.append(indices[i+2])
	data[Mesh.ARRAY_INDEX] = kept
	var base := ArrayMesh.new()
	base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	part.mesh = base


func _wood(id: String, size_m: float, tint: Color, rough: float, detail: float) -> StandardMaterial3D:
	var mat := Mats.pbr(id, size_m, tint, {"normal": detail, "rough": rough})
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_triplanar_sharpness = 4.0
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.23 if rough < 0.8 else 0.11
	mat.clearcoat_roughness = 0.37
	return mat


func _collider(body: StaticBody3D, place: Transform3D, center: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.transform = place*Transform3D(Basis.IDENTITY,center)
	body.add_child(collision)
