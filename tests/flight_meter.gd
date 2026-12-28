extends Node
## Opt in with -- --meter --autoclick=1.5 --quit=105. Wall-clock intervals
## include scene changes and shader compilation, even when delta is clamped.
## No framebuffer readbacks, file I/O or per-frame logging during sampling.

var _start: int
var _last: int
var _control := -1
var _prev := "boot"
var _prior_eye := Vector3.ZERO
var _samples: Array[Dictionary] = []
var _groups := {}
var _done := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 999
	_start = Time.get_ticks_usec()
	_last = _start


func _phase(scene: Node, camera: Camera3D) -> String:
	if not scene:
		return "switch"
	if scene.scene_file_path == "res://scenes/globe_intro.tscn":
		return str(scene.get("state"))
	if scene.scene_file_path == Game.NEIGHBORHOOD_SCENE:
		var p := scene.get("player") as Player
		if is_instance_valid(p) and p.enabled:
			return "control"
		if scene.get("_cine") and camera:
			return "landing" if camera.global_position.y <= 15.0 else "descent"
	return "assembly"


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else Vector3.ZERO
	var phase := _phase(get_tree().current_scene, camera)
	# Charge the interval to its start. Include both endpoints of transitions
	# in the trace so a slow transfer does not pollute the walking sample.
	var us := now - _last
	_samples.append({"us": us, "start": _last - _start, "from": _prev,
			"to": phase, "a": _prior_eye, "b": eye})
	if not _groups.has(_prev):
		_groups[_prev] = []
	_groups[_prev].append(us)
	_last = now
	_prev = phase
	_prior_eye = eye
	if phase == "control" and _control < 0:
		_control = now
	if _control >= 0 and now - _control >= 3000000:
		set_process(false)
		_report()
		get_tree().quit()


func _summary(phase: String, values: Array) -> void:
	var total := 0
	var slow := 0
	var hitch := 0
	var stall := 0
	for us in values:
		total += us
		if us > 50000: slow += 1
		if us > 100000: hitch += 1
		if us > 250000: stall += 1
	values.sort()
	var n := values.size()
	print("[meter] %s n=%d elapsed=%.3fs p95=%.2fms max=%.2fms >50/100/250=%d/%d/%d" % [
			phase, n, total / 1e6, values[ceili(.95 * n) - 1] / 1e3,
			values[n - 1] / 1e3, slow, hitch, stall])


func _report() -> void:
	if _done or _samples.is_empty(): return
	_done = true
	var all_frames := []
	for phase in _groups:
		all_frames.append_array(_groups[phase])
		_summary(phase, _groups[phase])
	_summary("total", all_frames)
	_samples.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.us > b.us)
	for i in mini(10, _samples.size()):
		var s := _samples[i]
		print("[meter] +%.3fs %.2fms %s->%s camera %s -> %s" % [
				s.start / 1e6, s.us / 1e3, s.from, s.to, s.a, s.b])
	if _control >= 0:
		print("[meter] control at +%.3fs" % ((_control - _start) / 1e6))
	else:
		print("[meter] INCOMPLETE: no player control before shutdown")


func _exit_tree() -> void:
	_report()
