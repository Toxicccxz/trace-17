class_name CrimeScene
extends RefCounted
## 现场布置：家具、厨房、卧室/卫生间/书房、灯光、血迹与鞋印、证物标记、警戒线、警车与室外道具。
## 记录只陈述可观察的事实，保留相框署名与手机联系人之间的疑点。

const FL := 0.5
const DRAPERY := 4    # 第 3 可见图层：百叶与窗帘

var root: Node3D
var hud: Node
var b: MeshBuilder        # 带碰撞的程序化家具
var bn: MeshBuilder       # 无碰撞小物件
var markers := []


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
	if Game.reconstruction:
		hud.total_evidence = 12
	else:
		await _decals()
		await _tape()
		_evidence()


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
	for section in ["foyer", "curtains", "lights", "evidence", "private_rooms"]:
		if section in ["evidence","lights"] and Game.reconstruction: continue
		var scene: PackedScene = load("res://assets/trace_interiors/%s.glb" % section)
		var model := scene.instantiate()
		model.name = "Interior_" + section
		root.add_child(model)
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var finish_name := String(mesh.name).trim_prefix(section + "_")
			if Game.reconstruction and section == "private_rooms" and finish_name == "stereo_cord":
				mesh.visible = false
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
	shape.size = Vector3(1.47, 0.825, 0.48)
	collider.shape = shape
	body.add_child(collider)
	body.position = Vector3(-0.56, FL + 0.413, 3.385)
	root.add_child(body)
	# 布罩内的散射光不投射支架硬阴影。
	if Game.reconstruction:
		# Indirect return from the light-painted ceiling, with no extra highlights.
		var fill := _omni(Vector3(-3.9,2.71,5.61),Color("ffecdb"),.183,4.65,false)
		fill.light_specular = 0.
		var corridor := _omni(Vector3(1.75,2.39,6.51),Color("eedacc"),.19,2.99,false)
		corridor.light_specular = 0.
	_omni(Vector3(-1.044, 1.765, 3.41), Color(1.0, 0.66, 0.39), 0.42, 2.25, false)


# ------------------------------------------------------------------ 客厅

func _living_room() -> void:
	const Lounge := preload("res://scripts/world/lounge.gd")
	Lounge.new().build(root)
	var top: Vector3 = (Lounge.ANGLED if Game.reconstruction else Lounge.STRAIGHT) + Vector3.UP*.95
	if Game.reconstruction:
		preload("res://scripts/world/television_room.gd").new().build(root,bn)
		# The informal TV room opens off the dining room. The west bay stays
		# furnished as a separate sitting area alongside the kitchen.
		preload("res://scripts/world/sofa.gd").new().build(root)
		_prop("ArmChair_01",Vector3(-6.02,.5,4.31),Vector3(0,61,0),.975)
		_prop("mantel_clock_01",top+Vector3(.15,0,.22),Vector3(0,121,0),.86,[],false)
		_prop("book_encyclopedia_set_01",top+Vector3(-.146,0,-.41),Vector3(0,116,0),.91,[],false)
	else:
		_prop("Television_01", top+Vector3(-.05, 0, 0), Vector3(0, 90, 0), 1.0, [], false)
		# 电视雪花屏
		var scr := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.4, 0.3)
		scr.mesh = qm
		scr.material_override = Mats.shader_mat("res://shaders/tv_static.gdshader")
		scr.position = top+Vector3(.195,.25,0)
		scr.rotation_degrees = Vector3(0, 90, 0)
		root.add_child(scr)
		_prop("book_encyclopedia_set_01", top+Vector3(.02,0,.53), Vector3(0, 90, 0), 0.68, [], false)
		_prop("mantel_clock_01", top+Vector3(0,0,-.5), Vector3(0, 77, 0), 0.5, [], false)
		preload("res://scripts/world/sofa.gd").new().build(root)
		# 翻倒的扶手椅（仰面倒地）
		_prop("ArmChair_01", Vector3(-5.15, FL + 0.385, 7.49), Vector3(-90, 20, 0))
		_prop("Ottoman_01", Vector3(-3.96, FL, 7.13), Vector3(0, 14, 0))
		_floor_lamp_fallen(Vector3(-3.05, FL, 6.952), -66.0)
	_prop("wooden_bookshelf_worn", Vector3(-2.42, FL, 7.47), Vector3(0, 180, 0))
	# The lowest board spans 63–107 mm above the feet of the imported bookcase.
	_prop("book_encyclopedia_set_01", Vector3(-2.5, FL + .107, 7.318), Vector3(0, 180, 0), 1.0, [], false)
	_prop("potted_plant_02", Vector3(-4.76 if Game.reconstruction else -6.22, FL, 7.35), Vector3.ZERO, 0.9)
	var pendant := _prop("modern_ceiling_lamp_01", Vector3(-4.55, CEIL_Y - 0.57, 5.5), Vector3.ZERO, 0.6, [], false)
	Props.set_shadows(pendant, false)
	if not Game.reconstruction:
		# 铝制棒球棒
		var bat := _prop("baseball_bat", Vector3(-3.05, FL + 0.035, 3.72), Vector3(0, 28, 90), 1.0, [], false)
		# 血迹贴花只投到第 1 图层。球棒压在血泊上，不应被整片染红。
		for part in bat.find_children("*", "MeshInstance3D", true, false):
			(part as MeshInstance3D).layers = 2
	# 碎屏手机、撞落的相框与茶几上的物件均在 evidence.glb 中。
	# 地毯
	var rug := Mats.shader_mat("res://shaders/rug.gdshader", {
		"pattern": Mats.tex("res://assets/salon/textures/Met_461320_DP265209.jpg"),
		"warp": Mats.tex(Mats.TEX % ["cotton_jersey","cotton_jersey","diff"]),
		"nap": Mats.tex(Mats.TEX % ["cotton_jersey","cotton_jersey","nor_gl"]),
		"wear": Mats.tex(Mats.TEX % ["dirty_carpet","dirty_carpet","diff"])
	})
	if Game.reconstruction:
		var runner := rug.duplicate() as ShaderMaterial
		runner.set_shader_parameter("east_room",true)
		bn.box(runner, Vector3(5.055,FL+.0055,5.98),Vector3(2.072,.011,1.38))
	bn.box(rug, Vector3(-4.5, FL + 0.006, 5.4), Vector3(2.6, 0.012, 2.0), Basis(Vector3.UP, deg_to_rad(5)))


const CEIL_Y := 3.0


func _floor_lamp_fallen(pos: Vector3, yaw: float) -> void:
	# 底盘和靠地的包边分别抵住地板、地毯。灯杆因此略微抬起。
	var basis := Basis(Vector3.UP,deg_to_rad(yaw))*Basis(Vector3.BACK,deg_to_rad(86.26))
	var base := pos + Vector3.UP*.135
	var brass := Mats.solid(Color("937449"),.38,.84)
	var dark := Mats.solid(Color("382f27"),.44,.72)
	var trim := Mats.solid(Color("75563a"),.68)
	var shade := Mats.pbr("cotton_jersey",.28,Color(.89,.77,.61),{"normal":.67,"double":true})
	bn.cylinder(dark, base, .135, .026, 56, basis)
	bn.cylinder(brass, base + basis.y*.025, .133, .014, 56, basis, Color.WHITE, true, true, .11)
	bn.cylinder(dark, base + basis.y*.038, .11, .04, 56, basis, Color.WHITE, true, true, .033)
	bn.cylinder(brass, base + basis.y*.064, .013, 1.247, 24, basis)
	for t in [.078,.104,.683,.713,1.237,1.253]:
		bn.cylinder(dark, base + basis.y*t, .019, .009, 24, basis)
	bn.cylinder(dark,base+basis.y*1.26,.027,.084,24,basis)
	var bulb := Mats.solid(Color("d7d5c6"),.36)
	bn.cylinder(bulb,base+basis.y*1.344,.017,.038,28,basis,Color.WHITE,true,true,.032)
	bn.cylinder(bulb,base+basis.y*1.382,.032,.024,28,basis,Color.WHITE,true,true,.023)
	bn.cylinder(bulb,base+basis.y*1.406,.023,.009,28,basis,Color.WHITE,true,true,.006)
	# 软褶沿布面绕一圈，单独建出上、下滚边和内圈钢丝。
	for i in 96:
		var edge0 := basis*Vector3(cos(i*TAU/96.),0,sin(i*TAU/96.))
		var edge1 := basis*Vector3(cos((i+1)*TAU/96.),0,sin((i+1)*TAU/96.))
		var a := base + basis.y*1.208
		var z := base + basis.y*1.504
		var r0 := (.004 if i%2 else -.004)
		var r1 := -r0
		bn.quad(shade,a+edge0*(.207+r0),a+edge1*(.207+r1),z+edge1*(.142+r1),z+edge0*(.142+r0),
			edge0+edge1,Color.WHITE,PackedVector2Array([Vector2(i*.011,0),Vector2((i+1)*.011,0),
			Vector2((i+1)*.011,.296),Vector2(i*.011,.296)]))
		bn.beam(trim,a+edge0*.209,a+edge1*.209,.007,.01)
		bn.beam(trim,z+edge0*.144,z+edge1*.144,.007,.009)
		if i%32 == 0:
			bn.beam(dark,base+basis.y*1.31,z+edge0*.142,.003,.003)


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
	if not Game.reconstruction: _prop("dining_chair_02", Vector3(5.5, FL, 4.7), Vector3(0, 165, 0))
	# Laptop screen and keycaps in private_rooms.glb need the chassis in both modes.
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
	if Game.reconstruction: return
	_prop("wooden_bookshelf_worn", Vector3(2.85, FL, 6.74), Vector3(0, 90, 0))
	_prop("cardboard_box_01", Vector3(4.2, FL, 7.3), Vector3(0, -20, 0))
	_prop("cardboard_box_01", Vector3(4.26, FL + 0.342, 7.25), Vector3(0, 5, 0), 0.9, [], false)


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
	# 前窗和西窗对着落日一侧的天空，偏暖。后窗和东窗背光，偏冷也更暗。
	_light_blockers()
	var dusk := Color("e3ecfa")
	var north := Color("c8defb")
	_window(Vector3(-6.8,1.975,6.41), Vector3.RIGHT, Vector2(1.34,1.2),dusk,1.50,6.7)
	_window(Vector3(6.8,1.975,5.8), Vector3.LEFT, Vector2(1.07,1.2),dusk,1.04,5.2)
	_window(Vector3(-6.8, 1.975, 0.3), Vector3.RIGHT, Vector2(1.3, 1.25), dusk, 1.35, 6.9)
	_window(Vector3(-4.0, 2.1, -1.8), Vector3.BACK, Vector2(1.1, 1.0), north, 1.2, 5.6)
	_window(Vector3(4.7, 1.975, -1.8), Vector3.BACK, Vector2(1.7, 1.25), north, 1.28, 4.9)
	# 窗外亮天空的定向部分。穿过实际窗框，窗台、框格和家具均参与遮挡。
	_skylight_lobe(Vector3(-10.52,2.92,-.74), Vector3(-4.47,1.14,1.10), Color("ffebce"), 7.4)
	_skylight_lobe(Vector3(5.55,3.05,-4.53), Vector3(4.24,1.02,.12), Color("dcecff"), 5.4)
	# 虚掩的后门：门扇仍会挡住一部分光。
	_window(Vector3(-1.45, 1.53, -1.84), Vector3.BACK, Vector2(0.8, 1.95), north, 1.3, 5.6)
	# 卧室、书房的东窗被百叶遮住大半，卫生间靠镜前灯，它们的天光并入同室的主窗。
	# 镜前灯
	bn.box(rim, Vector3(3.7, 2.626, 3.443), Vector3(0.78, 0.082, 0.073))
	bn.box(bulb, Vector3(3.7, 2.625, 3.39), Vector3(0.744, 0.055, 0.044))
	_omni(Vector3(3.7, 2.58, 3.23), Color(0.88, 0.95, 1.0), 0.73, 4.1, true)
	# 客厅吊灯（暖）
	_omni(Vector3(-4.55, 2.33, 5.5), Color(1.0, 0.80, 0.61), 0.432 if Game.reconstruction else 0.126, 4.35, true)
	# 电视雪花光
	_omni(Vector3(5.969, 1.461, 5.891) if Game.reconstruction else Vector3(-5.95, FL + 1.2, 5.35), Color(0.7, 0.8, 1.0), 0.081, 3.3, false, "tv")
	# 橱柜底边的暖光只照亮台面，不干扰酒杯和后门。
	for x in [-6.395, -2.73]:
		bn.box(rim,Vector3(x,1.932,-1.586),Vector3(0.63,0.023,0.089))
		bn.box(bulb,Vector3(x,1.917,-1.583),Vector3(0.59,0.009,0.081))
		var strip := _omni(Vector3(x,1.867,-1.535), Color("ffe2b4"),0.121,0.93,false)
		strip.light_specular = 0.0
		strip.light_size = 0.0
		strip.light_volumetric_fog_energy = 0.0
	# 厨房日光灯（偶尔闪烁）
	var lens := Mats.solid(Color(0.9, 0.92, 0.95), 0.4, 0.0, {"emit": Color(1.0, 0.97, 0.91), "energy": 3.5})
	bn.box(lens, Vector3(-4.0, 2.97, 0.4), Vector3(1.2, 0.05, 0.3))
	var tube := AreaLight3D.new()
	tube.set_script(preload("res://scripts/world/flicker.gd"))
	tube.set("mode", "fluorescent")
	tube.set("lens", lens)
	tube.name = "KitchenTube"
	tube.position = Vector3(-4.0, 2.94, 0.4)
	tube.basis = Basis.looking_at(Vector3.DOWN, Vector3.FORWARD)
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
	_omni(Vector3(-4.0, 2.72, 0.4), Color(1.0, 0.97, 0.91), 0.12, 3.6, false)
	# 书房台灯
	_omni(Vector3(6.1, FL + 1.05, 3.85), Color(1.0, 0.72, 0.45), .38 if Game.reconstruction else .60, 4.0, false)
	if Game.reconstruction:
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
	_omni(Vector3(3.92,2.13,14.36), Color(1.0, 0.75, 0.48), 1.2, 6.5, true)
	# 刑侦组的便携照明灯：室内照向血泊，室外照向前门
	if not Game.reconstruction: _tripod_light(Vector3(-0.55, FL, 6.9), Vector3(-4.0, FL, 4.1), 0.64)
	_omni(Vector3(2.4,2.92,14.90),Color("ffdfb5"),.48,3.8,true)
	if not Game.reconstruction: _tripod_light(Vector3(5.9,0.,19.64), Vector3(2.4,1.74,14.),1.66)


## 面光源的阴影图是抛物面投影，只变换顶点。整面墙若只有一个四边形，墙角会漏出月牙形的光。
## 隔墙内部埋一层细分的挡板，只投影、不显示。门洞和拱门处留空，边界与 HeroHouse._walls() 一致。
func _light_blockers() -> void:
	const BASE := 0.45
	const TOP := 3.12
	for wall in [
			[3.06, true, [[-7.0, -5.2], [-2.2, 1.06]]],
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
func _window(center: Vector3, inward: Vector3, size: Vector2, sky: Color, energy: float, reach: float) -> AreaLight3D:
	var l := AreaLight3D.new()
	l.name = "Skylight"
	# 光源平面越过窗套和窗台板，贴得太近的构件会在阴影图里弯成弧形漏光。
	l.position = center + inward * 0.085
	l.basis = Basis.looking_at(inward, Vector3.UP)
	l.area_size = size
	l.area_range = reach
	l.light_color = Color("98b1e0") if Game.reconstruction else sky
	l.light_energy = energy * (.061 if Game.reconstruction else 1.)
	l.light_specular = 0.0 if Game.reconstruction else 0.36
	l.light_volumetric_fog_energy = 0.05
	l.shadow_enabled = true
	l.shadow_caster_mask = ~DRAPERY
	l.shadow_bias = 0.031
	l.shadow_normal_bias = 0.65
	_limit_lamp(l, 13.0 if center.z > 7.0 else 10.8, 4.1)
	root.add_child(l)
	return l


func _skylight_lobe(origin: Vector3, point: Vector3, color: Color, energy: float) -> void:
	if Game.reconstruction: return
	var s := SpotLight3D.new()
	s.name = "ExteriorDaylight"
	s.position = origin
	s.basis = Basis.looking_at(point - origin, Vector3.UP)
	s.spot_angle = 18.0
	s.spot_angle_attenuation = 1.36
	s.spot_attenuation = 1.07
	s.spot_range = 9.5
	s.light_color = color
	s.light_energy = energy
	s.light_specular = .38
	s.light_size = .23
	s.light_volumetric_fog_energy = .04
	s.shadow_enabled = true
	s.shadow_bias = .022
	s.shadow_normal_bias = .44
	s.distance_fade_enabled = true
	s.distance_fade_begin = 12.0
	s.distance_fade_shadow = 12.0
	s.distance_fade_length = 4.0
	root.add_child(s)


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


func _tripod_light(base: Vector3, target: Vector3, energy: float) -> void:
	# Keep the real gaps between the folding legs, but don't let the
	# camera pass through the lamp or the central post.
	var rig := StaticBody3D.new()
	rig.name = "PatioLamp" if base.z > 8. else "RoomLamp"
	root.add_child(rig)
	for i in 3:
		var foot := Vector3.RIGHT.rotated(Vector3.UP,-TAU*i/3.-.3)
		var start := base + foot*.431 + Vector3.UP*.016
		var end := base + foot*.022 + Vector3.UP*1.15
		var leg := CollisionShape3D.new()
		var shaft := CapsuleShape3D.new()
		shaft.radius = .019
		shaft.height = start.distance_to(end) + .028
		leg.shape = shaft
		leg.position = (start+end)*.5
		leg.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
		rig.add_child(leg)
	var top := base + Vector3(0, 1.75, 0)
	var dir := (target - top).normalized()
	var basis := Basis.looking_at(dir, Vector3.UP)
	var pole := CollisionShape3D.new()
	var rod := CylinderShape3D.new()
	rod.radius = .028
	rod.height = 1.14
	pole.shape = rod
	pole.position = base + Vector3.UP*.99
	rig.add_child(pole)
	var light_box := CollisionShape3D.new()
	var housing := BoxShape3D.new()
	housing.size = Vector3(.48,.316,.154)
	light_box.shape = housing
	light_box.transform = Transform3D(basis,top-dir*.033)
	rig.add_child(light_box)
	var s := SpotLight3D.new()
	s.position = top + dir * 0.06
	s.basis = basis
	s.light_color = Color(0.96, 0.97, 1.0)
	s.light_energy = energy
	s.spot_range = 16.0
	s.spot_angle = 55.0
	s.spot_angle_attenuation = 2.2
	s.shadow_enabled = true
	s.light_size = 0.07
	s.light_specular = .028 if base.z > 8. else .26
	s.shadow_blur = 1.1
	s.light_volumetric_fog_energy = 0.8
	if base.z > 8.0:
		_limit_lamp(s, 19.0, 7.0)
	else:
		_limit_lamp(s, 12.6, 4.5)
	root.add_child(s)


# ------------------------------------------------------------------ 室外

func _exterior() -> void:
	preload("res://scripts/world/motor_pool.gd").new().build(root)
	preload("res://scripts/world/street_detail.gd").new().build(root)
	_prop("metal_trash_can", Vector3(9.60, 0, 22.6), Vector3(0, 10, 0), 1.0, ["metal_trash_can", "metal_trash_can_lid", "metal_trash_can_handle_left", "metal_trash_can_handle_right"])
	_prop("metal_trash_can", Vector3(9.60, 0, 21.8), Vector3(0, -25, 0), 1.0, ["metal_trash_can_rust", "metal_trash_can_rust_lid", "metal_trash_can_rust_handle_left", "metal_trash_can_rust_handle_right"])
	_prop("fire_hydrant", Vector3(-11.2, 0, 23.8), Vector3(0, -30, 0), 1.0, ["fire_hydrant", "fire_hydrant_cap_01", "fire_hydrant_cap_02", "fire_hydrant_cap_03", "fire_hydrant_chain"])
	if Game.reconstruction: return
	_prop("exterior_aircon_unit", Vector3(-7.55, 0, 0.6), Vector3(0, -90, 0), 1.0, ["exterior_aircon_unit"])
	# 后门外台阶 + 碎玻璃（玻璃是从屋内打破的，落在门外）
	b.box(Mats.pbr("concrete_pavement", 1.8, Color(0.98, 1.08, 1.24)), Vector3(-1.45, 0.24, -2.45), Vector3(1.4, 0.48, 0.9))
	for i in 2:
		var stair_h := 0.16*(2-i)
		bn.box(Mats.pbr("concrete_pavement",1.8,Color(0.98, 1.08, 1.24)), Vector3(-1.45,stair_h*0.5,-3.10-i*0.4),Vector3(1.40,stair_h,0.4))
	_glass_shards(Vector3(-1.45, 0.485, -2.35), 0.45, 26, 1)
	_glass_shards(Vector3(-1.5, 0.01, -4.35), 0.6, 10, 2)
	_glass_shards(Vector3(-1.45, FL + 0.004, -1.55), 0.18, 4, 3)
	# 客厅相框碎玻璃
	_glass_shards(Vector3(-5.02, FL + 0.001, 4.22), 0.41, 22, 4)


func _glass_shards(center: Vector3, radius: float, count: int, seed_: int) -> void:
	var gm := Mats.glass(Color(0.75, 0.8, 0.82, 0.35), 0.02)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var p := center + Vector3(cos(a) * r, 0.002 + rng.randf() * 0.003, sin(a) * r)
		var s := rng.randf_range(0.015, 0.06)
		var rot := rng.randf() * TAU
		var p0 := p + Vector3(cos(rot), 0, sin(rot)) * s
		var p1 := p + Vector3(cos(rot + 2.3), 0, sin(rot + 2.3)) * s * rng.randf_range(0.5, 1.0)
		var p2 := p + Vector3(cos(rot + 4.1), 0, sin(rot + 4.1)) * s * rng.randf_range(0.4, 0.9)
		bn.tri(gm, p0, p1, p2, Vector3.UP)


# ------------------------------------------------------------------ 血迹贴花

func _decals() -> void:
	var reqs := [
		{"kind": 0, "seed": 3.0, "size": 1024},
		{"kind": 1, "seed": 5.0, "size": 1024},
		{"kind": 2, "seed": 1.0, "size": 256, "flip": 0.0, "intensity": 1.0},
		{"kind": 2, "seed": 2.0, "size": 256, "flip": 1.0, "intensity": 1.0},
		{"kind": 3, "seed": 4.0, "size": 512},
		{"kind": 4, "seed": 6.0, "size": 512},
		{"kind": 0, "seed": 9.0, "size": 512},
	]
	var t: Array = await ProcTex.blood_set(root, reqs)
	# 血泊
	_decal(t[0], Vector3(-3.9, FL, 3.95), Vector3(0, 12, 0), Vector3(1.55, 0.3, 1.35))
	_decal(t[6], Vector3(-4.6, FL, 3.55), Vector3(0, 70, 0), Vector3(0.4, 0.2, 0.35))
	# 墙面甩溅（拱门左侧，客厅一侧墙面 z=3.12）
	_decal(t[1], Vector3(-6.0, 1.55, 3.12), Vector3(90, 0, 0), Vector3(1.4, 0.16, 1.2))
	_decal(t[1], Vector3(-2.0, 1.35, 3.12), Vector3(90, 0, 180), Vector3(0.8, 0.16, 0.7), 0.7)
	# 拖擦痕（拱门门套）
	_decal(t[4], Vector3(-2.15, 1.05, 3.12), Vector3(90, 0, -70), Vector3(0.5, 0.18, 0.35))
	# 后门附近的滴落痕
	_decal(t[5], Vector3(-1.75, FL, -0.7), Vector3(0, -60, 0), Vector3(0.9, 0.2, 0.45))
	# 鞋印：从血泊经拱门、厨房到后门
	var path := [Vector3(-3.5, FL, 3.55), Vector3(-3.2, FL, 2.7), Vector3(-2.7, FL, 1.6), Vector3(-2.1, FL, 0.4), Vector3(-1.55, FL, -0.9), Vector3(-1.45, FL, -1.5)]
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var step := 0.68
	var dist := 0.25
	var left := true
	while dist < total - 0.1:
		var acc := 0.0
		var pos: Vector3 = path[0]
		var dir := Vector3.FORWARD
		for i in path.size() - 1:
			var seg: float = path[i].distance_to(path[i + 1])
			if acc + seg >= dist:
				var k: float = (dist - acc) / seg
				pos = path[i].lerp(path[i + 1], k)
				dir = (path[i + 1] - path[i]).normalized()
				break
			acc += seg
		var side := Vector3(-dir.z, 0, dir.x) * (0.11 if left else -0.11)
		var yaw := rad_to_deg(atan2(-dir.x, -dir.z))
		var fade := clampf(1.15 - dist / total, 0.15, 1.0)
		_decal(t[2] if left else t[3], pos + side, Vector3(0, yaw, 0), Vector3(0.26, 0.12, 0.32), fade)
		left = not left
		dist += step


func _decal(tex: Dictionary, pos: Vector3, rot_deg: Vector3, size: Vector3, alpha := 1.0) -> void:
	var d := Decal.new()
	d.texture_albedo = tex.albedo
	d.texture_normal = tex.normal
	d.texture_orm = tex.orm
	d.size = size
	d.position = pos
	d.rotation_degrees = rot_deg
	d.albedo_mix = 1.0
	d.modulate = Color(1, 1, 1, alpha)
	d.normal_fade = 0.4
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.cull_mask = 1
	root.add_child(d)


# ------------------------------------------------------------------ 警戒线

func _tape() -> void:
	var tex: Texture2D = await ProcTex.tape_texture(root)
	var mat := Mats.shader_mat("res://shaders/tape.gdshader", {"tex": tex})
	var tb := MeshBuilder.new()
	tb.collide = false
	var stake := Mats.solid(Color(0.12, 0.1, 0.08), 0.6, 0.4)
	var h := 0.95
	var pts := [Vector3(-7.02,1.05,11.0),Vector3(-8.6,h,15.5),Vector3(-8.6,h,21.3),Vector3(-4.6,h,21.3),
			Vector3(.92,h,21.3),Vector3(3.05,h,21.3),Vector3(6.4,h,21.3),Vector3(8.8,h,21.3),
			Vector3(10.7,h,21.3),Vector3(10.7,h,12.),Vector3(7.02,1.1,11.)]
	for i in pts.size():
		var p: Vector3 = pts[i]
		if i != 0 and i != pts.size() - 1:
			tb.collide = true
			tb.cylinder(stake, Vector3(p.x, 0, p.z), 0.014, h + 0.1, 12)
			tb.collide = false
			tb.cylinder(stake, Vector3(p.x, 0, p.z), 0.113, 0.035, 24, Basis.IDENTITY, Color.WHITE, true, true, 0.09)
	for i in pts.size() - 1:
		if i != 4:  # 前院步道保留宽 1.8 米的出入口
			_ribbon(tb, mat, pts[i], pts[i + 1], 0.03)
	# 两截带子缠在柱子上，解开的部分在重力下自然下垂。
	_loose_end(tb,mat,1.012,1.55,1.,.91)
	_loose_end(tb,mat,3.844,1.49,-1.,.56)
	tb.commit(root, "PoliceTape", true)


func _loose_end(tb: MeshBuilder, mat: Material, x: float, y: float, sign_x: float, length: float) -> void:
	var wrap := PackedVector3Array()
	# Rounded porch columns taper from 143 to 127 mm over 2.36 m.
	const WRAP := 36
	for j in WRAP+1:
		var u := float(j)/WRAP
		var a := TAU*(u-.88)
		var radius := .143-.016*(y-.62)/2.36+.004+u*.003
		wrap.append(Vector3(x+sin(a)*radius*sign_x, y-.021*u, 15.562+cos(a)*radius))
	var distance_on_tape := 0.
	var a := wrap[0]
	var cross_a := Vector3.UP * .0375
	for i in range(1,WRAP+33):
		var t := maxf(0.,(i-WRAP)/32.)
		var b_end: Vector3
		var cross_b := Vector3.UP * .0375
		if i <= WRAP:
			b_end = wrap[i]
		else:
			var bend := 1.-exp(-13.*t)
			b_end = wrap[WRAP] + Vector3(sign_x*(.14*bend+.04*sin(t*8.)), -length*t*(.48+.52*bend), .067*bend+.04*sin(10.*t)*t)
			var tangent := (b_end-a).normalized()
			var twist := .65*sin(7.*t)+t*1.4
			var width := (Vector3.RIGHT*sign_x*cos(twist)+Vector3.BACK*sin(twist))
			cross_b = width.slide(tangent).normalized()*.0375
		var finish := distance_on_tape + a.distance_to(b_end)
		var u := distance_on_tape / 1.2
		var v := finish / 1.2
		var pin := maxf(0.,(i-WRAP-1)/32.)*.41
		var lift := maxf(0.,(i-WRAP)/32.)*.41
		tb.quad(mat,a-cross_a,b_end-cross_b,b_end+cross_b,a+cross_a,
				(b_end-a).cross(cross_b).normalized(),Color.WHITE,
				PackedVector2Array([Vector2(u,1),Vector2(v,1),Vector2(v,0),Vector2(u,0)]),
				PackedVector2Array([Vector2(pin,0),Vector2(lift,0),Vector2(lift,0),Vector2(pin,0)]))
		distance_on_tape = finish
		a = b_end
		cross_a = cross_b


func _ribbon(tb: MeshBuilder, mat: Material, a: Vector3, bb: Vector3, sag_k: float) -> void:
	var L := a.distance_to(bb)
	var n := maxi(8, int(L * 4.0))
	var sag := L * sag_k + 0.02
	var dir := (bb - a).normalized()
	var side := Vector3(-dir.z, 0, dir.x).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var w := 0.075
	var rep := 1.2
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var p0 := a.lerp(bb, t0) + Vector3.DOWN * sag * 4.0 * t0 * (1.0 - t0)
		var p1 := a.lerp(bb, t1) + Vector3.DOWN * sag * 4.0 * t1 * (1.0 - t1)
		var tw0 := sin(t0 * 7.0 + a.x) * 0.25
		var tw1 := sin(t1 * 7.0 + a.x) * 0.25
		var up0 := (Vector3.UP * cos(tw0) + side * sin(tw0)) * w * 0.5
		var up1 := (Vector3.UP * cos(tw1) + side * sin(tw1)) * w * 0.5
		var u0 := L * t0 / rep
		var u1 := L * t1 / rep
		tb.quad(mat, p0 - up0, p1 - up1, p1 + up1, p0 + up0, side,
				Color.WHITE,
				PackedVector2Array([Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)]),
				PackedVector2Array([Vector2(t0, 0), Vector2(t1, 0), Vector2(t1, 0), Vector2(t0, 0)]))


# ------------------------------------------------------------------ 证物

func _evidence() -> void:
	var list := [
		[Vector3(-3.25, FL, 3.45), "客厅血泊", "拱门前的木地板上有一大片暗红色积血。靠近厨房的一侧可见零散滴痕。"],
		[Vector3(-2.75, FL, 3.95), "铝制棒球棒", "球棒横在沙发与拱门之间，粗端靠近血泊。握柄上的缠带有磨损。"],
		[Vector3(-5.8, FL, 3.35), "墙面血迹", "拱门左侧的墙面散布着细长血点。右侧门框附近另有一道擦痕。"],
		[Vector3(-5.3, FL, 4.25), "落地相框", "相框正面朝下，周围散有玻璃碎片。背面贴着一张纸条，写着「M. & D. 2019」。"],
		[Vector3(-5.65, FL, 6.10), "扶手椅与落地灯", "墙边的扶手椅向后翻倒，落地灯倒在沙发旁。茶几斜放在地毯上。"],
		[Vector3(-3.62, FL + 0.012, 4.60), "碎屏手机", "屏幕右下角有放射状裂纹。最近一条记录显示，15:12 拨给「M」，通话 47 秒。"],
		[Vector3(-2.35, FL, 1.25), "带血鞋印", "鞋印从客厅拱门延伸到厨房后门。越靠近后门，鞋底花纹越浅。"],
		[Vector3(-1.0, FL, -1.25), "后门碎玻璃", "后门的玻璃破损。门内只有几块碎片，大部分落在门外台阶上。"],
		[Vector3(-3.68, FL + 0.81, 1.15), "两只红酒杯", "两只高脚杯里剩下的红色液体深浅不一。酒瓶旁有一枚软木塞，一把餐椅离开了桌边。"],
		[Vector3(-2.35, FL + 0.9, -1.4), "刀架空位", "刀架上有四把刀，中间空出一格。附近的台面和水槽里都没看到散放的刀具。"],
		[Vector3(3.64, FL, 0.35), "卧室抽屉", "梳妆柜的三只抽屉敞开，衣物散落一地。床头柜上的首饰盒仍合着。"],
	]
	var n := 1
	for e in list:
		var m := EvidenceMarker.new()
		m.position = e[0]
		m.position.y += 0.0025 if n in [7,8,11] else 0.001
		m.rotation.y = deg_to_rad([68, 72, 36, 36, -23, -18, 21, 12, 73, 7, -62][n - 1])
		root.add_child(m)
		m.setup(n, e[1], e[2])
		m.inspected.connect(func(mk: EvidenceMarker): hud.show_evidence(mk.number, mk.title, mk.desc))
		markers.append(m)
		n += 1
	hud.total_evidence = markers.size()
