shader_type spatial;
uniform sampler2D dust_map : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	// COLOR stores linear averages from the original photographic atlas.
	vec3 rubber = clamp(COLOR.rgb, vec3(0.008), vec3(0.032,0.031,0.029));
	float road_dust = texture(dust_map,panel.xy * 2.7 + panel.zz).r;
	ALBEDO = rubber * (0.75 + road_dust);
	SPECULAR = 0.31;
	ROUGHNESS = 0.68 + 0.22 * road_dust;
}
