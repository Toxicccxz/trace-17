shader_type canvas_item;
// Available-light video, about 2010. Luma noise clumps over a few photosites,
// chroma noise lives in the shadows, bright lamps bleed a little, blacks are
// slightly lifted and highlights roll off. Sizes follow the picture height.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float grain = 0.045;
uniform float vignette = 0.38;
uniform float aberration = 0.0018;
uniform float time_s = 0.0;
uniform float saturation = 0.90;
uniform vec3 shadow_tint = vec3(0.985, 1.0, 1.02);
uniform vec3 highlight_tint = vec3(1.005, 1.0, 0.985);

vec3 hash32(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// Smooth lattice noise, one independent value per channel.
vec3 patch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash32(i), hash32(i + vec2(1.0, 0.0)), f.x),
			mix(hash32(i + vec2(0.0, 1.0)), hash32(i + vec2(1.0, 1.0)), f.x), f.y) - 0.5;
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

	// Veiling glare from lamps and lit windows, warmer than its source.
	float s = max(1.0, 1.0 / SCREEN_PIXEL_SIZE.y / 1080.0);
	vec3 veil = textureLod(screen_tex, uv, 3.2 + log2(s)).rgb * 0.6 + textureLod(screen_tex, uv, 5.2 + log2(s)).rgb * 0.4;
	col += max(veil - 0.66, vec3(0.0)) * vec3(0.26, 0.20, 0.14) * (1.0 - col);

	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	// Low light costs a small sensor its colour before its detail.
	col = mix(vec3(l), col, saturation * mix(0.84, 1.0, smoothstep(0.02, 0.30, l)));
	col *= mix(shadow_tint, highlight_tint, smoothstep(0.1, 0.7, l));

	vec2 dv = d * vec2(1.0, 0.82);
	float v = smoothstep(0.08, 0.62, dot(dv, dv) * 2.2);
	col *= 1.0 - vignette * v;
	col = col * 0.985 + 0.0085 * vec3(0.94, 1.0, 1.08);

	vec2 px = FRAGCOORD.xy / s;
	float frame = floor(time_s * 24.0);
	vec2 jump = hash32(vec2(mod(frame, 977.0), 3.7)).xy * 611.0;
	float luma = (hash32(floor(px) + jump).x + hash32(floor(px) + jump * 1.7 + 19.0).y - 1.0) * 0.62
			+ patch(px * 0.57 + jump).x * 1.15 + patch(px * 0.23 - jump).y * 0.42;
	vec3 chroma = patch(px * 0.31 + jump.yx) + patch(px * 0.12 - jump.yx) * 0.6;
	chroma -= dot(chroma, vec3(0.333));
	float level = mix(1.0, 0.34, smoothstep(0.05, 0.82, l)) * mix(0.55, 1.0, smoothstep(0.0, 0.07, l));
	col += grain * level * (luma + chroma * vec3(0.85, 0.45, 1.05) * (1.0 - smoothstep(0.05, 0.5, l)));

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
