extends RefCounted
## Foreground trees preserve the source silhouettes and trunk UVs. Reserve the
## district's impostors for the skyline, where the alpha cards are subpixel.
const ROOT := "res://assets/field_trees/"
const MODELS := ["wide","small","island","fir","spruce","avenue","sapling"]
const HEIGHTS := [19.32,4.53,3.39,13.97,18.84,19.32,3.39]
var rng := RandomNumberGenerator.new()
var library := {}
var foliage := {}
var footprint := PlaneMesh.new()


func build(block: Node3D) -> void:
	rng.seed = 55488
	footprint.size = Vector2.ONE
	for cluster in block.get_children():
		if cluster.name == &"Bushes":
			_shrubs(block,cluster.multimesh)
			cluster.queue_free()
		elif str(cluster.name).begins_with("Trees_"):
			if not Game.opts.has("notrees"): _woods(block,cluster)
			cluster.queue_free()
	if not Game.opts.has("notrees"):
		# Measured heights in metres. Keep sight lines to the porch and the
		# flight through the opposite street clear.
		for p in [[-6.2,12.6,1,6.56,.35,64],[-15.6,12.5,0,11.37,.67,59],
				[-31.55,17.69,1,8.38,.69,123],[-35.1,9.96,3,14.2,.0,127],
				[15.25,17.72,2,7.56,.91,-32],[12.44,10.54,3,14.13,0,131],
				[13.37,9.03,1,4.55,.33,101],[28.7,13.12,0,11.81,.62,85],
				[18.88,26.32,1,10.57,.57,171],[-23.1,26.4,2,9.88,.84,96],
				[6.42,-11.3,2,8.31,.76,-11],[-6.3,-17.4,0,14.43,.19,63],
				[3.4,-21.3,4,15.62,0,103],[-9.41,-5.78,1,5.03,.5,188],
				[-11.09,-9.83,3,11.7,0,166],[10.98,-6.66,1,5.9,.49,27],
				[-14.12,29.1,4,13.86,0,47],[30.28,29.5,3,11.9,0,42]]:
			_plant(block,Vector3(p[0],0,p[1]),p[2],p[3],p[4],p[5])
	# Vary height, spacing and lean along both beds. Remove the old
	# spheres of folded triangles and use complete branch meshes.
	for slot in [[-6.44,.72],[-5.74,.46],[-5.21,.67],[-4.47,.49],[-3.84,.78],[-3.14,.48],
			[1.1,.61],[1.8,.73],[2.44,.45],[3.29,.64],[3.96,.48],[4.78,.82],[5.48,.53],[6.33,.70]]:
		var cultivar: String = ["shrub_02_a","shrub_02_b","shrub_02_d","shrub_02_c"][rng.randi()%4]
		var h: float = slot[1] * (.81 if cultivar == "shrub_02_a" else 1.0)
		_bush(block,Vector3(slot[0],0,rng.randf_range(8.61,8.85)),h,cultivar)
		_understory(block,Vector3(slot[0],.015,8.74),slot[1]*1.03,true)
		_understory(block,Vector3(slot[0]+.17,.014,8.96),slot[1]*.65,false)
		_understory(block,Vector3(slot[0]-.16,.015,8.97),slot[1]*.58,false)
	for at in [Vector3(-6.03,0,12.6),Vector3(-15.45,0,12.46),Vector3(15.25,0,17.72),Vector3(6.42,0,-11.3)]:
		for j in 6:
			var angle := float(j)*1.06+rng.randf_range(-.15,.15)
			var offset := Vector3(.54*cos(angle),0,.36*sin(angle))
			_understory(block,at+offset,rng.randf_range(.085,.23),false)
	_bush(block,Vector3(-8.2,0,2.2),0.8,"shrub_02_c")
	_bush(block,Vector3(7.25,0,7.4),0.6,"shrub_02_a")


func _woods(block: Node3D, batch: MultiMeshInstance3D) -> void:
	var mm := batch.multimesh
	var far: Array[int] = []
	var wide := batch.name == &"Trees_6"
	var scanned := wide or batch.name == &"Trees_7"
	for i in mm.instance_count:
		var xform := mm.get_instance_transform(i)
		var pos := xform.origin
		var dist := Vector2(pos.x,pos.z-8).length()
		if dist > 68 and scanned:
			far.append(i)
			continue
		if absf(pos.x)<31.0 and pos.z>6.0 and pos.z<29.0: continue
		if dist > 71.0 or (dist < 22.5 and absf(pos.x)<12.0): continue
		var species: int = [6,4,5,1,5,4,1][rng.randi()%7]
		var h := rng.randf_range(7.2,11.8) if species in [1,6] else rng.randf_range(9.1,16.7)
		_plant(block,pos,species,h,rng.randf_range(0.1,0.89),rng.randf()*360)
	if far.is_empty(): return
	var quads := MultiMesh.new()
	quads.transform_format = MultiMesh.TRANSFORM_3D
	quads.use_colors = true
	var plane := QuadMesh.new()
	var size := 24.89 if wide else 4.59
	plane.size = Vector2(size,size)
	plane.center_offset = Vector3.UP * (9.60 if wide else 2.25)
	plane.material = mm.mesh.surface_get_material(0)
	quads.mesh = plane
	quads.instance_count = far.size()
	for j in far.size():
		quads.set_instance_transform(j,mm.get_instance_transform(far[j]))
		quads.set_instance_color(j,mm.get_instance_color(far[j]))
	var skyline := MultiMeshInstance3D.new()
	skyline.multimesh = quads
	skyline.name = "TreeLine"
	skyline.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.add_child(skyline)


func _surface(id: String, height: float, fall: float) -> Material:
	var leaves := id.ends_with("_leaves") or id.ends_with("_twig") or id.begins_with("shrub_")
	var key := id
	if leaves: key += str(snappedf(fall,.12))
	if foliage.has(key): return foliage[key]
	var path := ROOT + id.trim_suffix("_dry")
	var tex := Mats.tex(path + "_diff_2k.jpg")
	var normal := Mats.tex(path + "_nor_gl_2k.jpg")
	if leaves:
		var fir := id.ends_with("_twig")
		var sm := Mats.shader_mat("res://shaders/botanical.gdshader",{
			"pigment": tex, "cutout": Mats.tex(path + "_alpha_2k.png"), "relief": normal,
			"height_m": height,"season":0.0 if fir else fall,
			"threshold":.14 if fir else (.38 if id.begins_with("jacaranda") else .34),
			"lightness":1.56 if fir else 1.39})
		foliage[key] = sm
		return sm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.normal_enabled = true
	m.normal_texture = normal
	m.normal_scale = .92
	m.ao_enabled = true
	m.ao_light_affect = .48
	m.ao_texture = Mats.tex(path + "_arm_2k.jpg")
	m.roughness_texture = m.ao_texture
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_specular = .29
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage[key] = m
	return m


func _plant(block: Node3D, pos: Vector3, kind: int, h: float, fall: float, yaw: float) -> void:
	if not library.has(kind): library[kind] = load(ROOT + MODELS[kind] + ".glb")
	var plant := (library[kind] as PackedScene).instantiate() as Node3D
	plant.position = pos - Vector3.UP * (h*.025 if kind in [2,6] else .012)
	plant.rotation.y = deg_to_rad(yaw)
	var size: float = h / HEIGHTS[kind]
	plant.scale = Vector3(rng.randf_range(.8,1.01),1.0,rng.randf_range(.82,1.09))*size
	for node in plant.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		part.material_override = _surface(str(part.name),HEIGHTS[kind],fall)
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.lod_bias = 4.0 if str(part.name).contains("branch") else (1.08 if kind>3 else 2.2)
		if pos.length() > 40: part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.add_child(plant)
	if pos.length() < 50:
		_contact(block,pos,h*.32,0.82)
	if absf(pos.x) < 12 and pos.z >= -27:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var trunk := CylinderShape3D.new()
		trunk.radius = h * (0.025 if kind in [1,2,6] else 0.032)
		trunk.height = 2.35
		collider.shape = trunk
		body.add_child(collider)
		body.position = pos+Vector3.UP*1.12
		block.add_child(body)


func _contact(block: Node3D, pos: Vector3, size: float, weight: float) -> void:
	var patch := MeshInstance3D.new()
	patch.mesh = footprint
	patch.position = pos+Vector3.UP*.003
	patch.scale = Vector3.ONE * size
	patch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.material_override = Mats.shader_mat("res://shaders/soil_contact.gdshader",{"opacity":weight})
	block.add_child(patch)


func _shrubs(block: Node3D, mm: MultiMesh) -> void:
	for i in mm.instance_count:
		var xf := mm.get_instance_transform(i)
		if xf.origin.length() > 82.0: continue
		var type: String = ["shrub_02_d","shrub_02_b","shrub_02_c","shrub_02_a"][i%4]
		var h := xf.basis.get_scale().y * (0.52 if type == "shrub_02_a" else 0.72)
		_bush(block,xf.origin,h,type)
		if xf.origin.length() < 48.0:
			_understory(block,xf.origin,h*.91,false)
			_understory(block,xf.origin+Vector3(.27,0,.08),h*.71,false)


func _understory(block: Node3D, pos: Vector3, h: float, flowering: bool) -> void:
	var model := "border" if flowering else "privet"
	var id := "shrub_01" if flowering else "shrub_04"
	var tall := .395 if flowering else .21
	if not library.has(model): library[model] = load(ROOT + model + ".glb")
	var plant := (library[model] as PackedScene).instantiate() as Node3D
	plant.position = pos - Vector3.UP * h*.065
	plant.rotation.y = rng.randf()*TAU
	plant.scale = Vector3(rng.randf_range(.95,1.19),1.0,rng.randf_range(.93,1.21))*(h/tall)
	for part in plant.find_children("*","MeshInstance3D",true,false):
		part.material_override = _surface(id,tall,rng.randf_range(.12,.43))
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.lod_bias = .65 if flowering else .87
		if pos.length()>27.0: part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.add_child(plant)
	if h>.41: _contact(block,pos,h*1.85,.69)


func _bush(block: Node3D, pos: Vector3, h: float, type: String) -> void:
	var plant := Props.spawn(block,"shrub_02",pos-Vector3.UP*h*.21,Vector3(0,rng.randf()*360,0),h,[type],false)
	for node in plant.find_children("*","MeshInstance3D",true,false):
		node.material_override = _surface("shrub_02",1.5,.03)
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if pos.length()>45.0: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contact(block,pos,h*2.8,0.69)

