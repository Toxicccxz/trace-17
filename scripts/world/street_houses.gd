extends RefCounted
## Two-storey Ontario brick houses of about 2002, as built along Helen Avenue.
## Local axes: +Z faces the street, x runs to the right seen from the street,
## z = 0 is the main front wall and the body extends to -depth. Metres.
## Lot widths and depths come from OpenStreetMap footprints, front elevations
## from the press photographs. Colours of unseen houses are assumed.

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const EAVE := 5.92
const PLATE := 3.02
const OVER := .40

## Brick blends: four fired colours, mortar, shares.
const BLENDS := {
	"buff": ["a89a78","93866a","b9aa8a","7b705a","aaa593"],
	"redbrown": ["7e4a39","693b2f","8d5846","50312a","928879"],
	"tan": ["95785c","735640","857360","513f33","908a7b"],
	"rose": ["a07866","8b6353","ab8a77","694b42","a29a8c"],
	"brown": ["6e5340","57402f","7c6350","3f3027","857d70"],
	"cream": ["b9a98b","a99775","c6b79b","8d7e63","b1ab9b"],
	"orange": ["9a5f41","854d34","a97252","633b2b","989082"],
	"grey": ["7f766a","6a6157","918779","4f4943","989387"],
}
const ROOFS := {
	"charcoal": Color("5b5d61"), "brown": Color("6d5a4b"), "weathered": Color("77706a"),
	"slate": Color("666c74"), "black": Color("45464a"),
}
const DOORS := [Color("3a1a16"), Color("1c2a24"), Color("20252e"), Color("d8d3c6"), Color("4a2f1f"), Color("2b1d18")]

var b: MeshBuilder    # shell, casts shadows
var t: MeshBuilder    # joinery and other small parts, limited by distance
var g: MeshBuilder    # panes
var rng := RandomNumberGenerator.new()
var lamps: Array = [] # [position, reach]
var near := true
var lit_share := .30

var vinyl := Mats.solid(Color("cfcbc0"), .52)
var white := Mats.aged("beige_wall_001", 1.4, Color("e9e6dd"), {"normal":.18,"stains":.30,"drips":.55,"contrast":.35,"rough":.85})
var alu := Mats.solid(Color("c4bfb2"), .46, .12)
var dark := Mats.solid(Color("1d1c1b"), .62)
var iron := Mats.solid(Color("26272a"), .46, .5)
var zinc := Mats.solid(Color("7d7f7e"), .48, .55)
var stone := cast(Color("b3a992"), "brushed_concrete_03", 1.5, {"normal":.6,"stains":.55,"drips":.7,"cracks":.35})
var cement := Mats.aged("concrete_pavement", 1.7, Color("a9a69c"), {"normal":.7,"stains":.6,"drips":.6,"cracks":.5,"damp":.7})
var slab := Mats.aged("brushed_concrete_03", 1.9, Color("b7b2a5"), {"normal":.7,"stains":.6,"cracks":.6,"shuffle":true})
var roofing: Material = preload("res://scripts/world/field_house.gd").roof()
var glow := Mats.solid(Color("ffd9a8"), .4, 0., {"emit":Color("ffb469"), "energy":4.6})
var opal := Mats.solid(Color("b9b4a8"), .32, .05)
var pane_near := Mats.shader_mat("res://shaders/window_interior.gdshader", {"sash":false})
var pane_far := Mats.shader_mat("res://shaders/window_interior.gdshader")
var paint := Mats.solid(Color.WHITE, .42, 0., {"vcol":true,"clearcoat":.2})
var drip := Mats.shader_mat("res://shaders/street_drip.gdshader", {"weather":Mats.tex("res://assets/wear/weather.png")})

var clay: ShaderMaterial
var clay_loose: ShaderMaterial
var tint: Color
var _bricks := {}


static func brick(blend: Array, loose := false) -> ShaderMaterial:
	return Mats.shader_mat("res://shaders/helen_brick.gdshader", {
		"clay_a":Color(blend[0]), "clay_b":Color(blend[1]), "clay_c":Color(blend[2]), "clay_d":Color(blend[3]),
		"mortar":Color(blend[4]), "loose":loose,
		"weather":Mats.tex("res://assets/wear/weather.png"),
		"grain":Mats.tex("res://assets/facade/surfaces/rough_concrete_nor_gl_2k.jpg")})


# Cast stone or concrete levelled to a target colour; the scans are much darker.
static func cast(paint: Color, id := "brushed_concrete_03", size := 1.5, o := {}) -> ShaderMaterial:
	var tone := paint.srgb_to_linear()
	var scan := Color(.150,.107,.078) if id == "brushed_concrete_03" else Color(.227,.171,.133)
	return Mats.aged(id,size,Color(tone.r/scan.r,tone.g/scan.g,tone.b/scan.b).linear_to_srgb(),o)


static func interlock(hues: Array, unit := Vector2(.206,.138)) -> ShaderMaterial:
	return Mats.shader_mat("res://shaders/helen_brick.gdshader", {
		"clay_a":Color(hues[0]), "clay_b":Color(hues[1]), "clay_c":Color(hues[2]), "clay_d":Color(hues[3]),
		"mortar":Color(hues[4]), "unit":unit, "joint":.0055, "paver":true, "damp":0., "chalk":.5,
		"weather":Mats.tex("res://assets/wear/weather.png"),
		"grain":Mats.tex("res://assets/facade/surfaces/rough_concrete_nor_gl_2k.jpg")})


func _init(shell: MeshBuilder, trim: MeshBuilder, panes: MeshBuilder) -> void:
	b = shell
	t = trim
	g = panes


func _use(p: Dictionary) -> void:
	var id: String = p.brick
	if not _bricks.has(id):
		_bricks[id] = [brick(BLENDS[id]), brick(BLENDS[id], true)]
	clay = _bricks[id][0]
	clay_loose = _bricks[id][1]
	tint = ROOFS[p.roof]


func _pose(xf: Transform3D) -> void:
	b.xf = xf
	t.xf = xf
	g.xf = xf


func _any() -> Color:
	return Color(rng.randf(),rng.randf(),rng.randf())


## Everything about one house. Keys: w, d, brick, roof, style, side (garage at
## -1 left / +1 right), garage (width), out (garage projection), pitch.
func raise(xf: Transform3D, p: Dictionary) -> void:
	_use(p)
	_pose(xf)
	near = p.get("near",true)
	rng.seed = p.get("seed",7)
	lit_share = p.get("lit",.30)
	if near: _full(p)
	else: _plain(p)
	_pose(Transform3D.IDENTITY)


# ------------------------------------------------------------------ walls

# Brick skin on the outer face with real openings. `o` is the lower left corner
# seen from outside. Each hole: s0 s1 y0 y1 arch(rise) deep.
func _skin(mat: Material, o: Vector3, run: Vector3, n: Vector3, length: float, y0: float, y1: float, holes: Array) -> void:
	var cuts := [0.,length]
	for h in holes:
		cuts.append(h.s0)
		cuts.append(h.s1)
	cuts.sort()
	for i in cuts.size()-1:
		var a: float = cuts[i]
		var z: float = cuts[i+1]
		if z-a < .001: continue
		var mid := (a+z)*.5
		var stack := []
		for h in holes:
			if h.s0 < mid and h.s1 > mid: stack.append(h)
		stack.sort_custom(func(p,q): return p.y0 < q.y0)
		var base := y0
		for h in stack:
			if h.y0 > base+.001: _face(mat,o,run,n,a,z,base,h.y0)
			base = maxf(base,h.y1)
		if y1 > base+.001: _face(mat,o,run,n,a,z,base,y1)
	for h in holes: _reveal(mat,o,run,n,h)


func _face(mat: Material, o: Vector3, run: Vector3, n: Vector3, a: float, z: float, y0: float, y1: float) -> void:
	b.quad(mat,o+run*a+Y*y0,o+run*z+Y*y0,o+run*z+Y*y1,o+run*a+Y*y1,n)


func _arc(h: Dictionary, s: float) -> float:
	var rise: float = h.get("arch",0.)
	if rise <= 0.: return h.y1
	var u: float = clampf((s-h.s0)/(h.s1-h.s0)*2.-1.,-1.,1.)
	return h.y1-rise+rise*sqrt(maxf(0.,1.-u*u)) if h.get("round",false) else h.y1-rise*u*u


func _reveal(mat: Material, o: Vector3, run: Vector3, n: Vector3, h: Dictionary) -> void:
	var back: Vector3 = -n*float(h.get("deep",.095))
	for e in [[h.s0,run],[h.s1,-run]]:
		var foot: Vector3 = o+run*e[0]
		var top := _arc(h,e[0])
		b.quad(mat,foot+Y*h.y0,foot+Y*h.y0+back,foot+Y*top+back,foot+Y*top,e[1])
	b.quad(stone,o+run*h.s0+Y*h.y0,o+run*h.s1+Y*h.y0,o+run*h.s1+Y*h.y0+back,o+run*h.s0+Y*h.y0+back,Y)
	var steps := 1 if h.get("arch",0.) <= 0. else 14
	for i in steps:
		var a := lerpf(h.s0,h.s1,float(i)/steps)
		var z := lerpf(h.s0,h.s1,float(i+1)/steps)
		var p := o+run*a+Y*_arc(h,a)
		var q := o+run*z+Y*_arc(h,z)
		b.quad(mat,p,q,q+back,p+back,-Y)
		if steps > 1:
			b.quad(mat,p,q,o+run*z+Y*h.y1,o+run*a+Y*h.y1,n)


# ------------------------------------------------------------------ openings

func _glass(c: Vector3, run: Vector3, n: Vector3, w: float, h: float, lit: bool, dressing := -1.) -> void:
	var col := Color(rng.randf(), 1. if lit else 0., rng.randf() if dressing < 0. else dressing)
	var hw := run*w*.5
	var hh := Y*h*.5
	var size := Vector2(w,h)
	g.quad(pane_near if near else pane_far,c-hw-hh,c+hw-hh,c+hw+hh,c-hw+hh,n,col,
			PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),
			PackedVector2Array([size,size,size,size]))


# White vinyl unit in the recess: jambs, meeting rail or twin sashes, colonial
# bars, glass well behind the brick face.
func _unit(c: Vector3, run: Vector3, n: Vector3, w: float, h: float, twin := false, bars := true, lit := false) -> void:
	var axis := Basis(run,Y,n)
	var at := c-n*.072
	for s: float in [-1.,1.]:
		t.box(vinyl,at+run*s*(w*.5-.028),Vector3(.056,h,.062),axis,Color.WHITE,["nz"])
		t.box(vinyl,at+Y*s*(h*.5-.028),Vector3(w-.11,.056,.062),axis,Color.WHITE,["nz"])
		t.box(dark,at+run*s*(w*.5-.060)-n*.004,Vector3(.009,h-.11,.044),axis,Color.WHITE,["nz"])
	if twin:
		t.box(vinyl,at+n*.006,Vector3(.078,h-.11,.062),axis,Color.WHITE,["nz"])
	else:
		t.box(vinyl,at+n*.006,Vector3(w-.11,.052,.060),axis,Color.WHITE,["nz"])
		t.box(dark,at-Y*.029+n*.010,Vector3(w-.12,.007,.050),axis,Color.WHITE,["nz"])
	if bars:
		var cols := maxi(2,roundi(w/.36))
		var rows := maxi(2,roundi(h/.42))
		for i in range(1,cols):
			var dx := (float(i)/cols-.5)*(w-.10)
			if twin and absf(dx) < .06: continue
			t.box(vinyl,at+run*dx-n*.012,Vector3(.017,h-.10,.012),axis,Color.WHITE,["nz"])
		for j in range(1,rows):
			var dy := (float(j)/rows-.5)*(h-.10)
			if not twin and absf(dy) < .05: continue
			t.box(vinyl,at+Y*dy-n*.012,Vector3(w-.10,.017,.012),axis,Color.WHITE,["nz"])
	_glass(c-n*.090,run,n,w-.09,h-.09,lit)


func _sill(c: Vector3, run: Vector3, n: Vector3, w: float) -> void:
	var axis := Basis(run,Y,n)
	b.bbox(stone,c+n*.022,Vector3(w+.20,.088,.20),axis*Basis(X,.05),Color.WHITE,.008)
	_run_stain(c-Y*.045,run,n,w+.24,.7+.5*rng.randf(),.85)


func _run_stain(top: Vector3, run: Vector3, n: Vector3, w: float, fall: float, strength: float) -> void:
	var o := top+n*.006
	g.quad(drip,o-run*w*.5,o+run*w*.5,o+run*w*.5-Y*fall,o-run*w*.5-Y*fall,n,Color(strength,0,0),
			PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]))


# Bricks on end over an opening, with an optional pale keystone.
func _soldier(c: Vector3, run: Vector3, n: Vector3, w: float, key := true) -> void:
	var axis := Basis(run,Y,n)
	var count := roundi(w/.0795)
	for i in count:
		var s := (i-(count-1)*.5)*w/count
		if key and absf(s) < .135: continue
		t.box(clay_loose,c+run*s+n*(.004+.004*rng.randf()),Vector3(w/count-.0095,.252,.036),axis*Basis(Z,rng.randf_range(-.008,.008)),_any(),["nz"])
	b.box(stone,c-n*.004,Vector3(w,.250,.014),axis,Color(.8,.8,.8),["nz"])
	if key: b.bbox(stone,c+Y*.022+n*.024,Vector3(.235,.322,.076),axis,Color.WHITE,.010)


# Voussoirs along a shallow or round arch.
func _voussoirs(o: Vector3, run: Vector3, n: Vector3, h: Dictionary, key := true) -> void:
	var span: float = h.s1-h.s0
	var count := ceili(span*1.14/.081)
	for i in count:
		var u := (i+.5)/count
		var s: float = lerpf(h.s0,h.s1,u)
		var y := _arc(h,s)
		var slope := (_arc(h,minf(s+.02,h.s1))-_arc(h,maxf(s-.02,h.s0)))/.04
		var angle := clampf(atan(slope),-1.25,1.25)
		var axis := Basis(run,Y,n)*Basis(Z,angle)
		if key and absf(u-.5)*span < .12: continue
		t.box(clay_loose,o+run*s+Y*y+axis.y*.118+n*.008,Vector3(.072,.236,.040),axis,_any(),["nz"])
	if key:
		b.bbox(stone,o+run*(h.s0+h.s1)*.5+Y*(h.y1+.135)+n*.026,Vector3(.23,.34,.08),Basis(run,Y,n),Color.WHITE,.010)


func _window(o: Vector3, run: Vector3, n: Vector3, h: Dictionary, dressed := true) -> void:
	var w: float = h.s1-h.s0
	var rise: float = h.get("arch",0.)
	var tall: float = h.y1-h.y0-rise
	var c: Vector3 = o+run*(h.s0+h.s1)*.5+Y*(h.y0+tall*.5)
	var lit: bool = h.get("lit",rng.randf() < lit_share)
	_unit(c,run,n,w,tall,w > 1.25,h.get("bars",true),lit)
	if rise > 0.: _fanlight(o,run,n,h,lit)
	_sill(o+run*(h.s0+h.s1)*.5+Y*(h.y0-.044),run,n,w)
	if not dressed: return
	if rise > 0.: _voussoirs(o,run,n,h)
	else: _soldier(o+run*(h.s0+h.s1)*.5+Y*(h.y1+.128),run,n,w+.24)


func _fanlight(o: Vector3, run: Vector3, n: Vector3, h: Dictionary, lit: bool) -> void:
	var foot: float = h.y1-h.arch
	var cx: float = (h.s0+h.s1)*.5
	var w: float = h.s1-h.s0
	var at := o-n*.090
	var seed := Color(rng.randf(),1. if lit else 0.,.9)
	var size := Vector2(w,h.arch)
	var last := []
	for i in 15:
		var s := lerpf(h.s0,h.s1,i/14.)
		var y := _arc(h,s)
		var here := [at+run*s+Y*foot,at+run*s+Y*y,Vector2(i/14.,0),Vector2(i/14.,(y-foot)/h.arch)]
		if not last.is_empty():
			g.quad(pane_near,last[0],here[0],here[1],last[1],n,seed,PackedVector2Array([last[2],here[2],here[3],last[3]]),
					PackedVector2Array([size,size,size,size]))
			t.beam(vinyl,last[1]+n*.022-Y*.022,here[1]+n*.022-Y*.022,.050,.052)
		last = here
	for a: float in [-.95,-.48,0.,.48,.95]:
		var d := run*sin(a)+Y*cos(a)
		var reach := .1
		while reach < 2.4 and foot+reach*cos(a) < _arc(h,cx+reach*sin(a))-.03 and absf(reach*sin(a)) < w*.5-.03: reach += .02
		t.beam(vinyl,at+run*cx+Y*(foot+.05)+n*.012,at+run*cx+Y*foot+d*reach+n*.012,.017,.013)


# Sectional steel door: four rows, embossed panels, lites in the top row.
func _garage(o: Vector3, run: Vector3, n: Vector3, h: Dictionary, lites := true, hue := Color("e4e1d8")) -> void:
	var w: float = h.s1-h.s0
	var rise: float = h.get("arch",0.)
	var tall: float = h.y1-h.y0-rise
	var axis := Basis(run,Y,n)
	var foot: Vector3 = o+run*(h.s0+h.s1)*.5+Y*h.y0-n*.120
	b.box(dark,foot+Y*(tall+rise)*.5-n*.05,Vector3(w,tall+rise,.02),axis,Color.WHITE,["nz","nx","px"])
	for s: float in [-1.,1.]:
		t.box(white,foot+run*s*(w*.5-.035)+Y*tall*.5+n*.030,Vector3(.07,tall,.05),axis,Color.WHITE,["nz"])
	t.box(white,foot+Y*(tall-.035)+n*.030,Vector3(w,.07,.05),axis,Color.WHITE,["nz"])
	var rows := 4
	var cols := roundi(w/.62)
	var step := (tall-.07)/rows
	var bay := (w-.14)/cols
	for r in rows:
		var y := .015+step*(r+.5)
		b.box(paint,foot+Y*y,Vector3(w-.13,step-.008,.045),axis,hue*rng.randf_range(.95,1.),["nz"])
		for c in cols:
			var at := foot+run*(c-(cols-1)*.5)*bay+Y*y+n*.024
			if r == rows-1 and lites:
				t.bbox(vinyl,at,Vector3(bay-.075,step-.150,.022),axis,Color.WHITE,.006)
				t.box(dark,at+n*.009,Vector3(bay-.125,step-.200,.008),axis,Color.WHITE,["nz"])
				t.box(vinyl,at+n*.014,Vector3(.017,step-.20,.008),axis,Color.WHITE,["nz"])
				t.box(vinyl,at+n*.014,Vector3(bay-.125,.017,.008),axis,Color.WHITE,["nz"])
			else:
				t.box(paint,at-n*.0015,Vector3(bay-.070,step-.150,.006),axis,hue*.82,["nz"])
				t.bbox(paint,at+n*.002,Vector3(bay-.105,step-.185,.024),axis,hue,.011)
	t.box(dark,foot+Y*.012+n*.004,Vector3(w-.13,.024,.055),axis,Color.WHITE,["nz"])
	t.box(iron,foot+Y*(step*1.04)+n*.045,Vector3(.10,.028,.03),axis)
	if rise > 0.:
		# White tympanum with a spoked relief above the flat door.
		var spring: float = h.y1-rise
		var last := Vector3.ZERO
		for i in 15:
			var s := lerpf(h.s0,h.s1,i/14.)
			var top := o+run*s+Y*_arc(h,s)-n*.075
			if i:
				var a := lerpf(h.s0,h.s1,(i-1)/14.)
				b.quad(paint,o+run*a+Y*spring-n*.075,o+run*s+Y*spring-n*.075,top,last,n,hue)
				t.beam(white,last-Y*.03+n*.014,top-Y*.03+n*.014,.032,.060)
			last = top
		var hub: Vector3 = o+run*(h.s0+h.s1)*.5+Y*spring-n*.066
		for a: float in [-1.20,-.80,-.4,0.,.4,.80,1.20]:
			var d := run*sin(a)+Y*cos(a)
			var reach := .12
			while reach < 1.8 and h.y1-rise+reach*cos(a) < _arc(h,(h.s0+h.s1)*.5+reach*sin(a))-.05 and absf(reach*sin(a)) < w*.5-.05: reach += .02
			t.beam(white,hub+d*.10,hub+d*reach,.020,.022)
		t.box(white,hub+Y*.02,Vector3(w,.055,.035),axis,Color.WHITE,["nz"])


func _coach(at: Vector3, n: Vector3, on: bool, reach := 0.) -> void:
	var axis := Basis(Y.cross(n),Y,n)
	t.bbox(iron,at,Vector3(.115,.20,.022),axis,Color.WHITE,.006)
	t.beam(iron,at+Y*.04,at+Y*.10+n*.11,.016,.016)
	var c := at+n*.125-Y*.035
	t.cylinder(iron,c+Y*.115,.082,.055,6,Basis.IDENTITY,Color.WHITE,true,false,.018)
	t.cylinder(iron,c+Y*.168,.012,.045,6)
	t.cylinder(glow if on else opal,c-Y*.10,.046,.215,6,Basis.IDENTITY,Color.WHITE,true,false,.066)
	for i in 6:
		var d := Vector3(cos(i*TAU/6.),0,sin(i*TAU/6.))
		t.beam(iron,c-Y*.10+d*.047,c+Y*.115+d*.068,.009,.009)
	t.cylinder(iron,c-Y*.128,.028,.030,6,Basis.IDENTITY,Color.WHITE,true,false,.052)
	if on and reach > 0.: lamps.append([b.xf*c,reach])


# ------------------------------------------------------------------ roof parts

func _eave(a: Vector3, z: Vector3, out: Vector3, gutter := true) -> void:
	# Aluminium fascia, vented soffit and a K gutter with its dark trough.
	b.quad(alu,a,z,z-Y*.17,a-Y*.17,out)
	b.quad(alu,a-Y*.17,z-Y*.17,z-Y*.17-out*(OVER+.02),a-Y*.17-out*(OVER+.02),-Y,Color(.8,.8,.8))
	if not near: return
	var run := (z-a).normalized()
	var length := a.distance_to(z)
	if gutter:
		var c := out*.062-Y*.075
		t.beam(alu,a+c,z+c,.118,.112)
		t.beam(dark,a+c+Y*.0565,z+c+Y*.0565,.092,.003)
		t.beam(alu,a+out*.122-Y*.022,z+out*.122-Y*.022,.014,.026)
	for i in range(1,int(length/.62)):
		var s := a+run*(i*.62)-Y*.172-out*(OVER*.5)
		t.box(dark,s,Vector3(.30,.002,.045),Basis(run,Y,out),Color.WHITE,["py","px","nx","pz","nz"])
	b.beam(iron,a+Y*.004,z+Y*.004,.05,.012)


func _spout(top: Vector3, wall: Vector3, n: Vector3) -> void:
	# Eave outlet, two elbows, the pipe with straps and a kicked shoe.
	var foot := Vector3(wall.x,.10,wall.z)+n*.055
	var bend := Vector3(wall.x,top.y-.62,wall.z)+n*.055
	t.beam(alu,top,top-Y*.20,.078,.060)
	t.beam(alu,top-Y*.19,bend,.078,.060)
	t.beam(alu,bend,foot+Y*.14,.080,.060)
	t.beam(alu,foot+Y*.15,foot+n*.24,.080,.060)
	for y: float in [.62,2.35,4.2]:
		t.box(zinc,Vector3(foot.x,y,foot.z)-n*.004,Vector3(.115,.030,.068) if absf(n.z) > .5 else Vector3(.068,.030,.115))
	b.bbox(cement,foot+n*.42-Y*.095,Vector3(.27,.05,.60) if absf(n.z) > .5 else Vector3(.60,.05,.27),Basis.IDENTITY,Color.WHITE,.01)


# Hip roof over a rectangle that already includes the overhang.
func _hip(x0: float, x1: float, z0: float, z1: float, y: float, pitch: float) -> float:
	var w := x1-x0
	var d := z1-z0
	var half := minf(w,d)*.5
	var top := y+half*pitch
	var p := Vector3((x0+x1)*.5,top,z1-half)
	var q := Vector3((x0+x1)*.5,top,z0+half)
	if w > d:
		p = Vector3(x0+half,top,(z0+z1)*.5)
		q = Vector3(x1-half,top,(z0+z1)*.5)
	var a := Vector3(x0,y,z1)
	var c := Vector3(x1,y,z1)
	var e := Vector3(x1,y,z0)
	var f := Vector3(x0,y,z0)
	if w > d:
		b.quad(roofing,a,c,q,p,Y,tint)
		b.quad(roofing,e,f,p,q,Y,tint)
		b.tri(roofing,f,a,p,Y,tint)
		b.tri(roofing,c,e,q,Y,tint)
		_ridge(p,q)
		_ridge(a,p); _ridge(f,p); _ridge(c,q); _ridge(e,q)
	else:
		b.tri(roofing,a,c,p,Y,tint)
		b.tri(roofing,e,f,q,Y,tint)
		b.quad(roofing,c,e,q,p,Y,tint)
		b.quad(roofing,f,a,p,q,Y,tint)
		_ridge(p,q)
		_ridge(a,p); _ridge(c,p); _ridge(e,q); _ridge(f,q)
	return top


# Lapped cap shingles.
func _ridge(a: Vector3, z: Vector3) -> void:
	if not near or a.distance_to(z) < .3: return
	var length := a.distance_to(z)
	var d := (z-a)/length
	var n := int(length/.29)
	for i in n:
		var at := a+d*((i+.5)*length/n)
		var side := d.cross(Y).normalized()
		var lift := side.cross(d)
		var shade := tint*rng.randf_range(.72,1.08)
		for s: float in [-1.,1.]:
			var flat := (side*s-lift*.42).normalized()
			t.quad(roofing,at-d*.16+lift*.034,at+d*.15+lift*.020,at+d*.15+lift*.020+flat*.155,at-d*.16+lift*.034+flat*.155,lift,shade)


# Front gable over [x0,x1] (walls) at plane z1, dying into the main front slope.
func _gable(x0: float, x1: float, z1: float, main_z: float, y: float, pitch: float, main_pitch: float, siding := false) -> float:
	var half := (x1-x0)*.5+OVER
	var cx := (x0+x1)*.5
	var top := y+half*pitch
	var front := z1+.34
	var reach := main_z+OVER-(top-y)/main_pitch-.10
	var peak := Vector3(cx,top,front)
	var tail := Vector3(cx,top,reach)
	for s: float in [-1.,1.]:
		var foot := Vector3(cx+s*half,y,front)
		var rear := Vector3(cx+s*half,y,main_z+OVER-.02)
		b.poly(roofing,[foot,rear,tail,peak],Y,tint)
		b.quad(alu,foot-Y*.02,peak-Y*.02,peak-Y*.02-Z*.36,foot-Y*.02-Z*.36,-Y,Color(.8,.8,.8))
		# Rake board, crown and the short return at the eave.
		b.beam(white,foot-Y*.10,peak-Y*.10,.045,.215)
		t.beam(white,foot-Y*.018+Z*.034,peak-Y*.018+Z*.034,.050,.055)
		t.beam(iron,foot+Y*.012+Z*.03,peak+Y*.012+Z*.03,.07,.014)
		b.box(white,Vector3(foot.x-s*.24,y-.10,z1+.16),Vector3(.54,.16,.36))
		if rear.z < front-.2: _eave(foot,rear,X*s)
	var skin: Material = white if siding else clay
	var brow := y+(half-(x1-x0)*.5)*pitch-.05
	b.poly(skin,[Vector3(x0,y-.17,z1),Vector3(x1,y-.17,z1),Vector3(x1,brow,z1),Vector3(cx,top-.05,z1),Vector3(x0,brow,z1)],Z)
	_ridge(peak,tail)
	return top


# Lean-to roof between the storeys, over the garage doors.
func _skirt(x0: float, x1: float, z: float, y: float, out := .62, rise := .44) -> void:
	var a := Vector3(x0-.10,y,z+out)
	var c := Vector3(x1+.10,y,z+out)
	b.quad(roofing,a,c,Vector3(c.x,y+rise,z),Vector3(a.x,y+rise,z),Y,tint)
	b.quad(alu,a-Y*.16,c-Y*.16,Vector3(c.x,y-.16,z),Vector3(a.x,y-.16,z),-Y,Color(.8,.8,.8))
	for e: Vector3 in [a,c]:
		var n := -X if e == a else X
		b.quad(white,e,e-Y*.16,Vector3(e.x,y-.16,z),Vector3(e.x,y+rise,z),n)
	b.beam(white,a-Y*.08,c-Y*.08,.05,.17)
	t.beam(zinc,Vector3(a.x,y+rise+.01,z+.02),Vector3(c.x,y+rise+.01,z+.02),.03,.10)
	if near:
		t.beam(alu,a+Z*.075-Y*.075,c+Z*.075-Y*.075,.118,.112)
		t.beam(dark,a+Z*.075-Y*.018,c+Z*.075-Y*.018,.092,.003)


func _roof_vents(cx: float, z: float, y: float, pitch: float, count: int) -> void:
	for i in count:
		var at := Vector3(cx+(i-(count-1)*.5)*1.55,y,z)
		b.box(iron,at+Y*.07,Vector3(.36,.13,.40),Basis(X,-atan(pitch)))
	b.cylinder(zinc,Vector3(cx-2.3,y-.1,z+.4),.045,.45,8)


# ------------------------------------------------------------------ entrance

# Slab, steps, brick piers with tapered white columns, header, roof, door.
func _porch(x0: float, x1: float, z: float, out: float, door_x: float, p: Dictionary) -> void:
	var w := x1-x0
	var cx := (x0+x1)*.5
	var floor_y := .46
	b.box(clay,Vector3(cx,floor_y*.5-.06,z+out*.5),Vector3(w,floor_y-.12,out),Basis.IDENTITY,Color.WHITE,["ny","py","nz"])
	b.bbox(slab,Vector3(cx,floor_y-.05,z+out*.5+.02),Vector3(w+.08,.10,out+.05),Basis.IDENTITY,Color.WHITE,.012)
	for i in 2:
		var top := floor_y-.153*(i+1)
		b.bbox(slab,Vector3(door_x,top-.075,z+out+.17+.30*i),Vector3(1.72,.152,.36),Basis.IDENTITY,Color.WHITE,.012)
		b.box(slab,Vector3(door_x,top*.5-.08,z+out+.15+.30*i),Vector3(1.66,top,.30),Basis.IDENTITY,Color.WHITE,["ny","py","nz"])
	var posts := [x0+.24,x1-.24]
	if w > 3.6: posts.append(cx)
	var piers: bool = p.get("piers",false)
	for px: float in posts:
		var foot := Vector3(px,floor_y,z+out-.24)
		var base := .92 if piers else .12
		if piers:
			b.box(clay,foot+Y*.43,Vector3(.44,.86,.44),Basis.IDENTITY,Color.WHITE,["ny","py"])
			b.bbox(stone,foot+Y*.892,Vector3(.52,.066,.52),Basis.IDENTITY,Color.WHITE,.010)
		else:
			b.box(white,foot+Y*.06,Vector3(.34,.12,.34))
		var tall := PLATE-.42-floor_y-base
		b.cylinder(white,foot+Y*base,.135,tall,16,Basis.IDENTITY,Color.WHITE,false,true,.112)
		for ring in [[0.,.170,.045],[.05,.150,.030],[tall-.10,.135,.028],[tall-.05,.165,.05]]:
			t.cylinder(white,foot+Y*(base+ring[0]),ring[1],ring[2],16)
	b.box(white,Vector3(cx,PLATE-.30,z+out-.24),Vector3(w,.24,.30))
	for s: float in [x0+.15,x1-.15]:
		b.box(white,Vector3(s,PLATE-.30,z+out*.5-.1),Vector3(.22,.24,out-.3))
	b.quad(white,Vector3(x0,PLATE-.20,z),Vector3(x1,PLATE-.20,z),Vector3(x1,PLATE-.20,z+out),Vector3(x0,PLATE-.20,z+out),-Y,Color(.85,.85,.85))
	if p.get("rail",true):
		for s: float in [x0+.24,x1-.24]: _railing(Vector3(s,floor_y,z+.02),Vector3(s,floor_y,z+out-.42))
		if w > 3.:
			var far_x := x1-.24 if door_x < cx else x0+.24
			var near_x := door_x+(.95 if door_x < cx else -.95)
			_railing(Vector3(near_x,floor_y,z+out-.24),Vector3(far_x,floor_y,z+out-.24))
	var y := PLATE-.10
	if p.get("pediment",false):
		var half := w*.5+.22
		var peak := Vector3(cx,y+half*.52,z+out+.10)
		for s: float in [-1.,1.]:
			var foot := Vector3(cx+s*half,y,z+out+.10)
			b.quad(roofing,foot,peak,Vector3(cx,peak.y,z),Vector3(foot.x,y,z),Y,tint)
			b.beam(white,foot-Y*.07,peak-Y*.07,.05,.18)
			t.beam(iron,foot+Y*.02,peak+Y*.02,.08,.02)
		b.poly(white,[Vector3(cx-half+.1,y-.10,z+out-.02),Vector3(cx+half-.1,y-.10,z+out-.02),peak-Z*.12-Y*.05],Z)
	else:
		_skirt(x0-.05,x1+.05,z,y,out+.16,.30+out*.24)
	_door(door_x,floor_y,z,p)
	_coach(Vector3(door_x+(.98 if door_x < cx+.01 else -.98),floor_y+1.72,z+.012),Z,p.get("porch_lit",true),4.6)


func _railing(a: Vector3, z: Vector3) -> void:
	var length := a.distance_to(z)
	if length < .3: return
	t.beam(white,a+Y*.93,z+Y*.93,.062,.044)
	t.beam(white,a+Y*.13,z+Y*.13,.048,.040)
	var n := int(length/.115)
	for i in range(1,n):
		t.box(white,a.lerp(z,float(i)/n)+Y*.53,Vector3(.026,.78,.026),Basis.IDENTITY,Color.WHITE,["py","ny"])


func _door(x: float, y: float, z: float, p: Dictionary) -> void:
	var hue: Color = p.get("door",DOORS[rng.randi()%DOORS.size()])
	var double: bool = p.get("double_door",false)
	var w := 1.72 if double else .92
	var c := Vector3(x,y+1.05,z-.055)
	b.box(white,Vector3(x,y+1.20,z-.09),Vector3(w+.58,2.42,.05),Basis.IDENTITY,Color.WHITE,["nz","ny"])
	for leaf: float in ([-.5,.5] if double else [0.]):
		var lw := .84
		var at := c+X*leaf*w
		t.box(paint,at,Vector3(lw,2.08,.05),Basis.IDENTITY,hue,["nz"])
		var lit := rng.randf() < .6
		_glass(at+Y*.42+Z*.031,X,Z,.50,.92,lit,.7)
		for s: float in [-1.,1.]:
			t.box(paint,at+X*s*.265+Y*.42+Z*.032,Vector3(.034,.98,.022),Basis.IDENTITY,hue*1.15)
			t.box(paint,at+Y*(.42+s*.475)+Z*.032,Vector3(.56,.034,.022),Basis.IDENTITY,hue*1.15)
			t.bbox(paint,at+X*s*.19-Y*.60+Z*.024,Vector3(.27,.62,.020),Basis.IDENTITY,hue*1.08,.009)
		t.cylinder(zinc,at+Vector3(.33*(-1. if leaf > 0. else 1.),-.06,.03),.026,.06,10,Basis(X,PI*.5))
	if not double:
		for s: float in [-1.,1.]:
			_glass(c+X*s*(w*.5+.145)+Y*.30-Z*.0,X,Z,.17,1.36,rng.randf() < .5,.7)
			for k in 4: t.box(vinyl,c+X*s*(w*.5+.145)+Y*(-.37+k*.45)+Z*.012,Vector3(.19,.022,.018))
	_glass(Vector3(x,y+2.26,z-.055),X,Z,w+.24,.21,true,0.)
	for k in range(-1,2): t.box(vinyl,Vector3(x+k*(w+.24)*.25,y+2.26,z-.045),Vector3(.018,.22,.016))
	for s: float in [-1.,1.]:
		t.bbox(white,Vector3(x+s*(w*.5+.29),y+1.20,z+.012),Vector3(.10,2.42,.07),Basis.IDENTITY,Color.WHITE,.006)
	t.bbox(white,Vector3(x,y+2.44,z+.014),Vector3(w+.72,.13,.085),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(slab,Vector3(x,y+.012,z+.05),Vector3(w+.5,.03,.20),Basis.IDENTITY,Color.WHITE,.004)
	t.box(dark,Vector3(x+.05,y+.012,z+.42),Vector3(.74,.022,.44))


# ------------------------------------------------------------------ elevations

func _hole(cx: float, y: float, w: float, h: float, extra := {}) -> Dictionary:
	var hole := {"s0":cx-w*.5,"s1":cx+w*.5,"y0":y,"y1":y+h}
	hole.merge(extra)
	return hole


# Brick front between x0 and x1 on plane z. Hole centres are given in local x.
func _front(x0: float, x1: float, z: float, y1: float, holes: Array) -> void:
	for h in holes:
		h.s0 -= x0
		h.s1 -= x0
	var o := Vector3(x0,0,z)
	_skin(clay,o,X,Z,x1-x0,.20,y1,holes)
	for h in holes:
		match h.get("kind","window"):
			"garage":
				_garage(o,X,Z,h,h.get("lites",true),h.get("hue",Color("dedad0")))
				if h.get("arch",0.) > 0.: _voussoirs(o,X,Z,h)
				else: _soldier(o+X*(h.s0+h.s1)*.5+Y*(h.y1+.128),X,Z,h.s1-h.s0+.24)
			"window": _window(o,X,Z,h)


func _plinth(x0: float, x1: float, z0: float, z1: float) -> void:
	b.box(cement,Vector3((x0+x1)*.5,.09,(z0+z1)*.5),Vector3(x1-x0+.03,.26,z1-z0+.03),Basis.IDENTITY,Color.WHITE,["py","ny"])


func _quoins(x: float, z: float, s: float, y1: float) -> void:
	var i := 0
	var y := .30
	while y < y1-.36:
		var long := i%2 == 0
		var a := .42 if long else .27
		var c := .27 if long else .42
		b.box(clay,Vector3(x-s*(a*.5-.022),y+.19,z-c*.5+.022),Vector3(a,.372,c),Basis.IDENTITY,Color.WHITE,["nx" if s > 0. else "px","nz"])
		y += .393
		i += 1


func _band(x0: float, x1: float, z: float, y: float) -> void:
	b.bbox(stone,Vector3((x0+x1)*.5,y,z+.012),Vector3(x1-x0+.05,.150,.085),Basis.IDENTITY,Color.WHITE,.010)
	_run_stain(Vector3((x0+x1)*.5,y-.076,z),X,Z,x1-x0,.55,.6)


func _sides(w: float, d: float, y1: float, bare := 0.) -> void:
	for s: float in [-1.,1.]:
		var run := Z if s < 0. else -Z
		var n := X*s
		var o := Vector3(s*w*.5,0,-d if s < 0. else 0.)
		var holes := []
		for spec in [[.30,1.30,.72,1.0],[.66,1.30,1.0,1.05],[.24,4.02,.8,1.2],[.55,4.32,.62,.62],[.80,4.02,.9,1.25]]:
			if rng.randf() < .72 and (s != bare or spec[1] > 3.):
				var at: float = d*spec[0]+rng.randf_range(-.6,.6)
				holes.append(_hole(at,spec[1],spec[2],spec[3]))
		_skin(clay,o,run,n,d,.20,y1,holes)
		for h in holes: _window(o,run,n,h,false)
		if s == bare: continue
		# Dryer and furnace terminations, meter set, hose bib.
		for i in 3:
			var at: Vector3 = o+run*(d*rng.randf_range(.35,.92))+Y*rng.randf_range(.5,2.6)
			t.bbox(alu,at+n*.03,Vector3(.10,.15,.15),Basis.IDENTITY,Color.WHITE,.01)
			t.box(dark,at+n*.082-Y*.02,Vector3(.004,.09,.10))
			_run_stain(at-Y*.07,run,n,.22,.8,.9)
		var meter := o+run*(d*.86 if s < 0. else d*.14)+n*.13
		t.bbox(zinc,meter+Y*.72,Vector3(.17,.26,.22),Basis.IDENTITY,Color.WHITE,.03)
		t.cylinder(zinc,meter,.017,.60,8)
		t.cylinder(zinc,meter+Y*.85,.017,.30,8)
	var o := Vector3(w*.5,0,-d)
	var holes := [_hole(w*.22,4.0,1.5,1.35),_hole(w*.55,4.35,.7,.8),_hole(w*.8,4.0,1.4,1.35),
			_hole(w*.28,1.35,1.3,1.1),_hole(w*.70,.52,1.8,2.05)]
	_skin(clay,o,-X,-Z,w,.20,y1,holes)
	for h in holes: _window(o,-X,-Z,h,false)
	b.box(slab,Vector3(-w*.20,.22,-d-.6),Vector3(2.2,.44,1.2))


func _full(p: Dictionary) -> void:
	var w: float = p.w
	var d: float = p.d
	var side: float = p.side
	var gw: float = p.garage
	var out: float = p.get("out",0.)
	var pitch: float = p.get("pitch",.68)
	var x0 := -w*.5
	var x1 := w*.5
	# Garage block and entry block along the front.
	var ga := x0 if side < 0. else x1-gw
	var gb := ga+gw
	var ea := gb if side < 0. else x0
	var eb := x1 if side < 0. else ga
	var top := EAVE-.17
	var style: String = p.style
	_plinth(x0,x1,-d,0.)
	_sides(w,d,top,p.get("bare",0.))
	var gz := out
	var entry := []
	var up_y := 3.96
	var door_x: float = clampf((ea+eb)*.5-side*(eb-ea)*.10,ea+1.12,eb-1.12)
	var porch_out: float = maxf(1.35,out+.35)
	# Entry bay: a tall window over the door, sometimes arched.
	var ew := eb-ea
	if ew > 3.4 and style != "narrow":
		entry.append(_hole(ea+ew*.30 if side > 0. else ea+ew*.70,up_y,1.30,1.45,{"arch":.34,"round":false}))
		entry.append(_hole(ea+ew*.76 if side > 0. else ea+ew*.24,up_y+.12,.76,1.30))
		entry.append(_hole(ea+.95 if side > 0. else eb-.95,.98,1.16,1.60,{"lit":rng.randf() < .5}))
		door_x = eb-1.30 if side > 0. else ea+1.30
	else:
		entry.append(_hole((ea+eb)*.5,up_y,1.10 if ew > 2.2 else .8,1.50,{"arch":.30} if style == "narrow" else {}))
	_front(ea,eb,0.,top,entry)
	if out > .05:
		_plinth(ga,gb,0.,out)
		for s: float in [ga,gb]:
			var n := -X if s == ga else X
			b.quad(clay,Vector3(s,.2,0),Vector3(s,.2,out),Vector3(s,top,out),Vector3(s,top,0),n)
	var garage := []
	var arch: float = p.get("arch",0.)
	var hue: Color = p.get("garage_hue",Color("dedad0"))
	if p.get("single",false):
		garage.append(_hole((ga+gb)*.5,.05,4.88,2.18+arch,{"kind":"garage","arch":arch,"deep":.13,"lites":p.get("lites",true),"hue":hue}))
	else:
		for s: float in [-1.,1.]:
			garage.append(_hole((ga+gb)*.5+s*(gw*.25-.02),.05,2.44,2.18+arch,{"kind":"garage","arch":arch,"deep":.13,"lites":p.get("lites",true),"hue":hue}))
	var mid := (ga+gb)*.5
	match style:
		"trio":
			# Three narrow lights close together, the middle one taller.
			for i in 3:
				garage.append(_hole(mid+(i-1)*1.02,up_y+.02,.72,1.42 if i != 1 else 1.78,{"arch":.22 if i != 1 else .36,"round":i == 1}))
		"twin":
			for s: float in [-1.,1.]: garage.append(_hole(mid+s*gw*.255,up_y,1.52,1.45))
		"wide":
			garage.append(_hole(mid,up_y-.06,2.30,1.55))
		"narrow":
			for s: float in [-1.,1.]: garage.append(_hole(mid+s*1.12,up_y,1.30,1.50))
		"bay":
			garage.append(_hole(mid+gw*.5-.75,up_y+.2,.62,1.10))
			garage.append(_hole(mid-gw*.5+.75,up_y+.2,.62,1.10))
	_front(ga,gb,gz,top,garage)
	if style == "bay": _oriel(mid,gz)
	if p.get("skirt",false): _skirt(ga,gb,gz,2.98 if arch <= 0. else 3.02)
	else: _band(ga,gb,gz,3.12)
	if p.get("quoins",false):
		_quoins(gb,gz,1.,top)
		_quoins(ga,gz,-1.,top)
		_quoins(eb if side < 0. else ea,0.,1. if side < 0. else -1.,top)
	# Roof: hip over the body, gable or hip over the garage wing.
	var ridge := _hip(x0-OVER,x1+OVER,-d-OVER,OVER,EAVE,pitch)
	_eave(Vector3(x0-OVER,EAVE,-d-OVER),Vector3(x0-OVER,EAVE,OVER),-X)
	_eave(Vector3(x1+OVER,EAVE,-d-OVER),Vector3(x1+OVER,EAVE,OVER),X)
	_eave(Vector3(x0-OVER,EAVE,-d-OVER),Vector3(x1+OVER,EAVE,-d-OVER),-Z)
	if p.get("gable",true):
		_gable(ga+.02,gb-.02,gz,0.,EAVE,p.get("gable_pitch",.86),pitch,p.get("sided",false))
		var peak := EAVE+(gw*.5+OVER)*float(p.get("gable_pitch",.86))
		_louvre(Vector3(mid,lerpf(EAVE,peak,.56),gz+.02))
		_eave(Vector3(ea-(OVER if side > 0. else 0.),EAVE,OVER),Vector3(eb+(OVER if side < 0. else 0.),EAVE,OVER),Z)
	else:
		if out > .05:
			_hip(ga-OVER,gb+OVER,-gw*.6,gz+OVER,EAVE,pitch)
			_eave(Vector3(ga-OVER,EAVE,gz+OVER),Vector3(gb+OVER,EAVE,gz+OVER),Z)
			_eave(Vector3((gb if side < 0. else ga)-side*OVER,EAVE,OVER),Vector3((gb if side < 0. else ga)-side*OVER,EAVE,gz+OVER),-X*side)
			_eave(Vector3(ea-(OVER if side > 0. else -OVER),EAVE,OVER),Vector3(eb+(OVER if side < 0. else -OVER),EAVE,OVER),Z)
		else:
			_eave(Vector3(x0-OVER,EAVE,OVER),Vector3(x1+OVER,EAVE,OVER),Z)
	_roof_vents(0.,-d+2.9,EAVE+(2.9+OVER)*pitch,-pitch,3)
	if ridge > 0. and rng.randf() < .4: _dish(Vector3(x1*.86,EAVE+.55,-1.2))
	_spout(Vector3(ga+.22 if side < 0. else gb-.22,EAVE-.10,gz+OVER*.9),Vector3(ga+.14 if side < 0. else gb-.14,0,gz),Z)
	_spout(Vector3(eb-.10 if side < 0. else ea+.10,EAVE-.10,OVER*.9),Vector3(eb-.12 if side < 0. else ea+.12,0,0),Z)
	# Entrance.
	var pa := maxf(ea+.02,door_x-1.35)
	var pb := minf(eb-.02,door_x+1.35)
	if p.get("long_porch",false):
		pa = ea+.04
		pb = eb-.04
	_porch(pa,pb,0.,porch_out,door_x,p)
	# Lamps between and beside the garage doors, house number plate.
	var on: bool = p.get("coach",rng.randf() < .4)
	if p.get("single",false):
		for s: float in [-1.,1.]: _coach(Vector3(mid+s*2.72,2.02,gz+.012),Z,on,4.4 if s > 0. else 0.)
	else:
		_coach(Vector3(mid,2.10,gz+.012),Z,on,5.2)
	if p.has("number"): _number(Vector3(mid if not p.get("single",false) else mid+2.72,2.64 if not p.get("single",false) else 2.52,gz+.03),str(p.number))


func _oriel(cx: float, z: float) -> void:
	# Panelled box window carried on brackets.
	var w := 2.35
	var out := .56
	b.box(white,Vector3(cx,4.62,z+out*.5),Vector3(w,2.36,out),Basis.IDENTITY,Color.WHITE,["nz"])
	_unit(Vector3(cx,4.74,z+out+.078),X,Z,w-.36,1.50,true,true,rng.randf() < lit_share+.1)
	for s: float in [-1.,1.]:
		t.bbox(white,Vector3(cx+s*(w*.5-.06),4.62,z+out+.02),Vector3(.13,2.34,.06),Basis.IDENTITY,Color.WHITE,.006)
		_glass(Vector3(cx+s*(w*.5+.004),4.74,z+out*.5),-Z*s,X*s,.34,1.40,false,.7)
		b.box(white,Vector3(cx+s*.8,3.36,z+.2),Vector3(.10,.22,.40))
	for y: float in [3.50,3.90,5.58]: t.bbox(white,Vector3(cx,y,z+out+.03),Vector3(w+.06,.10,.09),Basis.IDENTITY,Color.WHITE,.008)
	_run_stain(Vector3(cx,3.44,z),X,Z,w,.5,.6)


func _louvre(c: Vector3) -> void:
	var front := Basis(X,PI*.5)
	t.cylinder(white,c-Z*.02,.27,.05,20,front)
	t.cylinder(dark,c-Z*.005,.215,.045,20,front)
	for i in 7:
		var y := -.17+i*.057
		t.box(white,c+Y*y+Z*.045,Vector3(2.*sqrt(maxf(.002,.0445-y*y)),.030,.014),Basis(X,-.6))


func _dish(at: Vector3) -> void:
	t.beam(zinc,at-Y*.5,at,.032,.032)
	dish(t,at,Vector3(.30,.42,.86))


# Offset satellite dish, 46 cm, with feed arm. Shared with number 238.
static func dish(m: MeshBuilder, at: Vector3, aim: Vector3) -> void:
	var skin := Mats.solid(Color("a9aaa8"),.42,.18)
	var steel := Mats.solid(Color("6f7376"),.45,.6)
	var n := aim.normalized()
	var u := Y.cross(n).normalized()
	var v := n.cross(u)
	const R := .235
	var rings := 5
	for r in rings:
		for i in 20:
			var pts := []
			for q in [[r,i],[r,i+1],[r+1,i+1],[r+1,i]]:
				var rad: float = R*q[0]/rings
				var a: float = q[1]*TAU/20.
				pts.append(at+(u*cos(a)+v*sin(a)*1.08)*rad+n*(rad*rad*.75))
			m.quad(skin,pts[0],pts[1],pts[2],pts[3],n)
			m.quad(skin,pts[0]-n*.006,pts[1]-n*.006,pts[2]-n*.006,pts[3]-n*.006,-n)
	var feed := at+n*.33-v*.10
	m.beam(steel,at-v*.25+n*.03,feed,.020,.026)
	m.cylinder(skin,feed-n*.01,.028,.10,12,Basis(u,-n,v))
	m.box(steel,at-n*.05,Vector3(.12,.15,.08),Basis(u,v,n))


func _number(at: Vector3, digits: String) -> void:
	var face := Basis(X,PI*.5)
	t.cylinder(iron,at-Z*.022,.13,.022,28,face)
	var glyphs := TextMesh.new()
	glyphs.text = digits
	glyphs.font_size = 64
	glyphs.pixel_size = .0016
	glyphs.depth = .005
	t.append_arrays(vinyl,glyphs.get_mesh_arrays(),Transform3D(Basis.IDENTITY,at+Z*.008-glyphs.get_aabb().get_center()))


# ------------------------------------------------------------------ distance

# Skyline version: same massing and windows, no relief.
func _plain(p: Dictionary) -> void:
	var w: float = p.w
	var d: float = p.d
	var gw: float = p.garage
	var out: float = p.get("out",0.)
	var pitch: float = p.get("pitch",.68)
	var ga := -w*.5 if p.side < 0. else w*.5-gw
	var mid := ga+gw*.5
	b.box(clay,Vector3(0,EAVE*.5,-d*.5),Vector3(w,EAVE,d),Basis.IDENTITY,Color.WHITE,["ny","py"])
	if out > .05: b.box(clay,Vector3(mid,EAVE*.5,out*.5),Vector3(gw,EAVE,out),Basis.IDENTITY,Color.WHITE,["ny","py","nz"])
	_hip(-w*.5-OVER,w*.5+OVER,-d-OVER,OVER,EAVE,pitch)
	for e in [[Vector3(-w*.5-OVER,EAVE,OVER),Vector3(w*.5+OVER,EAVE,OVER),Z],
			[Vector3(-w*.5-OVER,EAVE,-d-OVER),Vector3(-w*.5-OVER,EAVE,OVER),-X],
			[Vector3(w*.5+OVER,EAVE,-d-OVER),Vector3(w*.5+OVER,EAVE,OVER),X],
			[Vector3(-w*.5-OVER,EAVE,-d-OVER),Vector3(w*.5+OVER,EAVE,-d-OVER),-Z]]: _eave(e[0],e[1],e[2],false)
	if p.get("gable",true): _gable(ga,ga+gw,out,0.,EAVE,p.get("gable_pitch",.86),pitch)
	for s: float in [-1.,1.]:
		b.box(paint,Vector3(mid+s*(gw*.25-.02),1.15,out+.02),Vector3(2.44,2.2,.05),Basis.IDENTITY,Color("cfcbc0"),["nz","ny"])
		_glass(Vector3(mid+s*gw*.255,4.70,out+.02),X,Z,1.4,1.4,rng.randf() < lit_share)
		for z: float in [-d*.3,-d*.7]:
			if rng.randf() < .5: _glass(Vector3(s*(w*.5+.02),4.6,z),-Z*s,X*s,.9,1.2,rng.randf() < lit_share*.5)
		_glass(Vector3(s*w*.25,4.65,-d-.02),-X,-Z,1.4,1.3,rng.randf() < lit_share)
		_glass(Vector3(s*w*.25,1.6,-d-.02),-X,-Z,1.6,1.4,rng.randf() < lit_share)
	var ex := (ga+gw+w*.5)*.5 if p.side < 0. else (-w*.5+ga)*.5
	_glass(Vector3(ex,4.7,.02),X,Z,1.1,1.4,rng.randf() < lit_share)
	b.box(paint,Vector3(ex,1.5,.02),Vector3(1.0,2.1,.05),Basis.IDENTITY,DOORS[rng.randi()%DOORS.size()],["nz","ny"])
	b.box(slab,Vector3(ex,.23,.7),Vector3(2.4,.46,1.4),Basis.IDENTITY,Color.WHITE,["ny","nz"])
	_skirt(ex-1.25,ex+1.25,0.,PLATE-.1,1.5,.6)
	for s: float in [-1.05,1.05]: b.box(white,Vector3(ex+s,1.65,1.3),Vector3(.2,2.4,.2),Basis.IDENTITY,Color.WHITE,["ny","py"])
	if rng.randf() < .45: g.box(glow,Vector3(ex+.7,2.2,.08),Vector3(.12,.2,.1))
