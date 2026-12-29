extends SceneTree
## Check the rendered surfaces in the baked reconstruction. The player's
## ramps and simplified guards cannot reveal joints hidden by other meshes.
## godot --headless --path . --script res://tests/check_joinery.gd
const Hall := preload("res://scripts/world/helen_hall.gd")
const Vestibule := preload("res://scripts/world/helen_mudroom.gd")
var checks := 0
var errors := {}


func _initialize() -> void:
	var house:Node3D = load("res://scenes/helen.scn").instantiate()
	var stairs:MeshInstance3D = house.get_node("HeroHouse")
	var passage:MeshInstance3D = house.find_child("TiledVestibule",true,false)
	var shell := stairs.mesh.generate_triangle_mesh()
	_check_flight(shell)
	_check_deck(shell)
	_check_casing(passage.mesh.generate_triangle_mesh())
	house.free()
	print("Joinery: ",checks," visual probes, failures by location: ",errors)
	quit(0 if errors.is_empty() else 1)


func _check(valid:bool,what:String) -> void:
	checks+=1
	if not valid: errors[what]=int(errors.get(what,0))+1


func _check_flight(mesh:TriangleMesh) -> void:
	# The rail must be continuous all the way from one post face to the
	# other. Probe both the crown and the open air above it every ~1 cm.
	var start := Hall.FIRST+Hall.POST*.5+.002
	var stop := Hall.LAST-Hall.POST*.5-.002
	for i in 281:
		var z := lerpf(start,stop,i/280.)
		var crown := Vector3(Hall.RAIL_X,Hall.FLOOR+Hall.RISE/Hall.N+
				Hall.RAIL_H+Hall.PITCH*(z-Hall.FIRST)+.043,z)
		# The post cap overhangs the rail at the first sample. Start
		# inside the air gap under that cap to test the joint itself.
		var hit := mesh.intersect_segment(crown+Vector3.UP*.01,crown-Vector3.UP*.01)
		_check(not hit.is_empty() and hit.position.distance_to(crown)<.001,"handrail crown")
		var finish := Vector3(Hall.RAIL_X+Hall.CHEEK*.5,.661,z)
		if Hall.FLOOR+.036+(z-Hall.START)*Hall.PITCH > finish.y+.01:
			hit=mesh.intersect_segment(finish+Vector3.RIGHT*.24,finish-Vector3.RIGHT*.02)
			_check(not hit.is_empty() and hit.position.distance_to(finish)<.001,"closed skirt")
	# Ray through the gap between the rake and the upper floor fascia.
	for i in 21:
		var p := Vector3(Hall.RAIL_X+.044,3.+i*.01,0.)
		_check(mesh.intersect_segment(p+Vector3.BACK*10.85,p+Vector3.BACK*11.55).is_empty(),"ceiling clearance")
	# Check the exposed tops of all treads, including the landing joint.
	for j in Hall.N:
		var p := Vector3(1.65,Hall.FLOOR+(j+1)*Hall.RISE/Hall.N,Hall.START+(j+.5)*Hall.STEP)
		var hit := mesh.intersect_segment(p+Vector3.UP*.12,p-Vector3.UP*.01)
		_check(not hit.is_empty() and hit.position.distance_to(p)<.001,"tread")


func _check_casing(mesh:TriangleMesh) -> void:
	# Cast from the camera side. The nearest visible face must be the
	# profiled trim, with an unobstructed opening immediately beside it.
	var face := Vestibule.BAY-Vestibule.PARTITION*.5
	for side:float in [-1.,1.]:
		for offset:float in [.016,.042,.065]:
			for i in 19:
				var y := .18+i*.105
				var x := Vestibule.MOTOR_X+side*(Vestibule.MOTOR_CLEAR*.5+offset)
				var p := Vector3(x,y,face)
				var hit := mesh.intersect_segment(p-Vector3.BACK*.48,p+Vector3.BACK*.02)
				_check(not hit.is_empty() and hit.position.z<face-.008 and hit.position.z>face-.022,"door casing")
		for i in 19:
			var p := Vector3(Vestibule.MOTOR_X+side*(Vestibule.MOTOR_CLEAR*.5-.02),.18+i*.105,face)
			_check(mesh.intersect_segment(p-Vector3.BACK*.48,p+Vector3.BACK*.12).is_empty(),"door opening")


# The player capsule can cross a narrow gap even if the visible floor is
# missing. Probe the arch itself and both sides of the 200 mm wall.
func _check_deck(shell:TriangleMesh) -> void:
	for i in 9:
		for z: float in [7.783,7.816,7.90,7.984,8.017]:
			var p := Vector3(2.74+i*.1475,Hall.FLOOR,z)
			var hit := shell.intersect_segment(p+Vector3.UP*.025,p-Vector3.UP*.025)
			_check(not hit.is_empty() and absf(hit.position.y-p.y)<.001,"dining threshold")
	# The upper deck is a separate mesh. Interior wall caps in the shell
	# must never appear at its finished height, even under a carpet.
	for i in 11:
		for p:Vector3 in [Vector3(-5.9+1.17*i,3.2,7.9), Vector3(.69,3.2,8.3+.49*i)]:
			var hit := shell.intersect_segment(p+Vector3.UP*.01,p-Vector3.UP*.01)
			_check(hit.is_empty(),"wall through upper floor")
