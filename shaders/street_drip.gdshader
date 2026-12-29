shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Rain runs below sills, vents and flashings. UV y grows down the wall and
// COLOR.r scales the strength. Drawn a few millimetres off the masonry.
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 q = vec2(at.x + at.z, at.y);
	float run = texture(weather, q / vec2(0.85, 6.1) + 0.3).b;
	run = max(run, texture(weather, q / vec2(0.37, 3.7) + 0.7).b * 0.7);
	float cloud = texture(weather, q / 0.93).r;
	float ends = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	float corner = 1.0 - smoothstep(0.0, 0.20, min(UV.x, 1.0 - UV.x));
	float fall = 1.0 - smoothstep(0.10, 1.0, UV.y + (cloud - 0.5) * 0.7);
	float amount = COLOR.r * fall * ends * clamp(0.30 * cloud + run * 1.1 + corner * 0.45, 0.0, 1.0);
	ALBEDO = mix(vec3(1.0), vec3(0.36, 0.33, 0.29), clamp(amount, 0.0, 0.9));
}
