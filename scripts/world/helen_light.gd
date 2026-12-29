extends Area3D
## A wall switch and one or two switched ceiling fixtures. Kept as a unit
## so the same wiring works in baked and procedurally rebuilt houses.
@export var label := ""
@export var on := false
@export var frost: Material
@export var warm: Material

static func install(home: Node3D) -> void:
	# Only the corridor darkness and an earlier brief study light are
	# described in the reports. Which bedroom fittings were lit is inferred.
	var plate := Mats.solid(Color("d6ccaf"),.48)
	var brass := Mats.solid(Color("926538"),.34,.71)
	var trim := Mats.solid(Color("928978"),.39,.47)
	var ivory := Mats.solid(Color("e3daca"),.64)
	var glow := Mats.solid(Color("f9eacb"),.43,0.,{"emit":Color("ffdda7"),"energy":3.8})
	for spec in [
		["Primary","主卧",.554,4.049,180.,true,.234,[Vector2(-1.12,1.41)]],
		["Back","后卧",2.417,4.049,180.,false,.247,[Vector2(4.12,1.28)]],
		["Front","前卧",.300,8.211,0.,true,.145,[Vector2(.32,11.30)]],
		["Study","书房",-2.310,8.211,0.,false,.27,[Vector2(-2.05,10.96)]],
		["Landing","走廊",2.55,7.415,-90.,false,.218,[Vector2(.05,6.22),Vector2(4.46,10.6)]],
		["Bath","卫浴",2.55,5.32,-90.,false,.218,[Vector2(4.53,6.11)]]]:
		var sw := new()
		sw.name = spec[0]+"Switch"
		sw.label = spec[1]
		sw.on = spec[5]
		sw.frost = ivory
		sw.warm = glow
		sw.position = Vector3(spec[2],4.398 if spec[0]!="Front" else 4.468,spec[3])
		sw.rotation_degrees.y = spec[4]
		sw.collision_layer = 4
		sw.collision_mask = 0
		sw.monitoring = false
		var cs := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = Vector3(.208,.259,.052)
		cs.shape = bounds
		cs.position.z = .016
		sw.add_child(cs)
		var b := MeshBuilder.new()
		b.collide = false
		b.bbox(plate,Vector3.ZERO,Vector3(.076,.119,.013),Basis.IDENTITY,Color.WHITE,.004)
		b.bbox(trim,Vector3(0,0,.006),Vector3(.029,.053,.006),Basis.IDENTITY,Color.WHITE,.002)
		for sign_y in [-1.,1.]:
			b.cylinder(trim,Vector3(0,.041*sign_y,.006),.0032,.0015,12,Basis(Vector3.RIGHT,PI/2))
		b.commit(sw,"Plate")
		b.bbox(ivory,Vector3(0,0,.009),Vector3(.014,.011,.024),Basis.IDENTITY,Color.WHITE,.002)
		var lever := b.commit(sw,"Lever")
		lever.position.z = .009
		var i := 0
		for point: Vector2 in spec[7]:
			var offset: Vector3 = sw.transform.affine_inverse()*Vector3(point.x,5.80,point.y)
			var ceiling := Node3D.new()
			ceiling.name = "Pendant"+str(i)
			i+=1
			ceiling.position = offset
			sw.add_child(ceiling)
			b.cylinder(brass,Vector3.DOWN*.034,.191,.032,48)
			b.cylinder(brass,Vector3.DOWN*.046,.174,.015,48)
			b.cylinder(brass,Vector3.DOWN*.121,.021,.012,22)
			b.commit(ceiling,"Rim")
			for j in 8:
				var u := float(j)/8.
				var v := float(j+1)/8.
				b.cylinder(ivory,Vector3.DOWN*(.115-.07*u),.166*sqrt(u),.00875,48,Basis.IDENTITY,Color.WHITE,true,true,.166*sqrt(v))
			var bowl := b.commit(ceiling,"Frosted")
			bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var lamp := OmniLight3D.new()
			lamp.name = "Light"
			lamp.position.y = -.239
			lamp.light_color = Color("ffdfbc")
			lamp.light_energy = spec[6] if sw.on else 0.
			lamp.set_meta("base_energy",spec[6])
			lamp.light_size = .207
			lamp.omni_range = 5.15
			lamp.omni_attenuation = 1.18
			lamp.shadow_enabled = true
			lamp.shadow_normal_bias = .59
			lamp.shadow_bias = .032
			lamp.light_specular = .105
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 10.5
			lamp.distance_fade_length = 3.75
			lamp.distance_fade_shadow = 10.5
			lamp.light_volumetric_fog_energy = .038
			ceiling.add_child(lamp)
		sw._apply()
		home.add_child(sw)


func get_prompt() -> String:
	return ("关掉" if on else "打开")+label+"灯"


func interact(_player: Node3D) -> void:
	on = not on
	_apply()
	var spill: Light3D
	if name == &"PrimarySwitch": spill = get_node_or_null("../PrimarySpill")
	elif name == &"FrontSwitch": spill = get_node_or_null("../BedroomSpill")
	if spill:
		if not spill.has_meta("power"): spill.set_meta("power",spill.light_energy)
		spill.light_energy = float(spill.get_meta("power")) if on else 0.


func _apply() -> void:
	get_node("Lever").rotation.x = -.43 if on else .43
	for fixture in get_children():
		if not String(fixture.name).begins_with("Pendant"): continue
		var light: OmniLight3D = fixture.get_node("Light")
		# Zone visibility changes only visibility, never the switch state.
		light.light_energy = float(light.get_meta("base_energy"))*2.57 if on else 0.
		(fixture.get_node("Frosted") as MeshInstance3D).material_override = warm if on else frost
