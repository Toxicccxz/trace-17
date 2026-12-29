extends RefCounted
## Rear kitchen bay and patio. The angled cheeks, header courses, curved
## steps and canopy follow the published photograph. Dimensions are inferred.
const U := Vector3.UP
const X := Vector3.RIGHT
const N := Vector3.FORWARD
const CENTRE := -1.16
const FIELD := preload("res://scripts/world/field_house.gd")
var b := MeshBuilder.new()
var k:HouseKit
var rng := RandomNumberGenerator.new()
var enamel := Mats.exterior("PaintedWood007A",1.02,{"paint":Color("e8e4d8"),"normal":.58,"contrast":.51,"grime":.29})
var putty := Mats.solid(Color("b5b3a5"),.54,.16)
var dark := Mats.solid(Color("393835"),.74)
var mortar := FIELD.surface("rough_concrete",1.23,Color("b8ab96"))
var coping := Mats.pbr("asphalt_04",.94,Color(1.31,1.27,1.23),{"normal":.74,"rough":.8,"vcol":true})
var zinc := Mats.solid(Color("afa998"),.41,.43)
var tile := Mats.pbr("floor_tiles_08",2.9,Color(.79,.80,.83),{"rough":.76,"normal":.63})


static func masonry(loose := false) -> Material:
	# Brown and tan blend of the press photographs.
	return preload("res://scripts/world/street_houses.gd").brick(["937a60","72573f","857462","50402f","908a7c"],loose)


func build(root:Node3D, kit:HouseKit) -> void:
	k=kit
	rng.seed=23811
	var bay := Node3D.new()
	bay.name="KitchenBay"
	root.add_child(bay)
	_shell()
	_roof()
	_steps(root)
	_pavers()
	_lantern(bay)
	b.commit(bay,"BayMasonry")
	_lighting(bay)


func _shell() -> void:
	b.collide=true
	var rooms := Mats.pbr("beige_wall_001",2.2,Color("c3bcae"))
	var panels := {"pz":k.brick,"nz":rooms,"*":mortar}
	var oblique := [Vector3(1.16,0,-1.96),Vector3(.16,0,-3.05),Vector3(-2.48,0,-3.05),Vector3(-3.31,0,-1.96)]
	for i in [0,2]:
		var v:Vector3=oblique[i+1]-oblique[i]
		var dir:=v.normalized()
		var n:=dir.cross(U)
		var basis:=Basis(dir,U,n)
		var mid:Vector3=oblique[i]+v*.5-n*.091
		var length:=v.length()
		b.box(panels,mid+U*.635,Vector3(length+.082,1.27,.182),basis)
		b.box(panels,mid+U*2.881,Vector3(length+.082,.544,.182),basis)
		for side:float in [-1.,1.]:
			b.box(panels,mid+dir*(length*.25+.178)*side+U*1.9395,Vector3(length*.5-.316,1.339,.182),basis)
		b.box(Mats.glass(Color(.32,.37,.41,.16)),mid+U*1.94,Vector3(.723,1.34,.006),basis)
		b.collide=false
		b.bbox(coping,mid+U*1.244+n*.045,Vector3(.867,.075,.26),basis,Color.WHITE,.008)
		for side:float in [-1.,1.]:
			b.bbox(enamel,mid+U*1.94+dir*.341*side,Vector3(.064,1.348,.132),basis,Color.WHITE,.004)
			b.bbox(enamel,mid+U*(1.94+side*.632),Vector3(.646,.071,.13),basis,Color.WHITE,.004)
			b.box(dark,mid+U*1.94+dir*.308*side,Vector3(.009,1.19,.036),basis)
		b.box(enamel,mid+U*1.572,Vector3(.66,.041,.05),basis)
		_lintel(mid+U*2.734+n*.097,basis,.785)
		for j in 19:
			var y:=2.487-j*.044
			b.bbox(putty,mid+U*y-n*.082,Vector3(.629,.004,.046),basis*Basis(X,.37),Color.WHITE,.0015)
		for side:float in [-1.,1.]:
			b.cylinder(putty,mid+dir*.204*side+U*1.69-n*.078,.0013,.87,5)
		b.collide=true
	var c:=Vector3(CENTRE,0,-2.96)
	for sign_:float in [-1.,1.]:
		b.box(panels,c+X*sign_*1.165+U*1.306,Vector3(.35,2.612,.18),Basis(U,PI))
	b.box(panels,c+U*2.884,Vector3(2.69,.55,.18),Basis(U,PI))
	b.box(mortar,c+U*.25,Vector3(2.1,.5,.18))
	# Continuous floor under both tracks and through the full arch.
	var polygon:=[Vector3(-3.19,.5,-1.8),Vector3(.995,.5,-1.8),Vector3(.128,.5,-2.985),Vector3(-2.38,.5,-2.985)]
	b.poly(tile,polygon,U)
	for j in 4: polygon[j].y=2.99
	b.poly(rooms,polygon,-U)
	var frame:=Vector3(CENTRE,1.555,-2.978)
	b.box(enamel,frame+X*.956,Vector3(.072,2.117,.164))
	b.box(enamel,frame-X*.956,Vector3(.072,2.117,.164))
	b.box(enamel,frame+N*.032+X*.461+U*1.012,Vector3(.93,.076,.058))
	b.box(enamel,frame+N*.032+X*.461-U*1.008,Vector3(.93,.076,.058))
	b.box(enamel,frame+N*.036,Vector3(.064,2.04,.059))
	b.collide=false
	b.box(Mats.glass(Color(.31,.34,.4,.23)),frame+X*.466+N*.032,Vector3(.883,1.97,.008))
	for side:float in [-1.,1.]:
		b.bbox(enamel,frame+U*side*1.032,Vector3(2.054,.057,.176),Basis.IDENTITY,Color.WHITE,.003)
		b.bbox(enamel,frame+X*side*1.001+N*.078,Vector3(.052,2.13,.048),Basis.IDENTITY,Color.WHITE,.003)
		b.box(dark,frame+X*side*.922,Vector3(.009,2.05,.091))
		b.box(zinc,frame-U*1.004+N*.043*side,Vector3(1.88,.011,.008))
		b.box(enamel,Vector3(-.69+side*1.526,1.65,-1.835),Vector3(.074,2.31,.046))
	b.box(enamel,Vector3(-.69,2.849,-1.835),Vector3(3.125,.071,.046))
	_lintel(Vector3(CENTRE,2.745,-3.053),Basis.IDENTITY,2.088)
	_lintel(Vector3(4.7,2.806,-2.015),Basis.IDENTITY,1.99)
	# The kitchen sink sits under a small window on the lane.
	_lintel(Vector3(-3.415,2.766,.20),Basis(U,-PI*.5),1.39)
	b.bbox(coping,Vector3(-3.447,1.528,.20),Vector3(.175,.071,1.40),Basis(N,-.076),Color.WHITE,.006)
	# Vertical blinds pulled across the fixed panel, with a few twisted slats.
	var lath:=Mats.pbr("cotton_jersey",.43,Color("e1dbca"),{"rough":1.3,"normal":.24})
	for i in 14:
		var angle:=.55+.095*sin(i*3.3)
		b.bbox(lath,Vector3(-1.151+i*.066,1.56,-2.786),Vector3(.091,1.936,.006),Basis(U,angle),Color.WHITE,.002)
	b.bbox(enamel,Vector3(CENTRE,2.574,-2.78),Vector3(1.935,.076,.096),Basis.IDENTITY,Color.WHITE,.005)
	b.cylinder(dark,Vector3(-.219,1.483,-2.735),.0025,1.084,6)
	# Deep skirt spanning the exposed foundation at the wing window.
	for section in [Vector2(1.07,6.97)]:
		b.box(k.brick,Vector3((section.x+section.y)*.5,.255,-2.012),Vector3(section.y-section.x,.488,.034))
	b.bbox(coping,Vector3(4.7,1.278,-2.047),Vector3(1.996,.071,.175),Basis(X,.076),Color.WHITE,.006)


func _lintel(p:Vector3,basis:Basis,w:float)->void:
	var count:=roundi(w/.085)
	var unit:=w/count
	b.box(mortar,p,Vector3(w,.236,.028),basis)
	b.uv_rot=true
	for i in count:
		var here:=p+basis.x*(unit*(i+.5)-w*.5)
		b.bbox(k.brick,here+basis.z*rng.randf_range(.001,.004),Vector3(unit-.006,.221,.049),basis,Color.WHITE,.003)
	b.uv_rot=false
	b.bbox(coping,p+U*.131,Vector3(w+.077,.038,.092),basis,Color.WHITE,.004)

func _roof() -> void:
	b.collide=false
	var brim:=[Vector3(-3.76,3.136,-1.98),Vector3(-2.63,3.136,-3.452),Vector3(.319,3.136,-3.452),Vector3(1.287,3.136,-2.47),Vector3(7.23,3.136,-2.47),Vector3(7.23,3.136,-1.98)]
	var ridge:=Vector3(-1.16,3.737,-1.982)
	var corner:=Vector3(1.287,3.412,-1.982)
	var tint:=Color("898887")
	for j in 3:
		b.tri(k.roof,brim[j],brim[j+1],ridge,U,tint)
		if j>0: b.beam(dark,brim[j],ridge,.058,.028)
	b.tri(k.roof,ridge,brim[3],corner,U,tint)
	b.quad(k.roof,corner,brim[3],brim[4],Vector3(7.23,3.412,-1.982),U,tint)
	b.tri(putty,brim[4],brim[5],Vector3(7.23,3.412,-1.982),X)
	for j in range(5):
		var a:Vector3=brim[j]
		var z:Vector3=brim[j+1]
		var d:=(z-a).normalized()
		var n:=U.cross(d)
		b.beam(k.soffit,a-U*.142-n*.174,z-U*.142-n*.174,.394,.032)
		b.beam(enamel,a-U*.078,z-U*.078,.086,.156)
		b.beam(dark,a+U*.003,z+U*.003,.112,.018)
		b.beam(putty,a-U*.102+n*.074,z-U*.102+n*.074,.108,.021)
		for prof in [Vector3(.13,.091,.017),Vector3(.14,.075,.035),Vector3(.156,.054,.009),Vector3(.163,.042,.021)]:
			var off:Vector3=n*prof.x-U*prof.y
			b.beam(zinc,a+off,z+off,.016,prof.z)
		var straps:=maxi(1,roundi(a.distance_to(z)/1.07))
		for s in straps:
			var point:=a.lerp(z,(s+.5)/straps)
			b.beam(zinc,point+n*.03,point+n*.157-U*.049,.023,.014)


func _steps(root:Node3D) -> void:
	# The slab is stepped in the image. An invisible slope keeps both ways
	# across the threshold smooth for the first-person capsule.
	var ramp:=StaticBody3D.new()
	ramp.name="BackSteps"
	root.add_child(ramp)
	var mid:=Vector3(CENTRE,0,-2.85)
	var wedge:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	var walk:=PackedVector3Array()
	for j in 28:
		var d:=X*cos(PI*j/28)+N*sin(PI*j/28)
		var e:=X*cos(PI*(j+1)/28)+N*sin(PI*(j+1)/28)
		var top:=mid+U*.48
		var left:=top+d*.98
		var right:=top+e*.98
		var toe:=mid+d*1.577+U*.065
		var next:=mid+e*1.577+U*.065
		walk.append_array(PackedVector3Array([top,left,right,left,toe,next,next,right,left]))
	shape.backface_collision=true
	shape.set_faces(walk)
	wedge.shape=shape
	ramp.add_child(wedge)
	b.collide=false
	for step in 2:
		var y:=.26+.214*step
		var r:=1.51-.3*step
		var low:=.066 if step==0 else .259
		var slices:=28 if step==0 else 23
		for j in slices:
			var a0:=PI*j/slices
			var a1:=PI*(j+1)/slices
			var p:=X*cos(a0)+N*sin(a0)
			var q:=X*cos(a1)+N*sin(a1)
			var d:=(p+q).normalized()
			b.tri(mortar,mid+U*(y-.009),mid+p*r+U*(y-.009),mid+q*r+U*(y-.009),U)
			b.quad(mortar,mid+p*r+U*low,mid+q*r+U*low,mid+q*r+U*(y-.008),mid+p*r+U*(y-.008),d)
			p=p.lerp(d,.015)
			q=q.lerp(d,.015)
			var tint:=Color("e5dcd4").lerp(Color("fffdf7"),rng.randf())
			var pieces:=5 if step==1 else 1
			for h in pieces:
				var outer:=r+.011-h*.245
				var inner:=maxf(.012,outer-.242)
				b.quad(coping,mid+p*outer+U*y,mid+q*outer+U*y,mid+q*inner+U*y,mid+p*inner+U*y,U,tint)
			for h in 2:
				var edge:=low+h*.067
				b.quad(coping,mid+p*(r+.004)+U*edge,mid+q*(r+.004)+U*edge,mid+q*(r+.004)+U*(edge+.064),mid+p*(r+.004)+U*(edge+.064),d,tint.darkened(.09))
			b.quad(coping,mid+p*(r+.018)+U*(y-.06),mid+q*(r+.018)+U*(y-.06),mid+q*(r+.018)+U*(y-.007),mid+p*(r+.018)+U*(y-.007),d,tint)
			b.quad(coping,mid+p*(r+.018)+U*(y-.007),mid+q*(r+.018)+U*(y-.007),mid+q*(r+.011)+U*y,mid+p*(r+.011)+U*y,U+d,tint)
	b.bbox(coping,Vector3(CENTRE,.253,-2.89),Vector3(2.391,.437,.341),Basis.IDENTITY,Color.WHITE,.012)


func _pavers() -> void:
	# Modular interlock, mixed widths with a continuous border. Each stone
	# has a small chamfer while the collision floor stays flat.
	const COURSE:=.128
	const ROWS:=52
	const COLS:=92
	const EAST:=6.72
	const WEST:=EAST-COLS*COURSE
	const DEPTH:=ROWS*COURSE
	var joint:=FIELD.surface("rough_concrete",1.05,Color("645948"))
	var stone:=FIELD.surface("rough_concrete",1.64,Color("c4c1ba"))
	stone.vertex_color_use_as_albedo=true
	stone.vertex_color_is_srgb=true
	stone.roughness=.87
	stone.normal_scale=.61
	var colors:=[Color("ebdcc4"),Color("c5b79f"),Color("b6afa0"),Color("e4d4bf"),Color("f5ede3"),Color("c9b399"),Color("ac9c89")]
	b.box(joint,Vector3((WEST+EAST)*.5,.023,-1.984-DEPTH*.5),Vector3(EAST-WEST,.083,DEPTH))
	var taken:={}
	for row in ROWS:
		for col in COLS:
			var key:=row*COLS+col
			if taken.has(key): continue
			var border:=row>=ROWS-2 or col==0 or col==COLS-1
			var deep:=2 if row<ROWS-1 and (border or (row<ROWS-3 and rng.randf()<.27)) else 1
			var wide:=2 if not border and col<COLS-2 and not taken.has(key+1) and rng.randf()<.795 else 1
			if wide>1: taken[key+1]=true
			if deep>1:
				taken[key+COLS]=true
				if wide>1: taken[key+COLS+1]=true
			var tint:Color=colors[rng.randi()%colors.size()].lerp(Color("c9c5be"),.57)
			if row<4 or border: tint=tint.darkened(rng.randf_range(.04,.22))
			var mid:=Vector3(WEST+COURSE*(col+wide*.5),.072+rng.randf_range(-.001,.001),-1.984-COURSE*(row+deep*.5))
			var hx:=COURSE*.5*wide-.0043
			var hz:=COURSE*.5*deep-.0043
			var a:=[X*hx+N*hz,X*hx-N*hz,-X*hx-N*hz,-X*hx+N*hz]
			b.quad(stone,mid+a[0],mid+a[1],mid+a[2],mid+a[3],U,tint)
			for j in 4:
				var p:Vector3=a[j]
				var q:Vector3=a[(j+1)%4]
				var n:=(p+q).normalized()
				b.quad(stone,mid+p,mid+q,mid+q+q.sign()*.003-U*.008,mid+p+p.sign()*.003-U*.008,n+U,tint)
	b.collide=true
	b.quad(joint,Vector3(WEST,.07,-1.99),Vector3(EAST,.07,-1.99),Vector3(EAST,.07,-8.64),Vector3(WEST,.07,-8.64),U)
	b.collide=false

func _lantern(bay:Node3D) -> void:
	var iron:=Mats.solid(Color("343736"),.46,.65)
	var lit:=Mats.solid(Color("ffe0af"),.33,0.,{"emit":Color("ffc580"),"energy":4.2})
	var p:=Vector3(.005,2.27,-3.258)
	b.cylinder(iron,p-N*.214,.082,.04,24,Basis(X,-PI*.5))
	b.beam(iron,p-N*.202,p,.046,.04)
	b.cylinder(iron,p+U*.144,.142,.102,6,Basis.IDENTITY,Color.WHITE,true,false,.026)
	b.cylinder(iron,p+U*.233,.022,.055,12)
	b.cylinder(iron,p-U*.173,.041,.078,6,Basis.IDENTITY,Color.WHITE,true,false,.103)
	for i in 6:
		var dir:=X.rotated(U,i*TAU/6)
		b.beam(iron,p+U*.144+dir*.121,p-U*.098+dir*.093,.012,.013)
	b.cylinder(iron,p+U*.133,.143,.012,6)
	var light_mesh:=MeshBuilder.new()
	light_mesh.collide=false
	light_mesh.cylinder(lit,p-U*.099,.09,.237,6,Basis.IDENTITY,Color.WHITE,true,false,.121)
	light_mesh.commit(bay,"PorchGlass",false)


func _lamp(root:Node3D, pos:Vector3, tint:Color, watts:float, reach:float, radius:float, shadows:bool) -> void:
	var lamp:=OmniLight3D.new()
	lamp.position=pos
	lamp.omni_range=reach
	lamp.omni_attenuation=1.29
	lamp.light_energy=watts
	lamp.light_color=tint
	lamp.light_size=radius
	lamp.light_specular=0. if pos.z<0. else .11
	lamp.light_volumetric_fog_energy=.15
	lamp.shadow_enabled=shadows
	lamp.shadow_bias=.038
	lamp.shadow_normal_bias=.63
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=16.
	lamp.distance_fade_length=6.
	lamp.distance_fade_shadow=16.
	lamp.set_meta("base_energy",watts)
	root.add_child(lamp)


func _lighting(bay:Node3D) -> void:
	_lamp(bay,Vector3(.005,2.255,-3.407),Color("ffd6a0"),1.285,7.85,.117,true)
	_lamp(bay,Vector3(-.679,2.482,-2.291),Color("ffe6c6"),.176,3.65,.31,true)
	_lamp(bay,Vector3(4.53,1.89,-2.28),Color("ffe8be"),.297,3.81,.351,true)
	_lamp(bay,Vector3(-3.1,1.822,-5.102),Color("a8c4ef"),.426,5.5,.51,true)
	# Diffuse spill from the yard and adjacent windows, kept out of glass highlights.
	_lamp(bay,Vector3(-1.8,1.31,-6.234),Color("c9d8f5"),.591,7.2,.44,true)
	_lamp(bay,Vector3(4.1,1.27,-5.502),Color("ffebcf"),.639,4.8,.37,true)
	_lamp(bay,Vector3(-4.233,2.96,15.856),Color("ffdfbf"),.645,7.52,.373,true)
	_lamp(bay,Vector3(-4.26,3.14,9.042),Color("92aedb"),.207,6.22,.389,true)
	_lamp(bay,Vector3(-4.28,2.43,3.03),Color("c5d1ee"),.212,5.83,.42,true)
	_lamp(bay,Vector3(-4.121,2.57,-1.45),Color("b8cbec"),.193,4.61,.46,true)
