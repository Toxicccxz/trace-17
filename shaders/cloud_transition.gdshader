shader_type canvas_item;
// 穿云转场：多层体积感云片向镜头扑面而来，coverage=1 时完全遮挡画面。

uniform float coverage : hint_range(0.0, 1.0) = 0.0;
uniform float travel = 0.0;
uniform vec3 tint_lit : source_color = vec3(0.80, 0.80, 0.82);
uniform vec3 tint_dark : source_color = vec3(0.33, 0.35, 0.40);

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(65536)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	// Successive vapour sheets expand around the vanishing point as the
	// lens flies through them. A warm edge faces the late afternoon sun.
	vec2 ray = (SCREEN_UV - vec2(.50,.43)) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x,1.);
	float thickness = coverage*coverage;
	float alpha = 0.;
	vec3 rgb = vec3(0.);
	for(int i=0;i<3;i++) {
		float layer = float(i);
		float z = fract(travel*.394+.21+layer/3.);
		float life = smoothstep(.0,.23,z)*(1.-smoothstep(.72,1.,z));
		vec2 p = ray*exp2(2.17-3.32*z) + vec2(17.29,3.84)*layer;
		p += vec2(.21,.47)*travel + .12*vec2(noise(p*1.77),noise(p*2.2+11.2));
		float mass = fbm(p);
		float sun = fbm(p+vec2(-.07,.023));
		float shade = clamp(.47+1.11*(mass-.51)+1.42*(mass-sun)-.24*ray.x-.14*ray.y,0.,1.);
		vec3 scatter = mix(tint_dark,tint_lit,shade);
		float fog = smoothstep(.78-.63*coverage,1.07-.63*coverage,mass)*life;
		rgb += (1.-alpha)*scatter*fog;
		alpha += (1.-alpha)*fog;
	}
	float mist = smoothstep(.13,.97,coverage);
	float fill = (1.-alpha)*mist;
	vec3 haze = mix(tint_dark,tint_lit,.59-.21*ray.x-.14*ray.y);
	rgb += fill*haze;
	alpha += fill;
	rgb = mix(rgb/max(.00001,alpha),haze,thickness*.48);
	float dither = (hash(FRAGCOORD.xy) + hash(FRAGCOORD.yx+31.) - 1.)/255.;
	COLOR = vec4(rgb+dither,alpha*smoothstep(0.,.13,coverage));
}
