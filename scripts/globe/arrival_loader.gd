extends RefCounted
## Threaded file loads only. Instantiation and rendering stay on the scene tree.
## Pin resources until all the generated material/mesh references are installed.
const INDEX := "res://scenes/arrival_assets.json"
var resident: Array[Resource] = []


func prepare(tree: SceneTree) -> Node3D:
	var primary := [Game.NEIGHBORHOOD_SCENE, "res://scenes/arrival.scn", "res://scenes/birchwood.scn"]
	for path in primary:
		if ResourceLoader.exists(path): Game.preload_threaded(path)
	var layout: PackedScene
	for path in primary:
		if not ResourceLoader.exists(path): continue
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var resource := ResourceLoader.load_threaded_get(path)
		if resource:
			resident.append(resource)
			if path == Game.NEIGHBORHOOD_SCENE: layout = resource
	if not layout:
		push_error("Cannot open neighborhood scene")
		return null
	if FileAccess.file_exists(INDEX):
		var files: Array = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		var pending: Array[String] = []
		while not files.is_empty() or not pending.is_empty():
			while pending.size() < 12 and not files.is_empty():
				var path: String = files.pop_back()
				if ResourceLoader.has_cached(path) or not ResourceLoader.exists(path): continue
				if ResourceLoader.load_threaded_request(path) == OK: pending.append(path)
			await tree.process_frame
			for i in range(pending.size()-1, -1, -1):
				var status := ResourceLoader.load_threaded_get_status(pending[i])
				if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
				var file := ResourceLoader.load_threaded_get(pending[i])
				if file: resident.append(file)
				pending.remove_at(i)
	var world := layout.instantiate() as Node3D
	world.set("staging",true)
	tree.root.add_child(world)
	await Signal(world, &"assembled")
	resident.clear()
	return world
