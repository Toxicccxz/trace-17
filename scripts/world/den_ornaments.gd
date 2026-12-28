extends RefCounted
## Small still life visible above the cabinet, speakers and television in
## the wider photograph. Silhouettes are interpreted, not identified models.
const F := -2.2
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

var mesh: MeshBuilder
var sphere: Array
var brass := Mats.solid(Color("ad8450"),.34,.65)
var pewter := Mats.solid(Color("8f9899"),.29,.66)
var gold := Mats.solid(Color("e4bb72"),.27,.73)
var charcoal := Mats.solid(Color("1a191c"),.43,.12)
var glaze := Mats.solid(Color("e0d5be"),.28,.08,{"clearcoat":.27})
var ebony := Mats.solid(Color("281e1a"),.29,.08,{"clearcoat":.42})
var ivory := Mats.solid(Color("eee3c4"),.49)
var leaves := Mats.solid(Color("36492b"),.62,0.,{"double":true,"vcol":true})
var stem := Mats.solid(Color("344630"),.69)
var petals := Mats.solid(Color.WHITE,.53,0.,{"double":true,"vcol":true})


func build(b: MeshBuilder) -> void:
	mesh = b
	var prev := b.xf
	var solid := b.collide
	b.collide = false
	var globe := SphereMesh.new()
	globe.radius = 1.
	globe.height = 2.
	globe.radial_segments = 18
	globe.rings = 10
	sphere = globe.get_mesh_arrays()
	_turntable()
	_cabinet()
	_mantel()
	_bouquet(Vector3(1.344,F+.916,.064),.672,true)
	_bouquet(Vector3(2.624,F+.916,-1.388),.141,false)
	b.xf = prev
	b.collide = solid


func _ovoid(mat: Material, p: Vector3, radii: Vector3, spin := Basis.IDENTITY) -> void:
	mesh.append_arrays(mat,sphere,Transform3D(spin*Basis.from_scale(radii),p))


func _turntable() -> void:
	mesh.xf = Transform3D(Basis.IDENTITY,Vector3(3.124,F+1.083,-1.413))
	var matte := Mats.solid(Color("393938"),.43,.36)
	var glass := Mats.glass(Color(.36,.41,.45,.192),.132)
	for side: float in [-1.,1.]:
		for end: float in [-1.,1.]:
			mesh.cylinder(charcoal,Vector3(side*.184,0,end*.127),.022,.012,20)
		mesh.bbox(matte,Vector3(side*.214,.066,-.157),Vector3(.024,.036,.034))
	mesh.bbox(pewter,UP*.033,Vector3(.503,.045,.364),Basis.IDENTITY,Color.WHITE,.006)
	mesh.bbox(charcoal,UP*.056,Vector3(.499,.007,.357),Basis.IDENTITY,Color.WHITE,.002)
	var deck := Vector3(-.052,.059,-.006)
	mesh.cylinder(pewter,deck,.154,.014,48)
	mesh.cylinder(charcoal,deck+UP*.014,.152,.003,48)
	mesh.cylinder(Mats.solid(Color("915747"),.65),deck+UP*.017,.044,.001,32)
	mesh.cylinder(pewter,deck+UP*.018,.003,.011,12)
	var pivot := Vector3(.184,.059,-.092)
	mesh.cylinder(matte,pivot,.028,.05,28)
	mesh.cylinder(pewter,pivot+UP*.05,.021,.006,24)
	var arm := pivot+UP*.044
	var head := Vector3(.049,.096,.057)
	mesh.beam(pewter,arm,head,.005,.005)
	mesh.beam(pewter,arm,arm+Vector3(.032,0,-.035),.009,.009)
	mesh.bbox(ebony,head,Vector3(.014,.015,.025),Basis(UP,-.28),Color.WHITE,.003)
	for i in 3:
		mesh.bbox(matte,Vector3(.155+.028*i,.033,.183),Vector3(.022,.009,.004),Basis.IDENTITY,Color.WHITE,.001)
	# A hollow smoked acrylic cover with separate rim and visible hinges.
	mesh.bbox(glass,UP*.165,Vector3(.484,.006,.341),Basis.IDENTITY,Color.WHITE,.001)
	for s: float in [-1.,1.]:
		mesh.box(glass,Vector3(s*.24,.111,0),Vector3(.004,.103,.341))
		mesh.box(glass,Vector3(0,.111,s*.168),Vector3(.474,.103,.004))
		mesh.box(matte,Vector3(0,.061,s*.169),Vector3(.483,.004,.005))


func _cabinet() -> void:
	var top := Transform3D(Basis.IDENTITY,Vector3(3.769,F+.823,-1.404))
	var books := preload("res://scripts/world/reading_room.gd").new()
	books.b = mesh
	for j in 2:
		var ids: Array = [8,41,7,13,54] if j==0 else [49,24,23,69]
		var h := 0.
		var x := -.152 if j==0 else .153
		for k in ids.size():
			var thickness := .034+.007*sin(k*2.4+j)
			var length := .262-.005*k+.014*cos(k*4.51+j)
			var p := Vector3(x+.006*sin(7.*k+j),h+thickness*.5,.053+.02*cos(k*3.91))
			var turn := Basis(UP,.104*cos(k*1.9+j))*Basis(Z,-PI*.5)
			mesh.xf = top*Transform3D(turn,p)
			books._book(books._jacket(ids[k],false),thickness,length,length*.738)
			h += thickness
		mesh.xf = top*Transform3D(Basis(UP,-.146),Vector3(x,h,.041))
		if j==0:
			_keepsake()
		else:
			_clock(.064,brass)


func _keepsake() -> void:
	# Small seated ceramic bear on the taller stack.
	var biscuit := Mats.solid(Color("ab774e"),.31,.04,{"clearcoat":.26})
	_ovoid(glaze,UP*.067,Vector3(.054,.069,.047))
	_ovoid(glaze,Vector3(.002,.154,.003),Vector3(.062,.056,.051),Basis(Z,-.124))
	_ovoid(biscuit,Vector3(.003,.139,.047),Vector3(.031,.022,.015))
	_ovoid(ebony,Vector3(.003,.145,.061),Vector3(.009,.006,.004))
	for s: float in [-1.,1.]:
		_ovoid(glaze,Vector3(s*.046,.194,.005),Vector3(.021,.022,.012))
		_ovoid(biscuit,Vector3(s*.046,.194,.013),Vector3(.012,.013,.006))
		_ovoid(ebony,Vector3(s*.022,.164,.05),Vector3(.005,.006,.004))
		_ovoid(glaze,Vector3(s*.053,.079,.018),Vector3(.017,.037,.021),Basis(Z,s*.47))
		_ovoid(glaze,Vector3(s*.036,.025,.04),Vector3(.025,.025,.034))
		_ovoid(biscuit,Vector3(s*.036,.024,.07),Vector3(.014,.016,.006))
		_ovoid(Mats.solid(Color("933e31"),.44),Vector3(s*.016,.108,.045),
				Vector3(.019,.011,.007),Basis(Z,s*.237))
	_ovoid(gold,Vector3(0,.108,.052),Vector3(.008,.008,.007))


func _clock(radius: float, shell: Material) -> void:
	var axis := Basis(X,PI*.5)
	var center := UP*(radius+.014)
	mesh.bbox(shell,UP*.009,Vector3(radius*2.36,.018,radius*.89),Basis.IDENTITY,Color.WHITE,.005)
	mesh.cylinder(shell,center-Z*.025,radius,.051,40,axis)
	mesh.cylinder(gold,center+Z*.025,radius*.861,.005,40,axis)
	mesh.cylinder(ivory,center+Z*.03,radius*.788,.002,40,axis)
	for k in 12:
		var rotation := Basis(Z,k*TAU/12.)
		mesh.box(ebony,center+Z*.033+rotation*UP*radius*.672,Vector3(.002,.009,.001),rotation)
	for hand: Vector2 in [Vector2(.59,-1.44),Vector2(.421,.977)]:
		mesh.beam(charcoal,center+Z*.034,center+Z*.034+Basis(Z,hand.y)*UP*radius*hand.x,.003,.002)
	mesh.cylinder(gold,center+Z*.034,.004,.003,12,axis)


func _mantel() -> void:
	var cap := Transform3D(Basis(UP,.862).scaled_local(Vector3(.829,1.,1.)),Vector3(1.805,F+1.442,-.904))
	mesh.xf = cap
	mesh.bbox(charcoal,Vector3(0,.005,-.036),Vector3(1.316,.013,.411),Basis.IDENTITY,Color.WHITE,.003)
	mesh.xf = cap*Transform3D(Basis(UP,-.17),Vector3(.382,.012,.045))
	_clock(.108,ebony)
	# Cluster of glazed and metal ornaments along the near half of the TV.
	for k in 5:
		var p := Vector3(-.53+.174*k,.012,.048+.034*cos(3.74*k))
		mesh.xf = cap*Transform3D(Basis(UP,-.61+.36*sin(k)),p)
		var finish: Material = [glaze,pewter,brass,glaze,pewter][k]
		var scale := .058+.027*cos(k*1.484)
		mesh.cylinder(brass,Vector3.ZERO,scale*.697,.011,20)
		_ovoid(finish,UP*(.011+.646*scale),Vector3(.756,.676,.55)*scale)
		_ovoid(finish,Vector3(.42,1.32,0)*scale,Vector3(.304,.89,.268)*scale,Basis(Z,-.27))
		_ovoid(finish,Vector3(.657,2.07,0)*scale,Vector3(.37,.354,.312)*scale)
		_ovoid(gold,Vector3(.978,2.06,0)*scale,Vector3(.272,.09,.135)*scale,Basis(Z,-.124))
		for s: float in [-1.,1.]:
			_ovoid(finish,Vector3(-.13,.91,s*.433)*scale,Vector3(.844,.302,.113)*scale,Basis(Z,-.375))


func _bouquet(at: Vector3, yaw: float, tall: bool) -> void:
	mesh.xf = Transform3D(Basis(UP,yaw),at)
	# Ribbed bronze jar and a second, smaller dark glazed bud vase.
	var body := Mats.solid(Color("705037"),.35,.57) if tall else Mats.solid(Color("263933"),.25,.13)
	var height := .259 if tall else .156
	var radius := .104 if tall else .065
	var profile := [
		Vector2(.609,0),Vector2(.754,.043),Vector2(.736,.113),Vector2(.924,.205),
		Vector2(1.,.476),Vector2(.981,.605),Vector2(.836,.769),Vector2(.509,.873),
		Vector2(.444,.938),Vector2(.551,.977),Vector2(.554,1.)]
	for j in range(1,profile.size()):
		var a: Vector2 = profile[j-1]
		var d: Vector2 = profile[j]
		mesh.cylinder(brass if j==1 or j==10 else body,UP*a.y*height,radius*a.x,
				(d.y-a.y)*height,32,Basis.IDENTITY,Color.WHITE,false,true,radius*d.x)
	mesh.cylinder(charcoal,UP*(height-.008),radius*.468,.003,26)
	if tall:
		for k in 19:
			for j in range(3,8):
				var a: Vector2 = profile[j-1]
				var d: Vector2 = profile[j]
				var angle := TAU*k/19.
				var p := Basis(UP,angle+.242*a.y)*Z*(radius*a.x)
				var q := Basis(UP,angle+.242*d.y)*Z*(radius*d.x)
				mesh.beam(brass,p+UP*(a.y*height),q+UP*(d.y*height),.003,.003)
	# Vary heights and orientations individually, as in a hand-tied spray.
	var heads := [
		Vector3(-.059,.662,-.042),Vector3(.071,.529,.098),Vector3(-.143,.555,.037),
		Vector3(.182,.464,.044),Vector3(-.018,.39,.161),Vector3(.113,.589,-.074),
		Vector3(-.11,.481,-.121),Vector3(.021,.458,-.105)]
	for k in heads.size():
		var head: Vector3 = heads[k]
		if not tall: head *= Vector3(.631,.561,.687)
		var base := UP*(height-.034)+Vector3(head.x,0,head.z)*.085
		var elbow := base.lerp(head,.5)+UP*.037
		mesh.beam(stem,base,elbow,.004,.004)
		mesh.beam(stem,elbow,head,.003,.003)
		var radial := Vector3(head.x,0,head.z).normalized()
		for s: float in [-1.,1.]:
			var tip := Basis(UP,s*.68)*radial
			var root := base.lerp(elbow,.63+.18*s)
			_leaf(root,tip*(.137 if tall else .094),.029+.008*cos(k*4.771+s))
		var face := (radial*.694+Z*.363+UP*(.81+.409*cos(k*1.962))).normalized()
		var hue := Color("e1abc1").lerp(Color("eee7d9"),.39+.362*cos(k*2.921))
		if not tall: hue = Color("e0a749") if k==1 or k==2 else Color("ad2833")
		var r := (.061 if tall else .037)*(.94+.091*sin(k*1.33))
		_bloom(head,face,r,hue)


func _leaf(at: Vector3, reach: Vector3, width: float) -> void:
	var span := UP.cross(reach).normalized()
	for side: float in [-1.,1.]:
		var previous := at
		var outer := at
		for j in range(1,7):
			var t := j/6.
			var arch := sin(t*PI)
			var next := at+reach*t+UP*(.31*arch-.29*t*t)*reach.length()
			var rim := next+(side*span-UP*.316)*width*pow(arch if arch>0. else 0.,.832)
			var tint := Color("b7be9a") if side<0. else Color.WHITE
			mesh.quad(leaves,previous,outer,rim,next,UP,tint)
			previous = next
			outer = rim


func _bloom(at: Vector3, face: Vector3, radius: float, tint: Color) -> void:
	# Two staggered layers of silk petals with a cupped centre. Shape each
	# strip along a bowed spine and let its tip curl back down.
	var tangent := face.cross(X).normalized()
	var axis := tangent.cross(face).normalized()
	for layer in 2:
		var count := 13 if layer==0 else 9
		for k in count:
			var a := (k+.37*layer)*TAU/count+at.y*2.
			var along := axis*cos(a)+tangent*sin(a)
			var across := tangent*cos(a)-axis*sin(a)
			var r := radius*(1.-.233*layer+.106*sin(a*5.+layer))
			var shade := tint.darkened(.06+.045*cos(a*5.+layer)).lightened(.094*layer)
			var left := at
			var right := at
			for j in range(1,6):
				var u := j*.2
				var curl := .16+.34*layer+.136*cos(a*3.)-.281*pow(u,3.)
				var p := at+r*(along*(.041+.959*u)+face*u*curl)
				var extent := r*(.022+.219*sin(u*PI*.875))
				var l := p+across*extent
				var q := p-across*extent
				mesh.quad(petals,left,right,q,l,face,shade)
				left=l
				right=q
	_ovoid(brass,at+face*radius*.143,Vector3.ONE*radius*.221)
	for k in 7:
		var radial := axis*cos(k*TAU/7.)+tangent*sin(k*TAU/7.)
		_ovoid(gold,at+radius*(face*.248+radial*.184),Vector3.ONE*radius*.055)
