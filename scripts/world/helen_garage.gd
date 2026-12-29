extends RefCounted
## The hall door and personnel door are dynamic and belong to the house.
## The lowered vestibule and workshop share the garage's visibility group.

const F := .072
const Plan := preload("res://scripts/world/helen_plan.gd")
const SPAN := Plan.LEAF/3.08     # door hardware was drawn for a wider leaf
const RACK := Vector3(.80,F,8.41)
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const COVERED := -2.13          # centre lines of the two parked cars
const SEDAN := .32
var home: Node3D
var b := MeshBuilder.new()
var concrete := Mats.shader_mat("res://shaders/garage_slab.gdshader",{
	"diffuse_map":Mats.tex(Mats.TEX % ["brushed_concrete_03","brushed_concrete_03","diff"]),
	"normal_map":Mats.tex(Mats.TEX % ["brushed_concrete_03","brushed_concrete_03","nor_gl"]),
	"arm_map":Mats.tex(Mats.TEX % ["brushed_concrete_03","brushed_concrete_03","arm"]),
	"weather":Mats.tex("res://assets/wear/weather.png")})
const Tone := preload("res://scripts/world/den_tone.gd")
var ash := Tone.aged("romantic_veneer",.94,Color("96774f"),{"stains":.7,"contrast":1.9,"normal":.7})
var steel := Mats.solid(Color("888883"),.42,.56)
var zinc := Mats.solid(Color("bdc1bf"),.42,.63)
var frame := Mats.solid(Color("424547"),.52,.34)
var rubber := Mats.solid(Color("272829"),.8)
var slate := Mats.solid(Color("38495b"),.45,.16)
var paint := Mats.solid(Color("c7c7be"),.51,.22)
var glass := Mats.solid(Color("25333b"),.14,.36)
var red := Mats.solid(Color("8e3925"),.43,.24)
var gold := Mats.solid(Color("d09f42"),.55,.23)
var tube := Mats.solid(Color("f3f7ff"),.32,0.,{"emit":Color("e2ecff"),"energy":5.2})
var spent := Mats.solid(Color("6d6a66"),.5)


func build(root: Node3D, kit: HouseKit) -> void:
	home = Node3D.new()
	home.name = "GarageInterior"
	root.add_child(home)
	_floor(kit)
	preload("res://scripts/world/helen_mudroom.gd").new().build(home,kit)
	for x: float in Plan.GARAGES: _overhead(x)
	Props.spawn(home,"covered_car",Vector3(COVERED,F,11.34),Vector3(0,-.6,0),1.0)
	_storage()
	_tool_board()
	_lighting()
	preload("res://scripts/world/garage_gear.gd").new().build(home,b)
	b.commit(home,"GarageShell",true)


func _floor(kit: HouseKit) -> void:
	# The lower slab extends under the three wooden treads.
	var left := Plan.WEST
	var right := Plan.BAY
	var cut := Plan.NOOK-.12        # the passage closes the wall west of here
	b.box(concrete,Vector3((left+right)*.5,F-.061,10.875),Vector3(right-left+.02,.122,5.85))
	b.box(kit.foundation,Vector3(right+.06,.226,10.90),Vector3(.12,.452,5.8))
	b.box(kit.foundation,Vector3((cut+right)*.5,.245,7.943),Vector3(right-cut,.49,.12))
	b.collide = false
	b.box(kit.foundation,Vector3(left+.014,.17,10.90),Vector3(.062,.215,5.8))
	b.box(kit.foundation,Vector3(right-.022,.154,10.90),Vector3(.046,.185,5.8))
	b.box(rubber,Vector3((left+right)*.5,F+.0008,10.563),Vector3(right-left,.001,.009))
	b.box(rubber,Vector3((left+right)*.5,F+.0008,8.99),Vector3(.008,.001,2.0))
	for side: float in [-1.,1.]:
		b.box(rubber,Vector3(COVERED+.731*side,F+.005,9.42),Vector3(.38,.016,.163))
		b.bbox(frame,Vector3(COVERED+.731*side,F+.045,9.42),Vector3(.36,.082,.128),Basis.IDENTITY,Color.WHITE,.027)
	# Slotted floor drain between the cars, and conduit.
	var drain := (left+right)*.5
	b.box(steel,Vector3(drain,F+.0015,11.36),Vector3(.117,.004,2.719))
	for i in 55:
		b.box(rubber,Vector3(drain,F+.004,10.041+.049*i),Vector3(.088,.003,.021))
	var end := right
	b.cylinder(steel,Vector3(cut,2.764,8.047),.018,end-cut,12,Basis(Z,-PI*.5))
	for i in 4:
		b.box(zinc,Vector3(lerpf(cut+.22,end-.22,i/3.),2.764,8.033),Vector3(.025,.048,.069))
	var outlet := -.12
	b.cylinder(steel,Vector3(outlet,1.39,8.05),.016,1.38,12)
	b.bbox(steel,Vector3(outlet,1.41,8.073),Vector3(.113,.167,.085),Basis.IDENTITY,Color.WHITE,.009)
	b.box(paint,Vector3(outlet,1.421,8.122),Vector3(.058,.078,.012))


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


func _overhead(x: float) -> void:
	b.collide = false
	# Inside of each sectional door. The outward-facing glass is opaque from
	# within, with dark backing between the internal grids.
	var axis := Basis(Z,-PI*.5)
	var face := Basis(X,-PI*.5)
	for row in 4:
		var pitch := (Plan.LIFT-.066)/4.
		var y := .036+pitch*(row+.5)
		var mid := Vector3(x,y,13.77)
		b.bbox(paint,mid,Vector3(3.012*SPAN,pitch-.010,.062),Basis.IDENTITY,Color.WHITE,.005)
		for i in 4:
			var p := mid + Vector3((i-1.5)*.72*SPAN,0,-.032)
			if row==3:
				b.bbox(zinc,p,Vector3(.599*SPAN,.326,.025),Basis.IDENTITY,Color.WHITE,.005)
				b.box(glass,p-Z*.015,Vector3(.527*SPAN,.246,.012))
				b.box(paint,p-Z*.026,Vector3(.023,.263,.025))
				b.box(paint,p-Z*.026,Vector3(.538*SPAN,.024,.025))
			else:
				b.bbox(paint,p,Vector3(.661*SPAN,.369,.031),Basis.IDENTITY,Color.WHITE,.013)
		b.box(steel,mid-UP*(pitch*.5-.018)-Z*.056,Vector3(3.044*SPAN,.039,.054))
		for at: float in [-1.467,-.715,0.,.715,1.467]:
			var dx := at*SPAN
			var joint := mid+X*dx-UP*pitch*.5-Z*.091
			b.box(zinc,joint,Vector3(.061,.166,.024))
			b.cylinder(steel,joint-X*.045-Z*.017,.018,.09,12,axis)
			for dy: float in [-.062,.062]:
				b.cylinder(frame,joint+UP*dy-Z*.012,.008,.009,6,face)
	b.box(rubber,Vector3(x,.097,13.708),Vector3(3.036*SPAN,.054,.046))
	for side: float in [-1.,1.]:
		var track := Vector3(x+(Plan.LEAF*.5-.005)*side,2.39,13.677)
		b.beam(steel,track,track-UP*2.318,.054,.067)
		_track_elbow(track)
		var start := track+UP*.267-Z*.267
		var reach := 2.248
		b.beam(steel,start,start-Z*reach,.067,.054)
		b.beam(frame,start-UP*.015,start-Z*reach-UP*.015,.068,.009)
		for depth:float in [.19,reach-.168]:
			b.beam(steel,start-Z*depth,start-Z*depth+UP*.34,.036,.04)
			b.beam(zinc,start-Z*depth,start-Z*depth+UP*.34-X*.164*side,.021,.024)
	# The torsion shaft passes above the track radius, on wall bearings.
	var shaft := Vector3(x,2.6,13.71)
	b.cylinder(zinc,shaft-X*1.599*SPAN,.025,3.198*SPAN,14,axis)
	for s: float in [-1.,1.]:
		var bearing := shaft+X*(s*1.572*SPAN)
		b.box(steel,bearing+Z*.059,Vector3(.036,.115,.064))
		b.cylinder(frame,bearing-X*.019,.046,.038,16,axis)
		b.cylinder(frame,shaft+X*(s*.337-.263),.055,.526,16,axis)
		for i in 22:
			b.cylinder(steel,shaft+X*(s*.337-.258+i*.024),.058,.009,12,axis)
	var drive_x := x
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
	var rack := RACK
	var half := .64
	var axis := Basis(X,PI*.5)
	b.collide = true
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var p := rack+Vector3(s*half,0,t*.271)
			b.bbox(frame,p+UP*1.056,Vector3(.044,2.112,.048),Basis.IDENTITY,Color.WHITE,.004)
			b.box(steel,p+UP*.015,Vector3(.084,.03,.087))
		b.beam(steel,rack+Vector3(s*half,.073,-.272),rack+Vector3(-s*half,2.028,-.272),.021,.014)
	for j in 5:
		var p := rack + UP*(.13+j*.456)
		b.box(ash,p,Vector3(half*2.+.078,.033,.551))
		b.box(red,p+Z*.287-UP*.011,Vector3(half*2.+.061,.042,.028))
	b.collide = false
	for j in 4:
		for col in 2:
			if j==1 and col==1: continue
			var a := rack + Vector3((col-.5)*.594,.147+j*.456,0)
			if (j+col)%3 == 0:
				Props.spawn(home,"cardboard_box_01",a,Vector3(0,87.+col*3,0),.922,[],false)
			else:
				var tone: Material = slate if j%2 else frame
				b.bbox(tone,a+UP*.155,Vector3(.529,.309,.391),Basis.IDENTITY,Color.WHITE,.022)
				b.bbox(steel,a+UP*.317,Vector3(.558,.039,.418),Basis.IDENTITY,Color.WHITE,.011)
				b.bbox(rubber,a+UP*.238+Z*.197,Vector3(.146,.046,.016),Basis.IDENTITY,Color.WHITE,.005)
				b.box(paint,a+Vector3(.083,.122,.196),Vector3(.164,.063,.003))
			for dx: float in [-half,half]:
				b.cylinder(zinc,rack+Vector3(dx,.12+j*.456+col*.091,.295),.006,.008,8,axis)
	# Spare wheels beside the rack, a ladder flat against the west wall.
	var tire_stack := CylinderShape3D.new()
	tire_stack.radius = .327
	tire_stack.height = .788
	var bounds := CollisionShape3D.new()
	bounds.shape = tire_stack
	bounds.position = Vector3(-.26,F+tire_stack.height*.5,8.36)
	var body := StaticBody3D.new()
	body.name = "TireStack"
	body.add_child(bounds)
	home.add_child(body)
	var foot := Vector3(Plan.WEST+.085,F+.0325,11.72)
	var v := Vector3(Plan.WEST+.0355-foot.x,2.26,0)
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


## Plank backing with hung tools on the hall partition. The cars leave no
## room for a bench, so a narrow shelf carries the tins.
func _tool_board() -> void:
	const AT := 12.36
	const LONG := 1.72
	var face := Plan.BAY-.004
	var board := Tone.aged("weathered_plank_siding",1.33,Color("83705a"),{"stains":.5,"drips":.2})
	b.collide = false
	b.box(board,Vector3(face-.0165,F+1.566,AT),Vector3(.033,.936,LONG))
	for j in 3:
		b.box(zinc,Vector3(face-.062,F+1.176+j*.316,AT),Vector3(.061,.045,LONG-.12))
	# Combination spanners hanging from individual hooks, ordered by size.
	for i in 9:
		var handle := Vector3(face-.138,F+1.826,AT-.743+.106*i)
		var length := .183 + .0235*i
		b.box(frame,handle+X*.043,Vector3(.096,.014,.015))
		b.bbox(zinc,handle-UP*(length*.5),Vector3(.014,length,.022),Basis.IDENTITY,Color.WHITE,.004)
		for side: float in [-1.,1.]:
			b.beam(zinc,handle-UP*length-Z*.009*side,handle-UP*(length+.034)-Z*.026*side,.013,.014)
		b.cylinder(steel,handle-X*.006,.023,.012,16,Basis(Z,-PI*.5))
		b.cylinder(frame,handle-X*.009,.01,.021,12,Basis(Z,-PI*.5))
	var top := F+1.035
	b.bbox(ash,Vector3(face-.092,top-.012,AT),Vector3(.180,.024,LONG),Basis.IDENTITY,Color.WHITE,.003)
	for z: float in [-.74,-.02,.70]:
		b.bbox(zinc,Vector3(face-.004,top-.10,AT+z),Vector3(.005,.17,.024))
		b.beam(zinc,Vector3(face-.008,top-.17,AT+z),Vector3(face-.150,top-.026,AT+z),.018,.004)
	for i in 3:
		var p := Vector3(face-.088,top,AT-.724+.128*i)
		var paint_tin: Material = [red,slate,gold][i]
		b.cylinder(paint_tin,p,.054,.203,24)
		b.cylinder(paint,p+UP*.053,.055,.092,24)
		b.cylinder(steel,p+UP*.201,.053,.018,20)
		b.cylinder(rubber,p+UP*.217,.029,.027,20)


func _lighting() -> void:
	b.collide = false
	for entry in [[-.86,11.676,3.0,"f1f6ee",5.8],[.33,9.106,2.0,"ffe6c4",5.0],[-2.05,9.262,2.3,"eaf3ee",5.2]]:
		var p := Vector3(entry[0],2.956,entry[1])
		b.bbox(paint,p,Vector3(.253,.083,1.19),Basis.IDENTITY,Color.WHITE,.009)
		# Reflector, two tubes with darkened ends, tombstones and hangers.
		b.bbox(paint,p-UP*.052,Vector3(.236,.022,1.17),Basis.IDENTITY,Color.WHITE,.003)
		for dx: float in [-.059,.059]:
			var at := p+Vector3(dx,-.092,-.563)
			b.cylinder(tube,at+Z*.055,.0185,1.016,18,Basis(X,PI*.5))
			for side: float in [0.,1.]:
				b.cylinder(spent,at+Z*(.012+1.059*side),.0186,.043,18,Basis(X,PI*.5))
				b.cylinder(zinc,at+Z*(-.004+1.118*side),.0190,.016,18,Basis(X,PI*.5))
				b.bbox(paint,p+Vector3(dx,-.083,-.575+1.150*side),Vector3(.030,.062,.018),Basis.IDENTITY,Color.WHITE,.003)
		for side: float in [-.42,.42]: b.bbox(steel,p+Vector3(0,.041,side),Vector3(.05,.006,.05),Basis.IDENTITY,Color.WHITE,.001)
		# The tubes light the room as a surface. A small unshadowed glow
		# stands in for what the reflector returns to the ceiling.
		var lamp := AreaLight3D.new()
		lamp.position = p-UP*.125
		lamp.basis = Basis(X,-PI*.5)
		lamp.area_size = Vector2(.22,1.10)
		lamp.area_range = entry[4]
		lamp.light_energy = entry[2]
		lamp.light_color = Color(entry[3])
		lamp.light_specular = .55
		lamp.light_cull_mask = 128 | 1
		lamp.shadow_enabled = true
		lamp.shadow_bias = .04
		lamp.shadow_normal_bias = .8
		lamp.light_volumetric_fog_energy = .05
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 7.65
		lamp.distance_fade_shadow = 7.65
		lamp.distance_fade_length = 3.
		home.add_child(lamp)
		var glow := OmniLight3D.new()
		glow.position = p-UP*.34
		glow.light_energy = entry[2]*.19
		glow.light_color = Color(entry[3])
		glow.omni_range = 3.9
		glow.omni_attenuation = .9
		glow.light_specular = 0.
		glow.light_volumetric_fog_energy = 0.
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 7.65
		glow.distance_fade_length = 3.
		home.add_child(glow)
