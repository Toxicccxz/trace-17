shader_type spatial;
render_mode diffuse_burley;
// Three-tab asphalt shingles, 143 mm to the weather. Laid in metres from the
// slope UVs: x follows the eave, y runs down the fall. COLOR carries the blend.
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lap : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D response : filter_linear_mipmap_anisotropic;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 site;
varying vec3 blend;

void vertex() {
	site = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	blend = COLOR.rgb;
}

vec4 hash42(vec2 p) {
	vec4 q = fract(p.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

void fragment() {
	const float COURSE = 0.143;
	const float TAB = 0.305;
	float px = max(max(fwidth(UV.x), fwidth(UV.y)), 0.0002);
	vec3 broad = texture(weather, UV / 3.7 + 0.13).rgb;
	vec3 mid = texture(weather, UV.yx / 0.9).rgb;
	vec3 fine = texture(weather, UV / 0.21).rgb;
	float ragged = (fine.r - 0.5) * 0.006;
	float row = floor(UV.y / COURSE);
	vec4 course = hash42(vec2(row, 3.1));
	float run = UV.x / TAB + 0.5 * mod(row, 2.0) + course.x * 0.11;
	vec4 h = hash42(vec2(floor(run), row));
	float x = abs(fract(run) - 0.5) * TAB;
	float y = fract((UV.y + ragged) / COURSE) * COURSE;
	float keep = 1.0 - smoothstep(0.010, 0.040, px);
	float tabs = 1.0 - smoothstep(0.05, 0.19, px);
	float slot = smoothstep(TAB * 0.5 - 0.0052 - px, TAB * 0.5 - 0.0030, x) * keep;
	float butt = (1.0 - smoothstep(0.004, 0.017 + px, y)) * keep;
	float lip = smoothstep(COURSE - 0.008, COURSE - 0.002, y) * keep;
	float granule = hash42(floor(UV * 520.0)).x;
	granule = mix(0.5, granule, 1.0 - smoothstep(0.0012, 0.0042, px));
	vec3 mineral = blend * mix(1.0, 0.62 + 0.70 * h.x, tabs) * (0.80 + 0.40 * granule);
	mineral *= mix(vec3(1.0), vec3(1.10, 0.99, 0.88), (h.y - 0.3) * tabs * 0.8);
	mineral *= 0.80 + 0.36 * broad.r;
	mineral *= 0.90 + 0.20 * mid.r;
	// Bald patches where granules washed into the gutter, algae runs below.
	mineral = mix(mineral, vec3(0.055), smoothstep(0.62, 0.86, mid.r) * 0.34);
	float algae = texture(weather, UV / vec2(1.5, 5.3)).b;
	mineral *= 1.0 - 0.34 * algae;
	mineral *= 1.0 - 0.66 * max(slot, butt);
	mineral *= 1.0 + 0.18 * lip;
	ALBEDO = mineral * 0.40;
	ROUGHNESS = clamp(0.86 + 0.12 * granule - 0.08 * lip, 0.6, 1.0);
	SPECULAR = 0.33;
	AO = 1.0 - 0.55 * max(slot, butt);
	AO_LIGHT_AFFECT = 0.5;
	vec2 slope = vec2((h.z - 0.5) * 0.05, (h.w - 0.5) * 0.10) * tabs;
	slope.y += lip * 0.85 - butt * 0.30;
	slope += (vec2(granule, hash42(floor(UV * 520.0) + 9.0).y) - 0.5) * 0.44 * (1.0 - smoothstep(0.0012, 0.0042, px));
	NORMAL = normalize(NORMAL + TANGENT * slope.x + BINORMAL * slope.y);
}
