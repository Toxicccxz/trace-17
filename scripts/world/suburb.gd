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

const SIDING := [Color(0.93, 0.91, 0.86), Color(0.78, 0.76, 0.7), Color(0.62, 0.66, 0.68), Color(0.7, 0.72, 0.64),
		Color(0.86, 0.8, 0.68), Color(0.55, 0.6, 0.66), Color(0.9, 0.88, 0.84), Color(0.66, 0.6, 0.52),
		Color(0.48, 0.52, 0.5), Color(0.74, 0.72, 0.74)]
const ROOFS := [Color(0.5, 0.5, 0.52), Color(0.42, 0.38, 0.35), Color(0.35, 0.35, 0.37), Color(0.55, 0.5, 0.45), Color(0.3, 0.3, 0.3)]
const DOORS := [Color(0.35, 0.06, 0.05), Color(0.08, 0.12, 0.2), Color(0.06, 0.06, 0.06), Color(0.85, 0.84, 0.8), Color(0.15, 0.22, 0.15), Color(0.4, 0.28, 0.16)]
const CAR_COLS := [Color(0.62, 0.63, 0.65), Color(0.9, 0.9, 0.9), Color(0.05, 0.05, 0.06), Color(0.1, 0.14, 0.25), Color(0.4, 0.05, 0.05), Color(0.32, 0.33, 0.35), Color(0.75, 0.73, 0.7)]

var rng := RandomNumberGenerator.new()
var kit: HouseKit
var gb: MeshBuilder      # 地面（无碰撞）
var cb: MeshBuilder      # 车辆
var distant := false
var batch_index := 0
var tb_trunk: MeshBuilder
var tb_crown: MeshBuilder
var lamp_spots := []     # [pos, near(bool), facing(Vector3)]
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
	cb = MeshBuilder.new()
	cb.collide = false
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
	_ground()
	await root.get_tree().process_frame
	await _houses(root)
	_hero_lot()
	_street_trees()
	_fences()
	_lamps(root)
	await root.get_tree().process_frame
	await _build_trees(root)
	await _build_bushes(root)
	await root.get_tree().process_frame
	gb.commit(root, "Ground", false)
	if not cb.is_empty(): cb.commit(root, "ParkedCars", true)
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
	var y_road := -0.13
	_terrain(asphalt,y_road,-EX_X,EX_Z0,EX_X,EX_Z1)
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
			_terrain(lawn,0.,xa,za,xb,zb)
			# 路缘立面 + 顶面 + 人行道
			if zi[2]:
				_curb_edge(Vector3(xa, 0, za), Vector3(xb, 0, za), Vector3.FORWARD, xi)
			if zi[3]:
				_curb_edge(Vector3(xa, 0, zb), Vector3(xb, 0, zb), Vector3.BACK, xi)
			if xi[2]:
				_curb_edge(Vector3(xa, 0, za), Vector3(xa, 0, zb), Vector3.LEFT, zi)
			if xi[3]:
				_curb_edge(Vector3(xb, 0, za), Vector3(xb, 0, zb), Vector3.RIGHT, zi)


func _curb_edge(a: Vector3, bb: Vector3, out: Vector3, _iv: Array) -> void:
	var y_road := -0.13
	gb.quad(concrete, a + Vector3(0, y_road, 0), bb + Vector3(0, y_road, 0), bb + Vector3(0, 0.0, 0), a + Vector3(0, 0.0, 0), out)
	var inw := -out
	# 路缘顶 0.15 m
	gb.quad(concrete, a + Vector3(0, 0.004, 0), bb + Vector3(0, 0.004, 0), bb + inw * 0.15 + Vector3(0, 0.004, 0), a + inw * 0.15 + Vector3(0, 0.004, 0), Vector3.UP)
	# 人行道：距路缘 1.5 m（草带）后 1.5 m 宽
	if a.distance_to(bb) > 30.0:
		var s0 := 1.5
		var s1 := 3.0
		gb.quad(sidewalk, a + inw * s0 + Vector3(0, 0.008, 0), bb + inw * s0 + Vector3(0, 0.008, 0),
				bb + inw * s1 + Vector3(0, 0.008, 0), a + inw * s1 + Vector3(0, 0.008, 0), Vector3.UP)


# ------------------------------------------------------------------ 房屋

func _houses(root: Node) -> void:
	for zs in STREETS_Z:
		await root.get_tree().process_frame
		for side in [-1, 1]:
			var x := X_MIN + 10.0
			while x <= X_MAX - 10.0:
				var skip := false
				for cx in CROSS_X:
					if absf(x - cx) < 16.0:
						skip = true
				if zs == HERO_Z and side == -1 and absf(x) < 1.0:
					skip = true
				if not skip:
					var is_far: bool = absf(x) > 69 or zs != HERO_Z
					if is_far != distant or (int(x+320) % 100 == 0):
						_finish_block(root)
					distant = is_far
					_one_house(zs, side, x)
				x += 20.0
			_finish_block(root)


# 分街段提交，避免每盏近灯和每个阴影级联都处理整座街区。
func _finish_block(root: Node) -> void:
	for pair in [[kit.b,"Block"],[kit.g,"Windows"],[cb,"Cars"]]:
		var builder: MeshBuilder = pair[0]
		if builder.is_empty(): continue
		var mi := builder.commit(root, "%s%d" % [pair[1],batch_index], pair[1] != "Windows" and not distant)
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if distant:
			mi.add_to_group("horizon",true)
	batch_index += 1


func _one_house(zs: float, side: int, lot_x: float) -> void:
	var dist := Vector2(lot_x, zs + side * 20.0 - 3.0).length()
	var far := dist > 77.0
	var p := {}
	var garage := 0
	if rng.randf() < 0.55:
		garage = 1 if rng.randf() < 0.5 else -1
	# 紧邻案发住宅的两户：车库在远离案发住宅的一侧
	if zs == HERO_Z and side == -1 and absf(lot_x) < 25.0:
		garage = 1 if lot_x > 0 else -1
	var w := rng.randf_range(10.5, 13.5)
	if garage != 0:
		w = minf(w, 11.0)
	var d := rng.randf_range(9.0, 11.5)
	p.w = w
	p.d = d
	p.stories = 1 if rng.randf() < 0.55 else 2
	if zs == HERO_Z and absf(lot_x)<60.: p.stories = 2
	p.pitch = rng.randf_range(0.4, 0.6)
	p.siding = SIDING[rng.randi() % SIDING.size()]
	p.roof = ROOFS[rng.randi() % ROOFS.size()]
	p.door = DOORS[rng.randi() % DOORS.size()]
	p.door_x = rng.randf_range(-w * 0.25, w * 0.1)
	p.garage = garage
	p.chimney = rng.randf() < 0.3
	p.lit = 0.12
	p.far = far
	if rng.randf() < 0.4:
		p.shutters = [Color(0.1, 0.12, 0.1), Color(0.08, 0.1, 0.16), Color(0.2, 0.08, 0.06), Color(0.05, 0.05, 0.05)][rng.randi() % 4]
	var front := zs - 14.0 * (1 if side < 0 else -1)
	var shift := -garage * 3.2
	var basis := Basis.IDENTITY if side < 0 else Basis(Vector3.UP, PI)
	var cz := front - d * 0.5 if side < 0 else front + d * 0.5
	var origin := Vector3(lot_x + (shift if side < 0 else -shift) + rng.randf_range(-0.8, 0.8), 0, cz)
	var xf := Transform3D(basis, origin)
	kit.neighbor_house(xf, p)
	# 车道 / 步道 / 车 / 树（局部坐标：正面 +Z，z1 = 正面墙）
	var z1 := d * 0.5
	var road_z := z1 + 14.0 - ROAD_HALF
	var dx: float
	var dwid: float
	var dz0: float
	if garage != 0:
		var gx: float = (w * 0.5 + 3.2) if garage > 0 else (-w * 0.5 - 3.2)
		dx = gx
		dwid = 5.0
		dz0 = z1 + 0.6
	else:
		dx = (w * 0.5 + 1.8) * (1.0 if rng.randf() < 0.5 else -1.0)
		dwid = 3.0
		dz0 = z1 - 5.0
	_local_quad(xf, concrete, Vector2(dx - dwid * 0.5, dz0), Vector2(dx + dwid * 0.5, road_z), 0.012)
	_local_quad(xf, concrete, Vector2(p.door_x - 0.6, z1 + 1.7), Vector2(p.door_x + 0.6, z1 + 7.5), 0.01)
	if absf(lot_x) < 60.0 and absf(zs - HERO_Z) < 1.0:
		_nog(xf, -w * 0.5 - 0.4, -d * 0.5 - 0.4, w * 0.5 + 0.4, z1 + 1.6)
		_nog(xf, dx - dwid * 0.5, dz0, dx + dwid * 0.5, road_z)
		_nog(xf, p.door_x - 0.7, z1, p.door_x + 0.7, z1 + 7.6)
		if garage != 0:
			var gx2: float = (w * 0.5 + 3.2) if garage > 0 else (-w * 0.5 - 3.2)
			_nog(xf, gx2 - 3.4, z1 - 6.6, gx2 + 3.4, z1 + 1.0)
	if rng.randf() < 0.65:
		var kind := "suv" if rng.randf() < 0.5 else "sedan"
		var cxf := xf * Transform3D(Basis(Vector3.UP, PI * 0.5 * (1.0 if rng.randf() < 0.7 else -1.0)), Vector3(dx + (1.2 if garage != 0 else 0.0), 0, z1 + 4.5))
		_park(cxf, CAR_COLS[rng.randi() % CAR_COLS.size()], kind)
	if rng.randf() < 0.18:
		var cxf2 := xf * Transform3D(Basis(Vector3.UP, PI * (0.5 if rng.randf() < 0.5 else -0.5)), Vector3(rng.randf_range(-4, 4), -0.13, road_z + 1.15))
		_park(cxf2, CAR_COLS[rng.randi() % CAR_COLS.size()], "sedan")
	# 地基灌木（近处房屋）
	if dist < 140.0:
		var bx := -w * 0.5 + 0.7
		while bx < w * 0.5 - 0.6:
			if absf(bx - p.door_x) > 1.1 and rng.randf() < 0.85:
				bush_spots.append([xf * Vector3(bx, 0, z1 + 0.62), rng.randf_range(0.75, 1.05)])
			bx += rng.randf_range(1.1, 1.5)
	# 树
	if rng.randf() < 0.55:
		var tx := rng.randf_range(-w * 0.5, w * 0.5)
		if absf(tx - dx) > 3.0:
			_add_tree(xf * Vector3(tx, 0, z1 + rng.randf_range(3.0, 5.5)), rng.randf_range(7, 12))
	for k in rng.randi_range(1, 3):
		_add_tree(xf * Vector3(rng.randf_range(-w * 0.6, w * 0.6), 0, -d * 0.5 - rng.randf_range(6.0, 22.0)), rng.randf_range(8, 15))


func _park(xf: Transform3D, paint: Color, kind: String) -> void:
	if not distant:
		Vehicles.car(cb,xf,paint,kind)
		return
	# 远景只需车身、座舱玻璃与车顶轮廓。
	cb.xf = xf
	var m := Mats.solid(Color.WHITE,0.38,0.36,{"vcol":true})
	var roof := 1.69 if kind == "suv" else 1.42
	cb.box(m,Vector3(0,0.58,0),Vector3(4.65,0.88,1.85),Basis.IDENTITY,paint)
	cb.box(Mats.solid(Color("29333a"),0.21),Vector3(-0.3,(roof+1.0)*0.5,0), Vector3(2.82,roof-1.0,1.72))
	cb.box(m,Vector3(-0.3,roof,0),Vector3(2.68,0.06,1.65),Basis.IDENTITY,paint)
	cb.xf = Transform3D.IDENTITY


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
	# 与左侧双车库相接的沥青车道，右侧浅色步道。
	gb.quad(asphalt,Vector3(-6.66,.012,8.),Vector3(.43,.012,8.),Vector3(.80,.012,18.5),Vector3(-6.90,.012,18.5),Vector3.UP)
	_terrain(concrete,.016,.35,9.80,3.67,11.89)
	_terrain(concrete,.013,1.25,11.89,2.67,15.5)
	_terrain(Mats.pbr("wood_chips",1.5,Color(.8,.72,.65)),.015,4.,9.8,6.9,10.89)
	bush_spots.append([Vector3(-7.75, 0.0, 6.4), 1.1])
	bush_spots.append([Vector3(-7.7, 0.0, 4.9), 0.9])
	# 街对面的树不要太靠近玩家活动区
	tree_spots.append([Vector3(-24.0, 0, 12.0), 11.0, 4.0, Color(0.85, 0.45, 0.12)])
	tree_spots.append([Vector3(23.0, 0, -12.0), 13.0, 4.5, Color(0.75, 0.6, 0.2)])


func _street_trees() -> void:
	for zs in STREETS_Z:
		for side in [-1.0, 1.0]:
			var x := X_MIN + 6.0
			while x < X_MAX:
				var ok := rng.randf() < 0.45
				for cx in CROSS_X:
					if absf(x - cx) < 12.0:
						ok = false
				if zs == HERO_Z and side < 0 and absf(x) < 14.0:
					ok = false
				if ok:
					_add_tree(Vector3(x + rng.randf_range(-2, 2), 0, zs + side * (ROAD_HALF + 0.75)), rng.randf_range(9, 14))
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
	var fence := Mats.pbr("weathered_plank_siding", 1.57, Color(0.95, 0.88, 0.8), {"rough": 1.0})
	var fb := kit.b
	var save_rot := fb.uv_rot
	var h := 1.8
	var lines := []
	for x in [-70.0, -50.0, -30.0, -10.0, 10.0, 30.0, 50.0, 70.0]:
		lines.append([Vector2(x, -2.6 if absf(x) == 10.0 else -4.5), Vector2(x, -27.0)])
	lines.append([Vector2(-70.0, -27.0), Vector2(70.0, -27.0)])
	for l in lines:
		var a: Vector2 = l[0]
		var bb: Vector2 = l[1]
		var d := (bb - a)
		var L := d.length()
		var dir := Vector3(d.x / L, 0, d.y / L)
		var perp := Vector3(-dir.z, 0, dir.x)
		var basis := Basis(dir, Vector3.UP, perp)
		var mid := Vector3((a.x + bb.x) * 0.5, h * 0.5, (a.y + bb.y) * 0.5)
		fb.uv_rot = true
		# 门（案发住宅两侧的侧院门留空 1 m）
		if absf(a.x) == 10.0:
			var gate_s := 1.2
			var seg_a := Vector3(a.x, h * 0.5, a.y) + dir * (gate_s + (L - gate_s) * 0.5)
			fb.box(fence, seg_a, Vector3(L - gate_s, h, 0.04), basis)
		else:
			fb.box(fence, mid, Vector3(L, h, 0.04), basis)
		fb.uv_rot = false
		var posts := int(L / 2.4)
		for i in posts + 1:
			var pp := Vector3(a.x, 0, a.y) + dir * (L * i / posts)
			fb.box(fence, pp + Vector3(0, h * 0.5, 0) + perp * 0.05, Vector3(0.09, h + 0.05, 0.09), basis)
		fb.box(fence, mid + Vector3(0, 0.45 - h * 0.5, 0) + perp * 0.04, Vector3(L, 0.09, 0.04), basis)
		fb.box(fence, mid + Vector3(0, h * 0.5 - 0.3, 0) + perp * 0.04, Vector3(L, 0.09, 0.04), basis)
	fb.uv_rot = save_rot


# ------------------------------------------------------------------ 路灯

func _lamps(root: Node3D) -> void:
	var pole := Mats.solid(Color(0.12, 0.12, 0.12), 0.55, 0.5)
	var head := Mats.solid(Color(0.75, 0.74, 0.7), 0.4, 0.2)
	var near_count := 0
	for zs in STREETS_Z:
		var x := X_MIN + 8.0
		var flip := 1.0
		while x < X_MAX:
			var skip := false
			for cx in CROSS_X:
				if absf(x - cx) < 6.0:
					skip = true
			if not skip:
				var z: float = zs + flip * (ROAD_HALF + 0.55)
				var pos := Vector3(x, 0, z)
				var dist := Vector2(x, z - 10.0).length()
				if dist < 60.0 and zs == HERO_Z:
					var lamp := Props.spawn(root, "street_lamp_01", pos, Vector3(0, 0 if flip < 0 else 180, 0), 1.25)
					if lamp:
						var l := OmniLight3D.new()
						l.position = pos + Vector3(0, 4.45, 0)
						l.light_color = Color(1.0, 0.78, 0.52)
						l.light_energy = 0.0
						l.omni_range = 16.0
						l.omni_attenuation = 1.1
						l.shadow_enabled = false
						l.light_volumetric_fog_energy = 1.2
						root.add_child(l)
						near_count += 1
				else:
					gb.cylinder(pole, pos, 0.09, 6.5, 8, Basis.IDENTITY, Color.WHITE, false, true, 0.06)
					gb.beam(pole, pos + Vector3(0, 6.4, 0), pos + Vector3(0, 6.5, -flip * 1.4), 0.08, 0.08)
					gb.box(head, pos + Vector3(0, 6.42, -flip * 1.45), Vector3(0.3, 0.1, 0.55))
					if false and dist < 170.0:
						var l2 := OmniLight3D.new()
						l2.position = pos + Vector3(0, 6.0, -flip * 1.45)
						l2.light_color = Color(1.0, 0.75, 0.48)
						l2.light_energy = 2.5
						l2.omni_range = 18.0
						l2.omni_attenuation = 1.2
						l2.light_volumetric_fog_energy = 0.8
						root.add_child(l2)
			x += 44.0
			flip = -flip
