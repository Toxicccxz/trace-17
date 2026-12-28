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
