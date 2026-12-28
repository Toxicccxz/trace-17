shader_type spatial;
render_mode cull_disabled;

uniform sampler2D fiber : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D yarn : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 colorway : source_color;
uniform float print_strength = 0.45;

// Staggered pin flowers on the blue ground. Keep the pattern on the
// material coordinates as the corners roll underneath the spread.
void fragment() {
	vec2 p = UV * vec2(27.0, 29.0);
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 tile = fract(p) - 0.5;
	float aa = clamp(length(fwidth(UV)) * 15.0, 0.002, 0.42);
	vec2 q = abs(tile);
	float petals = min(length(q - vec2(0.104, 0.0)), length(q - vec2(0.0, 0.104)));
	float flower = 1.0 - smoothstep(0.067 - aa, 0.091 + aa, petals);
	float dot_core = 1.0 - smoothstep(0.018 - aa, 0.052 + aa, length(tile));
	float coverage = mix(flower, 0.075, smoothstep(0.12, 0.39, aa));
	float scroll = abs(UV2.y);
	float stitch = 1.0 - smoothstep(0.0004, 0.0017 + aa * 0.009, abs(scroll - 0.009));
	stitch *= 1.0 - smoothstep(0.08, 0.23, aa);
	vec3 tint = mix(colorway, vec3(0.91, 0.933, 0.885), print_strength * coverage);
	tint *= 1.0 - print_strength * 0.226 * dot_core;
	tint *= mix(0.91, 1.0, smoothstep(0.003, 0.009, scroll)) - 0.103 * stitch;
	ALBEDO = tint * texture(fiber, UV * 2.47).rgb * COLOR.rgb;
	ROUGHNESS = 0.895;
	SPECULAR = 0.23;
	RIM = 0.115;
	RIM_TINT = 0.51;
	NORMAL_MAP = texture(yarn, UV * 2.47).rgb;
	NORMAL_MAP_DEPTH = 0.84;
}
