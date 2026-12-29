extends RefCounted
## Garage-side passage, viewed from the street. The opposite brick return,
## downpipe, splash blocks and spaced paving follow the court photograph.
## The blue item's form, rear extent and neighbouring wing are inferred.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const WEST := -8.66
const AXIS := -7.83
const LEVEL := .092
const Exterior := preload("res://scripts/world/field_house.gd")
var b := MeshBuilder.new()
var rng := RandomNumberGenerator.new()
var zinc := Mats.solid(Color("7f8282"),.51,.54)
var pearl := Mats.solid(Color("d9d9d0"),.44,.21)
var umber := Mats.solid(Color("3d3935"),.78,.14)
var dark := Mats.solid(Color("24272a"),.83)
var rib := Mats.solid(Color("345a83"),.54,.03)
var slab := Mats.pbr("asphalt_04",1.18,Color(1.31,1.27,1.26),{"normal":.52,"rough":.81,"vcol":true})
var soil := Mats.pbr("asphalt_02",.83,Color("b3ab9e"),{"normal":1.12,"rough":.91})
var render := Exterior.surface("rough_concrete",1.35,Color("c0bcb2"))
var clay := Exterior.surface("brick_wall_006",2.34,Color("a4b6c0"))


func build(root:Node3D,kit:HouseKit) -> void:
	rng.seed = 81110
	var lane := Node3D.new()
	lane.name = "WestPassage"
	root.add_child(lane)
	_adjacent(kit)
	_rainwater(kit)
	_path()
	_crate()
	_services()
	b.commit(lane,"SideYard")



func _adjacent(kit:HouseKit) -> void:
	# Fill the old setback with the end bay of the neighbouring house.
	# The masonry itself is the collider. Only the end elevation has windows.
	var corner := Vector3(WEST,0,14.27)
	var center := Vector3(-10.63,0,6.30)
	b.collide = true
	b.box(render,center + Y*.095,Vector3(3.94,.27,15.94))
	b.box(clay,center + Y*3.046,Vector3(3.94,5.632,15.94))
	b.collide = false
	var state := kit.rng.state
	var initial_seed := kit.rng.seed
	kit.rng.seed = 1704
	for front in [true,false]:
		var n := Z if front else -Z
		# Keep rear glazing clear of the existing lot fence.
		var c := center + n*7.97 - X*(0. if front else .58)
		for y: float in [1.83,4.62]:
			var mid := c + y*Y
			kit.window_fake(mid,X if front else -X,n,1.59,1.39,false,Color.TRANSPARENT)
			b.bbox(render,mid-Y*.788+n*.066,Vector3(1.96,.108,.197),Basis.IDENTITY,Color.WHITE,.008)
			b.box(pearl,mid+n*.053,Vector3(.062,1.39,.035))
			b.box(pearl,mid+n*.052,Vector3(1.59,.038,.032))
			for i in 17:
				b.box(clay,mid+Y*.921+n*.009+X*(i-8)*.115,Vector3(.221,.111,.063),Basis(Z,PI/2))
	kit.rng.seed = initial_seed
	kit.rng.state = state
	# A shallow side hip terminates the old street roof.
	var a := Vector3(-8.301,5.916,14.67)
	var d := Vector3(a.x,a.y,-2.07)
	var r := Vector3(-12.58,7.82,11.55)
	var s := Vector3(-12.58,7.82,1.05)
	b.quad(kit.roof,a,r,s,d,Y,Color("877f76"))
	b.tri(kit.roof,a,a-X*4.279,r,Y,Color("877f76"))
	b.tri(kit.roof,d,d-X*4.279,s,Y,Color("877f76"))
	b.quad(clay,a-X*4.279,r,s,d-X*4.279,-X)
	b.beam(zinc,r,s,.105,.08)
	b.beam(zinc,a,r,.096,.063)
	b.beam(zinc,d,s,.096,.063)
	b.box(kit.soffit,center+Y*5.849,Vector3(4.66,.121,16.74))
	b.beam(kit.trim,a-Y*.08,d-Y*.08,.061,.179)
	for e: Vector3 in [a,d]:
		b.beam(kit.trim,e-Y*.08,e-X*4.28-Y*.08,.065,.18)
	b.beam(pearl,a+X*.076-Y*.063,d+X*.076-Y*.063,.132,.113)
	b.beam(zinc,a+X*.126-Y*.015,d+X*.126-Y*.015,.039,.023)
	for i in 23:
		b.box(pearl,a + Vector3(.084,-.069,-.52-i*.722),Vector3(.147,.137,.034))
	# Front brick soldier band and pale drip sill over the end pier.
	b.bbox(render,corner+Vector3(-.242,2.245,.035),Vector3(.512,.073,.123),Basis.IDENTITY,Color.WHITE,.006)
	# Open gate on the far side of the path. Preserve a clear view into the yard.
	var timber := Mats.pbr("weathered_plank_siding",1.37,Color("827260"),{"vcol":true})
	b.collide = true
	b.box(timber,Vector3(-8.53,.925,3.54),Vector3(.131,1.85,.131))
	b.uv_rot = true
	for i in 9:
		b.bbox(timber,Vector3(-8.44,.925,3.68+i*.127),Vector3(.038,1.61,.121),Basis.IDENTITY,Color.WHITE.darkened(rng.randf_range(.0,.17)),.005)
	b.collide = false
	b.uv_rot = false
	for y:float in [.32,1.51]:
		b.box(timber,Vector3(-8.49,y,4.20),Vector3(.064,.137,1.15))
		b.box(umber,Vector3(-8.439,y,3.57),Vector3(.053,.078,.053))
		b.box(umber,Vector3(-8.416,y,3.723),Vector3(.011,.061,.362))
		b.cylinder(zinc,Vector3(-8.409,y-.061,3.57),.018,.122,10)
		for k in 3:
			b.cylinder(zinc,Vector3(-8.411,y,3.637+.112*k),.009,.008,8,Basis(Z,-PI*.5))


func _rainwater(kit:HouseKit) -> void:
	# Pressed aluminium elbow, sleeve joints, retaining straps and open outlet.
	var a := Vector3(WEST+.075,.251,14.028)
	var q := a + Y*5.158
	b.bbox(pearl,(a+q)*.5,Vector3(.081,5.165,.105),Basis.IDENTITY,Color.WHITE,.012)
	b.beam(pearl,q,q+Vector3(.356,.314,0),.104,.082)
	b.beam(pearl,q+Vector3(.356,.31,0),q+Vector3(.356,.478,0),.104,.082)
	for side: float in [-1.,1.]:
		b.bbox(pearl,a+Vector3(side*.019,2.58,.053),Vector3(.008,5.15,.004),Basis.IDENTITY,Color.WHITE,.002)
		b.box(pearl,a+Vector3(.041,2.58,side*.02),Vector3(.004,5.15,.008))
	for h: float in [.268,.61,2.179,3.944,5.26]:
		var band := Vector3(a.x,h,a.z)
		b.bbox(pearl,band,Vector3(.093,.029,.117),Basis.IDENTITY,Color.WHITE,.004)
		b.box(pearl,band-X*.057,Vector3(.041,.029,.189))
		b.cylinder(zinc,band+Z*.058,.005,.004,8,Basis(X,PI/2))
	var outlet := a+Vector3(.013,-.144,.122)
	b.beam(pearl,a+Y*.021,outlet,.087,.086)
	b.beam(pearl,outlet-Z*.012,outlet+Z*.104,.085,.083)
	b.box(dark,outlet+Z*.105,Vector3(.075,.074,.002))
	# Shallow cast concrete channels slope toward the grass. The garage
	# outlets and their existing pads remain clear of the walking surface.
	for coord in [Vector3(-8.536,.048,14.515),Vector3(-7.154,.062,13.999),Vector3(-7.154,.062,-1.997)]:
		var axis := Basis(Y,.061 if coord.x < -8. else -.12)*Basis(X,.085*signf(coord.z))
		# Keep the runoff slope but bed the uphill end into the soil too.
		b.bbox(slab,coord-axis.y*.031,Vector3(.285,.121,.652),axis,Color("bbb9b2"),.011)
		for s:float in [-1.,1.]:
			b.bbox(render,coord+axis*Vector3(.126*s,.044,0),Vector3(.033,.056,.63),axis,Color.WHITE,.009)
	# Masonry accents abutting the existing garage casing.
	b.bbox(kit.foundation,Vector3(-6.833,2.246,14.026),Vector3(.36,.063,.109),Basis.IDENTITY,Color.WHITE,.005)
	for i in 4:
		b.box(kit.brick,Vector3(-6.951+i*.083,1.993,14.007),Vector3(.219,.079,.04),Basis(Z,PI*.5))


func _path() -> void:
	# Use a single walking plane and tapered transitions at either end.
	# The paving is independent of the contact surface, so seams and
	# gravel never snag the character capsule.
	b.collide = true
	for run in [[-2.32,-1.57,-.006,.025],[-1.57,-1.11,.025,LEVEL],
			[-1.11,13.12,LEVEL,LEVEL],[13.12,13.57,LEVEL,.025],[13.57,14.48,.025,-.006]]:
		var a := Vector3(WEST,run[2],run[0])
		var c := Vector3(WEST,run[3],run[1])
		var offset := X*1.66
		b.quad(soil,a,c,c+offset,a+offset,Y)
	b.collide = false
	for i in 18:
		var z := 12.73 - i*.786
		var center := Vector3(AXIS+rng.randf_range(-.023,.023),LEVEL-.022,z)
		var axis := Basis(Y,rng.randf_range(-.024,.024))*Basis(X,rng.randf_range(-.008,.008))
		var tint := Color.WHITE.darkened(rng.randf_range(.012,.152))
		b.bbox(slab,center,Vector3(.79,.067,.626),axis,tint,.009)
	# Coursed edging catches the fine aggregate where the wall meets the path.
	for side:float in [-1.,1.]:
		for j in 14:
			var c := Vector3(AXIS+.787*side,LEVEL-.003,12.545-j*1.01)
			b.bbox(render,c,Vector3(.081,.056,.994),Basis.IDENTITY,Color.WHITE,.006)
	# The two splash pads project into the gravel at the ends. Offset
	# these smaller return slabs to the opposite side of the channel.
	for sign_z:float in [-1.,1.]:
		var c := Vector3(-8.098,.037,13.50 if sign_z > 0. else -1.49)
		b.bbox(slab,c,Vector3(.647,.063,.578),Basis(X,.1*sign_z),Color("c1c3b7"),.011)


func _crate() -> void:
	# The blue item at the edge of the photo reads as an open mesh bin.
	# Rounded rails and a real through-grid retain the silhouette at night.
	# Rest the two bottom edges on the paving and the taller curb.
	var foot := Vector3(.365,.019,.475)
	var paving := LEVEL-.022+.067*.5
	var curb := LEVEL-.003+.056*.5
	var tilt := asin((curb-paving)/foot.x)
	var pos := Vector3(-7.28,(paving+curb)*.5+(.147+foot.y*.5)*cos(tilt),10.49)
	b.xf = Transform3D(Basis(Y,.23)*Basis(Z,tilt),pos)
	b.collide = true
	b.bbox(rib,-Y*.147,foot,Basis.IDENTITY,Color.WHITE,.005)
	b.collide = false
	for i in 4:
		var horizontal := i%2 == 0
		var rot := Basis(Y,i*PI*.5)
		var span := .365 if horizontal else .475
		var edge := Z*(.231 if horizontal else .176)
		for y:float in [-.135,-.081,-.020,.042,.102,.141]:
			b.box(rib,rot*(edge+Y*y),Vector3(span,.009,.013),rot)
		for j in 15:
			var p := edge + X*(span*(j-7)/15.)
			var h := .175 if horizontal and absi(j-7)<3 else .274
			b.box(rib,rot*(p+Y*(h*.5-.134)),Vector3(.009,h,.012),rot)
		for side: float in [-1.,1.]:
			b.bbox(rib,rot*(edge+X*(span*.5-.009)*side),Vector3(.018,.31,.018),rot,Color.WHITE,.003)
		b.collide = true
		b.box(rib,rot*(edge+Y*.157),Vector3(span+.024,.026,.032),rot)
		b.collide = false
	b.xf = Transform3D.IDENTITY


func _services() -> void:
	# A period utility meter in shadow on the opposite wall.
	var base := Vector3(WEST+.137,LEVEL,7.79)
	var bare := Mats.solid(Color("7b7973"),.65,.22)
	var blue := Mats.solid(Color("244056"),.48,.32)
	var face := Basis(Z,-PI/2)
	for s:float in [-1.,1.]:
		var p := base+Z*(s*.191)
		b.cylinder(bare,p,.019,.734,12)
		for h:float in [.178,.647,.704]:
			b.cylinder(zinc,p+Y*h,.026,.033,10)
		b.cylinder(bare,p+Y*.729,.019,.197,12,Basis(X,-s*PI*.5))
		b.cylinder(umber,p+Y*.729-Z*(s*.061),.031,.035,8,Basis(X,-s*PI*.5))
	b.collide = true
	b.bbox(bare,base+Y*.543,Vector3(.173,.257,.224),Basis.IDENTITY,Color.WHITE,.036)
	b.collide = false
	b.bbox(bare,base+Y*.491,Vector3(.182,.024,.239),Basis.IDENTITY,Color.WHITE,.011)
	b.cylinder(bare,base+Y*.67,.047,.063,12)
	b.bbox(blue,base+Vector3(.088,.576,.003),Vector3(.056,.084,.17),Basis.IDENTITY,Color.WHITE,.011)
	b.box(dark,base+Vector3(.117,.58,0),Vector3(.004,.043,.142))
	for j in 4:
		b.cylinder(pearl,base+Vector3(.118,.58,.031*(j-1.5)),.011,.002,10,face)
	for h: float in [.281,.59]:
		b.box(zinc,base+Y*h-X*.078,Vector3(.125,.035,.447))
	# Masonry vent in the garage wall, slats face down into the passage.
	var vent := Vector3(-7.02,1.03,8.688)
	b.bbox(pearl,vent,Vector3(.051,.219,.236),Basis.IDENTITY,Color.WHITE,.009)
	b.box(dark,vent-X*.026,Vector3(.009,.178,.205))
	for i in 4:
		b.box(pearl,vent+Vector3(-.039,.069-.045*i,0),Vector3(.008,.057,.208),Basis(Z,-.44))


# Build instance buffers in the live renderer. The headless baker drops
# MultiMesh transforms when saving the static building resource.
func scatter_gravel(lane:Node3D) -> void:
	rng.seed=813049
	# Scatter several sizes of crushed stone into the joints. The low-poly
	# chips share geometry and one draw submission, with no per-stone physics.
	var flint := Mats.solid(Color.WHITE,.86,0.,{"vcol":true})
	var stone := MeshBuilder.new()
	stone.collide = false
	var tip := Vector3(.07,.82,-.15)
	for i in 6:
		var a := i*TAU/6.
		var c := (i+1)*TAU/6.
		var p := Vector3(cos(a),0,sin(a))
		var q := Vector3(cos(c),0,sin(c))
		var u := p*.59+tip*.78
		var v := q*.59+tip*.78
		stone.quad(flint,p,q,v,u,p+q)
		stone.tri(flint,u,v,tip,Y)
	var poses:Array[Transform3D] = []
	for i in 8450:
		var z := rng.randf_range(-1.07,13.04)
		var x := rng.randf_range(-.751,.751)
		if absf(x) < .386 and absf(wrapf(z-12.73,-.393,.393))<.322: continue
		var run := rng.randf_range(.005,.023)
		var size := Vector3(run,rng.randf_range(.005,.019),run*rng.randf_range(.49,1.21))
		var rot := Basis(Y,rng.randf()*TAU)*Basis(X,rng.randf_range(-.34,.34))
		poses.append(Transform3D(rot.scaled_local(size),Vector3(AXIS+x,LEVEL-.0005,z)))
	var gravel := MultiMesh.new()
	gravel.transform_format = MultiMesh.TRANSFORM_3D
	gravel.use_colors = true
	gravel.mesh = stone.to_mesh()
	gravel.instance_count = poses.size()
	for i in poses.size():
		gravel.set_instance_transform(i,poses[i])
		var shade := Color("d3c7b5").lerp(Color("979fa7"),rng.randf())
		gravel.set_instance_color(i,shade.darkened(rng.randf_range(.16,.56)))
	_scatter(lane,gravel,"Drainage",16.)


func _scatter(lane:Node3D,batch:MultiMesh,title:String,distance:float) -> void:
	var group := MultiMeshInstance3D.new()
	group.name = title
	group.multimesh = batch
	group.visibility_range_end = distance
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	lane.add_child(group)
