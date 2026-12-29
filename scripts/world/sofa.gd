extends RefCounted
## Match the solid shell to the imported model scale; the soft fringe can drape outside.
const MODEL := preload("res://assets/upholstery/loveseat.glb")
const CLOTH := preload("res://shaders/sofa_fabric.gdshader")
const DIR := "res://assets/upholstery/"


func build(root: Node3D, long_seat := false, opposite := false) -> void:
	var body := StaticBody3D.new()
	body.name = "Loveseat"
	# Back to the wall of the tiled passage.
	body.position = Vector3(-.50,.5,6.14)
	body.rotation_degrees.y = 90.0
	if long_seat:
		body.name = "Settee"
		body.position = Vector3(4.81,.5,4.85)
		body.rotation_degrees.y = 0.
	elif opposite:
		body.name = "Companion"
		body.position = Vector3(5.41,.5,7.21)
		body.rotation_degrees.y = 180
	var model := MODEL.instantiate() as Node3D
	model.scale = Vector3(1.06,1.063,1.135)
	if long_seat: model.scale.x *= 1.31
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(1.568,.732,.646) * model.scale
	var cs := CollisionShape3D.new()
	cs.position.y = bounds.size.y*.5
	cs.shape = bounds
	body.add_child(cs)
	body.add_child(model)
	var throw := _fabric("wool_boucle","",Vector2(.315,.39),true)
	var tassels := Mats.solid(Color("b69b7d"),.94,0.0,{"double":true})
	var plinth := Mats.solid(Color("312625"),.39,.31)
	for item in model.find_children("*","MeshInstance3D",true,false):
		var part := item as MeshInstance3D
		var id := String(part.name)
		if opposite and id in ["Throw","Fringe"]: part.visible = false
		match id:
			"Plinth": part.material_override = plinth
			"Throw": part.material_override = throw
			"Fringe": part.material_override = tassels
			"Pillows": part.material_override = _fabric("rough_linen",id,Vector2(.271,.271))
			_: part.material_override = _hide() if long_seat or opposite else _fabric("poly_wool_herringbone",id,Vector2(.27,.276))
		if (long_seat or opposite) and part.material_override is ShaderMaterial:
			part.material_override.set_shader_parameter("period",true)
		if opposite and part.material_override is ShaderMaterial:
			part.material_override.set_shader_parameter("plain",true)
	var ground := MeshInstance3D.new()
	var footprint := PlaneMesh.new()
	footprint.size = Vector2(1.98,1.05)
	if long_seat: footprint.size.x *= 1.31
	ground.mesh = footprint
	ground.position.y = .002
	ground.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.material_override = Mats.shader_mat("res://shaders/sofa_shade.gdshader")
	body.add_child(ground)
	root.add_child(body)


## Dark leather, as on the large seat visible through the opening.
func _hide() -> StandardMaterial3D:
	const SCAN := "res://assets/models/Ottoman_01/textures/Ottoman_01_"
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("2f2521")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE*1.55
	m.normal_enabled = true
	m.normal_texture = Mats.tex(SCAN+"nor_gl_1k.jpg")
	m.normal_scale = .62
	m.roughness_texture = Mats.tex(SCAN+"arm_1k.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = .88
	return m


func _fabric(scan: String, id: String, repeat_m: Vector2, drape := false) -> Material:
	var mat := ShaderMaterial.new()
	mat.shader = CLOTH
	for channel in ["diff","nor_gl","arm"]:
		mat.set_shader_parameter(channel,Mats.tex(DIR+scan+"_"+channel+"_2k.jpg"))
	mat.set_shader_parameter("repeat_m",repeat_m)
	mat.set_shader_parameter("drape",drape)
	mat.set_shader_parameter("accent",id=="Pillows")
	mat.set_shader_parameter("seats",id=="Seats")
	if not id.is_empty():
		mat.set_shader_parameter("occlusion",Mats.tex(DIR+id+"_occlusion.png"))
	return mat
