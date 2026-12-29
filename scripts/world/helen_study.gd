extends RefCounted
## Period dressing only. No documents or personal effects are copied from the case.
## This unit sits opposite the computer. Its local +Z points into the room.
const BASE := Vector3(-4.47,3.202,8.23)
const DECK := .813
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var face := Basis(X,PI*.5)
var b := MeshBuilder.new()
var books := preload("res://scripts/world/reading_room.gd").new()
var oak := Mats.pbr("romantic_veneer",1.28,Color("9e765a"),{"normal":.35,"rough":.69})
var edge := Mats.pbr("wood_table_001",1.63,Color("b68b6c"),{"normal":.37,"rough":.69})
var recess := Mats.pbr("romantic_veneer",1.08,Color("654839"),{"normal":.34,"rough":.87})
var bronze := Mats.solid(Color("ac8e62"),.32,.72)
var nickel := Mats.solid(Color("aaa9a1"),.32,.79)
var sheets := Mats.solid(Color("e7e2d4"),.88)
var pulp := Mats.solid(Color("c9bda5"),.92)
var ink := Mats.solid(Color("232425"),.52)
var smoke := Mats.solid(Color("555960"),.45)
var shell := Mats.solid(Color("c9c6b9"),.49)
var pebble := Mats.solid(Color("94948f"),.41)
var enamel := Mats.solid(Color.WHITE,.54,.0,{"vcol":true})


func build(home: Node3D) -> void:
	books.b = b
	books.rng.seed = 1254
	b.xf = Transform3D(Basis.IDENTITY,BASE)
	b.collide = false
	_joinery()
	_shelves()
	# Leave the entire magazine stack clear of the scanner base.
	b.xf = Transform3D(Basis(Y,-.033),BASE+Vector3(.15,DECK,.256))
	_printer()
	_stationery()
	_calendar()
	# Everything above is measured from BASE. Stand the unit on the west wall.
	var stand := Node3D.new()
	stand.name = "StudyWall"
	stand.transform = Transform3D(Basis(Y,PI*.5),Vector3(-3.17,BASE.y,9.55))*Transform3D(Basis.IDENTITY,-BASE)
	home.add_child(stand)
	b.commit(stand,"StudyStorage")


func _joinery() -> void:
	b.box(recess,Vector3(0,.041,.233),Vector3(2.19,.082,.401))
	b.collide = true
	b.box(recess,Vector3(0,.429,.232),Vector3(2.245,.7,.456))
	b.bbox(oak,Vector3(0,DECK-.017,.253),Vector3(2.307,.034,.515),Basis.IDENTITY,Color.WHITE,.005)
	b.collide = false
	b.bbox(edge,Vector3(0,.778,.249),Vector3(2.282,.012,.496),Basis.IDENTITY,Color.WHITE,.003)
	for side: float in [-1.,1.]:
		b.bbox(oak,Vector3(1.123*side,.438,.24),Vector3(.023,.679,.477))
		b.bbox(edge,Vector3(1.121*side,.434,.48),Vector3(.033,.673,.019),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(edge,Vector3(0,.09,.24),Vector3(2.276,.03,.478),Basis.IDENTITY,Color.WHITE,.005)
	# Recessed panels, horizontal rails, vertically cut end stiles.
	for i in 6:
		var x := (i-2.5)*.367
		if i in [2,3]: continue
		b.bbox(oak,Vector3(x,.436,.47),Vector3(.362,.656,.018),Basis.IDENTITY,Color.WHITE,.003)
		for d: float in [-1.,1.]:
			b.uv_rot = true
			b.bbox(edge,Vector3(x+.16*d,.436,.482),Vector3(.042,.655,.019),Basis.IDENTITY,Color.WHITE,.003)
			b.uv_rot = false
			b.bbox(edge,Vector3(x,.436+.304*d,.482),Vector3(.278,.046,.019),Basis.IDENTITY,Color.WHITE,.003)
		var pull := Vector3(x+(.154 if i%2==0 else -.154),.626,.491)
		b.cylinder(bronze,pull,.019,.004,20,face)
		b.cylinder(bronze,pull+Z*.004,.006,.017,16,face)
		b.cylinder(bronze,pull+Z*.021,.014,.009,20,face,Color.WHITE,true,true,.011)
	for i in 3:
		var y := .215+.22*i
		b.bbox(oak,Vector3(0,y,.475),Vector3(.725,.214,.026),Basis.IDENTITY,Color.WHITE,.004)
		b.bbox(edge,Vector3(0,y,.488),Vector3(.681,.164,.007),Basis.IDENTITY,Color.WHITE,.003)
		for d: float in [-1.,1.]:
			var p := Vector3(d*.182,y,.492)
			for k: float in [-1.,1.]:
				b.cylinder(bronze,p+X*k*.058,.011,.004,16,face)
				b.cylinder(bronze,p+X*k*.058,.005,.027,12,face)
			b.cylinder(bronze,p-X*.067+Z*.027,.006,.134,16,Basis(Z,-PI*.5))


func _shelves() -> void:
	b.collide = true
	b.box(recess,Vector3(-.781,1.446,.015),Vector3(.704,1.266,.019))
	for x: float in [-1.124,-.438]:
		b.bbox(oak,Vector3(x,1.446,.169),Vector3(.023,1.266,.326),Basis.IDENTITY,Color.WHITE,.003)
		b.bbox(edge,Vector3(x,1.446,.336),Vector3(.032,1.266,.015),Basis.IDENTITY,Color.WHITE,.003)
	for y: float in [1.187,1.498,1.791,2.09]:
		b.bbox(oak,Vector3(-.781,y,.176),Vector3(.742 if y>2. else .66,.023,.339),Basis.IDENTITY,Color.WHITE,.003)
	b.collide = false
	b.bbox(edge,Vector3(-.781,2.109,.181),Vector3(.771,.018,.368),Basis.IDENTITY,Color.WHITE,.004)
	# Lever arch binders. The last folder leans back against its neighbours.
	var bindings := ["3c5153","38454f","6c4338","616757","243647","2f404e","773b2f"]
	for i in 7:
		var lean := .287 if i==6 else .0
		var h := .319 if i%3!=0 else .311
		var turn := Basis(Y,.022*cos(i*2.3))*Basis(Z,lean)
		var location := Vector3(-1.07+.078*i+(.096 if i==6 else 0.),DECK+.036*sin(lean),.179+.012*cos(i*3.56))
		b.xf = Transform3D(turn,BASE+location)
		var dye := Color(bindings[i])
		for d: float in [-1.,1.]:
			b.box(enamel,Vector3(.034*d,h*.5,0),Vector3(.003,h,.268),Basis.IDENTITY,dye)
		b.box(pulp,Vector3(0,h*.5,.005),Vector3(.058,h-.02,.246))
		b.bbox(enamel,Vector3(0,h*.5,.132),Vector3(.071,h,.007),Basis.IDENTITY,dye,.003)
		b.box(sheets,Vector3(0,h-.098,.136),Vector3(.054,.154,.001))
		for k in 3:
			b.box(smoke,Vector3(0,h-.058-.031*k,.1367),Vector3(.044,.001,.0006))
		b.cylinder(nickel,Vector3(0,.064,.135),.015,.003,18,face)
		b.cylinder(ink,Vector3(0,.064,.138),.012,.001,18,face)
	for i in 3:
		var row: Array = [[6,24,7,37,13,15,23,75,79,41],[8,54,49,69,2,24],[41,2,37,8,23,75,6,54,15]][i]
		var y: float = [1.1985,1.5095,1.8025][i]
		var x := -1.108 if i!=1 else -.69
		for id: int in row:
			var t := books.rng.randf_range(.023,.032)
			var h := books.rng.randf_range(.19,.265)
			b.xf = Transform3D(Basis(Y,PI+books.rng.randf_range(-.028,.028)),BASE+Vector3(x+t*.5,y+h*.5,books.rng.randf_range(.174,.201)))
			books._book(books._jacket(id,false),t,h,h*.69)
			x += t+.004
		books._stack(BASE+Vector3(-.91 if i==1 else -.594,y,.182),[2,49,7,24,8] if i!=2 else [41,13,15],PI+.048)


func _printer() -> void:
	# Rounded flatbed unit with a deep dark output slot and an extended tray.
	b.collide = true
	b.bbox(smoke,Vector3(0,.024,.008),Vector3(.429,.048,.332),Basis.IDENTITY,Color.WHITE,.012)
	b.bbox(shell,Vector3(0,.089,-.043),Vector3(.453,.114,.258),Basis.IDENTITY,Color.WHITE,.021)
	b.bbox(pebble,Vector3(0,.139,.017),Vector3(.463,.058,.361),Basis.IDENTITY,Color.WHITE,.015)
	b.collide = false
	b.box(ink,Vector3(0,.083,.086),Vector3(.297,.064,.004))
	for d: float in [-1.,1.]:
		b.bbox(shell,Vector3(.182*d,.086,.125),Vector3(.087,.097,.133),Basis.IDENTITY,Color.WHITE,.012)
		for i in 9:
			b.box(smoke,Vector3(d*.2265,.081,-.115+.009*i),Vector3(.0012,.041,.004))
	b.bbox(ink,Vector3(0,.047,.178),Vector3(.273,.013,.181),Basis.IDENTITY,Color.WHITE,.005)
	b.bbox(smoke,Vector3(0,.042,.289),Vector3(.168,.009,.077),Basis.IDENTITY,Color.WHITE,.004)
	b.box(sheets,Vector3(-.006,.055,.197),Vector3(.216,.002,.216),Basis(Y,.022))
	b.bbox(ink,Vector3(0,.169,.01),Vector3(.432,.006,.311))
	b.bbox(shell,Vector3(0,.182,.009),Vector3(.452,.024,.329),Basis.IDENTITY,Color.WHITE,.011)
	b.bbox(pebble,Vector3(0,.194,.005),Vector3(.372,.005,.291),Basis.IDENTITY,Color.WHITE,.002)
	b.bbox(smoke,Vector3(0,.175,.175),Vector3(.096,.009,.013),Basis.IDENTITY,Color.WHITE,.003)
	# A few sheets catch the light above the folded rear paper support.
	var basis_feed := Basis(X,-.225)
	var back := Vector3(0,.142,-.176)
	b.bbox(pebble,back+basis_feed.y*.086,Vector3(.259,.175,.014),basis_feed,Color.WHITE,.006)
	b.box(sheets,back+basis_feed.y*.103+basis_feed.z*.01,Vector3(.216,.243,.006),basis_feed)
	for d: float in [-1.,1.]:
		b.bbox(smoke,back+basis_feed*Vector3(d*.111,.032,.015),Vector3(.013,.059,.024),basis_feed)
	# Sloping membrane keypad, LCD, colour and monochrome copy buttons.
	var pad := Basis(X,.938)
	var p := Vector3(0,.143,.194)
	b.bbox(smoke,p,Vector3(.34,.012,.057),pad,Color.WHITE,.005)
	p += pad.y*.006
	b.bbox(ink,p-X*.049,Vector3(.079,.006,.036),pad)
	b.box(enamel,p-X*.049+pad.y*.003,Vector3(.068,.001,.024),pad,Color("586a64"))
	for i in 4:
		for j in 2:
			b.bbox(pebble,p+pad*Vector3(.019+.019*i,.002,.009*j*2.-.009),Vector3(.015,.004,.012),pad)
	for i in 3:
		b.cylinder(enamel,p+X*(.112+.027*i if i<2 else -.14),.01,.003,18,pad,Color(["88a58a","cd9768","b1b3aa"][i]))


func _stationery() -> void:
	# A shallow pair of stacking trays with mismatched manila slipcovers.
	b.xf = Transform3D(Basis(Y,-.057),BASE+Vector3(.856,DECK,.255))
	for i in 2:
		var h := .076*i
		b.bbox(smoke,Vector3(0,h+.004,0),Vector3(.292,.008,.361),Basis.IDENTITY,Color.WHITE,.002)
		b.bbox(smoke,Vector3(0,h+.037,-.175),Vector3(.291,.071,.007),Basis.IDENTITY,Color.WHITE,.002)
		for d: float in [-1.,1.]:
			b.bbox(smoke,Vector3(d*.142,h+.034,-.012),Vector3(.008,.064,.336),Basis.IDENTITY,Color.WHITE,.003)
			b.box(smoke,Vector3(d*.143,h+.067,-.141),Vector3(.012,.018,.031))
		var copies := 3 if i==0 else 1
		for j in copies:
			var at := Vector3(.001,h+.015+j*.015,.005-.009*j)
			var yaw := Basis(Y,.039*cos(i+j*2.07))
			b.box(sheets,at,Vector3(.216,.014,.279),yaw)
			b.box(pulp,at+Y*.0078,Vector3(.228,.0016,.297),yaw)
			b.box(enamel,at+yaw*Vector3(.048-.031*j,.0078,.154),Vector3(.078,.0016,.013),yaw,Color("cfb177"))
	b.xf = Transform3D(Basis.IDENTITY,BASE+Vector3(.458,DECK,.145))
	b.cylinder(pebble,Vector3.ZERO,.038,.106,28,Basis.IDENTITY,Color.WHITE,true,true,.047)
	b.cylinder(nickel,Y*.104,.049,.004,28)
	b.cylinder(ink,Y*.108,.045,.001,28)
	for i in 7:
		var axis := Basis(Y,.88*i)*Basis(X,.12+.17*absf(cos(i*1.56)))
		var start := axis*Vector3(0,.1,.003)
		var h := .048+.037*absf(cos(2.23*i))
		var paint := Color(["29466b","903030","c39c51","342b2c"][i%4])
		b.cylinder(enamel,start,.004,h,10,axis,paint)
		b.cylinder(nickel,start+axis.y*h,.0044,.006,10,axis)
		b.cylinder(enamel,start+axis.y*(h+.006),.004,.006,10,axis,paint)
	# Two envelopes stacked flap upwards. No readable address or correspondence.
	for i in 2:
		b.xf = Transform3D(Basis(Y,.137-i*.317),BASE+Vector3(.483-.028*i,DECK+.003*i,.368+.038*i))
		b.box(pulp if i==1 else sheets,Y*.001,Vector3(.232,.002,.105))
		b.tri(shell,Vector3(-.115,.0025,-.052),Vector3(.115,.0025,-.052),Vector3(.002,.0025,.018),Y)
	books._stack(BASE+Vector3(-.262,DECK,.221),[73,74],.087,true)


func _calendar() -> void:
	# National gallery style wall calendar, November 2010. The picture uses a
	# public-domain print already credited in the project. All dates are unmarked.
	b.xf = Transform3D(Basis(Z,.008),BASE+Vector3(.479,1.572,-.018))
	b.box(pulp,Vector3(0,0,-.005),Vector3(.372,.554,.009))
	b.box(sheets,Vector3.ZERO,Vector3(.371,.551,.0012))
	var landscape := StandardMaterial3D.new()
	landscape.albedo_texture = Mats.tex("res://assets/salon/textures/art-11227.jpg")
	landscape.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	landscape.roughness = .73
	b.quad(landscape,Vector3(-.17,.247,.001),Vector3(.17,.247,.001),Vector3(.17,.021,.001),Vector3(-.17,.021,.001),Z,Color.WHITE,
			PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))
	b.cylinder(nickel,Vector3(0,.264,.001),.004,.005,12,face)
	for i in 30:
		b.box(nickel,Vector3((i-14.5)*.012,.001,.002),Vector3(.001,.012,.002))
	for i in 8:
		b.box(pebble,Vector3((i-3.5)*.048,-.15,.0009),Vector3(.0007,.2,.0004))
	for i in 6:
		b.box(pebble,Vector3(0,-.05-.04*i,.0009),Vector3(.336,.0007,.0004))
	b.box(enamel,Vector3(0,-.038,.0011),Vector3(.336,.015,.0005),Basis.IDENTITY,Color("81403c"))
	for day in range(1,31):
		var anchor := Vector3(-.161+.048*(day%7),-.06-.04*floorf(day/7.),.0012)
		var color := Color("99463d") if day%7==0 else Color("333638")
		if day>=10: _digit(floori(day/10.),anchor,color)
		_digit(day%10,anchor+X*(.007 if day>=10 else 0.),color)


func _digit(value: int, at: Vector3, color: Color) -> void:
	var mask: int = [63,6,91,79,102,109,125,7,127,111][value]
	for i in 7:
		if not (mask & (1<<i)): continue
		var dx: float = [0,1,1,0,-1,-1,0][i]
		var dy: float = [2,1,-1,-2,-1,1,0][i]
		var pt := at + Vector3(.0023*dx,.0023*dy,0)
		var d := Vector3(.005,.001,.0003) if dx==0 else Vector3(.001,.005,.0003)
		b.quad(enamel,pt+Vector3(d.x,d.y,0)*.5,pt+Vector3(-d.x,d.y,0)*.5,
				pt-Vector3(d.x,d.y,0)*.5,pt-Vector3(-d.x,d.y,0)*.5,Z,color)
