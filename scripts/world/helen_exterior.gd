extends RefCounted
## Street elevation, Helen Avenue. World-axis units in metres. The garage doors
## are static. Only HeroHouse places hinged leaves in the front opening.

const Plan := preload("res://scripts/world/helen_plan.gd")
const WINDOW_X := Plan.WINDOWS
const GARAGES := Plan.GARAGES
const ENTRY := Plan.ENTRY
const PIER := -.86             # brick between the garage doors
const SIDE := ENTRY+1.46       # lamp and number to the right of the door
const POSTS := [2.06,4.80,6.626]
const DECK := Vector2(1.80,6.88) # west and east edge of the porch
const DRESS := Color("f0eee6")
const FASCIA := Color("c6c1b7")
const SLATES := Color("5d5f64")
const Houses := preload("res://scripts/world/street_houses.gd")
const OUT := Vector3.BACK
const UP := Vector3.UP
const RIGHT := Vector3.RIGHT

var k: HouseKit
var b: MeshBuilder
var stone := Houses.cast(Color("b9ae97"), "brushed_concrete_03", 1.5, {"normal":.6,"stains":.5,"drips":.6,"cracks":.35})
var seal := Mats.solid(Color("373531"), .82)
var iron := Mats.solid(Color("3c3b36"), .43, .58)
var zinc := Mats.solid(Color("797a77"), .47, .53)
var brass := Mats.solid(Color("b9975c"), .39, .61)
var bronze := Mats.solid(Color("52463d"), .43, .47)
var pane := Mats.solid(Color("1d252b"), .115, .48, {"clearcoat": .46})
var opal := Mats.solid(Color("ffdec2"), .32, .07, {"emit":Color("ffbe78"), "energy":3.4})
var flashing := Mats.solid(Color("34373a"), .57, .39)
var cement := Mats.solid(Color("918779"), .93)
var ends: Material = preload("res://scripts/world/helen_bay.gd").masonry(true)
var drip := Mats.shader_mat("res://shaders/street_drip.gdshader", {"weather":Mats.tex("res://assets/wear/weather.png")})
var rng := RandomNumberGenerator.new()
var ends_stone := Houses.cast(Color("8d8370"),"concrete_pavement",1.1,{"normal":.9,"stains":.7,"drips":.8,"damp":.8,"cracks":.4})


func build(root: Node3D, kit: HouseKit) -> void:
	k = kit
	b = k.b
	var old_bevel := b.bevel
	var old_collision := b.collide
	b.bevel = 0.
	rng.seed = 238
	_front_wall()
	b.collide = false
	for x in GARAGES:
		_garage(x)
	_shed()
	_porch(root)
	_pediment()
	_lights()
	_plate(Vector3(PIER, 2.44, 14.026), .85)
	_plate(Vector3(SIDE, 1.715, 14.026), 1.)
	_aerials()
	_weathering()
	_planter(root,Vector3(ENTRY-1.47,.016,16.42),1.)
	_planter(root,Vector3(ENTRY+1.53,.016,16.42),.93)
	_roof(root.has_node("WestPassage"))
	b.collide = old_collision
	b.bevel = old_bevel


func _front_wall() -> void:
	var outside := [k.brick, Color.WHITE, false]
	var inside := [Mats.painted_wall(), Color.WHITE, false]
	var openings := []
	for x: float in GARAGES:
		openings.append({"s0":x-Plan.LEAF*.5-Plan.SKIN,"s1":x+Plan.LEAF*.5-Plan.SKIN,"y0":0.,"y1":Plan.LIFT})
	openings.append({"s0":ENTRY-.95-Plan.SKIN,"s1":ENTRY+.95-Plan.SKIN,"y0":.5,"y1":2.56})
	b.collide = true
	k.wall(Vector2(Plan.SKIN,13.9), Vector2(7,13.9), 0., 3.2, .2, openings, outside, inside, k.enamel)
	openings.clear()
	for x: float in WINDOW_X:
		openings.append({"s0":x-.88-Plan.SKIN,"s1":x+.88-Plan.SKIN,"y0":3.89,"y1":5.51})
	k.wall(Vector2(Plan.SKIN,13.9), Vector2(7,13.9), 3.2, 5.98, .2, openings, outside, inside, k.enamel)
	b.collide = false
	for floor_y: float in [.5,3.2]:
		var floor_spans := [[Plan.HALL,ENTRY-1.025],[ENTRY+1.025,6.8]] if floor_y < 1. else [[Plan.WEST,6.8]]
		for span in floor_spans:
			k._moulding(Vector3(span[0],floor_y,13.8),RIGHT*(span[1]-span[0]),UP,-OUT,HouseKit.BASE)
		var start := Plan.HALL if floor_y < 1. else Plan.WEST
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
		_lintel(x, 5.745, 2.17, .225)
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
	var high := Plan.LIFT
	var half := Plan.LEAF*.5
	var s := Plan.LEAF/3.08
	b.box(seal,Vector3(x,high*.5,13.843),Vector3(Plan.LEAF,high,.079))
	b.collide = false
	b.bbox(k.trim,Vector3(x,high+.027,13.989),Vector3(Plan.LEAF+.138,.096,.073),Basis.IDENTITY,DRESS,.006)
	for side: float in [-1.,1.]:
		b.bbox(k.trim,Vector3(x+side*(half+.022),high*.5,13.979),Vector3(.089,high+.004,.087),Basis.IDENTITY,DRESS,.004)
		b.box(seal,Vector3(x+side*(half-.030),high*.5,13.94),Vector3(.028,high+.01,.031))
		b.box(k.enamel,Vector3(x+side*(half-.009),high*.5,14.024),Vector3(.027,high-.005,.009))
	b.box(seal,Vector3(x,.026,13.913),Vector3(Plan.LEAF-.061,.049,.061))
	for row in 4:
		var pitch := (high-.066)/4.
		var y := .036+pitch*(row+.5)
		b.bbox(k.garage_door,Vector3(x,y,13.903),Vector3(Plan.LEAF-.065,pitch-.003,.046),Basis.IDENTITY,DRESS,.005)
		for col in 4:
			var c := Vector3(x+(col-1.5)*.72*s,y,13.926)
			if row == 3:
				b.bbox(k.enamel,c,Vector3(.577*s,.311,.021),Basis.IDENTITY,DRESS,.007)
				b.box(iron,c+OUT*.012,Vector3(.52*s,.253,.01))
				b.box(pane,c+OUT*.017,Vector3(.503*s,.236,.006))
				b.box(k.trim,c+OUT*.023,Vector3(.023,.248,.022))
				b.box(k.trim,c+OUT*.023,Vector3(.52*s,.025,.022))
			else:
				# Two stepped profiles around each embossed door panel.
				b.bbox(k.garage_door,c,Vector3(.652*s,.390,.028),Basis.IDENTITY,FASCIA,.012)
				b.bbox(k.garage_door,c+OUT*.013,Vector3(.652*s-.019,.368,.019),Basis.IDENTITY,DRESS,.008)
				b.bbox(k.garage_door,c+OUT*.023,Vector3(.652*s-.093,.281,.035),Basis.IDENTITY,DRESS,.015)
				b.bbox(k.garage_door,c+OUT*.037,Vector3(.652*s-.125,.250,.016),Basis.IDENTITY,Color.WHITE,.007)
	# Key escutcheon and pull.
	var axis := Basis(RIGHT,PI*.5)
	b.cylinder(zinc,Vector3(x,.80,13.925),.03,.043,18,axis)
	b.box(iron,Vector3(x,.80,13.971),Vector3(.009,.022,.008))
	for d: float in [-1.,1.]:
		b.cylinder(zinc,Vector3(x+d*.048,.282,13.933),.012,.064,10,axis)
	b.bbox(zinc,Vector3(x,.282,13.997),Vector3(.117,.024,.024),Basis.IDENTITY,Color.WHITE,.006)
	# Projecting soldier course, with pale central keystone and hand-set joints.
	_lintel(x, high+.21, Plan.LEAF+.18, .245)


# Bricks on end, no two set exactly level, with a pale cast keystone.
func _lintel(x: float, y: float, width: float, tall: float) -> void:
	b.box(cement,Vector3(x,y,14.003),Vector3(width,tall,.012),Basis.IDENTITY,Color.WHITE,["nz"])
	var count := roundi(width/.0795)
	for i in count:
		var s := (i-(count-1)*.5)*width/count
		if absf(s) < .125: continue
		b.bbox(ends,Vector3(x+s,y+rng.randf_range(-.003,.003),14.012+rng.randf_range(0.,.005)),Vector3(width/count-.0095,tall-.006,.034),Basis(OUT,rng.randf_range(-.009,.009)),Color(rng.randf(),1,1),.003)
	b.bbox(stone,Vector3(x,y+.024,14.036),Vector3(.225,tall+.075,.088),Basis.IDENTITY,Color.WHITE,.010)


# Two offset dishes on the pier between the garage and the porch.
func _aerials() -> void:
	for spec in [[Vector3(1.72,2.43,14.36),Vector3(-.58,.60,.62)],[Vector3(1.69,1.70,14.33),Vector3(-.40,.66,.68)]]:
		var at: Vector3 = spec[0]
		var foot := Vector3(at.x,at.y-.10,14.012)
		b.bbox(zinc,foot,Vector3(.085,.21,.014),Basis.IDENTITY,Color.WHITE,.004)
		b.cylinder(zinc,foot,.019,.20,10,Basis(RIGHT,PI*.5))
		b.cylinder(zinc,foot+OUT*.20-UP*.02,.019,.16,10)
		for s: float in [-1.,1.]: b.cylinder(iron,foot+UP*s*.075+OUT*.006,.008,.008,6,Basis(RIGHT,PI*.5))
		Houses.dish(b,at,spec[1])
		# Coax down the mortar joint, clipped, with a drip loop.
		var last := foot+Vector3(.03,-.03,.05)
		for i in range(1,12):
			var u := i/11.
			var p := foot+Vector3(.03+.10*sin(u*PI*.5),-.05-u*(at.y-1.42),.012+.06*pow(1.-u,3.))
			b.beam(seal,last,p,.007,.007)
			last = p
		b.beam(seal,last,Vector3(last.x,.34,14.012),.007,.007)
	b.bbox(zinc,Vector3(1.80,.98,14.03),Vector3(.13,.19,.055),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(iron,Vector3(1.80,.30,14.04),Vector3(.09,.13,.07),Basis.IDENTITY,Color.WHITE,.01)


func _stain(top: Vector3, width: float, fall: float, strength: float) -> void:
	var o := Vector3(top.x,top.y,14.005)
	var half := RIGHT*width*.5
	b.quad(drip,o-half,o+half,o+half-UP*fall,o-half-UP*fall,OUT,Color(strength,0,0),
			PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]))


# Where water leaves a sill, a bracket or the skirt flashing it marks the wall.
func _weathering() -> void:
	for x: float in WINDOW_X:
		_stain(Vector3(x-.86,3.80,0),.42,.66,1.)
		_stain(Vector3(x+.83,3.80,0),.47,.70,1.)
		_stain(Vector3(x,3.79,0),1.6,.42,.45)
	_stain(Vector3(1.72,2.24,0),.20,1.3,.8)
	_stain(Vector3(PIER,2.30,0),.28,1.5,.55)
	_stain(Vector3(SIDE,1.60,0),.36,.85,.6)
	_stain(Vector3(-3.25,2.95,0),.28,2.4,.7)
	_stain(Vector3(1.55,2.95,0),.30,2.1,.5)
	for x: float in [-3.0,-.75,1.9,6.0]: _stain(Vector3(x,5.83,0),.9,1.6,.55)
	# Foundation line above the driveway: splash and road salt.
	for span in [[-3.38,-3.12],[-1.00,-.72],[1.44,1.80]]:
		b.box(stone,Vector3((span[0]+span[1])*.5,.075,14.004),Vector3(span[1]-span[0],.15,.012),Basis.IDENTITY,Color(.72,.70,.68),["nz"])


# Cast urn with clipped box and frost-bitten chrysanthemums.
func _planter(root: Node3D, at: Vector3, size: float) -> void:
	var cast := Houses.cast(Color("8a8375"),"brushed_concrete_03",.8,{"normal":.8,"stains":.8,"drips":.6,"cracks":.5})
	var soil := Mats.solid(Color("241a12"),.96)
	var leaf := Mats.solid(Color.WHITE,.62,0.,{"vcol":true,"double":true})
	var profile := [[.0,.165],[.035,.170],[.05,.120],[.085,.095],[.12,.110],[.16,.185],[.26,.232],[.36,.238],[.375,.262],[.41,.266],[.42,.240]]
	for i in profile.size()-1:
		var y0: float = profile[i][0]*size
		var y1: float = profile[i+1][0]*size
		b.cylinder(cast,at+UP*y0,profile[i][1]*size,maxf(.001,y1-y0),24,Basis.IDENTITY,Color.WHITE,false,true,profile[i+1][1]*size)
	b.cylinder(soil,at+UP*.34*size,.236*size,.045*size,20)
	var heart := at+UP*.56*size
	for i in 620:
		var d := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		if d.y < -.35: continue
		var p := heart+d*Vector3(.25,.235,.25)*size*rng.randf_range(.72,1.06)
		var u := d.cross(Vector3(rng.randf(),rng.randf(),rng.randf())).normalized()*.013*size
		var v := (d+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*.45).normalized()*.040*size
		b.quad(leaf,p-u*.4,p+v*.5-u,p+v,p+v*.5+u,d,Color("2f3d22").lerp(Color("57592f"),rng.randf()).darkened(rng.randf_range(0.,.4)))
	for i in 46:
		var a := rng.randf()*TAU
		var p := at+Vector3(cos(a)*rng.randf_range(.15,.29),rng.randf_range(.43,.58),sin(a)*rng.randf_range(.15,.29))*size
		var hue := Color("7c3f1c").lerp(Color("b0662a"),rng.randf())
		for k in 7:
			var r := Vector3(cos(k*TAU/7.+a),.35,sin(k*TAU/7.+a))
			b.tri(leaf,p,p+r*.024+UP*.004,p+r.rotated(UP,.75)*.024,UP,hue.darkened(rng.randf_range(0.,.45)))
	var body := StaticBody3D.new()
	body.name = "PorchUrn"
	var cs := CollisionShape3D.new()
	var bounds := CylinderShape3D.new()
	bounds.radius = .25*size
	bounds.height = .8*size
	cs.shape = bounds
	cs.position = at+UP*.4*size
	body.add_child(cs)
	root.add_child(body)


func _shed() -> void:
	var x0 := Plan.SKIN-.32
	var x1 := 1.93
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
	var mid := (DECK.x+DECK.y)*.5
	var wide := DECK.y-DECK.x
	b.box(k.brick,Vector3(mid,.203,14.896),Vector3(wide,.41,1.758))
	b.box(k.foundation,Vector3(mid,.451,14.897),Vector3(wide+.06,.098,1.806))
	b.collide = false
	# A separate convex ramp allows a continuous walk over the nosings.
	var slope := StaticBody3D.new()
	slope.name = "HelenFrontSteps"
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var run := Vector2(1.10,.54)
	shape.size = Vector3(2.298,.048,run.length())
	hit.shape = shape
	hit.rotation.x = run.angle()
	hit.position = Vector3(ENTRY,.25,16.34) - hit.transform.basis.y*.024
	slope.add_child(hit)
	root.add_child(slope)
	# Limestone landing edge in eight lengths, then three curved steps.
	var span := (wide+.07)/8.
	for i in 8:
		var at := mid + (i-3.5)*span
		b.bbox(stone,Vector3(at,.47,15.669+rng.randf_range(-.002,.002)),Vector3(span-.004,.066,.34),Basis.IDENTITY,Color.WHITE.darkened(rng.randf_range(0.,.10)),.006)
	b.box(seal,Vector3(mid,.435,15.789),Vector3(wide+.024,.009,.018))
	for step in [3,2,1]: _bowed(.5-.125*step,15.78+.3*step,1.13+.12*step,.20)
	# Cold joint in the concrete landing and rainwater rebate.
	for x: float in [2.42, 4.38, 5.72]:
		b.box(cement,Vector3(x,.5,14.75),Vector3(.006,.0014,1.49))
	b.box(k.foundation,Vector3(mid,.483,14.007),Vector3(wide+.06,.024,.037))
	for x: float in POSTS:
		_column(x)
	_rail(Vector3(POSTS[1],0,15.562),Vector3(POSTS[2],0,15.562))
	for x: float in [POSTS[0],POSTS[2]]:
		_rail(Vector3(x,0,15.562),Vector3(x,0,14.014),true)


# One step with a bowed nosing: rounded lip, recessed riser, three stones.
func _bowed(top: float, edge: float, half: float, bow: float) -> void:
	const N := 24
	var back := 15.76
	var last := []
	for i in N+1:
		var u := i/float(N)*2.-1.
		var x := ENTRY+half*u
		var z := edge-bow*u*u
		var n := Vector3(2.*bow*u/half,0,1.).normalized()
		var lip := Vector3(x,top,z)
		var here := [Vector3(x,top,back),lip-n*.014,lip-UP*.014,lip-UP*.048,lip-UP*.058-n*.012,lip-UP*.060-n*.030,Vector3(x,0,z)-n*.030,n]
		if i:
			var joint := i in [9,17]
			var shade := Color.WHITE.darkened(.03+.05*absf(sin(float(int(i/8.01))*2.1+edge)))
			var gap := RIGHT*(.004 if joint else 0.)
			var facing: Vector3 = (here[7]+last[7]).normalized()
			for k in 5:
				var hint: Vector3 = [UP,UP+facing,facing,facing-UP,-UP][k]
				b.quad(stone,last[k]+gap,here[k],here[k+1],last[k+1]+gap,hint,shade)
			b.quad(ends_stone,last[5],here[5],here[6],last[6],facing,Color(.86,.85,.83))
			if joint: b.quad(seal,last[0]-UP*.002,last[0]+gap*1.2-UP*.002,last[1]+gap*1.2-UP*.002,last[1]-UP*.002,UP)
		last = here
	for s: float in [-1.,1.]:
		var x := ENTRY+half*s
		b.quad(ends_stone,Vector3(x,0,back),Vector3(x,0,edge-bow),Vector3(x,top,edge-bow),Vector3(x,top,back),RIGHT*s)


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
	var p := Vector3(4.40,3.348,16.061)
	const RISE := 1.08
	var peak := p + UP*RISE
	var inner := peak - OUT*.645
	var back := p - OUT*2.083
	var half := 2.665
	b.box(k.soffit,Vector3(p.x,3.237,14.986),Vector3(half*2.-.072,.19,2.003))
	b.box(k.trim,Vector3(p.x,3.085,15.562),Vector3(half*2.-.234,.141,.295))
	b.box(k.enamel,Vector3(p.x,3.035,15.562),Vector3(half*2.-.216,.053,.336))
	b.tri(k.trim,p-RIGHT*half,p+RIGHT*half,peak,OUT)
	b.tri(k.roof,back-RIGHT*half,back+RIGHT*half,inner,UP,SLATES)
	b.beam(k.trim,p-RIGHT*half-UP*.204,p+RIGHT*half-UP*.204,.216,.248,DRESS)
	b.beam(k.enamel,p-RIGHT*half-UP*.068+OUT*.056,p+RIGHT*half-UP*.068+OUT*.056,.155,.073)
	# Radial fan motif and mitred stepped rake mouldings.
	for i in range(-7,8):
		var d := Vector3(sin(i*.187),cos(i*.187),0)
		var pivot := p - UP*.019 + OUT*.012
		var length := (RISE-.12)/(absf(d.x)*RISE/half + d.y)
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
		var at := p.x + (u-.5)*(half*2.-.12)
		b.box(k.enamel,Vector3(at,3.141,14.923),Vector3(.007,.005,1.839))


func _lights() -> void:
	# Cast-back sconces by the door and between the garage doors.
	_sconce(Vector3(SIDE,2.13,14.18))
	_sconce(Vector3(PIER,1.96,14.18))
	_ceiling_light()


func _sconce(loc: Vector3) -> void:
	var front := Basis(RIGHT,PI*.5)
	b.cylinder(bronze,loc-OUT*.18,.095,.043,20,front)
	b.beam(iron,loc-OUT*.15,loc-OUT*.04,.045,.044)
	b.cylinder(opal,loc-UP*.104,.081,.208,8,Basis.IDENTITY,Color.WHITE,true,false,.098)
	for i in 8:
		var radial := Vector3(cos(i*PI/4.),0,sin(i*PI/4.))
		b.beam(iron,loc-UP*.11+radial*.081,loc+UP*.11+radial*.099,.013,.013)
	for spec in [[-.176,.037,.067,.088],[-.114,.089,.021,.09],[.098,.12,.025,.12],
			[.123,.12,.079,.036],[.202,.02,.03,.02]]:
		b.cylinder(bronze, loc+UP*spec[0],spec[1],spec[2],8,Basis.IDENTITY,Color.WHITE,true,false,spec[3])


func _ceiling_light() -> void:
	var front := Basis(RIGHT,PI*.5)
	var mid := Vector3(ENTRY,3.09,14.90)
	b.cylinder(bronze,mid,.165,.064,32)
	b.cylinder(opal,mid-UP*.062,.082,.062,32,Basis.IDENTITY,Color.WHITE,true,true,.149)
	b.cylinder(brass,mid-UP*.071,.023,.016,12)
	var bell := Vector3(ENTRY+1.168,1.62,14.022)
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
	var skin := 7. if xsign > 0. else Plan.SKIN
	var elbow := Vector3(skin+xsign*.538,5.899,z)
	var pipe := Vector3(skin+xsign*.077,5.432,z)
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
	var mid := (Plan.SKIN+7.)*.5
	var half := (7.-Plan.SKIN)*.5+.46
	var peak0 := Vector3(mid,9.39,5.)
	var peak1 := Vector3(mid,9.39,7.)
	b.beam(flashing,peak0,peak1,.145,.074)
	for sign_z: float in [-1.,1.]:
		var corner := Vector3(mid-half,6.03,6.+sign_z*8.46)
		var across := corner+RIGHT*half*2.
		var peak := peak0 if sign_z < 0. else peak1
		b.tri(k.roof,corner,across,peak,UP,SLATES)
		b.beam(flashing,corner,peak,.128,.062)
		b.beam(flashing,across,peak,.128,.062)
		_eaves(corner,across,OUT*sign_z)
		var front := Vector3(mid+sign_z*half,6.03,14.46)
		var rear := Vector3(front.x,6.03,-2.46)
		b.quad(k.roof,front,rear,peak0,peak1,UP,SLATES)
		_eaves(front,rear,RIGHT*sign_z)
		_downspout(sign_z,13.576,has_lane and sign_z<0.)
		_downspout(sign_z,-1.574,has_lane and sign_z<0.)
	# The hips run closer together on this width. Narrow the dormers to match.
	for d: float in [-1.36,1.36]:
		b.xf = Transform3D(Basis.from_scale(Vector3(.84,1,1)),RIGHT*(mid+d)*.16)
		_dormer(mid+d)
	b.xf = Transform3D.IDENTITY
	# Dark ridge vents and rubber boots on the rear pitch.
	for point: Vector2 in [Vector2(-.92,.57),Vector2(2.30,.86),Vector2(4.28,.27)]:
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
