extends RefCounted
## Period dressing for the kitchen. Only the presence of a handbag is reported.
## Material, cut, colour, table position and dishes are interpretive details.

const CHAIR := "res://assets/models/dining_chair_02/textures/dining_chair_02_"
const SIDES := 40
const ROWS := 20
const DECK := 1.3102
var b := MeshBuilder.new()
var edge := Mats.solid(Color("522b20"),.48)
var welt := Mats.solid(Color("381f18"),.51)
var thread := Mats.solid(Color("b3895d"),.76)
var brass := Mats.solid(Color("cb9856"),.31,.83)
var glaze := Mats.solid(Color("dedccc"),.24,0.,{"clearcoat":.43,"double":true})
var blue := Mats.solid(Color("294e6a"),.32,0.,{"double":true})


func build(root: Node3D) -> void:
	b.collide = false
	b.xf = Transform3D(Basis(Vector3.UP,.79),Vector3(-3.83,DECK,1.32))
	await _body(root)
	for side: float in [-1.,1.]:
		_handle(side)
		if Game.yield_build(): await root.get_tree().process_frame
	_zip()
	if Game.yield_build(): await root.get_tree().process_frame
	for specs in [[-4.78,1.09,.92],[-4.68,1.53,1.]]:
		b.xf = Transform3D(Basis.IDENTITY,Vector3(specs[0],DECK,specs[1]))
		_china(specs[2],false)
		if Game.yield_build(): await root.get_tree().process_frame
	b.xf = Transform3D(Basis.IDENTITY,Vector3(-4.37,DECK,1.10))
	_china(.67,true)
	_receipt()
	_chopsticks()
	b.commit(root,"KitchenStillLife")


# Sides of the bag pull in as they approach the zipper. Both handles anchor
# directly to the deformed surface. Fold frequency increases towards the base.
func _point(a: float, t: float) -> Vector3:
	var x := signf(cos(a))*pow(absf(cos(a)),.64)
	var z := signf(sin(a))*pow(absf(sin(a)),.64)
	var bulge := sin(PI*t)
	var depth := .066 + .013*bulge - .039*pow(t,3.)
	var fold := (.0031*sin(t*17.+a*3.3+x*4.) + .0023*sin(29.*t+6.*x-a))*sin(PI*sqrt(t))
	var dent := .011*pow(absf(x),6.)*sin(PI*t*.93)
	var tilt := t*(.003*sin(a*2.) + .006*x)
	var w := .151 + .016*bulge + .013*t - dent
	return Vector3(w*x+.009*t*t, t*(.209 + .036*x*x) + tilt, z*(depth+fold)-.006*t*t)


func _body(root: Node3D) -> void:
	# A continuous area of the scanned chair leather, avoiding stitch lines
	# and hardware in the furniture atlas. UVs follow the pinched panels.
	var hide := StandardMaterial3D.new()
	hide.albedo_texture = Mats.tex(CHAIR+"diff_1k.jpg")
	hide.albedo_color = Color(2.32,1.92,1.56)
	hide.normal_enabled = true
	hide.normal_texture = Mats.tex(CHAIR+"nor_gl_1k.jpg")
	hide.normal_scale = .74
	hide.roughness_texture = Mats.tex(CHAIR+"arm_1k.jpg")
	hide.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	hide.roughness = .79
	hide.metallic_specular = .37
	hide.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var grid := []
	for j in range(-1,ROWS+2):
		var points := PackedVector3Array()
		for i in SIDES:
			points.append(_point(TAU*i/SIDES,clampf(float(j)/ROWS,0.,1.)))
		grid.append(points)
	for j in ROWS:
		var normals := [PackedVector3Array(),PackedVector3Array()]
		for k in 2:
			var p: PackedVector3Array = grid[j+k+1]
			for i in SIDES:
				var up: Vector3 = grid[j+k+2][i]-grid[j+k][i]
				normals[k].append(up.cross(p[(i+1)%SIDES]-p[i-1]).normalized())
		var lower: PackedVector3Array = grid[j+1]
		var upper: PackedVector3Array = grid[j+2]
		for i in SIDES:
			var nxt := (i+1)%SIDES
			var uv := PackedVector2Array()
			for v: Vector3 in [lower[i],lower[nxt],upper[nxt],upper[i]]:
				uv.append(Vector2(.666 + v.x*.64 + v.z*.106,.663 - v.y*.83))
			var ns := [normals[0][i],normals[0][nxt],normals[1][nxt],normals[1][i]]
			b.quad(hide if j > 1 and j < ROWS-2 else edge,
				lower[i],lower[nxt],upper[nxt],upper[i],ns[0],Color.WHITE,uv,PackedVector2Array(),ns)
			if j in [2,ROWS-2]:
				_rod(welt,lower[i],lower[nxt],.0016)
			if i in [3,17,23,37]:
				_rod(edge,lower[i],upper[i],.0021)
			if j == ROWS-1:
				var a := _ridge(upper[i].x)
				var c := _ridge(upper[nxt].x)
				b.quad(edge,upper[i],upper[nxt],c,a,Vector3.UP)
				_rod(welt,upper[i],upper[nxt],.0016)
		if j % 4 == 0 and Game.yield_build(): await root.get_tree().process_frame
	b.poly(welt,Array(grid[1]),Vector3.DOWN)


func _ridge(x: float) -> Vector3:
	var u := (x-.009)/.164
	return Vector3(x,.212 + .036*u*u + .006*u,-.006)


func _zip() -> void:
	for i in 54:
		var x := -.139+.00545*i
		var p := _ridge(x)
		b.beam(welt,p,_ridge(x+.0055),.010,.0026)
		b.box(brass,p+Vector3(0,.0013,0),Vector3(.0038,.0015,.0043))
	var slider := _ridge(.116)
	b.bbox(brass,slider+Vector3.UP*.003,Vector3(.014,.006,.009))
	_rod(brass,slider+Vector3.UP*.005,slider+Vector3(.001,.003,.024),.0018)
	b.bbox(edge,slider+Vector3(.002,-.009,.031),Vector3(.009,.027,.003),Basis(Vector3.RIGHT,-.29))


func _rod(mat: Material, a: Vector3, c: Vector3, radius: float, tip := -1.) -> void:
	var direction := (c-a).normalized()
	if direction == Vector3.ZERO: return
	var axis := Basis(Quaternion(Vector3.UP,direction))
	b.cylinder(mat,a,radius,a.distance_to(c),7,axis,Color.WHITE,tip>0.,true,tip)


func _handle(side: float) -> void:
	var hinges := PackedVector3Array()
	for sx: float in [-1.,1.]:
		var angle := side*acos(sx*.53)
		var tongue := _point(angle,.96)+Vector3(0,.003,side*.006)
		var mount := _point(angle,.73)+Vector3(0,0,side*.004)
		var center := tongue+Vector3(0,.010,side*.002)
		hinges.append(center+Vector3.UP*.009)
		for n in 14:
			var a := TAU*n/14.
			var c := TAU*(n+1)/14.
			_rod(brass,center+Vector3(.011*cos(a),.009*sin(a),0),
					center+Vector3(.011*cos(c),.009*sin(c),0),.00185)
		var front := Vector3(0,0,side)
		var mid := _point(angle,.85)+front*.004
		for ends in [[mount,mid],[mid,tongue]]:
			var v: Vector3 = ends[0]
			var w: Vector3 = ends[1]
			var along := (w-v).normalized()
			var across := along.cross(Vector3.BACK).normalized()
			b.bbox(edge,(v+w)*.5,Vector3(.021,v.distance_to(w)+.003,.005),Basis(across,along,across.cross(along)))
			for s: float in [-1.,1.]:
				var seam := Vector3(s*.008,0,side*.00285)
				for n in 6:
					b.beam(thread,v.lerp(w,n/6.)+seam,v.lerp(w,(n+.55)/6.)+seam,.00068,.00068)
		_rod(brass,mount+Vector3.UP*.008,mount+Vector3.UP*.008+front*.005,.0039,.0036)
	# One strap stands upright. Its mate has fallen forward onto the bag.
	for i in 26:
		var a := _loop(hinges,i/26.,side)
		var c := _loop(hinges,(i+1)/26.,side)
		_rod(edge,a,c,.0066)
		_rod(thread,a+Vector3(0,0,side*.0064),c+Vector3(0,0,side*.0064),.00056)


func _loop(p: PackedVector3Array,t: float,side: float) -> Vector3:
	var bow := sin(t*PI)
	var pt := p[0].lerp(p[1],.5-.5*cos(t*PI))
	if side > 0.:
		pt += Vector3(.014*bow,-.143*bow,.062*sin(bow*1.9))
	else:
		pt += Vector3(.012*bow,.155*bow,-.032*bow)
	return pt


# Revolved foot, rolled rim, interior and cobalt bands. The inner glaze
# is a real surface, so transparent gaps never appear at oblique angles.
func _china(s: float, tea: bool) -> void:
	var profile := [Vector2(.028,0),Vector2(.032,.002),Vector2(.032,.009),
		Vector2(.044,.018),Vector2(.057,.042),Vector2(.061,.054),
		Vector2(.062,.057),Vector2(.063,.059),Vector2(.064,.062),
		Vector2(.065,.066),Vector2(.064,.068),Vector2(.062,.068),
		Vector2(.060,.066),Vector2(.056,.052),Vector2(.052,.042),
		Vector2(.041,.023),Vector2(.032,.017),Vector2(.024,.015)]
	var stretch := Vector2(s,1.16 if tea else s)
	for i in range(profile.size()-1):
		var a: Vector2 = profile[i]*stretch
		var c: Vector2 = profile[i+1]*stretch
		var start: Vector2 = a - profile[maxi(0,i-1)]*stretch + (c-a)
		var end: Vector2 = profile[mini(profile.size()-1,i+2)]*stretch - a
		var m := blue if i in [5,7,10] else glaze
		for j in 28:
			var u := Vector3(cos(TAU*j/28.),0,sin(TAU*j/28.))
			var v := Vector3(cos(TAU*(j+1)/28.),0,sin(TAU*(j+1)/28.))
			var ns := [(u*start.y-Vector3.UP*start.x).normalized(),
					(v*start.y-Vector3.UP*start.x).normalized(),
					(v*end.y-Vector3.UP*end.x).normalized(),
					(u*end.y-Vector3.UP*end.x).normalized()]
			b.quad(m,u*a.x+Vector3.UP*a.y,v*a.x+Vector3.UP*a.y,
					v*c.x+Vector3.UP*c.y,u*c.x+Vector3.UP*c.y,
					ns[0],Color.WHITE,PackedVector2Array(),PackedVector2Array(),ns)
	b.cylinder(glaze,Vector3.ZERO,.028*s,.015*stretch.y,28,Basis.IDENTITY,Color.WHITE,true,true,.024*s)
	if tea:
		var infusion := Mats.solid(Color("623317"),.125,0.,{"clearcoat":.72})
		b.cylinder(infusion,Vector3.UP*.051,.0355,.002,36)


func _chopsticks() -> void:
	var bamboo := Mats.solid(Color("b9854e"),.39)
	for s: float in [-1.,1.]:
		var pivot := Vector3(-4.75 if s<0. else -4.58,DECK,1.268 if s<0. else 1.389)
		b.xf = Transform3D(Basis(Vector3.UP,PI+.09 if s<0. else -.065),pivot)
		b.bbox(glaze,Vector3(-.066,.005,.001),Vector3(.018,.010,.045))
		for off: float in [-1.,1.]:
			var tip := Vector3(-.110,.014,.005*off)
			var grip := Vector3(.113,.0036,.008*off)
			_rod(bamboo,tip,grip,.0018,.0036)
			for k in 3:
				var u := .845+.036*k
				_rod(welt,tip.lerp(grip,u),tip.lerp(grip,u+.016),.00366,.00366)


func _receipt() -> void:
	b.xf = Transform3D(Basis(Vector3.UP,-.32),Vector3(-4.145,DECK,1.40))
	var paper := Mats.solid(Color("dedac5"),.91,0.,{"double":true})
	var toner := Mats.solid(Color("686158"),.88,0.,{"double":true})
	var rng := RandomNumberGenerator.new()
	rng.seed = 20101108
	for i in 32:
		var z := -.097+i*.006
		_strip(paper,-.038,.038,z,.006,.0)
		if i < 2 or i > 28 or i in [5,6,22]: continue
		if i in [3,24]:
			_strip(toner,-.032,.032,z,.002,.00034)
			continue
		for x in [-.029,-.014,.013]:
			_strip(toner,x,x+rng.randf_range(.006,.014),z,.001,.00034)
	for i in 30:
		var x := -.026 + .0017*i
		_strip(toner,x,x+rng.randf_range(.0004,.0012),.077,.012,.0004)


func _strip(mat: Material, x0: float, x1: float, z: float, length: float, y: float) -> void:
	var a := .0004 + y + pow(maxf(0.,absf(z)-.044),2.)*5.1
	var c := .0004 + y + pow(maxf(0.,absf(z+length)-.044),2.)*5.1
	b.quad(mat,Vector3(x0,a,z),Vector3(x1,a,z),Vector3(x1,c,z+length),Vector3(x0,c,z+length),Vector3.UP)
