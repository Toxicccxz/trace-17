class_name HouseKit
extends RefCounted
## 北美郊区独立屋构件：带洞口的墙、窗、门套、踢脚线、双坡屋顶，以及程序化邻居房屋。

var b: MeshBuilder          # 不透明建筑
var g: MeshBuilder          # 透明玻璃 / 发光窗（不参与碰撞）
var rng := RandomNumberGenerator.new()
var far_lod := false        # 远处房屋省略线脚等细节
var siding_rot := false     # 壁板贴图是否需要旋转 90°（木纹方向）

var siding: Material
var trim: Material
var roof: Material
var soffit: Material
var foundation: Material
var brick: Material
var drywall: ShaderMaterial
var enamel: Material
var glass: Material
var win_interior: Material
var door_paint: Material
var garage_door: Material
var shutter: Material
var dark_metal: Material


func _init(builder: MeshBuilder, glass_builder: MeshBuilder) -> void:
	b = builder
	g = glass_builder
	g.collide = false
	siding = Mats.exterior("WoodSiding008", 2.6, {"pom": 10, "height": 0.012, "contrast": 1.0, "normal": 1.2})
	trim = Mats.exterior("PaintedWood007A", 1.2, {"paint": Color(0.92, 0.91, 0.88), "contrast": 0.7, "grime": 0.7, "normal": 0.8})
	roof = Mats.exterior("RoofingTiles003", 2.4, {"pom": 10, "height": 0.02, "contrast": 1.3, "grime": 0.5})
	soffit = Mats.exterior("PaintedWood007A", 1.2, {"paint": Color(0.84, 0.83, 0.8), "contrast": 0.5, "grime": 0.3, "normal": 0.6})
	foundation = Mats.pbr("concrete_pavement", 1.8, Color(0.98, 1.08, 1.24))
	brick = Mats.pbr("red_brick_03", 2.0, Color(0.9, 0.85, 0.82))
	var wood := "PaintedWood007A"
	enamel = Mats.shader_mat("res://shaders/plaster_trim.gdshader", {
		"wood": Mats.tex(Mats.ACG % [wood, wood, "Color"]),
		"grain": Mats.tex(Mats.ACG % [wood, wood, "NormalGL"]),
		"roughness": Mats.tex(Mats.ACG % [wood, wood, "Roughness"]),
	})
	glass = Mats.shader_mat("res://shaders/windowpane.gdshader", {
		"residue": Mats.tex(Mats.TEX % ["beige_wall_001", "beige_wall_001", "diff"])
	})
	win_interior = Mats.shader_mat("res://shaders/window_interior.gdshader")
	door_paint = Mats.exterior("PaintedWood007A", 0.9, {"contrast": 0.6, "grime": 0.3, "rough": 0.7})
	garage_door = Mats.exterior("PaintedWood007A", 1.6, {"paint": Color(0.9, 0.89, 0.86), "contrast": 0.5, "grime": 0.8})
	shutter = Mats.exterior("PaintedWood007A", 0.8, {"contrast": 0.8, "grime": 0.4})
	dark_metal = Mats.solid(Color(0.05, 0.05, 0.05), 0.4, 0.6)


# ------------------------------------------------------------------ 墙体

## 沿 a→b（XZ 平面中心线）的墙。pos 侧 = 方向向量左手垂线 (-dz, dx)。
## openings: [{s0, s1, y0, y1}]，s 为距 a 的距离
## sides: {"pos": [mat, color, uv_rot, interior?], "neg": [...]}
func wall(a: Vector2, bb: Vector2, y0: float, y1: float, thick: float, openings: Array, pos: Array, neg: Array,
		edge: Material = null) -> void:
	var d2 := bb - a
	var L := d2.length()
	var dir := Vector3(d2.x / L, 0, d2.y / L)
	var perp := Vector3(-dir.z, 0, dir.x)
	var basis := Basis(dir, Vector3.UP, perp)
	var origin := Vector3(a.x, 0, a.y)
	var e: Material = edge if edge else trim
	var ops := openings.duplicate()
	ops.sort_custom(func(p, q): return p.s0 < q.s0)
	var pieces := [] # [s0, s1, ya, yb]
	var cur := 0.0
	for o in ops:
		if o.s0 > cur + 0.001:
			pieces.append([cur, o.s0, y0, y1])
		if o.y0 > y0 + 0.001:
			pieces.append([o.s0, o.s1, y0, o.y0])
		if o.y1 < y1 - 0.001:
			pieces.append([o.s0, o.s1, o.y1, y1])
		cur = o.s1
	if cur < L - 0.001:
		pieces.append([cur, L, y0, y1])
	for p in pieces:
		var c: Vector3 = origin + dir * ((p[0] + p[1]) * 0.5) + Vector3.UP * ((p[2] + p[3]) * 0.5)
		var size := Vector3(p[1] - p[0], p[3] - p[2], thick)
		b.box({"*": e}, c, size, basis, Color.WHITE, ["pz", "nz"])
		b.uv_rot = pos[2]
		b.box({"pz": pos[0]}, c, size, basis, pos[1])
		b.uv_rot = neg[2]
		b.box({"nz": neg[0]}, c, size, basis, neg[1])
		b.uv_rot = false
	# 收口线脚跟随墙体，门洞处按门套宽度断开，不参与角色碰撞。
	var old_collide := b.collide
	b.collide = false
	for side in [[pos, 1.0], [neg, -1.0]]:
		var info: Array = side[0]
		if info.size() < 4 or not info[3]:
			continue
		var sgn: float = side[1]
		var normal := perp * sgn
		var face := origin + normal * (thick * 0.5)
		_moulding(face + Vector3.UP * 3.0, dir * L, Vector3.DOWN, normal, COVE)
		var spans := []
		var c2 := 0.0
		for o in ops:
			if o.y0 <= y0 + 0.06:
				if o.s0 - 0.075 > c2:
					spans.append([c2, o.s0 - 0.075])
				c2 = o.s1 + 0.075
		if c2 < L:
			spans.append([c2, L])
		for s in spans:
			_moulding(face + dir * s[0] + Vector3.UP * 0.5, dir * (s[1] - s[0]), Vector3.UP, normal, BASE)
	b.collide = old_collide


# 木线脚断面，单位毫米。基板带圆弧鞋线和上口，顶角压条为小凹弧。
const BASE := [
	Vector2(0, 18), Vector2(4, 18), Vector2(9, 17), Vector2(12, 15), Vector2(13, 13),
	Vector2(78, 13), Vector2(80, 12), Vector2(80, 10), Vector2(84, 10),
	Vector2(85, 13), Vector2(89, 14), Vector2(92, 13), Vector2(97, 8),
	Vector2(101, 7), Vector2(102, 6), Vector2(102, 0),
]
const COVE := [
	Vector2(0, 27), Vector2(4, 27), Vector2(6, 25), Vector2(6, 21),
	Vector2(8, 16), Vector2(12, 11), Vector2(17, 8), Vector2(23, 7),
	Vector2(24, 9), Vector2(27, 9), Vector2(29, 7), Vector2(29, 0),
]
const CASING := [
	Vector2(0, 0), Vector2(0, 9), Vector2(2, 11), Vector2(7, 11), Vector2(9, 9),
	Vector2(11, 9), Vector2(12, 12), Vector2(15, 13), Vector2(48, 13),
	Vector2(53, 14), Vector2(57, 17), Vector2(60, 18), Vector2(63, 18),
	Vector2(64, 16), Vector2(66, 16), Vector2(68, 20), Vector2(73, 20),
	Vector2(75, 18), Vector2(75, 0),
]


func _moulding(start: Vector3, run: Vector3, across: Vector3, normal: Vector3,
		profile: Array, mitre_start := false, mitre_end := false) -> void:
	var tangent := run.normalized()
	var left := across - tangent if mitre_start else across
	var right := across + tangent if mitre_end else across
	var old_rot := b.uv_rot
	b.uv_rot = absf(tangent.y) > 0.5
	for i in range(1, profile.size()):
		var p: Vector2 = profile[i - 1] * 0.001
		var q: Vector2 = profile[i] * 0.001
		var n := (normal * (q.x - p.x) - across * (q.y - p.y)).normalized()
		var shade := 0.82 if absf(n.dot(normal)) < 0.3 else 1.0
		b.quad(enamel, start + left * p.x + normal * p.y, start + run + right * p.x + normal * p.y,
				start + run + right * q.x + normal * q.y, start + left * q.x + normal * q.y,
				n, Color(shade, shade, shade))
	b.uv_rot = old_rot


func inner_casing(center: Vector3, dir: Vector3, inward: Vector3, w: float, h: float, wall_t: float) -> void:
	var old_collide := b.collide
	b.collide = false
	var head := center + inward * (wall_t * 0.5) + Vector3.UP * (h * 0.5)
	for side in [-1.0, 1.0]:
		var edge: Vector3 = dir * side
		_moulding(head + edge * (w * 0.5) - Vector3.UP * h, Vector3.UP * h, edge, inward, CASING, false, true)
	_moulding(head - dir * (w * 0.5), dir * w, Vector3.UP, inward, CASING, true, true)
	b.collide = old_collide


## 门/窗套（贴在墙面上的四边线脚）。center: 洞口中心（墙中心面上），dir/perp 同墙
func casing(center: Vector3, dir: Vector3, perp: Vector3, w: float, h: float, wall_t: float, side: float,
		board := 0.08, proud := 0.018, bottom := false, mat: Material = null) -> void:
	var m: Material = mat if mat else trim
	var basis := Basis(dir, Vector3.UP, perp)
	var face := center + perp * side * (wall_t * 0.5 + proud * 0.5)
	b.box(m, face + dir * (-(w * 0.5 + board * 0.5)), Vector3(board, h + board * (2.0 if bottom else 1.0), proud), basis)
	b.box(m, face + dir * (w * 0.5 + board * 0.5), Vector3(board, h + board * (2.0 if bottom else 1.0), proud), basis)
	b.box(m, face + Vector3.UP * (h * 0.5 + board * 0.5), Vector3(w + board * 2.0, board, proud), basis)
	if bottom:
		b.box(m, face + Vector3.UP * (-(h * 0.5 + board * 0.5)), Vector3(w + board * 2.0, board, proud), basis)


## 真实开洞的窗户：窗框、双悬窗中横档、玻璃、外窗台、内外窗套
func window_real(center: Vector3, dir: Vector3, perp_out: Vector3, w: float, h: float, wall_t: float, interior := true) -> void:
	var basis := Basis(dir, Vector3.UP, perp_out)
	var fr := 0.05
	# 保留框架碰撞，轨道、止口与五金只参与绘制。
	var old_collide := b.collide
	for s in [-1.0, 1.0]:
		b.bbox(enamel, center + dir * (s * (w - fr) * 0.5), Vector3(fr, h, 0.102), basis, Color.WHITE, 0.002)
		b.bbox(enamel, center + Vector3.UP * (s * (h - fr) * 0.5), Vector3(w - fr * 2.0, fr, 0.102), basis, Color.WHITE, 0.002)
	b.collide = false
	var gasket := Mats.solid(Color("504e45"), 0.68)
	var rail := Mats.solid(Color("b2aa96"), 0.38, 0.18)
	var sash_w := w - 2.0 * fr
	var sash_h := h * 0.5 - fr
	var gw := sash_w * 0.5 - 0.014
	var gh := (sash_h - 0.044) * 0.5
	for s in [-1.0, 1.0]:
		var jamb: Vector3 = center + dir * (s * (w * 0.5 - 0.011)) - perp_out * 0.075
		b.box(enamel, jamb, Vector3(0.022, h, 0.052), basis)
		b.box(enamel, jamb - dir * (s * 0.018) + perp_out * 0.016, Vector3(0.014, h - 0.02, 0.017), basis)
		b.box(rail, jamb - dir * (s * 0.033) + perp_out * 0.022, Vector3(0.012, h - 0.096, 0.006), basis)
		# 上扇在外轨，下扇在内轨。中缝两条横档错位搭接。
		var track: Vector3 = center + perp_out * (s * 0.023)
		var pane: Vector3 = track + Vector3.UP * (s * (sash_h * 0.5 + 0.008))
		b.bbox(enamel, track + Vector3.UP * (s * 0.005), Vector3(sash_w, 0.05, 0.042), basis, Color.WHITE, 0.0025)
		b.bbox(enamel, pane, Vector3(0.025, 2.0 * gh, 0.028), basis, Color.WHITE, 0.002)
		for k in [-1.0, 1.0]:
			b.box(enamel, pane + dir * (k * (gw + 0.007)), Vector3(0.014, 2.0 * gh + 0.022, 0.037), basis)
			b.box(enamel, pane + Vector3.UP * (k * (gh + 0.007)), Vector3(sash_w - 0.028, 0.014, 0.035), basis)
			b.box(gasket, pane + dir * (k * (gw - 0.002)), Vector3(0.004, 2.0 * gh, 0.014), basis)
			b.box(gasket, pane + Vector3.UP * (k * (gh - 0.002)), Vector3(2.0 * gw, 0.004, 0.014), basis)
		var half_size := Vector2(gw, gh)
		g.quad(glass, pane - dir * gw - Vector3.UP * gh, pane + dir * gw - Vector3.UP * gh,
				pane + dir * gw + Vector3.UP * gh, pane - dir * gw + Vector3.UP * gh, perp_out, Color.WHITE,
				PackedVector2Array([Vector2(-gw,-gh),Vector2(gw,-gh),half_size,Vector2(-gw,gh)]),
				PackedVector2Array([half_size,half_size,half_size,half_size]))
	# 扇锁坐在内轨横档上。
	var lock_pos := center - perp_out * 0.024 + Vector3.UP * 0.020
	b.box(rail, lock_pos + Vector3.UP * 0.003, Vector3(0.088,0.006,0.033), basis)
	b.cylinder(rail, lock_pos + Vector3.UP * 0.006, 0.015, 0.017, 12, basis)
	b.box(rail, lock_pos + Vector3.UP * 0.024 - dir * 0.025, Vector3(0.068,0.008,0.014), basis)
	for s in [-1.0, 1.0]:
		b.cylinder(dark_metal, lock_pos + Vector3.UP * 0.006 + dir * (s * 0.035), 0.003, 0.001, 8, basis)
	b.collide = old_collide
	# 外窗台
	b.box(trim, center + Vector3.UP * (-h * 0.5 - 0.02) + perp_out * (wall_t * 0.5 + 0.02), Vector3(w + 0.16, 0.04, 0.09), basis)
	casing(center, dir, perp_out, w, h, wall_t, 1.0, 0.1, 0.022)
	if interior:
		inner_casing(center, dir, -perp_out, w, h, wall_t)
		var stool := center - Vector3.UP * (h * 0.5) - perp_out * (wall_t * 0.5)
		b.bbox(enamel, stool - Vector3.UP * 0.012 - perp_out * 0.012, Vector3(w + 0.21, 0.026, 0.118), basis, Color.WHITE, 0.004)
		b.collide = false
		b.box(enamel, stool - Vector3.UP * 0.055 - perp_out * 0.008, Vector3(w + 0.148, 0.064, 0.016), basis)
		b.box(enamel, stool - Vector3.UP * 0.031 - perp_out * 0.018, Vector3(w + 0.15, 0.014, 0.012), basis)
		b.box(enamel, stool - Vector3.UP * 0.081 - perp_out * 0.016, Vector3(w + 0.148, 0.008, 0.006), basis)
		b.collide = old_collide


## 贴在实心墙上的窗（邻居房屋）：窗套 + 内部映射玻璃 + 可选百叶
func window_fake(center: Vector3, dir: Vector3, perp_out: Vector3, w: float, h: float, lit: bool, shutters: Color) -> void:
	var basis := Basis(dir, Vector3.UP, perp_out)
	var face := center + perp_out * 0.005
	var seed := rng.randf()
	var curtain := rng.randf_range(0.0, 1.0) if rng.randf() < 0.7 else 0.0
	var col := Color(seed, 1.0 if lit else 0.0, curtain)
	var hw := w * 0.5
	var hh := h * 0.5
	g.quad(win_interior, face + dir * -hw + Vector3.UP * -hh, face + dir * hw + Vector3.UP * -hh,
			face + dir * hw + Vector3.UP * hh, face + dir * -hw + Vector3.UP * hh, perp_out, col,
			PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]),
			PackedVector2Array([Vector2(w, h), Vector2(w, h), Vector2(w, h), Vector2(w, h)]))
	if far_lod:
		return
	casing(center, dir, perp_out, w, h, 0.0, 1.0, 0.1, 0.05, true)
	b.box(trim, face + Vector3.UP * (-hh - 0.07) + perp_out * 0.04, Vector3(w + 0.26, 0.04, 0.08), basis)
	if shutters.a > 0.0:
		for s in [-1.0, 1.0]:
			b.box(shutter, face + dir * (s * (hw + 0.1 + 0.22)) + perp_out * 0.02, Vector3(0.42, h + 0.1, 0.03), basis, shutters)


# ------------------------------------------------------------------ 屋顶

## 双坡屋顶，屋脊沿局部 X。x0..x1 墙外皮，z0..z1 墙外皮，y_wall 檐口墙顶
func gable_roof(x0: float, x1: float, z0: float, z1: float, y_wall: float, pitch: float, oh: float, oh_gable: float,
		roof_col: Color, siding_col: Color, gable_siding := true) -> void:
	var zc := (z0 + z1) * 0.5
	var hd := (z1 - z0) * 0.5
	var yr := y_wall + hd * pitch
	var ye := y_wall - oh * pitch
	var t := 0.14
	var xa := x0 - oh_gable
	var xb := x1 + oh_gable
	var ze1 := z1 + oh
	var ze0 := z0 - oh
	var n_front := Vector3(0, 1, pitch).normalized()
	var n_back := Vector3(0, 1, -pitch).normalized()
	# 屋面
	b.quad(roof, Vector3(xa, ye, ze1), Vector3(xb, ye, ze1), Vector3(xb, yr, zc), Vector3(xa, yr, zc), n_front, roof_col)
	b.quad(roof, Vector3(xb, ye, ze0), Vector3(xa, ye, ze0), Vector3(xa, yr, zc), Vector3(xb, yr, zc), n_back, roof_col)
	# 屋面底（挑檐底板）
	var yo := -t
	b.quad(soffit, Vector3(xa, ye + yo, ze1), Vector3(xb, ye + yo, ze1), Vector3(xb, yr + yo, zc), Vector3(xa, yr + yo, zc), -n_front)
	b.quad(soffit, Vector3(xb, ye + yo, ze0), Vector3(xa, ye + yo, ze0), Vector3(xa, yr + yo, zc), Vector3(xb, yr + yo, zc), -n_back)
	# 封檐板（前后）
	var fh := 0.2
	b.box(trim, Vector3((xa + xb) * 0.5, ye - fh * 0.5 + 0.02, ze1 + 0.015), Vector3(xb - xa, fh, 0.03))
	b.box(trim, Vector3((xa + xb) * 0.5, ye - fh * 0.5 + 0.02, ze0 - 0.015), Vector3(xb - xa, fh, 0.03))
	# 山墙封檐（沿坡）
	for x in [xa - 0.015, xb + 0.015]:
		b.beam(trim, Vector3(x, ye - 0.08, ze1 + 0.03), Vector3(x, yr - 0.08, zc), 0.03, 0.2)
		b.beam(trim, Vector3(x, ye - 0.08, ze0 - 0.03), Vector3(x, yr - 0.08, zc), 0.03, 0.2)
	# 屋脊盖
	b.box(roof, Vector3((xa + xb) * 0.5, yr + 0.03, zc), Vector3(xb - xa, 0.08, 0.32), Basis.IDENTITY, roof_col * Color(0.85, 0.85, 0.85))
	# 山墙三角
	if gable_siding:
		b.uv_rot = siding_rot
		b.tri(siding, Vector3(x0, y_wall, z0), Vector3(x0, y_wall, z1), Vector3(x0, yr - t, zc), Vector3.LEFT, siding_col)
		b.tri(siding, Vector3(x1, y_wall, z0), Vector3(x1, y_wall, z1), Vector3(x1, yr - t, zc), Vector3.RIGHT, siding_col)
		b.uv_rot = false
		# 山墙通风百叶
		for x in [x0 - 0.02, x1 + 0.02]:
			b.box(trim, Vector3(x, yr - 0.9, zc), Vector3(0.05, 0.55, 0.45))


# ------------------------------------------------------------------ 邻居房屋（实心，外观完整）

func neighbor_house(xf: Transform3D, p: Dictionary) -> void:
	var old_b := b.xf
	var old_g := g.xf
	var old_collide := b.collide
	b.xf = xf
	g.xf = xf
	far_lod = p.get("far", false)
	# 远处房屋不需要碰撞（玩家到不了），减少物理三角形
	b.collide = not far_lod and xf.origin.length() < 60.0
	var old_bevel := b.bevel
	b.bevel = 0.006 if (not far_lod and xf.origin.length() < 80.0) else 0.0
	var w: float = p.w
	var d: float = p.d
	var stories: int = p.stories
	var base := 0.45
	var story_h := 2.75
	var wall_h := story_h * stories + 0.15
	var top := base + wall_h
	var sc: Color = p.siding
	var rc: Color = p.roof
	var shut: Color = p.get("shutters", Color(0, 0, 0, 0))
	var lit_p: float = p.get("lit", 0.35)
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var z0 := -d * 0.5
	var z1 := d * 0.5
	# 基础
	b.box(foundation, Vector3(0, base * 0.5, 0), Vector3(w + 0.03, base, d + 0.03), Basis.IDENTITY, Color.WHITE, ["py", "ny"])
	# 外墙（壁板横向）
	b.uv_rot = siding_rot
	b.box(siding, Vector3(0, base + wall_h * 0.5, 0), Vector3(w, wall_h, d), Basis.IDENTITY, sc, ["py", "ny"])
	b.uv_rot = false
	# 转角板
	for cx in [x0, x1]:
		for cz in [z0, z1]:
			b.box(trim, Vector3(cx, base + wall_h * 0.5, cz), Vector3(0.14, wall_h, 0.14))
	# 二层腰线
	if stories > 1:
		b.box(trim, Vector3(0, base + story_h + 0.05, 0), Vector3(w + 0.05, 0.16, d + 0.05), Basis.IDENTITY, Color.WHITE, ["py", "ny"])
	gable_roof(x0, x1, z0, z1, top, p.get("pitch", 0.5), 0.45, 0.3, rc, sc)
	# 正门
	var door_x: float = p.get("door_x", -w * 0.15)
	var dw := 0.95
	var dh := 2.1
	var dc := Vector3(door_x, base + 0.05 + dh * 0.5, z1 + 0.01)
	b.box(door_paint, dc - Vector3(0, 0, 0.02), Vector3(dw, dh, 0.06), Basis.IDENTITY, p.get("door", Color(0.35, 0.12, 0.1)))
	for k in 3:
		for side in [-1.0, 1.0]:
			b.box(door_paint, dc + Vector3(side * 0.2, 0.55 - k * 0.55, 0.015), Vector3(0.3, 0.42, 0.02), Basis.IDENTITY, p.get("door", Color(0.35, 0.12, 0.1)) * Color(0.9, 0.9, 0.9))
	casing(dc, Vector3.RIGHT, Vector3.BACK, dw, dh, 0.0, 1.0, 0.11, 0.05)
	b.box(foundation, Vector3(door_x, base * 0.5, z1 + 0.6), Vector3(1.6, base, 1.2))
	b.box(foundation, Vector3(door_x, base * 0.25, z1 + 1.35), Vector3(1.6, base * 0.5, 0.35))
	# 门廊灯
	g.box(Mats.solid(Color(1, 0.8, 0.55), 0.5, 0.0, {"emit": Color(1.0, 0.72, 0.42), "energy": 6.0}),
			Vector3(door_x + 0.75, base + 1.95, z1 + 0.08), Vector3(0.14, 0.24, 0.1))
	# 窗户
	var wy := base + 1.55
	var wins_front := []
	var avail := []
	var nf := int(maxf(2.0, floor(w / 3.4)))
	for i in nf:
		var x := lerpf(x0 + 1.6, x1 - 1.6, (i + 0.5) / nf)
		if absf(x - door_x) > 1.3:
			avail.append(x)
	for x in avail:
		wins_front.append(Vector3(x, wy, z1))
	if stories > 1:
		for i in nf:
			wins_front.append(Vector3(lerpf(x0 + 1.4, x1 - 1.4, (i + 0.5) / nf), wy + story_h, z1))
	for c in wins_front:
		window_fake(c, Vector3.RIGHT, Vector3.BACK, 1.05, 1.45, rng.randf() < lit_p, shut)
	for s in stories:
		var y := wy + s * story_h
		for z in [z0 + d * 0.3, z0 + d * 0.72]:
			if rng.randf() < 0.75:
				window_fake(Vector3(x1, y, z), Vector3.FORWARD, Vector3.RIGHT, 0.9, 1.3, rng.randf() < lit_p * 0.6, Color(0, 0, 0, 0))
			if rng.randf() < 0.75:
				window_fake(Vector3(x0, y, z), Vector3.BACK, Vector3.LEFT, 0.9, 1.3, rng.randf() < lit_p * 0.6, Color(0, 0, 0, 0))
		for x in [x0 + w * 0.25, x1 - w * 0.25]:
			window_fake(Vector3(x, y, z0), Vector3.LEFT, Vector3.FORWARD, 1.0, 1.35, rng.randf() < lit_p * 0.8, Color(0, 0, 0, 0))
	# 车库（侧面附属）
	var gs: int = p.get("garage", 0)
	if gs != 0:
		var gw := 6.4
		var gd := 7.0
		var gx: float = (x1 + gw * 0.5) if gs > 0 else (x0 - gw * 0.5)
		var gz := z1 - gd * 0.5 + 0.6
		var gh := 2.9
		b.box(foundation, Vector3(gx, 0.1, gz), Vector3(gw, 0.2, gd), Basis.IDENTITY, Color.WHITE, ["ny"])
		b.uv_rot = siding_rot
		b.box(siding, Vector3(gx, 0.2 + gh * 0.5, gz), Vector3(gw, gh, gd), Basis.IDENTITY, sc, ["py", "ny"])
		b.uv_rot = false
		var gxf := Transform3D(Basis.IDENTITY, Vector3(gx, 0, gz))
		var save := b.xf
		b.xf = b.xf * gxf
		gable_roof(-gw * 0.5, gw * 0.5, -gd * 0.5, gd * 0.5, 0.2 + gh, 0.32, 0.35, 0.25, rc, sc)
		b.xf = save
		var gdc := Vector3(gx, 0.2 + 1.1, gz + gd * 0.5 + 0.01)
		b.box(garage_door, gdc, Vector3(4.9, 2.2, 0.06))
		for k in 4:
			b.box(garage_door, gdc + Vector3(0, -0.82 + k * 0.55, 0.035), Vector3(4.85, 0.03, 0.02), Basis.IDENTITY, Color(0.8, 0.8, 0.8))
		casing(gdc, Vector3.RIGHT, Vector3.BACK, 4.9, 2.2, 0.0, 1.0, 0.12, 0.05)
		if rng.randf() < 0.5:
			g.box(Mats.solid(Color(1, 0.8, 0.55), 0.5, 0.0, {"emit": Color(1.0, 0.75, 0.45), "energy": 5.0}),
					Vector3(gx + 2.8, 2.35, gz + gd * 0.5 + 0.08), Vector3(0.12, 0.2, 0.1))
	# 烟囱
	if p.get("chimney", false):
		var cx := x0 + 1.2
		var pitch_v: float = p.get("pitch", 0.5)
		b.box(brick, Vector3(cx, top + d * 0.25 * pitch_v + 0.6, z0 + d * 0.3), Vector3(0.8, d * 0.5 * pitch_v + 1.4, 0.7))
	b.xf = old_b
	g.xf = old_g
	b.collide = old_collide
	b.bevel = old_bevel
	far_lod = false
