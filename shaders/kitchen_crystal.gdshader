shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - 1.31;
}

void fragment() {
	// Transparent glass with a thin, bright rim, short refraction path and
	// preserved direct highlights. Wine is drawn first in the opaque pass.
	float cos_i = clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	float fresnel = 0.043 + 0.957 * pow(1.0 - cos_i, 3.6);
	float stem = 1.0 - smoothstep(0.085, 0.10, height);
	float edge = smoothstep(0.200, 0.202, height) + (1.0 - smoothstep(0.001, 0.003, height));
	vec2 offset = NORMAL.xy * vec2(0.0041, -0.0071) / max(0.42, -VERTEX.z);
	vec3 transmitted = textureLod(scene, SCREEN_UV - offset, 0.0).rgb;
	vec3 reflected = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float glint = pow(clamp(dot(reflected, normalize(vec3(-2.55, 0.64, -0.97))), 0.0, 1.0), 24.0);
	glint += pow(clamp(dot(reflected, normalize(vec3(0.10, 0.72, -3.10))), 0.0, 1.0), 42.0);
	ALBEDO = vec3(0.042, 0.055, 0.06) * fresnel;
	EMISSION = transmitted * vec3(0.91, 0.96, 0.974) * (1.0 - fresnel) * (1.0 - stem * 0.48);
	EMISSION += vec3(0.78, 0.913, 1.0) * (0.22 * edge + 0.41 * glint + 0.24 * fresnel);
	ROUGHNESS = 0.097;
	SPECULAR = 0.51;
	ALPHA = 0.76 + 0.23 * fresnel;
}
