shader_type spatial;
// 草坪：世界坐标采样 + 双采样抗平铺 + 落叶斑块 + 大尺度色彩变化（11 月的北美草坪）

uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float green_mix = 0.67;
uniform sampler2D leaf_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grass_size = 2.0;
uniform float leaf_size = 2.4;
uniform float leaf_bias = 0.0;
uniform vec3 tint : source_color = vec3(1.0);

uniform sampler2D soil_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sod_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sod_ao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool scans_ready = false;

#include "res://shaders/meadow.gdshaderinc"

varying vec3 wp;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(mod(p, 65536.0))) * uvec2(1597334673u, 3812015801u);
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
		p = p * 2.07 + vec2(5.3, 1.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	mat2 turn = mat2(vec2(0.675, 0.738), vec2(-0.738, 0.675));
	float broad = fbm(p * 0.35 + 15.0);
	float fine = vnoise(p * 9.5);
	float swale = meadow_tone(p);
	vec2 turf_uv = p / 1.14 + vec2(0.02 * broad, 0.0);
	vec2 mown_uv = turn * p / grass_size;
	float green = clamp(green_mix + 0.44 * (swale - 0.5) + 0.62 * (broad - 0.43), 0.14, 0.98);
	vec3 turf = texture(green_alb, turf_uv).rgb;
	vec3 grass = mix(texture(grass_alb, mown_uv).rgb * vec3(0.82, 0.91, 0.79), turf, green);
	vec3 nrm = texture(grass_nrm, mown_uv).rgb;
	vec3 arm = texture(grass_arm, mown_uv).rgb;
	// The two narrow crowns of the verge and worn footpaths show damp soil.
	float rim = edge_distance(p);
	float worn = (1.0 - smoothstep(0.003, 0.034 + 0.110 * fine, rim));
	float bald = smoothstep(0.61, 0.88, 0.64 * fbm(p * 1.2 + 6.0) + 0.21 * fine + 0.23 * (1.0 - swale));
	float soil = clamp((0.22 + 0.46 * fine) * worn + 0.74 * bald, 0.0, 0.97);
	float litter = smoothstep(0.53, 0.79, 0.68 * fbm(turn * p * 0.58 + 0.53) + 0.32 * fine + leaf_bias);
	float leaf = litter * (0.29 + 0.33 * (1.0 - swale)) * (1.0 - soil);
	vec2 luv = p / leaf_size;
	grass = mix(grass, texture(leaf_alb, luv).rgb, leaf);
	nrm = mix(nrm, texture(leaf_nrm, luv).rgb, leaf);
	arm.g = mix(arm.g, texture(leaf_arm, luv).r, leaf);
	if (scans_ready) {
		nrm = mix(nrm, texture(sod_nrm, turf_uv).rgb, green * (1.0 - leaf));
		arm.r = mix(arm.r, texture(sod_ao, turf_uv).r, green);
		vec2 soil_uv = p / 1.53;
		grass = mix(grass, texture(soil_alb, soil_uv).rgb, soil);
		nrm = mix(nrm, texture(soil_nrm, soil_uv).rgb, soil);
		arm = mix(arm, texture(soil_arm, soil_uv).rgb, soil);
	}
	float value = 0.60 + 0.44 * broad + 0.26 * fine + 0.12 * swale;
	vec3 autumn = mix(vec3(1.07, 0.91, 0.72), vec3(0.80, 1.04, 0.99), swale);
	ALBEDO = grass * tint * autumn * value;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.19;
	ROUGHNESS = clamp(arm.g, 0.68, 0.99);
	AO = arm.r * (1.0 - 0.13 * worn);
	AO_LIGHT_AFFECT = 0.38;
	SPECULAR = 0.22;
}
