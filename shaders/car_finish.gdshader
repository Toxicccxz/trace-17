shader_type spatial;
render_mode cull_disabled;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D dust_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 paint : source_color;
uniform bool saloon;

varying vec3 panel;
varying vec3 axis;

void vertex() {
	panel = VERTEX;
	axis = NORMAL;
}

void fragment() {
	vec3 coating = texture(base_map, UV).rgb;
	// Original atlases use silver and red paint.
	vec3 dye = paint.rgb;
	if (saloon) {
		dye *= clamp(coating.g * 3.7, 0.06, 1.2);
	} else {
		dye *= clamp(coating.r * 2.48, 0.045, 1.18);
	}
	// Project dirt in vehicle space. The sills and the wake behind each wheel
	// collect road spray, while the horizontal panels retain a little dry dust.
	vec3 blend = pow(abs(axis), vec3(4.0));
	blend /= max(dot(blend,vec3(1.0)),0.0001);
	vec3 p = panel * 0.79;
	float grit = dot(blend, vec3(
		texture(dust_map, p.zy).r,
		texture(dust_map, p.xz).r,
		texture(dust_map, p.xy).r));
	float axle = min(abs(panel.x + 1.39), abs(panel.x - (saloon ? 1.72 : 1.495)));
	float spray = (1.0 - smoothstep(0.2, 0.92, panel.y)) * (0.48 + 0.52 * exp(-4.0 * axle));
	float soil = clamp(grit * (0.034 + 0.08 * max(axis.y,0.0) + 0.64 * spray),0.0,0.5);
	ALBEDO = mix(dye,vec3(0.136,0.098,0.069),soil);
	NORMAL_MAP = texture(normal_map,UV).rgb;
	NORMAL_MAP_DEPTH = saloon ? 0.7 : 0.85;
	METALLIC = 0.43 * (1.0-soil);
	ROUGHNESS = 0.15 + 0.104 * grit + 0.39 * soil;
	CLEARCOAT = 0.92 - 0.8 * soil;
	CLEARCOAT_ROUGHNESS = 0.094 + 0.10 * grit + 0.5 * soil;
}
