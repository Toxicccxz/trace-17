extends Node
## Fixed viewpoints for checking assets, local shadows, LOD and exposure in the running scene.
const FRAMES := {
	"mudroom": [-2.069,.5,4.724,178,-34.5,1.46,65],
	"threshold_car": [-2.177,.083,6.478,162,-2,1.38,72],
	"oaksteps": [-2.212,.083,7.474,4,-17,1.402,71],
	"baygarden": [-.724,.041,-10.021,-177,-6,1.719,57],
	"gravel": [-4.263,.092,12.361,-4,-32,1.19,60],
	"backyard": [1.90,.018,-11.6,165,3,1.64,56],
	"stones": [1.125,.072,-6.556,151,-14,1.27,61],
	"chairs": [1.201,.072,-6.2,-149,-13,1.388,63],
	"grill": [-1.35,.072,-6.05,72,-13,1.461,62],
	"glassway": [-1.606,.5,-.836,1,-6,1.428,70],
	"lane": [-4.31,0,16.26,-3,-10,1.376,53],
	"alley": [-4.11,0,16.96,1,-12,1.39,60],
	"carentry": [-2.038,.5,4.601,-179,-36.4,1.5,72],
	"flagstones": [-4.27,.092,13.11,-3,-17,1.43,58],
	"drain": [-4.28,.092,5.46,179,-7,1.44,55],
	"garage": [-2.88,.072,13.42,-44,-10,1.767,69],
	"bays": [-.95,.072,8.35,160,-10,1.66,70],
	"foyer": [3.42,0.5,13.1,-30,-9],
	"stairs": [5.28,0.5,12.95,45,-2,1.5,66],
	"turn": [2.20,0.5,12.95,-22,-2,1.55,70],
	"vestibule": [5.25,0.5,10.9,-229,-9,1.55,66],
	"sideboard": [5.36,.5,9.08,0,-12,1.45,58],
	"arch": [3.72,.5,9.3,8,-6,1.55,62],
	"well": [3.72,0.5,12.72,63,-16,1.55,64],
	"landing": [5.35,3.2,9.51,125,-12,1.52,58],
	"passage": [2.10,3.2,8.40,24,-8,1.45,65],
	"threshold": [-.22,3.2,3.164,-180,-8,1.58,61],
	"railing": [3.66,3.2,12.956,27,-28,1.48,62],
	"bedside": [-1.314,3.2,3.80,41,-14,1.316,55],
	"frame": [-.52,3.2,2.90,47,-14,1.50,60],
	"rear": [1.848,3.2,3.172,-31,-16,1.41,68],
	"rear_lit": [4.998,3.2,2.821,51,-15,1.45,60],
	"passage_lit": [2.10,3.2,8.40,24,-8,1.45,65],
	"office_lit": [-1.38,3.2,10.40,163,-13,1.472,58],
	"studywide": [-1.30,3.2,12.55,28,-12,1.50,68],
	"suite": [.55,3.2,3.5,45,-12,1.552,64],
	"sports": [3.087,3.2,2.41,-43,-28,1.127,54],
	"satchel": [-.33,3.2,8.80,161,-28,1.034,54],
	"nightstand": [-.24,3.2,9.85,-127,-20,1.427,62],
	"shelves": [-1.32,3.2,9.25,92,-10,1.49,66],
	"scanner": [-1.83,3.2,9.04,117,-22,1.33,49],
	"master": [-.12,3.2,2.92,52,-13,1.508,62],
	"upstairs": [-.42,3.2,9.02,-160,-16,1.55,68],
	"screening": [3.464,-2.20,3.003,6.4,-26.81,1.593,57.7],
	"parlour": [5.55,.5,13.71,9,-8.4,1.45,68.2],
	"keys": [4.13,.5,11.08,-115,-19,1.44,47],
	"china": [4.28,.5,11.47,-73,-4,1.41,50],
	"dining": [3.30,.5,11.57,-48,-11,1.59,51],
	"doorway": [4.12,.5,4.865,179,-3,1.16,43],
	"massage": [4.03,-2.2,5.61,58,-21],
	"recliner": [2.18,-2.2,1.37,-63,-23,1.18,43],
	"seats": [2.12,-2.2,-.41,-113,-13,1.05,53],
	"corner": [3.58,-2.2,.91,36,-12,1.1,51],
	"office": [-1.38,3.2,10.40,163,-13,1.472,58],
	"computer": [-3.0,3.2,12.30,-132,-32],
	"dresser": [-.32,3.2,-.62,78,-24,1.425,64],
	"handbag": [-1.16,.5,2.49,-22,-32],
	"family": [3.05,.5,7.52,-56,-14,1.51,55],
	"basin": [3.31,.5,6.52,-42,-26,1.31,48],
	"television": [3.18,.5,5.51,-99,-12,1.29,46],
	"lower": [1.59,-2.2,6.49,-23,-12],
	"laundry": [4.25,-2.2,9.0,172,-12],
	"sofa": [.72,0.51,7.35,40,-20],
	"coffee": [.72,0.51,4.86,155,-28],
	"upholstery": [.62,0.51,6.9,60,-36],
	"counter": [-1.4,0.51,1.6,38,-14],
	"joinery": [-.9,0.51,1.4,60,-15],
	"duvet": [4.32,0.51,-1.43,-118,-29],
	"hall": [1.72,0.51,7.3,10,-9],
	"verge": [2.3,0,20.63,-64,-45],
	"grass": [6,0,20.67,-23,-32],
	"oak": [6.03,0,22.8,-25,18],
	"facade": [-.6,0,24,-12,10],
	"shutters": [-2.0,0,20,-22,3],
	"back": [6.46,0,-10.5,149,10],
	"steps": [1.3,0,18.76,-29,7],
	"cladding": [-.1,0,16.56,6,14],
	"gable": [-4.68,0,21,-42,21],
	"utility": [8.19,0,5.52,46,3],
	"west": [-2.2,0,23.82,77,2],
	"east": [8.2,0,23.7,-100,6],
	"table": [-2.06,0.51,2.41,-46,-26],
	"bed": [3.1,0.51,-0.19,-90,-17],
	"living": [.62,.5,7.20,42,-14,1.55,71],
	"front": [2.93,0,24,0,9.5],
	"galley": [.5,0.51,4.25,29,-10],
	"study": [3.55,0.51,7.21,-48,-12],
	"porch": [2.96,0.5,15.62,-20,-5],
	"curb": [-6.0,0,22.55,126,-4],
	"driveway": [0.6,0,21.73,43,-8],
	"police": [-7,0,24,101,-6],
	"sedan": [7,0,24,-103,-5],
	"bedwide": [2.89,0.51,-0.12,-90,-28],
	"bedclose": [3.36,0.51,-0.21,-94,-22],
	"detail": [-1.7,0.51,2.38,-40,-31],
	"window": [-.9,0.51,1.0,76,-19],
	"garden": [6.6,0,20.8,31,5],
}

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	while not get_tree().current_scene or not get_tree().current_scene.get_node_or_null("Player"):
		await get_tree().process_frame
	var world := get_tree().current_scene
	var p: Player = world.get_node("Player")
	while not p.enabled:
		await get_tree().process_frame
	var dir: String = Game.opts.get("shotdir","res://previews/frames")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	world.hud.visible = false
	var picks := str(Game.opts.get("lookbook","")).split(",",false)
	var frames := FRAMES.duplicate()
	for key in ["alley","carentry","baygarden"]:
		frames[key+"_torch"]=FRAMES[key]
	# --at=name:x,y,z,yaw,pitch,eye,fov;... adds loose viewpoints to a run.
	for spec in str(Game.opts.get("at","")).split(";",false):
		var numbers := []
		for part in spec.get_slice(":",1).split(","): numbers.append(float(part))
		frames[spec.get_slice(":",0)] = numbers
		picks.append(spec.get_slice(":",0))
	for title in frames:
		if picks.size() > 0 and picks[-1] in frames and not title in picks: continue
		var f: Array = frames[title]
		var switches := {"passage_lit":"LandingSwitch","office_lit":"StudySwitch","rear_lit":"BackSwitch","sports":"BackSwitch","studywide":"StudySwitch"}
		var plate: Node = world.find_child(switches[title],true,false) if title in switches else null
		if plate: plate.interact(p)
		p.set_physics_process(f.size()<6)
		p.head.position=Vector3.UP*(f[5] if f.size()>5 else Player.EYE)
		p.cam.fov=f[6] if f.size()>6 else 58.
		p.global_position = Vector3(f[0], f[1], f[2])
		p.velocity = Vector3.ZERO
		p.set_look(f[3],f[4])
		if title.ends_with("_torch"):
			# Framing locks the physics process, so place the actual hand lamp
			# at the same offset it has after the player stops turning.
			p.flashlight.global_transform=Transform3D(p.cam.global_basis,p.cam.global_transform*Vector3(.16,-.17,-.1))
			p.flashlight.visible=true
		await get_tree().create_timer(float(Game.opts.get("settle","1.65"))).timeout
		await RenderingServer.frame_post_draw
		var err := get_viewport().get_texture().get_image().save_png(dir.path_join(title + ".png"))
		if title.ends_with("_torch"): p.flashlight.visible=false
		if plate: plate.interact(p)
		print(title," ",error_string(err)," ",Engine.get_frames_per_second()," fps ",p.global_position," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	Game.finish()
