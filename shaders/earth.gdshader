shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// NASA Blue Marble、Black Marble、EOxCloudless 2016 与安大略省 SCOOP 正射影像。
// 约定：经纬度 (lat, lon) -> (cos(lat)sin(lon), sin(lat), cos(lat)cos(lon))

uniform sampler2D day_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D night_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D markham_8  : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D markham_10 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D markham_12 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D markham_14 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D markham_16 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sun_dir = vec3(1.0, 0.0, 0.0);
uniform float cloud_offset = 0.0;
uniform float night_strength = 2.2;
uniform float exposure = 1.0;
uniform float detail_strength = 0.0;
uniform vec3 target_dir = vec3(0.0, 0.0, 1.0);
uniform vec3 rim_color : source_color = vec3(0.35, 0.58, 1.0);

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

// Project the view ray onto a sphere analytically. The globe triangles are
// hundreds of metres below the true surface between vertices. Keeping all
// differences local to the target also avoids snapping at street scale.
vec2 ortho_position(vec3 eye, vec3 toward_camera) {
	const float radius = 6.371;
	vec3 origin = eye - target_dir * radius;
	float b = dot(toward_camera,eye);
	float c = dot(origin,origin) + 2.0 * radius * dot(origin,target_dir);
	float distance_to_ground = c / max(0.001, b + sqrt(max(0.0,b*b-c)));
	vec3 diff = (origin - toward_camera * distance_to_ground) / radius;
	vec3 n = target_dir + diff;
	vec2 east = normalize(vec2(target_dir.z,-target_dir.x));

	// Delta longitude = atan(t), Mercator y delta = atanh(h).
	// Near the anchor evaluate both series directly to avoid cancellation.
	float t = dot(diff.xz,east) / max(0.45,dot(n.xz,target_dir.xz)/length(target_dir.xz));
	float h = diff.y / max(0.25,1.0 - n.y * target_dir.y);
	vec2 a = clamp(vec2(t,-h),vec2(-.25),vec2(.25));
	vec2 r = a * a * vec2(-1.,1.);
	return 6378.137 * a * (1.0 + r * (1./3. + r * (1./5. + r * (1./7. + r/9.))));
}

// Each image spans four times the next one. Feather the geographic margins
// in projected kilometres, independent of frame rate and flight duration.
float footprint(float reach, float span) {
	return 1.0-smoothstep(span*.253,span*.467,reach);
}

vec3 approach(vec3 source,vec3 eye,vec3 v) {
	vec2 km=ortho_position(eye,v);
	vec2 dx=dFdx(km);
	vec2 dy=dFdy(km);
	float reach=length(km);
	float visible=footprint(reach,1280.)*smoothstep(0.,.72,detail_strength);
	if(visible<=0.)return source;
	vec3 land;
	// The first three layers share one Sentinel-2 mosaic. Grade consistently
	// so the Lake Ontario shoreline does not change colour during the dive.
	if(reach>80.) {
		land=textureGrad(markham_8,.5+km/1280.,dx/1280.,dy/1280.).rgb;
	} else {
		land=vec3(0.);
	}
	// Skip coarser images under the opaque core of each inner sheet.
	if(reach<150. && reach>20.) {
		vec3 strip=textureGrad(markham_10,.5+km/320.,dx/320.,dy/320.).rgb;
		land=mix(land,strip,footprint(reach,320.));
	}
	if(reach<38. && reach>5.) {
		vec3 strip=textureGrad(markham_12,.5+km/80.,dx/80.,dy/80.).rgb;
		land=mix(land,strip,footprint(reach,80.));
	}
	if(reach>5.) {
		// Lift shadowed forest and add the blue haze visible over open water.
		float lake=smoothstep(.003,.016,land.b-land.g)*(1.-smoothstep(.025,.095,land.g));
		land=land*vec3(1.31,1.27,1.42)+vec3(.004,.006,.009);
		land+=lake*vec3(.003,.014,.028);
	}
	if(reach<9.5 && reach>1.25) {
		vec3 strip=textureGrad(markham_14,.5+km/20.,dx/20.,dy/20.).rgb;
		land=mix(land,strip,footprint(reach,20.));
	}
	if(reach<2.4) {
		vec3 strip=textureGrad(markham_16,.5+km/5.,dx/5.,dy/5.).rgb;
		land=mix(land,strip,footprint(reach,5.));
	}
	float near_ground=1.-smoothstep(.008,.47,length(eye-target_dir*6.371));
	// Low November light. Keep roads neutral and move leaf-on greens
	// towards straw and ochre while retaining actual canopy shadows.
	float leaves=max(0.,land.g-max(land.r,land.b));
	land+=vec3(.52,-.25,-.11)*leaves*near_ground;
	land*=mix(1.16,2.58,near_ground);
	land+=vec3(.016,.033,.065)*(1.-near_ground*.68);
	return mix(source,land,visible);
}

void vertex() {
	obj_n = normalize(VERTEX);
}

uniform float archive_blend = 0.0;
void fragment() {
	vec3 N = normalize(obj_n);
	vec2 uv = sphere_uv(N);
	vec3 day = tex_seam(day_tex, uv).rgb;
	vec3 night = tex_seam(night_tex, uv).rgb;
	vec3 V = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	float ndl = dot(N, sun_dir);

	if (detail_strength > 0.0) {
		day = approach(day, CAMERA_POSITION_WORLD, V);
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

	ALBEDO = col * exposure * mix(vec3(1.0),vec3(.085,.126,.205),archive_blend);
}
