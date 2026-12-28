extends RefCounted
## Court reporting describes opposing seats, TV and foot bath. Everything
## below that level of detail (including the programme) is scenic dressing.
const Sofa := preload("res://scripts/world/sofa.gd")
const TURN := 116.
const TV := Vector3(-6.,1.45,6.72)
var b: MeshBuilder

func build(root: Node3D, details: MeshBuilder) -> void:
	b = details
	Sofa.new().build(root,true)
	Sofa.new().build(root,false,true)
	var axis := Basis(Vector3.UP,deg_to_rad(TURN))
	var centre := TV + axis * Vector3(0,0,-.044)
	Props.spawn(root,"Television_01",centre,Vector3(0,TURN,0),1.,[],false)
	Props.spawn(root,"mantel_clock_01",TV+axis*Vector3(-.57,0,.045),Vector3(0,TURN-14,0),.5,[],false)
	Props.spawn(root,"book_encyclopedia_set_01",TV+axis*Vector3(.56,0,0),Vector3(0,TURN,0),.68,[],false)
	var screen := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(.396,.296)
	screen.mesh = panel
	screen.material_override = Mats.shader_mat("res://shaders/telecast.gdshader",{
		"region":preload("res://assets/earth/markham_8.jpg")
	})
	screen.transform = Transform3D(axis,centre+axis*Vector3(0,.25,.245))
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(screen)
	_foot_bath()
	_remote()
	b.xf = Transform3D.IDENTITY


func _foot_bath() -> void:
	# Spun basin with a hollow rolled rim and separate meniscus.
	b.xf = Transform3D(Basis(Vector3.UP,.22),Vector3(-3.61,.513,5.78))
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
	b.xf = Transform3D(Basis(Vector3.UP,-.21),Vector3(-3.58,.513,5.29))
	var cotton := Mats.pbr("cotton_jersey",.32,Color("d6c9af"),{"normal":1.22})
	var stripe := Mats.pbr("cotton_jersey",.26,Color("697e82"))
	for i in 3:
		var p := Vector3(.003*i,.007+.013*i,.003*cos(.1+i))
		b.bbox(cotton,p,Vector3(.248,.015,.337),Basis(Vector3.UP,-.012*i),Color.WHITE,.006)
	for u in [.098,.11,.115]:
		b.box(stripe,Vector3(.006,.0407,u),Vector3(.232,.001,.003))


func _remote() -> void:
	b.xf = Transform3D(Basis(Vector3.UP,1.2),Vector3(-4.31,1.036,5.24))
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
