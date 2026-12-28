extends RefCounted
## Fictional lower level. Floor and stairwell share the elevation of the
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
var carpet := Mats.pbr("dirty_carpet",.77,Color("aaafa5"),{"normal":.54})
var plaster := Mats.pbr("beige_wall_001",2.29,Color("e5dfd1"),{"normal":.42})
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
	_table()
	_laundry()
	_lights()
	b.commit(home,"CellarJoinery")
	kit.b = outside


func _slab(x0: float, x1: float, z0: float, z1: float) -> void:
	b.box(acoustic,Vector3(.5*(x0+x1),.345,.5*(z0+z1)),Vector3(x1-x0,.11,z1-z0))


func _structure(kit: HouseKit) -> void:
	b.box(carpet,Vector3(3.82,F-.066,2.76),Vector3(5.92,.132,9.08))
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
	for wall in wall_runs:
		var start: Vector3 = wall[0]
		var end: Vector3 = wall[1]
		var axis: Vector3 = wall[2]
		var count := ceili(start.distance_to(end)/.163)
		for i in count:
			var a := start.lerp(end,float(i)/count) + axis*.009 + UP*.447
			var z := start.lerp(end,float(i+1)/count) + axis*.009 + UP*.447
			b.uv_rot = true
			b.beam(ply,a,z,.021,.894)
			b.uv_rot = false
			b.box(iron,a+axis*.011,Vector3(.002,.88,.002))
		for pair in [[.059,.094,.04],[.867,.06,.05],[.91,.03,.076]]:
			var off: Vector3 = axis*.021 + UP*pair[0]
			b.beam(oak,start+off,end+off,pair[2],pair[1])
	# Acoustic tiles below the joists. Deep return conceals the main air duct.
	for j in 9:
		b.box(china,Vector3(3.82,.278,-.56+1.198*j),Vector3(5.91,.019,.024))
	for j in 9:
		b.box(china,Vector3(1.421+.602*j,.279,3.13),Vector3(.023,.017,9.81))
	b.box(acoustic,Vector3(1.256,.139,3.17),Vector3(.79,.307,9.9))
	for z in [.35,4.45]:
		b.box(iron,Vector3(1.33,-.016,z),Vector3(.324,.014,.225))
		for i in 16:
			b.box(china,Vector3(1.182+.019*i,-.026,z),Vector3(.01,.013,.22),Basis(Z,.38))
	for x in [1.1,3.48,6.02]:
		b.box(oak,Vector3(x,F+.335,-1.743),Vector3(.115,.165,.014))
		for s: float in [-1.,1.]:
			b.box(china,Vector3(x,F+.335+s*.037,-1.734),Vector3(.048,.048,.013))


func _den() -> void:
	Props.spawn(home,"ClassicConsole_01",Vector3(3.68,F,-1.32))
	Props.spawn(home,"Television_01",Vector3(3.58,F+.95,-1.28),Vector3(0,-3,0),1.18,[],false)
	Props.spawn(home,"book_encyclopedia_set_01",Vector3(4.197,F+.95,-1.32),Vector3.ZERO,.66,[],false)
	Props.spawn(home,"wooden_bookshelf_worn",Vector3(1.824,F,-1.37))
	Props.spawn(home,"book_encyclopedia_set_01",Vector3(1.84,F+.06,-1.34),Vector3.ZERO,1.,[],false)
	Props.spawn(home,"CoffeeTable_01",Vector3(3.54,F,.841),Vector3(0,-4,0),.92)
	Props.spawn(home,"Sofa_01",Vector3(3.65,F,2.34),Vector3(0,180,0),1.2)
	Props.spawn(home,"ArmChair_01",Vector3(5.73,F,.829),Vector3(0,-116,0),1.02)
	Props.spawn(home,"Ottoman_01",Vector3(4.97,F,.26),Vector3(0,18,0),.83)
	Props.spawn(home,"side_table_01",Vector3(2.19,F,2.39),Vector3(0,-3,0))
	Props.spawn(home,"mantel_clock_01",Vector3(2.19,F+.55,2.39),Vector3(0,34,0),.67,[],false)
	Props.spawn(home,"cardboard_box_01",Vector3(6.17,F,-1.15),Vector3(0,11,0),1.18)
	Props.spawn(home,"cardboard_box_01",Vector3(6.152,F+.40,-1.16),Vector3(0,-7,0),.93)
	Props.spawn(home,"cardboard_box_01",Vector3(1.38,F,6.74),Vector3(0,12,0),1.11)
	b.collide = false
	# Walnut speaker cabinets with fabric grilles.
	var fabric := Mats.pbr("cotton_jersey",.36,Color("32302b"),{"normal":.67})
	for x: float in [2.686,4.699]:
		var p := Vector3(x,F+.374,-1.34)
		b.bbox(oak,p,Vector3(.32,.748,.283),Basis.IDENTITY,Color.WHITE,.008)
		b.bbox(fabric,p+Z*.143,Vector3(.298,.721,.018),Basis.IDENTITY,Color.WHITE,.005)
		b.box(steel,p+Vector3(.092,-.287,.155),Vector3(.067,.023,.004))
	for j in 4:
		var center := Vector3(3.176+.018*j,F+.496+.026*j,.79)
		var turn := Basis(UP,.159*j)
		b.bbox([gray,red,oak,iron][j],center,Vector3(.16,.025,.222),turn,Color.WHITE,.003)
		b.box(china,center+turn.x*.006,Vector3(.153,.017,.221),turn)
	# A wall-mounted dartboard above the games table.
	var axis := Basis(Z,-PI*.5)
	var point := Vector3(.865,F+1.627,5.07)
	b.cylinder(iron,point,.353,.049,48,axis)
	for i in 20:
		var a := i*TAU/20.
		var d := UP*cos(a) + Z*sin(a)
		var q := UP*cos(a+PI*.1) + Z*sin(a+PI*.1)
		var p := point+X*.051
		b.tri(china if i%2 else black,p,p+d*.312,p+q*.312,X)
		for radius in [.168,.301]:
			b.quad(red if i%2 else gray,p+X*.001+d*radius,p+X*.001+q*radius,
					p+X*.001+q*(radius+.012),p+X*.001+d*(radius+.012),X)
	b.cylinder(red,point+X*.052,.02,.003,20,axis)


func _table() -> void:
	# Small table football set with through rods and alternating team jerseys.
	var p := Vector3(2.62,F,5.07)
	b.collide = true
	b.bbox(oak,p+UP*.779,Vector3(1.627,.259,.862),Basis.IDENTITY,Color.WHITE,.013)
	for s: float in [-1.,1.]:
		b.bbox(iron,p+Vector3(s*.79,.914,0),Vector3(.078,.104,.86),Basis.IDENTITY,Color.WHITE,.011)
		b.bbox(ply,p+Vector3(0,.919,s*.414),Vector3(1.58,.104,.059),Basis.IDENTITY,Color.WHITE,.008)
		for other: float in [-1.,1.]:
			var leg := p+Vector3(.697*s,0,.332*other)
			b.beam(iron,leg,leg+Vector3(-.07*s,.69,-.02*other),.084,.084)
			b.cylinder(steel,leg,.064,.03,16)
	b.collide = false
	var green := Mats.solid(Color("3a7460"),.66)
	b.box(green,p+UP*.909,Vector3(1.51,.006,.78))
	b.box(china,p+UP*.912,Vector3(.008,.002,.752))
	var axis := Basis(X,PI*.5)
	for j in 8:
		var x := (j-3.5)*.177
		var team := -1. if j in [0,1,3,5] else 1.
		var anchor := p+Vector3(x,.987,.051*sin(4.*j))
		b.cylinder(chrome,anchor-Z*.644,.009,1.288,12,axis)
		b.cylinder(iron,anchor+Z*(.571*team-.066),.021,.144,14,axis)
		var n := 1 if j == 0 or j == 7 else (2 if j == 1 or j == 6 else 3)
		for i in n:
			var man := anchor+Z*(i-(n-1)*.5)*.181
			b.cylinder(red if team < 0. else china,man-UP*.058,.017,.092,8)
			b.cylinder(steel,man+UP*.034,.016,.026,8)
			b.box(iron,man-UP*.063,Vector3(.028,.015,.042))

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
	for spec in [[3.65,1.07,"ffd4a3",2.43,5.21],[3.25,5.91,"ffdfb9",1.8,4.78],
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
		light.light_size = .136
		light.light_specular = .32
		light.light_volumetric_fog_energy = .07
		light.shadow_enabled = true
		light.shadow_bias = .055
		light.shadow_normal_bias = .65
		light.distance_fade_enabled = true
		light.distance_fade_begin = 8.
		light.distance_fade_shadow = 8.
		light.distance_fade_length = 3.75
		home.add_child(light)
