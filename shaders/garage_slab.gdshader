shader_type spatial;
// Trowelled garage slab. Oil, tyre marks, dried salt, wandering cracks and
// the damp strip by the doors are placed in world metres over the scan.
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.560, 0.553, 0.525);
varying vec3 at;

const int SPOTS = 12;
// x, z, radius, strength
const vec4 OIL[SPOTS] = {
	vec4( 0.30, 12.55, 0.30, 1.0), vec4( 0.53, 12.86, 0.12, 0.8), vec4( 0.10, 12.18, 0.10, 0.9),
	vec4(-2.08, 9.62, 0.27, 0.9), vec4(-2.32, 9.98, 0.11, 0.8), vec4(-1.86, 12.98, 0.17, 0.55),
	vec4(-0.98, 9.36, 0.13, 0.50), vec4(-0.72, 10.02, 0.09, 0.75), vec4(-1.62, 8.63, 0.14, 0.6),
	vec4(-2.93, 11.72, 0.17, 0.75), vec4(-0.96, 11.35, 0.15, 0.85), vec4( 1.22, 13.18, 0.10, 0.6)};

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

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

float fbm(vec2 p) { return value(p) * 0.52 + value(p * 2.1 + 5.3) * 0.28 + value(p * 4.3 + 1.7) * 0.20; }

// Distance to a crack running mostly along v, wandering in u.
float crack(float u, float v, float seed) {
	float path = (fbm(vec2(v * 1.7, seed)) - 0.5) * 0.62 + (value(vec2(v * 13.0, seed + 4.0)) - 0.5) * 0.045;
	return abs(u - path);
}

void fragment() {
	vec2 p = at.xz;
	bool top = (mat3(INV_VIEW_MATRIX) * NORMAL).y > 0.7;
	vec3 broad = texture(weather, p / 3.7 + 0.13).rgb;
	vec3 mid = texture(weather, p.yx / 1.21 + 0.4).rgb;
	vec3 fine = texture(weather, p / 0.41).rgb;
	vec2 uv = p / 2.66;
	vec2 other = vec2(-uv.y, uv.x) * 0.79 + 0.37;
	float k = smoothstep(0.40, 0.60, mid.r);
	vec3 a = mix(texture(diffuse_map, uv).rgb, texture(diffuse_map, other).rgb, k);
	vec3 r = mix(texture(arm_map, uv).rgb, texture(arm_map, other).rgb, k);
	vec3 nm = texture(normal_map, uv).rgb;
	// Keep only the pores and tone shifts of the broomed scan on a trowelled floor.
	vec3 mean = textureLod(diffuse_map, uv, 11.0).rgb;
	vec3 color = tint * mix(vec3(1.0), vec3(dot(a, vec3(0.333)) / max(dot(mean, vec3(0.333)), 0.01)), 0.34);
	float rough = r.g * 0.92 + 0.05;
	if (top) {
		// Overlapping steel trowel arcs left from finishing.
		vec2 q = p + vec2(fbm(p * 0.8), fbm(p * 0.8 + 9.0)) * 0.5;
		float arcs = 0.5 + 0.5 * sin(length(fract(q / 1.3) - vec2(0.5, 1.2)) * 74.0);
		color *= 0.97 + 0.055 * arcs * value(p * 1.1);
		color *= 1.0 - 0.50 * clamp((0.58 - broad.r) * 2.1 + (0.5 - mid.r) * 0.6, -0.25, 0.9);
		// Rubber on the four wheel lines, darkest where the tyres turn in.
		float track = 0.0;
		float rim = 0.0;
		for (int i = 0; i < 4; i++) {
			float c = (i < 2 ? -2.13 : 0.32) + (i % 2 == 0 ? -0.735 : 0.735);
			float drift = (value(vec2(p.y * 0.55, float(i) * 3.1)) - 0.5) * 0.13;
			for (int j = 0; j < 2; j++) {
				float w = abs(p.x - c - drift * (1.0 + float(j) * 1.6) - float(j) * (float(i % 2) - 0.5) * 0.62);
				float t = (1.0 - smoothstep(0.075, 0.105, w));
				float lugs = 0.62 + 0.38 * smoothstep(-0.2, 0.3, sin(p.y * 196.0 + sign(p.x - c) * 2.1) * sin((p.x - c) * 150.0));
				track = max(track, t * lugs * (0.75 - 0.35 * float(j)) * smoothstep(0.32, 0.62, fbm(p * vec2(3.0, 0.9) + float(j) * 7.0)));
				rim = max(rim, (1.0 - smoothstep(0.0, 0.034, abs(w - 0.125))));
			}
		}
		track *= smoothstep(8.8, 10.4, p.y) * (0.55 + 0.45 * smoothstep(11.4, 13.6, p.y));
		color *= 1.0 - 0.64 * track;
		rough -= 0.10 * track;
		// Road salt dries as pale fringes beside the wheel lines and along walls.
		float crust = smoothstep(0.52, 0.74, fbm(p * 5.5 + 3.0)) * (0.5 + 0.5 * fine.r);
		float wall = max(1.0 - smoothstep(0.0, 0.34, p.y - 8.02), 1.0 - smoothstep(0.0, 0.32, p.x + 3.16));
		wall = max(wall, 1.0 - smoothstep(0.0, 0.24, 1.46 - p.x));
		float salt = crust * clamp(rim * smoothstep(9.0, 12.0, p.y) * 0.75 + wall * 0.95, 0.0, 1.0);
		float bloom = smoothstep(0.60, 0.84, fbm(p * 1.3 + 21.0)) * smoothstep(0.42, 0.66, value(p * 17.0)) * 0.35;
		salt = clamp(salt + bloom, 0.0, 0.9);
		// Meltwater tide lines and the damp strip blown in under the doors.
		float reach = p.y - 13.34 + (fbm(vec2(p.x * 2.3, 4.0)) - 0.5) * 0.62;
		float damp = smoothstep(-0.06, 0.05, reach);
		float tide = 1.0 - smoothstep(0.0, 0.025, abs(reach + 0.045));
		color *= 1.0 - 0.36 * damp;
		rough = mix(rough, 0.36, damp * 0.6);
		salt = max(salt * (1.0 - damp), tide * 0.42 * fine.r * 1.6);
		color = mix(color, vec3(0.60, 0.595, 0.565), salt * 0.62);
		rough = mix(rough, 0.95, salt);
		// Old engine oil: soaked halo, black centre and satellite drips.
		float halo = 0.0;
		float core = 0.0;
		for (int i = 0; i < SPOTS; i++) {
			vec2 d = p - OIL[i].xy;
			float s = OIL[i].z;
			float l = length(d * vec2(1.0, 0.84)) + (fbm(p * 6.0 + float(i)) - 0.5) * s * 1.1;
			halo = max(halo, (1.0 - smoothstep(s * 0.55, s * 1.45, l)) * OIL[i].w);
			core = max(core, (1.0 - smoothstep(s * 0.22, s * 0.52, l)) * OIL[i].w);
			ivec2 c = ivec2(floor(d / 0.055));
			vec2 g = (fract(d / 0.055) - 0.5) * 0.055;
			float h = cell_hash(c + i * 31);
			float drop = 1.0 - smoothstep(0.004, 0.007, length(g) + (h - 0.86) * 0.02);
			core = max(core, drop * step(0.86, h) * (1.0 - smoothstep(s * 1.2, s * 2.7, length(d))) * OIL[i].w * 0.85);
		}
		color *= mix(vec3(1.0), vec3(0.50, 0.455, 0.40), halo * 0.85);
		color = mix(color, vec3(0.018, 0.016, 0.014), core * 0.86);
		rough = mix(rough, 0.32, core * 0.8);
		// Shrinkage cracks start at the drain and at the slab corners.
		float foot = max(length(fwidth(p)), 0.0004);
		float l1 = crack(p.x + 1.02, p.y, 2.0) + smoothstep(11.9, 12.4, p.y) * 0.4;
		float l2 = crack(p.y - 11.72, p.x, 17.0) + smoothstep(-0.5, 0.0, p.x) * 0.4;
		float l3 = crack(p.x - 0.62 + (p.y - 13.0) * 0.8, p.y, 33.0) + (1.0 - step(12.15, p.y));
		float gap = min(l1, min(l2, l3));
		float width = 0.0011 + 0.0016 * value(p * 9.0);
		float line = (1.0 - smoothstep(width, width + foot * 1.2, gap)) * clamp(width * 2.6 / foot, 0.25, 1.0);
		float shoulder = 1.0 - smoothstep(0.0, 0.030, gap);
		color *= 1.0 - 0.80 * line;
		color *= 1.0 - 0.17 * shoulder;
		float hair = smoothstep(0.14, 0.75, mid.g);
		color *= 1.0 - 0.30 * hair;
		color *= 0.93 + 0.15 * fine.r;
		// Sand and grit.
		float grit = step(0.975, cell_hash(ivec2(floor(p / 0.006)))) * smoothstep(0.38, 0.7, broad.r) * (1.0 - smoothstep(0.002, 0.006, foot));
		color = mix(color, vec3(0.16, 0.13, 0.10), grit * 0.6);
	}
	ALBEDO = color;
	ROUGHNESS = clamp(rough + (fine.r - 0.5) * 0.12, 0.24, 1.0);
	SPECULAR = 0.42;
	NORMAL_MAP = vec3(nm.xy + (fine.rg - vec2(0.5, 0.1)) * 0.05, 1.0);
	NORMAL_MAP_DEPTH = 0.26;
	AO = r.r;
	AO_LIGHT_AFFECT = 0.35;
}
