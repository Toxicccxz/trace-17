extends RefCounted
## Parked cars face local +X. The ground contact plane is local Y = 0.

const PATROL := preload("res://assets/vehicles/patrol.glb")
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
	_park(root, PATROL, Vector3(-14.5, ASPHALT, 19.85), 178.7, Color("22262b"))
	_park(root, SEDAN, Vector3(15.5, ASPHALT, 19.8), 180.6, Color("66717c"))
	_park(root, CROSSOVER, Vector3(-25.5, DRIVE, 12.9), -91.3, Color("742c2a"))
	_park(root, SEDAN, Vector3(25.5, DRIVE, 12.83), 89.1, Color("dddcd4"))
	_park(root, SEDAN, Vector3(-32.7, ASPHALT, 24.1), -1.6, Color("adb1b2"))
	_park(root, CROSSOVER, Vector3(46.0, ASPHALT, 24.1), 0.4, Color("283644"))
	_park(root, CROSSOVER, Vector3(-64.0, ASPHALT, 19.83), 181.2, Color("d9d8ce"))
	_park(root, SEDAN, Vector3(83.0, ASPHALT, 24.13), 1.6, Color("8d837b"))


func _park(root: Node3D, model: PackedScene, at: Vector3, yaw: float, paint: Color) -> void:
	var car := model.instantiate() as Node3D
	car.position = at
	car.rotation_degrees.y = yaw
	for child in car.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		part.layers = 2
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if part.name == &"Body":
			var base := part.get_active_material(0) as BaseMaterial3D
			var lacquer := ShaderMaterial.new()
			lacquer.shader = FINISH
			lacquer.set_shader_parameter("base_map", base.albedo_texture)
			lacquer.set_shader_parameter("normal_map", base.normal_texture)
			lacquer.set_shader_parameter("dust_map", DUST)
			lacquer.set_shader_parameter("paint", paint)
			lacquer.set_shader_parameter("saloon", model == SEDAN)
			lacquer.set_shader_parameter("patrol", model == PATROL)
			part.material_override = lacquer
		if part.name == &"Tread":
			var tire := ShaderMaterial.new()
			tire.shader = RUBBER
			tire.set_shader_parameter("dust_map", DUST)
			part.material_override = tire
		elif part.name == &"Tint":
			var lens := ShaderMaterial.new()
			lens.shader = OPTICS
			lens.set_shader_parameter("dust_map", DUST)
			lens.set_shader_parameter("patrol", model == PATROL)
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
		if part.name == &"StrobeRed" or part.name == &"StrobeBlue":
			var beacon := Beacon.new()
			car.add_child(beacon)
			beacon.install(part, part.name == &"StrobeRed")
	var plane := PlaneMesh.new()
	plane.size = Vector2(5.91, 2.68) if model == SEDAN else Vector2(6.18, 2.91)
	var contact := MeshInstance3D.new()
	contact.layers = 2
	contact.mesh = plane
	var soft_shadow := ShaderMaterial.new()
	soft_shadow.shader = CONTACT
	contact.material_override = soft_shadow
	contact.position.y = 0.006
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	car.add_child(contact)
	root.add_child(car)


class Beacon extends OmniLight3D:
	var lens: StandardMaterial3D
	var phase := 0.0

	func install(part: MeshInstance3D, red: bool) -> void:
		position = Vector3(-0.254, 1.815, -0.63 if red else 0.63)
		light_color = Color(1.0, 0.055, 0.033) if red else Color(0.045, 0.22, 1.0)
		light_energy = 0.0
		omni_range = 4.1
		phase = 0.0 if red else 0.56
		lens = StandardMaterial3D.new()
		lens.roughness = 0.19
		lens.albedo_color = light_color.darkened(0.43)
		lens.emission_enabled = true
		lens.emission = light_color
		part.material_override = lens

	func _process(delta: float) -> void:
		phase = fmod(phase + delta, 1.12)
		var burst := minf(absf(phase - 0.09), absf(phase - 0.277))
		var power := 1.0 - smoothstep(0.038, 0.085, burst)
		lens.emission_energy_multiplier = 0.04 + 6.4 * power
		light_energy = 1.65 * power

