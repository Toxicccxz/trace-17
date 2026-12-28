shader_type sky;
// HDRI 天空：自定义经纬映射（u = atan(x, -z)/2π + 0.5，v = acos(y)/π）+ 绕 Y 轴旋转，
// 便于与方向光（太阳）精确对齐。地平线以下压暗，避免“纯天空”贴图下半部分过亮。

uniform sampler2D pano : filter_linear;
uniform bool night = false;
uniform float energy = 1.0;
uniform float yaw = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float below_horizon = 0.12;

void sky() {
	vec3 d = normalize(EYEDIR);
	float c = cos(yaw);
	float s = sin(yaw);
	vec3 r = vec3(c * d.x - s * d.z, d.y, s * d.x + c * d.z);
	vec2 uv = vec2(atan(r.x, -r.z) / (2.0 * PI) + 0.5, acos(clamp(r.y, -1.0, 1.0)) / PI);
	vec3 col = textureLod(pano, uv, 0.0).rgb;
	col *= mix(below_horizon, 1.0, smoothstep(-0.1, 0.01, d.y));
	if (night) {
		float level = dot(col,vec3(.23,.67,.10));
		float clouds = smoothstep(.08,.84,level);
		float glow = exp(-max(0.,d.y)*3.4);
		col = vec3(.001,.002,.004) + clouds*vec3(.0025,.0035,.006) + vec3(.0049,.0042,.004)*glow;
	}
	COLOR = col * tint * energy;
}
