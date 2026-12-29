shader_type spatial;
// Taped, never painted gypsum board. UV is metres along the wall and up.
// Joint compound covers the sheet edges, screw heads and corners.
uniform sampler2D paper_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paper_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paper : source_color = vec3(0.735, 0.715, 0.660);
uniform vec3 mud : source_color = vec3(0.835, 0.820, 0.775);
uniform vec4 extents = vec4(0.0, 5.0, 0.0, 3.0); // u0 u1 v0 v1, taped corners
uniform vec2 course = vec2(1.22, 0.60);          // sheet width, first joint
uniform float splash = 1.0;                      // dirt near the floor
varying vec3 at;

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

float fbm(vec2 p) { return value(p) * 0.5 + value(p * 2.3 + 5.3) * 0.3 + value(p * 5.1 + 1.7) * 0.2; }

void fragment() {
	vec2 p = UV;
	vec3 broad = texture(weather, p / 3.1 + 0.27).rgb;
	vec3 mid = texture(weather, vec2(p.x, -p.y) / 1.47 + 0.11).rgb;
	vec3 fine = texture(weather, p / 0.39).rgb;
	float ragged = (fbm(p * 7.0) - 0.5) * 0.060 + (fbm(p * vec2(31.0, 23.0)) - 0.5) * 0.016;
	float row = floor((p.y - course.y) / course.x);
	float jy = p.y - course.y - row * course.x;
	float dy = min(jy, course.x - jy);
	float shift = cell_hash(ivec2(int(row), 5)) * 2.44;
	float jx = mod(p.x + shift, 2.44);
	float dx = min(jx, 2.44 - jx);
	vec4 e = vec4(p.x - extents.x, extents.y - p.x, p.y - extents.z, extents.w - p.y);
	float corner = min(min(e.x, e.y), e.w);
	float seam = min(dy + 0.012, dx - 0.018);
	float band = 1.0 - smoothstep(0.062, 0.092, min(seam, corner + 0.018) + ragged);
	float tape = 1.0 - smoothstep(0.024, 0.029, min(min(dy, dx), corner));
	// Fasteners follow the studs. A few have lifted the compound.
	vec2 grid = vec2(0.406, 0.407);
	ivec2 cell = ivec2(floor(p / grid));
	vec2 s = (fract(p / grid) - 0.5) * grid;
	s += (vec2(cell_hash(cell), cell_hash(cell + 91)) - 0.5) * vec2(0.012, 0.05);
	float l = length(s);
	float size = 0.012 + 0.014 * cell_hash(cell + 17);
	float dab = 1.0 - smoothstep(size, size + 0.012, length(s * vec2(1.0, 0.42 + 0.4 * cell_hash(cell + 7))) + ragged * 0.35);
	dab *= 0.25 + 0.65 * cell_hash(cell + 61);
	float popped = step(0.88, cell_hash(cell + 43));
	float foot = max(length(fwidth(p)), 0.0003);
	float ring = popped * (1.0 - smoothstep(0.0008, 0.0014 + foot, abs(l - 0.0062 - 0.002 * value(p * 300.0))));
	float head = popped * (1.0 - smoothstep(0.0032, 0.0040 + foot, l));
	float cover = clamp(max(band, dab), 0.0, 1.0);
	float knife = 0.5 + 0.5 * sin((dy < dx ? p.y : p.x) * 330.0 + fbm(p * 5.0) * 9.0);
	vec3 scan = texture(paper_map, p / 1.31).rgb;
	scan /= max(textureLod(paper_map, p, 11.0).rgb, vec3(0.02));
	vec3 color = mix(paper * mix(vec3(1.0), scan, 0.55), mud * (0.95 + 0.05 * knife) * mix(vec3(1.0), scan, 0.2), cover * (0.80 + 0.2 * value(p * 11.0)));
	color *= 1.0 - 0.045 * tape * band;
	// Settlement crack along part of the seams.
	float split = step(0.60, value(vec2(p.x * 0.7 + row * 9.0, 3.0))) * (1.0 - smoothstep(0.0006, 0.0010 + foot, abs(dy + (value(p * 60.0) - 0.5) * 0.004)));
	color *= 1.0 - 0.55 * split;
	color *= 1.0 - 0.60 * ring;
	color = mix(color, vec3(0.17, 0.10, 0.06), head * 0.8);
	color *= 1.0 - 0.36 * popped * dab * smoothstep(0.0, 0.05, -s.y) * step(abs(s.x), 0.004 + 0.003 * fine.r);
	// Smoke-grey dust, runs and a dirty lower third.
	color *= 1.0 - 0.21 * clamp((0.56 - broad.r) * 1.8 + (0.5 - mid.r) * 0.7, -0.25, 0.9);
	color *= 1.0 - texture(weather, p / vec2(2.3, -3.3)).b * vec3(0.15, 0.19, 0.23) * (0.4 + 0.6 * splash);
	float low = splash * (1.0 - smoothstep(0.15, 1.15, p.y + (fbm(p * 2.6) - 0.5) * 0.8));
	color *= mix(vec3(1.0), vec3(0.66, 0.63, 0.58), low * 0.8);
	float scuff = smoothstep(0.12, 0.7, mid.g) * (0.35 + 0.65 * low);
	color *= 1.0 - 0.42 * scuff;
	color *= 0.95 + 0.10 * fine.r;
	ALBEDO = color;
	ROUGHNESS = clamp(0.90 - 0.14 * cover + (fine.r - 0.5) * 0.10, 0.5, 1.0);
	SPECULAR = 0.26;
	vec2 bump = texture(paper_nor, p / 1.31).rg;
	NORMAL_MAP = vec3(mix(bump, vec2(0.5), 0.45 + 0.35 * cover) + (fine.rg - vec2(0.5, 0.1)) * 0.03, 1.0);
	NORMAL_MAP_DEPTH = 0.55;
}
