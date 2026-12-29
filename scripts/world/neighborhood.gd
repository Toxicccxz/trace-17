extends Node3D
## 社区场景：构建黄昏环境与整个街区，然后从云层中下降、一路跟随镜头落到主角眼睛的位置，交还控制权。

const START_POS := Vector3(2.93, 0.0, 24.0)
const START_YAW := 0.0
const START_PITCH := 9.5
const CINE_TIME := 6.35
signal assembled
var staging := false
var _frame_step := .016

const VEGETATION := preload("res://scripts/world/landscape.gd").VEGETATION
var env: Environment
var world_env: WorldEnvironment
var player: Player
var hud: Node
var hero: HeroHouse
var _cellar: Node3D
var _garage: Node3D
var _upper_fixtures:Array[Node3D]=[]
var _upper_lights:Array[Light3D]=[]
var _floor_mode := -1
const UPPER := 32
const LOWER := 64
const MOTOR := 128

var _lens: CameraAttributesPractical
var _meter := 0.304
var _cine := false
var _performance := false
var _cine_t := 0.0
var _shake := FastNoiseLite.new()

const VIEWS := {
	"street": [START_POS,0.0,9.5],
	"lawn": [Vector3(-9.0, 0.0, 17.5), -32.0, -2.0],
	"porch": [Vector3(2.96, 0.5, 15.3), 0.0, -4.0],
	"garage": [Vector3(-1.91,.072,12.63),53.,-10.],
	"foyer": [Vector3(2.05,.50,12.95),-14.,-9.],
	"landing": [Vector3(4.3,3.20,7.38),85.,-6.],
	"master": [Vector3(-.59,3.20,1.16),115.,-10.],
	"upstairs": [Vector3(.25,3.20,9.48),147.,-17.],
	"lower": [Vector3(5.88,-2.2,6.7),24.,-12.],
	"laundry": [Vector3(3.87,-2.2,9.0),160.,-12.],
	"living": [Vector3(3.15, 0.5, 7.39), -55.0, -15.0],
	"kitchen": [Vector3(.52, 0.5, 4.3), 24.0, -10.0],
	"kitchen2": [Vector3(.62, 0.5, 2.45), 60.0, -14.0],
	"hall": [Vector3(1.75, 0.5, 7.2), 0.0, -6.0],
	"bedroom": [Vector3(3.0, 0.5, 1.15), -55.0, -14.0],
	"study": [Vector3(3.55, 0.5, 7.21), -48.0, -12.0],
	"lane": [Vector3(-4.211,.1,16.373),1.,-14.],
	"mudroom": [Vector3(-2.084,.5,4.545),-179.,-36.],
	"backyard": [Vector3(2.0, 0.0, -14.0), 170.0, 2.0],
	"police": [Vector3(-3.0, 0.0, 17.6), 115.0, -4.0],
	"facade": [Vector3(-.6, 0.0, 23.6), -11.0, 9.0],
	"street2": [Vector3(4.0, 0.0, 18.0), 140.0, 0.0],
}


func _physics_process(_d: float) -> void:
	# 高空时雾很淡（能看清整片街区），接近地面时恢复薄雾
	var cam := get_viewport().get_camera_3d()
	if cam and env:
		var alt := cam.global_position.y
		if _cellar and player: _zone(cam.global_position)
		var indoor := 0.0
		if player and player.enabled:
			_focus_lens(_d)
			var eye := cam.global_position
			var edge := minf(5.1-absf(eye.x-1.8),7.9-absf(eye.z-6.0))
			indoor = smoothstep(-.3,.62,edge) * (1.0-smoothstep(5.80,6.2,eye.y))
			# Meter off the window side of the room. Reserve headroom for the
			# lit fabric and glazed surfaces without dimming the street.
			_lens.auto_exposure_scale = _meter * lerpf(.62,.93,indoor)
			env.ssao_intensity = lerpf(1.5,2.28,indoor)
			env.sdfgi_energy = lerpf(.83,.71,indoor)
			if not env.sdfgi_enabled: _indirect_fill(indoor,alt)
		var aerial := smoothstep(2.2,19.,alt)
		if player and not player.enabled:
			# Expose for the roofs before tilting up towards the brighter sky.
			_lens.auto_exposure_scale = _meter * lerpf(.62,.97,aerial)
		env.adjustment_contrast = lerpf(1.062,1.127,aerial)
		sun.directional_shadow_max_distance = clampf(alt*1.87+33.,55.,340.)
		env.fog_density = lerpf(.0012,.00065,aerial)
		env.volumetric_fog_density = lerpf(.004,.00052,aerial)*(1.-.65*indoor)


# Without SDFGI the rooms lose the warm light that comes back off walls and
# floors, and gain bluish sky light through the roof. Trade one for the other.
# Levels are matched to the SDFGI pictures, lower upstairs where lamps are off.
func _indirect_fill(indoor: float, alt: float) -> void:
	var level := lerpf(.022,.0145,smoothstep(3.1,4.2,alt)) / .9
	env.ambient_light_color = Color(level,level*.80,level*.57).linear_to_srgb()
	env.ambient_light_sky_contribution = 1.-.9*indoor


# In Godot 4.8 SDFGI on Vulkan sometimes submits a frame that never completes.
# The game freezes and Windows may reset the graphics driver, most often in the
# back yard. Same fault as github.com/godotengine/godot/issues/126699.
# Run with --sdfgi to test a newer engine.
func _sdfgi_allowed() -> bool:
	if Game.opts.has("nosdfgi"): return false
	return Game.opts.has("sdfgi") or RenderingServer.get_current_rendering_driver_name() != "vulkan"


# Right-click photographs keep the measured surface in focus. Never change the
# interaction ray's length or focus through glass on distant scenery when the
# crosshair has no matching collider.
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
	if not staging and not Game.opts.has("view"):
		Game.cloud_coverage = 1.0
		Game.cloud_speed = 2.0
	if not staging: Game.set_post_strength(.042, .22, .00045)
	_shake.frequency = 0.8
	_build_env()
	# Allocate the view and sky before submitting geometry. Populate the
	# shadow atlas and GI only once their casters exist.
	var warm: Camera3D
	var indirect := env.sdfgi_enabled
	if staging:
		env.sdfgi_enabled = false
		warm = Camera3D.new()
		warm.fov = 46.
		warm.position = Vector3(-14.07,77.66,53.)
		warm.basis = Basis.looking_at(Vector3(1.8,3.10,10.2)-warm.position,Vector3.UP)
		warm.cull_mask = 0
		add_child(warm)
		warm.make_current()
	if Game.opts.has("performance"):
		_set_performance(true)
	hud = preload("res://scripts/ui/scene_hud.gd").new()
	add_child(hud)
	hud.visible = not staging
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	# The static envelope is generated from the same house builder. Hinges,
	# interactions and room lights are always constructed per game.
	var kit: HouseKit
	hero = HeroHouse.new()
	if not Game.opts.has("bake") and not Game.opts.has("rebuild") and ResourceLoader.exists(Game.HOUSE_SCENE):
		add_child((load(Game.HOUSE_SCENE) as PackedScene).instantiate())
		hero.build_doors(self)
	else:
		var hb := MeshBuilder.new()
		hb.bevel = .006
		var hg := MeshBuilder.new()
		kit = HouseKit.new(hb, hg)
		hero.build(self, kit, false)
		hero.build_doors(self)
		hb.commit(self, "HeroHouse", true)
		hg.commit(self, "HeroGlass", false).layers = 8
	_stamp("house")
	if warm: warm.cull_mask = 1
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
		if not kit: kit = HouseKit.new(MeshBuilder.new(), MeshBuilder.new())
		await _district(kit, DISTRICT)
	_stamp("district")
	if staging: await get_tree().process_frame
	await _finish_build(t0,warm,indirect)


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
		for r in [[-4.0, -8.67, 7.6, 8.22], [1.6, 8.0, 7.1, 10.99], [1.5,9.7,4.71,11.91],
				[-3.56,7.9,1.83,18.59], [2.21, 10.4, 3.72, 15.6], [-4.6, -6.1, -3.4, -4.7], [-2.3, -10.1, -0.6, -7.9],
				[-60.0, 15.4, 60.0, 17.08], [-60.0, 18.42, 60.0, 25.58], [-60.0, 26.92, 60.0, 28.6]]:
			grass.exclude(r[0], r[1], r[2], r[3])
		grass.build(block, Rect2(-40.0, -27.0, 80.0, 70.0), Rect2(-22.0, -27.0, 44.0, 52.0))
		await get_tree().process_frame
	if Game.opts.has("bake"):
		for child in block.find_children("*", "Node", true, false):
			if not child.is_queued_for_deletion():
				# Pack meshes once, rather than re-instancing the source glTF over them.
				child.scene_file_path = ""
				child.owner = block
		var packed := PackedScene.new()
		var result := packed.pack(block)
		if result == OK:
			result = ResourceSaver.save(packed,cache_path,ResourceSaver.FLAG_COMPRESS)
		print("[bake] ", cache_path," ",error_string(result))


func _finish_build(t0: int, warm: Camera3D, indirect: bool) -> void:
	var district := get_node("Birchwood") as Node3D
	for vehicle in district.get_children():
		if str(vehicle.name).begins_with("Cars") or vehicle.name == &"ParkedCars":
			vehicle.queue_free()
	# The packed street already contains auto-generated names. New shrubs
	# and tree batches can reuse those names and orphan the original nodes.
	# Keep live planting under a fresh parent with the same local coordinates.
	var vegetation := Node3D.new()
	vegetation.name = "LiveVegetation"
	district.add_child(vegetation)
	await preload("res://scripts/world/landscape.gd").new().build(district, vegetation)
	_stamp("plants")
	await preload("res://scripts/world/season.gd").new().build(self, vegetation)
	district.position.z = 6.0
	_stamp("grass")
	if staging: await get_tree().process_frame
	# 现场
	var scene := CrimeScene.new()
	await scene.build(self, hud)
	_night_lighting()
	_prepare_storeys()
	_stamp("scene")
	if warm:
		# Spread the first full shadow pass, GI buffers and probe captures
		# over separate frames, keeping the same camera until the handoff.
		warm.cull_mask = 0xfffff
		await RenderingServer.frame_post_draw
		env.sdfgi_enabled = indirect and not _performance
		for i in 3: await RenderingServer.frame_post_draw
	# Window fill and practical lamps inside the walls do not need to
	# rasterise garden foliage. Keep sunlight and the yard floodlight intact.
	for lamp in find_children("*", "Light3D", true, false):
		var light := lamp as Light3D
		if not light is DirectionalLight3D and light.global_position.z < 14.1:
			light.shadow_caster_mask &= ~VEGETATION
	for spec in [[Vector3(-1.1,1.75,0.66),Vector3(4.24,2.6,4.94)], [Vector3(.40,1.7,5.45),Vector3(2.60,2.7,4.72)], [Vector3(4.73,1.71,-0.12),Vector3(4.4,2.6,3.42)]]:
		var probe := ReflectionProbe.new()
		probe.position = spec[0]
		probe.size = spec[1]
		probe.box_projection = true
		probe.intensity = 0.58
		probe.enable_shadows = true
		probe.max_distance = 18.0
		add_child(probe)
		if warm: await RenderingServer.frame_post_draw
	# Each front sash reflects the actual trees and opposite homes. Exclude
	# the glass layer and limit each capture to the outside of the opening.
	for x in [-.86,4.40]:
		var glazing := ReflectionProbe.new()
		glazing.name = "FrontPane"
		glazing.position = Vector3(x,4.7,14.169)
		glazing.size = Vector3(4.6 if x<0. else 3.76,2.58,1.71)
		glazing.cull_mask = 3 | VEGETATION
		glazing.max_distance = 47.
		glazing.enable_shadows = true
		glazing.intensity = 1.02
		add_child(glazing)
		if warm: await RenderingServer.frame_post_draw
	# Capture the street from each bonnet. The car itself lives on visual
	# layer 2 so that the cubemap never samples the inside of the bodywork.
	for x in [-14.5,15.5]:
		var street := ReflectionProbe.new()
		street.position = Vector3(x,1.22,25.84)
		street.size = Vector3(10.8,4.4,6.8)
		street.max_distance = 42
		street.cull_mask = 1 | VEGETATION
		street.enable_shadows = true
		street.intensity = 1.0
		add_child(street)
		if warm: await RenderingServer.frame_post_draw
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
	if warm: warm.queue_free()
	if Game.opts.has("inventory") and not OS.has_feature("template"):
		preload("res://tools/arrival_inventory.gd").save()


# Solid slabs mask rooms from the main view. Leave the full stair opening
# unoccluded. Lamp shadow passes also exclude furniture on unrelated floors.
func _prepare_storeys() -> void:
	var house := get_node_or_null("StaticArrival")
	if not house: house=self
	_cellar=house.get_node("LowerFloor")
	_garage=house.get_node("GarageInterior")
	var upper := house.get_node("UpperFloor")
	for pair in [[upper,UPPER],[_cellar,LOWER],[_garage,MOTOR]]:
		for mesh: MeshInstance3D in pair[0].find_children("*","MeshInstance3D",true,false):
			if mesh.layers != 1: continue
			mesh.layers = pair[1]
			if pair[0]==upper and mesh.name != &"UpperJoinery":
				_upper_fixtures.append(mesh)
	for lamp:Light3D in find_children("*","Light3D",true,false):
		if lamp is DirectionalLight3D: continue
		if upper.is_ancestor_of(lamp):
			lamp.shadow_caster_mask &= 1|UPPER
			_upper_lights.append(lamp)
		elif _cellar.is_ancestor_of(lamp):
			lamp.shadow_caster_mask &= 1|LOWER
		elif _garage.is_ancestor_of(lamp):
			lamp.shadow_caster_mask &= 1|MOTOR
		else:
			lamp.shadow_caster_mask &= ~(UPPER|LOWER|MOTOR)
	var slabs := [[-3.14,1.55,-1.76,13.74,3.13],[1.55,6.74,-1.76,9.39,3.13],
		[3.57,6.74,9.39,13.74,3.13],[.88,6.7,-1.72,9.04,.38],
		[2.90,6.7,9.04,13.7,.38],[-3.1,6.7,-1.72,13.73,5.84]]
	for slab in slabs:
		var occ := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size=Vector3(slab[1]-slab[0],.045,slab[3]-slab[2])
		occ.occluder=box
		occ.position=Vector3(.5*(slab[0]+slab[1]),slab[4],.5*(slab[2]+slab[3]))
		add_child(occ)


func _zone(eye:Vector3) -> void:
	var internal := eye.x> -3.33 and eye.x<6.93 and eye.z> -1.9 and eye.z<13.85
	var near_stairs := eye.z>7.55 and eye.x>1.40
	var passage := internal and eye.x< -.86 and eye.z>3.72
	var garage := internal and (passage or eye.z>7.78) and eye.x<1.55
	var cellar := eye.y<1.1 or (internal and near_stairs and eye.y<2.84)
	var garage_door := hero.doors.garage as Door
	var see_garage := garage or garage_door.is_open or absf(garage_door._angle)>.1
	var up := eye.y>2.59 or not internal or near_stairs
	var mode := int(see_garage)+2*int(cellar)+4*int(up)
	if _floor_mode==mode: return
	_floor_mode=mode
	_garage.visible=see_garage
	_cellar.visible=cellar
	for part in _upper_fixtures: part.visible=up
	for lamp in _upper_lights: lamp.visible=up


func _stamp(section: String) -> void:
	if Game.opts.has("meter") or Game.opts.has("inventory"):
		print("[build] ", section, " at ",Time.get_ticks_msec())


## 夜空沿用暮色 HDRI 的云层形状，由 hdri_sky.gdshader 压暗。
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
	sky_mat.set_shader_parameter("night",true)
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
	env.sdfgi_enabled = _sdfgi_allowed()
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
	_meter = ca.auto_exposure_scale
	ca.auto_exposure_speed = 1.47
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
	sun.shadow_normal_bias = 1.18
	sun.shadow_blur = 1.58
	sun.directional_shadow_split_1 = 0.115
	sun.directional_shadow_split_2 = 0.265
	sun.directional_shadow_split_3 = 0.52
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.light_volumetric_fog_energy = 1.0
	# City skyglow outside, practical lights and their indirect bounce inside.
	# Limit gain to keep a dark street from metering like a late afternoon.
	# The moon was two days old and had set. This is faint skyglow only.
	sun.light_color = Color("bcc3d2")
	sun.light_energy = .052
	sun.basis = Basis.looking_at(Vector3(.56,-.53,-.65).normalized(),Vector3.UP)
	sun.light_volumetric_fog_energy = .2
	env.fog_light_color = Color("6b6a70")
	env.fog_light_energy = .068
	env.fog_sun_scatter = .04
	env.glow_intensity = .23
	env.adjustment_saturation = .89
	ca.auto_exposure_speed = 1.94
	ca.auto_exposure_max_sensitivity = 615.
	_meter = .278
	add_child(sun)


func _night_lighting() -> void:
	var street := get_node("Birchwood")
	for l: OmniLight3D in street.find_children("*","OmniLight3D",true,false):
		if absf(l.position.y - 4.45)>.05: continue
		l.light_color = Color("ffc588")
		l.light_energy = 6.7
		l.omni_attenuation = .95
		l.position.y = 4.08
		l.light_specular = .5
		l.light_volumetric_fog_energy = .26
		l.light_size = .19
		l.omni_range = 13.6
		l.distance_fade_enabled = true
		l.distance_fade_begin = 42.
		l.distance_fade_length = 15.
		var glass := MeshInstance3D.new()
		var lens := SphereMesh.new()
		lens.radius = .114
		lens.height = .31
		lens.radial_segments = 10
		lens.rings = 5
		glass.mesh = lens
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.material_override = Mats.solid(Color("ffd6a6"),.43,0.,{"emit":Color("ffcc81"),"energy":5.1})
		glass.position.y = .37
		l.add_child(glass)
	for light: AreaLight3D in find_children("*","AreaLight3D",true,false):
		if absf(light.global_position.y-4.70)<.03:
			light.light_color = Color("9db7de")
			light.light_energy = .11
			light.light_specular = 0.
	for lamp: OmniLight3D in find_children("*","OmniLight3D",true,false):
		if lamp.has_meta("base_energy"): continue
		if lamp.global_position.y<0:
			lamp.light_energy *= 1.23
		elif lamp.global_position.y>3.2 and lamp.global_position.z<14.:
			if lamp.global_position.y>5.38:
				lamp.light_energy *= 2.57
				lamp.light_size = .207
				lamp.light_specular = .082
				lamp.omni_range += 1.0
			else:
				lamp.light_specular = .028
				lamp.light_energy *= 1.04


func _bounds() -> void:
	var body := StaticBody3D.new()
	body.name = "Bounds"
	for spec in [[Vector3(-12.3, 1.5, -1.5), Vector3(0.5, 3, 52)], [Vector3(12.3, 1.5, -1.5), Vector3(0.5, 3, 52)],
			[Vector3(0, 1.5, -27.4), Vector3(25, 3, 0.5)], [Vector3(0, 1.5, 24.55), Vector3(25, 3, 0.4)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = spec[1]
		cs.shape = bs
		cs.position = spec[0]
		body.add_child(cs)
	add_child(body)


func view_pose(view: String) -> Array:
	var v: Array = VIEWS[view]
	match view:
		"garage": v=[Vector3(-.98,.072,8.74),-168.,-10.]
		"foyer": v=[Vector3(3.50,.5,13.08),-27.,-12.]
		"lower": v=[Vector3(1.67,-2.20,6.76),-20.,-11.]
		"living": v=[Vector3(3.15,.5,7.39),-55.,-15.]
		"study": v=[Vector3(-1.38,3.2,10.40),163.,-14.]
		"landing": v=[Vector3(5.35,3.2,9.51),125.,-12.]
		"upstairs": v=[Vector3(-.36,3.2,9.30),-157.,-18.]
		"backyard": v=[Vector3(-.724,.041,-10.021),-177.,-6.]
		"master": v=[Vector3(-.12,3.2,2.92),52.,-14.]
		"laundry": v=[Vector3(4.25,-2.2,8.95),173.,-9.]
	return v


func _spawn_player() -> void:
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.hud = hud
	hud.bind(player)
	_schedule_test_input()
	var view := String(Game.opts.get("view", ""))
	if view != "" and VIEWS.has(view):
		var v := view_pose(view)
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
	if staging:
		player.cam.top_level = true
		_align_camera(0.)
		hud.sound.set_process(false)
		assembled.emit()
		return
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

func start_arrival() -> void:
	staging = false
	hud.visible = true
	hud.sound.set_process(true)
	Game.set_post_strength(.042,.22,.00045)
	_start_cinematic()


func _start_cinematic() -> void:
	player.enabled = false
	if not player.cam.top_level:
		await get_tree().physics_frame
		await get_tree().physics_frame
	if Game.opts.has("skip_flight"):
		_end_cinematic()
		return
	player.cam.top_level = true
	_cine = true
	_cine_t = float(Game.opts.get("cine_t", "0"))
	_align_camera(_cine_t / CINE_TIME)


# Altitude and ground translation lose velocity at different rates. The
# lens tilts up as it levels out, with no separate cut at street height.
func _align_camera(u: float) -> void:
	var t := clampf(1.-u,0.,1.)
	var eye := player.head.global_position
	var p := eye + Vector3(-16.*pow(t,2.14), 76.*pow(t,2.86), 29.*pow(t,2.05))
	var focus := Vector3(1.8,3.10,10.2).lerp(eye + Vector3.FORWARD*11.0, smoothstep(.26,.87,u))
	var basis := Basis.looking_at(focus-p,Vector3.UP)
	var settle := smoothstep(.70,1.,u)
	var clock := Time.get_ticks_msec()*.001
	var shake := Vector3(_shake.get_noise_1d(clock*5.),_shake.get_noise_1d(clock*5.+105.),0.)
	basis *= Basis.from_euler(shake*.0021*(1.-settle))
	basis = basis.slerp(player.head.global_basis.orthonormalized(),settle)
	player.cam.global_transform = Transform3D(basis,p)
	player.cam.fov = lerpf(46.,58.,smoothstep(.11,.94,u))
	player.cam.near = lerpf(.04,.28,smoothstep(4.,45.,p.y))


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
	env.sdfgi_enabled = not on and _sdfgi_allowed()
	env.volumetric_fog_enabled = not on and not Game.opts.has("novfog")
	env.ambient_light_energy = 0.53 if on else 1.0
	# 没有 SDFGI 遮挡时，天空反射会穿过屋顶，把室内地板照得发白。
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if on else Environment.REFLECTION_SOURCE_SKY
	if hud: hud.toast("流畅模式   /   F2 恢复原画质" if on else "已恢复原画质")


func _unhandled_input(event: InputEvent) -> void:
	if staging: return
	if event.is_action_pressed("performance"):
		_set_performance(not _performance)
	elif not player or _cine:
		if event.is_action_pressed("skip"):
			Game.opts["skip_flight"] = "1"
			if _cine: _end_cinematic()


func _process(delta: float) -> void:
	if not _cine:
		return
	if Game.opts.get("view", "") == "aerial": return
	# Follow real frame pacing but never jump the camera by a catch-up tick.
	_frame_step = lerpf(_frame_step, minf(delta,.052),.4)
	_cine_t += _frame_step
	Game.cloud_coverage = 1.0 - smoothstep(.0,1.02,_cine_t)
	Game.cloud_speed = 1.1
	var u := minf(1., _cine_t / CINE_TIME)
	_align_camera(u)
	if u >= 1.0: _end_cinematic()


func _trim_horizon() -> void:
	for part in get_tree().get_nodes_in_group("horizon"):
		part.visible = false


func _end_cinematic() -> void:
	_trim_horizon()
	_cine = false
	player.cam.fov = 58.0
	player.cam.near = .04
	player.cam.top_level = false
	player.cam.transform = Transform3D.IDENTITY
	player.enabled = true
	Game.cloud_coverage = 0.0
	Game.cloud_speed = 0.0
	if not Game.opts.has("shots") and not Game.opts.has("walkthrough") and not Game.opts.has("lookbook"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.set_ingame(true)
	hud.play_caption()
