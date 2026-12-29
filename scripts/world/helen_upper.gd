extends RefCounted
## Inferred room dimensions. Separate upper study facing the street,
## three bedrooms, bath and an open stair landing. World units are metres.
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


var historical := false


func build(root: Node3D, kit_: HouseKit, period := false) -> void:
	historical = period
	home = Node3D.new()
	home.name = "UpperFloor"
	root.add_child(home)
	kit = kit_
	b.collide = false
	if historical:
		ash = Mats.pbr("wood_table_001",1.27,Color("d2b599"),{"rough":1.18,"normal":.35,"spec":.21})
		walnut = Mats.pbr("romantic_veneer",1.01,Color("ae8668"),{"rough":1.21,"normal":.34,"spec":.24})
	art.rng.seed = 238
	art.b.collide = false
	art.b.bevel = .00085
	_structure()
	_rails()
	_rooms()
	var shell := b
	b = MeshBuilder.new()
	b.collide = false
	_workstation()
	if historical:
		preload("res://scripts/world/helen_study.gd").new().build(home)
		preload("res://scripts/world/helen_pack.gd").new().build(home)
		preload("res://scripts/world/helen_rear.gd").new().build(home)
		preload("res://scripts/world/helen_primary.gd").new().build(home)
		preload("res://scripts/world/helen_landing.gd").new().build(home)
	_denim()
	b.commit(home,"UpperFurnishings")
	b = shell
	_curtains()
	if historical:
		# Turn the complete fixture bank, including its independent colliders.
		var level := home
		home = Node3D.new()
		home.name = "EastBath"
		level.add_child(home)
		home.transform = Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,REAR+FRONT))
		b = MeshBuilder.new()
		b.collide = false
		_bath()
		b.commit(home,"Vanity")
		b = shell
		home = level
	else:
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
	var carpet: Material = Mats.pbr("dirty_carpet",.63,Color(1.33,1.37,1.44),{"normal":.51})
	var tiles := Mats.pbr("marble_tiles_02",1.92,Color(.98,.97,.98),{"rough":.69})
	var ceiling := Mats.pbr("ceiling_interior",1.55,Color(1.59,1.57,1.52),{"normal":.45})
	# Finish flush to the landing, leaving the full clear flight above the stairs.
	var panels := [Rect2(-6.8,-1.8,13.6,10.55),Rect2(-6.8,8.75,10.35,3.73),
			Rect2(5.05,8.75,1.75,3.73),Rect2(-6.8,12.48,13.6,1.32)]
	if historical:
		panels = [Rect2(-6.8,-1.8,13.6,11.3), Rect2(-6.8,9.5,7.88,3.12),
			Rect2(2.22,9.50,4.58,3.12), Rect2(-6.8,12.62,13.6,1.18)]
	for r: Rect2 in panels:
		var c := r.get_center()
		b.box({"py":floorboards,"*":kit.enamel},Vector3(c.x,F-.05,c.y),Vector3(r.size.x,.10,r.size.y))
		_solid(Vector3(c.x,F-.05,c.y),Vector3(r.size.x,.1,r.size.y))
	b.box(ceiling,Vector3(0,TOP+.045,6),Vector3(13.68,.09,15.69))
	if historical:
		floorboards = floorboards.duplicate() as StandardMaterial3D
		floorboards.clearcoat_enabled = true
		floorboards.clearcoat = .105
		floorboards.clearcoat_roughness = .44
		floorboards.roughness = .74
		carpet = Mats.shader_mat("res://shaders/upper_carpet.gdshader",{
			"nap":Mats.tex("res://assets/textures/dirty_carpet/dirty_carpet_diff_2k.jpg"),
			"loops":Mats.tex("res://assets/textures/dirty_carpet/dirty_carpet_nor_gl_2k.jpg"),
			"cotton":Mats.tex("res://assets/textures/cotton_jersey/cotton_jersey_diff_2k.jpg")
		})
	b.box(tiles,Vector3(4.605 if historical else -4.605,F+.001,6.13),Vector3(4.39,.002,3.9))
	b.box(carpet,Vector3(3.94,F+.001,1.13),Vector3(5.72,.002,5.86))
	b.box(carpet,Vector3(-2.92,F+.001,11),Vector3(7.76,.002,5.60))
	var clay := Mats.pbr("beige_wall_001",2.63,Color(1.23,1.28,1.31),{"normal":.48})
	var mist := Mats.pbr("beige_wall_001",2.81,Color(1.08,1.29,1.43),{"normal":.44})
	var sage := Mats.pbr("beige_wall_001",2.7,Color(1.07,1.23,1.20),{"normal":.52})
	var old := kit.b
	kit.b = b
	if historical:
		# Move the bath to the east. The inferred dressing area now shares
		# the study wall. Opposing doors retain a clear view across the hall.
		_wall(Vector2(-6.8,REAR),Vector2(6.8,REAR),[-5.945,-.22,1.65],clay,sage,-1.)
		_wall(Vector2(-BATH,REAR+.06),Vector2(-BATH,FRONT-.06),[6.12],mist,clay,-1.)
		_wall(Vector2(-BATH-.06,FRONT),Vector2(6.8,FRONT),[],clay,mist)
		_wall(Vector2(BATH,REAR+.06),Vector2(BATH,FRONT-.06),[],clay,sage)
	else:
		_wall(Vector2(-6.8,REAR),Vector2(6.8,REAR),[-.22,2.28],clay,sage,-1.)
	_wall(Vector2(1.02,-1.80),Vector2(1.02,REAR-.06),[],sage,mist)
	# Keep the bedroom door opposite the primary bedroom. An offset return
	# lets both front rooms open directly off the landing, each with a sash.
	_wall(Vector2(-6.8,FRONT),Vector2(1.08,FRONT),[-1.62,-.22],mist,clay)
	_wall(Vector2(-.96,FRONT+.06),Vector2(-.96,10.02),[],sage,mist)
	_wall(Vector2(-2.76,10.08),Vector2(-.9,10.08),[],mist,sage)
	_wall(Vector2(-2.70,10.14),Vector2(-2.70,13.80),[],sage,mist)
	_wall(Vector2(1.02,FRONT+.06),Vector2(1.02,13.80),[],mist,clay)
	if not historical: _wall(Vector2(BATH,REAR+.06),Vector2(BATH,FRONT-.06),[6.12],mist,clay)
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
		if historical and a.is_equal_approx(Vector2(1.02,FRONT+.06)) and n.x>0.:
			# The wall continues down the stair. Skirting belongs only on
			# the two floors at the ends, never suspended across the opening.
			kit._moulding(begin,axis*(9.5-a.y),Vector3.UP,n,HouseKit.BASE)
			kit._moulding(begin+axis*(12.62-a.y),axis*(end.y-12.62),Vector3.UP,n,HouseKit.BASE)
		else:
			kit._moulding(begin+axis*start,axis*(length-start),Vector3.UP,n,HouseKit.BASE)
	for cut: Dictionary in cuts:
		if historical and is_equal_approx(a.y,REAR) and cut.s0 < .5: continue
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
		if historical:
			var ball := SphereMesh.new()
			ball.radial_segments = 20
			ball.rings = 12
			b.append_arrays(brass,ball.get_mesh_arrays(),Transform3D(Basis.from_scale(Vector3(.057,.057,.05)),knob+turn.y*.054))
			b.cylinder(brass,knob+turn.y*.001,.036,.004,24,turn)
		else: b.bbox(brass,knob+Vector3(-.037,.0,.061*d),Vector3(.118,.023,.024),Basis.IDENTITY,Color.WHITE,.008)
	for elev: float in [.21,1.03,1.90]:
		b.cylinder(brass,Vector3(.001,elev,0),.009,.092,12)


func _rails() -> void:
	# Rounded hardwood caps, painted spindles and square newels. Use a continuous
	# collision guard on each edge so a moving capsule never catches a picket.
	var path := [Vector3(3.50,F,8.79),Vector3(3.50,F,12.53),Vector3(5.10,F,12.53),Vector3(5.10,F,8.79)]
	if historical:
		var joiner := preload("res://scripts/world/helen_hall.gd").new()
		joiner.b = b
		# Return to the solid bedroom wall across the supported landing.
		# The sloping flight already owns the terminal newel on the last tread.
		var front := joiner.START-.083
		path = [Vector3(1.164,F,front),Vector3(joiner.OUTER,F,front),
			Vector3(joiner.OUTER,F,joiner.LAST),Vector3(joiner.RAIL_X,F,joiner.LAST)]
		for i in path.size():
			var p: Vector3 = path[i]
			if i < path.size()-1: joiner._newel(p)
			if i == 0: continue
			var v: Vector3 = path[i-1]-p
			var n := ceili(v.length()/.118)
			_solid(p+.5*v+Vector3.UP*.5,v.abs()+Vector3(.10,1.,.10))
			var inset := v.normalized()*joiner.POST*.5
			var sole := p+Vector3.UP*.028
			b.beam(joiner.oak,sole+inset,sole+v-inset,.082,.056)
			if i < path.size()-1:
				for j in range(1,n):
					joiner._spindle(p+v*j/n+Vector3.UP*.056,joiner.RAIL_H-.042-.056)
			joiner._handrail(p,p+v)
		return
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
	if not historical: _bed(Vector3(-3.79,F,4.018),180.,1.10,Color("a59a87"),Color("665846"))
	_bed(Vector3(1.13,F,.15),90.,.82,Color("45586a"),Color("778787"))
	_bed(Vector3(-2.59,F,11.97),90.,.84,Color("8a7775"),Color("594f56"))
	_cabinet(Vector3(.92,F,.12),-90.,2.34,walnut)
	_cabinet(Vector3(6.75,F,2.93),-90.,1.78,ivory)
	if not historical: _cabinet(Vector3(.92,F,11.79),-90.,1.88,ash)
	# Curtain folds reach z=-1.59. Keep the desk and its books in front.
	_desk(Vector3(4.47,F,-1.578),0.)
	if historical:
		_desk(Vector3(6.67,F,11.97),-90.)
		_cabinet(Vector3(-2.46,F,6.08),-90.,3.27,walnut)
		_cabinet(Vector3(-4.97,F,8.01),180.,2.92,ash)
		Props.spawn(home,"Ottoman_01",Vector3(-5.3,F,6.03),Vector3(0,-14,0),.89)
	else:
		_desk(Vector3(6.67,F,5.79),-90.)
	# Over the landing console, the framed prints face the stairs.
	if not historical: art._frame(Vector3(3.94,4.77,4.18),0.,Vector2(.54,.71),11306)
	if not historical: art._frame(Vector3(4.65,4.77,4.18),0.,Vector2(.54,.71),11322)
	art._frame(Vector3(-1.65,4.77,4.18),0.,Vector2(.71,.49),11227)
	if not historical: art._frame(Vector3(1.081,4.78,10.43),90.,Vector2(.72,1.03),441104)
	if not historical: art._frame(Vector3(1.081,4.78,11.56),90.,Vector2(.82,.64),435883)
	if not historical: art._frame(Vector3(-3.79,5.0,4.058),180.,Vector2(1.00,.63),11311)
	if not historical: art._frame(Vector3(-4.49,4.77,8.201),0.,Vector2(.87,.62),11227)
	art._frame(Vector3(-2.639,4.99,11.97),90.,Vector2(.85,.62),11311)
	art._frame(Vector3(-2.761,4.78,11.39),-90.,Vector2(.64,.78),11322)
	art._frame(Vector3(3.41,4.74,4.059),180.,Vector2(.74,.60),435883)
	if not historical: _console(Vector3(4.31,F,4.22),0.,1.58)
	if historical:
		_console(Vector3(4.67,F,8.24),0.,1.52)
		art._frame(Vector3(4.66,4.78,8.201),0.,Vector2(.78,.51),11306)
		art._frame(Vector3(1.081,4.78,11.24),90.,Vector2(.74,.57),11322)
	_console(Vector3(-2.35,F,-1.71),0.,1.55,true)
	if not historical: _console(Vector3(-4.47,F,8.23),0.,1.51)
	Props.spawn(home,"ArmChair_01",Vector3(-5.74,F,-.84),Vector3(0,34,0),.98)
	Props.spawn(home,"Ottoman_01",Vector3(-5.02,F,.11),Vector3(0,14,0),.9)
	Props.spawn(home,"side_table_01",Vector3(-4.61,F,-1.24),Vector3(0,-9,0),.9)
	Props.spawn(home,"ArmChair_01",Vector3(-6.04,F,11.50),Vector3(0,64,0),.89)
	if not historical: Props.spawn(home,"wooden_bookshelf_worn",Vector3(-6.45,F,9.25),Vector3(0,90,0),.91)
	if not historical: Props.spawn(home,"book_encyclopedia_set_01",Vector3(-4.48,F+.874,8.45),Vector3(0,-4,0),.61,[],false)
	Props.spawn(home,"potted_plant_02",Vector3(-.156,F,-1.276),Vector3(0,39,0),.83)
	if not historical: Props.spawn(home,"potted_plant_02",Vector3(1.81,F,13.12),Vector3(0,-36,0),.85)
	if historical:
		_files(Vector3(-6.738,F+.002,9.174),PI/2.)
		_files(Vector3(4.89,F+.002,4.017),PI)
		art._frame(Vector3(1.081,4.826,.143),90.,Vector2(.692,.496),11227)
		art._frame(Vector3(-3.79,5.025,4.059),180.,Vector2(.906,.55),11311)
		art._frame(Vector3(-6.793,4.786,2.571),90.,Vector2(.501,.64),11322)
		art._stack(Vector3(-1.738,F+.874,-1.512),[73,74],-.076,true)
	else: Props.spawn(home,"wooden_bookshelf_worn",Vector3(4.89,F,3.73),Vector3(0,180,0),.91)
	# A narrow woven runner picks out the landing without snagging the capsule.
	if not historical: _rug(Vector3(.12,F+.005,6.14),Vector2(1.46,4.33),90.)
	_rug(Vector3(-3.65,F+.005,1.43),Vector2(3.40,2.13),0.)
	_rug(Vector3(-4.52,F+.007,10.43),Vector2(2.37,1.52),0.)


func _files(origin:Vector3, angle:float) -> void:
	var base := Transform3D(Basis(Vector3.UP,angle),origin)
	b.xf = base
	_solid(Vector3(0,.654,.149),Vector3(1.123,1.309,.303))
	b.box(walnut,Vector3(0,.659,.013),Vector3(1.131,1.305,.022))
	for side: float in [-1.,1.]:
		b.bbox(walnut,Vector3(.548*side,.654,.157),Vector3(.031,1.308,.298),Basis.IDENTITY,Color.WHITE,.003)
	for j in 5:
		var y := .074+.314*j
		b.bbox(walnut,Vector3(0,y-.015,.158),Vector3(1.132,.03,.313),Basis.IDENTITY,Color.WHITE,.004)
		if j==4: break
		var ids := [7,24,8,41,13,54,49,69,2,75,15]
		var off := -.51
		for i in 13:
			var id: int = ids[(i+3*j+int(absf(origin.x)))%ids.size()]
			var thick := art.rng.randf_range(.026,.052)
			var height := art.rng.randf_range(.186,.265)
			art.b.xf=base*Transform3D(Basis(Vector3.UP,PI+art.rng.randf_range(-.028,.028)),Vector3(off+thick*.5,y+height*.5,.174))
			art._book(art._jacket(id,false),thick,height,.18)
			off += thick+.004
		if j==1 or j==3:
			art._stack(base*Vector3(.296,y,.171),[15,41,13,7],angle+.012)
		else:
			for k in 4:
				var cover := Mats.solid(Color("424b53") if k%3 else Color("864034"),.68)
				b.bbox(cover,Vector3(.19+k*.072,y+.134,.155),Vector3(.069,.268,.247),Basis.IDENTITY,Color.WHITE,.003)
				b.box(ivory,Vector3(.19+k*.072,y+.183,.28),Vector3(.048,.124,.002))
				b.cylinder(hairline,Vector3(.19+k*.072,y+.058,.28),.012,.003,18,Basis(Vector3.RIGHT,PI/2.))
	b.xf = Transform3D.IDENTITY


func _rug(pos: Vector3, dims: Vector2, yaw: float) -> void:
	var weave := Mats.pbr("cotton_jersey",.285,Color("69463a"),{"normal":.29})
	var print_mat := StandardMaterial3D.new()
	print_mat.albedo_texture = Mats.tex("res://assets/salon/textures/Met_461320_DP265209.jpg")
	print_mat.albedo_color = Color(.73,.74,.71)
	print_mat.roughness = .95
	print_mat.normal_enabled = true
	print_mat.normal_texture = weave.normal_texture
	print_mat.normal_scale = .51
	print_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),pos)
	# The textile photograph includes the pale museum backdrop around the
	# irregular selvedge. Crop inside it and map the long axis to the rug.
	var uv := PackedVector2Array([Vector2(.046,.011),Vector2(.946,.011),
			Vector2(.946,.979),Vector2(.046,.979)])
	if dims.x > dims.y:
		uv = PackedVector2Array([uv[3],uv[0],uv[1],uv[2]])
	b.box(weave,Vector3.ZERO,Vector3(dims.x,.010,dims.y),Basis.IDENTITY,Color.WHITE,["py"])
	var a := dims.x*.5
	var c := dims.y*.5
	b.quad(print_mat,Vector3(-a,.005,-c),Vector3(a,.005,-c),Vector3(a,.005,c),Vector3(-a,.005,c),
			Vector3.UP,Color.WHITE,uv,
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
			if historical and at.z<1. and part.name in [&"bedroom_comforter",&"bedroom_coverlet"]:
				# Gather the back room's bedding at the foot. Leave the
				# hanging portion against the frame and the floor.
				var data := part.mesh.surface_get_arrays(0)
				var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
				for i in verts.size():
					var p := verts[i]
					var u := p.z+.25
					var v := 6.77-p.x
					var weight := smoothstep(.45,.98,v)*(1.-smoothstep(1.26,2.04,v))*smoothstep(.6,1.,p.y)
					p.x -= (.165+.132*sin(u*3.+.9)+.022*sin(u*9.))*weight
					p.z += .051*weight
					p.y += (.065+.051*cos(u*12.+v*3.2)+.047*sin(v*17.+u*6.))*weight
					verts[i] = p
				data[Mesh.ARRAY_VERTEX] = verts
				var gathered := ArrayMesh.new()
				gathered.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
				part.mesh=gathered
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)
	var fabric := Transform3D(Basis(Vector3.UP,PI*.5).scaled(Vector3(scale_x,1,1)),Vector3.ZERO)
	fabric.origin = -(fabric.basis * Vector3(6.77,.50,-.25))
	linen.transform = b.xf * fabric
	home.add_child(linen)
	var half := .817*scale_x
	var fabric_mat := Mats.pbr("cotton_jersey",.398,quilt,{"normal":.49})
	# The scan's fitted sheet bottoms out at 311 mm. Inset the apron just
	# inside the dropped hem (780 mm from the centre before scaling).
	var frame_y := .111 if historical else .101
	if historical:
		b.bbox(walnut,Vector3(0,frame_y+.100,1.01),Vector3(1.54*scale_x,.200,1.963),Basis.IDENTITY,Color.WHITE,.012)
		b.bbox(fabric_mat,Vector3(0,.40,1.039),Vector3(half*1.78,.18,1.846),Basis.IDENTITY,Color.WHITE,.052)
	else:
		b.bbox(walnut,Vector3(0,frame_y+.120,1.072),Vector3(half*2.,.24,2.087),Basis.IDENTITY,Color.WHITE,.012)
		b.bbox(fabric_mat,Vector3(0,.413,1.074),Vector3(half*1.94,.199,2.01),Basis.IDENTITY,Color.WHITE,.028)
	b.bbox(walnut,Vector3(0,.589,.019),Vector3(half*2+.07,1.154,.064),Basis.IDENTITY,Color.WHITE,.01)
	b.bbox(fabric_mat,Vector3(0,.818,.058),Vector3(half*2-.08,.563,.047),Basis.IDENTITY,Color.WHITE,.019)
	_solid(Vector3(0,.287,1.063),Vector3(half*2,.574,2.10))
	_solid(Vector3(0,.846,.031),Vector3(half*2+.07,.639,.089))
	# The drop to the floor is deeper than the frame, as in Bedroom.
	_solid(Vector3(0,.203,2.175),Vector3(1.706*scale_x,.396,.216))
	var floor_y := .002 if at.x>1.08 or at.z>FRONT else 0.
	for side: float in [-1.,1.]:
		for v: float in [.127,1.91]:
			b.box(walnut,Vector3((half-.10)*side,(floor_y+frame_y)*.5,v),Vector3(.087,frame_y-floor_y,.087))
		if historical and at.z>10. and side>0: continue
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
	var switched := not historical or (b.xf.origin.z>10. and b.xf.origin.x>0. and b.xf.origin.x<2.)
	b.cylinder(lit if switched else ceramic,Vector3(0,.347,0),.033,.054,20)
	b.cylinder(brass,Vector3(0,.258,0),.156,.005,36,Basis.IDENTITY,Color.WHITE,false)
	for i in 3:
		b.beam(brass,Vector3(0,.328,0),Basis(Vector3.UP,i*TAU/3.)*Vector3(.14,.333,0),.003,.003)
	if switched: _light(b.xf*Vector3(0,.369,0),Color("ffbe7e"),.27,1.65,false)
	b.xf = prev


func _cabinet(at: Vector3, yaw: float, w: float, finish: Material) -> void:
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)
	_solid(Vector3(0,1.108,.313),Vector3(w,2.216,.615))
	b.box(hairline,Vector3(0,1.136,.3),Vector3(w,2.14,.565))
	# The plinth returns to the end panels and stops just behind the doors.
	b.box(finish,Vector3(0,.036,.302),Vector3(w-.036,.072,.584))
	b.bbox(finish,Vector3(0,2.222,.32),Vector3(w+.044,.06,.644),Basis.IDENTITY,Color.WHITE,.008)
	for side: float in [-1.,1.]:
		b.box(finish,Vector3(side*(w*.5-.009),1.104,.304),Vector3(.023,2.208,.589))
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


func _console(at: Vector3, yaw: float, w: float, disturbed := false) -> void:
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)
	b.bbox(walnut,Vector3(0,.469,.214),Vector3(w,.76,.4),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(ash,Vector3(0,.857,.223),Vector3(w+.033,.033,.426),Basis.IDENTITY,Color.WHITE,.006)
	for d: float in [-1.,1.]:
		b.box(walnut,Vector3((w*.5-.076)*d,.049,.205),Vector3(.049,.104,.368))
		for row in 3:
			var c := Vector3(d*w*.242,.233+row*.231,.423)
			if historical and disturbed and row==0 and d>0.:
				b.box(hairline,c,Vector3(w*.47,.214,.015))
				b.box(walnut,c+Vector3(0,-.097,.016),Vector3(w*.468,.017,.032))
				continue
			if disturbed and ((row == 2 and d > 0) or (row == 1 and d < 0)):
				var depth := .319 if d > 0 else .143
				b.box(hairline,c,Vector3(w*.47,.212,.02))
				b.box(ash,c+Vector3(0,-.084,depth*.5),Vector3(w*.46,.012,depth))
				for edge: float in [-1.,1.]:
					b.box(ash,c+Vector3(edge*w*.222,-.011,depth*.5),Vector3(.014,.154,depth))
				if d > 0:
					_papers(c+Vector3(-.136,-.078,.158),-.07)
					art._stack(b.xf*(c+Vector3(.12,-.077,.159)),[41,13,24],.053)
				_solid(c+Vector3(0,0,depth*.5+.02),Vector3(w*.48,.221,depth+.055))
				c.z += depth
			b.bbox(ash,c,Vector3(w*.48,.222,.027),Basis.IDENTITY,Color.WHITE,.004)
			for x: float in [-.053,.053]:
				b.cylinder(brass,c+Vector3(x,0,.013),.005,.014,12,Basis(Vector3.RIGHT,PI*.5))
			b.bbox(brass,c+Vector3(0,0,.036),Vector3(.145,.014,.028),Basis.IDENTITY,Color.WHITE,.005)
	_solid(Vector3(0,.44,.22),Vector3(w,.88,.44))
	if disturbed:
		_papers(Vector3(-.044,.874,.208),.22)
		_papers(Vector3(-.448,.002,.93),-.51)
	if historical and disturbed:
		_papers(Vector3(.278,.875,.187),-.216)
	else:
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
			b.cylinder(brass,Vector3(mid+side*1.176,5.67,-1.8),.009,.174,12,Basis(Vector3.RIGHT,PI*.5))
			b.cylinder(walnut,Vector3(mid+side*1.323,5.67,-1.626),.028,.025,16,along)
			for k in 8:
				var p := _pleat(mid,side,k/7.,0.)
				b.beam(brass,p-Vector3.UP*.004,Vector3(p.x,5.67,-1.626),.008,.008)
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
	b.bbox(ceramic,Vector3(-4.70,F+.361,4.375),Vector3(.266,.099,.244),Basis.IDENTITY,Color.WHITE,.024)
	b.bbox(ceramic,Vector3(-4.70,F+.598,4.30),Vector3(.42,.426,.158),Basis.IDENTITY,Color.WHITE,.019)
	var mosaic := Mats.pbr("marble_tiles_02",1.69,Color(.87,.91,.91),{"rough":.65})
	# The east bath rotates around the landing. Keep the return inside the
	# tub alcove and clear of the sill (1.10 m window plus 105 mm each end).
	var tile_end := REAR+FRONT-(5.6-.55-.105)+.01 if historical else 6.845
	b.box(mosaic,Vector3(-5.718,F+1.14,8.0675),Vector3(2.164,2.28,.025))
	b.box(mosaic,Vector3(-6.788,F+1.14,(tile_end+8.055)*.5),Vector3(.024,2.28,8.055-tile_end))
	b.box(walnut,Vector3(-3.65,F+.032,4.448),Vector3(1.016,.060,.401))
	b.bbox(ash,Vector3(-3.65,F+.456,4.46),Vector3(1.09,.79,.495),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(ceramic,Vector3(-3.65,F+.865,4.468),Vector3(1.14,.04,.526),Basis.IDENTITY,Color.WHITE,.006)
	for side: float in [-1.,1.]:
		b.bbox(walnut,Vector3(-3.65+side*.259,F+.466,4.712),Vector3(.513,.706,.02),Basis.IDENTITY,Color.WHITE,.005)
		b.cylinder(steel,Vector3(-3.65+side*.075,F+.656,4.721),.014,.032,16,Basis(Vector3.RIGHT,PI*.5))
	b.box(steel,Vector3(-3.65,F+1.55,4.192),Vector3(.89,.897,.024))
	b.box(Mats.solid(Color("b8bcb9"),.21,.83),Vector3(-3.65,F+1.55,4.207),Vector3(.877,.884,.009))
	b.box(steel,Vector3(-3.65,F+2.108,4.185),Vector3(.62,.061,.01))
	b.bbox(steel,Vector3(-3.65,F+2.108,4.226),Vector3(.752,.081,.077),Basis.IDENTITY,Color.WHITE,.009)
	b.bbox(ceramic if historical else lit,Vector3(-3.65,F+2.108,4.276),Vector3(.703,.052,.043),Basis.IDENTITY,Color.WHITE,.009)
	# Glass bath screen on a metal shoe, with through-panel handle.
	b.box(steel,Vector3(-6.271,F+.572,7.36),Vector3(.91,.026,.025))
	b.box(steel,Vector3(-6.718,F+1.30,7.36),Vector3(.022,1.472,.023))
	for mount: float in [.67,1.93]:
		b.bbox(steel,Vector3(-6.752,F+mount,7.36),Vector3(.048,.049,.033),Basis.IDENTITY,Color.WHITE,.003)
	var screen := Mats.glass(Color(.70,.82,.85,.185),.095)
	b.box(screen,Vector3(-6.27,F+1.306,7.36),Vector3(.896,1.46,.009))
	_solid(Vector3(-6.27,F+1.306,7.36),Vector3(.896,1.46,.024))
	b.cylinder(steel,Vector3(-5.919,F+1.04,7.319),.009,.226,16)
	for h: float in [1.06,1.246]:
		b.cylinder(steel,Vector3(-5.919,F+h,7.319),.009,.047,12,Basis(Vector3.RIGHT,PI*.5))
	var towel := Mats.pbr("cotton_jersey",.257,Color(.62,.75,.75),{"normal":.79})
	b.bbox(towel,Vector3(-5.42,F+.006,6.786),Vector3(1.09,.012,.568),Basis.IDENTITY,Color.WHITE,.005)
	_cabinet(Vector3(-3.304,F,8.04),180.,1.16,ivory)
	if not historical: art._frame(Vector3(-5.639,F+1.573,4.181),0.,Vector2(.66,.72),11322)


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
	if historical:
		preload("res://scripts/world/helen_light.gd").install(home)
		return
	for spec in [[-3.38,1.435,.142],[3.97,1.21,.161],[-4.41,10.74,.152],[-.88,11.70,.133],
			[.08,6.13,.295],[4.31,8.585,.286],[-4.6,6.13,.24]]:
		var at := Vector3(spec[0],TOP-.106,spec[1])
		b.cylinder(brass,at+Vector3.UP*.077,.191,.029,40)
		b.cylinder(lit,at+Vector3.UP*.023,.135,.056,40,Basis.IDENTITY,Color.WHITE,true,true,.174)
		b.cylinder(lit,at,.065,.023,40,Basis.IDENTITY,Color.WHITE,true,true,.135)
		b.cylinder(brass,at-Vector3.UP*.012,.025,.015,24)
		_light(at-Vector3.UP*.153,Color("ffe2c4"),spec[2],4.25)
	_light(Vector3(-3.65,F+2.08,4.45),Color("e2edff"),.33,3.8)


# The period equipment is a reconstruction. No personal records or readable
# screen contents are reproduced. The desk faces the left street window.
func _workstation() -> void:
	var graphite := Mats.solid(Color("242427"),.36,.09)
	var rubber := Mats.solid(Color("131417"),.71)
	var trim := Mats.solid(Color("83858a"),.34,.48)
	var standby := Mats.solid(Color("e78935"),.35,0.,{"emit":Color("ff7228"),"energy":1.1})
	var glass := Mats.solid(Color("1c2225"),.28,.24,{"clearcoat":.21})
	var inset := Mats.solid(Color("404044"),.58)
	var face := Basis(Vector3.RIGHT,PI*.5)
	b.xf = Transform3D(Basis(Vector3.UP,PI),Vector3(-4.44,F+.003,13.57))
	# Unequal pedestal desk. One side has a pull-out stationery drawer.
	_solid(Vector3(0,.38,.37),Vector3(1.88,.76,.76))
	b.bbox(walnut,Vector3(0,.737,.37),Vector3(1.88,.046,.76),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(ash,Vector3(0,.731,.751),Vector3(1.868,.029,.008),Basis.IDENTITY,Color.WHITE,.003)
	b.box(walnut,Vector3(.20,.47,.065),Vector3(1.36,.406,.021))
	for x: float in [-.876,-.459,.876]:
		b.box(walnut,Vector3(x,.36,.36),Vector3(.031,.716,.66))
		b.box(rubber,Vector3(x,.006,.36),Vector3(.035,.012,.64))
	b.box(hairline,Vector3(-.667,.385,.355),Vector3(.41,.656,.635))
	for h: float in [.184,.39,.598]:
		b.bbox(ash,Vector3(-.667,h,.68),Vector3(.373,.2,.026),Basis.IDENTITY,Color.WHITE,.003)
		b.bbox(brass,Vector3(-.667,h,.713),Vector3(.147,.012,.015),Basis.IDENTITY,Color.WHITE,.004)
		for x: float in [-.721,-.613]:
			b.cylinder(brass,Vector3(x,h,.69),.006,.024,10,face)
	# ATX case in the leg well, optical drive, reader slots and front USB pair.
	var tower := Vector3(.701,.233,.451)
	b.box(rubber,Vector3(.701,.005,.451),Vector3(.187,.01,.462))
	b.bbox(graphite,tower,Vector3(.203,.448,.493),Basis.IDENTITY,Color.WHITE,.009)
	b.bbox(trim,tower+Vector3(0,0,.246),Vector3(.199,.443,.019),Basis.IDENTITY,Color.WHITE,.007)
	for i in 2:
		var drive := tower+Vector3(0,.168-.047*i,.258)
		b.bbox(graphite,drive,Vector3(.167,.043,.01),Basis.IDENTITY,Color.WHITE,.003)
		b.box(rubber,drive+Vector3(0,.005,.006),Vector3(.142,.018,.003))
		b.box(trim,drive+Vector3(.058,-.013,.007),Vector3(.015,.005,.004))
	for i in 17:
		b.box(rubber,tower+Vector3(0,-.181+i*.006,.257),Vector3(.148,.003,.003))
	b.cylinder(graphite,tower+Vector3(0,.017,.254),.018,.009,28,face)
	b.cylinder(trim,tower+Vector3(0,.017,.263),.014,.002,28,face)
	for d: float in [-1.,1.]:
		b.box(rubber,tower+Vector3(.017*d,-.038,.256),Vector3(.016,.007,.003))
	# Heavy 5:4 LCD with a swivelling foot, silver lower chin and two speakers.
	var base := Vector3(.046,.761,.231)
	b.cylinder(rubber,base,.128,.018,36,Basis.from_scale(Vector3(1.11,1,.8)))
	b.cylinder(graphite,base+Vector3.UP*.018,.108,.009,36,Basis.IDENTITY,Color.WHITE,true,true,.092)
	b.bbox(graphite,base+Vector3(0,.119,-.044),Vector3(.091,.205,.06),Basis.IDENTITY,Color.WHITE,.01)
	var centre := base+Vector3(0,.257,.013)
	b.bbox(graphite,centre,Vector3(.432,.367,.071),Basis.IDENTITY,Color.WHITE,.009)
	b.bbox(rubber,centre+Vector3(0,.009,.036),Vector3(.389,.315,.005),Basis.IDENTITY,Color.WHITE,.002)
	b.box(glass,centre+Vector3(0,.009,.039),Vector3(.379,.303,.002))
	b.bbox(trim,centre+Vector3(0,-.166,.036),Vector3(.42,.023,.006),Basis.IDENTITY,Color.WHITE,.002)
	for i in 5:
		b.cylinder(graphite,centre+Vector3(.093+.016*i,-.166,.039),.004,.002,12,face)
	b.cylinder(standby,centre+Vector3(.177,-.166,.039),.002,.002,10,face)
	for d: float in [-1.,1.]:
		var sp := base+Vector3(.296*d,.099,.013)
		b.bbox(graphite,sp,Vector3(.086,.198,.109),Basis.IDENTITY,Color.WHITE,.009)
		for row: float in [-.026,.047]:
			var p := sp+Vector3(0,row,.054)
			var radius := .032 if row < 0 else .017
			b.cylinder(trim,p,radius,.004,24,face)
			b.cylinder(rubber,p+Vector3.BACK*.004,radius-.003,.003,24,face)
			b.cylinder(inset,p+Vector3.BACK*.007,radius*.395,.004,20,face)
		b.cylinder(trim,sp+Vector3(.02,-.076,.053),.01,.009,20,face)
	# Wired keyboard with separate function row, navigation block and keypad.
	var deck := b.xf
	b.xf = deck*Transform3D(Basis(Vector3.UP,-.074),Vector3(.035,.761,.574))
	b.bbox(rubber,Vector3(0,.009,0),Vector3(.455,.018,.163),Basis.IDENTITY,Color.WHITE,.006)
	for row in 6:
		for col in 23:
			if col == 15 or col == 18: continue
			if row == 0 and col in [1,6,11,20,21,22]: continue
			if row == 5 and col in [5,6,7,8,9]: continue
			var space := row == 5 and col == 4
			var pos := Vector3(-.21+.019*col+(.0475 if space else 0.),.022,-.063+.023*row+(.009 if row>0 else 0.))
			b.bbox(inset,pos,Vector3(.112 if space else .017,.009,.018),Basis.IDENTITY,Color.WHITE,.0014)
			if not space: b.box(trim,pos+Vector3(-.003,.0046,-.004),Vector3(.0034,.0004,.0022))
	b.xf = deck
	b.bbox(inset,Vector3(.408,.763,.538),Vector3(.238,.006,.251),Basis.IDENTITY,Color.WHITE,.003)
	var mouse := SphereMesh.new()
	mouse.radial_segments = 20
	mouse.rings = 10
	b.append_arrays(graphite,mouse.get_mesh_arrays(),Transform3D(Basis.from_scale(Vector3(.063,.048,.111)),Vector3(.387,.779,.549)))
	b.bbox(rubber,Vector3(.387,.801,.535),Vector3(.005,.01,.023),Basis.IDENTITY,Color.WHITE,.002)
	_cord(rubber,Vector3(.387,.782,.501),Vector3(.43,.773,.353),Vector3(.432,.781,.422),Vector3(.462,.767,-.05))
	# Route the keyboard outside the right speaker and drop both cables over
	# the back edge, behind the modesty panel.
	_cord(rubber,Vector3(.039,.775,.497),Vector3(.27,.766,.408),Vector3(.466,.765,.462),Vector3(.462,.767,-.05))
	_cord(rubber,Vector3(.462,.767,-.05),Vector3(.556,.288,-.21),Vector3(.716,.027,-.128),Vector3(.707,.135,.204))
	_cord(rubber,Vector3(.057,.926,.19),Vector3(.064,.805,-.247),Vector3(.467,.107,-.196),Vector3(.713,.218,.204))
	_papers(Vector3(-.531,.761,.493),-.174)
	art._stack(deck*Vector3(.683,.761,.297),[2,49,8],PI-.11)
	art._display(home,Art.NOTES,deck*Vector3(.71,.761,.583),.89,PI+.18,["binder_notebook_closed"])
	_table_lamp(Vector3(-.713,.761,.197))
	_office_chair(deck,graphite,rubber)
	b.xf = Transform3D.IDENTITY


func _cord(mat: Material, a: Vector3, c1: Vector3, c2: Vector3, end: Vector3) -> void:
	var p := a
	for k in range(1,21):
		var q := a.bezier_interpolate(c1,c2,end,k/20.)
		b.beam(mat,p,q,.003,.003)
		p = q


func _office_chair(deck: Transform3D, frame: Material, rubber: Material) -> void:
	var cloth := Mats.pbr("cotton_jersey",.32,Color("555958"),{"normal":.68})
	var turn := deck*Transform3D(Basis(Vector3.UP,-.37),Vector3(-.092,0,1.186))
	b.xf = turn
	_solid(Vector3(0,.365,.042),Vector3(.59,.674,.59))
	_solid(Vector3(0,.812,.311),Vector3(.445,.398,.142))
	b.cylinder(frame,Vector3(0,.067,0),.052,.211,22)
	b.cylinder(steel,Vector3(0,.274,0),.025,.123,20)
	for k in 5:
		b.xf = turn*Transform3D(Basis(Vector3.UP,k*TAU/5.),Vector3.ZERO)
		b.beam(frame,Vector3(0,.115,0),Vector3(0,.076,.301),.048,.036)
		b.cylinder(frame,Vector3(0,.028,.293),.016,.052,12)
		for x: float in [-.02,.004]:
			b.cylinder(rubber,Vector3(x,.027,.285),.028,.016,16,Basis(Vector3.BACK,-PI*.5))
	b.xf = turn
	b.bbox(frame,Vector3(0,.398,0),Vector3(.487,.073,.456),Basis.IDENTITY,Color.WHITE,.032)
	b.bbox(cloth,Vector3(0,.455,-.006),Vector3(.489,.085,.483),Basis.IDENTITY,Color.WHITE,.037)
	b.beam(frame,Vector3(0,.377,.221),Vector3(0,.845,.34),.125,.046)
	for d: float in [-1.,1.]:
		b.beam(frame,Vector3(d*.19,.388,.128),Vector3(d*.276,.623,.077),.033,.066)
		b.bbox(frame,Vector3(d*.28,.647,.025),Vector3(.059,.045,.328),Basis.IDENTITY,Color.WHITE,.018)
	b.bbox(frame,Vector3(0,.807,.306),Vector3(.446,.408,.093),Basis(Vector3.RIGHT,.152),Color.WHITE,.04)
	if historical:
		b.bbox(cloth,Vector3(0,.806,.344),Vector3(.423,.394,.059),Basis(Vector3.RIGHT,.152),Color.WHITE,.028)
		b.bbox(frame,Vector3(0,.652,.359),Vector3(.113,.174,.051),Basis(Vector3.RIGHT,.152),Color.WHITE,.013)
		for sign_x in [-1.,1.]:
			b.cylinder(steel,Vector3(.033*sign_x,.68,.391),.005,.004,16,Basis(Vector3.RIGHT,PI/2.))
	b.bbox(cloth,Vector3(0,.81,.258),Vector3(.433,.39,.085),Basis(Vector3.RIGHT,.152),Color.WHITE,.037)


func _papers(at: Vector3, angle: float) -> void:
	var old := b.xf
	var paper := Mats.solid(Color("e9e4d8"),.86)
	var ink := Mats.solid(Color("565a63"),.84)
	for i in 3:
		b.xf = old*Transform3D(Basis(Vector3.UP,angle+.038*i),at+Vector3(-.007*i,.0018*i,.002*i))
		b.box(paper,Vector3(0,.0009,0),Vector3(.216,.0018,.279))
	b.box(ink,Vector3(-.046,.0021,-.106),Vector3(.086,.0004,.008))
	for i in 19:
		if i == 4 or i == 12: continue
		var width := .166 - .007*(i*3%5)
		if i == 3 or i == 11: width = .067
		b.box(ink,Vector3(-.088+width*.5,.0021,-.081+.01*i),Vector3(width,.0004,.0019))
	b.xf = old


# Jeans near the primary dresser. Two independent legs continue the same
# folded yoke at the crotch. A pair of raised patch pockets follows the cloth.
func _denim() -> void:
	var denim := Mats.pbr("cotton_jersey",.246,Color("445774"),{"normal":.88,"double":true})
	var faded := Mats.pbr("cotton_jersey",.235,Color("596b82"),{"normal":.75,"double":true})
	var thread := Mats.solid(Color("b89362"),.83)
	var edge := Mats.solid(Color("263347"),.92)
	b.xf = Transform3D(Basis(Vector3.UP,-.29),Vector3(-2.123,F+.001,-.72))
	for d: float in [-1.,1.]:
		for j in 66:
			var v := j/66.
			var w := (j+1)/66.
			for i in 11:
				var u := i/11.
				var s := (i+1)/11.
				var p := _fold(u,v,d)
				var q := _fold(s,v,d)
				var r := _fold(s,w,d)
				var t := _fold(u,w,d)
				var normals := [_crease(u,v,d),_crease(s,v,d),_crease(s,w,d),_crease(u,w,d)]
				var uv := PackedVector2Array([Vector2(u*.22,v),Vector2(s*.22,v),Vector2(s*.22,w),Vector2(u*.22,w)])
				b.quad(faded if j<3 or j>63 else denim,p,q,r,t,Vector3.UP,Color.WHITE,uv,PackedVector2Array(),normals)
				if j==0 or j==65:
					var a := p if j==0 else t
					var z := q if j==0 else r
					b.quad(edge,a,z,Vector3(z.x,0,z.z),Vector3(a.x,0,a.z),Vector3.FORWARD if j==0 else Vector3.BACK)
				if i==0 or i==10:
					var a := q if i==10 else p
					var z := r if i==10 else t
					b.quad(edge,a,z,Vector3(z.x,0,z.z),Vector3(a.x,0,a.z),Vector3.RIGHT*d if i==10 else Vector3.LEFT*d)
			b.beam(thread,_fold(.959,v,d)+Vector3.UP*.001,_fold(.959,w,d)+Vector3.UP*.001,.0013,.0014)
		for i in 9:
			var a := .21+i*.069
			var z := a+.069
			var p := _fold(a,.10,d)+Vector3.UP*.005
			var q := _fold(z,.10,d)+Vector3.UP*.005
			var r := _fold(z,.231-absf(z-.52)*.081,d)+Vector3.UP*.006
			var t := _fold(a,.231-absf(a-.52)*.081,d)+Vector3.UP*.006
			b.quad(faded,p,q,r,t,Vector3.UP)
			b.beam(thread,p,q,.0015,.0015)
			b.beam(thread,t,r,.0015,.0015)
		for u: float in [.21,.83]:
			b.cylinder(brass,_fold(u,.10,d)+Vector3.UP*.004,.0035,.003,8)
			b.beam(denim,_fold(u,0,d)+Vector3.UP*.005,_fold(u,.055,d)+Vector3.UP*.005,.016,.004)
	b.xf = Transform3D.IDENTITY


func _crease(u:float,v:float,d:float) -> Vector3:
	var du := _fold(u+.002,v,d)-_fold(u-.002,v,d)
	var dv := _fold(u,v+.002,d)-_fold(u,v-.002,d)
	return dv.cross(du).normalized()*d


func _fold(u: float, v: float, d: float) -> Vector3:
	var bend := smoothstep(.267,.95,v)
	var x := d*(.221*u + bend*(.174+.036*d-.087*u))+.034*sin(v*11.)*bend
	var z := v*(.933+.046*d*bend)+.012*d*u*cos(v*12.)
	var wrinkle := sin(v*58.+d*u*4.)+.42*cos(v*93.+u*8.)
	var knee := exp(-pow((v-.61)*8.,2.))
	var y := .022+.006*sin(u*TAU+d*v*5.)+(.004+.009*knee)*wrinkle+.021*knee
	return Vector3(x,y,z)
