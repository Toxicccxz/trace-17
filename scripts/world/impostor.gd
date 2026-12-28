class_name Impostor
extends RefCounted
## 把真实（高面数）扫描模型烘焙成十字交叉的 impostor 卡片：
## 在独立世界的 SubViewport 中以无光照模式、正交相机从 N 个方位角拍摄，拼成水平图集；
## 再生成 N 张穿过模型中心的竖直卡片（细分网格 + 近似球形法线），用于大量实例化。

## 拍摄扫描树冠的特写（正交、无光照），得到一张布满真实叶片的贴图（带 alpha），用于灌木叶片卡
## crown: 相机对准位置（相对模型包围盒的比例坐标），frac: 取景宽度占模型尺寸的比例
static func bake_foliage(host: Node, model_id: String, res := 1024, crown := Vector3(0.5, 0.75, 0.5), frac := 0.22) -> Texture2D:
	var ps := Props.scene(model_id)
	if ps == null:
		return null
	var vp := SubViewport.new()
	vp.size = Vector2i(res, res)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	host.add_child(vp)
	var inst: Node3D = ps.instantiate()
	vp.add_child(inst)
	var aabb := Props.aabb_of(inst, Transform3D.IDENTITY)
	var target := aabb.position + aabb.size * crown
	var span := maxf(aabb.size.x, aabb.size.y) * frac
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = span
	cam.near = 0.05
	# 只拍前半个树冠，避免叶片层层叠成一团黑
	var depth := aabb.size.z * 0.5
	vp.add_child(cam)
	cam.current = true
	cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(target.x, target.y, aabb.end.z + 0.5))
	cam.far = 0.5 + depth
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## 返回 {"mesh": ArrayMesh, "height": 原始高度}
static func bake(host: Node, model_id: String, views := 4, res := 768, keep: Array = []) -> Dictionary:
	var ps := Props.scene(model_id)
	if ps == null:
		return {}
	var vp := SubViewport.new()
	vp.size = Vector2i(res, res)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	host.add_child(vp)
	var inst: Node3D = ps.instantiate()
	if keep.size() > 0:
		Props._filter(inst, keep)
	vp.add_child(inst)
	var aabb := Props.aabb_of(inst, Transform3D.IDENTITY)
	var center := aabb.get_center()
	var half := maxf(aabb.size.y, maxf(aabb.size.x, aabb.size.z)) * 0.5 * 1.02
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = half * 2.0
	cam.near = 0.05
	cam.far = half * 6.0
	vp.add_child(cam)
	cam.current = true
	var atlas := Image.create(res * views, res, false, Image.FORMAT_RGBA8)
	for k in views:
		var ang := PI * k / views
		var dir := Vector3(sin(ang), 0, cos(ang))
		cam.global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), center + dir * half * 3.0)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		atlas.blit_rect(img, Rect2i(0, 0, res, res), Vector2i(k * res, 0))
	vp.queue_free()
	atlas.fix_alpha_edges()
	atlas.generate_mipmaps()
	var tex := ImageTexture.create_from_image(atlas)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/impostor.gdshader")
	mat.set_shader_parameter("atlas", tex)
	# 卡片网格（以模型原点为底部中心）
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown := center + Vector3(0, half * 0.15, 0)
	var grid := 4
	for k in views:
		var ang := PI * k / views
		var dir := Vector3(sin(ang), 0, cos(ang))
		var xaxis := Vector3.UP.cross(dir).normalized()
		var u0 := float(k) / views
		var u1 := float(k + 1) / views
		var pts := []
		for j in grid + 1:
			var row := []
			for i in grid + 1:
				var fx := float(i) / grid
				var fy := float(j) / grid
				var p := center + xaxis * lerpf(-half, half, fx) + Vector3.UP * lerpf(half, -half, fy)
				var n := ((p - crown) / half * 0.85 + dir * 0.35).normalized()
				if n.y < -0.2:
					n.y = -0.2
				var hfrac := clampf((p.y - aabb.position.y) / aabb.size.y, 0.0, 1.0)
				var core := clampf(Vector2(p.x - center.x, p.z - center.z).length() / half, 0.0, 1.0)
				row.append([p, n.normalized(), Vector2(lerpf(u0, u1, fx), fy), Vector2(hfrac, core)])
			pts.append(row)
		for j in grid:
			for i in grid:
				var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
				for idx in [0, 2, 1, 0, 3, 2]:
					var v: Array = q[idx]
					st.set_normal(v[1])
					st.set_uv(v[2])
					st.set_uv2(v[3])
					st.set_color(Color.WHITE)
					st.add_vertex(v[0])
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return {"mesh": mesh, "height": aabb.size.y, "material": mat}
