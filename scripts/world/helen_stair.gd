extends RefCounted
## Quarter-turn oak stair, laid out from the monochrome hall photograph: first
## step beside the TV-room opening, wall with the small framed print behind it,
## open string towards the dining table, separate guard at the basement well.
## Radii, going and the exact turn are inferred. 15 risers of 180 mm.
const U := Vector3.UP
const FLOOR := .50
const RISE := 2.70
const LANDING := FLOOR+RISE
const N := 15
const RISER := RISE/N
const CENTRE := Vector2(3.73,11.80)       # x, z
const STRING := 1.15                      # open string, towards the room
const TURN := 116.0                       # degrees, from due west
const GOING := TURN/(N-1)
const NORTH := 9.70                       # finished wall faces
const WEST := 1.63
const PIER := 3.88                        # free end of the north wall
const RAIL := 1.186                       # handrail and baluster centre line
const RAIL_H := .879
const TREAD := .034
const NOSE := .026
const SOFFIT := .18
const PANEL := 58.0                       # closed below the string up to here
const WELL := 2.631                       # east edge of the basement opening
const WELL_END := 12.22
const POST := .092
# Opening through the upper floor.
const EYE := .80
const EDGE_X := 3.456
const EDGE_A := 20.0
const RAIL_SECTION := [
	Vector2(-.026,-.030),Vector2(.026,-.030),Vector2(.030,-.026),
	Vector2(.030,-.014),Vector2(.025,-.008),Vector2(.025,-.003),
	Vector2(.032,.003),Vector2(.034,.012),Vector2(.031,.024),
	Vector2(.022,.033),Vector2(.010,.037),Vector2(-.010,.037),
	Vector2(-.022,.033),Vector2(-.031,.024),Vector2(-.034,.012),
	Vector2(-.032,.003),Vector2(-.025,-.003),Vector2(-.025,-.008),
	Vector2(-.030,-.014),Vector2(-.030,-.026)]
const BEAD := [Vector2(-.009,-.011),Vector2(.004,-.011),Vector2(.010,-.005),Vector2(.010,.005),
	Vector2(.004,.011),Vector2(-.009,.011)]
const SHOE := [Vector2(-.031,0.),Vector2(.031,0.),Vector2(.031,.014),Vector2(.021,.028),
	Vector2(-.021,.028),Vector2(-.031,.014)]

var b: MeshBuilder
var kit: HouseKit
var oak: Material
var wall: Material
var faces := PackedVector3Array()


func _init(builder: MeshBuilder, house: HouseKit) -> void:
	b = builder
	kit = house
	oak = Mats.oak()
	wall = Mats.painted_wall()


# ---------------------------------------------------------------- plan

static func at(r: float, deg: float, y := 0.) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(CENTRE.x-r*sin(a),y,CENTRE.y-r*cos(a))


## Distance from the centre to the finished walls.
static func reach(deg: float) -> float:
	var a := deg_to_rad(deg)
	var r := 9.
	if cos(a) > .001: r = minf(r,(CENTRE.y-NORTH)/cos(a))
	if sin(a) > .001: r = minf(r,(CENTRE.x-WEST)/sin(a))
	return r


static func corner() -> float:
	return rad_to_deg(atan2(CENTRE.x-WEST,CENTRE.y-NORTH))


## Line through the nosings.
static func pitch(deg: float) -> float:
	return FLOOR+RISER*(deg/GOING+1.)


static func under(deg: float) -> float:
	return FLOOR+RISER*deg/GOING-SOFFIT


static func samples(from: float, to: float, step: float) -> Array[float]:
	var out: Array[float] = []
	var n := maxi(1,ceili((to-from)/step-.001))
	for i in n+1: out.append(lerpf(from,to,float(i)/n))
	var c := corner()
	if c > from+.05 and c < to-.05 and not out.has(c):
		out.append(c)
		out.sort()
	return out


## Outline of the hole in the upper floor, clockwise from the north-west corner.
static func opening(grow := 0.) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(WEST,NORTH-grow),Vector2(EDGE_X+grow,NORTH-grow)])
	var r := EYE-grow
	var first := rad_to_deg(asin((CENTRE.x-EDGE_X-grow)/r))
	for i in 25:
		var q := at(r,lerpf(first,TURN,i/24.))
		p.append(Vector2(q.x,q.z))
	var end := at(reach(TURN),TURN)
	p.append(Vector2(end.x,end.z))
	return p


## Floor or ceiling around the opening. rect runs from the west wall face.
func deck(mat: Material, rect: Rect2, y: float, up: bool) -> void:
	var hole := opening()
	var p := PackedVector2Array([rect.position])
	p.append_array(hole)
	p.append(Vector2(rect.position.x,rect.end.y))
	p.append(rect.end)
	p.append(Vector2(rect.end.x,rect.position.y))
	var index := Geometry2D.triangulate_polygon(p)
	assert(not index.is_empty())
	for i in range(0,index.size(),3):
		var q := [p[index[i]],p[index[i+1]],p[index[i+2]]]
		b.tri(mat,Vector3(q[0].x,y,q[0].y),Vector3(q[1].x,y,q[1].y),Vector3(q[2].x,y,q[2].y),U if up else -U)
		if up:
			for v: Vector2 in q: faces.append(Vector3(v.x,y,v.y))


## Painted fascia between the ceiling and the upper boards, with an oak nosing.
func reveal(low: float, high: float) -> void:
	var p := opening()
	for i in p.size():
		var a: Vector2 = p[i]
		var d: Vector2 = p[(i+1)%p.size()]
		var v := (d-a).normalized()
		var n := Vector3(-v.y,0,v.x)
		# The west side continues the wall. Everywhere else is a painted fascia.
		var o := n*.0015
		b.quad(wall if i == p.size()-1 else kit.enamel,Vector3(a.x,low,a.y)+o,Vector3(d.x,low,d.y)+o,Vector3(d.x,high,d.y)+o,Vector3(a.x,high,a.y)+o,n)
	var line := PackedVector3Array()
	for i in p.size(): line.append(Vector3(p[i].x,high-.012,p[i].y))
	sweep(oak,BEAD,line)
	line = PackedVector3Array()
	for i in p.size(): line.append(Vector3(p[i].x,low+.010,p[i].y))
	sweep(kit.enamel,BEAD,line)
	b.quad(wall,Vector3(WEST+.001,low-.02,NORTH),Vector3(WEST+.001,low-.02,12.86),Vector3(WEST+.001,low,12.86),Vector3(WEST+.001,low,NORTH),Vector3.RIGHT)


# ---------------------------------------------------------------- turning

## Carry a plumb section along a path, mitred in plan.
func sweep(mat: Material, section: Array, path: PackedVector3Array, caps := false) -> void:
	var n := section.size()
	var rings := []
	var length := 0.
	var girth := [0.]
	for i in n: girth.append(girth[i]+(section[(i+1)%n] as Vector2).distance_to(section[i]))
	var area := 0.
	for i in n: area += (section[i] as Vector2).cross(section[(i+1)%n])
	var facing := signf(area)
	for i in path.size():
		var t0 := path[i]-path[maxi(0,i-1)]
		var t1 := path[mini(path.size()-1,i+1)]-path[i]
		if i == 0: t0 = t1
		if i == path.size()-1: t1 = t0
		var f0 := Vector3(t0.x,0,t0.z).normalized()
		var f1 := Vector3(t1.x,0,t1.z).normalized()
		var mean := (f0+f1).normalized()
		var side := U.cross(mean)/maxf(.35,mean.dot(f0))
		if i > 0: length += t0.length()
		var pts := []
		var nn := []
		for j in n:
			var v: Vector2 = section[j]
			var before: Vector2 = section[(j-1+n)%n]
			var after: Vector2 = section[(j+1)%n]
			var e0 := (v-before).normalized()
			var e1 := (after-v).normalized()
			var blend := e0.dot(e1) > .55
			var pair := []
			for e: Vector2 in ([e0+e1,e0+e1] if blend else [e0,e1]):
				var out := Vector2(e.y,-e.x)*facing
				pair.append((U.cross(mean)*out.x+U*out.y).normalized())
			pts.append(path[i]+side*v.x+U*v.y)
			nn.append(pair)
		rings.append([pts,nn,length])
	for i in range(1,rings.size()):
		var a: Array = rings[i-1]
		var d: Array = rings[i]
		for j in n:
			var k := (j+1)%n
			b.quad(mat,a[0][j],d[0][j],d[0][k],a[0][k],a[1][j][1]+a[1][k][0],Color.WHITE,
				PackedVector2Array([Vector2(a[2],girth[j]),Vector2(d[2],girth[j]),Vector2(d[2],girth[j+1]),Vector2(a[2],girth[j+1])]),
				PackedVector2Array(),[a[1][j][1],d[1][j][1],d[1][k][0],a[1][k][0]])
	if caps:
		for i in [0,rings.size()-1]:
			var q: Array = rings[i][0]
			b.poly(mat,q,(path[1]-path[0]) * (-1. if i==0 else 1.) if i==0 else path[i]-path[i-1])


## Lathe with rounded normals, breaking them on sharp fillets.
func lathe(mat: Material, base: Vector3, profile: Array, segments := 14) -> void:
	# profile entries are (height, radius)
	for i in profile.size()-1:
		var p: Vector2 = profile[i]
		var q: Vector2 = profile[i+1]
		var m := Vector2(q.x-p.x,q.y-p.y)
		var face := Vector2(-m.y,m.x).normalized()      # (along axis, radial)
		var lo := face
		var hi := face
		if i > 0:
			var o: Vector2 = p-profile[i-1]
			var g := Vector2(-o.y,o.x).normalized()
			if g.dot(face) > .55: lo = (g+face).normalized()
		if i < profile.size()-2:
			var o: Vector2 = profile[i+2]-q
			var g := Vector2(-o.y,o.x).normalized()
			if g.dot(face) > .55: hi = (g+face).normalized()
		for j in segments:
			var a0 := TAU*j/segments
			var a1 := TAU*(j+1)/segments
			var r0 := Vector3(cos(a0),0,sin(a0))
			var r1 := Vector3(cos(a1),0,sin(a1))
			b.quad(mat,base+r0*p.y+U*p.x,base+r1*p.y+U*p.x,base+r1*q.y+U*q.x,base+r0*q.y+U*q.x,
				(r0+r1)*face.y+U*face.x,Color.WHITE,
				PackedVector2Array([Vector2(p.x,a0*.03),Vector2(p.x,a1*.03),Vector2(q.x,a1*.03),Vector2(q.x,a0*.03)]),
				PackedVector2Array(),[r0*lo.y+U*lo.x,r1*lo.y+U*lo.x,r1*hi.y+U*hi.x,r0*hi.y+U*hi.x])


## A turned pin with a square foot. top is cut to the rail.
func pin(p: Vector3, h: float, yaw := 0.) -> void:
	var turn := Basis(U,yaw)
	b.bbox(oak,p+U*.098,Vector3(.033,.196,.033),turn,Color.WHITE,.002)
	var s := h-.196
	lathe(oak,p+U*.196,[Vector2(0,.0163),Vector2(.006,.0125),Vector2(.013,.0125),Vector2(.018,.0165),
		Vector2(.026,.0165),Vector2(.032,.0118),Vector2(.052,.0105),Vector2(.10,.0142),Vector2(.158,.0168),
		Vector2(.21,.0152),Vector2(.262,.0118),Vector2(.268,.0145),Vector2(.276,.0145),Vector2(.282,.0112),
		Vector2(s*.72,.0092),Vector2(s,.0083)],10)


## Newel with ball cap: square base, turned waist and an upper block for the rail.
func newel(p: Vector3, yaw := 0., h := 1.03) -> void:
	var turn := Basis(U,yaw)
	b.bbox(oak,p+U*.15,Vector3(POST,.30,POST),turn,Color.WHITE,.004)
	b.bbox(oak,p+U*(h-.155),Vector3(POST,.31,POST),turn,Color.WHITE,.004)
	var s := h-.61
	lathe(oak,p+U*.30,[Vector2(0,.043),Vector2(.012,.036),Vector2(.020,.036),Vector2(.028,.045),Vector2(.042,.045),
		Vector2(.052,.032),Vector2(.072,.028),Vector2(.12,.036),Vector2(.17,.041),Vector2(s*.52,.037),
		Vector2(s-.09,.029),Vector2(s-.07,.029),Vector2(s-.062,.038),Vector2(s-.046,.038),Vector2(s-.036,.031),
		Vector2(s-.014,.031),Vector2(s,.043)],20)
	lathe(oak,p+U*h,[Vector2(0,.046),Vector2(.006,.048),Vector2(.012,.045),Vector2(.016,.026),Vector2(.024,.022),
		Vector2(.031,.027),Vector2(.041,.041),Vector2(.053,.050),Vector2(.066,.0535),Vector2(.079,.050),
		Vector2(.091,.041),Vector2(.100,.027),Vector2(.105,.012),Vector2(.1062,.0)],22)


## Level guard on a base shoe. Newels take the marked vertices.
func guard(path: PackedVector3Array, posts: Array, spacing := .108) -> void:
	var foot := PackedVector3Array()
	var head := PackedVector3Array()
	var total := 0.
	var marks := [0.]
	for i in path.size():
		foot.append(path[i])
		head.append(path[i]+U*RAIL_H)
		if i > 0:
			total += path[i].distance_to(path[i-1])
			marks.append(total)
	sweep(oak,SHOE,foot)
	sweep(oak,RAIL_SECTION,head)
	var stops := []
	for i: int in posts:
		var d := path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]
		if i > 0 and i < path.size()-1: d = path[i+1]-path[i]
		newel(path[i],atan2(-d.z,d.x))
		stops.append(marks[i])
	if not stops.has(0.): stops.push_front(0.)
	if not stops.has(total): stops.append(total)
	for k in stops.size()-1:
		var a: float = stops[k]
		var d: float = stops[k+1]
		var n := maxi(1,roundi((d-a)/spacing))
		for j in range(1,n):
			var s := lerpf(a,d,float(j)/n)
			var i := 1
			while i < marks.size()-1 and marks[i] < s: i += 1
			var q := path[i-1].lerp(path[i],(s-marks[i-1])/(marks[i]-marks[i-1]))
			var v := path[i]-path[i-1]
			pin(q+U*.026,RAIL_H-.030-.026,atan2(-v.z,v.x))
	barrier(path,1.02)


# ---------------------------------------------------------------- collision

func barrier(path: PackedVector3Array, h: float, wide := .045) -> void:
	for i in range(1,path.size()):
		var a := path[i-1]
		var d := path[i]
		var n := U.cross(Vector3(d.x-a.x,0,d.z-a.z).normalized())*wide
		for s: float in [-1.,1.]:
			for q: Vector3 in [a+n*s,d+n*s,d+n*s+U*h,a+n*s,d+n*s+U*h,a+n*s+U*h]: faces.append(q)
		for q: Vector3 in [a-n+U*h,a+n+U*h,d+n+U*h,a-n+U*h,d+n+U*h,d-n+U*h]: faces.append(q)


func solidify(root: Node3D, id: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = id
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	root.add_child(body)
	faces = PackedVector3Array()
	return body


# ---------------------------------------------------------------- flight

func flight(root: Node3D) -> void:
	b.collide = false
	for j in N-1: _tread(j)
	for j in N: _riser(j)
	_string()
	_soffit()
	_enclosure()
	_skirts()
	_balustrade()
	_ramp()
	solidify(root,"OakStairs")


func _tread(j: int) -> void:
	var from := j*GOING
	var to := from+GOING
	var y := pitch(from)
	var lead := at(1.,from)-at(1.,from+.01)
	lead = lead.normalized()
	var axis := (at(2.,from+GOING*.5)-at(1.,from+GOING*.5)).normalized()
	var across := U.cross(axis)
	var layers := [Vector2(-TREAD,.011),Vector2(-TREAD+.005,.003),Vector2(-.018,0.),Vector2(-.007,.002),Vector2(-.002,.006),Vector2(0,.013)]
	var angles := samples(from,to,GOING/3.)
	var shells := []
	for l: Vector2 in layers:
		var inner := []
		var outer := []
		for a: float in angles:
			var i := at(STRING-.030+l.y,a,y+l.x)
			var o := at(reach(a),a,y+l.x)
			if is_equal_approx(a,from):
				i += lead*(NOSE-l.y)
				o += lead*(NOSE-l.y)
			inner.append(i)
			outer.append(o)
		shells.append([inner,outer])
	var shift := Vector2(j*.37,j*.193)
	var uv := func(p: Vector3) -> Vector2: return Vector2(p.dot(axis),p.dot(across)+p.y)+shift
	for m in [0,shells.size()-1]:
		var s: Array = shells[m]
		for k in angles.size()-1:
			var q := [s[0][k],s[1][k],s[1][k+1],s[0][k+1]]
			b.quad(oak,q[0],q[1],q[2],q[3],U if m else -U,Color.WHITE,PackedVector2Array([uv.call(q[0]),uv.call(q[1]),uv.call(q[2]),uv.call(q[3])]))
	for m in shells.size()-1:
		var lo: Array = shells[m]
		var hi: Array = shells[m+1]
		b.quad(oak,lo[0][0],lo[1][0],hi[1][0],hi[0][0],lead+U*(.8 if m>2 else (-.8 if m<1 else 0.)),Color.WHITE,
			PackedVector2Array([uv.call(lo[0][0]),uv.call(lo[1][0]),uv.call(hi[1][0]),uv.call(hi[0][0])]))
		for k in angles.size()-1:
			var out: Vector3 = (at(0.,0.)-lo[0][k]).normalized()
			b.quad(oak,lo[0][k],lo[0][k+1],hi[0][k+1],hi[0][k],Vector3(out.x,0,out.z)+U*(.8 if m>2 else (-.8 if m<1 else 0.)))


	# Return the nosing at the back of the open end.
	var rear := at(STRING+.002,to,y-TREAD)
	var tail := [rear]
	for sh: Array in shells: tail.append(sh[0][-1])
	tail.append(rear+U*TREAD)
	for k in range(1,tail.size()-1): b.tri(oak,tail[0],tail[k],tail[k+1],at(1.,to+.01)-at(1.,to))


func _riser(j: int) -> void:
	var a := j*GOING
	var lead := (at(1.,a)-at(1.,a+.01)).normalized()
	var lo := FLOOR+j*RISER-.002
	var hi := FLOOR+(j+1)*RISER-TREAD+.001
	var p := at(STRING,a)
	var q := at(reach(a),a)
	var w := p.distance_to(q)
	var s := j*.41
	b.quad(oak,Vector3(p.x,lo,p.z),Vector3(q.x,lo,q.z),Vector3(q.x,hi,q.z),Vector3(p.x,hi,p.z),lead,Color.WHITE,
		PackedVector2Array([Vector2(s,lo),Vector2(s+w,lo),Vector2(s+w,hi),Vector2(s,hi)]))
	# Scotia under each nosing.
	var e := lead*.0075
	b.beam(oak,Vector3(p.x,hi-.0075,p.z)+e,Vector3(q.x,hi-.0075,q.z)+e,.015,.015)
	if j == N-1:
		# Landing nosing along the last riser.
		b.beam(oak,Vector3(p.x,LANDING-.017,p.z)+lead*.004,Vector3(q.x,LANDING-.017,q.z)+lead*.004,.044,.034)


func _string() -> void:
	var line := PackedVector3Array()
	for j in N-1:
		var top := pitch(j*GOING)-TREAD
		for k in 4:
			var a0 := (j+k/4.)*GOING
			var a1 := (j+(k+1)/4.)*GOING
			var p := at(STRING,a0)
			var q := at(STRING,a1)
			var y0 := maxf(FLOOR,under(a0)-.022)
			var y1 := maxf(FLOOR,under(a1)-.022)
			var n := (at(0.,0.)-p)
			n = Vector3(n.x,0,n.z).normalized()
			var n1 := (at(0.,0.)-q)
			n1 = Vector3(n1.x,0,n1.z).normalized()
			var s0 := deg_to_rad(a0)*STRING
			var s1 := deg_to_rad(a1)*STRING
			b.quad(oak,Vector3(p.x,y0,p.z),Vector3(q.x,y1,q.z),Vector3(q.x,top,q.z),Vector3(p.x,top,p.z),n,Color.WHITE,
				PackedVector2Array([Vector2(s0,y0),Vector2(s1,y1),Vector2(s1,top),Vector2(s0,top)]),PackedVector2Array(),[n,n1,n1,n])
			if y0 > FLOOR+.001:
				b.quad(oak,Vector3(p.x,y0,p.z),Vector3(q.x,y1,q.z),at(STRING+.05,a1,y1),at(STRING+.05,a0,y0),-U)
				if line.is_empty(): line.append(at(STRING-.004,a0,y0+.012))
				line.append(at(STRING-.004,a1,y1+.012))
	sweep(oak,BEAD,line)


func _soffit() -> void:
	var angles := samples(SOFFIT/RISER*GOING+.4,TURN,GOING/3.)
	for i in angles.size()-1:
		var a: float = angles[i]
		var d: float = angles[i+1]
		b.quad(wall,at(STRING+.03,a,under(a)),at(reach(a),a,under(a)),at(reach(d),d,under(d)),at(STRING+.03,d,under(d)),-U)


	# Plaster behind the last riser, up to the ceiling.
	var near := at(STRING+.03,TURN+.05)
	var far := at(reach(TURN),TURN+.05)
	b.quad(wall,near+U*under(TURN),far+U*under(TURN),far+U*3.002,near+U*3.002,at(1.,TURN+.1)-at(1.,TURN))


func _enclosure() -> void:
	# Painted panel under the lower steps, returned to the basement well.
	var skirt := PackedVector3Array()
	var closed := PackedVector3Array()
	var angles := samples(0.,PANEL,GOING/3.)
	for i in angles.size()-1:
		var a: float = angles[i]
		var d: float = angles[i+1]
		var y0 := maxf(FLOOR,under(a)-.012)
		var y1 := maxf(FLOOR,under(d)-.012)
		if y1 > FLOOR+.002:
			b.quad(wall,at(STRING+.006,a,FLOOR),at(STRING+.006,d,FLOOR),at(STRING+.006,d,y1),at(STRING+.006,a,y0),at(0.,0.)-at(1.,(a+d)*.5))
		closed.append(at(STRING,a,FLOOR))
	closed.append(at(STRING,PANEL,FLOOR))
	barrier(closed,1.0)
	for a: float in samples(14.4,PANEL,GOING/2.): skirt.append(at(STRING+.006,a,FLOOR))
	skirt.append(Vector3(WELL,FLOOR,at(STRING+.006,PANEL).z))
	run(skirt,HouseKit.BASE)
	var p := at(STRING+.006,PANEL)
	b.quad(wall,Vector3(p.x,FLOOR,p.z),Vector3(WELL,FLOOR,p.z),Vector3(WELL,_under_at(WELL,p.z),p.z),Vector3(p.x,under(PANEL),p.z),Vector3.BACK)
	var n := 12
	for i in n:
		var z0 := lerpf(NORTH,p.z,float(i)/n)
		var z1 := lerpf(NORTH,p.z,float(i+1)/n)
		b.quad(wall,Vector3(WELL,FLOOR-.10,z0),Vector3(WELL,FLOOR-.10,z1),Vector3(WELL,maxf(FLOOR,_under_at(WELL,z1)),z1),Vector3(WELL,maxf(FLOOR,_under_at(WELL,z0)),z0),Vector3.LEFT)


## Skirting or crown with proper corners. The wall is to the right of the path.
func run(path: PackedVector3Array, profile: Array, hang := false) -> void:
	var section := []
	for v: Vector2 in profile: section.append(Vector2(v.y,-v.x if hang else v.x)*.001)
	section.append(Vector2(-.001,section[-1].y))
	section.append(Vector2(-.001,section[0].y))
	sweep(kit.enamel,section,path,true)


static func _under_at(x: float, z: float) -> float:
	return under(rad_to_deg(atan2(CENTRE.x-x,CENTRE.y-z)))


func _skirts() -> void:
	# Oak skirting let into both walls, parallel with the nosings.
	var angles := samples(-1.5,TURN,GOING/2.)
	for i in angles.size()-1:
		var a: float = angles[i]
		var d: float = angles[i+1]
		var p := at(reach(maxf(a,.0)) if a > 0. else (CENTRE.y-NORTH)/cos(deg_to_rad(a)),a)
		var q := at(reach(maxf(d,.0)) if d > 0. else (CENTRE.y-NORTH)/cos(deg_to_rad(d)),d)
		var n := Vector3.BACK if d <= corner()+.01 else Vector3.RIGHT
		var y0 := pitch(a)+.060
		var y1 := pitch(d)+.060
		var o := n*.017
		b.quad(oak,p+U*maxf(FLOOR,y0-.40)+o,q+U*maxf(FLOOR,y1-.40)+o,q+U*y1+o,p+U*y0+o,n)
		b.quad(oak,p+U*y0+o,q+U*y1+o,q+U*y1,p+U*y0,U)
	var end := at((CENTRE.y-NORTH)/cos(deg_to_rad(-1.5)),-1.5)
	b.box(oak,Vector3(end.x-.004,(FLOOR+pitch(-1.5)+.06)*.5,end.z+.0085),Vector3(.008,pitch(-1.5)+.06-FLOOR,.017))


func _balustrade() -> void:
	var foot := at(RAIL,-3.2,FLOOR)
	var head := at(RAIL,TURN+3.4,LANDING)
	newel(foot,deg_to_rad(-3.2),1.13)
	newel(head,deg_to_rad(TURN),1.03)
	var line := PackedVector3Array()
	for i in 72:
		var a := lerpf(-3.2,TURN+3.4,i/71.)
		var y := pitch(clampf(a,0.,TURN))+RAIL_H
		# Ease into the level blocks at both posts.
		y -= .5*RISER*maxf(0.,1.-a/GOING*1.2)*.35
		line.append(at(RAIL,a,y))
	sweep(oak,RAIL_SECTION,line)
	for j in N-1:
		for f: float in [.24,.74]:
			var a := (j+f)*GOING
			var y := pitch(j*GOING)
			pin(at(RAIL,a,y),pitch(a)+RAIL_H-.030-y,-deg_to_rad(a))


## The feet follow a smooth helical ramp just under the nosings.
func _ramp() -> void:
	var first := -6.
	var last := TURN-1.5
	var angles := samples(first,last,GOING/2.)
	for i in angles.size()-1:
		var a: float = angles[i]
		var d: float = angles[i+1]
		var y0 := FLOOR+RISE*(a-first)/(last-first)
		var y1 := FLOOR+RISE*(d-first)/(last-first)
		var r0 := (CENTRE.y-NORTH)/cos(deg_to_rad(a)) if a < 0. else reach(a)
		var r1 := (CENTRE.y-NORTH)/cos(deg_to_rad(d)) if d < 0. else reach(d)
		var q := [at(STRING-.03,a,y0),at(r0,a,y0),at(r1,d,y1),at(STRING-.03,d,y1)]
		for k: int in [0,1,2,0,2,3]: faces.append(q[k])
	for q: Array in [[at(STRING-.03,last,LANDING),at(reach(last),last,LANDING),at(reach(TURN+4.),TURN+4.,LANDING),at(STRING-.03,TURN+4.,LANDING)]]:
		for k: int in [0,1,2,0,2,3]: faces.append(q[k])
	var rail := PackedVector3Array()
	for i in 37:
		var a := lerpf(-3.2,TURN+3.,i/36.)
		rail.append(at(RAIL,a,maxf(FLOOR,pitch(a)-RISER*1.3)))
	barrier(rail,1.15)


## Balustrade beside the basement steps and the rail on the opposite wall.
func well_guard(root: Node3D) -> void:
	var x := WELL+.048
	var from := at(STRING,PANEL).z+.05
	guard(PackedVector3Array([Vector3(x,FLOOR,from),Vector3(x,FLOOR,WELL_END+.02)]),[0,1],.094)
	b.bbox(oak,Vector3(WELL+.004,FLOOR-.004,(from+WELL_END)*.5),Vector3(.030,.020,WELL_END-from+.06),Basis.IDENTITY,Color.WHITE,.004)
	var rail := PackedVector3Array()
	for i in 12:
		var z := lerpf(9.55,WELL_END+.10,i/11.)
		rail.append(Vector3(WEST+.072,FLOOR+minf(0.,(z-WELL_END)*RISE/3.12)+.90,z))
	sweep(oak,RAIL_SECTION,rail,true)
	var brass := Mats.solid(Color("9c7f4f"),.34,.72)
	for i in [1,5,10]:
		var p := rail[i]
		b.cylinder(brass,Vector3(WEST,p.y-.085,p.z),.026,.006,18,Basis(Vector3.BACK,-PI*.5))
		b.beam(brass,Vector3(WEST+.004,p.y-.085,p.z),Vector3(WEST+.072,p.y-.075,p.z),.011,.011)
		b.beam(brass,Vector3(WEST+.072,p.y-.075,p.z),Vector3(WEST+.072,p.y-.028,p.z),.011,.011)
	solidify(root,"WellGuard")


## Upstairs, around the opening and back to the last step.
func upper_guard(root: Node3D) -> void:
	var g := .072
	var p := PackedVector3Array([Vector3(WEST+.085,LANDING,NORTH-g),Vector3(EDGE_X+g,LANDING,NORTH-g)])
	var r := EYE-g
	var first := rad_to_deg(asin((CENTRE.x-EDGE_X-g)/r))
	for i in 25: p.append(at(r,lerpf(first,TURN+4.5,i/24.),LANDING))
	var last := p.size()-1
	guard(p,[0,1,last])
	guard(PackedVector3Array([p[last],at(RAIL,TURN+3.4,LANDING)]),[],.1)
	solidify(root,"LandingGuard")
