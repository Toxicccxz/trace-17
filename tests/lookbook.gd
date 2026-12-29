extends Node
## Fixed viewpoints for checking assets, local shadows, LOD and exposure in the running scene.
const FRAMES := {
	"mudroom": [-.455,.5,8.909,178,-34.5,1.46,65],
	"threshold_car": [-.563,.083,10.663,162,-2,1.38,72],
	"oaksteps": [-.598,.083,11.659,4,-17,1.402,71],
	"baygarden": [-.724,.041,-10.021,-177,-6,1.719,57],
	"gravel": [-7.863,.092,12.361,-4,-32,1.19,60],
	"backyard": [1.64,.018,-12.175,166,4,1.64,53],
	"stones": [1.125,.072,-6.556,151,-14,1.27,61],
	"chairs": [1.201,.072,-6.2,-149,-13,1.388,63],
	"grill": [-3.447,.072,-6.942,151,-15,1.461,65],
	"glassway": [-1.606,.5,-.836,1,-6,1.428,70],
	"lane": [-7.91,0,16.26,-3,-10,1.376,53],
	"alley": [-7.71,0,16.96,1,-12,1.39,60],
	"carentry": [-.424,.5,8.786,-179,-36.4,1.5,72],
	"flagstones": [-7.87,.092,13.11,-3,-17,1.43,58],
	"drain": [-7.88,.092,5.46,179,-7,1.44,55],
	"garage": [-6.143,.072,13.407,-44,-10,1.767,69],
	"bays": [-1.248,.072,13.32,38,-9,1.5,69],
	"foyer": [2.45,0.5,13.1,-33,-9],
	"stairs": [3.66,0.5,8.65,141,8],
	"landing": [4.93,3.2,9.51,125,-12,1.52,58],
	"passage": [1.67,3.2,8.825,19,-8,1.45,65],
	"threshold": [-.22,3.2,3.164,-180,-8,1.58,61],
	"railing": [2.958,3.2,12.956,24,-26,1.48,62],
	"bedside": [-1.397,3.2,2.174,131,-14,1.316,55],
	"frame": [-2.04,3.2,.82,152,-16,1.52,55],
	"rear": [1.848,3.2,3.172,-31,-16,1.41,68],
	"rear_lit": [4.998,3.2,2.821,51,-15,1.45,60],
	"passage_lit": [1.67,3.2,8.825,19,-8,1.45,65],
	"office_lit": [-3.135,3.2,10.377,153,-13,1.472,58],
	"studywide": [-5.58,3.2,12.37,-28,-12,1.50,68],
	"suite": [-5.96,3.2,4.61,-139,-12,1.552,64],
	"sports": [3.087,3.2,2.41,-43,-28,1.127,54],
	"satchel": [-.357,3.2,9.925,161,-28,1.034,54],
	"nightstand": [-2.017,3.2,10.601,-127,-20,1.427,62],
	"shelves": [-4.13,3.2,10.66,8,-10,1.49,55],
	"scanner": [-3.96,3.2,9.57,27,-22,1.33,49],
	"master": [-.626,3.2,1.225,116,-13,1.508,59],
	"upstairs": [.35,3.2,9.48,147,-17,1.51,65],
	"screening": [3.464,-2.20,3.003,6.4,-26.81,1.593,57.7],
	"parlour": [4.87,.5,13.71,7.24,-8.4,1.45,68.2],
	"keys": [4.13,.5,11.08,-115,-19,1.44,47],
	"china": [4.28,.5,11.47,-73,-4,1.41,50],
	"dining": [2.7,.5,11.57,-48,-11,1.59,51],
	"doorway": [4.39,.5,4.865,-180,-3,1.16,51],
	"massage": [4.03,-2.2,5.61,58,-21],
	"recliner": [2.18,-2.2,1.37,-63,-23,1.18,43],
	"seats": [2.12,-2.2,-.41,-113,-13,1.05,53],
	"corner": [3.58,-2.2,.91,36,-12,1.1,51],
	"office": [-3.135,3.2,10.377,153,-13,1.472,58],
	"computer": [-5.40,3.2,12.30,-132,-32],
	"dresser": [-.69,3.2,1.006,35,-25,1.425,62],
	"handbag": [-2.86,.5,1.70,68,-32],
	"family": [3.05,.5,7.52,-56,-14,1.51,55],
	"basin": [3.31,.5,6.52,-42,-26,1.31,48],
	"television": [3.18,.5,5.51,-99,-12,1.29,46],
	"lower": [1.59,-2.2,6.49,-23,-12],
	"laundry": [3.87,-2.2,9,160,-12],
	"sofa": [-5.66,0.51,4.56,-105,-20],
	"coffee": [-3.55,0.51,3.57,153,-28],
	"upholstery": [-3.72,0.51,4.41,-135,-36],
	"counter": [-2.59,0.51,1.01,38,-14],
	"joinery": [-3.48,0.51,0.14,1,-15],
	"duvet": [4.32,0.51,-1.43,-118,-29],
	"hall": [0.22,0.51,5.67,40,-11],
	"verge": [2.3,0,20.63,-64,-45],
	"grass": [6,0,20.67,-23,-32],
	"oak": [6.03,0,22.8,-25,18],
	"facade": [-2.4,0,24,-12,10],
	"shutters": [-5.6,0,20,-22,3],
	"back": [6.46,0,-10.5,149,10],
	"steps": [0.3,0,18.76,-29,7],
	"cladding": [-1.1,0,16.56,6,14],
	"gable": [-8.28,0,21,-42,21],
	"utility": [8.19,0,5.52,46,3],
	"west": [-5.8,0,23.82,77,2],
	"east": [8.2,0,23.7,-100,6],
	"table": [-2.94,0.51,2.6,44,-26],
	"bed": [3.1,0.51,-0.19,-90,-17],
	"living": [-1.08,0.51,6.16,62,-16],
	"front": [1.93,0,24,0,9.5],
	"galley": [-3.25,0.51,4.25,9,-10],
	"study": [3.55,0.51,7.21,-48,-12],
	"porch": [1.95,0.5,15.62,-20,-5],
	"curb": [-9.6,0,22.55,126,-4],
	"driveway": [-0.67,0,21.73,43,-8],
	"police": [-7,0,24,101,-6],
	"sedan": [7,0,24,-103,-5],
	"bedwide": [2.89,0.51,-0.12,-90,-28],
	"bedclose": [3.36,0.51,-0.21,-94,-22],
	"detail": [-2.89,0.51,2.23,47,-31],
	"window": [-2.34,0.51,0.7,76,-19],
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
	var picks := str(Game.opts.get("lookbook","")).split(",")
	var frames := FRAMES.duplicate()
	if not Game.reconstruction:
		# The old stairwell and the garage have a different floor plan.
		frames.merge({
			"garage": [-1.91,.072,12.63,53,-10],
			"foyer": [2.08,.5,13.1,-18,-7],
			"stairs": [2.1,.5,12.87,-43,2],
			"landing": [4.36,3.2,7.24,85,-7],
			"master": [-.59,3.2,1.16,115,-10],
			"upstairs": [.10,3.2,12.02,63,-10],
			"lower": [5.88,-2.2,6.7,24,-12]
		}, true)
	for key in ["alley","carentry","baygarden"]:
		frames[key+"_torch"]=FRAMES[key]
	for title in frames:
		if picks.size() > 0 and picks[0] in frames and not title in picks: continue
		var f: Array = frames[title]
		var switches := {"passage_lit":"LandingSwitch","office_lit":"StudySwitch","rear_lit":"BackSwitch","sports":"BackSwitch","studywide":"StudySwitch"}
		var plate: Node = world.find_child(switches[title],true,false) if Game.reconstruction and title in switches else null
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
