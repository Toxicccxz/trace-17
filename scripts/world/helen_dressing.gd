extends RefCounted
## Small household hardware around the hall and family room. The tall plant,
## low stand and folded rack follow outlines in the court photograph. Outlets,
## thermostat, slippers and key hooks are ordinary dressing for the period.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const F := .50
var b := MeshBuilder.new()
var white := Mats.solid(Color("dfd9cb"),.48)
var dark := Mats.solid(Color("292623"),.62)
var brass := Mats.solid(Color("9c7f4f"),.34,.72)
var steel := Mats.solid(Color("b3b3b0"),.32,.85)
var rng := RandomNumberGenerator.new()


func build(root: Node3D) -> void:
	rng.seed = 238
	b.collide = false
	for spec in [[Vector3(4.78,.83,13.8),-Z],[Vector3(3.02,.83,9.58),-Z],[Vector3(2.42,.83,8.),Z],
			[Vector3(2.52,.83,6.62),X],[Vector3(4.42,.83,3.6),Z],[Vector3(1.63,.83,12.98),X],[Vector3(6.8,.83,4.02),-X]]:
		_outlet(spec[0],spec[1])
	_thermostat(Vector3(3.16,2.02,9.58))
	_chime(Vector3(2.12,2.58,9.58))
	_return_grille(Vector3(2.42,.80,9.58))
	_detector(Vector3(2.62,3.0,8.78))
	_rack()
	_hooks(Vector3(1.63,2.02,13.36))
	_entry()
	_stand(Vector3(3.40,F,3.80))
	b.xf = Transform3D.IDENTITY
	b.commit(root,"HouseholdDetails")
	_dracaena(root,Vector3(2.93,F,3.98))


func _on(p: Vector3, n: Vector3) -> void:
	b.xf = Transform3D(Basis(U.cross(n),U,n),p)


func _screw(p: Vector3) -> void:
	b.cylinder(white,p,.0032,.0014,10,Basis(X,PI*.5))
	b.box(dark,p+Z*.0016,Vector3(.0048,.0007,.0003),Basis(Z,rng.randf()*3.))


func _outlet(p: Vector3, n: Vector3) -> void:
	_on(p,n)
	b.bbox(white,Z*.0026,Vector3(.070,.114,.0052),Basis.IDENTITY,Color.WHITE,.002)
	for s: float in [-1.,1.]:
		var c := Vector3(0,s*.0195,.0056)
		b.bbox(white,c,Vector3(.034,.0285,.0030),Basis.IDENTITY,Color.WHITE,.0012)
		b.box(dark,c+Vector3(-.0063,.0030,.0016),Vector3(.0018,.0082,.0004))
		b.box(dark,c+Vector3(.0063,.0030,.0016),Vector3(.0018,.0066,.0004))
		b.cylinder(dark,c+Vector3(0,-.0072,.0012),.0024,.0006,10,Basis(X,PI*.5))
	_screw(Vector3(0,0,.0052))


func _thermostat(p: Vector3) -> void:
	_on(p,-Z)
	b.bbox(white,Z*.013,Vector3(.122,.086,.026),Basis.IDENTITY,Color.WHITE,.007)
	b.bbox(Mats.solid(Color("8c9682"),.24),Vector3(-.014,.010,.0265),Vector3(.062,.036,.0014),Basis.IDENTITY,Color.WHITE,.001)
	for k in 4: b.box(dark,Vector3(-.034+.011*k,.010,.0274),Vector3(.0055,.0175,.0002))
	for k in 2: b.bbox(white,Vector3(.040,.020-.026*k,.0275),Vector3(.016,.013,.004),Basis.IDENTITY,Color.WHITE,.0015)
	for k in 9: b.box(dark,Vector3(-.044+.011*k,-.031,.0262),Vector3(.0062,.0012,.0004))


func _chime(p: Vector3) -> void:
	_on(p,-Z)
	b.bbox(white,Z*.025,Vector3(.205,.135,.050),Basis.IDENTITY,Color.WHITE,.006)
	for k in 15: b.box(dark,Vector3(-.075+.0107*k,.0,.0503),Vector3(.0030,.092,.0006))
	b.bbox(brass,Vector3(0,-.055,.051),Vector3(.186,.004,.002))


func _return_grille(p: Vector3) -> void:
	_on(p,-Z)
	b.box(dark,Z*.002,Vector3(.73,.165,.002))
	for s: float in [-1.,1.]:
		b.bbox(white,Vector3(s*.383,0,.005),Vector3(.030,.226,.009),Basis.IDENTITY,Color.WHITE,.002)
		b.bbox(white,Vector3(0,s*.098,.005),Vector3(.738,.030,.009),Basis.IDENTITY,Color.WHITE,.002)
		for t: float in [-1.,1.]: _screw(Vector3(s*.383,t*.098,.0095))
	for k in 17:
		b.box(white,Vector3(0,-.076+.0095*k,.0065),Vector3(.736,.0088,.0014),Basis(X,.72))
	for k in 5: b.box(white,Vector3(-.245+.1225*k,0,.0075),Vector3(.004,.165,.004))


func _detector(p: Vector3) -> void:
	b.xf = Transform3D(Basis.IDENTITY,p)
	for ring in [[0.,.066,-.010,.066],[-.010,.066,-.030,.058],[-.030,.058,-.036,.050]]:
		b.cylinder(white,U*ring[2],ring[3],ring[0]-ring[2],36,Basis.IDENTITY,Color.WHITE,false,true,ring[1])
	b.cylinder(white,-U*.0365,.050,.001,36)
	for k in 30:
		var turn := Basis(U,TAU*k/30.)
		b.box(dark,turn*Vector3(.0625,-.021,0),Vector3(.0016,.011,.0058),turn*Basis(Z,-.38))
	b.cylinder(Mats.solid(Color("a43a2c"),.3,0.,{"emit":Color("ff3b22"),"energy":.35}),Vector3(.027,-.0385,.012),.0022,.002,8)


func _tube(m: Material, a: Vector3, d: Vector3, r: float, n := 10) -> void:
	var y := (d-a).normalized()
	var x := y.cross(Z if absf(y.z)<.9 else X).normalized()
	b.cylinder(m,a,r,a.distance_to(d),n,Basis(x,y,x.cross(y)))


## Drying rack folded flat against the wall beside the basement steps.
func _rack() -> void:
	b.xf = Transform3D(Basis(U,PI*.5)*Basis(X,-.125),Vector3(1.825,F,13.33))
	var paint := Mats.solid(Color("d8d6cf"),.38,.1)
	var beech := Mats.pbr("romantic_veneer",.61,Color("d2ae82"),{"normal":.3})
	for leaf in 2:
		var z := leaf*.026
		var lift := .035*leaf
		for s: float in [-1.,1.]:
			b.bbox(beech,Vector3(s*(.283-.022*leaf),.665+lift,z),Vector3(.019,1.29,.018),Basis(Z,s*.006),Color.WHITE,.003)
			b.cylinder(dark,Vector3(s*(.283-.022*leaf),.0+lift,z),.011,.022,10)
		for k in 7:
			var y := .19+k*.172+lift+rng.randf_range(-.004,.004)
			_tube(paint,Vector3(-.272+.022*leaf,y,z),Vector3(.272-.022*leaf,y,z),.0056)
	for s: float in [-1.,1.]: _tube(brass,Vector3(s*.294,.70,-.014),Vector3(s*.294,.70,.042),.0042,8)
	# A dish towel left over one bar.
	var cloth := Mats.pbr("cotton_jersey",.19,Color(.98,1.22,1.36),{"double":true})
	for side: float in [-1.,1.]:
		for k in 24:
			var a := -.17+.26*k/24.
			var c := -.17+.26*(k+1)/24.
			var w := func(u: float,v: float) -> Vector3:
				return Vector3(u+.006*v*sin(v*9.),1.051+lift_of(v)-v*(.43 if side>0. else .31),.026+side*(.0075+.006*v*(1.+sin(u*52.))))
			for j in 6: b.quad(cloth,w.call(a,j/6.),w.call(c,j/6.),w.call(c,(j+1)/6.),w.call(a,(j+1)/6.),Z*side)


static func lift_of(v: float) -> float:
	return .008*(1.-minf(1.,v*12.))


## Hook board near the front doors, with the household keys.
func _hooks(p: Vector3) -> void:
	_on(p,X)
	b.bbox(Mats.oak(),Z*.009,Vector3(.31,.062,.018),Basis.IDENTITY,Color.WHITE,.004)
	for k in 5:
		var x := (k-2)*.058
		b.cylinder(brass,Vector3(x,.004,.018),.0085,.003,14,Basis(X,PI*.5))
		_tube(brass,Vector3(x,.004,.018),Vector3(x,-.004,.040),.0026,8)
		_tube(brass,Vector3(x,-.004,.040),Vector3(x,.008,.047),.0026,8)
		if k == 2: continue
		var ring := Vector3(x,-.020,.037)
		for j in 14:
			var a := TAU*j/14.
			var c := TAU*(j+1)/14.
			_tube(steel,ring+Vector3(cos(a),sin(a),0)*.0145,ring+Vector3(cos(c),sin(c),0)*.0145,.0011,6)
		for j in [2,3,1,0,3][k]:
			var turn := Basis(Z,-.34+.30*j+rng.randf_range(-.08,.08))
			var top := ring+Vector3(0,-.0145,.0012*j)
			b.cylinder(steel,top+turn*Vector3(0,-.012,0),.0108,.0018,14,turn*Basis(X,PI*.5))
			b.box(steel,top+turn*Vector3(0,-.037,.0009),Vector3(.0066,.032,.0018),turn)
			for m in 4: b.box(steel,top+turn*Vector3(.0042,-.029-.006*m,.0009),Vector3(.0030+.0012*(m%2),.0032,.0016),turn)
		if k in [0,3]:
			# Remote fob. No maker's badge is modelled.
			var turn := Basis(Z,.12)
			b.bbox(dark,ring+turn*Vector3(-.006,-.050,.005),Vector3(.030,.054,.011),turn,Color.WHITE,.004)
			for m in 3: b.bbox(Mats.solid(Color("77756f"),.5),ring+turn*Vector3(-.006,-.038-.012*m,.0108),Vector3(.013,.0062,.0016),turn,Color.WHITE,.0006)


func _entry() -> void:
	# Coir mat with a worn middle, set by loops of slightly different height.
	b.xf = Transform3D(Basis(U,.022),Vector3(3.40,F,13.34))
	b.box(dark,U*.002,Vector3(.92,.004,.56))
	var coir := Mats.solid(Color.WHITE,.98,0.,{"vcol":true})
	for i in 46:
		for j in 28:
			var p := Vector2(-.45+.02*i,-.27+.02*j)
			var tread := exp(-pow(p.x*2.7,2.)-pow(p.y*4.2,2.))
			var rim := absf(p.x) > .415 or absf(p.y) > .235
			var tone := Color("4b3d2f") if rim else Color("806a4b").lerp(Color("594937"),tread)
			var h := .011-.004*tread+rng.randf()*.003
			b.box(coir,Vector3(p.x+rng.randf_range(-.003,.003),h*.5+.002,p.y+rng.randf_range(-.003,.003)),Vector3(.0185,h,.0185),Basis(U,rng.randf()*.7),tone*rng.randf_range(.93,1.06))
	# House slippers left beside the door, never perfectly paired.
	var soles := Mats.solid(Color("cbbfa8"),.85)
	for k in 6:
		var pair := k/2
		var x := 4.64+pair*.30+(k%2)*.112
		b.xf = Transform3D(Basis(U,rng.randf_range(-.16,.16)+(.35 if k==3 else 0.)),Vector3(x,F,13.60-(.05 if k==3 else 0.)))
		var cloth: Material = Mats.pbr("cotton_jersey",.15,[Color("3b4a5e"),Color("8c5b54"),Color("5b5a50")][pair],{"double":true})
		var size: float = [1.,.90,.94][pair]
		var last := []
		for i in 25:
			var a := TAU*i/24.
			var toe := .5+.5*sin(a)
			last.append(Vector3(cos(a)*(.041+.007*toe)*size,0,-sin(a)*.128*size))
		for i in 24:
			var a: Vector3 = last[i]
			var d: Vector3 = last[i+1]
			b.quad(soles,a,d,d+U*.013,a+U*.013,a+d)
			b.tri(cloth,U*.013,a+U*.013,d+U*.013,U)
		for i in 9:
			var a := lerpf(0.,PI,i/9.)
			var c := lerpf(0.,PI,(i+1)/9.)
			for j in 5:
				var hoop := func(q: float,v: float) -> Vector3:
					var z := lerpf(.005,-.118,v)*size
					var wide := (.050-.026*pow(v,5.))*size
					return Vector3(cos(q)*wide,.013+sin(q)*(.044-.024*v)*size,z)
				b.quad(cloth,hoop.call(a,j/5.),hoop.call(c,j/5.),hoop.call(c,(j+1)/5.),hoop.call(a,(j+1)/5.),U)


## Low stand seen through the opening, with two vases and a carved box.
func _stand(p: Vector3) -> void:
	b.xf = Transform3D(Basis.IDENTITY,p)
	var wood := Mats.aged("romantic_veneer",.9,Color("3a2822"),{"contrast":2.2,"normal":.3,"rough":.5,"stains":.18})
	b.collide = true
	b.bbox(wood,U*.432,Vector3(.47,.026,.31),Basis.IDENTITY,Color.WHITE,.005)
	b.collide = false
	b.bbox(wood,U*.392,Vector3(.425,.055,.27),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(wood,U*.120,Vector3(.42,.018,.265),Basis.IDENTITY,Color.WHITE,.003)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			b.bbox(wood,Vector3(s*.205,.21,t*.127),Vector3(.032,.42,.032),Basis.IDENTITY,Color.WHITE,.004)
	var top := .445
	_pot(Mats.solid(Color("33507a"),.20,0.,{"clearcoat":.5}),Vector3(-.13,top,-.03),[Vector2(0,.040),Vector2(.012,.042),Vector2(.055,.060),Vector2(.115,.066),Vector2(.17,.050),Vector2(.205,.028),Vector2(.25,.026),Vector2(.275,.038)])
	_pot(Mats.solid(Color("6b2f27"),.26,0.,{"clearcoat":.4}),Vector3(.055,top,-.055),[Vector2(0,.032),Vector2(.05,.046),Vector2(.10,.049),Vector2(.135,.030),Vector2(.15,.028),Vector2(.158,.034),Vector2(.176,.018),Vector2(.186,.007),Vector2(.194,.0)])
	b.bbox(Mats.oak(),Vector3(.135,top+.032,.045),Vector3(.13,.062,.088),Basis(U,-.2),Color.WHITE,.004)
	b.bbox(brass,Vector3(.135,top+.036,.045)+Basis(U,-.2)*Vector3(0,0,.045),Vector3(.014,.018,.003),Basis(U,-.2),Color.WHITE,.001)
	for k in 5:
		b.bbox(Mats.solid([Color("a89b84"),Color("4c5a58"),Color("7d4a3a"),Color("d1c7b2"),Color("3d4350")][k],.7),Vector3(-.10+.012*(k%3),.137+.017*k,.01),Vector3(.21-.013*(k%3),.015,.15),Basis(U,.05*sin(k*2.7)),Color.WHITE,.001)


## Smooth vessel through a few control radii.
func _pot(m: Material, p: Vector3, profile: Array, segments := 28) -> void:
	var line := []
	for i in profile.size()-1:
		var p0: Vector2 = profile[maxi(0,i-1)]
		var p3: Vector2 = profile[mini(profile.size()-1,i+2)]
		for k in 5: line.append((profile[i] as Vector2).cubic_interpolate(profile[i+1],p0,p3,k/5.))
	line.append(profile[-1])
	for i in line.size()-1:
		b.cylinder(m,p+U*line[i].x,maxf(.0004,line[i].y),maxf(.0001,line[i+1].x-line[i].x),segments,Basis.IDENTITY,Color.WHITE,i==0,true,maxf(.0004,line[i+1].y))


## Corn plant with three canes. Every leaf is an arched, folded blade.
func _dracaena(root: Node3D, p: Vector3) -> void:
	b = MeshBuilder.new()
	b.collide = true
	b.xf = Transform3D(Basis.IDENTITY,p)
	var glaze := Mats.solid(Color("8f8a7d"),.33,0.,{"clearcoat":.3})
	b.cylinder(glaze,Vector3.ZERO,.135,.30,24)
	b.collide = false
	_pot(glaze,Vector3.ZERO,[Vector2(0,.135),Vector2(.02,.142),Vector2(.16,.166),Vector2(.29,.180),Vector2(.305,.190),Vector2(.325,.190),Vector2(.326,.176),Vector2(.300,.170)],36)
	_pot(glaze,Vector3.ZERO,[Vector2(0,.19),Vector2(.004,.205),Vector2(.026,.214),Vector2(.027,.206),Vector2(.012,.196)],36)
	var soil := Mats.solid(Color("2e251e"),1.)
	b.cylinder(soil,U*.27,.170,.024,28)
	for k in 90:
		var a := rng.randf()*TAU
		var r := sqrt(rng.randf())*.158
		b.box(soil if k%4 else white,Vector3(cos(a)*r,.297,sin(a)*r),Vector3.ONE*rng.randf_range(.005,.017),Basis(Vector3(rng.randf(),1,rng.randf()).normalized(),rng.randf()*3.))
	var bark := Mats.solid(Color("8a7453"),.92)
	var leaf := Mats.solid(Color.WHITE,.40,0.,{"vcol":true,"double":true})
	for cane in 3:
		var foot := Vector3([.05,-.06,.012][cane],.28,[-.03,-.012,.065][cane])
		var top := foot+Vector3([.035,-.045,.02][cane],[1.26,.86,.50][cane],[.0,.03,.05][cane])
		var n := int(foot.distance_to(top)/.026)
		for k in n:
			var q := foot.lerp(top,float(k)/n)
			var e := foot.lerp(top,float(k+1)/n)
			b.cylinder(bark,q,.0190-.004*k/n+rng.randf_range(-.0008,.0008),q.distance_to(e),12,Basis.IDENTITY,Color.WHITE,false,true,.0172-.004*k/n)
		for k in 46:
			var t := k/45.
			var yaw := k*2.39996+rng.randf_range(-.2,.2)
			var rise := lerpf(-.25,1.32,pow(t,.8))+rng.randf_range(-.10,.10)
			var length := lerpf(.50,.36,t)*rng.randf_range(.86,1.12)
			var at := top+U*lerpf(-.13,.05,t)
			var out := Vector3(cos(yaw),0,sin(yaw))
			var side := U.cross(out)
			var base := Color("335328").lerp(Color("557a35"),t)*rng.randf_range(.84,1.12)
			var prev := []
			for j in 9:
				var s := j/8.
				var pitch := rise-1.75*s*s*(1.15-.35*t)
				if j > 0: at += (out*cos(pitch)+U*sin(pitch))*length/8.
				var w := .0215*pow(sin(PI*clampf(.12+.88*s,0.,1.)),.62)*(1.-.25*s)
				var up := (U*cos(pitch)-out*sin(pitch)).normalized()
				var row := [at-side*w+up*w*.42,at,at+side*w+up*w*.42]
				var tone := base.lerp(Color("a5a45a"),.16*sin(s*PI))
				if s > .9 and k%3 == 0: tone = Color("7c5b36")
				if j > 0:
					b.quad(leaf,prev[0],prev[1],row[1],row[0],up,tone)
					b.quad(leaf,prev[1],prev[2],row[2],row[1],up,tone*1.06)
				prev = row
	b.commit(root,"TallPlant",true)
