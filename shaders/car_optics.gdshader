shader_type spatial;
render_mode cull_disabled;

uniform sampler2D dust_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool patrol;
uniform bool saloon;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	// One shared glass mesh covers the cabin and the front and rear optics.
	bool tail = panel.x < -1.72 && panel.y < 1.156;
	bool head = panel.x > 1.57 && panel.y < 1.08;
	float film = texture(dust_map, vec2(panel.x + panel.z, panel.y - 0.4*panel.z)).r;
	float edge = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	ALBEDO = tail ? vec3(0.22, 0.003, 0.002) : vec3(0.009, 0.017, 0.023);
	ALPHA = (head || tail ? 0.18 : (saloon ? 0.625 : 0.66)) + 0.12*film + 0.13*edge;
	METALLIC = tail || head ? 0.16 : 0.28;
	ROUGHNESS = 0.058 + 0.078*film;
	CLEARCOAT = 0.91;
	CLEARCOAT_ROUGHNESS = 0.074;
	if (tail && patrol) {
		float height = panel.y - 1.033 + 0.025 * abs(panel.z);
		float band = 1.0 - smoothstep(0.004, 0.018, abs(abs(height) - 0.022));
		EMISSION = vec3(1.0,0.024,0.008) * (0.10 + 1.25 * band);
	}
}
