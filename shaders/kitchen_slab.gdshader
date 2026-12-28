shader_type spatial;
uniform sampler2D pattern : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mineral : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D response : filter_linear_mipmap_anisotropic;
varying vec3 point;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
// The source contains 5 x 5 cut tiles. Blend a second sample only on
// the grid, so the polished slab carries the stone and no grout.
void fragment(){
	vec2 p = (point.xz+vec2(.29,.18)*point.y)/2.3;
	vec2 f = abs(fract(p*5.0)-.5);
	float edge = smoothstep(.425,.487,max(f.x,f.y));
	vec2 offset = mix(vec2(.0),vec2(.10),smoothstep(vec2(.37),vec2(.42),f));
	vec2 p2=p+offset;
	vec3 grains=mix(texture(pattern,p).rgb,texture(pattern,p2).rgb,edge);
	vec3 maps=mix(texture(response,p).rgb,texture(response,p2).rgb,edge);
	vec3 normal=mix(texture(mineral,p).rgb,texture(mineral,p2).rgb,edge);
	ALBEDO=grains*vec3(1.35,1.28,1.21);
	NORMAL_MAP=normal;
	NORMAL_MAP_DEPTH=.28;
	ROUGHNESS=clamp(.12+maps.g*.32,.19,.43);
	AO=maps.r;
	CLEARCOAT=.26;
	CLEARCOAT_ROUGHNESS=.29;
}
