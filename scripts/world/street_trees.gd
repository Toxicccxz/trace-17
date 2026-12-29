extends RefCounted
## Eight-year-old street maples in early November: thin trunks, open crowns and
## the last orange leaves. Grown procedurally and baked with the district.

const LEAVES := "res://assets/meadow/LeafSet027_2K-JPG_"
const VEGETATION := 16
const Y := Vector3.UP
## x, z (district), height in metres, share of leaves still on the tree.
const PLANTED := [
	[7.75,13.85,5.4,.55],[-8.2,13.6,5.9,.35],[-25.6,14.0,6.2,.65],[-31.0,14.6,5.1,.2],[-49.6,14.2,5.8,.5],
	[-61.4,14.4,5.2,.3],[17.6,13.2,4.9,.75],[54.9,14.0,5.6,.4],[67.4,14.0,5.3,.5],
	[-1.1,30.6,5.7,.45],[-11.8,30.2,6.3,.7],[11.9,30.4,5.2,.25],[23.8,30.3,6.0,.6],[36.4,30.5,5.5,.35],
	[48.6,30.4,5.9,.55],[-24.5,30.3,5.0,.3],[-36.6,30.6,6.1,.5],[-48.9,30.4,5.4,.65],
	[35.6,2.8,5.3,.5],[35.4,-10.4,5.7,.4],
]

var b := MeshBuilder.new()
var rng := RandomNumberGenerator.new()
var tips: Array[Vector3] = []
var bark: Material = Mats.pbr("bark_brown_01",.62,Color(.62,.57,.53),{"normal":1.3,"rough":1.0})


func build(root: Node3D) -> void:
	b.collide = false
	var forms := []
	var ends := []
	for v in 4:
		rng.seed = 6200+v*77
		tips.clear()
		_grow()
		forms.append(b.to_mesh())
		ends.append(tips.duplicate())
	rng.seed = 415
	var poses := [[],[],[],[]]
	var foliage: Array[Transform3D] = []
	for i in PLANTED.size():
		var spec: Array = PLANTED[i]
		var v := i%4
		var s: float = spec[2]/5.6
		var pose := Transform3D(Basis(Y,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.02,.02)).scaled(Vector3(s*rng.randf_range(.9,1.12),s,s)),Vector3(spec[0],-.02,spec[1]))
		poses[v].append(pose)
		for tip: Vector3 in ends[v]:
			# Leaves hold on longest low on the leeward side.
			if rng.randf() > spec[3]*(1.15-tip.y*.13): continue
			for k in rng.randi_range(1,2):
				var at := pose*(tip+Vector3(rng.randf_range(-.05,.05),rng.randf_range(-.09,.01),rng.randf_range(-.05,.05)))
				var hang := Basis(Y,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(.7,1.9))*Basis(Vector3.BACK,rng.randf_range(-.7,.7))
				foliage.append(Transform3D(hang.scaled(Vector3.ONE*rng.randf_range(.55,1.05)),at))
	for v in 4: _batch(root,"StreetTree%d" % v,forms[v],poses[v],150.,true)
	var leaf := _leaf_mesh()
	_batch(root,"StreetTreeLeaves",leaf,foliage,86.,true,true)
	_stakes(root)


func _batch(root: Node3D, title: String, mesh: Mesh, poses: Array, reach: float, shadow: bool, tagged := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = tagged
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		if tagged: mm.set_instance_custom_data(i,Color(rng.randi_range(0,8),0.,0.))
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = mm
	node.layers = VEGETATION
	node.visibility_range_end = reach
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node


func _grow() -> void:
	const H := 5.6
	var lean := Vector3(rng.randf_range(-.10,.10),0,rng.randf_range(-.10,.10))
	var trunk: Array[Vector3] = []
	for i in 13:
		var u := i/12.
		trunk.append(Vector3(0,H*u*.93,0)+lean*u*u*2.2+Vector3(sin(i*1.3+rng.randf()),0,cos(i*1.7+rng.randf()))*.020*minf(1.,i))
	_limb(trunk,.066,.010,8)
	# Root flare and the mulch cone's collar.
	for i in 5:
		var a := i*TAU/5.+rng.randf_range(-.2,.2)
		var d := Vector3(cos(a),0,sin(a))
		_limb([Y*.20+d*.035,Y*.05+d*.095,d*.17-Y*.04],.034,.012,5)
	var y := 1.72
	var turn := rng.randf()*TAU
	while y < H*.90:
		var u := (y-1.72)/(H*.90-1.72)
		var from := _along(trunk,y/(H*.93))
		turn += 2.39996+rng.randf_range(-.35,.35)
		var out := Vector3(cos(turn),0,sin(turn))
		var length := lerpf(1.72,.50,u)*rng.randf_range(.78,1.18)
		var rise := lerpf(.62,1.15,u)*rng.randf_range(.85,1.15)
		_branch(from,(out+Y*rise).normalized(),length,lerpf(.024,.010,u),0)
		y += rng.randf_range(.10,.21)


func _along(line: Array[Vector3], u: float) -> Vector3:
	var at := clampf(u,0.,.999)*(line.size()-1)
	return line[int(at)].lerp(line[int(at)+1],fmod(at,1.))


func _branch(from: Vector3, dir: Vector3, length: float, r: float, depth: int) -> void:
	var steps: int = [6,4,3][depth]
	var line: Array[Vector3] = [from]
	var d := dir
	var at := from
	for i in steps:
		# New growth turns up toward the light, with a kink at each node.
		d = (d+Y*[.075,.10,.12][depth]+Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.6,.6),rng.randf_range(-1.,1.))*[.13,.17,.20][depth]).normalized()
		at += d*length/steps
		line.append(at)
	_limb(line,r,r*(.30 if depth < 2 else .5),[5,4,3][depth])
	tips.append(at)
	if depth == 2:
		tips.append(line[1])
		return
	# Maples branch in opposite pairs.
	var nodes := maxi(2,int(length/([.20,.15][depth])))
	for i in range(1,nodes):
		var u := .16+.84*float(i)/nodes
		var foot := _along(line,u)
		var k := mini(int(u*steps),steps-1)
		var axis := (line[k+1]-line[k]).normalized()
		var side := axis.cross(Y).normalized().rotated(axis,(PI*.5 if i%2 else 0.)+rng.randf_range(-.4,.4))
		for s: float in [-1.,1.]:
			if rng.randf() < .17: continue
			var l: float = length*[.42,.44][depth]*(1.15-u*.55)*rng.randf_range(.6,1.15)
			_branch(foot,(axis*.78+side*s*.75).normalized(),l,maxf(.0022,r*(1.-u*.6)*.42),depth+1)


func _limb(line: Array, r0: float, r1: float, sides: int) -> void:
	var n := line.size()
	for i in n-1:
		var a: Vector3 = line[i]
		var z: Vector3 = line[i+1]
		var y := (z-a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < .9 else Vector3.RIGHT).normalized()
		b.cylinder(bark,a-y*r0*.2,lerpf(r0,r1,float(i)/(n-1)),a.distance_to(z)+r0*.3,sides,Basis(x,y,x.cross(y)),Color.WHITE,false,true,lerpf(r0,r1,float(i+1)/(n-1)))


# Two folded halves with curled tips. The cutout comes from the leaf atlas.
func _leaf_mesh() -> ArrayMesh:
	var mat := Mats.shader_mat("res://shaders/meadow_cover.gdshader",{
		"albedo_map":Mats.tex(LEAVES+"Color.jpg"),"normal_map":Mats.tex(LEAVES+"NormalGL.jpg"),
		"opacity_map":Mats.tex(LEAVES+"Opacity.jpg"),"deciduous":true,"fade_start":58.,"fade_end":82.})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for j in 3:
		for i in 3:
			var u := i*.5
			var v := j*.5
			var lift := absf(u-.5)*.05+(v-.5)*(v-.5)*.07
			st.set_uv(Vector2(u,v))
			st.set_normal(Vector3(-(u-.5)*.6,1.,-(v-.5)*.5).normalized())
			st.add_vertex(Vector3((u-.5)*.15,lift,(v-.5)*.155))
	for j in 2:
		for i in 2:
			var a := j*3+i
			for q in [a,a+1,a+3,a+3,a+1,a+4]: st.add_index(q)
	st.generate_tangents()
	return st.commit()


# Mulch ring, a pair of cedar stakes with webbing on the youngest trees.
func _stakes(root: Node3D) -> void:
	var mulch := Mats.pbr("wood_chips",.9,Color(.40,.33,.28))
	var cedar := Mats.pbr("weathered_plank_siding",1.1,Color(.72,.64,.55))
	var strap := Mats.solid(Color("2a2c2b"),.8)
	var body := StaticBody3D.new()
	body.name = "StreetTreeTrunks"
	for spec in PLANTED:
		var foot := Vector3(spec[0],0,spec[1])
		b.cylinder(mulch,foot-Y*.02,.56+rng.randf()*.1,.055,18,Basis.IDENTITY,Color.WHITE,true,true,.36)
		if spec[2] < 5.45:
			for s: float in [-1.,1.]:
				var at := foot+Vector3(s*.42,0,.05*s)
				b.cylinder(cedar,at-Y*.05,.026,1.52,8)
				b.beam(strap,at+Y*1.34,foot+Vector3(s*.05,1.40,0),.006,.035)
		if absf(spec[0]) < 13. and spec[1] < 20.:
			var cs := CollisionShape3D.new()
			var trunk := CylinderShape3D.new()
			trunk.radius = .11
			trunk.height = 2.4
			cs.shape = trunk
			cs.position = foot+Y*1.2
			body.add_child(cs)
	root.add_child(body)
	var node := b.commit(root,"StreetTreeStakes",true)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 70.
