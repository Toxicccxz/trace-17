extends RefCounted
## Compile the scripted scene on the main thread before showing the globe.
## Worker threads only load the baked geometry and the asset list.
## Pin resources until all the generated material/mesh references are installed.
const LAYOUT := preload(Game.NEIGHBORHOOD_SCENE)
const INDEX := "res://scenes/arrival_assets.json"
var resident: Array[Resource] = []


func prepare(tree: SceneTree) -> Node3D:
	if Game.closing: return null
	Game.preloading = true
	await _load_files(tree)
	Game.preloading = false
	if Game.closing:
		resident.clear()
		return null
	var world := LAYOUT.instantiate() as Node3D
	world.set("staging",true)
	tree.root.add_child(world)
	await Signal(world, &"assembled")
	resident.clear()
	return world


func _load_files(tree: SceneTree) -> void:
	var primary := [Game.HOUSE_SCENE, "res://scenes/birchwood.scn"]
	for path in primary:
		if ResourceLoader.exists(path): Game.preload_threaded(path)
	for path in primary:
		if not ResourceLoader.exists(path): continue
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var resource := ResourceLoader.load_threaded_get(path)
		if resource:
			resident.append(resource)
	if not Game.closing and FileAccess.file_exists(INDEX):
		var files: Array = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		var pending: Array[String] = []
		while not files.is_empty() or not pending.is_empty():
			# Always pair load_threaded_request with load_threaded_get, even
			# when the window closes while the globe is still on screen.
			if Game.closing: files.clear()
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
