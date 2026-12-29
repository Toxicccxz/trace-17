extends RefCounted
## The hall door and personnel door are dynamic and belong to the house.
## The lowered vestibule and workshop share the garage's visibility group.

const F := .072
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var home: Node3D
var b := MeshBuilder.new()
var concrete := Mats.pbr("brushed_concrete_03", 2.66, Color("a9a8a1"), {"normal":.81,"rough":.79})
var riser := Mats.pbr("grooved_concrete_driveway",1.05,Color("b4b0a9"))
var ash := Mats.pbr("wood_table_001",1.27,Color("b69475"))
var steel := Mats.solid(Color("888883"),.42,.56)
var zinc := Mats.solid(Color("bdc1bf"),.42,.63)
var frame := Mats.solid(Color("424547"),.52,.34)
var rubber := Mats.solid(Color("272829"),.8)
var slate := Mats.solid(Color("38495b"),.45,.16)
var paint := Mats.solid(Color("c7c7be"),.51,.22)
var glass := Mats.solid(Color("25333b"),.14,.36)
var red := Mats.solid(Color("8e3925"),.43,.24)
var gold := Mats.solid(Color("d09f42"),.55,.23)
var tube := Mats.solid(Color("f3f7ff"),.32,0.,{"emit":Color("e2ecff"),"energy":5.7})


func build(root: Node3D, kit: HouseKit, period := false) -> void:
	home = Node3D.new()
	home.name = "GarageInterior"
	root.add_child(home)
	_floor(kit,period)
	if period:
		preload("res://scripts/world/helen_mudroom.gd").new().build(home,kit)
	_overhead(-4.975)
	_overhead(-1.325,period)
	Props.spawn(home,"covered_car",Vector3(-4.973,F,10.98),Vector3(0,-1.82,0),1.028)
	_storage()
	_workbench(period)
	_lighting(period)
	b.commit(home,"GarageShell",true)


func _floor(kit: HouseKit,period: bool) -> void:
	if period:
		# The lower slab extends under the three wooden treads.
		b.box(concrete,Vector3(-3.105,F-.061,10.9),Vector3(7.39,.122,5.80))
		b.box(kit.foundation,Vector3(.69,.226,10.90),Vector3(.2,.452,5.8))
	else:
		_ramp(kit)
	b.box(kit.foundation,Vector3(-3.61,.245,7.943),Vector3(6.38,.49,.12))
	b.collide = false
	b.box(kit.foundation,Vector3(-6.786,.17,10.90),Vector3(.062,.215,5.8))
	b.box(kit.foundation,Vector3(.568,.154,12.96 if period else 12.49),Vector3(.046,.185,1.67 if period else 2.62))
	b.box(rubber,Vector3(-4.21,F+.0008,10.563),Vector3(5.12,.001,.009))
	b.box(rubber,Vector3(-3.115,F+.0008,10.91),Vector3(.008,.001,5.77))
	for side: float in [-1.,1.]:
		b.box(rubber,Vector3(-4.978+.731*side,F+.005,9.06),Vector3(.38,.016,.163))
		b.bbox(frame,Vector3(-4.978+.731*side,F+.045,9.06),Vector3(.36,.082,.128),Basis.IDENTITY,Color.WHITE,.027)
	# Slotted floor drain and conduit.
	b.box(steel,Vector3(-1.746,F+.0015,9.52),Vector3(.117,.004,2.719))
	for i in 55:
		b.box(rubber,Vector3(-1.746,F+.004,8.201+.049*i),Vector3(.088,.003,.021))
	b.box(concrete,Vector3(-4.18,.789,8.018),Vector3(5.18,.669,.037))
	b.box(steel,Vector3(-4.18,1.126,8.037),Vector3(5.19,.04,.031))
	var end := -1.682 if period else .59
	b.cylinder(steel,Vector3(-6.8,2.764,8.047),.018,end+6.8,12,Basis(Z,-PI*.5))
	for i in 5:
		b.box(zinc,Vector3(lerpf(-6.52,end-.28,i*.25),2.764,8.033),Vector3(.025,.048,.069))
	var outlet := -1.915 if period else -1.08
	b.cylinder(steel,Vector3(outlet,1.39,8.05),.016,1.38,12)
	b.bbox(steel,Vector3(outlet,1.41,8.073),Vector3(.113,.167,.085),Basis.IDENTITY,Color.WHITE,.009)
	b.box(paint,Vector3(outlet,1.421,8.122),Vector3(.058,.078,.012))


func _ramp(kit: HouseKit) -> void:
	# Three level rectangles around an L-shaped ramp with a mitred return.
	# The tongue at the top meets the threshold at the finished floor height.
	b.box(concrete,Vector3(-4.22,F-.061,10.9),Vector3(5.16,.122,5.80))
	b.box(concrete,Vector3(-.525,F-.061,12.49),Vector3(2.23,.122,2.62))
	b.box(kit.foundation,Vector3(.085,.25,8.98),Vector3(1.01,.50,1.96))
	var corner := Vector3(-.42,.5,9.96)
	var point := Vector3(-1.64,F,11.18)
	b.quad(riser,Vector3(-1.64,F,8.),Vector3(-.42,.5,8.),corner,point,UP)
	b.quad(riser,corner,Vector3(.59,.5,9.96),Vector3(.59,F,11.18),point,UP)
	b.box(kit.foundation,Vector3(.69,.226,11.88),Vector3(.2,.452,3.84))


func _track_elbow(track: Vector3) -> void:
	# A common cross-section at each station closes the wedge-shaped
	# cracks between the upright and ceiling runs.
	var center := track-Z*.267
	var half_width := X*.0335
	var normal := Z
	for i in 16:
		var angle := (i+1)*PI/32.
		var next := Z*cos(angle)+UP*sin(angle)
		var inner := center+normal*.24
		var outer := center+normal*.294
		var inner_next := center+next*.24
		var outer_next := center+next*.294
		for sign_x:float in [-1.,1.]:
			var offset := half_width*sign_x
			b.quad(steel,inner+offset,outer+offset,outer_next+offset,inner_next+offset,offset)
		b.quad(steel,inner-half_width,inner+half_width,inner_next+half_width,inner_next-half_width,-normal-next)
		b.quad(steel,outer-half_width,outer+half_width,outer_next+half_width,outer_next-half_width,normal+next)
		normal = next


func _overhead(x: float, beside_vestibule := false) -> void:
	b.collide = false
	# Inside of each sectional door. The outward-facing glass is opaque from
	# within, with dark backing between the internal grids.
	var axis := Basis(Z,-PI*.5)
	var face := Basis(X,-PI*.5)
	for row in 4:
		var y := .327+.581*row
		var mid := Vector3(x,y,13.77)
		b.bbox(paint,mid,Vector3(3.012,.571,.062),Basis.IDENTITY,Color.WHITE,.005)
		for i in 4:
			var p := mid + Vector3((i-1.5)*.72,0,-.032)
			if row==3:
				b.bbox(zinc,p,Vector3(.599,.346,.025),Basis.IDENTITY,Color.WHITE,.005)
				b.box(glass,p-Z*.015,Vector3(.527,.266,.012))
				b.box(paint,p-Z*.026,Vector3(.023,.283,.025))
				b.box(paint,p-Z*.026,Vector3(.538,.024,.025))
			else:
				b.bbox(paint,p,Vector3(.661,.409,.031),Basis.IDENTITY,Color.WHITE,.013)
		b.box(steel,mid-UP*.273-Z*.056,Vector3(3.044,.039,.054))
		for dx: float in [-1.467,-.715,0.,.715,1.467]:
			var joint := mid+X*dx-UP*.29-Z*.091
			b.box(zinc,joint,Vector3(.061,.166,.024))
			b.cylinder(steel,joint-X*.045-Z*.017,.018,.09,12,axis)
			for dy: float in [-.062,.062]:
				b.cylinder(frame,joint+UP*dy-Z*.012,.008,.009,6,face)
	b.box(rubber,Vector3(x,.097,13.708),Vector3(3.036,.054,.046))
	for side: float in [-1.,1.]:
		var track := Vector3(x+1.535*side,2.39,13.677)
		b.beam(steel,track,track-UP*2.318,.054,.067)
		_track_elbow(track)
		var start := track+UP*.267-Z*.267
		# The short track ends on a bracket on the return wall.
		var short_track := beside_vestibule and side>0.
		var reach := start.z-12.155 if short_track else 2.548
		b.beam(steel,start,start-Z*reach,.067,.054)
		b.beam(frame,start-UP*.015,start-Z*reach-UP*.015,.068,.009)
		if short_track:
			b.box(zinc,start-Z*reach,Vector3(.131,.159,.023))
		for depth:float in [.19,reach-.168]:
			b.beam(steel,start-Z*depth,start-Z*depth+UP*.34,.036,.04)
			b.beam(zinc,start-Z*depth,start-Z*depth+UP*.34+X*.164*side,.021,.024)
	# The torsion shaft passes above the track radius, on wall bearings.
	var shaft := Vector3(x,2.6,13.71)
	b.cylinder(zinc,shaft-X*1.599,.025,3.198,14,axis)
	for s: float in [-1.,1.]:
		var bearing := shaft+X*(s*1.572)
		b.box(steel,bearing+Z*.059,Vector3(.036,.115,.064))
		b.cylinder(frame,bearing-X*.019,.046,.038,16,axis)
		b.cylinder(frame,shaft+X*(s*.422-.323),.055,.646,16,axis)
		for i in 27:
			b.cylinder(steel,shaft+X*(s*.422-.318+i*.024),.058,.009,12,axis)
	# The opener and its chain must both clear the vestibule partition.
	var drive_x := x-.607 if beside_vestibule else x
	var motor := Vector3(drive_x,2.718,10.377)
	b.bbox(frame,motor,Vector3(.351,.212,.458),Basis.IDENTITY,Color.WHITE,.047)
	b.bbox(paint,motor-UP*.089,Vector3(.329,.086,.436),Basis.IDENTITY,Color.WHITE,.027)
	var arm := Vector3(drive_x,2.76,13.27)
	b.beam(zinc,motor+UP*.042,arm+Z*.488,.063,.063)
	b.box(steel,arm+Z*.509,Vector3(.133,.121,.043))
	for s: float in [-1.,1.]:
		b.beam(steel,motor+X*s*.134,motor+X*s*.134+UP*.29,.032,.041)
	b.beam(frame,arm,arm+Vector3(0,-.47,.452),.038,.042)
	b.box(steel,arm+Vector3(0,-.47,.459),Vector3(.073,.124,.043))
	b.cylinder(rubber,Vector3(drive_x,2.188,12.973),.004,.575,8)
	b.bbox(red,Vector3(drive_x,2.175,12.973),Vector3(.086,.029,.024),Basis.IDENTITY,Color.WHITE,.009)

func _storage() -> void:
	var rack := Vector3(-2.82,F,8.41)
	var axis := Basis(X,PI*.5)
	b.collide = true
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var p := rack+Vector3(s*.94,0,t*.271)
			b.bbox(frame,p+UP*1.056,Vector3(.044,2.112,.048),Basis.IDENTITY,Color.WHITE,.004)
			b.box(steel,p+UP*.015,Vector3(.084,.03,.087))
		b.beam(steel,rack+Vector3(s*.94,.073,-.272),rack+Vector3(-s*.94,2.028,-.272),.021,.014)
	for j in 5:
		var p := rack + UP*(.13+j*.456)
		b.box(ash,p,Vector3(1.958,.033,.551))
		b.box(red,p+Z*.287-UP*.011,Vector3(1.941,.042,.028))
	b.collide = false
	for j in 4:
		for col in 3:
			if j==1 and col==1: continue
			var a := rack + Vector3((col-1)*.594,.147+j*.456,0)
			if (j+col)%3 == 0:
				Props.spawn(home,"cardboard_box_01",a,Vector3(0,87.+col*3,0),.922,[],false)
			else:
				var tone: Material = slate if j%2 else frame
				b.bbox(tone,a+UP*.155,Vector3(.529,.309,.391),Basis.IDENTITY,Color.WHITE,.022)
				b.bbox(steel,a+UP*.317,Vector3(.558,.039,.418),Basis.IDENTITY,Color.WHITE,.011)
				b.bbox(rubber,a+UP*.238+Z*.197,Vector3(.146,.046,.016),Basis.IDENTITY,Color.WHITE,.005)
				b.box(paint,a+Vector3(.083,.122,.196),Vector3(.164,.063,.003))
			for dx: float in [-.94,.94]:
				b.cylinder(zinc,rack+Vector3(dx,.12+j*.456+col*.091,.295),.006,.008,8,axis)
	# Spare wheels and a folded stepladder against the west wall.
	var tire_stack := CylinderShape3D.new()
	tire_stack.radius = .327
	tire_stack.height = .788
	var bounds := CollisionShape3D.new()
	bounds.shape = tire_stack
	bounds.position = Vector3(-6.376,F+tire_stack.height*.5,8.586)
	var body := StaticBody3D.new()
	body.name = "TireStack"
	body.add_child(bounds)
	home.add_child(body)
	for j in 4:
		var p := Vector3(-6.376,F+.196*j,8.586)
		b.cylinder(rubber,p,.326,.195,36)
		b.cylinder(steel,p+UP*.192,.198,.006,26)
		b.cylinder(frame,p+UP*.198,.149,.002,24)
		for i in 8:
			var a := i*PI*.25
			b.cylinder(rubber,p+Vector3(.117*cos(a),.2,.117*sin(a)),.018,.002,12)
		for k in 4:
			b.cylinder(frame,p+UP*(.036+.037*k),.327,.004,36,Basis.IDENTITY,Color.WHITE,false)
	var foot := Vector3(-6.37,F+.0325,11.28)
	var v := Vector3(-6.8+.0355-foot.x,2.26,0)
	b.collide = true
	for sign_z: float in [-1.,1.]:
		var base := foot+Z*sign_z*.23
		b.beam(zinc,base,base+v,.054,.065)
		b.box(red,base+v,Vector3(.071,.066,.067))
		b.box(rubber,base,Vector3(.078,.065,.082))
	for j in 8:
		var mid := foot+v*(.086+.12*j)
		b.box(steel,mid,Vector3(.078,.033,.442),Basis(Z,atan2(-v.x,v.y)))
	b.collide = false


func _workbench(period: bool) -> void:
	var bench := Vector3(.229,F,12.217)
	if period:
		# Shorter bench against the remaining stretch of wall beside the door.
		b.xf = Transform3D(Basis.from_scale(Vector3(1,1,.74)),Z*(12.925-.74*bench.z))
	var board := Mats.pbr("weathered_plank_siding",1.33,Color("927a5a"))
	b.collide = true
	b.bbox(ash,bench+UP*.933,Vector3(.665,.074,1.915),Basis.IDENTITY,Color.WHITE,.009)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			b.box(frame,bench+Vector3(s*.255,.455,t*.854),Vector3(.046,.909,.058))
	b.box(frame,bench+UP*.164,Vector3(.58,.045,1.74))
	b.collide = false
	b.box(board,bench+Vector3(.351,1.566,0),Vector3(.033,.936,1.96))
	for j in 3:
		b.box(zinc,bench+Vector3(.306,1.176+j*.316,0),Vector3(.061,.045,1.841))
	# Combination spanners hanging from individual hooks, ordered by size.
	for i in 9:
		var handle := bench+Vector3(.23,1.826,-.743+.106*i)
		var length := .183 + .0235*i
		b.box(frame,handle+X*.043,Vector3(.096,.014,.015))
		b.bbox(zinc,handle-UP*(length*.5),Vector3(.014,length,.022),Basis.IDENTITY,Color.WHITE,.004)
		for side: float in [-1.,1.]:
			b.beam(zinc,handle-UP*length-Z*.009*side,handle-UP*(length+.034)-Z*.026*side,.013,.014)
		b.cylinder(steel,handle-X*.006,.023,.012,16,Basis(Z,-PI*.5))
		b.cylinder(frame,handle-X*.009,.01,.021,12,Basis(Z,-PI*.5))
	var toolbox := bench+Vector3(.019,.971,.486)
	b.bbox(red,toolbox+UP*.104,Vector3(.335,.208,.535),Basis.IDENTITY,Color.WHITE,.016)
	b.box(frame,toolbox+UP*.199,Vector3(.346,.021,.542))
	b.bbox(red,toolbox+UP*.247,Vector3(.341,.094,.54),Basis.IDENTITY,Color.WHITE,.022)
	for s: float in [-1.,1.]:
		b.box(zinc,toolbox+Vector3(-.176,.197,.176*s),Vector3(.015,.074,.039))
		b.box(rubber,toolbox+Vector3(0,.311,.092*s),Vector3(.015,.057,.018))
	b.bbox(rubber,toolbox+UP*.334,Vector3(.029,.033,.219),Basis.IDENTITY,Color.WHITE,.008)
	for i in 3:
		var p := bench+Vector3(.024,.971,-.724+.128*i)
		var paint_tin: Material = [red,slate,gold][i]
		b.cylinder(paint_tin,p,.054,.203,24)
		b.cylinder(paint,p+UP*.053,.055,.092,24)
		b.cylinder(steel,p+UP*.201,.053,.018,20)
		b.cylinder(rubber,p+UP*.217,.029,.027,20)
	for side: float in [-1.,1.]:
		Props.spawn(home,"cardboard_box_01",b.xf*(bench+Vector3(.0,.187,.411*side)),Vector3(0,3.*side,0),.76 if period else .96,[],false)
	b.xf = Transform3D.IDENTITY


func _lighting(period: bool) -> void:
	b.collide = false
	for entry in [[-3.101,11.676,2.65,"f4f6ff",5.34],[-2.19 if period else -1.378,9.106,1.45,"ffdfb9",4.61],[-5.511,9.302,1.44,"f6f5ed",4.45]]:
		var p := Vector3(entry[0],2.956,entry[1])
		b.bbox(paint,p,Vector3(.253,.083,1.19),Basis.IDENTITY,Color.WHITE,.009)
		for dx: float in [-.059,.059]:
			b.cylinder(tube,p+Vector3(dx,-.071,-.563),.022,1.126,16,Basis(X,PI*.5))
			for side: float in [-1.,1.]:
				b.box(steel,p+Vector3(dx,-.063,side*.561),Vector3(.052,.081,.032))
		var lamp := OmniLight3D.new()
		lamp.position = p-UP*.297
		lamp.light_energy = entry[2]
		lamp.light_color = Color(entry[3])
		lamp.light_size = .066 if period else .15
		lamp.omni_range = entry[4]
		lamp.omni_attenuation = 1.19
		lamp.light_specular = .058 if period else .33
		lamp.shadow_enabled = true
		lamp.shadow_bias = .05
		lamp.shadow_normal_bias = .61
		lamp.light_volumetric_fog_energy = .067
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 7.65
		lamp.distance_fade_shadow = 7.65
		lamp.distance_fade_length = 3.
		home.add_child(lamp)
