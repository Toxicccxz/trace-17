extends RefCounted
## Helen Avenue 的外壳、楼板与前厅。住宅内部为推定的游戏布局。
## 楼梯见 helen_hall.gd。
var k: HouseKit
var b: MeshBuilder
var plaster := Mats.pbr("beige_wall_001",2.1,Color("e5dcca"),{"normal":.56})
var stone := Mats.pbr("floor_tiles_06",2.8,Color("e5e0d7"),{"rough":.75})
var plaster_top := Mats.pbr("ceiling_interior",1.58,Color(1.41,1.36,1.30),{"normal":.37})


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
	for x:float in [-6.9,6.9]:
		b.box(k.foundation,Vector3(x,.197,3.1),Vector3(.20,.5,9.8))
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
		for z:float in [1.,5.6,10.35]:
			windows.append(Vector3(x,4.7,z))
		_upwall(Vector2(x,-1.8 if x<0 else 13.8),Vector2(x,13.8 if x<0 else -1.8),windows,1.1)
	b.box(k.foundation,Vector3(0,.195,-1.9),Vector3(14.,.50,.2))
	_upwall(Vector2(7,-1.90),Vector2(-7,-1.90),
		[Vector3(-4.45,4.7,-1.9),Vector3(-.26,4.7,-1.9),Vector3(3.93,4.7,-1.9)],1.76)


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
	k.wall(Vector2(.69,8.),Vector2(.69,13.8),.45,3.10,.20,[{"s0":.44,"s1":1.38,"y0":.45,"y1":2.56}],
		[plaster,Color.WHITE,false],[plaster,Color.WHITE,false,true],k.enamel)
	for side:float in [-1.,1.]:
		k.inner_casing(Vector3(.69,1.53,8.91),Vector3.BACK,Vector3.RIGHT*side,.94,2.06,.2)
	_slab(stone,.50,.59,.79,8.44,9.38,.10)
	var oak := Mats.pbr("wood_floor",1.58,Color("dbccbb"),{"normal":.62,"rough":.65})
	_slab(oak,.50,.79,6.8,8.,9.1,.1)
	# Match the trimmed stair, including the return over the basement.
	var inner := preload("res://scripts/world/helen_hall.gd").INNER
	_slab(oak,.50,.79,inner,9.1,9.5,.1)
	_slab(oak,.50,inner,6.8,9.1,12.22,.1)
	_slab(oak,.50,.79,6.8,12.22,13.8,.1)
	b.uv_rot=false
	_slab(plaster_top,3.10,-6.8,1.08,8.,13.8,.1)
	_slab(plaster_top,3.10,2.22,6.8,8.,13.8,.1)
	_slab(plaster_top,3.10,1.08,2.22,8.,9.50,.1)
	_slab(plaster_top,3.10,1.08,2.22,12.62,13.8,.1)
