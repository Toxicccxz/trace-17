extends RefCounted
## Movable equipment seen in the Helen Avenue rear elevation photograph.
## The silhouettes and grouping follow the image, construction and colours are inferred.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const NEST := Vector3(0,.066,.061)
var face := Basis(X,PI*.5)
var axle := Basis(Z,-PI*.5)
var b := MeshBuilder.new()
var home := Node3D.new()
var collision := StaticBody3D.new()
var green := Mats.pbr("beige_wall_001",.44,Color("417160"),{"rough":.58,"normal":.18,"vcol":true})
var black := Mats.solid(Color("25282a"),.47,.27)
var coal := Mats.solid(Color("151618"),.87)
var zinc := Mats.pbr("brushed_concrete_03",.53,Color(1.35,1.39,1.43),{"metal":.67,"normal":.14,"rough":.35})
var alloy := Mats.solid(Color("a9adae"),.27,.74)
var enamel := Mats.solid(Color("303540"),.27,.34,{"clearcoat":.67})
var biscuit := Mats.pbr("beige_wall_001",.59,Color("e6dbc8"),{"normal":.26,"rough":.73})
var indigo := Mats.pbr("beige_wall_001",.52,Color("395787"),{"normal":.17,"rough":.53})
var canvas := Mats.pbr("cotton_jersey",.21,Color.WHITE,{"vcol":true,"double":true})
var dye := Mats.solid(Color.WHITE,.5,0.,{"vcol":true,"double":true})
var sole := Mats.solid(Color("2b2523"),.8)


func build(root:Node3D, _kit:HouseKit) -> void:
	home.name = "RearPatio"
	collision.name = "FurnitureBounds"
	root.add_child(home)
	home.add_child(collision)
	b.collide = false
	# The two storage groups deliberately leave the slider and stone steps clear.
	_place(Vector3(4.365,.072,-3.365),.03)
	_table()
	_sack(Vector3(-.175,.731,-.271),Vector3(.485,.261,.314),Color("eee8db"),.85)
	_stack(Vector3(4.624,.072,-2.375),.009,1)
	_stack(Vector3(3.941,.072,-2.411),-.015,1)
	_stack(Vector3(3.113,.072,-3.42),-.417,4)
	_place(Vector3(1.739,.072,-2.632),.083)
	_side_table()
	_place(Vector3(2.075,.072,-3.11),-.116)
	_tool()
	_place(Vector3(1.297,.072,-3.13),-.26)
	_sack(Vector3.ZERO,Vector3(.39,.255,.348),Color("293139"),-.48)
	b.commit(home,"OutdoorDining")

	_place(Vector3(-.791,.474,-3.31),-.217)
	_shoe(-1.)
	_place(Vector3(-.969,.474,-3.335),.185)
	_shoe(1.)
	_place(Vector3(-3.301,.072,-3.38))
	_sack(Vector3(-.156,0,.123),Vector3(.319,.414,.226),Color("ab3024"),.198,true)
	_sack(Vector3(.17,0,-.048),Vector3(.375,.367,.358),Color("673733"),-.368)
	_sack(Vector3(.458,0,.013),Vector3(.32,.284,.227),Color("385282"),.478,true)
	_solid(Vector3(.146,.166,.016),Vector3(.916,.332,.321))
	_place(Vector3(-4.94,.072,-5.566),-.133)
	_planter(.477,.336,Color("913e2c"))
	_solid(Y*.165,Vector3(.435,.332,.435))
	b.commit(home,"ClogsAndGardenSupplies")

	_place(Vector3(-4.34,.072,-3.3))
	_shelter()
	_place(Vector3(-4.774,.072,-2.61),-.389)
	_wheelie(black)
	_place(Vector3(-5.448,.072,-2.971),-.583)
	_wheelie(indigo)
	_place(Vector3(-4.935,.072,-4.169),-1.289)
	_grill()
	_sack(Vector3(-.61,.917,.032),Vector3(.267,.149,.318),Color("dadcdb"),.191)
	b.commit(home,"BarbecueAndCanopy")


# Patio furniture is authored facing local +Z. Keep physical bounds independent of the
# small rendered components so the player can slide past rolled rims and chair feet.
func _place(pos:Vector3, angle:=0.) -> void:
	b.xf = Transform3D(Basis(Y,PI+angle),pos)


func _solid(origin:Vector3, size:Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var bounds := CollisionShape3D.new()
	bounds.shape = shape
	bounds.transform = b.xf * Transform3D(Basis.IDENTITY,origin)
	collision.add_child(bounds)


func _tube(mat: Material, a: Vector3, c: Vector3, radius:float, tip := -1.) -> void:
	var d := c-a
	var axis := d.normalized()
	var side := axis.cross(Z if absf(axis.z)<.89 else X).normalized()
	b.cylinder(mat,a,radius,d.length(),10,Basis(side,axis,side.cross(axis)),Color.WHITE,false,true,tip)


func _rounded(mat:Material, p:Vector3, size:Vector3, bevel:=.008, color:=Color.WHITE) -> void:
	b.bbox(mat,p,size,Basis.IDENTITY,color,bevel)


# Nested patio chairs with flared legs, dished seat and curved slatted backrests.
func _chair(index:int) -> void:
	var tint := Color("d0d4d1") if index == 0 else Color.WHITE
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var foot := Vector3(.262*s,.01,t*.266)
			var top := Vector3(.222*s,.418,t*.18)
			b.beam(green,foot,top,.041,.036,tint)
			_rounded(green,foot,Vector3(.046,.021,.044),.004,tint)
		# Flare the arm supports clear of the seat above.
		var elbow := Vector3(.255*s,.45,.18)
		b.beam(green,Vector3(.222*s,.408,.18),elbow,.038,.035,tint)
		b.beam(green,elbow,Vector3(.264*s,.591,.185),.038,.035,tint)
		b.beam(green,Vector3(.211*s,.433,-.179),Vector3(.223*s,.869,-.316),.041,.038,tint)
		var arm := Vector3(.266*s,.594,.199)
		for i in 7:
			var t := float(i+1)/7.
			var q := Vector3(s*(.266+.009*sin(PI*t)-.035*t),.594+.016*sin(PI*t)+t*.013,.199-.442*t)
			b.bevel = .005
			b.beam(green,arm,q,.061,.022,tint)
			b.bevel = 0.
			arm = q
	for j in 9:
		var z := -.192+.048*j
		var y := .415+.015*pow(z/.2,2.)
		_rounded(green,Vector3(0,y,z),Vector3(.461,.024,.046),.005,tint)
		# Molded stacking stops rest on the following slat of the lower chair.
		if j in [1,6]:
			var low := .427+.015*pow((z+.048)/.2,2.)-NEST.y
			for s:float in [-1.,1.]:
				_rounded(green,Vector3(.177*s,(y-.011+low)*.5,z-.005),Vector3(.035,y-.011-low,.017),.003,tint)
	_rounded(green,Vector3(0,.407,.215),Vector3(.459,.042,.023),.008,tint)
	# Bow the strips across the back and keep the slots open to cast shadows.
	for k in 8:
		var t := k/7.
		var width := .212+.009*t
		for j in 9:
			var x := j*(2./9.)-1.
			var p := _rib(x,width,t)
			var q := _rib(x+2./9.,width,t)
			b.beam(green,p,q,.024,.054 if k==7 else .038,tint)
	for i in 2:
		var x := .091 if i else -.091
		b.beam(green,Vector3(x,.456,-.216),Vector3(x,.86,-.342),.017,.012,tint)


func _rib(u:float, w:float, t:float) -> Vector3:
	return Vector3(w*u,.477+.383*t+.026*t*(1.-u*u),-.2-.118*t-.025*(1.-u*u))


func _stack(pos:Vector3, angle:float, count:int) -> void:
	_place(pos,angle)
	var base := b.xf
	var offset := NEST*(count-1)
	_solid(Y*.431+offset*.5,Vector3(.51,.862,.52)+offset)
	for k in count:
		# Advance each seat away from the backrest below.
		b.xf = base * Transform3D(Basis.IDENTITY,NEST*k)
		_chair(k)


func _table() -> void:
	# Tempered smoked top, continuous rolled black rim and a detached white insert.
	var top := Vector3(0,.72,0)
	b.cylinder(black,top-Y*.032,.72,.037,56)
	b.cylinder(enamel,top+Y*.005,.703,.005,56)
	b.cylinder(black,top+Y*.01,.04,.004,20)
	b.cylinder(coal,top+Y*.014,.022,.001,20)
	b.cylinder(biscuit,Vector3.ZERO,.568,.013,48)
	b.cylinder(zinc,Y*.013,.568,.004,48)
	b.cylinder(biscuit,Y*.017,.563,.003,48)
	for j in 4:
		var radial := Basis(Y,j*PI*.5+.758)*X
		var heel := radial*.635+Y*.012
		_tube(black,heel,radial*.523+Y*.687,.021)
		b.cylinder(coal,radial*.635,.027,.017)
		_tube(black,radial*.58+Y*.347,radial*.235+Y*.379,.013)
	b.cylinder(black,Y*.37,.24,.021,32)
	var tabletop := CylinderShape3D.new()
	tabletop.radius = .72
	tabletop.height = .73
	var bounds := CollisionShape3D.new()
	bounds.shape = tabletop
	bounds.transform = b.xf * Transform3D(Basis.IDENTITY,Y*.365)
	collision.add_child(bounds)


func _tool() -> void:
	var tilt := Basis(X,-.341)
	var root := Vector3(0,.185,0)
	_solid(root,Vector3(.471,.372,.124))
	b.bbox(biscuit,root,Vector3(.475,.38,.025),tilt,Color.WHITE,.008)
	for i in 7:
		var pt := Vector3((i-3)*.063,.033,.014)
		b.bbox(biscuit,root+tilt*pt,Vector3(.013,.302,.009),tilt,Color.WHITE,.003)
	b.box(zinc,root-tilt.y*.18,Vector3(.478,.028,.026),tilt)
	_tube(black,root,root+tilt.y*1.049,.015)
	for s:float in [-1.,1.]:
		_tube(black,root+tilt.y*1.041,root+tilt.y*1.157+X*.069*s,.011)
	_tube(black,root+tilt.y*1.158-X*.079,root+tilt.y*1.158+X*.079,.016)


# Rolled stainless hood, black cast end plates and a recessed grill cart.
func _grill() -> void:
	_solid(Vector3(0,.527,.004),Vector3(.886,1.045,.592))
	_solid(Y*.874,Vector3(1.52,.081,.52))
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			var wheel := Vector3(.374*s,.056,.201*t)
			b.cylinder(coal,wheel-X*.023,.056,.046,18,axle)
			b.cylinder(alloy,wheel-X*.024,.032,.048,14,axle)
			b.box(black,wheel+Y*.044,Vector3(.035,.087,.066))
	_rounded(zinc,Y*.139,Vector3(.899,.052,.588))
	_rounded(black,Y*.479,Vector3(.863,.651,.543))
	for s:float in [-1.,1.]:
		var door := Vector3(.211*s,.474,.275)
		_rounded(enamel,door,Vector3(.415,.605,.027),.006)
		_rounded(black,door,Vector3(.386,.571,.034),.008)
		var pull := door+Vector3(-.163*s,.156,.03)
		for t:float in [-1.,1.]:
			b.cylinder(zinc,pull+Y*.094*t-Z*.014,.012,.061,12,face)
		b.cylinder(alloy,pull+Z*.047-Y*.103,.013,.206,14)
		var tray := Vector3(.602*s,.875,0)
		_rounded(zinc,tray,Vector3(.332,.063,.522),.017)
		_rounded(enamel,tray+Y*.032,Vector3(.274,.018,.454))
		b.beam(black,tray-X*.179*s-Y*.21,tray+X*.09*s-Y*.031,.035,.149)
		for j in 4:
			b.box(black,Vector3(s*.433,.255+.033*j,-.091),Vector3(.004,.016,.246))
	_rounded(zinc,Y*.852+Z*.025,Vector3(.9,.152,.601),.019)
	for j in 4:
		var hub := Vector3((j-1.5)*.168,.854,.326)
		b.cylinder(coal,hub,.048,.016,24,face)
		b.cylinder(alloy,hub+Z*.015,.043,.032,24,face,Color.WHITE,true,true,.036)
		_rounded(black,hub+Z*.05,Vector3(.029,.064,.015),.006)
		_rounded(biscuit,hub+Z*.059+Y*.021,Vector3(.005,.017,.001))
		for i in 6:
			var rotation := Basis(Z,-1.56+i*.345)
			b.box(coal,hub+rotation.y*.057,Vector3(.003,.01,.002),rotation)
	_rounded(black,Y*.94,Vector3(.931,.051,.62),.011)
	var axis := Vector3(0,.965,-.022)
	for i in 24:
		var angle := PI*i/24.
		var next := PI*(i+1)/24.
		var n := Vector3(0,sin(angle),cos(angle))
		var m := Vector3(0,sin(next),cos(next))
		var a := axis+n*.28
		var c := axis+m*.28
		b.quad(zinc,a-X*.418,a+X*.418,c+X*.418,c-X*.418,n+m,Color.WHITE,
				PackedVector2Array(),PackedVector2Array(),[n,n,m,m])
		for s:float in [-1.,1.]:
			b.quad(black,a+X*.413*s,a+X*.413*s+n*.006,c+X*.413*s+m*.006,c+X*.413*s,-X*s)
			b.quad(enamel,a+X*.413*s+n*.006,a+X*.453*s+n*.006,c+X*.453*s+m*.006,
					c+X*.413*s+m*.006,n+m,Color.WHITE,PackedVector2Array(),PackedVector2Array(),[n,n,m,m])
			var cap := axis+X*.453*s
			b.tri(black,cap,cap+n*.286,cap+m*.286,X*s)
	# Temperature dial and lifted tubular handle.
	var tilt := Basis(X,1.01)
	var dial := axis+tilt.y*.274
	b.cylinder(black,dial,.054,.02,30,tilt)
	b.cylinder(alloy,dial+tilt.y*.02,.049,.007,30,tilt)
	b.cylinder(biscuit,dial+tilt.y*.027,.043,.001,30,tilt)
	b.beam(black,dial+tilt.y*.029,dial+tilt.y*.029+tilt.z*.016-X*.031,.003,.002)
	for s:float in [-1.,1.]:
		_tube(black,Vector3(.332*s,1.027,.239),Vector3(.332*s,1.059,.351),.024)
	b.cylinder(alloy,Vector3(-.355,1.058,.35),.021,.71,18,axle)
	b.cylinder(black,Vector3(-.209,1.058,.35),.022,.418,18,axle)


func _wheelie(mat:Material) -> void:
	_solid(Y*.445,Vector3(.53,.89,.593))
	for s:float in [-1.,1.]:
		var pin := Vector3(.221*s,.091,-.217)
		b.cylinder(coal,pin-X*.024,.091,.048,18,axle)
		b.cylinder(black,pin-X*.025,.047,.05,16,axle)
		_tube(mat,Vector3(.227*s,.753,-.241),Vector3(.227*s,.905,-.368),.026)
		b.cylinder(black,Vector3(.217*s,0,.201),.024,.064)
	_rounded(mat,Y*.433,Vector3(.465,.786,.493),.046)
	_rounded(mat,Y*.783,Vector3(.501,.151,.547),.023)
	_rounded(mat,Y*.846,Vector3(.555,.042,.607),.012)
	_rounded(coal,Y*.871,Vector3(.537,.018,.591),.007)
	_rounded(mat,Y*.898,Vector3(.56,.043,.615),.019)
	for j in 4:
		_rounded(mat,Vector3((j-1.5)*.116,.917,-.034),Vector3(.05,.023,.382))
	b.cylinder(black,Vector3(-.256,.905,-.37),.018,.512,14,axle)
	_rounded(mat,Vector3(0,.887,.324),Vector3(.208,.029,.066))


func _shelter() -> void:
	# Fluted panels on a lean-to frame between the house and the yard.
	var edge := Vector3(0,2.453,-1.242)
	var across := Vector3(2.26,-.481,0)
	var run := Vector3(0,0,2.524)
	for s:float in [-1.,1.]:
		# The edge starts at the rear fascia, not at the canopy centre.
		# Keep both legs on the patio instead of driving one through the kitchen.
		var corner := edge+across+run*(.5+.5*s)
		var post := corner-Z*(.097*s)
		var foot := Vector3(post.x,0,post.z)
		b.beam(black,foot,post,.066,.066)
		b.beam(black,post-Y*.297,corner-across*.155,.036,.036)
		_rounded(zinc,foot+Y*.012,Vector3(.118,.024,.118))
		_solid((post+foot)*.5,Vector3(.08,post.y,.08))
	# Anchor the rear beam to brick only. Its high end crosses the
	# kitchen window and needs its own upright clear of the sill.
	for i in 7:
		var p := edge+run*(i/6.)
		b.beam(black,p,p+across,.042,.062)
		if i == 0: continue
		var plate := edge+across*(i/6.)-Z*.025
		b.box(zinc,plate-Y*.084,Vector3(.072,.207,.066))
		for j in 2:
			b.cylinder(alloy,plate-Y*(.046+j*.113)+Z*.03,.009,.018,6,face)
	for t:float in [.078,.978]:
		var post_end := edge+run*t
		var base := post_end-Y*post_end.y
		b.beam(black,base,post_end,.048,.048)
		b.beam(black,post_end-Y*.294,post_end+Z*(.285 if t<.5 else -.285),.031,.031)
		_rounded(zinc,base+Y*.012,Vector3(.108,.024,.108))
		_solid((base+post_end)*.5,Vector3(.064,post_end.y,.064))
	for j in 3:
		var p := edge+across*(j*.5)
		b.beam(black,p,p+run,.066,.065)
	var cover := Mats.solid(Color("586c93"),.31,.08,{"double":true})
	for j in 54:
		var p := edge+run*(j/54.)+Y*(.046 if j%2 else .035)
		var q := edge+run*((j+1)/54.)+Y*(.035 if j%2 else .046)
		b.quad(cover,p,q,q+across,p+across,Y)
	b.beam(zinc,edge+across,edge+across+run,.065,.077)


# Small objects deliberately carry no collision. The image gives their outlines only.
func _planter(width:float, height:float, color:Color) -> void:
	var top := .5*width
	var bottom := top*.76
	for i in 4:
		var d := Basis(Y,i*PI*.5)
		var left := d.z-d.x
		var right := d.z+d.x
		b.quad(dye,left*bottom,right*bottom,right*top+Y*height,left*top+Y*height,d.z,color)
		b.bbox(dye,d.z*top+Y*height,Vector3(width+.021,.038,.025),d,color,.006)
	b.box(coal,Y*(height-.051),Vector3(width*.943,.01,width*.943))
	for i in 22:
		var p := Vector3(sin(4.64*i)*.391*width,height-.047,cos(i*1.815)*.363*width)
		b.box(sole,p,Vector3(.037,.01,.019),Basis(Y,.72*i))


func _side_table() -> void:
	var p := Vector3(0,.627,0)
	_rounded(black,p,Vector3(.83,.039,.547),.006)
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			_tube(black,Vector3(.37*s,.0,.213*t),Vector3(.358*s,.63,.19*t),.014)
		b.beam(black,Vector3(.364*s,.236,.208),Vector3(.364*s,.236,-.208),.021,.026)
	_rounded(black,Y*.245,Vector3(.741,.021,.425))
	# Stacked buckets, small bottle and a couple of flowerpots.
	b.cylinder(indigo,Vector3(-.13,.256,0),.124,.291,26,Basis.IDENTITY,Color.WHITE,true,true,.157)
	b.cylinder(black,Vector3(-.13,.543,0),.163,.012,26)
	var jug := Vector3(.24,.6465,-.079)
	b.cylinder(biscuit,jug,.079,.184,20)
	b.cylinder(biscuit,jug+Y*.184,.079,.041,20,Basis.IDENTITY,Color.WHITE,true,true,.024)
	b.cylinder(dye,jug+Y*.225,.025,.024,16,Basis.IDENTITY,Color("957b49"))
	b.cylinder(dye,jug+Y*.028,.08,.123,20,Basis.IDENTITY,Color("82ad41"))
	for j in 3:
		var cup := Vector3(-.233,.6465+.035*j,.035)
		b.cylinder(sole,cup,.067,.108,24,Basis.IDENTITY,Color.WHITE,true,true,.094)
		b.cylinder(black,cup+Y*.108,.097,.017,24)
		b.cylinder(coal,cup+Y*.125,.088,.002,24)
	_solid(Y*.313,Vector3(.785,.63,.514))


# Folded sacks with a crumpled waist and gathered neck. Vary ridge phase per sack.
func _sack(pos:Vector3, size:Vector3, tone:Color, seed_:float, band:=false) -> void:
	var last := PackedVector3Array()
	var axis := Basis(Y,seed_)
	for j in 15:
		var v := j/14.
		var row := PackedVector3Array()
		var girth := .918+.12*sin(v*5.)-.735*smoothstep(.54,.88,v)+.42*smoothstep(.89,1.,v)
		for i in 32:
			var a := TAU*i/32.
			var crease := sin(a*8.+v*4.+seed_)*.059+sin(a*13.-v*4.1)*.046+sin(v*18.-3.*a)*.023
			var w := maxf(.049,girth+crease)*.5
			var h := v+v*(sin(3.*a+seed_)*.053+sin(7.*a)*.043)
			var offset := Vector3(w*cos(a)+.094*sin(2.8*v),h,w*sin(a)+.074*sin(5.*v))
			row.append(pos+axis*(size*offset))
		if j:
			for i in 32:
				var q := (i+1)%32
				var hint := axis*Vector3(cos(TAU*i/32.),0,sin(TAU*i/32.))
				var shade := tone
				if band and j in [5,6,7,11]: shade = Color("e5ddce")
				b.quad(canvas,last[i],last[q],row[q],row[i],hint,shade)
		last=row
	b.poly(coal,Array(last),Y)


# Low garden clogs. Sweep a stitched rim, a hollow heel cup and an upturned toe
# around a single last so neither the sole nor its lining clips the upper.
func _shoe(hand:float) -> void:
	var prev := PackedVector3Array()
	for j in 12:
		var points := PackedVector3Array()
		for i in 32:
			var a := TAU*i/32.
			var front := cos(a)
			var toe := maxf(front,0.)
			var x := .055*sin(a)*(1.+.181*front)-.011*toe*hand
			var z := .141*front
			var p := Vector3(x,.018*pow(toe,4.),z)
			if j<=2:
				p += Y*(j*.009)
			elif j<=6:
				var t := (j-2)/4.
				p.x *= 1.-.19*t*t
				p.y += .019+t*(.053+.02*sin(a)*sin(a))
				p.z -= t*t*(.122*toe-.014*maxf(-front,0.))
			else:
				var t := (j-7)/4.
				p.x *= .738-.09*t
				p.y += .073+.019*sin(a)*sin(a)-.046*t
				p.z -= .125*toe-.023*maxf(-front,0.)
			points.append(p)
		if j:
			for i in 32:
				var q := (i+1)%32
				var tip := Vector3(sin(TAU*i/32.),0,cos(TAU*i/32.))
				var hint := tip if j<=6 else -tip
				if j==7: hint = Y
				var mat := sole if j<=2 else coal
				if j==7: mat = black
				b.quad(mat,prev[i],prev[q],points[q],points[i],hint)
		prev=points
	b.poly(coal,Array(prev),Y)
