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
	b.collide=true
	b.box(wall,Vector3(.935,1.749,11.06),Vector3(.29,2.502,3.12))
	b.box(wall,Vector3(.965,-.894,10.66),Vector3(.23,2.61,3.12))
	b.box(wall,Vector3(1.65,2.845,9.47),Vector3(1.15,.31,.06))
	# Finish the exposed stringer and the newel returns.
	b.box(wall,Vector3(2.215,.57,10.86),Vector3(.072,.14,2.72))
	b.box(wall,Vector3(2.207,1.659,12.395),Vector3(.088,2.316,.448))
	# Open stringer. The skirt closes the stairwell to below without
	# blocking the lower landing. The opening on the street end stays clear.
	b.box(wall,Vector3(2.18,-.86,10.66),Vector3(.08,2.72,3.12))
	b.collide=false
	kit._moulding(Vector3(2.251,.5,9.51),Z*2.71,U,X,HouseKit.BASE)
	kit._moulding(Vector3(2.29,3.,8.),X*4.51,-U,Z,HouseKit.COVE)
	kit._moulding(Vector3(6.80,3.,8.),Z*5.80,-U,-X,HouseKit.COVE)
	kit._moulding(Vector3(6.80,.5,8.),Z*5.80,U,-X,HouseKit.BASE)
	kit._moulding(Vector3(4.10,.5,8.),X*2.70,U,Z,HouseKit.BASE)
	b.bbox(wall,Vector3(6.565,2.859,8.90),Vector3(.469,.289,1.80))
	b.box(kit.enamel,Vector3(6.317,2.72,8.90),Vector3(.043,.032,1.80))
	b.box(kit.enamel,Vector3(2.235,3.028,11.06),Vector3(.048,.20,3.12))
	var art := preload("res://scripts/world/reading_room.gd").new()
	art.b.collide=false
	art._frame(Vector3(2.08,2.33,8.001),0.,Vector2(.37,.28),11306)
	art.b.commit(root,"LandingPrint")
	_curtains()
	_bounce(root)
	# Dimmers and rocker switches alongside the dining-room arch.
	for x: float in [2.505,4.28]:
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
	var base := Vector3(1.65,.5 if upper else -2.20,9.50 if upper else 9.10)
	var rise := RISE/N
	var run := RUN/N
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
	b.box(wall,mid-U*.106,Vector3(WIDTH,.115,length),slope)
	b.box(oak,mid-X*.539+U*.044,Vector3(.048,.165,length),slope)
	if upper:
		# The tread line flares gently towards the bottom post. Use a
		# continuous hidden guard, never individual baluster colliders.
		b.collide=true
		b.box(wall,mid+X*.539-U*.045,Vector3(.058,.154,length),slope)
		b.collide=false
		var guard := CollisionShape3D.new()
		var rail := BoxShape3D.new()
		rail.size = Vector3(.081,1.01,RUN)
		guard.shape=rail
		guard.position=Vector3(2.181,1.01,11.06)
		flight.add_child(guard)
		var barrier := CollisionShape3D.new()
		barrier.shape=BoxShape3D.new()
		barrier.shape.size=Vector3(.078,.78,length)
		barrier.transform=Transform3D(slope,mid+X*.532+U*.53)
		flight.add_child(barrier)
	for j in N:
		var front := base+Vector3(0,(j+1)*rise,j*run)
		var flare := .244*pow(1.-float(j)/N,7.) if upper else 0.
		b.bbox(wood,front+Vector3(.5*flare,-.019,.5*run),Vector3(WIDTH+flare,.038,run+.027),Basis.IDENTITY,Color.WHITE,.005)
		b.box(oak,front+Vector3(.5*flare,-.5*rise-.014,.018),Vector3(WIDTH+flare,rise-.021,.023))
		b.bbox(oak,front+Vector3(.5*flare,-.016,-.007),Vector3(WIDTH+flare,.034,.027),Basis.IDENTITY,Color.WHITE,.007)
		if not upper: continue
		var edge := front+X*(.538+flare)
		b.box(wall,edge+Vector3(-.01,-.5*(j+1)*rise,.5*run),Vector3(.064,(j+1)*rise-.024,run+.002))
		# A continuous facing conceals the joints between tread ends.
		var a := Vector3(2.233,.5,9.5+j*run)
		var height := (j+1)*rise-.03
		b.quad(wall,a,a+U*height,a+U*height+Z*run,a+Z*run,X)
		b.box(wood,front+Vector3(.581+flare,-.018,.5*run),Vector3(.034,.036,run+.024))
		for n in 2:
			var dz := run*(.25+n*.5)
			var p := edge+Z*dz
			var h := .882+dz*RISE/RUN
			if j==0 and n==0:
				_newel(p)
			else:
				_spindle(p,h)
			var next := p+Z*.5*run+X*(.244*pow(maxf(0.,1.-(j+1.)/N),7.)-flare)*float(n)
			b.beam(oak,p+U*h,next+U*(h+.5*rise),.071,.058)
			b.beam(wood,p+U*(h+.03),next+U*(h+.03+.5*rise),.064,.022)
	if upper:
		# The visible rail guarding the descent, terminating at the entry.
		for j in 9:
			var p := Vector3(2.272,.5,11.18+j*.127)
			if j in [0,8]: _newel(p)
			else: _spindle(p,.905)
		b.bbox(oak,Vector3(2.272,1.413,11.688),Vector3(.083,.069,1.08),Basis.IDENTITY,Color.WHITE,.014)


func _spindle(at:Vector3,h:float) -> void:
	b.box(wood,at+U*.109,Vector3(.036,.218,.036))
	b.box(wood,at+U*(h-.085),Vector3(.036,.194,.036))
	var profile := [[.0,.018],[.05,.023],[.09,.022],[.11,.014],[.19,.014],[.26,.021],[.41,.017],[.82,.011],[.88,.017],[.93,.022],[1.,.017]]
	for i in profile.size()-1:
		var a: Array=profile[i]
		var d: Array=profile[i+1]
		b.cylinder(wood,at+U*(.214+a[0]*(h-.384)),a[1],(d[0]-a[0])*(h-.384),12,Basis.IDENTITY,Color.WHITE,true,true,d[1])


func _newel(p:Vector3) -> void:
	b.bbox(oak,p+U*.467,Vector3(.084,.934,.084),Basis.IDENTITY,Color.WHITE,.005)
	for y in [.105,.32,.81,.955]:
		b.bbox(wood,p+U*y,Vector3(.11,.033,.11),Basis.IDENTITY,Color.WHITE,.005)
	for j in 12:
		b.cylinder(wood,p+U*(.968+j*.009),.054*sin(PI*(j+.3)/12.6),.009,24,Basis.IDENTITY,Color.WHITE,true,true,.054*sin(PI*(j+1.3)/12.6))


func _curtains() -> void:
	b.cylinder(brass,Vector3(6.63,2.637,8.14),.016,1.718,20,Basis(X,PI*.5))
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
				var x := (6.748 if i==0 else 6.61)+sin(phase)*(.017 if i==0 else .043)
				strip.append(Vector3(x,2.659,z))
				strip.append(Vector3(x+.014*cos(phase+.37),.544+.018*sin(phase),z+(t-.5)*.052))
			b.quad(mat,strip[0],strip[1],strip[3],strip[2],-X)
		if i>0:
			for j in 6:
				b.cylinder(brass,Vector3(6.632,2.61,start+j*.065),.019,.043,12)
