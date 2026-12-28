shader_type spatial;
// Size in metres. Two timber scans with perpendicular grain directions.
// Rounded edges continue along the slab, with cross-grain on its ends.
uniform sampler2D veneer : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hardwood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_arm : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 point;
varying vec3 n;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + vec3(4.30, -1.306, -1.30);
	n = abs(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 uv = vec2(point.x, point.z + point.y * 0.9) * vec2(0.56, 0.88);
	vec2 cross_section = vec2(point.z, point.y) * vec2(0.77, 1.25);
	uv = mix(uv, cross_section, step(0.821, n.x));
	vec3 base = texture(veneer, uv).rgb;
	vec2 grain_uv = uv.yx * vec2(1.19, 0.86);
	float figure = sqrt(texture(hardwood, grain_uv).r);
	vec2 physical = texture(wood_arm, uv).rg;
	vec2 fiber = texture(pores, uv).xy * 2.0 - 1.0;
	vec3 relief = (VIEW_MATRIX * vec4(fiber.x, 0.0, -fiber.y, 0.0)).xyz;
	NORMAL = normalize(NORMAL + relief * 0.38);
	ALBEDO = base * vec3(0.37, 0.236, 0.153) * (0.41 + 2.13 * figure);
	ROUGHNESS = clamp(0.38 + 0.17 * physical.g + 0.11 * figure, 0.43, 0.64);
	AO = physical.r;
	SPECULAR = 0.30;
	CLEARCOAT = 0.083;
	CLEARCOAT_ROUGHNESS = 0.43;
}
