extends Control
## 标记中心来自三维投影。圆点、引线和标签共用一个命中区域。
signal clicked

const RED := Color("f44c39")
const PAPER := Color("f7f2e8")
const AMBER := Color("edb965")
const PIN := Vector2(44, 136)
const ELBOW := Vector2(110, 70)
const BOX := Rect2(134, 26, 250, 88)
var hover := false
var preparing := false
var fade := 1.0
var label_fade := 1.0
var _t := 0.0


func _ready() -> void:
	size = Vector2(390, 180)
	pivot_offset = PIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): hover = true)
	mouse_exited.connect(func(): hover = false)


func _process(delta: float) -> void:
	_t += delta
	if visible:
		queue_redraw()


func _has_point(point: Vector2) -> bool:
	if point.distance_squared_to(PIN) < 43.0 * 43.0 or BOX.grow(6).has_point(point):
		return true
	var nearest := Geometry2D.get_closest_point_to_segment(point, PIN, ELBOW)
	return point.distance_to(nearest) < 18.0 or Rect2(108, 52, 26, 36).has_point(point)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		clicked.emit()


func set_screen_pos(p: Vector2) -> void:
	position = p - PIN
	# 特别狭窄的窗口也保留完整可点的地址。
	var scale_factor := clampf((get_viewport_rect().size.x - p.x - 32.0) / (BOX.end.x - PIN.x), 0.6, 1.0)
	scale = Vector2.ONE * scale_factor


func _draw() -> void:
	if fade <= 0.0:
		return
	var a := fade * label_fade
	if a > 0.0:
		var stroke := Color(AMBER if hover else PAPER, 0.92 * a)
		var line := PackedVector2Array([PIN + Vector2(13, -13), ELBOW, Vector2(BOX.position.x, ELBOW.y)])
		draw_polyline(line, Color(0, 0, 0, 0.38 * a), 4.0, true)
		draw_polyline(line, stroke, 1.6, true)
		draw_rect(BOX, Color(0.016, 0.024, 0.033, (0.95 if hover else 0.79) * a))
		draw_rect(Rect2(BOX.position, Vector2(2, BOX.size.y)), stroke)
		draw_string(Game.mono_font, BOX.position + Vector2(18, 32), "238 HELEN AVENUE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(PAPER, a))
		draw_string(Game.ui_font, BOX.position + Vector2(18, 65), "正在准备现场…" if preparing else "点击前往现场", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(AMBER, a))
		if preparing:
			draw_arc(BOX.position+Vector2(220.,57.),9.,_t*3.,_t*3.+4.7,32,stroke,2.,true)
			return
		var arrow := BOX.position + Vector2(218 if hover else 210, 58)
		draw_line(arrow - Vector2(19, 0), arrow, Color(AMBER, a), 1.6, true)
		draw_polyline(PackedVector2Array([arrow - Vector2(6, 6), arrow, arrow - Vector2(6, -6)]), Color(AMBER, a), 1.6, true)
	for k in 2:
		var ph := fmod(_t * 0.55 + k * 0.5, 1.0)
		draw_arc(PIN, 14.0 + ph * 31.0, 0, TAU, 96, Color(RED, (1.0 - ph) * fade), 2.4, true)
	var radius := 12.0 if hover else 9.0
	draw_circle(PIN, radius + 6.5, Color(0.10, 0.01, 0.0, 0.46 * fade), true, -1.0, true)
	draw_circle(PIN, radius + 2.4, Color(PAPER, fade), true, -1.0, true)
	draw_circle(PIN, radius, Color(RED, fade), true, -1.0, true)
