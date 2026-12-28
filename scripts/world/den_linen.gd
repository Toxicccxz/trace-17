extends RefCounted
## The pale sheet and the blue printed quilt are continuous surfaces with
## turned corners, raised bindings and their own material coordinates.
const F := -2.2
const UP := Vector3.UP
const X := Vector3.RIGHT
var mesh: MeshBuilder


func build(b: MeshBuilder) -> void:
	mesh = b
	var before := b.xf
	var contact := b.collide
	b.collide = false
	b.xf = Transform3D(Basis(UP,-.523),Vector3(2.881,F,1.079))
	_spread(Vector2(1.107,1.249),Color("82bfff"),true,68,76)
	b.xf = Transform3D(Basis(UP,.22),Vector3(2.904,F,-.252))
	_spread(Vector2(1.037,.758),Color("ced4c7"),false,52,40)
	b.xf = before
	b.collide = contact


func _bell(a: float) -> float:
	return exp(-a*a)


func _point(u: float,v: float,size: Vector2,quilt: bool) -> Vector3:
	# A pulled-in waist with unevenly spread corners. The two unstretched
	# edges have enough slack to turn under and briefly reverse direction.
	var phase := .34 if quilt else 3.76
	var t := v-.5
	var waist := _bell((v-.278)*5.2)
	var side := 1.-u
	var edge := minf(minf(u,side),minf(v,1.-v))
	var left_roll := smoothstep(.092,.312,v)*(1.-smoothstep(.72,.961,v))
	var right_roll := _bell((v-.191)*6.6)
	var x := (u-.5)*(.912-.136*waist+.078*sin(11.3*t+phase)+.034*sin(24.*t-phase))
	x += .077*sin(7.1*t+phase)-.025*cos(15.3*t+phase)+.013*sin(33.35*t)
	x += .177*left_roll*pow(maxf(0.,1.-u/.189),2.)
	x -= .112*right_roll*pow(maxf(0.,1.-side/.154),2.)
	var z := t+.056*sin(10.8*x+phase)+.027*cos(23.1*x-phase)
	z += .046*pow(v,4.)*sin(17.*x+.33)+.048*pow(1.-v,4.)*cos(14.73*x+phase)
	z += .146*pow(maxf(0.,1.-v/.148),2.)*_bell(4.26*(u-.658))
	z -= .103*pow(maxf(0.,1.-(1.-v)/.112),2.)*_bell(6.51*(u-.388))
	# The large pleats converge at the rumpled end, then split apart as
	# the quilt opens. Narrow tension lines lie on their shoulders.
	var shift := u-.478+.055*sin(6.8*t+phase)+.035*cos(13.3*t-.82)
	var lead := shift+.264*t
	var fork := shift-.31*t
	var third := u-.226+.047*sin(9.1*t+phase)
	var ridge := .105*_bell(lead/(.06+.084*v))*_bell((v-.638)*2.84)
	ridge += .068*_bell((fork-.174)/.082)*_bell((v-.493)*2.77)
	ridge += .063*_bell(third/.045)*_bell((v-.711)*3.31)
	ridge += .042*_bell((lead+.124)/.031)*_bell((v-.466)*4.1)
	ridge += .036*_bell((fork-.031)/.024)*_bell((v-.548)*5.7)
	ridge += .048*_bell((fork-.308)/.056)*_bell((v-.649)*3.4)
	var pinch := .124*_bell((u-.618)*7.9)*_bell((v-.236)*7.28)
	pinch += .084*_bell((shift+.108)*10.7)*_bell((v-.328)*8.2)
	pinch += .044*_bell((v-.383+.39*shift)*22.6)*_bell(shift*4.39)
	# Rounded return of the turned side and the kicked-up lower hem.
	var roll := .11*left_roll*_bell((u-.094)*13.2)
	roll += .052*right_roll*_bell((side-.078)*19.57)
	roll += .063*_bell((v-.078)*21.2)*_bell((u-.658)*4.57)
	roll += .044*_bell((v-.948)*26.)*_bell((u-.388)*6.84)
	var crease := 41.6*u-7.64*v+2.3*sin(t*8.+u*6.)+phase
	var ripple := .016*pow(.5+.5*sin(crease),5.)+.013*pow(.5+.5*cos(51.*v+2.4*u+sin(crease)),4.)
	ridge += .041*_bell((v-.535-.166*sin(u*5.+phase))*26.)+.038*_bell((v-.702-.17*u)*16.)
	var base := smoothstep(0.,.136,edge)
	var h := (ridge+pinch+ripple+.009)*base+roll
	h += .014*(1.-base)*pow(.5+.5*sin(19.*u-22.*v+phase),4.)
	# Shift the fabric sideways with the bend instead of displacing only
	# its height. The flatter back sheet has its own looser fold scale.
	x -= .215*ridge+.304*pinch
	z -= .216*pinch-.094*ridge
	# Gather the four corners and allow the binding to sink against the boards.
	var roundness := pow(absf(2.*u-1.),5.)*pow(absf(2.*v-1.),5.)
	var edge_turn := _bell(edge/.045)
	x += .09*_bell((u-.07)*7.)*_bell((v-.72)*6.)
	x *= 1.-.19*roundness-.041*edge_turn
	z *= 1.-.128*roundness-.023*edge_turn
	return Vector3(x*size.x,.0063+.013*base+h*(1.23 if quilt else .83),z*size.y)


func _spread(size: Vector2,dye: Color,quilt: bool,cols: int,rows: int) -> void:
	var mat := Mats.shader_mat("res://shaders/den_cotton.gdshader",{
		"colorway":dye,"print_strength":.583 if quilt else .027,
		"fiber":Mats.tex("res://assets/textures/cotton_jersey/cotton_jersey_diff_2k.jpg"),
		"yarn":Mats.tex("res://assets/textures/cotton_jersey/cotton_jersey_nor_gl_2k.jpg")
	})
	var points := []
	var tex := []
	var normals := []
	var edges := []
	for j in rows+1:
		var v := j/float(rows)
		var ring := PackedVector3Array()
		var distances := PackedFloat32Array([0.])
		for k in cols+1:
			var u := k/float(cols)
			var p := _point(u,v,size,quilt)
			if k>0:
				distances.append(distances[k-1]+p.distance_to(ring[k-1]))
			ring.append(p)
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for k in cols+1:
			var u := k/float(cols)
			var across := lerpf(u,distances[k]/distances[cols],.41)
			uv.append(Vector2(across*size.x*1.19,v*size.y*1.18))
			uv2.append(Vector2(0.,minf(minf(u,1.-u)*size.x,minf(v,1.-v)*size.y)))
		points.append(ring)
		tex.append(uv)
		edges.append(uv2)
	for j in rows+1:
		var row := PackedVector3Array()
		for k in cols+1:
			var du: Vector3 = points[j][mini(k+1,cols)]-points[j][maxi(0,k-1)]
			var dv: Vector3 = points[mini(j+1,rows)][k]-points[maxi(0,j-1)][k]
			row.append(dv.cross(du).normalized())
		normals.append(row)
	for j in rows:
		for k in cols:
			var shade := .81+.19*smoothstep(.005,.074,points[j][k].y)
			mesh.quad(mat,points[j][k],points[j+1][k],points[j+1][k+1],points[j][k+1],
					normals[j][k],Color(shade,shade,shade),
					PackedVector2Array([tex[j][k],tex[j+1][k],tex[j+1][k+1],tex[j][k+1]]),
					PackedVector2Array([edges[j][k],edges[j+1][k],edges[j+1][k+1],edges[j][k+1]]),
					[normals[j][k],normals[j+1][k],normals[j+1][k+1],normals[j][k+1]])
	var perimeter := PackedVector3Array()
	for i in cols: perimeter.append(points[0][i])
	for i in rows: perimeter.append(points[i][cols])
	for i in cols: perimeter.append(points[rows][cols-i])
	for i in rows: perimeter.append(points[rows-i][0])
	_binding(perimeter,dye,.0054 if quilt else .0039)


# A narrow cotton cord closes the edges. Build the ring along the tangent
# instead of drawing a flat stripe on the surface.
func _binding(outline: PackedVector3Array,dye: Color,radius: float) -> void:
	var yarn := Mats.pbr("cotton_jersey",.276,dye.darkened(.069),{"spec":.19,"rough":1.16})
	var count := outline.size()
	var sides := []
	const R := 6
	for i in count:
		var tangent := (outline[(i+1)%count]-outline[posmod(i-1,count)]).normalized()
		var side := tangent.cross(UP if absf(tangent.y)<.94 else X).normalized()
		var top := side.cross(tangent).normalized()
		var normals := PackedVector3Array()
		for k in R:
			normals.append(side*cos(k*TAU/R)+top*sin(k*TAU/R))
		sides.append(normals)
	for i in count:
		var j := (i+1)%count
		for k in R:
			var l := (k+1)%R
			mesh.quad(yarn,outline[i]+sides[i][k]*radius,outline[i]+sides[i][l]*radius,
					outline[j]+sides[j][l]*radius,outline[j]+sides[j][k]*radius,
					sides[i][k],Color.WHITE,PackedVector2Array(),PackedVector2Array(),
					[sides[i][k],sides[i][l],sides[j][l],sides[j][k]])
