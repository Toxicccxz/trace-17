extends CanvasLayer
## 把编号牌、玩家镜头与相册放在同一组生命周期内。
var total_evidence := 0
var view := preload("res://scripts/ui/field_view.gd").new()
var sound := preload("res://scripts/world/field_audio.gd").new()


func _ready() -> void:
	layer = 10
	add_child(view)
	add_child(sound)


func bind(player: Player) -> void:
	view.player = player
	view.total = total_evidence
	sound.setup(player)


func set_ingame(on: bool) -> void:
	view.in_game = on


func set_prompt(msg: String) -> void:
	view.prompt = msg


func toast(msg: String, duration := 3.0) -> void:
	view.toast(msg,duration)


func show_evidence(num: int, title: String, body: String) -> void:
	if view.saving or view.reviewing: return
	sound.shutter()
	view.take_photo(num,title,body)


func play_caption() -> void:
	view.caption_left = 6.8
	view.help_left = 13.0

# Caption the camera's room, not the object under the cursor. This lets the
# photographer compose freely and keeps assumptions separate from evidence.
func record_room(p: Vector3) -> void:
	if view.saving or view.reviewing: return
	var title := "临街立面"
	var context := "立面参考公开街景照片。邻宅、车道上的车辆和路灯照明均为模拟。"
	if p.y < -.35:
		title = "地下室"
		context = "现场照片可见皮座与脚托、成对杯座、电视、花瓶、带罩器材和印花被。物件细节、第四席及隔墙为推定。"
	elif p.y >= 2.65:
		if p.z > 8.1 and p.x < -1.25:
			title = "二楼书房"
			context = "庭审记录提到临街的书房和电脑。书桌摆向、电脑型号及纸张是年代化布景。"
		elif p.z < 4.2 and p.x < 1.05:
			title = "主卧"
			context = "证词提及主卧被翻动及牛仔裤。床的朝向、家具样式和散落的衣物为推定。"
		else:
			title = "二楼"
			context = "庭审记录提到楼梯栏杆、卧室和过道。房间尺寸及各扇门的位置未获图纸证实。"
	elif absf(p.x)<6.94 and p.z<13.96 and p.z> -1.87:
		if p.z>7.83 and p.x<.79:
			title = "双车库"
			context = "庭审旁听记录提到车库里有两辆车。车型、朝向与周围工具均为推定。"
		elif p.x<1.04 and p.z<3.06:
			title = "餐厨区"
			context = "庭审旁听记录提到厨房有一只手袋。餐桌、橱柜和包的款式及位置为推定。"
		elif p.x>2.46 and p.z>3.54 and p.z<7.83:
			title = "电视间"
			context = "据庭审记录，两组沙发相对，座位可望见前门。电视、沙发、脚盆的样式和朝向根据这些线索推定。"
		elif p.z>=7.83:
			title = "一楼客餐厅"
			context = "公开黑白照片可见左侧楼梯、餐桌、多臂吊灯、玻璃柜和钢琴。色彩、楼梯转折和后方门洞去向为推定。"
		elif p.x<1.04:
			title = "西侧起居区"
			context = "同街房源常有独立会客和家庭起居空间。此处隔间和家具是推定布景。"
		else:
			title = "一楼"
			context = "此处连接餐厨、起居与侧室。通道宽度和房间用途未经原图纸验证。"
	if view.photos.size() == total_evidence:
		for i in range(1, total_evidence):
			view.photos[i] = view.photos[i+1]
		view.photos.erase(total_evidence)
	show_evidence(view.photos.size()+1, title, context)
