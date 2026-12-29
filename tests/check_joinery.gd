extends SceneTree
## Check the rendered surfaces in the baked reconstruction. The player's
## ramps and simplified guards cannot reveal joints hidden by other meshes.
## godot --headless --path . --script res://tests/check_joinery.gd
const Hall := preload("res://scripts/world/helen_hall.gd")
const Stair := preload("res://scripts/world/helen_stair.gd")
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
	# The curved rail must be continuous from one post to the other.
	for i in 281:
		var a := lerpf(Stair.GOING,Stair.TURN,i/280.)
		var crown := Stair.at(Stair.RAIL,a,Stair.pitch(a)+Stair.RAIL_H+.037)
		var hit := mesh.intersect_segment(crown+Vector3.UP*.012,crown-Vector3.UP*.012)
		_check(not hit.is_empty() and hit.position.distance_to(crown)<.003,"handrail crown")
	for j in Stair.N-1:
		for r: float in [Stair.STRING+.12,1.6,1.95]:
			for f: float in [.2,.5,.8]:
				var p := Stair.at(r,(j+f)*Stair.GOING,Stair.pitch(j*Stair.GOING))
				var hit := mesh.intersect_segment(p+Vector3.UP*.12,p-Vector3.UP*.01)
				_check(not hit.is_empty() and hit.position.distance_to(p)<.001,"tread")
	# Standing height on both flights, over the line people walk.
	for i in 60:
		var a := lerpf(-4.,Stair.TURN,i/59.)
		for r: float in [1.5,1.62,1.8]:
			var p := Stair.at(r,a,maxf(Stair.FLOOR,Stair.pitch(a))+.03)
			_check(mesh.intersect_segment(p,p+Vector3.UP*1.95).is_empty(),"headroom upstairs flight")
		var z := lerpf(9.2,12.2,i/59.)
		for x: float in [2.05,2.2,2.45]:
			var q := Vector3(x,Stair.FLOOR-Stair.RISE+Hall.RISE/Hall.RUN*(z-Hall.START+.4)+.21,z)
			_check(mesh.intersect_segment(q,q+Vector3.UP*1.86).is_empty(),"headroom basement flight")
	# No view past the string into the closed space below the first steps.
	for i in 40:
		var a := lerpf(16.,Stair.PANEL-2.,i/39.)
		var p := Stair.at(Stair.STRING-.2,a,Stair.FLOOR+.13)
		_check(not mesh.intersect_segment(p,Stair.at(Stair.STRING+.03,a,Stair.FLOOR+.13)).is_empty(),"closed panel")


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
			var p := Vector3(2.91+i*.156,Hall.FLOOR,z)
			var hit := shell.intersect_segment(p+Vector3.UP*.025,p-Vector3.UP*.025)
			_check(not hit.is_empty() and absf(hit.position.y-p.y)<.001,"dining threshold")
	# The upper deck is a separate mesh. Interior wall caps in the shell
	# must never appear at its finished height, even under a carpet.
	for i in 11:
		for p:Vector3 in [Vector3(-2.9+.92*i,3.2,7.9), Vector3(.69,3.2,8.3+.49*i)]:
			var hit := shell.intersect_segment(p+Vector3.UP*.01,p-Vector3.UP*.01)
			_check(hit.is_empty(),"wall through upper floor")
