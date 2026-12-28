extends Node3D
## 社区场景：构建黄昏环境与整个街区，然后从云层中下降、一路跟随镜头落到主角眼睛的位置，交还控制权。

const START_POS := Vector3(-1.0, 0.0, 18.0)
const START_YAW := 0.0
const START_PITCH := 0.0
const CINE_TIME := 10.0

var env: Environment
var world_env: WorldEnvironment
var player: Player
var hud: Node
var hero: HeroHouse

var _lens: CameraAttributesPractical
var _cine := false
var _performance := false
var _cine_t := 0.0
var _p := []
var _end_xf: Transform3D
var _focus0 := Vector3(0, 0, 6)
var _shake := FastNoiseLite.new()

const VIEWS := {
	"street": [Vector3(-1.0, 0.0, 16.4), 0.0, -3.0],
	"lawn": [Vector3(-9.0, 0.0, 17.5), -32.0, -2.0],
	"porch": [Vector3(-1.0, 0.5, 9.3), 0.0, -4.0],
	"living": [Vector3(-0.6, 0.5, 6.4), 62.0, -14.0],
	"blood": [Vector3(-2.2, 0.5, 5.0), 55.0, -38.0],
	"kitchen": [Vector3(-3.6, 0.5, 6.2), 4.0, -10.0],
	"kitchen2": [Vector3(-5.6, 0.5, 2.6), -125.0, -14.0],
	"hall": [Vector3(1.75, 0.5, 7.2), 0.0, -6.0],
	"bedroom": [Vector3(3.0, 0.5, 1.15), -55.0, -14.0],
	"study": [Vector3(3.0, 0.5, 7.4), -48.0, -12.0],
	"backyard": [Vector3(2.0, 0.0, -14.0), 170.0, 2.0],
	"police": [Vector3(-3.0, 0.0, 17.6), 115.0, -4.0],
	"facade": [Vector3(1.8, 0.0, 13.0), 0.0, 2.0],
	"street2": [Vector3(4.0, 0.0, 18.0), 140.0, 0.0],
}


func _physics_process(_d: float) -> void:
	# 高空时雾很淡（能看清整片街区），接近地面时恢复黄昏的薄雾
	var cam := get_viewport().get_camera_3d()
	if cam and env:
		var alt := cam.global_position.y
		if player and player.enabled: _focus_lens(_d)
		sun.directional_shadow_max_distance = clampf(alt * 2.5 + 36.0, 55, 650)
		env.fog_density = lerpf(0.0016, 0.0012, smoothstep(260.0, 25.0, alt))
		env.volumetric_fog_density = lerpf(0.0, 0.004, smoothstep(120.0, 20.0, alt))


# Right-click photographs keep the measured surface and the whole evidence
# marker in focus. Never change the interaction ray's length or focus through
# glass on distant scenery when the crosshair has no matching collider.
func _focus_lens(delta: float) -> void:
	var ray := player.ray
	var active := player.zooming and not _performance and ray.is_colliding()
	var weight := 0.0
	if active:
		var d := ray.global_position.distance_to(ray.get_collision_point())
		var t := 1.0 - exp(-delta * 11.0) if _lens.dof_blur_far_enabled else 1.0
		_lens.dof_blur_far_distance = lerpf(_lens.dof_blur_far_distance,d+.46,t)
		_lens.dof_blur_far_transition = clampf(d*1.28,1.1,3.2)
		weight = clampf(.021*pow(player.focal_mm/54.0,1.45)/maxf(d,.8),.009,.052)
	_lens.dof_blur_amount = lerpf(_lens.dof_blur_amount,weight,1.0-exp(-delta*13.0))
	_lens.dof_blur_far_enabled = _lens.dof_blur_amount > .001


func _ready() -> void:
	if not Game.opts.has("view"):
		Game.cloud_coverage = 1.0
		Game.cloud_speed = 2.0
	Game.set_post_strength(0.009, 0.16, 0.00017)
	_shake.frequency = 0.8
	_build_env()
	if Game.opts.has("performance"):
		_set_performance(true)
	hud = preload("res://scripts/ui/scene_hud.gd").new()
	add_child(hud)
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	# 建筑：案发住宅（独立网格，含室内与碰撞）
	var hb := MeshBuilder.new()
	hb.bevel = 0.006
	var hg := MeshBuilder.new()
	var kit := HouseKit.new(hb, hg)
	hero = HeroHouse.new()
	hero.build(self, kit)
	hb.commit(self, "HeroHouse", true)
	hg.commit(self, "HeroGlass", false)
	await get_tree().process_frame
	# 街区烘焙为独立场景，现场本身仍保持可交互。
	const DISTRICT := "res://scenes/birchwood.scn"
	if not Game.opts.has("bake") and ResourceLoader.exists(DISTRICT) and not Game.opts.has("nograss"):
		while ResourceLoader.load_threaded_get_status(DISTRICT) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		var packed: PackedScene
		if ResourceLoader.load_threaded_get_status(DISTRICT) == ResourceLoader.THREAD_LOAD_LOADED:
			packed = ResourceLoader.load_threaded_get(DISTRICT)
		else:
			packed = load(DISTRICT)
		add_child(packed.instantiate())
	else:
		await _district(kit, DISTRICT)
	await _finish_build(t0)


func _district(kit: HouseKit, cache_path: String) -> void:
	var block := Node3D.new()
	block.name = "Birchwood"
	add_child(block)
	kit.b = MeshBuilder.new()
	kit.g = MeshBuilder.new()
	kit.g.collide = false
	var suburb := Suburb.new()
	await get_tree().process_frame
	await suburb.build(block, kit)
	if not kit.b.is_empty(): kit.b.commit(block, "Neighbors", true)
	if not kit.g.is_empty(): kit.g.commit(block, "NeighborWindows", false)
	(suburb.leaves as StandardMaterial3D).albedo_texture = await ProcTex.leaf_texture(self)
	await get_tree().process_frame
	# 3D 草地（玩家活动区域附近）
	if not Game.opts.has("nograss"):
		var grass := GrassField.new()
		grass.no_grass = suburb.no_grass
		for r in [[-7.6, -2.6, 7.6, 9.4], [-2.8, 8.0, 0.8, 10.7], [-1.7, 10.4, -0.3, 15.6], [7.3, -1.3, 10.7, 18.6],
				[-8.2, -0.1, -7.0, 1.3], [-2.3, -3.0, -0.6, -1.9], [10.5, 15.2, 11.6, 17.1],
				[-60.0, 15.4, 60.0, 17.08], [-60.0, 18.42, 60.0, 25.58], [-60.0, 26.92, 60.0, 28.6]]:
			grass.exclude(r[0], r[1], r[2], r[3])
		grass.build(block, Rect2(-40.0, -27.0, 80.0, 70.0), Rect2(-22.0, -27.0, 44.0, 52.0))
		await get_tree().process_frame
	if Game.opts.has("bake"):
		for child in block.find_children("*", "Node", true, false):
			if not child.is_queued_for_deletion():
				child.owner = block
		var packed := PackedScene.new()
		var result := packed.pack(block)
		if result == OK:
			result = ResourceSaver.save(packed,cache_path,ResourceSaver.FLAG_COMPRESS)
		print("[bake] ", cache_path," ",error_string(result))


func _finish_build(t0: int) -> void:
	for vehicle in get_node("Birchwood").get_children():
		if str(vehicle.name).begins_with("Cars") or vehicle.name == &"ParkedCars":
			vehicle.queue_free()
	preload("res://scripts/world/landscape.gd").new().build(get_node("Birchwood"))
	preload("res://scripts/world/season.gd").new().build(self)
	# 现场
	var scene := CrimeScene.new()
	await scene.build(self, hud)
	for spec in [[Vector3(-3.76,1.75,0.71),Vector3(7.9,2.6,4.95)], [Vector3(-3.05,1.7,5.3),Vector3(8.05,2.7,4.81)], [Vector3(4.73,1.71,-0.12),Vector3(4.4,2.6,3.42)]]:
		var probe := ReflectionProbe.new()
		probe.position = spec[0]
		probe.size = spec[1]
		probe.box_projection = true
		probe.intensity = 0.79
		probe.max_distance = 18.0
		add_child(probe)
	# Capture the street from each bonnet. The car itself lives on visual
	# layer 2 so that the cubemap never samples the inside of the bodywork.
	for x in [-14.5,15.5]:
		var street := ReflectionProbe.new()
		street.position = Vector3(x,1.22,19.84)
		street.size = Vector3(10.8,4.4,6.8)
		street.max_distance = 42
		street.cull_mask = 1
		street.enable_shadows = true
		street.intensity = 1.0
		add_child(street)
	print("[build] 场景生成完成 ", Time.get_ticks_msec() - t0, " ms")
	_bounds()
	if Game.opts.has("noshadows"):
		for l in find_children("*", "Light3D", true, false):
			if not (l is DirectionalLight3D):
				(l as Light3D).shadow_enabled = false
	if Game.opts.has("nodirshadow"):
		for l in find_children("*", "DirectionalLight3D", true, false):
			(l as Light3D).shadow_enabled = false
	# 远处街块在地面视线以外，移出后不再参与近景绘制。
	if Game.opts.has("view") and Game.opts.view != "aerial":
		_trim_horizon()
	if Game.opts.has("stats"):
		var lights := find_children("*", "Light3D", true, false)
		var shadowed := lights.filter(func(l): return l.shadow_enabled)
		print("[stats] lights=", lights.size(), " shadowed=", shadowed.size())
	_spawn_player()


## 傍晚斜阳（约 16:45）：HDRI 天空中的太阳高度 9.3°，方向光与之精确对齐。
const HDRI := "res://assets/hdri/evening_road_01_puresky_4k.hdr"
const HDRI_SUN_AZ := 38.84    # 全景图中太阳的方位角
const HDRI_SUN_EL := 9.3      # 太阳高度角
const SUN_WORLD_AZ := -146.5  # 希望太阳在世界中的方位（从街道左前方斜照房屋正面）

var sun: DirectionalLight3D


func _build_env() -> void:
	var want_az := float(Game.opts.get("sunaz", str(SUN_WORLD_AZ)))
	var yaw := deg_to_rad(HDRI_SUN_AZ - want_az)
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/hdri_sky.gdshader")
	sky_mat.set_shader_parameter("pano", load(HDRI))
	sky_mat.set_shader_parameter("energy", float(Game.opts.get("skyenergy", "1.34")))
	sky_mat.set_shader_parameter("yaw", yaw)
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = float(Game.opts.get("exposure", "1.32"))
	env.ssao_enabled = true
	env.ssao_radius = 0.48
	env.ssao_intensity = 1.5
	env.ssao_power = 1.14
	env.ssao_detail = 0.92
	env.ssil_enabled = true
	env.ssil_radius = 2.1
	env.ssil_intensity = 0.87
	env.ssr_enabled = true
	env.ssr_max_steps = 56
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.25
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.105
	env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.sdfgi_bounce_feedback = 0.51
	env.sdfgi_energy = 0.83
	env.glow_enabled = true
	env.glow_intensity = 0.19
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.3
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.62, 0.66, 0.74)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.35
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.7
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.004
	env.volumetric_fog_albedo = Color(0.95, 0.95, 0.95)
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 60.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_gi_inject = 0.3
	env.volumetric_fog_ambient_inject = 0.05
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.062
	env.adjustment_saturation = 0.96
	# 调试开关
	if Game.opts.has("nosdfgi"):
		env.sdfgi_enabled = false
	if Game.opts.has("nossil"):
		env.ssil_enabled = false
	if Game.opts.has("nossr"):
		env.ssr_enabled = false
	if Game.opts.has("novfog"):
		env.volumetric_fog_enabled = false
	world_env = WorldEnvironment.new()
	world_env.environment = env
	var ca := CameraAttributesPractical.new()
	ca.dof_blur_amount = 0.0
	_lens = ca
	ca.auto_exposure_enabled = not Game.opts.has("noautoexp")
	ca.auto_exposure_scale = float(Game.opts.get("aescale", "0.304"))
	ca.auto_exposure_speed = 1.36
	ca.auto_exposure_min_sensitivity = 50.0
	ca.auto_exposure_max_sensitivity = 1320.0
	world_env.camera_attributes = ca
	add_child(world_env)
	# 太阳
	var el := deg_to_rad(HDRI_SUN_EL)
	var az := deg_to_rad(want_az)
	var to_sun := Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az))
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.basis = Basis.looking_at(-to_sun, Vector3.UP)
	sun.light_color = Color(1.0, 0.862, 0.701)
	sun.light_energy = float(Game.opts.get("sunenergy", "3.68"))
	# PCF preserves the blind and door shadows without distant soft-shadow bleed.
	sun.light_angular_distance = 0.0
	sun.directional_shadow_pancake_size = 65.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.056
	sun.shadow_normal_bias = 1.78
	sun.shadow_blur = 1.93
	sun.directional_shadow_split_1 = 0.115
	sun.directional_shadow_split_2 = 0.265
	sun.directional_shadow_split_3 = 0.52
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)


func _bounds() -> void:
	var body := StaticBody3D.new()
	body.name = "Bounds"
	for spec in [[Vector3(-12.3, 1.5, -4.5), Vector3(0.5, 3, 46)], [Vector3(12.3, 1.5, -4.5), Vector3(0.5, 3, 46)],
			[Vector3(0, 1.5, -27.4), Vector3(25, 3, 0.5)], [Vector3(0, 1.5, 18.55), Vector3(25, 3, 0.4)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = spec[1]
		cs.shape = bs
		cs.position = spec[0]
		body.add_child(cs)
	add_child(body)


func _spawn_player() -> void:
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.hud = hud
	hud.bind(player)
	_schedule_test_input()
	var view := String(Game.opts.get("view", ""))
	if view != "" and VIEWS.has(view):
		var v: Array = VIEWS[view]
		player.global_position = Game.opt_vec("pos", v[0])
		var look := Game.opt_vec("look", Vector3(v[1], v[2], 0))
		player.set_look(look.x, look.y)
		player.enabled = true
		player.flashlight.visible = Game.opts.has("flash")
		Game.cloud_coverage = 0.0
		hud.set_ingame(true)
		if view != "aerial" and not Game.opts.has("shots") and not Game.opts.has("walkthrough") and not Game.opts.has("lookbook"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	player.global_position = START_POS
	player.set_look(START_YAW, START_PITCH)
	if view == "aerial":
		Game.cloud_coverage = 0.0
	_start_cinematic()


## 自动化测试输入（时间为程序启动后的绝对秒数）：
##   --act=15,20        在这些时刻按下交互键
##   --walk=16,2.5      从 16 秒开始按住前进 2.5 秒
##   --turn=18,90       在 18 秒时向左转 90 度
func _schedule_test_input() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if Game.opts.has("act"):
		for t in String(Game.opts["act"]).split(","):
			get_tree().create_timer(maxf(0.05, float(t) - now)).timeout.connect(func():
				if player._target and is_instance_valid(player._target):
					print("[test] interact -> ", player._target.get_prompt())
					player._target.interact(player)
				else:
					print("[test] interact -> (nothing under crosshair)"))
	if Game.opts.has("walk"):
		var w: PackedStringArray = String(Game.opts["walk"]).split(",")
		get_tree().create_timer(maxf(0.05, float(w[0]) - now)).timeout.connect(func(): Input.action_press("move_forward"))
		get_tree().create_timer(maxf(0.1, float(w[0]) + float(w[1]) - now)).timeout.connect(func():
			Input.action_release("move_forward")
			print("[test] walked to ", player.global_position))
	if Game.opts.has("turn"):
		var tr: PackedStringArray = String(Game.opts["turn"]).split(",")
		get_tree().create_timer(maxf(0.05, float(tr[0]) - now)).timeout.connect(func(): player.yaw += deg_to_rad(float(tr[1])))


# ------------------------------------------------------------------ 下降镜头

func _start_cinematic() -> void:
	player.enabled = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	_end_xf = player.head.global_transform
	if Game.opts.has("skip_flight"):
		_end_cinematic()
		return
	var p3 := _end_xf.origin
	_p = [p3 + Vector3(-117, 350, 144), p3 + Vector3(-65, 125, 112), p3 + Vector3(-3, 12.5, 23), p3]
	player.cam.top_level = true
	_cine = true
	_cine_t = float(Game.opts.get("cine_t", "0"))
	if Game.opts.has("view") and Game.opts["view"] == "aerial":
		_cine_t = 0.0
	player.cam.global_transform = Transform3D(Basis.looking_at(_focus0 - _p[0], Vector3.UP), _p[0])


func _bezier(t: float) -> Vector3:
	var u := 1.0 - t
	return _p[0] * u * u * u + _p[1] * 3.0 * u * u * t + _p[2] * 3.0 * u * t * t + _p[3] * t * t * t


func _set_performance(on: bool) -> void:
	_performance = on
	var vp := get_viewport()
	# 仅缩放 3D 渲染，保持字幕和相册分辨率不变。
	if on:
		vp.use_taa = false
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		vp.scaling_3d_scale = 0.72
	else:
		vp.scaling_3d_scale = 1.0
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.use_taa = true
	env.ssil_enabled = not on and not Game.opts.has("nossil")
	env.ssr_enabled = not on and not Game.opts.has("nossr")
	env.sdfgi_enabled = not on and not Game.opts.has("nosdfgi")
	env.volumetric_fog_enabled = not on and not Game.opts.has("novfog")
	env.ambient_light_energy = 0.53 if on else 1.0
	# 没有 SDFGI 遮挡时，天空反射会穿过屋顶，把室内地板和血迹照得发白。
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if on else Environment.REFLECTION_SOURCE_SKY
	if hud: hud.toast("流畅模式   /   F2 恢复原画质" if on else "已恢复原画质")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("performance"):
		_set_performance(not _performance)
	elif not player or _cine:
		if event.is_action_pressed("skip"):
			Game.opts["skip_flight"] = "1"
			if _cine: _end_cinematic()


func _process(delta: float) -> void:
	if not _cine:
		return
	if Game.opts.get("view", "") == "aerial":
		var xf := Transform3D(Basis.looking_at(_focus0 - _p[0], Vector3.UP), _p[0])
		player.cam.global_transform = xf
		return
	_cine_t += minf(delta, 0.09)
	Game.cloud_coverage = 1.0 - smoothstep(0.1, 2.8, _cine_t)
	Game.cloud_speed = lerpf(2.0, 0.4, 1.0 - Game.cloud_coverage)
	var u := clampf(_cine_t / CINE_TIME, 0.0, 1.0)
	# 先快后慢：从云中冲出，最后轻轻落到眼睛的高度
	var e := 1.0 - pow(1.0 - u, 2.15)
	e = lerpf(e, u * u * (3.0 - 2.0 * u), 0.25)
	var pos := _bezier(e)
	var focus_end := _end_xf.origin - _end_xf.basis.z * 12.0
	var focus := _focus0.lerp(focus_end, smoothstep(0.45, 0.95, u))
	var basis := Basis.looking_at(focus - pos, Vector3.UP)
	var k := smoothstep(0.72, 1.0, u)
	basis = basis.slerp(_end_xf.basis.orthonormalized(), k)
	# 手持摄影机般的轻微晃动（接近地面时更明显）
	var alt := clampf(pos.y / 60.0, 0.0, 1.0)
	var amp := lerpf(0.004, 0.0015, alt) * (1.0 - k * 0.6)
	var t := Time.get_ticks_msec() / 1000.0
	basis = basis * Basis.from_euler(Vector3(_shake.get_noise_1d(t * 20.0) * amp, _shake.get_noise_1d(t * 20.0 + 100.0) * amp, 0))
	player.cam.fov = lerpf(42.0, 58.0, smoothstep(0.25, 0.92, u))
	player.cam.global_transform = Transform3D(basis, pos)
	if u >= 1.0:
		_end_cinematic()


func _trim_horizon() -> void:
	for part in get_tree().get_nodes_in_group("horizon"):
		part.visible = false


func _end_cinematic() -> void:
	_trim_horizon()
	_cine = false
	player.cam.fov = 58.0
	player.cam.top_level = false
	player.cam.transform = Transform3D.IDENTITY
	player.enabled = true
	Game.cloud_coverage = 0.0
	Game.cloud_speed = 0.0
	if not Game.opts.has("shots") and not Game.opts.has("walkthrough") and not Game.opts.has("lookbook"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.set_ingame(true)
	hud.play_caption()
