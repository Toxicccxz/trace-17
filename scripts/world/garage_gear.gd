extends RefCounted
## Taped gypsum board, painted block, wiring and the ordinary contents of a
## suburban garage. Testimony only records two cars in here. The storage,
## tools and seasonal gear are an undocumented, plausible filling-in.
const F := .072
const Plan := preload("res://scripts/world/helen_plan.gd")
const Garage := preload("res://scripts/world/helen_garage.gd")
const WEST := Plan.WEST+.004
const EAST := Plan.BAY-.004
const CUT := Plan.NOOK-.12        # passage end wall to the west of this
const END := 7.963                # its face, 40 mm behind the block wall
const TOP := 2.996
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

var b: MeshBuilder
var home: Node3D
var rng := RandomNumberGenerator.new()
const Tone := preload("res://scripts/world/den_tone.gd")
var ash := Tone.aged("romantic_veneer",1.05,Color("a88c68"),{"stains":.55,"contrast":1.7,"normal":.6})
var spruce := Mats.aged("romantic_veneer",.90,Color("c2a27a"),{"stains":.45,"contrast":1.4,"normal":.6})
var block := Tone.aged("brushed_concrete_03",.93,Color("a3a199"),{"stains":.36,"drips":.25,"cracks":.35,"damp":.28,"ground":F,"normal":1.2})
var mortar := Mats.solid(Color("7d7a72"),.92)
var zinc := Mats.solid(Color("a9adab"),.44,.62)
var steel := Mats.solid(Color("7d7f7c"),.46,.58)
var rust := Mats.solid(Color("6d4a35"),.82,.25)
var black := Mats.solid(Color("1c1d1e"),.72)
var rubber := Mats.solid(Color("1f2021"),.86)
var shiny := Mats.solid(Color.WHITE,.42,.05,{"vcol":true})
var flat := Mats.solid(Color.WHITE,.82,0.,{"vcol":true,"double":true})
var milky := Mats.glass(Color(.72,.80,.84,.55),.35)
var handle := Mats.aged("romantic_veneer",.55,Color("c39a62"),{"contrast":1.5,"stains":.4,"normal":.4})


func build(root: Node3D, to: MeshBuilder) -> void:
	home = root
	b = to
	rng.seed = 266
	b.collide = false
	b.uv_rot = false
	_boards()
	_blockwork()
	_wiring()
	# The long-handled tools hang on the hall partition, beside the bonnet.
	b.xf = Transform3D(Basis(UP,-PI*.5),Vector3(Plan.BAY+8.0,0,14.90))
	_garden_rail()
	b.xf = Transform3D.IDENTITY
	_north_floor()
	_west_side()
	_rack_fill()
	_bench_fill()
	_front_corner()
	_floor_dirt()
	b.xf = Transform3D.IDENTITY


# Sheets are quads just proud of the structural walls. a and c are the ends
# on the floor plan, spans hold [from, to, bottom, top] along that line.
func _sheet(a: Vector2, c: Vector2, n: Vector3, spans: Array, joint: float, splash := 1.) -> void:
	var length := a.distance_to(c)
	var low := 9.
	for s: Array in spans: low = minf(low,s[2])
	var mat := Mats.shader_mat("res://shaders/garage_board.gdshader",{
		"paper_map":Mats.tex(Mats.TEX % ["beige_wall_001","beige_wall_001","diff"]),
		"paper_nor":Mats.tex(Mats.TEX % ["beige_wall_001","beige_wall_001","nor_gl"]),
		"weather":Mats.tex("res://assets/wear/weather.png"),
		"extents":Vector4(0.,length,low-1.,TOP),"course":Vector2(1.22,joint),"splash":splash})
	var dir := Vector3(c.x-a.x,0,c.y-a.y)/length
	var o := Vector3(a.x,0,a.y)
	for s: Array in spans:
		b.quad(mat,o+dir*s[0]+UP*s[2],o+dir*s[1]+UP*s[2],o+dir*s[1]+UP*s[3],o+dir*s[0]+UP*s[3],n,Color.WHITE,
			PackedVector2Array([Vector2(s[0],s[2]),Vector2(s[1],s[2]),Vector2(s[1],s[3]),Vector2(s[0],s[3])]))


func _boards() -> void:
	var piers := []
	var last := EAST
	for i in [1,0]:
		var x: float = Plan.GARAGES[i]
		piers.append([EAST-last,EAST-x-Plan.LEAF*.5,F,Plan.LIFT+.01])
		last = x-Plan.LEAF*.5
	piers.append([EAST-last,EAST-WEST,F,Plan.LIFT+.01])
	piers.append([0.,EAST-WEST,Plan.LIFT+.01,TOP])
	_sheet(Vector2(CUT,8.004),Vector2(EAST,8.004),Z,[[0.,EAST-CUT,1.13,TOP]],.556)
	_sheet(Vector2(WEST,13.79),Vector2(WEST,END),X,[[0.,13.79-END,.276,TOP]],.556)
	_sheet(Vector2(WEST,END),Vector2(CUT,END),Z,[[0.,.042,F,TOP],[.042,1.100,2.213,TOP],[1.100,CUT-WEST,F,TOP]],.60)
	_sheet(Vector2(EAST,8.004),Vector2(EAST,13.79),-X,[[0.,5.786,.246,TOP]],.60)
	_sheet(Vector2(EAST,13.794),Vector2(WEST,13.794),-Z,piers,.60)
	# Ceiling: board lengths run across the joists.
	var mat := Mats.shader_mat("res://shaders/garage_board.gdshader",{
		"paper_map":Mats.tex(Mats.TEX % ["beige_wall_001","beige_wall_001","diff"]),
		"paper_nor":Mats.tex(Mats.TEX % ["beige_wall_001","beige_wall_001","nor_gl"]),
		"weather":Mats.tex("res://assets/wear/weather.png"),
		"extents":Vector4(WEST,EAST,7.0,13.79),"course":Vector2(1.22,8.62),"splash":0.,
		"paper":Color("c3beb0")})
	b.quad(mat,Vector3(WEST,TOP,END),Vector3(EAST,TOP,END),Vector3(EAST,TOP,13.79),Vector3(WEST,TOP,13.79),-UP,Color.WHITE,
		PackedVector2Array([Vector2(WEST,END),Vector2(EAST,END),Vector2(EAST,13.79),Vector2(WEST,13.79)]))


func _blockwork() -> void:
	# Three courses of 190 mm block above the poured stem wall.
	b.box(mortar,Vector3((CUT+EAST)*.5,.79,8.030),Vector3(EAST-CUT,.672,.030))
	for row in 3:
		var y := .566+.2235*row
		var x := CUT+.004+(.203 if row%2 else 0.)
		if row%2: b.bbox(block,Vector3(CUT+.100,y,8.036),Vector3(.190,.212,.034),Basis.IDENTITY,Color.WHITE,.003)
		while x < EAST-.01:
			var end := minf(x+.396,EAST)
			if end-x>.06:
				b.bbox(block,Vector3((x+end)*.5,y+.0008*sin(x*19.),8.0365+.0012*sin(x*7.+row)),Vector3(end-x,.212,.034),
					Basis(Z,.002*sin(x*23.+row)),Color.WHITE,.0035)
			x += .406
	b.bbox(spruce,Vector3((CUT+EAST)*.5,1.139,8.030),Vector3(EAST-CUT,.038,.052),Basis.IDENTITY,Color.WHITE,.002)


func _tube(points: Array, r: float, mat: Material, col := Color.WHITE, segs := 7, step := .03) -> void:
	var last: Vector3 = points[0]
	for i in points.size()-1:
		var p0: Vector3 = points[maxi(i-1,0)]
		var p1: Vector3 = points[i]
		var p2: Vector3 = points[i+1]
		var p3: Vector3 = points[mini(i+2,points.size()-1)]
		var n := clampi(int(p1.distance_to(p2)/step),2,26)
		for k in range(1,n+1):
			var q := p1.cubic_interpolate(p2,p0,p3,float(k)/n)
			var v := q-last
			if v.length()<.0005: continue
			b.cylinder(mat,last-v*.05,r,v.length()*1.10,segs,Basis(Quaternion(UP,v.normalized())),col,false)
			last = q


func _clip(p: Vector3, n: Vector3) -> void:
	b.bbox(zinc,p+n*.006,Vector3(.030,.013,.020),Basis.looking_at(-n,UP) if absf(n.y)<.9 else Basis.IDENTITY,Color.WHITE,.002)


func _wiring() -> void:
	# White two-wire cable clipped to the board, junction boxes and a low
	# voltage pair to each door opener.
	var jacket := Mats.solid(Color("cfccc0"),.6)
	var bell := Mats.solid(Color("b9b1a0"),.6)
	var y := TOP-.008
	_tube([Vector3(-.12,2.60,8.018),Vector3(-.12,2.92,8.018),Vector3(-.10,y,8.08),Vector3(.18,y,8.45),Vector3(.33,y,8.60)],.0052,jacket)
	_tube([Vector3(.33,y,9.62),Vector3(.28,y,10.2),Vector3(-.70,y,10.72),Vector3(-.86,y,11.12)],.0052,jacket)
	_tube([Vector3(.22,y,9.62),Vector3(-.5,y,9.72),Vector3(-1.6,y,9.96),Vector3(-2.04,y,9.80)],.0052,jacket)
	_tube([Vector3(-.86,y,12.22),Vector3(-.83,y,12.9),Vector3(-.80,y,13.55),Vector3(-.795,2.93,13.76),Vector3(-.795,1.36,13.782)],.0052,jacket)
	for p: Vector3 in [Vector3(.33,TOP-.016,9.70),Vector3(-.42,TOP-.016,10.58)]:
		b.bbox(zinc,p,Vector3(.104,.032,.104),Basis.IDENTITY,Color.WHITE,.006)
		b.cylinder(steel,p-UP*.018,.004,.003,8)
	b.bbox(Mats.solid(Color("d8d2c0"),.5),Vector3(-.795,1.29,13.778),Vector3(.074,.118,.014),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(jacket,Vector3(-.795,1.29,13.767),Vector3(.014,.030,.012),Basis(X,.3),Color.WHITE,.002)
	for i in 5:
		_clip(Vector3(-1.56+.36*i,TOP,9.94-.052*i),-UP)
	for x: float in Plan.GARAGES:
		_tube([Vector3(x+.11,2.74,10.16),Vector3(x+.14,2.92,10.02),Vector3(x+.13,y,9.86),Vector3(x+.6,y,9.2),Vector3(x+.62,y,8.06),Vector3(x+.62,2.80,8.014 if x>0. else END+.01)],.0022,bell,Color.WHITE,5)
		# Emergency release instructions and lamp lens on the opener.
		b.bbox(milky,Vector3(x,2.700,10.625),Vector3(.24,.10,.045),Basis.IDENTITY,Color.WHITE,.012)
		b.box(flat,Vector3(x+.10,2.628,10.45),Vector3(.090,.001,.12),Basis.IDENTITY,Color("d9d4be"))
	# Breaker-style disconnect near the vestibule corner.
	b.bbox(steel,Vector3(-.62,1.62,8.045),Vector3(.21,.31,.080),Basis.IDENTITY,Color.WHITE,.005)
	b.bbox(zinc,Vector3(-.62,1.62,8.088),Vector3(.19,.28,.006),Basis.IDENTITY,Color.WHITE,.002)
	b.bbox(black,Vector3(-.555,1.62,8.095),Vector3(.018,.045,.012),Basis.IDENTITY,Color.WHITE,.002)
	b.box(flat,Vector3(-.64,1.71,8.0918),Vector3(.075,.050,.0006),Basis.IDENTITY,Color("c9b14b"))


# Tapered shaft with a slight bow and a dark, handled middle.
func _shaft(a: Vector3, c: Vector3, r := .0145) -> void:
	var v := c-a
	b.cylinder(handle,a,r,v.length(),14,Basis(Quaternion(UP,v.normalized())),Color.WHITE,true,true,r*.86)


func _hook(p: Vector3) -> void:
	b.bbox(zinc,p+Z*.005,Vector3(.024,.060,.004),Basis.IDENTITY,Color.WHITE,.001)
	for i in 5:
		var a := -PI*.5+PI*i/5.
		var c := -PI*.5+PI*(i+1)/5.
		b.beam(zinc,p+Vector3(0,-.012+sin(a)*.018+.018-.024,.030+cos(a)*.0+.022*(i/5.)),p+Vector3(0,-.012+sin(c)*.018+.018-.024,.030+.022*((i+1)/5.)),.005,.005)
	b.beam(zinc,p+Vector3(0,-.024,.004),p+Vector3(0,-.024,.032),.005,.005)


func _garden_rail() -> void:
	var y := 1.93
	b.bbox(spruce,Vector3(-4.985,y,8.022),Vector3(2.18,.089,.036),Basis.IDENTITY,Color.WHITE,.002)
	for i in 6: b.cylinder(steel,Vector3(-6.0+.406*i,y+.012*sin(i*3.),8.040),.0045,.002,8,Basis(X,PI*.5))
	for i in 7: _hook(Vector3(-5.96+.32*i,y,8.040))
	var z := 8.085
	# Leaf rake: fan of flat bamboo-coloured tines, head up.
	var p := Vector3(-5.96,y-.03,z)
	_shaft(p+Vector3(.02,-1.36,.03),p+Vector3(0,.02,0))
	for i in 19:
		var a := (i-9)*.072
		var tip := p+Vector3(sin(a)*.44,.02+cos(a)*.44,0)
		b.beam(shiny,p+UP*.02,tip,.0065,.0018,Color("4c6b4a"))
		b.beam(shiny,tip,tip+Vector3(sin(a)*.012,.012,.036),.0065,.0018,Color("4c6b4a"))
	for h: float in [.16,.29]:
		for i in 18:
			var a := (i-9)*.072
			b.beam(shiny,p+Vector3(sin(a)*h,.02+cos(a)*h,.003),p+Vector3(sin(a+.072)*h,.02+cos(a+.072)*h,.003),.007,.002,Color("3d573c"))
	# Round-nosed shovel, blade down.
	p = Vector3(-5.64,y-.02,z)
	_shaft(p+Vector3(.01,-1.05,.01),p+Vector3(0,.03,0),.017)
	_blade(p+Vector3(.01,-1.03,.012),.215,.285,true,rust)
	# Snow shovel, wide ribbed scoop, D grip.
	p = Vector3(-5.31,y-.02,z)
	_shaft(p+Vector3(0,-.98,.02),p+Vector3(0,.02,0),.0155)
	for j in 10:
		for i in 12:
			var g := []
			for o: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var u := (i+o.x)/12.-.5
				var v := (j+o.y)/10.
				g.append(p+Vector3(u*.46,-.93-.34*v,.030+.085*(1.-pow(1.-v,2.))-.05*cos(u*PI)*v+(.004 if (i+int(o.x))%2 else 0.)))
			b.quad(flat,g[0],g[1],g[2],g[3],Z,Color("2f5577").darkened(.05*(i%2)))
	b.beam(zinc,p+Vector3(-.23,-1.271,.062),p+Vector3(.23,-1.271,.062),.018,.004)
	for s: float in [-1.,1.]: b.beam(shiny,p+Vector3(0,.0,0),p+Vector3(s*.055,.09,0),.016,.018,Color("1f2224"))
	b.beam(shiny,p+Vector3(-.055,.09,0),p+Vector3(.055,.09,0),.022,.022,Color("1f2224"))
	# Corn broom with stitched bristle.
	p = Vector3(-4.99,y-.02,z)
	_shaft(p+Vector3(.012,-.96,.0),p+Vector3(0,.02,0),.0125)
	for i in 130:
		var u := rng.randf_range(-1.,1.)
		var w := rng.randf_range(-1.,1.)
		b.beam(flat,p+Vector3(.012+u*.024,-.93,w*.016),p+Vector3(.012+u*.150+.01*rng.randf(),-1.27-.030*rng.randf(),w*.030),.0032,.0024,Color("a98a4c").darkened(.32*rng.randf()))
	for h: float in [-1.02,-1.055,-1.09]: b.bbox(shiny,p+Vector3(.012,h,0),Vector3(.115-(h+1.02)*.55,.006,.045),Basis.IDENTITY,Color("8f2f2a"),.002)
	# Garden fork and hoe.
	p = Vector3(-4.68,y-.02,z)
	_shaft(p+Vector3(0,-.84,0),p+Vector3(0,.0,0),.017)
	b.beam(rust,p+Vector3(-.085,-.90,0),p+Vector3(.085,-.90,0),.018,.014)
	b.beam(rust,p+Vector3(0,-.82,0),p+Vector3(0,-.90,0),.022,.022)
	for i in 4: b.beam(rust,p+Vector3(-.079+.0527*i,-.90,0),p+Vector3(-.079+.0527*i,-1.19,.018),.010,.008)
	for s: float in [-1.,1.]: b.beam(handle,p,p+Vector3(s*.05,.085,0),.014,.018)
	b.beam(handle,p+Vector3(-.055,.085,0),p+Vector3(.055,.085,0),.022,.024)
	p = Vector3(-4.36,y-.02,z)
	_shaft(p+Vector3(.03,-1.32,0),p+Vector3(0,.03,0),.0135)
	b.beam(rust,p+Vector3(.03,-1.31,0),p+Vector3(.032,-1.37,.05),.010,.010)
	b.bbox(rust,p+Vector3(.032,-1.385,.055),Vector3(.155,.085,.004),Basis(X,.5),Color.WHITE,.001)
	# Orange extension lead and a coiled air line share the last hooks.
	_coil(Vector3(-4.04,y-.21,8.092),.165,.0052,11,Mats.solid(Color("c45a21"),.55),.052)
	# Hose hanger on the board further along with a green garden hose.
	_coil(Vector3(-3.985,1.36,8.115),.215,.0105,9,Mats.solid(Color("35543c"),.48),.115)
	b.bbox(zinc,Vector3(-3.985,1.545,8.060),Vector3(.20,.05,.11),Basis.IDENTITY,Color.WHITE,.008)
	# Upper shelf on pressed brackets with paint, jars and a wicker basket.
	b.bbox(ash,Vector3(-5.02,2.265,8.155),Vector3(2.30,.022,.29),Basis.IDENTITY,Color.WHITE,.002)
	for x: float in [-6.02,-5.02,-4.02]:
		b.bbox(zinc,Vector3(x,2.165,8.010),Vector3(.024,.18,.004)); b.bbox(zinc,Vector3(x,2.251,8.14),Vector3(.024,.004,.25))
		b.beam(zinc,Vector3(x,2.09,8.014),Vector3(x,2.248,8.25),.018,.004)
	var at := Vector3(-6.03,2.276,8.16)
	for i in 6:
		_paint_can(at+X*(.185*i)+Z*(.03*sin(i*2.)),.083 if i%3 else .064,.19 if i%3 else .145,[Color("b9b2a2"),Color("8fa1a6"),Color("c9c3ae"),Color("9c5a40"),Color("7c8b6b"),Color("cfc7b4")][i])
	_paint_can(at+Vector3(.095,.191,.02),.083,.19,Color("b8b19f"))
	_box(at+Vector3(1.19,.075,.0),Vector3(.27,.15,.20),.07,Color("a98a60"))
	_box(at+Vector3(1.20,.192,.01),Vector3(.22,.085,.17),-.05,Color("8d9396"))
	for i in 5: _jar(at+Vector3(1.44+.088*i,.0,.02*sin(i*4.)),.036,.10+.012*(i%2),i)
	b.bbox(shiny,at+Vector3(1.96,.075,0),Vector3(.21,.15,.19),Basis(UP,.1),Color("8a7450"),.012)


func _blade(p: Vector3, w: float, h: float, pointed: bool, mat: Material) -> void:
	const N := 10
	for j in N:
		for i in N:
			var g := []
			for o: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var u := (i+o.x)/N*2.-1.
				var v := (j+o.y)/N
				var half := w*.5*(sqrt(maxf(0.,1.-pow(maxf(0.,(v-.45)/.55),2.2))) if pointed else 1.)
				g.append(p+Vector3(u*half,-h*v,.026*u*u+.018*sin(v*PI*.8)))
			b.quad(mat,g[0],g[1],g[2],g[3],Z)
			b.quad(mat,g[0]-Z*.002,g[1]-Z*.002,g[2]-Z*.002,g[3]-Z*.002,-Z)
	b.cylinder(mat,p-UP*.05,.012,.13,12,Basis.IDENTITY,Color.WHITE,true,true,.019)


func _coil(c: Vector3, r: float, wire: float, turns: int, mat: Material, depth: float) -> void:
	var pts := []
	var n := turns*18
	for i in n+1:
		var a := TAU*i/18.
		var t := i/float(n)
		var rr := r*(1.+.045*sin(i*.37)+.03*sin(i*1.1))
		pts.append(c+Vector3(cos(a)*rr,sin(a)*rr*1.10-.012*sin(t*9.),(t-.5)*depth+.012*sin(i*.21)))
	var last: Vector3 = pts[0]
	for i in range(1,pts.size()):
		var v: Vector3 = pts[i]-last
		b.cylinder(mat,last-v*.05,wire,v.length()*1.1,7,Basis(Quaternion(UP,v.normalized())),Color.WHITE,false)
		last = pts[i]
	_tube([last,last+Vector3(.03,-.12,.01),last+Vector3(-.02,-.26,.01)],wire,mat)


func _box(p: Vector3, size: Vector3, yaw: float, col: Color) -> void:
	var t := Basis(UP,yaw)
	b.bbox(flat,p,size,t,col,.002)
	b.box(flat,p+UP*(size.y*.5+.0003),Vector3(size.x*1.0,.0006,.048),t,Color("b79f73"))
	b.box(flat,p+t*Vector3(0,size.y*.32,size.z*.5+.0004),Vector3(.048,size.y*.36,.0006),t,Color("b79f73"))
	b.box(flat,p+t*Vector3(-size.x*.24,-size.y*.1,size.z*.5+.0004),Vector3(size.x*.34,size.y*.30,.0006),t,Color("d8d3c4"))


func _paint_can(p: Vector3, r: float, h: float, col: Color) -> void:
	b.cylinder(zinc,p,r,h,28)
	b.cylinder(flat,p+UP*h*.12,r*1.004,h*.72,28,Basis.IDENTITY,Color("d6d1c3") if rng.randf()<.5 else col.lerp(Color("5b6b78"),.6),false)
	b.box(flat,p+Vector3(0,h*.46,r*1.0),Vector3(r*.9,h*.34,.002),Basis.IDENTITY,col)
	b.cylinder(steel,p+UP*(h-.006),r*1.03,.006,28)
	b.cylinder(black,p+UP*h,r*.90,.0008,24)
	b.cylinder(zinc,p+UP*h,r*.80,.0014,24)
	# Dried run of the colour inside.
	for i in 3:
		var a := .9+i*.42+rng.randf()*.2
		var l := h*rng.randf_range(.15,.65)
		b.bbox(shiny,p+Vector3(cos(a)*r*1.005,h-l*.5,sin(a)*r*1.005),Vector3(.009+.006*rng.randf(),l,.003),Basis(UP,PI*.5-a),col,.001)
	for i in 10:
		var a := PI*i/10.
		var c := PI*(i+1)/10.
		b.beam(zinc,p+Vector3(cos(a)*r*1.06,h*.82-sin(a)*r*.9,sin(a)*.012+r*.25),p+Vector3(cos(c)*r*1.06,h*.82-sin(c)*r*.9,sin(c)*.012+r*.25),.0024,.0024)


func _jar(p: Vector3, r: float, h: float, kind: int) -> void:
	b.cylinder(milky,p,r,h,18)
	b.cylinder([rust,steel,shiny][kind%3],p+UP*.004,r*.9,h*(.35+.1*(kind%4)),14,Basis.IDENTITY,Color("8f7a4a"))
	b.cylinder(shiny,p+UP*h,r*.95,.014,20,Basis.IDENTITY,[Color("9a3b2f"),Color("c9c4b4"),Color("2f4a63")][kind%3])


func _jug(p: Vector3, yaw: float, col: Color, tag: Color) -> void:
	var t := Basis(UP,yaw)
	b.bbox(shiny,p+UP*.105,Vector3(.150,.210,.105),t,col,.022)
	b.bbox(shiny,p+t*Vector3(-.022,.228,0),Vector3(.090,.050,.070),t,col,.018)
	b.cylinder(shiny,p+t*Vector3(-.036,.245,0),.020,.034,16,t,Color("d9d6cc"))
	b.beam(shiny,p+t*Vector3(-.012,.255,0),p+t*Vector3(.055,.235,0),.020,.016,col)
	b.beam(shiny,p+t*Vector3(.055,.240,0),p+t*Vector3(.066,.185,0),.020,.016,col)
	b.box(flat,p+t*Vector3(0,.092,.0531),Vector3(.108,.110,.0008),t,tag)
	b.box(flat,p+t*Vector3(0,.118,.0537),Vector3(.082,.026,.0006),t,Color("e2dfd4"))


func _bucket(p: Vector3, r: float, h: float, col: Color) -> void:
	b.cylinder(shiny,p,r*.84,h,30,Basis.IDENTITY,col,true,true,r)
	b.cylinder(black,p+UP*(h-.001),r*.95,.0014,26)
	for y: float in [.80,.88,.985]: b.cylinder(shiny,p+UP*h*y,r*(.84+.16*y)+.006,.007,30,Basis.IDENTITY,col)
	for i in 12:
		var a := PI*i/12.
		var c := PI*(i+1)/12.
		b.beam(zinc,p+Vector3(cos(a)*r*1.05,h*.84-sin(a)*r*.75,r*.35+sin(a)*r*.72),p+Vector3(cos(c)*r*1.05,h*.84-sin(c)*r*.75,r*.35+sin(c)*r*.72),.0032,.0032)


# Slumped plastic sack: superellipse rings with creased sides.
func _sack(p: Vector3, size: Vector3, yaw: float, col: Color, band: Color) -> void:
	var t := Basis(UP,yaw)
	const N := 30
	const M := 12
	var rows := []
	for j in M+1:
		var v := j/float(M)
		var row := []
		var s := pow(sin(PI*clampf(.06+.88*v,0.,1.)),.33)
		for i in N:
			var a := TAU*i/N
			var d := Vector2(cos(a),sin(a))
			d /= pow(pow(absf(d.x),3.4)+pow(absf(d.y),3.4),1./3.4)
			var f := s*(1.+.035*sin(a*5.+v*9.)+.022*sin(a*13.-v*17.))
			row.append(p+t*Vector3(d.x*size.x*.5*f,v*size.y*(1.-.05*cos(a*2.)),d.y*size.z*.5*f))
		rows.append(row)
	for j in M:
		for i in N:
			var k := (i+1)%N
			var n: Vector3 = (rows[j][k]-rows[j][i]).cross(rows[j+1][i]-rows[j][i])
			var mid: Vector3 = (rows[j][i]+rows[j+1][k])*.5-p
			if n.dot(Vector3(mid.x,0,mid.z))<0.: n = -n
			var tone := band if j in [4,5,6,7] and (i<13 and i>1) else col
			b.quad(shiny,rows[j][i],rows[j][k],rows[j+1][k],rows[j+1][i],n,tone)
	b.bbox(flat,p+t*Vector3(0,size.y*1.0,0),Vector3(size.x*.62,.05,.012),t*Basis(Z,.05),col,.004)


func _block_body(p: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.position = p
	body.add_child(cs)
	home.add_child(body)


func _north_floor() -> void:
	# Salt, washer fluid and a bucket in the gap between the passage wall and
	# the spare wheels. The way from the door to the cars stays open.
	_sack(Vector3(-.80,F,8.18),Vector3(.36,.52,.20),.08,Color("c9cfd2"),Color("2d5b8c"))
	for i in 2: _jug(Vector3(-1.12-.18*i,F,8.05+.02*i),.12*sin(i*2.),Color("3a6fa0") if i<1 else Color("d3cfc2"),Color("d8d2b8") if i<1 else Color("a43a30"))
	_block_body(Vector3(-.80,F+.25,8.18),Vector3(.38,.50,.24))
	# On the lowest board of the rack: buckets and the red petrol can.
	var y := F+.150
	_bucket(Vector3(Garage.RACK.x+.05,y+.456*1.,8.42),.130,.24,Color("b85a26"))


func _tyre(at: Transform3D, alloy: bool) -> void:
	var prev := b.xf
	b.xf = at
	# Cross-section radius and height for one half, mirrored about the centre.
	var prof := [Vector2(.205,.018),Vector2(.214,.010),Vector2(.250,.0),Vector2(.286,.006),Vector2(.309,.022),Vector2(.318,.036),Vector2(.3185,.098)]
	for i in range(1,prof.size()):
		var a: Vector2 = prof[i-1]
		var c: Vector2 = prof[i]
		for flip in 2:
			for k in 44:
				var t0 := TAU*k/44.
				var t1 := TAU*(k+1)/44.
				var ya := a.y if flip==0 else .196-a.y
				var yc := c.y if flip==0 else .196-c.y
				var n := Vector3(c.y-a.y,-(c.x-a.x),0).normalized()
				if flip: n.y = -n.y
				var n0 := Vector3(cos(t0)*n.x,n.y,sin(t0)*n.x)
				var n1 := Vector3(cos(t1)*n.x,n.y,sin(t1)*n.x)
				b.quad(rubber,Vector3(cos(t0)*a.x,ya,sin(t0)*a.x),Vector3(cos(t1)*a.x,ya,sin(t1)*a.x),Vector3(cos(t1)*c.x,yc,sin(t1)*c.x),Vector3(cos(t0)*c.x,yc,sin(t0)*c.x),n0+n1,Color.WHITE,PackedVector2Array(),PackedVector2Array(),[n0,n1,n1,n0])
	# Tread blocks: shoulders and two centre ribs with sipes between.
	for k in 54:
		var a := TAU*k/54.
		var d := Vector3(cos(a),0,sin(a))
		var turn := Basis(UP,-a)
		for q: Vector2 in [Vector2(.040,.026),Vector2(.156,.026),Vector2(.076,.030),Vector2(.120,.030)]:
			var skew := .20 if q.x<.098 else -.20
			b.box(rubber,d*.3225+UP*q.x,Vector3(.0105,q.y,.0268),turn*Basis(X,skew))
	for y: float in [.0045,.1915]:
		for r: float in [.292,.268,.232]: _ring_line(r,y,.0016)
	# Rim with a deep dish and either pressed holes or five spokes.
	b.cylinder(steel,UP*.020,.205,.150,36,Basis.IDENTITY,Color.WHITE,false,true,.205)
	b.cylinder(zinc if alloy else steel,UP*.150,.206,.028,36,Basis.IDENTITY,Color.WHITE,false,true,.212)
	b.cylinder(steel if not alloy else black,UP*.118,.200,.006,36)
	if alloy:
		for i in 5:
			var a := TAU*i/5.
			b.bbox(zinc,Vector3(cos(a)*.108,.146,sin(a)*.108),Vector3(.196,.026,.046),Basis(UP,-a),Color.WHITE,.010)
		b.cylinder(zinc,UP*.120,.062,.040,28,Basis.IDENTITY,Color.WHITE,true,true,.054)
	else:
		b.cylinder(steel,UP*.124,.158,.026,32,Basis.IDENTITY,Color.WHITE,true,true,.140)
		b.cylinder(steel,UP*.150,.074,.014,28,Basis.IDENTITY,Color.WHITE,true,true,.066)
		for i in 10:
			var a := TAU*i/10.
			b.cylinder(black,Vector3(cos(a)*.113,.1502,sin(a)*.113),.0165,.001,16)
	for i in 5:
		var a := TAU*(i+.5)/5.
		b.cylinder(black,Vector3(cos(a)*.052,.1645,sin(a)*.052),.0085,.0012,12)
	b.cylinder(black,UP*.1642,.028,.001,18)
	b.xf = prev


func _ring_line(r: float, y: float, w: float) -> void:
	for k in 40:
		var a := TAU*k/40.
		var c := TAU*(k+1)/40.
		b.beam(rubber,Vector3(cos(a)*r,y,sin(a)*r),Vector3(cos(c)*r,y,sin(c)*r),w*2.,w*2.)


func _west_side() -> void:
	# Mounted winter set, stored flat as four, chalk-marked on the top tyre.
	for j in 4:
		_tyre(Transform3D(Basis(UP,.4+j*1.3),Vector3(-.26+.006*sin(j*3.),F+.197*j,8.36+.007*cos(j*2.))),false)
	for s: Array in [[-.012,.262,.03,.004],[.0,.249,.004,.03],[.022,.262,.004,.036],[.034,.246,.026,.004]]:
		b.box(flat,Vector3(-.26+s[0],F+.197*3+.1965,8.36+s[1]),Vector3(s[2],.0008,s[3]),Basis.IDENTITY,Color("d5d3c8"))
	# Studs left on show where a sheet was never replaced beside the ladder.
	var x := WEST+.004
	for z: float in [9.35,9.756,10.162]:
		b.bbox(spruce,Vector3(x+.012,1.64,z),Vector3(.024,2.70,.038),Basis.IDENTITY,Color.WHITE,.002)
	b.bbox(spruce,Vector3(x+.013,1.955,9.756),Vector3(.026,.089,.90),Basis.IDENTITY,Color.WHITE,.002)
	for z: float in [9.42,9.62,9.90,10.10]:
		b.beam(zinc,Vector3(x+.026,1.955,z),Vector3(x+.085,1.965,z),.006,.006)
		b.beam(zinc,Vector3(x+.085,1.965,z),Vector3(x+.092,2.0,z),.006,.006)
	# Two snow brushes, a level and a folded tarpaulin hang from the nails.
	_west_brush(Vector3(x+.060,1.93,9.42))
	_west_brush(Vector3(x+.060,1.91,9.62))
	b.bbox(shiny,Vector3(x+.052,1.61,9.90),Vector3(.022,.66,.055),Basis.IDENTITY,Color("b58f2a"),.003)
	b.bbox(milky,Vector3(x+.065,1.61,9.90),Vector3(.004,.030,.036))
	b.bbox(flat,Vector3(x+.075,1.76,10.10),Vector3(.075,.36,.15),Basis(X,.04),Color("2c5a80"),.024)
	for y: float in [1.67,1.84]: b.bbox(flat,Vector3(x+.075,y,10.10),Vector3(.082,.008,.158),Basis.IDENTITY,Color("c9b98f"),.002)
	# Lawn chairs folded on the floor below, webbed seats outward.
	for i in 2:
		var o := Vector3(WEST+.030+.045*i,F,9.80+.05*i)
		for s: float in [-1.,1.]: b.beam(zinc,o+Vector3(.02,0,s*.27),o+Vector3(-.015,.98,s*.27),.018,.018)
		for y: float in [.06,.50,.96]: b.beam(zinc,o+Vector3(.02-.035*y,y,-.27),o+Vector3(.02-.035*y,y,.27),.018,.018)
		for k in 7: b.box(flat,o+Vector3(.022-.035*(.12+.055*k),.10+.056*k*1.1,0),Vector3(.002,.045,.53),Basis.IDENTITY,Color("4e7f63") if k%2 else Color("d2cdbb"))
		for k in 7: b.box(flat,o+Vector3(.005,.55+.056*k,0),Vector3(.002,.045,.53),Basis.IDENTITY,Color("4e7f63") if k%2 else Color("d2cdbb"))
		for k in 6: b.box(flat,o+Vector3(.013,.52,-.22+.088*k),Vector3(.0024,.86,.046),Basis(Z,.035),Color("d2cdbb").darkened(.05*(k%2)))


func _west_brush(p: Vector3) -> void:
	b.beam(shiny,p,p-UP*.62,.018,.020,Color("8a2f2a"))
	b.bbox(shiny,p-UP*.70,Vector3(.020,.17,.026),Basis.IDENTITY,Color("23262a"),.003)
	for i in 60: b.beam(flat,p+Vector3(.0,-.62-.0026*i,.012),p+Vector3(.006*rng.randf(),-.62-.0026*i,.062+.006*rng.randf()),.0022,.0022,Color("c6c2b2").darkened(.4*rng.randf()))
	b.bbox(shiny,p+Vector3(0,.03,0),Vector3(.012,.07,.105),Basis.IDENTITY,Color("3f7ba6"),.002)


func _rack_fill() -> void:
	var rack := Garage.RACK
	# Small stuff squeezed around the bins and stacked on the top board.
	var y := .147+.456+rack.y
	b.bbox(shiny,Vector3(rack.x+.33,y+.075,8.45),Vector3(.30,.15,.20),Basis(UP,.08),Color("a4641f"),.012)
	b.bbox(black,Vector3(rack.x+.33,y+.162,8.45),Vector3(.16,.022,.03),Basis(UP,.08),Color.WHITE,.006)
	for s: float in [-.09,.09]: b.bbox(zinc,Vector3(rack.x+.33+s,y+.10,8.556),Vector3(.022,.042,.008),Basis(UP,.08),Color.WHITE,.002)
	for i in 4: _spray(Vector3(rack.x+.535,y,8.28+.072*i),[Color("2f4c6e"),Color("8d2a25"),Color("b9b5a8"),Color("38503a")][i])
	var t := .147+.456*4+rack.y
	b.bbox(shiny,Vector3(rack.x-.40,t+.13,8.40),Vector3(.44,.24,.31),Basis(UP,.05),Color("a5362c"),.016)
	b.bbox(shiny,Vector3(rack.x-.40,t+.275,8.40),Vector3(.46,.050,.33),Basis(UP,.05),Color("d4d0c5"),.014)
	b.beam(shiny,Vector3(rack.x-.61,t+.22,8.565),Vector3(rack.x-.19,t+.22,8.545),.016,.02,Color("d4d0c5"))
	for i in 9:
		var r := .115-.011*i
		_spiral_roll(Vector3(rack.x-.01,t+.118,8.22),r,Color("3e5846") if i%2 else Color("6a7a55"))
	_box(Vector3(rack.x+.36,t+.12,8.40),Vector3(.42,.24,.33),-.06,Color("a48155"))
	_box(Vector3(rack.x+.33,t+.300,8.42),Vector3(.33,.115,.24),.10,Color("8f8c80"))
	for i in 5: b.bbox(flat,Vector3(rack.x+.012*sin(i*3.),t+.012+.021*i,8.60),Vector3(.24,.018,.09),Basis(UP,.05*sin(i*2.)),[Color("5c6a74"),Color("bfb8a4"),Color("7e3b30"),Color("3c4a3c"),Color("c4ab62")][i],.001)
	# Dangling strap and a trouble light on a hook at the end of the rack.
	_tube([Vector3(rack.x-.66,1.92,8.70),Vector3(rack.x-.682,1.55,8.72),Vector3(rack.x-.672,1.30,8.71),Vector3(rack.x-.677,1.18,8.73)],.0045,Mats.solid(Color("b5a12c"),.55))
	b.cylinder(shiny,Vector3(rack.x-.677,1.01,8.73),.018,.17,16,Basis.IDENTITY,Color("c47a22"))
	for i in 8:
		var a := TAU*i/8.
		b.beam(zinc,Vector3(rack.x-.677+cos(a)*.018,1.01,8.73+sin(a)*.018),Vector3(rack.x-.677+cos(a)*.034,.92,8.73+sin(a)*.034),.0022,.0022)
		b.beam(zinc,Vector3(rack.x-.677+cos(a)*.034,.92,8.73+sin(a)*.034),Vector3(rack.x-.677,.83,8.73),.0022,.0022)


func _spiral_roll(c: Vector3, r: float, col: Color) -> void:
	for i in 22:
		var a := TAU*i/22.
		var e := TAU*(i+1)/22.
		b.quad(flat,c+Vector3(cos(a)*r,sin(a)*r,.40),c+Vector3(cos(e)*r,sin(e)*r,.40),c+Vector3(cos(e)*(r-.0105),sin(e)*(r-.0105),.398),c+Vector3(cos(a)*(r-.0105),sin(a)*(r-.0105),.398),Z,col)
		if r>.11: b.quad(flat,c+Vector3(cos(a)*r,sin(a)*r,0),c+Vector3(cos(e)*r,sin(e)*r,0),c+Vector3(cos(e)*r,sin(e)*r,.40),c+Vector3(cos(a)*r,sin(a)*r,.40),Vector3(cos(a),sin(a),0),col)


func _spray(p: Vector3, col: Color) -> void:
	b.cylinder(shiny,p,.029,.155,20,Basis.IDENTITY,col)
	b.cylinder(flat,p+UP*.05,.0293,.055,20,Basis.IDENTITY,Color("d9d5c8"),false)
	b.cylinder(zinc,p+UP*.155,.029,.012,20,Basis.IDENTITY,Color.WHITE,true,true,.019)
	b.cylinder(shiny,p+UP*.167,.018,.028,16,Basis.IDENTITY,col.lightened(.2))


func _bench_fill() -> void:
	# Narrow shelf under the tool board, 180 mm deep, on the hall partition.
	var y := F+1.035
	var wall := EAST-.052
	_hammer(Vector3(wall,1.60,13.10))
	for i in 5:
		var p := Vector3(wall,1.45,11.62+.045*i)
		b.cylinder(shiny,p,.012,.085,14,Basis.IDENTITY,[Color("b03a2a"),Color("d0a32c"),Color("2f5f8a"),Color("26282a"),Color("b03a2a")][i],true,true,.010)
		b.cylinder(zinc,p-UP*(.085+.018*(i%3)),.0032,.090+.018*(i%3),8)
	_saw(Vector3(wall+.012,1.86,12.60))
	# Tins, tape rolls, oil bottle and a radio.
	var mid := EAST-.092
	b.bbox(shiny,Vector3(mid,y+.085,12.22),Vector3(.115,.17,.27),Basis(UP,.06),Color("3b3d40"),.010)
	b.box(zinc,Vector3(mid-.060,y+.085,12.265),Vector3(.003,.105,.115),Basis(UP,.06))
	for i in 7: b.box(black,Vector3(mid-.062,y+.045+.0135*i,12.265),Vector3(.003,.005,.106),Basis(UP,.06))
	_tube([Vector3(mid+.02,y+.17,12.12),Vector3(mid+.03,y+.40,12.10)],.0022,zinc)
	for i in 3: _jar(Vector3(mid+.02,y,12.45+.085*i),.034,.095,i)
	for i in 3:
		var p := Vector3(mid+.012*i,y+.024*i,12.82+.008*i)
		b.cylinder(shiny,p,.052,.022,28,Basis.IDENTITY,[Color("8d9294"),Color("232527"),Color("c7b273")][i])
		b.cylinder(black,p+UP*.0222,.036,.0006,24)
	_jug(Vector3(mid,y,13.04),1.5,Color("2b2d2f"),Color("b8a24a"))
	for i in 14:
		var p := Vector3(rng.randf_range(mid-.07,mid+.06),y+.002,rng.randf_range(11.6,13.1))
		var a := rng.randf()*TAU
		b.beam(steel if i%3 else rust,p,p+Vector3(cos(a),0,sin(a))*.022,.003,.003)


func _hammer(p: Vector3) -> void:
	b.beam(handle,p,p-UP*.30,.024,.017)
	b.bbox(steel,p+UP*.012,Vector3(.028,.028,.060),Basis.IDENTITY,Color.WHITE,.004)
	b.cylinder(steel,p+Vector3(0,.012,.030),.016,.030,16,Basis(X,PI*.5))
	for s: float in [-1.,1.]: b.beam(steel,p+Vector3(s*.006,.014,-.030),p+Vector3(s*.012,-.014,-.082),.009,.007)


func _saw(p: Vector3) -> void:
	var a := p+Vector3(0,-.02,-.02)
	b.quad(zinc,a,a+Vector3(0,.0,.46),a+Vector3(0,-.055,.46),a+Vector3(0,-.145,0),-X)
	for i in 46:
		var t := i/46.
		var e := (a+Vector3(0,-.145,0)).lerp(a+Vector3(0,-.055,.46),t)
		b.tri(zinc,e,e+Vector3(0,.0018,.010),e+Vector3(0,-.0045,.005),-X)
	b.bbox(handle,a+Vector3(-.002,-.075,-.045),Vector3(.020,.135,.030),Basis(X,.22),Color.WHITE,.008)
	b.bbox(handle,a+Vector3(-.002,-.018,-.020),Vector3(.020,.028,.085),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(handle,a+Vector3(-.002,-.135,-.012),Vector3(.020,.026,.080),Basis(X,-.25),Color.WHITE,.008)


func _front_corner() -> void:
	# Curbside blue box and green organics bin used across York Region.
	var p := Vector3(-.86,F,13.46)
	b.bbox(shiny,p+UP*.17,Vector3(.40,.34,.40),Basis.IDENTITY,Color("264f86"),.018)
	b.bbox(shiny,p+UP*.335,Vector3(.43,.026,.43),Basis.IDENTITY,Color("2c5a96"),.008)
	b.box(black,p+UP*.3485,Vector3(.37,.0014,.37))
	for i in 6:
		b.bbox(flat,p+Vector3(-.10+.045*i,.375+.012*sin(i*3.),.02*sin(i*2.)),Vector3(.010,.12,.27),Basis(Z,.12*sin(i*1.7)),[Color("cfcabb"),Color("9b9a92"),Color("d8d2bf"),Color("6f8390"),Color("c9c4b4"),Color("a55a42")][i],.001)
	for k in 3: b.cylinder(milky,p+Vector3(.10-.07*k,.355,-.12+.10*k),.031,.20,16,Basis(Z,.5-.4*k)*Basis(X,.3*k))
	_block_body(p+UP*.22,Vector3(.42,.44,.42))
	# Household extinguisher and thermometer on the pier behind.
	var q := Vector3(-.915,1.05,13.73)
	b.cylinder(shiny,q,.052,.30,24,Basis.IDENTITY,Color("9b1f1a"))
	b.cylinder(shiny,q+UP*.30,.052,.035,24,Basis.IDENTITY,Color("9b1f1a"),true,true,.020)
	b.cylinder(black,q+UP*.335,.018,.03,14)
	b.beam(black,q+Vector3(-.01,.37,0),q+Vector3(-.085,.39,0),.014,.018)
	_tube([q+Vector3(.02,.35,0),q+Vector3(.075,.30,-.01),q+Vector3(.062,.12,-.02)],.008,black)
	b.box(flat,q+Vector3(0,.15,-.0525),Vector3(.060,.11,.001),Basis.IDENTITY,Color("d9d4c4"))


func _floor_dirt() -> void:
	# Dry leaves blown under the doors, twigs, a flattened carton as drip mat.
	b.bbox(flat,Vector3(Garage.SEDAN,F+.004,12.55),Vector3(.86,.005,.62),Basis(UP,.07),Color("8d744e"),.001)
	b.box(flat,Vector3(Garage.SEDAN,F+.0070,12.55),Vector3(.86,.0006,.05),Basis(UP,.07),Color("a58d63"))
	for i in 12:
		var a := TAU*i*.618
		b.cylinder(black,Vector3(Garage.SEDAN+.06+cos(a)*.012*i,F+.0068,12.52+sin(a)*.010*i),.010+.024*rng.randf(),.0006,12)
	var tones := [Color("7a4a24"),Color("8f6a2f"),Color("5b3a22"),Color("a07a35"),Color("6b2f20")]
	for i in 120:
		var edge := i<84
		var p := Vector3(rng.randf_range(WEST+.1,EAST-.1),F+.002,13.66-pow(rng.randf(),2.2)*.75) if edge else Vector3([WEST+.12,EAST-.14,-.90][i%3]+rng.randf_range(-.06,.06),F+.002,rng.randf_range(8.5,13.2))
		_dry_leaf(p,rng.randf_range(.020,.046),tones[rng.randi()%5].darkened(.25*rng.randf()))
	for i in 14:
		var p := Vector3(rng.randf_range(WEST+.1,EAST-.1),F+.003,13.62-rng.randf()*.3)
		var a := rng.randf()*TAU
		b.beam(flat,p,p+Vector3(cos(a),.02,sin(a))*rng.randf_range(.04,.12),.003,.003,Color("4d3b28"))


func _dry_leaf(p: Vector3, r: float, col: Color) -> void:
	var t := Basis(UP,rng.randf()*TAU)*Basis(X,rng.randf_range(-.25,.25))
	var prof := [0.,.55,.95,.80,.42,.0]
	var last := []
	for j in 6:
		var v := j/5.
		var w: float = prof[j]*r*.62
		var y := r*(.10+.42*pow(absf(v-.45)*1.6,2.))
		var row := [p+t*Vector3(-w,y+w*.45,(v-.5)*2.*r),p+t*Vector3(0,y*.55,(v-.5)*2.*r),p+t*Vector3(w,y+w*.35,(v-.5)*2.*r)]
		if j:
			b.quad(flat,last[0],last[1],row[1],row[0],UP,col)
			b.quad(flat,last[1],last[2],row[2],row[1],UP,col.darkened(.12))
		last = row
