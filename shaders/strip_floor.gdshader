shader_type spatial;
// Narrow tongue-and-groove strips. Every board takes its own length, cut of
// timber, stain and slight tilt, so no plank repeats across a room.
// Boards run along world Z (or X with across). Scratches ignore the joints.
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stain : source_color = vec3(0.52, 0.33, 0.19);
uniform float strip = 0.057;
uniform vec2 lengths = vec2(0.42, 1.55);
uniform float variety = 0.30;
uniform float figure = 0.62;
uniform float polish = 0.34;
uniform float gap = 0.0011;
uniform float worn = 0.5;
uniform bool across = false;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

void fragment() {
	vec2 p = across ? at.zx : at.xz;
	float row = floor(p.x / strip);
	vec3 rr = hash(vec2(row, 7.0));
	float len = mix(lengths.x, lengths.y, rr.x);
	float along = p.y / len + rr.y * 17.0;
	float cell = floor(along);
	vec3 r = hash(vec2(row + 311.0, cell));
	vec3 q = hash(vec2(cell + 5.0, row + 97.0));
	vec2 e = vec2(fract(p.x / strip) - 0.5, fract(along) - 0.5);
	vec2 d = (0.5 - abs(e)) * vec2(strip, len);
	float footprint = max(length(fwidth(p)), 0.0002);
	float near = 1.0 - smoothstep(0.004, 0.022, footprint);

	vec2 uv = vec2(p.x * (r.z > 0.5 ? 1.0 : -1.0), p.y) / vec2(0.82, 1.30) + r.xy * vec2(7.3, 5.9);
	vec3 mean = textureLod(timber, uv, 11.0).rgb;
	vec3 grain = textureGrad(timber, uv, dFdx(p) / vec2(0.82, 1.30), dFdy(p) / vec2(0.82, 1.30)).rgb / max(mean, vec3(0.004));
	float g = clamp(dot(grain, vec3(0.5, 0.35, 0.15)), 0.0, 2.6);
	vec3 wood = stain * mix(1.0, pow(g, 0.72), figure);
	wood *= 1.0 + variety * (r.y - 0.5) * 1.6;
	wood = mix(wood, wood * vec3(1.13, 0.93, 0.74), q.x * variety * 1.4);

	vec3 broad = texture(weather, p / 3.7).rgb;
	vec3 fine = texture(weather, p / 0.93 + 0.37).rgb;
	float scuff = smoothstep(0.12, 0.75, fine.g) * near;
	float haze = clamp((broad.r - 0.42) * 2.2, 0.0, 1.0) * worn;
	// Bevelled long joint and tighter butt joint. Fade both to their mean tone.
	float w = max(footprint * 0.7, 0.00025);
	float joint = max(1.0 - smoothstep(gap - w, gap + w, d.x), 1.0 - smoothstep(gap * 0.55 - w, gap * 0.55 + w, d.y));
	joint = mix(0.055, joint, near);
	wood *= 1.0 - 0.80 * joint;
	wood = mix(wood, wood * 1.25 + vec3(0.016, 0.013, 0.010), scuff * 0.42 * worn);
	wood = mix(wood, vec3(dot(wood, vec3(0.3, 0.5, 0.2))) * vec3(1.10, 1.02, 0.92), haze * 0.16);
	ALBEDO = wood;

	vec2 n = (texture(relief, uv).rg * 2.0 - 1.0) * 0.20;
	n.x += (q.y - 0.5) * 0.030 + sign(e.x) * (1.0 - smoothstep(0.0, gap * 2.6, d.x)) * 0.42 * near;
	n.y += (q.z - 0.5) * 0.012;
	vec3 wn = normalize(across ? vec3(n.y, 1.0, n.x) : vec3(n.x, 1.0, n.y));
	vec3 base = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	if (base.y > 0.5) NORMAL = normalize(mat3(VIEW_MATRIX) * wn);
	ROUGHNESS = clamp(polish + (g - 1.0) * -0.05 + haze * 0.17 + (fine.r - 0.5) * 0.24 + scuff * 0.20 + joint * 0.4 + (r.x - 0.5) * 0.07, 0.16, 0.95);
	SPECULAR = 0.44;
	AO = 1.0 - 0.45 * joint;
	AO_LIGHT_AFFECT = 0.4;
}
