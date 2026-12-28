extends RefCounted
## The den is interpreted from the public trial photo of the seating area.
## Floor, stairs and service rooms share the elevation of the
## landing in HeroHouse. All coordinates refer to the finished interior.

const F := -2.2
const C := .29
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var home: Node3D
var b: MeshBuilder
var oak := Mats.pbr("wood_table_001",1.56,Color("b09980"),{"normal":.42})
var ply := Mats.pbr("romantic_veneer",1.38,Color("a28b7a"),{"normal":.46})
var hardwood := Mats.pbr("wood_floor",1.06,Color("b87380"),{"normal":.6,"rough":.85,"spec":.22})
var plaster := Mats.pbr("beige_wall_001",2.29,Color("9ca281"),{"normal":.42})
var acoustic := Mats.pbr("ceiling_interior",1.79,Color("e1dfdc"),{"normal":.63})
var cement := Mats.pbr("brushed_concrete_03",1.52,Color("b5b5ad"),{"normal":.8})
var tile := Mats.pbr("floor_tiles_06",2.45,Color("ccd2d4"))
var steel := Mats.solid(Color("82857f"),.46,.56)
var chrome := Mats.solid(Color("b0afac"),.28,.82)
var copper := Mats.solid(Color("ae775a"),.37,.77)
var gray := Mats.solid(Color("585d5b"),.49,.29)
var iron := Mats.solid(Color("292c2b"),.51,.42)
var china := Mats.solid(Color("d7d6cb"),.29,.13,{"clearcoat":.3})
var black := Mats.solid(Color("161b1c"),.19,.35,{"clearcoat":.48})
var red := Mats.solid(Color("77302d"),.46,.17)
var opal := Mats.solid(Color("ffe9d9"),.41,.04,{"emit":Color("ffe8c7"),"energy":4.})


func build(root: Node3D, kit: HouseKit) -> void:
	home = Node3D.new()
	home.name = "LowerFloor"
	root.add_child(home)
	var outside := kit.b
	b = MeshBuilder.new()
	kit.b = b
	b.collide = true
	b.bevel = 0.
	_structure(kit)
	_den()
	_laundry()
	_lights()
	b.commit(home,"CellarJoinery")
	kit.b = outside


func _slab(x0: float, x1: float, z0: float, z1: float) -> void:
	b.box(acoustic,Vector3(.5*(x0+x1),.345,.5*(z0+z1)),Vector3(x1-x0,.11,z1-z0))


func _structure(kit: HouseKit) -> void:
	hardwood.clearcoat_enabled = true
	hardwood.clearcoat = .061
	hardwood.clearcoat_roughness = .41
	b.uv_rot = true
	b.box(hardwood,Vector3(3.82,F-.066,2.76),Vector3(5.92,.132,9.08))
	b.uv_rot = false
	b.box(tile,Vector3(3.82,F-.066,10.54),Vector3(5.92,.132,6.48))
	_slab(.86,6.78,-1.78,8.75)
	_slab(.86,5.19,8.75,12.48)
	_slab(6.67,6.78,8.75,12.48)
	_slab(.86,6.78,12.48,13.78)
	for x: float in [.78,6.86]:
		b.box(plaster,Vector3(x,-.955,3.21),Vector3(.16,2.49,9.98))
		b.box(cement,Vector3(x,-.955,10.99),Vector3(.16,2.49,5.58))
	b.box(plaster,Vector3(3.82,-.955,-1.86),Vector3(6.24,2.49,.16))
	b.box(cement,Vector3(3.82,-.955,13.86),Vector3(6.24,2.49,.16))
	# Flank wall beside the stair. Keep both the landing and approach open.
	b.box(plaster,Vector3(5.13,-.955,11.265),Vector3(.12,2.49,5.03))
	b.box(cement,Vector3(5.93,-.955,12.54),Vector3(1.48,2.49,.12))
	var portal := [{"s0":1.45,"s1":3.37,"y0":F,"y1":-.091}]
	kit.wall(Vector2(.86,8.185),Vector2(5.13,8.185),F,C,.13,portal,[cement,Color.WHITE,false],[plaster,Color.WHITE,false],oak)
	b.box(plaster,Vector3(5.065,-.955,8.47),Vector3(.13,2.49,.58))
	b.collide = false
	for s: float in [-1.,1.]:
		kit.casing(Vector3(3.27,F+1.055,8.185),X,Z,1.92,2.11,.13,s,.079,.017,false,oak)
	var wall_runs := [
		[Vector3(.86,F,-1.78),Vector3(6.78,F,-1.78),Z],
		[Vector3(.86,F,-1.78),Vector3(.86,F,8.12),X],
		[Vector3(6.78,F,-1.78),Vector3(6.78,F,8.75),-X],
		[Vector3(.86,F,8.12),Vector3(2.236,F,8.12),-Z],
		[Vector3(4.306,F,8.12),Vector3(5.13,F,8.12),-Z]]
	# The public image shows a narrow media alcove. Its depth and the
	# storage behind the partition are estimates, as is the fourth seat.
	b.collide = true
	b.box(plaster,Vector3(5.245,F+1.245,.435),Vector3(.13,2.49,4.43))
	b.collide = false
	wall_runs.append([Vector3(5.18,F,-1.78),Vector3(5.18,F,2.65),-X])
	wall_runs.append([Vector3(5.31,F,-1.78),Vector3(5.31,F,2.65),X])
	for wall in wall_runs:
		var start: Vector3 = wall[0]
		var end: Vector3 = wall[1]
		var axis: Vector3 = wall[2]
		for pair in [[.053,.106,.017],[.103,.013,.023],[.115,.012,.012],[.008,.016,.032]]:
			var off: Vector3 = axis*.008 + UP*pair[0]
			b.beam(china,start+off,end+off,pair[2],pair[1])
	# Retain the low ceiling over the stairs. A flush drywall return along
	# the left wall houses the supply registers.
	b.box(acoustic,Vector3(1.256,.139,3.17),Vector3(.79,.307,9.9))
	for z in [.35,4.45]:
		b.box(iron,Vector3(1.33,-.016,z),Vector3(.324,.014,.225))
		for i in 16:
			b.box(china,Vector3(1.182+.019*i,-.026,z),Vector3(.01,.013,.22),Basis(Z,.38))
	for z in [.78,4.05,6.72]:
		var outlet := Vector3(.866,F+.341,z)
		b.bbox(china,outlet,Vector3(.012,.124,.08),Basis.IDENTITY,Color.WHITE,.004)
		for s: float in [-1.,1.]:
			b.bbox(china,outlet+Vector3(.008,s*.025,0),Vector3(.012,.036,.038),Basis.IDENTITY,Color.WHITE,.005)
			for t: float in [-1.,1.]:
				b.box(gray,outlet+Vector3(.014,s*.025,.008*t),Vector3(.002,.01,.003))


var books := preload("res://scripts/world/reading_room.gd").new()
var warm_wood := Mats.pbr("romantic_veneer",1.11,Color("b37358"),{"rough":.74})
var paper := Mats.solid(Color("d6d4c4"),.84)
var vinyl := Mats.solid(Color("222322"),.43,.13)
var hide := StandardMaterial3D.new()


func _den() -> void:
	b.collide = false
	books.rng.seed = 231
	books.b = b
	_projection()
	_media()
	_recliners()
	_massage_chair()
	_exercise_ball()
	# Loose textiles on the floor. No depictions of people, injuries
	# or original exhibit markings are reproduced here.
	_cloth(Vector3(2.316,F+.001,1.059),Vector2(1.26,1.32),-.37,Color("77b9ff"),.5)
	_cloth(Vector3(2.463,F+.001,-.225),Vector2(1.037,.758),.22,Color("d1d5cf"),2.7)
	var corner := Vector3(6.03,F,-1.305)
	for j in 3:
		var base := corner+Z*(j*.82)
		Props.spawn(home,"cardboard_box_01",base,Vector3(0,23-11*j,0),1.28)
		if j != 1:
			Props.spawn(home,"cardboard_box_01",base+UP*.433,Vector3(0,-14+3*j,0),1.1,[],false)
	# A side table and cartons continue the storage past the viewing area.
	Props.spawn(home,"side_table_01",Vector3(6.358,F,4.8),Vector3(0,-85,0))
	Props.spawn(home,"mantel_clock_01",Vector3(6.36,F+.55,4.78),Vector3(0,-88,0),.95,[],false)
	Props.spawn(home,"cardboard_box_01",Vector3(6.283,F,5.51),Vector3(0,12,0),1.38)
	Props.spawn(home,"cardboard_box_01",Vector3(6.319,F+.468,5.5),Vector3(0,-8,0),1.12,[],false)
	Props.spawn(home,"cardboard_box_01",Vector3(6.019,F,6.129),Vector3(0,88,0),1.17)


func _projection() -> void:
	# Angled silver widescreen with a deep cabinet, recessed glass and
	# cloth grille. The low dark plinth is separate from the TV.
	var screen := Mats.solid(Color("242c30"),.185,.21,{"clearcoat":.53})
	var sponge := Mats.pbr("cotton_jersey",.24,Color("302f2d"),{"normal":.34})
	var plastic := Mats.solid(Color("9b9c97"),.39,.23)
	b.xf = Transform3D(Basis(UP,.543),Vector3(1.787,F,-.946))
	b.collide = true
	b.bbox(vinyl,Vector3(0,.202,0),Vector3(1.375,.404,.543),Basis.IDENTITY,Color.WHITE,.018)
	b.bbox(gray,Vector3(0,.915,-.057),Vector3(1.344,1.025,.463),Basis.IDENTITY,Color.WHITE,.035)
	b.collide = false
	b.bbox(plastic,Vector3(0,.924,.19),Vector3(1.394,1.036,.158),Basis.IDENTITY,Color.WHITE,.015)
	b.bbox(iron,Vector3(0,.996,.264),Vector3(1.283,.798,.024),Basis.IDENTITY,Color.WHITE,.005)
	b.bbox(screen,Vector3(0,.996,.276),Vector3(1.265,.779,.005),Basis.IDENTITY,Color.WHITE,.002)
	b.bbox(steel,Vector3(0,.506,.269),Vector3(1.325,.143,.009))
	b.box(sponge,Vector3(0,.512,.275),Vector3(1.292,.102,.005))
	b.box(black,Vector3(0,.51,.28),Vector3(.179,.032,.007))
	b.box(chrome,Vector3(.027,.51,.284),Vector3(.059,.01,.002))
	b.box(red,Vector3(-.062,.51,.284),Vector3(.006,.005,.002))
	b.box(warm_wood,Vector3(0,.388,.278),Vector3(1.39,.031,.024))
	for i in 3:
		b.bbox(sponge,Vector3((i-1)*.449,.206,.278),Vector3(.427,.303,.019),Basis.IDENTITY,Color.WHITE,.006)
	for s: float in [-1.,1.]:
		b.box(steel,Vector3(s*.676,.202,.275),Vector3(.021,.35,.023))
	b.xf = Transform3D.IDENTITY
	_speaker(Vector3(1.176,F,.064),.672,Color("d0819c"))
	_speaker(Vector3(2.718,F,-1.388),.141,Color("a72538"))


# Both objects are named in the account of the forensic testimony. Their
# orientation, dimensions and position relative to the outlet are inferred.
func _massage_chair() -> void:
	var padded := hide.duplicate() as StandardMaterial3D
	padded.albedo_color = Color("302e2d")
	padded.roughness = .98
	var bolster := hide.duplicate() as StandardMaterial3D
	bolster.albedo_color = Color("202022")
	var base := Vector3(1.691,F,3.997)
	b.xf = Transform3D(Basis(UP,1.315),base)
	# Fixed plinth, sliding track, carriage and the reclining back shell.
	b.collide = true
	b.bbox(iron,Vector3(0,.066,.055),Vector3(.764,.124,.899),Basis.IDENTITY,Color.WHITE,.036)
	b.bbox(vinyl,Vector3(0,.274,.038),Vector3(.763,.324,.696),Basis.IDENTITY,Color.WHITE,.081)
	b.bbox(vinyl,Vector3(0,.787,-.346),Vector3(.694,.984,.213),Basis(X,-.355),Color.WHITE,.09)
	b.bbox(iron,Vector3(0,.293,.542),Vector3(.576,.385,.189),Basis(X,-.19),Color.WHITE,.052)
	b.collide = false
	b.bbox(steel,Vector3(0,.127,.055),Vector3(.692,.025,.846),Basis.IDENTITY,Color.WHITE,.009)
	_pad(padded,Vector3(0,.432,.109),Vector3(.541,.574,.155),Basis(X,-1.508),.026)
	_pad(padded,Vector3(0,.825,-.205),Vector3(.54,.687,.156),Basis(X,-.355),.016)
	_pad(bolster,Vector3(0,1.164,-.253),Vector3(.484,.239,.159),Basis(X,-.261),.022)
	_pad(bolster,Vector3(0,.619,-.063),Vector3(.479,.192,.097),Basis(X,-.326),.007)
	for s: float in [-1.,1.]:
		# Shoulder wings, arm rests and calf compression channels.
		_pad(bolster,Vector3(s*.29,.864,-.186),Vector3(.14,.705,.254),Basis(X,-.362))
		_pad(bolster,Vector3(s*.347,.422,.053),Vector3(.156,.651,.378),Basis(X,-1.532))
		_pad(padded,Vector3(s*.347,.636,.072),Vector3(.177,.667,.136),Basis(X,-1.467))
		b.bbox(gray,Vector3(s*.427,.409,.061),Vector3(.019,.124,.54),Basis(X,.035),Color.WHITE,.008)
		b.cylinder(steel,Vector3(s*.432,.415,-.138),.047,.012,24,Basis(Z,-s*PI*.5))
		b.cylinder(vinyl,Vector3(s*.444,.415,-.138),.037,.006,24,Basis(Z,-s*PI*.5))
		_pad(padded,Vector3(s*.126,.298,.634),Vector3(.194,.357,.123),Basis(X,-.20),.023)
		_pad(bolster,Vector3(s*.238,.3,.665),Vector3(.094,.395,.245),Basis(X,-.202))
	_pad(bolster,Vector3(0,.296,.673),Vector3(.087,.389,.218),Basis(X,-.202))
	# Wired remote on a gooseneck bracket. Tactile controls and a dark LCD.
	var stem := Vector3(.448,.465,.182)
	var tip := Vector3(.434,.808,.234)
	b.beam(iron,stem,tip,.024,.026)
	b.xf *= Transform3D(Basis(UP,.168)*Basis(X,-2.038),tip)
	b.bbox(iron,Vector3.ZERO,Vector3(.123,.204,.033),Basis.IDENTITY,Color.WHITE,.014)
	b.bbox(steel,Z*.015,Vector3(.11,.19,.009),Basis.IDENTITY,Color.WHITE,.004)
	b.bbox(black,Vector3(0,.043,.022),Vector3(.087,.073,.006),Basis.IDENTITY,Color.WHITE,.003)
	for j in 3:
		for k in 3:
			b.cylinder(red if j==0 and k==0 else vinyl,Vector3((k-1)*.03,-.014-.027*j,.021),.009,.005,12,Basis(X,PI*.5))
	b.xf = Transform3D.IDENTITY
	var plug := Vector3(.906,F+.316,4.05)
	b.bbox(iron,plug,Vector3(.053,.032,.034),Basis.IDENTITY,Color.WHITE,.007)
	var last := plug+X*.02
	for i in range(1,25):
		var u := i/24.
		var p := Vector3(.926+u*.696,F+.006+.31*pow(1.-u,5.),4.05-.192*sin(6.28*u))
		b.beam(vinyl,last,p,.01,.01)
		last=p


func _exercise_ball() -> void:
	var center := Vector3(1.429,F+.324,4.977)
	var radius := .327
	var rubber := Mats.solid(Color("648495"),.51,.07,{"vcol":true})
	var shell := SphereMesh.new()
	shell.radius = radius
	shell.height = radius*2.
	shell.radial_segments = 48
	shell.rings = 36
	var tilt := Basis(Z,.382)*Basis(X,-.183)
	b.xf = Transform3D(tilt,center)
	b.append_arrays(rubber,shell.get_mesh_arrays(),Transform3D.IDENTITY)
	# Low raised circular ribs and an inset valve.
	var rib := Mats.solid(Color("5a7887"),.45)
	for j in range(-11,12):
		var h := .026*j
		var r := sqrt(radius*radius-h*h)
		var previous := Vector3(r,h,0)
		for k in range(1,49):
			var a := k*TAU/48.
			var next := Vector3(r*cos(a),h,r*sin(a))
			b.beam(rib,previous,next,.0034,.0034)
			previous=next
	b.cylinder(gray,UP*(radius-.004),.013,.005,20)
	b.cylinder(china,UP*radius,.005,.003,12)
	b.xf = Transform3D.IDENTITY
	var body := StaticBody3D.new()
	body.position = center
	var collider := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	collider.shape = sphere
	body.add_child(collider)
	home.add_child(body)


func _speaker(at: Vector3, yaw: float, bloom: Color) -> void:
	b.xf = Transform3D(Basis(UP,yaw),at)
	b.collide = true
	b.bbox(vinyl,UP*.458,Vector3(.364,.916,.411),Basis.IDENTITY,Color.WHITE,.014)
	b.collide = false
	b.bbox(iron,Vector3(0,.465,.208),Vector3(.348,.886,.019),Basis.IDENTITY,Color.WHITE,.007)
	var axis := Basis(X,PI*.5)
	for spec in [[.314,.155],[.584,.079],[.768,.046]]:
		var p := Vector3(0,spec[0],.217)
		var r: float = spec[1]
		b.cylinder(steel,p,r,.009,36,axis)
		b.cylinder(vinyl,p+Z*.009,r*.92,.009,36,axis)
		b.cylinder(black,p+Z*.018,r*.832,.007,36,axis,Color.WHITE,true,true,r*.731)
		b.cylinder(iron,p+Z*.024,r*.722,.006,36,axis,Color.WHITE,true,true,r*.334)
		b.cylinder(black,p+Z*.03,r*.327,.006,36,axis,Color.WHITE,true,true,r*.168)
		for j in 6:
			var a := j*TAU/6.
			b.cylinder(iron,p+(X*cos(a)+UP*sin(a))*r*.957+Z*.009,.003,.002,8,axis)
	# Glossy earthenware, stems, folded leaves and small clustered petals.
	var vase := Mats.solid(Color("554c34"),.25,.15,{"clearcoat":.62})
	var green := Mats.solid(Color("415735"),.66,0.,{"double":true})
	var floral := Mats.solid(bloom,.62,0.,{"double":true})
	b.cylinder(vase,UP*.916,.068,.105,22,Basis.IDENTITY,Color.WHITE,true,true,.099)
	b.cylinder(vase,UP*1.021,.099,.051,22,Basis.IDENTITY,Color.WHITE,true,true,.046)
	b.cylinder(vase,UP*1.072,.045,.05,22)
	for j in 9:
		var radial := X*sin(j*2.399+yaw)+Z*cos(j*2.399+yaw)
		var tangent := radial.cross(UP)
		var head := radial*(.102+.04*sin(j*11.2))+UP*(1.225+.056*sin(j*7.31+yaw))
		b.beam(green,UP*1.064,head,.004,.004)
		var leaf := head.lerp(UP*1.064,.447)
		for s: float in [-1.,1.]:
			b.quad(green,leaf,leaf+radial*.075+UP*.036+tangent*.025*s,leaf+radial*.15-UP*.009,leaf+radial*.08+UP*.028)
		for k in 6:
			var a := k*TAU/6.
			var face := UP*.78-radial*.62
			var d := (face*sin(a)+tangent*cos(a))*.037
			var w := (face*cos(a)-tangent*sin(a))*.015
			var tip := head+d+radial*.017+UP*.011
			b.quad(floral,head,head+d*.62-w,tip-w*.47,tip+w*.48)
			b.tri(floral,head,tip+w*.48,head+d*.57+w)
	b.xf = Transform3D.IDENTITY


func _media() -> void:
	# AV components on a steel rack and an adjacent red-stained cabinet.
	var p := Vector3(3.235,F,-1.413)
	b.collide = true
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			b.cylinder(iron,p+Vector3(.279*s,0,.21*t),.019,1.074,12)
	b.collide = false
	for j in 5:
		var at := p+UP*(.062+.251*j)
		b.bbox(black,at,Vector3(.61,.035,.468),Basis.IDENTITY,Color.WHITE,.006)
		if j==4: break
		var body := steel if j==2 else vinyl
		var h := .09 if j==3 else .16
		var deck := at+Vector3(0,.027+h*.5,.029)
		for side: float in [-1.,1.]:
			b.cylinder(iron,at+Vector3(.185*side,.017,.149),.021,.011,12)
		b.bbox(body,deck,Vector3(.488,h,.37),Basis.IDENTITY,Color.WHITE,.005)
		b.bbox(black,deck+Vector3(-.023,.009,.186),Vector3(.231,.63*h,.008),Basis.IDENTITY,Color.WHITE,.003)
		for s: float in [-1.,1.]:
			var knob := deck+Vector3(s*.186,0,.186)
			b.cylinder(gray,knob,h*.258,.016,22,Basis(X,PI*.5))
			b.cylinder(chrome,knob+Z*.016,h*.221,.003,22,Basis(X,PI*.5))
		for k in 6:
			b.box(steel,deck+Vector3(.029*k-.1,-h*.338,.192),Vector3(.021,.006,.005))
	var c := Vector3(3.855,F,-1.404)
	b.collide = true
	b.bbox(warm_wood,c+UP*.4,Vector3(.54,.799,.468),Basis.IDENTITY,Color.WHITE,.007)
	b.collide = false
	b.bbox(oak,c+UP*.808,Vector3(.551,.028,.518),Basis.IDENTITY,Color.WHITE,.007)
	for s: float in [-1.,1.]:
		b.bbox(warm_wood,c+Vector3(s*.135,.414,.244),Vector3(.267,.726,.032),Basis.IDENTITY,Color.WHITE,.006)
		b.bbox(steel,c+Vector3(s*.043,.639,.279),Vector3(.012,.128,.039),Basis.IDENTITY,Color.WHITE,.004)
	books._stack(p+UP*1.083,[7,41,15],.09)
	books._stack(c+Vector3(-.139,.823,-.014),[8,79,23,54],-.045)
	var stack_top := b.xf.origin.y-c.y+.014
	books._stack(c+Vector3(.137,.823,.026),[13,75],.131)
	b.xf = Transform3D.IDENTITY
	for j in 6:
		b.box(paper,c+Vector3(-.135,stack_top+.004*j,.035),Vector3(.193,.004,.283),Basis(UP,.042*j-.1))


func _recliners() -> void:
	# Four individually padded reclining seats on a common rail. Local +Z
	# points at the screen. The paired drink wells are set into the arms.
	var leather := "res://assets/models/Ottoman_01/textures/Ottoman_01_"
	hide.albedo_color = Color("c27644")
	hide.normal_enabled = true
	hide.normal_texture = Mats.tex(leather+"nor_gl_1k.jpg")
	hide.normal_scale = .87
	hide.roughness_texture = Mats.tex(leather+"arm_1k.jpg")
	hide.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	hide.roughness = 1.18
	hide.metallic_specular = .25
	hide.clearcoat_enabled = true
	hide.clearcoat = .031
	hide.clearcoat_roughness = .49
	hide.vertex_color_use_as_albedo = true
	hide.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var yaw := Basis(UP,-PI*.5)
	var origin := Vector3(4.671,F,-.969)
	b.xf = Transform3D(yaw,origin)
	b.collide = true
	b.bbox(iron,Vector3(1.47,.146,-.013),Vector3(3.994,.268,.901),Basis.IDENTITY,Color.WHITE,.016)
	b.collide = false
	var cocoa := Mats.solid(Color("965f41"),.63)
	var cacao := Mats.solid(Color("be825b"),.67)
	b.bbox(cocoa,Vector3(1.47,.334,-.427),Vector3(3.988,.599,.123),Basis.IDENTITY,Color.WHITE,.047)
	for j in 4:
		var x := j*.98
		var slant := -.024 if j==1 else 0.
		_pad(hide,Vector3(x,.412,.133),Vector3(.769,.721,.189),Basis(X,-1.501+slant),.014)
		_pad(hide,Vector3(x,.633,-.181),Vector3(.777,.334,.34),Basis(X,-.19),.021)
		_pad(hide,Vector3(x,.923,-.276),Vector3(.797,.34,.331),Basis(X,-.255),.013)
		# Shallow bolster runs the full back width.
		_pad(hide,Vector3(x,.714,-.391),Vector3(.78,.65,.192),Basis(X,-.027))
		if j!=1:
			_pad(hide,Vector3(x,.243,.416),Vector3(.748,.302,.167))
		else:
			# Scissor hinges are visible through the undercut.
			b.collide = true
			b.bbox(cacao,Vector3(x,.186,.784),Vector3(.749,.275,.592),Basis.IDENTITY,Color.WHITE,.049)
			b.collide = false
			for s: float in [-1.,1.]:
				for t: float in [-1.,1.]:
					b.beam(iron,Vector3(x+s*.321,.173+t*.08,.373),Vector3(x+s*.321,.173-t*.08,.767),.025,.033)
			_pad(hide,Vector3(x,.386,.801),Vector3(.749,.641,.179),Basis(X,-1.54),.008)
			_pad(hide,Vector3(x,.18,1.029),Vector3(.745,.265,.157))
	# A very small lip at the opening sits flush with the crown of the foam.
	for j in 5:
		var x := j*.98-.49
		_pad(hide,Vector3(x,.332,.001),Vector3(.216,.951,.56),Basis(X,-1.57))
		_pad(hide,Vector3(x,.581,.018),Vector3(.234,.979,.171),Basis(X,-1.57))
		for z: float in [.14,.311]:
			var p := Vector3(x,.65,z)
			b.cylinder(vinyl,p,.056,.016,30)
			b.cylinder(iron,p+UP*.016,.053,.007,30,Basis.IDENTITY,Color.WHITE,false,true,.049)
			b.cylinder(black,p+UP*.016,.046,.0015,30)
			b.cylinder(black,p+UP*.017,.046,.006,30,Basis.IDENTITY,Color.WHITE,false,true,.049)
	b.xf = Transform3D.IDENTITY
	# Magazine on the opened footrest, loose paper on the foreground seat.
	for j in 2:
		var angle := Basis(Z,-.031)*Basis(UP,-.224+j*.085)*Basis(Z,-PI*.5)
		b.xf = Transform3D(angle,origin+yaw*Vector3(.978,.478+j*.007,.81))
		books._book(books._jacket(74-j,true),.0065,.306,.214,true)
	b.xf = Transform3D.IDENTITY
	b.box(paper,origin+yaw*Vector3(2.951,.506,.193),Vector3(.246,.002,.315),Basis(Z,-.071)*Basis(UP,.19))
	# A small bundle with the four visible colours. Its identity is unknown.
	var local := origin+yaw*Vector3(.31,.679,.085)
	var m := Mats.pbr("cotton_jersey",.32,Color.WHITE,{"vcol":true})
	var bands := [Color("325e37"),Color("295037"),Color("e3b22d"),Color("232326"),Color("a1304a"),Color("211d1e"),Color("e8bf45"),Color("2e783f")]
	_pad(m,local,Vector3(.406,.335,.254),yaw*Basis(Z,.48)*Basis(X,-.394),.029,bands)


# Use a rounded superellipse for each cross-section, with a recessed
# stitched seam, slight compression, edge puckering and a flatter centre.
# This is generated during the arrival bake, never on each frame.
func _pad(mat: Material, at: Vector3, size: Vector3, turn := Basis.IDENTITY, sink := 0., bands := []) -> void:
	var sections := [
		[-1.,.002],[-.976,.57],[-.855,.875],[-.592,.967],[-.19,.998],
		[.227,1.],[.459,.998],[.512,.985],[.545,.995],[.673,.974],
		[.845,.921],[.949,.802],[.987,.624],[.999,.413],[1.,.196],[1.,.002]]
	var rings := []
	var normals := []
	var tex := []
	const SEG := 36
	for j in sections.size():
		var ring := PackedVector3Array()
		var uv := PackedVector2Array()
		var radius: float = sections[j][1]
		var depth: float = sections[j][0]
		for k in SEG:
			var a := TAU*k/SEG
			var radial := Vector2(cos(a),sin(a))
			radial /= pow(pow(absf(radial.x),5.2)+pow(absf(radial.y),5.2),1./5.2)
			var wrinkle := .007*sin(11.*a+depth*1.41+at.x)+.004*cos(17.*a-depth*2.419)
			var xy := radial*radius*(1.+wrinkle)
			var p := Vector3(xy.x,xy.y,depth)*size*.5
			p.z -= sink*(1.-radius*radius)*smoothstep(.32,1.,depth)
			p.z += size.z*wrinkle*(1.3-radius)*radius
			ring.append(at+turn*p)
			# Clean leather swatch between two stitched panels in the scan.
			uv.append(Vector2(.573,.609)+xy*Vector2(.126,.177)+Vector2(.0,depth*.071))
		rings.append(ring)
		tex.append(uv)
	for j in sections.size():
		var ns := PackedVector3Array()
		for k in SEG:
			var across: Vector3 = rings[j][(k+1)%SEG]-rings[j][posmod(k-1,SEG)]
			var through: Vector3 = rings[mini(sections.size()-1,j+1)][k]-rings[maxi(j-1,0)][k]
			ns.append(across.cross(through).normalized())
		normals.append(ns)
	for j in range(1,sections.size()):
		var dim := .68 if j==7 else (.91 if j==8 else 1.)
		for k in SEG:
			var l := (k+1)%SEG
			var patch := Color(dim,dim,dim)
			if not bands.is_empty():
				patch = bands[clampi(floori((sections[j][0]+1.)*3.6),0,bands.size()-1)]
			b.quad(mat,rings[j-1][k],rings[j-1][l],rings[j][l],rings[j][k],normals[j][k],patch,
					PackedVector2Array([tex[j-1][k],tex[j-1][l],tex[j][l],tex[j][k]]),PackedVector2Array(),
					[normals[j-1][k],normals[j-1][l],normals[j][l],normals[j][k]])
	b.poly(mat,Array(rings[0]),-turn.z)
	b.poly(mat,Array(rings[-1]),turn.z)


func _cloth(at: Vector3, size: Vector2, angle: float, dye: Color, phase: float) -> void:
	var m := Mats.pbr("cotton_jersey",.446,dye,{"normal":1.22,"rough":1.32,"vcol":true,"spec":.21})
	const N := 76
	var points := []
	var tex := []
	var normals := []
	# Arc-shaped folds run into the creases, with a slightly rolled hem.
	for j in N+1:
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in N+1:
			var u := float(i)/N
			var v := float(j)/N
			var x := u-.5
			var z := v-.5
			# Two successive shears keep the projected triangles ordered,
			# including where the cloth bunches into a narrow waist.
			var shift := .11*sin(8.*z+phase)+.044*sin(16.*z+phase)+.012*sin(31.*z+phase)
			var sx := x*(.808+.126*cos(10.*z+phase)+.067*sin(25.*z-phase))+shift
			var sz := z*(.943+.071*cos(12.*sx+phase)+.038*sin(19.*sx-phase))+.043*sin(8.*sx-phase)
			var edge := maxf(absf(x),absf(z))*2.
			var a := 39.*sx+11.*sz+1.28*sin(sz*10.+phase)+phase+6.*sin(5.*sz-7.*sx)
			var w := 43.*sz-8.*sx+1.26*cos(sx*11.+phase)+3.1*sin(6.*sz-5.*sx)
			var gathering := exp(-10.*(sx*sx+(sz+.07)*(sz+.07)))
			var weight := (1.-pow(edge,5.))*(.31+.69*gathering)
			var crease := .103*pow(.5+.5*sin(a),5.)+.079*pow(.5+.5*cos(w),6.)+.03*pow(.5+.5*cos(a*.65-w*.59),3.)
			var h := .002+weight*(.011+.033*gathering+crease)
			h += .026*pow(edge,11.)*pow(.5+.5*sin(a*.54+w*.23),3.)
			row.append(Vector3(sx*size.x,h,sz*size.y))
			uv.append(Vector2(u*size.x,v*size.y))
		points.append(row)
		tex.append(uv)
	for j in N+1:
		var row := PackedVector3Array()
		for i in N+1:
			var du: Vector3 = points[j][mini(N,i+1)]-points[j][maxi(0,i-1)]
			var dv: Vector3 = points[mini(N,j+1)][i]-points[maxi(0,j-1)][i]
			row.append(dv.cross(du).normalized())
		normals.append(row)
	b.xf = Transform3D(Basis(UP,angle),at)
	for j in N:
		for i in N:
			var shade := .89 if i==0 or j==0 or i==N-1 or j==N-1 else 1.
			b.quad(m,points[j][i],points[j+1][i],points[j+1][i+1],points[j][i+1],UP,Color(shade,shade,shade),
					PackedVector2Array([tex[j][i],tex[j+1][i],tex[j+1][i+1],tex[j][i+1]]),PackedVector2Array(),
					[normals[j][i],normals[j+1][i],normals[j+1][i+1],normals[j][i+1]])
	b.xf = Transform3D.IDENTITY


func _laundry() -> void:
	var axis := Basis(X,-PI*.5)
	for x: float in [1.584,2.369]:
		var p := Vector3(x,F,13.237)
		b.collide = true
		b.bbox(china,p+UP*.474,Vector3(.754,.897,.699),Basis.IDENTITY,Color.WHITE,.019)
		b.collide = false
		b.bbox(gray,p+UP*.049,Vector3(.682,.097,.65),Basis.IDENTITY,Color.WHITE,.009)
		b.bbox(china,p+UP*.931,Vector3(.767,.043,.732),Basis.IDENTITY,Color.WHITE,.008)
		var door := p+Vector3(0,.458,-.352)
		b.cylinder(gray,door,.26,.034,40,axis)
		b.cylinder(chrome,door-Z*.033,.245,.022,40,axis)
		b.cylinder(iron,door-Z*.052,.217,.016,40,axis)
		b.cylinder(black,door-Z*.063,.191,.023,40,axis)
		b.bbox(china,p+Vector3(0,.813,-.353),Vector3(.742,.157,.022),Basis.IDENTITY,Color.WHITE,.008)
		b.cylinder(steel,p+Vector3(.015,.81,-.366),.058,.034,28,axis)
		b.cylinder(chrome,p+Vector3(.015,.81,-.4),.051,.008,28,axis)
		b.box(black,p+Vector3(-.225,.809,-.369),Vector3(.158,.061,.015))
		b.box(gray,p+Vector3(.251,.829,-.365),Vector3(.175,.013,.021))
		for i in 5:
			b.box(china,p+Vector3(-.287+i*.03,.753,-.367),Vector3(.021,.012,.011))
			b.box(gray,p+Vector3(-.038+i*.025,.875,-.367),Vector3(.011,.006,.003))
		b.box(ply,p+Vector3(0,1.716,.298),Vector3(.778,.798,.392))
		for s: float in [-1.,1.]:
			b.bbox(oak,p+Vector3(s*.194,1.712,.093),Vector3(.38,.777,.043),Basis.IDENTITY,Color.WHITE,.006)
			b.box(chrome,p+Vector3(s*.049,1.473,.053),Vector3(.011,.107,.047))
	# Soap containers and folded towels on top of the washer.
	for i in 3:
		var p := Vector3(1.369+.103*i,F+.953,13.249-.033*i)
		var tint: Material = [red,china,gray][i]
		b.cylinder(tint,p,.046,.203,16)
		b.cylinder(tint,p+UP*.203,.046,.038,16,Basis.IDENTITY,Color.WHITE,true,true,.017)
		b.cylinder(steel,p+UP*.241,.022,.023,12)
		b.cylinder(china,p+UP*.049,.047,.091,16)
	for j in 3:
		var towel := Mats.pbr("cotton_jersey",.52,[Color("a9957a"),Color("ebe4d5"),Color("809b9c")][j])
		b.bbox(towel,Vector3(2.34,F+.985+.062*j,13.18),Vector3(.49,.065,.38),Basis(UP,.071*j),Color.WHITE,.031)
	var furnace := Vector3(3.418,F,13.149)
	var tank := Vector3(4.469,F,13.187)
	b.collide = true
	b.bbox(steel,furnace+UP*.786,Vector3(.745,1.572,.761),Basis.IDENTITY,Color.WHITE,.007)
	b.cylinder(china,tank,.356,1.653,32)
	b.collide = false
	b.box(gray,furnace+Vector3(0,.79,-.383),Vector3(.733,1.554,.013))
	for y: float in [.421,1.194]:
		b.bbox(steel,furnace+Vector3(0,y,-.394),Vector3(.72,.744,.028),Basis.IDENTITY,Color.WHITE,.006)
		for j in 10:
			b.box(iron,furnace+Vector3(0,y-.086+j*.021,-.409),Vector3(.525,.01,.008))
		for side: float in [-1.,1.]:
			b.cylinder(chrome,furnace+Vector3(side*.292,y+.268,-.408),.013,.007,10,axis)
	b.box(china,furnace+Vector3(.155,.196,-.412),Vector3(.176,.144,.013))
	b.box(red,furnace+Vector3(.155,.235,-.422),Vector3(.136,.03,.006))
	b.box(steel,furnace+UP*1.894,Vector3(.598,.694,.583))
	b.box(steel,furnace+Vector3(0,2.277,-2.3),Vector3(.683,.39,5.35))
	for j in 6:
		b.box(gray,furnace+Vector3(0,2.276,-.853*j),Vector3(.694,.403,.023))
	for y: float in [.011,1.602]:
		b.cylinder(steel,tank+UP*y,.364,.057,32)
	b.cylinder(gray,tank+UP*1.656,.126,.138,22)
	b.cylinder(steel,tank+UP*1.787,.086,.715,20)
	b.box(gray,tank+Vector3(0,.308,-.363),Vector3(.146,.161,.077))
	b.cylinder(copper,tank+Vector3(.01,.309,-.4),.043,.04,17,axis)
	for dx: float in [-.203,.203]:
		var joint := tank+Vector3(dx,2.205,0)
		b.cylinder(copper,joint-UP*.583,.021,.604,12)
		b.cylinder(copper,joint,.021,4.913,12,axis)
		b.cylinder(chrome,joint-UP*.325,.036,.089,12)
		b.cylinder(red,joint-UP*.279,.052,.026,12,axis)
	# Heavy-duty shelving, bins and taped cartons.
	var rack := Vector3(1.269,F,10.371)
	b.collide = true
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			b.beam(gray,rack+Vector3(.275*s,0,.912*t),rack+Vector3(.275*s,1.93,.912*t),.048,.046)
	for j in 5:
		var y := .12+.436*j
		b.box(ply,rack+UP*y,Vector3(.58,.039,1.85))
		b.box(steel,rack+Vector3(.281,y-.018,0),Vector3(.039,.051,1.84))
	b.collide = false
	for row in 4:
		for col in 3:
			if row == 2 and col == 0: continue
			var at := rack+Vector3(.005,.139+.436*row,(col-1)*.591)
			if (row+col)%3 == 1:
				Props.spawn(home,"cardboard_box_01",at,Vector3(0,86+col*3,0),.887,[],false)
			else:
				b.bbox(gray,at+UP*.144,Vector3(.502,.286,.511),Basis.IDENTITY,Color.WHITE,.024)
				b.bbox(steel,at+UP*.292,Vector3(.519,.035,.525),Basis.IDENTITY,Color.WHITE,.008)
				b.box(iron,at+Vector3(.252,.216,0),Vector3(.014,.034,.163))
				b.box(china,at+Vector3(.251,.112,0),Vector3(.004,.059,.107))
	for j in 3:
		var c := Vector3(4.649,F,9.45+.81*j)
		Props.spawn(home,"cardboard_box_01",c,Vector3(0,14-j*11,0),1.2)
		if j != 1:
			Props.spawn(home,"cardboard_box_01",c+UP*.407,Vector3(0,4+j*13,0),1.02,[],false)


func _lights() -> void:
	b.collide = false
	# Soft bounce down the narrow carton alcove from the open landing.
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(6.01,F+1.28,1.62)
	bounce.light_color = Color("ffdfbf")
	bounce.light_energy = .215
	bounce.light_specular = 0.
	bounce.light_volumetric_fog_energy = 0.
	bounce.light_cull_mask = 64
	bounce.omni_range = 3.27
	bounce.omni_attenuation = .61
	home.add_child(bounce)
	for spec in [[2.79,.94,"fff6ed",2.36,5.24],[3.55,5.24,"ffead3",1.62,4.95],
			[3.13,11.176,"ffedcf",2.17,4.69],[5.988,7.66,"ffce92",.478,2.57]]:
		var p := Vector3(spec[0],C-.039,spec[1])
		if p.z>9.:
			b.bbox(steel,p-UP*.399,Vector3(.365,.074,1.55),Basis.IDENTITY,Color.WHITE,.009)
			b.bbox(opal,p-UP*.45,Vector3(.338,.058,1.536),Basis.IDENTITY,Color.WHITE,.012)
			p -= UP*.435
		else:
			b.cylinder(gray,p-UP*.027,.178,.068,36)
			b.cylinder(opal,p-UP*.097,.132,.07,36,Basis.IDENTITY,Color.WHITE,true,true,.167)
			b.cylinder(iron,p-UP*.108,.018,.016,12)
		var light := OmniLight3D.new()
		light.position = p-UP*.245
		light.light_color = Color(spec[2])
		light.light_energy = spec[3]
		light.omni_range = spec[4]
		light.omni_attenuation = 1.28
		light.light_size = .28 if p.z < 3. else .136
		light.light_specular = .145
		light.light_volumetric_fog_energy = .07
		light.shadow_enabled = true
		light.shadow_bias = .055
		light.shadow_normal_bias = .46
		light.distance_fade_enabled = true
		light.distance_fade_begin = 8.
		light.distance_fade_shadow = 8.
		light.distance_fade_length = 3.75
		home.add_child(light)
