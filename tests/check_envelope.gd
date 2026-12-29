extends SceneTree
## Look for holes between the rooms and the outside in the baked house. Rays
## leave from the middle of each room and must meet a surface before they are
## clear of the outer walls. Hinged doors are not baked, so their openings are
## filled with a plane first.
## godot --headless --path . --script res://tests/check_envelope.gd
const Plan := preload("res://scripts/world/helen_plan.gd")
const ROOMS := {
	"garage": [Vector3(-.86,1.2,11.0)], "passage": [Vector3(-2.1,1.4,7.0),Vector3(-2.1,1.6,4.6)],
	"hall": [Vector3(4.5,1.6,11.0),Vector3(3.4,1.6,13.2)], "kitchen": [Vector3(-1.1,1.6,.6)],
	"nook": [Vector3(.3,1.6,5.4)], "family": [Vector3(4.6,1.6,5.7)], "back": [Vector3(4.6,1.6,-.2)], "middle": [Vector3(1.8,1.6,3.0)],
	"cellar": [Vector3(3.2,-1.0,3.0),Vector3(4.2,-1.0,11.0)],
	"primary": [Vector3(-1.1,4.6,1.4)], "rear": [Vector3(3.9,4.6,1.2)], "landing": [Vector3(0.,4.6,6.1),Vector3(4.9,4.6,10.8)],
	"bath": [Vector3(4.6,4.6,6.1)], "study": [Vector3(-2.0,4.6,11.)], "front": [Vector3(.3,4.6,11.5)]}
const BOX := AABB(Vector3(-3.62,-2.6,-3.3),Vector3(10.84,8.9,17.6))
# Door openings: centre and half extents.
const LEAVES := [[Vector3(3.40,1.6,13.86),Vector3(1.0,1.2,.02)],[Vector3(-1.12,1.55,-2.94),Vector3(1.02,1.1,.02)]]
const RAYS := 5000


func _initialize() -> void:
	var began := Time.get_ticks_msec()
	var house: Node3D = load("res://scenes/helen.scn").instantiate()
	var shells := []
	for part: MeshInstance3D in house.find_children("*","MeshInstance3D",true,false):
		if part.mesh == null: continue
		var place := part.transform
		var up := part.get_parent()
		while up is Node3D and up != house:
			place = up.transform*place
			up = up.get_parent()
		var bounds := place*part.mesh.get_aabb()
		if bounds.get_longest_axis_size() < 1.2: continue
		shells.append([bounds.grow(.01),place.affine_inverse(),part.mesh.generate_triangle_mesh()])
	var holes := {}
	var total := 0
	for room: String in ROOMS:
		for eye: Vector3 in ROOMS[room]:
			for i in RAYS:
				# Even spread over the sphere, slightly flattened.
				var y := 1.-2.*(i+.5)/float(RAYS)
				var a := i*PI*(3.-sqrt(5.))
				var d := Vector3(cos(a)*sqrt(1.-y*y),y*.82,sin(a)*sqrt(1.-y*y)).normalized()
				total += 1
				var out := eye+d*30.
				var stop := false
				for leaf in LEAVES:
					if AABB(leaf[0]-leaf[1],leaf[1]*2.).intersects_segment(eye,out): stop = true
				for s in shells:
					if stop: break
					if not (s[0] as AABB).intersects_segment(eye,out): continue
					if not (s[2] as TriangleMesh).intersect_segment(s[1]*eye,s[1]*out).is_empty(): stop = true
				if not stop:
					var hit: Variant = BOX.intersects_segment(out,eye)
					if not holes.has(room): holes[room] = []
					holes[room].append((hit as Vector3).snapped(Vector3.ONE*.01) if hit != null else out)
	# From outside, a probe every 90 mm must meet the wall close to its face.
	for wall in [["west",Vector3(-4.2,0,0),Vector3.RIGHT,Vector3(-3.4,0,0),Vector2(-1.85,13.9)],["east",Vector3(7.9,0,0),Vector3.LEFT,Vector3(7.,0,0),Vector2(-1.85,13.9)],
			["north",Vector3(0,0,-2.9),Vector3.BACK,Vector3(0,0,-2.),Vector2(-3.35,6.95)],["south",Vector3(0,0,14.9),Vector3.FORWARD,Vector3(0,0,14.),Vector2(-3.35,6.95)]]:
		var across := Vector3.BACK if absf(wall[2].x)>.5 else Vector3.RIGHT
		var u: float = wall[4].x
		while u < wall[4].y:
			for k in 58:
				var from: Vector3 = wall[1]+across*u+Vector3.UP*(.32+k*.09)
				var to: Vector3 = from+wall[2]*(from-wall[3]).dot(-wall[2])+wall[2]*.46
				var stop := false
				total += 1
				for leaf in LEAVES:
					if AABB(leaf[0]-leaf[1]-Vector3.ONE*.1,leaf[1]*2.+Vector3.ONE*.2).intersects_segment(from-wall[2]*.6,to+wall[2]*.8): stop = true
				for s in shells:
					if stop: break
					if not (s[0] as AABB).intersects_segment(from,to): continue
					if not (s[2] as TriangleMesh).intersect_segment(s[1]*from,s[1]*to).is_empty(): stop = true
				if not stop:
					if not holes.has(wall[0]): holes[wall[0]] = []
					holes[wall[0]].append((to-wall[2]*.46).snapped(Vector3.ONE*.01))
			u += .09
	house.free()
	print("Envelope: ",total," rays in ",Time.get_ticks_msec()-began," ms")
	for room in holes: print("  ",room," ",holes[room].size()," open ",holes[room].slice(0,14))
	quit(0 if holes.is_empty() else 1)
