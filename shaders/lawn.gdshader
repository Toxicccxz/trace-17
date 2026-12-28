shader_type spatial;
// 草坪：世界坐标采样 + 双采样抗平铺 + 落叶斑块 + 大尺度色彩变化（11 月的北美草坪）

uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float green_mix = 0.54;
uniform sampler2D leaf_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_alb : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss_nrm : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss_ao : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float grass_size = 2.51;
uniform float leaf_size = 2.4;
uniform float leaf_bias = 0.0;
uniform vec3 tint : source_color = vec3(1.0);

uniform sampler2D soil_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sod_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sod_ao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool scans_ready = false;

#include "res://shaders/meadow.gdshaderinc"

varying vec3 wp;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(5.3, 1.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	mat2 turn = mat2(vec2(.675,.738),vec2(-.738,.675));
	float broad=fbm(p*.35+15.);
	float micro=vnoise(p*17.4);
	float fine=vnoise(p*5.3)*.66+.34*micro;
	float drift=fbm(turn*p*1.22+6.);
	float swale=meadow_tone(p);
	float rim=edge_distance(p);
	float worn=1.-smoothstep(.0,.025+.165*fine,rim);
	float root=exposed_root(p+vec2(fine-.5,drift-.5)*.36);
	float bald=smoothstep(.60,.84,.52*drift+.24*fine+.31*(1.-swale));
	float soil=clamp(.84*root+(.18+.54*fine)*worn+.70*bald,0.,.97);
	// Match the physical size of the two surface surveys. The uncorrelated
	// angles and irregular transitions conceal straight texture repeats.
	vec2 turf_uv=p/1.4+.09*vec2(broad,drift);
	vec2 dry_uv=turn*p/grass_size+.048*vec2(drift,broad);
	float green=clamp(green_mix+.72*(swale-.5)+.86*(broad-.43)+.49*(fine-.5),.09,.94);
	vec3 turf=texture(green_alb,turf_uv).rgb;
	vec3 worn_grass=texture(grass_alb,dry_uv).rgb;
	vec3 grass=mix(worn_grass*vec3(1.10,1.09,.95),turf,green);
	vec3 nrm=texture(grass_nrm,dry_uv).rgb;
	nrm.xy=transpose(turn)*(nrm.xy-.5)+.5;
	vec3 arm=texture(grass_arm,dry_uv).rgb;
	float litter=smoothstep(.53,.80,.71*drift+.29*fine+leaf_bias);
	float leaf=litter*(.27+.28*(1.-swale))*(1.-soil);
	vec2 luv=p/leaf_size;
	grass=mix(grass,texture(leaf_alb,luv).rgb,leaf);
	nrm=mix(nrm,texture(leaf_nrm,luv).rgb,leaf);
	arm.g=mix(arm.g,texture(leaf_arm,luv).r,leaf);
	if(scans_ready) {
		nrm=mix(nrm,texture(sod_nrm,turf_uv).rgb,green*(1.-leaf));
		arm.r=mix(arm.r,texture(sod_ao,turf_uv).r,green);
		// Moist earth catches in hollows and beneath the dripline, but the
		// annulus next to the trunk itself is compressed soil.
		float hollow=smoothstep(.45,.77,.66*broad+.34*fine+root*.38+swale*.13);
		float moss=.62*hollow;
		vec2 muv=(p+vec2(.16*drift,.1*broad))/2.1;
		grass=mix(grass,texture(moss_alb,muv).rgb*vec3(.41,.48,.46),moss);
		nrm=mix(nrm,texture(moss_nrm,muv).rgb,moss);
		arm.r=mix(arm.r,texture(moss_ao,muv).r,moss);
		vec2 exposed=p/1.53;
		grass=mix(grass,texture(soil_alb,exposed).rgb*vec3(1.13,1.14,1.35),soil);
		nrm=mix(nrm,texture(soil_nrm,exposed).rgb,soil);
		arm=mix(arm,texture(soil_arm,exposed).rgb,soil);
	}
	float value=(.362+.453*broad+.36*fine+.14*swale)*(1.-.22*worn);
	vec3 autumn=mix(vec3(1.12,.93,.78),vec3(.80,1.055,1.03),swale);
	ALBEDO=grass*tint*autumn*value;
	NORMAL_MAP=nrm;
	NORMAL_MAP_DEPTH=1.03;
	ROUGHNESS=clamp(arm.g,.68,.99);
	AO=arm.r*(1.-.21*worn)*(1.-.26*root);
	AO_LIGHT_AFFECT=.38;
	SPECULAR=.19;
}
