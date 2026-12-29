extends RefCounted
## The monochrome hall photograph fixes the silhouettes, the short gap
## between the cases and the run of the keys. Finishes, individual pieces
## of china and prize designs are interpretations, not identified brands.
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const SIDES := [-1., 1.]
const FLOOR := .50
const WALL := 6.764
var b := MeshBuilder.new()
var lacquer := Mats.solid(Color("18171a"),.217,.03,{"clearcoat":.42,"clearcoat_rough":.13})
var ebony := Mats.solid(Color("121115"),.37)
var ivory := Mats.solid(Color("f2ecdb"),.32,0.,{"clearcoat":.18,"vcol":true})
var gilt := Mats.solid(Color("e2b66c"),.26,.79)
var nickel := Mats.solid(Color("cdc9bc"),.24,.82)
var enamel := Mats.solid(Color("e8e3d5"),.36,0.,{"clearcoat":.18})
var linen := Mats.solid(Color("bcb6a9"),.57)
var china := Mats.solid(Color("e5e6df"),.2,0.,{"clearcoat":.36})
var cobalt := Mats.solid(Color("243d65"),.24,0.,{"clearcoat":.27})
var claret := Mats.solid(Color("5c2024"),.31,.26,{"clearcoat":.33})
var pane := Mats.glass(Color(.69,.78,.76,.094),.224)


func build(root: Node3D) -> void:
	# Each piece has its own static body. In local space +Z points into
	# the room and +X runs along the wall, from bass to treble.
	pane.metallic_specular=.047
	var yaw := Basis(UP,-PI*.5)
	b.xf = Transform3D(yaw,Vector3(WALL,FLOOR,12.064))
	_piano()
	b.commit(root,"UprightPiano",true)
	b.xf = Transform3D(yaw*Basis(UP,-.042),Vector3(5.701,FLOOR,12.021))
	_bench()
	b.commit(root,"PianoBench",true)
	b.xf = Transform3D(yaw,Vector3(WALL,FLOOR,10.53))
	_cabinet()
	b.commit(root,"ChinaCabinet",true)


func _round(m: Material, at: Vector3, size: Vector3, radius := .003, basis := Basis.IDENTITY) -> void:
	b.bbox(m,at,size,basis,Color.WHITE,radius)


func _rod(m: Material, a: Vector3, end: Vector3, r: float, count := 12) -> void:
	var axis := end-a
	b.cylinder(m,a,r,axis.length(),count,Basis(Quaternion(UP,axis.normalized())))


func _piano() -> void:
	var stained := Mats.pbr("romantic_veneer",1.32,Color("403439"),{"normal":.11,"rough":.54})
	stained.clearcoat_enabled = true
	stained.clearcoat = .31
	stained.clearcoat_roughness = .17
	# Key bed, soundbox and outer legs. Keep the pedal recess open.
	b.collide = true
	b.box(stained,Vector3(0,.634,.151),Vector3(1.433,1.138,.302))
	_round(lacquer,Vector3(0,.675,.462),Vector3(1.468,.074,.326),.006)
	b.collide = false
	_round(lacquer,Vector3(0,.104,.313),Vector3(1.437,.113,.064),.008)
	_round(lacquer,Vector3(0,.398,.308),Vector3(1.399,.467,.024),.004)
	_round(lacquer,Vector3(0,1.044,.313),Vector3(1.413,.305,.024))
	_round(lacquer,Vector3(0,1.218,.178),Vector3(1.50,.030,.36),.005)
	_round(ebony,Vector3(0,1.199,.177),Vector3(1.477,.009,.339))
	_round(lacquer,Vector3(0,1.18,.332),Vector3(1.441,.025,.021),.005)
	_round(gilt,Vector3(0,1.168,.333),Vector3(1.405,.002,.004),.0005)
	for s: float in SIDES:
		var x := .706*s
		_cheek(x,s)
		_round(lacquer,Vector3(.723*s,.632,.169),Vector3(.036,1.15,.334),.005)
		b.collide = true
		_round(lacquer,Vector3(x,.37,.556),Vector3(.056,.54,.069),.005)
		b.collide = false
		_round(lacquer,Vector3(x,.093,.323),Vector3(.081,.089,.601),.011)
		_round(lacquer,Vector3(x,.599,.546),Vector3(.077,.084,.104),.007)
		_round(lacquer,Vector3(x,.153,.554),Vector3(.068,.04,.087),.004)
		_round(lacquer,Vector3(x,.743,.485),Vector3(.073,.083,.292),.011)
		_round(lacquer,Vector3(s*.652,.739,.514),Vector3(.038,.077,.209),.004)
		for dz: float in [.076,.56]:
			# Castors, sockets and exposed axle ends.
			var foot := Vector3(x,.021,dz)
			_rod(gilt,foot-.021*X,foot+.021*X,.021,20)
			_rod(ebony,foot-.022*X,foot+.022*X,.008)
			b.cylinder(gilt,foot,.016,.029,12)
			b.cylinder(gilt,foot+.021*UP,.025,.008,20)
		for i in 3:
			var rib := Vector3(x+s*(i-1)*.011,.366,.591)
			_round(stained,rib,Vector3(.005,.376,.003),.001)
	# Long hinge, open fallboard and folding music rack with a brass stop.
	_round(lacquer,Vector3(0,.826,.362),Vector3(1.402,.167,.064),.012,Basis(X,-.23))
	_rod(gilt,Vector3(-.69,.909,.349),Vector3(.69,.909,.349),.004)
	_round(lacquer,Vector3(0,1.036,.36),Vector3(.891,.224,.019),.007,Basis(X,-.154))
	_round(lacquer,Vector3(0,.922,.40),Vector3(.935,.017,.108),.005,Basis(X,.09))
	_round(lacquer,Vector3(0,.935,.449),Vector3(.923,.018,.012))
	for s: float in SIDES:
		_round(gilt,Vector3(s*.336,.932,.388),Vector3(.055,.004,.028),.001)
		_rod(gilt,Vector3(s*.423,.938,.376),Vector3(s*.423,1.078,.322),.007)
	# Unbranded inlaid medallion on the fallboard.
	_rod(gilt,Vector3(0,.838,.383),Vector3(0,.838,.397),.011,24)
	for s: float in SIDES:
		_round(gilt,Vector3(s*.044,.838,.393),Vector3(.052,.0018,.002),.0006)
	_keys()
	for i in 3:
		var pos := Vector3(.068*(i-1),.079,.348)
		_round(ebony,pos,Vector3(.046,.047,.012),.004)
		_round(gilt,pos+Vector3(0,-.003,.068),Vector3(.021,.016,.15),.005,Basis(X,.06))
		_round(gilt,pos+Vector3(0,-.009,.147),Vector3(.039,.018,.068),.008,Basis(X,.048))


func _cheek(x: float, side: float) -> void:
	# The rolled shoulder of the cheek descends from the closed upper
	# panel to the key slip. Cut the profile in the local YZ plane.
	var section := [
		Vector3(x,.757,.311), Vector3(x,.949,.311), Vector3(x,.92,.334),
		Vector3(x,.85,.362), Vector3(x,.813,.39), Vector3(x,.796,.431),
		Vector3(x,.787,.469), Vector3(x,.784,.54)]
	var shift := X*.035
	for i in range(1,section.size()-1):
		var a: Vector3 = section[0]
		var c: Vector3 = section[i]
		var d: Vector3 = section[i+1]
		b.tri(lacquer,a-shift,c-shift,d-shift,-X)
		b.tri(lacquer,a+shift,c+shift,d+shift,X)
		b.quad(lacquer,c-shift,c+shift,d+shift,d-shift,UP+Z)
	_rod(gilt,Vector3(x-side*.04,.79,.39),Vector3(x+side*.036,.79,.39),.009,16)
	_rod(ebony,Vector3(x+side*.034,.79,.39),Vector3(x+side*.037,.79,.39),.003)


func _keys() -> void:
	# A0 through C8. The five accidentals in each full octave sit slightly
	# off the key joints to leave nearly equal gaps for the white tails.
	const PITCH := .0236
	const ACCIDENTALS := {0: .0018, 2: -.0024, 3: .0024, 5: -.0028, 6: 0.}
	var felt := Mats.solid(Color("972525"),.97)
	_round(ebony,Vector3(0,.717,.513),Vector3(1.266,.014,.201))
	_round(felt,Vector3(0,.749,.424),Vector3(1.246,.013,.013))
	for i in 52:
		var x := (float(i)-25.5)*PITCH
		var wear := .009*(1.+sin(12.719*i))
		var tint := Color(1.,1.-wear*.6,1.-wear)
		b.bbox(ivory,Vector3(x,.737,.521),Vector3(.02268,.027,.182),Basis.IDENTITY,tint,.0011)
		b.bbox(ivory,Vector3(x,.748,.614),Vector3(.0228,.005,.006),Basis.IDENTITY,tint,.0008)
		if i < 51 and ACCIDENTALS.has(i%7):
			var dx := float(ACCIDENTALS[i%7])
			_round(ebony,Vector3(x+PITCH*.5+dx,.7561,.479),Vector3(.012,.012,.095),.0014)


func _bench() -> void:
	var skin := StandardMaterial3D.new()
	const LEATHER := "res://assets/models/Ottoman_01/textures/Ottoman_01_"
	skin.albedo_color = Color("252127")
	skin.normal_enabled = true
	skin.normal_texture = Mats.tex(LEATHER+"nor_gl_1k.jpg")
	skin.normal_scale = .54
	skin.roughness_texture = Mats.tex(LEATHER+"arm_1k.jpg")
	skin.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	skin.roughness = .94
	skin.uv1_scale = Vector3.ONE*1.32
	for s: float in SIDES:
		for t: float in SIDES:
			var foot := Vector3(.394*s,0,.129*t)
			b.cylinder(ebony,foot,.015,.005)
			_round(lacquer,foot+UP*.208,Vector3(.038,.407,.039),.003)
			_round(lacquer,foot+UP*.357,Vector3(.044,.037,.045))
		_round(gilt,Vector3(s*.253,.403,-.163),Vector3(.049,.022,.01),.001)
	b.collide = true
	_round(lacquer,Vector3(0,.391,0),Vector3(.858,.068,.323),.005)
	_round(skin,Vector3(0,.457,0),Vector3(.885,.069,.342),.015)
	b.collide = false
	_round(ebony,Vector3(0,.437,0),Vector3(.888,.004,.344),.0015)


func _cabinet() -> void:
	# Recessed toe kick, base cupboards and a central drawer stack.
	b.collide = true
	b.box(linen,Vector3(0,.344,.19),Vector3(1.354,.616,.368))
	b.box(enamel,Vector3(0,1.326,.016),Vector3(1.357,1.347,.023))
	b.collide = false
	_round(linen,Vector3(0,.02,.182),Vector3(1.298,.04,.332))
	_round(enamel,Vector3(0,.066,.201),Vector3(1.382,.048,.396),.006)
	_round(enamel,Vector3(0,.672,.212),Vector3(1.39,.036,.416),.007)
	_round(linen,Vector3(0,.652,.212),Vector3(1.36,.006,.392),.001)
	for s: float in SIDES:
		_round(enamel,Vector3(s*.456,.369,.385),Vector3(.446,.552,.023))
		_round(enamel,Vector3(s*.456,.369,.398),Vector3(.377,.478,.008))
		_pull(Vector3(s*.275,.507,.401),true)
	for i in 3:
		var p := Vector3(0,.185+i*.184,.385)
		_round(enamel,p,Vector3(.455,.18,.024),.004)
		_round(enamel,p+Z*.014,Vector3(.393,.126,.008))
		_pull(p+.018*Z,false)
	# Curved corners on the china hutch's shallow cornice. Form the ends
	# as a continuous quarter round rather than a stepped stack of boards.
	_round(enamel,Vector3(0,1.983,.211),Vector3(1.24,.134,.405),.006)
	for s: float in SIDES:
		b.collide = true
		_round(enamel,Vector3(.673*s,1.335,.205),Vector3(.038,1.29,.395),.006)
		b.collide = false
		var pivot := Vector3(.617*s,1.974,.009)
		var n := X*s
		var old := pivot+n*.076
		var depth := Z*.405
		for i in range(1,13):
			var a := PI*.5*i/12.
			var nn := Vector3(cos(a)*s,sin(a),0)
			var pt := pivot+.076*nn
			b.quad(enamel,old,pt,pt+depth,old+depth,n+nn,Color.WHITE,
				PackedVector2Array(),PackedVector2Array(),[n,nn,nn,n])
			n = nn
			b.tri(enamel,pivot+depth,pt+depth,old+depth,Z)
			b.tri(enamel,pivot,pt,old,-Z)
			old = pt
		_round(enamel,Vector3(s*.652,1.946,.211),Vector3(.081,.063,.405),.003)
	_round(linen,Vector3(0,1.938,.416),Vector3(1.352,.006,.004),.001)
	_round(enamel,Vector3(0,1.923,.415),Vector3(1.371,.017,.008))
	var edge := Mats.solid(Color("9eafaa"),.18,.18)
	for y: float in [1.0,1.315,1.627]:
		# A single two-sided glass surface avoids doubled reflections.
		b.quad(pane,Vector3(-.658,y,.029),Vector3(.658,y,.029),
			Vector3(.658,y,.355),Vector3(-.658,y,.355),UP)
		_round(edge,Vector3(0,y-.003,.355),Vector3(1.316,.006,.006),.001)
		for s: float in SIDES:
			# Seat the glass on its pins, including at the back of the case.
			_round(edge,Vector3(.643*s,y-.003,.192),Vector3(.026,.006,.326),.001)
			for z: float in [.067,.323]:
				var p := Vector3(.655*s,y-.01,z)
				_rod(nickel,p,p-X*s*.024,.004)
	_shelves()
	# Narrow white stiles separate three glazed fronts. Only the solid
	# case and the face of the doors need to block the player's path.
	for i in 3:
		var x := (i-1)*.438
		for s: float in SIDES:
			_round(enamel,Vector3(x+s*.204,1.302,.389),Vector3(.026,1.222,.027))
			_round(enamel,Vector3(x,1.302+s*.596,.389),Vector3(.384,.031,.027))
			_round(linen,Vector3(x+s*.191,1.302,.391),Vector3(.006,1.169,.011),.001)
		b.collide = true
		b.quad(pane,Vector3(x-.219,.69,.388),Vector3(x+.219,.69,.388),
			Vector3(x+.219,1.916,.388),Vector3(x-.219,1.916,.388),Z)
		b.collide = false
		var hand := Vector3(x+(.204 if i==1 else -.204),.927,.402)
		_rod(nickel,hand,hand+.018*Z,.006)
		_rod(gilt,hand+Z*.015,hand+Z*.022,.012)
	# Cluster of three matching awards on the near end, two framed medals
	# and a shorter cup towards the dining area.
	for i in 3:
		_award(Vector3(.254+.145*i,2.05,.208+.025*cos(i*2.)),.337 if i==1 else .304,claret)
	for i in 2:
		var p := Vector3(-.248+i*.192,2.05,.16)
		var tilt := Basis(X,-.13)
		_round(lacquer,p+.014*UP,Vector3(.159,.028,.095))
		_round(_stained_frame(),p+UP*.101,Vector3(.139,.18,.022),.004,tilt)
		var center := p+UP*.101+tilt.y*.009
		_rod(gilt,center,center+tilt.z*.013,.051,32)
		_rod(claret,center+tilt.z*.013,center+tilt.z*.015,.047,32)
		_rod(gilt,center+tilt.z*.015,center+tilt.z*.019,.031,24)
	_award(Vector3(-.481,2.05,.198),.246,cobalt)


func _stained_frame() -> Material:
	return Mats.pbr("romantic_veneer",.53,Color("995d45"),{"normal":.31,"rough":.58})


func _pull(at: Vector3, vertical: bool) -> void:
	var axis := UP if vertical else X
	for s: float in SIDES:
		var p := at+axis*s*.061
		_rod(nickel,p,p+.018*Z,.005)
		_rod(gilt,p,p+.003*Z,.009)
	_rod(nickel,at+.018*Z-.067*axis,at+.018*Z+.067*axis,.006)


func _shelves() -> void:
	# The lowest shelf is mostly stacked tea bowls; display plates lean
	# against the back on the shelf above. Give each piece a foot ring.
	for i in 5:
		var p := Vector3((i-2)*.248,.69,.171+.024*sin(i*2.))
		var radius := .094 if i%2==1 else .081
		for j in range(3+i%3):
			_bowl(p+UP*(radius*.18*j),radius)
	for i in 3:
		var p := Vector3((i-1)*.439,1.,.145)
		_plate(p)
		for s: float in SIDES:
			_teacup(p+Vector3(.086*s,0,.12),s)
	_vase(Vector3(-.495,1.315,.182),.258,cobalt)
	_vase(Vector3(.502,1.315,.203),.234,claret)
	for i in 3:
		_award(Vector3(.19*(i-1),1.315,.187+.05*cos(i*3.)),.22 if i==1 else .193,cobalt)
	for s: float in SIDES:
		_award(Vector3(s*.467,1.627,.18),.253,claret)
		_award(Vector3(s*.288,1.627,.245),.186,cobalt)
	_vase(Vector3(0,1.627,.18),.26,china)


# Radius and height in profile coordinates. The path can double back over
# the lip for the inside surface of a hollow vessel.
func _turn(mat: Material, origin: Vector3, scale: float, rings: Array, count := 20) -> void:
	for j in rings.size()-1:
		var r0 := float(rings[j][0])*scale
		var r1 := float(rings[j+1][0])*scale
		var h0 := float(rings[j][1])*scale
		var h1 := float(rings[j+1][1])*scale
		var point := origin+UP*h0
		var top := origin+UP*h1
		var slope := UP*(r0-r1)
		var last := X
		for i in range(1,count+1):
			var angle := TAU*i/count
			var next := Vector3(cos(angle),0,sin(angle))
			var n0 := (last*(h1-h0)+slope).normalized()
			var n1 := (next*(h1-h0)+slope).normalized()
			b.quad(mat,point+r0*last,point+r0*next,top+r1*next,top+r1*last,
				n0+n1,Color.WHITE,PackedVector2Array(),PackedVector2Array(),[n0,n1,n1,n0])
			last = next


func _bowl(at: Vector3, radius: float) -> void:
	b.cylinder(china,at,radius*.42,radius*.11,20)
	_turn(china,at,radius,[[.4,.10],[.63,.19],[.82,.36],[.95,.54]])
	_turn(cobalt,at,radius,[[.95,.54],[.98,.59]])
	_turn(china,at,radius,[[.98,.59],[1.,.65],[.966,.65],[.77,.37],[.47,.18],[.008,.18]])


func _plate(at: Vector3) -> void:
	var saved := b.xf
	# The lowest point of the inclined rim rests on the 14 mm stand.
	var tilt := Basis(X,1.289)
	var rim := tilt*Vector3(0,.018,.119)
	b.xf *= Transform3D(tilt,at+UP*(.014-rim.y))
	var base := Vector3.ZERO
	b.cylinder(china,base,.078,.006,32)
	_turn(china,base,1.,[[.078,0],[.119,.018],[.119,.024],[.114,.024]],32)
	_turn(cobalt,base,1.,[[.114,.024],[.107,.023]],32)
	_turn(china,base,1.,[[.107,.023],[.083,.013],[.076,.006]],32)
	_rod(gilt,.006*UP,.007*UP,.037,24)
	_rod(cobalt,.007*UP,.008*UP,.034,24)
	for i in 12:
		var a := TAU*i/12.
		var leaf := Vector3(cos(a),0,sin(a))*.094+.017*UP
		_rod(cobalt,leaf-UP*.002,leaf+UP*.002,.004,8)
	b.xf = saved
	_round(ebony,at+Vector3(0,.007,.046),Vector3(.086,.014,.058))


func _teacup(at: Vector3, s: float) -> void:
	b.cylinder(china,at,.028,.009,16)
	_turn(china,at,1.,[[.027,.008],[.039,.022],[.043,.067],[.04,.067],[.036,.025],[.003,.01]],16)
	_turn(gilt,at,1.,[[.043,.063],[.0436,.067]],16)
	_turn(cobalt,at,1.,[[.041,.038],[.042,.045]],16)
	_handle(at,s,.04,.042,.018,.019,.004,china)


func _vase(at: Vector3, h: float, glaze: Material) -> void:
	b.cylinder(gilt,at,.193*h,.044*h,24)
	_turn(glaze,at,h,[[.19,.04],[.28,.217],[.34,.49],[.336,.607],[.30,.703],[.155,.81],[.133,.926],[.174,.987]],24)
	_turn(gilt,at,h,[[.173,.986],[.175,1.],[.155,1.]],24)
	_turn(glaze,at,h,[[.155,1.],[.118,.927],[.135,.81]],24)
	_turn(gilt,at,h,[[.339,.531],[.34,.553]],24)
	_turn(gilt,at,h,[[.304,.69],[.30,.704]],24)


func _handle(at: Vector3, s: float, x: float, y: float, w: float, h: float, r: float, mat: Material) -> void:
	var last := at+Vector3(s*x,y-h,0)
	for j in range(1,7):
		var a := PI*j/6.
		var pt := at+Vector3((x+sin(a)*w)*s,y-cos(a)*h,0)
		_rod(mat,last,pt,r,7)
		last = pt


func _award(at: Vector3, h: float, stem: Material) -> void:
	var w := h*.354
	_round(lacquer,at+UP*(h*.055),Vector3(w,h*.11,w*.72),.003)
	_round(gilt,at+Vector3(0,h*.055,w*.36),Vector3(w*.69,h*.062,.003),.0006)
	b.cylinder(gilt,at+UP*(h*.11),h*.144,h*.038,16)
	b.cylinder(stem,at+UP*(h*.148),h*.089,h*.397,12,Basis.IDENTITY,Color.WHITE,true,false,.078*h)
	for s: float in SIDES:
		b.cylinder(nickel,at+Vector3(s*.117,.148,0)*h,.014*h,.397*h,8)
		_handle(at,s,.093*h,.861*h,.083*h,.089*h,h*.014,gilt)
	_turn(gilt,at,h,[[.144,.545],[.146,.585],[.088,.585],[.041,.644],[.037,.726],
		[.094,.784],[.127,.91],[.13,.983],[.14,.991],[.14,1.],[.119,1.],[.112,.914],[.08,.803],[.004,.734]],16)
