extends RefCounted
const Plan := preload("res://scripts/world/helen_plan.gd")
## Helen Avenue 的外壳、楼板与前厅。住宅内部为推定的游戏布局。
## 楼梯见 helen_hall.gd。
var k: HouseKit
var b: MeshBuilder
var plaster := Mats.painted_wall()
var stone := Mats.pbr("floor_tiles_06",2.8,Color("e5e0d7"),{"rough":.75})
var plaster_top := Mats.ceiling_paint()


func build(root:Node3D,kit:HouseKit) -> void:
	k=kit
	b=k.b
	var prior := b.bevel
	b.bevel=0.
	b.collide=true
	_envelope()
	_entry()
	preload("res://scripts/world/helen_hall.gd").new().build(root,k)
	preload("res://scripts/world/helen_piano.gd").new().build(root)
	preload("res://scripts/world/helen_dining.gd").new().build(root)
	b.collide=true
	b.bevel=prior


func _envelope() -> void:
	# 连续的砖墙和浇筑混凝土基础。带窗上层外墙也有室内面。
	for x:float in [Plan.WEST-.1,6.9]:
		if x > 0.:
			b.box(k.foundation,Vector3(x,.197,3.1),Vector3(.20,.5,9.8))
		else:
			# The stem wall is left out below the side door.
			for run in [[-1.8,Plan.SIDE_DOOR-.45],[Plan.SIDE_DOOR+.45,8.]]:
				b.box(k.foundation,Vector3(x,.197,(run[0]+run[1])*.5),Vector3(.20,.5,run[1]-run[0]))
		b.box(k.foundation,Vector3(x,.196,10.9),Vector3(.2,.5,5.8))
		var z0 := 8. if x < 0. else 13.8
		var z1 := 13.8 if x < 0. else 8.
		var cuts := []
		if x > 0.:
			cuts.append({"s0":4.0,"s1":5.45,"y0":1.23,"y1":2.62})
			k.window_real(Vector3(x,1.925,9.075),Vector3.FORWARD,Vector3.RIGHT,1.45,1.39,.2)
			b.collide = true
		k.wall(Vector2(x,z0),Vector2(x,z1),.445,3.2,.20,cuts,
			[k.brick,Color.WHITE,false],[plaster,Color.WHITE,false,true],k.enamel)
		var windows: Array = []
		# The bed head and the linen closet leave one sash on the lane.
		for z:float in ([1.,5.6,10.35] if x>0. else [12.05]):
			windows.append(Vector3(x,4.7,z))
		_upwall(Vector2(x,-1.8 if x<0 else 13.8),Vector2(x,13.8 if x<0 else -1.8),windows,1.1)
	b.box(k.foundation,Vector3((Plan.SKIN+7.)*.5,.195,-1.9),Vector3(7.-Plan.SKIN,.50,.2))
	_upwall(Vector2(7,-1.90),Vector2(Plan.SKIN,-1.90),
		[Vector3(Plan.REAR_WINDOWS[0],4.7,-1.9),Vector3(Plan.REAR_WINDOWS[1],4.7,-1.9)],1.76)


func _upwall(a: Vector2, d: Vector2, windows:Array, w:float) -> void:
	var v := (d-a).normalized()
	var dir := Vector3(v.x,0,v.y)
	var normal := Vector3(-v.y,0,v.x)
	var ops := []
	for c:Vector3 in windows:
		var mid := (Vector2(c.x,c.z)-a).dot(v)
		ops.append({"s0":mid-w*.5,"s1":mid+w*.5,"y0":3.89,"y1":5.51})
	k.wall(a,d,3.2,5.98,.2,ops,[k.brick,Color.WHITE,false],[plaster,Color.WHITE,false],k.enamel)
	for c:Vector3 in windows:
		k.window_real(c,dir,normal,w,1.62,.2)
		b.collide=false
		b.bbox(k.foundation,c+normal*.106-Vector3.UP*.865,Vector3(w+.21,.092,.157),Basis(dir,Vector3.UP,normal),Color.WHITE,.008)
	b.collide=false
	var p := Vector3(a.x,3.20,a.y)-normal*.10
	k._moulding(p,dir*(d-a).length(),Vector3.UP,-normal,HouseKit.BASE)
	k._moulding(p+Vector3.UP*2.6,dir*(d-a).length(),Vector3.DOWN,-normal,HouseKit.COVE)
	b.collide=true


func _slab(mat:Material, y:float, left:float, right:float, a:float, d:float, depth:float) -> void:
	b.box(mat,Vector3((left+right)*.5,y-depth*.5,(a+d)*.5),Vector3(right-left,depth,d-a))


func _entry() -> void:
	# 车库隔墙、门厅和上下层错开的梯井。
	var mid := (Plan.BAY+Plan.HALL)*.5
	k.wall(Vector2(mid,8.),Vector2(mid,13.8),.45,3.10,Plan.HALL-Plan.BAY,[],
		[plaster,Color.WHITE,false],[plaster,Color.WHITE,false],k.enamel)
	var oak := Mats.oak_strip()
	const Stair := preload("res://scripts/world/helen_stair.gd")
	_slab(oak,.50,Plan.HALL,6.8,8.,Stair.NORTH,.1)
	_slab(oak,.50,Stair.WELL,6.8,Stair.NORTH,Stair.WELL_END,.1)
	_slab(oak,.50,Plan.HALL,6.8,Stair.WELL_END,13.8,.1)
	b.uv_rot=false
	_slab(plaster_top,3.10,Plan.WEST,Plan.HALL,8.,13.8,.1)
	# The ceiling follows the curved opening above the turn.
	b.collide=false
	var stair := Stair.new(b,k)
	stair.deck(plaster_top,Rect2(Plan.HALL,8.,6.8-Plan.HALL,5.8),3.,false)
	stair.reveal(3.,3.20)
	b.collide=true
