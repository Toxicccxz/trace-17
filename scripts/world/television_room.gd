extends RefCounted
## Court reporting describes opposing seats, TV and foot bath. Everything
## below that level of detail (including the programme) is scenic dressing.
const Sofa := preload("res://scripts/world/sofa.gd")
const TV := Vector3(6.407,1.115,5.889)
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const TABLE := Vector3(5.031,.511,5.992)
var b: MeshBuilder
var oak := Mats.pbr("romantic_veneer",1.31,Color("723f2e"),{"rough":.63,"normal":.42})
var ebony := Mats.solid(Color("28272a"),.329,.21)
var brass := Mats.solid(Color("af9261"),.35,.61)


func build(root: Node3D, details: MeshBuilder) -> void:
	b = details
	Sofa.new().build(root,true)
	Sofa.new().build(root,false,true)
	_table(root)
	_television(root)
	_foot_bath()
	_remote()
	b.xf = Transform3D.IDENTITY
	# Lamp on the writing surface, dark drapes at the east end of the room.
	var art := preload("res://scripts/world/reading_room.gd").new()
	art.rng.seed=142
	art.b=b
	art._frame(Vector3(4.897,2.209,3.6),0.,Vector2(.835,.573),435883)
	art._frame(Vector3(5.633,2.08,7.8),180.,Vector2(.591,.758),11322)
	art._stack(TABLE+Vector3(.318,.466,.013),[8,41],.10,false)
	b.xf=Transform3D.IDENTITY
	Props.spawn(root,"potted_plant_02",Vector3(3.062,.5,4.013),Vector3(0,14,0),.92)
	# Keep the side table between the edge of the arch (x=4.03) and the sofa.
	var side := Props.spawn(root,"side_table_01",Vector3(4.306,.5,7.29),Vector3(0,1,0),.88)
	var top := Props.aabb_of(side,Transform3D.IDENTITY).end.y
	Props.spawn(root,"mantel_clock_01",Vector3(side.position.x,top,side.position.z),Vector3(0,180,0),.85,[],false)
	_window()


func _block(root: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	var box := CollisionShape3D.new()
	shape.size=size
	box.shape=shape
	body.position=at
	body.add_child(box)
	root.add_child(body)


func _table(root: Node3D) -> void:
	# Narrow veneered table with a moulded lip and a slatted lower shelf.
	_block(root,TABLE+U*.233,Vector3(1.161,.466,.587))
	var inset := Mats.pbr("wood_table_001",1.032,Color("845236"),{"rough":.61,"normal":.26})
	inset.clearcoat_enabled=true
	inset.clearcoat=.18
	inset.clearcoat_roughness=.33
	b.xf=Transform3D(Basis.IDENTITY,TABLE)
	b.bbox(oak,U*.437,Vector3(1.161,.047,.587),Basis.IDENTITY,Color.WHITE,.012)
	b.bbox(inset,U*.461,Vector3(1.103,.009,.53),Basis.IDENTITY,Color.WHITE,.004)
	for side in [-1.,1.]:
		b.box(oak,Vector3(0,.389,.245*side),Vector3(1.022,.057,.026))
		b.box(oak,Vector3(.504*side,.389,0),Vector3(.031,.057,.482))
		b.box(oak,Vector3(0,.127,.235*side),Vector3(.998,.034,.042))
		for s in [-1.,1.]:
			var p := Vector3(.498*side,0,.231*s)
			b.bbox(oak,p+U*.323,Vector3(.061,.203,.061),Basis.IDENTITY,Color.WHITE,.006)
			b.cylinder(oak,p,.021,.235,24,Basis.IDENTITY,Color.WHITE,true,true,.034)
			b.cylinder(brass,p+U*.021,.023,.012,24)
			b.cylinder(oak,p+U*.193,.034,.012,24)
	for j in 19:
		b.bbox(oak,Vector3((j-9)*.05,.138,0),Vector3(.032,.017,.445),Basis.IDENTITY,Color.WHITE,.004)
	b.xf=Transform3D.IDENTITY


func _television(root: Node3D) -> void:
	var turn := Basis(U,-PI*.5)
	b.xf=Transform3D(turn,TV)
	_block(root,TV-U*.3075,Vector3(.604,.615,1.284))
	_block(root,TV+U*.326,Vector3(.565,.632,.966))
	b.bbox(oak,Vector3(0,-.574,0),Vector3(1.2,.082,.517),Basis.IDENTITY,Color.WHITE,.014)
	for i in 3:
		b.bbox(oak,Vector3(0,-.522+i*.25,0),Vector3(1.284,.043,.601),Basis.IDENTITY,Color.WHITE,.009)
		if i==2: break
		var metal := Mats.solid(Color("a7a39c") if i else Color("363334"),.41,.25)
		b.bbox(metal,Vector3(0,-.427+i*.25,.05),Vector3(.464,.14,.433),Basis.IDENTITY,Color.WHITE,.005)
		for x: float in [-.188,.188]:
			for z: float in [-.127,.223]:
				b.cylinder(ebony,Vector3(x,-.5005+i*.25,z),.015,.0045,12)
		b.box(ebony,Vector3(0,-.413+i*.25,.268),Vector3(.301,.055,.007))
		for j in 8:
			b.box(brass,Vector3((j-3.5)*.032,-.466+i*.25,.269),Vector3(.015,.004,.007))
	for s in [-1.,1.]:
		for t in [.26,.604]:
			b.bbox(oak,Vector3(t*s,-.287,0),Vector3(.036,.51,.56))
		b.bbox(oak,Vector3(s*.433,-.271,.286),Vector3(.338,.453,.031))
		b.bbox(oak,Vector3(s*.433,-.271,.305),Vector3(.276,.39,.015),Basis.IDENTITY,Color.WHITE,.007)
		b.cylinder(brass,Vector3(s*.344,-.191,.312),.013,.035,18,Basis(X,PI*.5))
	# Silver, 4:3, deep case and a slightly proud anti-glare glass panel.
	var bezel := Mats.solid(Color("858482"),.39,.38)
	var cloth := Mats.pbr("cotton_jersey",.21,Color("403f40"),{"normal":.42})
	# Recessed foot under both the deep tube housing and the speaker bezel.
	b.bbox(ebony,Vector3(0,.006,.01),Vector3(.754,.013,.43),Basis.IDENTITY,Color.WHITE,.004)
	b.bbox(ebony,Vector3(0,.321,-.066),Vector3(.816,.624,.431),Basis.IDENTITY,Color.WHITE,.072)
	b.bbox(bezel,Vector3(0,.326,.17),Vector3(.966,.632,.17),Basis.IDENTITY,Color.WHITE,.024)
	b.bbox(ebony,Vector3(0,.348,.251),Vector3(.766,.562,.032),Basis.IDENTITY,Color.WHITE,.014)
	for s in [-1.,1.]:
		b.bbox(cloth,Vector3(s*.427,.336,.255),Vector3(.063,.539,.008))
		b.bbox(ebony,Vector3(s*.313,.033,.252),Vector3(.097,.014,.015))
	for j in 6:
		b.box(bezel,Vector3(.271+.016*j,.033,.263),Vector3(.009,.005,.007))
	b.box(Mats.solid(Color("989da7"),.27,.25),Vector3(0,.039,.258),Vector3(.068,.009,.006))
	var screen := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(.716,.535)
	screen.mesh=panel
	screen.material_override=Mats.shader_mat("res://shaders/telecast.gdshader",{
		"region":preload("res://assets/earth/markham_8.jpg")
	})
	screen.transform=b.xf*Transform3D(Basis.IDENTITY,Vector3(0,.349,.269))
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(screen)
	b.xf=Transform3D.IDENTITY


func _window() -> void:
	var fabric := Mats.pbr("cotton_jersey",.359,Color("493631"),{"double":true})
	b.cylinder(brass,Vector3(6.616,2.747,4.836),.017,1.968,18,Basis(X,PI*.5))
	for z: float in [4.855,6.78]:
		b.cylinder(brass,Vector3(6.616,2.747,z),.012,.184,14,Basis(Z,-PI*.5))
		b.cylinder(brass,Vector3(6.79,2.747,z),.031,.011,20,Basis(Z,-PI*.5))
	for side in [-1.,1.]:
		for j in 48:
			var points := []
			for k: int in [j,j+1]:
				var u := k/48.
				var wave := u*TAU*5.
				var x := 6.626+.042*cos(wave)
				# Draw the fabric clear of both rear corners of the television cabinet.
				var opening := .76 if side>0. else .60
				var z: float = 5.8+side*lerpf(opening,.925,u)
				points.append(Vector3(x,2.764,z))
				points.append(Vector3(x+.009,.539+.024*sin(wave),z+side*.039))
			b.quad(fabric,points[0],points[1],points[3],points[2],-X)


func _foot_bath() -> void:
	# Spun basin with a hollow rolled rim and separate meniscus.
	b.xf = Transform3D(Basis(Vector3.UP,.22),Vector3(4.279,TABLE.y,5.558))
	var plastic := Mats.solid(Color("a6c9c5"),.31,0.,{"clearcoat":.29,"double":true})
	var water := Mats.glass(Color(.36,.54,.51,.38),.045)
	var rubber := Mats.solid(Color("647771"),.58)
	b.cylinder(rubber,Vector3.ZERO,.173,.006,64)
	b.cylinder(plastic,Vector3.UP*.006,.178,.009,64)
	var section := [[.178,.006],[.182,.007],[.187,.012],[.190,.019],[.214,.147],[.217,.151],
		[.226,.151],[.228,.148],[.228,.144],[.231,.144],[.231,.15],[.229,.154],[.225,.156],
		[.213,.156],[.21,.153],[.186,.022],[.18,.016],[.172,.015]]
	for i in section.size()-1:
		var start: Array = section[i]
		var end: Array = section[i+1]
		b.cylinder(plastic,Vector3.UP*start[1],start[0],end[1]-start[1],64,Basis.IDENTITY,Color.WHITE,false,true,end[0])
	b.cylinder(water,Vector3.UP*.091,.1985,.001,72)
	b.cylinder(water,Vector3.UP*.092,.197,.0015,72,Basis.IDENTITY,Color.WHITE,false,true,.1995)
	# A folded cotton towel, woven bands and slightly irregular bound edges.
	b.xf = Transform3D(Basis(Vector3.UP,-.21),Vector3(3.819,.501,5.54))
	var cotton := Mats.pbr("cotton_jersey",.32,Color("d6c9af"),{"normal":1.22})
	var stripe := Mats.pbr("cotton_jersey",.26,Color("697e82"))
	for i in 3:
		var p := Vector3(.003*i,.007+.013*i,.003*cos(.1+i))
		b.bbox(cotton,p,Vector3(.248,.015,.337),Basis(Vector3.UP,-.012*i),Color.WHITE,.006)
	for u in [.098,.11,.115]:
		b.box(stripe,Vector3(.006,.0407,u),Vector3(.232,.001,.003))


func _remote() -> void:
	b.xf = Transform3D(Basis(Vector3.UP,1.2),Vector3(4.777,.977,5.876))
	var dark := Mats.solid(Color("2c2b2a"),.43,.04)
	var trim := Mats.solid(Color("676668"),.44,.2)
	b.bbox(dark,Vector3.UP*.011,Vector3(.055,.022,.183),Basis.IDENTITY,Color.WHITE,.008)
	b.bbox(trim,Vector3.UP*.012,Vector3(.0556,.002,.1831),Basis.IDENTITY,Color.WHITE,.0006)
	for row in 7:
		for col in 3:
			var key := trim
			if row==0 and col==0: key=Mats.solid(Color("a54239"),.42)
			if row==5 and col==1: key=Mats.solid(Color("536880"),.5)
			b.bbox(key,Vector3((col-1)*.014,.023,(row-3)*.021),Vector3(.011,.004,.008),Basis.IDENTITY,Color.WHITE,.0017)
