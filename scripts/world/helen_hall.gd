extends RefCounted
## The photograph constrains the east wall, furniture, stair treatment and
## opening. The runs, landing depths and connection to the garage are inferred.
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const RUN := 3.12
const RISE := 2.70
const WIDTH := 1.14
const N := 15
# Opening bounds in helen_levels and helen_upper. Keep the handrail and
# the baluster bases on the same side of the finished ceiling reveal.
const START := 9.50
const FLOOR := .50
const LANDING := FLOOR+RISE
const PITCH := RISE/RUN
const STEP := RUN/N
const RAIL_X := 2.131
const CHEEK := .100
const POST := .108
const FIRST := START+POST*.5
const LAST := FIRST+(N-1)*STEP
const RAIL_H := .879
const INNER := RAIL_X-CHEEK*.5
const TRIM_X := RAIL_X+POST*.5
const OUTER := 2.298
const RAIL_SECTION := [
	Vector2(-.029,-.042),Vector2(.029,-.042),Vector2(.035,-.035),
	Vector2(.035,-.023),Vector2(.029,-.018),Vector2(.029,-.012),
	Vector2(.038,-.006),Vector2(.038,.015),Vector2(.035,.028),
	Vector2(.027,.038),Vector2(.014,.043),Vector2(-.014,.043),
	Vector2(-.027,.038),Vector2(-.035,.028),Vector2(-.038,.015),
	Vector2(-.038,-.006),Vector2(-.029,-.012),Vector2(-.029,-.018),
	Vector2(-.035,-.023),Vector2(-.035,-.035)
]
var b: MeshBuilder
var kit: HouseKit
var wood := Mats.pbr("wood_table_001",1.17,Color("ab8b6a"),{"rough":.69,"normal":.36})
var oak := Mats.pbr("romantic_veneer",1.01,Color("a5744d"),{"rough":.57,"normal":.41})
var wall := Mats.pbr("beige_wall_001",1.97,Color("dbd6ca"),{"normal":.4})
var brass := Mats.solid(Color("90714d"),.33,.66)
var lamp := Mats.solid(Color("fff5e3"),.24,0.,{"emit":Color("ffecd0"),"energy":3.1})


func build(root:Node3D, house:HouseKit) -> void:
	kit=house
	b=kit.b
	# Stairwells occupy the same bay, with the upper run offset to give
	# standing head clearance and a separate landing at the garage door.
	_flight(root,true)
	_flight(root,false)
	# The two floor slabs end at the wall faces. Continue the walking
	# surface through the full 200 mm depth of the family-room arch.
	var flooring := Mats.pbr("wood_floor",1.58,Color("dbccbb"),{"normal":.62,"rough":.65})
	b.collide=true
	b.box(flooring,Vector3(3.33,FLOOR-.025,7.9),Vector3(1.4,.05,.2))
	b.box(wall,Vector3(.935,1.75,11.06),Vector3(.29,2.50,3.12))
	b.box(wall,Vector3(.965,-.90,10.66),Vector3(.23,2.60,3.12))
	b.box(wall,Vector3(.965,.45,10.86),Vector3(.23,.10,2.72))
	b.box(wall,Vector3(1.65,2.845,9.47),Vector3(1.15,.31,.06))
	# Continue the solid wall down to the basement landing.
	b.box(wall,Vector3((2.22+INNER)*.5,-.90,10.66),Vector3(2.22-INNER,2.60,3.12))
	b.collide=false
	# Cover the cut end of the hall slab on the basement side.
	b.box(wall,Vector3(INNER-.001,.45,10.86),Vector3(.002,.10,2.72))
	# HouseKit.wall already carries continuous trim along both walls.
	b.bbox(wall,Vector3(6.565,2.859,8.90),Vector3(.469,.289,1.80))
	b.box(kit.enamel,Vector3(6.317,2.72,8.90),Vector3(.043,.032,1.80))
	b.box(kit.enamel,Vector3((2.22+TRIM_X)*.5,3.09,START+RUN*.5),Vector3(2.22-TRIM_X,.18,RUN))
	b.box(wood,Vector3((2.22+TRIM_X)*.5,3.19,START+RUN*.5),Vector3(2.22-TRIM_X,.02,RUN))
	var art := preload("res://scripts/world/reading_room.gd").new()
	art.b.collide=false
	art._frame(Vector3(2.08,2.33,8.001),0.,Vector2(.37,.28),11306)
	art.b.commit(root,"LandingPrint")
	_curtains()
	_bounce(root)
	# Dimmers and rocker switches alongside the dining-room arch.
	for x: float in [2.38,4.28]:
		b.bbox(kit.enamel,Vector3(x,1.65,8.005),Vector3(.117,.119,.011),Basis.IDENTITY,Color.WHITE,.004)
		for d:float in [-.024,.024]:
			b.bbox(kit.enamel,Vector3(x+d,1.65,8.014),Vector3(.029,.06,.012),Basis(X,.092))
	for z:float in [8.72,10.82,12.90]:
		var p := Vector3(2.88,2.997,z)
		b.cylinder(brass,p-U*.012,.083,.015,28)
		b.cylinder(kit.enamel,p-U*.014,.077,.012,28)
		b.cylinder(lamp,p-U*.016,.058,.012,28)
		var light := OmniLight3D.new()
		light.position=p-U*.235
		light.light_energy=.29 if z<10. else .35
		light.light_color=Color("ffecd5")
		light.omni_range=3.98
		light.light_size=.174
		light.light_specular=.045
		light.shadow_enabled=z>10.
		light.distance_fade_enabled=true
		light.distance_fade_begin=9.
		light.distance_fade_length=3.
		root.add_child(light)


func _bounce(root: Node3D) -> void:
	# Bounce under the closed flight keeps the descending tread edges legible.
	var spill := AreaLight3D.new()
	spill.name = "CellarStairReturn"
	spill.position = Vector3(1.59,1.55,11.17)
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
	soft.light_energy=.568
	soft.light_color=Color("edf5ff")
	soft.light_specular=.071
	soft.light_volumetric_fog_energy=0.
	soft.distance_fade_enabled=true
	soft.distance_fade_begin=8.
	soft.distance_fade_length=3.
	root.add_child(soft)


func _flight(root:Node3D,upper:bool) -> void:
	var base := Vector3(1.65,FLOOR if upper else FLOOR-RISE,START if upper else START-.4)
	var rise := RISE/N
	var run := STEP
	var slope := Basis(X,-atan2(RISE,RUN))
	var mid := base+Vector3(0,RISE*.5,RUN*.5)
	var length := Vector2(RISE,RUN).length()
	var flight := StaticBody3D.new()
	flight.name = "OakStairs" if upper else "CellarStairs"
	var surface := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH,.064,length+.02)
	surface.shape=shape
	surface.transform=Transform3D(slope,mid-slope.y*.032)
	flight.add_child(surface)
	root.add_child(flight)
	b.collide=false
	# Cut the soffit to vertical planes at the floor openings. A rotated
	# box used to leave the end of the slab jutting through the first riser.
	var right := INNER
	var tread_width := right-1.08
	var x := (1.08+right)*.5
	_raked_board(wall,x,tread_width,base.z,base.z+RUN,base.y-.165,base.y+RISE-.165,.12)
	for j in N:
		var z := base.z+j*run
		var y := base.y+(j+1)*rise
		var nose := .022
		b.bbox(wood,Vector3(x,y-.019,z+(run-nose)*.5),Vector3(tread_width,.038,run+nose),Basis.IDENTITY,Color.WHITE,.005)
		b.box(oak,Vector3(x,y-(rise+.038)*.5,z+.009),Vector3(tread_width,rise-.038,.018))
		b.bbox(oak,Vector3(x,y-.044,z-.006),Vector3(tread_width,.012,.012),Basis.IDENTITY,Color.WHITE,.003)
	if not upper: return

	# Solid side wall below, single continuous guard above. No separate
	# horizontal banister on the hall floor against an already closed wall.
	_cheek()
	var guard := CollisionShape3D.new()
	var rail := BoxShape3D.new()
	rail.size = Vector3(POST,1.05,RUN)
	guard.shape=rail
	guard.position=Vector3(RAIL_X,FLOOR+.525,START+RUN*.5)
	flight.add_child(guard)
	var barrier := CollisionShape3D.new()
	barrier.shape=BoxShape3D.new()
	barrier.shape.size=Vector3(POST,.83,length)
	barrier.transform=Transform3D(slope,Vector3(RAIL_X,mid.y+.59,mid.z))
	flight.add_child(barrier)

	var foot := Vector3(RAIL_X,FLOOR+rise,FIRST)
	var head := Vector3(RAIL_X,LANDING,LAST)
	_newel(foot)
	_newel(head)
	_handrail(foot,head)
	# Each spindle has a plumb shaft, a raked foot and a raked head.
	# Both cuts sit flush on their respective mouldings.
	for i in range(1,(N-1)*2):
		var z := FIRST+i*STEP*.5
		var y := _shoe_y(z)
		var end_y := foot.y+RAIL_H+(z-FIRST)*PITCH-.042
		_spindle(Vector3(RAIL_X,y,z),end_y-y,PITCH)


func _shoe_y(z:float) -> float:
	return FLOOR+.210+(z-START)*PITCH


# A board between plumb cuts, with the same section at either end.
func _raked_board(mat:Material,x:float,w:float,z0:float,z1:float,y0:float,y1:float,h:float) -> void:
	var shear := Basis(X,U,Z+U*((y1-y0)/(z1-z0)))
	b.box(mat,Vector3(x,(y0+y1+h)*.5,(z0+z1)*.5),Vector3(w,h,z1-z0),shear)


func _cheek() -> void:
	var z0 := START+POST
	var z1 := START+RUN-.210/PITCH
	var z2 := START+RUN
	var depth := .174
	var y0 := _shoe_y(z0)-depth
	var y1 := LANDING-depth
	# One finish plane from the skirting to the oak, carried down to the
	# basement stair. Avoid the old overlapping stepped strips of drywall.
	b.collide=true
	for s:float in [-1.,1.]:
		var a := Vector3(RAIL_X+s*CHEEK*.5,FLOOR,z0)
		var c := Vector3(a.x,y1,z1)
		b.quad(wall,a,Vector3(a.x,y0,z0),c,Vector3(a.x,FLOOR,z1),X*s)
		b.quad(wall,c,Vector3(a.x,FLOOR,z1),Vector3(a.x,FLOOR,z2),Vector3(a.x,y1,z2),X*s)
	b.box(wall,Vector3(RAIL_X,(FLOOR+y1)*.5,z2-.035),Vector3(CHEEK,y1-FLOOR,.07),Basis.IDENTITY,Color.WHITE,["px","nx"])
	# Cap the very end of the stair, where the landing meets the soffit.
	b.box(wall,Vector3((1.08+INNER)*.5,3.0175,z2-.018),Vector3(INNER-1.08,.035,.036))
	b.collide=false
	# Flat pad for the starting post, followed by a single closed stringer.
	b.box(oak,Vector3(RAIL_X,FLOOR+RISE/N*.5,FIRST),Vector3(POST,RISE/N,POST))
	_raked_board(oak,RAIL_X,CHEEK,z0,z1,y0,y1,depth-.026)
	_raked_board(wood,RAIL_X,CHEEK+.006,z0,z1,_shoe_y(z0)-.026,LANDING-.026,.026)
	_raked_board(oak,RAIL_X,CHEEK,z1,z2,y1,y1,depth-.026)
	_raked_board(wood,RAIL_X,CHEEK+.006,z1,z2,LANDING-.026,LANDING-.026,.026)
	# The side of the cap stops inside the reveal, even at the upper turn.
	kit._moulding(Vector3(RAIL_X+CHEEK*.5,FLOOR,z0),Z*(z2-z0),U,X,HouseKit.BASE)
	kit._moulding(Vector3(RAIL_X-CHEEK*.5,FLOOR,z2),X*CHEEK,U,Z,HouseKit.BASE)


# Cut a single profiled handrail between the vertical faces of the posts.
# The path may be raked or horizontal. Section edges are shared all the
# way along the rail, so no joints can open up over individual spindles.
func _handrail(a:Vector3,d:Vector3) -> void:
	var delta := d-a
	var flat := Vector3(delta.x,0,delta.z).normalized()
	var side := U.cross(flat)
	var inset := delta*(POST*.5/delta.dot(flat))
	var p := a+U*RAIL_H+inset
	var q := d+U*RAIL_H-inset
	for i in RAIL_SECTION.size():
		var v:Vector2 = RAIL_SECTION[i]
		var w:Vector2 = RAIL_SECTION[(i+1)%RAIL_SECTION.size()]
		var first := side*v.x+U*v.y
		var last := side*w.x+U*w.y
		var out := side*(w.y-v.y)-U*(w.x-v.x)
		b.quad(oak,p+first,p+last,q+last,q+first,out)


func _spindle(at:Vector3,h:float,rake:=0.) -> void:
	var cut := Basis(X,U,Z+U*rake)
	b.box(wood,at+U*.10,Vector3(.036,.2,.036),cut)
	b.box(wood,at+U*(h-.075),Vector3(.036,.150,.036),cut)
	var profile := [[.0,.018],[.05,.023],[.09,.022],[.11,.014],[.19,.014],[.26,.021],[.41,.017],[.82,.011],[.88,.017],[.93,.022],[1.,.017]]
	for i in profile.size()-1:
		var a: Array=profile[i]
		var d: Array=profile[i+1]
		b.cylinder(wood,at+U*(.182+a[0]*(h-.314)),a[1],(d[0]-a[0])*(h-.314),16,Basis.IDENTITY,Color.WHITE,true,true,d[1])


func _newel(p:Vector3) -> void:
	b.bbox(oak,p+U*.493,Vector3(POST,.986,POST),Basis.IDENTITY,Color.WHITE,.004)
	for y in [.105,.305,.752,1.002]:
		b.bbox(wood,p+U*y,Vector3(.125,.034,.125),Basis.IDENTITY,Color.WHITE,.004)
	for j in 14:
		b.cylinder(wood,p+U*(1.019+j*.008),.056*sin(PI*(j+.3)/15.),.008,24,Basis.IDENTITY,Color.WHITE,true,true,.056*sin(PI*(j+1.3)/15.))


func _curtains() -> void:
	b.cylinder(brass,Vector3(6.586,2.637,8.14),.016,1.718,20,Basis(X,PI*.5))
	b.cylinder(brass,Vector3(6.687,2.637,8.16),.013,1.69,20,Basis(X,PI*.5))
	# Mount both tracks to the underside of the bulkhead above the opening.
	for z: float in [8.177,9.76]:
		b.bbox(brass,Vector3(6.636,2.711,z),Vector3(.143,.009,.036))
		for x: float in [6.586,6.687]:
			b.cylinder(brass,Vector3(x,2.637,z),.008,.071,12)
	var drape := Mats.pbr("cotton_jersey",.414,Color("51382f"),{"double":true,"rough":1.05})
	var lining := Mats.pbr("cotton_jersey",.28,Color("d5cfb6"),{"double":true,"normal":.52})
	for i in 3:
		var mat := lining if i==0 else drape
		var start := [8.326,8.16,9.462][i] as float
		var width := 1.48 if i==0 else .343
		var count := 96 if i==0 else 48
		for j in count:
			var strip := []
			for n in [j,j+1]:
				var t := float(n)/count
				var phase := t*TAU*(13. if i==0 else 5.3)
				var z:float = start+t*width
				var x := (6.687 if i==0 else 6.586)+sin(phase)*(.017 if i==0 else .043)
				strip.append(Vector3(x,2.659,z))
				strip.append(Vector3(x+.014*cos(phase+.37),.544+.018*sin(phase),z+(t-.5)*.052))
			b.quad(mat,strip[0],strip[1],strip[3],strip[2],-X)
		if i>0:
			for j in 6:
				b.cylinder(brass,Vector3(6.586,2.61,start+j*.065),.019,.043,12)
