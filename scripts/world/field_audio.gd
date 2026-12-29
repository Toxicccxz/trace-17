extends Node
## 所有声源由 tools/render_field_audio.mjs 离线合成，游戏仅播放本地 PCM。
## 外墙以内用低频风道声替换树叶声，门槛附近保留柔和的过渡带。

const AIR := preload("res://assets/field_audio/descent.wav")
const TREES := preload("res://assets/field_audio/birchwood.wav")
const ROOM := preload("res://assets/field_audio/room.wav")
const TRAFFIC := preload("res://assets/field_audio/vehicle.wav")
const SHUTTER := preload("res://assets/field_audio/shutter.wav")

var _player: Player
var _air: AudioStreamPlayer
var _trees: AudioStreamPlayer
var _room: AudioStreamPlayer
var _camera: AudioStreamPlayer
var _car: AudioStreamPlayer3D
var _traffic_timer := 3.7
var _direction := 1.0
var _random := RandomNumberGenerator.new()


func setup(player: Player) -> void:
	if _player != null:
		return
	_player = player
	if is_node_ready():
		_prepare()
	else:
		ready.connect(_prepare, CONNECT_ONE_SHOT)


func _prepare() -> void:
	add_to_group(&"field_audio")
	_random.randomize()
	_air = _bed(AIR)
	_trees = _bed(TREES)
	_room = _bed(ROOM)
	_camera = AudioStreamPlayer.new()
	_camera.stream = SHUTTER
	_camera.volume_db = -11.0
	_camera.max_polyphony = 2
	add_child(_camera)
	_car = AudioStreamPlayer3D.new()
	_car.stream = TRAFFIC
	# 离线已渲染通过时的距离衰减与多普勒变化，运行时只做定位和隔墙衰减。
	_car.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_car.attenuation_filter_db = 0.0
	_car.volume_db = -60.0
	add_child(_car)


func _bed(source: AudioStreamWAV) -> AudioStreamPlayer:
	var wav := source.duplicate() as AudioStreamWAV
	wav.loop_begin = 0
	wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var channel := AudioStreamPlayer.new()
	channel.stream = wav
	channel.volume_db = -80.0
	add_child(channel)
	channel.play()
	return channel


func silence() -> void:
	set_process(false)
	for channel in get_children():
		if channel is AudioStreamPlayer or channel is AudioStreamPlayer3D:
			channel.stop()


func shutter() -> void:
	if _camera:
		_camera.pitch_scale = _random.randf_range(0.985, 1.018)
		_camera.play()


func _mix(channel: AudioStreamPlayer, level: float, weight: float, response: float) -> void:
	var gain := lerpf(db_to_linear(channel.volume_db), db_to_linear(level) * weight, response)
	channel.volume_db = linear_to_db(maxf(0.0001, gain))


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or not _player.cam or not _air:
		return
	var eye := _player.cam.global_position
	var flying := 0.0 if _player.enabled else smoothstep(4.5, 74.0, eye.y)
	var walls := minf(5.13 - absf(eye.x-1.8), minf(13.93 - eye.z, eye.z + 1.93))
	var inside := smoothstep(-0.68, 0.85, walls) * (1.0 - smoothstep(5.7, 6.2, eye.y))
	var response := 1.0 - exp(-delta * 5.2)
	_mix(_air, -13.5, flying, response)
	_mix(_trees, -19.0, (1.0 - flying) * (1.0 - inside * 0.94), response)
	_mix(_room, -23.0, inside, response)
	if _car.playing:
		var phase := clampf(_car.get_playback_position() / TRAFFIC.get_length(), 0.0, 1.0)
		_car.global_position = Vector3(lerpf(-60.8, 60.8, phase) * _direction, 0.8, 38.0)
		_car.volume_db = -22.0 - 16.0 * inside - 5.0 * (1.0 - smoothstep(-4.0, 14.0, eye.z))
	elif _player.enabled:
		_traffic_timer -= delta
		if _traffic_timer <= 0.0:
			_direction = -_direction
			_traffic_timer = _random.randf_range(15.0, 32.0)
			_car.pitch_scale = _random.randf_range(0.84, 1.06)
			_car.play()
