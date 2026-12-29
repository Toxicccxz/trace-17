class_name CrimeScene
extends RefCounted
const Plan := preload("res://scripts/world/helen_plan.gd")
const Regroup := preload("res://scripts/world/regroup.gd")
## 现场布置：家具、厨房、卧室、卫生间、侧室、灯光与室外道具。

const FL := 0.5
## The console with the lamp stands on the west wall of the front hall.
const HALLWAY := Transform3D(Vector3(0,0,-1),Vector3.UP,Vector3(1,0,0),Vector3(-1.49,0,8.24))
const DRAPERY := 4    # 第 3 可见图层：百叶与窗帘

var root: Node3D
var hud: Node
var b: MeshBuilder        # 带碰撞的程序化家具
var bn: MeshBuilder       # 无碰撞小物件


func build(root_: Node3D, hud_: Node) -> void:
	root = root_
	hud = hud_
	b = MeshBuilder.new()
	b.bevel = 0.004
	bn = MeshBuilder.new()
	bn.bevel = 0.003
	bn.collide = false
	_living_room()
	if Game.yield_build(): await root.get_tree().process_frame
	await _kitchen()
	if Game.yield_build(): await root.get_tree().process_frame
	_bedroom()
	if Game.yield_build(): await root.get_tree().process_frame
	_bathroom()
	_study()
	_fine_details()
	if Game.yield_build(): await root.get_tree().process_frame
	_lights()
	if Game.yield_build(): await root.get_tree().process_frame
	_exterior()
	if Game.yield_build(): await root.get_tree().process_frame
	b.commit(root, "Furnishings", true)
	bn.commit(root, "Details", true)


func _prop(id: String, pos: Vector3, rot := Vector3.ZERO, scl := 1.0, keep: Array = [], collide := true) -> Node3D:
	return Props.spawn(root, id, pos, rot, scl, keep, collide)


## 离线按材质合批的静态模型。脚部、桌面碰撞独立，不让书页或电线挡住玩家。
func _fine_details() -> void:
	var linen := Mats.pbr("cotton_jersey", 0.43, Color(0.74, 0.72, 0.69), {"double": true, "normal": 0.45})
	var walnut := Mats.pbr("wood_table_001", 1.58, Color(0.95, 1.03, 1.19), {"normal": 0.42})
	var ash := Mats.pbr("romantic_veneer", 1.42, Color(0.94, 0.83, 0.74), {"normal": 0.38})
	for finish in [linen, walnut, ash]:
		finish.uv1_triplanar = true
		finish.uv1_world_triplanar = true
	var crystal := Mats.glass(Color(0.47, 0.52, 0.54, 0.115), 0.08)
	crystal.metallic_specular = 0.28
	var finishes := {
		"linen": linen, "ash": ash, "walnut": walnut,
		"glass": crystal,
		"filament": Mats.solid(Color(1.0, 0.91, 0.75), 0.7, 0.0, {"emit": Color(1.0, 0.66, 0.33), "energy": 1.65, "double": true}),
		"led": Mats.solid(Color.WHITE, 0.35, 0.0, {"emit": Color(1, 0.98, 0.92), "energy": 7.0})
	}
	# These models were laid out for a wider house. Objects on the east side
	# stay, the rest are hung again on the nearest wall of the same kind.
	var moves := {
		"foyer": [[Rect2(-9,-9,30,30),HALLWAY]],
		"curtains": [[Rect2(-7,4,1,5),null],[Rect2(-7,-1,.4,3),null],
			[Rect2(-5,-2,2,.5),preload("res://scripts/world/kitchen.gd").RUN]],
		"private_rooms": [[Rect2(-7,-2,.5,10),null],
			[Rect2(-6.5,3,1,.3),Transform3D(Basis.IDENTITY,Vector3(5.49,0,0))],
			[Rect2(-5,7.5,1.2,.5),Regroup.turn(-90.,Vector3(6.896,0,10.48))],
			[Rect2(-1.8,7.5,.4,.5),Regroup.turn(-90.,Vector3(6.896,0,6.97))],
			[Rect2(0,7.5,.7,.5),Transform3D(Basis.IDENTITY,Vector3(.40,0,0))]],
	}
	for section in ["foyer", "curtains", "private_rooms"]:
		var scene: PackedScene = load("res://assets/trace_interiors/%s.glb" % section)
		var model := scene.instantiate()
		model.name = "Interior_" + section
		root.add_child(model)
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var finish_name := String(mesh.name).trim_prefix(section + "_")
			if section == "private_rooms" and finish_name == "stereo_cord":
				mesh.visible = false
			Regroup.apply(mesh,moves[section])
			if section == "curtains":
				mesh.layers = DRAPERY
			if finishes.has(finish_name):
				mesh.material_override = finishes[finish_name]
			if finish_name in ["filament", "glass"]:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.name = "EntryConsole"
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.48, 0.825, 1.47)
	collider.shape = shape
	body.add_child(collider)
	body.position = HALLWAY*Vector3(-0.56, FL + 0.413, 3.385)
	root.add_child(body)
	# Indirect return from the light-painted ceiling, with no extra highlights.
	var fill := _omni(Vector3(.05,2.71,5.45),Color("ffecdb"),.15,3.4,false)
	fill.light_specular = 0.
	var corridor := _omni(Vector3(1.75,2.39,6.51),Color("eedacc"),.19,2.99,false)
	corridor.light_specular = 0.
	_omni(HALLWAY*Vector3(-1.044, 1.765, 3.41), Color(1.0, 0.66, 0.39), 0.42, 2.25, false)


# ------------------------------------------------------------------ 客厅

func _living_room() -> void:
	preload("res://scripts/world/lounge.gd").new().build(root)
	const CASE := preload("res://scripts/world/reading_room.gd").CASE
	preload("res://scripts/world/television_room.gd").new().build(root,bn)
	# The informal TV room opens off the dining room. A second, narrow
	# sitting corner lies between the kitchen and the door to the garage.
	preload("res://scripts/world/sofa.gd").new().build(root)
	_prop("wooden_bookshelf_worn", Vector3(CASE, FL, 7.47), Vector3(0, 180, 0))
	# The lowest board spans 63–107 mm above the feet of the imported bookcase.
	_prop("book_encyclopedia_set_01", Vector3(CASE-.08, FL + .107, 7.318), Vector3(0, 180, 0), 1.0, [], false)
	_prop("potted_plant_02", Vector3(.68, FL, 7.46), Vector3.ZERO, 0.8)
	var pendant := _prop("modern_ceiling_lamp_01", Vector3(.10, CEIL_Y - 0.57, 5.55), Vector3.ZERO, 0.6, [], false)
	Props.set_shadows(pendant, false)
	# 地毯
	var rug := Mats.shader_mat("res://shaders/rug.gdshader", {
		"pattern": Mats.tex("res://assets/salon/textures/Met_461320_DP265209.jpg"),
		"warp": Mats.tex(Mats.TEX % ["cotton_jersey","cotton_jersey","diff"]),
		"nap": Mats.tex(Mats.TEX % ["cotton_jersey","cotton_jersey","nor_gl"]),
		"wear": Mats.tex(Mats.TEX % ["dirty_carpet","dirty_carpet","diff"])
	})
	var runner := rug.duplicate() as ShaderMaterial
	runner.set_shader_parameter("east_room",true)
	bn.box(runner, Vector3(5.055,FL+.0055,5.98),Vector3(2.072,.011,1.38))
	rug.set_shader_parameter("centre",Vector2(.14,6.14))
	rug.set_shader_parameter("turn",90.)
	rug.set_shader_parameter("shrink",1.37)
	rug.set_shader_parameter("foot",0.)
	bn.box(rug, Vector3(.14, FL + 0.006, 6.14), Vector3(1.46, 0.012, 1.898))


const CEIL_Y := 3.0


# ------------------------------------------------------------------ 厨房 / 餐厅

func _kitchen() -> void:
	await preload("res://scripts/world/kitchen.gd").new().build(root)


func _bedroom() -> void:
	preload("res://scripts/world/bedroom.gd").new().build(root)
	_prop("mantel_clock_01", Vector3(3.7, FL + 0.86, 1.25), Vector3(0, 180, 0), 1.0, [], false)
	_prop("cardboard_box_01", Vector3(3.2, FL, -1.3), Vector3(0, 30, 0))


# ------------------------------------------------------------------ 卫生间

func _bathroom() -> void:
	var enamel := Mats.solid(Color(0.93, 0.93, 0.91), 0.15, 0.0, {"clearcoat": 0.8})
	var chrome := Mats.solid(Color(0.85, 0.85, 0.86), 0.08, 1.0)
	# 保留浴缸和坐便器的简单碰撞，陶瓷表面与五金来自 private_rooms。
	for spec in [[Vector3(5.92, FL + 0.28, 1.98), Vector3(1.72, 0.56, 0.74)],
			[Vector3(4.75, FL + 0.2, 3.13), Vector3(0.43, 0.4, 0.5)]]:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		collider.shape = shape
		body.add_child(collider)
		body.position = spec[0]
		root.add_child(body)
	# The tile is 2 mm above the subfloor. Leave space behind the plinth
	# for the skirting and take the worktop right back to the wall.
	var lacquer := Mats.solid(Color("e3dfd5"), .43)
	var trim := Mats.solid(Color("80796c"), .57)
	b.box(trim,Vector3(3.7,FL+.047,3.227),Vector3(.919,.09,.44))
	b.bbox(lacquer,Vector3(3.7,FL+.4735,3.222),Vector3(1.,.763,.508),Basis.IDENTITY,Color.WHITE,.004)
	for s: float in [-1.,1.]:
		bn.bbox(lacquer,Vector3(3.7+s*.246,FL+.4735,2.957),Vector3(.488,.739,.022),Basis.IDENTITY,Color.WHITE,.004)
		var x := 3.7+s*.058
		for y: float in [.577,.692]:
			bn.cylinder(chrome,Vector3(x,FL+y,2.917),.006,.029,12,Basis(Vector3.RIGHT,PI*.5))
		bn.cylinder(chrome,Vector3(x,FL+.559,2.917),.007,.151,16)
	bn.bbox(enamel,Vector3(3.7,FL+.87,3.204),Vector3(1.03,.03,.552),Basis.IDENTITY,Color.WHITE,.004)
	bn.box(trim,Vector3(3.7,FL+1.55,3.472),Vector3(.888,.89,.016))
	bn.box(chrome,Vector3(3.7,FL+1.55,3.460),Vector3(.869,.869,.008))
	# Bridge the gap from the round bowl to the cistern, below the lid.
	bn.bbox(enamel,Vector3(4.75,FL+.1815,3.303),Vector3(.209,.359,.232),Basis.IDENTITY,Color.WHITE,.043)
	bn.bbox(enamel,Vector3(4.75,FL+.349,3.332),Vector3(.286,.091,.267),Basis.IDENTITY,Color.WHITE,.024)
	b.bbox(enamel,Vector3(4.75,FL+.592,3.385),Vector3(.42,.395,.158),Basis.IDENTITY,Color.WHITE,.02)
	for side: float in [-1.,1.]:
		bn.box(chrome,Vector3(4.75+side*.082,FL+.406,3.29),Vector3(.028,.023,.039))
		bn.cylinder(enamel,Vector3(4.75+side*.107,FL+.397,2.97),.014,.007,16)


# ------------------------------------------------------------------ 书房

func _study() -> void:
	var desk := Mats.pbr("wood_table_001", 1.58, Color(1.0,1.14,1.30), {"normal":0.54})
	b.box(desk, Vector3(5.6, FL + 0.74, 3.97), Vector3(1.4, 0.04, 0.68))
	for x in [4.95, 6.25]:
		b.box(desk, Vector3(x, FL + 0.36, 3.97), Vector3(0.05, 0.72, 0.62))
	# Laptop screen and keycaps in private_rooms.glb need the chassis.
	var dark := Mats.solid(Color(0.08, 0.08, 0.09), 0.35, 0.6)
	bn.box(dark, Vector3(5.5, FL + 0.769, 4.05), Vector3(0.34, 0.018, 0.24))
	var sb := Basis(Vector3.RIGHT, deg_to_rad(-15))
	bn.box(dark, Vector3(5.5, FL + 0.879, 3.923), Vector3(0.34, 0.23, 0.01), sb)
	var brass := Mats.solid(Color(0.5, 0.42, 0.28), 0.3, 1.0)
	bn.cylinder(brass, Vector3(6.1, FL + 0.76, 3.8), 0.07, 0.02, 16)
	bn.cylinder(brass, Vector3(6.1, FL + 0.76, 3.8), 0.012, 0.42, 8)
	bn.cylinder(Mats.solid(Color(0.15, 0.25, 0.18), 0.4, 0.2, {"double": true}), Vector3(6.1, FL + 1.1, 3.8), 0.12, 0.13, 20, Basis.IDENTITY, Color.WHITE, false, true, 0.06)
	for j in 3:
		var angle := TAU*j/3.
		bn.beam(brass,Vector3(6.1,FL+1.15,3.8),Vector3(6.1+.12*cos(angle),FL+1.10,3.8+.12*sin(angle)),.003,.003)


# ------------------------------------------------------------------ 灯光

func _lights() -> void:
	# 卧室与走廊的磨砂玻璃灯罩。灯盘与底座分层，让近处能看到压边。
	var rim := Mats.solid(Color(0.48, 0.41, 0.33), 0.36, 0.72)
	var bulb := Mats.solid(Color(1, 0.97, 0.89), 0.48, 0.0, {"emit": Color(1, 0.84, 0.65), "energy": 2.0})
	for p in [Vector3(4.51, 2.90, -0.15), Vector3(1.76, 2.90, 3.04)]:
		bn.cylinder(rim, p + Vector3.UP * 0.073, 0.172, 0.027, 48)
		bn.cylinder(bulb, p + Vector3.UP * 0.023, 0.134, 0.05, 48, Basis.IDENTITY, Color.WHITE, true, true, 0.158)
		bn.cylinder(bulb, p, 0.053, 0.023, 48, Basis.IDENTITY, Color.WHITE, true, true, 0.134)
		bn.cylinder(rim, p - Vector3.UP * 0.008, 0.026, 0.013, 24)
	_omni(Vector3(4.51, 2.755, -0.15), Color(1.0, 0.91, 0.83), 0.086, 4.15, true)
	_omni(Vector3(1.76, 2.76, 3.04), Color(1.0, 0.85, 0.69), 0.32, 3.9, true)
	# 每个窗洞是一块同尺寸的面光源，在窗套内侧朝屋里发光，不会照到外墙和屋檐。
	_light_blockers()
	_window(Vector3(6.8,1.975,5.8), Vector3.LEFT, Vector2(1.07,1.2),1.04,5.2)
	_window(Vector3(Plan.WEST, 2.1, .2), Vector3.RIGHT, Vector2(1.1, 1.0), 1.2, 5.0)
	_window(Vector3(4.7, 1.975, -1.8), Vector3.BACK, Vector2(1.7, 1.25), 1.28, 4.9)
	# 后门的玻璃门扇会挡住一部分光。
	_window(Vector3(-1.45, 1.53, -1.84), Vector3.BACK, Vector2(0.8, 1.95), 1.3, 5.6)
	# 卧室、书房的东窗被百叶遮住大半，卫生间靠镜前灯，它们的天光并入同室的主窗。
	# 镜前灯
	bn.box(rim, Vector3(3.7, 2.626, 3.443), Vector3(0.78, 0.082, 0.073))
	bn.box(bulb, Vector3(3.7, 2.625, 3.39), Vector3(0.744, 0.055, 0.044))
	_omni(Vector3(3.7, 2.58, 3.23), Color(0.88, 0.95, 1.0), 0.73, 4.1, true)
	# 客厅吊灯（暖）
	_omni(Vector3(.10, 2.33, 5.55), Color(1.0, 0.80, 0.61), 0.36, 4.0, true)
	# 电视屏幕的微光
	var screen_glow := _omni(Vector3(5.969, 1.461, 5.891), Color(0.7, 0.8, 1.0), 0.081, 3.3, false, "tv")
	screen_glow.light_specular = 0.   # the screen itself shows up in reflections
	# 橱柜底边的暖光只照亮台面，不干扰后门。
	const RUN := preload("res://scripts/world/kitchen.gd").RUN
	for x in [-6.395, -2.73]:
		bn.box(rim,RUN*Vector3(x,1.932,-1.586),Vector3(0.089,0.023,0.63))
		bn.box(bulb,RUN*Vector3(x,1.917,-1.583),Vector3(0.081,0.009,0.59))
		var strip := _omni(RUN*Vector3(x,1.867,-1.535), Color("ffe2b4"),0.121,0.93,false)
		strip.light_specular = 0.0
		strip.light_size = 0.0
		strip.light_volumetric_fog_energy = 0.0
	# 厨房日光灯（偶尔闪烁）
	var lens := Mats.solid(Color(0.9, 0.92, 0.95), 0.4, 0.0, {"emit": Color(1.0, 0.97, 0.91), "energy": 3.5})
	bn.box(lens, Vector3(-1.35, 2.97, 0.75), Vector3(0.3, 0.05, 1.2))
	var tube := AreaLight3D.new()
	tube.set_script(preload("res://scripts/world/flicker.gd"))
	tube.set("mode", "fluorescent")
	tube.set("lens", lens)
	tube.name = "KitchenTube"
	tube.position = Vector3(-1.35, 2.94, 0.75)
	tube.basis = Basis.looking_at(Vector3.DOWN, Vector3.RIGHT)
	tube.area_size = Vector2(1.16, 0.27)
	tube.area_range = 5.6
	tube.light_color = Color(1.0, 0.97, 0.91)
	tube.light_energy = 0.64
	tube.light_specular = 0.28
	tube.light_volumetric_fog_energy = 0.2
	tube.shadow_enabled = true
	tube.shadow_bias = 0.04
	tube.shadow_normal_bias = 1.0
	_limit_lamp(tube, 10.5, 4.0)
	root.add_child(tube)
	# 灯罩侧面漏出的一点光，只负责擦亮天花板。
	_omni(Vector3(-1.35, 2.72, 0.75), Color(1.0, 0.97, 0.91), 0.12, 3.6, false)
	# 书房台灯
	_omni(Vector3(6.1, FL + 1.05, 3.85), Color(1.0, 0.72, 0.45), .38, 4.0, false)
	for px in [3.48,5.857]:
		for pz in [4.51,6.917]:
			var can := Vector3(px,2.988,pz)
			bn.cylinder(rim,can,.075,.012,28)
			bn.cylinder(bulb,can-Vector3.UP*.004,.061,.009,28)
	var pool := _omni(Vector3(3.48,2.774,6.91),Color("ffeace"),.625,4.65,true)
	pool.light_size = .227
	pool.light_specular = .087
	var return_light := _omni(Vector3(4.76,2.55,5.35),Color("f2ebe4"),.216,4.5,false)
	return_light.light_specular = .0
	# 门廊灯具及门牌由 HeroHouse 装配。
	# Close to the wall. A wide filter would leak over it onto the ceiling inside.
	var sconce := _omni(Vector3(4.86,2.13,14.36), Color(1.0, 0.75, 0.48), 1.2, 6.5, true)
	sconce.light_size = .02
	sconce.shadow_normal_bias = .12
	sconce.shadow_bias = .02
	_omni(Vector3(3.4,2.92,14.90),Color("ffdfb5"),.48,3.8,true)


## 面光源的阴影图是抛物面投影，只变换顶点。整面墙若只有一个四边形，墙角会漏出月牙形的光。
## 隔墙内部埋一层细分的挡板，只投影、不显示。门洞和拱门处留空，边界与 HeroHouse._walls() 一致。
func _light_blockers() -> void:
	const BASE := 0.45
	const TOP := 3.12
	for wall in [
			[3.06, true, [[-3.4, -.17], [.87, 1.06]]],
			[Plan.NOOK-.06, false, [[3.0, 4.255], [5.195, 7.95]]],
			[3.54, true, [[2.46, 6.95]]],
			[1.54, true, [[2.46, 6.95]]],
			[1.06, false, [[-1.95, 0.0], [0.9, 3.6], [7.38, 7.95]]],
			[2.46, false, [[-1.95, -0.6], [0.26, 2.1], [2.86, 5.0], [5.86, 7.95]]]]:
		var along_x: bool = wall[1]
		for span in wall[2]:
			var width: float = span[1] - span[0]
			var mid: float = (span[0] + span[1]) * 0.5
			var panel := BoxMesh.new()
			panel.size = Vector3(width, TOP - BASE, 0.03)
			panel.subdivide_width = ceili(width / 0.2)
			panel.subdivide_height = 12
			var node := MeshInstance3D.new()
			node.name = "LightBlocker"
			node.mesh = panel
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			node.position = Vector3(mid if along_x else wall[0], (BASE + TOP) * 0.5, wall[0] if along_x else mid)
			node.rotation.y = 0.0 if along_x else PI * 0.5
			root.add_child(node)


## 灯光和投影一起淡出，远处不会因失去遮挡而把室内灯光漏到外墙。
## 前窗、门廊、院内补光灯分别保留更长的可见距离，避免在落地时同时生成阴影图。
func _limit_lamp(lamp: Light3D, start: float, span: float) -> void:
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = start
	lamp.distance_fade_shadow = start
	lamp.distance_fade_length = span


## 窗洞天光。百叶和窗帘紧贴光源，若参与投影会放大成满墙的假条纹，
## 所以它们放在 DRAPERY 图层，只挡真实的太阳光。
func _window(center: Vector3, inward: Vector3, size: Vector2, energy: float, reach: float) -> AreaLight3D:
	var l := AreaLight3D.new()
	l.name = "Skylight"
	# 光源平面越过窗套和窗台板，贴得太近的构件会在阴影图里弯成弧形漏光。
	l.position = center + inward * 0.085
	l.basis = Basis.looking_at(inward, Vector3.UP)
	l.area_size = size
	l.area_range = reach
	l.light_color = Color("98b1e0")
	l.light_energy = energy * .061
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.05
	l.shadow_enabled = true
	l.shadow_caster_mask = ~DRAPERY
	l.shadow_bias = 0.031
	l.shadow_normal_bias = 0.65
	_limit_lamp(l, 13.0 if center.z > 7.0 else 10.8, 4.1)
	root.add_child(l)
	return l


func _omni(p: Vector3, c: Color, e: float, r: float, shadow: bool, flicker := "") -> OmniLight3D:
	var l := OmniLight3D.new()
	if flicker != "":
		l.set_script(preload("res://scripts/world/flicker.gd"))
		l.set("mode", flicker)
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadow
	l.light_specular = 0.29 if flicker == "fluorescent" else 0.42
	l.light_size = 0.29 if flicker == "fluorescent" else 0.115
	l.shadow_bias = 0.058
	l.shadow_normal_bias = .68
	l.shadow_blur = 1.1
	if p.z > 8.0:
		_limit_lamp(l, 16.0, 6.0)
	elif p.z > 5.0:
		_limit_lamp(l, 11.0, 4.6)
	else:
		_limit_lamp(l, 9.6, 3.8)
	l.light_volumetric_fog_energy = 0.6
	root.add_child(l)
	return l


# ------------------------------------------------------------------ 室外

func _exterior() -> void:
	preload("res://scripts/world/motor_pool.gd").new().build(root)
	preload("res://scripts/world/street_detail.gd").new().build(root)
	_prop("metal_trash_can", Vector3(8.02, 0, 12.35), Vector3(0, 10, 0), 1.0, ["metal_trash_can", "metal_trash_can_lid", "metal_trash_can_handle_left", "metal_trash_can_handle_right"])
	_prop("metal_trash_can", Vector3(8.09, 0, 11.62), Vector3(0, -25, 0), 1.0, ["metal_trash_can_rust", "metal_trash_can_rust_lid", "metal_trash_can_rust_handle_left", "metal_trash_can_rust_handle_right"])
	_prop("fire_hydrant", Vector3(-9.2, 0, 23.8), Vector3(0, -30, 0), 1.0, ["fire_hydrant", "fire_hydrant_cap_01", "fire_hydrant_cap_02", "fire_hydrant_cap_03", "fire_hydrant_chain"])
