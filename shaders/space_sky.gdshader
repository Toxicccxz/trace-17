shader_type sky;
// 太空背景：曝光对准地球时恒星很暗（与真实照片一致），只保留少量亮星。

uniform float star_gain = 0.6;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float scale = layer == 0 ? 180.0 : 420.0;
		vec3 p = d * scale;
		vec3 i = floor(p);
		vec3 f = fract(p);
		float h = hash13(i + float(layer) * 17.0);
		if (h > 0.956) {
			vec3 c = vec3(hash13(i + 1.3), hash13(i + 2.7), hash13(i + 4.1)) * 0.6 + 0.2;
			float dd = length(f - c);
			float mag = pow(hash13(i + 5.9), 6.0);
			float size = layer == 0 ? 0.12 : 0.20;
			float s = (1.0 - smoothstep(0.0, size, dd)) * mag;
			vec3 tint = mix(vec3(1.0, 0.85, 0.7), vec3(0.75, 0.85, 1.0), hash13(i + 8.2));
			col += tint * s;
		}
	}
	COLOR = col * star_gain + vec3(0.0013, 0.0025, 0.0046);
}
