class_name Mats
extends RefCounted
## 材质库：Poly Haven PBR 贴图（diffuse / normal GL / AO-Rough-Metal）+ 常用纯色材质。所有材质缓存复用。

static var _cache := {}
const TEX := "res://assets/textures/%s/%s_%s_2k.jpg"


static func tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	push_warning("缺少贴图: " + path)
	return null


## id: Poly Haven 贴图名；size_m: 贴图对应的真实尺寸（米）
## o: rough(粗糙度倍率) normal(法线强度) ao vcol(顶点色作为漆色) metal spec
static func pbr(id: String, size_m: float, tint := Color.WHITE, o := {}) -> StandardMaterial3D:
	var key := "pbr|%s|%.3f|%s|%s" % [id, size_m, tint, o]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.resource_name = id
	m.albedo_texture = tex(TEX % [id, id, "diff"])
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = tex(TEX % [id, id, "nor_gl"])
	m.normal_scale = o.get("normal", 1.0)
	var arm := tex(TEX % [id, id, "arm"])
	m.roughness_texture = arm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = o.get("rough", 1.0)
	m.metallic = o.get("metal", 0.0)
	m.metallic_specular = o.get("spec", 0.5)
	m.ao_enabled = true
	m.ao_texture = arm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.ao_light_affect = o.get("ao", 0.35)
	var s := 1.0 / size_m
	m.uv1_scale = Vector3(s, s, s)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if o.get("vcol", false):
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
	if o.get("double", false):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m


static func solid(c: Color, rough := 0.6, metal := 0.0, o := {}) -> StandardMaterial3D:
	var key := "solid|%s|%.3f|%.3f|%s" % [c, rough, metal, o]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if o.get("vcol", false):
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
	if o.has("emit"):
		m.emission_enabled = true
		m.emission = o["emit"]
		m.emission_energy_multiplier = o.get("energy", 1.0)
	if not (o.has("emit") or o.get("unshaded", false) or o.get("plain", false)):
		_handled(m, metal)
	if o.get("double", false):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if o.get("unshaded", false):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if o.has("clearcoat"):
		m.clearcoat_enabled = true
		m.clearcoat = o["clearcoat"]
		m.clearcoat_roughness = o.get("clearcoat_rough", 0.1)
	_cache[key] = m
	return m


## 纯色漆面、塑料与金属共用的细微脏污。三向投影，不受各部件 UV 影响。
static func _handled(m: StandardMaterial3D, metal: float) -> void:
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 6.0
	m.uv1_scale = Vector3.ONE * (1.9 if metal < 0.5 else 2.6)
	m.albedo_texture = tex("res://assets/wear/smudge.png")
	m.albedo_color = Color(m.albedo_color.r * 1.06, m.albedo_color.g * 1.06, m.albedo_color.b * 1.06)
	m.roughness_texture = tex("res://assets/wear/smudge_r.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = m.roughness / 0.80
	m.normal_enabled = true
	m.normal_texture = tex("res://assets/wear/smudge_n.png")
	m.normal_scale = 0.10 if metal < 0.5 else 0.05
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## 扫描材质叠加按世界坐标分布的污渍、水痕和细裂纹，打散贴图重复。
## o: normal rough contrast shuffle stains drips cracks damp ground gloss
static func aged(id: String, size_m: float, tint := Color.WHITE, o := {}) -> ShaderMaterial:
	var key := "aged|%s|%.3f|%s|%s" % [id, size_m, tint, o]
	if _cache.has(key):
		return _cache[key]
	var m := shader_mat("res://shaders/aged.gdshader", {
		"diffuse_map": tex(TEX % [id, id, "diff"]), "normal_map": tex(TEX % [id, id, "nor_gl"]),
		"arm_map": tex(TEX % [id, id, "arm"]), "weather": tex("res://assets/wear/weather.png"),
		"tint": tint, "size_m": Vector2.ONE * size_m, "normal_scale": o.get("normal", 1.0),
		"roughness_scale": o.get("rough", 1.0), "contrast": o.get("contrast", 1.0),
		"shuffle": o.get("shuffle", false), "stains": o.get("stains", 0.35), "drips": o.get("drips", 0.0),
		"cracks": o.get("cracks", 0.0), "damp": o.get("damp", 0.0), "ground_y": o.get("ground", 0.0),
		"gloss_spread": o.get("gloss", 0.25), "speckle": o.get("speckle", 0.17)})
	m.resource_name = id + "_aged"
	_cache[key] = m
	return m


## 楼梯、扶手和立柱共用的中色橡木清漆。
static func oak() -> ShaderMaterial:
	return aged("romantic_veneer",.92,Color("9c6f4b"),{"contrast":2.3,"normal":.5,"rough":.62,"stains":.16,"gloss":.18})


## 客餐厅乳胶漆墙面。滚筒纹理、轻微手印与沉降细纹均按世界坐标分布。
static func painted_wall(paint := Color("cdbda3")) -> ShaderMaterial:
	var tone := paint.srgb_to_linear()
	var scan := Color(.372,.268,.189)
	var ratio := Color(tone.r/scan.r,tone.g/scan.g,tone.b/scan.b).linear_to_srgb()
	return aged("beige_wall_001",1.97,ratio,{"shuffle":true,"contrast":.34,"stains":.035,"drips":.05,"cracks":.12,"normal":.62,"rough":1.05,"gloss":.16,"speckle":.045})


## 细颗粒喷涂天花。
static func ceiling_paint() -> ShaderMaterial:
	return shader_mat("res://shaders/stipple.gdshader",{"paint":Color("dcd8cf"),"weather":tex("res://assets/wear/weather.png")})


## 照片中客餐厅与电视间连续铺设的窄条硬木。
static func oak_strip() -> ShaderMaterial:
	return strip_floor(Color("986444"),{"polish":.29,"variety":.36})


## 逐条变化的窄木地板。o: strip lengths variety figure polish gap worn across
static func strip_floor(stain: Color, o := {}) -> ShaderMaterial:
	var key := "strip|%s|%s" % [stain, o]
	if _cache.has(key):
		return _cache[key]
	var params := {"timber": tex(TEX % ["wood_table_001", "wood_table_001", "diff"]),
		"relief": tex(TEX % ["wood_table_001", "wood_table_001", "nor_gl"]),
		"weather": tex("res://assets/wear/weather.png"), "stain": stain}
	params.merge(o)
	var m := shader_mat("res://shaders/strip_floor.gdshader", params)
	m.resource_name = "strip_floor"
	_cache[key] = m
	return m


## 330 毫米釉面地砖，逐块变化，勾缝会积灰。
static func ceramic_floor() -> ShaderMaterial:
	if _cache.has("ceramic"): return _cache["ceramic"]
	var m := shader_mat("res://shaders/ceramic_floor.gdshader",{"weather":tex("res://assets/wear/weather.png"),
		"body":tex(TEX % ["concrete_pavement","concrete_pavement","diff"])})
	m.resource_name = "ceramic_floor"
	_cache["ceramic"] = m
	return m


static func glass(tint := Color(0.55, 0.6, 0.62, 0.16), rough := 0.04) -> StandardMaterial3D:
	var key := "glass|%s|%.3f" % [tint, rough]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.0
	m.metallic_specular = 0.31
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m


static func shader_mat(path: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


const ACG := "res://assets/textures_acg/%s/%s_2K-JPG_%s.jpg"


## 外立面材质（ambientCG 贴图 + 视差 + 风化）。o: paint, paint_mode, pom, height, contrast, lum, grime, rough, normal, ground
static func exterior(id: String, size_m: float, o := {}) -> ShaderMaterial:
	var key := "ext|%s|%.3f|%s" % [id, size_m, o]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/exterior.gdshader")
	m.set_shader_parameter("alb", tex(ACG % [id, id, "Color"]))
	m.set_shader_parameter("nrm", tex(ACG % [id, id, "NormalGL"]))
	m.set_shader_parameter("rgh", tex(ACG % [id, id, "Roughness"]))
	if ResourceLoader.exists(ACG % [id, id, "AmbientOcclusion"]):
		m.set_shader_parameter("aot", tex(ACG % [id, id, "AmbientOcclusion"]))
	m.set_shader_parameter("hgt", tex(ACG % [id, id, "Displacement"]))
	m.set_shader_parameter("uv_scale", 1.0 / size_m)
	m.set_shader_parameter("paint", o.get("paint", Color.WHITE))
	m.set_shader_parameter("paint_mode", o.get("paint_mode", 1.0))
	m.set_shader_parameter("pom_steps", o.get("pom", 0))
	m.set_shader_parameter("height_scale", o.get("height", 0.01))
	m.set_shader_parameter("detail_contrast", o.get("contrast", 1.2))
	m.set_shader_parameter("lum_mean", o.get("lum", 0.4))
	m.set_shader_parameter("grime", o.get("grime", 1.0))
	m.set_shader_parameter("rough_mul", o.get("rough", 1.0))
	m.set_shader_parameter("normal_strength", o.get("normal", 1.0))
	m.set_shader_parameter("ground_y", o.get("ground", 0.0))
	_cache[key] = m
	return m
