shader_type spatial;
render_mode unshaded;
// 老式显像管电视的雪花噪点 + 扫描线

uniform float energy = 1.6;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(mod(p, 65536.0))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

void fragment() {
	vec2 uv = UV;
	float frame = floor(TIME * 30.0);
	float n = hash(floor(uv * vec2(160.0, 120.0)) + frame * 13.0);
	float scan = 0.85 + 0.15 * sin(uv.y * 400.0);
	float roll = 0.8 + 0.2 * smoothstep(0.0, 0.1, fract(uv.y - TIME * 0.13));
	vec2 d = uv - 0.5;
	float vig = 1.0 - dot(d, d) * 1.6;
	vec3 col = vec3(n) * scan * roll * vig * vec3(0.82, 0.88, 1.0);
	ALBEDO = col * energy;
}
