extends RefCounted
## Original shell handles collision, the finish is a separate static mesh.
const SURFACE := "res://assets/facade/surfaces/"
const PITCH := .156
const BOTTOM := .452
var shell := MeshBuilder.new()
var siding := boards()
var reveal := Mats.solid(Color("393732"), .86)
var steel := Mats.solid(Color("534f48"), .48, .56)
var bronze := Mats.solid(Color("755b38"),.51,.52)
var frame := Mats.solid(Color("e1ddcc"), .55)
var stone := surface("rough_concrete",1.31,Color(.796,.81,.83))
var wood := Mats.shader_mat("res://shaders/shutter.gdshader", {
	"pigment": Mats.tex(SURFACE+"weathered_peeling_timber_diff_2k.jpg"),
	"grain": Mats.tex(SURFACE+"weathered_peeling_timber_nor_gl_2k.jpg")
})
var sections := {}
var gutter_mat: Material


func _init() -> void:
	shell.collide = false
	shell.bevel = .0014


static func boards(district := false) -> ShaderMaterial:
	var scan := SURFACE+"WoodSiding009_4K-JPG_"
	var timber := SURFACE+"weathered_peeling_timber_"
	var brick := SURFACE+"brick_wall_006_"
	return Mats.shader_mat("res://shaders/clapboard.gdshader", {
		"paint":Mats.tex(scan+"Color.jpg"), "relief":Mats.tex(scan+"NormalGL.jpg"),
		"occlusion":Mats.tex(scan+"AmbientOcclusion.jpg"), "gloss":Mats.tex(scan+"Roughness.jpg"),
		"chalk":Mats.tex(timber+"diff_2k.jpg"), "scuff":Mats.tex(timber+"nor_gl_2k.jpg"),
		"brick":Mats.tex(brick+"diff_2k.jpg"), "joints":Mats.tex(brick+"nor_gl_2k.jpg"),
		"fired":Mats.tex(brick+"arm_2k.jpg"), "district":district
	})


static func roof() -> ShaderMaterial:
	var prefix := "res://assets/textures/roof_slates_03/roof_slates_03_"
	return Mats.shader_mat("res://shaders/roof_tiles.gdshader", {
		"slate":Mats.tex(prefix+"diff_2k.jpg"), "lap":Mats.tex(prefix+"nor_gl_2k.jpg"),
		"response":Mats.tex(prefix+"arm_2k.jpg"), "weather":Mats.tex("res://assets/wear/weather.png")
	})


static func surface(id: String, meters: float, tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var url := SURFACE+id+"_"
	mat.albedo_texture = Mats.tex(url+"diff_2k.jpg")
	mat.albedo_color = tint
	mat.normal_enabled = true
	mat.normal_texture = Mats.tex(url+"nor_gl_2k.jpg")
	mat.normal_scale = .88
	mat.ao_enabled = true
	mat.ao_texture = Mats.tex(url+"arm_2k.jpg")
	mat.roughness_texture = mat.ao_texture
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic_specular = .29
	mat.uv1_scale = Vector3.ONE/meters
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func side(a: Vector2, to: Vector2, ops: Array) -> void:
	var d := (to-a).normalized()
	var across := Vector3(d.x,0,d.y)
	var normal := Vector3(-d.y,0,d.x)
	var basis := Basis(across,Vector3.UP,normal)
	var start := Vector3(a.x,0,a.y)+normal*.1
	shell.xf = Transform3D(basis,start)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(12507+31*a.x+257*a.y)
	var length := a.distance_to(to)
	# The jamb hides the cut edges. Separate the bottom lip from the
	# underlying wall so the sun can catch the underside of each board.
	for row in 18:
		var y := BOTTOM + row*PITCH
		var top := minf(y+PITCH,3.20)
		var runs := []
		var cursor := .046
		for o in ops:
			if o.y1+.025<=y or o.y0-.018>=top:
				continue
			if o.s0-.025>cursor:
				runs.append(Vector2(cursor,o.s0-.025))
			cursor=o.s1+.025
		if cursor<length-.046:
			runs.append(Vector2(cursor,length-.046))
		var seed_u := rng.randf()*3.
		var shade := Color("8095a0").srgb_to_linear()*rng.randf_range(.968,1.041)
		shade.a=1.
		var offset := rng.randf_range(1.02,3.52)
		for r in runs:
			var left: float = r.x
			while left<r.y-.001:
				var right := minf(r.y,offset+3.94*(1.+floorf((left-offset)/3.94+.0001)))
				if r.y-right < .36: right=r.y
				_plank(left,right-.0024,y,top,row,seed_u,shade)
				left=right
	for o in ops:
		if o.kind!="win":continue
		var x: float=(o.s0+o.s1)*.5
		var w: float=o.s1-o.s0
		var h: float=o.y1-o.y0
		var rail := Vector3(x,o.y0-.058,.032)
		shell.box(frame,rail,Vector3(w+.213,.049,.073))
		shell.box(steel,Vector3(x,o.y1+.103,.031),Vector3(w+.234,.011,.085))
		shell.box(frame,Vector3(x,o.y1+.086,.050),Vector3(w+.22,.031,.048))
		if o.get("shutters",false):
			for s in [-1.,1.]:
				_louver(x+s*(w*.5+.338),(o.y0+o.y1)*.5,.427,h+.116)
	shell.xf = Transform3D.IDENTITY


func _plank(x0: float,x1: float,y: float,top: float,row: int,u: float,paint: Color) -> void:
	var left := Vector3(x0,top,.0025)
	var foot := Vector3(x0,y,.0165)
	var w := Vector3(x1-x0,0,0)
	# Sample just below the seam, from one of the eight courses of the scan.
	var v := (float(posmod(row*5,8))+.065)/8.
	var u0 := u+x0/(PITCH*16.)
	var u1 := u+x1/(PITCH*16.)
	var v1 := v+.122
	shell.quad(siding,left,left+w,foot+w,foot,Vector3.BACK,paint,
		PackedVector2Array([Vector2(u0,v),Vector2(u1,v),Vector2(u1,v1),Vector2(u0,v1)]),
		PackedVector2Array([Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]))
	var recessed := Vector3(0,0,-.015)
	shell.quad(reveal,foot,foot+w,foot+w+recessed,foot+recessed,Vector3.DOWN)
	shell.quad(reveal,left,foot,foot+recessed,left+Vector3.FORWARD*.002,Vector3.LEFT)
	shell.quad(reveal,left+w,foot+w,foot+w+recessed,left+w+Vector3.FORWARD*.002,Vector3.RIGHT)


func _louver(x: float,y: float,w: float,h: float) -> void:
	var p := Vector3(x,y,.036)
	shell.box(reveal,p,Vector3(w-.01,h-.014,.031))
	for s in [-1.,1.]:
		shell.box(wood,p+Vector3((w*.5-.027)*s,0,.014),Vector3(.054,h,.054))
		shell.box(wood,p+Vector3(0,(h*.5-.036)*s,.014),Vector3(w-.1,.072,.05))
		for t in [-1.,1.]:
			shell.cylinder(steel,p+Vector3((w*.5-.024)*s,(h*.5-.052)*t,.041),.007,.003,12,Basis(Vector3.RIGHT,PI*.5))
		var pitch := (h*.5-.101)/15.
		for j in 15:
			var at := p+Vector3(0,(.032+pitch*(j+.5))*s,.027)
			shell.box(wood,at,Vector3(w-.103,pitch*1.23,.012),Basis(Vector3.RIGHT,-.54))
	shell.box(wood,p+Vector3(0,0,.017),Vector3(w-.101,.061,.052))


func finish(root: Node3D) -> void:
	_drainage()
	_masonry()
	shell.commit(root,"Weatherboards")
	_yard(root)


func _channel(key: String, p: Vector3, stretch: Vector3, yaw := 0.) -> void:
	var m: Mesh = sections["modular_metal_gutter"+key]
	var xf := Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(stretch),p)
	shell.append_arrays(gutter_mat,m.surface_get_arrays(0),xf)


func _tube(a: Vector3, z: Vector3, radius: float, mat: Material, rim := true) -> void:
	var dir := (z-a).normalized()
	var right := Vector3.RIGHT if absf(dir.x)<.9 else Vector3.BACK
	var third := right.cross(dir).normalized()
	var axis := Basis(dir.cross(third),dir,third)
	shell.cylinder(mat,a,radius,a.distance_to(z),20,axis,Color.WHITE,rim)


func _drainage() -> void:
	var parts := preload("res://assets/facade/modular_metal_gutter/modular_metal_gutter.gltf").instantiate()
	for m in parts.find_children("*","MeshInstance3D",true,false):
		sections[String(m.name)] = m.mesh
		gutter_mat = m.get_active_material(0)
	parts.free()
	var painted := Mats.solid(Color("9a988b"),.53,.31)
	for back in [false,true]:
		shell.xf=Transform3D(Basis(Vector3.UP,PI if back else 0.),Vector3(0,0,-2. if back else 8.))
		var span := 14.73/10.
		for i in 10:
			var x := -7.365+i*span
			_channel("",Vector3(x,2.91,.554),Vector3((span+.003)/1.515,.67,.425))
			if i>0: _channel("_gutter_coupler",Vector3(x,2.91,.554),Vector3(.75,.7,.429))
		for s in [-1.,1.]:
			_channel("_gutter_plug",Vector3(s*7.365,2.91,.554),Vector3(.83,.7,.433),PI if s<0 else 0.)
			var dx: float = s*6.874
			var neck := Vector3(dx,2.862,.554)
			var elbow := Vector3(dx,2.725,.554)
			var shoulder := Vector3(dx,2.427,.118)
			_tube(neck+Vector3.UP*.044,elbow-Vector3.UP*.023,.051,painted)
			_tube(elbow,shoulder,.044,painted)
			_channel("_section",Vector3(dx,.246,.118),Vector3(.595,2.204,.595))
			for y in [.237,1.294,2.384]:
				_channel("_coupler",Vector3(dx,y,.118),Vector3(.61,.53,.61))
			for y in [.37,1.52,2.30]:
				_channel("_bracing",Vector3(dx,y,.015),Vector3(.59,.59,.51))
			var toe := Vector3(dx,.249,.118)
			var tip := Vector3(dx,.105,.286)
			_tube(toe,tip,.046,painted)
			_tube(tip-Vector3.BACK*.018,tip+Vector3.BACK*.3,.047,painted,false)
			_tube(tip+Vector3.BACK*.287,tip+Vector3.BACK*.295,.05,painted,false)
			_tube(tip+Vector3.BACK*.212,tip+Vector3.BACK*.216,.045,reveal)
			shell.bbox(stone,Vector3(dx,.023,.666),Vector3(.268,.052,.63),Basis(Vector3.RIGHT,.057),Color.WHITE,.008)
	shell.xf=Transform3D.IDENTITY


func _masonry() -> void:
	# Stoop cap, nosing, mortar bed and joints, supported by the original steps.
	var bricks := surface("brick_wall_006",2.68,Color(.708,.718,.686))
	shell.box(bricks,Vector3(-1,.213,9.80),Vector3(3.2,.412,.037))
	for s in [-1.,1.]:
		shell.box(bricks,Vector3(-1+1.60*s,.209,8.904),Vector3(.036,.418,1.806))
		shell.box(stone,Vector3(-1+1.609*s,.456,8.916),Vector3(.066,.081,1.824))
	for i in 3:
		var h := .5-i*(1./6.)
		var z := 9.8+.35*i
		var w := 3.27 if i==0 else 1.863
		shell.box(stone,Vector3(-1.,h-.037,z+.017),Vector3(w,.079,.062))
		shell.box(reveal,Vector3(-1.,h-.084,z+.015),Vector3(w-.06,.009,.021))
		var n := 5 if i==0 else 3
		for k in range(1,n):
			shell.box(reveal,Vector3(-1+w*(float(k)/n-.5),h-.035,z+.049),Vector3(.004,.075,.004))
	# The slab face is interrupted by two recessed foundation vents.
	for x in [-4.72,2.64,5.71]:
		var c := Vector3(x,.263,8.026)
		shell.box(steel,c,Vector3(.485,.205,.019))
		for j in 7:
			shell.box(frame,c+Vector3(0,(j-3)*.026,.019),Vector3(.466,.014,.022),Basis(Vector3.RIGHT,-.38))
	for side_sign in [-1.,1.]:
		var c := Vector3(7.057*side_sign,4.8,3.)
		shell.box(reveal,c,Vector3(.018,.489,.384))
		for j in 10:
			shell.box(frame,c+Vector3(.019*side_sign,(j-4.5)*.049,0),Vector3(.046,.021,.38),Basis(Vector3.BACK,.35*side_sign))
	# Flashing around the chimney and two capped flues.
	shell.box(steel,Vector3(-4.8,4.754,5.0),Vector3(.97,.048,1.10),Basis(Vector3.RIGHT,.464))
	for x in [-5.014,-4.586]:
		shell.box(bricks,Vector3(x,6.45,5.),Vector3(.276,.232,.32))
		shell.box(steel,Vector3(x,6.61,5.),Vector3(.262,.108,.29))
		shell.box(reveal,Vector3(x,6.676,5.),Vector3(.355,.04,.40))
	# Grounded electrical service and conduit, on the driveway side of the house.
	shell.xf=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(7.,0,4.56))
	var pipe := Mats.solid(Color("8d8c81"),.49,.54)
	_tube(Vector3(0,0,.064),Vector3(0,2.982,.064),.02,pipe)
	_tube(Vector3(.104,0,.064),Vector3(.104,1.15,.064),.014,pipe)
	for y in [.31,.773,1.947,2.682]:
		shell.box(steel,Vector3(0,y,.046),Vector3(.086,.025,.062))
		shell.cylinder(pipe,Vector3(0,y-.015,.064),.026,.03)
	shell.xf=Transform3D.IDENTITY


func _place(root: Node3D,id: String, position: Vector3, yaw: float, scale: float, grounded := true) -> void:
	var ps := load("res://assets/facade/%s/%s.gltf" % [id,id]) as PackedScene
	var inst := ps.instantiate() as Node3D
	if id=="power_box_01":
		inst.get_node("power_box_01_door").rotation.y=0.
	var ext := Props.aabb_of(inst,Transform3D.IDENTITY)
	var holder := Node3D.new()
	holder.name=id
	holder.position=position
	holder.rotation.y=yaw
	holder.scale=Vector3.ONE*scale
	inst.position -= Vector3(ext.get_center().x,ext.position.y,ext.get_center().z if grounded else ext.position.z)
	holder.add_child(inst)
	root.add_child(holder)
	if id=="painted_wooden_bench":
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size=ext.size
		cs.shape=shape
		cs.position.y=ext.size.y*.5
		var body:=StaticBody3D.new()
		body.add_child(cs)
		holder.add_child(body)


func _yard(root: Node3D) -> void:
	_place(root,"power_box_01",Vector3(7.036,1.117,4.56),PI*.5,1.0,false)
	_place(root,"garden_hose_wall_mounted_01",Vector3(7.022,.58,3.58),PI*.5,1.28,false)
	_place(root,"painted_wooden_bench",Vector3(3.82,.008,-2.634),PI-.057,1.17)
	_place(root,"planter_pot_clay",Vector3(-2.104,.503,8.58),.65,1.56)
	_place(root,"planter_pot_clay",Vector3(-2.337,.503,8.885),-.32,.91)
