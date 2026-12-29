shader_type spatial;
render_mode cull_disabled;
// Printed bedding. UV is metres on the cloth, UV2.y distance to the hem.
// pattern 0: pale blue trailing print, 1: near-plain sheet, 2: large flowers.
uniform sampler2D fiber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yarn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colorway : source_color = vec3(0.7, 0.78, 0.84);
uniform vec3 ink_a : source_color = vec3(0.36, 0.49, 0.63);
uniform vec3 ink_b : source_color = vec3(0.93, 0.94, 0.90);
uniform vec3 ink_c : source_color = vec3(0.42, 0.50, 0.38);
uniform int pattern = 0;
uniform float print_strength = 0.6;

vec2 hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float edge(float d, float aa) { return 1.0 - smoothstep(-aa, aa, d); }

// x petals, y centre, z leaves of one jittered flower per cell.
vec3 spray(vec2 p, float size, float aa) {
	vec3 mask = vec3(0.0);
	vec2 cell = floor(p);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 h = hash(c);
			vec2 q = p - c - 0.5 - (h - 0.5) * 0.62;
			float a = atan(q.y, q.x) + h.x * 6.283;
			float s = size * (0.65 + 0.7 * h.y);
			float l = length(q);
			mask.x = max(mask.x, edge(l - s * (0.72 + 0.28 * cos(a * 5.0)), aa));
			mask.y = max(mask.y, edge(l - s * 0.24, aa));
			vec2 dir = vec2(cos(h.y * 6.283), sin(h.y * 6.283));
			for (float k = -1.0; k < 1.5; k += 2.0) {
				vec2 m = q - dir * k * s * 1.45;
				float u = dot(m, dir);
				float v = dot(m, vec2(-dir.y, dir.x)) + u * u * 0.8 * k;
				mask.z = max(mask.z, edge(length(vec2(u, v * 2.4)) - s * 0.62, aa));
			}
		}
	}
	mask.z *= 1.0 - mask.x;
	return mask;
}

void fragment() {
	float foot = max(length(fwidth(UV)), 0.0001);
	vec3 tint = colorway;
	float scroll = UV2.y;
	if (pattern == 0) {
		vec2 p = UV * vec2(11.0, 11.0);
		float aa = clamp(foot * 11.0, 0.01, 0.5);
		vec3 f = spray(p, 0.24, aa);
		vec3 g = spray(p * 2.3 + 11.7, 0.15, min(aa * 2.3, 0.6));
		tint = mix(tint, ink_b, f.x * print_strength);
		tint = mix(tint, ink_a, max(f.y, f.z * 0.72) * print_strength);
		tint = mix(tint, ink_a, max(g.x * 0.55, g.z * 0.4) * (1.0 - f.x) * print_strength);
		float vine = abs(p.x - floor(p.x) - 0.5 + 0.22 * sin(p.y * 1.9 + floor(p.x) * 2.0));
		tint = mix(tint, ink_a, edge(vine - 0.018, aa * 0.7) * 0.5 * print_strength * (1.0 - f.x));
	} else if (pattern == 1) {
		float stripe = 0.5 + 0.5 * cos(UV.x * 6.283 * 26.0);
		tint = mix(tint, ink_a, stripe * print_strength * (1.0 - smoothstep(0.004, 0.018, foot)));
	} else {
		vec2 p = UV * vec2(11.4, 11.4) + 3.3;
		float aa = clamp(foot * 11.4, 0.01, 0.5);
		vec3 f = spray(p, 0.36, aa);
		vec3 g = spray(p * 1.7 + 5.1, 0.22, min(aa * 1.7, 0.6));
		tint = mix(tint, ink_c, max(g.z, g.x * 0.65) * print_strength);
		tint = mix(tint, ink_c * 0.7, f.z * print_strength);
		tint = mix(tint, ink_a, f.x * print_strength);
		tint = mix(tint, ink_b, f.y * print_strength);
	}
	float soil = texture(weather, UV / 0.83 + 0.31).r;
	float thread = 1.0 - smoothstep(0.0005, 0.0018 + foot * 0.5, abs(scroll - 0.013));
	thread *= (1.0 - smoothstep(0.002, 0.006, foot)) * step(0.35, fract((UV.x + UV.y) * 260.0));
	tint *= 0.90 + 0.16 * soil;
	tint *= mix(0.86, 1.0, smoothstep(0.002, 0.012, scroll)) - 0.16 * thread;
	vec3 weave = texture(fiber, UV * 3.1).rgb;
	float grey = dot(weave, vec3(0.333)) / max(dot(textureLod(fiber, UV, 11.0).rgb, vec3(0.333)), 0.01);
	ALBEDO = tint * COLOR.rgb * mix(1.0, grey, 0.75);
	ROUGHNESS = 0.92;
	SPECULAR = 0.20;
	RIM = 0.10;
	RIM_TINT = 0.6;
	NORMAL_MAP = texture(yarn, UV * 3.1).rgb;
	NORMAL_MAP_DEPTH = 0.9;
}
