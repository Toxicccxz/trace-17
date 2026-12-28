shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled;
// 解析式大气壳：按视线穿过大气的长度与高度密度近似散射，晨昏线偏橙。

uniform vec3 sun_dir = vec3(1.0, 0.0, 0.0);
uniform float planet_r = 6.371;
uniform float atmo_r = 6.53;
uniform float intensity = 1.25;
uniform vec3 rayleigh : source_color = vec3(0.30, 0.55, 1.0);
uniform vec3 sunset : source_color = vec3(1.0, 0.42, 0.18);

varying vec3 world_p;

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 ro = CAMERA_POSITION_WORLD - c;
	vec3 rd = normalize(world_p - CAMERA_POSITION_WORLD);
	float b = dot(ro, rd);
	float h = b * b - (dot(ro, ro) - atmo_r * atmo_r);
	if (h < 0.0) {
		discard;
	}
	h = sqrt(h);
	float t0 = max(-b - h, 0.0);
	float t1 = -b + h;
	float hp = b * b - (dot(ro, ro) - planet_r * planet_r);
	bool hits_planet = false;
	if (hp > 0.0) {
		float tp = -b - sqrt(hp);
		if (tp > 0.0) {
			t1 = min(t1, tp);
			hits_planet = true;
		}
	}
	float len = max(t1 - t0, 0.0);
	float shell = atmo_r - planet_r;
	// 沿视线取 4 个点积分
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float t = mix(t0, t1, (float(i) + 0.5) / 4.0);
		vec3 p = ro + rd * t;
		float alt = clamp((length(p) - planet_r) / shell, 0.0, 1.0);
		float dens = exp(-alt * 5.0);
		float mu = dot(normalize(p), sun_dir);
		float lit = smoothstep(-0.22, 0.25, mu);
		vec3 col = mix(sunset, rayleigh, smoothstep(-0.02, 0.38, mu));
		acc += col * dens * lit;
	}
	acc *= (len / shell) * 0.25 * 0.42;
	float fwd = pow(max(dot(rd, sun_dir), 0.0), 10.0);
	acc *= 1.0 + fwd * 1.5;
	if (hits_planet) {
		acc *= 0.55;
	}
	ALBEDO = acc * intensity;
}
