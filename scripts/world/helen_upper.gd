extends RefCounted
## Fictional upper storey. The hall connects all three bedrooms and the bath
## to a single open landing. World-space dimensions stay in metres.
const F := 3.20
const TOP := 5.80
const T := .12
const CLEAR := .98
const REAR := 4.12
const FRONT := 8.14
const BATH := -2.35
const Bed := preload("res://scripts/world/bedroom.gd")
const Art := preload("res://scripts/world/reading_room.gd")
const Bathroom := preload("res://assets/trace_interiors/private_rooms.glb")
const FOLIAGE := 16
const DRAPERY := 4

var home: Node3D
var kit: HouseKit
var b := MeshBuilder.new()
var art := Art.new()
var walnut := Mats.pbr("romantic_veneer",1.16,Color(.80,.61,.46),{"rough":.74,"normal":.39})
var ash := Mats.pbr("wood_table_001",1.51,Color(.93,1.04,1.15),{"rough":.78,"normal":.52})
var brass := Mats.solid(Color("a27b50"),.38,.73)
var ivory := Mats.solid(Color("e1dccf"),.48)
var ceramic := Mats.solid(Color("dfdfd8"),.2,0.,{"clearcoat":.64})
var steel := Mats.solid(Color("c7c5bb"),.21,.9)
var lit := Mats.solid(Color("fdf5df"),.47,0.,{"emit":Color("ffdaaa"),"energy":1.82})
var hairline := Mats.solid(Color("42362b"),.74)


func build(root: Node3D, kit_: HouseKit) -> void:
	home = Node3D.new()
	home.name = "UpperFloor"
	root.add_child(home)
	kit = kit_
	b.collide = false
	art.rng.seed = 238
	art.b.collide = false
	art.b.bevel = .00085
	_structure()
	_rails()
	_rooms()
	_curtains()
	_bath()
	_lights()
	b.commit(home, "UpperJoinery")
	art.b.commit(home, "PrintsAndBooks")


# Collision for fixtures is independent of handles, cap mouldings and fabric.
func _solid(center: Vector3, dims: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = dims
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.transform = b.xf * Transform3D(Basis.IDENTITY,center)
	home.add_child(body)


func _structure() -> void:
	var floorboards := Mats.pbr("wood_floor",1.75,Color(.84,.78,.74),{"rough":.86})
	var carpet := Mats.pbr("dirty_carpet",.63,Color(1.33,1.37,1.44),{"normal":.51})
	var tiles := Mats.pbr("marble_tiles_02",1.92,Color(.98,.97,.98),{"rough":.69})
	var ceiling := Mats.pbr("ceiling_interior",1.55,Color(1.59,1.57,1.52),{"normal":.45})
	# Finish flush to the landing, leaving the full clear flight above the stairs.
	for r: Rect2 in [Rect2(-6.8,-1.8,13.6,10.55),Rect2(-6.8,8.75,10.35,3.73),
			Rect2(5.05,8.75,1.75,3.73),Rect2(-6.8,12.48,13.6,1.32)]:
		var c := r.get_center()
		b.box({"py":floorboards,"*":kit.enamel},Vector3(c.x,F-.05,c.y),Vector3(r.size.x,.10,r.size.y))
		_solid(Vector3(c.x,F-.05,c.y),Vector3(r.size.x,.1,r.size.y))
	b.box(ceiling,Vector3(0,TOP+.045,6),Vector3(13.68,.09,15.69))
	b.box(tiles,Vector3(-4.605,F+.001,6.13),Vector3(4.39,.002,3.9))
	b.box(carpet,Vector3(3.94,F+.001,1.13),Vector3(5.72,.002,5.86))
	b.box(carpet,Vector3(-2.92,F+.001,11),Vector3(7.76,.002,5.60))
	var clay := Mats.pbr("beige_wall_001",2.63,Color(1.23,1.28,1.31),{"normal":.48})
	var mist := Mats.pbr("beige_wall_001",2.81,Color(1.08,1.29,1.43),{"normal":.44})
	var sage := Mats.pbr("beige_wall_001",2.7,Color(1.07,1.23,1.20),{"normal":.52})
	var old := kit.b
	kit.b = b
	_wall(Vector2(-6.8,REAR),Vector2(6.8,REAR),[-.22,2.28],clay,sage,-1.)
	_wall(Vector2(1.02,-1.80),Vector2(1.02,REAR-.06),[],sage,mist)
	_wall(Vector2(-6.8,FRONT),Vector2(1.08,FRONT),[-.22],mist,clay)
	_wall(Vector2(1.02,FRONT+.06),Vector2(1.02,13.80),[],mist,clay)
	_wall(Vector2(BATH,REAR+.06),Vector2(BATH,FRONT-.06),[6.12],mist,clay)
	kit.b = old


func _wall(a: Vector2, end: Vector2, doors: Array, positive: Material, negative: Material, swing := 1.) -> void:
	var along := (end-a).normalized()
	var axis := Vector3(along.x,0,along.y)
	var face := Vector3(-along.y,0,along.x)
	var at := Vector3(a.x,F,a.y)
	var length := a.distance_to(end)
	var cuts := []
	for c: float in doors:
		var mid := c - a.dot(along)
		cuts.append({"s0":mid-CLEAR*.5,"s1":mid+CLEAR*.5,"y0":F,"y1":F+2.10})
	b.collide = true
	kit.wall(a,end,F,TOP,T,cuts,[positive,Color.WHITE,false],[negative,Color.WHITE,false],kit.enamel)
	b.collide = false
	for side: float in [-1.,1.]:
		var n := face*side
		var begin := at+n*.06
		kit._moulding(begin+Vector3.UP*(TOP-F),axis*length,Vector3.DOWN,n,HouseKit.COVE)
		var start := 0.
		for cut: Dictionary in cuts:
			kit._moulding(begin+axis*start,axis*(cut.s0-.075-start),Vector3.UP,n,HouseKit.BASE)
			kit.inner_casing(at+axis*(cut.s0+CLEAR*.5)+Vector3.UP*1.05,axis,n,CLEAR,2.10,T)
			start = cut.s1+.075
		kit._moulding(begin+axis*start,axis*(length-start),Vector3.UP,n,HouseKit.BASE)
	for cut: Dictionary in cuts:
		var hinge: Vector3 = at + axis*(cut.s0+.031) + face*swing*.066
		var leaf := face*swing
		b.xf = Transform3D(Basis(leaf,Vector3.UP,leaf.cross(Vector3.UP)),hinge)
		_panel_door()
		b.xf = Transform3D.IDENTITY


func _panel_door() -> void:
	var c := Vector3(.478,1.052,0)
	b.bbox(kit.enamel,c,Vector3(.956,2.074,.042),Basis.IDENTITY,Color.WHITE,.003)
	_solid(c,Vector3(.956,2.074,.042))
	for d: float in [-1.,1.]:
		for x: float in [.246,.71]:
			for row: Vector2 in [Vector2(.47,.59),Vector2(1.22,.60),Vector2(1.78,.30)]:
				b.bbox(kit.enamel,Vector3(x,row.x,d*.025),Vector3(.33,row.y,.012),Basis.IDENTITY,Color.WHITE,.005)
				b.bbox(kit.enamel,Vector3(x,row.x,d*.031),Vector3(.29,row.y-.04,.009),Basis.IDENTITY,Color.WHITE,.004)
		var knob := Vector3(.874,.98,.021*d)
		var turn := Basis(Vector3.RIGHT,d*PI*.5)
		b.cylinder(brass,knob,.033,.011,24,turn)
		b.cylinder(brass,knob+turn.y*.009,.011,.051,16,turn)
		b.bbox(brass,knob+Vector3(-.037,.0,.061*d),Vector3(.118,.023,.024),Basis.IDENTITY,Color.WHITE,.008)
	for elev: float in [.21,1.03,1.90]:
		b.cylinder(brass,Vector3(.001,elev,0),.009,.092,12)


func _rails() -> void:
	# Rounded hardwood caps, painted spindles and square newels. Use a continuous
	# collision guard on each edge so a moving capsule never catches a picket.
	var path := [Vector3(3.50,F,8.79),Vector3(3.50,F,12.53),Vector3(5.10,F,12.53),Vector3(5.10,F,8.79)]
	for at: Vector3 in path:
		b.bbox(walnut,at+Vector3.UP*.523,Vector3(.11,1.046,.11),Basis.IDENTITY,Color.WHITE,.005)
		for y: float in [.10,.95,1.04]:
			b.bbox(walnut,at+Vector3.UP*y,Vector3(.145,.035,.145),Basis.IDENTITY,Color.WHITE,.006)
		b.bbox(walnut,at+Vector3.UP*1.073,Vector3(.118,.036,.118),Basis.IDENTITY,Color.WHITE,.011)
	for j in 3:
		var v: Vector3 = path[j+1] - path[j]
		var u := v.normalized()
		var span := v.length()
		b.xf = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),path[j])
		_solid(Vector3(span*.5,.50,0),Vector3(span+.08,1.,.08))
		for part: Vector3 in [Vector3(.033,.066,.079),Vector3(.925,.035,.063),Vector3(.966,.055,.078)]:
			b.bbox(walnut,Vector3(span*.5,part.x,0),Vector3(span,part.y,part.z),Basis.IDENTITY,Color.WHITE,.009)
		var count := ceili(span/.127)
		for i in range(1,count):
			var x := span*float(i)/count
			b.box(kit.enamel,Vector3(x,.49,0),Vector3(.03,.85,.03))
			for h: float in [.168,.775]:
				b.box(kit.enamel,Vector3(x,h,0),Vector3(.041,.047,.041))
	b.xf = Transform3D.IDENTITY


func _rooms() -> void:
	# Beds point away from a partition rather than covering a window. Furniture
	# uses common textile meshes but each room has its own width, finish and dye.
	_bed(Vector3(-3.79,F,4.018),180.,1.10,Color("a59a87"),Color("665846"))
	_bed(Vector3(1.13,F,.15),90.,.82,Color("45586a"),Color("778787"))
	_bed(Vector3(-3.68,F,8.247),0.,.94,Color("8a7775"),Color("594f56"))
	_cabinet(Vector3(.92,F,.12),-90.,2.34,walnut)
	_cabinet(Vector3(6.75,F,2.93),-90.,1.78,ivory)
	_cabinet(Vector3(.92,F,10.93),-90.,2.01,ash)
	_cabinet(Vector3(-1.64,F,8.05),180.,1.02,ivory)
	_desk(Vector3(4.47,F,-1.66),0.)
	_desk(Vector3(-.90,F,13.66),180.)
	_desk(Vector3(6.67,F,5.79),-90.)
	# Over the landing console, the framed prints face the stairs.
	art._frame(Vector3(3.94,4.77,4.18),0.,Vector2(.54,.71),11306)
	art._frame(Vector3(4.65,4.77,4.18),0.,Vector2(.54,.71),11322)
	art._frame(Vector3(-1.65,4.77,4.18),0.,Vector2(.71,.49),11227)
	art._frame(Vector3(1.081,4.78,10.43),90.,Vector2(.72,1.03),441104)
	art._frame(Vector3(1.081,4.78,11.56),90.,Vector2(.82,.64),435883)
	art._frame(Vector3(-3.79,5.0,4.058),180.,Vector2(1.00,.63),11311)
	art._frame(Vector3(-3.67,4.99,8.201),0.,Vector2(.90,.62),11227)
	art._frame(Vector3(3.41,4.74,4.059),180.,Vector2(.74,.60),435883)
	_console(Vector3(4.31,F,4.22),0.,1.58)
	_console(Vector3(-2.35,F,-1.71),0.,1.55)
	_console(Vector3(-4.47,F,13.66),180.,1.51)
	Props.spawn(home,"ArmChair_01",Vector3(-5.74,F,-.84),Vector3(0,34,0),.98)
	Props.spawn(home,"Ottoman_01",Vector3(-5.02,F,.11),Vector3(0,14,0),.9)
	Props.spawn(home,"side_table_01",Vector3(-4.61,F,-1.24),Vector3(0,-9,0),.9)
	Props.spawn(home,"ArmChair_01",Vector3(-5.71,F,12.74),Vector3(0,141,0),.92)
	Props.spawn(home,"wooden_bookshelf_worn",Vector3(-6.45,F,9.1),Vector3(0,90,0),.91)
	Props.spawn(home,"book_encyclopedia_set_01",Vector3(-2.43,F+.874,-1.52),Vector3(0,-4,0),.61,[],false)
	Props.spawn(home,"potted_plant_02",Vector3(.23,F,-1.26),Vector3(0,39,0),.83)
	Props.spawn(home,"potted_plant_02",Vector3(1.81,F,13.12),Vector3(0,-36,0),.85)
	Props.spawn(home,"wooden_bookshelf_worn",Vector3(4.89,F,3.73),Vector3(0,180,0),.91)
	# A narrow woven runner picks out the landing without snagging the capsule.
	_rug(Vector3(.12,F+.005,6.14),Vector2(1.46,4.33),90.)
	_rug(Vector3(-3.65,F+.005,1.43),Vector2(3.40,2.13),0.)


func _rug(pos: Vector3, dims: Vector2, yaw: float) -> void:
	var weave := Mats.pbr("cotton_jersey",.285,Color(.79,.76,.69),{"normal":.29})
	var print_mat := StandardMaterial3D.new()
	print_mat.albedo_texture = Mats.tex("res://assets/salon/textures/Met_461320_DP265209.jpg")
	print_mat.albedo_color = Color(.73,.74,.71)
	print_mat.roughness = .95
	print_mat.normal_enabled = true
	print_mat.normal_texture = weave.normal_texture
	print_mat.normal_scale = .51
	print_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),pos)
	b.box(weave,Vector3.ZERO,Vector3(dims.x,.009,dims.y))
	var a := dims.x*.5 - .012
	var c := dims.y*.5 - .016
	b.quad(print_mat,Vector3(-a,.005,-c),Vector3(a,.005,-c),Vector3(a,.005,c),Vector3(-a,.005,c),
			Vector3.UP,Color.WHITE,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),
			PackedVector2Array([Vector2.ZERO,Vector2(a*7,0),Vector2(a*7,c*7),Vector2(0,c*7)]))
	b.xf = Transform3D.IDENTITY


func _bed(at: Vector3, yaw: float, scale_x: float, quilt: Color, blanket: Color) -> void:
	var dye := Bed.new()
	var linen := Bed.ROOM.instantiate() as Node3D
	Props._filter(linen,["bedroom_fitted","bedroom_cases","bedroom_comforter","bedroom_coverlet"])
	var finishes := {
		"bedroom_cases": dye._linen("rough_linen",Color("d7d1bf"),19.8,.423,.081,.065),
		"bedroom_fitted": dye._linen("rough_linen",Color("c0bab0"),19.2,.423,.043,.064),
		"bedroom_comforter": dye._linen("waffle_pique_cotton",quilt,15.4,.376,.101,.075),
		"bedroom_coverlet": dye._linen("poly_wool_herringbone",blanket,15.8,.184,.058,.126)
	}
	for child in linen.find_children("*","MeshInstance3D",true,false):
		var part := child as MeshInstance3D
		if finishes.has(String(part.name)):
			part.material_override = finishes[String(part.name)]
			part.lod_bias = 2.
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)
	var fabric := Transform3D(Basis(Vector3.UP,PI*.5).scaled(Vector3(scale_x,1,1)),Vector3.ZERO)
	fabric.origin = -(fabric.basis * Vector3(6.77,.50,-.25))
	linen.transform = b.xf * fabric
	home.add_child(linen)
	var half := .817*scale_x
	var fabric_mat := Mats.pbr("cotton_jersey",.398,quilt,{"normal":.49})
	b.bbox(walnut,Vector3(0,.221,1.072),Vector3(half*2,.24,2.087),Basis.IDENTITY,Color.WHITE,.012)
	b.bbox(fabric_mat,Vector3(0,.413,1.074),Vector3(half*1.94,.199,2.01),Basis.IDENTITY,Color.WHITE,.028)
	b.bbox(walnut,Vector3(0,.589,.019),Vector3(half*2+.07,1.154,.064),Basis.IDENTITY,Color.WHITE,.01)
	b.bbox(fabric_mat,Vector3(0,.818,.058),Vector3(half*2-.08,.563,.047),Basis.IDENTITY,Color.WHITE,.019)
	_solid(Vector3(0,.287,1.063),Vector3(half*2,.574,2.10))
	for side: float in [-1.,1.]:
		for v: float in [.127,1.91]:
			b.box(walnut,Vector3((half-.08)*side,.05,v),Vector3(.087,.116,.087))
		var x := side*(half+.372)
		b.bbox(ash,Vector3(x,.313,.295),Vector3(.535,.48,.46),Basis.IDENTITY,Color.WHITE,.008)
		b.bbox(walnut,Vector3(x,.562,.295),Vector3(.553,.024,.479),Basis.IDENTITY,Color.WHITE,.005)
		_solid(Vector3(x,.29,.29),Vector3(.54,.58,.461))
		for leg: float in [-1.,1.]:
			b.box(walnut,Vector3(x+leg*.211,.05,.29),Vector3(.039,.10,.42))
		for level: float in [.211,.416]:
			b.bbox(walnut,Vector3(x,level,.53),Vector3(.482,.196,.017),Basis.IDENTITY,Color.WHITE,.004)
			b.cylinder(brass,Vector3(x,level,.538),.015,.026,16,Basis(Vector3.RIGHT,PI*.5))
		if side < 0:
			_table_lamp(Vector3(x,.574,.257))
		else:
			art._stack(b.xf*Vector3(x,.574,.31),[24,49,7],deg_to_rad(yaw)+.2)
	b.xf = Transform3D.IDENTITY


func _table_lamp(p: Vector3) -> void:
	var blue := Mats.solid(Color("435451"),.23,0.,{"clearcoat":.72})
	var linen := Mats.pbr("cotton_jersey",.55,Color(1.22,1.10,.94),{"double":true,"normal":.33})
	var prev := b.xf
	b.xf = prev.translated_local(p)
	b.cylinder(brass,Vector3.ZERO,.078,.012,28)
	b.cylinder(blue,Vector3(0,.012,0),.069,.088,32,Basis.IDENTITY,Color.WHITE,true,true,.082)
	b.cylinder(blue,Vector3(0,.100,0),.082,.105,32,Basis.IDENTITY,Color.WHITE,true,true,.029)
	b.cylinder(brass,Vector3(0,.204,0),.016,.177,20)
	b.cylinder(linen,Vector3(0,.258,0),.155,.191,36,Basis.IDENTITY,Color.WHITE,false,true,.118)
	b.cylinder(lit,Vector3(0,.347,0),.033,.054,20)
	b.cylinder(brass,Vector3(0,.258,0),.156,.005,36,Basis.IDENTITY,Color.WHITE,false)
	_light(b.xf*Vector3(0,.369,0),Color("ffbe7e"),.27,1.65,false)
	b.xf = prev


func _cabinet(at: Vector3, yaw: float, w: float, finish: Material) -> void:
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)
	_solid(Vector3(0,1.108,.313),Vector3(w,2.216,.615))
	b.box(hairline,Vector3(0,1.136,.3),Vector3(w,2.14,.565))
	b.box(finish,Vector3(0,.05,.282),Vector3(w-.06,.10,.544))
	b.bbox(finish,Vector3(0,2.222,.32),Vector3(w+.044,.06,.644),Basis.IDENTITY,Color.WHITE,.008)
	for side: float in [-1.,1.]:
		b.box(finish,Vector3(side*(w*.5-.009),1.136,.304),Vector3(.023,2.144,.589))
	var count := 2 if w < 1.32 else 4
	var span := (w-.061)/count
	for i in count:
		var x := (i-(count-1)*.5)*span
		b.uv_rot = true
		b.bbox(finish,Vector3(x,1.13,.594),Vector3(span-.004,2.11,.026),Basis.IDENTITY,Color.WHITE,.003)
		b.bbox(finish,Vector3(x,1.13,.609),Vector3(span-.099,1.986,.012),Basis.IDENTITY,Color.WHITE,.005)
		b.uv_rot = false
		var u := x + (.5*span-.056)*(1. if i%2==0 else -1.)
		for y: float in [.916,1.097]:
			b.cylinder(brass,Vector3(u,y,.606),.007,.036,10,Basis(Vector3.RIGHT,PI*.5))
		b.cylinder(brass,Vector3(u,.902,.641),.008,.211,12)
	b.xf = Transform3D.IDENTITY


func _desk(at: Vector3, yaw: float) -> void:
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)
	b.bbox(ash,Vector3(0,.736,.332),Vector3(1.52,.043,.628),Basis.IDENTITY,Color.WHITE,.006)
	for x: float in [-.69,.69]:
		for z: float in [.06,.597]:
			b.bbox(walnut,Vector3(x,.36,z),Vector3(.052,.72,.052),Basis.IDENTITY,Color.WHITE,.004)
	b.box(walnut,Vector3(0,.646,.34),Vector3(1.38,.135,.5))
	_solid(Vector3(0,.372,.332),Vector3(1.52,.75,.628))
	for x: float in [-.34,.34]:
		b.bbox(ash,Vector3(x,.649,.594),Vector3(.667,.119,.023),Basis.IDENTITY,Color.WHITE,.004)
		b.cylinder(brass,Vector3(x,.65,.603),.016,.028,14,Basis(Vector3.RIGHT,PI*.5))
	art._display(home,Art.NOTES,b.xf*Vector3(.064,.758,.434),.95,deg_to_rad(yaw)-.084,["binder_notebook_closed"])
	art._stack(b.xf*Vector3(.5,.758,.215),[54,69,8,7],deg_to_rad(yaw)+.12)
	Props.spawn(home,"dining_chair_02",b.xf*Vector3(.05,0,1.),Vector3(0,yaw+172.,0),.99)
	_table_lamp(Vector3(-.462,.758,.245))
	b.xf = Transform3D.IDENTITY


func _console(at: Vector3, yaw: float, w: float) -> void:
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)
	b.bbox(walnut,Vector3(0,.469,.214),Vector3(w,.76,.4),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(ash,Vector3(0,.857,.223),Vector3(w+.033,.033,.426),Basis.IDENTITY,Color.WHITE,.006)
	for d: float in [-1.,1.]:
		b.box(walnut,Vector3((w*.5-.076)*d,.049,.205),Vector3(.049,.104,.368))
		for row in 3:
			var c := Vector3(d*w*.242,.233+row*.231,.423)
			b.bbox(ash,c,Vector3(w*.48,.222,.027),Basis.IDENTITY,Color.WHITE,.004)
			b.bbox(brass,c+Vector3(0,0,.036),Vector3(.145,.014,.028),Basis.IDENTITY,Color.WHITE,.005)
	_solid(Vector3(0,.44,.22),Vector3(w,.88,.44))
	art._display(home,Art.VASE,b.xf*Vector3(.49,.874,.21),.86,deg_to_rad(yaw)+.23)
	art._stack(b.xf*Vector3(-.484,.874,.227),[75,2,13],deg_to_rad(yaw)-.085)
	b.xf = Transform3D.IDENTITY


func _curtains() -> void:
	# Curtain pleats widen towards the lower hem and pull forward between the
	# hooks. Their separate layer lets window fill reach the room.
	var fabric := MeshBuilder.new()
	fabric.collide = false
	var along := Basis(Vector3.BACK,-PI*.5)
	for entry in [[-4.45, Color(1.16,1.04,.93)], [3.93, Color(.79,.93,.94)]]:
		var mid: float = entry[0]
		var linen := Mats.pbr("cotton_jersey",.43,entry[1],{"normal":.41,"double":true})
		b.cylinder(brass,Vector3(mid-1.323,5.67,-1.626),.014,2.646,20,along)
		for side: float in [-1.,1.]:
			b.cylinder(brass,Vector3(mid+side*1.176,5.67,-1.798),.009,.172,12,Basis(Vector3.RIGHT,PI*.5))
			b.cylinder(walnut,Vector3(mid+side*1.323,5.67,-1.626),.028,.025,16,along)
			for k in 8:
				var p := _pleat(mid,side,k/7.,0.)
				b.cylinder(brass,Vector3(p.x,5.649,-1.626),.005,.033,10)
			for i in 56:
				var u := i/56.
				var w := (i+1)/56.
				for j in 12:
					var v := j/12.
					var h := (j+1)/12.
					fabric.quad(linen,_pleat(mid,side,u,v),_pleat(mid,side,w,v),
							_pleat(mid,side,w,h),_pleat(mid,side,u,h),Vector3.BACK,Color.WHITE,
							PackedVector2Array([Vector2(u*.75,v*2.40),Vector2(w*.75,v*2.40),
									Vector2(w*.75,h*2.40),Vector2(u*.75,h*2.40)]))
	fabric.commit(home,"BedroomDrapes").layers = DRAPERY


func _pleat(mid: float, side: float, u: float, v: float) -> Vector3:
	var ripple := TAU*(7.*u+.09*sin(u*19.+v*4.)*v)
	var x := mid+side*(1.197-u*(.503+.091*v*v)+.014*sin(5.*v+mid))
	var drop := 2.405 if mid < 0 else 1.585
	var y := 5.654-v*(drop+.01*sin(u*19.+mid))-.006*(1.-cos(ripple))
	var z := -1.637+(.027+.013*v)*sin(ripple)+.008*cos(4.*v+mid)
	return Vector3(x,y,z)


func _bath() -> void:
	# Reuse only the vitreous china, taps, shower and drain meshes. Split by
	# fixture bank so the new room can be wider than the source glTF.
	var source := Bathroom.instantiate() as Node3D
	for child in source.find_children("*","MeshInstance3D",true,false):
		var piece := child as MeshInstance3D
		var finish := String(piece.name).trim_prefix("private_rooms_")
		if finish not in ["enamel","nickel","graphite","ivory"]: continue
		var mat: Material = {"enamel":ceramic,"nickel":steel,"graphite":hairline,"ivory":ivory}[finish]
		var surfaces := piece.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = surfaces[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array
		if surfaces[Mesh.ARRAY_INDEX] != null:
			indices = surfaces[Mesh.ARRAY_INDEX]
		if indices.is_empty(): indices = PackedInt32Array(range(vertices.size()))
		var banks := [PackedInt32Array(),PackedInt32Array()]
		for i in range(0,indices.size(),3):
			var p := (vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3.
			if p.x < 3.1 or p.z < 1.60 or p.z > 3.49: continue
			var bank := 0 if p.z < 2.58 else 1
			for k in 3: banks[bank].append(indices[i+k])
		for side in 2:
			if banks[side].is_empty(): continue
			surfaces[Mesh.ARRAY_INDEX] = banks[side]
			b.append_arrays(mat,surfaces,Transform3D(Basis(Vector3.UP,PI),Vector3(.05,F-.50,9.66 if side==0 else 7.68)))
	source.free()
	_solid(Vector3(-5.87,F+.27,7.68),Vector3(1.70,.55,.74))
	_solid(Vector3(-4.7,F+.21,4.58),Vector3(.47,.42,.59))
	_solid(Vector3(-3.65,F+.43,4.47),Vector3(1.14,.86,.53))
	b.bbox(ceramic,Vector3(-4.70,F+.598,4.30),Vector3(.42,.426,.158),Basis.IDENTITY,Color.WHITE,.019)
	var mosaic := Mats.pbr("marble_tiles_02",1.69,Color(.87,.91,.91),{"rough":.65})
	b.box(mosaic,Vector3(-5.70,F+1.14,8.066),Vector3(2.13,2.28,.022))
	b.box(mosaic,Vector3(-6.786,F+1.14,7.46),Vector3(.02,2.28,1.23))
	b.bbox(ash,Vector3(-3.65,F+.456,4.46),Vector3(1.09,.79,.495),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(ceramic,Vector3(-3.65,F+.865,4.468),Vector3(1.14,.04,.526),Basis.IDENTITY,Color.WHITE,.006)
	for side: float in [-1.,1.]:
		b.bbox(walnut,Vector3(-3.65+side*.259,F+.466,4.712),Vector3(.513,.706,.02),Basis.IDENTITY,Color.WHITE,.005)
		b.cylinder(steel,Vector3(-3.65+side*.075,F+.656,4.721),.014,.032,16,Basis(Vector3.RIGHT,PI*.5))
	b.box(Mats.solid(Color("b8bcb9"),.21,.83),Vector3(-3.65,F+1.55,4.207),Vector3(.877,.884,.009))
	b.bbox(steel,Vector3(-3.65,F+2.108,4.226),Vector3(.752,.081,.077),Basis.IDENTITY,Color.WHITE,.009)
	b.bbox(lit,Vector3(-3.65,F+2.108,4.276),Vector3(.703,.052,.043),Basis.IDENTITY,Color.WHITE,.009)
	# Glass bath screen on a metal shoe, with through-panel handle.
	b.box(steel,Vector3(-6.271,F+.572,7.36),Vector3(.91,.026,.025))
	b.box(steel,Vector3(-6.718,F+1.30,7.36),Vector3(.022,1.472,.023))
	var screen := Mats.glass(Color(.70,.82,.85,.185),.095)
	b.box(screen,Vector3(-6.27,F+1.306,7.36),Vector3(.896,1.46,.009))
	b.cylinder(steel,Vector3(-5.919,F+1.04,7.319),.009,.226,16)
	for h: float in [1.06,1.246]:
		b.cylinder(steel,Vector3(-5.919,F+h,7.319),.009,.047,12,Basis(Vector3.RIGHT,PI*.5))
	var towel := Mats.pbr("cotton_jersey",.257,Color(.62,.75,.75),{"normal":.79})
	b.bbox(towel,Vector3(-5.42,F+.006,6.786),Vector3(1.09,.012,.568),Basis.IDENTITY,Color.WHITE,.005)
	_cabinet(Vector3(-3.304,F,8.04),180.,1.16,ivory)
	art._frame(Vector3(-5.639,F+1.573,4.181),0.,Vector2(.66,.72),11322)


func _light(p: Vector3, tint: Color, energy: float, reach: float, shadows := true) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = p
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.29
	lamp.light_size = .106
	lamp.shadow_enabled = shadows
	lamp.shadow_normal_bias = .68
	lamp.shadow_bias = .048
	lamp.light_specular = .31
	_mount(lamp,9.)


func _mount(lamp: Light3D, distance: float) -> void:
	lamp.shadow_caster_mask &= ~(DRAPERY | FOLIAGE)
	lamp.light_volumetric_fog_energy = .055
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = distance
	lamp.distance_fade_shadow = distance
	lamp.distance_fade_length = 3.4
	home.add_child(lamp)


func _lights() -> void:
	# Window-sized fill faces into the rooms. The stairwell has a separate
	# warm lamp so the gallery remains readable from either end of the flight.
	for entry in [[-4.45,-1.69,Vector3.BACK], [3.93,-1.69,Vector3.BACK],
			[-4.45,13.68,Vector3.FORWARD],[3.93,13.68,Vector3.FORWARD]]:
		var sky := AreaLight3D.new()
		sky.position = Vector3(entry[0],4.70,entry[1])
		sky.basis = Basis.looking_at(entry[2],Vector3.UP)
		sky.area_size = Vector2(1.65,1.49)
		sky.area_range = 6.74
		sky.light_color = Color("d1e4ff") if sky.position.z < 0 else Color("f1e7d5")
		sky.light_energy = 1.12
		sky.light_specular = .29
		sky.shadow_enabled = true
		sky.shadow_bias = .029
		sky.shadow_normal_bias = .59
		_mount(sky,9.7)
	for spec in [[-3.38,1.435,.142],[3.97,1.21,.161],[-3.56,10.74,.152],
			[.08,6.13,.295],[4.31,8.585,.286],[-4.6,6.13,.24]]:
		var at := Vector3(spec[0],TOP-.106,spec[1])
		b.cylinder(brass,at+Vector3.UP*.077,.191,.029,40)
		b.cylinder(lit,at+Vector3.UP*.023,.135,.056,40,Basis.IDENTITY,Color.WHITE,true,true,.174)
		b.cylinder(lit,at,.065,.023,40,Basis.IDENTITY,Color.WHITE,true,true,.135)
		b.cylinder(brass,at-Vector3.UP*.012,.025,.015,24)
		_light(at-Vector3.UP*.153,Color("ffe2c4"),spec[2],4.25)
	_light(Vector3(-3.65,F+2.08,4.45),Color("e2edff"),.33,3.8)
