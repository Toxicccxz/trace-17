shader_type sky;
// 蓝调时刻天空：在 HDRI（阴天日落）基础上，天顶偏冷蓝、地平线方向保留暖色余辉。
// 天空同时驱动环境光与反射，因此整体环境光也会偏冷，与室内暖光形成对比。

uniform sampler2D pano : filter_linear;
uniform float energy = 0.2;
uniform vec3 zenith_tint = vec3(0.6, 0.72, 1.08);
uniform vec3 horizon_tint = vec3(0.95, 0.86, 0.8);
uniform vec3 glow_color = vec3(1.3, 0.78, 0.5);
uniform vec3 glow_dir = vec3(0.25, 0.0, -1.0);

void sky() {
	vec3 c = texture(pano, SKY_COORDS).rgb;
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 t = mix(horizon_tint, zenith_tint, smoothstep(0.0, 0.5, h));
	vec2 gd = normalize(glow_dir.xz);
	float facing = max(dot(normalize(d.xz + vec2(1e-5)), gd), 0.0);
	float g = pow(facing, 3.0) * (1.0 - smoothstep(-0.02, 0.32, h));
	t = mix(t, glow_color, g * 0.65);
	c *= mix(0.2, 1.0, smoothstep(-0.18, 0.02, h));
	COLOR = c * t * energy;
}
