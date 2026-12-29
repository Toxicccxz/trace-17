class_name GrassField
extends RefCounted
## 玩家活动区域附近的 3D 草地：
##   1. 按实拍草叶的覆盖轮廓和纹理构建短草，沿局部水分和磨损分布变化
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

# Measured pixel intervals through the opacity mask of ambientCG Foliage008.
# Read the strips from the pale crown to the greener point. Projecting those
# intervals onto bent ribbons avoids rectangular alpha cards at grazing angles.
const STRANDS := [
	[82,98,104,126,102,135,92,128,77,107],
	[215,229,265,279,270,302,246,279,192,218],
	[446,457,388,407,360,397,408,443,441,459],
	[533,538,508,518,511,532,537,563,559,582],
	[670,680,661,675,645,672,676,704,700,717],
	[796,803,802,814,792,812,789,812,785,805],
	[928,938,933,944,930,949,946,968,935,954]
]
const U_PX := [125., 352., 568., 780., 912.]
const SCANS := "res://assets/yard_grass/"


func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var start := rng.randf() * TAU
	var base_index := 0
	for blade in 8:
		var angle := start + 2.4 * blade + rng.randf_range(-.43,.43)
		var reach := Vector3(cos(angle),0,sin(angle))
		var side := Vector3(-reach.z,0,reach.x)
		var root := reach*rng.randf_range(.002,.052)
		var id := rng.randi_range(0,6)
		var height := rng.randf_range(.032,.077)
		var droop := rng.randf_range(.13,.46)
		var lean := reach*height*(droop*1.85+.22)
		var width := rng.randf_range(.00142,.00249)
		var twist := rng.randf_range(-.61,.61)
		var rv := rng.randf()
		# Two out of eight are flattened runners or last year's straw.
		if blade % 4 == 0:
			droop = rng.randf_range(.55,.77)
			lean *= 1.32
			rv = rng.randf_range(.76,1.)
		for row in 4:
			var t := float(row) / 3.
			var p := root + lean*t*(.38+.62*t)
			p.y = -.001 + height*t*(1.24 - droop*t*t)
			var tang := side.rotated(Vector3.UP,t*twist)
			var normal := (Vector3.UP - reach*(.18+.44*(1.-t)) + tang*.14).normalized()
			var sample_col := 4 if row==3 and id != 2 else row
			var k := sample_col*2
			var lo := float(STRANDS[id][k])
			var hi := float(STRANDS[id][k+1])
			var u := float(U_PX[sample_col])
			var r := width * (.61 + .39 * minf(1.,(hi-lo)/28.))
			if row == 3:
				r = 0.
				lo = (hi+lo)*.5
				hi = lo
			for side_id in (1 if row==3 else 2):
				st.set_normal(normal)
				st.set_uv(Vector2(rv,t))
				st.set_uv2(Vector2(u,lerpf(lo,hi,.12+.76*side_id)) / 1024.)
				st.add_vertex(p + tang*r*(side_id*2.-1.))
		for v in [0,1,3,0,3,2,2,3,5,2,5,4,4,5,6]:
			st.add_index(base_index + v)
		base_index += 7
	return st.commit()


func _blade_material() -> ShaderMaterial:
	return Mats.shader_mat("res://shaders/grass_blades.gdshader", {
		"period_yard": Game.reconstruction,
		"lawn_alb": Mats.tex(SCANS+"grass_ground_diff_2k.jpg"),
		"green_alb": Mats.tex("res://assets/textures_acg/Grass004/Grass004_2K-JPG_Color.jpg"),
		"leaf_colour": Mats.tex(SCANS+"Foliage008_1K-JPG_Color.jpg"),
		"leaf_relief": Mats.tex(SCANS+"Foliage008_1K-JPG_NormalGL.jpg"),
		"leaf_scatter": Mats.tex(SCANS+"Foliage008_1K-JPG_Scattering.jpg")
	})


# Retain the cached instance positions, scales and chunk culling. Shared meshes
# keep the same species on a given tile for every visit to the house.
func update_baked_grass(block: Node3D) -> void:
	rng.seed = 77
	var mat := _blade_material()
	var patches: Array[Mesh] = []
	for i in 3:
		var patch := _tuft_mesh()
		patch.surface_set_material(0,mat)
		patches.append(patch)
	var sequence := 0
	for child in block.get_children():
		var batch := child as MultiMeshInstance3D
		if not batch or not batch.multimesh: continue
		var source := batch.multimesh.mesh
		if not source or not source.get_surface_count(): continue
		var m := source.surface_get_material(0) as ShaderMaterial
		if not m or m.shader != mat.shader: continue
		batch.multimesh.mesh = patches[sequence%3]
		sequence += 1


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
		["grass_bermuda_01", "medium_c", 5.8, .043],
		["grass_bermuda_01", "small_c", 5.4, .048],
		["grass_bermuda_01", "flattened_a", 4.9, .053],
		["grass_bermuda_01", "dead_b", 3.9, .051],
		["grass_medium_01", "tiny_a", 1.8, .049],
		["grass_medium_01", "tiny_e", 2.2, .048],
		["grass_medium_01", "small_b", .29, .085],
		["grass_medium_01", "tall_c", .078, .08],
		["weed_plant_02", "c", .14, .078],
		["dandelion_01", "e", .096, .102],
	]
	var surfaces := {}
	var materials := {}
	for spec in variants:
		if Game.yield_build(): await root.get_tree().process_frame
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
				var distance_to_tree := minf(Vector2(px-7.9,pz-13.49).length(),Vector2(px-15.25,pz-17.72).length())
				if distance_to_tree < .32: continue
				var verge := pz < 9.74 or pz > 15.14 or absf(px-1.96) < .97 or distance_to_tree < 1.2
				var patch := .54 + .27*sin(px*3.5+pz) + .22*cos(pz*4.6-px)
				if not verge and (rng.randf() > patch or spec[1] == "tall_c"): continue
				var size := rng.randf_range(.72,1.27)*(1.07 if verge else .94)
				var h := size*rng.randf_range(.74,1.05)
				if spec[1] == "tall_c": h *= .56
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
		[Vector2(1.21, 11.94), Vector2(1.21, 15.48), Vector2.LEFT],
		[Vector2(2.72, 11.94), Vector2(2.72, 15.48), Vector2.RIGHT],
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
		var n := int(length * 42.0)
		for i in n:
			var t := rng.randf()
			var along := t * length
			var p := start.lerp(finish, t) + normal * rng.randf_range(0.009, 0.086)
			if not _clear(p, 0.009): continue
			var growth := 1.13 + .43*cos(along*6.8) + .23*sin(along*23.6)
			var scale := Vector3(1.09, growth * rng.randf_range(0.82, 1.27), 1.09)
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
