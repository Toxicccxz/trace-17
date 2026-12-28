shader_type spatial;

uniform sampler2D veneer : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stain : source_color;

void fragment() {
	// The two scans run in perpendicular directions. Rotate one into the grain.
	vec2 uv = UV * vec2(0.58, 0.92);
	vec3 base = texture(veneer, uv).rgb;
	float figure = sqrt(texture(grain, uv.yx * vec2(1.37, 0.86)).r);
	vec3 texture_detail = texture(arm, uv).rgb;
	vec3 wood = clamp(base * vec3(1.55, 1.91, 2.60), vec3(0.55), vec3(1.3));
	vec3 fibres=clamp(vec3(1.)+(wood-vec3(.995,.988,.995))*2.32,vec3(.51),vec3(1.5));
	ALBEDO = stain.rgb * fibres * clamp(0.51 + 1.93 * figure,.53,1.42);
	ROUGHNESS = clamp(0.22 + texture_detail.g * 0.44 + 0.29 * figure, 0.37, 0.74);
	AO = texture_detail.r;
	SPECULAR = 0.38;
	NORMAL_MAP = texture(pores, uv).rgb;
	NORMAL_MAP_DEPTH = 0.68;
}
