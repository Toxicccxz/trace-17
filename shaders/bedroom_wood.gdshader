shader_type spatial;

uniform sampler2D veneer : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stain : source_color;

void fragment() {
	// The two scans run in perpendicular directions. Rotate one into the grain.
	vec2 uv = UV * vec2(0.72, 1.12);
	vec3 base = texture(veneer, uv).rgb;
	float figure = sqrt(texture(grain, uv.yx * vec2(1.64, 0.73)).r);
	vec3 texture_detail = texture(arm, uv).rgb;
	vec3 wood = clamp(base * vec3(1.55, 1.91, 2.60), vec3(0.55), vec3(1.3));
	ALBEDO = stain.rgb * wood * (0.70 + 1.28 * figure);
	ROUGHNESS = clamp(0.19 + texture_detail.g * 0.46 + 0.14 * figure, 0.32, 0.64);
	AO = texture_detail.r;
	SPECULAR = 0.38;
	NORMAL_MAP = texture(pores, uv).rgb;
	NORMAL_MAP_DEPTH = 0.68;
}
