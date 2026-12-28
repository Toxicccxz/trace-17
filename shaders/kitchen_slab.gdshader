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
// Compact contact terms for loose objects that are smaller than the GI
// voxel. These are in world metres to stay put when the camera moves.
float contact(vec2 at,vec2 half_extent,float roundness,float spread){
	vec2 d=abs(point.xz-at)-half_extent+roundness;
	float sd=length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-roundness;
	return 1.-smoothstep(-.003,spread,sd);
}
void fragment(){
	vec2 p = (point.xz+vec2(.0,point.y-1.4))/2.3;
	vec2 f = abs(fract(p*5.0)-.5);
	float edge = smoothstep(.425,.487,max(f.x,f.y));
	vec2 offset = mix(vec2(.0),vec2(.10),smoothstep(vec2(.37),vec2(.42),f));
	vec2 p2=p+offset;
	vec3 grains=mix(texture(pattern,p).rgb,texture(pattern,p2).rgb,edge);
	vec3 maps=mix(texture(response,p).rgb,texture(response,p2).rgb,edge);
	vec3 normal=mix(texture(mineral,p).rgb,texture(mineral,p2).rgb,edge);
	float shade=.72+.28*smoothstep(-1.801,-1.712,point.z);
	if(point.z> -1.17)shade=1.;
	if(point.x> -5.3){
		shade*=1.-.53*contact(vec2(-2.56,-1.53),vec2(.093,.077),.018,.039);
		shade*=1.-.56*contact(vec2(-3.10,-1.637),vec2(.131,.076),.012,.048);
		shade*=1.-.41*contact(vec2(-3.495,-1.707),vec2(.04),.04,.018);
		shade*=1.-.27*contact(vec2(-4.,-1.48),vec2(.405,.232),.029,.014);
		shade*=1.-.41*contact(vec2(-4.91,-1.585),vec2(.032),.032,.017);
		shade*=1.-.37*contact(vec2(-4.672,-1.346),vec2(.199,.102),.025,.031);
		shade*=1.-.32*contact(vec2(-2.35,-1.4),vec2(.047,.055),.023,.031);
	}else{
		shade*=1.-.54*contact(vec2(-6.56,-1.569),vec2(.114),.114,.053);
		shade*=1.-.37*contact(vec2(-6.50,-1.291),vec2(.036),.036,.018);
		shade*=1.-.39*contact(vec2(-6.234,-1.665),vec2(.071),.071,.024);
		shade*=1.-.39*contact(vec2(-6.082,-1.665),vec2(.061),.061,.024);
	}
	ALBEDO=grains*vec3(1.15,1.09,1.06)*shade;
	NORMAL_MAP=normal;
	NORMAL_MAP_DEPTH=.28;
	ROUGHNESS=clamp(.22+maps.g*.35,.23,.55);
	AO=maps.r*shade;
	CLEARCOAT=.16;
	CLEARCOAT_ROUGHNESS=.29;
}
