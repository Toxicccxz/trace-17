shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Sodium light on the road under lamps that are too far away to carry a light.
uniform vec3 tone : source_color = vec3(1.0, 0.50, 0.16);
uniform float level = 0.055;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float fall = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	ALBEDO = tone * level * fall;
}
