shader_type spatial;
render_mode cull_back;
// Street windows carry bottom-up UVs, their metric size in UV2 and COLOR:
// r = seed, g = lit, b = dressing (blinds, drapes, bare). The room behind the
// pane is traced as a box, with the dressing on two nearer planes.
uniform float room_depth = 3.4;
uniform float lit_energy = 0.40;
uniform vec3 lamp_warm : source_color = vec3(1.0, 0.70, 0.40);
uniform vec3 lamp_cool : source_color = vec3(0.90, 0.93, 1.0);
uniform vec3 lamp_tube : source_color = vec3(0.42, 0.58, 1.0);
uniform bool sash = true;      // false where the frame is real geometry

varying vec3 world_point;
varying vec2 size_m;
varying vec4 info;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	info = COLOR;
	size_m = max(UV2, vec2(0.3, 0.3));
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
	vec3 dir = vec3(dot(across, eye_ray), eye_ray.y, facing);
	vec2 ray = dir.xy / facing;
	float seed = info.r * 97.0;
	bool lit = info.g > 0.5;
	float kind = hash11(seed + 4.0);
	vec3 lamp = kind > 0.88 ? lamp_tube * 0.62 : (kind > 0.74 ? lamp_cool : lamp_warm);
	vec2 metric = (UV - 0.5) * size_m;
	vec2 footprint = fwidth(metric);
	vec2 edge = min(UV, vec2(1.0) - UV) * size_m;

	// Box room: ceiling just above the head, floor well under the sill.
	float left = -size_m.x * 0.5 - 0.4 - 1.5 * hash11(seed);
	float right = size_m.x * 0.5 + 0.4 + 1.5 * hash11(seed + 2.6);
	float ceiling = size_m.y * 0.5 + 0.34;
	float ground = -size_m.y * 0.5 - 0.85;
	float tx = (dir.x > 0.0 ? right - metric.x : left - metric.x) / (abs(dir.x) < 0.0001 ? 0.0001 : dir.x);
	float ty = (dir.y > 0.0 ? ceiling - metric.y : ground - metric.y) / (abs(dir.y) < 0.0001 ? 0.0001 : dir.y);
	float tz = room_depth / facing;
	float t = min(tz, min(tx, ty));
	vec3 hit = vec3(metric, 0.0) + dir * t;
	vec3 lamp_at = vec3(mix(left, right, 0.25 + 0.5 * hash11(seed + 9.1)), hash11(seed + 3.3) > 0.45 ? ceiling - 0.12 : -0.35, room_depth * 0.62);
	float spread = 1.0 / (0.30 + dot(hit - lamp_at, hit - lamp_at));
	vec3 paint = mix(vec3(0.72, 0.66, 0.55), vec3(0.60, 0.63, 0.60), hash11(seed + 6.0));
	if (t == ty) paint = dir.y > 0.0 ? vec3(0.82) : vec3(0.26, 0.19, 0.13);
	// A frame, a tall case and a doorway break up the back wall.
	if (t == tz) {
		vec2 q = hit.xy - vec2(mix(left, right, 0.2 + 0.6 * hash11(seed + 12.0)), 0.18);
		float art = step(max(abs(q.x) - 0.34, abs(q.y) - 0.25), 0.0);
		paint *= 1.0 - 0.62 * art;
		float shelf = step(abs(hit.x - mix(right, left, 0.18)), 0.42) * step(hit.y, ceiling - 0.55);
		paint *= 1.0 - 0.55 * shelf;
	}
	float glow = smoothstep(0.20, 0.05, length(hit.xy - lamp_at.xy)) * step(0.5, float(t == tz));
	vec3 interior = lit ? lamp * paint * (0.20 + 0.95 * spread) + lamp * glow * 1.3 : paint * vec3(0.020, 0.023, 0.028);

	vec2 linen = metric + 0.166 * ray;
	vec2 blind = metric + 0.084 * ray;
	float dress = info.b;
	// Drapes at both sides, some almost closed, always with a sheer.
	float closed = hash11(seed + 8.22);
	float opening = (0.08 + 0.36 * closed) * size_m.x;
	float wave = 0.018 * sin(linen.y * 2.1 + seed);
	float drawn = smoothstep(opening - 0.010, opening + 0.012, abs(linen.x + 0.12 * (closed - 0.45) + wave));
	float pleat = (linen.x + 0.004 * sin(9.0 * linen.y + seed)) * 58.0 + seed;
	float folds = 0.76 + (0.20 * sin(pleat) + 0.07 * sin(2.3 * pleat - 1.1)) * (1.0 - smoothstep(0.02, 0.11, footprint.x));
	vec3 cloth = mix(vec3(0.80, 0.74, 0.62), vec3(0.55, 0.38, 0.30), step(0.66, hash11(seed + 14.0)));
	// Lamplight on the cloth falls off from the lamp and towards the hem.
	float near_lamp = 1.0 / (1.0 + 1.5 * dot(linen - lamp_at.xy, linen - lamp_at.xy));
	float through = (0.30 + 0.45 * smoothstep(-0.9, 0.9, linen.y)) * (0.45 + 0.95 * near_lamp);
	vec3 drape = cloth * folds * (lit ? lamp * 0.52 * through : vec3(0.050, 0.052, 0.056));
	vec3 sheer = vec3(0.86, 0.85, 0.80) * (0.66 + 0.30 * sin(pleat * 0.62 + 0.5 * sin(linen.y * 1.7 + seed)) + 0.10 * sin(pleat * 1.7) * (1.0 - smoothstep(0.01, 0.05, footprint.x))) * (lit ? lamp * 0.62 * through : vec3(0.060, 0.064, 0.070));
	if (dress > 0.38) {
		interior = mix(interior, sheer, dress > 0.62 ? 0.62 : 0.22);
		interior = mix(interior, drape, drawn * 0.95);
	} else if (dress > 0.05) {
		// Slatted blind, drawn to a different height in every opening. One
		// slat in a few hangs out of line.
		float length_m = (0.42 + 0.60 * hash11(seed + 1.09)) * size_m.y;
		float base = 0.5 * size_m.y - length_m;
		float pitch = 0.046;
		float course = floor((blind.y - base) / pitch);
		float tilt = (hash11(course + seed) - 0.5) * 0.010 * step(0.8, hash11(course * 1.7 + seed));
		float row = fract((blind.y - base + tilt * blind.x) / pitch);
		float slats = smoothstep(base, base + 0.011, blind.y);
		float fade = 1.0 - smoothstep(0.012, 0.048, footprint.y);
		float blade = 0.58 + 0.34 * row - 0.42 * (1.0 - smoothstep(0.01, 0.24, row));
		float cord = strip(abs(blind.x) - size_m.x * 0.34, 0.005, footprint.x);
		vec3 slat = (lit ? lamp * (0.44 + 0.30 * through) : vec3(0.052, 0.053, 0.055)) * mix(0.70, blade, fade);
		slat *= 1.0 - 0.26 * cord;
		interior = mix(interior, slat, 0.93 * slats);
	}
	float jamb = 1.0 - smoothstep(0.0, 0.07, min(edge.x, edge.y));
	interior *= 1.0 - 0.45 * jamb;
	float frame = 0.0;
	if (sash) {
		vec2 rail = vec2(strip(metric.x, 0.013, footprint.x), strip(metric.y, 0.021, footprint.y));
		frame = max(max(rail.x, rail.y), max(strip(edge.x, 0.045, footprint.x), strip(edge.y, 0.045, footprint.y)));
	}
	float glare = pow(1.0 - facing, 3.4);
	ALBEDO = mix(vec3(0.018, 0.022, 0.025), vec3(0.62, 0.60, 0.55), frame);
	ROUGHNESS = mix(0.075, 0.52, frame);
	SPECULAR = mix(0.62, 0.34, frame);
	// Float glass bows a little between the spacers.
	NORMAL = normalize(NORMAL + (TANGENT * (UV.x - 0.5) + BINORMAL * (UV.y - 0.5)) * 0.013 * (1.0 - frame));
	EMISSION = interior * lit_energy * (1.0 - glare) * (1.0 - frame);
}
