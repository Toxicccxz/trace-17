extends RefCounted
## The TV deck is at 1.450 m. The newspaper and remote on evidence.glb
## share the coffee table's 104-degree rotation and 1.036 m deck.

const COFFEE := preload("res://assets/lounge/cocktail.glb")
const CONSOLE := preload("res://assets/lounge/stereo.glb")


func build(root: Node3D) -> void:
	var finishes := {
		"walnut": _finish("wood_table_001", 1.32, Color(1.29, 1.44, 1.78), 0.77),
		"burl": _finish("wood_table_001", 1.09, Color(1.37, 1.59, 1.91), 0.81),
		"espresso": _finish("wood_table_001", 1.18, Color(0.86, 1.04, 1.31), 0.75),
		"maple": _finish("romantic_veneer", 1.22, Color(0.86, 0.71, 0.52), 0.73),
	}
	_place(root, COFFEE, finishes, Vector3(-4.55, 0.512, 5.55), 104, Vector3(1.57, 0.524, 0.79))
	_place(root, CONSOLE, finishes, Vector3(-6.45, 0.5, 5.35), 90, Vector3(1.74, 0.95, 0.59))


func _finish(id: String, meters: float, tint: Color, roughness: float) -> StandardMaterial3D:
	var finish := Mats.pbr(id, meters, tint, {"rough": roughness, "normal": 0.34})
	# The GLBs include individual board UVs in metres, aligned with the grain.
	finish.clearcoat_enabled = true
	finish.clearcoat = 0.18
	finish.metallic_specular = 0.28
	finish.clearcoat_roughness = 0.44
	return finish


func _place(root: Node3D, scene: PackedScene, finishes: Dictionary, at: Vector3, yaw: float, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "WalnutCocktailTable" if scene == COFFEE else "StereoCabinet"
	body.position = at
	body.rotation_degrees.y = yaw
	var model := scene.instantiate()
	for part in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		var key := String(mesh.name)
		if finishes.has(key):
			mesh.material_override = finishes[key]
	body.add_child(model)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	collision.position.y = dimensions.y * 0.5
	body.add_child(collision)
	root.add_child(body)
