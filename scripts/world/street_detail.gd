extends RefCounted
## 运行时给烘焙街区的路面换上带接缝、灌缝和油渍的材质。


# The parent and cache arguments are kept for the arrival baker. The rural
# mailbox and the added neighbour joinery are gone: street_houses.gd carries
# its own, and mail goes to the community box in street_furniture.gd.
func build(root: Node3D, _cache: Node3D = null) -> void:
	var neighborhood := root.get_node_or_null("Birchwood")
	if neighborhood: _resurface(neighborhood.get_node("Ground"))


func _resurface(ground: MeshInstance3D) -> void:
	for i in ground.mesh.get_surface_count():
		var mat := ground.get_active_material(i) as StandardMaterial3D
		if mat == null or mat.albedo_texture == null: continue
		var path := mat.albedo_texture.resource_path
		var road := path.contains("asphalt_02")
		if not road and not path.contains("concrete_pavement"): continue
		var wear := "asphalt_04" if road else "brushed_concrete_03"
		var patch := Mats.shader_mat("res://shaders/paving.gdshader",{
			"base_map":mat.albedo_texture,"base_n":mat.normal_texture,"base_arm":mat.roughness_texture,
			"wear_map":Mats.tex(Mats.TEX % [wear,wear,"diff"]),
			"wear_n":Mats.tex(Mats.TEX % [wear,wear,"nor_gl"]),
			"wear_arm":Mats.tex(Mats.TEX % [wear,wear,"arm"]),"weather":Mats.tex("res://assets/wear/weather.png"),"roadway":road})
		ground.set_surface_override_material(i,patch)
