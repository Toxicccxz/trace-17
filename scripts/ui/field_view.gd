extends Control
## 保持相机取景和相册分离。相册只保留本轮的实机快照，不写入玩家磁盘。

const INK := Color("f7f3e9")
const AMBER := Color("edb965")
const GREY := Color("abb1b4")
const DARK := Color(0.023,0.030,0.038,0.84)
var player: Player
var photos := {}
var active := 0
var reviewing := false
var showing := true
var caption_left := 0.0
var help_left := 0.0
var note_left := 0.0
var notice_left := 0.0
var notice := ""
var prompt := ""
var clock := 60420.0
var total := 0
var focal := 0.0
var shutter := 0.0
var focus := false
var in_game := false
var saving := false
var _entered := false
var _hitboxes := []
var _shade: GradientTexture2D


func _ready() -> void:
	if Game.reconstruction: clock = 22*3600 + 14*60
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade = GradientTexture2D.new()
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = PackedColorArray([Color(0,0,0,0.58), Color(0,0,0,0)])
	_shade.fill_to = Vector2(0,1)


func _process(delta: float) -> void:
	if in_game:
		clock += delta
		if not reviewing:
			caption_left = maxf(0, caption_left - delta)
			help_left = maxf(0, help_left - delta)
			note_left = maxf(0, note_left - delta)
			notice_left = maxf(0, notice_left - delta)
			shutter = maxf(0, shutter - delta)
			if not _entered and player.position.z < 7.8 and player.position.y > 0.38:
				_entered = true
				caption_left = 0
				toast("左键拍照，按 Tab 回看照片和复原依据。" if Game.reconstruction else "对准黄色编号牌，按 E 拍照记录。按 Tab 回看照片。", 6.5)
	queue_redraw()


func toast(msg: String, duration: float) -> void:
	notice = msg
	notice_left = duration


func _time() -> String:
	var t := int(clock)
	return "%02d:%02d:%02d" % [(t / 3600) % 24, (t / 60) % 60, t % 60]


func take_photo(num: int, title: String, body: String) -> void:
	if saving or reviewing: return
	saving = true
	active = num
	var stamp := _time()
	var first := not photos.has(num)
	queue_redraw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img and not img.is_empty():
		var width := mini(img.get_width(), 1440)
		if img.get_width() > width:
			img.resize(width, roundi(width * float(img.get_height()) / img.get_width()), Image.INTERPOLATE_BILINEAR)
		photos[num] = [title, body, stamp, ImageTexture.create_from_image(img)]
		note_left = 7.0
		shutter = 0.17
		caption_left = 0.0
		notice_left = 0.0
		if not Game.reconstruction and first and photos.size() == total:
			toast("勘查完成   /   11 处痕迹已记录。按 Tab 复核全部照片。", 8.0)
	else:
		toast("照片读取失败，请再次拍摄。", 3.0)
	saving = false


func _review(open: bool) -> void:
	reviewing = open
	player.in_album = open
	note_left = 0.0
	if open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not Game.opts.has("shots") and not Game.opts.has("walkthrough"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not in_game or saving: return
	if event.is_action_pressed("album") or (reviewing and event.is_action_pressed("ui_cancel_mouse")):
		_review(not reviewing)
	elif reviewing:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			var keys := photos.keys()
			keys.sort()
			if keys.size():
				active = keys[posmod(keys.find(active) + (-1 if event.is_action_pressed("ui_left") else 1), keys.size())]
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for pair in _hitboxes:
				if pair[0].has_point(event.position):
					if pair[1] == 0: _review(false)
					elif photos.has(pair[1]): active = pair[1]
					break
	elif event.is_action_pressed("toggle_hud"):
		showing = not showing
	elif event.is_action_pressed("instructions"):
		help_left = 14.0 if help_left <= 0 else 0.0
	else:
		return
	get_viewport().set_input_as_handled()


func _print_at(pos: Vector2, message: String, px := 21, color := INK, code := false, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font: Font = Game.mono_font if code else Game.ui_font
	draw_string(font, pos + Vector2(1,2), message, align, width, px, Color(0,0,0,color.a*0.52))
	draw_string(font, pos, message, align, width, px, color)


func _draw() -> void:
	if saving or not is_instance_valid(player): return
	if reviewing:
		_album()
		return
	if not showing and player.captured(): return
	var center := size * 0.5
	if not in_game:
		if player.cam.top_level and Game.cloud_coverage < 0.65:
			_print_at(Vector2(64,74), "ON–017    /    HELEN AVE", 20, INK, true)
			_print_at(Vector2(size.x-232,74), "空格键  /  跳过飞行", 18)
		return
	draw_texture_rect(_shade, Rect2(0,0,size.x,142), false, Color(1,1,1,0.68))
	draw_circle(Vector2(54,54), 5.5, Color("ef573f"), true,-1,true)
	_print_at(Vector2(72,61), "REC   " + _time(), 21, INK, true)
	_print_at(Vector2(size.x-318,61), "现场照片   %02d / %02d     [Tab]" % [photos.size(),total], 20, INK, false, HORIZONTAL_ALIGNMENT_RIGHT, 268)
	if not focus:
		draw_circle(center, 3.6, Color(0,0,0,0.48), true,-1,true)
		draw_circle(center, 2.4, AMBER if prompt else Color(1,1,1,0.76), true,-1,true)
	else:
		var shade := AMBER if prompt else INK
		for d in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
			var p: Vector2 = center + d * Vector2(66,45)
			draw_line(p, p-Vector2(d.x*19,0), shade, 2)
			draw_line(p, p-Vector2(0,d.y*16), shade, 2)
		_print_at(Vector2(52,size.y-53), "AF-S     %03d mm" % roundi(focal), 21, AMBER, true)
		_print_at(Vector2(255,size.y-53), "滚轮变焦", 19)
	if prompt and (not focus or note_left <= 0):
		var w := Game.ui_font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x + 96.0
		var p := center + Vector2(-w/2,79)
		draw_rect(Rect2(p, Vector2(w,50)), DARK)
		_print_at(p + Vector2(20,32), "[E]", 21, AMBER, true)
		_print_at(p + Vector2(72,32), prompt)
	if notice_left > 0:
		_print_at(Vector2(0,144), notice, 24, Color(INK, minf(1,notice_left*2)), false, HORIZONTAL_ALIGNMENT_CENTER,size.x)
	if caption_left > 0 and not focus:
		var a := minf(1.0,caption_left)
		var origin := Vector2(74,size.y-210)
		_print_at(origin,"ON–017   /   MARKHAM, ON",22,Color(AMBER,a),true)
		_print_at(origin + Vector2(0,59),"238 Helen Avenue",42,Color(INK,a))
		_print_at(origin + Vector2(0,105),"按 E 开门，左键拍照。按 Tab 查看复原依据。" if Game.reconstruction else "走上右侧门廊，按 E 推开白色前门。",21,Color(INK,a))
	if not focus and (help_left > 0 or not player.captured()):
		var text := "WASD  移动    Shift  快走    C  蹲下    F  手电    右键  近看    E  交互    H  隐藏    F1  帮助    F2  流畅模式    F11  全屏    Esc  释放鼠标"
		if not player.captured(): text = "单击画面继续勘查        /        Tab  查看现场照片        /        Alt + F4  退出"
		draw_rect(Rect2(0,size.y-70,size.x,70),Color(0.01,0.013,0.018,0.51))
		_print_at(Vector2(0,size.y-28), text, 20, INK,false,HORIZONTAL_ALIGNMENT_CENTER,size.x)
	if note_left > 0 and photos.has(active):
		var p := Vector2(size.x - 545, size.y - 362)
		draw_rect(Rect2(p,Vector2(490,258)),DARK)
		_print_at(p + Vector2(27,42),"ON–017   /   FRAME %02d      %s" % [active,photos[active][2]],19,AMBER,true)
		_print_at(p + Vector2(27,90),photos[active][0],28)
		draw_multiline_string(Game.ui_font,p + Vector2(27,135),photos[active][1],HORIZONTAL_ALIGNMENT_LEFT,436,20,4,INK)
	if shutter > 0:
		draw_rect(Rect2(Vector2.ZERO, size),Color(0.01,0.012,0.014,0.88*shutter/0.17))


func _album() -> void:
	_hitboxes.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.032,0.04,0.96))
	var edge := size.x * 0.062
	var row := size.y - 190
	var sheet := Rect2(edge,185,size.x*0.57,row-240)
	_print_at(Vector2(edge,93),"ON–017    /    238 HELEN AVE",22,AMBER,true)
	_print_at(Vector2(edge,147),"现场照片     %02d / %02d" % [photos.size(), total],31)
	var done := Rect2(size.x-edge-241,60,241,60)
	_hitboxes.append([done,0])
	_print_at(done.position + Vector2(0,37),"[Tab]   返回现场    ×",22,INK,false,HORIZONTAL_ALIGNMENT_RIGHT,241)
	draw_rect(sheet,Color("12171c"))
	if photos.has(active):
		var photo: Array = photos[active]
		var tex: Texture2D = photo[3]
		var scaled := tex.get_size()*minf(sheet.size.x/tex.get_width(),sheet.size.y/tex.get_height())
		draw_texture_rect(tex,Rect2(sheet.get_center()-scaled/2,scaled),false)
		var p := Vector2(sheet.end.x+55,sheet.position.y+51)
		_print_at(p,"FRAME   %02d    /    %s" % [active,photo[2]],22,AMBER,true)
		_print_at(p+Vector2(0,84),photo[0],33)
		draw_multiline_string(Game.ui_font,p+Vector2(0,150),photo[1],HORIZONTAL_ALIGNMENT_LEFT,size.x-edge-p.x,24,9,INK)
		_print_at(Vector2(p.x,sheet.end.y-25),"←   上一张      /      下一张   →",20,GREY)
	else:
		_print_at(Vector2(edge, sheet.get_center().y),"尚未拍摄照片",30,GREY,false,HORIZONTAL_ALIGNMENT_CENTER,sheet.size.x)
		var p := Vector2(sheet.end.x+50,sheet.position.y+82)
		_print_at(p,"住宅复原" if Game.reconstruction else "现场勘查",32)
		draw_multiline_string(Game.ui_font,p+Vector2(0,76),"对准房门或二楼墙上的开关，按 E 互动。其他位置用左键或 E 拍照，按住右键滚轮变焦。相册保留最近 12 张照片和复原依据。" if Game.reconstruction else "在客厅、厨房和卧室寻找黄色编号牌。走近后按 E 拍摄。按住右键可用滚轮变焦。重复拍摄会替换同一编号的照片。",HORIZONTAL_ALIGNMENT_LEFT,size.x-edge-p.x,24,9,INK)
	var width := (size.x-edge*2)/maxi(total,1)
	for i in range(1,total+1):
		var r := Rect2(edge + (i-1)*width,row,width-10,(width-10)*0.563)
		draw_rect(r,Color("192128"))
		if photos.has(i):
			var tex: Texture2D = photos[i][3]
			draw_texture_rect(tex,r,false)
			_hitboxes.append([r,i])
		if active == i: draw_rect(r, AMBER,false,2)
		_print_at(r.position + Vector2(0,r.size.y+32), "%02d" % i, 20, AMBER if i==active else GREY,true)
