extends RefCounted
## Reconstructed disturbance. The upended mattress is from a secondary
## account. Its direction, upholstery and the drawer positions are artistic.
const Bed := preload("res://scripts/world/bedroom.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const F := 3.20
var b := MeshBuilder.new()
var home: Node3D
var wood := Mats.pbr("romantic_veneer",1.27,Color("8b654a"),{"normal":.36,"rough":.64})
var oak := Mats.pbr("wood_table_001",1.09,Color("b48b67"),{"normal":.26,"rough":.72})
var pine := Mats.pbr("wood_table_001",1.41,Color("f2d9af"),{"normal":.36,"rough":.94})
var gilt := Mats.solid(Color("ae814a"),.29,.74)
var shadow := Mats.solid(Color("291f19"),.72)
var cotton := Mats.pbr("cotton_jersey",.34,Color("ddd4bb"),{"normal":.65,"rough":.93})
var braid := Mats.solid(Color("bcb09b"),.79)


func build(root: Node3D) -> void:
	# The bed keeps its own measurements and is turned as one group, so that
	# the headboard stands on the west wall and the foot points to the door.
	home = Node3D.new()
	home.name = "PrimaryBed"
	home.transform = Transform3D(Basis(U,-PI*.5),Vector3(.86,0,5.24))
	root.add_child(home)
	b.collide = false
	_frame()
	_mattress()
	_textiles()
	b.xf = Transform3D.IDENTITY
	b.commit(home,"PrimaryBedroom")
	home = root
	_drawers()
	# Distinct fabric piles left near the removed drawer.
	var folds := preload("res://scripts/world/den_linen.gd").new()
	folds.mesh = b
	for item in [[-.20,-.31,.33,"8a5a4e"],[-2.33,-.20,-.44,"ada59c"],[-.19,-1.18,-.173,"475964"]]:
		b.xf = Transform3D(Basis(U,item[2]).scaled_local(Vector3(.49,.53,.54)),Vector3(item[0],F+.004,item[1]))
		folds._spread(Vector2(.984,.754),Color(item[3]),false,34,30)
	b.xf = Transform3D.IDENTITY
	b.commit(home,"PrimaryFloor")


func _obstacle(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.transform = b.xf.translated_local(at)
	body.add_child(cs)
	home.add_child(body)


func _frame() -> void:
	b.xf = Transform3D(Basis(U,PI),Vector3(-3.79,F,4.015))
	_obstacle(Vector3(0,.195,1.074),Vector3(1.89,.39,2.11))
	_obstacle(Vector3(0,.78,.047),Vector3(1.922,.84,.118))
	b.bbox(wood,Vector3(0,.689,.019),Vector3(1.91,.951,.077),Basis.IDENTITY,Color.WHITE,.01)
	b.bbox(oak,Vector3(0,1.18,.022),Vector3(1.967,.049,.113),Basis.IDENTITY,Color.WHITE,.009)
	b.box(wood,Vector3(0,.151,2.035),Vector3(1.807,.174,.042))
	b.bbox(oak,Vector3(0,.249,2.036),Vector3(1.816,.022,.052))
	b.box(wood,Vector3(0,.165,1.06),Vector3(.063,.153,2.063))
	for k in 17:
		b.bbox(pine,Vector3(0,.256, .117+k*.119),Vector3(1.798,.02,.083),Basis.IDENTITY,Color.WHITE,.003)
	for side in [-1.,1.]:
		b.bbox(wood,Vector3(.91*side,.178,1.029),Vector3(.048,.21,2.018),Basis.IDENTITY,Color.WHITE,.006)
		b.bbox(wood,Vector3(.92*side,.58,.041),Vector3(.083,1.161,.096))
		b.bbox(oak,Vector3(.439*side,.824,.07),Vector3(.809,.524,.036),Basis.IDENTITY,Color.WHITE,.009)
		b.bbox(wood,Vector3(.439*side,.825,.091),Vector3(.752,.467,.027),Basis.IDENTITY,Color.WHITE,.009)
		b.bbox(wood,Vector3(.891*side,.109,1.993),Vector3(.076,.213,.074))
		var c := Vector3(1.286*side,0,.275)
		_obstacle(c+U*.318,Vector3(.579,.626,.473))
		b.bbox(wood,c+U*.306,Vector3(.566,.544,.451))
		b.bbox(wood,c+U*.035,Vector3(.527,.07,.413))
		b.bbox(oak,c+U*.594,Vector3(.602,.046,.485),Basis.IDENTITY,Color.WHITE,.007)
		for j in 3:
			var center := c+Vector3(0,.15+j*.162,.235)
			var pull: float = .203 if j==2 and side<0 else .01
			_tray(center,pull,.516)
		if side>0:
			_lamp(c+U*.617)
		else:
			_spectacles(c+U*.618)
			b.bbox(shadow,c+Vector3(.124,.652,-.131),Vector3(.174,.07,.086),Basis(U,-.19),Color.WHITE,.009)
			b.bbox(gilt,c+Vector3(.121,.661,-.125),Vector3(.177,.004,.088),Basis(U,-.19),Color.WHITE,.001)
	b.xf = Transform3D.IDENTITY


func _spectacles(at:Vector3) -> void:
	var before := b.xf
	b.xf = before*Transform3D(Basis(U,.38),at+Vector3(.03,.015,.063))
	for sign_x: float in [-1.,1.]:
		var center := X*sign_x*.034
		for i in 32:
			var a := TAU*i/32.
			var c := TAU*(i+1)/32.
			b.beam(gilt,center+Vector3(.027*cos(a),.015*sin(a),0),center+Vector3(.027*cos(c),.015*sin(c),0),.0016,.0016)
		b.beam(gilt,X*.06*sign_x+U*.009,Vector3(.066*sign_x,.003,-.10),.002,.002)
		b.beam(shadow,Vector3(.066*sign_x,.003,-.10),Vector3(.052*sign_x,-.014,-.13),.003,.003)
	b.beam(gilt,Vector3(-.01,.004,0),Vector3(.01,.004,0),.002,.002)
	b.xf = before


func _lamp(p:Vector3) -> void:
	b.cylinder(gilt,p,.106,.018,32)
	var blue := Mats.solid(Color("435158"),.24,0.,{"clearcoat":.53})
	var shape := [.079,.094,.104,.101,.084,.057,.035,.026,.03]
	for j in 8:
		b.cylinder(blue,p+U*(.018+j*.032),shape[j],.032,32,Basis.IDENTITY,Color.WHITE,true,true,shape[j+1])
	b.cylinder(gilt,p+U*.274,.015,.267,18)
	b.cylinder(cotton,p+U*.318,.192,.218,48,Basis.IDENTITY,Color.WHITE,false,true,.138)
	b.cylinder(braid,p+U*.317,.195,.009,48,Basis.IDENTITY,Color.WHITE,false,true,.192)
	b.cylinder(braid,p+U*.532,.141,.009,48,Basis.IDENTITY,Color.WHITE,false,true,.139)
	for i in 3:
		b.beam(gilt,p+U*.537,p+U*.537+Basis(U,i*TAU/3.)*X*.14,.003,.003)
	b.cylinder(gilt,p+U*.541,.012,.014,16)


func _mattress() -> void:
	# One long edge rests on the floor. The far side leans over the rail.
	# Rest the binding on the rug, dipping slightly toward the bare boards.
	var basis := Basis(U,.092)*Basis(X,.009)*Basis(Z,-1.923)
	b.xf = Transform3D(basis,Vector3(-4.733,F+.862,2.315))
	_obstacle(Vector3.ZERO,Vector3(1.742,.244,2.022))
	b.bbox(cotton,Vector3.ZERO,Vector3(1.748,.222,2.015),Basis.IDENTITY,Color.WHITE,.045)
	var thread := Mats.solid(Color("a49678"),.86)
	for side in [-1.,1.]:
		for h in [-.087,-.068,.069,.087]:
			b.beam(braid,Vector3(-.827,h,side*1.006),Vector3(.827,h,side*1.006),.004,.005)
			b.beam(braid,Vector3(side*.873,h,-.966),Vector3(side*.873,h,.966),.005,.005)
		for v in [-.49,.49]:
			b.bbox(braid,Vector3(side*.878,0,v),Vector3(.012,.049,.235),Basis.IDENTITY,Color.WHITE,.005)
			for sign_z in [-1.,1.]:
				b.box(thread,Vector3(side*.885,0,v+sign_z*.09),Vector3(.002,.047,.005))
	var top := Mats.shader_mat("res://shaders/ticking.gdshader",{
		"albedo":preload("res://assets/bedroom/cloth/rough_linen_diff_1k.jpg"),
		"grain":preload("res://assets/bedroom/cloth/rough_linen_nor_gl_1k.jpg")
	})
	b.bbox(top,U*.112,Vector3(1.714,.028,1.982),Basis.IDENTITY,Color.WHITE,.013)
	b.bbox(braid,U*.10,Vector3(1.73,.013,1.995),Basis.IDENTITY,Color.WHITE,.006)
	# Stitched inspection label and seam tape.
	b.box(cotton,Vector3(.685,.127,-.779),Vector3(.188,.003,.292))
	for j in 11:
		b.box(braid,Vector3(.632+j*.011,.129,-.77),Vector3(.003,.001,.189 if j>1 else .114))
	b.xf=Transform3D.IDENTITY


func _tray(at:Vector3,depth:float,width:float) -> void:
	b.box(shadow,at,Vector3(width,.15,.02))
	if depth>.04:
		_obstacle(at+Z*(depth*.5+.018),Vector3(width,.153,depth+.048))
		b.box(pine,at+Vector3(0,-.065,depth*.5),Vector3(width-.03,.012,depth))
		for s in [-1.,1.]:
			b.box(pine,at+Vector3(s*(width*.5-.025),0,depth*.5),Vector3(.013,.131,depth))
	var c := at+Z*depth
	b.bbox(oak,c,Vector3(width-.004,.153,.025),Basis.IDENTITY,Color.WHITE,.004)
	b.bbox(wood,c+Z*.013,Vector3(width-.048,.119,.009),Basis.IDENTITY,Color.WHITE,.003)
	for s in [-1.,1.]:
		b.cylinder(gilt,c+Vector3(s*.061,0,.016),.012,.028,16,Basis(X,PI*.5))
	b.bbox(gilt,c+Z*.043,Vector3(.139,.011,.012),Basis.IDENTITY,Color.WHITE,.004)

func _textiles() -> void:
	# The quilt has fallen inside the empty frame. Compress only the hanging
	# edges so that the hem still reaches the floor without sinking into it.
	var src := Bed.ROOM.instantiate() as Node3D
	var dye := Bed.new()
	var cloth := {
		"bedroom_cases": dye._linen("rough_linen",Color("ede5d2"),19.8,.423,.081,.065),
		"bedroom_comforter": dye._linen("waffle_pique_cotton",Color("ac9e86"),15.4,.376,.101,.075),
		"bedroom_coverlet": dye._linen("poly_wool_herringbone",Color("716052"),15.8,.184,.058,.126)
	}
	var t := Transform3D(Basis(U,PI*.5),Vector3.ZERO)
	t.origin = -(t.basis * Vector3(6.77,.50,-.25))
	var bed := Transform3D(Basis(U,PI),Vector3(-3.79,F,4.015))
	for part:MeshInstance3D in src.find_children("*","MeshInstance3D",true,false):
		var key := str(part.name)
		if not cloth.has(key): continue
		var pose := bed
		if key == "bedroom_cases":
			pose = bed*Transform3D(Basis(U,.143),Vector3(-.064,-.256,.195))
		else:
			pose = bed*Transform3D(Basis(U,-.066),Vector3(.036,.005,.012))
		var data := part.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		if key != "bedroom_cases":
			var mapping := bed.affine_inverse()*pose*t
			for i in verts.size():
				var p := verts[i]
				var h := p.y-.50
				var rise := .078*exp(-pow(5.4*(p.z+.58+.162*sin(6.*p.x)),2.))
				var q := mapping*p
				var skirt := (1.-smoothstep(2.106,2.324,q.z))*(1.-smoothstep(.952,1.029,absf(q.x)))
				var top := .301+.016*sin(13.*q.x+q.z)+.016*sin(19.*q.z-8.*q.x)
				var minimum := maxf(top,.286)*skirt
				var clearance := h-.242*smoothstep(0.,.524,h)-minimum
				p.y = .5+minimum+.5*(clearance+sqrt(clearance*clearance+.0018))+rise*smoothstep(.1,.4,h)+.002
				verts[i] = p
			data[Mesh.ARRAY_VERTEX] = verts
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var mi := MeshInstance3D.new()
		mi.name = key
		mi.transform = pose*t
		mi.mesh = mesh
		mi.material_override = cloth[key]
		home.add_child(mi)
	src.free()


func _drawers() -> void:
	# The tipped-out drawer stands proud of the soft clothing on the floor.
	b.xf = Transform3D(Basis(U,.28),Vector3(-1.80,F+.012,-.97))
	_obstacle(Vector3(0,.096,.003),Vector3(.713,.205,.381))
	b.box(pine,Vector3.ZERO,Vector3(.697,.015,.366))
	for s in [-1.,1.]:
		b.box(pine,Vector3(.343*s,.081,0),Vector3(.016,.172,.372))
	b.box(pine,Vector3(0,.081,-.185),Vector3(.691,.167,.014))
	b.bbox(oak,Vector3(0,.098,.184),Vector3(.737,.218,.027),Basis.IDENTITY,Color.WHITE,.004)
	b.bbox(gilt,Vector3(0,.097,.215),Vector3(.149,.012,.037))
	var linen := Mats.pbr("cotton_jersey",.193,Color("66717b"),{"normal":.66})
	for i in 3:
		b.bbox(linen if i%2==0 else cotton,Vector3(-.178,.038+.052*i,0),Vector3(.255,.056,.287),Basis(U,i*.041),Color.WHITE,.023)
	b.xf = Transform3D.IDENTITY
