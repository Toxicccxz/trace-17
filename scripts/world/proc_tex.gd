class_name ProcTex
extends RefCounted
## 在 GPU 上一次性渲染一批程序化贴图（SubViewport → Image → ImageTexture）。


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
