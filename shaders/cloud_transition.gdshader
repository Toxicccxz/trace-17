shader_type canvas_item;
// 穿云转场：多层体积感云片向镜头扑面而来，coverage=1 时完全遮挡画面。

uniform float coverage : hint_range(0.0, 1.0) = 0.0;
uniform float travel = 0.0;
uniform vec3 tint_lit : source_color = vec3(0.80, 0.80, 0.82);
uniform vec3 tint_dark : source_color = vec3(0.33, 0.35, 0.40);

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(65536)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv = (SCREEN_UV - 0.5) * vec2(res.x / res.y, 1.0);
	vec3 col = vec3(0.0);
	float acc = 0.0;
	const int LAYERS = 5;
	for (int i = 0; i < LAYERS; i++) {
		float z = fract(travel * 0.22 + float(i) / float(LAYERS));
		float scale = mix(2.6, 0.25, z);
		float fade = smoothstep(0.0, 0.35, z) * smoothstep(1.0, 0.7, z);
		vec2 p = uv * scale + vec2(float(i) * 7.31, float(i) * 3.17);
		float dn = fbm(p * 1.6);
		float thr = 1.05 - coverage * 1.15;
		float dens = smoothstep(thr, thr + 0.42, dn) * fade;
		vec3 c = mix(tint_dark, tint_lit, smoothstep(0.35, 0.95, dn + uv.y * -0.15));
		col += c * dens * (1.0 - acc);
		acc += dens * (1.0 - acc);
	}
	float fill = smoothstep(0.72, 1.0, coverage);
	vec3 fill_col = mix(tint_dark, tint_lit, 0.55 - uv.y * 0.25);
	col += fill_col * fill * (1.0 - acc);
	acc += fill * (1.0 - acc);
	// 抖动，消除 8 位色带
	float dith = hash(FRAGCOORD.xy) + hash(FRAGCOORD.yx + 31.0) - 1.0;
	col = col / max(acc, 0.0001) + dith * (1.5 / 255.0);
	COLOR = vec4(col, clamp(acc, 0.0, 1.0));
}
