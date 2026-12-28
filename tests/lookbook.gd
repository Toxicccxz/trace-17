extends Node
## Fixed viewpoints for checking assets, local shadows, LOD and exposure in the running scene.
const FRAMES := {
	"garage": [-1.91,.072,12.63,53,-10],
	"foyer": [2.08,0.5,13.1,-18,-7],
	"stairs": [2.1,0.5,12.87,-43,2],
	"landing": [4.36,3.2,7.24,85,-7],
	"master": [-0.22,3.2,0.72,115,-10],
	"upstairs": [-0.22,3.2,12.02,63,-10],
	"lower": [5.88,-2.2,6.7,24,-12],
	"laundry": [3.87,-2.2,9,160,-12],
	"sofa": [-5.89,0.51,4.56,-105,-20],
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
	"living": [-0.85,0.51,6.45,62,-16],
	"front": [1.93,0,24,0,9.5],
	"galley": [-3.25,0.51,4.25,9,-10],
	"study": [3.0,0.51,7.4,-48,-12],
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
	for title in FRAMES:
		if picks.size() > 0 and picks[0] in FRAMES and not title in picks: continue
		var f: Array = FRAMES[title]
		p.global_position = Vector3(f[0], f[1], f[2])
		p.velocity = Vector3.ZERO
		p.set_look(f[3],f[4])
		await get_tree().create_timer(float(Game.opts.get("settle","1.65"))).timeout
		await RenderingServer.frame_post_draw
		var err := get_viewport().get_texture().get_image().save_png(dir.path_join(title + ".png"))
		print(title," ",error_string(err)," ",Engine.get_frames_per_second()," fps ",p.global_position," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

