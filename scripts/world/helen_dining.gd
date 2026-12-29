extends RefCounted
## Formal dining room viewed from the piano. The court image shows the
## silhouettes and relative values. Finishes, objects in frames and the
## exact measurements of this suite are interpretations.
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const FLOOR := .50
const TABLE := Vector3(5.44,FLOOR,9.69)
const SPAN := 1.68
const H := .761
const BUFFET := Vector3(5.38,FLOOR,8.176)
const CAP := .884

var b := MeshBuilder.new()
var walnut := Mats.aged("romantic_veneer",1.12,Color("3a2822"),{"contrast":2.2,"normal":.35,"rough":.50,"stains":.18,"gloss":.30})
var trim := Mats.aged("romantic_veneer",.96,Color("2d201c"),{"contrast":2.2,"normal":.25,"rough":.46,"stains":.18,"gloss":.30})
var iron := Mats.solid(Color("302524"),.32,.25)
var brass := Mats.solid(Color("b99665"),.31,.77)
var hide := StandardMaterial3D.new()
var piping := Mats.solid(Color("302422"),.38)
var ivory := Mats.solid(Color("eee7d5"),.24,.04,{"clearcoat":.27})
var linen := Mats.pbr("cotton_jersey",.28,Color("e7d8bd"),{"normal":.83})
var hem := Mats.pbr("cotton_jersey",.28,Color("b5a182"),{"normal":.83})
var sprig := Mats.solid(Color("3e502d"),.49,0.,{"double":true})
var bronze := Mats.solid(Color("886548"),.35,.64)
var cobalt_print := Mats.solid(Color("5d7486"),.6)
var prints := {}


func build(root: Node3D) -> void:
	var leather := "res://assets/models/Ottoman_01/textures/Ottoman_01_"
	hide.albedo_color = Color("2a201d")
	hide.normal_enabled = true
	hide.normal_texture = Mats.tex(leather+"nor_gl_1k.jpg")
	hide.normal_scale = .59
	hide.roughness_texture = Mats.tex(leather+"arm_1k.jpg")
	hide.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	hide.roughness = .86
	hide.clearcoat_enabled = true
	hide.clearcoat = .03
	hide.clearcoat_roughness = .34
	hide.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_table()
	for row: float in [-1.,1.]:
		for i in 3:
			var j := i + (3 if row > 0. else 0)
			var yaw := (PI if row < 0. else 0.) + float([.031,-.018,-.036,-.052,.015,.044][j])
			var dist := float([.556,.524,.54,.531,.518,.596][j])
			# The front corners of the rotated seats must pass inside both table legs.
			b.xf = Transform3D(Basis(UP,yaw),TABLE+Vector3((i-1)*.499,0,row*dist))
			_chair()
			if j == 4: _jacket()
	_sideboard()
	b.commit(root,"FormalDining",true)
	_chandelier(root)


# A ring with variable diameter connects each pair of sections.
func _turn(m: Material, p: Vector3, profile: Array, n := 20) -> void:
	for i in range(1,profile.size()):
		var a: Vector2 = profile[i-1]
		var d: Vector2 = profile[i]
		b.cylinder(m,p+UP*a.x,a.y,d.x-a.x,n,Basis.IDENTITY,Color.WHITE,false,true,d.y)


func _wire(m: Material, p: Vector3, q: Vector3, r: float, segments := 7) -> void:
	var v := q-p
	var axis := v.normalized()
	var side := axis.cross(Z if absf(axis.z)<.95 else X).normalized()
	b.cylinder(m,p,r,v.length(),segments,Basis(side,axis,side.cross(axis)),Color.WHITE,false)


func _table() -> void:
	b.xf = Transform3D(Basis.IDENTITY,TABLE)
	b.collide = true
	b.bbox(walnut,UP*(H-.023),Vector3(SPAN,.046,.89),Basis.IDENTITY,Color.WHITE,.008)
	for s: float in [-1.,1.]:
		b.box(trim,Vector3(s*(SPAN*.5-.064),.668,0),Vector3(.032,.097,.76))
		b.box(trim,Vector3(0,.668,s*.378),Vector3(SPAN-.13,.097,.028))
		for t: float in [-1.,1.]:
			var p := Vector3(s*(SPAN*.5-.066),.359,t*.376)
			b.bbox(walnut,p,Vector3(.073,.712,.073),Basis.IDENTITY,Color.WHITE,.005)
			b.collide = false
			b.bbox(trim,p+UP*.252,Vector3(.078,.015,.078),Basis.IDENTITY,Color.WHITE,.003)
			b.box(brass,p-UP*.357,Vector3(.074,.004,.074))
			b.collide = true
	b.collide = false
	b.bbox(trim,UP*(H-.038),Vector3(SPAN+.003,.013,.893),Basis.IDENTITY,Color.WHITE,.004)
	_setting()


## Polished top with woven mats, pillar candles, a mail tray and the small
## things that collect on a family table. Items follow the blurred shapes in
## the photograph. Labels and contents are made up.
func _setting() -> void:
	var top := H+.0005
	var home := Transform3D(Basis.IDENTITY,TABLE+UP*top)
	var reed := Mats.pbr("cotton_jersey",.16,Color("cdb991"),{"normal":1.3,"rough":1.1})
	for k in 5:
		var spot: Array = [[-.57,.262,.03],[.02,.268,-.05],[.60,.258,.06],[-.55,-.262,-.04],[.56,-.266,.03]][k]
		b.xf = home*Transform3D(Basis(UP,spot[2]),Vector3(spot[0],0,spot[1]))
		for i in 26:
			var z := (i-12.5)*.0113
			var w := .405+.004*sin(i*7.3+k)
			b.bbox(reed if (i+k)%6 else hem,Vector3(.0012*sin(i*3.1),.0021,z),Vector3(w,.0032,.0101),Basis(UP,.0025*sin(i*5.)),Color.WHITE,.0012)
		for x: float in [-.14,0.,.14]:
			b.box(hem,Vector3(x,.0040,0),Vector3(.0022,.0008,.292))
	# Candles on a shallow dish with dried leaves.
	b.xf = home*Transform3D(Basis(UP,.2),Vector3(-.30,0,-.015))
	_turn(iron,Vector3.ZERO,[Vector2(0,.075),Vector2(.004,.082),Vector2(.010,.125),Vector2(.016,.138),Vector2(.018,.134),Vector2(.009,.104),Vector2(.007,.0)],30)
	var wax := Mats.solid(Color("efe5d0"),.46)
	for k in 3:
		var p := Vector3([-.046,.040,.012][k],.009,[.012,-.026,.052][k])
		var h: float = [.118,.082,.061][k]
		var r: float = [.027,.027,.024][k]
		_turn(wax,p,[Vector2(0,r),Vector2(h-.004,r),Vector2(h,r*.93),Vector2(h-.001,r*.82),Vector2(h-.007,r*.70),Vector2(h-.008,0.)],24)
		b.cylinder(iron,p+UP*(h-.008),.0011,.013,6)
	for k in 16:
		var a := k*2.4
		var leaf := Vector3(cos(a)*(.07+.028*sin(k*3.)),.012,sin(a)*(.07+.028*sin(k*3.)))
		var turn := Basis(UP,a*1.7)*Basis(X,.35*sin(k*2.))
		b.quad(sprig if k%3 else hem,leaf+turn*Vector3(-.019,0,0),leaf+turn*Vector3(0,.004,.008),leaf+turn*Vector3(.021,.001,0),leaf+turn*Vector3(0,.004,-.008),UP)
	# Pump bottle and a tissue box on a tray.
	b.xf = home*Transform3D(Basis(UP,-.35),Vector3(-.58,0,-.05))
	_turn(ivory,Vector3.ZERO,[Vector2(0,.029),Vector2(.004,.032),Vector2(.118,.032),Vector2(.130,.027),Vector2(.136,.013),Vector2(.152,.013),Vector2(.153,.0055),Vector2(.176,.0055),Vector2(.177,.012),Vector2(.187,.012),Vector2(.188,.0)],22)
	b.bbox(ivory,Vector3(.018,.183,0),Vector3(.036,.007,.009),Basis(Z,-.12),Color.WHITE,.002)
	b.bbox(Mats.solid(Color("7e9a93"),.6),Vector3(0,.066,.0318),Vector3(.034,.058,.0012))
	b.xf = Transform3D(Basis(UP,.091),TABLE+Vector3(.30,top,-.03))
	b.bbox(ivory,Vector3(-.084,.057,.003),Vector3(.23,.108,.122),Basis.IDENTITY,Color.WHITE,.004)
	b.bbox(cobalt_print,Vector3(-.084,.050,.003),Vector3(.2312,.052,.1232),Basis.IDENTITY,Color.WHITE,.004)
	b.bbox(iron,Vector3(-.084,.1115,.003),Vector3(.14,.002,.025))
	var tissue := Mats.solid(Color("eeeae4"),.95,0.,{"double":true})
	b.xf = b.xf*Transform3D(Basis.IDENTITY,Vector3(0,-.018,0))
	for k in 12:
		b.quad(tissue,_fold(k,0),_fold(k+1,0),_fold(k+1,1),_fold(k,1),Z)
	# Opened mail, a phone book and two mugs with ring marks beside them.
	b.xf = home*Transform3D(Basis(UP,.16),Vector3(.66,0,.0))
	var paper := Mats.solid(Color("e3dccb"),.9)
	for k in 7:
		var turn := Basis(UP,.55*sin(k*2.6))
		b.bbox(paper if k%3 else ivory,Vector3(.02*sin(k*4.),.0014+k*.0023,.014*cos(k*3.)),Vector3(.222-.02*(k%2),.0019,.108),turn,Color.WHITE,.0006)
	for k in 5:
		b.box(iron,Vector3(-.03+.002*k,.0170,-.022+k*.009),Vector3(.09-.013*(k%3),.0002,.0011),Basis(UP,.55*sin(6*2.6)))
	for i in 2:
		var p := Vector3(-.90+.10*i,0,.10-.16*i)
		_turn(ivory,p,[Vector2(0,.026),Vector2(.003,.031),Vector2(.086,.037),Vector2(.089,.036),Vector2(.087,.033),Vector2(.012,.028),Vector2(.011,0.)],22)
		b.cylinder(iron,p+UP*.060,.0315,.0006,22)
		for k in 9:
			var a0 := -1.25+k*.278
			_wire(ivory,p+Vector3(-.034-.024*cos(a0),.045+.027*sin(a0),0),p+Vector3(-.034-.024*cos(a0+.278),.045+.027*sin(a0+.278),0),.0044,8)
	b.xf = Transform3D.IDENTITY


func _fold(k: int, height: float) -> Vector3:
	return Vector3(-.134+k*.008+height*.017*sin(.42*k),.128+height*(.065+.012*sin(k*.64)),
		.004+sin(k*1.55)*(.009+.007*height)+.012*height)


# The reference shows a bowed crest, flared shoulders and a rectangular
# perimeter welt on the outside back, visible from the foyer.
func _back(u: float,v: float, side: float) -> Vector3:
	var flare := .196+.024*v+.033*pow(v,5.)
	var groove := .0035*exp(-pow((absf(u)-.80)*51.,2.))+.003*exp(-pow((v-.845)*63.,2.))
	var loft := .022+.012*(1.-u*u)*sin(PI*v)-groove
	return Vector3(u*flare,.394+.607*v+.021*u*u*v,.193+.082*v*v-.044*u*u+side*loft)


func _back_normal(u: float,v: float, side: float) -> Vector3:
	var across := _back(u+.012,v,side)-_back(u-.012,v,side)
	var rise := _back(u,v+.009,side)-_back(u,v-.009,side)
	return across.cross(rise).normalized()*side


func _chair() -> void:
	b.collide = true
	b.bbox(walnut,UP*.385,Vector3(.435,.052,.409),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(hide,Vector3(0,.439,-.014),Vector3(.448,.077,.449),Basis.IDENTITY,Color.WHITE,.032)
	b.collide = false
	b.bbox(piping,Vector3(0,.439,-.014),Vector3(.449,.004,.450))
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var foot := Vector3(.194*s,.007,.207*t)
			var knee := Vector3(.181*s,.395,.181*t)
			b.bevel = .003
			b.beam(walnut,foot,knee,.039,.042)
			b.bevel = 0.
			b.cylinder(iron,foot-UP*.007,.019,.01,10)
	# Rear collision is intentionally simple. The leather itself curves
	# across the shoulders, away from the occupant at the top.
	b.collide = true
	b.box(iron,Vector3(0,.698,.216),Vector3(.274,.570,.007),Basis(X,.132))
	b.collide = false
	var us := [-1.,-.966,-.87,-.833,-.80,-.77,-.65,-.45,-.22,0.,.22,.45,.65,.77,.80,.833,.87,.966,1.]
	var vs := [0.,.08,.19,.33,.48,.64,.76,.817,.845,.871,.94,.988,1.]
	for side: float in [-1.,1.]:
		for i in us.size()-1:
			var a: float = us[i]
			var d: float = us[i+1]
			for j in vs.size()-1:
				var c: float = vs[j]
				var e: float = vs[j+1]
				var uv := PackedVector2Array([Vector2(a,c),Vector2(d,c),Vector2(d,e),Vector2(a,e)])
				for n in 4: uv[n]=Vector2(.573,.469)+uv[n]*Vector2(.12,.26)
				b.quad(hide,_back(a,c,side),_back(d,c,side),_back(d,e,side),_back(a,e,side),Z*side,Color.WHITE,uv,
					PackedVector2Array(),[_back_normal(a,c,side),_back_normal(d,c,side),_back_normal(d,e,side),_back_normal(a,e,side)])
			var v := .5+.5*side
			b.quad(hide,_back(a,v,-1.),_back(d,v,-1.),_back(d,v,1.),_back(a,v,1.),UP*side)
			_wire(piping,_back(a,v,1.),_back(d,v,1.),.0028)
		for j in vs.size()-1:
			var c: float = vs[j]
			var e: float = vs[j+1]
			b.quad(hide,_back(side,c,-1.),_back(side,c,1.),_back(side,e,1.),_back(side,e,-1.),X*side)
			_wire(piping,_back(side,c,1.),_back(side,e,1.),.0026)


func _sideboard() -> void:
	b.xf = Transform3D(Basis.IDENTITY,BUFFET)
	b.collide = true
	b.bbox(walnut,UP*.461,Vector3(1.792,.772,.281),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(walnut,UP*(CAP-.019),Vector3(1.843,.038,.332),Basis.IDENTITY,Color.WHITE,.006)
	b.collide = false
	b.bbox(trim,UP*.852,Vector3(1.814,.019,.313),Basis.IDENTITY,Color.WHITE,.004)
	b.box(trim,UP*.039,Vector3(1.738,.079,.248))
	for i in 4:
		var x := (i-1.5)*.4385
		b.bbox(trim,Vector3(x,.733,.151),Vector3(.4285,.178,.023),Basis.IDENTITY,Color.WHITE,.004)
		b.bbox(walnut,Vector3(x,.358,.151),Vector3(.4285,.551,.023),Basis.IDENTITY,Color.WHITE,.004)
		b.bbox(trim,Vector3(x,.358,.164),Vector3(.3475,.458,.011),Basis.IDENTITY,Color.WHITE,.005)
		b.bbox(walnut,Vector3(x,.358,.17),Vector3(.3325,.439,.006))
		for y: float in [.541,.733]:
			var p := Vector3(x,y,.162)
			if y<.6: p.x += .178 if i%2==0 else -.178
			b.cylinder(brass,p,.009,.025,14,Basis(X,PI*.5))
			b.cylinder(brass,p+Z*.022,.016,.011,16,Basis(X,PI*.5))
	# The original pictures cannot be identified. Substitute existing Met
	# reproductions, including the small prints in the different frames.
	_ink_study(Vector3(5.47,2.245,8.0))
	for spec in [[-.831,.19,.155,.204,11306,.19],[-.584,.26,.207,.136,11311,.09],
			[-.347,.207,.152,.153,11322,-.12],[.148,.194,.151,.178,441104,.037],
			[.367,.23,.199,.147,435883,-.18]]:
		var p := BUFFET+Vector3(spec[0],CAP,spec[1]-.145)
		_frame(p,Vector2(spec[2],spec[3]),spec[4],spec[5],false)
	b.xf = Transform3D(Basis.IDENTITY,BUFFET+UP*CAP)
	_vase(Vector3(-.589,0,-.047))
	# Small mantel clock with moulded case, an ivory dial and twelve indices.
	var clock := Vector3(-.078,0,-.024)
	b.bbox(trim,clock+UP*.017,Vector3(.224,.034,.103),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(walnut,clock+UP*.071,Vector3(.165,.117,.084),Basis.IDENTITY,Color.WHITE,.014)
	var pivot := clock+UP*.127
	var face := Basis(X,PI*.5)
	b.cylinder(walnut,pivot-Z*.042,.084,.084,32,face)
	b.cylinder(brass,pivot+Z*.042,.073,.009,32,face)
	b.cylinder(ivory,pivot+Z*.051,.064,.002,32,face)
	for i in 12:
		var tick := Basis(Z,i*PI/6.)
		b.box(iron,pivot+tick*UP*.054+Z*.054,Vector3(.002,.009,.002),tick)
	b.beam(iron,pivot+Z*.056,pivot+Vector3(.0438,.0046,.056),.002,.003)
	b.beam(iron,pivot+Z*.058,pivot+Vector3(-.0240,.0181,.058),.003,.004)
	# Dark bust on two books, a pillar candle, a small arch and two elephants.
	# Subjects follow the outlines in the photograph.
	var base := Vector3(.745,0,-.02)
	for k in 2:
		b.bbox([cobalt_print,hem][k],base+UP*(.014+k*.029),Vector3(.176-.014*k,.024,.128),Basis(UP,.07-.17*k),Color.WHITE,.002)
		b.box(ivory,base+UP*(.014+k*.029),Vector3(.171-.014*k,.019,.1295),Basis(UP,.07-.17*k))
	_bust(base+UP*.056)
	var arch := Vector3(.03+.13,0,-.075)
	for k in 13:
		var a0 := PI*k/13.
		var a1 := PI*(k+1)/13.
		b.beam(bronze,arch+Vector3(cos(a0)*.043,.082+sin(a0)*.043,0),arch+Vector3(cos(a1)*.043,.082+sin(a1)*.043,0),.026,.013)
	for s: float in [-1.,1.]: b.bbox(bronze,arch+Vector3(s*.043,.047,0),Vector3(.013,.076,.026),Basis.IDENTITY,Color.WHITE,.002)
	b.bbox(iron,arch+UP*.005,Vector3(.122,.010,.045),Basis.IDENTITY,Color.WHITE,.002)
	_turn(ivory,Vector3(.553,0,-.062),[Vector2(0,.024),Vector2(.074,.024),Vector2(.077,.021),Vector2(.072,.015),Vector2(.071,0)],20)
	b.cylinder(iron,Vector3(.553,.071,-.062),.001,.011,5)
	_elephant(Vector3(.612,0,.098),.9,.22)
	_elephant(Vector3(.482,0,.118),.62,-.28)


func _ball(m: Material, p: Vector3, r: Vector3, turn := Basis.IDENTITY, segments := 14) -> void:
	var rows := segments/2
	for i in rows:
		for j in segments:
			var pts := []
			var nn := []
			for q: Vector2i in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i+1,j)]:
				var a := PI*q.x/rows
				var c := TAU*q.y/segments
				var d := Vector3(sin(a)*cos(c),cos(a),sin(a)*sin(c))
				pts.append(p+turn*(d*r))
				nn.append((turn*(d/r)).normalized())
			b.quad(m,pts[0],pts[1],pts[2],pts[3],nn[0]+nn[2],Color.WHITE,PackedVector2Array(),PackedVector2Array(),nn)


func _bust(p: Vector3) -> void:
	var stone := Mats.solid(Color("241f1d"),.40,.25)
	_turn(stone,p,[Vector2(0,.045),Vector2(.010,.045),Vector2(.014,.030),Vector2(.034,.024),Vector2(.045,.031)])
	_ball(stone,p+UP*.079,Vector3(.077,.043,.044))
	_ball(stone,p+Vector3(0,.060,.004),Vector3(.050,.030,.040))
	_turn(stone,p+UP*.100,[Vector2(0,.030),Vector2(.018,.022),Vector2(.046,.021)])
	var turn := Basis(UP,-.35)*Basis(X,.06)
	var head := p+Vector3(0,.178,.006)
	_ball(stone,head,Vector3(.035,.047,.042),turn)
	_ball(stone,head+turn*Vector3(0,-.026,.013),Vector3(.024,.024,.027),turn)
	b.beam(stone,head+turn*Vector3(0,.010,.040),head+turn*Vector3(0,-.012,.050),.008,.009)
	b.beam(stone,head+turn*Vector3(-.022,.014,.035),head+turn*Vector3(.022,.014,.035),.007,.007)
	for s: float in [-1.,1.]: _ball(stone,head+turn*Vector3(s*.036,-.001,-.002),Vector3(.005,.013,.009),turn,8)
	for k in 26:
		var a := k*2.4
		var y := .014+.034*sqrt(k/26.)
		var d := turn*Vector3(cos(a)*.034*sqrt(1.-pow(y/.05,2.)),y,-.004+sin(a)*.040*sqrt(1.-pow(y/.05,2.)))
		_ball(stone,head+d,Vector3.ONE*.0085,turn,6)


func _elephant(p: Vector3, scale: float, yaw: float) -> void:
	var home := b.xf
	b.xf = home*Transform3D(Basis(UP,yaw).scaled(Vector3.ONE*scale),p)
	var wood := Mats.solid(Color("2b211d"),.36)
	_ball(wood,Vector3(0,.066,0),Vector3(.056,.035,.034))
	_ball(wood,Vector3(.056,.083,0),Vector3(.026,.027,.023))
	for x: float in [-.033,.032]:
		for z: float in [-.018,.018]: _turn(wood,Vector3(x,0,z),[Vector2(0,.0135),Vector2(.008,.0125),Vector2(.052,.0145)],10)
	var last := Vector3(.075,.080,0)
	for k in 9:
		var t := (k+1)/9.
		var next := Vector3(.075+.030*sin(t*2.3),.080-.062*t+.036*t*t*t,0)
		_wire(wood,last,next,.0095*(1.-.55*t),8)
		last = next
	for s: float in [-1.,1.]:
		_ball(wood,Vector3(.041,.083,s*.025),Vector3(.019,.024,.004),Basis(UP,s*.5),10)
		_wire(ivory,Vector3(.074,.071,s*.011),Vector3(.097,.064,s*.014),.0026,6)
	b.xf = home


## Dark jacket hung over one chair, following the back that the chair uses.
func _jacket() -> void:
	var cloth := Mats.pbr("cotton_jersey",.21,Color("4a505b"),{"double":true,"rough":1.1,"normal":.9})
	var skin := func(u: float,v: float,side: float) -> Vector3:
		var drop := .012*sin(u*9.+v*3.)+.006*sin(u*23.+2.)
		var p := _back(clampf(u,-1.,1.),lerpf(.42+drop,1.,v),side)
		p.z += side*(.010+.007*(1.-v)*(1.+sin(u*13.+side))+.004*sin(v*11.+u*5.))
		p.x += signf(u)*maxf(0.,absf(u)-1.)*.22+.006*(1.-v)*sin(v*9.+side)
		p.y += .010*v
		return p
	for side: float in [-1.,1.]:
		for i in 28:
			for j in 14:
				var pts := []
				var nn := []
				for q: Vector2 in [Vector2(i,j),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j+1)]:
					var u := lerpf(-1.09,1.09,q.x/28.)
					var v := q.y/14.
					pts.append(skin.call(u,v,side))
					var n: Vector3 = (skin.call(u+.02,v,side)-skin.call(u-.02,v,side)).cross(skin.call(u,v+.02,side)-skin.call(u,v-.02,side)).normalized()
					nn.append(n if n.z*side > 0. else -n)
				b.quad(cloth,pts[0],pts[1],pts[2],pts[3],Z*side,Color.WHITE,PackedVector2Array(),PackedVector2Array(),nn)
	for i in 28:
		var u := lerpf(-1.09,1.09,i/28.)
		var w := lerpf(-1.09,1.09,(i+1)/28.)
		b.quad(cloth,skin.call(u,1.,-1.),skin.call(w,1.,-1.),skin.call(w,1.,1.),skin.call(u,1.,1.),UP)
	# Empty sleeves hang beside the uprights.
	for s: float in [-1.,1.]:
		var path := []
		for k in 12:
			var t := k/11.
			path.append(Vector3(s*(.232+.034*sin(t*2.3)),.962-.50*t,.262-.050*t+.012*sin(t*8.+s)))
		for k in 11:
			for m in 12:
				var pts := []
				var nn := []
				for q: Vector2i in [Vector2i(k,m),Vector2i(k,m+1),Vector2i(k+1,m+1),Vector2i(k+1,m)]:
					var a := TAU*q.y/12.
					var r := .047-.012*q.x/11.+.004*sin(q.x*2.1+a*2.)
					var d := Vector3(cos(a)*.62,0,sin(a))
					pts.append(path[q.x]+d*r)
					nn.append((d+UP*.14*cos(q.x*2.1)).normalized())
				b.quad(cloth,pts[0],pts[1],pts[2],pts[3],nn[0]+nn[2],Color.WHITE,PackedVector2Array(),PackedVector2Array(),nn)


## Black frame of about 0.9 x 0.78 m with a broad mount. The flash hides the
## picture in the photograph, so this branch and bird are drawn here.
func _ink_study(p: Vector3) -> void:
	var home := b.xf
	b.xf = Transform3D(Basis(Z,-.006),p)
	var black := Mats.solid(Color("191514"),.30)
	var mount := Mats.solid(Color("e9e3d4"),.92)
	var sheet := Mats.solid(Color("ded4be"),.94)
	var ink := Mats.solid(Color("37312e"),.9)
	b.box(mount,Z*.010,Vector3(.86,.74,.012))
	b.box(sheet,Z*.0168,Vector3(.52,.40,.0012))
	for s: float in [-1.,1.]:
		b.bbox(black,Vector3(s*.443,0,.014),Vector3(.030,.784,.028),Basis.IDENTITY,Color.WHITE,.004)
		b.bbox(black,Vector3(0,s*.377,.014),Vector3(.858,.030,.028),Basis.IDENTITY,Color.WHITE,.004)
		b.box(brass,Vector3(s*.427,0,.0225),Vector3(.002,.722,.004))
		b.box(brass,Vector3(0,s*.361,.0225),Vector3(.854,.002,.004))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2010
	var tips := [[Vector2(-.24,-.10),.42,.0042,10]]
	while not tips.is_empty():
		var t: Array = tips.pop_back()
		var at: Vector2 = t[0]
		var dir: float = t[1]
		for k: int in t[3]:
			dir += rng.randf_range(-.32,.30)
			var to := at+Vector2(cos(dir),sin(dir))*.040
			if absf(to.x) > .245 or absf(to.y) > .185: break
			b.beam(ink,Vector3(at.x,at.y,.0177),Vector3(to.x,to.y,.0177),.0004,t[2]*(1.-.06*k))
			if t[3] > 3 and rng.randf() < .46: tips.append([to,dir+(.8 if rng.randf()<.6 else -.8),t[2]*.55,3])
			if t[3] <= 4:
				for m in 3:
					var a := dir+rng.randf_range(-1.3,1.3)
					var e := to+Vector2(cos(a),sin(a))*rng.randf_range(.014,.026)
					var w := Vector2(-sin(a),cos(a))*.0036
					var c := to.lerp(e,.5)
					b.quad(ink,Vector3(to.x,to.y,.0179),Vector3(c.x+w.x,c.y+w.y,.0179),Vector3(e.x,e.y,.0179),Vector3(c.x-w.x,c.y-w.y,.0179),Z)
			at = to
	b.quad(Mats.glass(Color(.86,.9,.9,.055),.07),Vector3(-.43,-.364,.0215),Vector3(.43,-.364,.0215),Vector3(.43,.364,.0215),Vector3(-.43,.364,.0215),Z)
	b.xf = home


func _frame(p: Vector3, size: Vector2, id: int, yaw: float, mounted: bool) -> void:
	var axis := Basis(UP,yaw)*Basis(X,0. if mounted else -.144)
	var w := .025 if mounted else .009
	var d := .023 if mounted else .009
	# Set the lower rear edge and the folded support on the same plane.
	var lift := axis.y.y*size.y*.5+axis.z.y*d
	if not mounted: p.y += lift
	b.xf = Transform3D(axis,p)
	b.bbox(trim,Vector3.ZERO,Vector3(size.x,size.y,d*2.),Basis.IDENTITY,Color.WHITE,.0035)
	b.box(ivory,Vector3(0,0,d),Vector3(size.x-2.*w,size.y-2.*w,.002))
	for s: float in [-1.,1.]:
		b.box(brass,Vector3((size.x*.5-w)*s,0,d+.001),Vector3(.002,size.y-2.*w,.002))
		b.box(brass,Vector3(0,(size.y*.5-w)*s,d+.001),Vector3(size.x-2.*w,.002,.002))
	if not mounted:
		var foot_y := (.001+.063*axis.z.y-lift)/axis.y.y
		b.beam(trim,Vector3(0,.022,-d),Vector3(0,foot_y,-.063),.026,.005)
	if not prints.has(id):
		var ink := StandardMaterial3D.new()
		ink.albedo_texture = Mats.tex("res://assets/salon/textures/art-%s.jpg" % id)
		ink.roughness = .55
		ink.clearcoat_enabled = true
		ink.clearcoat = .028
		ink.clearcoat_roughness = .47
		prints[id] = ink
	var x := size.x*.5-w*2.
	var y := size.y*.5-w*2.
	var z := d+.0016
	b.quad(prints[id],Vector3(-x,y,z),Vector3(x,y,z),Vector3(x,-y,z),Vector3(-x,-y,z),
		Z,Color.WHITE,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))


func _vase(p: Vector3) -> void:
	var line := []
	for i in 40:
		var t := i/39.
		line.append(Vector2(.239*t,.042+.024*sin(PI*pow(minf(1.,t*1.24),1.1))-.0165*smoothstep(.45,.9,t)+.006*smoothstep(.88,1.,t)))
	_turn(ivory,p,line,30)
	b.cylinder(brass,p+UP*.234,.032,.005,22,Basis.IDENTITY,Color.WHITE,false)
	# Calla lilies: one spathe wrapped around the spadix, with a turned lip.
	var petal := Mats.solid(Color("f3ead2"),.52,0.,{"double":true})
	var yolk := Mats.solid(Color("c9a03f"),.8)
	for i in 5:
		var stem := p+UP*.12
		var dir := Vector3(-.135+i*.068,.36+.115*sin(i*1.9+.45),.021+.050*cos(i*3.))
		var last := stem
		for k in 12:
			var t := (k+1)/12.
			var q := stem+Vector3(dir.x*pow(t,1.7),dir.y*t,dir.z*pow(t,1.5))
			_wire(sprig,last,q,.0043-.001*t,8)
			last = q
		var tip := stem+dir
		var axis := Basis(UP,i*1.3)*Basis(Z,-dir.x*2.6-.25)
		var spathe := func(u: float,v: float) -> Vector3:
			# u runs around the throat, v from the stem to the lip.
			var a := u*TAU
			var front := .5+.5*cos(a)
			var r := .004+.021*pow(v,1.5)+.020*pow(v,5.)*(1.+.9*front)
			var y := .078*v-.013*pow(v,6.)*(1.-front)+.024*front*pow(v,4.)
			return tip+axis*Vector3(cos(a)*r+.012*front*pow(v,6.),y-.012*pow(v,9.)*front,sin(a)*r*(1.-.25*front*v))
		for m in 24:
			for n in 9:
				var c := [spathe.call(m/24.,n/9.),spathe.call((m+1)/24.,n/9.),spathe.call((m+1)/24.,(n+1)/9.),spathe.call(m/24.,(n+1)/9.)]
				var out: Vector3 = axis*Vector3(cos((m+.5)/24.*TAU),-.3,sin((m+.5)/24.*TAU))
				var n0: Vector3 = axis*Vector3(cos(m/24.*TAU),-.3,sin(m/24.*TAU))
				var n1: Vector3 = axis*Vector3(cos((m+1)/24.*TAU),-.3,sin((m+1)/24.*TAU))
				b.quad(petal,c[0],c[1],c[2],c[3],out,Color.WHITE,PackedVector2Array(),PackedVector2Array(),[n0,n1,n1,n0])
		_wire(yolk,tip+axis*UP*.012,tip+axis*Vector3(.002,.060,0),.0038,8)
	for i in 6:
		# Broad folded leaves from the neck of the vase.
		var turn := Basis(UP,i*1.12+.4)
		var prev := []
		for k in 9:
			var t := k/8.
			var c := p+UP*.21+turn*Vector3(.15*t*(1.+.2*sin(i*2.)),.20*t-.12*t*t,0)
			var w := .027*sin(PI*pow(t,.7))
			var row := [c+turn*Vector3(0,w*.35,-w),c,c+turn*Vector3(0,w*.35,w)]
			if k>0:
				b.quad(sprig,prev[0],prev[1],row[1],row[0],UP)
				b.quad(sprig,prev[1],prev[2],row[2],row[1],UP)
			prev = row


func _chandelier(root: Node3D) -> void:
	var hub := Vector3(TABLE.x,2.235,TABLE.z)
	b.xf = Transform3D(Basis.IDENTITY,hub)
	b.collide = false
	_turn(bronze,Vector3.ZERO,[Vector2(-.057,.003),Vector2(-.034,.024),Vector2(-.03,.039),
		Vector2(-.022,.046),Vector2(.004,.055),Vector2(.028,.036),Vector2(.053,.014),
		Vector2(.147,.009),Vector2(.192,.031),Vector2(.204,.017),Vector2(.233,.019),Vector2(.241,.008)])
	b.cylinder(brass,UP*.239,.0054,.481,12)
	b.cylinder(brass,UP*.202,.042,.008,22)
	_turn(bronze,Vector3.ZERO,[Vector2(.688,.011),Vector2(.698,.024),Vector2(.72,.032),
		Vector2(.747,.068),Vector2(.752,.073),Vector2(.765,.073)],28)
	var milk := Mats.solid(Color("eadfc7"),.28,.07,{"emit":Color("ffddb3"),"energy":1.65,"double":true})
	var lamp := Mats.solid(Color("fff2d8"),.21,.0,{"emit":Color("ffe6c7"),"energy":3.3})
	var rim := Mats.glass(Color(.95,.86,.72,.69),.15)
	for i in 6:
		var radial := Basis(UP,TAU*i/6.+.146)*X
		# A sweeping cast arm and the curved brace above it.
		var cup := radial*.251+UP*.076
		for k in 11:
			var u := k/11.
			var v := (k+1.)/11.
			var s0 := (radial*.038).bezier_interpolate(radial*.176-UP*.02,radial*.265-UP*.03,cup,u)
			var s1 := (radial*.038).bezier_interpolate(radial*.176-UP*.02,radial*.265-UP*.03,cup,v)
			_wire(bronze,s0,s1,.0082,9)
			var a := (UP*.187).bezier_interpolate(radial*.12+UP*.232,radial*.063-UP*.045,radial*.196,u)
			var d := (UP*.187).bezier_interpolate(radial*.12+UP*.232,radial*.063-UP*.045,radial*.196,v)
			_wire(brass,a,d,.0036)
		_turn(bronze,cup,[Vector2(-.021,.009),Vector2(-.018,.021),Vector2(0,.021),Vector2(.014,.034)])
		_turn(milk,cup,[Vector2(.011,.027),Vector2(.023,.043),Vector2(.049,.053),Vector2(.09,.062),
			Vector2(.104,.07),Vector2(.111,.076)],24)
		b.cylinder(rim,cup+UP*.109,.077,.006,24,Basis.IDENTITY,Color.WHITE,false)
		b.cylinder(lamp,cup+UP*.015,.029,.074,14)
	# One soft source for the group. The shades do not self-shadow.
	b.commit(root,"DiningPendant",false)
	var glow := OmniLight3D.new()
	glow.name = "DiningPendantLight"
	glow.position = hub+UP*.107
	glow.light_color = Color("ffe0be")
	glow.light_energy = .98
	glow.light_specular = 0.
	glow.light_volumetric_fog_energy = .08
	glow.omni_range = 4.75
	glow.omni_attenuation = 1.26
	glow.light_size = .055
	glow.shadow_blur = 2.2
	glow.shadow_enabled = true
	glow.shadow_bias = .04
	glow.shadow_normal_bias = .53
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 9.
	glow.distance_fade_shadow = 9.
	glow.distance_fade_length = 3.6
	root.add_child(glow)
