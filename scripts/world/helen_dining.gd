extends RefCounted
## Formal dining room viewed from the piano. The court image shows the
## silhouettes and relative values. Finishes, objects in frames and the
## exact measurements of this suite are interpretations.
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const FLOOR := .50
const TABLE := Vector3(5.26,FLOOR,9.69)
const H := .761
const BUFFET := Vector3(5.244,FLOOR,8.176)
const CAP := .884

var b := MeshBuilder.new()
var walnut := Mats.pbr("romantic_veneer",1.12,Color("684942"),{"normal":.35,"rough":.62})
var trim := Mats.pbr("wood_table_001",.96,Color("52403a"),{"normal":.21,"rough":.50})
var iron := Mats.solid(Color("302524"),.32,.25)
var brass := Mats.solid(Color("b99665"),.31,.77)
var hide := StandardMaterial3D.new()
var piping := Mats.solid(Color("302422"),.38)
var ivory := Mats.solid(Color("eee7d5"),.24,.04,{"clearcoat":.27})
var linen := Mats.pbr("cotton_jersey",.28,Color("e7d8bd"),{"normal":.83})
var hem := Mats.pbr("cotton_jersey",.28,Color("b5a182"),{"normal":.83})
var sprig := Mats.solid(Color("3e502d"),.49,0.,{"double":true})
var bronze := Mats.solid(Color("886548"),.35,.64)
var prints := {}


func build(root: Node3D) -> void:
	var leather := "res://assets/models/Ottoman_01/textures/Ottoman_01_"
	hide.albedo_color = Color("453330")
	hide.normal_enabled = true
	hide.normal_texture = Mats.tex(leather+"nor_gl_1k.jpg")
	hide.normal_scale = .59
	hide.roughness_texture = Mats.tex(leather+"arm_1k.jpg")
	hide.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	hide.roughness = 1.10
	hide.clearcoat_enabled = true
	hide.clearcoat = .03
	hide.clearcoat_roughness = .34
	hide.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_table()
	for row: float in [-1.,1.]:
		for i in 3:
			var j := i + (3 if row > 0. else 0)
			var yaw := (PI if row < 0. else 0.) + float([.04,-.02,-.045,-.073,.018,.061][j])
			var dist := float([.556,.524,.54,.531,.518,.596][j])
			# The front corners of the rotated seats must pass inside both table legs.
			b.xf = Transform3D(Basis(UP,yaw),TABLE+Vector3((i-1)*.572,0,row*dist))
			_chair()
	_sideboard()
	b.commit(root,"FormalDining",true)
	_chandelier(root)


# A ring with variable diameter connects each pair of sections.
func _turn(m: Material, p: Vector3, profile: Array, n := 20) -> void:
	for i in range(1,profile.size()):
		var a: Vector2 = profile[i-1]
		var d: Vector2 = profile[i]
		b.cylinder(m,p+UP*a.x,a.y,d.x-a.x,n,Basis.IDENTITY,Color.WHITE,false,true,d.y)


func _wire(m: Material, p: Vector3, q: Vector3, r: float, segments := 7) -> void:
	var v := q-p
	var axis := v.normalized()
	var side := axis.cross(Z if absf(axis.z)<.95 else X).normalized()
	b.cylinder(m,p,r,v.length(),segments,Basis(side,axis,side.cross(axis)),Color.WHITE,false)


func _table() -> void:
	b.xf = Transform3D(Basis.IDENTITY,TABLE)
	b.collide = true
	b.bbox(walnut,UP*(H-.023),Vector3(1.86,.046,.89),Basis.IDENTITY,Color.WHITE,.008)
	for s: float in [-1.,1.]:
		b.box(trim,Vector3(s*.866,.668,0),Vector3(.032,.097,.76))
		b.box(trim,Vector3(0,.668,s*.378),Vector3(1.73,.097,.028))
		for t: float in [-1.,1.]:
			var p := Vector3(s*.864,.359,t*.376)
			b.bbox(walnut,p,Vector3(.073,.712,.073),Basis.IDENTITY,Color.WHITE,.005)
			b.collide = false
			b.bbox(trim,p+UP*.252,Vector3(.078,.015,.078),Basis.IDENTITY,Color.WHITE,.003)
			b.box(brass,p-UP*.357,Vector3(.074,.004,.074))
			b.collide = true
	b.collide = false
	b.bbox(trim,UP*(H-.038),Vector3(1.863,.013,.893),Basis.IDENTITY,Color.WHITE,.004)
	# A thin folded cloth inset from the moulded edge. Alternate the height
	# across the weave and use the same edge samples for both rows of trim.
	var xs := [-.895,-.888,-.885,-.877,-.875,-.846,-.69,-.45,-.22,.0,.22,.45,.69,.846,.875,.877,.885,.888,.895]
	var zs := [-.409,-.399,-.396,-.39,-.388,-.33,-.22,-.1,0.,.1,.22,.33,.388,.39,.396,.399,.409]
	for i in xs.size()-1:
		for j in zs.size()-1:
			var m := hem if i in [1,3,14,16] or j in [1,3,12,14] else linen
			b.quad(m,_napkin(xs[i],zs[j]),_napkin(xs[i+1],zs[j]),_napkin(xs[i+1],zs[j+1]),_napkin(xs[i],zs[j+1]),UP)
	var base := H+.005
	b.xf = Transform3D(Basis(UP,.091),TABLE+Vector3(-.58,base,.022))
	b.bbox(iron,UP*.009,Vector3(.441,.018,.248),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(walnut,UP*.018,Vector3(.435,.009,.24),Basis.IDENTITY,Color.WHITE,.003)
	b.bbox(ivory,Vector3(-.084,.074,.003),Vector3(.20,.106,.112),Basis.IDENTITY,Color.WHITE,.012)
	b.bbox(brass,Vector3(-.084,.036,.003),Vector3(.201,.004,.113))
	b.bbox(iron,Vector3(-.084,.127,.003),Vector3(.14,.002,.025))
	var tissue := Mats.solid(Color("eeeae4"),.95,0.,{"double":true})
	for k in 12:
		b.quad(tissue,_fold(k,0),_fold(k+1,0),_fold(k+1,1),_fold(k,1),Z)
	for i in 2:
		var p := Vector3(.079+.059*i,.023,-.047+.099*i)
		b.cylinder(ivory,p,.046,.006,24)
		_turn(ivory,p,[Vector2(.006,.019),Vector2(.009,.022),Vector2(.022,.027),Vector2(.049,.031),Vector2(.051,.028)])
		b.cylinder(iron,p+UP*.048,.028,.001,24)
		b.cylinder(brass,p+UP*.045,.031,.001,24)


func _napkin(x: float,z: float) -> Vector3:
	return Vector3(x,H+.003+.0012*cos(34.*x-10.*z)+.0007*sin(69.*z+4.*x),z)


func _fold(k: int, height: float) -> Vector3:
	return Vector3(-.134+k*.008+height*.017*sin(.42*k),.128+height*(.065+.012*sin(k*.64)),
		.004+sin(k*1.55)*(.009+.007*height)+.012*height)


# The reference shows a bowed crest, flared shoulders and a rectangular
# perimeter welt on the outside back, visible from the foyer.
func _back(u: float,v: float, side: float) -> Vector3:
	var flare := .196+.024*v+.033*pow(v,5.)
	var groove := .0035*exp(-pow((absf(u)-.80)*51.,2.))+.003*exp(-pow((v-.845)*63.,2.))
	var loft := .022+.012*(1.-u*u)*sin(PI*v)-groove
	return Vector3(u*flare,.394+.607*v+.021*u*u*v,.193+.082*v*v-.044*u*u+side*loft)


func _back_normal(u: float,v: float, side: float) -> Vector3:
	var across := _back(u+.012,v,side)-_back(u-.012,v,side)
	var rise := _back(u,v+.009,side)-_back(u,v-.009,side)
	return across.cross(rise).normalized()*side


func _chair() -> void:
	b.collide = true
	b.bbox(walnut,UP*.385,Vector3(.435,.052,.409),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(hide,Vector3(0,.439,-.014),Vector3(.448,.077,.449),Basis.IDENTITY,Color.WHITE,.032)
	b.collide = false
	b.bbox(piping,Vector3(0,.439,-.014),Vector3(.449,.004,.450))
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var foot := Vector3(.194*s,.007,.207*t)
			var knee := Vector3(.181*s,.395,.181*t)
			b.bevel = .003
			b.beam(walnut,foot,knee,.039,.042)
			b.bevel = 0.
			b.cylinder(iron,foot-UP*.007,.019,.01,10)
	# Rear collision is intentionally simple. The leather itself curves
	# across the shoulders, away from the occupant at the top.
	b.collide = true
	b.box(iron,Vector3(0,.698,.216),Vector3(.274,.570,.007),Basis(X,.132))
	b.collide = false
	var us := [-1.,-.966,-.87,-.833,-.80,-.77,-.65,-.45,-.22,0.,.22,.45,.65,.77,.80,.833,.87,.966,1.]
	var vs := [0.,.08,.19,.33,.48,.64,.76,.817,.845,.871,.94,.988,1.]
	for side: float in [-1.,1.]:
		for i in us.size()-1:
			var a: float = us[i]
			var d: float = us[i+1]
			for j in vs.size()-1:
				var c: float = vs[j]
				var e: float = vs[j+1]
				var uv := PackedVector2Array([Vector2(a,c),Vector2(d,c),Vector2(d,e),Vector2(a,e)])
				for n in 4: uv[n]=Vector2(.573,.469)+uv[n]*Vector2(.12,.26)
				b.quad(hide,_back(a,c,side),_back(d,c,side),_back(d,e,side),_back(a,e,side),Z*side,Color.WHITE,uv,
					PackedVector2Array(),[_back_normal(a,c,side),_back_normal(d,c,side),_back_normal(d,e,side),_back_normal(a,e,side)])
			var v := .5+.5*side
			b.quad(hide,_back(a,v,-1.),_back(d,v,-1.),_back(d,v,1.),_back(a,v,1.),UP*side)
			_wire(piping,_back(a,v,1.),_back(d,v,1.),.0028)
		for j in vs.size()-1:
			var c: float = vs[j]
			var e: float = vs[j+1]
			b.quad(hide,_back(side,c,-1.),_back(side,c,1.),_back(side,e,1.),_back(side,e,-1.),X*side)
			_wire(piping,_back(side,c,1.),_back(side,e,1.),.0026)


func _sideboard() -> void:
	b.xf = Transform3D(Basis.IDENTITY,BUFFET)
	b.collide = true
	b.bbox(walnut,UP*.461,Vector3(1.866,.772,.281),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(walnut,UP*(CAP-.019),Vector3(1.917,.038,.332),Basis.IDENTITY,Color.WHITE,.006)
	b.collide = false
	b.bbox(trim,UP*.852,Vector3(1.888,.019,.313),Basis.IDENTITY,Color.WHITE,.004)
	b.box(trim,UP*.039,Vector3(1.812,.079,.248))
	for i in 4:
		var x := (i-1.5)*.457
		b.bbox(trim,Vector3(x,.733,.151),Vector3(.447,.178,.023),Basis.IDENTITY,Color.WHITE,.004)
		b.bbox(walnut,Vector3(x,.358,.151),Vector3(.447,.551,.023),Basis.IDENTITY,Color.WHITE,.004)
		b.bbox(trim,Vector3(x,.358,.164),Vector3(.366,.458,.011),Basis.IDENTITY,Color.WHITE,.005)
		b.bbox(walnut,Vector3(x,.358,.17),Vector3(.351,.439,.006))
		for y: float in [.541,.733]:
			var p := Vector3(x,y,.162)
			if y<.6: p.x += .187 if i%2==0 else -.187
			b.cylinder(brass,p,.009,.025,14,Basis(X,PI*.5))
			b.cylinder(brass,p+Z*.022,.016,.011,16,Basis(X,PI*.5))
	# The original pictures cannot be identified. Substitute existing Met
	# reproductions, including the small prints in the different frames.
	_frame(Vector3(5.26,2.16,8.023),Vector2(.71,.572),11227,0.,true)
	for spec in [[-.831,.19,.155,.204,11306,.19],[-.584,.26,.207,.136,11311,.09],
			[-.347,.207,.152,.153,11322,-.12],[.148,.194,.151,.178,441104,.037],
			[.367,.23,.199,.147,435883,-.18]]:
		var p := BUFFET+Vector3(spec[0],CAP,spec[1]-.145)
		_frame(p,Vector2(spec[2],spec[3]),spec[4],spec[5],false)
	b.xf = Transform3D(Basis.IDENTITY,BUFFET+UP*CAP)
	_vase(Vector3(-.589,0,-.047))
	# Small mantel clock with moulded case, an ivory dial and twelve indices.
	var clock := Vector3(-.078,0,-.024)
	b.bbox(trim,clock+UP*.017,Vector3(.224,.034,.103),Basis.IDENTITY,Color.WHITE,.006)
	b.bbox(walnut,clock+UP*.071,Vector3(.165,.117,.084),Basis.IDENTITY,Color.WHITE,.014)
	var pivot := clock+UP*.127
	var face := Basis(X,PI*.5)
	b.cylinder(walnut,pivot-Z*.042,.084,.084,32,face)
	b.cylinder(brass,pivot+Z*.042,.073,.009,32,face)
	b.cylinder(ivory,pivot+Z*.051,.064,.002,32,face)
	for i in 12:
		var tick := Basis(Z,i*PI/6.)
		b.box(iron,pivot+tick*UP*.054+Z*.054,Vector3(.002,.009,.002),tick)
	b.beam(iron,pivot+Z*.056,pivot+Vector3(.044,.005,.056),.002,.003)
	b.beam(iron,pivot+Z*.058,pivot+Vector3(-.027,.014,.058),.003,.004)
	# Stepped bronze ornament and two mismatched porcelain bottles.
	_turn(bronze,Vector3(.695,0,-.023),[Vector2(0,.096),Vector2(.024,.096),Vector2(.031,.079),
		Vector2(.068,.052),Vector2(.078,.065),Vector2(.11,.081),Vector2(.157,.061),Vector2(.208,.025),
		Vector2(.23,.038),Vector2(.253,.018),Vector2(.28,.001)])
	for i in 2:
		var p := Vector3(.506+.06*i,0,.049-.084*i)
		_turn(ivory,p,[Vector2(0,.029),Vector2(.021,.034),Vector2(.07+i*.036,.034),
			Vector2(.096+i*.036,.013),Vector2(.119+i*.036,.016)])
		b.cylinder(brass,p+UP*(.117+i*.036),.016,.007,16)


func _frame(p: Vector3, size: Vector2, id: int, yaw: float, mounted: bool) -> void:
	var axis := Basis(UP,yaw)*Basis(X,0. if mounted else -.144)
	var w := .025 if mounted else .009
	var d := .023 if mounted else .009
	# Set the lower rear edge and the folded support on the same plane.
	var lift := axis.y.y*size.y*.5+axis.z.y*d
	if not mounted: p.y += lift
	b.xf = Transform3D(axis,p)
	b.bbox(trim,Vector3.ZERO,Vector3(size.x,size.y,d*2.),Basis.IDENTITY,Color.WHITE,.0035)
	b.box(ivory,Vector3(0,0,d),Vector3(size.x-2.*w,size.y-2.*w,.002))
	for s: float in [-1.,1.]:
		b.box(brass,Vector3((size.x*.5-w)*s,0,d+.001),Vector3(.002,size.y-2.*w,.002))
		b.box(brass,Vector3(0,(size.y*.5-w)*s,d+.001),Vector3(size.x-2.*w,.002,.002))
	if not mounted:
		var foot_y := (.001+.063*axis.z.y-lift)/axis.y.y
		b.beam(trim,Vector3(0,.022,-d),Vector3(0,foot_y,-.063),.026,.005)
	if not prints.has(id):
		var ink := StandardMaterial3D.new()
		ink.albedo_texture = Mats.tex("res://assets/salon/textures/art-%s.jpg" % id)
		ink.roughness = .55
		ink.clearcoat_enabled = true
		ink.clearcoat = .028
		ink.clearcoat_roughness = .47
		prints[id] = ink
	var x := size.x*.5-w*2.
	var y := size.y*.5-w*2.
	var z := d+.0016
	b.quad(prints[id],Vector3(-x,y,z),Vector3(x,y,z),Vector3(x,-y,z),Vector3(-x,-y,z),
		Z,Color.WHITE,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))


func _vase(p: Vector3) -> void:
	_turn(ivory,p,[Vector2(0,.042),Vector2(.015,.043),Vector2(.076,.064),Vector2(.115,.062),
		Vector2(.169,.037),Vector2(.21,.027),Vector2(.239,.031)])
	b.cylinder(brass,p+UP*.234,.032,.005,22,Basis.IDENTITY,Color.WHITE,false)
	var petal := Mats.solid(Color("fff4d9"),.61,0.,{"double":true})
	for i in 4:
		var stem := p+UP*.19
		var dir := Vector3(-.121+i*.083,.28+.135*sin(i+.45),.021+.041*cos(i*3.))
		var knee := stem+Vector3(dir.x*.29,dir.y*.60,dir.z*.45)
		var tip := stem+dir
		_wire(sprig,stem,knee,.0037)
		_wire(sprig,knee,tip,.003)
		for j in 3:
			var branch := Basis(UP,i*3.2+j*2.2)
			var a := knee.lerp(tip,j*.204)
			var mid := a+branch*Vector3(.038,.03,.0)
			b.quad(sprig,a,mid+Z*.013,mid+UP*.051+branch*X*.047,mid-Z*.013,Z)
		var axis := Basis(Z,-dir.x*3.4)
		for j in 5:
			var rot := axis*Basis(UP,j*TAU/5.)
			var end := tip+rot*Vector3(.044,.067,0)
			var left := tip+rot*Vector3(.012,.054,-.02)
			var right := tip+rot*Vector3(.012,.054,.02)
			b.quad(petal,tip,left,end,right,rot*X)
		_wire(brass,tip,tip+axis*UP*.058,.004)


func _chandelier(root: Node3D) -> void:
	var hub := Vector3(TABLE.x,2.235,TABLE.z)
	b.xf = Transform3D(Basis.IDENTITY,hub)
	b.collide = false
	_turn(bronze,Vector3.ZERO,[Vector2(-.057,.003),Vector2(-.034,.024),Vector2(-.03,.039),
		Vector2(-.022,.046),Vector2(.004,.055),Vector2(.028,.036),Vector2(.053,.014),
		Vector2(.147,.009),Vector2(.192,.031),Vector2(.204,.017),Vector2(.233,.019),Vector2(.241,.008)])
	b.cylinder(brass,UP*.239,.0054,.481,12)
	b.cylinder(brass,UP*.202,.042,.008,22)
	_turn(bronze,Vector3.ZERO,[Vector2(.688,.011),Vector2(.698,.024),Vector2(.72,.032),
		Vector2(.747,.068),Vector2(.752,.073),Vector2(.765,.073)],28)
	var milk := Mats.solid(Color("eadfc7"),.28,.07,{"emit":Color("ffddb3"),"energy":1.13,"double":true})
	var lamp := Mats.solid(Color("fff2d8"),.21,.0,{"emit":Color("ffe6c7"),"energy":3.3})
	var rim := Mats.glass(Color(.95,.86,.72,.69),.15)
	for i in 6:
		var radial := Basis(UP,TAU*i/6.+.146)*X
		# A sweeping cast arm and the curved brace above it.
		var cup := radial*.251+UP*.076
		for k in 11:
			var u := k/11.
			var v := (k+1.)/11.
			var s0 := (radial*.038).bezier_interpolate(radial*.176-UP*.02,radial*.265-UP*.03,cup,u)
			var s1 := (radial*.038).bezier_interpolate(radial*.176-UP*.02,radial*.265-UP*.03,cup,v)
			_wire(bronze,s0,s1,.0082,9)
			var a := (UP*.187).bezier_interpolate(radial*.12+UP*.232,radial*.063-UP*.045,radial*.196,u)
			var d := (UP*.187).bezier_interpolate(radial*.12+UP*.232,radial*.063-UP*.045,radial*.196,v)
			_wire(brass,a,d,.0036)
		_turn(bronze,cup,[Vector2(-.021,.009),Vector2(-.018,.021),Vector2(0,.021),Vector2(.014,.034)])
		_turn(milk,cup,[Vector2(.011,.027),Vector2(.023,.043),Vector2(.049,.053),Vector2(.09,.062),
			Vector2(.104,.07),Vector2(.111,.076)],24)
		b.cylinder(rim,cup+UP*.109,.077,.006,24,Basis.IDENTITY,Color.WHITE,false)
		b.cylinder(lamp,cup+UP*.015,.029,.074,14)
	# One soft source for the group. The shades do not self-shadow.
	b.commit(root,"DiningPendant",false)
	var glow := OmniLight3D.new()
	glow.name = "DiningPendantLight"
	glow.position = hub+UP*.107
	glow.light_color = Color("ffe0be")
	glow.light_energy = .98
	glow.light_specular = .14
	glow.light_volumetric_fog_energy = .08
	glow.omni_range = 4.75
	glow.omni_attenuation = 1.26
	glow.light_size = .226
	glow.shadow_enabled = true
	glow.shadow_bias = .04
	glow.shadow_normal_bias = .53
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 9.
	glow.distance_fade_shadow = 9.
	glow.distance_fade_length = 3.6
	root.add_child(glow)
