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
var hardwood := Mats.pbr("wood_floor",1.06,Color("a86178"),{"normal":.53,"rough":.68,"spec":.22})
var plaster := Mats.pbr("beige_wall_001",2.29,Color("97a082"),{"normal":.42})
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


var historical := false


func build(root: Node3D, kit: HouseKit, period := false) -> void:
	historical = period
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


# Low-detail collision follows the same local transform as the upholstery.
# This keeps a standing capsule clear of the cushion edges without adding
# thousands of rounded seam triangles to the static collision mesh.
func _block(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = b.xf.translated_local(at)
	var body := StaticBody3D.new()
	body.add_child(collider)
	home.add_child(body)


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
	if historical:
		_slab(.86,6.78,-1.78,9.1)
		_slab(2.22,6.78,9.1,12.22)
		_slab(.86,6.78,12.22,13.78)
	else:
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
	var jamb := 2.27 if historical else 5.13
	var lintel := 4.04 if historical else 3.27
	var right_edge := 6.78 if historical else 5.13
	var left_edge := jamb if historical else .86
	b.box(plaster,Vector3(jamb,-.955,11.265),Vector3(.12,2.49,5.03))
	if not historical:
		b.box(cement,Vector3(5.93,-.955,12.54),Vector3(1.48,2.49,.12))
	var portal := [{"s0":lintel-.96-left_edge,"s1":lintel+.96-left_edge,"y0":F,"y1":-.091}]
	kit.wall(Vector2(left_edge,8.185),Vector2(right_edge,8.185),F,C,.13,portal,[cement,Color.WHITE,false],[plaster,Color.WHITE,false],oak)
	b.box(plaster,Vector3(jamb,-.955,8.47),Vector3(.13,2.49,.58))
	b.collide = false
	for s: float in [-1.,1.]:
		kit.casing(Vector3(lintel,F+1.055,8.185),X,Z,1.92,2.11,.13,s,.079,.017,false,oak)
	var wall_runs := [
		[Vector3(.86,F,-1.78),Vector3(6.78,F,-1.78),Z],
		[Vector3(.86,F,-1.78),Vector3(.86,F,8.12),X],
		[Vector3(6.78,F,-1.78),Vector3(6.78,F,8.12),-X],
		[Vector3(left_edge,F,8.12),Vector3(lintel-1.035,F,8.12),-Z],
		[Vector3(lintel+1.035,F,8.12),Vector3(right_edge,F,8.12),-Z]]
	# The public image shows a narrow media alcove. Its depth and the
	# storage behind the partition are estimates, as is the fourth seat.
	b.collide = true
	b.box(plaster,Vector3(5.245,F+1.245,.435),Vector3(.13,2.49,4.43))
	b.collide = false
	wall_runs.append([Vector3(5.18,F,-1.78),Vector3(5.18,F,2.65),-X])
	wall_runs.append([Vector3(5.31,F,-1.78),Vector3(5.31,F,2.65),X])
	# Close the exposed end with the same four profiles as the two sides.
	for pair in [[.053,.106,.017],[.103,.013,.023],[.115,.012,.012],[.008,.016,.032]]:
		for wall in wall_runs:
			var off: Vector3 = wall[2]*.008 + UP*pair[0]
			b.beam(china,wall[0]+off,wall[1]+off,pair[2],pair[1])
		var depth: float = .008 + pair[2]*.5
		b.box(china,Vector3(5.245,F+pair[0],2.65+depth*.5),Vector3(.13+2.*depth,pair[1],depth))
	# Retain the low ceiling over the stairs. A flush drywall return along
	# the left wall houses the supply registers.
	b.box(acoustic,Vector3(1.256,.139,3.17),Vector3(.79,.307,9.9))
	for z in [.35,4.45]:
		b.box(iron,Vector3(1.33,-.016,z),Vector3(.324,.014,.225))
		for i in 16:
			b.box(china,Vector3(1.182+.019*i,-.026,z),Vector3(.01,.013,.22),Basis(Z,.38))
	for z in [.47,4.05,6.72]:
		var outlet := Vector3(.866,F+.341,z)
		b.bbox(china,outlet,Vector3(.012,.124,.08),Basis.IDENTITY,Color.WHITE,.004)
		for s: float in [-1.,1.]:
			b.bbox(china,outlet+Vector3(.008,s*.025,0),Vector3(.012,.036,.038),Basis.IDENTITY,Color.WHITE,.005)
			for t: float in [-1.,1.]:
				b.box(gray,outlet+Vector3(.014,s*.025,.008*t),Vector3(.002,.01,.003))


var warm_wood := Mats.pbr("romantic_veneer",1.11,Color("84422b"),{"rough":.74})
var vinyl := Mats.solid(Color("222322"),.43,.13)
var hide := StandardMaterial3D.new()


func _den() -> void:
	b.collide = false
	_projection()
	_media()
	_recliners()
	_massage_chair()
	_exercise_ball()
	# Loose textiles on the floor. No depictions of people, injuries
	# or original exhibit markings are reproduced here.
	preload("res://scripts/world/den_linen.gd").new().build(b)
	# Pale scraps at the base of the extended footrest and two visible
	# corners of a printed item under the blue quilt.
	var ivory := Mats.solid(Color("dedcd2"),.82,0.,{"double":true})
	for j in 5:
		var p := Vector3(3.477+.039*cos(j*1.79),F+.003+j*.003,.373+.027*sin(j*2.217))
		var turn := Basis(UP,j*.885)
		var tip := turn*Vector3(.031,.027,.032)
		var a := turn*Vector3(-.061,0,-.015)
		var c := turn*Vector3(.074,.003,.039)
		var d := turn*Vector3(.053,0,-.042)
		b.tri(ivory,p+a,p+d,p+tip,UP)
		b.tri(ivory,p+tip,p+d,p+c,UP)
		b.tri(ivory,p+tip,p+c,p+a,UP)
	b.bbox(ivory,Vector3(3.014,F+.004,1.39),Vector3(.23,.007,.27),Basis(UP,-.202))
	b.bbox(warm_wood,Vector3(3.014,F+.008,1.39),Vector3(.194,.001,.244),Basis(UP,-.202))
	var corner := Vector3(6.03,F,-1.305)
	for j in 3:
		var base := corner+Z*(j*.82)
		if j == 1:
			Props.spawn(home,"cardboard_box_01",base,Vector3(0,12,0),1.28)
		else:
			_cartons(base,15.-j*9.,1.28,1.06)
	# A side table and cartons continue the storage past the viewing area.
	Props.spawn(home,"side_table_01",Vector3(6.358,F,4.8),Vector3(0,-85,0))
	Props.spawn(home,"mantel_clock_01",Vector3(6.36,F+.5506,4.78),Vector3(0,-88,0),.95,[],false)
	_cartons(Vector3(6.283,F,5.529),5.,1.31,1.09)
	Props.spawn(home,"cardboard_box_01",Vector3(6.019,F,6.19),Vector3(0,88,0),1.17)


# The single scanned carton has a caved-in lid (277 to 342 mm). For the
# load-bearing boxes only, re-form the folds into a nearly level top.
# Keep the original UVs, creases and sides. Never mutate the imported mesh.
func _cartons(at: Vector3, yaw: float, lower: float, upper: float) -> void:
	const SUPPORT := .319
	var base := Props.spawn(home,"cardboard_box_01",at,Vector3(0,yaw,0),lower,[],false)
	var piece := base.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var bounds := piece.mesh.get_aabb()
	var data := piece.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var h := vertices[i].y - bounds.position.y
		if h > .19:
			vertices[i].y = bounds.position.y + minf(.19+(h-.19)*1.55, SUPPORT+.04*(h-.30))
	data[Mesh.ARRAY_VERTEX] = vertices
	var formed := ArrayMesh.new()
	formed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	formed.surface_set_material(0,piece.get_active_material(0))
	piece.mesh = formed
	var collider := BoxShape3D.new()
	collider.size = Vector3(bounds.size.x,SUPPORT,bounds.size.z)
	var shape := CollisionShape3D.new()
	shape.shape = collider
	shape.position.y = SUPPORT*.5
	var body := StaticBody3D.new()
	body.add_child(shape)
	base.add_child(body)
	# Seat the folded bottom flaps in the lid, with the narrower box
	# wholly on its support. Its collision must move with the new height.
	Props.spawn(home,"cardboard_box_01",at+UP*(SUPPORT*lower-.006*upper),Vector3(0,yaw-4.,0),upper)


func _projection() -> void:
	# Angled silver widescreen with a deep cabinet, recessed glass and
	# cloth grille. The low dark plinth is separate from the TV.
	var screen := Mats.solid(Color("242c30"),.185,.21,{"clearcoat":.53})
	var sponge := Mats.pbr("cotton_jersey",.24,Color("302f2d"),{"normal":.34})
	var plastic := Mats.solid(Color("9b9c97"),.39,.23)
	b.xf = Transform3D(Basis(UP,.862).scaled_local(Vector3(.829,1.,1.)),Vector3(1.805,F,-.904))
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
	_speaker(Vector3(1.344,F,.064),.672)
	_speaker(Vector3(2.624,F,-1.388),.141)


# Both objects are named in the account of the forensic testimony. Their
# orientation, dimensions and position relative to the outlet are inferred.
func _massage_chair() -> void:
	var padded := hide.duplicate() as StandardMaterial3D
	padded.albedo_color = Color("302e2d")
	padded.roughness = .98
	var bolster := hide.duplicate() as StandardMaterial3D
	bolster.albedo_color = Color("202022")
	var base := Vector3(1.594,F,3.997)
	b.xf = Transform3D(Basis(UP,1.315),base)
	# Fixed plinth, sliding track, carriage and the reclining back shell.
	b.collide = true
	b.bbox(iron,Vector3(0,.066,.055),Vector3(.764,.124,.899),Basis.IDENTITY,Color.WHITE,.036)
	b.bbox(vinyl,Vector3(0,.274,.038),Vector3(.763,.324,.696),Basis.IDENTITY,Color.WHITE,.081)
	b.bbox(vinyl,Vector3(0,.787,-.346),Vector3(.694,.984,.213),Basis(X,-.355),Color.WHITE,.09)
	b.bbox(iron,Vector3(0,.293,.542),Vector3(.576,.385,.189),Basis(X,-.19),Color.WHITE,.052)
	b.collide = false
	_block(Vector3(0,.43,.05),Vector3(.85,.467,.662))
	_block(Vector3(0,.3,.669),Vector3(.542,.375,.193))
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


func _speaker(at: Vector3, yaw: float) -> void:
	b.xf = Transform3D(Basis(UP,yaw),at)
	b.collide = true
	b.bbox(vinyl,UP*.458,Vector3(.364,.916,.411),Basis.IDENTITY,Color.WHITE,.014)
	b.collide = false
	b.bbox(iron,Vector3(0,.465,.208),Vector3(.348,.886,.019),Basis.IDENTITY,Color.WHITE,.007)
	var axis := Basis(X,PI*.5)
	for spec in [[.328,.155],[.601,.067]]:
		var p := Vector3(0,spec[0],.217)
		var r: float = spec[1]
		b.cylinder(chrome if r<.1 or at.z<0 else china,p,r,.009,36,axis)
		b.cylinder(vinyl,p+Z*.009,r*.92,.009,36,axis)
		b.cylinder(black,p+Z*.018,r*.832,.007,36,axis,Color.WHITE,true,true,r*.731)
		b.cylinder(iron,p+Z*.024,r*.722,.006,36,axis,Color.WHITE,true,true,r*.334)
		b.cylinder(black,p+Z*.03,r*.327,.006,36,axis,Color.WHITE,true,true,r*.168)
		for j in 6:
			var a := j*TAU/6.
			b.cylinder(iron,p+(X*cos(a)+UP*sin(a))*r*.957+Z*.009,.003,.002,8,axis)
	b.xf = Transform3D.IDENTITY


func _media() -> void:
	# AV components on a steel rack and an adjacent red-stained cabinet.
	var p := Vector3(3.124,F,-1.413)
	_block(p+UP*.578,Vector3(.564,1.156,.458))
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			b.cylinder(iron,p+Vector3(.261*s,0,.21*t),.019,1.074,12)
	for j in 5:
		var at := p+UP*(.062+.251*j)
		b.bbox(black,at,Vector3(.562,.035,.468),Basis.IDENTITY,Color.WHITE,.006)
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
	var c := Vector3(3.769,F,-1.404)
	b.collide = true
	b.bbox(warm_wood,c+UP*.4,Vector3(.611,.799,.468),Basis.IDENTITY,Color.WHITE,.007)
	b.collide = false
	b.bbox(oak,c+UP*.808,Vector3(.633,.028,.518),Basis.IDENTITY,Color.WHITE,.007)
	for s: float in [-1.,1.]:
		b.bbox(warm_wood,c+Vector3(s*.153,.414,.244),Vector3(.301,.726,.032),Basis.IDENTITY,Color.WHITE,.006)
		b.bbox(steel,c+Vector3(s*.043,.639,.279),Vector3(.012,.128,.039),Basis.IDENTITY,Color.WHITE,.004)
	# Bevelled surround and small brass latch visible below the stacked papers.
	for sign_: float in [-1.,1.]:
		b.bbox(warm_wood,c+Vector3(sign_*.293,.412,.264),Vector3(.02,.724,.012))
		for y in [.063,.765]:
			b.bbox(warm_wood,c+Vector3(sign_*.151,y,.264),Vector3(.296,.017,.012))
	preload("res://scripts/world/den_ornaments.gd").new().build(b)
	b.xf = Transform3D.IDENTITY


func _recliners() -> void:
	# Stationary plinth and four individually sprung sections. The two outer
	# seats turn in towards the screen. The fourth is outside the reference.
	var leather := "res://assets/models/Ottoman_01/textures/Ottoman_01_"
	hide.albedo_color = Color("ad6138")
	hide.normal_enabled = true
	hide.normal_texture = Mats.tex(leather+"nor_gl_1k.jpg")
	hide.normal_scale = .68
	hide.roughness_texture = Mats.tex(leather+"arm_1k.jpg")
	hide.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	hide.metallic_specular = .27
	hide.vertex_color_use_as_albedo = true
	skin = Mats.shader_mat("res://shaders/den_upholstery.gdshader",{
		"leather": Mats.tex(leather+"diff_1k.jpg"),
		"relief": hide.normal_texture, "arm": hide.roughness_texture
	})
	pierced = skin.duplicate() as ShaderMaterial
	pierced.set_shader_parameter("drinks",true)
	var yaw := Basis(UP,-PI*.5)
	var origin := Vector3(4.671,F,-.969)
	var frame := Transform3D(yaw,origin)
	# Bend both the upholstery and the support rails around the sight line
	# to the TV. Keep the loose print attached to its own seat transform.
	var near_seat := Transform3D.IDENTITY
	for j in 4:
		var x: float = [0.,.98,2.048,2.977][j]
		var turn: float = [.116,.006,-.314,-.722][j]
		var reach: float = [.028,0.,.231,.623][j]
		b.xf = frame * Transform3D(Basis(UP,turn),Vector3(x,0,reach))
		if j==3: near_seat=b.xf
		_block(Vector3(0,.272,.035),Vector3(.944,.469,.928))
		_block(Vector3(0,.779,-.236),Vector3(.919,.632,.45))
		b.bbox(iron,Vector3(0,.168,-.027),Vector3(.974,.231,.809),Basis.IDENTITY,Color.WHITE,.024)
		var lean := -.24 if j==1 else -.177
		var width := .782 if j<2 else .746
		# Separate swept shell, lumbar roll and soft cap with a drawn edge.
		_pad(skin,Vector3(0,.567,-.367),Vector3(.985,.999,.203),Basis(X,-.066))
		_pad(skin,Vector3(0,.655,-.173),Vector3(.896,.385,.362),Basis(X,lean),.036)
		_pad(skin,Vector3(0,.949,-.232),Vector3(.953,.381,.368),Basis(X,lean-.065)*Basis(Z,.018*sin(11.3*j)),.025)
		_pad(skin,Vector3(0,.409,.126),Vector3(width,.807,.216),Basis(X,-1.512),.022)
		if j!=1:
			_pad(skin,Vector3(0,.219,.419),Vector3(width,.313,.214),Basis(X,-.083))
		else:
			_footrest()
	# Shaped consoles taper up to the two paired black openings. The outer
	# arms have solid pillow tops. A small bolster covers the release end.
	for j in 5:
		var x: float = [-.49,.49,1.528,2.527,3.344][j]
		var reach: float = [.032,0.,.104,.426,.947][j]
		var turn: float = [.116,.052,-.169,-.516,-.722][j]
		b.xf = frame * Transform3D(Basis(UP,turn),Vector3(x,0,reach))
		_block(Vector3(0,.359,.023),Vector3(.221,.608,.959))
		if j==2 or j==3:
			# Fill the wedge behind each angled join, not the aisle in front.
			_pad(skin,Vector3(.015,.698,-.372),Vector3(.32,.734,.286),Basis(X,-.161))
		_pad(skin,Vector3(0,.315,.017),Vector3(.232,.945,.52),Basis(X,-PI*.5))
		var inner := j>0 and j<4
		_pad(pierced if inner else skin,Vector3(0,.581,.024),Vector3(.251,1.009,.174),Basis(X,-PI*.5))
		if inner:
			_well(.157)
			_well(.319)
			_pad(skin,Vector3(0,.655,-.166),Vector3(.242,.467,.108),Basis(X,-1.478))
	# The bright soft object has a dark inset, a yellow border and two
	# projecting rounded ends. Its exact identity isn't visible.
	b.xf = frame * Transform3D(Basis(UP,.32)*Basis(Z,.198),Vector3(.081,.658,.093))
	var plush := Mats.pbr("cotton_jersey",.229,Color.WHITE,{"vcol":true,"rough":1.19})
	_pad(plush,Vector3(0,.016,0),Vector3(.32,.38,.261),Basis(X,-.501),.016,[Color("18583a")])
	_pad(plush,Vector3(.033,.135,.094),Vector3(.27,.26,.128),Basis(X,-.38),.014,[Color("f4c62e")])
	_pad(plush,Vector3(.033,.144,.134),Vector3(.223,.218,.102),Basis(X,-.38),.017,[Color("201c2b")])
	_pad(plush,Vector3(.013,.043,.165),Vector3(.338,.078,.083),Basis(Z,.033),0.,[Color("e6be38")])
	for side: float in [-1.,1.]:
		_pad(plush,Vector3(side*.173,-.078,.122),Vector3(.155,.167,.227),
				Basis(UP,side*.426)*Basis(X,-.182),.019,[Color("168049")])
		_pad(plush,Vector3(side*.207,-.093,.195),Vector3(.119,.125,.104),
				Basis(UP,side*.426),.015,[Color("215a38")])
	_pad(plush,Vector3(-.112,.053,.186),Vector3(.097,.082,.066),Basis(Z,.227),.009,[Color("c02a55")])
	b.xf = near_seat
	_folded_cover(Vector3(.065,.505,.254),Vector2(.447,.475),-.145,Color("c6d9ee"),Color("8faece"),true)
	b.xf = Transform3D.IDENTITY


var skin: ShaderMaterial
var pierced: ShaderMaterial


func _well(z: float) -> void:
	# Round lip, dark inner sleeve and recessed floor. The top cushion
	# shader punches a matching opening all the way down to the liner.
	var at := Vector3(0,.608,z)
	var cup := Mats.solid(Color("141317"),.34,.12,{"double":true})
	b.cylinder(cup,at,.047,.06,36,Basis.IDENTITY,Color.WHITE,false,true,.049)
	b.cylinder(cup,at,.047,.004,36)
	b.cylinder(vinyl,at+UP*.038,.054,.023,36,Basis.IDENTITY,Color.WHITE,false,true,.056)
	for k in 36:
		var t := k*TAU/36.
		var n := (k+1)*TAU/36.
		var u := X*cos(t)+Z*sin(t)
		var v := X*cos(n)+Z*sin(n)
		var rim := at+UP*.061
		b.quad(black,rim+u*.056,rim+v*.056,rim+v*.049-UP*.001,rim+u*.049-UP*.001,UP)


func _footrest() -> void:
	_block(Vector3(0,.275,.812),Vector3(.762,.50,.689))
	b.bbox(iron,Vector3(0,.202,.782),Vector3(.702,.256,.551),Basis.IDENTITY,Color.WHITE,.027)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			b.beam(iron,Vector3(s*.287,.18+t*.078,.364),Vector3(s*.287,.18-t*.078,.751),.019,.028)
		b.cylinder(iron,Vector3(s*.276,.009,1.024),.022,.069,16)
		b.cylinder(steel,Vector3(s*.276,.014,1.024),.024,.015,16)
	_pad(skin,Vector3(0,.198,.81),Vector3(.785,.717,.325),Basis(X,-PI*.5))
	_pad(skin,Vector3(0,.313,.808),Vector3(.762,.696,.136),Basis(X,-PI*.5))
	_pad(skin,Vector3(0,.413,.807),Vector3(.789,.722,.234),Basis(X,-PI*.5),.009)
	# A two-colour folded item in the picture. Avoid reusing the much later
	# printed magazine jacket, which carries a 2020 publication date.
	_folded_cover(Vector3(-.022,.534,.737),Vector2(.362,.452),-.072,Color("52a6b8"),Color("6596af"))
	_folded_cover(Vector3(-.043,.55,.727),Vector2(.355,.441),-.025,Color("e5aba0"),Color("bf8379"))


# Curved folded textiles follow the seat crown and turn down at the free
# edge. The small repeating spray is interpreted from the light dotted print.
func _folded_cover(at: Vector3, size: Vector2, angle: float, dye: Color, motif: Color, loose := false) -> void:
	var mat := Mats.pbr("cotton_jersey",.263,Color.WHITE,{"vcol":true,"double":true,"rough":1.28,"spec":.22})
	var turn := Basis(UP,angle)
	var grid := []
	const N := 42
	for j in N+1:
		var row := PackedVector3Array()
		for k in N+1:
			var u := k/float(N)
			var v := j/float(N)
			var p := at+turn*Vector3((u-.5)*size.x,0,(v-.5)*size.y)
			p.y += .0024*sin(15.*u+.84*sin(8.*v))+.0015*sin(21.*v+8.*u)
			# Account for the scoop in the cushion and for the falloff at
			# the rolled edge before laying the cotton on its surface.
			if loose:
				var r := maxf(absf(p.x)/.401,absf(p.z-.132)/.4035)
				p.y += .022*r*r-.059*(p.z-.132)-.051*pow(r,11.)
			else:
				var r := maxf(absf(p.x)/.3945,absf(p.z-.807)/.361)
				p.y += .009*r*r-.041*pow(r,9.)
			row.append(p)
		grid.append(row)
	for j in N:
		for k in N:
			var p: Vector3 = grid[j][k]
			var q: Vector3 = grid[j+1][k]
			var r: Vector3 = grid[j+1][k+1]
			var t: Vector3 = grid[j][k+1]
			var c := dye
			var dx := (k+3*floori(j/7.))%7-3
			var dy := j%7-3
			if absi(dx)+absi(dy)==1 or (dx==2 and dy==2):
				c=motif
			if j==0 or k==0 or j==N-1 or k==N-1:
				c=dye.darkened(.093)
			b.quad(mat,p,q,r,t,UP,c,PackedVector2Array([Vector2(p.x,p.z),Vector2(q.x,q.z),Vector2(r.x,r.z),Vector2(t.x,t.z)]))
			var drop := UP*(.013 if loose else .0165)
			if k==0: b.quad(mat,p,q,q-drop,p-drop,-X,c)
			if k==N-1: b.quad(mat,t,r,r-drop,t-drop,X,c)
			if j==0: b.quad(mat,p,t,t-drop,p-drop,-Z,c)
			if j==N-1: b.quad(mat,q,r,r-drop,q-drop,Z,c)


# The flatter back, piping, seat crown and centre hollow each get their
# own contour rings. Use metres along/across the piping for the stitch UVs.
func _pad(mat: Material, at: Vector3, size: Vector3, turn := Basis.IDENTITY, sink := 0., bands := []) -> void:
	var sections := [
		[-1.,.003],[-.975,.577],[-.88,.862],[-.638,.962],[-.381,.992],
		[-.157,1.],[-.053,1.001],[0.,.993],[.046,1.001],[.102,1.002],
		[.328,.996],[.534,.982],[.716,.957],[.838,.917],[.912,.862],
		[.957,.786],[.982,.689],[.995,.561],[1.,.41],[1.,.225],[1.,.003]]
	var rings := []
	var normals := []
	var tex := []
	var stitch := []
	var leather := mat==skin or mat==pierced
	var segments := 56 if leather else 32
	var arc := PackedFloat32Array([0.])
	var phase := 14.52*at.y+2.317*at.z+size.y*2.41
	# Smaller puckers form at the gathers, larger wrinkles run into the
	# inner corner of the leather pillow where it presses against the roll.
	for j in sections.size():
		var ring := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var radius: float = sections[j][1]
		var depth: float = sections[j][0]
		for k in segments+1:
			var a := TAU*(k%segments)/segments
			var radial := Vector2(cos(a),sin(a))
			var exponent := 5.8 if size.y>.55 else 4.35
			if not bands.is_empty(): exponent=2.31
			radial /= pow(pow(absf(radial.x),exponent)+pow(absf(radial.y),exponent),1./exponent)
			var corner := pow(absf(radial.x*radial.y),3.)
			var tight := sin(11.*a+depth+phase)+.54*sin(19.*a-depth*1.33+phase*2.13)
			var wrinkle := tight*(.0026+.0097*corner)+.0032*cos(5.*a+phase)
			var xy := radial*radius*(1.+wrinkle)
			var p := Vector3(xy.x,xy.y,depth)*size*.5
			var face := smoothstep(.61,.987,depth)
			p.z -= sink*(1.-radius*radius)*face
			p.z += size.z*wrinkle*(1.39-radius)*pow(radius,4.)
			# Fan-shaped creases pull the lumbar and head cushions down
			# toward the join without engraving the seat or the armrests.
			if leather and size.x>.84 and size.y<.5:
				var gathered := smoothstep(.03,.89,-xy.y)*face
				var line := 27.*xy.x+4.3*xy.y+phase
				p.z -= gathered*(.013*pow(.5+.5*sin(line),4.)+.009*pow(.5+.5*cos(line*1.68),5.))
				p.y += gathered*.009*sin(line)
			ring.append(at+turn*p)
			if j==0 and k>0:
				var u := TAU*(k-.5)/segments
				var along := Vector2(size.x*sin(u),size.y*cos(u))
				arc.append(arc[k-1]+along.length()*PI/segments)
			if leather:
				uv.append(Vector2(p.x,-p.y))
			elif bands.is_empty():
				# Unstitched fragment of the black massage chair's atlas.
				uv.append(Vector2(.527,.764)+xy*Vector2(.051,.153))
			else:
				uv.append(Vector2(p.x,p.y)+Vector2(.023,.005)*depth)
			uv2.append(Vector2(p.z,arc[k]))
		rings.append(ring)
		tex.append(uv)
		stitch.append(uv2)
	for j in sections.size():
		var ns := PackedVector3Array()
		for k in segments:
			var across: Vector3 = rings[j][(k+1)%segments]-rings[j][posmod(k-1,segments)]
			var through: Vector3 = rings[mini(sections.size()-1,j+1)][k]-rings[maxi(j-1,0)][k]
			ns.append(across.cross(through).normalized())
		ns.append(ns[0])
		normals.append(ns)
	for j in range(1,sections.size()):
		var dim := .77 if j==7 or j==8 else 1.
		if leather:
			dim *= .69+.31*smoothstep(-.85,.63,sections[j][0])
		var patch := Color(dim,dim,dim) if bands.is_empty() else Color(bands[0])
		for k in segments:
			var l := k+1
			var coords := PackedVector2Array()
			if leather:
				coords = PackedVector2Array([stitch[j-1][k],stitch[j-1][l],stitch[j][l],stitch[j][k]])
			b.quad(mat,rings[j-1][k],rings[j-1][l],rings[j][l],rings[j][k],normals[j][k],patch,
					PackedVector2Array([tex[j-1][k],tex[j-1][l],tex[j][l],tex[j][k]]),coords,
					[normals[j-1][k],normals[j-1][l],normals[j][l],normals[j][k]])
	# Close the little central panels using the same local coordinates.
	for j: int in [0,sections.size()-1]:
		var n := -turn.z if j==0 else turn.z
		var shade := Color.WHITE if bands.is_empty() else Color(bands[0])
		for k in range(1,segments >> 1):
			var cap := PackedVector2Array()
			if leather:
				cap = PackedVector2Array([stitch[j][0],stitch[j][2*k-1],stitch[j][2*k],stitch[j][2*k+1]])
			b.quad(mat,rings[j][0],rings[j][2*k-1],rings[j][2*k],rings[j][2*k+1],n,shade,
					PackedVector2Array([tex[j][0],tex[j][2*k-1],tex[j][2*k],tex[j][2*k+1]]),cap,[n,n,n,n])


func _laundry() -> void:
	var shift := 1.52 if historical else 0.
	var axis := Basis(X,-PI*.5)
	for x: float in [1.584+shift,2.369+shift]:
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
		b.box(ply,p+Vector3(0,1.716,.347),Vector3(.778,.798,.392))
		for s: float in [-1.,1.]:
			b.bbox(oak,p+Vector3(s*.194,1.712,.142),Vector3(.38,.777,.043),Basis.IDENTITY,Color.WHITE,.006)
			b.box(chrome,p+Vector3(s*.049,1.473,.102),Vector3(.011,.107,.047))
	# Soap containers and folded towels on top of the washer.
	for i in 3:
		var p := Vector3(1.369+shift+.103*i,F+.953,13.249-.033*i)
		var tint: Material = [red,china,gray][i]
		b.cylinder(tint,p,.046,.203,16)
		b.cylinder(tint,p+UP*.203,.046,.038,16,Basis.IDENTITY,Color.WHITE,true,true,.017)
		b.cylinder(steel,p+UP*.241,.022,.023,12)
		b.cylinder(china,p+UP*.049,.047,.091,16)
	for j in 3:
		var towel := Mats.pbr("cotton_jersey",.52,[Color("a9957a"),Color("ebe4d5"),Color("809b9c")][j])
		b.bbox(towel,Vector3(2.34+shift,F+.985+.062*j,13.18),Vector3(.49,.065,.38),Basis(UP,.071*j),Color.WHITE,.031)
	var furnace := Vector3(3.418+shift,F,13.149)
	var tank := Vector3(4.469+shift,F,13.187)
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
	# End the supply duct above the doorway, clear of its timber casing.
	b.box(steel,furnace+UP*1.827,Vector3(.598,.51,.583))
	b.box(steel,furnace+Vector3(0,2.277,-2.192),Vector3(.683,.39,5.134))
	b.box(gray,furnace+Vector3(0,2.366,-4.829),Vector3(.683,.226,.14))
	for j in 6:
		b.box(gray,furnace+Vector3(0,2.276,-.853*j),Vector3(.694,.403,.023))
	for y: float in [0.,1.602]:
		b.cylinder(steel,tank+UP*y,.364,.057,32)
	b.cylinder(gray,tank+UP*1.656,.126,.138,22)
	b.cylinder(steel,tank+UP*1.725,.086,.765,20)
	b.cylinder(gray,tank+UP*2.468,.116,.022,24)
	b.box(gray,tank+Vector3(0,.308,-.363),Vector3(.146,.161,.077))
	b.cylinder(copper,tank+Vector3(.01,.309,-.4),.043,.04,17,axis)
	for dx: float in [-.203,.203]:
		var joint := tank+Vector3(dx,2.205,0)
		b.cylinder(copper,joint-UP*.552,.021,.552,12)
		b.cylinder(copper,joint,.021,joint.z-8.25,12,axis)
		b.cylinder(chrome,Vector3(joint.x,joint.y,8.267),.058,.017,18,axis)
		b.cylinder(copper,joint-UP*.043,.027,.069,16)
		b.cylinder(copper,joint+Z*.023,.027,.067,16,axis)
		b.cylinder(chrome,joint-UP*.325,.036,.089,12)
		b.cylinder(red,joint-UP*.279,.052,.026,12,axis)
	# Heavy-duty shelving, bins and taped cartons.
	var rack := Vector3(1.269+shift,F,10.371)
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
			var at := rack+Vector3(0,.1395+.436*row,(col-1)*.578)
			if (row+col)%3 == 1:
				Props.spawn(home,"cardboard_box_01",at,Vector3(0,86+col*3,0),.887,[],false)
			else:
				b.bbox(gray,at+UP*.143,Vector3(.502,.286,.511),Basis.IDENTITY,Color.WHITE,.024)
				b.bbox(steel,at+UP*.292,Vector3(.511,.035,.514),Basis.IDENTITY,Color.WHITE,.008)
				b.box(iron,at+Vector3(.252,.216,0),Vector3(.014,.034,.163))
				b.box(china,at+Vector3(.251,.112,0),Vector3(.004,.059,.107))
	for j in 3:
		var c := Vector3(4.649,F,9.45+.81*j)
		if j == 1:
			Props.spawn(home,"cardboard_box_01",c,Vector3(0,3,0),1.2)
		else:
			_cartons(c,14.-j*11.,1.2,1.02)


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
	var shift_for_light := 1.52 if historical else 0.
	# The published colour view has a brighter foreground and a much darker
	# console. Use a broad source at the near end rather than uniform overhead light.
	var bounce_light := AreaLight3D.new()
	bounce_light.position = Vector3(2.98,F+1.79,2.98)
	bounce_light.basis = Basis.looking_at(Vector3(.16,-.64,-1.),UP)
	bounce_light.area_size = Vector2(1.16,.86)
	bounce_light.area_range = 4.88
	bounce_light.light_color = Color("deecff")
	bounce_light.light_energy = .74
	bounce_light.light_specular = .16
	bounce_light.light_cull_mask = 64
	bounce_light.light_volumetric_fog_energy = 0.
	bounce_light.distance_fade_enabled = true
	bounce_light.distance_fade_begin = 7.5
	bounce_light.distance_fade_length = 3.
	home.add_child(bounce_light)
	for spec in [[3.43,1.22,"fffaf4",.68,5.09],[3.55,5.24,"ffead3",1.33,4.95],
			[3.418+shift_for_light,11.176,"ffedcf",2.17,4.69],[5.988-2.9*shift_for_light,7.66,"ffce92",.478,2.57]]:
		var p := Vector3(spec[0],C-.039,spec[1])
		if p.z>9.:
			for dz: float in [-.54,.54]:
				b.box(gray,p+Vector3(0,-.378,dz),Vector3(.278,.018,.044))
			b.bbox(steel,p-UP*.424,Vector3(.365,.074,1.55),Basis.IDENTITY,Color.WHITE,.009)
			b.bbox(opal,p-UP*.489,Vector3(.338,.058,1.536),Basis.IDENTITY,Color.WHITE,.012)
			p -= UP*.483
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
		light.light_size = .315 if p.z < 3. else .136
		light.light_specular = .048
		light.light_volumetric_fog_energy = .07
		light.shadow_enabled = true
		light.shadow_bias = .055
		light.shadow_normal_bias = .46
		light.distance_fade_enabled = true
		light.distance_fade_begin = 8.
		light.distance_fade_shadow = 8.
		light.distance_fade_length = 3.75
		home.add_child(light)
