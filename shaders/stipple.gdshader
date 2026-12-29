shader_type spatial;
// Sprayed ceiling. Rounded splatter in two sizes, laid out in world metres,
// with an analytic slope so it stays crisp under raking light.
uniform vec4 paint : source_color = vec4(0.86, 0.84, 0.80, 1.0);
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float relief = 0.62;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 rnd(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// x: height, yz: slope
vec3 blobs(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	vec3 best = vec3(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 o = vec2(float(i), float(j));
		vec3 r = rnd(cell + o);
		vec2 d = o + r.xy - f;
		float size = mix(0.20, 0.66, r.z * r.z);
		float h = size * size - dot(d, d);
		if (h > 0.0) {
			h = sqrt(h);
			if (h > best.x) best = vec3(h, d / max(h, 0.10));
		}
	}
	return best;
}

void fragment() {
	vec3 broad = texture(weather, at.xz / 3.7 + 0.31).rgb;
	vec3 mid = texture(weather, at.zx / 1.21).rgb;
	float px = length(fwidth(at.xz));
	float near = 1.0 - smoothstep(0.0038, 0.0140, px);
	vec3 coarse = near > 0.0 ? blobs(at.xz * 74.0) : vec3(0.0);
	float close = 1.0 - smoothstep(0.0014, 0.0045, px);
	vec3 grit = close > 0.0 ? blobs(at.xz * 205.0 + 7.3) : vec3(0.0);
	vec2 slope = clamp(coarse.yz, -2.2, 2.2) * near + clamp(grit.yz, -2.0, 2.0) * 0.42 * close;
	vec3 n = normalize(vec3(slope.x * relief, 1.0, slope.y * relief));
	float down = sign((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	NORMAL = normalize((VIEW_MATRIX * vec4(n * down, 0.0)).xyz);
	float pit = mix(0.92, 0.80 + 0.34 * coarse.x, near);
	vec3 color = paint.rgb * (1.0 + 0.05 * (broad.r - 0.5)) * (1.0 - 0.10 * smoothstep(0.12, 0.8, mid.g));
	color *= mix(vec3(1.0), vec3(0.93, 0.89, 0.82), smoothstep(0.60, 0.92, broad.b) * 0.45);
	ALBEDO = color * mix(0.95, 1.04, coarse.x * near);
	ROUGHNESS = 0.96;
	SPECULAR = 0.22;
	AO = pit;
	AO_LIGHT_AFFECT = 0.5;
}
