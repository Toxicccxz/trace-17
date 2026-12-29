extends RefCounted
## Fixed still life. A single batched mesh for the individual jackets and page blocks.
const VASE := preload("res://assets/salon/ceramic_vase_01_2k.gltf")
const CASE := -.25    # middle of the bookcase
const NOTES := preload("res://assets/salon/binder_notebook_2k.gltf")
var covers := {}
var b := MeshBuilder.new()
var rng := RandomNumberGenerator.new()


func build(root: Node3D) -> void:
	b.collide = false
	b.bevel = .00084
	rng.seed = 17107
	_row(-3.032, .892, [2, 8, 49, 69, 13, 75, 41, 23, 79, 7])
	_row(-2.234, .892, [54, 24, 37, 6, 15, 79, 2])
	_stack(Vector3(-2.482, 1.172, 7.326), [7, 15, 23, 2], .09)
	_row(-2.06, 1.172, [49, 69, 37, 24, 8])
	_row(-3.022, 1.461, [13, 15, 23, 54, 7, 37, 79, 41])
	_stack(Vector3(-2.227, 1.461, 7.366), [24, 8, 75], -.11)
	_row(-2.192, 1.776, [8, 75, 54, 2, 23, 15, 41, 13])
	_stack(Vector3(-2.722, 2.164, 7.35), [69, 49, 37, 24, 79], .05)
	# The rows above are written for a case centred on x = -2.42.
	var shelf := Node3D.new()
	shelf.name = "Bookcase"
	shelf.position.x = CASE+2.42
	root.add_child(shelf)
	b.xf = Transform3D.IDENTITY
	b.commit(shelf,"Books")
	b = MeshBuilder.new()
	b.collide = false
	b.bevel = .00084
	_stack(Vector3(.33,1.036,6.42), [73, 74], .72, true)
	# Match the three frame backs in tools/build_interiors.mjs.
	_frame(Vector3(-.56,2.272,3.12),0,Vector2(.544,.75),11306,true)
	_frame(Vector3(.68,1.957,7.8),180,Vector2(.544,.75),441104,true)
	# The arch to the hall occupies z=3.60..7.38. Hang this above the kitchen aisle.
	_frame(Vector3(4.01,2.068,1.479),180,Vector2(.693,.56),435883)
	_frame(Vector3(5.968,2.044,1.479),180,Vector2(.808,.577),11227)
	b.xf = Transform3D.IDENTITY
	b.commit(root, "Reading")
	_display(shelf, VASE, Vector3(-2.782,1.776,7.395), .71, .48)
	var coffee := Transform3D(Basis(Vector3.UP,PI*.5), Vector3(.48,1.036,6.14))
	_display(root, NOTES, coffee * Vector3(-.488,0,.125), 1.08, .34, ["binder_notebook_closed"])


func _display(root: Node3D, scene: PackedScene, at: Vector3, factor: float, yaw: float, keep := []) -> void:
	var item := scene.instantiate() as Node3D
	if not keep.is_empty():
		Props._filter(item, keep)
	var box := Props.aabb_of(item, Transform3D.IDENTITY)
	var pivot := Node3D.new()
	item.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	pivot.add_child(item)
	pivot.position = at
	pivot.rotation.y = yaw
	pivot.scale = Vector3.ONE * factor
	root.add_child(pivot)


func _frame(center: Vector3, yaw: float, size: Vector2, id: int, existing := false) -> void:
	b.xf = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),center)
	var wood := Mats.pbr("wood_table_001",.57,Color(.76,.66,.63),{"rough":.86})
	var trim := Mats.solid(Color("896847"),.4,.38)
	var paper := Mats.solid(Color("d3cbb9"),.89)
	var print_mat := StandardMaterial3D.new()
	print_mat.albedo_texture = Mats.tex("res://assets/salon/textures/art-%s.jpg" % id)
	print_mat.albedo_color = Color(.9,.89,.88)
	print_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	print_mat.clearcoat_enabled = true
	print_mat.clearcoat = .3
	print_mat.clearcoat_roughness = .25
	print_mat.roughness = .61
	var x := size.x*.5
	var y := size.y*.5
	if not existing:
		b.box(wood,Vector3(0,0,.018),Vector3(size.x,size.y,.036))
	b.box(paper,Vector3(0,0,.037),Vector3(size.x-.031,size.y-.031,.004))
	for side in [-1.,1.]:
		b.box(wood,Vector3((x-.011)*side,0,.037),Vector3(.022,size.y,.022))
		b.box(wood,Vector3(0,(y-.011)*side,.037),Vector3(size.x-.044,.022,.022))
		b.box(trim,Vector3((x-.023)*side,0,.041),Vector3(.003,size.y-.042,.004))
		b.box(trim,Vector3(0,(y-.023)*side,.041),Vector3(size.x-.042,.003,.004))
	var aspect := float(print_mat.albedo_texture.get_width()) / print_mat.albedo_texture.get_height()
	x = minf(x-.052,(y-.052)*aspect)
	y = x/aspect
	b.quad(print_mat,Vector3(-x,y,.0395),Vector3(x,y,.0395),Vector3(x,-y,.0395),Vector3(-x,-y,.0395),
		Vector3.BACK,Color.WHITE,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))


func _row(start: float, y: float, ids: Array) -> void:
	var x := start
	for id in ids:
		var t := rng.randf_range(.022,.043)
		var h := rng.randf_range(.183,.238)
		var d := h*rng.randf_range(.59,.77)
		b.xf = Transform3D(Basis(Vector3.UP,rng.randf_range(-.023,.023)),
			Vector3(x+t*.5,y+h*.5,7.245+d*.5+rng.randf_range(-.017,.053)))
		_book(_jacket(id, false),t,h,d)
		x += t+rng.randf_range(.003,.008)


func _stack(at: Vector3, ids: Array, yaw: float, thin := false) -> void:
	for id in ids:
		var t := .006 if thin else rng.randf_range(.023,.046)
		var h := .266 if thin else rng.randf_range(.212,.262)
		var turn := Basis(Vector3.UP,yaw+rng.randf_range(-.16,.16))
		b.xf = Transform3D(turn*Basis(Vector3.BACK,-PI*.5), at+Vector3(0,t*.5,0))
		_book(_jacket(id,thin), t,h,h*.716,thin)
		at.y += t+.0005


func _jacket(id: int, thin: bool) -> Material:
	if not covers.has(id):
		var mat := StandardMaterial3D.new()
		var series := "magazine_01" if thin else "book_hardcover_01"
		mat.albedo_texture = Mats.tex("res://assets/salon/textures/%s_cover%02d_1k.jpg" % [series,id])
		mat.albedo_color = Color(.82,.797,.76)
		mat.roughness = .56
		mat.metallic_specular = .28
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		covers[id] = mat
	return covers[id]


func _book(mat: Material, thickness: float, height: float, width: float, magazine := false) -> void:
	var half := thickness*.5
	var h := height*.5
	var d := width*.5
	var lip := .00048 if magazine else .0021
	b.box(Mats.solid(Color("c7b99d"),.83), Vector3.ZERO, Vector3(thickness-lip*2,height-.004,width-.005))
	for side in [-1.,1.]:
		b.box(Mats.solid(Color("574b40"),.66),Vector3(side*(half-lip*.5),0,0),Vector3(lip,height-.0004,width-.001))
	var left := -half-.00012
	var right := -left
	var cut := .492 if magazine else .447
	_panel(mat,Vector2(right,d),Vector2(right,-d),h,0.,cut)
	_panel(mat,Vector2(right,-d),Vector2(left,-d),h,cut,1.-cut)
	_panel(mat,Vector2(left,-d),Vector2(left,d),h,1.-cut,1.)


func _panel(mat: Material, a: Vector2, z: Vector2, h: float, u0: float, u1: float) -> void:
	var across := z-a
	b.quad(mat, Vector3(a.x,h,a.y),Vector3(z.x,h,z.y),Vector3(z.x,-h,z.y),Vector3(a.x,-h,a.y),
		Vector3(-across.y,0,across.x),Color.WHITE,
		PackedVector2Array([Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)]))
