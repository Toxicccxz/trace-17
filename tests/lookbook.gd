extends Node
## Fixed viewpoints for checking assets, local shadows, LOD and exposure in the running scene.
const FRAMES := {
	"west": [-5.8,0,17.82,77,2],
	"east": [8.2,0,17.7,-100,6],
	"table": [-2.94,0.51,2.6,44,-26],
	"bed": [3.1,0.51,-0.19,-90,-17],
	"living": [-0.85,0.51,6.45,62,-16],
	"front": [-1,0,17.8,0,0],
	"galley": [-3.25,0.51,4.25,9,-10],
	"study": [3.0,0.51,7.4,-48,-12],
	"porch": [-1.0,0.51,9.4,0,-6],
	"curb": [-9.6,0,16.55,126,-4],
	"police": [-7,0,18,101,-6],
	"sedan": [7,0,18,-103,-5],
	"bedwide": [2.89,0.51,-0.12,-90,-28],
	"bedclose": [3.36,0.51,-0.21,-94,-22],
	"detail": [-2.89,0.51,2.23,47,-31],
	"window": [-2.34,0.51,0.7,76,-19],
	"garden": [5.8,0,14,48,-3]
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
	var dir: String = Game.opts.get("shotdir","res://previews/realism")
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

