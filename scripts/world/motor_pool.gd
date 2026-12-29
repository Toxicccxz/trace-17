extends RefCounted
## Parked cars face local +X. The ground contact plane is local Y = 0.

const PATROL := preload("res://assets/district_cars/cruiser.gltf")
const AUDI := preload("res://assets/district_cars/driveway.gltf")
const COACHWORK := preload("res://shaders/car_district.gdshader")
const CAPTURE := preload("res://shaders/car_capture.gdshader")
const SEDAN := preload("res://assets/vehicles/sedan.glb")
const CROSSOVER := preload("res://assets/vehicles/crossover.glb")
const CONTACT := preload("res://shaders/motor_pool_contact.gdshader")
const FINISH := preload("res://shaders/car_finish.gdshader")
const OPTICS := preload("res://shaders/car_optics.gdshader")
const RUBBER := preload("res://shaders/car_rubber.gdshader")
const DUST := preload("res://assets/autos/surface_dust.jpg")
const ASPHALT := -0.13
const DRIVE := 0.012


func build(root: Node3D) -> void:
	# A second vehicle is reported in the garage. Its make is a stand-in.
	var garage := root.get_node_or_null("StaticArrival/GarageInterior") as Node3D
	if not garage: garage = root.get_node("GarageInterior")
	# Leave a way through between the two cars and clear the hall partition.
	_park(garage, SEDAN, Vector3(.32,.072,11.36),90.,Color("777c80"),true)
	_park(root, PATROL, Vector3(-14.5, ASPHALT, 19.85), 178.7, Color("22262b"))
	_park(root, SEDAN, Vector3(16.9, ASPHALT, 19.8), 180.6, Color("66717c"))
	# Cars on the drives of 240, 234, 239, 243 and 237, one behind the police car.
	_park(root, AUDI, Vector3(11.35, DRIVE, 11.35), 89.1, Color("5b6065"))
	_park(root, AUDI, Vector3(-18.8, DRIVE, 12.7), -91.3, Color("897a72"))
	_park(root, CROSSOVER, Vector3(-10.0, DRIVE, 32.0), 90.8, Color("283644"))
	_park(root, SEDAN, Vector3(19.4, DRIVE, 32.1), -89.4, Color("8d837b"))
	_park(root, CROSSOVER, Vector3(-17.4, DRIVE, 32.0), 89.2, Color("d9d8ce"))
	_park(root, SEDAN, Vector3(-32.7, ASPHALT, 24.1), -1.6, Color("adb1b2"))
	_park(root, CROSSOVER, Vector3(46.0, ASPHALT, 24.1), 0.4, Color("4a4f54"))
	_park(root, CROSSOVER, Vector3(-64.0, ASPHALT, 19.83), 181.2, Color("7b7f80"))


func _park(root: Node3D, model: PackedScene, at: Vector3, yaw: float, paint: Color, indoor := false) -> void:
	var car := model.instantiate() as Node3D
	if not indoor: at.z += 6.0
	car.position = at
	car.rotation_degrees.y = yaw
	for child in car.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		part.layers = 128 if indoor else 2
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if model == PATROL:
			_county(car, part)
			if part.name in [&"BlueEnamel",&"PlateEnamel"]: part.visible = false
		elif part.name == &"BodyCapture":
			var survey := ShaderMaterial.new()
			survey.shader = CAPTURE
			survey.set_shader_parameter("survey", preload("res://assets/district_cars/driveway_0.png"))
			survey.set_shader_parameter("paint", paint)
			part.material_override = survey
		elif part.name == &"Body":
			var base := part.get_active_material(0) as BaseMaterial3D
			var lacquer := ShaderMaterial.new()
			lacquer.shader = FINISH
			lacquer.set_shader_parameter("base_map", base.albedo_texture)
			lacquer.set_shader_parameter("normal_map", base.normal_texture)
			lacquer.set_shader_parameter("dust_map", DUST)
			lacquer.set_shader_parameter("paint", paint)
			lacquer.set_shader_parameter("saloon", model == SEDAN)
			part.material_override = lacquer
		elif part.name in [&"AlternatePlate",&"BlueEnamel",&"PlateEnamel"]:
			part.visible = false
		elif part.name == &"RoofBacking":
			var top := part.get_active_material(0).duplicate() as StandardMaterial3D
			top.albedo_color *= paint
			part.material_override = top
		if part.name == &"Tread":
			var tire := ShaderMaterial.new()
			tire.shader = RUBBER
			tire.set_shader_parameter("dust_map", DUST)
			part.material_override = tire
		elif part.name == &"Tint":
			var lens := ShaderMaterial.new()
			lens.shader = OPTICS
			lens.set_shader_parameter("dust_map", DUST)
			lens.set_shader_parameter("saloon", model == SEDAN)
			part.material_override = lens
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif part.name == &"Body_Lights_0":
			var reflector := part.get_active_material(0).duplicate() as BaseMaterial3D
			reflector.emission_enabled = true
			reflector.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			reflector.emission = Color(0.70, 0.65, 0.59)
			reflector.emission_texture = reflector.albedo_texture
			reflector.clearcoat_enabled = true
			reflector.clearcoat_roughness = 0.084
			part.material_override = reflector
		if at.length() > 40.0:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if model == PATROL: _ontario(car,Vector3(-2.616,.795,0),"BHVC 418")
	elif model == AUDI: _ontario(car,Vector3(-2.309,.711,0),"AZTL 602" if at.x > 0. else "BDKW 957")
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.51, 2.78) if model == PATROL else Vector2(6.09, 2.74)
	var contact := MeshInstance3D.new()
	contact.layers = 2
	contact.mesh = plane
	var soft_shadow := ShaderMaterial.new()
	soft_shadow.shader = CONTACT
	soft_shadow.set_shader_parameter("size_m", plane.size)
	var axle := Vector3(-1.38,1.49,.806)
	if model == PATROL:
		axle = Vector3(-1.403,1.56,.826)
	elif model == AUDI:
		axle = Vector3(-1.376,1.393,.799)
	elif model == SEDAN:
		axle = Vector3(-1.39,1.72,.775)
	soft_shadow.set_shader_parameter("axles", axle)
	soft_shadow.set_shader_parameter("length_m", 5.25 if model == PATROL or model == SEDAN else 4.65)
	contact.material_override = soft_shadow
	contact.position.y = 0.006
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	car.add_child(contact)
	if indoor:
		contact.layers = 128
		car.scale = Vector3(.88,.98,.96)
	# Only these two cars are inside the walkable lot. Place the collider in
	# unscaled parent space so the garage car's aspect ratio cannot distort it.
	if indoor or (model == AUDI and absf(at.x) < 12. and at.z < 20.):
		var body := StaticBody3D.new()
		body.name = "GarageSedan" if indoor else "DrivewayCar"
		body.position = at
		body.rotation_degrees.y = yaw
		var hit := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = Vector3(4.55,1.36,1.785) if indoor else Vector3(4.65,1.407,1.875)
		hit.shape = bounds
		hit.position.y = bounds.size.y * .5
		body.add_child(hit)
		root.add_child(body)
	root.add_child(car)


# White Ontario plate with blue characters, crown and both small lines.
func _ontario(car: Node3D, at: Vector3, number: String) -> void:
	var b := MeshBuilder.new()
	b.collide = false
	var enamel := Mats.solid(Color("dcdcd8"),.36,.05)
	var ink := Mats.solid(Color("1a3a78"),.42)
	var frame := Mats.solid(Color("1b1c1e"),.5,.2)
	var face := Basis(Vector3.UP,-PI*.5)
	b.xf = Transform3D(face,at)
	b.bbox(frame,Vector3(0,0,-.006),Vector3(.328,.172,.012),Basis.IDENTITY,Color.WHITE,.005)
	b.bbox(enamel,Vector3.ZERO,Vector3(.304,.150,.007),Basis.IDENTITY,Color.WHITE,.003)
	for spec in [[number,.0,.066,.262],["ONTARIO",.056,.015,.10],["YOURS TO DISCOVER",-.059,.011,.15]]:
		var glyphs := TextMesh.new()
		glyphs.text = spec[0]
		glyphs.font_size = 64
		glyphs.pixel_size = .001
		glyphs.depth = .0012
		var box := glyphs.get_aabb()
		var fit := Vector3(spec[3]/box.size.x,spec[2]/box.size.y,1.)
		b.append_arrays(ink,glyphs.get_mesh_arrays(),Transform3D(Basis.IDENTITY.scaled(fit),Vector3(0,spec[1],.0042)-box.get_center()*fit))
	for i in 3: b.box(ink,Vector3((i-1)*.008,.0005,.0042),Vector3(.005,.016-.004*absf(i-1),.001))
	for x: float in [-.105,.105]: b.cylinder(frame,Vector3(x,.058,.0035),.004,.002,8,Basis(Vector3.RIGHT,PI*.5))
	b.commit(car,"OntarioPlate",false).layers = 2


func _county(car: Node3D, part: MeshInstance3D) -> void:
	var original := part.get_active_material(0) as StandardMaterial3D
	if part.name == &"Laminated":
		var glass := original.duplicate() as StandardMaterial3D
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(.67,.81,.88,.47)
		glass.roughness = .13
		glass.metallic = .28
		glass.clearcoat_enabled = true
		glass.clearcoat = .81
		glass.clearcoat_roughness = .084
		part.material_override = glass
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if part.name != &"CountyPaint" and part.name != &"Lenses" and part.name != &"Emergency":
		return
	var id := 0 if part.name == &"CountyPaint" else (9 if part.name == &"Lenses" else 18)
	var shell := ShaderMaterial.new()
	shell.shader = COACHWORK
	var src := "res://assets/district_cars/cruiser_"
	shell.set_shader_parameter("base_map", Mats.tex(src+str(id)+".png"))
	shell.set_shader_parameter("normal_map", Mats.tex(src+str(id+2)+".png"))
	shell.set_shader_parameter("arm_map", Mats.tex(src+str(id+1)+".png"))
	shell.set_shader_parameter("dust_map", DUST)
	if id == 0:
		shell.set_shader_parameter("livery", true)
		shell.set_shader_parameter("livery_map", Mats.tex("res://assets/district_cars/street_livery.png"))
	shell.set_shader_parameter("optics", id == 9)
	shell.set_shader_parameter("flash_bar", id == 18)
	part.material_override = shell
	if id == 18:
		var bar := Beacon.new()
		car.add_child(bar)
		bar.install(shell)


class Beacon extends Node3D:
	var lens: ShaderMaterial
	var phase := 0.0
	var red := OmniLight3D.new()
	var blue := OmniLight3D.new()

	func install(shell: ShaderMaterial) -> void:
		lens = shell
		position = Vector3(-.346,1.698,0)
		red.position.z = -.48
		blue.position.z = .48
		red.light_color = Color(1.,.065,.039)
		blue.light_color = Color(.056,.24,1.)
		for lamp in [red,blue]:
			lamp.light_energy = 0.0
			lamp.light_size = .12
			lamp.omni_range = 4.25
			lamp.light_specular = .52
			add_child(lamp)

	func _pulse(at: float) -> float:
		return 1.0 - smoothstep(.052,.128,minf(absf(at-.128),absf(at-.362)))

	func _process(delta: float) -> void:
		phase = fmod(phase+delta,1.12)
		var flash := Vector2(_pulse(phase),_pulse(phase-.56))
		lens.set_shader_parameter("flash",flash)
		red.light_energy = flash.x*.94
		blue.light_energy = flash.y*1.16
