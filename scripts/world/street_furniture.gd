extends RefCounted
## Lamps, boxes, covers and signs along Helen Avenue, in district metres.
## The post tops and the curved arm follow the night photographs of the street.
## Exact positions are assumed at a normal 35 to 40 m spacing.

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SODIUM := Color("ff9a45")
const ROAD := -.13
## x, z of the foot, side of the road the arm points to, shadow, detail.
const LAMPS := [
	[-7.0,17.72,1.,true],[9.4,26.28,-1.,true],[35.4,17.72,1.,false],
	[-49.0,26.28,-1.,false],[-84.0,17.72,1.,false],[62.0,26.28,-1.,false],
	[96.0,17.72,1.,false],[-119.0,26.28,-1.,false],[124.0,26.28,-1.,false],
]

var b := MeshBuilder.new()
var heads := MeshBuilder.new()
var rng := RandomNumberGenerator.new()
var black := Mats.solid(Color("17181a"),.40,.42,{"clearcoat":.35})
var steel := Mats.solid(Color("7d807f"),.46,.55)
var dark := Mats.solid(Color("1b1b1b"),.7)
var globe := Mats.solid(Color("ffb066"),.35,0.,{"emit":Color("ff8a2e"),"energy":7.5})
var lens := Mats.solid(Color("8a7c66"),.18,0.,{"emit":Color("ff8d35"),"energy":1.15})
var far_glow := Mats.solid(Color("ffb066"),.35,0.,{"emit":Color("ff8a2e"),"energy":9.})
var pool := Mats.shader_mat("res://shaders/street_pool.gdshader")
var cement := Mats.aged("concrete_pavement",1.3,Color("a19e94"),{"stains":.6,"cracks":.4,"damp":.6})


func build(root: Node3D) -> void:
	rng.seed = 2210
	b.collide = false
	heads.collide = false
	for spec in LAMPS: _lamp(root,Vector3(spec[0],0,spec[1]),spec[2],spec[3])
	_mailboxes(Vector3(18.7,0,17.55))
	_transformer(Vector3(-16.55,0,14.9))
	_pedestal(Vector3(17.9,0,14.7))
	_stop(Vector3(24.45,0,13.4))
	for at in [[-4.7,22.55],[17.2,21.35],[-33.5,22.7],[28.7,15.2]]: _manhole(Vector3(at[0],ROAD,at[1]))
	for at in [[-21.9,18.71,1.],[-7.4,25.29,-1.],[21.6,25.29,-1.],[48.,18.71,1.]]: _basin(at[0],at[1],at[2])
	b.commit(root,"StreetFurniture",true).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var glass := heads.commit(root,"StreetLanterns",false)
	glass.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


# Cast base, fluted shaft, scrolled gooseneck and a six-sided lantern.
func _lamp(root: Node3D, foot: Vector3, dir: float, shadow: bool) -> void:
	b.xf = Transform3D(Basis.IDENTITY if dir > 0. else Basis(Y,PI),foot)
	heads.xf = b.xf
	b.cylinder(cement,-Y*.02,.24,.045,20)
	for ring in [[.02,.185,.07,.185],[.09,.165,.34,.120],[.43,.140,.05,.140],[.48,.110,.30,.082],[.78,.105,.035,.105]]:
		b.cylinder(black,Y*ring[0],ring[1],ring[2],16,Basis.IDENTITY,Color.WHITE,true,true,ring[3])
	for i in 4:
		var a := i*PI*.5+PI*.25
		b.cylinder(steel,Vector3(cos(a)*.155,.09,sin(a)*.155),.013,.03,6)
	b.box(black,Vector3(0,.27,-.147),Vector3(.10,.20,.02),Basis(X,.13))
	for i in 12:
		var a := i*TAU/12.
		var r := Vector3(cos(a),0,sin(a))
		b.beam(black,r*.066+Y*.81,r*.046+Y*4.55,.017,.017)
	b.cylinder(black,Y*.81,.064,3.80,14,Basis.IDENTITY,Color.WHITE,false,true,.044)
	for y: float in [2.35,4.56,4.72]: b.cylinder(black,Y*y,.075,.045,16)
	b.cylinder(black,Y*4.60,.043,.55,12)
	# Gooseneck: up, over and down, three quarters of an ellipse.
	var last := Vector3(0,5.12,0)
	for i in range(1,23):
		var u := i/22.
		var a := PI*u*1.03
		var p := Vector3(0,5.12+.62*sin(a),.56*(1.-cos(a)))
		_tube(last,p,.026)
		last = p
	var brace := Vector3(0,4.76,0)
	for i in range(1,12):
		var a := i/11.*PI*1.35
		var p := Vector3(0,4.76+.30*sin(a*.62)+i*.028,.30*(1.-cos(a*.74)))
		_tube(brace,p,.011)
		brace = p
	var c := last
	heads.cylinder(black,c-Y*.05,.040,.07,12)
	heads.cylinder(black,c-Y*.17,.205,.125,6,Basis.IDENTITY,Color.WHITE,true,false,.050)
	heads.cylinder(black,c-Y*.195,.218,.030,6,Basis.IDENTITY,Color.WHITE,true,false)
	heads.cylinder(lens,c-Y*.52,.115,.325,6,Basis.IDENTITY,Color.WHITE,false,false,.190)
	heads.cylinder(globe,c-Y*.44,.055,.21,10,Basis.IDENTITY,Color.WHITE,true,true,.055)
	for i in 6:
		var a := i*TAU/6.
		var r := Vector3(cos(a),0,sin(a))
		heads.beam(black,c-Y*.52+r*.119,c-Y*.19+r*.196,.016,.016)
	heads.cylinder(black,c-Y*.55,.122,.032,6,Basis.IDENTITY,Color.WHITE,true,false)
	heads.cylinder(black,c-Y*.60,.020,.05,8)
	var light := OmniLight3D.new()
	light.name = "Sodium"
	light.position = b.xf*(c-Y*.36)
	light.light_color = SODIUM
	light.light_energy = 15.
	light.omni_range = 25.
	light.omni_attenuation = 1.15
	light.light_size = .10
	light.light_specular = .55
	light.light_volumetric_fog_energy = .35
	light.shadow_enabled = shadow
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.shadow_bias = .06
	light.shadow_normal_bias = 1.6
	light.shadow_blur = 1.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 62.
	light.distance_fade_length = 16.
	light.distance_fade_shadow = 34.
	root.add_child(light)
	b.xf = Transform3D.IDENTITY
	heads.xf = b.xf


func _tube(a: Vector3, z: Vector3, r: float) -> void:
	var y := (z-a).normalized()
	var x := X
	b.cylinder(black,a-y*.004,r,a.distance_to(z)+.008,8,Basis(x,y,x.cross(y)),Color.WHITE,false)


# Post, head and a painted pool for streets outside the reach of real lamps.
func far_lamp(ground: MeshBuilder, foot: Vector3, dir: float) -> void:
	ground.cylinder(black,foot,.07,5.2,6,Basis.IDENTITY,Color.WHITE,false,true,.05)
	ground.beam(black,foot+Y*5.2,foot+Vector3(0,5.45,dir*.9),.05,.05)
	ground.cylinder(far_glow,foot+Vector3(0,5.05,dir*1.),.15,.3,6,Basis.IDENTITY,Color.WHITE,true,false,.2)
	var c := Vector3(foot.x,-.045,foot.z+dir*1.2)
	ground.quad(pool,c+Vector3(-11,.10,-11),c+Vector3(11,.10,-11),c+Vector3(11,.10,11),c+Vector3(-11,.10,11),Y,Color.WHITE,
			PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]))


# Two grey community mailbox modules with parcel doors, facing the walk.
func _mailboxes(at: Vector3) -> void:
	var body := Mats.solid(Color("8d9192"),.44,.38)
	var door := Mats.solid(Color("a3a7a7"),.38,.42)
	var blue := Mats.solid(Color("23395c"),.45,.1)
	b.xf = Transform3D(Basis(Y,PI),at)
	b.bbox(cement,Y*.03,Vector3(1.62,.10,.74),Basis.IDENTITY,Color.WHITE,.015)
	for m in 2:
		var cx := (m-.5)*.72
		b.box(body,Vector3(cx,.24,0),Vector3(.40,.34,.34))
		b.bbox(body,Vector3(cx,1.03,0),Vector3(.70,1.24,.46),Basis.IDENTITY,Color.WHITE,.018)
		b.bbox(body,Vector3(cx,1.675,.01),Vector3(.73,.05,.52),Basis.IDENTITY,Color.WHITE,.014)
		for row in 7:
			for col in 2:
				var tall := .135
				var c := Vector3(cx+(col-.5)*.325,1.565-row*.142,.232)
				if row > 5:
					if col: continue
					c = Vector3(cx,.555,.232)
					b.bbox(door,c,Vector3(.64,.24,.014),Basis.IDENTITY,Color.WHITE,.005)
					b.cylinder(dark,c+Vector3(.26,0,.004),.011,.008,10,Basis(X,PI*.5))
					continue
				b.bbox(door,c,Vector3(.312,tall-.008,.012),Basis.IDENTITY,Color(1.,1.,1.),.004)
				b.cylinder(dark,c+Vector3(.115,-.02,.004),.009,.006,10,Basis(X,PI*.5))
				b.box(steel,c+Vector3(-.09,.035,.007),Vector3(.045,.016,.002))
		b.box(blue,Vector3(cx,1.615,.262),Vector3(.62,.045,.004))
	b.xf = Transform3D.IDENTITY


# Pad-mounted distribution transformer in utility green.
func _transformer(at: Vector3) -> void:
	var green := Mats.aged("beige_wall_001",1.1,Color("3c5a43"),{"stains":.6,"drips":.7,"normal":.15,"contrast":.4,"rough":.75,"damp":.5})
	var yellow := Mats.solid(Color("b59a22"),.5)
	b.xf = Transform3D(Basis(Y,.03),at)
	b.bbox(cement,Y*.04,Vector3(1.35,.16,1.30),Basis.IDENTITY,Color.WHITE,.02)
	b.bbox(green,Y*.62,Vector3(1.10,1.02,.98),Basis.IDENTITY,Color.WHITE,.022)
	b.bbox(green,Vector3(0,1.145,.01),Vector3(1.15,.06,1.06),Basis.IDENTITY,Color.WHITE,.02)
	b.box(dark,Vector3(0,.66,.492),Vector3(.010,.90,.004))
	for s: float in [-1.,1.]:
		b.bbox(green,Vector3(s*.272,.64,.494),Vector3(.50,.88,.016),Basis.IDENTITY,Color.WHITE,.005)
		for y: float in [.34,.94]: b.cylinder(steel,Vector3(s*.535,y,.50),.012,.09,8)
	b.box(steel,Vector3(.045,.62,.512),Vector3(.022,.13,.022))
	b.box(yellow,Vector3(-.27,.80,.5035),Vector3(.19,.13,.002))
	b.box(dark,Vector3(-.27,.80,.505),Vector3(.15,.03,.002))
	for i in 8: b.box(dark,Vector3(.555,.42+i*.032,-.1),Vector3(.004,.011,.46))
	b.xf = Transform3D.IDENTITY


func _pedestal(at: Vector3) -> void:
	var green := Mats.solid(Color("48604a"),.6,.05)
	b.bbox(green,at+Y*.42,Vector3(.24,.86,.22),Basis(Y,.2),Color.WHITE,.02)
	b.bbox(green,at+Y*.86,Vector3(.27,.07,.25),Basis(Y,.2),Color.WHITE,.018)


# Seen from behind on Helen Avenue: it faces the traffic leaving Dodd's Gate.
func _stop(at: Vector3) -> void:
	var red := Mats.solid(Color("8e1a1c"),.42)
	var sheet := Mats.solid(Color("a7a9a8"),.42,.45)
	var sign_blue := Mats.solid(Color("1d4d3a"),.45)
	var white := Mats.solid(Color("dcdcd6"),.5)
	b.beam(steel,at-Y*.1,at+Y*3.05,.045,.045)
	var c := at+Y*2.35-Z*.034
	var ring := []
	for i in 8:
		var a := PI/8.+i*PI/4.
		ring.append(Vector3(cos(a),sin(a),0)*.325)
	b.poly(sheet,ring.map(func(p): return c+p+Z*.004),Z)
	b.poly(red,ring.map(func(p): return c+p),-Z)
	for spec in [["DODDS GATE",Basis(Y,PI*.5),3.02],["HELEN AVE",Basis.IDENTITY,3.20]]:
		var axis: Basis = spec[1]
		b.box(sign_blue,at+Y*spec[2],Vector3(.78,.155,.006),axis)
		for s: float in [0.,PI]:
			var glyphs := TextMesh.new()
			glyphs.text = spec[0]
			glyphs.font_size = 64
			glyphs.pixel_size = .00155
			glyphs.depth = .002
			var turn := axis*Basis(Y,s)
			b.append_arrays(white,glyphs.get_mesh_arrays(),Transform3D(turn,at+Y*spec[2]+turn*(Z*.0045-glyphs.get_aabb().get_center())))


func _manhole(at: Vector3) -> void:
	var iron := Mats.solid(Color("2e2d2c"),.55,.5)
	b.cylinder(iron,at-Y*.02,.345,.026,32)
	b.cylinder(dark,at+Y*.0055,.318,.002,32)
	b.cylinder(iron,at+Y*.004,.308,.0065,32)
	for i in range(-6,7):
		for j in range(-6,7):
			var p := Vector2(i,j)*.045
			if p.length() < .28 and (i+j)%2 == 0: b.box(iron,at+Vector3(p.x,.012,p.y),Vector3(.026,.006,.026),Basis(Y,.78),Color.WHITE,["ny"])


# Gutter grate with the opening cast in the kerb line.
func _basin(x: float, z: float, s: float) -> void:
	var iron := Mats.solid(Color("35332f"),.6,.45)
	var c := Vector3(x,ROAD+.003,z+s*.10)
	b.box(dark,c,Vector3(.62,.004,.36))
	for i in 9: b.box(iron,c+Vector3(-.28+i*.07,.006,0),Vector3(.030,.012,.35))
	for e: float in [-1.,1.]: b.box(iron,c+Vector3(0,.006,e*.175),Vector3(.64,.014,.03))
