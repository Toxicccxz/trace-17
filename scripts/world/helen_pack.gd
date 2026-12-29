extends RefCounted
## One trial account mentions a baby blue backpack in the bedroom.
## The cut, sewn pockets, hardware, degree of wear and position are inferred.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIDE := 80
const DEPTH := 34
var b := MeshBuilder.new()
var powder := Mats.pbr("cotton_jersey",.166,Color("abd6ec"),{"rough":.86,"normal":.61})
var bound := Mats.pbr("cotton_jersey",.137,Color("739ab6"),{"rough":.91,"normal":.82})
var lining := Mats.pbr("cotton_jersey",.204,Color("424f5b"),{"rough":1.09,"normal":.72})
var welt := Mats.solid(Color("5c7990"),.66)
var teeth := Mats.solid(Color("333f49"),.47)
var nickel := Mats.solid(Color("bcc4c6"),.31,.81)
var thread := Mats.solid(Color("d4dddf"),.86)


func build(home: Node3D) -> void:
	b.collide = false
	# Leave room for the loose shoulder straps behind the bag, clear of the quilt.
	b.xf = Transform3D(Basis(Y,.081),Vector3(-.68,3.202,10.89))
	for pouch: bool in [false,true]:
		_shell(pouch)
		_zip(pouch)
		# Cord sewn into the front gusset, following the compressed base.
		var curve := PackedVector3Array()
		for j in SIDE+1:
			curve.append(_point(pouch,j*TAU/SIDE,-.789,.0007))
		_binding(curve,.0018,welt)
	_badge()
	_straps()
	b.commit(home,"Daypack")
	var body := StaticBody3D.new()
	body.name = "DaypackBounds"
	body.transform = b.xf
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(.286,.38,.221)
	collider.shape = shape
	collider.position = Vector3(-.009,.192,-.025)
	body.add_child(collider)
	home.add_child(body)


func _power(x: float, exponent: float) -> float:
	return signf(x)*pow(absf(x),exponent)


# Rounded triangular crown and a broad flat base. Parameter k runs from
# front to back. Surface, edging and both zipper tapes share the same folds.
func _point(pocket: bool, a: float, k: float, seam := 0.) -> Vector3:
	var f := pow(maxf(0.,1.-pow(absf(k),3.35)),.299)
	var t := cos(a)
	var u := _power(sin(a),.73)
	# A softened exponent avoids a hard crease where the crown meets the sides.
	var v := t*pow(.035+.965*t*t,-.08 if t>0. else -.31)
	var w := .121 if pocket else .155
	var h := .081 if pocket else .203
	var x := u*w*f*(1.-(.066 if pocket else .145)*maxf(v,0.))
	var y := (.127 if pocket else .203)+v*h*f
	var z := (-.100 if pocket else 0.)+k*(.045 if pocket else .091)
	var face := smoothstep(.41,.98,absf(k))
	var slack := sin(y*78.+u*3.4+z*8.)*.002+sin(y*154.-u*2.9)*.0011
	var gather := sin(84.*x-36.*y+.42*sin(102.*y))
	var edge := exp(-pow((y-.055)/.084,2.))
	z += .148*y-.027+face*(slack+gather*.0032*edge)
	x += .007*sin(9.*y)-.042*y+u*f*(slack+.0036*edge*sin(94.*z+35.*y))
	y += smoothstep(.008,.04,y)*(.002*gather*absf(u)+x*.023)
	if not pocket:
		# Flatten the underside under its own weight, including the stitched edge.
		y = maxf(0.,y-.017*(1.-smoothstep(.022,.095,y)))
		y -= smoothstep(.34,.414,y)*(.010*sin(11.*a+.7)*f*.30+.016*exp(-pow((x+.022)/.048,2.)))
		z += .008*face*exp(-pow((x-.038)/.055,2.)-pow((y-.26)/.091,2.))
	else:
		y += .005*x/.134
	return Vector3(x,y,z)+Vector3(u,v,k*.25).normalized()*seam


func _shell(pocket: bool) -> void:
	var mesh := PackedVector3Array()
	var ns := PackedVector3Array()
	var uv := PackedVector2Array()
	var last := SIDE+1
	for j in DEPTH+1:
		var k := sin(PI*(float(j)/DEPTH-.5))*.999998
		for i in last:
			var a := TAU*float(i%SIDE)/SIDE
			var pt := _point(pocket,a,k)
			mesh.append(pt)
			# Unfold the face toward the side seams without rotating the weave.
			uv.append(Vector2(pt.x+.062*sin(a)*pow(1.-absf(k),2.),-pt.y-.051*cos(a)*pow(1.-absf(k),2.)))
	for j in DEPTH+1:
		for i in last:
			var n := j*last+i
			var along := mesh[j*last+((i+1)%SIDE)]-mesh[j*last+((i+SIDE-1)%SIDE)]
			var across := mesh[mini(DEPTH,j+1)*last+i]-mesh[maxi(j-1,0)*last+i]
			var normal := across.cross(along).normalized()
			if j==0 or j==DEPTH: normal = -Z if j==0 else Z
			ns.append(normal)
	# Cross sections use smooth normals. The back panel is a darker woven cloth.
	for j in DEPTH:
		for i in SIDE:
			var p := j*last+i
			var q := p+last
			var mat := powder
			if not pocket and j>=DEPTH-6:
				mat = bound
			var normal := ns[p]+ns[p+1]+ns[q+1]+ns[q]
			b.quad(mat,mesh[p],mesh[p+1],mesh[q+1],mesh[q],normal,
				Color.WHITE,PackedVector2Array([uv[p],uv[p+1],uv[q+1],uv[q]]),PackedVector2Array(),
				[ns[p],ns[p+1],ns[q+1],ns[q]])
	b.poly(powder,Array(mesh.slice(0,SIDE)),-Z)
	b.poly(powder if pocket else bound,Array(mesh.slice(DEPTH*last,DEPTH*last+SIDE)),Z)


# Generate continuous curved straps, piping and webbing by transporting
# an elliptical section along each path, including the return behind the bag.
func _binding(curve: PackedVector3Array, width: float, mat: Material, axis := Vector3.ZERO, thickness := 0.) -> void:
	var last := PackedVector3Array()
	var old := PackedVector3Array()
	var start := 0.
	var count := 8 if thickness==0. else 12
	var ref := Z if axis==Vector3.ZERO else axis
	for j in curve.size():
		var p := curve[j]
		var tangent := (curve[mini(j+1,curve.size()-1)]-curve[maxi(0,j-1)]).normalized()
		var side := tangent.cross(ref).normalized()
		if side.length_squared()<.01: side = tangent.cross(Y).normalized()
		var across := side.cross(tangent).normalized()
		var row := PackedVector3Array()
		var normals := PackedVector3Array()
		var height := width if thickness==0. else thickness
		var end := start if j==0 else start+p.distance_to(curve[j-1])
		for i in count:
			var a := TAU*i/count
			row.append(p+across*width*cos(a)+side*height*sin(a))
			normals.append((across*height*cos(a)+side*width*sin(a)).normalized())
		if j:
			for i in count:
				var k := (i+1)%count
				var u := width*TAU*i/count
				var v := width*TAU*(i+1)/count
				var uv := PackedVector2Array([Vector2(u,start),Vector2(v,start),Vector2(v,end),Vector2(u,end)])
				b.quad(mat,last[i],last[k],row[k],row[i],normals[i]+normals[k],
					Color.WHITE,uv,PackedVector2Array(),[old[i],old[k],normals[k],normals[i]])
		last=row
		old=normals
		start=end


func _zip(pocket: bool) -> void:
	var k := -.18 if pocket else -.098
	var end := 1.49 if pocket else 2.09
	var pitch := .0044
	var band := PackedVector3Array()
	var zip := PackedVector3Array()
	var stitch := PackedVector3Array()
	for i in 121:
		var a := end*(i/60.-1.)
		band.append(_point(pocket,a,k,.0006))
		zip.append(_point(pocket,a,k,.0024))
		stitch.append(_point(pocket,a,k-(.208 if pocket else .108),.0011))
	_binding(band,.0077,bound,Z,.0025)
	_binding(zip,.0028,teeth,Z,.0017)
	var accum := 0.
	for i in range(1,zip.size()):
		var seg := zip[i]-zip[i-1]
		var dt := seg.length()
		var d := seg.normalized()
		var side := Z.cross(d).normalized()
		var pose := Basis(d,side,d.cross(side))
		while accum<dt:
			var t := accum/dt
			var center := zip[i-1].lerp(zip[i],t)
			b.box(welt,center+side*.0016,Vector3(.0016,.001,.0054),pose)
			b.box(thread,stitch[i-1].lerp(stitch[i],t),Vector3(.0021,.0006,.0005),pose)
			accum += pitch
		accum -= dt
	for index:int in ([22] if pocket else [81,85]):
		var p := zip[index]
		var d := (zip[index+1]-zip[index-1]).normalized()
		var o := Z.cross(d).normalized()
		var rot := Basis(d,o,d.cross(o))
		b.bbox(nickel,p+o*.003,Vector3(.013,.006,.009),rot,Color.WHITE,.002)
		var end_p := p+o*.007-Z*.023-Y*.008
		b.beam(nickel,p+o*.005,end_p,.004,.003)
		for s:float in [-1.,1.]:
			b.beam(nickel,end_p+d*.003*s,end_p+d*.004*s-Z*.01,.002,.002)
		b.beam(nickel,end_p-d*.005-Z*.01,end_p+d*.005-Z*.01,.002,.002)


func _badge() -> void:
	# Unbranded diamond reinforcement with two narrow lash slots.
	var patch := Mats.solid(Color("b59170"),.69)
	var p := Vector3(-.006,.289,-.071)
	var rot := Basis(X,.134)
	b.bbox(patch,p,Vector3(.035,.035,.012),rot*Basis(Z,PI*.25),Color.WHITE,.0021)
	for side: float in [-1.,1.]:
		b.bbox(lining,p+rot*Vector3(.0043*side,0,-.0063),Vector3(.0026,.014,.0007),rot)


func _straps() -> void:
	var curve := PackedVector3Array()
	for j in 27:
		var a := PI*j/26.
		curve.append(Vector3(-.015+.054*cos(a),.367+.078*sin(a),.073+.025*sin(a)))
	_binding(curve,.010,bound,Z,.0029)
	for s:float in [-1.,1.]:
		# One strap has slumped farther to the side under its own weight.
		var drop := .032 if s<0. else .0
		var a := Vector3(-.011+.057*s,.334,.075)
		var c := Vector3(-.01+.117*s,.359,.197)
		var d := Vector3((.164+drop)*s,.197,.16)
		var e := Vector3((.121+drop)*s,.079,.106)
		curve.clear()
		for j in 25:
			curve.append(a.bezier_interpolate(c,d,e,j/24.))
		_binding(curve,.024,lining,X,.0071)
		for j in curve.size():
			var v := curve[mini(j+1,24)]-curve[maxi(0,j-1)]
			curve[j]+=v.cross(X).normalized()*.0043
		_binding(curve,.022,bound,X,.0042)
		var tab := Vector3(s*(.117+drop),.079,.108)
		curve.clear()
		for j in 21:
			curve.append((tab+Y*.037).bezier_interpolate(
				tab-Y*.021+Z*.03,Vector3(.139*s,.017,.097),Vector3(.102*s,.028,.027),j/20.))
		_binding(curve,.013,lining,X,.0022)
		var rot := Basis(X,.29)
		for side:float in [-1.,1.]:
			b.bbox(teeth,tab+rot*X*.016*side,Vector3(.004,.026,.005),rot)
		for side:float in [-1.,0.,1.]:
			b.bbox(teeth,tab+rot*(Y*.011*side+Z*.003),Vector3(.034,.004,.005),rot)
