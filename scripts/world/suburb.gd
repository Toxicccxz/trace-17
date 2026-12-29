class_name Suburb
extends RefCounted
## 郊区：街道网格、路缘、人行道、邻居房屋、车道与停放车辆、秋季树木、路灯、后院围栏。
## Helen Avenue 的街区在场景装配时整体向南平移 6 米。

const STREETS_Z := [-178.0, -78.0, 22.0, 122.0, 222.0]
const CROSS_X := [-150.0, 150.0]
const ROAD_HALF := 3.5
const X_MIN := -330.0
const X_MAX := 330.0
const FAR := 900.0
const HERO_Z := 22.0

const CAR_COLS := [Color(0.62, 0.63, 0.65), Color(0.9, 0.9, 0.9), Color(0.05, 0.05, 0.06), Color(0.1, 0.14, 0.25), Color(0.4, 0.05, 0.05), Color(0.32, 0.33, 0.35), Color(0.75, 0.73, 0.7)]
const Houses := preload("res://scripts/world/street_houses.gd")
const Furniture := preload("res://scripts/world/street_furniture.gd")

## Dodd's Gate runs north from Helen Avenue, east of number 240.
const GATE := 28.7
const CORNER := 5.0

var rng := RandomNumberGenerator.new()
var kit: HouseKit
var gb: MeshBuilder      # 地面（无碰撞）
var trimb: MeshBuilder   # 门窗线脚等小构件，按距离隐藏
var houses: RefCounted
var lots: Array[Dictionary] = []
var batch_index := 0
var tb_trunk: MeshBuilder
var tb_crown: MeshBuilder
var tree_spots := []     # [pos, height, radius, color]
var bush_spots := []     # [pos, scale]
var no_grass: Array[Rect2] = []

var concrete: Material
var asphalt: Material
var sidewalk: Material
var lawn: ShaderMaterial
var bark: Material
var leaves: Material


func build(root: Node3D, kit_: HouseKit) -> void:
	kit = kit_
	rng.seed = 1427
	kit.rng.seed = 99
	gb = MeshBuilder.new()
	gb.collide = false
	trimb = MeshBuilder.new()
	trimb.collide = false
	houses = Houses.new(kit.b,trimb,kit.g)
	tb_trunk = MeshBuilder.new()
	tb_trunk.collide = false
	tb_crown = MeshBuilder.new()
	tb_crown.collide = false
	concrete = Mats.pbr("concrete_pavement", 1.8, Color(0.92, 0.91, 0.9), {"rough": 1.0})
	sidewalk = Mats.pbr("concrete_pavement", 1.8, Color(0.98, 0.97, 0.95), {"rough": 1.0})
	asphalt = Mats.pbr("asphalt_02", 3.0, Color(0.85, 0.85, 0.87), {"rough": 0.95})
	lawn = Mats.shader_mat("res://shaders/lawn.gdshader", {
		"grass_alb": Mats.tex("res://assets/textures/leafy_grass/leafy_grass_diff_2k.jpg"),
		"grass_nrm": Mats.tex("res://assets/textures/leafy_grass/leafy_grass_nor_gl_2k.jpg"),
		"grass_arm": Mats.tex("res://assets/textures/leafy_grass/leafy_grass_arm_2k.jpg"),
		"green_alb": Mats.tex("res://assets/textures_acg/Grass004/Grass004_2K-JPG_Color.jpg"),
		"leaf_alb": Mats.tex("res://assets/textures_acg/ScatteredLeaves009/ScatteredLeaves009_2K-JPG_Color.jpg"),
		"leaf_nrm": Mats.tex("res://assets/textures_acg/ScatteredLeaves009/ScatteredLeaves009_2K-JPG_NormalGL.jpg"),
		"leaf_arm": Mats.tex("res://assets/textures_acg/ScatteredLeaves009/ScatteredLeaves009_2K-JPG_Roughness.jpg"),
	})
	bark = Mats.solid(Color(0.2, 0.17, 0.15), 0.95)
	var lm := StandardMaterial3D.new()
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	lm.alpha_hash_scale = 1.0
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.vertex_color_use_as_albedo = true
	lm.vertex_color_is_srgb = true
	lm.roughness = 0.85
	lm.backlight_enabled = true
	lm.backlight = Color(0.35, 0.25, 0.12)
	lm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	leaves = lm
	_survey()
	_ground()
	await root.get_tree().process_frame
	await _houses(root)
	_hero_lot()
	_street_trees()
	_fences()
	_lamps(root)
	Furniture.new().build(root)
	preload("res://scripts/world/street_trees.gd").new().build(root)
	await root.get_tree().process_frame
	await _build_trees(root)
	await _build_bushes(root)
	await root.get_tree().process_frame
	gb.commit(root, "Ground", false)
	# 地面碰撞
	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	# 实体地表与地坪都给地下室留出空间。
	for rect in _lands(-EX_X,EX_Z0,EX_X,EX_Z1):
		var mid := rect.get_center()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(rect.size.x,.32,rect.size.y)
		cs.position = Vector3(mid.x,-.16,mid.y)
		cs.shape = shape
		body.add_child(cs)
	root.add_child(body)


# ------------------------------------------------------------------ 地面

const EX_X := 345.0
const EX_Z0 := -228.0
const EX_Z1 := 272.0
const Y_ROAD := -0.13


func _lands(xa:float, za:float, xb:float, zb:float) -> Array[Rect2]:
	var tiles: Array[Rect2] = []
	if xa >= .72 or xb <= 6.84 or za >= -7.85 or zb <= 7.87:
		tiles.append(Rect2(xa,za,xb-xa,zb-za))
	else:
		tiles.append(Rect2(xa,za,.72-xa,zb-za))
		tiles.append(Rect2(6.84,za,xb-6.84,zb-za))
		tiles.append(Rect2(.72,za,6.12,-7.85-za))
		tiles.append(Rect2(.72,7.87,6.12,zb-7.87))
	return tiles


func _terrain(mat:Material, y:float,xa:float,za:float,xb:float,zb:float) -> void:
	for tile in _lands(xa,za,xb,zb):
		var a := tile.position
		var d := tile.end
		gb.quad(mat, Vector3(a.x,y,a.y),Vector3(d.x,y,a.y),Vector3(d.x,y,d.y),Vector3(a.x,y,d.y),Vector3.UP)


func _ground() -> void:
	_terrain(asphalt,Y_ROAD,-EX_X,EX_Z0,EX_X,EX_Z1)
	# 建模区域之外：程序化远景郊区（同一街道网格）
	var far_m := Mats.shader_mat("res://shaders/far_ground.gdshader", {
		"grass_alb": Mats.tex("res://assets/textures/leafy_grass/leafy_grass_diff_2k.jpg")})
	var F := 14000.0
	_terrain(far_m,-.6,-F,-F,F,F)
	var zs: Array = STREETS_Z.duplicate()
	var z_iv := [[EX_Z0, zs[0] - ROAD_HALF, false, true]]
	for i in zs.size() - 1:
		z_iv.append([zs[i] + ROAD_HALF, zs[i + 1] - ROAD_HALF, true, true])
	z_iv.append([zs[zs.size() - 1] + ROAD_HALF, EX_Z1, true, false])
	var x_iv := [[-EX_X, CROSS_X[0] - ROAD_HALF, false, true], [CROSS_X[0] + ROAD_HALF, CROSS_X[1] - ROAD_HALF, true, true], [CROSS_X[1] + ROAD_HALF, EX_X, true, false]]
	for zi in z_iv:
		for xi in x_iv:
			var xa: float = xi[0]
			var xb: float = xi[1]
			var za: float = zi[0]
			var zb: float = zi[1]
			var ours: bool = xi == x_iv[1] and is_equal_approx(zb,HERO_Z-ROAD_HALF)
			var facing: bool = xi == x_iv[1] and is_equal_approx(za,HERO_Z+ROAD_HALF)
			if ours:
				_gate_block(xa,xb,za,zb)
				_curb_edge(Vector3(xa, 0, za), Vector3(xb, 0, za), Vector3.FORWARD)
			else:
				_terrain(lawn,0.,xa,za+(1.5 if facing else 0.),xb,zb)
				# 路缘立面 + 顶面 + 人行道
				if facing: _verge(xa,xb,za,1.)
				elif zi[2]: _curb_edge(Vector3(xa, 0, za), Vector3(xb, 0, za), Vector3.FORWARD)
				if zi[3]: _curb_edge(Vector3(xa, 0, zb), Vector3(xb, 0, zb), Vector3.BACK)
			if xi[2]:
				_curb_edge(Vector3(xa, 0, za), Vector3(xa, 0, zb), Vector3.LEFT)
			if xi[3]:
				_curb_edge(Vector3(xb, 0, za), Vector3(xb, 0, zb), Vector3.RIGHT)


# The block of 238, divided by Dodd's Gate. Its two corners at Helen Avenue are
# rounded, with the walks carried on to the crossing.
func _gate_block(xa: float, xb: float, za: float, zb: float) -> void:
	var left := GATE-ROAD_HALF
	var right := GATE+ROAD_HALF
	var low := zb-CORNER
	_terrain(lawn,0.,xa,za,left,low)
	_terrain(lawn,0.,xa,low,left-CORNER,zb-1.5)
	_terrain(lawn,0.,right,za,xb,low)
	_terrain(lawn,0.,right+CORNER,low,xb,zb-1.5)
	_verge(xa,left-CORNER,zb,-1.)
	_verge(right+CORNER,xb,zb,-1.)
	for s: float in [-1.,1.]:
		var edge := GATE+s*ROAD_HALF
		var hub := Vector3(edge+s*CORNER,0,low)
		var last := Vector3.ZERO
		for i in 13:
			var a := i*PI/24.
			var dir := Vector3(-s*cos(a),0,sin(a))
			if i:
				var out := (dir+last).normalized()
				var p := hub+last*CORNER
				var q := hub+dir*CORNER
				gb.tri(lawn,hub,p,q,Vector3.UP)
				_curb(p,q,out)
			last = dir
		_curb_edge(Vector3(edge,0,low),Vector3(edge,0,za),Vector3.RIGHT*-s)
		# Walks meet at the corner and drop to the kerb.
		_slab(sidewalk,edge+s*1.5,low,edge+s*3.,zb-3.)
		var za1 := zb-3.
		var zb1 := zb-1.5
		var xc := hub.x-s*sqrt(CORNER*CORNER-pow(za1-low,2.))
		var xd := hub.x-s*sqrt(CORNER*CORNER-pow(zb1-low,2.))
		gb.quad(sidewalk,Vector3(xc,.008,za1),Vector3(hub.x,.008,za1),Vector3(hub.x,.008,zb1),Vector3(xd,.008,zb1),Vector3.UP)


func _slab(mat: Material, x0: float, z0: float, x1: float, z1: float, y := .008) -> void:
	gb.quad(mat,Vector3(x0,y,z0),Vector3(x1,y,z0),Vector3(x1,y,z1),Vector3(x0,y,z1),Vector3.UP)


# Boulevard strip between the walk and the kerb of Helen Avenue, broken at each
# driveway by an apron that drops to the gutter. `s` = +1 where the lots lie
# on the +Z side of the kerb line.
func _verge(xa: float, xb: float, z: float, s: float) -> void:
	var out := Vector3(0,0,-s)
	var spans := []
	for lot in lots:
		if lot.has("drive") and lot.curb == s: spans.append(lot.drive)
	if s < 0.: spans.append([-3.50,1.80,asphalt])
	spans = spans.filter(func(q): return q[0] > xa and q[1] < xb)
	spans.sort_custom(func(p,q): return p[0] < q[0])
	var cur := xa
	var back := z+s*1.5
	for q in spans+[[xb,xb,null]]:
		var x0: float = q[0]
		var x1: float = q[1]
		var stop := x0-(.55 if q[2] else 0.)
		_slab(lawn,cur,minf(z,back),stop,maxf(z,back),0.)
		_curb(Vector3(cur,0,z),Vector3(stop,0,z),out)
		if q[2] == null: break
		for e: float in [-1.,1.]:
			# Flared wings and tapering kerb beside the apron.
			var top := Vector3(x0-.55 if e < 0. else x1+.55,0,z)
			var low := Vector3(x0 if e < 0. else x1,-.100,z)
			var rear := Vector3(low.x,0,back)
			gb.tri(lawn,top,rear,Vector3(top.x,0,back),Vector3.UP)
			gb.tri(q[2],top+Vector3.UP*.002,low+Vector3.UP*.002,rear+Vector3.UP*.002,Vector3.UP)
			gb.poly(concrete,[Vector3(top.x,Y_ROAD,z),Vector3(low.x,Y_ROAD,z),low,top],out)
		gb.quad(concrete,Vector3(x0,Y_ROAD,z),Vector3(x1,Y_ROAD,z),Vector3(x1,-.100,z),Vector3(x0,-.100,z),out)
		gb.quad(concrete,Vector3(x0,-.099,z),Vector3(x1,-.099,z),Vector3(x1,-.090,z+s*.15),Vector3(x0,-.090,z+s*.15),Vector3.UP)
		gb.quad(q[2],Vector3(x0,-.0885,z+s*.15),Vector3(x1,-.0885,z+s*.15),Vector3(x1,.008,back),Vector3(x0,.008,back),Vector3.UP)
		cur = x1+.55
	_slab(sidewalk,xa,minf(back,back+s*1.5),xb,maxf(back,back+s*1.5))


func _curb(a: Vector3, bb: Vector3, out: Vector3) -> void:
	if a.distance_to(bb) < .02: return
	# Battered face, rounded nose, 150 mm top.
	var nose := -out*.022
	var lip := Vector3.UP*-.022
	gb.quad(concrete, a + Vector3(0, Y_ROAD, 0)+out*.012, bb + Vector3(0, Y_ROAD, 0)+out*.012, bb + lip, a + lip, out)
	gb.quad(concrete, a + lip, bb + lip, bb + nose + Vector3(0, .004, 0), a + nose + Vector3(0, .004, 0), out+Vector3.UP)
	gb.quad(concrete, a + nose + Vector3(0, .004, 0), bb + nose + Vector3(0, .004, 0), bb - out * 0.15 + Vector3(0, 0.004, 0), a - out * 0.15 + Vector3(0, 0.004, 0), Vector3.UP)


func _curb_edge(a: Vector3, bb: Vector3, out: Vector3) -> void:
	_curb(a,bb,out)
	# 人行道：距路缘 1.5 m（草带）后 1.5 m 宽
	if a.distance_to(bb) > 30.0:
		var s0 := -out*1.5+Vector3.UP*.008
		var s1 := -out*3.0+Vector3.UP*.008
		gb.quad(sidewalk, a+s0, bb+s0, bb+s1, a+s1, Vector3.UP)


# ------------------------------------------------------------------ 房屋

# Lots on Helen Avenue. x is the centre of the front, z the main front wall in
# district metres. Widths, gaps and depths follow the OSM footprints measured
# from the corner of 238. Numbers 236 and 240 follow the photographs.
func _survey() -> void:
	const PLAN := [
		# x, w, d, front, garage side, garage width, projection, options
		[-10.41,10.7,16.0,8.27,-1,6.05,1.62,{"brick":"buff","roof":"weathered","style":"trio","arch":.44,"number":236,"coach":true,"double_door":true,"seed":236,"bare":1.,"door":Color("332018"),"lit":.42}],
		[12.55,7.7,16.6,7.62,-1,5.10,.62,{"brick":"redbrown","roof":"brown","style":"narrow","single":true,"skirt":true,"piers":true,"long_porch":true,"number":240,"coach":true,"seed":2402,"drive":"interlock","gable_pitch":.92,"lit":.36}],
		[-22.45,10.5,14.6,8.9,1,5.9,1.1,{"brick":"tan","roof":"charcoal","style":"twin","skirt":true,"gable":false,"quoins":true,"seed":234}],
		[-34.25,10.6,15.2,9.3,-1,5.9,1.5,{"brick":"rose","roof":"weathered","style":"wide","gable":true,"pediment":true,"seed":232}],
		[-46.3,10.6,15.0,9.1,1,5.9,.9,{"brick":"brown","roof":"brown","style":"bay","single":true,"seed":230}],
		[-58.2,10.4,14.5,8.7,-1,5.8,1.4,{"brick":"cream","roof":"charcoal","style":"trio","seed":228,"arch":.36}],
		[59.1,11.2,16.4,8.4,1,6.0,1.3,{"brick":"orange","roof":"slate","style":"twin","skirt":true,"seed":246}],
		[71.0,10.6,15.4,8.0,-1,5.8,1.5,{"brick":"buff","roof":"brown","style":"wide","seed":248}],
	]
	const OPPOSITE := [
		[-6.2,10.7,15.0,36.2,1,5.9,1.4,{"brick":"rose","roof":"charcoal","style":"trio","arch":.40,"seed":239,"number":239,"coach":true,"lit":.5}],
		[6.1,10.6,15.2,36.6,-1,5.9,1.0,{"brick":"grey","roof":"black","style":"bay","single":true,"seed":241,"number":241,"coach":true,"pediment":true}],
		[18.3,10.4,14.8,36.1,-1,5.8,1.5,{"brick":"tan","roof":"brown","style":"twin","skirt":true,"quoins":true,"seed":243,"piers":true}],
		[30.4,10.7,15.6,36.4,1,6.0,1.2,{"brick":"redbrown","roof":"weathered","style":"wide","seed":245}],
		[42.7,10.6,15.0,36.8,-1,5.9,1.6,{"brick":"cream","roof":"charcoal","style":"trio","arch":.38,"seed":247}],
		[54.9,10.5,15.1,36.1,1,5.9,1.0,{"brick":"brown","roof":"slate","style":"bay","seed":249}],
		[-18.4,10.6,15.0,36.5,-1,5.9,1.3,{"brick":"orange","roof":"brown","style":"twin","skirt":true,"seed":237,"coach":true,"piers":true}],
		[-30.6,10.5,15.3,36.0,1,5.9,1.6,{"brick":"buff","roof":"weathered","style":"wide","seed":235,"pediment":true}],
		[-42.9,10.7,15.0,36.6,-1,6.0,1.1,{"brick":"tan","roof":"black","style":"bay","single":true,"seed":233}],
		[-55.1,10.4,14.8,36.2,1,5.8,1.5,{"brick":"redbrown","roof":"charcoal","style":"trio","seed":231,"arch":.36}],
	]
	for row in PLAN: _lot(row,-1.)
	for row in OPPOSITE: _lot(row,1.)
	# Dodd's Gate, houses turned to face west.
	for row in [[.4,11.2,13.0,40.4,1,6.0,1.3,{"brick":"grey","roof":"charcoal","style":"trio","arch":.38,"seed":901,"coach":true,"lit":.45}],
			[-12.2,10.8,13.4,40.1,-1,5.9,1.2,{"brick":"rose","roof":"brown","style":"twin","skirt":true,"seed":903}],
			[-24.3,10.8,13.2,40.5,-1,5.9,1.4,{"brick":"cream","roof":"weathered","style":"wide","seed":905}]]:
		var p := _options(row)
		var lot := {"p":p,"curb":0.}
		p.near = row[0] > -20.
		lot.xf = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(row[3],0,row[0]))
		lots.append(lot)


func _options(row: Array) -> Dictionary:
	var p: Dictionary = row[7].duplicate()
	p.merge({"w":row[1],"d":row[2],"side":float(row[4]),"garage":row[5],"out":row[6]})
	return p


func _lot(row: Array, side: float) -> void:
	var p := _options(row)
	p.near = absf(row[0]) < 66.
	var xf := Transform3D(Basis.IDENTITY if side < 0. else Basis(Vector3.UP,PI),Vector3(row[0],0,row[3]))
	var lot := {"p":p,"xf":xf,"curb":side}
	var half: float = row[5]*.5-.12
	var mid: float = (-row[1]*.5+row[5]*.5) if row[4] < 0 else (row[1]*.5-row[5]*.5)
	var a: float = (xf*Vector3(mid-half,0,0)).x
	var z: float = (xf*Vector3(mid+half,0,0)).x
	var mat: Material = asphalt
	if p.get("drive","") == "interlock": mat = Houses.interlock(["7d7468","948876","6b625a","857a72","5f594f"])
	lot.drive = [minf(a,z),maxf(a,z),mat]
	lots.append(lot)


func _houses(root: Node) -> void:
	# The mapped part of Helen Avenue, committed one lot at a time so each
	# lamp and shadow pass only sees the houses it reaches.
	kit.b.collide = false
	for lot in lots:
		await root.get_tree().process_frame
		houses.raise(lot.xf,lot.p)
		_grounds(lot)
		_commit_house(root,lot.p.near)
	_walls(root)
	for zs in STREETS_Z:
		await root.get_tree().process_frame
		for side: float in [-1.,1.]:
			var x := X_MIN+8.
			while x <= X_MAX-8.:
				var skip := false
				for cx in CROSS_X:
					if absf(x-cx) < 13.: skip = true
				if zs == HERO_Z and x > -64. and x < (77. if side < 0. else 61.): skip = true
				if zs == HERO_Z-100. and side > 0. and absf(x-GATE) < 11.: skip = true
				if not skip: _far_lot(zs,side,x)
				x += 12.2
				if int(x) % 6 == 0: _commit_far(root)
			_commit_far(root)


func _commit_house(root: Node, close: bool) -> void:
	for pair in [[kit.b,"Block",0.],[trimb,"Trim",74.],[kit.g,"Panes",0.]]:
		var builder: MeshBuilder = pair[0]
		if builder.is_empty(): continue
		var mi := builder.commit(root,"%s%d" % [pair[1],batch_index],pair[1] == "Block" and close)
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if pair[2] > 0.:
			mi.visibility_range_end = pair[2]
			mi.visibility_range_end_margin = 6.
	for spec in houses.lamps:
		var lamp := OmniLight3D.new()
		lamp.position = spec[0]
		lamp.light_color = Color("ffbd7a")
		lamp.light_energy = 1.15
		lamp.omni_range = spec[1]
		lamp.omni_attenuation = 1.3
		lamp.light_size = .05
		lamp.light_specular = .4
		lamp.light_volumetric_fog_energy = .3
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 34.
		lamp.distance_fade_length = 10.
		root.add_child(lamp)
	houses.lamps.clear()
	batch_index += 1


func _commit_far(root: Node) -> void:
	for pair in [[kit.b,"Block"],[trimb,"Trim"],[kit.g,"Panes"]]:
		var builder: MeshBuilder = pair[0]
		if builder.is_empty(): continue
		var mi := builder.commit(root,"%s%d" % [pair[1],batch_index],false)
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.add_to_group("horizon",true)
	houses.lamps.clear()
	batch_index += 1


# Drive, front walk, planting and grass limits of a mapped lot.
func _grounds(lot: Dictionary) -> void:
	var p: Dictionary = lot.p
	var xf: Transform3D = lot.xf
	var half: float = p.w*.5
	_nog(xf,-half-.35,-p.d-.4,half+.35,2.4)
	if not lot.has("drive"):
		_local_quad(xf,asphalt,Vector2((-half if p.side < 0. else half-p.garage)+.12,p.out),Vector2((-half+p.garage if p.side < 0. else half)-.12,10.4),.012)
		return
	var s: float = lot.curb
	var walk := HERO_Z+s*(ROAD_HALF+3.)
	var x0: float = lot.drive[0]
	var x1: float = lot.drive[1]
	var front: float = (xf*Vector3(0,0,p.out-.12)).z
	_slab(lot.drive[2],x0,minf(front,walk),x1,maxf(front,walk),.012)
	var edge := minf(front,HERO_Z+s*ROAD_HALF)
	no_grass.append(Rect2(x0-.05,edge,x1-x0+.1,absf(front-HERO_Z-s*ROAD_HALF)))
	# Walk from the drive to the porch steps.
	var door: float = half-1.3 if p.side < 0. else -half+1.3
	var inner: float = -half+p.garage-.12 if p.side < 0. else half-p.garage+.12
	if p.get("style","") == "narrow": door = half-1.25
	var za: float = maxf(1.35,p.out+.35)+.78
	_local_quad(xf,houses.slab if int(p.seed)%3 else Houses.interlock(["8b8175","9c907f","73695f","877b70","665f55"]),Vector2(minf(door-.85,inner),za),Vector2(maxf(door+.85,inner),za+1.25),.014)
	_nog(xf,minf(door-.9,inner),za-.1,maxf(door+.9,inner),za+1.4)
	var bx: float = minf(inner,door)+.4
	while bx < maxf(inner,door)+1.2:
		if absf(bx-door) > 1.15 and absf(bx) < half: bush_spots.append([xf*Vector3(bx,0,.62),rng.randf_range(.55,.95)])
		bx += rng.randf_range(.8,1.15)


# Solid bodies of the two houses beside the walkable lot.
func _walls(root: Node) -> void:
	var body := StaticBody3D.new()
	body.name = "NeighbourWalls"
	for lot in lots:
		var p: Dictionary = lot.p
		if absf(lot.xf.origin.x) > 16. or lot.curb > 0.: continue
		for spec in [[Vector3(0,3.,-p.d*.5),Vector3(p.w,6.,p.d)],
				[Vector3(p.side*(p.w-p.garage)*.5,3.,p.out*.5),Vector3(p.garage,6.,p.out)],
				[Vector3(-p.side*(p.w*.5-1.3),.23,.85),Vector3(2.6,.46,1.7)]]:
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = spec[1]
			cs.shape = shape
			cs.position = lot.xf*spec[0]
			body.add_child(cs)
	root.add_child(body)


# Remaining streets of the subdivision, only seen from the air.
func _far_lot(zs: float, side: float, x: float) -> void:
	var ids := Houses.BLENDS.keys()
	var tops := Houses.ROOFS.keys()
	var p := {"near":false,"w":rng.randf_range(10.2,11.0),"d":rng.randf_range(13.6,15.8),"side":1. if rng.randf() < .5 else -1.,
			"garage":5.9,"out":rng.randf_range(.8,1.7),"brick":ids[rng.randi()%ids.size()],"roof":tops[rng.randi()%tops.size()],
			"gable":rng.randf() < .65,"pitch":rng.randf_range(.62,.74),"seed":rng.randi()%9999,"lit":.24,"style":"twin"}
	var front := zs+side*(14.+rng.randf_range(-.5,.6))
	var xf := Transform3D(Basis.IDENTITY if side < 0. else Basis(Vector3.UP,PI),Vector3(x+rng.randf_range(-.2,.2),0,front))
	houses.raise(xf,p)
	var mid: float = p.side*(p.w-p.garage)*.5
	_local_quad(xf,asphalt,Vector2(mid-2.8,p.out),Vector2(mid+2.8,14.-ROAD_HALF),.012)
	if rng.randf() < .55:
		var car: Color = CAR_COLS[rng.randi()%CAR_COLS.size()]
		_far_car(xf*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(mid+(1.4 if rng.randf() < .5 else -1.4),0,p.out+3.6)),car)
	if rng.randf() < .5: _add_tree(xf*Vector3(-p.side*rng.randf_range(1.,4.),0,rng.randf_range(4.,6.)),rng.randf_range(4.5,7.5))
	if rng.randf() < .4: _add_tree(xf*Vector3(rng.randf_range(-5.,5.),0,-p.d-rng.randf_range(5.,16.)),rng.randf_range(6.,11.))


func _far_car(xf: Transform3D, paint: Color) -> void:
	var save := kit.b.xf
	kit.b.xf = xf
	var m := Mats.solid(Color.WHITE,0.38,0.36,{"vcol":true})
	kit.b.box(m,Vector3(0,0.58,0),Vector3(4.65,0.88,1.85),Basis.IDENTITY,paint)
	kit.b.box(Mats.solid(Color("29333a"),0.21),Vector3(-0.3,1.21,0), Vector3(2.82,.42,1.72))
	kit.b.box(m,Vector3(-0.3,1.44,0),Vector3(2.68,0.06,1.65),Basis.IDENTITY,paint)
	kit.b.xf = save


func _nog(xf: Transform3D, x0: float, z0: float, x1: float, z1: float) -> void:
	var a := xf * Vector3(x0, 0, z0)
	var bb := xf * Vector3(x1, 0, z1)
	no_grass.append(Rect2(minf(a.x, bb.x), minf(a.z, bb.z), absf(bb.x - a.x), absf(bb.z - a.z)))


func _local_quad(xf: Transform3D, m: Material, a: Vector2, bb: Vector2, y: float) -> void:
	var save := gb.xf
	gb.xf = xf
	gb.quad(m, Vector3(a.x, y, a.y), Vector3(bb.x, y, a.y), Vector3(bb.x, y, bb.y), Vector3(a.x, y, bb.y), Vector3.UP)
	gb.xf = save


# ------------------------------------------------------------------ 案发地块

func _hero_lot() -> void:
	# 与左侧两扇单车库门相接的沥青车道，人行道的混凝土连续穿过车道。
	gb.quad(asphalt,Vector3(-3.26,.012,8.),Vector3(1.50,.012,8.),Vector3(1.72,.012,15.5),Vector3(-3.43,.012,15.5),Vector3.UP)
	var paving := Houses.interlock(["8f8272","a19381","776b5e","8b7f77","655d52"])
	_terrain(paving,.016,1.55,9.80,4.67,11.89)
	_terrain(paving,.013,2.25,11.89,3.67,15.5)
	_terrain(Mats.pbr("wood_chips",1.5,Color(.62,.54,.47)),.015,4.72,9.8,6.9,10.89)


func _street_trees() -> void:
	for zs in STREETS_Z:
		for side in [-1.0, 1.0]:
			var x := X_MIN + 6.0
			while x < X_MAX:
				var ok: bool = zs != HERO_Z and rng.randf() < 0.45
				for cx in CROSS_X:
					if absf(x - cx) < 12.0:
						ok = false
				if ok:
					_add_tree(Vector3(x + rng.randf_range(-2, 2), 0, zs + side * (ROAD_HALF + 0.75)), rng.randf_range(4.8, 7.6))
				x += rng.randf_range(14.0, 22.0)


func _add_tree(pos: Vector3, h: float) -> void:
	if pos.x > -24.0 and pos.x < 12.0 and pos.z > 24.0 and pos.z < 80.0:
		return
	var palette := [Color(0.9, 0.42, 0.1), Color(0.95, 0.7, 0.18), Color(0.7, 0.18, 0.08), Color(0.55, 0.5, 0.2), Color(0.42, 0.45, 0.2), Color(0.8, 0.55, 0.25)]
	tree_spots.append([pos, h, h * rng.randf_range(0.28, 0.38), palette[rng.randi() % palette.size()]])


## 弯曲、逐渐变细的枝条（4 段锥形圆柱），返回途经点
func _branch(vb: MeshBuilder, a: Vector3, b: Vector3, r0: float, r1: float) -> Array:
	var pts := [a]
	var d := b - a
	var side := d.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	for i in range(1, 4):
		var t := i / 4.0
		var bend := side * rng.randf_range(-0.12, 0.12) * d.length() + Vector3.UP * rng.randf_range(-0.04, 0.08) * d.length()
		pts.append(a + d * t + bend * sin(t * PI))
	pts.append(b)
	for i in 4:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var seg := p1 - p0
		var L := seg.length()
		if L < 1e-5:
			continue
		var y := seg / L
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		vb.cylinder(bark, p0, lerpf(r0, r1, i / 4.0), L, 5, Basis(x, y, z), Color.WHITE, false, true, lerpf(r0, r1, (i + 1) / 4.0))
	return pts


## 地基前的常绿灌木：叶片卡组成的椭球；叶片贴图来自扫描树冠特写（真实叶片照片），MultiMesh 实例化
func _build_bushes(root: Node3D) -> void:
	if bush_spots.is_empty():
		return
	var foliage: Texture2D = await Impostor.bake_foliage(root, "jacaranda_tree", 1024, Vector3(0.5, 0.72, 0.5), 0.16)
	var bm := StandardMaterial3D.new()
	bm.albedo_texture = foliage
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.vertex_color_use_as_albedo = true
	bm.vertex_color_is_srgb = true
	bm.roughness = 0.8
	bm.backlight_enabled = true
	bm.backlight = Color(0.25, 0.3, 0.12)
	bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var vb := MeshBuilder.new()
	vb.collide = false
	var c := Vector3(0, 0.5, 0)
	var rad := Vector3(0.6, 0.5, 0.52)
	for k in 70:
		var p := Vector3.ZERO
		while true:
			p = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			if p.length_squared() <= 1.0 and p.length_squared() > 0.25:
				break
		p = c + p * rad
		var outward := (p - c).normalized()
		var n := (outward * 0.75 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.45).normalized()
		var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := n.cross(t1)
		var s := rng.randf_range(0.2, 0.3)
		var g := clampf(0.55 + p.y * 0.5 + outward.y * 0.2, 0.35, 1.1) * rng.randf_range(0.9, 1.1)
		var vn := (outward * 0.8 + n * 0.2).normalized()
		var u0 := rng.randf_range(0.0, 0.5)
		var v0 := rng.randf_range(0.0, 0.5)
		vb.quad(bm, p - t1 * s - t2 * s, p + t1 * s - t2 * s, p + t1 * s + t2 * s, p - t1 * s + t2 * s, n,
				Color(g, g, g), PackedVector2Array([Vector2(u0, v0 + 0.5), Vector2(u0 + 0.5, v0 + 0.5), Vector2(u0 + 0.5, v0), Vector2(u0, v0)]),
				PackedVector2Array(), [vn, vn, vn, vn])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = vb.to_mesh()
	mm.instance_count = bush_spots.size()
	var greens := [Color(0.85, 0.95, 0.8), Color(0.75, 0.9, 0.7), Color(0.9, 0.95, 0.75), Color(0.7, 0.82, 0.68)]
	for i in bush_spots.size():
		var b: Array = bush_spots[i]
		var s: float = b[1]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.9, 1.2), s, s * rng.randf_range(0.9, 1.1))), b[0]))
		mm.set_instance_color(i, greens[rng.randi() % greens.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Bushes"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mmi.visibility_range_end = 220.0
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(mmi)


## 树：预制单位高度的变体（树干 + 分叉枝条 + alpha 叶片卡），再用 MultiMesh 实例化。
## 0-2 茂密、3-4 稀疏（11 月落叶中）、5 光秃
func _build_trees(root: Node3D) -> void:
	var variants := []
	for vi in 6:
		var vb := MeshBuilder.new()
		vb.collide = false
		var trunk_h := rng.randf_range(0.36, 0.48)
		var crown_c := Vector3(0, trunk_h + 0.2, 0)
		var rad := Vector3(0.34, 0.3, 0.34)
		var lean := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
		vb.cylinder(bark, Vector3.ZERO, 0.02, trunk_h, 7, Basis.IDENTITY, Color.WHITE, false, true, 0.014)
		var top := Vector3(0, trunk_h, 0) + lean
		var n_br := 6 if vi < 5 else 9
		var tips := []
		for k in n_br:
			var ang := TAU * k / n_br + rng.randf_range(-0.3, 0.3)
			var up := rng.randf_range(0.15, 0.45)
			var tip := crown_c + Vector3(cos(ang) * rad.x * 0.85, up * rad.y * 2.0 - 0.05, sin(ang) * rad.z * 0.85)
			var pts := _branch(vb, top - Vector3(0, rng.randf_range(0.0, 0.08), 0), tip, 0.013, 0.004)
			tips.append(tip)
			# 二级、三级枝（弯曲、逐渐变细）
			for j in 3:
				var mid: Vector3 = pts[1 + rng.randi() % 2]
				var dir2: Vector3 = (tip - top).normalized().rotated(Vector3.UP, rng.randf_range(-1.2, 1.2))
				var t2 := mid + dir2 * rng.randf_range(0.08, 0.17) + Vector3(0, rng.randf_range(0.04, 0.14), 0)
				var p2 := _branch(vb, mid, t2, 0.0045, 0.0015)
				tips.append(t2)
				if vi >= 3:
					var t3: Vector3 = p2[2] + Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(0.03, 0.08), rng.randf_range(-0.07, 0.07))
					_branch(vb, p2[2], t3, 0.002, 0.001)
					tips.append(t3)
		var n_cards: int = [110, 100, 120, 55, 45, 6][vi]
		for k in n_cards:
			var p := Vector3.ZERO
			if k < tips.size() and vi >= 3:
				p = tips[k] + Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.02, 0.04), rng.randf_range(-0.04, 0.04))
			else:
				while true:
					p = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
					if p.length_squared() <= 1.0:
						break
				p = crown_c + p * rad * Vector3(1, 1, 1)
			var outward := (p - crown_c).normalized()
			var n := (outward * 0.6 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.6).normalized()
			var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var t2 := n.cross(t1)
			var s := rng.randf_range(0.1, 0.17)
			var shade := clampf(0.5 + (p.y - trunk_h) * 1.1 + outward.dot(Vector3(0.3, 0.5, 0.3)) * 0.3, 0.35, 1.1)
			var g := shade * rng.randf_range(0.85, 1.1)
			var vn := (outward * 0.75 + n * 0.25).normalized()
			vb.quad(leaves, p - t1 * s - t2 * s, p + t1 * s - t2 * s, p + t1 * s + t2 * s, p - t1 * s + t2 * s, n,
					Color(g, g, g),
					PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]),
					PackedVector2Array(), [vn, vn, vn, vn])
		variants.append(vb.to_mesh())
	# 真实扫描树 → impostor（茂密的秋叶树），程序化的稀疏 / 光秃树保留作点缀
	var imps := []
	for id in ["jacaranda_tree", "tree_small_02"]:
		var d: Dictionary = await Impostor.bake(root, id, 4, 768)
		if not d.is_empty():
			imps.append(d)
	var kinds := [] # [mesh, unit_height, impostor?]
	for vi in variants.size():
		kinds.append([variants[vi], 1.0, false])
	for d in imps:
		kinds.append([d.mesh, d.height, true])
	var buckets := []
	for k in kinds.size():
		buckets.append([])
	for t in tree_spots:
		var roll := rng.randf()
		var vi: int
		if Vector2(t[0].x,t[0].z).length() > 65.0 and not imps.is_empty():
			vi = variants.size() + (rng.randi() % imps.size())
		elif roll < 0.22:
			vi = 5
		elif roll < 0.34 or imps.is_empty():
			vi = 3 + rng.randi() % 2
		else:
			vi = variants.size() + (rng.randi() % imps.size())
		buckets[vi].append(t)
	for vi in kinds.size():
		var list: Array = buckets[vi]
		if list.is_empty():
			continue
		var is_imp: bool = kinds[vi][2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = kinds[vi][0]
		mm.instance_count = list.size()
		for i in list.size():
			var t: Array = list[i]
			var h: float = t[1]
			var basis: Basis
			if is_imp:
				var s: float = h / kinds[vi][1] * rng.randf_range(0.9, 1.15)
				basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.08), s))
			else:
				var wr: float = (t[2] / h) / 0.33
				basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * wr, h, h * wr))
			mm.set_instance_transform(i, Transform3D(basis, t[0]))
			var c: Color = t[3]
			mm.set_instance_color(i, Color(c.r, c.g, c.b, rng.randf_range(0.55, 1.0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Trees_%d" % vi
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_imp else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 650.0
		mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		root.add_child(mmi)


# ------------------------------------------------------------------ 围栏（后院木栅栏）

func _fences() -> void:
	var fence := Mats.pbr("weathered_plank_siding", 1.57, Color(0.80, 0.73, 0.65), {"rough": 1.0, "vcol":true})
	var fb := kit.b
	var h := 1.8
	var lines := []
	# Lot lines from the back corner of each house to the common rear fence.
	for row in [[-5.13,-7.68],[10.,-9.],[-16.5,-7.7],[-28.3,-6.],[-40.3,-6.2],[-52.3,-6.],[-64.4,-6.],[17.3,-9.2],[52.8,-8.],[65.2,-8.],[77.,-7.8]]:
		lines.append([Vector2(row[0],row[1]),Vector2(row[0],-27.)])
	lines.append([Vector2(-64.4,-27.),Vector2(20.4,-27.)])
	lines.append([Vector2(10.,-9.),Vector2(8.74,-9.)])
	lines.append([Vector2(17.3,-9.2),Vector2(20.4,-9.2)])
	lines.append([Vector2(20.4,-9.2),Vector2(20.4,-27.)])
	lines.append([Vector2(52.8,-27.),Vector2(77.,-27.)])
	for l in lines:
		var a: Vector2 = l[0]
		var bb: Vector2 = l[1]
		var d := bb-a
		var L := d.length()
		var dir := Vector3(d.x/L,0,d.y/L)
		var perp := Vector3(-dir.z,0,dir.x)
		var basis := Basis(dir,Vector3.UP,perp)
		var start := Vector3(a.x,0,a.y)
		var close := minf(absf(a.x),absf(bb.x)) < 12.
		if close:
			# Board on board, each plank slightly out of line.
			fb.uv_rot = true
			var count := ceili(L/.142)
			for i in count:
				var at := start+dir*((i+.5)*L/count)+perp*(.018 if i%2 else -.004)
				var top := h+rng.randf_range(-.012,.014)
				fb.box(fence,at+Vector3.UP*(top*.5+.03),Vector3(.150,top-.03,.019),basis*Basis(Vector3.BACK,rng.randf_range(-.005,.005)),Color.WHITE.darkened(rng.randf_range(0.,.34)),["ny"])
			fb.uv_rot = false
			_fence_body(start,start+dir*L,h)
		else:
			fb.uv_rot = true
			fb.box(fence,start+dir*L*.5+Vector3.UP*h*.5,Vector3(L,h,.04),basis)
			fb.uv_rot = false
		var posts := maxi(1,int(L/2.4))
		for i in posts+1:
			var pp := start+dir*(L*i/posts)
			fb.box(fence,pp+Vector3(0,h*.5+.05,0)+perp*.07,Vector3(.09,h+.10,.09),basis,Color(.85,.85,.85))
			if close: fb.box(fence,pp+Vector3(0,h+.115,0)+perp*.07,Vector3(.125,.03,.125),basis)
		for y: float in [.42,h-.30]:
			fb.box(fence,start+dir*L*.5+Vector3.UP*y+perp*.045,Vector3(L,.09,.04),basis,Color(.9,.9,.9))
	fb.uv_rot = false


var _fence_shapes: Array = []

func _fence_body(a: Vector3, z: Vector3, h: float) -> void:
	_fence_shapes.append([(a+z)*.5+Vector3.UP*h*.5,Vector3(absf(z.x-a.x)+.08,h,absf(z.z-a.z)+.08)])


# ------------------------------------------------------------------ 路灯

func _lamps(root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "YardFences"
	for spec in _fence_shapes:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		cs.position = spec[0]
		cs.shape = shape
		body.add_child(cs)
	root.add_child(body)
	var street := Furniture.new()
	for zs in STREETS_Z:
		var x := X_MIN+10.
		var flip := 1.
		while x < X_MAX:
			if zs == HERO_Z and absf(x) < 128.:
				x += 38.
				flip = -flip
				continue
			var skip := false
			for cx in CROSS_X:
				if absf(x-cx) < 6.: skip = true
			if not skip: street.far_lamp(gb,Vector3(x,0,zs+flip*(ROAD_HALF+.75)),-flip)
			x += 38.
			flip = -flip
