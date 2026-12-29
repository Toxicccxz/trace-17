extends RefCounted
## Street elevation, Helen Avenue. World-axis units in metres. The garage doors
## are static. Only HeroHouse places hinged leaves in the front opening.

const WINDOW_X := [-4.45, -.26, 3.93]
const GARAGES := [-4.975, -1.325]
const ENTRY := 2.40
const DRESS := Color("f0eee6")
const FASCIA := Color("c6c1b7")
const SLATES := Color("808080")
const OUT := Vector3.BACK
const UP := Vector3.UP
const RIGHT := Vector3.RIGHT

var k: HouseKit
var b: MeshBuilder
var stone := Mats.pbr("brushed_concrete_03", 1.8, Color("d4cbb9"), {"normal": .63})
var plaster := Mats.pbr("beige_wall_001", 1.95, Color("ebe7e3"), {"normal": .35})
var seal := Mats.solid(Color("373531"), .82)
var iron := Mats.solid(Color("3c3b36"), .43, .58)
var zinc := Mats.solid(Color("797a77"), .47, .53)
var brass := Mats.solid(Color("b9975c"), .39, .61)
var bronze := Mats.solid(Color("52463d"), .43, .47)
var pane := Mats.solid(Color("1d252b"), .115, .48, {"clearcoat": .46})
var opal := Mats.solid(Color("ffdec2"), .32, .07, {"emit":Color("ffbe78"), "energy":3.4})
var flashing := Mats.solid(Color("34373a"), .57, .39)
var cement := Mats.solid(Color("918779"), .93)


func build(root: Node3D, kit: HouseKit) -> void:
	k = kit
	b = k.b
	var old_bevel := b.bevel
	var old_collision := b.collide
	b.bevel = 0.
	_front_wall()
	b.collide = false
	for x in GARAGES:
		_garage(x)
	_shed()
	_porch(root)
	_pediment()
	_lights()
	_plate(Vector3(-3.15, 2.58, 14.026), .85)
	_plate(Vector3(3.92, 1.715, 14.026), 1.)
	_roof(root.has_node("WestPassage"))
	b.collide = old_collision
	b.bevel = old_bevel


func _front_wall() -> void:
	var outside := [k.brick, Color.WHITE, false]
	var inside := [plaster, Color.WHITE, false]
	var openings := []
	for x: float in GARAGES:
		openings.append({"s0":x+5.46,"s1":x+8.54,"y0":0.,"y1":2.39})
	openings.append({"s0":8.45,"s1":10.35,"y0":.5,"y1":2.56})
	b.collide = true
	k.wall(Vector2(-7,13.9), Vector2(7,13.9), 0., 3.2, .2, openings, outside, inside, k.enamel)
	openings.clear()
	for x: float in WINDOW_X:
		openings.append({"s0":x+6.12,"s1":x+7.88,"y0":3.89,"y1":5.51})
	k.wall(Vector2(-7,13.9), Vector2(7,13.9), 3.2, 5.98, .2, openings, outside, inside, k.enamel)
	b.collide = false
	for floor_y: float in [.5,3.2]:
		var floor_spans := [[.7,1.375],[3.425,6.8]] if floor_y < 1. else [[-6.8,6.8]]
		for span in floor_spans:
			k._moulding(Vector3(span[0],floor_y,13.8),RIGHT*(span[1]-span[0]),UP,-OUT,HouseKit.BASE)
		var start := .7 if floor_y < 1. else -6.8
		k._moulding(Vector3(start,3. if floor_y < 1. else 5.8,13.8),RIGHT*(6.8-start),-UP,-OUT,HouseKit.COVE)
	for x: float in WINDOW_X:
		var mid := Vector3(x,4.7,13.9)
		k.window_real(mid, RIGHT, OUT, 1.76, 1.62, .2)
		# Raised joining mullion spans the two sashes. Muntins follow the
		# sliding tracks rather than emerging through the outer front pane.
		b.bbox(k.enamel, Vector3(x,4.70,13.904),Vector3(.077,1.525,.134),Basis.IDENTITY,DRESS,.003)
		for side: float in [-1.,1.]:
			var bar := mid + Vector3(0,side*.384,side*.023+.013)
			b.box(k.enamel,bar,Vector3(1.64,.018,.018))
			for col: float in [-1.,1.]:
				b.box(k.enamel,bar+RIGHT*col*.432,Vector3(.016,.722,.018))
		b.bbox(stone, Vector3(x,3.823,14.033),Vector3(2.035,.072,.155),Basis(RIGHT,.076),Color.WHITE,.006)
		b.box(seal, Vector3(x,3.78,14.039),Vector3(1.97,.009,.067))
		_blind(x, 17 if x < -1. else (35 if x > 1. else 9))
	var center := Vector3(ENTRY,1.53,13.9)
	k.inner_casing(center, RIGHT, -OUT, 1.9, 2.06, .2)
	k.casing(center, RIGHT, OUT, 1.9, 2.06, .2, 1., .115, .036)
	for side: float in [-1.,1.]:
		var edge := ENTRY+side*1.045
		b.bbox(k.enamel, Vector3(edge,1.58,14.043),Vector3(.045,2.16,.02),Basis.IDENTITY,DRESS,.005)
		b.bbox(k.enamel, Vector3(edge, .60,14.036),Vector3(.114,.20,.065),Basis.IDENTITY,DRESS,.004)
	b.bbox(k.trim,Vector3(ENTRY,2.705,14.04),Vector3(2.235,.067,.095),Basis.IDENTITY,DRESS,.009)
	b.box(k.enamel,Vector3(ENTRY,2.661,14.037),Vector3(2.175,.03,.049))
	# A flush threshold and raised tread strips, separate from the swing path.
	b.collide = true
	b.box(k.foundation,Vector3(ENTRY,.472,13.9),Vector3(1.9,.056,.207))
	b.collide = false
	b.bbox(zinc,Vector3(ENTRY,.502,13.95),Vector3(1.90,.009,.236),Basis.IDENTITY,Color.WHITE,.002)
	for i in 6:
		b.box(iron, Vector3(ENTRY,.507,13.968+.016*i),Vector3(1.87,.002,.003))


func _garage(x: float) -> void:
	# Recessed, sealed four-section overhead door. The glazing is backed by
	# a dark opaque panel because this bay is outside the playable interior.
	b.collide = true
	b.box(seal,Vector3(x,1.195,13.843),Vector3(3.08,2.39,.079))
	b.collide = false
	b.bbox(k.trim,Vector3(x,2.417,13.989),Vector3(3.218,.096,.073),Basis.IDENTITY,DRESS,.006)
	for side: float in [-1.,1.]:
		b.bbox(k.trim,Vector3(x+side*1.562,1.197,13.979),Vector3(.089,2.394,.087),Basis.IDENTITY,DRESS,.004)
		b.box(seal,Vector3(x+side*1.51,1.2,13.94),Vector3(.028,2.4,.031))
		b.box(k.enamel,Vector3(x+side*1.531,1.193,14.024),Vector3(.027,2.385,.009))
	b.box(seal,Vector3(x,.026,13.913),Vector3(3.019,.049,.061))
	for row in 4:
		var y := .327 + row*.581
		b.bbox(k.garage_door,Vector3(x,y,13.903),Vector3(3.015,.578,.046),Basis.IDENTITY,DRESS,.005)
		for col in 4:
			var c := Vector3(x+(col-1.5)*.72,y,13.926)
			if row == 3:
				b.bbox(k.enamel,c,Vector3(.577,.331,.021),Basis.IDENTITY,DRESS,.007)
				b.box(iron,c+OUT*.012,Vector3(.52,.273,.01))
				b.box(pane,c+OUT*.017,Vector3(.503,.256,.006))
				b.box(k.trim,c+OUT*.023,Vector3(.027,.268,.022))
				b.box(k.trim,c+OUT*.023,Vector3(.52,.027,.022))
			else:
				# Two stepped profiles around each embossed door panel.
				b.bbox(k.garage_door,c,Vector3(.652,.435,.028),Basis.IDENTITY,FASCIA,.012)
				b.bbox(k.garage_door,c+OUT*.013,Vector3(.633,.413,.019),Basis.IDENTITY,DRESS,.008)
				b.bbox(k.garage_door,c+OUT*.023,Vector3(.549,.316,.035),Basis.IDENTITY,DRESS,.015)
				b.bbox(k.garage_door,c+OUT*.037,Vector3(.517,.285,.016),Basis.IDENTITY,Color.WHITE,.007)
	# Key escutcheon and pull.
	var axis := Basis(RIGHT,PI*.5)
	b.cylinder(zinc,Vector3(x,.80,13.925),.03,.043,18,axis)
	b.box(iron,Vector3(x,.80,13.971),Vector3(.009,.022,.008))
	for s: float in [-1.,1.]:
		b.cylinder(zinc,Vector3(x+s*.048,.282,13.933),.012,.064,10,axis)
	b.bbox(zinc,Vector3(x,.282,13.997),Vector3(.117,.024,.024),Basis.IDENTITY,Color.WHITE,.006)
	# Projecting soldier course, with pale central keystone and hand-set joints.
	b.box(cement,Vector3(x,2.589,14.007),Vector3(3.266,.24,.017))
	for i in 35:
		if i in [16,17,18]: continue
		b.uv_rot = true
		b.bbox(k.brick,Vector3(x+(i-17)*.093,2.59,14.013),Vector3(.086,.239,.032),Basis.IDENTITY,Color.WHITE,.003)
		b.uv_rot = false
	b.bbox(stone,Vector3(x,2.621,14.04),Vector3(.267,.309,.087),Basis.IDENTITY,Color.WHITE,.007)


func _shed() -> void:
	var x0 := -7.32
	var x1 := .75
	var low := Vector3(x0,3.028,14.711)
	var high := Vector3(x0,3.451,13.995)
	var run := RIGHT*(x1-x0)
	b.quad(k.roof, low,low+run,high+run,high,UP,SLATES)
	b.quad(k.soffit,low-UP*.14,low+run-UP*.14,high+run-UP*.56,high-UP*.56,-UP,FASCIA)
	for off: Vector3 in [Vector3.ZERO,run]:
		b.tri(k.trim,low+off,high+off,high+off-UP*.56,off-run*.5,FASCIA)
		b.tri(k.trim,low+off,low+off-UP*.14,high+off-UP*.56,off-run*.5,FASCIA)
		b.beam(flashing,low+off,high+off,.045,.046)
	b.beam(k.soffit,low-UP*.072,low+run-UP*.072,.073,.144)
	b.beam(flashing,low,low+run,.082,.04)
	b.beam(zinc,high-UP*.01,high+run-UP*.01,.047,.113)
	_gutter(low,low+run, OUT)


func _plate(point: Vector3, scale: float) -> void:
	var face := Basis(RIGHT, PI*.5)
	var porcelain := Mats.solid(Color("e9dfc2"), .39, .19)
	for ring in [[.253,.038,bronze],[.238,.056,brass],[.228,.061,iron]]:
		b.cylinder(ring[2],point - OUT*.027,ring[0]*scale,ring[1],48,face.scaled(Vector3(1.,.557,1.)))
	for side: float in [-1.,1.]:
		var pin := point+Vector3(.202*side*scale,0,.034)
		b.cylinder(brass,pin,.009,.004,12,face)
		b.box(iron,pin + OUT*.004,Vector3(.012,.002,.001))
	var glyphs := TextMesh.new()
	glyphs.text = "238"
	glyphs.font_size = 72
	glyphs.pixel_size = .00242*scale
	glyphs.depth = .008
	var arrays := glyphs.get_mesh_arrays()
	var mid := glyphs.get_aabb().get_center()
	b.append_arrays(porcelain,arrays,Transform3D(Basis.IDENTITY,point + OUT*.038 - mid))

func _blind(x: float, count: int) -> void:
	var top := Vector3(x,5.456,13.801)
	var paint := Mats.solid(Color("ded8c9"),.58,.16)
	b.bbox(k.enamel,top,Vector3(1.695,.072,.074),Basis.IDENTITY,DRESS,.006)
	for i in count:
		b.box(paint,top-Vector3(0,.05+.034*i,0),Vector3(1.68,.004,.049),Basis(RIGHT,.625))
	b.box(k.enamel,top-Vector3(0,.058+.034*count,0),Vector3(1.68,.023,.045))
	for dx: float in [-.741,0.,.741]:
		var h := .057+.034*count
		b.box(paint,top+Vector3(dx,-h*.5,-.023),Vector3(.005,h,.003))
	b.cylinder(brass,top+Vector3(.797,-.835,-.045),.003,.835,7)
	b.cylinder(bronze,top+Vector3(.797,-.865,-.045),.01,.034,12)


func _porch(root: Node3D) -> void:
	b.collide = true
	b.box(k.brick,Vector3(3.795,.203,14.896),Vector3(6.17,.41,1.758))
	b.box(k.foundation,Vector3(3.795,.451,14.897),Vector3(6.23,.098,1.806))
	b.collide = false
	# A separate convex ramp allows a continuous walk over the nosings.
	var slope := StaticBody3D.new()
	slope.name = "HelenFrontSteps"
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var run := Vector2(.966,.54)
	shape.size = Vector3(2.298,.048,run.length())
	hit.shape = shape
	hit.rotation.x = run.angle()
	hit.position = Vector3(ENTRY,.25,16.25) - hit.transform.basis.y*.024
	slope.add_child(hit)
	root.add_child(slope)
	for step in 4:
		var edge := 15.8 + .3*step
		var height := .5 - .125*step
		var center := 3.795 if step == 0 else ENTRY
		var width := 6.24 if step == 0 else 2.30
		if step:
			b.box(k.foundation,Vector3(center,(height-.061)*.5,edge-.15),Vector3(width-.048,height-.061,.304))
		var n := 8 if step == 0 else 3
		var span := width/n
		for i in n:
			var at := center + (i-(n-1)*.5)*span
			b.bbox(stone,Vector3(at,height-.03,edge-.131),Vector3(span-.003,.066,.34),Basis.IDENTITY,Color.WHITE,.004)
		b.box(seal,Vector3(center,height-.065,edge-.011),Vector3(width-.046,.009,.018))
	# Cold joint in the concrete landing and rainwater rebate.
	for x: float in [1.53, 3.79, 5.78]:
		b.box(cement,Vector3(x,.5,14.75),Vector3(.006,.0014,1.49))
	b.box(k.foundation,Vector3(3.795,.483,14.007),Vector3(6.23,.024,.037))
	for x: float in [1.012,3.844,6.626]:
		_column(x)
	_rail(Vector3(3.844,0,15.562),Vector3(6.626,0,15.562))
	for x: float in [1.012,6.626]:
		_rail(Vector3(x,0,15.562),Vector3(x,0,14.014),true)


func _column(x: float) -> void:
	var foot := Vector3(x,.5,15.562)
	b.collide = true
	b.box(k.trim,foot+UP*.068,Vector3(.363,.136,.363))
	b.cylinder(k.trim,foot+UP*.12,.143,2.36,24,Basis.IDENTITY,DRESS,true,true,.127)
	b.collide = false
	# Turned Tuscan bases and capital bands.
	for band in [[.123,.178,.049,.178],[.172,.178,.052,.152],[.225,.151,.025,.151],
			[2.33,.138,.026,.138],[2.42,.13,.044,.165],[2.46,.17,.024,.17]]:
		b.cylinder(k.trim,foot+UP*band[0],band[1],band[2],28,Basis.IDENTITY,DRESS,true,true,band[3])
	b.bbox(k.trim,foot+UP*2.507,Vector3(.36,.069,.36),Basis.IDENTITY,DRESS,.008)


func _rail(a: Vector3, z: Vector3, wall_end := false) -> void:
	# Socket the three rails into the tapered columns. The short returns
	# terminate on mounting blocks against the outer brick face at z=14.
	var direction := a.direction_to(z)
	a += direction*.125
	if wall_end:
		b.bbox(k.trim,z+UP*1.373,Vector3(.126,.125,.032),Basis.IDENTITY,DRESS,.004)
		b.bbox(k.trim,z+UP*.61,Vector3(.096,.083,.032),Basis.IDENTITY,DRESS,.004)
	else:
		z -= direction*.125
	var length := a.distance_to(z)
	var count := ceili(length/.127)
	b.collide = true
	b.beam(k.trim,a+UP*1.365,z+UP*1.365,.085,.057)
	b.beam(k.trim,a+UP*.61,z+UP*.61,.063,.048)
	b.collide = false
	b.beam(k.enamel,a+UP*1.40,z+UP*1.40,.096,.022)
	for j in range(1,count):
		var p := a.lerp(z,float(j)/count)
		b.box(k.trim, p+UP*.985,Vector3(.035,.735,.035))
		b.box(k.enamel, p+UP*1.251,Vector3(.042,.044,.042))
		b.box(k.enamel, p+UP*.723,Vector3(.042,.041,.042))


func _pediment() -> void:
	# A pitched pediment with a short rear hip to clear the first-floor sash.
	var p := Vector3(3.814,3.348,16.061)
	var peak := p + UP*1.227
	var inner := peak - OUT*.645
	var back := p - OUT*2.083
	var half := 3.247
	b.box(k.soffit,Vector3(p.x,3.237,14.986),Vector3(6.422,.19,2.003))
	b.box(k.trim,Vector3(p.x,3.085,15.562),Vector3(6.26,.141,.295))
	b.box(k.enamel,Vector3(p.x,3.035,15.562),Vector3(6.278,.053,.336))
	b.tri(k.trim,p-RIGHT*half,p+RIGHT*half,peak,OUT)
	b.tri(k.roof,back-RIGHT*half,back+RIGHT*half,inner,UP,SLATES)
	b.beam(k.trim,p-RIGHT*half-UP*.204,p+RIGHT*half-UP*.204,.216,.248,DRESS)
	b.beam(k.enamel,p-RIGHT*half-UP*.068+OUT*.056,p+RIGHT*half-UP*.068+OUT*.056,.155,.073)
	# Radial fan motif and mitred stepped rake mouldings.
	for i in range(-7,8):
		var d := Vector3(sin(i*.187),cos(i*.187),0)
		var pivot := p - UP*.019 + OUT*.012
		var length := 1.107/(absf(d.x)*1.227/half + d.y)
		b.beam(k.enamel,pivot+d*.147,pivot+d*length,.032,.029)
	b.cylinder(k.enamel,p+OUT*.003,.165,.042,32,Basis(RIGHT,PI*.5))
	for sign_x: float in [-1.,1.]:
		var end := p + RIGHT*half*sign_x
		var start := back + RIGHT*half*sign_x
		b.quad(k.roof,end,peak,inner,start,UP,SLATES)
		b.beam(flashing,start,inner,.091,.05)
		b.beam(k.trim,start-UP*.168,end-UP*.168,.159,.314,DRESS)
		b.beam(k.trim,peak+OUT*.065-UP*.075,end+OUT*.065-UP*.075,.16,.168,DRESS)
		b.beam(k.soffit,peak+OUT*.072-UP*.167,end+OUT*.072-UP*.167,.084,.051)
		b.beam(flashing,peak+OUT*.08,end+OUT*.08,.172,.046)
		b.beam(k.trim,end-UP*.207-RIGHT*sign_x*.421,end-UP*.207+RIGHT*sign_x*.052,.249,.196)
		_gutter(start,end,RIGHT*sign_x)
	b.beam(flashing,peak,inner,.099,.064)
	b.beam(zinc,back-RIGHT*half,back+RIGHT*half,.057,.112)
	for i in range(1,26):
		var u := i/26.
		var at := p.x + (u-.5)*6.375
		b.box(k.enamel,Vector3(at,3.141,14.923),Vector3(.007,.005,1.839))


func _lights() -> void:
	var front := Basis(RIGHT,PI*.5)
	# Cast-back sconce and a flush-mounted ceiling fixture.
	var loc := Vector3(3.92,2.13,14.18)
	b.cylinder(bronze,loc-OUT*.18,.095,.043,20,front)
	b.beam(iron,loc-OUT*.15,loc-OUT*.04,.045,.044)
	b.cylinder(opal,loc-UP*.104,.081,.208,8,Basis.IDENTITY,Color.WHITE,true,false,.098)
	for i in 8:
		var radial := Vector3(cos(i*PI/4.),0,sin(i*PI/4.))
		b.beam(iron,loc-UP*.11+radial*.081,loc+UP*.11+radial*.099,.013,.013)
	for spec in [[-.176,.037,.067,.088],[-.114,.089,.021,.09],[.098,.12,.025,.12],
			[.123,.12,.079,.036],[.202,.02,.03,.02]]:
		b.cylinder(bronze, loc+UP*spec[0],spec[1],spec[2],8,Basis.IDENTITY,Color.WHITE,true,false,spec[3])
	var mid := Vector3(ENTRY,3.09,14.90)
	b.cylinder(bronze,mid,.165,.064,32)
	b.cylinder(opal,mid-UP*.062,.082,.062,32,Basis.IDENTITY,Color.WHITE,true,true,.149)
	b.cylinder(brass,mid-UP*.071,.023,.016,12)
	var bell := Vector3(3.568,1.62,14.022)
	b.bbox(bronze,bell,Vector3(.071,.156,.049),Basis.IDENTITY,Color.WHITE,.008)
	b.cylinder(brass,bell+OUT*.024,.022,.008,18,front)
	b.cylinder(opal,bell+OUT*.032,.015,.004,18,front)
	for side: float in [-1.,1.]:
		b.cylinder(brass,bell+OUT*.024+UP*side*.055,.004,.004,8,front)

func _gutter(a: Vector3, z: Vector3, outside: Vector3) -> void:
	var lip := outside*.131 - UP*.053
	b.beam(zinc,a+outside*.094-UP*.118,z+outside*.094-UP*.118,.138,.015)
	b.beam(iron,a+outside*.097-UP*.099,z+outside*.097-UP*.099,.112,.014)
	b.beam(k.soffit,a+lip-UP*.017,z+lip-UP*.017,.054,.088,FASCIA)
	b.beam(k.trim,a+lip+UP*.027,z+lip+UP*.027,.093,.029,FASCIA)
	var count := ceili(a.distance_to(z)/2.9)
	for idx in range(1,count):
		var at := a.lerp(z,float(idx)/count)
		b.beam(zinc,at+outside*.163-UP*.129,at+outside*.163-UP*.026,.021,.024)


func _downspout(xsign: float, z: float, narrow_lane: bool) -> void:
	var elbow := Vector3(xsign*7.538,5.899,z)
	var pipe := Vector3(xsign*7.077,5.432,z)
	var toe := Vector3(pipe.x,.235,z)
	b.beam(zinc,elbow+UP*.076,elbow-UP*.12,.09,.081)
	b.beam(zinc,elbow-UP*.106,pipe,.09,.081)
	b.beam(zinc,pipe+UP*.009,toe,.089,.081)
	for pos_y: float in [5.15,3.1,.66,.21]:
		var at := Vector3(pipe.x,pos_y,z)
		b.box(iron,at,Vector3(.099,.045,.103))
		b.box(zinc,at-RIGHT*xsign*.062,Vector3(.039,.042,.159))
	if narrow_lane:
		# Aim along the two splash channels instead of crossing the stones.
		var along := OUT * signf(z)
		var end := toe - RIGHT*.058 - UP*.067 + along*.134
		b.beam(zinc,toe,end,.081,.087)
		b.beam(zinc,end-along*.021,end+along*.132,.089,.081)
		b.box(seal,end+along*.133,Vector3(.074,.067,.004))
		return
	var outlet := toe + RIGHT*xsign*.228 - UP*.139
	b.beam(zinc,toe,outlet,.081,.087)
	b.beam(zinc,outlet-RIGHT*xsign*.022,outlet+RIGHT*xsign*.293,.089,.081)
	b.box(seal,outlet+RIGHT*xsign*.294,Vector3(.004,.067,.074))
	b.bbox(k.foundation,outlet+RIGHT*xsign*.316-UP*.071,Vector3(.713,.055,.273),Basis(RIGHT,0.),Color.WHITE,.009)


func _roof(has_lane: bool) -> void:
	# Four intersecting planes. UVs are metric so slate courses follow each eave.
	var peak0 := Vector3(0,9.39,5.)
	var peak1 := Vector3(0,9.39,7.)
	b.beam(flashing,peak0,peak1,.145,.074)
	for sign_z: float in [-1.,1.]:
		var corner := Vector3(-7.46,6.03,6.+sign_z*8.46)
		var across := corner+RIGHT*14.92
		var peak := peak0 if sign_z < 0. else peak1
		b.tri(k.roof,corner,across,peak,UP,SLATES)
		b.beam(flashing,corner,peak,.128,.062)
		b.beam(flashing,across,peak,.128,.062)
		_eaves(corner,across,OUT*sign_z)
		var front := Vector3(sign_z*7.46,6.03,14.46)
		var rear := Vector3(front.x,6.03,-2.46)
		b.quad(k.roof,front,rear,peak0,peak1,UP,SLATES)
		_eaves(front,rear,RIGHT*sign_z)
		_downspout(sign_z,13.576,has_lane and sign_z<0.)
		_downspout(sign_z,-1.574,has_lane and sign_z<0.)
	for x: float in [-2.045,2.045]:
		_dormer(x)
	# Dark ridge vents and rubber boots on the rear pitch.
	for point: Vector2 in [Vector2(-4.07,.57),Vector2(1.82,.86),Vector2(4.28,.27)]:
		var base := Vector3(point.x,6.03+(point.y+2.46)*3.36/7.46,point.y)
		b.box(flashing,base,Vector3(.38,.044,.43),Basis(RIGHT,-.423))
		b.cylinder(seal,base-UP*.06,.131,.196,16,Basis.IDENTITY,Color.WHITE,true,true,.073)
		b.cylinder(zinc,base+UP*.122,.068,.327,16)
		b.cylinder(iron,base+UP*.444,.076,.054,18)
		b.cylinder(zinc,base+UP*.493,.105,.042,18,Basis.IDENTITY,Color.WHITE,true,true,.037)


func _eaves(a: Vector3, z: Vector3, outside: Vector3) -> void:
	b.beam(k.soffit,a-UP*.132-outside*.243,z-UP*.132-outside*.243,.488,.081,FASCIA)
	b.beam(k.trim,a-UP*.094,z-UP*.094,.049,.192,DRESS)
	b.beam(k.trim,a-UP*.178-outside*.442,z-UP*.178-outside*.442,.057,.061,DRESS)
	b.beam(flashing,a,z,.089,.041)
	_gutter(a,z,outside)


func _dormer(x: float) -> void:
	# The base of each projecting light sits inside the main slope. The cheek
	# returns and small hipped roof terminate below that same slope behind it.
	var p := Vector3(x,7.397,12.926)
	b.box(k.trim,p-OUT*1.659,Vector3(1.957,1.373,3.317))
	b.box(k.soffit,p-OUT*1.71+UP*.583,Vector3(2.145,.166,3.66),Basis.IDENTITY,FASCIA)
	b.bbox(k.trim,p-UP*.586,Vector3(2.047,.113,.131),Basis.IDENTITY,DRESS,.005)
	b.box(flashing,p-UP*.657,Vector3(2.11,.055,.231))
	b.box(seal,p+OUT*.008,Vector3(1.567,.943,.042))
	b.box(pane,p+OUT*.033,Vector3(1.518,.898,.018))
	for side: float in [-1.,1.]:
		b.box(k.trim,p+Vector3(side*.824,0,.038),Vector3(.116,1.095,.117))
		b.box(k.trim,p+Vector3(0,side*.503,.035),Vector3(1.61,.114,.119))
		b.box(k.enamel,p+Vector3(side*.38,0,.042),Vector3(.021,.9,.033))
		b.box(k.enamel,p+Vector3(0,side*.147,.042),Vector3(1.54,.021,.033))
		for r in 7:
			var y := -.5 + .152*r
			b.box(k.soffit,p+Vector3(.978*side,y,-1.479),Vector3(.027,.164,2.953),Basis(OUT,.087*side),DRESS)
	b.box(k.trim,p+OUT*.051,Vector3(.069,.928,.065))
	var ridge := p + Vector3(0,1.061,-.983)
	var rear := ridge - OUT*3.03
	var l := p + Vector3(-1.145,.644,.188)
	var rgt := p + Vector3(1.145,.644,.188)
	b.tri(k.roof,l,rgt,ridge,UP,SLATES)
	b.beam(flashing,ridge,rear,.12,.051)
	b.beam(k.trim,l-UP*.056,rgt-UP*.056,.076,.118)
	b.beam(flashing,l,rgt,.086,.03)
	for side: Vector3 in [l,rgt]:
		var tail := side - OUT*4.196
		b.quad(k.roof,side,tail,rear,ridge,UP,SLATES)
		b.beam(flashing,side,ridge,.092,.042)
		b.beam(k.trim,side-UP*.061,tail-UP*.061,.071,.134)
		b.beam(flashing,side,tail,.087,.034)
