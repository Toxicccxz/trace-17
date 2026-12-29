class_name Player
extends CharacterBody3D
## 第一人称勘查者：缓慢步行、手持摄影机般的轻微晃动、手电（带滞后）、蹲下、射线交互。

const Footsteps := preload("res://scripts/player/footsteps.gd")
const RADIUS := .26
const EYE := 1.66
const EYE_CROUCH := 1.02
const WALK := 1.5
const FAST := 2.9
const CROUCH_SPEED := 0.8
const GRAVITY := 9.8
const SENS := 0.0021

var head: Node3D
var cam: Camera3D
var flashlight: SpotLight3D
var ray: RayCast3D
var hud: Node
var enabled := false
var in_album := false
var focal_mm := 58.0
var zooming := false
var yaw := 0.0
var pitch := 0.0
var _crouch := 0.0
var _bob := 0.0
var _bob_amp := 0.0
var _t := 0.0
var _noise := FastNoiseLite.new()
var _target: Node = null
var _flash_basis := Basis.IDENTITY
var _step_dist := 0.0
var _steps: Footsteps
var _switch: AudioStreamPlayer


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	head = Node3D.new()
	head.position.y = EYE
	add_child(head)
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.04
	cam.far = 2500.0
	head.add_child(cam)
	cam.make_current()
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.4)
	ray.collide_with_areas = true
	ray.collision_mask = 1 | 4
	ray.add_exception(self)
	cam.add_child(ray)
	flashlight = SpotLight3D.new()
	flashlight.top_level = true
	flashlight.light_color = Color(1.0, 0.95, 0.88)
	flashlight.light_energy = 6.0
	flashlight.spot_range = 22.0
	flashlight.spot_angle = 26.0
	flashlight.spot_angle_attenuation = 0.6
	flashlight.spot_attenuation = 1.2
	flashlight.shadow_enabled = true
	flashlight.shadow_blur = 0.6
	flashlight.light_volumetric_fog_energy = 0.7
	flashlight.light_specular = 0.6
	flashlight.light_projector = _make_cookie()
	flashlight.visible = false
	add_child(flashlight)
	_noise.frequency = 0.35
	_noise.fractal_octaves = 3
	_steps = Footsteps.new()
	add_child(_steps)
	_switch = AudioStreamPlayer.new()
	_switch.volume_db = -10.0
	add_child(_switch)


func _make_cookie() -> Texture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.26, 0.3, 0.55, 0.85, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1), Color(0.95, 0.95, 0.95), Color(0.7, 0.7, 0.7), Color(0.82, 0.82, 0.82),
			Color(0.3, 0.3, 0.3), Color(0.08, 0.08, 0.08), Color(0, 0, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	return tex


func set_look(yaw_deg: float, pitch_deg: float) -> void:
	yaw = deg_to_rad(yaw_deg)
	pitch = deg_to_rad(pitch_deg)
	rotation.y = yaw
	head.rotation.x = pitch


func captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Game.opts.has("shots") or Game.opts.has("walkthrough")


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or in_album:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := SENS * tan(deg_to_rad(cam.fov * 0.5)) / tan(deg_to_rad(29.0))
		yaw -= event.screen_relative.x * sens
		pitch = clampf(pitch - event.screen_relative.y * sens, deg_to_rad(-85), deg_to_rad(85))
	elif event.is_action_pressed("ui_cancel_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	elif event is InputEventMouseButton and event.pressed and zooming and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		focal_mm = clampf(focal_mm * (1.22 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.22),32.0,145.0)
	elif event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		_click()
	elif event.is_action_pressed("interact"):
		if _target and is_instance_valid(_target):
			_target.interact(self)
		elif Game.reconstruction and captured():
			hud.record_room(global_position)


func _physics_process(delta: float) -> void:
	_t += delta
	var input := Vector2.ZERO
	var crouching := false
	var fast := false
	if enabled:
		zooming = captured() and not in_album and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Game.opts.has("zoom"))
		var target_fov := rad_to_deg(2.0 * atan(12.0 / focal_mm)) if zooming else 58.0
		cam.fov = lerpf(cam.fov, target_fov, 1.0 - exp(-delta * 14.0))
		if hud:
			hud.view.focus = zooming
			hud.view.focal = 12.0 / tan(deg_to_rad(cam.fov * 0.5))
	if enabled and not in_album and captured():
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		crouching = Input.is_action_pressed("crouch")
		fast = Input.is_action_pressed("sprint") and not crouching
	rotation.y = yaw
	var speed := CROUCH_SPEED if crouching else (FAST if fast else WALK)
	if zooming: speed *= 0.42
	var wish := (global_transform.basis * Vector3(input.x, 0, input.y))
	wish.y = 0
	wish = wish.normalized() * speed * minf(input.length(), 1.0)
	var accel := 8.0 if is_on_floor() else 2.0
	velocity.x = move_toward(velocity.x, wish.x, accel * delta * speed * 2.0)
	velocity.z = move_toward(velocity.z, wish.z, accel * delta * speed * 2.0)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = maxf(velocity.y, -0.1)
	move_and_slide()
	if Game.opts.has("debugcol") and Engine.get_physics_frames() % 30 == 0:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			var col := c.get_collider() as Node
			print("[col] ", col.get_path() if col else "?", " n=", c.get_normal().snapped(Vector3(0.01, 0.01, 0.01)), " p=", c.get_position().snapped(Vector3(0.01, 0.01, 0.01)))

	# 头部高度 / 蹲下
	_crouch = move_toward(_crouch, 1.0 if crouching else 0.0, delta * 3.5)
	var hspeed := Vector2(velocity.x, velocity.z).length()
	_bob_amp = lerpf(_bob_amp, clampf(hspeed / FAST, 0.0, 1.0), delta * 6.0)
	_bob += delta * (5.2 + hspeed * 1.4) * (1.0 if hspeed > 0.1 else 0.0)
	var bob_y := sin(_bob * 2.0) * 0.022 * _bob_amp
	var bob_x := cos(_bob) * 0.014 * _bob_amp
	head.position = Vector3(bob_x, lerpf(EYE, EYE_CROUCH, smoothstep(0.0, 1.0, _crouch)) + bob_y, 0)
	# 手持感：低频漂移
	var sway_x := _noise.get_noise_2d(_t * 0.6, 0.0) * 0.0055
	var sway_y := _noise.get_noise_2d(0.0, _t * 0.6) * 0.0065
	var sway_r := _noise.get_noise_2d(_t * 0.4, 50.0) * 0.006
	if zooming:
		sway_x *= 0.15
		sway_y *= 0.15
		sway_r *= 0.15
	head.rotation = Vector3(pitch + sway_x, 0, sway_r + bob_x * 0.25)
	if not cam.top_level:
		cam.rotation = Vector3(0, sway_y, 0)

	# 脚步声
	if is_on_floor() and hspeed > 0.3:
		_step_dist += hspeed * delta
		var stride := 0.62 if not fast else 0.85
		if _step_dist > stride:
			_step_dist = 0.0
			_steps.step(global_position, -18.0 if crouching else (-10.5 if fast else -12.5))

	# 手电：位置跟随右手，朝向滞后
	var target_basis := cam.global_transform.basis
	_flash_basis = _flash_basis.slerp(target_basis.orthonormalized(), clampf(delta * 11.0, 0.0, 1.0))
	flashlight.global_transform = Transform3D(_flash_basis, cam.global_transform * Vector3(0.16, -0.17, -0.1))

	_update_target()


func _update_target() -> void:
	var t: Node = null
	if enabled and not in_album and ray.is_colliding():
		var c := ray.get_collider() as Node
		while c and not c.has_method("interact"):
			c = c.get_parent()
		t = c
	if t != _target:
		_target = t
	if hud:
		hud.set_prompt(_target.get_prompt() if _target else "")


func toast(msg: String) -> void:
	if hud:
		hud.toast(msg)


func _click() -> void:
	var w := AudioStreamWAV.new()
	var rate := 22050
	var n := int(rate * 0.05)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		data.encode_s16(i * 2, int(sin(t * TAU * 2400.0) * exp(-t * 180.0) * 12000.0 + randf_range(-1, 1) * exp(-t * 300.0) * 6000.0))
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	_switch.stream = w
	_switch.play()
