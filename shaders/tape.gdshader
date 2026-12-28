shader_type spatial;
render_mode cull_disabled;
// 警戒线：随风轻微飘动的塑料带。UV.x 沿长度（米/重复长度），UV2.x = 段内 0..1

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wind = 1.0;

void vertex() {
	float t = UV2.x;
	float e = sin(t * PI);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = TIME * 2.1 + wp.x * 0.7 + wp.z * 0.5 + UV.x * 2.3;
	VERTEX.y += sin(ph) * 0.02 * e * wind;
	VERTEX += NORMAL * (sin(ph * 1.63 + 1.3) * 0.035 + sin(ph * 3.1) * 0.01) * e * wind;
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ROUGHNESS = 0.42;
	SPECULAR = 0.55;
	BACKLIGHT = vec3(0.35, 0.28, 0.02);
}
