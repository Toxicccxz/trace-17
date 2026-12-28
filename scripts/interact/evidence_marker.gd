class_name EvidenceMarker
extends Node3D
## 黄色编号证物标记牌（A 字形），靠近可查看证物描述。

signal inspected(marker: EvidenceMarker)

var number := 1
var title := ""
var desc := ""
var viewed := false
var focus_offset := Vector3.ZERO  # 证物相对标记牌的位置（用于交互检测范围）

static var _mat: Material
static var _mat_dark: Material


func setup(n: int, t: String, d: String, focus := Vector3.ZERO, radius := 0.32) -> EvidenceMarker:
	number = n
	title = t
	desc = d
	focus_offset = focus
	_build(radius)
	return self


func _build(radius: float) -> void:
	if _mat == null:
		_mat = Mats.solid(Color(0.98, 0.78, 0.05), 0.42)
		_mat_dark = Mats.solid(Color(0.08, 0.07, 0.05), 0.5)
	var b := MeshBuilder.new()
	b.collide = false
	var w := 0.115
	var h := 0.115
	var dz := 0.055
	var slope := Vector2(h,dz).length()
	var cream := Mats.solid(Color("f6f4ed"),0.46)
	# 聚丙烯折牌。每面独立坐标系，阅读方向始终朝上，侧面开口。
	for s in [-1.0,1.0]:
		var frame := Basis(Vector3.UP,PI if s < 0 else 0.0) * Basis(Vector3.RIGHT,-atan2(dz,h))
		var center := Vector3(0,h*0.5+0.001,s*dz*0.5)
		b.xf = Transform3D(frame,center)
		b.bbox(_mat,Vector3.ZERO,Vector3(w,slope,0.0025),Basis.IDENTITY,Color.WHITE,0.0005)
		# 100 mm 比例尺及毫米刻度。印刷层不参与碰撞。
		for j in 10:
			b.box(cream if j%2 else _mat_dark,Vector3((j-4.5)*0.01,-0.052,0.00131),Vector3(0.010,0.008,0.00007))
		for j in 101:
			var length := 0.005 if j%10==0 else (0.003 if j%5==0 else 0.0015)
			b.box(_mat_dark,Vector3((j-50)*0.001,-0.048+length*0.5,0.00132),Vector3(0.00022,length,0.00008))
		for spec in [[str(number),0.002,0.00065,Game.ui_font_bold],["CSU  /  OH-017",0.049,0.000117,Game.mono_font]]:
			var l := Label3D.new()
			l.font = spec[3]
			l.text = spec[0]
			l.font_size = 112
			l.pixel_size = spec[2]
			l.modulate = Color("161713")
			l.outline_size = 0
			l.double_sided = false
			l.shaded = true
			l.basis = frame
			l.position = b.xf * Vector3(0,spec[1],0.0016)
			add_child(l)
	b.xf = Transform3D.IDENTITY
	b.cylinder(_mat, Vector3(-w/2,h,0),0.0021,w,24,Basis(Vector3.BACK,-PI/2))
	b.commit(self,"FoldingScale",true)
	var area := Area3D.new()
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = radius
	cs.shape = sp
	cs.position = Vector3(0, 0.12, 0) + focus_offset * 0.5
	area.add_child(cs)
	add_child(area)


func get_prompt() -> String:
	return ("重新拍摄  %02d" if viewed else "拍照取证  %02d") % number


func interact(_player: Node3D) -> void:
	viewed = true
	inspected.emit(self)
