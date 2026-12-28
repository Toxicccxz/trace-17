extends Node3D
## 开场：地球 → 点击标记 → 类 Google Earth 的居中、拉近、倾斜飞入 → 穿云转场到社区。
## 单位：1 = 1000 km。

const R := 6.371
const TARGET_LAT := 43.855372
const TARGET_LON := -79.298963
# 11 月初太阳直射点约在南纬 15.5°；经度取目标以西约 64°，使目标仍有约 9° 的低角度阳光
const SUN_LAT := -15.5
const SUN_LON := TARGET_LON - 60.0

const START_LAT := 20.0
const START_LON := -112.0
const START_RANGE := 16500.0 # km
const AMBER := Color("edb965")
const PAPER := Color("f5f0e6")
const FAINT := Color("b7bec3")
const END_RANGE := 1.36
const FLIGHT_TIME := 10.65
const ArrivalLoader := preload("res://scripts/globe/arrival_loader.gd")
var _destination: Node3D
var _orbit: SubViewport
var _ready_to_land := false
var _historical := true
var _date: Label
var _mode: Label
var _disclosure: Label
var _choice: Label
var _step := .016
var _loader := ArrivalLoader.new()
const CaseMarker := preload("res://scripts/globe/case_marker.gd")

var cam: Camera3D
var earth_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var atmo_mat: ShaderMaterial
var sun_dir: Vector3

var marker: CaseMarker
var hud_root: Control
var alt_label: Label
var coord_label: Label
var cover: Control
var strip: Control
var log_label: Label
var time_label: Label
var _offset := 1.0
var _skip_clock := 0.0
var _skipping := false
var look_dir: Vector3
var range_km := START_RANGE
var tilt := 0.0
var heading := 0.0
var state := "idle"
var flight_t := 0.0
var _f0_dir: Vector3
var _f0_range := 0.0
var _t := 0.0
var _cloud_off := 0.0


static func ll_dir(lat_deg: float, lon_deg: float) -> Vector3:
	var la := deg_to_rad(lat_deg)
	var lo := deg_to_rad(lon_deg)
	return Vector3(cos(la) * sin(lo), sin(la), cos(la) * cos(lo))


static func dir_ll(d: Vector3) -> Vector2:
	return Vector2(rad_to_deg(asin(clampf(d.y, -1.0, 1.0))), rad_to_deg(atan2(d.x, d.z)))


func _ready() -> void:
	if Game.opts.has("view"):
		set_process(false)
		return
	sun_dir = ll_dir(SUN_LAT, SUN_LON)
	look_dir = ll_dir(START_LAT, START_LON)
	Game.cloud_coverage = 0.0
	Game.cloud_speed = 0.0
	Game.set_post_strength(.009, .16, .00017)
	Game.set_cloud_tint(Color(.876,.852,.79),Color(.45,.496,.55))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_historical = Game.reconstruction
	_build_world()
	_build_hud()
	_present_mode()
	_update_camera()
	_update_hud()
	_prepare.call_deferred()
	if Game.opts.has("autoclick"):
		get_tree().create_timer(float(Game.opts["autoclick"])).timeout.connect(_start_flight)


func _prepare() -> void:
	# While the orbit is on screen the main viewport can build and warm
	# the actual playable scene. Never block at the end of the map shot.
	_ready_to_land = false
	if is_instance_valid(_destination):
		_destination.queue_free()
		_destination = null
		# Allow queued GPU frees to retire before allocating a replacement.
		for i in 4: await RenderingServer.frame_post_draw
	Game.reconstruction = _historical
	Game.assembling = true
	_destination = await _loader.prepare(get_tree())
	Game.assembling = false
	if not _destination:
		marker.preparing = false
		marker.mouse_filter = Control.MOUSE_FILTER_STOP
		state = "idle"
		return
	# Compile first-use pipelines and capture the reflection probes behind
	# the map. The camera is already at the beginning of its local path.
	for i in 52:
		await RenderingServer.frame_post_draw
		if _historical != Game.reconstruction or (_skipping and i >= 8): break
	# Mode selection is independent of the scene currently being assembled.
	# Wait for its coroutines before replacing it, even on repeated presses.
	if _historical != Game.reconstruction:
		_prepare.call_deferred()
		return
	_ready_to_land = true
	if state == "preparing": _launch()
	if Game.opts.has("meter"): print("[build] live at ",Time.get_ticks_msec())


func _transfer() -> void:
	state = "leaving"
	Game.cloud_coverage = 1.
	get_tree().current_scene = _destination
	_destination.call("start_arrival")
	queue_free()


func _sync_size() -> void:
	_orbit.size = Vector2i(get_viewport().get_visible_rect().size).max(Vector2i(2,2))


func _build_world() -> void:
	_orbit = SubViewport.new()
	_orbit.own_world_3d = true
	_orbit.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_orbit.use_debanding = true
	add_child(_orbit)
	_sync_size()
	get_viewport().size_changed.connect(_sync_size)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var surface := TextureRect.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.texture = _orbit.get_texture()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/space_sky.gdshader")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	var we := WorldEnvironment.new()
	we.environment = env
	_orbit.add_child(we)

	cam = Camera3D.new()
	cam.fov = 36.0
	cam.near = 0.01
	cam.far = 400.0
	_orbit.add_child(cam)
	cam.make_current()

	var cloud_tex: Texture2D = load("res://assets/earth/earth_clouds.jpg")

	var earth := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = R
	sm.height = R * 2.0
	sm.radial_segments = 384
	sm.rings = 192
	earth.mesh = sm
	earth_mat = ShaderMaterial.new()
	earth_mat.shader = load("res://shaders/earth.gdshader")
	earth_mat.set_shader_parameter("day_tex", load("res://assets/earth/earth_day.jpg"))
	earth_mat.set_shader_parameter("night_tex", load("res://assets/earth/earth_night.jpg"))
	earth_mat.set_shader_parameter("cloud_tex", cloud_tex)
	for level in [8,10,12,14,16]:
		earth_mat.set_shader_parameter("markham_%d" % level,load("res://assets/earth/markham_%d.jpg" % level))
	earth_mat.set_shader_parameter("sun_dir", sun_dir)
	earth_mat.set_shader_parameter("target_dir", ll_dir(TARGET_LAT, TARGET_LON))
	earth.material_override = earth_mat
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orbit.add_child(earth)

	var clouds := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = R * 1.0035
	cm.height = cm.radius * 2.0
	cm.radial_segments = 256
	cm.rings = 128
	clouds.mesh = cm
	cloud_mat = ShaderMaterial.new()
	cloud_mat.shader = load("res://shaders/earth_clouds.gdshader")
	cloud_mat.set_shader_parameter("cloud_tex", cloud_tex)
	cloud_mat.set_shader_parameter("sun_dir", sun_dir)
	cloud_mat.set_shader_parameter("opacity", 0.85)
	clouds.material_override = cloud_mat
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orbit.add_child(clouds)

	var atmo := MeshInstance3D.new()
	var am := SphereMesh.new()
	am.radius = 6.53
	am.height = am.radius * 2.0
	am.radial_segments = 128
	am.rings = 64
	atmo.mesh = am
	atmo_mat = ShaderMaterial.new()
	atmo_mat.shader = load("res://shaders/atmosphere.gdshader")
	atmo_mat.set_shader_parameter("sun_dir", sun_dir)
	atmo_mat.set_shader_parameter("planet_r", R)
	atmo_mat.set_shader_parameter("atmo_r", 6.53)
	atmo.material_override = atmo_mat
	atmo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orbit.add_child(atmo)


func _group(parent: Node) -> Control:
	var group := Control.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(group)
	group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return group


func _text(group: Control, caption: String, px: int, ink: Color, anchor: Vector2, offset: Vector2, mono := false) -> Label:
	var l := Game.label(caption, px, ink, mono)
	group.add_child(l)
	l.anchor_left = anchor.x
	l.anchor_right = anchor.x
	l.anchor_top = anchor.y
	l.anchor_bottom = anchor.y
	l.position = group.size * anchor + offset
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN if anchor.x == 1.0 else Control.GROW_DIRECTION_END
	l.reset_size()
	return l


func _rule(group: Control, ink: Color, anchor: Vector2, offset: Vector2, extent: Vector2) -> void:
	var bar := ColorRect.new()
	bar.color = ink
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(bar)
	bar.anchor_left = anchor.x
	bar.anchor_right = anchor.x
	bar.anchor_top = anchor.y
	bar.anchor_bottom = anchor.y
	bar.position = group.size * anchor + offset
	bar.size = extent


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud_root = _group(layer)
	cover = _group(hud_root)
	const EDGE := 112.0
	const TOP := Vector2(0, 0)
	const MIDDLE := Vector2(0, 0.5)
	const BOTTOM := Vector2(0, 1)
	var title_font := SystemFont.new()
	title_font.font_names = PackedStringArray(["SimSun", "Songti SC", "Noto Serif CJK SC", "Microsoft YaHei"])
	title_font.hinting = TextServer.HINTING_LIGHT
	_rule(cover, AMBER, TOP, Vector2(EDGE, 91), Vector2(43, 2))
	_text(cover, "ON–017", 22, AMBER, TOP, Vector2(EDGE + 60, 78), true)
	_mode = _text(cover, "", 19, PAPER, TOP, Vector2(EDGE + 161, 78))

	_text(cover, "T R A C E   1 7", 23, AMBER, MIDDLE, Vector2(EDGE, -168), true)
	var title := _text(cover, "余 光", 137, PAPER, MIDDLE, Vector2(EDGE - 4, -118))
	title.add_theme_font_override("font", title_font)
	_rule(cover, Color(PAPER, 0.32), MIDDLE, Vector2(EDGE, 83), Vector2(320, 1))
	_text(cover, "加拿大  ·  安大略省万锦市", 26, PAPER, MIDDLE, Vector2(EDGE, 113))
	_text(cover, "238 Helen Avenue", 23, PAPER, MIDDLE, Vector2(EDGE, 163), true)
	_text(cover, "Markham, ON L3R 1K1, Canada", 18, FAINT, MIDDLE, Vector2(EDGE, 204), true)
	_date = _text(cover, "", 18, FAINT, MIDDLE, Vector2(EDGE, 248), true)
	_choice = _text(cover, "", 19, AMBER, MIDDLE, Vector2(EDGE, 303))
	_disclosure = _text(cover, "", 18, PAPER, BOTTOM, Vector2(EDGE, -77))
	_text(cover, "43°51′19″ N   79°17′56″ W", 18, FAINT, BOTTOM, Vector2(EDGE, -113), true)
	_text(cover, "NASA Blue Marble / Black Marble   ·   EOX 2016   ·   Geospatial Ontario   ·   Cloud texture © Solar System Scope (solarsystemscope.com), CC BY 4.0",
			14, Color(PAPER, 0.55), Vector2.ZERO, Vector2.ZERO).set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)

	# 飞行中的字幕只保留一条，淡出后再切换。
	strip = _group(hud_root)
	strip.modulate.a = 0.0
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.82)])
	shade.fill_from = Vector2(0, 0.68)
	shade.fill_to = Vector2(0, 1)
	var fade := TextureRect.new()
	fade.texture = shade
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	time_label = _text(strip, "", 24, AMBER, BOTTOM, Vector2(EDGE, -160), true)
	log_label = _text(strip, "", 27, PAPER, BOTTOM, Vector2(EDGE, -118))
	alt_label = _text(strip, "", 20, PAPER, TOP, Vector2(EDGE, 70), true)
	coord_label = _text(strip, "", 18, PAPER, TOP, Vector2(EDGE, 102), true)
	var skip := _text(strip, "空格键  /  跳过飞行", 18, PAPER, TOP, Vector2.ZERO)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 72)
	marker = CaseMarker.new()
	hud_root.add_child(marker)
	marker.clicked.connect(_start_flight)


func _present_mode() -> void:
	_mode.text = "住宅复原" if _historical else "虚构案件勘查"
	_date.text = "2010.11.08   22:14 EST" if _historical else "2026.11.04   16:45 EST"
	_choice.text = "[F3]  切换至虚构勘查" if _historical else "[F3]  切换至住宅复原"
	_disclosure.text = "依据公开照片与庭审记录  ·  部分布局推定" if _historical else "虚构案件  ·  线索与真实案件无关"
	if _historical:
		Game.set_cloud_tint(Color(.395,.432,.508),Color(.087,.122,.174))
	else:
		Game.set_cloud_tint(Color(.876,.852,.79),Color(.45,.496,.55))


func _unhandled_input(event: InputEvent) -> void:
	if not marker: return
	if state == "idle" and event.is_action_pressed("collection"):
		_historical = not _historical
		_present_mode()
		if _ready_to_land: _prepare()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("skip"):
		return
	if state == "idle":
		_start_flight()
	elif state in ["preparing","flight"] and not _skipping:
		Game.opts["skip_flight"] = "1"
		_skipping = true
		_skip_clock = 0.


func _start_flight() -> void:
	if state != "idle":
		return
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.hover = false
	if not _ready_to_land:
		state = "preparing"
		marker.preparing = true
		return
	_launch()


func _launch() -> void:
	marker.preparing = false
	state = "flight"
	flight_t = 0.0
	_f0_dir = look_dir
	_f0_range = range_km


func _process(delta: float) -> void:
	_t += delta
	_cloud_off += delta * 0.000011
	earth_mat.set_shader_parameter("cloud_offset", _cloud_off)
	cloud_mat.set_shader_parameter("cloud_offset", _cloud_off)

	if state in ["idle","preparing"]:
		# 有界摆动，长时间停留时地点也不会转到地球背面。
		look_dir = ll_dir(START_LAT + sin(_t * 0.087), START_LON - sin(_t * 0.115) * 2.6)
	elif state == "flight":
		_step = lerpf(_step,minf(delta,.046),.35)
		flight_t += _step
		if _skipping: _skip_clock += _step
		var u := clampf(flight_t / FLIGHT_TIME, 0.0, 1.0)
		_offset = 1.0 - _smoother(u/.305)
		var target := ll_dir(TARGET_LAT,TARGET_LON)
		look_dir = _f0_dir.slerp(target,_smoother(u/.374)).normalized()
		# Integrate a smooth speed ramp in log range. A constant ratio
		# keeps the apparent motion of the ortho layers continuous.
		var ramp := .33
		var v := minf(u/ramp,1.)
		var k := (ramp*v*v*v*(1.-.5*v)+maxf(0.,u-ramp))/(1.-.5*ramp)
		range_km = exp(lerpf(log(_f0_range),log(END_RANGE),k))
		tilt = deg_to_rad(29.) * _smoother((u-.30)/.69)
		heading = deg_to_rad(-16.) * _smoother((u-.16)/.82)
		cam.fov = lerpf(36.,46.,_smoother((u-.29)/.51))
		var detail := 1.-smoothstep(log(360.), log(4600.), log(range_km))
		earth_mat.set_shader_parameter("detail_strength",detail)
		cloud_mat.set_shader_parameter("opacity",.86*(1.-smoothstep(.18,.94,detail)))
		atmo_mat.set_shader_parameter("intensity",lerpf(1.1,.3,detail))
		var skip_mix := smoothstep(0.,.32,_skip_clock) if _skipping else 0.
		var cov := maxf(smoothstep(.886,.999,u),skip_mix)
		Game.cloud_speed = 1.1 if cov > .001 else 0.
		if _historical:
			# The source mosaics are daytime orthoimagery. Dissolve into night
			# as the map gives way to the local camera.
			earth_mat.set_shader_parameter("archive_blend",smoothstep(.771,.986,u))
		Game.cloud_coverage = cov
		hud_root.modulate.a = 1.0 - skip_mix
		cover.modulate.a = 1.0 - smoothstep(0.0, 0.12, u)
		marker.label_fade = 1.0 - smoothstep(0.0, 0.085, u)
		marker.fade = 1.0 - smoothstep(.31,.43,u)
		strip.modulate.a = smoothstep(0.09, 0.18, u) * (1.0 - smoothstep(.835,.912,u))
		var second := u >= 0.46
		time_label.text = "16:30  EST" if second else "15:41  EST"
		log_label.text = "法医已移走遗体。你将接手这栋住宅的勘查工作。" if second else "邻居报警。后门的玻璃碎了，屋里没人应答。"
		if _historical:
			time_label.text = "22:14  EST" if second else "08 NOV 2010"
			log_label.text = "一楼是电视间，楼上有书房。地下室后角另有一处起居区。" if second else "加拿大安大略省，万锦市。这个夜晚的室内陈设，部分留在了庭审照片里。"
		log_label.modulate.a = smoothstep(0.0, 0.032, absf(u - 0.46))
		time_label.modulate.a = log_label.modulate.a
		if u >= 1.0 or skip_mix >= 1.0:
			_transfer()
			return
	_update_camera()
	_update_hud()


func _smoother(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


func _update_camera() -> void:
	var up := look_dir.normalized()
	var north := (Vector3.UP - up * up.dot(Vector3.UP)).normalized()
	var east := north.cross(up)
	var fwd := north * cos(heading) + east * sin(heading)
	var offset := up * cos(tilt) - fwd * sin(tilt)
	var ru := range_km / 1000.0
	var cam_pos := up * R + offset * ru
	var cam_up := up * sin(tilt) + fwd * cos(tilt)
	var x := cam_up.cross(offset).normalized()
	var frame := Basis(x, cam_up, offset).orthonormalized()
	# 地球靠右构图；飞行开始时先转正，再俯冲。
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / viewport_size.y
	var pan := atan(0.252 * minf(aspect, 2.2) * tan(deg_to_rad(cam.fov) * 0.5))
	cam.global_transform = Transform3D(frame * Basis(Vector3.UP, pan * _offset), cam_pos)
	cam.near = clampf(ru * 0.02, 0.0004, 0.5)
	cam.far = maxf(ru * 4.0 + R * 2.5, 30.0)


func _update_hud() -> void:
	var cam_alt := cam.global_position.length() - R
	alt_label.text = "ALT   %.1f km" % (cam_alt*1000.) if cam_alt < .015 else "ALT   %d km" % roundi(cam_alt*1000.)
	var ll := dir_ll(look_dir)
	coord_label.text = "%.4f° N   %.4f° W" % [ll.x, -ll.y]
	var tp := ll_dir(TARGET_LAT, TARGET_LON) * R
	marker.visible = marker.fade > 0.0 and not cam.is_position_behind(tp)
	if marker.visible:
		marker.set_screen_pos(cam.unproject_position(tp))
