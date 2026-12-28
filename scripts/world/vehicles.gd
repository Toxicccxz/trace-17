class_name Vehicles
extends RefCounted
## 程序化车辆：轮廓挤出车身 + 内倾车窗 + 轮胎/轮毂 + 灯。局部坐标：车头朝 +X，原点在车底中心。

static var paint: Material
static var glass_dark: Material
static var rubber: Material
static var rim: Material
static var plastic: Material
static var chrome: Material
static var head_lamp: Material
static var tail_lamp: Material


static func _init_mats() -> void:
	if paint:
		return
	paint = Mats.solid(Color(1, 1, 1), 0.28, 0.35, {"vcol": true, "clearcoat": 1.0, "clearcoat_rough": 0.05})
	glass_dark = Mats.solid(Color(0.02, 0.025, 0.03), 0.04, 0.0, {"clearcoat": 1.0})
	rubber = Mats.solid(Color(0.025, 0.025, 0.025), 0.85)
	rim = Mats.solid(Color(0.55, 0.56, 0.58), 0.3, 0.9)
	plastic = Mats.solid(Color(0.03, 0.03, 0.035), 0.6)
	chrome = Mats.solid(Color(0.8, 0.8, 0.82), 0.12, 1.0)
	head_lamp = Mats.solid(Color(0.9, 0.9, 0.85), 0.1, 0.0, {"emit": Color(1.0, 0.95, 0.85), "energy": 0.6})
	tail_lamp = Mats.solid(Color(0.5, 0.02, 0.02), 0.15, 0.0, {"emit": Color(1.0, 0.05, 0.03), "energy": 0.4})


## kind: "suv" | "sedan"
static func car(b: MeshBuilder, xf: Transform3D, color: Color, kind := "sedan", lights_on := false, police := false) -> void:
	if not Game.opts.has("oldcars"):
		car_smooth(b, xf, color, kind, lights_on, police)
		return
	_init_mats()
	var save := b.xf
	b.xf = xf
	var L := 4.9 if kind == "sedan" else 5.05
	var W := 1.86 if kind == "sedan" else 2.0
	var hw := W * 0.5
	var belt := 0.98 if kind == "sedan" else 1.1
	var roof_y := 1.45 if kind == "sedan" else 1.78
	var x0 := -L * 0.5
	var x1 := L * 0.5
	# 下车身侧轮廓（逆时针）
	var prof: Array
	if kind == "sedan":
		prof = [Vector2(x0 + 0.05, 0.33), Vector2(x1 - 0.12, 0.33), Vector2(x1, 0.48), Vector2(x1 - 0.02, 0.78),
				Vector2(x1 - 0.2, 0.86), Vector2(x1 - 1.35, belt), Vector2(x0 + 0.55, belt), Vector2(x0 + 0.08, 0.93), Vector2(x0, 0.72)]
	else:
		prof = [Vector2(x0 + 0.05, 0.36), Vector2(x1 - 0.12, 0.36), Vector2(x1, 0.52), Vector2(x1, 0.92),
				Vector2(x1 - 0.18, 1.0), Vector2(x1 - 1.2, belt), Vector2(x0 + 0.1, belt), Vector2(x0, 1.0), Vector2(x0, 0.5)]
	var col := color
	# 侧面
	for s in [-1.0, 1.0]:
		var pts := []
		for p in prof:
			pts.append(Vector3(p.x, p.y, s * hw))
		_concave_side(b, pts, Vector3(0, 0, s), col)
	# 周边
	for i in prof.size():
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[(i + 1) % prof.size()]
		var e := p1 - p0
		var nrm := Vector3(e.y, -e.x, 0).normalized()
		var m := paint
		if i == 0:
			m = plastic
		b.quad(m, Vector3(p0.x, p0.y, -hw), Vector3(p1.x, p1.y, -hw), Vector3(p1.x, p1.y, hw), Vector3(p0.x, p0.y, hw), nrm, col)
	# 车窗舱（内倾）
	var g_lo: float
	var g_hi: float
	var cab: Array
	if kind == "sedan":
		cab = [Vector2(x1 - 1.35, belt), Vector2(x0 + 0.55, belt), Vector2(x0 + 1.25, roof_y - 0.02), Vector2(x1 - 2.15, roof_y)]
	else:
		cab = [Vector2(x1 - 1.2, belt), Vector2(x0 + 0.1, belt), Vector2(x0 + 0.2, roof_y - 0.03), Vector2(x1 - 1.95, roof_y)]
	g_lo = hw * 0.97
	g_hi = hw * (0.8 if kind == "sedan" else 0.86)
	var hgt := roof_y - belt
	var wz := func(y: float) -> float: return lerpf(g_lo, g_hi, clampf((y - belt) / hgt, 0.0, 1.0))
	for s in [-1.0, 1.0]:
		var pts := []
		for p in cab:
			pts.append(Vector3(p.x, p.y, s * wz.call(p.y)))
		b.poly(glass_dark, pts, Vector3(0, 0.2, s))
		# B 柱
		var bx: float = (cab[0].x + cab[1].x) * 0.5 + 0.1
		var bt := Vector3(bx, roof_y - 0.02, s * (wz.call(roof_y) + 0.004))
		var bb_ := Vector3(bx, belt, s * (wz.call(belt) + 0.004))
		b.quad(paint, bb_ + Vector3(-0.06, 0, 0), bb_ + Vector3(0.06, 0, 0), bt + Vector3(0.05, 0, 0), bt + Vector3(-0.05, 0, 0), Vector3(0, 0, s), col)
	for i in cab.size():
		var p0: Vector2 = cab[i]
		var p1: Vector2 = cab[(i + 1) % cab.size()]
		if i == 0:
			continue
		var e := p1 - p0
		var nrm := Vector3(e.y, -e.x, 0).normalized()
		var z0 := float(wz.call(p0.y))
		var z1 := float(wz.call(p1.y))
		var m: Material = paint if i == 2 else glass_dark
		b.quad(m, Vector3(p0.x, p0.y, -z0), Vector3(p1.x, p1.y, -z1), Vector3(p1.x, p1.y, z1), Vector3(p0.x, p0.y, z0), nrm, col)
	# 轮胎 + 轮毂 + 轮拱
	var wr := 0.36 if kind == "sedan" else 0.4
	var ax := [x0 + 0.95, x1 - 1.05]
	for x in ax:
		for s in [-1.0, 1.0]:
			var basis := Basis(Vector3.RIGHT, Vector3(0, 0, s), Vector3(0, -s, 0))
			var c := Vector3(x, wr, s * (hw - 0.27))
			b.cylinder(rubber, c, wr, 0.25, 20, basis)
			b.cylinder(rim, c + Vector3(0, 0, s * 0.2), wr * 0.62, 0.06, 16, basis)
			# 轮拱（黑色半圆）
			var arch := []
			for k in 11:
				var a := PI * k / 10.0
				arch.append(Vector3(x + cos(a) * (wr + 0.07), wr + sin(a) * (wr + 0.07), s * (hw + 0.003)))
			arch.append(Vector3(x - wr - 0.07, wr, s * (hw + 0.003)))
			b.poly(plastic, arch, Vector3(0, 0, s))
	# 灯
	for s in [-1.0, 1.0]:
		b.box(head_lamp if lights_on else chrome, Vector3(x1 - 0.03, 0.78 if kind == "sedan" else 0.86, s * (hw - 0.32)), Vector3(0.06, 0.1, 0.38))
		b.box(tail_lamp, Vector3(x0 + 0.02, 0.84 if kind == "sedan" else 0.95, s * (hw - 0.22)), Vector3(0.05, 0.14, 0.3))
		# 后视镜
		b.box(paint, Vector3(x1 - 1.45, belt + 0.12, s * (hw + 0.1)), Vector3(0.12, 0.13, 0.18), Basis.IDENTITY, col)
	# 车门缝、门把手、下部黑色饰板、腰线
	var seam := Mats.solid(Color(0.01, 0.01, 0.01), 0.7)
	var door_x := [x0 + 1.42, (x0 + x1) * 0.5 + 0.12, x1 - 1.38]
	var y_lo := 0.5 if kind == "sedan" else 0.56
	for s in [-1.0, 1.0]:
		var zz: float = s * (hw + 0.0035)
		for dxs in door_x:
			b.quad(seam, Vector3(dxs - 0.006, y_lo, zz), Vector3(dxs + 0.006, y_lo, zz), Vector3(dxs + 0.006, belt - 0.01, zz), Vector3(dxs - 0.006, belt - 0.01, zz), Vector3(0, 0, s))
		for k in 2:
			var hx: float = door_x[k + 1] - 0.22
			b.box(chrome if kind == "sedan" else plastic, Vector3(hx, belt - 0.13, s * (hw + 0.012)), Vector3(0.16, 0.03, 0.02))
		b.quad(plastic, Vector3(x0 + 0.25, 0.34, zz + s * 0.002), Vector3(x1 - 0.2, 0.34, zz + s * 0.002), Vector3(x1 - 0.2, y_lo - 0.02, zz + s * 0.002), Vector3(x0 + 0.25, y_lo - 0.02, zz + s * 0.002), Vector3(0, 0, s))
		b.quad(Mats.solid(Color(0.6, 0.6, 0.6), 0.3, 0.5), Vector3(x0 + 0.3, belt - 0.035, zz + s * 0.001), Vector3(x1 - 0.5, belt - 0.035, zz + s * 0.001), Vector3(x1 - 0.5, belt - 0.025, zz + s * 0.001), Vector3(x0 + 0.3, belt - 0.025, zz + s * 0.001), Vector3(0, 0, s))
	# 前格栅 / 保险杠
	b.box(plastic, Vector3(x1 + 0.01, 0.6, 0), Vector3(0.04, 0.22, W * 0.55))
	b.box(plastic, Vector3(x1 + 0.03, 0.42, 0), Vector3(0.08, 0.14, W * 0.92))
	b.box(plastic, Vector3(x0 - 0.02, 0.45, 0), Vector3(0.06, 0.14, W * 0.92))
	if police:
		# 推杆
		b.box(plastic, Vector3(x1 + 0.18, 0.62, 0), Vector3(0.06, 0.5, W * 0.6))
		for s in [-1.0, 1.0]:
			b.box(plastic, Vector3(x1 + 0.1, 0.55, s * 0.45), Vector3(0.2, 0.06, 0.06))
		# 车门白色涂装
		for s in [-1.0, 1.0]:
			var dx0 := x0 + 1.45
			var dx1 := x1 - 1.45
			b.quad(Mats.solid(Color(0.92, 0.92, 0.92), 0.28, 0.2, {"clearcoat": 1.0}),
					Vector3(dx0, 0.5, s * (hw + 0.004)), Vector3(dx1, 0.5, s * (hw + 0.004)),
					Vector3(dx1, belt - 0.02, s * (hw + 0.004)), Vector3(dx0, belt - 0.02, s * (hw + 0.004)), Vector3(0, 0, s))
	b.xf = save


## 简单的凹多边形侧面：用扇形三角化（侧面轮廓近似凸，可接受）
static func _concave_side(b: MeshBuilder, pts: Array, hint: Vector3, col: Color) -> void:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	for i in pts.size():
		b.tri(paint, c, pts[i], pts[(i + 1) % pts.size()], hint, col)


## 警车灯条（独立节点，带闪烁逻辑），挂在车顶
class LightBar extends Node3D:
	var red_mat: StandardMaterial3D
	var blue_mat: StandardMaterial3D
	var white_mat: StandardMaterial3D
	var red_light: OmniLight3D
	var blue_light: OmniLight3D
	var t := 0.0

	func build(width := 1.25) -> void:
		var b := MeshBuilder.new()
		b.collide = false
		red_mat = StandardMaterial3D.new()
		red_mat.albedo_color = Color(0.4, 0.02, 0.02)
		red_mat.emission_enabled = true
		red_mat.emission = Color(1.0, 0.03, 0.02)
		red_mat.roughness = 0.2
		blue_mat = StandardMaterial3D.new()
		blue_mat.albedo_color = Color(0.02, 0.05, 0.4)
		blue_mat.emission_enabled = true
		blue_mat.emission = Color(0.05, 0.2, 1.0)
		blue_mat.roughness = 0.2
		white_mat = StandardMaterial3D.new()
		white_mat.albedo_color = Color(0.8, 0.8, 0.8)
		white_mat.emission_enabled = true
		white_mat.emission = Color(1, 1, 1)
		white_mat.roughness = 0.2
		var base := Mats.solid(Color(0.04, 0.04, 0.04), 0.5)
		b.box(base, Vector3(0, 0.03, 0), Vector3(0.32, 0.06, width))
		var n := 6
		var seg := width / n
		for i in n:
			var z := -width * 0.5 + seg * (i + 0.5)
			var m: Material = red_mat if z < 0.0 else blue_mat
			if i == n / 2 - 1 or i == n / 2:
				m = white_mat
			b.box(m, Vector3(0, 0.1, z), Vector3(0.28, 0.08, seg * 0.9))
		b.commit(self, "Bar", true)
		red_light = OmniLight3D.new()
		red_light.light_color = Color(1.0, 0.08, 0.05)
		red_light.omni_range = 26.0
		red_light.omni_attenuation = 1.2
		red_light.shadow_enabled = true
		red_light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		red_light.light_volumetric_fog_energy = 1.5
		red_light.position = Vector3(0, 0.25, -width * 0.3)
		add_child(red_light)
		blue_light = OmniLight3D.new()
		blue_light.light_color = Color(0.1, 0.3, 1.0)
		blue_light.omni_range = 26.0
		blue_light.omni_attenuation = 1.2
		blue_light.shadow_enabled = false
		blue_light.light_volumetric_fog_energy = 1.5
		blue_light.position = Vector3(0, 0.25, width * 0.3)
		add_child(blue_light)

	func _flash(phase: float, start: float) -> float:
		# 三连闪
		var v := 0.0
		for k in 3:
			var s := start + k * 0.11
			if phase >= s and phase < s + 0.065:
				v = 1.0
		return v

	func _process(delta: float) -> void:
		t += delta
		var ph := fmod(t, 1.0)
		var r := _flash(ph, 0.0)
		var bl := _flash(ph, 0.5)
		var wh := 1.0 if fmod(t * 4.0, 1.0) < 0.1 and ph > 0.9 else 0.0
		red_mat.emission_energy_multiplier = 0.15 + r * 14.0
		blue_mat.emission_energy_multiplier = 0.15 + bl * 18.0
		white_mat.emission_energy_multiplier = 0.1 + wh * 10.0
		red_light.light_energy = r * 7.0
		blue_light.light_energy = bl * 9.0


# ------------------------------------------------------------------ 平滑放样车身

static func _prof(pts: Array, t: float) -> float:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if t <= b.x:
			var k := clampf((t - a.x) / maxf(b.x - a.x, 1e-5), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(a.y, b.y, k)
	return (pts[pts.size() - 1] as Vector2).y


## 平滑车身：沿车长取一系列圆角截面（超椭圆 + 车窗内倾）放样，法线平滑；轮拱处车底抬高露出车轮。
static func car_smooth(b: MeshBuilder, xf: Transform3D, color: Color, kind := "sedan", lights_on := false, police := false) -> void:
	_init_mats()
	var save := b.xf
	b.xf = xf
	var suv := kind == "suv"
	var L := 5.05 if suv else 4.9
	var hw0 := 0.99 if suv else 0.92
	var belt := 1.1 if suv else 0.98
	var x0 := -L * 0.5
	var top_p: Array
	var cab := Vector2()
	if suv:
		top_p = [Vector2(0.0, 1.62), Vector2(0.025, 1.74), Vector2(0.08, 1.78), Vector2(0.6, 1.79), Vector2(0.765, 1.13), Vector2(0.96, 1.03), Vector2(1.0, 0.93)]
		cab = Vector2(0.03, 0.765)
	else:
		top_p = [Vector2(0.0, 0.95), Vector2(0.04, 1.0), Vector2(0.17, 1.01), Vector2(0.33, 1.44), Vector2(0.58, 1.45), Vector2(0.75, 0.99), Vector2(0.96, 0.9), Vector2(1.0, 0.8)]
		cab = Vector2(0.17, 0.75)
	var w_p := [Vector2(0.0, hw0 - 0.06), Vector2(0.06, hw0 - 0.01), Vector2(0.5, hw0), Vector2(0.92, hw0 - 0.02), Vector2(1.0, hw0 - 0.08)]
	var wr := 0.4 if suv else 0.36
	var wheel_t := [0.95 / L, (L - 1.05) / L]
	var bottom := 0.36 if suv else 0.32
	# 截面采样
	var NS := 46 if police else 24
	var NR := 30 if police else 18
	var grid := []
	var ts := []
	for i in NS:
		var u := float(i) / (NS - 1)
		ts.append(0.5 - 0.5 * cos(u * PI))  # 两端加密
	for i in NS:
		var t: float = ts[i]
		var x := x0 + t * L
		var yt := _prof(top_p, t)
		var hw := _prof(w_p, t)
		var yb := bottom
		for wt in wheel_t:
			var dx: float = (t - wt) * L
			if absf(dx) < wr + 0.06:
				yb = maxf(yb, wr + sqrt(maxf((wr + 0.06) * (wr + 0.06) - dx * dx, 0.0)) * 0.95 - 0.02)
		yb = minf(yb, yt - 0.25)
		var cy := (yt + yb) * 0.5
		var hh := (yt - yb) * 0.5
		var in_cab: bool = t > cab.x and t < cab.y
		var ring := []
		for j in NR:
			var phi := TAU * j / NR - PI * 0.5
			var c := cos(phi)
			var s := sin(phi)
			var n_exp := 4.5 if s > 0.0 else 9.0
			var zz := signf(c) * pow(absf(c), 2.0 / n_exp) * hw
			var yy := cy + signf(s) * pow(absf(s), 2.0 / n_exp) * hh
			if yy > belt and in_cab:
				var k := clampf((yy - belt) / maxf(yt - belt, 0.05), 0.0, 1.0)
				zz *= lerpf(0.985, 0.8, k)
			ring.append(Vector3(x, yy, zz))
		grid.append(ring)
	# 法线（中心差分）
	var norms := []
	for i in NS:
		var row := []
		for j in NR:
			var pi0: Vector3 = grid[maxi(i - 1, 0)][j]
			var pi1: Vector3 = grid[mini(i + 1, NS - 1)][j]
			var pj0: Vector3 = grid[i][(j - 1 + NR) % NR]
			var pj1: Vector3 = grid[i][(j + 1) % NR]
			var n := (pj1 - pj0).cross(pi1 - pi0).normalized()
			var p: Vector3 = grid[i][j]
			var outward := Vector3(0, p.y - 0.9, p.z)
			if n.dot(outward) < 0.0:
				n = -n
			row.append(n)
		norms.append(row)
	var white := Mats.solid(Color(0.92, 0.92, 0.92), 0.28, 0.2, {"clearcoat": 1.0})
	for i in NS - 1:
		for j in NR:
			var j2 := (j + 1) % NR
			var a: Vector3 = grid[i][j]
			var bb: Vector3 = grid[i + 1][j]
			var c2: Vector3 = grid[i + 1][j2]
			var d: Vector3 = grid[i][j2]
			var ctr := (a + bb + c2 + d) * 0.25
			var t := (ctr.x - x0) / L
			var yt := _prof(top_p, t)
			var m: Material = paint
			var col := color
			var pillar := false
			if suv:
				pillar = absf(t - 0.43) < 0.018 or t < 0.075 or (t > 0.705 and t < 0.735)
			else:
				pillar = absf(t - 0.47) < 0.018 or (t > 0.17 and t < 0.21) or (t > 0.7 and t < 0.73)
			if ctr.y > belt + 0.03 and t > cab.x and t < cab.y and ctr.y < yt - 0.05 and not pillar:
				m = glass_dark
			elif ctr.y < (0.56 if suv else 0.5) and (t < 0.05 or t > 0.95):
				m = plastic
			elif ctr.y < (0.52 if suv else 0.46) and absf(ctr.z) > 0.5:
				m = plastic
			elif police and t > 0.27 and t < 0.7 and ctr.y > 0.55 and ctr.y < belt - 0.02 and absf(ctr.z) > 0.6:
				m = white
				col = Color.WHITE
			b.quad(m, a, bb, c2, d, (ctr - Vector3(ctr.x, 0.9, 0)).normalized(), col, PackedVector2Array(), PackedVector2Array(),
					[norms[i][j], norms[i + 1][j], norms[i + 1][j2], norms[i][j2]])
	# 两端封口
	for end in [0, NS - 1]:
		var ring: Array = grid[end]
		var cc := Vector3.ZERO
		for p in ring:
			cc += p
		cc /= ring.size()
		var out := Vector3(-1 if end == 0 else 1, 0, 0)
		for j in NR:
			b.tri(paint, cc, ring[j], ring[(j + 1) % NR], out, color)
	var x1 := x0 + L
	var front_y := _prof(top_p, 0.995)
	var rear_top := _prof(top_p, 0.0)
	# 后窗（SUV 尾门玻璃）
	if suv:
		b.box(glass_dark, Vector3(x0 - 0.005, (rear_top + belt) * 0.5 + 0.05, 0), Vector3(0.02, rear_top - belt - 0.2, hw0 * 1.4))
	# 轮胎、轮毂、轮拱内衬
	for wt in wheel_t:
		var wx: float = x0 + wt * L
		for s in [-1.0, 1.0]:
			var basis := Basis(Vector3.RIGHT, Vector3(0, 0, s), Vector3(0, -s, 0))
			var c := Vector3(wx, wr, s * (hw0 - 0.29))
			b.cylinder(rubber, c, wr, 0.27, 24, basis)
			b.cylinder(rim, c + Vector3(0, 0, s * 0.215), wr * 0.6, 0.06, 20, basis)
			b.cylinder(Mats.solid(Color(0.2, 0.2, 0.21), 0.4, 0.8), c + Vector3(0, 0, s * 0.27), wr * 0.18, 0.02, 12, basis)
		b.box(plastic, Vector3(wx, wr + 0.25, 0), Vector3(wr * 2.1, 0.06, hw0 * 1.6))
	# 灯、格栅、后视镜、门把手
	for s in [-1.0, 1.0]:
		b.box(head_lamp if lights_on else chrome, Vector3(x1 + 0.005, front_y - 0.12, s * (hw0 - 0.3)), Vector3(0.06, 0.11, 0.42))
		b.box(tail_lamp, Vector3(x0 - 0.01, (rear_top + belt) * 0.5 - 0.25 if suv else 0.84, s * (hw0 - 0.16)), Vector3(0.05, 0.22 if suv else 0.12, 0.2))
		b.box(paint, Vector3(x0 + L * cab.y - 0.15, belt + 0.1, s * (hw0 + 0.08)), Vector3(0.18, 0.14, 0.16), Basis.IDENTITY, color)
		for k in 2:
			var hx := x0 + L * (0.6 - k * 0.2)
			b.box(plastic if police else chrome, Vector3(hx, belt - 0.14, s * (hw0 - 0.005)), Vector3(0.16, 0.03, 0.03))
	b.box(plastic, Vector3(x1 + 0.01, front_y - 0.3, 0), Vector3(0.05, 0.3, hw0 * 1.1))
	if police:
		b.box(plastic, Vector3(x1 + 0.17, 0.66, 0), Vector3(0.07, 0.55, hw0 * 1.15))
		for s in [-1.0, 1.0]:
			b.box(plastic, Vector3(x1 + 0.09, 0.6, s * 0.42), Vector3(0.2, 0.06, 0.06))
		# 车门侧的蓝色细条
		for s in [-1.0, 1.0]:
			b.box(Mats.solid(Color(0.05, 0.12, 0.45), 0.3, 0.2), Vector3(x0 + L * 0.49, 0.6, s * (hw0 + 0.004)), Vector3(L * 0.42, 0.04, 0.008))
	b.xf = save
