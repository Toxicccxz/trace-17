class_name HeroHouse
extends RefCounted
## Helen Avenue。位置及临街立面参照公开资料，室内为可步行的推定方案。
## 街道朝 +Z，前部为车库、楼梯、玄关。后部为原有的勘查动线。
## 三层地坪的高度依次为 -2.20、0.50、3.20 m。
const FL := 0.5
const CEIL := 3.0
const TOP := 3.2
const Y0 := 0.45
const EXT_T := 0.2
const INT_T := 0.12

const LIVING := Color("bbad9a")
const KITCHEN := Color("afb8ae")
const HALL := LIVING
const BED := Color("8c9ca3")
const BATH := Color("c6ccc8")
const STUDY := Color("9ea590")
# 内墙净尺寸，走廊两侧整面墙的分段接缝不应出现假阴影。
const ROOMS := [
	Rect2(-6.8, 3.12, 7.8, 4.68), Rect2(-6.8, -1.8, 7.8, 4.8),
	Rect2(1.12, -1.8, 1.28, 9.6), Rect2(2.52, -1.8, 4.28, 3.28),
	Rect2(2.52, 1.6, 4.28, 1.88), Rect2(2.52, 3.6, 4.28, 4.2),
]

const SURFACE_VECTORS := 108  # 与 plaster.gdshader 中的 surfaces 对应，每个墙面三项。

var kit: HouseKit
var _surfaces := PackedVector4Array()
const Exterior := preload("res://scripts/world/field_house.gd")
const Mudroom := preload("res://scripts/world/helen_mudroom.gd")
var exterior := Exterior.new()
var doors := {}
var period := false


static func op(s0: float, s1: float, y0: float, y1: float, kind := "win") -> Dictionary:
	return {"s0": s0, "s1": s1, "y0": y0, "y1": y1, "kind": kind}


func build(root: Node3D, kit_: HouseKit, include_doors := true) -> void:
	kit = kit_
	_surfaces.clear()
	kit.drywall = _plaster("beige_wall_001")
	kit.roof = Exterior.roof()
	kit.foundation = exterior.stone
	kit.brick = Exterior.surface("brick_wall_006",2.44,Color(.95,.84,.72))
	if period: kit.brick = preload("res://scripts/world/helen_bay.gd").masonry()
	_walls()
	_registers()
	_floors_ceiling()
	if period:
		preload("res://scripts/world/helen_bay.gd").new().build(root,kit)
		preload("res://scripts/world/helen_patio.gd").new().build(root,kit)
		preload("res://scripts/world/helen_lane.gd").new().build(root,kit)
	else:
		_back_steps()
	preload("res://scripts/world/helen_exterior.gd").new().build(root,kit)
	preload("res://scripts/world/helen_levels.gd").new().build(root,kit,period)
	preload("res://scripts/world/helen_garage.gd").new().build(root,kit,period)
	preload("res://scripts/world/helen_lower.gd").new().build(root,kit,period)
	preload("res://scripts/world/helen_upper.gd").new().build(root,kit,period)
	_entry_finish(root)
	if kit.b.has_meta("ramp"):
		root.add_child(kit.b.get_meta("ramp"))
	if include_doors: build_doors(root)


# ------------------------------------------------------------------ 墙

func _plaster(scan: String, ceiling := false) -> ShaderMaterial:
	return Mats.shader_mat("res://shaders/plaster.gdshader", {
		"surface_color": Mats.tex(Mats.TEX % [scan, scan, "diff"]),
		"surface_normal": Mats.tex(Mats.TEX % [scan, scan, "nor_gl"]),
		"surface_arm": Mats.tex(Mats.TEX % [scan, scan, "arm"]),
		"grain_color": Mats.tex("res://assets/plaster/beige_wall_002_diff_2k.jpg"),
		"grain_normal": Mats.tex("res://assets/plaster/beige_wall_002_nor_gl_2k.jpg"),
		"grain_arm": Mats.tex("res://assets/plaster/beige_wall_002_arm_2k.jpg"),
		"mottling": Mats.tex("res://assets/plaster/painted_plaster_wall_diff_1k.jpg"),
		"ceiling": ceiling,
	})


# 墙面与天花共享按房间计算的转角遮蔽。门窗套的包围框沿用 MeshBuilder 的米制 UV。
func _paint(paint: Color, room: Rect2, frames: Array = []) -> Color:
	assert(_surfaces.size() + 3 <= SURFACE_VECTORS and frames.size() <= 2)
	paint.a = float(_surfaces.size()) / 255.0
	_surfaces.append(Vector4(room.position.x, room.position.y, room.end.x, room.end.y))
	for i in 2:
		_surfaces.append(frames[i] if i < frames.size() else Vector4(-99, -99, -99, -99))
	return paint


func _surface(paint: Color, a: Vector2, d: Vector2, mid: float, side: float, ops: Array) -> Color:
	var sample_point := a + d * mid + Vector2(-d.y, d.x) * side * 0.2
	var frames := []
	for o in ops:
		var u0: float = (a.dot(d) + o.s0) * side
		var u1: float = (a.dot(d) + o.s1) * side
		var board := 0.075
		frames.append(Vector4(minf(u0, u1) - board, -o.y1 - board, maxf(u0, u1) + board, -o.y0 + 0.088))
	for room: Rect2 in ROOMS:
		if room.has_point(sample_point):
			return _paint(paint, room, frames)
	push_error("墙面在房间范围外: " + str(sample_point))
	paint.a = 0.0
	return paint


## segs: 外墙 [[s_end, 室内色]]；内墙 [[s_end, pos色, neg色]]
func _seg_wall(a: Vector2, bb: Vector2, thick: float, y0: float, y1: float, segs: Array, ops: Array, ext: bool) -> void:
	var d := (bb - a).normalized()
	var start := 0.0
	for sg in segs:
		var s_end: float = sg[0]
		var local_ops := []
		for o in ops:
			if o.s0 >= start - 0.001 and o.s1 <= s_end + 0.001:
				local_ops.append({"s0": o.s0 - start, "s1": o.s1 - start, "y0": o.y0, "y1": o.y1})
		var pos: Array
		var neg: Array
		var half_length := (s_end - start) * 0.5
		var p := a + d * start
		if ext:
			pos = [kit.brick, Color.WHITE, false, false]
		else:
			pos = [kit.drywall, _surface(sg[1], p, d, half_length, 1.0, local_ops), false, true]
		neg = [kit.drywall, _surface(sg[-1], p, d, half_length, -1.0, local_ops), false, true]
		kit.wall(p, a + d * s_end, y0, y1, thick, local_ops, pos, neg, kit.enamel)
		start = s_end
	# 洞口装饰
	var dir3 := Vector3(d.x, 0, d.y)
	var perp3 := Vector3(-d.y, 0, d.x)
	for o in ops:
		var mid: float = (o.s0 + o.s1) * 0.5
		var c: Vector3 = Vector3(a.x, 0, a.y) + dir3 * mid + Vector3.UP * ((o.y0 + o.y1) * 0.5)
		var w: float = o.s1 - o.s0
		var h: float = o.y1 - o.y0
		match o.kind:
			"win":
				kit.window_real(c, dir3, perp3, w, h, thick, true)
			"door":
				var cdoor := Vector3(c.x, (FL + o.y1) * 0.5, c.z)
				var hd: float = o.y1 - FL
				if ext:
					kit.casing(cdoor, dir3, perp3, w, hd, thick, 1.0, 0.1, 0.02)
				else:
					kit.inner_casing(cdoor, dir3, perp3, w, hd, thick)
				kit.inner_casing(cdoor, dir3, -perp3, w, hd, thick)
				if ext and c.z > 7.8:
					# 齐平的碰撞面连续连接前廊与木地板，铝门槛的止滑凸纹单独绘制。
					kit.b.box(kit.foundation, Vector3(c.x, FL - 0.025, c.z), Vector3(w, 0.05, thick))
				elif ext:
					kit.b.box(Mats.solid(Color(0.42, 0.3, 0.2), 0.5), Vector3(c.x, FL - 0.02, c.z), Vector3(w, 0.04, thick + 0.04), Basis(dir3, Vector3.UP, perp3))
			"arch":
				var ca := Vector3(c.x, (FL + o.y1) * 0.5, c.z)
				var ha: float = o.y1 - FL
				kit.inner_casing(ca, dir3, perp3, w, ha, thick)
				kit.inner_casing(ca, dir3, -perp3, w, ha, thick)


func _walls() -> void:
	var wy0 := 1.3
	var wy1 := 2.65
	var dh := 2.56
	# 外墙（pos = 室外）
	# 原正立面改为车库与主体之间的隔墙，玄关通向中廊。
	var plaster := Mats.pbr("beige_wall_001",2.2,Color("dbcfb9"))
	var cuts := [op(7.92,9.20,Y0,2.76,"arch")]
	if period:
		# The front parlour opens onto the family room, alongside the garage passage.
		cuts = [op(9.43,10.83,Y0,2.66,"arch")]
		for sign_ in [-1.,1.]:
			kit.inner_casing(Vector3(3.33,1.58,7.9),Vector3.RIGHT,Vector3.BACK*sign_,1.4,2.16,.2)
	# Stop interior walls at the underside of the 100 mm upper deck.
	kit.wall(Vector2(-6.8,7.9),Vector2(6.8,7.9),Y0,TOP-.10,.2,
		cuts,[plaster,Color.WHITE,false,true],
		[plaster,Color.WHITE,false,true],kit.enamel)
	if not period: kit.inner_casing(Vector3(1.76,1.63,8.),Vector3.RIGHT,Vector3.BACK,1.28,2.26,.002)
	_seg_wall(Vector2(7.0, -1.9), Vector2(-7.0, -1.9), EXT_T, Y0, TOP,
			[[4.54, BED], [5.94, HALL], [14.0, KITCHEN]],
			[op(1.4, 3.2, wy0, wy1), op(6.19,9.19,Y0,2.82,"bay") if period else op(8.0, 8.9, Y0, dh, "door"), op(10.4, 11.6, 1.55, wy1)], true)
	_seg_wall(Vector2(-6.9, -1.8), Vector2(-6.9, 7.8), EXT_T, Y0, TOP,
			[[4.86, KITCHEN], [9.6, LIVING]], [op(1.4, 2.8, wy0, wy1),op(7.5,8.92,wy0,wy1)], true)
	_seg_wall(Vector2(6.9, 7.8), Vector2(6.9, -1.8), EXT_T, Y0, TOP,
			[[4.26, LIVING if period else STUDY], [6.26, BATH], [9.6, BED]],
			[op(1.4, 2.6, wy0, wy1), op(4.9, 5.6, 1.85, 2.55), op(7.0, 8.4, wy0, wy1)], true)
	# 内墙
	_seg_wall(Vector2(-6.8, 3.06), Vector2(1.0, 3.06), INT_T, FL, CEIL,
			[[7.8, LIVING, KITCHEN]], [op(1.6, 4.6, FL, 2.62, "arch")], false)
	_seg_wall(Vector2(1.06, -1.8), Vector2(1.06, 7.8), INT_T, FL, CEIL,
			[[4.86, KITCHEN, HALL], [9.6, LIVING, HALL]],
			[op(1.8, 2.7, FL, dh, "arch"), op(5.4, 9.18, FL, 2.70, "arch")], false)
	_seg_wall(Vector2(2.46, -1.8), Vector2(2.46, 7.8), INT_T, FL, CEIL,
			[[3.34, HALL, BED], [5.34, HALL, BATH], [9.6, HALL, LIVING if period else STUDY]],
			[op(1.2, 2.06, FL, dh, "door"), op(3.9, 4.66, FL, dh, "door"), op(6.8, 7.66, FL, dh, "arch" if period else "door")], false)
	_seg_wall(Vector2(2.52, 3.54), Vector2(6.8, 3.54), INT_T, FL, CEIL, [[4.28, LIVING if period else STUDY, BATH]], [], false)
	_seg_wall(Vector2(2.52, 1.54), Vector2(6.8, 1.54), INT_T, FL, CEIL, [[4.28, BATH, BED]], [], false)


# 窗下的搪瓷暖风口。百叶片有实际倾角，侧边压板保留一字螺丝。
func _registers() -> void:
	var b := kit.b
	var old_collide := b.collide
	var old_bevel := b.bevel
	b.collide = false
	b.bevel = 0.0
	var coating := Mats.solid(Color("d1cbbb"), 0.42, 0.14)
	var inner := Mats.solid(Color("393834"), 0.84)
	for vent in [[Vector3(-6.8, 0.72, 0.3), Vector3.RIGHT], [Vector3(6.8, 0.72, 5.8), Vector3.LEFT],
			[Vector3(-4.5, 0.72, 7.8), Vector3.FORWARD], [Vector3(4.7, 0.72, -1.8), Vector3.BACK]]:
		var p: Vector3 = vent[0]
		var n: Vector3 = vent[1]
		var basis := Basis(Vector3.UP.cross(n), Vector3.UP, n)
		b.bbox(coating, p + n * 0.004, Vector3(0.327, 0.134, 0.009), basis, Color.WHITE, 0.002)
		b.box(inner, p + n * 0.009, Vector3(0.282, 0.105, 0.002), basis)
		for j in range(-4, 5):
			b.box(coating, p + n * 0.015 + Vector3.UP * (j * 0.0115), Vector3(0.282, 0.002, 0.014),
					basis * Basis(Vector3.RIGHT, -0.50))
		for side in [-1.0, 1.0]:
			b.box(coating, p + n * 0.015 + basis.x * (0.046 * side), Vector3(0.003, 0.105, 0.011), basis)
			var screw: Vector3 = p + n * 0.008 + basis.x * (0.152 * side)
			b.cylinder(coating, screw, 0.004, 0.002, 10, basis * Basis(Vector3.RIGHT, PI * 0.5))
			b.box(inner, screw + n * 0.002, Vector3(0.006, 0.001, 0.001), basis * Basis(Vector3.BACK, 0.61 * side))
	b.collide = old_collide
	b.bevel = old_bevel


# ------------------------------------------------------------------ 地面 / 天花

func _floors_ceiling() -> void:
	var b := kit.b
	var wood := Mats.pbr("wood_floor", 1.7, Color(0.92, 0.86, 0.8), {"rough": 0.8})
	var tile := Mats.pbr("floor_tiles_08", 2.9, Color(0.79, 0.80, 0.83), {"rough": 0.76, "normal": 0.63})
	var bath_tile := Mats.pbr("marble_tiles_02", 1.8, Color(1.1, 1.1, 1.1), {"rough": 0.6})
	var carpet := Mats.pbr("dirty_carpet", 0.6, Color(1.15, 1.08, 1.0))
	var ceiling := _plaster("ceiling_interior", true)
	var up := Vector3.UP
	b.quad(wood, Vector3(-6.8, FL, -1.8), Vector3(6.8, FL, -1.8), Vector3(6.8, FL, 7.8), Vector3(-6.8, FL, 7.8), up)
	b.collide = false
	var y := FL + 0.002
	b.quad(tile, Vector3(-6.8, y, -1.8), Vector3(1.0, y, -1.8), Vector3(1.0, y, 3.0), Vector3(-6.8, y, 3.0), up)
	b.quad(bath_tile, Vector3(2.52, y, 1.6), Vector3(6.8, y, 1.6), Vector3(6.8, y, 3.48), Vector3(2.52, y, 3.48), up)
	if not period: b.quad(carpet, Vector3(2.52, y, 3.6), Vector3(6.8, y, 3.6), Vector3(6.8, y, 7.8), Vector3(2.52, y, 7.8), up)
	for room: Rect2 in ROOMS:
		var r := room.grow(0.008)
		b.quad(ceiling, Vector3(r.position.x, CEIL, r.position.y), Vector3(r.end.x, CEIL, r.position.y),
				Vector3(r.end.x, CEIL, r.end.y), Vector3(r.position.x, CEIL, r.end.y), Vector3.DOWN,
				_paint(Color("cbc4ba"), room))
	_surfaces.resize(SURFACE_VECTORS)
	kit.drywall.set_shader_parameter("surfaces", _surfaces)
	ceiling.set_shader_parameter("surfaces", _surfaces)
	# 吊顶以上的阁楼地板（挡光）
	b.box(Mats.solid(Color(0.3, 0.28, 0.25), 0.9), Vector3(0, CEIL + 0.06, 3.0), Vector3(13.9, 0.1, 9.9))
	b.collide = true


# ------------------------------------------------------------------ 屋顶、门廊、外部细节

func _back_steps() -> void:
	var ramp_root := StaticBody3D.new()
	ramp_root.name = "BackSteps"
	# 后门也保留连续的返回路径，避免从平台走下后只能绕回前门。
	var back := CollisionShape3D.new()
	var wedge := BoxShape3D.new()
	wedge.size = Vector3(1.37,0.045,Vector2(0.87,0.54).length())
	back.shape = wedge
	back.position = Vector3(-1.45,0.214,-3.30)
	back.rotation.x = -atan2(0.54,0.87)
	ramp_root.add_child(back)
	kit.b.set_meta("ramp", ramp_root)


func _entry_finish(root: Node3D) -> void:
	var m := MeshBuilder.new()
	m.collide = false
	# Both leaves swing inward. Fit the stops to the outside of the
	# closed faces, leaving the hinge barrels and the sill clear.
	var rubber := Mats.solid(Color("242123"), 0.82)
	var zinc := Mats.solid(Color("988e7f"),.39,.55)
	for side: float in [-1.,1.]:
		m.box(kit.enamel,Vector3(2.4+side*.945,1.526,13.9),Vector3(.01,2.04,.20))
		m.bbox(kit.enamel,Vector3(2.4+side*.929,1.518,13.86),Vector3(.022,2.023,.036),Basis.IDENTITY,Color.WHITE,.002)
		m.box(rubber,Vector3(2.4+side*.927,1.518,13.839),Vector3(.016,2.023,.006))
	m.box(kit.enamel,Vector3(2.4,2.553,13.9),Vector3(1.9,.014,.2))
	m.bbox(kit.enamel,Vector3(2.4,2.53775,13.86),Vector3(1.88,.0165,.036),Basis.IDENTITY,Color.WHITE,.002)
	m.box(rubber,Vector3(2.4,2.536,13.839),Vector3(1.87,.013,.006))
	m.bbox(zinc,Vector3(2.4,.506,13.816),Vector3(1.88,.012,.032),Basis.IDENTITY,Color.WHITE,.002)
	m.xf = Transform3D(Basis(Vector3.UP, -0.038), Vector3(1.97, FL, 14.42))
	var coir := Mats.pbr("dirty_carpet", 0.45, Color(1.12, 0.88, 0.67), {"normal": 1.5})
	m.bbox(rubber, Vector3(0, 0.005, 0), Vector3(0.925, 0.01, 0.565), Basis.IDENTITY, Color.WHITE, 0.004)
	m.bbox(coir, Vector3(0, 0.013, 0), Vector3(0.862, 0.011, 0.501), Basis.IDENTITY, Color.WHITE, 0.004)
	# 脚垫四周模压橡胶防滑边
	for s in [-1.0, 1.0]:
		for k in 3:
			m.box(rubber, Vector3(s * (0.435 + k * 0.009), 0.011, 0), Vector3(0.003, 0.004, 0.502 + k * 0.018))
			m.box(rubber, Vector3(0, 0.011, s * (0.253 + k * 0.009)), Vector3(0.87 + k * 0.018, 0.004, 0.003))
	m.commit(root, "EntryFinish")


# ------------------------------------------------------------------ 门

func build_doors(root: Node3D, reconstruction := false) -> void:
	var specs := [
		["front", Vector3(1.465, FL, 13.787), 0.0, 0.93, Color("eeeae1"), "entry", false, 0.0],
		["secondary", Vector3(3.335, FL, 13.787), 180.0, 0.93, Color("eeeae1"), "entry", false, 0.0],
		["garage", Vector3(.584,FL+.012,9.365),90.,.91,Color("e1dfd9"),"six_panel",false,0.0],
		["back", Vector3(-1.01, FL+.012, -1.793), 180.0, 0.88, Color(0.85, 0.84, 0.8), "half_lite", true, 26.0],
		["bedroom", Vector3(2.526, FL+.012, -0.59), -90.0, 0.84, Color(0.88, 0.87, 0.84), "six_panel", false, 0.0],
		["bath", Vector3(2.526, FL+.012, 2.11), -90.0, 0.74, Color(0.88, 0.87, 0.84), "six_panel", false, 0.0],
		["study", Vector3(2.526, FL+.012, 5.01), -90.0, 0.84, Color(0.88, 0.87, 0.84), "six_panel", false, 62.0],
	]
	if reconstruction:
		specs.append(["motor",Mudroom.MOTOR_HINGE,0.,Mudroom.MOTOR_WIDTH,Color("e5e4db"),"six_panel",false,0.0])
	for s in specs:
		if reconstruction and s[0] == "study": continue
		var d: Door
		if reconstruction and s[0]=="back":
			d=preload("res://scripts/interact/helen_slider.gd").new()
			s=["back",Vector3(-2.075,.554,-2.94),0.,.943,Color.WHITE,"slider",false,0.]
		else:
			d=Door.new()
		if reconstruction and s[0]=="garage":
			s[1]=Vector3(.584,FL+.015,8.455)
			s[2]=-90.
			d.open_deg=-89.
		d.name = "Door_" + s[0]
		d.width = s[3]
		d.height = 2.04
		d.base_yaw_deg = s[2]
		d.position = s[1]
		if reconstruction and s[0] == "back":
			d.height = 2.003
		d.build(s[4], s[5], s[6])
		if reconstruction and s[0]=="garage":
			d.label_open="打开过道门"
			d.label_close="关上过道门"
		if s[0]=="motor":
			d.open_deg=-90.
			Mudroom.dress(d)
		if s[0]=="motor" or (s[0]=="garage" and not reconstruction):
			d.label_open = "打开车库内门"
			d.label_close = "关上车库内门"
		if s[7] != 0.0:
			d.set_angle_instant(s[7])
		root.add_child(d)
		doors[s[0]] = d
