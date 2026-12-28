class_name ProcTex
extends RefCounted
## 在 GPU 上一次性渲染一批程序化贴图（SubViewport → Image → ImageTexture）。

static var _shader: Shader


## reqs: [{kind, seed, size, flip?, intensity?}] → [{albedo, normal, orm}]
static func blood_set(host: Node, reqs: Array) -> Array:
	if _shader == null:
		_shader = load("res://shaders/blood_gen.gdshader")
	var vps := []
	for r in reqs:
		var trio := []
		for mode in 3:
			var sz: int = r.get("size", 512)
			var vp := SubViewport.new()
			vp.size = Vector2i(sz, sz)
			vp.transparent_bg = true
			vp.disable_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			var rect := ColorRect.new()
			rect.size = Vector2(sz, sz)
			var m := ShaderMaterial.new()
			m.shader = _shader
			m.set_shader_parameter("kind", r.kind)
			m.set_shader_parameter("mode", mode)
			m.set_shader_parameter("seed", r.get("seed", 1.0))
			m.set_shader_parameter("flip", r.get("flip", 0.0))
			m.set_shader_parameter("intensity", r.get("intensity", 1.0))
			m.set_shader_parameter("texel", 2.0 / sz)
			rect.material = m
			vp.add_child(rect)
			host.add_child(vp)
			trio.append(vp)
		vps.append(trio)
	await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var out := []
	for trio in vps:
		var texs := []
		for vp in trio:
			var img: Image = (vp as SubViewport).get_texture().get_image()
			img.generate_mipmaps()
			texs.append(ImageTexture.create_from_image(img))
			vp.queue_free()
		out.append({"albedo": texs[0], "normal": texs[1], "orm": texs[2]})
	return out


## 树叶簇贴图（灰度，alpha 为叶片覆盖）
static func leaf_texture(host: Node, seed := 1.0) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect := ColorRect.new()
	rect.size = Vector2(512, 512)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaf_gen.gdshader")
	m.set_shader_parameter("seed", seed)
	rect.material = m
	vp.add_child(rect)
	host.add_child(vp)
	await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## 警戒线纹理：黄底黑字 "POLICE LINE  DO NOT CROSS"
static func tape_texture(host: Node) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 64)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bg := ColorRect.new()
	bg.color = Color(0.98, 0.8, 0.04)
	bg.size = Vector2(1024, 64)
	vp.add_child(bg)
	for i in 2:
		var l := Label.new()
		l.text = "POLICE LINE   DO NOT CROSS"
		l.add_theme_font_override("font", Game.ui_font_bold)
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_color_override("font_color", Color(0.04, 0.04, 0.04))
		l.position = Vector2(18 + i * 512, 4)
		l.size = Vector2(500, 56)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vp.add_child(l)
	for y in [3, 59]:
		var line := ColorRect.new()
		line.color = Color(0.1, 0.1, 0.1)
		line.position = Vector2(0, y)
		line.size = Vector2(1024, 2)
		vp.add_child(line)
	host.add_child(vp)
	await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
