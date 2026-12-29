extends RefCounted
## Upstairs fixtures and light transport. No image of the original rooms
## is projected onto the geometry. Light sources are in metres.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const F := 3.20
var b := MeshBuilder.new()
var wood := Mats.pbr("romantic_veneer",1.06,Color("84604d"),{"normal":.34,"rough":.69})
var oak := Mats.pbr("wood_table_001",.93,Color("ac8d69"),{"normal":.27,"rough":.67})
var brass := Mats.solid(Color("a17848"),.29,.68)
var dark := Mats.solid(Color("201e1c"),.65)
var slat := Mats.solid(Color("efe6d6"),.47)
var rim := Mats.solid(Color("aca8a0"),.32,.42)
var home: Node3D


func build(root:Node3D) -> void:
	home = root
	b.collide = false
	_nightstand()
	# Tilt the blinds slightly differently at each window, with pull cords
	# and a deeper bottom rail. Keep them behind furniture and drapery.
	for side: float in [-1.,1.]:
		for z: float in [1.,5.6,10.35]:
			var h := 33 if z < 3. else (45 if z<8. else 24)
			_blind(Vector3(side*6.735,5.46,z),-side*PI/2.,1.087,h,1.06+.23*side)
	_blind(Vector3(-.26,5.46,-1.735),0.,1.735,37,1.23)
	_blind(Vector3(-4.45,5.46,-1.735),0.,1.735,32,.91)
	_blind(Vector3(3.93,5.46,-1.735),0.,1.735,25,.84)
	b.xf = Transform3D.IDENTITY
	for p: Vector3 in [Vector3(-4.34,F,-1.45),Vector3(-5.91,F,13.48),Vector3(3.95,F,13.47),Vector3(-1.47,F,13.49)]:
		b.bbox(rim,p+U*.006,Vector3(.304,.009,.125),Basis.IDENTITY,Color.WHITE,.003)
		for j in 18:
			b.box(dark,p+Vector3((j-8.5)*.015,.011,0),Vector3(.008,.002,.098))
	for at: Vector3 in [Vector3(.43,5.778,6.736),Vector3(3.18,5.778,11.32)]:
		b.cylinder(slat,at,.068,.022,32)
		b.cylinder(slat,at-U*.012,.052,.012,32)
		for j in 23:
			var rot := Basis(U,j*TAU/23)
			b.box(dark,at+rot*Vector3(.048,-.012,0),Vector3(.004,.002,.007),rot)
	b.commit(home,"UpperDetails")
	# Spill from the stairs is aimed through the actual opening. Occlusion by
	# the rails and the edge of the landing is retained even on low quality.
	_area("StairReturn",Vector3(1.69,2.72,9.97),Vector3(.13,1.,.51),Vector2(.78,.75),Color("ffd19a"),1.52,5.7)
	_area("StreetReflection",Vector3(3.96,4.84,13.61),-Z,Vector2(1.49,1.17),Color("95acce"),.62,5.6)
	_area("OfficeWindow",Vector3(-4.48,4.75,13.56),-Z,Vector2(1.52,1.28),Color("afc6ea"),1.18,6.7)
	_area("WestSky",Vector3(-6.59,4.91,10.34),X,Vector2(.84,1.01),Color("ecbd94"),.51,5.8)
	_area("RearSky",Vector3(4.02,4.99,-1.5),Z,Vector2(1.49,1.13),Color("94afd6"),.89,5.9)
	_area("RearWindow",Vector3(6.58,4.84,1.02),-X,Vector2(.92,1.22),Color("c3d4ee"),.56,5.9)
	# Broad spill from the open door lights the floor outside the room.
	_area("PrimarySpill",Vector3(-.173,4.79,3.54),Vector3(.08,-.45,1.),Vector2(.74,1.20),Color("ffdda8"),.56,5.64)
	_area("BedroomSpill",Vector3(-.2,4.84,8.74),Vector3(.13,-.53,-1.),Vector2(.71,1.15),Color("ffdbad"),.5,5.1)
	_area("Return",Vector3(1.66,4.27,9.58),Vector3(-.16,.21,-1.),Vector2(.97,1.04),Color("ffddae"),.22,5.9)
	_area("BedWindow",Vector3(-.13,4.73,13.54),-Z,Vector2(1.,1.26),Color("a5bedd"),.43,5.2)
	_area("Alcove",Vector3(-6.59,4.91,5.61),X,Vector2(.94,1.11),Color("acbfcd"),.35,4.9)


func _area(id:String,where:Vector3,dir:Vector3,size:Vector2,tint:Color,energy:float,reach:float) -> void:
	var a := AreaLight3D.new()
	a.name = id
	a.transform = Transform3D(Basis.looking_at(dir,U),where)
	a.light_color = tint
	a.light_energy = energy
	a.light_specular = .21
	a.light_volumetric_fog_energy = .019
	a.area_size = size
	a.area_range = reach
	a.shadow_enabled = true
	a.shadow_caster_mask = 1 | 2 | 32 | 64 | 128 | 256
	a.shadow_bias = .02
	a.shadow_normal_bias = .52
	a.distance_fade_enabled = true
	a.distance_fade_begin = 9.
	a.distance_fade_length = 3.
	a.distance_fade_shadow = 9.
	home.add_child(a)


func _blind(at:Vector3,yaw:float,width:float,count:int,tilt:float) -> void:
	b.xf = Transform3D(Basis(U,yaw),at)
	b.bbox(slat,Vector3.ZERO,Vector3(width,.042,.042),Basis.IDENTITY,Color.WHITE,.003)
	var bottom := count*.031
	for i in count:
		b.box(slat,Vector3(0,-.026-i*.031,0),Vector3(width-.013,.0025,.034),Basis(X,tilt*.83))
	b.bbox(slat,Vector3(0,-bottom-.021,0),Vector3(width,.022,.039),Basis.IDENTITY,Color.WHITE,.003)
	for s in [-1.,1.]:
		# End brackets reach back to the jamb. The lift tapes tuck into the bottom rail.
		b.bbox(slat,Vector3(s*(width*.5-.009),0,-.041),Vector3(.034,.044,.048),Basis.IDENTITY,Color.WHITE,.002)
		b.box(slat,Vector3(s*width*.37,-(bottom+.013)*.5,.018),Vector3(.006,bottom+.013,.002))
	b.cylinder(slat,Vector3(width*.447,-.64,.019),.002,.63,8)
	b.cylinder(oak,Vector3(width*.447,-.665,.019),.008,.03,10,Basis.IDENTITY,Color.WHITE,true,true,.004)


func _nightstand() -> void:
	# A nightstand at the foot of the bed is mentioned in the September
	# testimony. Cabinet, television and exact positions are interpretations.
	b.xf=Transform3D(Basis(U,-PI/2.),Vector3(.948,F+.003,12.04))
	var black := Mats.solid(Color("28252a"),.36,.13)
	var shadow := Mats.solid(Color("332a26"),.92)
	b.collide = true
	b.bbox(wood,Vector3(0,.342,.208),Vector3(.915,.534,.402),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(oak,Vector3(0,.628,.215),Vector3(.955,.039,.444),Basis.IDENTITY,Color.WHITE,.006)
	b.collide = false
	for s in [-1.,1.]:
		b.box(wood,Vector3(s*.391,.042,.205),Vector3(.058,.085,.354))
		var x: float = s*.222
		b.box(shadow,Vector3(x,.34,.417),Vector3(.431,.506,.016))
		for i in 3:
			var y := .174+i*.165
			b.bbox(wood,Vector3(x,y,.433),Vector3(.427,.159,.024),Basis.IDENTITY,Color.WHITE,.005)
			b.bbox(oak,Vector3(x,y,.447),Vector3(.387,.117,.009),Basis.IDENTITY,Color.WHITE,.004)
			b.cylinder(brass,Vector3(x,y,.449),.018,.024,20,Basis(X,PI*.5))
	b.cylinder(black,Vector3(0,.649,.21),.14,.018,48,Basis.from_scale(Vector3(1.,1.,.7)))
	b.bbox(black,Vector3(0,.73,.163),Vector3(.093,.154,.057))
	b.bbox(black,Vector3(0,.938,.204),Vector3(.648,.413,.091),Basis.IDENTITY,Color.WHITE,.012)
	b.bbox(dark,Vector3(0,.945,.248),Vector3(.594,.341,.013),Basis.IDENTITY,Color.WHITE,.004)
	b.box(rim,Vector3(0,.751,.251),Vector3(.591,.007,.004))
	var panel := QuadMesh.new()
	panel.size = Vector2(.582,.327)
	var tv := MeshInstance3D.new()
	tv.mesh = panel
	tv.name = "BedroomTelevision"
	tv.material_override = Mats.shader_mat("res://shaders/telecast.gdshader",{"region":preload("res://assets/earth/markham_8.jpg")})
	tv.transform = b.xf*Transform3D(Basis.IDENTITY,Vector3(0,.945,.256))
	tv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	home.add_child(tv)
	_area("TVBounce",Vector3(.623,F+.95,12.04),-X,Vector2(.58,.33),Color("86b4ec"),.74,2.98)
	b.bbox(black,Vector3(-.365,.659,.278),Vector3(.051,.018,.164),Basis(U,.18),Color.WHITE,.005)
	for i in 5:
		for j in 3:
			b.box(rim,Vector3(-.365,.671,.278)+Basis(U,.18)*Vector3((j-1)*.013,0,(i-2)*.021),Vector3(.007,.005,.009))
	b.xf = Transform3D.IDENTITY
