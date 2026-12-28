shader_type spatial;

// Enamel over painted wood. Only a little of the grain shows through,
// with stronger grazing highlights than the eggshell wall finish.
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness : filter_linear_mipmap_anisotropic, repeat_enable;
varying float height;
void vertex() {
	height = VERTEX.y - 0.50;
}
void fragment() {
	vec2 uv = UV / 1.78;
	float dirt = exp(-max(0.0, height) * 42.0);
	float pores = clamp((texture(wood, uv).g - 0.033) * 3.1, -0.10, 0.11);
	ALBEDO = vec3(0.730, 0.692, 0.623) * COLOR.rgb * (1.0 + pores - 0.23 * dirt);
	NORMAL_MAP = texture(grain, uv).rgb;
	NORMAL_MAP_DEPTH = 0.30;
	ROUGHNESS = clamp(texture(roughness, uv).r + 0.07 * dirt, 0.33, 0.62);
	SPECULAR = 0.41;
	AO = 1.0 - 0.32 * dirt;
}
