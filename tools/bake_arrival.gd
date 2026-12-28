extends SceneTree
## godot --headless --path . --script res://tools/bake_arrival.gd
## Static surfaces only. Player, evidence and hinges remain live.
func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var street: Node3D = load("res://scenes/birchwood.scn").instantiate()
	host.add_child(street)
	var assembly := Node3D.new()
	assembly.name = "StaticArrival"
	var solid := MeshBuilder.new()
	solid.bevel = .006
	var windows := MeshBuilder.new()
	var kit := HouseKit.new(solid, windows)
	var hero := HeroHouse.new()
	hero.period = not OS.get_cmdline_user_args().has("--fiction")
	hero.build(assembly, kit, false)
	if not assembly.has_node("OakStairs") or not assembly.has_node("CellarStairs") or not assembly.has_node("BackSteps"):
		push_error("Incomplete house assembly")
		host.free()
		assembly.free()
		quit(1)
		return
	solid.commit(assembly, "HeroHouse", true)
	windows.commit(assembly, "HeroGlass", false).layers = 8
	preload("res://scripts/world/street_detail.gd").new().build(host, assembly)
	for node in assembly.find_children("*", "Node", true, false):
		node.scene_file_path = ""
		node.owner = assembly
	var packed := PackedScene.new()
	var result := packed.pack(assembly)
	if result == OK:
		result = ResourceSaver.save(packed, "res://scenes/helen.scn" if hero.period else "res://scenes/arrival.scn", ResourceSaver.FLAG_COMPRESS)
	print("Static arrival mesh ",error_string(result)," nodes ",assembly.find_children("*","Node",true,false).size())
	assembly.free()
	host.free()
	quit(0 if result == OK else 1)
