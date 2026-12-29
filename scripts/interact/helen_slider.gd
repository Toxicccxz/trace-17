extends Door
## Two tracks. Only the moving leaf blocks the clear half of the opening.
## Parent origin is the left jamb as viewed from the kitchen.
const RUN := .893
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

func build(_paint:Color,_style:="slider",_broken:=false,_metal:=Color.WHITE) -> void:
	label_open = "推开后院玻璃门"
	label_close = "关上后院玻璃门"
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	add_child(_body)
	var b := MeshBuilder.new()
	b.collide = false
	var enamel := Mats.exterior("PaintedWood007A",.88,{"paint":Color("ece8db"),"contrast":.46,"grime":.24})
	var vinyl := Mats.solid(Color("454440"),.7)
	var seal := Mats.solid(Color("aaa69e"),.4,.4)
	var centre := Vector3(width*.5,height*.5,0)
	for side:float in [-1.,1.]:
		var rail := centre+X*(width*.5-.033)*side
		b.bbox(enamel,rail,Vector3(.066,height,.046),Basis.IDENTITY,Color.WHITE,.0035)
		b.box(vinyl,rail-X*.034*side,Vector3(.006,height-.066,.024))
		b.bbox(enamel,centre+UP*(height*.5-.037)*side,Vector3(width-.132,.074,.046),Basis.IDENTITY,Color.WHITE,.003)
		b.box(vinyl,centre+UP*(height*.5-.076)*side,Vector3(width-.132,.006,.024))
		var p := Vector3(.043,1.04,.027*side)
		b.bbox(seal,p,Vector3(.039,.244,.015),Basis.IDENTITY,Color.WHITE,.005)
		b.bbox(enamel,p+Z*.049*side,Vector3(.022,.202,.023),Basis.IDENTITY,Color.WHITE,.009)
		for s:float in [-1.,1.]:
			b.bbox(enamel,p+UP*.087*s+Z*.025*side,Vector3(.023,.027,.053),Basis.IDENTITY,Color.WHITE,.006)
			b.cylinder(vinyl,p+UP*.11*s+Z*.009*side,.003,.002,10,Basis(X,PI*.5))
	b.commit(_body,"SliderStiles")
	b.box(Mats.glass(Color(.32,.39,.43,.17),.08),centre,Vector3(width-.137,height-.151,.005))
	b.commit(_body,"DoubleGlazing",false).layers=8
	var cs := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(width,height,.053)
	cs.shape = slab
	cs.position = centre
	_body.add_child(cs)
	# The outer pane sits between the yard and the retracted handle.
	# Route hits on that fixed pane to this door, from either side.
	var fixed := StaticBody3D.new()
	fixed.name="FixedPane"
	var fixed_shape := CollisionShape3D.new()
	var fixed_box := BoxShape3D.new()
	fixed_box.size=Vector3(.919,height,.046)
	fixed_shape.position=Vector3(1.38,height*.5,-.065)
	fixed_shape.shape=fixed_box
	fixed.add_child(fixed_shape)
	add_child(fixed)
	_audio = AudioStreamPlayer3D.new()
	_audio.position = centre
	_audio.unit_size = 2.
	add_child(_audio)


func interact(player:Node3D) -> void:
	if _tween and _tween.is_running(): return
	var near := to_local(player.global_position)
	if is_open and absf(near.z)<.34 and near.x>-.28 and near.x<width+.26:
		if player.has_method("toast"): player.toast("请先让开玻璃门的滑轨。")
		return
	is_open = not is_open
	if is_open: opened.emit()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(_body,"position:x",RUN if is_open else 0.,.86).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_audio.volume_db=-8.
	_play_sound(false)
