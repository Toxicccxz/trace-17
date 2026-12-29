shader_type spatial;
// 330 mm glazed ceramic tile, common in houses of this age. Every tile has its
// own cloud pattern, tone and slight tilt. The grout is uneven and collects dirt.
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D body : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glaze : source_color = vec3(0.66, 0.60, 0.50);
uniform vec3 grout : source_color = vec3(0.47, 0.42, 0.35);
uniform float tile = 0.333;
uniform float joint = 0.0062;
uniform float variety = 0.12;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

void fragment() {
	vec2 p = at.xz + vec2(0.071, 0.118);
	vec2 cell = floor(p / tile);
	vec3 r = hash(cell + 41.0);
	vec3 q = hash(cell.yx + 173.0);
	vec2 f = p - (cell + 0.5) * tile;
	// Hand set: each tile is shifted and turned by a fraction of a millimetre.
	f += (q.xy - 0.5) * 0.0016 + vec2(-f.y, f.x) * (q.z - 0.5) * 0.006;
	vec2 edge = tile * 0.5 - joint * 0.5 - abs(f);
	float px = max(length(fwidth(p)), 0.0002);
	vec3 fine = texture(weather, p / 0.53 + 0.19).rgb;
	float ragged = (fine.r - 0.5) * 0.0014;
	float inside = min(edge.x, edge.y) + ragged;
	float cover = smoothstep(-px * 0.7, px * 0.7 + 0.0004, inside);

	float turn = floor(r.x * 4.0) * PI * 0.5;
	vec2 uv = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * f + r.yz * 19.0;
	vec3 cloud = texture(weather, uv / 0.71).rgb;
	float veil = texture(weather, uv / 0.21 + 0.5).r;
	vec3 scan = textureGrad(body, uv / 0.9, dFdx(p) / 0.9, dFdy(p) / 0.9).rgb;
	float mean = dot(textureLod(body, uv, 11.0).rgb, vec3(0.333));
	float grain = clamp(dot(scan, vec3(0.333)) / max(mean, 0.01), 0.4, 1.7);
	vec3 color = glaze * (1.0 + variety * (r.y - 0.5));
	color *= mix(vec3(1.05, 1.03, 1.0), vec3(0.80, 0.75, 0.67), smoothstep(0.30, 0.72, cloud.r));
	color *= 0.90 + 0.20 * veil;
	color *= mix(1.0, grain, 0.32);
	color *= 1.0 - 0.10 * (1.0 - smoothstep(0.0, 0.020, inside));

	vec3 broad = texture(weather, p / 3.3).rgb;
	float dirt = clamp((0.56 - broad.r) * 2.0, 0.0, 1.0);
	vec3 mortar = grout * (0.66 + 0.55 * fine.r) * (1.0 - 0.42 * dirt);
	color *= 1.0 - 0.10 * dirt - 0.10 * smoothstep(0.15, 0.8, fine.g);
	ALBEDO = mix(mortar, color, cover);

	float lip = 1.0 - smoothstep(0.0, 0.0034, max(inside, 0.0));
	vec2 slope = vec2(edge.x < edge.y ? sign(f.x) : 0.0, edge.x < edge.y ? 0.0 : sign(f.y)) * lip * 0.55;
	slope += (q.xy - 0.5) * 0.011;
	slope += (vec2(veil, cloud.g) - vec2(0.5, 0.1)) * 0.020;
	slope = mix((fine.rg - vec2(0.5, 0.1)) * 0.4, slope, cover);
	slope *= 1.0 - smoothstep(0.004, 0.018, px) * 0.7;
	vec3 base = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	if (base.y > 0.5) NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(slope.x, 1.0, slope.y));
	float film = 0.31 + 0.22 * dirt + (fine.r - 0.5) * 0.20 + 0.15 * smoothstep(0.12, 0.7, fine.g) + (r.z - 0.5) * 0.06;
	ROUGHNESS = clamp(mix(0.94, film, cover), 0.18, 1.0);
	SPECULAR = 0.45;
	AO = mix(0.55, 1.0, cover);
	AO_LIGHT_AFFECT = 0.5;
}
