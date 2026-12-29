extends Node
## 全局服务：输入映射、字体、胶片后期、穿云转场、场景切换、调试截图。
##
## 调试命令行（放在 `--` 之后）：
##   --view=street|porch|living|kitchen|hall|bedroom|study|aerial  直接进入社区场景的某个视角
##   --autoclick=2      地球场景 2 秒后自动点击标记
##   --shots=3,6,9      在这些秒数截图     --shotdir=<绝对路径>
##   --quit=12          12 秒后退出
##   --look=yaw,pitch   配合 --view 覆盖视角（角度）
##   --pos=x,y,z        配合 --view 覆盖位置（脚底坐标）
##   --flash            开启手电
##   --sdfgi            强制打开 SDFGI（Vulkan 下可能卡死，默认关闭，只用于重测）

const FONT_UI := ["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Segoe UI", "Arial"]
const FONT_MONO := ["Consolas", "Cascadia Mono", "Courier New", "Microsoft YaHei UI", "Microsoft YaHei"]

const NEIGHBORHOOD_SCENE := "res://scenes/neighborhood.tscn"
const HOUSE_SCENE := "res://scenes/helen.scn"

var ui_font: SystemFont
var ui_font_bold: SystemFont
var mono_font: SystemFont

var opts := {}
var assembling := false
var preloading := false
var closing := false
var _slice_started := 0
var _slice_frame := -1


# Share a CPU budget across all procedural builders during the map shot.
func yield_build() -> bool:
	if not assembling: return false
	if _slice_frame != Engine.get_process_frames():
		_slice_started = Time.get_ticks_usec()
		_slice_frame = Engine.get_process_frames()
	return Time.get_ticks_usec() - _slice_started > 3200


var _post_layer: CanvasLayer
var _post_rect: ColorRect
var _post_mat: ShaderMaterial
var _cloud_layer: CanvasLayer
var _cloud_rect: ColorRect
var _cloud_mat: ShaderMaterial

var cloud_coverage := 0.0:
	set(v):
		cloud_coverage = clampf(v, 0.0, 1.0)
		if _cloud_mat:
			_cloud_mat.set_shader_parameter("coverage", cloud_coverage)
		if _cloud_rect:
			_cloud_rect.visible = cloud_coverage > 0.001
var cloud_travel := 0.0
var cloud_speed := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	_parse_args()
	_setup_input()
	_setup_fonts()
	_setup_overlays()
	if opts.has("meter"):
		add_child(load("res://tests/flight_meter.gd").new())
	if opts.has("lookbook"):
		add_child(preload("res://tests/lookbook.gd").new())
	if opts.has("walkthrough") and ResourceLoader.exists("res://tests/walkthrough.gd"):
		var check: Node = load("res://tests/walkthrough.gd").new()
		add_child(check)
	if opts.has("view") and get_tree().current_scene and get_tree().current_scene.scene_file_path != NEIGHBORHOOD_SCENE:
		# 直接跳到社区场景（调试用）
		get_tree().change_scene_to_file.call_deferred(NEIGHBORHOOD_SCENE)
	if opts.has("shots") or opts.has("quit"):
		_run_capture()


func _process(delta: float) -> void:
	cloud_travel += minf(delta, 0.05) * cloud_speed
	if _cloud_mat:
		_cloud_mat.set_shader_parameter("travel", cloud_travel)
	if _post_mat:
		_post_mat.set_shader_parameter("time_s", Time.get_ticks_msec() / 1000.0)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- input

func _setup_input() -> void:
	_add_keys("move_forward", [KEY_W, KEY_UP])
	_add_keys("move_back", [KEY_S, KEY_DOWN])
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("sprint", [KEY_SHIFT])
	_add_keys("crouch", [KEY_C, KEY_CTRL])
	_add_keys("interact", [KEY_E])
	_add_keys("flashlight", [KEY_F])
	_add_keys("toggle_hud", [KEY_H])
	_add_keys("album", [KEY_TAB])
	_add_keys("instructions", [KEY_F1])
	_add_keys("performance", [KEY_F2])
	_add_keys("fullscreen", [KEY_F11])
	_add_keys("skip", [KEY_SPACE, KEY_ENTER])
	_add_keys("ui_cancel_mouse", [KEY_ESCAPE])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("interact", mb)


func _add_keys(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- fonts

func _setup_fonts() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(FONT_UI)
	ui_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	ui_font.hinting = TextServer.HINTING_LIGHT
	ui_font_bold = SystemFont.new()
	ui_font_bold.font_names = PackedStringArray(FONT_UI)
	ui_font_bold.font_weight = 700
	mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(FONT_MONO)
	var theme := Theme.new()
	theme.default_font = ui_font
	theme.default_font_size = 18
	get_tree().root.theme = theme


func label(text: String, size := 18, color := Color(0.92, 0.93, 0.94), mono := false, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", mono_font if mono else (ui_font_bold if bold else ui_font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------------------------------------------------------------- overlays

func _setup_overlays() -> void:
	_post_layer = CanvasLayer.new()
	_post_layer.layer = 5
	add_child(_post_layer)
	_post_rect = ColorRect.new()
	_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = load("res://shaders/post_film.gdshader")
	_post_rect.material = _post_mat
	_post_layer.add_child(_post_rect)

	_cloud_layer = CanvasLayer.new()
	_cloud_layer.layer = 50
	add_child(_cloud_layer)
	_cloud_rect = ColorRect.new()
	_cloud_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cloud_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = load("res://shaders/cloud_transition.gdshader")
	_cloud_rect.material = _cloud_mat
	_cloud_rect.visible = false
	_cloud_layer.add_child(_cloud_rect)


## 胶片后期强度（0 = 关闭）
func set_post_strength(grain: float, vignette: float, aberration: float) -> void:
	_post_mat.set_shader_parameter("grain", grain)
	_post_mat.set_shader_parameter("vignette", vignette)
	_post_mat.set_shader_parameter("aberration", aberration)


func set_cloud_tint(lit: Color, dark: Color) -> void:
	_cloud_mat.set_shader_parameter("tint_lit", lit)
	_cloud_mat.set_shader_parameter("tint_dark", dark)


# ---------------------------------------------------------------- scenes

func preload_threaded(path: String) -> void:
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path, "", true)


# ---------------------------------------------------------------- debug capture

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if not s.begins_with("--"):
			continue
		s = s.substr(2)
		var eq := s.find("=")
		if eq >= 0:
			opts[s.substr(0, eq)] = s.substr(eq + 1)
		else:
			opts[s] = "1"


func opt_vec(key: String, fallback: Vector3) -> Vector3:
	if not opts.has(key):
		return fallback
	var p: PackedStringArray = String(opts[key]).split(",")
	var v := fallback
	for i in min(p.size(), 3):
		v[i] = float(p[i])
	return v


func _run_capture() -> void:
	var t0 := Time.get_ticks_msec()
	var dir := String(opts.get("shotdir", OS.get_user_data_dir()))
	DirAccess.make_dir_recursive_absolute(dir)
	if opts.has("shots"):
		var times: PackedStringArray = String(opts["shots"]).split(",")
		for i in times.size():
			var target_ms := float(times[i]) * 1000.0
			while Time.get_ticks_msec() - t0 < target_ms:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var path := dir.path_join("shot_%02d.png" % i)
			img.save_png(path)
			print("[capture] ", path, " fps=", Engine.get_frames_per_second())
	if opts.has("quit"):
		var q := float(opts["quit"]) * 1000.0
		while Time.get_ticks_msec() - t0 < q:
			await get_tree().process_frame
		finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		finish()


func finish(status := 0) -> void:
	if closing: return
	closing = true
	var tree := get_tree()
	# The loader stops scheduling files and collects requests already in flight.
	while preloading:
		await tree.process_frame
	# Release long-running loops while the mixer can process the stop request.
	if tree.has_group(&"field_audio"):
		tree.call_group(&"field_audio",&"silence")
		await tree.create_timer(.14,true,false,true).timeout
	tree.quit(status)
