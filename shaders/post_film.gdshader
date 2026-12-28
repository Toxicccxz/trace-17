shader_type canvas_item;
// 纪录片 / 胶片质感后期：轻微色差、暗角、颗粒、低饱和冷暗部调色。

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float grain = 0.045;
uniform float vignette = 0.38;
uniform float aberration = 0.0018;
uniform float time_s = 0.0;
uniform float saturation = 0.96;
uniform vec3 shadow_tint = vec3(0.99, 1.0, 1.01);
uniform vec3 highlight_tint = vec3(1.02, 1.0, 0.975);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float r2 = dot(d, d);
	vec2 off = d * aberration * (0.4 + r2 * 5.0);
	vec3 col;
	col.r = texture(screen_tex, uv + off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - off).b;

	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(l), col, saturation);
	col *= mix(shadow_tint, highlight_tint, smoothstep(0.1, 0.7, l));

	// 暗角（椭圆，偏柔）
	vec2 dv = d * vec2(1.0, 0.82);
	float v = smoothstep(0.08, 0.62, dot(dv, dv) * 2.2);
	col *= 1.0 - vignette * v;

	// 颗粒：亮部弱、暗部强，按 24fps 跳帧
	vec2 px = FRAGCOORD.xy;
	float ft = floor(time_s * 24.0);
	float n = hash12(px + ft * 37.0) + hash12(px * 1.37 - ft * 11.0) - 1.0;
	col += n * grain * (1.0 - l * 0.6);

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
