class_name Door
extends Node3D
## 可开关的门。节点原点 = 合页轴（门底），关闭时门板沿局部 +X 展开。
## 每个门框按房间净空指定开向。开关途中有人走进扇区时暂停。

signal opened

var width := 0.9
var height := 2.03
var thick := 0.045
var locked := false
var locked_msg := "门锁着。"
var open_deg := 90.0
var label_open := "开门"
var label_close := "关门"
var is_open := false
var _angle := 0.0
var _clearance_limit := .278
var _operator: Node3D
var _moving := false
var _waiting := false
var _duration := 1.1
var _elapsed := 0.
var _from := 0.
var _to := 0.
var _body: AnimatableBody3D
var _audio: AudioStreamPlayer3D
var _lever: Node3D
const CLOSE_TIME := 0.90


## style: "entry" | "six_panel" | "half_lite"（上半玻璃）；broken: 玻璃破碎（只剩边角碎片）
func build(paint: Color, style := "six_panel", broken := false, knob_metal := Color(0.72, 0.6, 0.38)) -> void:
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	add_child(_body)
	var b := MeshBuilder.new()
	b.collide = false
	var paint_m := Mats.solid(paint, 0.42, 0.0, {"clearcoat": 0.3})
	var knob_m := Mats.solid(knob_metal, 0.25, 1.0)
	var w := width
	var h := height
	var t := thick
	var c := Vector3(w * 0.5, h * 0.5, 0)
	if style == "entry":
		_build_entry(b, paint)
	elif style == "half_lite":
		# 下半实心，上半框 + 玻璃
		var lite_y0 := h * 0.5
		b.box(paint_m, Vector3(w * 0.5, lite_y0 * 0.5, 0), Vector3(w, lite_y0, t))
		b.box(paint_m, Vector3(w * 0.5, h - 0.06, 0), Vector3(w, 0.12, t))
		b.box(paint_m, Vector3(0.06, (lite_y0 + h) * 0.5, 0), Vector3(0.12, h - lite_y0, t))
		b.box(paint_m, Vector3(w - 0.06, (lite_y0 + h) * 0.5, 0), Vector3(0.12, h - lite_y0, t))
		b.box(paint_m, Vector3(w * 0.5, lite_y0 + 0.03, 0), Vector3(w, 0.06, t))
		for side in [-1.0, 1.0]:
			b.box(paint_m, Vector3(w * 0.5, lite_y0 * 0.5 - 0.1, side * (t * 0.5 + 0.006)), Vector3(w - 0.24, lite_y0 - 0.45, 0.012))
		var gb := MeshBuilder.new()
		gb.collide = false
		var gx0 := 0.12
		var gx1 := w - 0.12
		var gy0 := lite_y0 + 0.06
		var gy1 := h - 0.12
		var gm := Mats.glass(Color(0.6, 0.65, 0.66, 0.2))
		if broken:
			# 只剩四角的玻璃碎片
			var cx := (gx0 + gx1) * 0.5
			var cy := (gy0 + gy1) * 0.5
			var pts := [Vector3(gx0, gy0, 0), Vector3(gx1, gy0, 0), Vector3(gx1, gy1, 0), Vector3(gx0, gy1, 0)]
			for i in 4:
				var p0: Vector3 = pts[i]
				var p1: Vector3 = pts[(i + 1) % 4]
				var a := p0.lerp(p1, 0.28)
				var bb := p0.lerp(Vector3(cx, cy, 0), 0.42)
				var cc := p0.lerp(pts[(i + 3) % 4], 0.33)
				gb.tri(gm, p0, a, bb, Vector3.BACK)
				gb.tri(gm, p0, bb, cc, Vector3.BACK)
				var d := p1.lerp(p0, 0.18)
				gb.tri(gm, p1, d, p1.lerp(Vector3(cx, cy, 0), 0.22), Vector3.BACK)
		else:
			gb.quad(gm, Vector3(gx0, gy0, 0), Vector3(gx1, gy0, 0), Vector3(gx1, gy1, 0), Vector3(gx0, gy1, 0), Vector3.BACK)
		gb.commit(_body, "Glass", false)
	else:
		b.box(paint_m, c, Vector3(w, h, t))
		# 六格凸起门板（两面）
		var cols := [w * 0.27, w * 0.73]
		var rows := [[0.18, 0.78], [0.92, 1.38], [1.5, 1.92]]
		for side in [-1.0, 1.0]:
			for x in cols:
				for r in rows:
					var ph: float = r[1] - r[0]
					b.box(paint_m, Vector3(x, (r[0] + r[1]) * 0.5 * (h / 2.03), side * (t * 0.5 + 0.005)),
							Vector3(w * 0.34, ph * (h / 2.03), 0.01))
	if style != "entry":
		for side in [-1.0, 1.0]:
			var kp := Vector3(w - 0.075, 0.96, side * (t * 0.5))
			var kb := Basis(Vector3.RIGHT, Vector3(0, 0, side), Vector3(0, -side, 0))
			b.cylinder(knob_m, kp, 0.032, 0.012, 16, kb)
			b.cylinder(knob_m, kp + Vector3(0, 0, side * 0.012), 0.011, 0.045, 10, kb)
			b.cylinder(knob_m, kp + Vector3(0, 0, side * 0.055), 0.03, 0.03, 16, kb, Color.WHITE, true, true, 0.026)
		for y in [0.25, h * 0.5, h - 0.25]:
			b.box(knob_m, Vector3(0.0, y, 0), Vector3(0.02, 0.09, t + 0.004))
	b.commit(_body, "Panel", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w - 0.02, h, t)
	cs.shape = bs
	cs.position = c
	_body.add_child(cs)
	_audio = AudioStreamPlayer3D.new()
	_audio.position = c
	_audio.unit_size = 4.0
	add_child(_audio)


func _build_entry(b: MeshBuilder, paint: Color) -> void:
	# Mirror the hardware along with the second leaf. The hinge pin,
	# weather seal and solid panel now share a single swing axis.
	var hand := -1. if base_yaw_deg == 180. else 1.
	_body.position.z = .026 * hand
	open_deg = 95. * hand
	label_open = "推开前门"
	label_close = "关上前门"
	var enamel := Mats.exterior("PaintedWood007A", 0.92, {"paint": paint, "contrast": 0.75,
			"normal": 0.66, "rough": 0.66, "ground": 0.5, "grime": 0.48})
	b.bbox(enamel, Vector3(width * 0.5, height * 0.5 + 0.008, 0),
			Vector3(width, height - 0.016, thick), Basis.IDENTITY, Color.WHITE, 0.003)
	var seal := Mats.solid(Color("4b423a"),.81)
	b.box(seal,Vector3(width*.5,.014,0),Vector3(width-.002,.004,.024))
	b.box(seal,Vector3(width+.00245,height*.5+.008,-hand*.017),Vector3(.0049,height-.016,.008))
	for side in [-1.0, 1.0]:
		for x in [0.248,0.68]:
			_fielded_panel(b,enamel,x,Vector2(.175,.875),side)
		# 两扇白色入户门的磨砂窗、压条和竖向铅条。
		var glazing := Mats.solid(Color("858f90"),.23,.24,{"clearcoat":.42})
		var metal := Mats.solid(Color("868476"),.36,.71)
		var face:float = side*(thick*.5+.008)
		b.bbox(enamel,Vector3(width*.5,1.46,face),Vector3(.641,.91,.028),Basis.IDENTITY,Color.WHITE,.008)
		b.box(glazing,Vector3(width*.5,1.46,face+side*.015),Vector3(.556,.831,.005))
		for x in [-.198,-.115,.115,.198]:
			b.box(metal,Vector3(width*.5+x,1.46,face+side*.019),Vector3(.009,.836,.009))
		for y in [-.336,-.253,.253,.336]:
			b.box(metal,Vector3(width*.5,1.46+y,face+side*.019),Vector3(.562,.009,.009))
	var fittings := preload("res://assets/entry/fittings.glb").instantiate() as Node3D
	fittings.scale.z = hand
	_body.add_child(fittings)
	_lever = preload("res://assets/entry/handles.glb").instantiate() as Node3D
	_lever.position = Vector3(0.836, 0.963, 0.0)
	_body.add_child(_lever)


## 每圈记录木线内缩量和起伏，四角斜接，纹理沿门板平面连续投射。
func _fielded_panel(b: MeshBuilder, mat: Material, x: float, span: Vector2, side: float) -> void:
	var outer: Array[Vector3] = []
	var direction := Vector3.BACK * side
	for profile in [Vector2(0, -1), Vector2(0, 2), Vector2(1, 4), Vector2(3, 5), Vector2(6, 5),
			Vector2(9, 9), Vector2(12, 10), Vector2(15, 10), Vector2(18, 8), Vector2(20, 5),
			Vector2(21, 2), Vector2(25, 2), Vector2(26, 4), Vector2(42, 11), Vector2(44, 12)]:
		var inset: float = profile.x * 0.001
		var half_w := 0.143 - inset
		var z: float = (thick * 0.5 + profile.y * 0.001) * side
		var inner: Array[Vector3] = [
			Vector3(x - half_w, span.x + inset, z), Vector3(x + half_w, span.x + inset, z),
			Vector3(x + half_w, span.y - inset, z), Vector3(x - half_w, span.y - inset, z)]
		if not outer.is_empty():
			for i in 4:
				var j := (i + 1) % 4
				var uv := PackedVector2Array()
				for p in [outer[i], outer[j], inner[j], inner[i]]:
					uv.append(Vector2(p.x, -p.y))
				var hint := direction
				if is_equal_approx(inner[i].x, outer[i].x):
					hint = [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT][i]
				b.quad(mat, outer[i], outer[j], inner[j], inner[i], hint, Color.WHITE, uv)
		outer = inner
	var front_uv := PackedVector2Array()
	for p in outer:
		front_uv.append(Vector2(p.x, -p.y))
	b.quad(mat, outer[0], outer[1], outer[2], outer[3], direction, Color.WHITE, front_uv)


## 门框朝向（关闭时）——由创建者设置，开合角度在此基础上叠加
var base_yaw_deg := 0.0


func set_angle_instant(deg: float) -> void:
	_moving = false
	set_physics_process(false)
	_angle = clampf(deg, minf(0., open_deg), maxf(0., open_deg))
	rotation.y = deg_to_rad(base_yaw_deg + _angle)
	is_open = absf(_angle) > 5.0


func _ready() -> void:
	rotation.y = deg_to_rad(base_yaw_deg + _angle)
	set_physics_process(false)


func get_prompt() -> String:
	if _moving:
		return "请让开门扇" if _waiting else ""
	if locked:
		return "试试开门"
	return label_close if is_open else label_open


func interact(player: Node3D) -> void:
	if _moving:
		return
	if locked:
		if player.has_method("toast"):
			player.toast(locked_msg)
		_play_sound(true)
		return
	_clearance_limit = player.RADIUS + .018
	_from = _angle
	_to = 0. if is_open else open_deg
	# Reject the swing from either side. A person against the stationary
	# panel may open it away from themselves without having to back up.
	var point := _in_frame(player)
	var previous := _clearance(point, _from)
	for i in range(1, 33):
		var gap := _clearance(point, lerpf(_from, _to, i/32.))
		if gap < _clearance_limit and gap < previous - .00001:
			if player.has_method("toast"):
				player.toast("请先让开门扇。")
			return
		previous = gap
	_operator = player
	_elapsed = 0.
	_moving = true
	_waiting = false
	is_open = not is_open
	if is_open: opened.emit()
	if _lever and is_open:
		var handle := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		handle.tween_property(_lever, "rotation:z", .36, .13).set_trans(Tween.TRANS_SINE)
		handle.tween_property(_lever, "rotation:z", 0., .25).set_trans(Tween.TRANS_SINE)
	set_physics_process(true)
	_play_sound(false)


func _in_frame(player: Node3D) -> Vector3:
	return Basis(Vector3.UP,deg_to_rad(_angle)) * to_local(player.global_position)


func _clearance(point: Vector3, angle: float) -> float:
	var local := Basis(Vector3.UP,deg_to_rad(-angle)) * point
	var gap := Vector2(local.x-clampf(local.x,0.,width),maxf(absf(local.z-_body.position.z)-thick*.5,0.))
	return gap.length()


func _move_panel(value: float) -> void:
	_angle = value
	rotation.y = deg_to_rad(base_yaw_deg + _angle)


func _physics_process(delta: float) -> void:
	# Advance the clock only on a clear step. A player entering during the
	# motion pauses the leaf in place, even if they stand still for seconds.
	var delay := .13 if is_open and _lever else 0.
	var duration := _duration if is_open else CLOSE_TIME
	var clock := minf(_elapsed + delta, duration + delay)
	var u := clampf((clock-delay)/duration,0.,1.)
	var eased := sin(u*PI*.5) if is_open else .5-.5*cos(u*PI)
	var next := lerpf(_from, _to, eased)
	if is_instance_valid(_operator) and _operator.is_inside_tree():
		var point := _in_frame(_operator)
		var gap := _clearance(point,next)
		if gap < _clearance_limit and gap < _clearance(point,_angle):
			if not _waiting: _audio.stream_paused = true
			_waiting = true
			return
	if _waiting: _audio.stream_paused = false
	_waiting = false
	_elapsed = clock
	_move_panel(next)
	if clock >= duration + delay:
		_moving = false
		_operator = null
		set_physics_process(false)


func _play_sound(rattle: bool) -> void:
	if _audio == null:
		return
	_audio.stream = DoorSound.make(rattle, 0.0 if is_open or rattle else CLOSE_TIME)
	_audio.play()


## 程序化门声：开门时的低频摩擦 + 门闩咔哒；锁门时的把手晃动
class DoorSound:
	static var _cache := {}

	static func make(rattle: bool, close_time: float) -> AudioStreamWAV:
		var key := -1.0 if rattle else close_time
		if _cache.has(key):
			return _cache[key]
		var rate := 22050
		var dur := 0.45 if rattle else maxf(0.9, close_time + 0.36)
		var n := int(rate * dur)
		var data := PackedByteArray()
		data.resize(n * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7 if rattle else 3
		var lp := 0.0
		var ph := 0.0
		for i in n:
			var t := float(i) / rate
			var s := 0.0
			if rattle:
				for k in 3:
					var t0 := 0.03 + k * 0.12
					if t > t0:
						s += exp(-(t - t0) * 60.0) * sin((t - t0) * TAU * (900.0 + k * 140.0)) * 0.5
				s += rng.randf_range(-1, 1) * exp(-t * 20.0) * 0.15
			else:
				# 门闩离开或进入扣板的两下弹响，关门时叠加门框的短促低频共振。
				var u := t - (close_time - 0.038 if close_time > 0.0 else 0.045)
				for k in 2:
					var hit := u - k * 0.043
					if hit >= 0.0 and hit < 0.09:
						var metal := sin(hit * TAU * (1820.0 - k * 625.0))
						s += (0.26 * metal + rng.randf_range(-0.46, 0.46)) * exp(-hit * 82.0)
				if close_time > 0.0 and t >= close_time:
					var impact := t - close_time
					var wood := 0.48 * sin(impact * TAU * 92.0) + 0.26 * sin(impact * TAU * 155.5)
					s += wood * exp(-impact * 19.0)
				var env := smoothstep(0.02, 0.15, t) * (1.0 - smoothstep(0.5, 0.9, t))
				ph += TAU * (180.0 + 60.0 * sin(t * 9.0) + 25.0 * sin(t * 31.0)) / rate
				var creak := sin(ph) * (0.5 + 0.5 * sin(ph * 0.5 + sin(t * 70.0)))
				lp = lerpf(lp, rng.randf_range(-1, 1), 0.08)
				s += (creak * 0.12 + lp * 0.35) * env
			var v := int(clampf(s, -1.0, 1.0) * 30000.0)
			data.encode_s16(i * 2, v)
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = rate
		w.stereo = false
		w.data = data
		_cache[key] = w
		return w
