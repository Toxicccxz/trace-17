extends RefCounted
## Foreground trees preserve the source silhouettes and trunk UVs. Reserve the
## district's impostors for the skyline, where the alpha cards are subpixel.
const VEGETATION := 16
# Coordinates in the district, before its six metre shift. The period patio
# extends to district Z -14.64, so the tree, roots and border need to move together.
static func garden_tree() -> Vector3:
	return Vector3(6.42,0,-17.30 if Game.reconstruction else -11.30)


const ROOT := "res://assets/field_trees/"
const MODELS := ["wide","small","island","fir","spruce","avenue","sapling","forked","leaning"]
const HEIGHTS := [19.32,4.53,3.39,13.97,18.84,19.32,3.39,5.01,2.60]
# These pairs share the same source tree, local origin, UVs and skeleton.
# A fir and a spruce are different instances and must not share a shadow.
const SHADOW_MODELS := {
	"wide":"avenue_district", "avenue":"avenue_district",
	"island":"sapling_district", "sapling":"sapling_district",
	"spruce":"spruce_district", "small":"small_district",
	"border":"border_district", "privet":"privet_district"
}
var rng := RandomNumberGenerator.new()
var library := {}
var foliage := {}
var silhouettes := {}
var footprint := PlaneMesh.new()


func build(block: Node3D) -> void:
	rng.seed = 55488
	footprint.size = Vector2.ONE
	for cluster in block.get_children():
		if cluster.name == &"Bushes":
			await _shrubs(block,cluster.multimesh)
			cluster.queue_free()
		elif str(cluster.name).begins_with("Trees_"):
			if not Game.opts.has("notrees"): await _woods(block,cluster)
			cluster.queue_free()
	if not Game.opts.has("notrees"):
		# Measured heights in metres. Keep sight lines to the porch and the
		# flight through the opposite street clear.
		for p in [[7.9,13.49,7,6.16,.61,61],[-15.6,12.5,0,11.37,.81,59],
				[-31.55,17.69,7,8.38,.73,123],[-35.1,9.96,3,14.2,.0,127],
				[15.25,17.72,2,7.31,.86,-32],[12.44,10.54,3,14.13,0,131],
				[13.9,9.03,8,3.91,.67,130],[28.7,13.12,0,11.81,.62,85],
				[18.88,26.32,1,10.57,.72,171],[-23.1,26.4,7,8.58,.81,96],
				[6.42,garden_tree().z,7,7.82,.76,-11],[-6.3,-17.4,0,14.43,.19,63],
				[3.4,-21.3,4,15.62,0,103],[-11.94 if Game.reconstruction else -9.41,-5.78,8,4.17,.5,188],
				[-11.09,-9.83,3,11.7,0,166],[10.98,-6.66,1,5.9,.49,27],
				[-14.12,29.1,4,13.86,0,47],[30.28,29.5,3,11.9,0,42],
				[-22.86,11.53,8,4.23,.32,44],[5.91,-18.75,8,3.63,.42,212]]:
			if Game.yield_build(): await block.get_tree().process_frame
			_plant(block,Vector3(p[0],0,p[1]),p[2],p[3],p[4],p[5])
		for root in [[7.9,13.49,1.21,39.0],[-15.6,12.5,1.50,44.0],[15.25,17.72,1.09,6.0],
				[6.42,garden_tree().z,1.31,88.0],[-6.3,-17.4,1.34,37.0],[18.88,26.32,.94,176.0],
				[-23.1,26.4,1.02,173.0],[12.44,10.54,1.18,71.0]]:
			_flare(block,Vector3(root[0],0,root[1]),root[2],root[3])
	# Vary height, spacing and lean along both beds. Remove the old
	# spheres of folded triangles and use complete branch meshes.
	for slot in [[4.31,.46],[4.92,.63],[5.62,.51],[6.38,.70]]:
		if Game.yield_build(): await block.get_tree().process_frame
		var cultivar: String = ["shrub_02_a","shrub_02_b","shrub_02_d","shrub_02_c"][rng.randi()%4]
		var h: float = slot[1] * (.81 if cultivar == "shrub_02_a" else 1.0)
		_bush(block,Vector3(slot[0],0,rng.randf_range(10.18,10.42)),h,cultivar)
		_understory(block,Vector3(slot[0],.015,10.24),slot[1]*1.03,true)
		_understory(block,Vector3(slot[0]+.17,.014,10.55),slot[1]*.65,false)
		_understory(block,Vector3(slot[0]-.16,.015,10.50),slot[1]*.58,false)
	_seed_heads(block)
	for at in [Vector3(7.84,0,13.49),Vector3(-15.45,0,12.46),Vector3(15.25,0,17.72),garden_tree()]:
		for j in 6:
			var angle := float(j)*1.06+rng.randf_range(-.15,.15)
			var offset := Vector3(.54*cos(angle),0,.36*sin(angle))
			_understory(block,at+offset,rng.randf_range(.085,.23),false)
	if Game.reconstruction:
		# Parent block is translated six metres down the street at runtime.
		# Keep the pale paving and service passage clear of the generic shrubs.
		for i in 11:
			var at:=Vector3(7.49+rng.randf_range(-.26,.31),0.,-14.8+i*.635)
			if i in [1,3,4,7,9]: _bush(block,at,rng.randf_range(.39,1.01),"shrub_02_c" if i%2 else "shrub_02_a")
			_understory(block,at-Vector3(.232,0,0),.238+i*.01,i%3==0)
		_bush(block,Vector3(-7.47,0,-14.97),.83,"shrub_02_c")
		_bush(block,Vector3(-7.95,0,-15.81),1.12,"shrub_02_d")
		_bush(block,Vector3(-8.31,0,9.67),.41,"shrub_02_a")
	else:
		_bush(block,Vector3(-8.2,0,2.2),0.8,"shrub_02_c")
	_bush(block,Vector3(7.25,0,7.4),0.6,"shrub_02_a")


# Pine Roots contains two independent scans. Both sit just inside the soil,
# leaving the raised roots continuous with the trunk, never on a flat disc.
func _flare(block: Node3D, at: Vector3, size: float, angle: float) -> void:
	for j in 2:
		var model := "root_b" if j else "root_a"
		if not library.has(model): library[model] = load(ROOT+model+".glb")
		var inst := (library[model] as PackedScene).instantiate() as Node3D
		var curb := absf(at.z-22.0) < 4.9
		var tilt := 12.5 if curb else 97.0
		inst.rotation.y = deg_to_rad(angle+tilt*j)
		inst.scale = Vector3(size*(.92 if j else 1.),size*.88,size*(.79 if curb else .91))
		inst.position = at-Vector3.UP*(.042*size+.003*j)
		for part in inst.find_children("*","MeshInstance3D",true,false):
			part.layers = VEGETATION
			part.material_override = _surface(str(part.name),.12,0)
			part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			part.lod_bias = .87
			part.visibility_range_end = 17.0
		block.add_child(inst)


# Batch small vertical accents around the beds and the edges of the root mat.
func _seed_heads(block: Node3D) -> void:
	for variant in ["a","b","c","d"]:
		var scene := load(ROOT+"spike_"+variant+".glb") as PackedScene
		var sprig := scene.instantiate() as Node3D
		var source := sprig.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = source.mesh
		sprig.free()
		batch.instance_count = 44
		for i in batch.instance_count:
			# The previous beds are now under the garage apron and stairs.
			var x := rng.randf_range(4.19,6.72)
			var z := rng.randf_range(10.02,10.71)
			var size := rng.randf_range(.57,1.24)
			if i < 24 and i%2: size *= .63
			if i >= 24:
				var target := Vector2(7.9,13.49) if i%2 else Vector2(-15.6,12.5)
				var coord := target+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.35,.89)
				x = coord.x
				z = coord.y
				size *= .55
			var pose := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.24,.24))
			batch.set_instance_transform(i,Transform3D(pose.scaled(Vector3.ONE*size),Vector3(x,-.009,z)))
		var node := MultiMeshInstance3D.new()
		node.name = "GroundFlora_"+variant
		node.multimesh = batch
		node.layers = VEGETATION
		node.material_override = _surface("shrub_03",.4,.19)
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.visibility_range_end = 22.
		block.add_child(node)


func _woods(block: Node3D, batch: MultiMeshInstance3D) -> void:
	var mm := batch.multimesh
	var far: Array[int] = []
	var wide := batch.name == &"Trees_6"
	var scanned := wide or batch.name == &"Trees_7"
	for i in mm.instance_count:
		if Game.yield_build(): await block.get_tree().process_frame
		var xform := mm.get_instance_transform(i)
		var pos := xform.origin
		var dist := Vector2(pos.x,pos.z-8).length()
		if dist > 68 and scanned:
			far.append(i)
			continue
		if absf(pos.x)<31.0 and pos.z>6.0 and pos.z<29.0: continue
		if dist > 71.0 or (dist < 22.5 and absf(pos.x)<12.0): continue
		var species: int = [6,4,5,1,5,4,1,7,6,5][rng.randi()%10]
		var h := rng.randf_range(7.2,11.8) if species in [1,6,7] else rng.randf_range(9.1,16.7)
		# Select once in world space so that walking never causes a LOD pop.
		var distant := dist > 30.0 and (absf(pos.x)>22.0 or pos.z < -32.0 or pos.z > 33.0)
		if distant and species == 7: species = 6
		_plant(block,pos,species,h,rng.randf_range(0.1,0.89),rng.randf()*360,distant)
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
	if leaves: key += str(snappedf(fall,.12))+":"+str(height)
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
			"lightness":1.40 if fir else (1.16 if id.begins_with("shrub_") else 1.43)})
		foliage[key] = sm
		return sm
	if id in ["island_tree_01","island_tree_02","island_tree_03","tree_small_02","jacaranda_tree_trunk"]:
		var bark := Mats.shader_mat("res://shaders/botanical_bark.gdshader", {
			"pigment": tex, "relief": normal, "finish": Mats.tex(path+"_arm_2k.jpg"),
			"fissures": Mats.tex(ROOT+"tree_bark_03_diff_2k.jpg"),
			"detail": Mats.tex(ROOT+"tree_bark_03_nor_gl_2k.jpg"),
			"pores": Mats.tex(ROOT+"tree_bark_03_arm_2k.jpg"),
			"strength": .68 if id.begins_with("island") else .53,
			"tint": .76 if id == "island_tree_01" else 1.0
		})
		foliage[key] = bark
		return bark
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	if id.begins_with("pine_roots"):
		m.albedo_color = Color(1.21,1.16,1.12)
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


# One cache entry per species. Only the colour pass needs every leaf.
# Matching by part name preserves the correct alpha mask on each canopy.
func _shadow_proxy(part: MeshInstance3D, model: String) -> void:
	var key: String = SHADOW_MODELS[model]
	if not silhouettes.has(key):
		if not library.has(key): library[key] = load(ROOT + key + ".glb")
		var proxy := (library[key] as PackedScene).instantiate()
		var parts := {}
		for item in proxy.find_children("*","MeshInstance3D",true,false):
			parts[item.name] = (item as MeshInstance3D).mesh
		silhouettes[key] = parts
		proxy.free()
	var mesh := silhouettes[key].get(part.name) as Mesh
	if not mesh: return
	var shadow := MeshInstance3D.new()
	shadow.mesh = mesh
	shadow.layers = VEGETATION
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	shadow.material_override = part.material_override
	shadow.visibility_range_end = part.visibility_range_end
	part.add_child(shadow)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _plant(block: Node3D, pos: Vector3, kind: int, h: float, fall: float, yaw: float, district := false) -> void:
	var model: String = MODELS[kind]+("_district" if district else "")
	if not library.has(model): library[model] = load(ROOT + model + ".glb")
	var plant := (library[model] as PackedScene).instantiate() as Node3D
	plant.position = pos - Vector3.UP * (h*.025 if kind in [2,6] else .012)
	plant.rotation.y = deg_to_rad(yaw)
	var size: float = h / HEIGHTS[kind]
	plant.scale = Vector3(rng.randf_range(.8,1.01),1.0,rng.randf_range(.82,1.09))*size
	if kind in [7,8]:
		plant.position.y = -(.096 if kind == 7 else .275)*size
		plant.scale *= Vector3(.91,1.,.89)
	if is_equal_approx(pos.x,15.25):
		plant.position.y = -.168
		plant.scale *= Vector3(.88,1.,.81)
	for node in plant.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		part.layers = VEGETATION
		part.material_override = _surface(str(part.name),HEIGHTS[kind],fall)
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.lod_bias = .77 if district else (2.35 if str(part.name).contains("branch") else (1.08 if kind>3 else 1.65))
		if district or pos.length() > 40:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif SHADOW_MODELS.has(model):
			_shadow_proxy(part, model)
	block.add_child(plant)
	if pos.length() < 50:
		_contact(block,pos,h*.32,0.82)
	if absf(pos.x) < 12 and pos.z >= -27:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var trunk := CylinderShape3D.new()
		trunk.radius = h * (.049 if kind == 7 else (0.025 if kind in [1,2,6] else 0.032))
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
		if Game.yield_build(): await block.get_tree().process_frame
		var xf := mm.get_instance_transform(i)
		if xf.origin.length() > 82.0: continue
		if Game.reconstruction and (Rect2(-8.88,-8.27,1.95,16.72).has_point(Vector2(xf.origin.x,xf.origin.z)) or Rect2(-6.92,-14.81,13.84,6.92).has_point(Vector2(xf.origin.x,xf.origin.z))): continue
		var type: String = ["shrub_02_d","shrub_02_b","shrub_02_c","shrub_02_a"][i%4]
		var h := xf.basis.get_scale().y * (0.52 if type == "shrub_02_a" else 0.72)
		_bush(block,xf.origin,h,type)
		if xf.origin.length() < 48.0:
			_understory(block,xf.origin,h*.91,false)
			_understory(block,xf.origin+Vector3(.27,0,.08),h*.71,false)


func _understory(block: Node3D, pos: Vector3, h: float, flowering: bool) -> void:
	var model := "border" if flowering else "privet"
	# Preserve full botanical meshes along the reachable beds. Outside the
	# front lot, individual herb stems fall below one pixel at eye height.
	var distant := absf(pos.x)>10.7 or pos.z>18.4 or pos.z< -5.0
	if distant: model += "_district"
	var id := "shrub_01" if flowering else "shrub_04"
	var tall := .395 if flowering else .21
	if not library.has(model): library[model] = load(ROOT + model + ".glb")
	var plant := (library[model] as PackedScene).instantiate() as Node3D
	plant.position = pos - Vector3.UP * h*.065
	plant.rotation.y = rng.randf()*TAU
	plant.scale = Vector3(rng.randf_range(.95,1.19),1.0,rng.randf_range(.93,1.21))*(h/tall)
	for part in plant.find_children("*","MeshInstance3D",true,false):
		part.layers = VEGETATION
		part.material_override = _surface(id,tall,rng.randf_range(.12,.43))
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.lod_bias = .65 if flowering else .87
		part.visibility_range_end = 32.0 if distant else 25.0
		if pos.length()>22.0: part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif not distant:
			_shadow_proxy(part,model)
	block.add_child(plant)
	if h>.41: _contact(block,pos,h*1.85,.69)


func _bush(block: Node3D, pos: Vector3, h: float, type: String) -> void:
	var plant := Props.spawn(block,"shrub_02",pos-Vector3.UP*h*.21,Vector3(0,rng.randf()*360,0),h,[type],false)
	for node in plant.find_children("*","MeshInstance3D",true,false):
		node.layers = VEGETATION
		node.material_override = _surface("shrub_02",1.5,.03)
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.visibility_range_end = 61.0
		if pos.length()>34.0: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contact(block,pos,h*2.8,0.69)
