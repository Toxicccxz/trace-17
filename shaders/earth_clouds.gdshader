shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D cloud_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(1.0, 0.0, 0.0);
uniform float cloud_offset = 0.0;
uniform float opacity = 0.95;
uniform float exposure = 1.0;

varying vec3 obj_n;

vec2 sphere_uv(vec3 n) {
	float lon = atan(n.x, n.z);
	float lat = asin(clamp(n.y, -1.0, 1.0));
	return vec2(lon / (2.0 * PI) + 0.5, 0.5 - lat / PI);
}

vec4 tex_seam(sampler2D t, vec2 uv) {
	vec2 uv2 = vec2(fract(uv.x + 0.5) - 0.5, uv.y);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 dx2 = dFdx(uv2);
	vec2 dy2 = dFdy(uv2);
	if (dot(dx, dx) + dot(dy, dy) > dot(dx2, dx2) + dot(dy2, dy2)) {
		dx = dx2;
		dy = dy2;
	}
	return textureGrad(t, uv, dx, dy);
}

void vertex() {
	obj_n = normalize(VERTEX);
}

void fragment() {
	vec3 N = normalize(obj_n);
	vec2 uv = sphere_uv(N) + vec2(cloud_offset, 0.0);
	float c = tex_seam(cloud_tex, uv).r;
	float ndl = dot(N, sun_dir);
	float lit = smoothstep(-0.14, 0.3, ndl);
	vec3 tint = mix(vec3(1.0, 0.58, 0.38), vec3(1.0), smoothstep(0.02, 0.4, ndl));
	ALBEDO = tint * (0.012 + lit * 0.95) * exposure;
	ALPHA = clamp(pow(c, 1.15) * opacity, 0.0, 1.0);
}
