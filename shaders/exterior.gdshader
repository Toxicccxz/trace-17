shader_type spatial;
render_mode cull_back;
// 建筑外立面材质：真实贴图（ambientCG）+ 视差遮蔽（置换贴图产生的板缝/瓦片立体感）+ 风化：
// 地面溅泥、竖向雨痕、大块色差、边缘磨损。漆色 = 贴图明暗细节 × 顶点色 × paint。
// UV 由 MeshBuilder 以米为单位生成，uv_scale = 1 / 贴图真实尺寸。

uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rgh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aot : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hgt : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float uv_scale = 0.5;
uniform vec3 paint : source_color = vec3(1.0);
uniform float paint_mode = 1.0;      // 1 = 用贴图明暗做漆面细节；0 = 直接使用贴图颜色
uniform float detail_contrast = 1.2;
uniform float lum_mean = 0.4;
uniform float height_scale = 0.01;   // UV 单位
uniform int pom_steps = 0;           // 0 = 关闭视差
uniform float normal_strength = 1.0;
uniform float rough_mul = 1.0;
uniform float grime = 1.0;
uniform float ground_y = 0.0;
uniform vec3 grime_color : source_color = vec3(0.30, 0.27, 0.23);

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(mod(p, 65536.0) + 32768.0)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(4.1, 7.3);
		a *= 0.5;
	}
	return v;
}

vec3 srgb_to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV * uv_scale;
	if (pom_steps > 0) {
		vec3 vdir = normalize(normalize(-VERTEX) * mat3(TANGENT, -BINORMAL, NORMAL));
		float layers = mix(float(pom_steps) * 2.0, float(pom_steps), abs(vdir.z));
		float ld = 1.0 / layers;
		vec2 P = vdir.xy * height_scale;
		vec2 delta = P / layers;
		vec2 ofs = uv;
		float depth = 1.0 - texture(hgt, ofs).r;
		float cur = 0.0;
		for (int i = 0; i < 48; i++) {
			if (cur >= depth) {
				break;
			}
			ofs -= delta;
			depth = 1.0 - texture(hgt, ofs).r;
			cur += ld;
		}
		vec2 prev = ofs + delta;
		float after_d = depth - cur;
		float before_d = (1.0 - texture(hgt, prev).r) - cur + ld;
		float wgt = after_d / (after_d - before_d);
		uv = mix(ofs, prev, clamp(wgt, 0.0, 1.0));
	}
	vec3 a = texture(alb, uv).rgb;
	vec3 vc = srgb_to_linear(COLOR.rgb);
	vec3 base;
	if (paint_mode > 0.5) {
		float l = dot(a, vec3(0.299, 0.587, 0.114));
		// 贴图平均亮度：取最小 mip（1×1）
		float lm = dot(textureLod(alb, vec2(0.5), 12.0).rgb, vec3(0.299, 0.587, 0.114));
		float mean = lum_mean > 0.0 ? lum_mean : lm;
		float d = (l - mean) / max(mean, 0.05) * detail_contrast;
		base = paint * vc * clamp(1.0 + d * 0.5, 0.45, 1.25);
	} else {
		base = a * vc * paint;
	}
	float hgt_v = texture(hgt, uv).r;

	// —— 风化 ——
	float h = wp.y - ground_y;
	float n1 = fbm(vec2(wp.x + wp.z, wp.y) * 1.3);
	float splash = (1.0 - smoothstep(0.0, 0.55 + n1 * 0.45, h)) * grime;
	vec2 sp = vec2((wp.x + wp.z) * 7.0, wp.y * 0.45);
	float streak = smoothstep(0.58, 0.9, vnoise(sp)) * smoothstep(0.3, 1.2, h) * grime;
	float blotch = fbm((wp.xz + vec2(wp.y)) * 0.35);
	float cavity = 1.0 - hgt_v;
	base = mix(base, base * grime_color * 2.2, clamp(splash * 0.65 + cavity * 0.18 * grime, 0.0, 1.0));
	base *= 1.0 - streak * 0.14;
	base *= 0.9 + blotch * 0.2;
	ALBEDO = base;
	NORMAL_MAP = texture(nrm, uv).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = clamp(texture(rgh, uv).r * rough_mul + splash * 0.1, 0.05, 1.0);
	AO = texture(aot, uv).r;
	AO_LIGHT_AFFECT = 0.25;
	SPECULAR = 0.45;
}
