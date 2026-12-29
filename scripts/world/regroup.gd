extends RefCounted
## The interior models are batched by material, with every object already in
## place. When a wall moves, take the objects near it out of the batch and set
## them down again, or drop them, without rebuilding the source file.

## rules: [[Rect2 in plan (x, z), Transform3D or null], ...]. The first match
## applies. Vertices outside every rectangle stay where they are.
static func apply(part: MeshInstance3D, rules: Array) -> void:
	var out := ArrayMesh.new()
	for s in part.mesh.get_surface_count():
		var data := part.mesh.surface_get_arrays(s)
		var at: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var tangents := PackedFloat32Array()
		if data[Mesh.ARRAY_TANGENT] != null: tangents = data[Mesh.ARRAY_TANGENT]
		var gone := PackedByteArray()
		gone.resize(at.size())
		for i in at.size():
			for rule in rules:
				if not (rule[0] as Rect2).has_point(Vector2(at[i].x,at[i].z)): continue
				if rule[1] == null:
					gone[i] = 1
				else:
					var xf: Transform3D = rule[1]
					at[i] = xf*at[i]
					normals[i] = xf.basis*normals[i]
					if not tangents.is_empty():
						var t := xf.basis*Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])
						tangents[i*4] = t.x
						tangents[i*4+1] = t.y
						tangents[i*4+2] = t.z
				break
		data[Mesh.ARRAY_VERTEX] = at
		data[Mesh.ARRAY_NORMAL] = normals
		if not tangents.is_empty(): data[Mesh.ARRAY_TANGENT] = tangents
		var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0,index.size(),3):
			if gone[index[i]]: continue
			for j in 3: kept.append(index[i+j])
		if kept.is_empty(): continue
		data[Mesh.ARRAY_INDEX] = kept
		var mat := part.mesh.surface_get_material(s)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		out.surface_set_material(out.get_surface_count()-1,mat)
	part.mesh = out


## Quarter turns about the vertical, plus a shift.
static func turn(degrees: float, shift: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(degrees)),shift)
