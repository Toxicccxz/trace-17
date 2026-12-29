extends RefCounted
## The photograph constrains the east wall, furniture, stair treatment and
## opening. The runs, landing depths and connection to the garage are inferred.
## The main flight is in helen_stair.gd. The basement flight runs below it.
const Stair := preload("res://scripts/world/helen_stair.gd")
const Plan := preload("res://scripts/world/helen_plan.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const RUN := 3.12
const RISE := 2.70
const WIDTH := 1.14
const N := 15
const START := 9.50
const WEST_FACE := Stair.WEST
const FLOOR := .50
const STEP := RUN/N
const INNER := Stair.WELL
const CEIL := 3.00
# Two-step crown around the dining room, about 90 mm on each face.
const CROWN := [Vector2(0,88),Vector2(7,88),Vector2(9,82),Vector2(13,80),Vector2(22,66),Vector2(36,45),
	Vector2(50,30),Vector2(60,23),Vector2(66,22),Vector2(68,17),Vector2(84,16),Vector2(88,12),Vector2(91,7),Vector2(91,0)]
var b: MeshBuilder
var kit: HouseKit
var oak := Mats.oak()
var wall := Mats.painted_wall()
var brass := Mats.solid(Color("90714d"),.33,.66)
var lamp := Mats.solid(Color("fff5e3"),.24,0.,{"emit":Color("ffecd0"),"energy":3.1})


func build(root:Node3D, house:HouseKit) -> void:
	kit=house
	b=kit.b
	var stair := Stair.new(b,kit)
	stair.flight(root)
	stair.well_guard(root)
	_cellar_flight(root)
	b.collide=true
	# The two floor slabs end at the wall faces. Continue the walking
	# surface through the full 200 mm depth of the family-room arch.
	b.box(Mats.oak_strip(),Vector3((Plan.ARCH.x+Plan.ARCH.y)*.5,FLOOR-.025,7.9),Vector3(Plan.ARCH.y-Plan.ARCH.x,.05,.2))
	# The garage partition carries on down beside the basement flight. The
	# space between it and the west foundation is closed off.
	b.box(wall,Vector3((.86+WEST_FACE)*.5,-.875,11.44),Vector3(WEST_FACE-.86,2.65,4.68))
	# Continue the solid wall down to the basement landing.
	b.box(wall,Vector3((2.77+INNER)*.5,-.90,10.66),Vector3(2.77-INNER,2.60,3.12))
	# Wall behind the lower steps, with the console standing on its far side.
	b.bbox(wall,Vector3((WEST_FACE+Stair.PIER)*.5,(FLOOR+CEIL)*.5,Stair.NORTH-.06),Vector3(Stair.PIER-WEST_FACE,CEIL-FLOOR,.12),Basis.IDENTITY,Color.WHITE,.006)
	b.collide=false
	b.box(wall,Vector3(INNER-.001,.45,10.96),Vector3(.002,.10,2.52))
	b.bbox(wall,Vector3((WEST_FACE+INNER)*.5,.449,Stair.NORTH+.002),Vector3(INNER-WEST_FACE,.102,.012),Basis.IDENTITY,Color.WHITE,.003)
	_trim()
	_prints(root)
	_curtains()
	_bounce(root)
	preload("res://scripts/world/helen_dressing.gd").new().build(root)
	_plates()
	# The bulkhead over the window ends level with the south reveal.
	b.bbox(wall,Vector3(6.565,2.859,8.90),Vector3(.469,.289,1.80),Basis.IDENTITY,Color.WHITE,.004)
	b.box(kit.enamel,Vector3(6.317,2.72,8.90),Vector3(.043,.032,1.80))
	for p: Vector3 in [Vector3(3.62,CEIL,9.02),Vector3(4.17,CEIL,11.36),Vector3(3.02,CEIL,13.24)]: _can(root,p)


## Baseboard, end cap and crown for the walls laid out in this file. Paths
## keep the wall on their right-hand side.
func _trim() -> void:
	var t := Stair.new(b,kit)
	var north := Stair.NORTH-.12
	t.run(PackedVector3Array([Vector3(Stair.PIER-.095,FLOOR,Stair.NORTH),Vector3(Stair.PIER,FLOOR,Stair.NORTH),Vector3(Stair.PIER,FLOOR,north),Vector3(WEST_FACE,FLOOR,north),Vector3(WEST_FACE,FLOOR,8.)]),HouseKit.BASE)
	t.run(PackedVector3Array([Vector3(WEST_FACE,FLOOR,13.8),Vector3(WEST_FACE,FLOOR,12.23)]),HouseKit.BASE)
	var crown := PackedVector3Array([Vector3(WEST_FACE,CEIL,12.86),Vector3(WEST_FACE,CEIL,13.8),Vector3(6.8,CEIL,13.8),Vector3(6.8,CEIL,9.80),
		Vector3(6.33,CEIL,9.80),Vector3(6.33,CEIL,8.),Vector3(WEST_FACE,CEIL,8.),Vector3(WEST_FACE,CEIL,north),Vector3(Stair.PIER,CEIL,north)])
	t.run(crown,CROWN,true)


## Small framed print on the stair wall: dark fans on a pale mount. The
## picture in the photograph is too soft to identify. This one is drawn here.
func _prints(root:Node3D) -> void:
	var m := MeshBuilder.new()
	m.collide=false
	var frame := Mats.solid(Color("1f1a18"),.38)
	var paper := Mats.solid(Color("ddd6c6"),.86)
	var ink := Mats.solid(Color("2b2325"),.8)
	var red := Mats.solid(Color("6d2b2a"),.8)
	m.xf=Transform3D(Basis(Z,.012),Vector3(3.39,2.415,Stair.NORTH))
	m.box(paper,Vector3(0,0,.007),Vector3(.262,.214,.008))
	for s:float in [-1.,1.]:
		m.bbox(frame,Vector3(s*.137,0,.010),Vector3(.014,.242,.020),Basis.IDENTITY,Color.WHITE,.002)
		m.bbox(frame,Vector3(0,s*.114,.010),Vector3(.262,.014,.020),Basis.IDENTITY,Color.WHITE,.002)
	for k in 8:
		var c := Vector2([-.046,.046,-.092,0.,.092,-.052,.0,.058][k],[.058,.062,.012,.018,.010,-.044,-.06,-.047][k])
		var turn: float = [.12,-.16,.3,0.,-.28,.22,0.,-.2][k]
		for i in 10:
			var a0 := lerpf(-1.18,1.18,i/10.)+turn
			var a1 := lerpf(-1.18,1.18,(i+.86)/10.)+turn
			var pick := red if (k+i)%7==0 else ink
			m.quad(pick,Vector3(c.x+sin(a0)*.012,c.y+cos(a0)*.012-.014,.0115),Vector3(c.x+sin(a0)*.033,c.y+cos(a0)*.033-.014,.0115),
				Vector3(c.x+sin(a1)*.033,c.y+cos(a1)*.033-.014,.0115),Vector3(c.x+sin(a1)*.012,c.y+cos(a1)*.012-.014,.0115),Z)
			if i%3==0: m.beam(ink,Vector3(c.x,c.y-.017,.0118),Vector3(c.x+sin(a0)*.013,c.y+cos(a0)*.013-.014,.0118),.0009,.0006)
	m.quad(Mats.glass(Color(.8,.85,.86,.05),.09),Vector3(-.13,-.107,.014),Vector3(.13,-.107,.014),Vector3(.13,.107,.014),Vector3(-.13,.107,.014),Z)
	m.xf=Transform3D.IDENTITY
	m.commit(root,"StairPrint")


## Switches read from the photograph: one on the stair wall, two beside the opening.
func _plates() -> void:
	var dark := Mats.solid(Color("4a4742"),.7)
	for spec in [[Vector3(3.67,1.785,Stair.NORTH),1],[Vector3(4.65,1.80,8.),2],[Vector3(4.555,1.61,8.),1],[Vector3(2.58,1.65,8.),2]]:
		var p: Vector3=spec[0]
		var n: int=spec[1]
		var w := .070+.046*(n-1)
		b.bbox(kit.enamel,p+Z*.003,Vector3(w,.114,.006),Basis.IDENTITY,Color.WHITE,.0025)
		for i in n:
			var x := (i-(n-1)*.5)*.046
			b.box(dark,p+Vector3(x,0,.0062),Vector3(.0345,.068,.0006))
			b.bbox(kit.enamel,p+Vector3(x,0,.0085),Vector3(.032,.0655,.006),Basis(X,.075*(1 if i%2==0 else -1)),Color.WHITE,.0015)
			for s:float in [-1.,1.]:
				b.cylinder(kit.enamel,p+Vector3(x,s*.0465,.006),.003,.0012,10,Basis(X,PI*.5))
				b.box(dark,p+Vector3(x,s*.0465,.0073),Vector3(.0046,.0007,.0004),Basis(Z,.5+s))


## Recessed can: white flange, stepped baffle and a frosted lamp set back.
func _can(root:Node3D,p:Vector3) -> void:
	var white := Mats.solid(Color("ece6d8"),.42)
	var groove := Mats.solid(Color("c8c1b2"),.62)
	for i in 28:
		var a := Basis(U,TAU*i/28.)*X
		var d := Basis(U,TAU*(i+1)/28.)*X
		for ring in [[.089,0.,.087,-.005,white],[.087,-.005,.079,-.008,white],[.079,-.008,.070,-.008,white],[.070,-.008,.066,-.005,groove],[.066,-.005,.062,-.0045,white],[.062,-.0045,.058,-.002,groove]]:
			b.quad(ring[4],p+a*ring[0]+U*ring[1],p+d*ring[0]+U*ring[1],p+d*ring[2]+U*ring[3],p+a*ring[2]+U*ring[3],-U-(a+d)*.4)
	b.cylinder(lamp,p-U*.0035,.059,.0025,28)
	var light := SpotLight3D.new()
	light.position=p-U*.016
	light.basis=Basis.looking_at(-U,Z)
	light.light_energy=2.1
	light.light_color=Color("ffe9cf")
	light.spot_range=4.6
	light.spot_angle=63.
	light.spot_attenuation=1.05
	light.spot_angle_attenuation=.74
	light.light_size=.052
	light.light_specular=.32
	light.shadow_enabled=true
	light.shadow_bias=.035
	light.shadow_normal_bias=.6
	light.light_volumetric_fog_energy=.25
	light.distance_fade_enabled=true
	light.distance_fade_begin=11.
	light.distance_fade_shadow=10.
	light.distance_fade_length=3.
	root.add_child(light)


func _bounce(root: Node3D) -> void:
	# Bounce under the closed flight keeps the descending tread edges legible.
	var spill := AreaLight3D.new()
	spill.name = "CellarStairReturn"
	spill.position = Vector3(2.14,1.55,11.17)
	spill.basis = Basis.looking_at(Vector3(0.,-1.,-.48),U)
	spill.area_size = Vector2(.62,.53)
	spill.area_range = 3.32
	spill.light_energy = .27
	spill.light_color = Color("ffdfbd")
	spill.light_specular = .09
	spill.light_volumetric_fog_energy = 0.
	spill.shadow_enabled = false
	spill.distance_fade_enabled = true
	spill.distance_fade_begin = 5.
	spill.distance_fade_length = 2.
	root.add_child(spill)
	var soft := AreaLight3D.new()
	soft.position=Vector3(4.33,2.26,13.51)
	soft.basis=Basis.looking_at(Vector3(.02,-.24,-1.),U)
	soft.area_size=Vector2(2.75,1.34)
	soft.area_range=7.68
	soft.light_energy=.62
	soft.light_color=Color("ffeedd")
	soft.light_specular=.071
	soft.light_volumetric_fog_energy=0.
	soft.distance_fade_enabled=true
	soft.distance_fade_begin=8.
	soft.distance_fade_length=3.
	root.add_child(soft)


func _cellar_flight(root:Node3D) -> void:
	var base := Vector3(2.20,FLOOR-RISE,START-.4)
	var rise := RISE/N
	var run := STEP
	var slope := Basis(X,-atan2(RISE,RUN))
	var mid := base+Vector3(0,RISE*.5,RUN*.5)
	var flight := StaticBody3D.new()
	flight.name = "CellarStairs"
	var surface := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH,.064,Vector2(RISE,RUN).length()+.02)
	surface.shape=shape
	surface.transform=Transform3D(slope,mid-slope.y*.032)
	flight.add_child(surface)
	root.add_child(flight)
	b.collide=false
	# Cut the soffit to vertical planes at the floor openings. A rotated
	# box used to leave the end of the slab jutting through the first riser.
	var width := INNER-WEST_FACE
	var x := (WEST_FACE+INNER)*.5
	_raked_board(wall,x,width,base.z,base.z+RUN,base.y-.165,base.y+RISE-.165,.12)
	for j in N:
		var z := base.z+j*run
		var y := base.y+(j+1)*rise
		var nose := .022
		b.bbox(oak,Vector3(x,y-.019,z+(run-nose)*.5),Vector3(width,.038,run+nose),Basis.IDENTITY,Color.WHITE,.005)
		b.box(oak,Vector3(x,y-(rise+.038)*.5,z+.009),Vector3(width,rise-.038,.018))
		b.bbox(oak,Vector3(x,y-.044,z-.006),Vector3(width,.012,.012),Basis.IDENTITY,Color.WHITE,.003)


# A board between plumb cuts, with the same section at either end.
func _raked_board(mat:Material,x:float,w:float,z0:float,z1:float,y0:float,y1:float,h:float) -> void:
	var shear := Basis(X,U,Z+U*((y1-y0)/(z1-z0)))
	b.box(mat,Vector3(x,(y0+y1+h)*.5,(z0+z1)*.5),Vector3(w,h,z1-z0),shear)


func _curtains() -> void:
	b.cylinder(brass,Vector3(6.586,2.637,8.14),.016,1.718,20,Basis(X,PI*.5))
	b.cylinder(brass,Vector3(6.687,2.637,8.16),.013,1.69,20,Basis(X,PI*.5))
	# Mount both tracks to the underside of the bulkhead above the opening.
	for z: float in [8.177,9.76]:
		b.bbox(brass,Vector3(6.636,2.711,z),Vector3(.143,.009,.036))
		for x: float in [6.586,6.687]:
			b.cylinder(brass,Vector3(x,2.637,z),.008,.071,12)
	# White sheers over the glass. The dark drapes are gathered into tiebacks.
	var drape := Mats.pbr("cotton_jersey",.414,Color("3f2c26"),{"double":true,"rough":1.05})
	var sheer := Mats.pbr("cotton_jersey",.12,Color(1.14,1.30,1.33),{"double":true,"normal":.35})
	for j in 150:
		var strip := []
		for n in [j,j+1]:
			var t := float(n)/150.
			var phase := t*TAU*19.+.9*sin(t*17.)
			var x := 6.687+.013*sin(phase)+.005*sin(phase*2.3)
			strip.append(Vector3(x,2.659,8.326+t*1.48))
			strip.append(Vector3(x+.012*cos(phase+.37),.535+.006*sin(phase),8.326+t*1.48+(t-.5)*.05))
		b.quad(sheer,strip[0],strip[1],strip[3],strip[2],-X)
	for side: float in [-1.,1.]:
		_drape(drape,8.985+side*.825,side)


## Pleated drape, wide at the rail and drawn back towards the wall at hip height.
func _drape(cloth:Material,edge:float,side:float) -> void:
	const TIE := 1.52
	var point := func(u:float,v:float) -> Vector3:
		var y := lerpf(2.659,.535,v)
		var gather := exp(-pow((y-TIE)*(2.3 if y>TIE else 3.4),2.))
		var fall := smoothstep(TIE,.55,y)
		var width := lerpf(lerpf(.50,.40,fall),.125,gather)
		var folds := u*TAU*6.+.5*sin(v*5.+u*4.)
		var deep := lerpf(.040,.022,gather)
		# Fabric above the tie sags towards the room before it is caught.
		var belly := .055*sin(PI*clampf((y-TIE)/1.0,0.,1.))*u
		return Vector3(6.586-deep*sin(folds)-belly-.012*gather,y-.05*u*gather,edge-side*(u*width+.008*cos(folds)))
	for i in 72:
		for j in 26:
			var corners := []
			var normals := []
			for q: Vector2 in [Vector2(i,j),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j+1)]:
				var u := q.x/72.
				var v := q.y/26.
				corners.append(point.call(u,v))
				var du: Vector3 = point.call(u+.004,v)-point.call(u-.004,v)
				var dv: Vector3 = point.call(u,v+.01)-point.call(u,v-.01)
				var n := du.cross(dv).normalized()
				normals.append(n if n.x < 0. else -n)
			b.quad(cloth,corners[0],corners[1],corners[2],corners[3],-X,Color.WHITE,
				PackedVector2Array([Vector2(i*.013,j*.082),Vector2((i+1)*.013,j*.082),Vector2((i+1)*.013,(j+1)*.082),Vector2(i*.013,(j+1)*.082)]),
				PackedVector2Array(),normals)
	# Twisted cord around the gathered cloth and its hook.
	var knot := Vector3(6.570,TIE,edge-side*.055)
	for k in 26:
		var a := TAU*k/26.
		var c := TAU*(k+1)/26.
		b.beam(brass,knot+Vector3(cos(a)*.046,sin(a)*.018-cos(a)*.012,sin(a)*.088),knot+Vector3(cos(c)*.046,sin(c)*.018-cos(c)*.012,sin(c)*.088),.011,.011)
	b.cylinder(brass,Vector3(6.622,TIE+.02,edge+side*.022),.007,.178,10,Basis(Vector3.BACK,-PI*.5))
	for k in 6:
		b.cylinder(brass,Vector3(6.586,2.61,edge-side*(.02+k*.092)),.019,.043,12)
