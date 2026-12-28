shader_type canvas_item;
render_mode blend_disabled, unshaded;
// 程序化树叶簇贴图（灰度 + alpha），着色时用顶点色/实例色染成秋叶色

uniform float seed = 1.0;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(mod(p, 65536.0) + 32768.0)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

void fragment() {
	vec2 uv = UV * 9.0 + seed * 13.0;
	float cov = 0.0;
	float shade = 0.0;
	for (int oy = -1; oy <= 1; oy++) {
		for (int ox = -1; ox <= 1; ox++) {
			vec2 cell = floor(uv) + vec2(float(ox), float(oy));
			for (int k = 0; k < 3; k++) {
				float fk = float(k);
				vec2 c = cell + vec2(hash(cell + fk * 17.1), hash(cell + fk * 31.7 + 5.0));
				float ang = hash(cell * 1.3 + fk * 7.7) * 6.2831;
				vec2 d = uv - c;
				d = vec2(cos(ang) * d.x - sin(ang) * d.y, sin(ang) * d.x + cos(ang) * d.y);
				float L = 0.32 + 0.2 * hash(cell + fk * 3.3);
				float x = d.x / L;
				float y = d.y / (L * 0.5);
				float s = 1.0 - (x * x + y * y * (1.0 + 0.7 * x));
				// 叶柄
				float stem = step(abs(d.y), 0.012) * step(-1.45, x) * step(x, -0.9);
				float leaf = max(smoothstep(0.0, 0.06, s), stem);
				if (leaf > cov) {
					cov = leaf;
					float vein = smoothstep(0.03, 0.0, abs(d.y)) * 0.25;
					shade = (0.62 + 0.38 * hash(cell + fk * 9.1)) * (1.0 - vein) * (0.85 + 0.15 * x);
				}
			}
		}
	}
	// 卡片外轮廓不规则（圆形 + 噪声），避免看出方形
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	float edge = 1.0 - smoothstep(0.55, 0.95, r + (hash(floor(UV * 23.0)) - 0.5) * 0.35);
	COLOR = vec4(vec3(shade), cov * edge);
}
