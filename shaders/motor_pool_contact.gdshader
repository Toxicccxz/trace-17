shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

// Car chassis and the four smaller tire contact patches share a plane.
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	vec2 chassis = max(p - vec2(0.57, 0.34), vec2(0.0));
	float occlusion = 1.0 - smoothstep(0.09, 0.51, length(chassis * vec2(1.38, 0.91)));
	vec2 tire = (p - vec2(0.471, 0.584)) * vec2(2.0, 1.0);
	float contact = 1.0 - smoothstep(0.04, 0.177, length(tire));
	ALBEDO = vec3(0.002);
	ALPHA = max(occlusion * 0.73, contact * 0.94);
}
