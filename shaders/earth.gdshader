shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// 地表：NASA Blue Marble 日面 + Black Marble 夜光，海洋高光、晨昏线暖色、云影、近距离细节噪声。
// 约定：经纬度 (lat, lon) -> (cos(lat)sin(lon), sin(lat), cos(lat)cos(lon))

uniform sampler2D day_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D night_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(1.0, 0.0, 0.0);
uniform float cloud_offset = 0.0;
uniform float night_strength = 2.2;
uniform float exposure = 1.0;
uniform float detail_strength = 0.0;
uniform vec3 target_dir = vec3(0.0, 0.0, 1.0);
uniform vec3 rim_color : source_color = vec3(0.35, 0.58, 1.0);

varying vec3 obj_n;
varying vec3 world_p;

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

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(mod(p, 65536.0))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// 在球面贴图开始被放大时，按当地切平面上的公里数加入秋季田块、林带和道路。
// 枫谷镇是虚构的城镇，以下细节不代表实测地图。
vec3 county(vec3 source, vec3 n) {
	vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), target_dir));
	vec3 north = cross(target_dir, east);
	vec2 km = vec2(dot(n, east), dot(n, north)) * 6371.0;
	float gain = detail_strength * (1.0 - smoothstep(180.0, 520.0, length(km)));
	float pixel = max(length(dFdx(km)), length(dFdy(km)));
	float fine = 1.0 - smoothstep(0.14, 0.65, pixel);
	float grove = vnoise(km * 0.07) * 0.48 + vnoise(km * 0.38) * 0.34 + vnoise(km * 2.9) * 0.18;
	vec2 local = km + vec2(8.0, 2.8) + vec2(km.y, -km.x) * 0.061;
	float farm = hash(floor(local * 0.56 + 0.16)) * 0.5 + hash(floor(local * vec2(1.12, 2.24) + 0.32)) * 0.5;
	vec3 fields = mix(vec3(0.078, 0.074, 0.038), vec3(0.27, 0.19, 0.098), farm);
	vec3 forest = vec3(0.042, 0.053, 0.029) * (0.72 + 0.6 * vnoise(km * 4.7));
	float wet = abs(km.x - 4.5 - 0.31 * km.y - 3.0 * sin(km.y * 0.18) - sin(km.y * 0.87) - 0.3 * sin(km.y * 2.6));
	float timber = max(smoothstep(0.49, 0.647, grove), 1.0 - smoothstep(0.2, 1.7, wet));
	vec3 land = mix(fields, forest, timber);
	vec2 town = km - vec2(11.5, -9.5);
	float metro = length(town * vec2(1.03, 0.91));
	float urban = 1.0 - smoothstep(9.0, 26.0, metro + grove * 11.0 - 5.5);
	float roofs = vnoise(local * 2.7) * 0.5 + hash(floor(local * 6.5)) * 0.5;
	vec2 diag = abs(fract(local * 0.56 + 0.16) - 0.5) * 1.78;
	float beltway = abs(metro - 15.0 - sin(town.y * 0.4) * 0.65);
	float arterial = min(abs(town.x + 0.28 * town.y - sin(town.y * 0.38) * 0.54), abs(town.y + town.x * 0.08 - sin(town.x * 0.24)));
	float rd = min(beltway, arterial);
	float patches = 1.0 - smoothstep(0.055, 0.14 + pixel, rd);
	float lanes = 1.0 - smoothstep(0.015, 0.045 + pixel, min(diag.x, diag.y));
	land = mix(land, vec3(0.25, 0.22, 0.20) * (0.35 + roofs * 0.92), urban * (1.0 - timber * 0.47));
	land += vec3(0.23, 0.20, 0.17) * (patches * 0.7 + lanes * urban * 0.32) * fine;
	land = mix(land, vec3(0.019, 0.036, 0.055), (1.0 - smoothstep(0.08, 0.16 + pixel, wet)) * fine);
	float water = smoothstep(0.004, 0.036, source.b - max(source.r, source.g));
	return mix(source, land * 0.86 + source * 0.14, gain * (1.0 - water));
}

void vertex() {
	obj_n = normalize(VERTEX);
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 N = normalize(obj_n);
	vec2 uv = sphere_uv(N);
	vec3 day = tex_seam(day_tex, uv).rgb;
	vec3 night = tex_seam(night_tex, uv).rgb;
	vec3 V = normalize(CAMERA_POSITION_WORLD - world_p);
	float ndl = dot(N, sun_dir);

	if (detail_strength > 0.0) {
		day = county(day, N);
	}

	// 云影：沿太阳方向偏移采样
	vec3 toward_sun = normalize(sun_dir - N * dot(sun_dir, N));
	vec2 cuv = sphere_uv(normalize(N + toward_sun * 0.0025)) + vec2(cloud_offset, 0.0);
	float cshadow = tex_seam(cloud_tex, cuv).r * (1.0 - detail_strength * 0.86);

	float diffuse = pow(clamp(ndl, 0.0, 1.0), 0.75);
	// 民用晨昏蒙影：日落后地表仍有微弱的暖色天光
	float twilight = smoothstep(-0.1, 0.0, ndl) * (1.0 - smoothstep(0.0, 0.12, ndl));
	vec3 sun_col = mix(vec3(1.0, 0.55, 0.32), vec3(1.0, 0.98, 0.95), smoothstep(0.0, 0.35, ndl));
	vec3 col = day * (diffuse * sun_col + twilight * vec3(0.16, 0.09, 0.07)) * (1.0 - cshadow * 0.55);

	// 海洋掩码与高光
	float ocean = clamp((day.b - max(day.r, day.g) * 1.05) * 14.0, 0.0, 1.0);
	vec3 H = normalize(sun_dir + V);
	float nh = max(dot(N, H), 0.0);
	float spec = (pow(nh, 90.0) * 0.9 + pow(nh, 12.0) * 0.06) * ocean * smoothstep(-0.02, 0.15, ndl);
	col += spec * sun_col * (1.0 - cshadow);

	// 夜光
	float nightf = 1.0 - smoothstep(-0.18, 0.06, ndl);
	vec3 lights = max(night - vec3(0.035), vec3(0.0));
	lights *= vec3(1.0, 0.78, 0.5);
	col += lights * night_strength * nightf * (1.0 - cshadow * 0.8);

	// 大气边缘散射
	float rim = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 3.2);
	float rim_lit = smoothstep(-0.25, 0.35, ndl);
	vec3 rim_c = mix(vec3(1.0, 0.45, 0.2), rim_color, smoothstep(-0.05, 0.4, ndl));
	col = mix(col, rim_c * rim_lit * 0.9, rim * 0.75);
	// 整体轻微大气蓝调
	col += rim_color * 0.018 * smoothstep(-0.1, 0.5, ndl);

	ALBEDO = col * exposure;
}
