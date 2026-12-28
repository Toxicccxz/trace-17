shader_type spatial;
// 远景郊区地面：延续同样的街道网格（东西向每 100 m、南北向每 300 m），
// 程序化屋顶、树冠、草坪，以及路灯与窗户的暖色光点。只在建模区域之外可见。

uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float light_energy = 1.5;

varying vec3 wp;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(mod(p, 65536.0) + 32768.0)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float sz = p.y - 22.0;
	float zr = abs(fract(sz / 100.0 + 0.5) - 0.5) * 100.0;
	float sx = p.x - 150.0;
	float xr = abs(fract(sx / 300.0 + 0.5) - 0.5) * 300.0;
	float road = 1.0 - smoothstep(3.5, 4.2, min(zr, xr));
	float walk = (1.0 - smoothstep(6.4, 6.6, zr)) * smoothstep(4.9, 5.1, zr);

	// 地块：沿东西街道两侧，每 20 m 一户
	float side = sign(fract(sz / 100.0 + 0.5) - 0.5);
	vec2 lot = vec2(floor(p.x / 20.0), floor(sz / 100.0 + 0.5) * 2.0 + side);
	float hr = hash(lot);
	float hr2 = hash(lot + 11.0);
	float lx = fract(p.x / 20.0) * 20.0;
	float depth = zr;
	float house = step(14.0, depth) * step(depth, 24.0 + hr * 2.0) * step(3.0 + hr * 1.5, lx) * step(lx, 15.5 - hr2 * 1.5) * step(xr, 140.0);
	float ridge = 1.0 - smoothstep(0.0, 0.6, abs(depth - (19.0 + hr)));
	float drive = step(14.5 - hr2 * 1.5, lx) * step(lx, 18.0 - hr2 * 1.5) * step(6.5, depth) * step(depth, 18.0) * step(xr, 140.0);

	vec3 lawn = mix(texture(grass_alb, p / 31.0).rgb, vec3(0.42, 0.31, 0.17), 0.35) * vec3(0.92, 0.9, 0.78);
	lawn *= 0.62 + 0.45 * fbm(p * 0.012);
	float trees = smoothstep(0.42, 0.52, fbm(p * 0.11 + 3.0)) * (1.0 - road);
	vec3 tree_c = mix(vec3(0.25, 0.12, 0.05), vec3(0.32, 0.25, 0.1), fbm(p * 0.2)) * (0.55 + 0.6 * fbm(p * 0.9));

	vec3 col = lawn;
	col = mix(col, vec3(0.3, 0.29, 0.28), drive * 0.6);
	col = mix(col, vec3(0.42, 0.41, 0.4), walk * 0.5);
	vec3 roof_c = mix(vec3(0.13, 0.13, 0.14), vec3(0.22, 0.19, 0.17), hr2) * (0.8 + 0.3 * ridge);
	col = mix(col, roof_c, house);
	col = mix(col, tree_c, trees * (1.0 - house * 0.6));
	col = mix(col, vec3(0.1, 0.1, 0.11), road);

	// 路灯：路边每 44 m
	vec2 lamp_cell = vec2(floor(p.x / 44.0), floor(sz / 100.0 + 0.5));
	vec2 lamp_p = vec2((lamp_cell.x + 0.5) * 44.0, lamp_cell.y * 100.0 + 22.0 + (mod(lamp_cell.x, 2.0) < 1.0 ? 4.1 : -4.1));
	float lamp = 1.0 - smoothstep(0.0, 0.9, length(p - lamp_p));
	lamp *= step(xr, 145.0);
	// 窗户
	float win = house * step(0.55, hash(lot + 5.0)) * (1.0 - smoothstep(0.0, 0.35, abs(depth - (14.3 + hr * 0.2)))) * step(0.5, fract(lx * 0.7));
	vec3 em = vec3(1.0, 0.72, 0.42) * (lamp * 1.6 + win * 0.6);

	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	EMISSION = em * light_energy;
}
