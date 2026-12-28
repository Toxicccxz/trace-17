shader_type spatial;
render_mode cull_disabled, specular_disabled, blend_mix, depth_prepass_alpha;
// Let the environment supply the highlights. Trace dust only where the
// cloth misses the glazing bead and the corners of each window.
uniform sampler2D residue : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 layer;
void vertex() {
	layer = VERTEX.xz + VERTEX.y * vec2(0.37, 0.72);
}
void fragment(){
	float grazing = pow(clamp(1.0 - abs(dot(NORMAL,VIEW)),0.0,1.0),4.5);
	vec2 edge = UV2 - abs(UV);
	float rim = exp(-42.0 * max(0.0, min(min(edge.x, edge.y), abs(UV.x) - 0.0125)));
	float dust = clamp((0.269 - texture(residue, layer).g) * 30.0, 0.0, 1.0);
	ROUGHNESS = 0.075 + 0.14 * rim + 0.04 * dust;
	ALBEDO = vec3(0.082,0.115,0.132) + vec3(0.1) * dust * rim;
	METALLIC = FRONT_FACING ? .17 : .89;
	SPECULAR = FRONT_FACING ? .77 : .18;
	ALPHA = (FRONT_FACING ? .348 : .105) + .555 * grazing + 0.015 * dust + rim * (0.03 + 0.12 * dust);
}
