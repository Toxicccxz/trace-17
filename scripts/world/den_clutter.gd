extends RefCounted
## Loose things on the basement boards: torn paper, remotes, cases, a mug,
## slippers, lint and scuffs. Positions near the ottoman and cabinet follow
## the photographs. Everything else is an unrecorded, ordinary filling-in.
const F := -2.2
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var b: MeshBuilder
var rng := RandomNumberGenerator.new()
var paper := Mats.solid(Color.WHITE,.86,0.,{"vcol":true,"double":true})
var card := Mats.solid(Color.WHITE,.62,0.,{"vcol":true})
var plastic := Mats.solid(Color("1c1d1f"),.46,.05)
var key := Mats.solid(Color("8e9090"),.6)
var felt := Mats.pbr("cotton_jersey",.16,Color.WHITE,{"vcol":true,"double":true,"rough":1.2})


func build(to: MeshBuilder) -> void:
	b = to
	rng.seed = 2010
	var prev := b.xf
	b.xf = Transform3D.IDENTITY
	# White scraps by the foot of the ottoman.
	for i in 13: _scrap(Vector3(3.46+rng.randf_range(-.13,.16),F,.34+rng.randf_range(-.10,.15)),rng.randf_range(.018,.055))
	for i in 5: _scrap(Vector3(rng.randf_range(2.3,3.5),F,rng.randf_range(-.95,.7)),rng.randf_range(.012,.030))
	_leaflet(Vector3(2.62,F+.002,1.99),.21,Vector2(.21,.28),Color("c9c5b8"))
	_leaflet(Vector3(2.52,F+.005,2.055),-.47,Vector2(.148,.21),Color("93a4ab"))
	_leaflet(Vector3(3.615,F+.002,-.985),.72,Vector2(.21,.28),Color("dcd8cc"))
	_magazine(Vector3(4.00,F,-1.02),.33)
	_remote(Transform3D(Basis(UP,1.02),Vector3(3.385,F,-.565)),.182)
	_remote(Transform3D(Basis(UP,-.35),Vector3(3.47,F,-.47)),.148)
	for i in 4:
		b.bbox(card,Vector3(2.345+.008*sin(i*4.),F+.0075+.0145*i,-.655+.006*cos(i*3.)),Vector3(.137,.014,.191),
			Basis(UP,.42+.13*sin(i*2.6)),[Color("23262b"),Color("5c2b2b"),Color("2c3f55"),Color("1e2422")][i],.001)
	b.bbox(card,Vector3(2.17,F+.0055,-.41),Vector3(.142,.010,.125),Basis(UP,-.62),Color("b7b6ad"),.001)
	_slipper(Transform3D(Basis(UP,.42),Vector3(3.735,F,1.875)))
	_slipper(Transform3D(Basis(UP,.86),Vector3(3.880,F,1.80)))
	_tissues(Transform3D(Basis(UP,.25),Vector3(4.34,F,-.93)))
	_exercise()
	_lint()
	b.xf = prev


func _scrap(p: Vector3, r: float) -> void:
	var turn := Basis(UP,rng.randf()*TAU)
	var tone := Color("e3e0d5").darkened(.10*rng.randf())
	var ring := PackedVector3Array()
	var n := rng.randi_range(5,7)
	for i in n:
		var a := TAU*i/n
		var l := r*rng.randf_range(.55,1.)
		ring.append(p+turn*Vector3(cos(a)*l,.0015+.32*l*pow(rng.randf(),2.2),sin(a)*l*.72))
	var c := p+UP*(.002+.16*r*rng.randf())
	for i in n: b.tri(paper,c,ring[i],ring[(i+1)%n],UP,tone.darkened(.07*(i%2)))


func _leaflet(p: Vector3, yaw: float, size: Vector2, tone: Color) -> void:
	var turn := Basis(UP,yaw)
	const N := 8
	for i in N:
		var a := (i/float(N)-.5)*size.x
		var c := ((i+1)/float(N)-.5)*size.x
		var ha := .0035*pow(absf(a)/size.x*2.,4.)*2.4
		var hc := .0035*pow(absf(c)/size.x*2.,4.)*2.4
		b.quad(paper,p+turn*Vector3(a,ha,-size.y*.5),p+turn*Vector3(c,hc,-size.y*.5),p+turn*Vector3(c,hc,size.y*.5),p+turn*Vector3(a,ha,size.y*.5),UP,tone)
	for i in 11:
		var w := size.x*(.72-.25*(1. if i%4==3 else 0.))
		b.box(paper,p+turn*Vector3(-size.x*.39+w*.5,.0012,-size.y*.38+i*size.y*.072),Vector3(w,.0004,size.y*.012),turn,Color("7b7a74"))


func _magazine(p: Vector3, yaw: float) -> void:
	var turn := Basis(UP,yaw)
	for i in 3:
		var t := turn*Basis(UP,.10*sin(i*2.1+1.))
		var c := p+Vector3(.007*sin(i*3.),.005+.0085*i,.006*cos(i*2.))
		b.bbox(card,c,Vector3(.208,.0075,.272),t,[Color("44586b"),Color("a08c62"),Color("7d3532")][i],.0008)
		b.box(paper,c+t*Vector3(.001,0,.0004),Vector3(.2085,.005,.2722),t,Color("d8d4c8"))
	var top := p+UP*.0265
	b.box(card,top+turn*Vector3(0,0,-.092),Vector3(.165,.0004,.040),turn*Basis(UP,.09),Color("e1ddd0"))
	b.box(card,top+turn*Vector3(.012,0,.030),Vector3(.150,.0004,.128),turn*Basis(UP,.09),Color("6e7a5b"))


func _remote(t: Transform3D, length: float) -> void:
	var prev := b.xf
	b.xf = t
	b.bbox(plastic,UP*.011,Vector3(.047,.020,length),Basis.IDENTITY,Color.WHITE,.006)
	for j in 7:
		for i in 3:
			if (i+j*3)%8==5: continue
			b.bbox(key,Vector3((i-1)*.0125,.0213,-length*.30+j*length*.085),Vector3(.0078,.003,.0056),Basis.IDENTITY,Color.WHITE,.001)
	b.bbox(card,Vector3(-.014,.0213,-length*.42),Vector3(.007,.003,.007),Basis.IDENTITY,Color("9a3028"),.001)
	b.xf = prev


func _slipper(t: Transform3D) -> void:
	var prev := b.xf
	b.xf = t
	const N := 26
	var outline := PackedVector2Array()
	for i in N:
		var a := TAU*i/N
		outline.append(Vector2(sin(a)*(.047+.007*cos(a)),cos(a)*.132))
	for i in N:
		var j := (i+1)%N
		var p := Vector3(outline[i].x,0,outline[i].y)
		var q := Vector3(outline[j].x,0,outline[j].y)
		b.quad(felt,p,q,q+UP*.016,p+UP*.016,p,Color("3b3530"))
		b.tri(felt,UP*.014,p+UP*.016,q+UP*.016,UP,Color("8c7d6a"))
	for j in 9:
		for i in 14:
			var g := []
			for o: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var a := PI*(i+o.x)/14.
				var v := (j+o.y)/9.
				var z := .004+.122*v
				var w := .050*sqrt(maxf(0.,1.-pow(z/.138,2.)))+.002
				g.append(Vector3(cos(a)*w,.012+sin(a)*(.054-.030*v*v),z))
			b.quad(felt,g[0],g[1],g[2],g[3],Vector3(cos(PI*(i+.5)/14.),1.,.1),Color("4f5a63").darkened(.10*(j%2)))
	b.xf = prev


func _tissues(t: Transform3D) -> void:
	var prev := b.xf
	b.xf = t
	b.bbox(card,UP*.036,Vector3(.232,.072,.118),Basis.IDENTITY,Color("93a9a6"),.002)
	b.box(card,UP*.0724,Vector3(.128,.0006,.040),Basis.IDENTITY,Color("40494a"))
	for i in 9:
		var a := TAU*i/9.
		var c := TAU*(i+1)/9.
		b.tri(paper,UP*.066,Vector3(cos(a)*.045,.118+.020*sin(i*2.1),sin(a)*.021),Vector3(cos(c)*.045,.118+.020*sin(i*2.1+2.1),sin(c)*.021),UP+Vector3(cos(a),0,sin(a)),Color("e6e4dc").darkened(.09*(i%2)))
	b.xf = prev


# Rolled mat and hand weights beside the exercise ball named in testimony.
func _exercise() -> void:
	var axis := Basis(X,PI*.5)
	var c := Vector3(1.02,F+.070,5.62)
	var foam := Color("4a4358")
	b.cylinder(felt,c,.068,.60,36,axis,foam,false)
	for k in 5: b.cylinder(felt,c+Z*(.0006*k),.068-.0125*k,.60-.0012*k,30,axis,foam.darkened(.22*(k%2)),true)
	for z: float in [.12,.46]: b.cylinder(card,c+Z*z,.0695,.022,36,axis,Color("1f2022"),false)
	for i in 2:
		var p := Vector3(1.13+.035*i,F+.044,5.43+.135*i-.17)
		var t := Basis(UP,.35-.5*i)
		b.cylinder(key,p-t*X*.06,.013,.12,16,t*Basis(Z,-PI*.5))
		for s: float in [-1.,1.]:
			b.cylinder(plastic,p+t*X*(s*.082-.024),.044,.048,8,t*Basis(Z,-PI*.5)*Basis(UP,PI/8.),Color.WHITE,true,false)
			b.cylinder(key,p+t*X*(s*.107-.0005),.016,.001,16,t*Basis(Z,-PI*.5))


# Fluff collects against plinths, skirting and castors, not in the aisle.
func _lint() -> void:
	var lines := [[Vector2(1.0,.40),Vector2(2.0,-1.62)],[Vector2(2.2,-1.70),Vector2(4.9,-1.73)],[Vector2(4.98,-1.6),Vector2(5.12,2.5)],
		[Vector2(.905,.5),Vector2(.905,7.8)],[Vector2(2.35,-1.0),Vector2(3.5,-1.2)],[Vector2(5.36,2.7),Vector2(5.36,-1.6)],[Vector2(6.72,-1.6),Vector2(6.72,7.9)]]
	for l: Array in lines:
		var n := int((l[0] as Vector2).distance_to(l[1])*13.)
		for i in n:
			var q: Vector2 = (l[0] as Vector2).lerp(l[1],rng.randf())+Vector2(rng.randf_range(-.035,.035),rng.randf_range(-.035,.035))
			var p := Vector3(q.x,F+.002,q.y)
			var a := rng.randf()*TAU
			var s := rng.randf_range(.003,.013)
			var tone := Color("8b857b").lerp(Color("c9c4b8"),rng.randf())
			for k in 3:
				var d := Vector3(cos(a+k*1.1),.25*rng.randf(),sin(a+k*1.1))*s
				var side := UP.cross(d).normalized()*.0007
				b.quad(paper,p-side,p+side,p+d+side,p+d-side,UP,tone)
