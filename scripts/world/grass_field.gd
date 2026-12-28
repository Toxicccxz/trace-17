class_name GrassField
extends RefCounted
## 玩家活动区域附近的 3D 草地：
##   1. 程序化短草叶（密集，近处）——颜色取自地面草坪贴图
##   2. 路沿和草坪交界处的高草与阔叶草本
## 用矩形排除区（房屋、步道、车道、人行道、道路）避开不该长草的地方。分块 MultiMesh 便于视锥剔除与距离淡出。

var no_grass: Array[Rect2] = []
var rng := RandomNumberGenerator.new()


func exclude(x0: float, z0: float, x1: float, z1: float) -> void:
	no_grass.append(Rect2(minf(x0, x1), minf(z0, z1), absf(x1 - x0), absf(z1 - z0)))


var _mask := PackedByteArray()
var _mask_origin := Vector2.ZERO
var _mask_w := 0
var _mask_h := 0
const CELL := 0.25


func _mask_init(region: Rect2) -> void:
	_mask_origin = region.position
	_mask_w = int(ceil(region.size.x / CELL))
	_mask_h = int(ceil(region.size.y / CELL))
	_mask.resize(_mask_w * _mask_h)
	for j in _mask_h:
		for i in _mask_w:
			var p := _mask_origin + Vector2((i + 0.5) * CELL, (j + 0.5) * CELL)
			var ok := 1
			for r in no_grass:
				if r.has_point(p):
					ok = 0
					break
			_mask[j * _mask_w + i] = ok


func is_lawn(x: float, z: float) -> bool:
	var i := int((x - _mask_origin.x) / CELL)
	var j := int((z - _mask_origin.y) / CELL)
	if i < 0 or j < 0 or i >= _mask_w or j >= _mask_h:
		return false
	return _mask[j * _mask_w + i] == 1


func build(root: Node3D, _area: Rect2, blade_area: Rect2) -> void:
	rng.seed = 77
	_mask_init(blade_area)
	_blades(root, blade_area)


# ------------------------------------------------------------------ 程序化草叶

func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_blades := 9
	for i in n_blades:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.05)
		var base := Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rng.randf_range(0.036, 0.085)
		var w := rng.randf_range(0.0023, 0.0044)
		var face := rng.randf() * TAU
		var side := Vector3(cos(face), 0, sin(face))
		var lean_dir := Vector3(-sin(face), 0, cos(face)) * rng.randf_range(-1.0, 1.0) + side * rng.randf_range(-0.3, 0.3)
		var lean := lean_dir * h * rng.randf_range(0.38, 0.96)
		var rv := rng.randf()
		var p0 := base
		var p1 := base + Vector3(0, h * 0.55, 0) + lean * 0.3
		var p2 := base + Vector3(0, h, 0) + lean
		var nrm := side.cross(Vector3.UP).normalized()
		# 两段四边形 + 叶尖三角
		var l0: Vector3 = p0 - side * w
		var r0: Vector3 = p0 + side * w
		var l1: Vector3 = p1 - side * w * 0.7
		var r1: Vector3 = p1 + side * w * 0.7
		var verts := [[l0, 0.0], [r0, 0.0], [r1, 0.55], [l0, 0.0], [r1, 0.55], [l1, 0.55], [l1, 0.55], [r1, 0.55], [p2, 1.0]]
		for v in verts:
			st.set_normal(nrm)
			st.set_uv(Vector2(rv, v[1]))
			st.add_vertex(v[0])
	st.index()
	return st.commit()


func _blade_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass_blades.gdshader")
	mat.set_shader_parameter("lawn_alb", Mats.tex("res://assets/textures/leafy_grass/leafy_grass_diff_2k.jpg"))
	mat.set_shader_parameter("green_alb", Mats.tex("res://assets/textures_acg/Grass004/Grass004_2K-JPG_Color.jpg"))
	return mat


func _blades(root: Node3D, region: Rect2) -> void:
	var mat := _blade_material()
	var meshes := []
	for k in 3:
		var m := _tuft_mesh()
		m.surface_set_material(0, mat)
		meshes.append(m)
	var chunk := 5.0
	var density := 96.0 # 草丛 / m²
	var x := region.position.x
	while x < region.end.x:
		var z := region.position.y
		while z < region.end.y:
			var lists := [[], [], []]
			var n := int(chunk * chunk * density)
			for i in n:
				var px := x + rng.randf() * chunk
				var pz := z + rng.randf() * chunk
				if not is_lawn(px, pz):
					continue
				var s := rng.randf_range(0.74, 1.18)
				var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s)), Vector3(px, 0.0, pz))
				lists[i % 3].append(t)
			for k in 3:
				_add_mm(root, meshes[k], lists[k], 16.0, false)
			z += chunk
		x += chunk


# Low-poly runners, isolated taller tufts and occasional broadleaf rosettes.
# Use the original glTF surfaces and the separately published coverage maps.
func _tufts(root: Node3D, region: Rect2) -> void:
	var variants := [
		["grass_bermuda_01", "medium_c", 10.4, 0.043],
		["grass_bermuda_01", "medium_d", 8.3, 0.043],
		["grass_bermuda_01", "dead_b", 4.2, 0.051],
		["grass_medium_01", "tiny_a", 2.1, 0.049],
		["grass_medium_01", "small_b", 0.29, 0.085],
		["grass_medium_01", "tall_c", 0.069, 0.08],
		["weed_plant_02", "c", 0.14, 0.078],
		["dandelion_01", "e", 0.096, 0.102],
	]
	var surfaces := {}
	var materials := {}
	for spec in variants:
		var id: String = spec[0]
		if not materials.has(id):
			var atlas := "res://assets/models/%s/textures/%s_" % [id, id]
			materials[id] = Mats.shader_mat("res://shaders/meadow_cover.gdshader", {
				"albedo_map": Mats.tex(atlas + "diff_1k.jpg"),
				"lawn_map": Mats.tex("res://assets/textures_acg/Grass004/Grass004_2K-JPG_Color.jpg"),
				"normal_map": Mats.tex(atlas + "nor_gl_1k.jpg"),
				"opacity_map": Mats.tex("res://assets/meadow/%s_alpha_1k.png" % id),
				"broadleaf": not id.begins_with("grass_"),
				"fade_start": 11.0, "fade_end": 19.0,
			})
			var scene := Props.scene(id)
			if not scene: continue
			var plant := scene.instantiate()
			for part in plant.find_children("*","MeshInstance3D",true,false):
				var key := String(part.name).trim_suffix("_LOD0")
				surfaces[key] = (part as MeshInstance3D).mesh
			plant.free()
		var variant := "%s_%s" % [id, spec[1]]
		var mesh: Mesh = surfaces.get(variant)
		if not mesh:
			push_warning("Missing ground cover mesh: " + variant)
			continue
		var tile := 12.0
		var x := region.position.x
		while x < region.end.x:
			var end := minf(region.end.x, x + tile)
			var xfs: Array[Transform3D] = []
			var n := int((end - x) * region.size.y * float(spec[2]))
			for i in n:
				var px := rng.randf_range(x, end)
				var pz := rng.randf_range(region.position.y, region.end.y)
				var r: float = spec[3]
				if not _clear(Vector2(px, pz), r): continue
				var verge := pz > 17.0 or pz < 9.74 or pz > 15.14 or absf(px + 1.0) < 0.97
				var patch := 0.61 + 0.21 * sin(px * 3.5 + pz) + 0.17 * cos(pz * 4.6 - px)
				if not verge and (rng.randf() > patch or spec[1] == "tall_c"): continue
				var size := rng.randf_range(0.74, 1.36) * (1.09 if verge else 0.93)
				var h := size * rng.randf_range(0.87, 1.36)
				if spec[1] == "tall_c": h *= 0.66
				var xf := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, h, size))
				xfs.append(Transform3D(xf, Vector3(px, -0.002, pz)))
			_add_mm(root, mesh, xfs, 28.0, false, materials[id])
			x = end


# The baked exclusion grid stops short of concrete. Plant finer ribbons along
# those margins so the edge thins out in clumps, with a few overhanging tips.
func fringe(root: Node3D) -> void:
	var mat := _blade_material()
	var mesh := _tuft_mesh()
	mesh.surface_set_material(0, mat)
	var strips := [
		[Vector2(-1.60, 10.62), Vector2(-1.60, 15.48), Vector2.LEFT],
		[Vector2(-0.40, 10.62), Vector2(-0.40, 15.48), Vector2.RIGHT],
		[Vector2(7.50, 9.42), Vector2(7.50, 15.48), Vector2.LEFT],
		[Vector2(-12.22, 15.50), Vector2(7.49, 15.50), Vector2.UP],
		[Vector2(-18.90, 17.00), Vector2(18.90, 17.00), Vector2.DOWN],
		[Vector2(-18.90, 18.35), Vector2(18.90, 18.35), Vector2.UP],
	]
	for strip in strips:
		var start: Vector2 = strip[0]
		var finish: Vector2 = strip[1]
		var normal: Vector2 = strip[2]
		var length := start.distance_to(finish)
		var xfs: Array[Transform3D] = []
		var n := int(length * 17.0)
		for i in n:
			var t := rng.randf()
			var along := t * length
			var p := start.lerp(finish, t) + normal * rng.randf_range(0.021, 0.13)
			if not _clear(p, 0.015): continue
			var growth := 0.91 + 0.24 * cos(along * 6.8) + 0.18 * sin(along * 23.6)
			var scale := Vector3(0.85, growth * rng.randf_range(0.76, 1.19), 0.85)
			var xf := Basis(Vector3.UP, rng.randf() * TAU).scaled(scale)
			xfs.append(Transform3D(xf, Vector3(p.x, -0.002, p.y)))
		_add_mm(root, mesh, xfs, 14.0 + length * 0.5, false)


func _clear(p: Vector2, margin: float) -> bool:
	for rect in no_grass:
		if rect.grow(margin).has_point(p): return false
	return true


func _add_mm(root: Node3D, mesh: Mesh, xfs: Array, range_end: float, shadows: bool, material: Material = null) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if material: mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mmi.visibility_range_end = range_end
	# Blade and scan shaders shorten each root before the tile is culled.
	root.add_child(mmi)
