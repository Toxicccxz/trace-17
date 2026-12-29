shader_type spatial;
render_mode diffuse_burley;
// Running bond laid in metres from the wall UVs. Every brick has its own
// colour, face tilt, chipped arris and kiln flash, so no scan repeats across
// the elevation. `loose` colours whole boxes: soldier courses, quoins, sills.
uniform vec2 unit = vec2(0.2675, 0.0785);
uniform float joint = 0.0100;
uniform vec4 clay_a : source_color = vec4(0.585, 0.472, 0.362, 1.0);
uniform vec4 clay_b : source_color = vec4(0.452, 0.338, 0.254, 1.0);
uniform vec4 clay_c : source_color = vec4(0.522, 0.452, 0.378, 1.0);
uniform vec4 clay_d : source_color = vec4(0.318, 0.246, 0.202, 1.0);
uniform vec4 mortar : source_color = vec4(0.565, 0.538, 0.482, 1.0);
uniform vec3 share = vec3(0.38, 0.68, 0.90);
uniform bool loose = false;
uniform bool paver = false;
uniform float damp = 0.32;
uniform float chalk = 0.30;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
varying float lot;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lot = COLOR.r;
}

vec4 hash42(vec2 p) {
	vec4 q = fract(p.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

void fragment() {
	vec2 m = UV;
	float px = max(max(fwidth(m.x), fwidth(m.y)), 0.0002);
	vec3 up_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	bool level = abs(up_n.y) > 0.6;
	vec2 face = level ? at.xz : vec2(at.x * abs(up_n.z) + at.z * abs(up_n.x), -at.y);
	vec3 broad = texture(weather, face / 5.1 + vec2(0.31, 0.07)).rgb;
	vec3 mid = texture(weather, face.yx / 1.17 + 0.43).rgb;
	vec3 fine = texture(weather, m / 0.243 + 0.19).rgb;
	vec3 dust = texture(weather, m / 0.071).rgb;
	float row = floor(m.y / unit.y);
	float lane = hash42(vec2(row, 7.3)).x;
	float run = m.x / unit.x + 0.5 * mod(row, 2.0) + (lane - 0.5) * 0.09;
	vec2 id = vec2(floor(run), row);
	vec2 at_brick = vec2(fract(run), fract(m.y / unit.y)) * unit;
	if (loose) id = floor(vec2(lot * 4093.0, lot * 911.0));
	vec4 h = hash42(id + 11.0);
	vec4 g = hash42(id * 1.7 + 71.0);
	// Hand-laid joints: each arris wanders by a millimetre or two.
	vec2 wobble = (fine.rb - 0.5) * 0.0052 + (dust.rr - 0.5) * 0.0022;
	vec2 low = at_brick - joint * 0.5 - (h.xy - 0.5) * 0.0026 + wobble;
	vec2 high = unit - at_brick - joint * 0.5 - (g.xy - 0.5) * 0.0026 - wobble;
	float edge = min(min(low.x, high.x), min(low.y, high.y));
	// Knocked corners.
	float chip = step(0.80, g.z) * smoothstep(0.54, 0.80, fine.r) * 0.006;
	float body = smoothstep(-0.0007 - px * 0.6, 0.0013 + px * 0.6, edge - chip);
	float crisp = 1.0 - smoothstep(0.013, 0.038, px);
	body = loose ? 1.0 : mix(0.845, body, crisp);
	float single = 1.0 - smoothstep(0.030, 0.12, px);

	vec3 clay = h.z < share.x ? clay_a.rgb : (h.z < share.y ? clay_b.rgb : (h.z < share.z ? clay_c.rgb : clay_d.rgb));
	vec3 mean = clay_a.rgb * share.x + clay_b.rgb * (share.y - share.x) + clay_c.rgb * (share.z - share.y) + clay_d.rgb * (1.0 - share.z);
	// Kilns were sorted before delivery: the blend stays within one family.
	clay = mix(mean, clay, paver ? 0.62 : 0.56);
	clay *= 0.89 + 0.22 * h.w;
	clay = mix(clay, clay * vec3(1.10, 0.98, 0.86), g.w * 0.7);
	// Kiln flash darkens one end, sand face lifts in blotches.
	float along = clamp(at_brick.x / unit.x, 0.0, 1.0);
	float flash = step(0.76, g.x) * smoothstep(0.35, 1.0, g.y > 0.5 ? along : 1.0 - along);
	if (!loose) clay *= 1.0 - 0.24 * flash;
	clay *= 0.80 + 0.40 * fine.r;
	clay *= 0.88 + 0.24 * dust.r;
	clay *= 1.0 - 0.45 * smoothstep(0.22, 0.9, fine.g);
	clay = mix(mean, clay, single);
	vec3 bed = mortar.rgb * (0.74 + 0.40 * mid.r) * (0.86 + 0.28 * dust.r);
	vec3 color = mix(bed, clay, body);
	// Weather: runs, tide mark at grade, salts bleeding out of the joints.
	float vertical = level ? 0.0 : 1.0;
	float streak = texture(weather, face / vec2(1.9, 4.6)).b * vertical;
	float rise = vertical * damp * (1.0 - smoothstep(0.05, 0.95, at.y + (broad.r - 0.5) * 0.9));
	float salt = vertical * chalk * smoothstep(0.55, 0.78, broad.r * 0.6 + mid.r * 0.4) * (0.35 + 0.65 * (1.0 - body)) * (0.4 + 0.6 * dust.r);
	color *= 0.90 + 0.24 * broad.r;
	color *= 1.0 - 0.24 * streak;
	color *= 1.0 - rise * vec3(0.72, 0.76, 0.84);
	color = mix(color, vec3(0.62, 0.60, 0.56), salt * 0.52);
	if (paver) color *= mix(vec3(1.0), vec3(0.58, 0.54, 0.47), smoothstep(0.50, 0.72, broad.r));
	ALBEDO = color;
	float cut = (1.0 - body) * crisp * (loose ? 0.0 : 1.0);
	ROUGHNESS = clamp(0.80 + 0.16 * dust.r + 0.08 * cut - 0.12 * rise - 0.10 * h.y, 0.55, 1.0);
	SPECULAR = 0.30;
	AO = 1.0 - 0.52 * cut;
	AO_LIGHT_AFFECT = 0.42;
	// Rounded arris, recessed joint and a slightly tipped face per brick.
	vec2 slope = vec2(0.0);
	if (!loose) {
		float w = 0.0052;
		slope = vec2((1.0 - smoothstep(-0.002, w, high.x)) - (1.0 - smoothstep(-0.002, w, low.x)),
				(1.0 - smoothstep(-0.002, w, high.y)) - (1.0 - smoothstep(-0.002, w, low.y)));
		slope *= 0.95 * crisp;
		slope += (h.xy - 0.5) * 0.085 * single * body;
	}
	vec3 rough_n = texture(grain, m / 0.37).xyz * 2.0 - 1.0;
	slope += rough_n.xy * 0.42 * (1.0 - smoothstep(0.002, 0.012, px));
	slope += (dust.rg - vec2(0.5, 0.12)) * 0.16 * (1.0 - smoothstep(0.001, 0.006, px));
	NORMAL = normalize(NORMAL + TANGENT * slope.x + BINORMAL * slope.y);
}
