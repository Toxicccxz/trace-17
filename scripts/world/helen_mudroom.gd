extends RefCounted
## The court exhibit published by Ming Pao shows a short flight, tile grid,
## handrail, mat and three visible leaves. The turn off the hall, which
## door leads into the garage and the alcove depths are design choices.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const F := .072
const FLOOR := .083
const HEAD := 2.594
const TOP := 9.53
const END := 10.28
const BAY := 12.085
const WIDTH := 1.20
const OAK := Color("b2633d")

var b := MeshBuilder.new()
var k: HouseKit
var wall := Mats.pbr("beige_wall_001",2.11,Color("ecd393"),{"normal":.52,"rough":.88})
var white := Mats.solid(Color("e9e5dd"),.52)
var dark := Mats.solid(Color("302c2b"),.67)
var riser := Mats.pbr("wood_table_001",1.17,Color("ac6e44"),{"normal":.36,"rough":.67})
var oak := Mats.pbr("romantic_veneer",1.03,OAK,{"normal":.72,"rough":.465,"vcol":true})
var tile := Mats.pbr("beige_wall_001",1.31,Color("e3c9a0"),{"normal":.16,"rough":.56,"vcol":true})
var grout := Mats.solid(Color("5a4938"),.86)
var nickel := Mats.solid(Color("aeaaa2"),.34,.64)


func build(root:Node3D, kit:HouseKit) -> void:
	k = kit
	var main := kit.b
	kit.b = b
	_shell()
	_paving()
	_stairs(root)
	_joinery()
	_switches()
	_lights(root)
	var probe:=ReflectionProbe.new()
	probe.position=Vector3(-.48,1.47,10.511)
	probe.size=Vector3(2.247,2.78,4.268)
	probe.max_distance=5.1
	probe.box_projection=true
	probe.enable_shadows=true
	probe.intensity=.81
	root.add_child(probe)
	b.commit(root,"TiledVestibule")
	kit.b = main


func _shell() -> void:
	# The existing east partition and hall door bound the upper landing.
	b.box(wall,Vector3(-.502,.285,8.765),Vector3(2.184,.430,1.53))
	b.box(wall,Vector3(-1.624,1.54,10.0725),Vector3(.116,2.94,4.145))
	b.box(wall,Vector3(-.492,1.744,8.01),Vector3(2.166,2.512,.021))
	b.box(wall,Vector3(-.485,HEAD+.029,10.04),Vector3(2.137,.058,4.08))
	# Return on the left side of the stairs and a shallow jog at the
	# bottom. Keep both the latch side of the hall door and its swing clear.
	b.box(wall,Vector3(.37,1.36,10.294),Vector3(.44,2.58,1.628))
	b.box(wall,Vector3(.568,1.36,11.579),Vector3(.044,2.58,.942))
	b.box(wall,Vector3(-1.507,1.36,11.166),Vector3(.13,2.58,1.748))
	# Door to the vehicle bays. Light-coloured square jambs extend through
	# the thickness of the partition. Only the moving door spans the hole.
	k.wall(Vector2(-1.566,BAY),Vector2(.59,BAY),F,3.,.118,
			[{"s0":.032,"s1":.954,"y0":F,"y1":2.132}],
			[white,Color.WHITE,false],[wall,Color.WHITE,false],k.enamel)
	b.collide = false
	for side:float in [-1.,1.]:
		k.inner_casing(Vector3(-1.073,1.102,BAY),X,Z*side,.922,2.06,.118)
	b.bbox(nickel,Vector3(-1.073,F+.004,BAY),Vector3(.924,.014,.134),Basis.IDENTITY,Color.WHITE,.003)
	for i in 5:
		b.box(dark,Vector3(-1.073,F+.0115,BAY-.036+i*.018),Vector3(.91,.001,.003))
	# Built-in door stops, a continuous baseboard and shoe moulding.
	for sign_x:float in [-1.,1.]:
		b.box(white,Vector3(-1.073+sign_x*.457,1.105,BAY+.039),Vector3(.011,2.061,.022))
	k._moulding(Vector3(.15,FLOOR,END),Z*.828,U,-X,HouseKit.BASE)
	k._moulding(Vector3(.15,FLOOR,11.108),X*.396,U,Z,HouseKit.BASE)
	k._moulding(Vector3(.546,FLOOR,11.108),Z*.918,U,-X,HouseKit.BASE)
	k._moulding(Vector3(-1.442,FLOOR,11.276),Z*.70,U,X,HouseKit.BASE)
	k._moulding(Vector3(-1.566,.51,8.023),Z*1.501,U,X,HouseKit.BASE)
	k._moulding(Vector3(-1.566,.51,8.023),X*2.156,U,Z,HouseKit.BASE)
	k._moulding(Vector3(.581,.51,8.02),Z*.338,U,-X,HouseKit.BASE)
	k._moulding(Vector3(-1.55,HEAD,8.028),Z*4.,-U,X,HouseKit.COVE)
	k._moulding(Vector3(-1.55,HEAD,12.022),X*2.1,-U,-Z,HouseKit.COVE)


func _paving() -> void:
	# Cut perimeter pieces retain the same joint spacing around both jogs.
	_tile_grid(-1.566,.59,8.02,TOP,.50)
	_tile_grid(-1.442,.15,END,12.025,F)
	_tile_grid(.15,.546,11.108,12.025,F)
	var mat := Mats.pbr("dirty_carpet",.32,Color("364577"),{"rough":1.22,"normal":.68})
	var border := Mats.solid(Color("1b2540"),.81)
	var at := Vector3(-.02,FLOOR,11.735)
	b.bbox(border,at+U*.003,Vector3(1.04,.006,.556),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(mat,at+U*.008,Vector3(1.019,.006,.535),Basis.IDENTITY,Color.WHITE,.003)
	for i in 64:
		b.box(border,at+Vector3(-.504+.016*i,.011,0),Vector3(.0015,.0008,.526))


func _tile_grid(l:float,r:float,start:float,end:float,y:float) -> void:
	b.box(grout,Vector3((l+r)*.5,y+.0035,(start+end)*.5),Vector3(r-l,.007,end-start))
	for i in 8:
		var x := -1.566+i*.308
		var a := maxf(l,x)
		var c := minf(r,x+.308)
		if c-a < .008: continue
		for j in 16:
			var z := END+(j-8)*.308
			var d := maxf(start,z)
			var e := minf(end,z+.308)
			if e-d < .008: continue
			var shade := .962+.035*sin(float(i*7+j*41))
			b.bbox(tile,Vector3((a+c)*.5,y+.007,(d+e)*.5),Vector3(c-a-.006,.008,e-d-.006),
					Basis.IDENTITY,Color(shade,shade,shade),.0016)


func _stairs(root:Node3D) -> void:
	var dz := (END-TOP)/3.
	var dy := (.50-FLOOR)/3.
	# Continuous walk surface separate from the nosings and the balusters.
	var ramp := StaticBody3D.new()
	ramp.name = "MudroomSteps"
	var slope := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var basis := Basis(X,atan2(.50-F,END-TOP))
	shape.size = Vector3(WIDTH,.052,Vector2(.50-F,END-TOP).length()+.01)
	slope.shape = shape
	slope.transform = Transform3D(basis,Vector3(-.45,(F+.5)*.5,(TOP+END)*.5)-basis.y*.026)
	ramp.add_child(slope)
	var guard := CollisionShape3D.new()
	var guard_box := BoxShape3D.new()
	guard_box.size = Vector3(.078,1.08,.772)
	guard.shape = guard_box
	guard.position = Vector3(-1.053,.737,9.903)
	ramp.add_child(guard)
	root.add_child(ramp)
	b.collide = true
	b.box(wall,Vector3(-1.286,.268,9.905),Vector3(.549,.464,.75))
	b.box(oak,Vector3(-1.298,.498,9.91),Vector3(.53,.022,.757))
	b.collide = false
	for i in 3:
		var z := TOP+(i+.5)*dz
		var top := .5-dy*i
		var tint := 1.-.035*i
		b.bbox(oak,Vector3(-.45,top-.018,z),Vector3(WIDTH,.036,dz+.029),Basis.IDENTITY,Color(tint,tint,tint),.005)
		b.box(riser,Vector3(-.45,top-.083,z+dz*.5-.004),Vector3(WIDTH,.126,.025))
		b.bbox(oak,Vector3(-.45,top-.022,z+dz*.5+.012),Vector3(WIDTH,.027,.022),Basis.IDENTITY,Color.WHITE,.005)
	var angle := atan2(3.*dy,3.*dz)
	var length := Vector2(3.*dy,3.*dz).length()
	var rail := Basis(X,angle)
	b.bbox(white,Vector3(.134,.40,9.895),Vector3(.032,.137,length+.026),rail,Color.WHITE,.006)
	# The turned post stands at the low end. The photo shows varnished
	# balusters under a profiled handrail and a round finial.
	var foot := Vector3(-1.05,FLOOR,10.292)
	b.collide = true
	b.bbox(oak,foot+U*.139,Vector3(.124,.278,.124),Basis.IDENTITY,Color.WHITE,.006)
	b.collide = false
	var sections := [[.26,.068],[.29,.068],[.307,.062],[.316,.048],[.362,.048],
			[.381,.054],[.399,.054],[.409,.045],[.665,.040],[.677,.048],[.694,.048],
			[.713,.042],[.742,.046],[.765,.06],[.779,.06],[.793,.052]]
	_turn(b,oak,foot,Basis.IDENTITY,sections,22)
	b.bbox(oak,foot+U*.889,Vector3(.112,.217,.112),Basis.IDENTITY,Color.WHITE,.009)
	b.bbox(oak,foot+U*1.008,Vector3(.131,.035,.131),Basis.IDENTITY,Color.WHITE,.008)
	_turn(b,oak,foot,Basis.IDENTITY,[[1.022,.042],[1.037,.04],[1.05,.053],[1.065,.061],
		[1.085,.064],[1.108,.06],[1.123,.052],[1.135,.04],[1.144,.021],[1.148,.002]],32)
	for i in 6:
		var t := (i+.49)/6.
		var point := Vector3(-1.05,.496-t*dy*3.,TOP+t*dz*3.)
		b.bbox(oak,point+U*.116,Vector3(.038,.249,.038),Basis.IDENTITY,Color.WHITE,.0015)
		_turn(b,oak,point,Basis.IDENTITY,[[.217,.019],[.247,.024],[.259,.023],[.274,.018],
				[.372,.015],[.385,.021],[.397,.021],[.412,.017],[.67,.012],[.694,.02],
				[.712,.02],[.727,.017],[.847,.017]],14)
		b.box(oak,point+U*.823,Vector3(.036,.147,.036))
	for spec in [[.861,.068,.024],[.887,.085,.04],[.913,.075,.028]]:
		b.bbox(oak,Vector3(-1.05,.292+float(spec[0]),9.903),Vector3(spec[1],spec[2],length+.014),rail,Color.WHITE,.008)


static func _turn(m:MeshBuilder,mat:Material,p:Vector3,axis:Basis,profile:Array,edges:int) -> void:
	for i in range(1,profile.size()):
		var a: Array = profile[i-1]
		var z: Array = profile[i]
		m.cylinder(mat,p+axis.y*float(a[0]),a[1],float(z[0])-float(a[0]),edges,axis,Color.WHITE,
				i==1 or i==profile.size()-1,true,z[1])


func _joinery() -> void:
	# The left leaf is ajar. A dark return and hanging fabric are visible
	# between its leading edge and the closed door with two brass fittings.
	var linen := Mats.pbr("cotton_jersey",.34,Color("2c2c40"),{"rough":1.17})
	b.box(dark,Vector3(-.037,1.099,12.021),Vector3(.935,2.053,.008))
	k.inner_casing(Vector3(-.037,1.099,12.024),X,-Z,.935,2.054,.008)
	for i in 11:
		var x := -.443+.017*i
		var fold := sin(i*1.42)
		var base := Vector3(x,.419+.045*fold,11.985+fold*.017)
		b.cylinder(linen,base,.023,1.41,9,Basis.IDENTITY,Color.WHITE,true,true,.013)
	b.xf = Transform3D(Basis(U,PI-.494),Vector3(.409,FLOOR,11.966))
	b.collide = true
	_panel_door(b,.885,false)
	b.xf = Transform3D.IDENTITY
	var closet := Vector3(-1.432,FLOOR+1.03,10.894)
	b.box(dark,closet,Vector3(.013,2.06,.813))
	k.inner_casing(closet,Z,X,.805,2.06,.011)
	b.xf = Transform3D(Basis(U,-.5*PI),Vector3(-1.398,FLOOR,10.498))
	_panel_door(b,.79,false)
	b.xf = Transform3D.IDENTITY


## Share the moulded profile, rosettes and round knobs with the swinging
## garage door. Keep its original animation, sound and collision shape.
static func dress(door:Door) -> void:
	var m := MeshBuilder.new()
	m.collide = false
	_panel_door(m,door.width,true)
	var panel := door._body.get_node("Panel") as MeshInstance3D
	panel.mesh = m.to_mesh()


static func _panel_door(m:MeshBuilder,w:float,deadbolt:bool) -> void:
	var paint := Mats.exterior("PaintedWood007A",1.18,{"paint":Color("e6e5df"),"contrast":.37,"grime":.12,"rough":.68,"normal":.24})
	var brass := Mats.solid(Color("d9a95e"),.196,.70,{"clearcoat":.41})
	var trim := Mats.solid(Color("714923"),.318,.73)
	var shadow := Mats.solid(Color("21190f"),.68)
	m.bbox(paint,Vector3(w*.5,1.031,0),Vector3(w,2.055,.044),Basis.IDENTITY,Color.WHITE,.002)
	m.collide = false
	for side:float in [-1.,1.]:
		var normal := Z*side
		var axis := Basis(X,side*PI*.5)
		for x:float in [w*.265,w*.735]:
			for span:Vector2 in [Vector2(.166,.85),Vector2(1.008,1.638),Vector2(1.723,1.953)]:
				_field(m,paint,x,w*.345,span,normal)
		var knob := Vector3(w-.072,.953,0)+normal*.022
		_turn(m,brass,knob,axis,[[0.,.035],[.003,.035],[.006,.031],[.009,.03],
				[.014,.021],[.017,.013],[.033,.012],[.039,.018],[.045,.025],
				[.053,.028],[.061,.029],[.071,.027],[.078,.022],[.083,.016],[.087,.006],[.088,.001]],24)
		for h:float in [-.025,.025]:
			m.cylinder(trim,knob+X*h+normal*.009,.003,.001,10,axis)
		if deadbolt:
			var bolt := knob+U*.179
			_turn(m,brass,bolt,axis,[[0.,.035],[.005,.036],[.012,.031],[.018,.023],[.02,.018]],24)
			m.cylinder(trim,bolt+normal*.02,.015,.003,22,axis)
			if side < 0:
				m.bbox(brass,bolt+normal*.03,Vector3(.011,.039,.017),Basis(Z,.128),Color.WHITE,.004)
			else:
				m.box(shadow,bolt+normal*.023,Vector3(.003,.016,.001))
	for y:float in [.20,1.018,1.802]:
		m.cylinder(brass,Vector3(0,y,.022),.007,.101,14)


static func _field(m:MeshBuilder,paint:Material,x:float,width:float,span:Vector2,n:Vector3) -> void:
	# Mitered relief profile with an inset fillet and a broad sloping bevel.
	var previous: Array[Vector3] = []
	for profile:Vector2 in [Vector2(0,.021),Vector2(.003,.024),Vector2(.008,.026),
			Vector2(.013,.026),Vector2(.018,.023),Vector2(.021,.023),Vector2(.035,.032),Vector2(.038,.033)]:
		var w := width*.5-profile.x
		var y0 := span.x+profile.x
		var y1 := span.y-profile.x
		var z := profile.y*n.z
		var next: Array[Vector3] = [Vector3(x-w,y0,z),Vector3(x+w,y0,z),Vector3(x+w,y1,z),Vector3(x-w,y1,z)]
		if not previous.is_empty():
			for i in 4:
				var j := (i+1)%4
				m.quad(paint,previous[i],previous[j],next[j],next[i],n)
		previous = next
	m.quad(paint,previous[0],previous[1],previous[2],previous[3],n)


func _switches() -> void:
	var ivory := Mats.solid(Color("efe5cd"),.48)
	var screen := Mats.solid(Color("71817c"),.27,.09)
	var center := Vector3(.15,FLOOR+1.514,10.34)
	b.bbox(dark,center-X*.011,Vector3(.023,.117,.088),Basis.IDENTITY,Color.WHITE,.007)
	b.bbox(ivory,center-X*.025,Vector3(.028,.111,.084),Basis.IDENTITY,Color.WHITE,.009)
	b.bbox(screen,center+Vector3(-.04,.019,0),Vector3(.002,.036,.064),Basis.IDENTITY,Color.WHITE,.001)
	for i in 3:
		b.bbox(white,center+Vector3(-.041,-.025,(i-1)*.021),Vector3(.008,.016,.017),Basis.IDENTITY,Color.WHITE,.002)
	var plate := Vector3(.145,FLOOR+1.104,10.43)
	b.bbox(ivory,plate,Vector3(.011,.119,.076),Basis.IDENTITY,Color.WHITE,.004)
	b.bbox(dark,plate-X*.006,Vector3(.003,.035,.017),Basis.IDENTITY,Color.WHITE,.001)
	b.bbox(white,plate-X*.013,Vector3(.019,.012,.013),Basis(Z,-.38),Color.WHITE,.002)
	for h:float in [-.041,.041]:
		b.cylinder(nickel,plate+U*h-X*.007,.003,.002,10,Basis(Z,-PI*.5))


func _lights(root:Node3D) -> void:
	# Two pools of light: warmer stair-top glow and a cooler return at
	# the far door. The photograph gives no measured lamp temperatures.
	var opal := Mats.solid(Color("fcf5df"),.34,0.,{"emit":Color("fff2d8"),"energy":2.73})
	for i in 2:
		var at := Vector3(-.476,HEAD,9.02 if i==0 else 11.28)
		b.cylinder(nickel,at-U*.029,.163,.029,36)
		_turn(b,opal,at,Basis.IDENTITY,[[-.083,.013],[-.08,.061],[-.07,.103],[-.056,.13],[-.029,.149]],36)
		var lamp := OmniLight3D.new()
		lamp.position = at-U*.221
		lamp.omni_range = 3.68
		lamp.omni_attenuation = 1.22
		lamp.light_size = .145
		lamp.light_energy = .87 if i==0 else .588
		lamp.light_color = Color("ffe8c6") if i==0 else Color("b8d5ff")
		lamp.light_specular = .39
		lamp.shadow_enabled = true
		lamp.shadow_bias = .042
		lamp.shadow_normal_bias = .52
		lamp.light_volumetric_fog_energy = .018
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 7.
		lamp.distance_fade_shadow = 6.5
		lamp.distance_fade_length = 2.7
		root.add_child(lamp)
