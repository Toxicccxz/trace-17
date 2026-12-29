extends RefCounted
## Rumpled bedding on the boards, a print thrown over the near seat and the
## cushion on the ottoman. The folds come from tools/den_cloth.mjs.
## The two public photographs show their places, not their exact folds.
const F := -2.2
const UP := Vector3.UP
const CLOTH := preload("res://assets/lounge/den_cloth.glb")
static var meshes := {}
var mesh: MeshBuilder


func build(b: MeshBuilder) -> void:
	mesh = b
	var before := b.xf
	b.xf = Transform3D.IDENTITY
	var quilt := _fabric({"colorway":Color("93abc0"),"ink_a":Color("4f6f92"),"ink_b":Color("cfd8da"),"print_strength":.80})
	var sheet := _fabric({"colorway":Color("aeb8b8"),"ink_a":Color("7f9099"),"pattern":1,"print_strength":.40})
	_lay(quilt,"quilt",Transform3D(Basis(UP,-.62),Vector3(2.905,F,1.12)))
	_lay(sheet,"sheet",Transform3D(Basis(UP,.41),Vector3(2.845,F,-.10)))
	b.xf = before


# Laid out in the seat's own coordinates by the upholstery builder.
func throw_over(b: MeshBuilder) -> void:
	mesh = b
	_lay(_floral(),"throw",Transform3D.IDENTITY)


func cushion(b: MeshBuilder, at: Transform3D) -> void:
	mesh = b
	_lay(_floral(),"cushion",at)


# Single heap of a chosen size, shared with the bedroom textile piles.
func _spread(size: Vector2, dye: Color, quilt: bool, _cols := 0, _rows := 0) -> void:
	var mat := _fabric({"colorway":dye,"ink_a":dye.darkened(.28),"pattern":0 if quilt else 1,"print_strength":.55 if quilt else .3})
	_lay(mat,"quilt" if quilt else "sheet",Transform3D(Basis.from_scale(Vector3(size.x,1.,size.y)),Vector3.ZERO))


# Keep the second UV set: it holds the distance to the hem.
func _lay(mat: Material, id: String, local: Transform3D) -> void:
	_load()
	var data: Array = meshes[id]
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var rims: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var st := mesh._st(mat)
	var full := mesh.xf*local
	var turn := full.basis.inverse().transposed()
	for i in (data[Mesh.ARRAY_INDEX] as PackedInt32Array):
		var n := (turn*norms[i]).normalized()
		var side := n.cross(Vector3.FORWARD if absf(n.z)<.9 else UP).normalized()
		var low := .74+.26*smoothstep(.0,.055,verts[i].y) if id in ["quilt","sheet"] else 1.
		st.set_normal(n)
		st.set_tangent(Plane(side,1.))
		st.set_color(Color(low,low,low))
		st.set_uv(uvs[i])
		st.set_uv2(rims[i])
		st.add_vertex(full*verts[i])


func _load() -> void:
	if not meshes.is_empty(): return
	var scene := CLOTH.instantiate()
	for n in scene.find_children("*","MeshInstance3D",true,false):
		meshes[String(n.name)] = (n as MeshInstance3D).mesh.surface_get_arrays(0)
	scene.free()


func _floral() -> ShaderMaterial:
	return _fabric({"colorway":Color("bdb199"),"ink_a":Color("8f4549"),"ink_b":Color("c09a4a"),
		"ink_c":Color("5c7252"),"pattern":2,"print_strength":.86})


func _fabric(o: Dictionary) -> ShaderMaterial:
	var p := {"fiber":Mats.tex("res://assets/textures/cotton_jersey/cotton_jersey_diff_2k.jpg"),
		"yarn":Mats.tex("res://assets/textures/cotton_jersey/cotton_jersey_nor_gl_2k.jpg"),
		"weather":Mats.tex("res://assets/wear/weather.png")}
	p.merge(o)
	return Mats.shader_mat("res://shaders/den_cotton.gdshader",p)
