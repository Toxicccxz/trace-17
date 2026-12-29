extends RefCounted
## The TV deck is at 1.450 m. The newspaper and remote on evidence.glb
## share the coffee table's 104-degree rotation and 1.036 m deck.

const COFFEE := preload("res://assets/salon/WoodenTable_01_4k.gltf")
const CONSOLE := preload("res://assets/lounge/stereo.glb")
# Leave the hanging fabric and the edge of the window sill behind the cabinet.
const STRAIGHT := Vector3(-6.25,.5,5.35)
const ANGLED := Vector3(-5.88,.5,6.72)


func build(root: Node3D) -> void:
	var finishes := {
		"walnut": _finish("american_walnut_veneer", 1.15, Color(.753, .585, .48), .94),
		"burl": _finish("american_walnut_veneer", .77, Color(.811, .631, .491), .92),
		"espresso": _finish("american_walnut_veneer", 1.18, Color(.52, .44, .39), .95),
		"maple": Mats.pbr("romantic_veneer", 1.22, Color(.86, .71, .52), {"rough": .73}),
	}
	_place(root, COFFEE, finishes, Vector3(-4.55, 0.512, 5.55), 104, Vector3(1.57, 0.524, 0.79))
	var archive := Game.reconstruction
	_place(root, CONSOLE, finishes, ANGLED if archive else STRAIGHT, 116 if archive else 90, Vector3(1.74, 0.95, 0.59))
	var side := Props.spawn(root,"side_table_01",Vector3(-2.55,.5,6.65),Vector3(0,8,0))
	var patina := _finish("wood_table_worn", .92, Color(.75,.66,.58), .92)
	patina.uv1_triplanar = true
	patina.uv1_triplanar_sharpness = 5.0
	for part in side.find_children("*","MeshInstance3D",true,false):
		part.material_override = patina
	preload("res://scripts/world/reading_room.gd").new().build(root,archive)


func _finish(id: String, meters: float, tint: Color, roughness: float) -> StandardMaterial3D:
	var path := "res://assets/salon/textures/" + id
	var finish := StandardMaterial3D.new()
	finish.albedo_texture = Mats.tex(path+"_diff_2k.jpg")
	finish.albedo_color = tint
	finish.normal_enabled = true
	finish.normal_texture = Mats.tex(path+"_nor_gl_2k.jpg")
	finish.normal_scale = .48
	finish.ao_enabled = true
	finish.ao_texture = Mats.tex(path+"_arm_2k.jpg")
	finish.ao_light_affect = .33
	finish.roughness = roughness
	finish.roughness_texture = finish.ao_texture
	finish.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	finish.uv1_scale = Vector3.ONE / meters
	finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# The GLBs include individual board UVs in metres, aligned with the grain.
	finish.clearcoat_enabled = true
	finish.clearcoat = .099
	finish.metallic_specular = .19
	finish.clearcoat_roughness = 0.44
	return finish


func _place(root: Node3D, scene: PackedScene, finishes: Dictionary, at: Vector3, yaw: float, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "WalnutCocktailTable" if scene == COFFEE else "StereoCabinet"
	body.position = at
	body.rotation_degrees.y = yaw
	var model := scene.instantiate()
	if scene == COFFEE:
		var box := Props.aabb_of(model,Transform3D.IDENTITY)
		model.scale = dimensions / box.size
		model.position = -Vector3(box.get_center().x,box.position.y,box.get_center().z)*model.scale
	for part in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		var key := String(mesh.name)
		if scene == COFFEE:
			var src := "res://assets/salon/textures/WoodenTable_01_"
			mesh.material_override = Mats.shader_mat("res://shaders/salon_table.gdshader", {
				"oak": Mats.tex(src+"diff_4k.jpg"),
				"grain": Mats.tex(src+"nor_gl_4k.jpg"),
				"response": Mats.tex(src+"arm_4k.jpg"),
				"centre": at, "turn": deg_to_rad(yaw)
			})
		elif finishes.has(key):
			mesh.material_override = finishes[key]
	body.add_child(model)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	collision.position.y = dimensions.y * 0.5
	body.add_child(collision)
	root.add_child(body)
