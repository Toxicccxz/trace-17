extends RefCounted
## Development only. Save file dependencies still resident after assembly,
## including those referenced by generated strings, outside the packed scene.
static func save() -> void:
	var paths: Array[String] = []
	_collect("res://assets",paths)
	paths.sort()
	var file := FileAccess.open("res://scenes/arrival_assets.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(paths,"\t")+"\n")
	file.close()
	print("[inventory] saved ",paths.size()," dependencies")


static func _collect(dir: String, paths: Array[String]) -> void:
	if dir == "res://assets/earth": return
	for name in DirAccess.get_files_at(dir):
		if name.ends_with(".import"):
			var path := dir.path_join(name.trim_suffix(".import"))
			# Instanced meshes can outlive their PackedScene.
			var batch := path.get_extension() in ["glb","gltf"] and (
					path.begins_with("res://assets/field_trees/") or
					path.begins_with("res://assets/trace_interiors/") or
					path.begins_with("res://assets/kitchen/"))
			if batch or ResourceLoader.has_cached(path):
				paths.append(path)
	for name in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(name),paths)
