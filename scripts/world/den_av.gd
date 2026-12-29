extends RefCounted
## Television, speakers, hi-fi rack and storage cabinet along the back wall.
## Outlines, proportions and the order of the pieces follow the two public
## evidence photographs. Makers, controls and stored media are generic.
const F := -2.2
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const FACE := Basis(Vector3(1,0,0),Vector3(0,0,1),Vector3(0,-1,0))   # cylinder axis +Z
const TV := Transform3D(Basis(Vector3(.6508,0,-.7593),Vector3(0,1,0),Vector3(.7593,0,.6508)),Vector3(1.742,F,-.955))
const LEFT := Transform3D(Basis(Vector3(.7833,0,-.6216),Vector3(0,1,0),Vector3(.6216,0,.7833)),Vector3(1.272,F,.092))
const RIGHT := Transform3D(Basis(Vector3(.9801,0,-.1987),Vector3(0,1,0),Vector3(.1987,0,.9801)),Vector3(2.566,F,-1.447))
const RACK := Vector3(3.142,F,-1.512)
const CASE := Vector3(3.792,F,-1.518)
const STAND := .515
const TV_TOP := STAND+.808
const BOX_TOP := .79
const RACK_TOP := 1.092
const CASE_TOP := .752

var b: MeshBuilder
var rng := RandomNumberGenerator.new()
var silver := Mats.solid(Color("a3a5a3"),.40,.45)
var bright := Mats.solid(Color("c3c4bf"),.31,.62)
var dull := Mats.solid(Color("6f7270"),.52,.36)
var shell := Mats.solid(Color("2b2c2c"),.62,.05)
var soot := Mats.solid(Color("121314"),.78)
var gloss := Mats.solid(Color("101113"),.13,.12,{"clearcoat":.7,"clearcoat_rough":.05})
var tube := Mats.solid(Color("14191a"),.075,.10,{"clearcoat":.85,"clearcoat_rough":.03,"plain":true})
var ash := Mats.pbr("romantic_veneer",.71,Color("242321"),{"rough":.92,"normal":.95})
var grille := Mats.pbr("cotton_jersey",.19,Color("35342f"),{"normal":.5,"rough":1.1})
var cone := Mats.solid(Color("38383a"),.71)
var pulp := Mats.solid(Color("a7a59b"),.76)
var surround := Mats.solid(Color("171718"),.55)
var chrome := Mats.solid(Color("cfd0cc"),.19,.88)
var amber := Mats.solid(Color("4f1910"),.28,.1)
var display := Mats.solid(Color("132321"),.12,.15,{"clearcoat":.5})
var laminate := Mats.aged("wood_table_001",.83,Color(1.22,1.52,1.72),{"contrast":.80,"stains":.30,"normal":.42,"rough":.93,"gloss":.30})
var edge := Mats.solid(Color("6b4a30"),.60)
var carcass := Mats.solid(Color("3a2a1f"),.83)
var paper := Mats.solid(Color("d9d5c8"),.86)
var print_grey := Mats.solid(Color("8c8a84"),.8)
var cord := Mats.solid(Color("1b1b1b"),.66)
var plug := Mats.solid(Color("cfcabb"),.55)
var brass := Mats.solid(Color("a88a51"),.36,.72)
var pane := Mats.glass(Color(.10,.12,.125,.13),.05)
var crystal := Mats.glass(Color(.80,.86,.88,.17),.05)
var dyed := Mats.solid(Color.WHITE,.74,0.,{"vcol":true})
var inks := [Color("7e2d28"),Color("2d4a66"),Color("b89a4a"),Color("d8d2c2"),Color("3d5a48"),Color("6b4b6e"),Color("c46a3a"),Color("22262c")]


func build(to: MeshBuilder) -> void:
	b = to
	rng.seed = 1108
	var prev := b.xf
	b.uv_rot = false
	_television()
	_speaker(LEFT)
	_speaker(RIGHT)
	_rack()
	_cabinet()
	_floor_stacks()
	_wiring()
	b.xf = prev


func _at(t: Transform3D) -> void:
	b.xf = t


func _disc(m: Material, p: Vector3, r: float, h: float, n := 24, top := -1.) -> void:
	b.cylinder(m,p,r,h,n,FACE,Color.WHITE,true,true,top)


# Chamfered frame around a driver. Outer half size, corner cut and inner radius.
func _octagon(m: Material, c: Vector3, half: Vector2, cut: float, hole: float, depth: float) -> void:
	var outline := PackedVector2Array([Vector2(half.x-cut,half.y),Vector2(half.x,half.y-cut),
		Vector2(half.x,cut-half.y),Vector2(half.x-cut,-half.y),Vector2(cut-half.x,-half.y),
		Vector2(-half.x,cut-half.y),Vector2(-half.x,half.y-cut),Vector2(cut-half.x,half.y)])
	const N := 48
	var ring := PackedVector2Array()
	for i in N:
		# Outline point along the same ray as the round opening.
		var d := Vector2.from_angle(PI*.5-TAU*i/N)
		var best := 9.
		for j in 8:
			var p := outline[j]
			var e := outline[(j+1)%8]-p
			var det := d.x*e.y-d.y*e.x
			if absf(det)<1e-6: continue
			var t := (p.x*e.y-p.y*e.x)/det
			var u := (p.x*d.y-p.y*d.x)/det
			if t>0. and u>=-.001 and u<=1.001: best = minf(best,t)
		ring.append(d*best)
	for i in N:
		var j := (i+1)%N
		var a := ring[i]
		var e := ring[j]
		var p := a.normalized()*hole
		var q := e.normalized()*hole
		var lip := .0042
		var fa := c+Vector3(a.x,a.y,0)
		var fe := c+Vector3(e.x,e.y,0)
		var ia := c+Vector3(a.x-a.normalized().x*lip,a.y-a.normalized().y*lip,depth)
		var ie := c+Vector3(e.x-e.normalized().x*lip,e.y-e.normalized().y*lip,depth)
		var pa := c+Vector3(p.x*1.05,p.y*1.05,depth)
		var pe := c+Vector3(q.x*1.05,q.y*1.05,depth)
		b.quad(m,fa,fe,ie,ia,Vector3(a.x+e.x,a.y+e.y,.06))
		b.quad(m,ia,ie,pe,pa,Z)
		b.quad(m,pa,pe,c+Vector3(q.x,q.y,.001),c+Vector3(p.x,p.y,.001),Z*.6-Vector3(a.x,a.y,0))


func _screw(p: Vector3, r := .0032, m: Material = null) -> void:
	_disc(m if m else dull,p,r,.0016,10)
	b.box(soot,p+Z*.0018,Vector3(r*1.5,.0007,.0005),Basis(Z,rng.randf()*PI))


func _television() -> void:
	_at(TV)
	# Matching stand: two silver uprights at each end, smoked door, open plinth.
	b.collide = true
	b.bbox(shell,Vector3(0,.262,-.012),Vector3(.985,.452,.505),Basis.IDENTITY,Color.WHITE,.006)
	b.collide = false
	b.bbox(soot,Vector3(0,.022,-.01),Vector3(.93,.044,.46))
	b.bbox(silver,Vector3(0,.498,0),Vector3(1.012,.034,.556),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(silver,Vector3(0,.051,.004),Vector3(1.0,.018,.52),Basis.IDENTITY,Color.WHITE,.004)
	for s: float in [-1.,1.]:
		for d: float in [.482,.428]:
			b.bbox(silver,Vector3(s*d,.271,.249),Vector3(.016,.43,.020),Basis.IDENTITY,Color.WHITE,.005)
		b.box(shell,Vector3(s*.455,.271,.244),Vector3(.040,.43,.008))
		b.bbox(silver,Vector3(s*.494,.271,-.01),Vector3(.012,.42,.49),Basis.IDENTITY,Color.WHITE,.004)
	b.box(soot,Vector3(0,.271,.243),Vector3(.838,.42,.004))
	for y: float in [.27,.066]:
		b.bbox(dull,Vector3(0,y,.246),Vector3(.83,.009,.010))
	# A recorder and cassettes are just visible through the smoked glass.
	b.bbox(dull,Vector3(-.15,.318,.247),Vector3(.41,.082,.008),Basis.IDENTITY,Color.WHITE,.003)
	b.box(display,Vector3(-.08,.325,.252),Vector3(.10,.024,.003))
	b.box(soot,Vector3(-.24,.326,.252),Vector3(.13,.030,.002))
	for i in 15:
		var h := .152+.022*rng.randf()
		b.box(dyed,Vector3(-.37+i*.0265,.076+h*.5,.248),Vector3(.0235,h,.008),Basis.IDENTITY,inks[i%8].darkened(.35))
		b.box(paper,Vector3(-.37+i*.0265,.076+h*.55,.2525),Vector3(.014,h*.5,.001))
	b.bbox(gloss,Vector3(.021,.272,.262),Vector3(.822,.416,.006),Basis.IDENTITY,Color.WHITE,.002)
	b.bbox(bright,Vector3(-.005,.468,.267),Vector3(.09,.007,.008),Basis.IDENTITY,Color.WHITE,.002)
	# Set: thick front frame, inset picture tube, tapering ribbed back.
	var y0 := STAND+.012
	var w := .972
	var h := .796
	var z0 := .272
	b.collide = true
	b.box(shell,Vector3(0,y0+h*.5,.082),Vector3(w-.03,h-.03,.21))
	b.collide = false
	b.bbox(silver,Vector3(0,y0+h*.5,.176),Vector3(w,h,.118),Basis.IDENTITY,Color.WHITE,.019)
	var hole := Rect2(-.408,y0+.133,.816,.612)
	var outer := Rect2(-w*.5+.017,y0+.017,w-.034,h-.034)
	var bars := [[outer.position.x,hole.position.x,outer.position.y,outer.end.y],
		[hole.end.x,outer.end.x,outer.position.y,outer.end.y],
		[hole.position.x,hole.end.x,outer.position.y,hole.position.y],
		[hole.position.x,hole.end.x,hole.end.y,outer.end.y]]
	for q: Array in bars:
		b.bbox(silver,Vector3((q[0]+q[1])*.5,(q[2]+q[3])*.5,z0-.022),Vector3(q[1]-q[0]+.0006,q[3]-q[2]+.0006,.044),Basis.IDENTITY,Color.WHITE,.0015)
	# Sloping black mask, then a slightly domed tube face.
	var corners := [Vector2(hole.position.x,hole.position.y),Vector2(hole.end.x,hole.position.y),hole.end,Vector2(hole.position.x,hole.end.y)]
	var mid := hole.get_center()
	for i in 4:
		var a: Vector2 = corners[i]
		var c: Vector2 = corners[(i+1)%4]
		var ai := mid+(a-mid)*Vector2(.955,.940)
		var ci := mid+(c-mid)*Vector2(.955,.940)
		var out := mid-(a+c)*.5
		b.quad(soot,Vector3(a.x,a.y,z0),Vector3(c.x,c.y,z0),Vector3(ci.x,ci.y,z0-.024),Vector3(ai.x,ai.y,z0-.024),Vector3(out.x,out.y,.15))
	const N := 14
	var glass := []
	for j in N+1:
		for i in N+1:
			var u := Vector2(i,j)/N*2.-Vector2.ONE
			glass.append([Vector3(mid.x+u.x*hole.size.x*.479,mid.y+u.y*hole.size.y*.472,z0-.027+.016*(1.-u.x*u.x*.55-u.y*u.y*.45)),
				Vector3(u.x*.052,u.y*.050,1.).normalized()])
	for j in N:
		for i in N:
			var k := i+j*(N+1)
			var q := [glass[k],glass[k+1],glass[k+N+2],glass[k+N+1]]
			b.quad(tube,q[0][0],q[1][0],q[2][0],q[3][0],Z,Color.WHITE,PackedVector2Array(),PackedVector2Array(),[q[0][1],q[1][1],q[2][1],q[3][1]])
	# Lower fascia: hinged flap, sockets, badge, key row and speaker slots.
	b.bbox(silver,Vector3(0,y0+.069,z0+.001),Vector3(.33,.062,.006),Basis.IDENTITY,Color.WHITE,.003)
	b.box(soot,Vector3(0,y0+.036,z0+.0005),Vector3(.334,.0016,.002))
	b.bbox(chrome,Vector3(0,y0+.079,z0+.005),Vector3(.054,.0085,.003),Basis.IDENTITY,Color.WHITE,.001)
	b.box(amber,Vector3(.254,y0+.066,z0+.001),Vector3(.010,.004,.003))
	_disc(bright,Vector3(.302,y0+.066,z0-.001),.0125,.006,24)
	for i in 4: b.bbox(dull,Vector3(-.36+i*.034,y0+.070,z0),Vector3(.022,.007,.004),Basis.IDENTITY,Color.WHITE,.001)
	for s: float in [-1.,1.]:
		for i in 17:
			b.box(soot,Vector3(s*(.226+i*.0135),y0+.031,z0+.0004),Vector3(.0075,.013,.001))
	b.box(soot,Vector3(0,y0+h-.0205,z0+.0003),Vector3(w-.09,.0012,.001))
	# Tapered plastic back with louvres.
	var fr := Rect2(-w*.5+.020,y0+.020,w-.04,h-.04)
	var bk := Rect2(-.30,y0+.11,.60,.44)
	var A := [Vector3(fr.position.x,fr.position.y,.12),Vector3(fr.end.x,fr.position.y,.12),Vector3(fr.end.x,fr.end.y,.12),Vector3(fr.position.x,fr.end.y,.12)]
	var B := [Vector3(bk.position.x,bk.position.y,-.335),Vector3(bk.end.x,bk.position.y,-.335),Vector3(bk.end.x,bk.end.y,-.335),Vector3(bk.position.x,bk.end.y,-.335)]
	var outs := [-UP,X,UP,-X]
	for i in 4: b.quad(shell,A[i],A[(i+1)%4],B[(i+1)%4],B[i],outs[i])
	b.quad(shell,B[0],B[1],B[2],B[3],-Z)
	for i in 13:
		var t := .16+i*.05
		for s in 2:
			var p: Vector3 = A[3-s].lerp(B[3-s],t)
			var q: Vector3 = A[s].lerp(B[s],t)
			var n := -X if s==0 else X
			b.beam(soot,p.lerp(q,.16)+n*.0008,p.lerp(q,.62)+n*.0008,.003,.011)
		b.beam(soot,A[3].lerp(B[3],t).lerp(A[2].lerp(B[2],t),.2)+UP*.0008,A[3].lerp(B[3],t).lerp(A[2].lerp(B[2],t),.8)+UP*.0008,.010,.002)
	# Top cap: narrow shelf where the figurines stand.
	b.bbox(silver,Vector3(0,y0+h-.004,.132),Vector3(w-.01,.010,.20),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(shell,Vector3(0,y0+h-.022,-.03),Vector3(w-.09,.022,.17),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(shell,Vector3(.36,STAND+.014,.236),Vector3(.050,.019,.158),Basis(UP,.31),Color.WHITE,.006)


func _speaker(t: Transform3D) -> void:
	_at(t)
	var w := .356
	var h := BOX_TOP
	b.collide = true
	b.bbox(ash,UP*(h*.5+.004),Vector3(w,h-.008,.334),Basis.IDENTITY,Color.WHITE,.0045)
	b.collide = false
	var z := .1675
	b.bbox(shell,Vector3(0,h*.5+.004,z),Vector3(w-.012,h-.02,.009),Basis.IDENTITY,Color.WHITE,.003)
	z += .0045
	var tw := Vector3(0,.618,z)
	var wf := Vector3(0,.381,z)
	_octagon(silver,tw,Vector2(.0585,.0585),.024,.044,.007)
	_octagon(silver,wf,Vector2(.137,.143),.048,.112,.010)
	# Tweeter dome and horn step.
	_disc(soot,tw,.044,.003,36)
	_disc(bright,tw+Z*.003,.030,.004,30,.024)
	_disc(cone,tw+Z*.006,.019,.007,24,.006)
	# Woofer: rubber roll, ribbed cone falling away to the dust cap.
	b.cylinder(surround,wf+Z*.001,.112,.008,48,FACE,Color.WHITE,false,true,.101)
	for i in 11:
		var r0 := .101-.0062*i
		var r1 := r0-.0062
		var z1 := .009-.0021*i
		_ring(cone if i%2 else surround,wf,r0,z1,r1,z1-.0021+(.0009 if i%3==0 else 0.))
	_disc(pulp,wf+Z*(-.014),.034,.008,32,.026)
	_disc(pulp,wf+Z*(-.006),.026,.004,32,.006)
	for i in 8:
		var a := TAU*(i+.5)/8.
		_screw(wf+Vector3(cos(a)*.121,sin(a)*.121,.010),.0034)
	for i in 4:
		var a := TAU*(i+.5)/4.
		_screw(tw+Vector3(cos(a)*.0535,sin(a)*.0535,.007),.0025)
	b.bbox(silver,Vector3(.108,.686,z),Vector3(.066,.021,.0025),Basis.IDENTITY,Color.WHITE,.001)
	b.box(soot,Vector3(.108,.686,z+.0016),Vector3(.050,.005,.0004))
	# Reflex port and grille cups.
	_disc(silver,Vector3(0,.130,z-.001),.041,.005,32,.037)
	_disc(soot,Vector3(0,.130,z+.0036),.0355,.001,32)
	for sx: float in [-1.,1.]:
		for y: float in [.055,.752]: _disc(soot,Vector3(sx*.151,y,z-.001),.0062,.004,14,.004)
		for sz: float in [-1.,1.]: b.cylinder(soot,Vector3(sx*.145,-.001,sz*.13),.014,.012,12)
	b.bbox(silver,Vector3(0,.018,z),Vector3(.32,.005,.003))


func _ring(m: Material, c: Vector3, r0: float, z0: float, r1: float, z1: float, n := 40) -> void:
	for i in n:
		var a := Vector3(cos(TAU*i/n),sin(TAU*i/n),0)
		var e := Vector3(cos(TAU*(i+1)/n),sin(TAU*(i+1)/n),0)
		var slope := (z0-z1)/maxf(r0-r1,.0001)
		var na := (Z-a*slope).normalized()
		var ne := (Z-e*slope).normalized()
		b.quad(m,c+a*r0+Z*z0,c+e*r0+Z*z0,c+e*r1+Z*z1,c+a*r1+Z*z1,Z,Color.WHITE,PackedVector2Array(),PackedVector2Array(),[na,ne,ne,na])


func _knob(p: Vector3, r: float, depth := .017) -> void:
	_disc(dull,p,r*1.10,.002,30)
	_disc(silver,p+Z*.002,r,depth,30,r*.94)
	_disc(bright,p+Z*(depth+.002),r*.90,.0012,30)
	b.box(soot,p+Vector3(r*.40,r*.40,depth+.0036),Vector3(.0016,r*.62,.0006),Basis(Z,-.78))
	for i in 20:
		var a := TAU*i/20
		b.box(dull,p+Vector3(cos(a)*r*.985,sin(a)*r*.985,.002+depth*.5),Vector3(.0011,.0011,depth*.85),Basis(Z,a))


func _rack() -> void:
	var w := .548
	var d := .44
	var h := RACK_TOP
	_at(Transform3D(Basis.IDENTITY,RACK))
	# Black vinyl carcass. The front opening is hollow behind a smoked door.
	for s: float in [-1.,1.]: b.bbox(ash,Vector3(s*(w*.5-.009),h*.5+.018,0),Vector3(.018,h-.036,d),Basis.IDENTITY,Color.WHITE,.002)
	b.bbox(ash,UP*(h-.011),Vector3(w+.006,.022,d+.014),Basis.IDENTITY,Color.WHITE,.003)
	b.box(soot,Vector3(0,h*.5,-d*.5+.006),Vector3(w-.03,h-.05,.006))
	b.bbox(ash,UP*.048,Vector3(w-.03,.018,d-.01))
	b.box(soot,Vector3(0,.026,.186),Vector3(w-.036,.030,.012))
	for y: float in [.936,.774,.654,.338]: b.bbox(ash,Vector3(0,y,-.008),Vector3(w-.036,.014,d-.03),Basis.IDENTITY,Color.WHITE,.002)
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]: b.cylinder(soot,Vector3(sx*.235,0,sz*.18),.019,.040,14,Basis.IDENTITY,Color.WHITE,true,true,.013)
	# Black tuner-amplifier on the top shelf.
	b.bbox(shell,Vector3(0,.984,-.010),Vector3(.452,.080,.33),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(gloss,Vector3(0,.984,.157),Vector3(.446,.074,.007),Basis.IDENTITY,Color.WHITE,.002)
	b.box(display,Vector3(-.06,.992,.1615),Vector3(.17,.026,.002))
	_knob(Vector3(.166,.984,.160),.024,.014)
	for i in 8: b.bbox(dull,Vector3(-.198+i*.021,.961,.162),Vector3(.015,.0055,.004),Basis.IDENTITY,Color.WHITE,.001)
	# Brushed silver unit: cassette deck on the left, receiver on the right.
	var u := Vector3(0,.713,.004)
	b.bbox(dull,u+Z*(-.02),Vector3(.470,.096,.33),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(silver,u+Z*.150,Vector3(.474,.099,.010),Basis.IDENTITY,Color.WHITE,.0025)
	b.box(soot,u+Vector3(-.004,0,.1553),Vector3(.0018,.096,.001))
	var c := u+Vector3(-.118,.012,.156)
	b.bbox(dull,c,Vector3(.112,.062,.005),Basis.IDENTITY,Color.WHITE,.002)
	b.box(soot,c+Z*.0028,Vector3(.099,.051,.001))
	b.box(pulp,c+Vector3(0,.003,.0037),Vector3(.078,.036,.001))
	b.box(paper,c+Vector3(0,.013,.0044),Vector3(.070,.009,.0005))
	for s: float in [-1.,1.]:
		_disc(soot,c+Vector3(s*.019,-.001,.004),.0088,.001,18)
		_disc(paper,c+Vector3(s*.019,-.001,.005),.0052,.0008,12)
		for i in 3: b.box(soot,c+Vector3(s*.019,-.001,.006),Vector3(.0092,.0015,.0004),Basis(Z,i*PI/3.+s*.3))
	for i in 7: b.bbox(bright,u+Vector3(-.171+i*.0178,-.035,.158),Vector3(.0150,.012,.010),Basis.IDENTITY,Color.WHITE,.0015)
	b.box(gloss,u+Vector3(-.204,.016,.1556),Vector3(.036,.045,.002))
	for i in 9: b.box(amber if i>6 else bright,u+Vector3(-.217+i*.0033,.016,.157),Vector3(.0019,.012+.022*absf(sin(i*1.4)),.0004))
	b.box(display,u+Vector3(.116,.024,.1558),Vector3(.196,.026,.002))
	for i in 21: b.box(pulp,u+Vector3(.026+i*.009,.021,.1571),Vector3(.0009,.007 if i%5 else .012,.0003))
	b.box(amber,u+Vector3(.139,.024,.1573),Vector3(.0013,.021,.0004))
	_knob(u+Vector3(.196,-.019,.155),.0205)
	_knob(u+Vector3(.144,-.019,.155),.0205)
	for i in 4: _knob(u+Vector3(.022+i*.024,-.026,.155),.0070,.011)
	for i in 4: b.bbox(bright,u+Vector3(.022+i*.024,-.007,.157),Vector3(.014,.006,.006),Basis.IDENTITY,Color.WHITE,.001)
	# Unused shelf with a pair of headphones and disc cases.
	for i in 9:
		b.bbox(dyed,Vector3(-.11+.006*sin(i*4.),.3505+.0106*i,.02),Vector3(.142,.0098,.125),Basis(UP,.05*sin(i*7.)),inks[(i*3+1)%8],.001)
	var band := Vector3(.115,.392,.03)
	for i in 14:
		var a := PI*i/14.
		var e := PI*(i+1)/14.
		b.beam(shell,band+Vector3(cos(a)*.078,sin(a)*.082,0),band+Vector3(cos(e)*.078,sin(e)*.082,0),.020,.004)
	for s: float in [-1.,1.]:
		b.cylinder(surround,band+Vector3(s*.082,-.004,0),.037,.024,24,Basis(Z,s*PI*.5))
		b.cylinder(shell,band+Vector3(s*.068,-.004,0),.041,.014,24,Basis(Z,s*PI*.5))
	# Lower compartment: records at both sides, stemmed glasses between them.
	for side: float in [-1.,1.]:
		for i in 17:
			var tint: Color = inks[(i*5+(3 if side>0. else 0))%8].darkened(.22)
			var hh := .262+.010*rng.randf()
			b.box(dyed,Vector3(side*(.244-i*.0062),.058+hh*.5,.012+.012*rng.randf()),Vector3(.0046,hh,.27),Basis(Z,side*.02*sin(i*2.)),tint)
	for i in 7:
		var p := Vector3(-.088+.044*(i%5)+(.018 if i>4 else 0.),.057,.120 if i<5 else .045)
		_goblet(p,.104+.018*sin(i*2.6))
	_decanter(Vector3(.012,.057,-.03))
	# Hinged smoked door, slim metal catch and kick marks in the vinyl.
	b.collide = true
	b.box(pane,Vector3(0,.545,d*.5-.004),Vector3(w-.032,.985,.0045))
	b.collide = false
	for y: float in [.066,1.024]: b.bbox(shell,Vector3(0,y,d*.5-.004),Vector3(w-.03,.012,.008))
	b.bbox(chrome,Vector3(.236,.56,d*.5+.002),Vector3(.013,.040,.010),Basis.IDENTITY,Color.WHITE,.003)
	for y: float in [.15,.95]: b.bbox(chrome,Vector3(-.246,y,d*.5),Vector3(.018,.030,.009),Basis.IDENTITY,Color.WHITE,.003)
	b.collide = true
	b.box(soot,Vector3(0,.55,-.05),Vector3(w-.05,1.0,.06))
	b.collide = false


func _goblet(p: Vector3, h: float) -> void:
	var r := .027
	var prof := [Vector2(.92,0),Vector2(.80,.02),Vector2(.14,.05),Vector2(.11,.36),Vector2(.44,.44),Vector2(.95,.62),Vector2(1.,.80),Vector2(.86,1.)]
	for i in range(1,prof.size()):
		b.cylinder(crystal,p+UP*prof[i-1].y*h,prof[i-1].x*r,(prof[i].y-prof[i-1].y)*h,18,Basis.IDENTITY,Color.WHITE,false,true,prof[i].x*r)


func _decanter(p: Vector3) -> void:
	var prof := [Vector2(.9,0),Vector2(1.,.10),Vector2(.93,.42),Vector2(.36,.62),Vector2(.27,.80),Vector2(.44,.86)]
	for i in range(1,prof.size()):
		b.cylinder(crystal,p+UP*prof[i-1].y*.23,prof[i-1].x*.046,(prof[i].y-prof[i-1].y)*.23,20,Basis.IDENTITY,Color.WHITE,false,true,prof[i].x*.046)
	b.cylinder(crystal,p+UP*.199,.014,.030,8,Basis.IDENTITY,Color.WHITE,true,false,.020)


func _cabinet() -> void:
	_at(Transform3D(Basis.IDENTITY,CASE))
	var w := .628
	var h := CASE_TOP
	b.collide = true
	b.bbox(laminate,UP*(h*.5+.008),Vector3(w-.012,h-.046,.436),Basis.IDENTITY,Color.WHITE,.002)
	b.collide = false
	b.box(soot,Vector3(0,.018,-.012),Vector3(w-.04,.036,.40))
	b.uv_rot = true
	b.bbox(laminate,UP*(h-.012),Vector3(w,.024,.462),Basis.IDENTITY,Color.WHITE,.0025)
	b.uv_rot = false
	b.box(edge,Vector3(0,h-.012,.2315),Vector3(w-.004,.021,.0012))
	b.box(carcass,Vector3(0,.372,.219),Vector3(w-.02,.67,.004))
	for s: float in [-1.,1.]:
		var c := Vector3(s*.1532,.374,.229)
		b.bbox(laminate,c,Vector3(.300,.668,.017),Basis.IDENTITY,Color.WHITE,.0022)
		b.box(edge,c+Vector3(-s*.1500,0,0),Vector3(.0012,.664,.016))
		for y: float in [-.25,.25]:
			b.bbox(brass,Vector3(s*.3065,.374+y,.225),Vector3(.007,.046,.016),Basis.IDENTITY,Color.WHITE,.002)
			for d: float in [-.013,.013]: _screw(Vector3(s*.3035,.374+y+d,.2335),.0022,brass)
	# Hasp across the join, hanging padlock and a paper key tag.
	var lock := Vector3(.004,.624,.2375)
	b.bbox(chrome,lock+Vector3(-.020,0,0),Vector3(.032,.020,.002),Basis.IDENTITY,Color.WHITE,.0008)
	b.bbox(chrome,lock+Vector3(.014,0,.003),Vector3(.040,.017,.002),Basis.IDENTITY,Color.WHITE,.0008)
	for p: Vector2 in [Vector2(-.030,.005),Vector2(-.030,-.005),Vector2(-.013,.005)]: _screw(lock+Vector3(p.x,p.y,.001),.0018,brass)
	for i in 12:
		var a := PI*i/12.
		var e := PI*(i+1)/12.
		b.beam(chrome,lock+Vector3(.012+cos(a)*.0082,-.004+sin(a)*.011,.007),lock+Vector3(.012+cos(e)*.0082,-.004+sin(e)*.011,.007),.0032,.0032)
	b.bbox(brass,lock+Vector3(.012,-.020,.0072),Vector3(.0235,.0230,.0105),Basis(Z,.05),Color.WHITE,.002)
	b.box(soot,lock+Vector3(.012,-.022,.0127),Vector3(.0025,.006,.0004))
	# White office paper, folders and two storage boxes on the lid.
	var base := h
	_pile(Vector3(-.158,base,.032),.0,Vector2(.292,.222),27,.112)
	_pile(Vector3(.098,base,.052),.10,Vector2(.150,.205),11,.058)
	var box := Vector3(.196,base+.034,.022)
	b.bbox(dyed,box,Vector3(.208,.068,.300),Basis(UP,-.045),Color("a59d8a"),.002)
	b.bbox(dyed,box+Vector3(-.004,.057,.005),Vector3(.202,.046,.288),Basis(UP,-.07),Color("7e8283"),.002)
	for i in 3: b.box(print_grey,box+Vector3(.05,-.012+.012*i,.1512),Vector3(.060-.015*i,.004,.0006),Basis(UP,-.045))
	b.box(paper,box+Vector3(-.043,.0,.1518),Vector3(.074,.040,.0006),Basis(UP,-.045))
	_pile(Vector3(.186,base+.114,.03),-.03,Vector2(.205,.262),7,.026)
	# One stapled sheaf slides over the front edge.
	var k := Vector3(-.12,base+.1135,.055)
	b.box(paper,k,Vector3(.215,.0018,.279),Basis(UP,.33)*Basis(X,.018))
	for i in 9: b.box(print_grey,k+Basis(UP,.33)*Vector3(-.012+.006*sin(i*3.),.0013,-.10+i*.019),Vector3(.15-.03*(i%3),.0002,.0028),Basis(UP,.33))


# Loose leaves, booklets and envelopes. Every layer has its own size and slip.
func _pile(at: Vector3, yaw: float, size: Vector2, count: int, height: float) -> void:
	var y := 0.
	for i in count:
		var t := height/count*(.72+.56*rng.randf())
		if y+t>height: t = height-y
		if t<.001: break
		var turn := Basis(UP,yaw+rng.randf_range(-.07,.07))
		var slip := Vector3(rng.randf_range(-.009,.009),0,rng.randf_range(-.008,.010))
		var dims := size*rng.randf_range(.92,1.03)
		var pages := rng.randf()<.66
		var tint: Color = Color("dedacd").darkened(.09*rng.randf()) if pages else inks[rng.randi()%8].lerp(Color("b9b2a2"),.38)
		var c := at+slip+UP*(y+t*.5)
		b.box(dyed,c,Vector3(dims.x,t-.0006,dims.y),turn,tint)
		if pages and t>.005:
			for j in int(t/.0024): b.box(print_grey,c+turn*Vector3(0,-t*.5+.0012+j*.0024,dims.y*.5),Vector3(dims.x*.985,.0004,.0005),turn)
		elif t>.004:
			b.box(paper,c+turn*Vector3(.002,0,0),Vector3(dims.x-.003,t*.64,dims.y+.0008),turn)
		y += t


func _floor_stacks() -> void:
	_at(Transform3D(Basis.IDENTITY,Vector3(4.232,F,-1.50)))
	# Printed cartons, jewel cases and magazines beside the locked cabinet.
	_pile(Vector3(0,0,.02),.04,Vector2(.205,.272),17,.17)
	_pile(Vector3(.012,.17,.0),-.10,Vector2(.142,.125),9,.096)
	_pile(Vector3(.02,0,.312),.21,Vector2(.150,.195),7,.092)
	_pile(Vector3(.268,0,.05),-.06,Vector2(.225,.285),25,.29)
	b.bbox(dyed,Vector3(.262,.352,.04),Vector3(.236,.118,.208),Basis(UP,.13),Color("c9c2b2"),.002)
	b.box(dyed,Vector3(.2755,.352,.1445),Vector3(.12,.058,.001),Basis(UP,.13),Color("6e3130"))


func cord_run(points: Array, r := .0032, m: Material = null) -> void:
	var mat: Material = m if m else cord
	var last: Vector3 = points[0]
	for i in points.size()-1:
		var p0: Vector3 = points[maxi(i-1,0)]
		var p1: Vector3 = points[i]
		var p2: Vector3 = points[i+1]
		var p3: Vector3 = points[mini(i+2,points.size()-1)]
		var n := clampi(int(p1.distance_to(p2)/.028),3,22)
		for k in range(1,n+1):
			var q := p1.cubic_interpolate(p2,p0,p3,float(k)/n)
			var v := q-last
			if v.length()<.0005: continue
			b.cylinder(mat,last-v*.04,r,v.length()*1.08,7,Basis(Quaternion(UP,v.normalized())),Color.WHITE,false)
			last = q


func _wiring() -> void:
	_at(Transform3D.IDENTITY)
	var y := F+.004
	# Outlet strip behind the set, mains leads and two-core speaker flex.
	var strip := Vector3(2.196,F+.022,-1.655)
	b.bbox(plug,strip,Vector3(.318,.034,.052),Basis(UP,.06),Color.WHITE,.006)
	b.box(amber,strip+Vector3(.137,.018,.0),Vector3(.013,.004,.018))
	for i in 5:
		var p := strip+Vector3(-.115+i*.046,.017,0)
		if i!=2:
			b.bbox(cord if i%2 else plug,p+UP*.014,Vector3(.026,.030,.028),Basis.IDENTITY,Color.WHITE,.006)
			cord_run([p+UP*.028,p+Vector3(.01,.072,.024),p+Vector3(.02+.03*i,.012,.118+.02*i),Vector3(p.x+.16-.12*i,y+.001*i,p.z+.182),Vector3([1.96,2.74,2.7,2.95,3.40][i],y+.10,-1.70)],.0034,cord if i%2 else plug)
	cord_run([strip+Vector3(-.16,0,0),Vector3(1.86,y,-1.71),Vector3(1.42,y,-1.735),Vector3(.98,y,-1.60),Vector3(.902,y,-1.05),Vector3(.898,y+.01,-.35),Vector3(.884,F+.10,.30),Vector3(.884,F+.312,.462)],.0044,plug)
	b.bbox(plug,Vector3(.892,F+.316,.470),Vector3(.030,.028,.030),Basis.IDENTITY,Color.WHITE,.006)
	var flex := Mats.solid(Color("8a7a63"),.55)
	cord_run([Vector3(1.158,F+.22,-.052),Vector3(1.10,F+.05,-.13),Vector3(1.04,y,-.34),Vector3(1.02,y,-.74),Vector3(1.22,y,-1.42),Vector3(1.9,y,-1.60),Vector3(2.86,y,-1.71),Vector3(2.95,F+.35,-1.742)],.0024,flex)
	cord_run([Vector3(2.60,F+.22,-1.63),Vector3(2.66,F+.03,-1.70),Vector3(2.80,y,-1.72),Vector3(2.93,F+.30,-1.742)],.0024,flex)
	# Slack lead between rack and speaker, visible in the photograph.
	cord_run([Vector3(2.875,F+.60,-1.62),Vector3(2.845,F+.49,-1.50),Vector3(2.822,F+.26,-1.44),Vector3(2.795,F+.10,-1.47),Vector3(2.805,y,-1.56)],.0032)
