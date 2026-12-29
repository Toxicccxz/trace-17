extends RefCounted
## Period dressing for the rear bedroom. The belongings are illustrative.
## A shared surface parametrization keeps the webbing sewn to the folds.
const FLOOR := 3.202
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const LENGTH := .305
const R := .118
var b := MeshBuilder.new()
var canvas := Mats.pbr("cotton_jersey",.33,Color("475a68"),{"normal":.67,"rough":.86})
var gusset := Mats.pbr("cotton_jersey",.28,Color("314251"),{"normal":.51,"rough":.81})
var tape := Mats.pbr("cotton_jersey",.215,Color("303234"),{"normal":.72,"rough":.77,"double":true})
var trim := Mats.solid(Color("bab19a"),.72)
var rubber := Mats.solid(Color("242220"),.66)
var nickel := Mats.solid(Color("a49981"),.35,.78)
var terry := Mats.pbr("cotton_jersey",.196,Color("dfd6bc"),{"normal":1.14,"rough":1.0})
var stripe := Mats.pbr("cotton_jersey",.196,Color("8a5650"),{"normal":1.14,"rough":1.0})


func build(home: Node3D) -> void:
	b.collide = false
	b.xf = Transform3D(Basis(Y,-.57),Vector3(4.362,FLOOR,.908))
	var body := StaticBody3D.new()
	body.name = "SportsBounds"
	home.add_child(body)
	var bag := CollisionShape3D.new()
	var barrel := BoxShape3D.new()
	barrel.size = Vector3(LENGTH*2.,.263,.304)
	bag.shape = barrel
	bag.transform = b.xf.translated_local(Y*.133)
	body.add_child(bag)
	_barrel()
	for s: float in [-1.,1.]:
		_end(s)
		_handle(s)
	_zip()
	b.xf = Transform3D(Basis(Y,.38)*Basis(X,-.44)*Basis(Z,.37),Vector3(4.183,FLOOR+R,1.237))
	var ball := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = R
	ball.shape = sphere
	ball.position = b.xf.origin
	body.add_child(ball)
	_ball()
	b.xf = Transform3D(Basis(Y,-.34),Vector3(4.593,FLOOR,1.463))
	_towel()
	b.commit(home,"WeekendBag")


func _cord(mat: Material, a: Vector3, c: Vector3, radius: float) -> void:
	var stem := c-a
	if stem.length_squared()<.00000001: return
	var axis := stem.normalized()
	var side := axis.cross(X if absf(axis.x)<.94 else Z).normalized()
	b.cylinder(mat,a-axis*.00042,radius,stem.length()+.00084,7,
			Basis(side,axis,side.cross(axis)),Color.WHITE,false)


# Underfilled canvas creases toward both ends and flattens against the carpet.
func _skin(x: float, t: float, extra := 0.) -> Vector3:
	var sag := 1.-pow(x/LENGTH,2.)
	var pinch := exp(-pow((absf(x)-.132)/.029,2.))
	var wrinkle := .0064*sin(t*4.+x*28.)+.0049*cos(x*39.-t*3.)+.0021*sin(x*64.+4.*t)
	var r := .157+.012*sag-.012*pinch+wrinkle*(.28+.72*sag)+extra
	var y := .129+cos(t)*r*(1.-.18*sag*maxf(0.,cos(t)))
	var z := r*sin(t)+.014*cos(t)*sag+.006*sin(18.*x)
	return Vector3(x,maxf(.001,y),z)


func _normal(x: float, t: float) -> Vector3:
	var across := _skin(x+.0004,t)-_skin(x-.0004,t)
	var around := _skin(x,t+.003)-_skin(x,t-.003)
	return around.cross(across).normalized()


func _barrel() -> void:
	var points := PackedVector3Array()
	var norms := PackedVector3Array()
	var tex := PackedVector2Array()
	const N := 48
	const M := 52
	for i in N+1:
		var x := lerpf(-LENGTH,LENGTH,float(i)/N)
		for j in M+1:
			var t := TAU*j/M
			points.append(_skin(x,t))
			norms.append(_normal(x,t))
			tex.append(Vector2(x,t*.164))
			if not i or not j: continue
			var a := points.size()-1
			var d := a-M-1
			b.quad(canvas if cos(t)>-.45 else gusset,points[a],points[a-1],points[d-1],points[d],
					norms[a],Color.WHITE,PackedVector2Array([tex[a],tex[a-1],tex[d-1],tex[d]]),
					PackedVector2Array(),[norms[a],norms[a-1],norms[d-1],norms[d]])


func _end(s: float) -> void:
	var x := s*LENGTH
	var center := Vector3(x,.124,0)
	var p := _skin(x,0.)
	for i in 52:
		var q := _skin(x,TAU*(i+1)/52.)
		for row in 5:
			var v := row*.2
			var w := v+.2
			var a := center+s*X*(.002+.019*(1.-v*v))
			var c := center+s*X*(.002+.019*(1.-w*w))
			var hi := a+(p-center)*v
			var lo := a+(q-center)*v
			if row == 0:
				b.tri(gusset,a,c+(p-center)*w,c+(q-center)*w,X*s)
			else:
				b.quad(gusset,hi,lo,c+(q-center)*w,c+(p-center)*w,X*s)
		_cord(trim,p+s*X*.002,q+s*X*.002,.0027)
		p=q
	# Binding, a riveted keeper and an oval metal shoulder-strap ring.
	var eye := Vector3(s*.32,.241,0.)
	b.bbox(tape,eye-Y*.031,Vector3(.013,.059,.037),Basis(Z,.16*s),Color.WHITE,.003)
	b.cylinder(nickel,eye-Y*.042,.0043,.013,10,Basis(Z,-s*PI/2.))
	for i in 20:
		var t := TAU*i/20.
		var u := TAU*(i+1)/20.
		_cord(nickel,eye+Vector3(.007*s,.019*cos(t),.026*sin(t)),
				eye+Vector3(.007*s,.019*cos(u),.026*sin(u)),.0026)


func _handle(s: float) -> void:
	for x: float in [-.132,.132]:
		for j in 32:
			var t := s*(.774+j*.049)
			var u := t+s*.049
			var a := _skin(x-.023,t,.003)
			var c := _skin(x+.023,t,.003)
			var d := _skin(x+.023,u,.003)
			var e := _skin(x-.023,u,.003)
			b.quad(tape,a,c,d,e,Vector3(0,cos(t),sin(t)))
			if j%2 == 0:
				for edge: float in [-.019,.019]:
					b.beam(trim,_skin(x+edge,t,.004),_skin(x+edge,u,.004),.0008,.0008)
	# The two loose straps slump toward each other at different heights.
	var left := _skin(-.132,.774*s,.003)
	var right := _skin(.132,.774*s,.003)
	for j in 44:
		var t := PI*j/44.
		var u := PI*(j+1)/44.
		b.quad(tape,_loop(left,right,s,t,-1.),_loop(left,right,s,u,-1.),
				_loop(left,right,s,u,1.),_loop(left,right,s,t,1.),Z*s)
		for side: float in [-1.,1.]:
			_cord(tape,_loop(left,right,s,t,side),_loop(left,right,s,u,side),.0017)


func _loop(a: Vector3, c: Vector3, s: float, t: float, edge: float) -> Vector3:
	var p := a.lerp(c,.5-.5*cos(t))
	p.y += sin(t)*(.156+s*.016+.013*cos(t))
	p.z -= s*sin(t)*(.087-.017*cos(t))
	return p+edge*(X*.022*cos(t)-Y*.018*sin(t)+Z*.008*sin(2.*t))


func _zip() -> void:
	for i in 84:
		var x := lerpf(-LENGTH,LENGTH,i/84.)
		var q := lerpf(-LENGTH,LENGTH,(i+1)/84.)
		b.quad(tape,_skin(x,-.079,.003),_skin(x,.079,.003),_skin(q,.079,.003),_skin(q,-.079,.003),Y)
		b.beam(rubber,_skin(x,0.,.005),_skin(q,0.,.005),.006,.0025)
		var tooth := _skin(x,0.,.006)+Z*(.001 if i%2 else -.001)
		b.box(nickel,tooth,Vector3(.002,.0017,.004))
	for s: float in [-1.,1.]:
		var p := _skin(-.207+s*.009,0.,.009)
		b.bbox(nickel,p,Vector3(.017,.005,.013),Basis.IDENTITY,Color.WHITE,.002)
		var pull := p+Vector3(s*.026,.006,.014)
		for d: float in [-.0038,.0038]:
			_cord(nickel,p+Z*d,pull+Z*d,.0016)
		_cord(nickel,pull-Z*.004,pull+Z*.004,.002)


# Pebbled rubber with four continuous panel seams. Rotate the ball independently
# of the bag to break the alignment with the floorboards.
func _ball() -> void:
	var skin := StandardMaterial3D.new()
	const ROOT := "res://assets/models/Ottoman_01/textures/Ottoman_01_"
	skin.normal_enabled = true
	skin.normal_texture = Mats.tex(ROOT+"nor_gl_1k.jpg")
	skin.roughness_texture = Mats.tex(ROOT+"arm_1k.jpg")
	skin.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	skin.uv1_scale = Vector3(5.,2.5,1.)
	skin.normal_scale = 1.36
	skin.roughness = 1.12
	skin.albedo_color = Color("a3542c")
	var sphere := SphereMesh.new()
	sphere.radius = R
	sphere.height = R*2.
	sphere.radial_segments = 56
	sphere.rings = 27
	b.append_arrays(skin,sphere.get_mesh_arrays(),Transform3D.IDENTITY)
	for seam in 4:
		var p := _channel(seam,0.)
		for i in 84:
			var q := _channel(seam,TAU*(i+1)/84.)
			_cord(rubber,p,q,.0027)
			p=q
	b.cylinder(rubber,X*.117,.0032,.0016,14,Basis(Z,-PI/2.))


func _channel(seam: int, t: float) -> Vector3:
	if seam==0: return Vector3(cos(t),sin(t),0.)*.117
	if seam==1: return Vector3(cos(t),0.,sin(t))*.117
	var lat := (.47+.29*cos(2.*t))*(1. if seam==2 else -1.)
	return Vector3(cos(t)*cos(lat),sin(t)*cos(lat),sin(lat))*.117


func _towel() -> void:
	for k in 3:
		var angle := .064*k
		var mid := Vector3(-.012*k,.011+.019*k,-.006*k)
		b.bbox(terry,mid,Vector3(.335,.021,.255),Basis(Y,angle),Color.WHITE,.01)
	# Raised warp bands wrap over the folded edges.
	for j in 3:
		var local := Basis(Y,.128)
		var off := Vector3(-.024,.049,-.012)
		var x := -.121+j*.012
		var width := .004 if j!=1 else .009
		b.box(stripe,off+local*Vector3(x,.011,0),Vector3(width,.001,.239),local)
		for s: float in [-1.,1.]:
			for i in 12:
				var t := PI*i/12.
				var u := PI*(i+1)/12.
				var p := Vector3(x,.0107*cos(t),s*(.118+.0107*sin(t)))
				var q := Vector3(x,.0107*cos(u),s*(.118+.0107*sin(u)))
				var d := X*width*.5
				b.quad(stripe,off+local*(p+d),off+local*(p-d),off+local*(q-d),off+local*(q+d),
						local*Vector3(0.,cos(t),s*sin(t)))
