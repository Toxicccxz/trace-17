extends RefCounted
## Turntable, figurines, flowers and the small things standing on the
## television, speakers and cabinet. Order and silhouettes follow the wide
## public photograph. The pieces themselves are interpreted, not identified.
const Av := preload("res://scripts/world/den_av.gd")
const F := -2.2
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

var mesh: MeshBuilder
var sphere: Array
var bead: Array
var rng := RandomNumberGenerator.new()
var brass := Mats.solid(Color("a07c4c"),.36,.65)
var pewter := Mats.solid(Color("a3a7a6"),.34,.58)
var gold := Mats.solid(Color("cfa863"),.30,.73)
var charcoal := Mats.solid(Color("1a191c"),.43,.12)
var ebony := Mats.solid(Color("281e1a"),.29,.08,{"clearcoat":.42})
var china := Mats.solid(Color.WHITE,.16,.0,{"vcol":true,"clearcoat":.6,"clearcoat_rough":.08,"plain":true})
var crystal := Mats.glass(Color(.84,.90,.92,.30),.04)
var cloth := Mats.pbr("cotton_jersey",.12,Color.WHITE,{"vcol":true,"double":true,"rough":1.2,"normal":.6})
var linen := Mats.solid(Color.WHITE,.88,0.,{"vcol":true,"double":true})
var leaves := Mats.solid(Color("2c3a26"),.58,0.,{"double":true,"vcol":true})
var stalk := Mats.solid(Color.WHITE,.76,0.,{"vcol":true})
var petals := Mats.solid(Color.WHITE,.66,0.,{"double":true,"vcol":true,"plain":true})


func build(b: MeshBuilder) -> void:
	mesh = b
	rng.seed = 590
	var prev := b.xf
	var solid := b.collide
	b.collide = false
	sphere = _ball(18,10)
	bead = _ball(8,5)
	_turntable()
	_row()
	_white_flowers(Av.LEFT*Transform3D(Basis(UP,.4),Vector3(-.012,Av.BOX_TOP,-.02)))
	_dried_flowers(Av.RIGHT*Transform3D(Basis(UP,-.3),Vector3(.045,Av.BOX_TOP,-.035)))
	var lid := Transform3D(Basis.IDENTITY,Av.CASE+UP*Av.CASE_TOP)
	_doll(lid*Transform3D(Basis(UP,.16),Vector3(.028,0,-.115)))
	_elephant(lid*Transform3D(Basis(UP,-.5),Vector3(.205,.1405,.065)))
	b.xf = prev
	b.collide = solid


func _ball(around: int, rings: int) -> Array:
	var globe := SphereMesh.new()
	globe.radius = 1.
	globe.height = 2.
	globe.radial_segments = around
	globe.rings = rings
	return globe.get_mesh_arrays()


func _ovoid(mat: Material, p: Vector3, radii: Vector3, spin := Basis.IDENTITY, col := Color.WHITE) -> void:
	mesh.append_arrays(mat,sphere if radii.length()>.018 else bead,Transform3D(spin*Basis.from_scale(radii),p),col)


# Profile points are radius and height in metres.
func _lathe(mat: Material, profile: Array, col := Color.WHITE, n := 20, at := Vector3.ZERO) -> void:
	for i in range(1,profile.size()):
		var a: Vector2 = profile[i-1]
		var d: Vector2 = profile[i]
		if absf(d.y-a.y)<.0002:
			mesh.cylinder(mat,at+UP*(a.y-.0003),maxf(a.x,d.x),.0004,n,Basis.IDENTITY,col)
		else:
			mesh.cylinder(mat,at+UP*a.y,a.x,d.y-a.y,n,Basis.IDENTITY,col,false,true,d.x)


func _turntable() -> void:
	mesh.xf = Transform3D(Basis.IDENTITY,Av.RACK+UP*Av.RACK_TOP)
	var matte := Mats.solid(Color("393938"),.43,.36)
	var acrylic := Mats.glass(Color(.62,.67,.69,.17),.07)
	var rim := Mats.glass(Color(.80,.85,.86,.42),.09)
	for side: float in [-1.,1.]:
		for end: float in [-1.,1.]:
			mesh.cylinder(charcoal,Vector3(side*.184,0,end*.127),.022,.014,20)
		mesh.bbox(matte,Vector3(side*.170,.070,-.166),Vector3(.034,.030,.026),Basis.IDENTITY,Color.WHITE,.003)
	mesh.bbox(pewter,UP*.037,Vector3(.446,.048,.346),Basis.IDENTITY,Color.WHITE,.005)
	mesh.bbox(charcoal,UP*.0605,Vector3(.440,.004,.338),Basis.IDENTITY,Color.WHITE,.001)
	var deck := Vector3(-.045,.062,-.004)
	mesh.cylinder(pewter,deck,.152,.013,56)
	for i in 84:
		var a := TAU*i/84.
		mesh.box(charcoal,deck+Vector3(cos(a)*.1521,.0065,sin(a)*.1521),Vector3(.0012,.004,.005),Basis(UP,-a))
	mesh.cylinder(charcoal,deck+UP*.013,.150,.003,48)
	for i in 5: mesh.cylinder(ebony,deck+UP*(.0158+.0002*i),.143-.019*i,.0003,48)
	mesh.cylinder(Mats.solid(Color("8f4b3b"),.65),deck+UP*.0165,.044,.001,32)
	mesh.cylinder(pewter,deck+UP*.017,.003,.010,12)
	var pivot := Vector3(.170,.062,-.098)
	mesh.cylinder(matte,pivot,.026,.018,28)
	mesh.cylinder(pewter,pivot+UP*.018,.016,.024,24)
	var arm := pivot+UP*.034
	var bend := Vector3(.150,.095,.040)
	var head := Vector3(.112,.088,.092)
	mesh.beam(pewter,arm,bend,.0055,.0055)
	mesh.beam(pewter,bend,head,.0055,.0055)
	mesh.beam(pewter,arm,arm+Vector3(.007,0,-.034),.008,.008)
	mesh.cylinder(pewter,arm+Vector3(.009,-.012,-.040),.012,.022,18)
	mesh.bbox(ebony,head+Vector3(-.008,-.003,.011),Vector3(.016,.011,.026),Basis(UP,-.62),Color.WHITE,.002)
	for i in 3: mesh.bbox(matte,Vector3(.128+.026*i,.066,.146),Vector3(.019,.006,.012),Basis.IDENTITY,Color.WHITE,.001)
	mesh.bbox(matte,Vector3(-.172,.040,.1745),Vector3(.060,.009,.002),Basis.IDENTITY,Color.WHITE,.0008)
	# Clear dust cover. Bright edges make the thin acrylic legible.
	var h := .112
	mesh.bbox(acrylic,UP*(.066+h),Vector3(.436,.004,.330),Basis.IDENTITY,Color.WHITE,.001)
	for s: float in [-1.,1.]:
		mesh.box(acrylic,Vector3(s*.216,.066+h*.5,0),Vector3(.003,h,.330))
		mesh.box(acrylic,Vector3(0,.066+h*.5,s*.1635),Vector3(.430,h,.003))
		for y: float in [.067,.066+h]:
			mesh.beam(rim,Vector3(-.218,y,s*.165),Vector3(.218,y,s*.165),.0032,.0032)
			mesh.beam(rim,Vector3(s*.218,y,-.165),Vector3(s*.218,y,.165),.0032,.0032)
		for t: float in [-1.,1.]: mesh.box(rim,Vector3(s*.218,.066+h*.5,t*.165),Vector3(.0032,h,.0032))


func _row() -> void:
	var cap := Av.TV*Transform3D(Basis.IDENTITY,Vector3(0,Av.TV_TOP+.001,.132))
	var kinds := [["lady",-.408,.014,.128,.3],["glass",-.322,.030,.072,-.6],["child",-.271,-.012,.081,.5],
		["bird",-.226,.040,.044,-.4],["lady",-.176,-.018,.096,-.2],["glass",-.131,.034,.060,.7],
		["child",-.083,.006,.070,-.5],["bird",-.036,.036,.039,.5],["bell",.006,-.012,.062,0.]]
	var tones := [Color("efe9de"),Color("e9dfd0"),Color("dfe4e6"),Color("f1ece6"),Color("e6d7cb")]
	for i in kinds.size():
		var k: Array = kinds[i]
		mesh.xf = cap*Transform3D(Basis(UP,k[4]),Vector3(k[1],0,k[2]))
		var h: float = k[3]
		var tone: Color = tones[i%5]
		match k[0]:
			"lady": _lady(h,tone,[Color("8fa7bd"),Color("c99a96")][i%2])
			"child": _child(h,tone,[Color("7f9c84"),Color("b9834f")][i%2])
			"bird": _bird(h,tone)
			"glass": _swan(h)
			"bell":
				_lathe(china,[Vector2(.024,0),Vector2(.0235,.004),Vector2(.018,.016),Vector2(.014,.030),Vector2(.004,.037),Vector2(.003,h)],tone)
				_ovoid(gold,UP*h,Vector3.ONE*.0045)
	mesh.xf = cap*Transform3D(Basis(UP,-.15)*Basis(X,-.17),Vector3(.132,.004,-.004))
	_oval_frame()
	mesh.xf = cap*Transform3D(Basis(UP,.3),Vector3(.306,0,.008))
	_egg()
	# Doily under the figures and a thin accumulation of dust behind them.
	mesh.xf = cap
	mesh.bbox(cloth,Vector3(-.205,.0012,.006),Vector3(.50,.0016,.150),Basis.IDENTITY,Color("d8d2c4"),.0006)
	for i in 44:
		mesh.cylinder(cloth,Vector3(-.449+.0113*i,.0006,.082),.0066,.0014,8,Basis.IDENTITY,Color("d8d2c4"))


func _lady(h: float, tone: Color, dress: Color) -> void:
	_lathe(china,[Vector2(.0,.0),Vector2(.24,.0),Vector2(.245,.03),Vector2(.19,.12),Vector2(.165,.30),Vector2(.095,.52),Vector2(.062,.585)].map(func(p: Vector2) -> Vector2: return p*h),dress)
	for i in 14:
		var a := TAU*i/14.
		_ovoid(china,Vector3(cos(a)*.215,.055,sin(a)*.215)*h,Vector3(.045,.040,.045)*h,Basis.IDENTITY,tone)
	_ovoid(china,UP*.655*h,Vector3(.095,.105,.070)*h,Basis.IDENTITY,tone)
	_ovoid(china,UP*.845*h,Vector3(.070,.085,.072)*h,Basis.IDENTITY,Color("ead2c0"))
	_ovoid(china,Vector3(0,.875,-.018)*h,Vector3(.084,.082,.078)*h,Basis.IDENTITY,Color("5d3f2b"))
	_ovoid(china,Vector3(0,.955,-.035)*h,Vector3(.045,.042,.045)*h,Basis.IDENTITY,Color("5d3f2b"))
	for s: float in [-1.,1.]:
		_ovoid(china,Vector3(s*.115,.62,.025)*h,Vector3(.030,.105,.030)*h,Basis(Z,s*.42),tone)
		_ovoid(china,Vector3(s*.095,.51,.075)*h,Vector3(.026,.080,.026)*h,Basis(Z,-s*.75),Color("ead2c0"))
	_ovoid(china,Vector3(0,.49,.105)*h,Vector3(.055,.045,.045)*h,Basis.IDENTITY,Color("b5524f"))


func _child(h: float, tone: Color, coat: Color) -> void:
	_lathe(china,[Vector2(.0,.0),Vector2(.27,.0),Vector2(.27,.055),Vector2(.23,.07)].map(func(p: Vector2) -> Vector2: return p*h),Color("8d9a6c"))
	for s: float in [-1.,1.]:
		_ovoid(china,Vector3(s*.075,.21,0)*h,Vector3(.055,.15,.06)*h,Basis.IDENTITY,tone)
		_ovoid(china,Vector3(s*.165,.50,.02)*h,Vector3(.045,.13,.048)*h,Basis(Z,s*.5),coat)
	_ovoid(china,UP*.48*h,Vector3(.135,.17,.10)*h,Basis.IDENTITY,coat)
	_ovoid(china,UP*.77*h,Vector3(.115,.125,.115)*h,Basis.IDENTITY,Color("ecd3bf"))
	_ovoid(china,Vector3(0,.83,-.02)*h,Vector3(.128,.115,.125)*h,Basis.IDENTITY,Color("a97a43"))
	_lathe(china,[Vector2(.19,.855),Vector2(.175,.875),Vector2(.10,.89),Vector2(.085,.98),Vector2(.0,1.)].map(func(p: Vector2) -> Vector2: return p*h),Color("d8c58f"))


func _bird(h: float, tone: Color) -> void:
	_lathe(china,[Vector2(0,0),Vector2(.42,0),Vector2(.38,.14),Vector2(.14,.22),Vector2(.12,.34)].map(func(p: Vector2) -> Vector2: return p*h),Color("8a7a5a"))
	_ovoid(china,Vector3(0,.60,0)*h,Vector3(.30,.27,.50)*h,Basis(X,-.35),tone)
	_ovoid(china,Vector3(0,.90,.30)*h,Vector3(.20,.20,.21)*h,Basis.IDENTITY,Color("6f8fae"))
	_ovoid(china,Vector3(0,.88,.53)*h,Vector3(.05,.045,.12)*h,Basis.IDENTITY,Color("c89443"))
	_ovoid(china,Vector3(0,.55,-.58)*h,Vector3(.12,.06,.34)*h,Basis(X,.35),Color("6f8fae"))
	for s: float in [-1.,1.]: _ovoid(china,Vector3(s*.26,.63,-.10)*h,Vector3(.07,.19,.40)*h,Basis(X,-.25),Color("7d99b4"))


# Blown glass swan: bowl, raised tail and an S-shaped neck of short beads.
func _swan(h: float) -> void:
	_lathe(crystal,[Vector2(.22,0),Vector2(.20,.06),Vector2(.07,.12)].map(func(p: Vector2) -> Vector2: return p*h))
	_ovoid(crystal,Vector3(0,.31,0)*h,Vector3(.27,.22,.42)*h,Basis(X,.12))
	_ovoid(crystal,Vector3(0,.50,-.36)*h,Vector3(.12,.24,.10)*h,Basis(X,-.7))
	for i in 11:
		var t := i/10.
		_ovoid(crystal,Vector3(0,.42+.46*t,.33+.13*sin(t*PI*1.35))*h,Vector3.ONE*(.082-.026*t)*h)
	_ovoid(crystal,Vector3(0,.91,.34)*h,Vector3(.075,.075,.12)*h)
	_ovoid(gold,Vector3(0,.89,.48)*h,Vector3(.028,.026,.075)*h)


func _oval_frame() -> void:
	var r := Vector2(.056,.075)
	var c := UP*(r.y+.004)
	const N := 44
	var prof := [Vector2(1.,-.003),Vector2(1.,.002),Vector2(.95,.0065),Vector2(.88,.005),Vector2(.84,.0065),Vector2(.80,.0015)]
	for i in N:
		var a := TAU*i/N
		var e := TAU*(i+1)/N
		var p := Vector3(cos(a)*r.x,sin(a)*r.y,0)
		var q := Vector3(cos(e)*r.x,sin(e)*r.y,0)
		for j in range(1,prof.size()):
			var u: Vector2 = prof[j-1]
			var v: Vector2 = prof[j]
			var tilt := Vector2(u.y-v.y,u.x-v.x).normalized() if j>1 else Vector2(-1.,.0)
			mesh.quad(pewter,c+p*u.x+Z*u.y,c+q*u.x+Z*u.y,c+q*v.x+Z*v.y,c+p*v.x+Z*v.y,(Z*absf(tilt.y)-p.normalized()*tilt.x).normalized())
		_ovoid(pewter,c+p*.97+Z*.004,Vector3.ONE*.0022)
	# Faded lake view: pale sky, a low shore, dull water. No portrait.
	const ROWS := 22
	for j in ROWS:
		var y0 := (j/float(ROWS)*2.-1.)*r.y*.80
		var y1 := ((j+1)/float(ROWS)*2.-1.)*r.y*.80
		var w0 := r.x*.80*sqrt(maxf(0.,1.-pow(y0/(r.y*.80),2.)))
		var w1 := r.x*.80*sqrt(maxf(0.,1.-pow(y1/(r.y*.80),2.)))
		for i in 12:
			var u0 := i/6.-1.
			var u1 := (i+1)/6.-1.
			var shore := .004+.0045*sin(i*1.9)+.002*sin(i*4.7)
			var tint := Color("bdbcae").lerp(Color("a8aca6"),j/float(ROWS)) if y0>shore else Color("5f604f") if y0>-.012 else Color("8f9086").darkened(.06*(j%2))
			mesh.quad(petals,c+Vector3(u0*w0,y0,.001),c+Vector3(u1*w0,y0,.001),c+Vector3(u1*w1,y1,.001),c+Vector3(u0*w1,y1,.001),Z,tint)
	mesh.bbox(ebony,c+Vector3(0,-.012,-.026),Vector3(.030,.112,.003),Basis(X,.40),Color.WHITE,.001)


func _egg() -> void:
	for i in 3:
		var a := TAU*i/3.+.5
		var foot := Vector3(cos(a)*.021,.003,sin(a)*.021)
		_ovoid(gold,foot,Vector3.ONE*.0038)
		mesh.beam(gold,foot,Vector3(cos(a)*.010,.016,sin(a)*.010),.003,.003)
		mesh.beam(gold,Vector3(cos(a)*.010,.016,sin(a)*.010),Vector3(cos(a)*.021,.033,sin(a)*.021),.003,.003)
	mesh.cylinder(gold,UP*.015,.0105,.003,20)
	mesh.cylinder(gold,UP*.030,.0215,.003,28,Basis.IDENTITY,Color.WHITE,false)
	var shell := []
	for i in 15:
		var t := PI*i/14.
		shell.append(Vector2(sin(t)*.0285*(1.+.11*cos(t)),.058-cos(t)*.040))
	_lathe(china,shell,Color("d9d3c2"),30)
	for y: float in [.047,.068]: mesh.cylinder(gold,UP*y,.0291,.0018,30)
	for i in 11:
		var a := TAU*i/11.
		_ovoid(china,Vector3(cos(a)*.0290,.0582,sin(a)*.0290),Vector3(.0042,.0052,.0030),Basis(UP,PI*.5-a),Color("4f6c86") if i%2 else Color("a34b4b"))


# Dark beaded jar with white chrysanthemums and almost black foliage.
func _white_flowers(at: Transform3D) -> void:
	mesh.xf = at
	var glaze := Mats.solid(Color("33231c"),.28,.18,{"clearcoat":.5})
	var prof := [Vector2(.047,0),Vector2(.056,.006),Vector2(.052,.018),Vector2(.072,.052),Vector2(.086,.096),
		Vector2(.083,.128),Vector2(.066,.160),Vector2(.045,.181),Vector2(.040,.194),Vector2(.050,.209),Vector2(.052,.214)]
	_lathe(glaze,prof,Color.WHITE,36)
	mesh.cylinder(charcoal,UP*.203,.043,.002,24)
	for row in 13:
		var y := .025+.0118*row
		var r := .05
		for i in range(1,prof.size()):
			if y>=prof[i-1].y and y<=prof[i].y: r = lerpf(prof[i-1].x,prof[i].x,(y-prof[i-1].y)/(prof[i].y-prof[i-1].y))
		var n := 26
		for i in n:
			var a := TAU*(i+.5*(row%2))/n
			var s := r*PI/n*.98
			_ovoid(brass if row in [0,6,12] else glaze,Vector3(cos(a)*r,y,sin(a)*r),Vector3(s,.0056,.0042),Basis(UP,PI*.5-a))
	var heads := [Vector3(-.045,.415,.010),Vector3(.070,.392,.030),Vector3(-.128,.352,.040),Vector3(.010,.330,.105),
		Vector3(.142,.330,-.030),Vector3(-.074,.305,.112),Vector3(.092,.292,.104),Vector3(-.100,.392,-.082),Vector3(.030,.428,-.082),Vector3(-.168,.290,-.030),Vector3(.165,.262,.062)]
	for i in heads.size():
		var head: Vector3 = heads[i]
		var base := Vector3(head.x*.18,.198,head.z*.18)
		var mid := base.lerp(head,.55)+Vector3(-head.x*.10,.018,-head.z*.10)
		mesh.beam(stalk,base,mid,.0042,.0042,Color("3b4a30"))
		mesh.beam(stalk,mid,head,.0036,.0036,Color("4b5b38"))
		var out := Vector3(head.x,0,head.z).normalized()
		for j in 3:
			var root := base.lerp(mid,.42+.27*j)
			var dir := Basis(UP,-1.2+1.15*j+.3*sin(i*2.7))*out
			_lobed(root,dir*rng.randf_range(.070,.108),.030)
		_mum(head,(out*.75+UP*rng.randf_range(.35,.95)).normalized(),rng.randf_range(.040,.052),Color("efeee4").darkened(.03*rng.randf()))
	for i in 15:
		var a := TAU*i/15.
		var dir := Vector3(cos(a),0,sin(a))
		_lobed(dir*.036+UP*(.206+.02*(i%3)),dir*rng.randf_range(.085,.125)-UP*.012*(i%2),.034)


func _lobed(at: Vector3, reach: Vector3, width: float) -> void:
	var span := UP.cross(reach).normalized()
	var lobes := [.10,.62,.44,1.,.66,.90,.48,.52,.0]
	for side: float in [-1.,1.]:
		var last := at
		var rim_last := at
		for j in range(1,9):
			var t := j/8.
			var next := at+reach*t+UP*(.30*sin(t*PI*.8)-.34*t*t)*reach.length()
			var rim: Vector3 = next+(side*span*.92-UP*.24)*width*lobes[j]+reach*.05
			var c := Color(1.1,1.12,.96) if side>0. else Color(.74,.80,.70)
			mesh.quad(leaves,last,rim_last,rim,next,UP,c)
			last = next
			rim_last = rim


# Incurved florets in five whorls. Outer strips open out, inner ones close.
func _mum(at: Vector3, face: Vector3, radius: float, tint: Color) -> void:
	var tangent := face.cross(X).normalized()
	var axis := tangent.cross(face).normalized()
	_ovoid(leaves,at-face*radius*.10,Vector3.ONE*radius*.20)
	for layer in 5:
		var count: int = [21,19,16,12,8][layer]
		var lift: float = [.05,.30,.58,.88,1.18][layer]
		var r: float = radius*[1.,.90,.75,.56,.38][layer]
		for k in count:
			var a := (k+.5*layer)*TAU/count+.12*sin(k*5.1)
			var along := axis*cos(a)+tangent*sin(a)
			var across := tangent*cos(a)-axis*sin(a)
			var l: float = r*(.92+.15*sin(k*3.7+layer))
			var shade := tint.darkened(.20-.045*layer+.05*sin(k*2.3))
			var p := at
			var w := .0
			for j in range(1,6):
				var t := j/5.
				var bend := lift+t*(.75+.12*layer)-.35
				var q: Vector3 = p+(along*cos(bend)+face*sin(bend))*l*.2
				var v := radius*.088*sin(PI*(.12+.80*t))
				var lip := face*v*.55
				mesh.quad(petals,p-across*w+lip*(w/maxf(v,.0001)),p+across*w+lip*(w/maxf(v,.0001)),q+across*v+lip,q-across*v+lip,face,shade.lerp(tint,t))
				p = q
				w = v


# Dry grasses, seed heads, small faded roses in a narrow dark vase.
func _dried_flowers(at: Transform3D) -> void:
	mesh.xf = at
	var glaze := Mats.solid(Color("20292a"),.24,.16,{"clearcoat":.5})
	_lathe(glaze,[Vector2(.030,0),Vector2(.034,.004),Vector2(.047,.036),Vector2(.050,.062),Vector2(.038,.096),Vector2(.021,.118),Vector2(.020,.132),Vector2(.028,.144)],Color.WHITE,28)
	for i in 46:
		var a := TAU*i*.618
		var spread := .035+.125*sqrt(rng.randf())
		var h := rng.randf_range(.245,.385)-spread*.38
		var tip := Vector3(cos(a)*spread,h,sin(a)*spread)
		var root := Vector3(tip.x*.12,.128,tip.z*.12)
		var mid := root.lerp(tip,.5)+UP*.022
		var straw := Color("8b7449").darkened(.28*rng.randf())
		mesh.beam(stalk,root,mid,.0020,.0020,straw)
		mesh.beam(stalk,mid,tip,.0016,.0016,straw)
		var dir := (tip-mid).normalized()
		match i%5:
			0: # wheat ear
				for j in 9:
					var s := 1. if j%2 else -1.
					_ovoid(stalk,tip+dir*.0062*j+dir.cross(UP).normalized()*s*.0032,Vector3(.0028,.0056,.0026),Basis(Quaternion(UP,dir))*Basis(Z,-s*.35),Color("b0935c"))
			1,2: # small cream seed sprays
				for j in 7:
					var o := Vector3(rng.randf_range(-.016,.016),rng.randf_range(-.022,.016),rng.randf_range(-.016,.016))
					mesh.beam(stalk,tip-dir*.022,tip+o,.0008,.0008,straw)
					_ovoid(stalk,tip+o,Vector3.ONE*rng.randf_range(.0024,.0042),Basis.IDENTITY,Color("cfc1a0").darkened(.15*rng.randf()))
			3: # faded rose
				_mum(tip,(dir+UP*.4).normalized(),.0215,[Color("8f4a45"),Color("a8735a"),Color("b99a62")][i%3])
			4:
				_lobed(mid,Vector3(cos(a),.1,sin(a))*.062,.016)


func _doll(at: Transform3D) -> void:
	mesh.xf = at
	var white := Color("e6e1d6")
	var skin := Color("ecd6c6")
	# Layered skirt, sleeves and a bonnet with a gathered brim.
	for tier: Array in [[.074,.0,.060,.092],[.063,.052,.048,.138],[.052,.098,.034,.176]]:
		const N := 44
		for i in N:
			var p := []
			for q: Vector2i in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,1)]:
				var a := TAU*q.x/N
				var r: float = tier[2*q.y]*(1.+(.075 if q.y==0 else .03)*sin(a*11.))
				p.append(Vector3(cos(a)*r,tier[1+2*q.y],sin(a)*r*.86))
			var a := TAU*(i+.5)/N
			mesh.quad(linen,p[0],p[1],p[2],p[3],Vector3(cos(a),.35,sin(a)),white.darkened(.05-.06*sin(a*11.)))
	_ovoid(linen,UP*.178,Vector3(.033,.036,.026),Basis.IDENTITY,white)
	for s: float in [-1.,1.]:
		_ovoid(linen,Vector3(s*.041,.180,.004),Vector3(.017,.027,.017),Basis(Z,s*.6),white)
		_ovoid(china,Vector3(s*.055,.147,.016),Vector3(.0075,.024,.0075),Basis(Z,s*.25),skin)
	_ovoid(china,Vector3(0,.232,.002),Vector3(.031,.034,.030),Basis.IDENTITY,skin)
	for i in 14:
		var a := PI*(i/13.*1.25-.125)
		_ovoid(china,Vector3(cos(a)*.0265,.236+sin(a)*.0255,.011),Vector3(.0068,.0068,.0085),Basis.IDENTITY,Color("8a6238"))
	_ovoid(linen,Vector3(0,.242,-.012),Vector3(.040,.041,.035),Basis.IDENTITY,white)
	const M := 34
	for i in M:
		var p := []
		for q: Vector2 in [Vector2(i,0),Vector2(i+1,0),Vector2(i+1,1),Vector2(i,1)]:
			var a := PI*(-.22+1.44*q.x/M)
			var r := .037 if q.y<.5 else .054+.0035*sin(a*17.)
			p.append(Vector3(cos(a)*r,.238+sin(a)*r,.007 if q.y<.5 else .024+.004*sin(a*17.+1.)))
		mesh.quad(linen,p[0],p[1],p[2],p[3],Z,white.darkened(.06*(i%2)))
	for s: float in [-1.,1.]:
		_ovoid(ebony,Vector3(s*.0105,.236,.0312),Vector3(.0026,.0032,.0014))
		_ovoid(china,Vector3(s*.017,.225,.0265),Vector3(.0055,.0045,.002),Basis.IDENTITY,Color("dfa99a"))
		_ovoid(linen,Vector3(s*.012,.196,.026),Vector3(.0115,.006,.004),Basis(Z,s*.3),Color("9fb3c6"))
	_ovoid(china,Vector3(0,.219,.0315),Vector3(.0046,.0020,.0014),Basis.IDENTITY,Color("b4615a"))


func _elephant(at: Transform3D) -> void:
	mesh.xf = at
	var grey := Color("a7a9a6")
	_ovoid(china,Vector3(0,.052,0),Vector3(.028,.029,.041),Basis.IDENTITY,grey)
	_ovoid(china,Vector3(0,.069,.041),Vector3(.022,.024,.021),Basis.IDENTITY,grey)
	for s: float in [-1.,1.]:
		for z: float in [-.022,.022]: mesh.cylinder(china,Vector3(s*.015,0,z),.0105,.040,14,Basis.IDENTITY,grey.darkened(.04))
		_ovoid(china,Vector3(s*.026,.070,.032),Vector3(.005,.022,.018),Basis(UP,s*.5),grey.darkened(.08))
		_ovoid(ebony,Vector3(s*.0165,.076,.055),Vector3.ONE*.0022)
		_ovoid(china,Vector3(s*.009,.057,.062),Vector3(.0025,.0025,.010),Basis(X,-.3),Color("ece6d6"))
	for i in 13:
		var t := i/12.
		_ovoid(china,Vector3(0,.066-.034*sin(t*2.2)+.040*t*t,.058+.034*t),Vector3.ONE*(.0098-.0052*t),Basis.IDENTITY,grey)
	mesh.bbox(china,Vector3(0,.081,-.003),Vector3(.040,.004,.040),Basis.IDENTITY,Color("8c3f3a"),.0015)
