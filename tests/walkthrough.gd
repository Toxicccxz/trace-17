extends Node
## 从主场景进入，依次向窗口投递真实按钮事件、按移动方向穿过门洞，再拍摄实机照片。
var failures := 0
var world: Node
var p: Player
var out: String
var _district_children: Array[Node] = []


func _ready() -> void:
	get_tree().node_added.connect(_track_district)
	out = Game.opts.get("shotdir","res://previews/play")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	call_deferred("_run")


func _footing(expected: StringName) -> void:
	var found: StringName = Player.Footsteps.surface_at(p.global_position)
	_expect(found == expected, "footsteps on %s (%s)" % [expected, found])


func _expect(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL / " + msg)
	else:
		print("PASS / ",msg)


func _shot(id: String, settle := 0.5) -> void:
	await get_tree().create_timer(settle).timeout
	await RenderingServer.frame_post_draw
	var path := out.path_join(id + ".png")
	var img := get_viewport().get_texture().get_image()
	_expect(img.save_png(path) == OK, id + " • " + str(Engine.get_frames_per_second()) + " fps")


func _key(code: Key) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		get_viewport().push_input(key,true)


func _walk_to(z: float) -> void:
	var start := p.global_position
	Input.action_press("move_forward")
	var deadline := Time.get_ticks_msec() + 13000
	while p.global_position.z > z and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await get_tree().create_timer(0.32).timeout
	print("walk ",start," -> ",p.global_position)
	_expect(p.global_position.z <= z + 0.1, "reach z="+str(z))


# Accelerate and brake using the same controls as a player.
func _stride(axis:int, goal:float) -> void:
	var s := signf(goal-p.position[axis])
	p.set_look(-90.*s if axis==0 else (180. if s>0. else 0.),-12.)
	var start := p.position
	Input.action_press("move_forward")
	var until := Time.get_ticks_msec()+11000
	while (goal-p.position[axis])*s > .062 and Time.get_ticks_msec()<until:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await get_tree().create_timer(.19).timeout
	print("level walk ",start," -> ",p.position)
	_expect(absf(p.position[axis]-goal)<.22,"walk axis %d to %.2f" % [axis,goal])


func _floors() -> void:
	await _stride(2,12.98)
	await _stride(0,2.15)
	await _stride(2,6.82)
	_expect(p.is_on_floor() and absf(p.position.y+2.2)<.05,"reached basement")
	_footing(&"wood")
	await _stride(0,2.70)
	await _stride(2,2.64)
	_expect(p.position.z<2.87,"reached theatre seating")
	await _stride(2,6.82)
	await _stride(0,2.15)
	await _stride(2,13.08)
	_expect(absf(p.position.y-.5)<.05,"returned from basement")
	await _stride(0,4.24)
	await _stride(2,8.91)
	await _stride(0,3.30)
	await _stride(2,5.43)
	await _stride(0,1.76)
	await _check_garage()
	await _stride(2,5.43)
	await _stride(0,3.30)
	await _stride(2,8.91)
	await _stride(0,4.24)
	await _stride(2,10.17)
	await _turn_stair(true)
	_expect(p.is_on_floor() and absf(p.position.y-3.2)<.05,"reached upstairs")
	await _stride(2,13.17)
	await _stride(0,4.45)
	await _stride(2,9.10)
	await _upper_rooms()
	await _stride(2,13.17)
	await _stride(0,2.80)
	await _turn_stair(false)
	await _stride(0,4.24)
	_expect(absf(p.position.y-.5)<.05,"returned from upstairs")


# Follow the middle of the curved flight, steering like a player would.
func _turn_stair(up:bool) -> void:
	const Stair := preload("res://scripts/world/helen_stair.gd")
	var angles := []
	for i in 14: angles.append(lerpf(-9.,Stair.TURN+7.,i/13.))
	if not up: angles.reverse()
	for a: float in angles:
		var goal := Stair.at(1.62,a)
		var until := Time.get_ticks_msec()+4000
		while Time.get_ticks_msec()<until:
			var d := Vector2(goal.x-p.position.x,goal.z-p.position.z)
			if d.length()<.13: break
			p.set_look(rad_to_deg(atan2(-d.x,-d.y)),-10.)
			Input.action_press("move_forward")
			await get_tree().physics_frame
		_expect(Vector2(goal.x-p.position.x,goal.z-p.position.z).length()<.2,"curved stair at %.0f degrees" % a)
	Input.action_release("move_forward")
	await get_tree().create_timer(.19).timeout


func _switch(id:String,initial:bool) -> void:
	var sw: Node3D = world.find_child(id,true,false)
	_expect(sw != null and sw.get("on")==initial,id+" initial state")
	if not sw: return
	var bulb := sw.get_node("Pendant0/Light") as OmniLight3D
	var delta := sw.global_position-p.cam.global_position
	p.set_look(rad_to_deg(atan2(-delta.x,-delta.z)),rad_to_deg(asin(delta.normalized().y)))
	await get_tree().create_timer(.29).timeout
	_expect(p._target==sw,id+" reachable switch")
	if p._target != sw: return
	for expected in [not initial,initial]:
		_key(KEY_E)
		await get_tree().create_timer(.16).timeout
		_expect(sw.get("on")==expected and (bulb.light_energy>.01)==expected,id+" toggle "+str(expected))


func _upper_rooms() -> void:
	await _stride(0,2.10)
	await _stride(2,7.43)
	await _switch("LandingSwitch",false)
	await _stride(2,6.12)
	await _switch("BathSwitch",false)
	await _stride(0,3.44)
	_footing(&"tile")
	await _stride(0,1.65)
	await _stride(2,2.8)
	_footing(&"carpet")
	await _switch("BackSwitch",false)
	await _stride(2,6.57)
	await _stride(0,-.16)
	await _stride(2,2.30)
	_expect(p.position.y>3.14,"entered primary bedroom")
	_footing(&"wood")
	await _switch("PrimarySwitch",true)
	var sight := PhysicsRayQueryParameters3D.create(Vector3(-.22,4.78,3.56),Vector3(-.22,4.68,9.),1,[p.get_rid()])
	_expect(p.get_world_3d().direct_space_state.intersect_ray(sight).is_empty(),"open view across the upper hall")
	await _stride(2,9.69)
	_footing(&"carpet")
	await _switch("FrontSwitch",true)
	await _stride(2,7.42)
	await _stride(0,-1.58)
	await _stride(2,9.57)
	await _stride(0,-1.80)
	await _switch("StudySwitch",false)
	await _stride(2,11.45)
	_expect(p.position.y>3.14 and p.position.z>11.2 and p.position.x< -1.2,"entered street-facing office")
	await _stride(2,9.57)
	await _stride(0,-1.58)
	await _stride(2,7.42)
	await _stride(0,2.10)
	await _stride(2,9.10)
	await _stride(0,4.45)


func _sight_line() -> void:
	var seat := world.get_node("Settee") as StaticBody3D
	# The curved flight hides the left leaf. The right one stays in view.
	var door := world.hero.doors.secondary as Door
	var start := seat.global_position + Vector3(-.42,1.16,.015)
	var end := door.to_global(Vector3(.58,1.23,0))
	var ray := PhysicsRayQueryParameters3D.create(start,end+(end-start).normalized()*.14)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(ray)
	var obj: Node = hit.get("collider")
	_expect(obj != null and (obj == door or door.is_ancestor_of(obj)), "seated sight line from sofa reaches closed front door")


# Remember the district children as they enter. A name collision can
# displace an instance from get_children() long before the player spawns.
func _track_district(node: Node) -> void:
	var parent := node.get_parent()
	if parent and parent.name == &"Birchwood":
		_district_children.append(node)


func _check_district() -> void:
	get_tree().node_added.disconnect(_track_district)
	var district := world.get_node("Birchwood")
	var missing := PackedStringArray()
	for child in _district_children:
		if is_instance_valid(child) and not child.is_queued_for_deletion() and district.get_node_or_null(NodePath(child.name)) != child:
			missing.append(child.name)
	_expect(not _district_children.is_empty() and missing.is_empty(),
			"district children remain reachable" + ("" if missing.is_empty() else " / " + ", ".join(missing)))
	_district_children.clear()


# Validate both the live doorway arcs and the actual presets used by --view.
# Ignore only a thin strip at shoe level so the sill isn't counted as furniture.
func _clearances() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := p.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = p.collision_mask
	var feet := CapsuleShape3D.new()
	feet.radius = Player.RADIUS
	feet.height = 1.75
	query.shape = feet
	for id in world.VIEWS:
		var spot: Vector3 = world.view_pose(id)[0]
		query.transform = Transform3D(Basis.IDENTITY,spot+Vector3.UP*.925)
		var overlap := space.intersect_shape(query,1)
		_expect(overlap.is_empty(),"clear spawn "+id+_obstacle(overlap))
	for id in world.hero.doors:
		var d: Door = world.hero.doors[id]
		var slide := d.has_node("FixedPane")
		var slab := BoxShape3D.new()
		slab.size = Vector3(d.width-.008,d.height-.025,d.thick)
		query.shape = slab
		query.exclude = [d._body.get_rid()]
		var steps := 90 if slide else ceili(absf(d.open_deg))
		var overlap: Array[Dictionary] = []
		for i in steps+1:
			var t := d.open_deg*i/float(steps)
			var pose := Transform3D(Basis(Vector3.UP,deg_to_rad(d.base_yaw_deg+(0. if slide else t))),d.global_position)
			query.transform = pose.translated_local(Vector3(d.width*.5+(t if slide else 0.),d.height*.5,d._body.position.z))
			overlap = space.intersect_shape(query,1)
			if not overlap.is_empty(): break
		_expect(overlap.is_empty(),"clear door travel "+id+_obstacle(overlap))


func _obstacle(results: Array[Dictionary]) -> String:
	return "" if results.is_empty() else " against "+str(world.get_path_to(results[0].collider))


func _interrupt_door(d: Door, start: Vector3, block: Vector3) -> void:
	_place(start,0.,0.)
	d.interact(p)
	await get_tree().create_timer(1.4).timeout
	_expect(d.is_open and not d._moving,d.name+" opens")
	d.interact(p)
	await get_tree().create_timer(.12).timeout
	_place(block,0.,0.)
	await get_tree().create_timer(1.).timeout
	_expect(d._waiting and p.global_position.distance_to(block)<.10,d.name+" stopped without pushing player")
	_place(start,0.,0.)
	await get_tree().create_timer(1.).timeout
	_expect(not d._moving and not d.is_open and is_zero_approx(d._angle),d.name+" closes after player moves away")


func _check_garage() -> void:
	# From the middle hall through the sitting corner to the passage door.
	var door := world.hero.doors.garage as Door
	await _stride(2,4.72)
	await _stride(0,-.36)
	p.set_look(90.,-20.)
	await get_tree().create_timer(.19).timeout
	_expect(p._target == door,"garage door ray")
	if p._target != door: return
	_key(KEY_E)
	await get_tree().create_timer(1.27).timeout
	_expect(door.is_open,"garage door opens")
	await _stride(0,-2.60)
	_expect(p.position.x< -1.2 and p.is_on_floor(),"entered garage corridor")
	_footing(&"tile")
	await _stride(0,-2.084)
	await _stride(2,6.625)
	_expect(absf(p.position.y-.08)<.05,"descended three oak steps")
	await _stride(0,-2.674)
	var motor:=world.hero.doors.motor as Door
	p.set_look(180.,-19.)
	await get_tree().create_timer(.35).timeout
	_expect(p._target==motor,"garage inner door ray")
	if p._target==motor:
		_key(KEY_E)
		await get_tree().create_timer(1.36).timeout
		_expect(motor.is_open,"garage inner door opens")
		await _stride(2,8.44)
		_footing(&"concrete")
		await _stride(2,6.625)
		await _aim_door(motor,Vector3(.72,1.,0))
		_expect(not motor.is_open,"garage door closes after return")
	await _stride(0,-2.084)
	await _stride(2,4.72)
	_expect(absf(p.position.y-.5)<.04,"climbed back to upper tile")
	await _stride(0,-.36)
	p.set_look(90.,-17.)
	await get_tree().create_timer(.22).timeout
	if p._target == door: _key(KEY_E)
	await get_tree().create_timer(1.1).timeout
	await _stride(0,1.76)


func _aim_door(door:Door,at:Vector3) -> void:
	var vector := (door._body.to_global(at)-p.cam.global_position).normalized()
	p.set_look(rad_to_deg(atan2(-vector.x,-vector.z)),rad_to_deg(asin(vector.y)))
	await get_tree().create_timer(.32).timeout
	_expect(p._target==door,"interactive ray at "+door.name)
	if p._target==door:
		_key(KEY_E)
		await get_tree().create_timer(1.32).timeout


func _grounds() -> void:
	_place(Vector3(-4.23,.15,15.94),0.,-12.)
	await get_tree().create_timer(.66).timeout
	await _stride(2,8.2)
	_footing(&"concrete")
	await _stride(2,-.47)
	# Between the bags and the bins, then round the toe of the fan steps.
	await _stride(2,-4.42)
	await _stride(0,-2.25)
	await _stride(2,-5.40)
	await _stride(0,-1.632)
	_footing(&"concrete")
	await _stride(2,-4.85)
	var slider:=world.hero.doors.back as Door
	await _aim_door(slider,Vector3(.45,1.12,0))
	_expect(slider.is_open,"slider opens from patio")
	if not slider.is_open: return
	await _stride(2,-1.708)
	_expect(absf(p.position.y-.502)<.05,"crossed slider track from patio")
	_footing(&"tile")
	await _aim_door(slider,Vector3(.164,.94,0))
	_expect(not slider.is_open,"slider closes from kitchen")
	await _aim_door(slider,Vector3(.42,1.15,0))
	_expect(slider.is_open,"slider opens from kitchen")
	if not slider.is_open: return
	await _stride(2,-3.011)
	slider.interact(p)
	_expect(slider.is_open,"slider waits for person on threshold")
	await _stride(2,-4.621)
	_expect(absf(p.position.y-.07)<.05,"walked down fan steps")
	await _aim_door(slider,Vector3(.18,1.06,0))
	_expect(not slider.is_open,"slider closes from patio")


func _place(pos: Vector3, yaw: float, pitch: float) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.set_look(yaw,pitch)


func _run() -> void:
	await get_tree().process_frame
	var scene := get_tree().current_scene
	if not Game.opts.has("view"):
		await _shot("01-map",1.4)
		var pos: Vector2 = scene.marker.position + scene.marker.pivot_offset
		for down in [true,false]:
			var click := InputEventMouseButton.new()
			click.position = pos
			click.global_position = pos
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			get_viewport().push_input(click,true)
		await get_tree().process_frame
		_expect(scene.state in ["preparing","flight"], "map pin accepts click")
		if scene.state not in ["preparing","flight"]:
			Game.finish(1)
			return
		var ready_by := Time.get_ticks_msec() + 55000
		while scene.state == "preparing" and Time.get_ticks_msec() < ready_by:
			await get_tree().process_frame
		_expect(scene.state == "flight","map leaves after warm-up")
		await _shot("02-orbit",3.4)
	var deadline := Time.get_ticks_msec() + 55000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		world = get_tree().current_scene
		if not world or world.scene_file_path != Game.NEIGHBORHOOD_SCENE: continue
		if world.get("player"):
			p = world.player
			if p.enabled: break
			if world._cine and world._cine_t > 1.65 and world._cine_t < 1.91:
				await _shot("03-aerial",0.3)
	_expect(p != null and p.enabled, "control transferred")
	if not p or not p.enabled:
		Game.finish(1)
		return
	_check_district()
	await _clearances()
	if Game.opts.has("clearance_only"):
		await _interrupt_door(world.hero.doors.front,Vector3(2.93,.5,15.2),Vector3(3.06,.5,13.69))
		await _interrupt_door(world.hero.doors.back,Vector3(-1.63,.5,-1.708),Vector3(-1.63,.52,-2.948))
		print("RESULT / failures = ",failures)
		Game.finish(0 if failures == 0 else 1)
		return
	if Game.opts.has("grounds_only"):
		_place(Vector3(1.76,.51,5.43),90.,-15.)
		await get_tree().create_timer(.74).timeout
		await _check_garage()
		await _grounds()
		print("RESULT / failures = ",failures)
		Game.finish(0 if failures == 0 else 1)
		return
	if Game.opts.has("upper_only"):
		_place(Vector3(4.05,3.23,9.10),0.,-10.)
		await get_tree().create_timer(.75).timeout
		await _upper_rooms()
		print("RESULT / failures = ",failures)
		Game.finish(0 if failures == 0 else 1)
		return
	if Game.opts.has("stairs_only"):
		# The curved flight on its own, up and down, plus both guards.
		_place(Vector3(4.24,.51,10.17),90.,-10.)
		await get_tree().create_timer(.6).timeout
		await _turn_stair(true)
		_expect(p.is_on_floor() and absf(p.position.y-3.2)<.05,"reached upstairs")
		await _turn_stair(false)
		await _stride(0,4.24)
		_expect(absf(p.position.y-.5)<.05,"returned from upstairs")
		print("RESULT / failures = ",failures)
		Game.finish(0 if failures == 0 else 1)
		return
	if Game.opts.has("storeys_only"):
		_place(Vector3(2.93,.51,12.87),0.,-10.)
		await get_tree().create_timer(.75).timeout
		await _floors()
		print("RESULT / failures = ",failures)
		Game.finish(0 if failures == 0 else 1)
		return
	if Game.opts.has("living_only"):
		# Skip the arrival and the storeys. Start at the foot of the stairs.
		_place(Vector3(4.24,.51,10.17),0.,-10.)
		await get_tree().create_timer(.75).timeout
	else:
		await _arrive()
		await _floors()
	# The foot of the curved flight stands in line with the arch. Walk round it.
	await _stride(2,8.91)
	await _stride(0,3.30)
	p.set_look(0,-7)
	await _walk_to(6.36)
	_footing(&"wood")
	p.set_look(-83,-16)
	await _shot("08-living",1.2)
	await get_tree().physics_frame
	_sight_line()
	p.hud.view.showing = true
	await _shot("10-television",0.7)
	_expect(not p._target,"free camera in television room")
	_key(KEY_E)
	await _shot("11-note",0.7)
	_expect(p.hud.view.photos.size()==1,"in-game capture")
	_key(KEY_TAB)
	await _shot("12-album",0.25)
	_expect(p.in_album and p.hud.view.reviewing,"album open")
	_key(KEY_TAB)
	_expect(not p.in_album,"album closes")
	_key(KEY_F)
	_expect(p.flashlight.visible,"flashlight on")
	_key(KEY_F)
	_key(KEY_F2)
	_expect(world._performance and get_viewport().scaling_3d_scale < 0.8, "performance mode")
	await get_tree().create_timer(0.5).timeout
	_key(KEY_F2)
	_expect(not world._performance and get_viewport().scaling_3d_scale == 1.0, "native mode")
	p.hud.view.showing = false
	_place(Vector3(.58,0.51,4.62),52,-47)
	Input.action_press("crouch")
	await _shot("13-floor",1.4)
	_expect(p.head.position.y < 1.08,"crouch")
	Input.action_release("crouch")
	_place(Vector3(.56,0.51,2.62),32,-13)
	await _shot("14-kitchen",1.35)
	_place(Vector3(2.92,0.51,0.65),-62,-15)
	await _shot("15-bedroom",1.3)
	_footing(&"wood")
	_place(Vector3(.56,0.51,2.20),20,-13)
	_footing(&"tile")
	_expect(p.hud.view.photos.get(1,[""])[0] == "电视间","photograph has period context")
	for i in 12:
		p.hud.record_room(p.global_position)
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	_expect(p.hud.view.photos.size()==12 and p.hud.view.photos[1][0]=="餐厨区","12-photo rolling album")
	await _grounds()
	print("RESULT / failures = ",failures)
	Game.finish(0 if failures == 0 else 1)


# Lawn, front door and foyer, up to the closed door behind the visitor.
func _arrive() -> void:
	_expect(p.hud.view.total==12 and p.hud.view.photos.is_empty(),"empty 12-photo album")
	_expect(not world.hero.doors.back.is_open,"intact back door")
	await _shot("04-yard",1.25)
	_expect(Game.cloud_coverage == 0.0,"cloud cover cleared")
	p.hud.view.showing = false
	await _shot("05-front",0.12)
	_footing(&"grass" if p.global_position.z > 23.03 else &"concrete")
	await _walk_to(15.48)
	_footing(&"concrete")
	p.set_look(0,-16)
	p.hud.view.showing = true
	await _shot("06-door")
	var door: Door = world.hero.doors.front
	_expect(p._target == door, "front door ray")
	_key(KEY_E)
	await get_tree().create_timer(1.45).timeout
	_expect(door.is_open and door._angle > 88, "latch opens")
	await _shot("07-entrance")
	await _walk_to(12.21)
	_expect(p.global_position.z < 12.50 and p.is_on_floor(),"entered house")
	_footing(&"wood")
	p.hud.view.showing = false
	p.set_look(-31,-9)
	await _shot("09-foyer")
	p.set_look(163,-19)
	var handle := door.to_global(Vector3(0.4,1.12,0))
	var d := (handle-p.cam.global_position).normalized()
	p.set_look(rad_to_deg(atan2(-d.x,-d.z)),rad_to_deg(asin(d.y)))
	await get_tree().create_timer(0.18).timeout
	_key(KEY_E)
	await get_tree().create_timer(1.15).timeout
	_expect(not door.is_open,"close door from inside")
