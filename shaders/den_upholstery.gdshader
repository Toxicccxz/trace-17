shader_type spatial;

// The source is an object atlas. Mirror a seam-free patch from the reverse
// panel to retain the scanned grain without projecting its stitching or legs.
// Creases, rubbed edges and handling marks are placed in world metres.
uniform sampler2D leather : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 caramel : source_color = vec3(0.600, 0.450, 0.316);
uniform float wear = 1.0;
uniform bool drinks = false;
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float cell_hash(ivec2 c) {
	uint n = uint(c.x) * 1597334677u ^ uint(c.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2654435769u;
	return float((n ^ (n >> 13u)) & 65535u) / 65535.0;
}

float value(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x),
			mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

// Height of the pulled hide in millimetres: broad slack, then fine wrinkle
// lines that gather in patches and along the seams.
float hide(vec2 p, float seam) {
	vec2 q = p + 0.030 * vec2(value(p * 7.0), value(p * 7.0 + 7.3));
	float slack = value(q * vec2(9.0, 14.0)) * 2.4 + value(q * vec2(27.0, 21.0) + 4.4) * 0.7;
	float patchy = smoothstep(0.42, 0.78, value(p * 5.3 + 2.7) * 0.72 + seam * 0.5);
	float r1 = 1.0 - abs(value(q * vec2(24.0, 58.0) + 3.1) * 2.0 - 1.0);
	float r2 = 1.0 - abs(value(q.yx * vec2(71.0, 53.0) + 9.7) * 2.0 - 1.0);
	return slack - patchy * (0.62 * pow(r1, 7.0) + 0.30 * pow(r2, 6.0));
}

void fragment() {
	// Positions are in panel metres. The two dark wells have actual liners
	// and floors below this opening, so their rims show parallax at eye level.
	float lip = 1.0;
	if (drinks && UV2.x > 0.0) {
		float radius = length(vec2(UV.x, abs(UV.y - 0.214) - 0.081));
		if (radius < 0.050) { discard; }
		lip = smoothstep(0.050, 0.066, radius);
	}
	vec2 p = UV + UV2.x * vec2(0.24, 0.73);
	vec2 cell = fract(p * vec2(4.2, 1.67));
	vec2 patch_uv = vec2(0.472, 0.606) + abs(cell - 0.5) * vec2(0.206, 0.632);
	vec3 texel = texture(leather, patch_uv).rgb;
	vec2 grain = texture(relief, patch_uv).rg * 2.0 - 1.0;
	grain *= sign(cell - 0.5);
	float polish = texture(arm, patch_uv).g;
	float detail = clamp((texel.r - 0.021) * 5.1, -0.094, 0.11);
	float edge = abs(UV2.x);
	float foot = max(length(fwidth(p)), 0.0001);
	float width = max(fwidth(edge), 0.0002);
	float thread = 1.0 - smoothstep(0.00032, 0.0006 + width, abs(edge - 0.0057));
	thread *= (1.0 - smoothstep(0.00048, 0.0028, width)) *
			smoothstep(-0.65, -0.22, cos(UV2.y * 1172.0));
	float crease = (1.0 - smoothstep(0.0002, 0.0022 + width, edge)) *
			(1.0 - smoothstep(0.001, 0.006, width));
	float near = 1.0 - smoothstep(0.002, 0.009, foot);
	float seam = 1.0 - smoothstep(0.005, 0.055, edge);
	float f0 = hide(p, seam);
	const float e = 0.0016;
	vec2 slope = vec2(f0 - hide(p + vec2(e, 0.0), seam), f0 - hide(p + vec2(0.0, e), seam)) * 0.001 / e;
	float groove = clamp(-(f0 - value((p + 0.02) * vec2(9.0, 14.0)) * 2.4 - 0.35) * 0.55, 0.0, 1.0) * near;
	// Wear gathers where arms, legs and hands rest.
	vec3 broad = texture(weather, at.xz / 1.9 + at.y * vec2(0.31, 0.17)).rgb;
	vec3 mid = texture(weather, vec2(at.x + at.z, at.y + at.z * 0.4) / 0.62).rgb;
	float up = smoothstep(0.15, 0.92, facing.y);
	float hand = clamp(up * (0.55 + 0.9 * (broad.r - 0.42)) + 0.35 * (0.52 - mid.r), 0.0, 1.0) * wear;
	float rub = clamp((mid.g - 0.12) * 1.3, 0.0, 1.0) * (0.35 + 0.65 * up) * wear;
	vec3 dye = caramel * (1.0 + detail) * (1.0 - 0.45 * crease + 0.24 * thread) * mix(0.55, 1.0, lip);
	dye *= 1.0 - 0.10 * groove;
	dye *= mix(vec3(1.0), vec3(0.70, 0.655, 0.62), hand * 0.72);
	dye = mix(dye, dye * 0.72 + vec3(0.055, 0.048, 0.042), rub * 0.55);
	dye *= 0.90 + 0.22 * broad.r;
	dye *= mix(vec3(0.60, 0.58, 0.57), vec3(1.0), smoothstep(-2.18, -2.03, at.y));
	ALBEDO = dye * COLOR.rgb;
	ROUGHNESS = clamp(0.34 + polish * 0.52 + 0.05 * crease - 0.13 * hand + 0.16 * (mid.r - 0.5), 0.33, 0.78);
	SPECULAR = 0.36;
	NORMAL_MAP = normalize(vec3(grain * 0.36 + slope * vec2(1.0, -1.0) * mix(0.35, 1.0, near), 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
