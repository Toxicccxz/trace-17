class_name MeshBuilder
extends RefCounted
## 按材质累积三角形的网格构建器。
## - 默认 UV 为世界空间米制投影（相邻墙段纹理无缝衔接）。
## - quad/tri 只需给出一个“朝外”提示向量，自动修正绕序（Godot 以顺时针为正面）。
## - 可同时收集碰撞三角形，commit 时生成一个 ConcavePolygonShape3D。

var xf := Transform3D.IDENTITY
var collide := true
var uv_rot := false
## >0 时，单一材质且不跳过面的 box() 自动生成倒角盒（边缘高光，去掉“CG 锐边”）
var bevel := 0.0
var _tools := {}
var _faces := PackedVector3Array()


func _st(mat: Material) -> SurfaceTool:
	var st: SurfaceTool = _tools.get(mat)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		_tools[mat] = st
	return st


func is_empty() -> bool:
	return _tools.is_empty()


func _auto_uv(p: Vector3, n: Vector3) -> Vector2:
	var u: Vector3
	var v: Vector3
	if absf(n.y) > 0.97:
		u = Vector3.RIGHT
		v = Vector3.BACK
	else:
		u = Vector3.UP.cross(n).normalized()
		v = -(Vector3.UP - n * n.y).normalized()
	var uv := Vector2(p.dot(u), p.dot(v))
	if uv_rot:
		uv = Vector2(uv.y, -uv.x)
	return uv


## 四边形：a,b,c,d 为循环顺序的四个角（局部坐标，受 xf 变换）
func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint := Vector3.ZERO,
		col := Color.WHITE, uvs := PackedVector2Array(), uv2s := PackedVector2Array(), normals := []) -> void:
	var p := [xf * a, xf * b, xf * c, xf * d]
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if n.length_squared() < 1e-12:
		n = (p[2] - p[0]).cross(p[3] - p[0])
	n = n.normalized()
	var order := [0, 1, 2, 3]
	if hint != Vector3.ZERO and n.dot(xf.basis * hint) < 0.0:
		order = [0, 3, 2, 1]
		n = -n
	var nn := []
	if normals.size() == 4:
		for i in 4:
			nn.append((xf.basis * normals[i]).normalized())
	var uvv := []
	for i in 4:
		uvv.append(uvs[i] if uvs.size() == 4 else _auto_uv(p[i], n))
	var tg := _tangent(n, p[0], p[1], p[2], uvv[0], uvv[1], uvv[2])
	var st := _st(mat)
	for tri_idx in [[0, 2, 1], [0, 3, 2]]:
		for k in tri_idx:
			var i: int = order[k]
			var vn: Vector3 = nn[i] if nn.size() == 4 else n
			st.set_normal(vn)
			st.set_tangent(tg if nn.size() != 4 else _ortho_tangent(vn, tg))
			st.set_color(col)
			st.set_uv(uvv[i])
			if uv2s.size() == 4:
				st.set_uv2(uv2s[i])
			st.add_vertex(p[i])
			if collide:
				_faces.append(p[i])


func tri(mat: Material, a: Vector3, b: Vector3, c: Vector3, hint := Vector3.ZERO, col := Color.WHITE) -> void:
	var p := [xf * a, xf * b, xf * c]
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	var order := [0, 2, 1]
	if hint != Vector3.ZERO and n.dot(xf.basis * hint) < 0.0:
		order = [0, 1, 2]
		n = -n
	var uvv := [_auto_uv(p[0], n), _auto_uv(p[1], n), _auto_uv(p[2], n)]
	var tg := _tangent(n, p[0], p[1], p[2], uvv[0], uvv[1], uvv[2])
	var st := _st(mat)
	for i in order:
		st.set_normal(n)
		st.set_tangent(tg)
		st.set_color(col)
		st.set_uv(uvv[i])
		st.add_vertex(p[i])
		if collide:
			_faces.append(p[i])


## 由三角形位置与 UV 求切线（与 MikkTSpace 约定一致：副切线 = w · cross(N, T) 指向 +V）
static func _tangent(n: Vector3, p0: Vector3, p1: Vector3, p2: Vector3, t0: Vector2, t1: Vector2, t2: Vector2) -> Plane:
	var e1 := p1 - p0
	var e2 := p2 - p0
	var d1 := t1 - t0
	var d2 := t2 - t0
	var det := d1.x * d2.y - d2.x * d1.y
	if absf(det) < 1e-12:
		return Plane(n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized(), 1.0)
	var r := 1.0 / det
	var t := (e1 * d2.y - e2 * d1.y) * r
	var bt := (e2 * d1.x - e1 * d2.x) * r
	t = (t - n * n.dot(t)).normalized()
	if not t.is_finite() or t.length_squared() < 0.5:
		t = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	return Plane(t, 1.0 if n.cross(t).dot(bt) >= 0.0 else -1.0)


static func _ortho_tangent(n: Vector3, tg: Plane) -> Plane:
	var t := tg.normal - n * n.dot(tg.normal)
	if t.length_squared() < 1e-8:
		t = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT)
	return Plane(t.normalized(), tg.d)


## 凸多边形（扇形三角化）
func poly(mat: Material, pts: Array, hint: Vector3, col := Color.WHITE) -> void:
	for i in range(1, pts.size() - 1):
		tri(mat, pts[0], pts[i], pts[i + 1], hint, col)


## 盒子。mat 可为单一材质，或 {"px","nx","py","ny","pz","nz","*"} 的字典（局部面方向）
func box(mat, center: Vector3, size: Vector3, basis := Basis.IDENTITY, col := Color.WHITE, skip := []) -> void:
	if bevel > 0.0 and skip.is_empty() and mat is Material:
		bbox(mat, center, size, basis, col, bevel)
		return
	var h := size * 0.5
	var faces := [
		["px", Vector3.RIGHT, Vector3.BACK, Vector3.UP, h.x, h.z, h.y],
		["nx", Vector3.LEFT, Vector3.BACK, Vector3.UP, h.x, h.z, h.y],
		["py", Vector3.UP, Vector3.RIGHT, Vector3.BACK, h.y, h.x, h.z],
		["ny", Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, h.y, h.x, h.z],
		["pz", Vector3.BACK, Vector3.RIGHT, Vector3.UP, h.z, h.x, h.y],
		["nz", Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, h.z, h.x, h.y],
	]
	for f in faces:
		if skip.has(f[0]):
			continue
		var m: Material = null
		if mat is Dictionary:
			m = mat.get(f[0], mat.get("*"))
		else:
			m = mat
		if m == null:
			continue
		var n: Vector3 = basis * f[1]
		var t1: Vector3 = basis * f[2] * f[5]
		var t2: Vector3 = basis * f[3] * f[6]
		var c: Vector3 = center + n * f[4]
		quad(m, c - t1 - t2, c + t1 - t2, c + t1 + t2, c - t1 + t2, n, col)


## 倒角盒：6 个内缩面 + 12 条倒角带 + 8 个角三角形；倒角带使用相邻面的法线，着色上呈圆角
func bbox(mat: Material, center: Vector3, size: Vector3, basis := Basis.IDENTITY, col := Color.WHITE, r := 0.01) -> void:
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.45)
	var hi := h - Vector3(r, r, r)
	var nb := basis.inverse().transposed()
	for axis in 3:
		var a1 := (axis + 1) % 3
		var a2 := (axis + 2) % 3
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var pts := []
			for k in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var v := Vector3.ZERO
				v[axis] = s * h[axis]
				v[a1] = k[0] * hi[a1]
				v[a2] = k[1] * hi[a2]
				pts.append(center + basis * v)
			quad(mat, pts[0], pts[1], pts[2], pts[3], (nb * n).normalized(), col)
	for i in 3:
		for j in range(i + 1, 3):
			var k := 3 - i - j
			for si in [-1.0, 1.0]:
				for sj in [-1.0, 1.0]:
					var ni := Vector3.ZERO
					ni[i] = si
					var nj := Vector3.ZERO
					nj[j] = sj
					var e := []
					for sk in [-1.0, 1.0]:
						var va := Vector3.ZERO
						va[i] = si * h[i]
						va[j] = sj * hi[j]
						va[k] = sk * hi[k]
						var vb := Vector3.ZERO
						vb[i] = si * hi[i]
						vb[j] = sj * h[j]
						vb[k] = sk * hi[k]
						e.append([center + basis * va, center + basis * vb])
					var wni := (nb * ni).normalized()
					var wnj := (nb * nj).normalized()
					quad(mat, e[0][0], e[0][1], e[1][1], e[1][0], (wni + wnj).normalized(), col,
							PackedVector2Array(), PackedVector2Array(), [wni, wnj, wnj, wni])
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var a := center + basis * Vector3(sx * h.x, sy * hi.y, sz * hi.z)
				var b := center + basis * Vector3(sx * hi.x, sy * h.y, sz * hi.z)
				var c := center + basis * Vector3(sx * hi.x, sy * hi.y, sz * h.z)
				tri(mat, a, b, c, (nb * Vector3(sx, sy, sz)).normalized(), col)


## 两点之间的方条（如栏杆、木条）
func beam(mat, a: Vector3, b: Vector3, w: float, h: float, col := Color.WHITE) -> void:
	var d := b - a
	var L := d.length()
	if L < 1e-5:
		return
	var z := d / L
	var up := Vector3.UP if absf(z.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	box(mat, (a + b) * 0.5, Vector3(w, h, L), Basis(x, y, z), col)


## 圆柱（沿 basis 的 Y 轴），smooth=true 时使用平滑法线
func cylinder(mat: Material, base: Vector3, radius: float, height: float, segs := 16, basis := Basis.IDENTITY,
		col := Color.WHITE, caps := true, smooth := true, radius_top := -1.0) -> void:
	var rt := radius if radius_top < 0.0 else radius_top
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var p00 := base + basis * (d0 * radius)
		var p10 := base + basis * (d1 * radius)
		var p11 := base + basis * (d1 * rt + Vector3.UP * height)
		var p01 := base + basis * (d0 * rt + Vector3.UP * height)
		var hint := basis * ((d0 + d1) * 0.5)
		if smooth:
			var n0 := basis * d0
			var n1 := basis * d1
			quad(mat, p00, p10, p11, p01, hint, col, PackedVector2Array(), PackedVector2Array(), [n0, n1, n1, n0])
		else:
			quad(mat, p00, p10, p11, p01, hint, col)
	if caps:
		var top := []
		var bot := []
		for i in segs:
			var a := TAU * i / segs
			var d := Vector3(cos(a), 0, sin(a))
			bot.append(base + basis * (d * radius))
			top.append(base + basis * (d * rt + Vector3.UP * height))
		poly(mat, top, basis * Vector3.UP, col)
		poly(mat, bot, basis * Vector3.DOWN, col)


## 追加图元网格数组（例如 SphereMesh.get_mesh_arrays()），可选顶点扰动回调 f(Vector3)->Vector3
func append_arrays(mat: Material, arrays: Array, local: Transform3D, col := Color.WHITE, displace := Callable()) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tans = arrays[Mesh.ARRAY_TANGENT]
	var uvs = arrays[Mesh.ARRAY_TEX_UV]
	var idx = arrays[Mesh.ARRAY_INDEX]
	var st := _st(mat)
	var full := xf * local
	var nb := full.basis.inverse().transposed()
	var count: int = idx.size() if idx != null and idx.size() > 0 else verts.size()
	# 预先计算扰动后的顶点（共享顶点只算一次）
	var moved := verts
	if displace.is_valid():
		moved = PackedVector3Array()
		moved.resize(verts.size())
		for i in verts.size():
			moved[i] = displace.call(verts[i])
	for k in count:
		var i: int = idx[k] if idx != null and idx.size() > 0 else k
		var wp := full * moved[i]
		var wn := (nb * norms[i]).normalized()
		st.set_normal(wn)
		if tans != null and tans.size() >= (i + 1) * 4:
			var tv := (full.basis * Vector3(tans[i * 4], tans[i * 4 + 1], tans[i * 4 + 2]))
			st.set_tangent(_ortho_tangent(wn, Plane(tv, tans[i * 4 + 3])))
		else:
			st.set_tangent(_ortho_tangent(wn, Plane(Vector3.RIGHT, 1.0)))
		st.set_color(col)
		st.set_uv(uvs[i] if uvs != null and uvs.size() > i else _auto_uv(wp, wn))
		st.add_vertex(wp)


## 只生成 ArrayMesh（不创建节点、不含碰撞），用于 MultiMesh
func to_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for mat in _tools:
		(_tools[mat] as SurfaceTool).commit(mesh)
	_tools.clear()
	_faces = PackedVector3Array()
	return mesh


func commit(parent: Node, name := "Mesh", shadows := true, collision_layer := 1) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for mat in _tools:
		var st: SurfaceTool = _tools[mat]
		st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if _faces.size() > 0:
		var body := StaticBody3D.new()
		body.name = name + "_Collision"
		body.collision_layer = collision_layer
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(_faces)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)
	_tools.clear()
	_faces = PackedVector3Array()
	return mi
