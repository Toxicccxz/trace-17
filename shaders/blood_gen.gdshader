shader_type canvas_item;
render_mode blend_disabled, unshaded;
// 程序化法医痕迹贴花生成器（渲染到纹理，再用于 Decal）
// kind: 0 血泊  1 甩溅  2 鞋印  3 擦拭痕  4 滴落痕
// mode: 0 albedo(+alpha)  1 法线  2 ORM

uniform int kind = 0;
uniform int mode = 0;
uniform float seed = 1.0;
uniform float flip = 0.0;
uniform float texel = 0.004;
uniform float intensity = 1.0;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(mod(p, 65536.0) + 32768.0)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

float h1(float n) {
	return hash(vec2(n * 17.0 + seed * 131.0, seed * 7.0 - n));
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
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.1 + vec2(3.7, 9.1);
		a *= 0.5;
	}
	return v;
}

// 返回 (覆盖, 湿润度, 高度)
vec3 field(vec2 p) {
	vec2 so = vec2(seed * 3.1, seed * 1.7);
	if (kind == 0) {
		vec2 q = p * vec2(1.0, 1.18);
		float d = length(q);
		// 液体受表面张力约束，边缘是圆滑的瓣形，只留极细的毛边。
		float th = atan(q.y, q.x);
		float r = 0.60 + 0.085 * sin(2.0 * th + seed) + 0.060 * sin(3.0 * th + seed * 2.3)
				+ 0.032 * sin(5.0 * th + seed * 4.1) + 0.016 * sin(9.0 * th + seed * 1.7)
				+ (fbm(q * 9.0 + so) - 0.5) * 0.022;
		float sd = r - d;
		// 外溢小滴
		for (int i = 0; i < 14; i++) {
			float fi = float(i);
			float ang = h1(fi) * 6.2831;
			float rr = 0.62 + h1(fi + 30.0) * 0.3;
			vec2 c = vec2(cos(ang), sin(ang)) * rr;
			float rad = 0.012 + pow(h1(fi + 60.0), 2.0) * 0.05;
			sd = max(sd, rad - length(p - c));
		}
		float cov = smoothstep(0.0, 0.012, sd);
		float wet = smoothstep(0.03, 0.22, sd);
		float hgt = smoothstep(0.0, 0.03, sd) * 0.7 + smoothstep(0.03, 0.3, sd) * 0.3;
		return vec3(cov, wet, hgt);
	} else if (kind == 1) {
		float cov = 0.0;
		vec2 o = vec2(-1.35, 0.25);
		for (int i = 0; i < 110; i++) {
			float fi = float(i);
			float ang = (h1(fi) - 0.5) * 1.1 + 0.15;
			float dist = 0.35 + h1(fi + 200.0) * 2.0;
			vec2 dir = vec2(cos(ang), sin(ang));
			vec2 c = o + dir * dist;
			float r = 0.004 + pow(h1(fi + 400.0), 3.0) * 0.03;
			float el = 1.0 + dist * 0.9;
			vec2 lp = p - c;
			vec2 loc = vec2(dot(lp, dir), dot(lp, vec2(-dir.y, dir.x)));
			float d = length(loc / vec2(r * el, r));
			cov = max(cov, smoothstep(1.0, 0.8, d));
			// 尾迹
			vec2 lp2 = lp - dir * r * el * 1.9;
			vec2 loc2 = vec2(dot(lp2, dir), dot(lp2, vec2(-dir.y, dir.x)));
			cov = max(cov, smoothstep(1.0, 0.75, length(loc2 / vec2(r * el * 0.9, r * 0.35))));
		}
		return vec3(cov, 0.25 * cov, cov * 0.3);
	} else if (kind == 2) {
		vec2 q = p;
		if (flip > 0.5) {
			q.x = -q.x;
		}
		q.x += q.y * 0.08;
		float fore = length((q - vec2(0.0, -0.3)) / vec2(0.36, 0.55));
		float heel = length((q - vec2(0.04, 0.6)) / vec2(0.28, 0.3));
		float arch = length((q - vec2(0.1, 0.22)) / vec2(0.2, 0.4));
		float shape = smoothstep(1.0, 0.9, min(min(fore, heel), arch));
		float tread = smoothstep(0.35, 0.55, abs(sin(q.y * 26.0 + sin(q.x * 12.0) * 1.2)));
		float patch = smoothstep(0.38, 0.6, fbm(q * 3.0 + so));
		float cov = shape * tread * patch * intensity;
		return vec3(cov, 0.05, cov * 0.2);
	} else if (kind == 3) {
		float w = 0.35 * (1.0 - (p.x + 1.0) * 0.2) + (fbm(vec2(p.x * 2.0, seed)) - 0.5) * 0.25;
		float inside = smoothstep(w, w - 0.05, abs(p.y + (fbm(vec2(p.x, seed + 3.0)) - 0.5) * 0.3));
		float streak = 0.55 + 0.45 * sin(p.y * 70.0 + fbm(p * vec2(1.0, 8.0) + so) * 6.0);
		float fade = smoothstep(1.0, -0.6, p.x) * smoothstep(-1.0, -0.85, p.x);
		float cov = inside * streak * fade;
		return vec3(cov, 0.15 * cov, cov * 0.15);
	} else {
		float cov = 0.0;
		for (int i = 0; i < 9; i++) {
			float fi = float(i);
			vec2 c = vec2(-0.85 + fi * 0.21, sin(fi * 0.9 + seed) * 0.12);
			float r = 0.03 + h1(fi) * 0.035;
			float ang = atan(p.y - c.y, p.x - c.x);
			float scal = 1.0 + 0.18 * sin(ang * 9.0 + fi);
			cov = max(cov, smoothstep(1.0, 0.85, length(p - c) / (r * scal)));
		}
		return vec3(cov, 0.4 * cov, cov * 0.6);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 f = field(p);
	if (mode == 0) {
		vec3 wet_c = vec3(0.17, 0.012, 0.010);
		vec3 dry_c = vec3(0.19, 0.030, 0.017);
		vec3 thin_c = vec3(0.42, 0.045, 0.035);
		vec3 col = mix(dry_c, wet_c, f.y);
		col = mix(thin_c, col, smoothstep(0.0, 0.6, f.x));
		col *= 0.85 + 0.3 * fbm(p * 6.0 + seed);
		float a = clamp(f.x * (kind == 2 ? 0.85 : 1.0), 0.0, 1.0);
		COLOR = vec4(col, a);
	} else if (mode == 1) {
		float e = texel * 2.0;
		float hx = field(p + vec2(e, 0.0)).z - field(p - vec2(e, 0.0)).z;
		float hy = field(p + vec2(0.0, e)).z - field(p - vec2(0.0, e)).z;
		float s = kind == 0 ? 2.5 : 1.2;
		vec3 n = normalize(vec3(-hx * s, hy * s, 1.0));
		COLOR = vec4(n * 0.5 + 0.5, 1.0);
	} else {
		// 约一个半小时后，积血表面已经结膜：中心仍有光泽，但不再像镜面。
		float rough = mix(0.66, 0.33, f.y) + 0.14 * (fbm(p * 5.0 + seed) - 0.5);
		COLOR = vec4(1.0, rough, 0.0, 1.0);
	}
}
