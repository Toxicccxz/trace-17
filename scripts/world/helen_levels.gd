extends RefCounted
## Helen Avenue 的竖向交通与前厅。住宅内部为推定的游戏布局。
## 楼梯有独立的倾斜碰撞面，脚下细木工不参与胶囊碰撞。
const END := 8.75
const START := 12.48
const RUN := START-END
const RISE := 2.70
const N := 16
var k: HouseKit
var b: MeshBuilder
var plaster := Mats.pbr("beige_wall_001",2.1,Color("e5dcca"),{"normal":.56})
var stone := Mats.pbr("floor_tiles_06",2.8,Color("e5e0d7"),{"rough":.75})
var timber := Mats.pbr("romantic_veneer",1.8,Color("98785b"),{"rough":.63})
var walnut := Mats.pbr("wood_table_001",1.42,Color("8e705a"),{"rough":.59})
var brass := Mats.solid(Color("95724f"),.33,.67)
var plaster_top := Mats.pbr("ceiling_interior",1.58,Color(1.41,1.36,1.30),{"normal":.37})
var diffuser := Mats.solid(Color("fff5e3"),.29,.01,{"emit":Color("ffd7a8"),"energy":4.3})
var fill := Mats.solid(Color("322e2b"),.89)


var historical := false


func build(root:Node3D,kit:HouseKit,period := false) -> void:
	historical = period
	k=kit
	b=k.b
	var prior := b.bevel
	b.bevel=0.
	b.collide=true
	_envelope()
	_entry()
	if historical:
		preload("res://scripts/world/helen_hall.gd").new().build(root,k)
		preload("res://scripts/world/helen_piano.gd").new().build(root)
		preload("res://scripts/world/helen_dining.gd").new().build(root)
	else:
		_flight(root,3.55,5.05,true)
		_flight(root,5.19,6.67,false)
		_finish(root)
	b.collide=true
	b.bevel=prior


func _envelope() -> void:
	# 连续的砖墙和浇筑混凝土基础。带窗上层外墙也有室内面。
	for x:float in [-6.9,6.9]:
		b.box(k.foundation,Vector3(x,.197,3.1),Vector3(.20,.5,9.8))
		b.box(k.foundation,Vector3(x,.196,10.9),Vector3(.2,.5,5.8))
		var z0 := 8. if x < 0. else 13.8
		var z1 := 13.8 if x < 0. else 8.
		var cuts := []
		if historical and x > 0.:
			cuts.append({"s0":4.0,"s1":5.45,"y0":1.23,"y1":2.62})
			k.window_real(Vector3(x,1.925,9.075),Vector3.FORWARD,Vector3.RIGHT,1.45,1.39,.2)
			b.collide = true
		k.wall(Vector2(x,z0),Vector2(x,z1),.445,3.2,.20,cuts,
			[k.brick,Color.WHITE,false],[plaster,Color.WHITE,false,true],k.enamel)
		var windows: Array = []
		for z:float in [1.,5.6,10.35]:
			windows.append(Vector3(x,4.7,z))
		_upwall(Vector2(x,-1.8 if x<0 else 13.8),Vector2(x,13.8 if x<0 else -1.8),windows,1.1)
	b.box(k.foundation,Vector3(0,.195,-1.9),Vector3(14.,.50,.2))
	_upwall(Vector2(7,-1.90),Vector2(-7,-1.90),
		[Vector3(-4.45,4.7,-1.9),Vector3(-.26,4.7,-1.9),Vector3(3.93,4.7,-1.9)],1.76)


func _upwall(a: Vector2, d: Vector2, windows:Array, w:float) -> void:
	var v := (d-a).normalized()
	var dir := Vector3(v.x,0,v.y)
	var normal := Vector3(-v.y,0,v.x)
	var ops := []
	for c:Vector3 in windows:
		var mid := (Vector2(c.x,c.z)-a).dot(v)
		ops.append({"s0":mid-w*.5,"s1":mid+w*.5,"y0":3.89,"y1":5.51})
	k.wall(a,d,3.2,5.98,.2,ops,[k.brick,Color.WHITE,false],[plaster,Color.WHITE,false],k.enamel)
	for c:Vector3 in windows:
		k.window_real(c,dir,normal,w,1.62,.2)
		b.collide=false
		b.bbox(k.foundation,c+normal*.106-Vector3.UP*.865,Vector3(w+.21,.092,.157),Basis(dir,Vector3.UP,normal),Color.WHITE,.008)
	b.collide=false
	var p := Vector3(a.x,3.20,a.y)-normal*.10
	k._moulding(p,dir*(d-a).length(),Vector3.UP,-normal,HouseKit.BASE)
	k._moulding(p+Vector3.UP*2.6,dir*(d-a).length(),Vector3.DOWN,-normal,HouseKit.COVE)
	b.collide=true


func _slab(mat:Material, y:float, left:float, right:float, a:float, d:float, depth:float) -> void:
	b.box(mat,Vector3((left+right)*.5,y-depth*.5,(a+d)*.5),Vector3(right-left,depth,d-a))


func _entry() -> void:
	# 车库隔墙、门厅和上下层错开的梯井。
	k.wall(Vector2(.69,8.),Vector2(.69,13.8),.45,3.10,.20,[{"s0":.44,"s1":1.38,"y0":.45,"y1":2.56}],
		[plaster,Color.WHITE,false],[plaster,Color.WHITE,false,true],k.enamel)
	for side:float in [-1.,1.]:
		k.inner_casing(Vector3(.69,1.53,8.91),Vector3.BACK,Vector3.RIGHT*side,.94,2.06,.2)
	_slab(stone,.50,.59,.79,8.44,9.38,.10)
	if historical:
		var oak := Mats.pbr("wood_floor",1.58,Color("dbccbb"),{"normal":.62,"rough":.65})
		_slab(oak,.50,.79,6.8,8.,9.1,.1)
		# Match the trimmed stair, including the return over the basement.
		var inner := preload("res://scripts/world/helen_hall.gd").INNER
		_slab(oak,.50,.79,inner,9.1,9.5,.1)
		_slab(oak,.50,inner,6.8,9.1,12.22,.1)
		_slab(oak,.50,.79,6.8,12.22,13.8,.1)
		b.uv_rot=false
		_slab(plaster_top,3.10,-6.8,1.08,8.,13.8,.1)
		_slab(plaster_top,3.10,2.22,6.8,8.,13.8,.1)
		_slab(plaster_top,3.10,1.08,2.22,8.,9.50,.1)
		_slab(plaster_top,3.10,1.08,2.22,12.62,13.8,.1)
		return
	_slab(stone,.50,.79,5.19,8.,13.8,.10)
	_slab(stone,.50,5.19,6.8,8.,END,.10)
	_slab(stone,.50,5.19,6.8,START,13.8,.10)
	# Close the basement flight against the recessed foundation. Both
	# returns and the rail brackets need a wall at x=6.67.
	b.box(plaster,Vector3(6.725,-.955,(END+START)*.5),Vector3(.11,2.49,RUN))
	b.box(plaster,Vector3(6.735,1.70,(END+START)*.5),Vector3(.13,2.6,RUN))
	_slab(plaster_top,3.10,-6.8,3.55,8.,13.8,.10)
	_slab(plaster_top,3.10,5.05,6.8,8.,13.8,.10)
	_slab(plaster_top,3.10,3.55,5.05,8.,END,.10)
	_slab(plaster_top,3.10,3.55,5.05,START,13.8,.10)
	# 两座楼梯之间有抹灰隔墙，防止侧移掉入下层。
	b.box(plaster,Vector3(5.12,1.70,(END+START)*.5),Vector3(.14,2.80,RUN+.01))
	b.box(plaster,Vector3(5.928,1.75,END-.06),Vector3(1.744,2.50,.12))
	b.box(plaster,Vector3(4.30,1.75,END-.054),Vector3(1.50,2.5,.108))
	b.box(k.enamel,Vector3(5.12,1.75,START+.003),Vector3(.178,2.5,.038))
	# 玄关抵达楼梯前的端墙，留出平整落脚面。
	b.box(plaster,Vector3(3.60,1.75,8.35),Vector3(.1,2.5,.70))


func _flight(root:Node3D,l:float,r:float,up:bool) -> void:
	var dy := RISE if up else -RISE
	var rail_height := .933
	var x := (l+r)*.5
	var width := r-l
	var slope := atan2(dy,RUN)
	var length := Vector2(dy,RUN).length()
	var mid := Vector3(x,.5+dy*.5,(START+END)*.5)
	var basis := Basis(Vector3.RIGHT,slope)
	var ramp := StaticBody3D.new()
	ramp.name = "OakStairs" if up else "CellarStairs"
	var box := BoxShape3D.new()
	box.size = Vector3(width,.070,length+.025)
	var collision := CollisionShape3D.new()
	collision.shape=box
	collision.transform=Transform3D(basis,mid-basis.y*.035)
	ramp.add_child(collision)
	root.add_child(ramp)
	b.collide=false
	# The hall side of the upper run is enclosed by a cut stringer below.
	# The underside must not share its visible face.
	b.box(plaster,mid-Vector3.UP*.128,Vector3(width-.056,.115,length),basis)
	var step := RUN/N
	for j in N:
		var low := .5+j*dy/N
		var hi := low+dy/N
		var z := START-j*step
		var y := maxf(low,hi)
		var front := z if up else z-step
		# Finish the tread at the next riser. The nosing only projects on
		# the downhill edge, including where the flight meets the landing.
		var sign_z := 1. if up else -1.
		var overhang := .016 if up and j<N-1 else 0.
		var tread_x := x-overhang*.5
		b.bbox(timber,Vector3(tread_x,y-.021,z-step*.5),Vector3(width+overhang,.042,step),Basis.IDENTITY,Color.WHITE,.003)
		b.box(k.enamel,Vector3(x,(low+hi)*.5-.020,front-sign_z*.009),
			Vector3(width,absf(dy)/N-.040,.018),Basis.IDENTITY,Color.WHITE,["nx"])
		b.bbox(walnut,Vector3(tread_x,y-.021,front+sign_z*.014),Vector3(width+overhang,.042,.028),Basis.IDENTITY,Color.WHITE,.004)
		if up:
			# Painted return runs from each tread down into the diagonal
			# skirt. Its top stops at the underside of the projecting oak.
			b.quad(k.enamel,Vector3(l,low-.055,z),Vector3(l,hi-.042,z),
				Vector3(l,hi-.042,z-step),Vector3(l,hi-.055,z-step),Vector3.LEFT)
			for n in 2:
				# Leave space on both sides of each solid newel. Terminate
				# the spindle inside the rail, never above its sloping top.
				if (n==0 and j in [0,8]) or (n==1 and j==7): continue
				var f := .25+n*.5
				var at := Vector3(l+.058,y,z-step*f)
				var h := rail_height + dy/N*(f-1.) - .024
				b.cylinder(k.enamel,at,.016,h,10)
				b.box(k.enamel,at+Vector3.UP*.107,Vector3(.04,.214,.04))
				b.cylinder(brass,at+Vector3.UP*.214,.024,.012,12)
	# 扶手、弯头、侧封板。
	for edge:float in [l,r]:
		var side := 1. if edge==l else -1.
		var open_side := edge==l and up
		if open_side:
			b.bbox(k.enamel,Vector3(l,mid.y-.086,mid.z),Vector3(.036,.144,length),basis,Color.WHITE,.004)
		else:
			b.bbox(k.enamel,Vector3(edge+.018*side,mid.y-.027,mid.z),Vector3(.036,.241,length),basis,Color.WHITE,.006)
		var offset := .058 if edge==l and up else .089
		var rail_x := edge+offset*side
		var rail_mid := Vector3(rail_x,mid.y+rail_height,mid.z)
		b.bbox(walnut,rail_mid,Vector3(.061,.071,length-.072),basis,Color.WHITE,.013)
		# Return the handrail into the landing posts (helen_upper._rails)
		# and wall, instead of terminating in mid-air.
		for t: float in [.04, RUN-.04]:
			if open_side and t<.1: continue
			var end_x := edge
			if up and t>RUN*.5: end_x -= side*.05
			var elbow := Vector3((rail_x+end_x)*.5,.5+rail_height+dy*t/RUN,START-t)
			b.bbox(walnut,elbow,Vector3(absf(end_x-rail_x)+.059,.071,.066),Basis.IDENTITY,Color.WHITE,.012)
		if open_side: continue
		for u:float in [.09,.37,.68,.93]:
			var bracket := Vector3(edge+side*.046,.5+u*dy+.848,START-RUN*u)
			b.bbox(brass,bracket,Vector3(.107,.025,.018),Basis.IDENTITY,Color.WHITE,.005)
			b.cylinder(brass,bracket+Vector3(side*.037,0,0),.009,.07,10)
	if up:
		for j:int in [0,8]:
			var y := .5+dy*j/N
			var p := Vector3(l+.058,y,START-j*step)
			b.bbox(walnut,p+Vector3.UP*.52,Vector3(.114,1.10,.114),Basis.IDENTITY,Color.WHITE,.009)
			for h:float in [.29,.79,1.072]:
				b.bbox(timber,p+Vector3.UP*h,Vector3(.139,.046,.139),Basis.IDENTITY,Color.WHITE,.009)
		# One continuous plaster face below the stringer. Old stepped
		# boxes filled the treads and flickered through the white trim.
		b.collide=true
		var toe := Vector3(l,.5,START-.085*RUN/dy)
		var heel := Vector3(l,.5,END)
		var top := Vector3(l,.5+dy-.085,END)
		b.tri(plaster,toe,heel,top,Vector3.LEFT)
		b.collide=false
		var corner := Vector3(l,.5,8.)
		k._moulding(corner,Vector3.BACK*(START-.24-corner.z),Vector3.UP,Vector3.LEFT,HouseKit.BASE)
		# A simple invisible guard replaces the duplicate rendered handrail.
		var guard := CollisionShape3D.new()
		var fence := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for x_side: float in [l+.01,l+.106]:
			for z_end: float in [START,END]:
				var foot := Vector3(x_side,.5+dy*(START-z_end)/RUN,z_end)
				points.append(foot)
				points.append(foot+Vector3.UP*(rail_height+.04))
		fence.points=points
		guard.shape=fence
		ramp.add_child(guard)
	b.collide=true


func _finish(root:Node3D) -> void:
	b.collide=false
	for z:float in [9.45,12.76]:
		var p := Vector3(2.13,2.982,z)
		b.cylinder(brass,p-Vector3.UP*.023,.16,.038,36)
		b.cylinder(diffuser,p-Vector3.UP*.066,.134,.045,36)
		var lamp := OmniLight3D.new()
		lamp.position=p-Vector3.UP*.222
		lamp.light_color=Color("ffe0bf")
		lamp.light_energy=.49
		lamp.omni_range=4.07
		lamp.shadow_enabled=true
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=9.
		lamp.distance_fade_length=3.
		root.add_child(lamp)
	# 窄木长凳与墙挂，避开门扇的旋转区域。
	b.collide=true
	b.bbox(timber,Vector3(1.021,.933,10.945),Vector3(.421,.073,1.66),Basis.IDENTITY,Color.WHITE,.012)
	for x:float in [.866,1.153]:
		for z:float in [10.24,11.65]:
			b.bbox(walnut,Vector3(x,.70,z),Vector3(.056,.406,.061),Basis.IDENTITY,Color.WHITE,.006)
	b.collide=false
	b.box(timber,Vector3(.838,.586,10.945),Vector3(.058,.07,1.56))
	b.bbox(timber,Vector3(.822,2.097,10.945),Vector3(.057,.141,1.65),Basis.IDENTITY,Color.WHITE,.01)
	for z:float in [10.33,10.62,10.91,11.20,11.49]:
		b.cylinder(brass,Vector3(.845,2.096,z),.028,.062,16,Basis(Vector3.BACK,-PI*.5))
		b.cylinder(brass,Vector3(.905,2.086,z),.011,.063,16)
		b.cylinder(brass,Vector3(.905,2.14,z),.015,.014,16)
	Props.spawn(root,"potted_plant_02",Vector3(1.14,.501,9.81),Vector3(0,26,0),.62,[],false)
	var art := preload("res://scripts/world/reading_room.gd").new()
	art.b.collide=false
	art.rng.seed=962
	art._frame(Vector3(3.548,1.66,9.34),-90.,Vector2(.82,.61),11311)
	art._frame(Vector3(3.548,1.40,10.19),-90.,Vector2(.48,.57),435883)
	art.b.commit(root,"HallPictures")
	# 玄关地垫的厚边。
	b.bbox(fill,Vector3(2.33,.506,13.19),Vector3(1.9,.012,.87),Basis.IDENTITY,Color.WHITE,.005)
	b.box(Mats.pbr("dirty_carpet",.57,Color("ab896e")),Vector3(2.33,.515,13.19),Vector3(1.865,.008,.835))
