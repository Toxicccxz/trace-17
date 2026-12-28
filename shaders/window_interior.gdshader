shader_type spatial;
render_mode cull_back;
// Each quad in Birchwood carries bottom-up UVs, its metric dimensions in UV2,
// and per-window variation in COLOR. The wall is only 5 mm behind this surface.
uniform float room_depth = 3.2;
uniform float lit_energy = 0.69;
uniform vec3 lamp_warm : source_color = vec3(1.0, 0.75, 0.50);
uniform vec3 lamp_cool : source_color = vec3(0.91, 0.94, 1.0);

varying vec3 world_point;
varying vec2 size_m;
varying vec4 info;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	info = COLOR;
	size_m = max(UV2, vec2(0.6, 0.85));
}

float hash11(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float strip(float d, float radius, float footprint) {
	float edge = max(0.0005, footprint * 0.57);
	return 1.0 - smoothstep(radius - edge, radius + edge, abs(d));
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 eye_ray = normalize(world_point - CAMERA_POSITION_WORLD);
	float facing = max(0.08, dot(-eye_ray, n));
	vec2 ray = vec2(dot(across, eye_ray), eye_ray.y) / facing;
	float seed = info.r * 97.0;
	float mode = hash11(seed + 4.73);
	bool lit = info.g > 0.5;
	vec3 lamp = mix(lamp_warm, lamp_cool, step(0.85, hash11(seed + 4.0)));
	vec2 metric = (UV - 0.5) * size_m;
	vec2 footprint = fwidth(metric);
	vec2 edge = min(UV, vec2(1.0) - UV) * size_m;
	float jamb = 1.0 - smoothstep(0.0, 0.094, min(edge.x, edge.y));
	vec2 back = metric + room_depth * ray;
	vec2 room = vec2(1.95 + hash11(seed), 1.39);
	float side = max(abs(back.x) / room.x, abs(back.y) / room.y);
	vec3 walls = mix(vec3(0.068, 0.071, 0.077), vec3(0.052, 0.061, 0.062), mode);
	float grad = 0.68 + 0.32 * clamp(back.y * 0.76, -1.0, 1.0);
	vec3 interior = lit ? lamp * 0.68 : walls * 0.65;
	interior *= grad * (0.7 + 0.3 * smoothstep(0.97, 1.0, side));
	// Different depths for the curtains and the slats keep the two planes
	// moving against the sash when walking past the windows.
	vec2 linen = metric + 0.166 * ray;
	vec2 blind = metric + 0.084 * ray;
	float opening = (0.13 + 0.25 * hash11(seed + 8.22)) * size_m.x;
	float drawn = smoothstep(opening - 0.012, opening + 0.012, abs(linen.x + 0.12 * (info.b - 0.45)));
	float pleat = (linen.x + 0.003 * sin(12.0 * linen.y)) * 54.0 + seed;
	float folds = 0.79 + (0.18 * sin(pleat) + 0.047 * sin(2.0 * pleat - 1.1)) * (1.0 - smoothstep(0.02, 0.11, footprint.x));
	vec3 sheer = mix(vec3(0.195, 0.188, 0.161), vec3(0.17, 0.185, 0.18), mode);
	interior = mix(interior, (lit ? lamp : sheer) * folds, drawn * 0.91);
	float length_m = (0.37 + 0.72 * hash11(seed + 1.09)) * size_m.y;
	float base = 0.5 * size_m.y - length_m;
	float slats = smoothstep(base, base + 0.011, blind.y);
	float pitch = 0.049;
	float row = fract((blind.y - base) / pitch);
	float fade = 1.0 - smoothstep(0.012, 0.048, footprint.y);
	float blade = 0.68 + 0.23 * row - 0.42 * (1.0 - smoothstep(0.01, 0.29, row));
	float cord = strip(abs(blind.x) - size_m.x * 0.34, 0.005, footprint.x);
	vec3 blind_color = (lit ? lamp * 0.85 : vec3(0.165, 0.158, 0.14)) * mix(0.74, blade, fade);
	blind_color *= 1.0 - 0.26 * cord;
	float cover = mode < 0.29 ? 0.0 : 0.89;
	interior = mix(interior, blind_color, cover * slats);
	interior *= 1.0 - 0.6 * jamb;
	vec2 rail = vec2(strip(metric.x, 0.013, footprint.x), strip(metric.y, 0.021, footprint.y));
	float bars = max(rail.x, rail.y);
	float frame = max(bars, max(strip(edge.x, 0.028, footprint.x), strip(edge.y, 0.03, footprint.y)));
	float glare = pow(1.0 - facing, 3.4);
	ALBEDO = mix(vec3(0.025, 0.035, 0.039), vec3(0.52, 0.485, 0.417), frame);
	ROUGHNESS = mix(0.105, 0.59, frame);
	SPECULAR = mix(0.55, 0.32, frame);
	EMISSION = interior * (lit ? lit_energy : 0.73) * (1.0 - glare) * (1.0 - frame);
}
