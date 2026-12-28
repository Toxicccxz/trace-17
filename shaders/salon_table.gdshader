shader_type spatial;
render_mode diffuse_burley,cull_disabled;
uniform sampler2D oak : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D response : filter_linear_mipmap_anisotropic;
uniform vec3 centre;
uniform float turn;
varying vec3 local;

void vertex(){
	vec3 delta=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-centre;
	local=vec3(dot(delta.xz,vec2(cos(turn),-sin(turn))),delta.y,
		dot(delta.xz,vec2(sin(turn),cos(turn))));
}

// Static objects from evidence.glb and Reading. Preserve millimetre contact
// where the shadow maps of the windows cannot resolve the paper and remote.
float footprint(vec2 p, vec2 extent, float yaw, float penumbra) {
	vec2 d=abs(vec2(dot(p,vec2(cos(yaw),-sin(yaw))),dot(p,vec2(sin(yaw),cos(yaw)))))-extent;
	float dist=length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
	return 1.0-smoothstep(-.001,penumbra,dist);
}
void fragment(){
	vec3 wood=texture(oak,UV).rgb;
	vec3 arm=texture(response,UV).rgb;
	float contact=0.;
	if(local.y>.518) {
		contact=.43*footprint(local.xz-vec2(.27,.166),vec2(.126,.1575),.15,.013);
		contact+=.55*footprint(local.xz-vec2(-.26,-.13),vec2(.026,.089),-.18,.018);
		contact+=.49*footprint(local.xz-vec2(-.488,.125),vec2(.089,.107),.34-turn,.018);
	}
	ALBEDO=wood*vec3(.56,.584,.675)*(1.-contact*.43);
	NORMAL_MAP=texture(grain,UV).rgb;
	NORMAL_MAP_DEPTH=.86;
	METALLIC=arm.b;
	ROUGHNESS=clamp(.159+.78*arm.g,.365,.95);
	SPECULAR=.295*(1.-contact);
	AO=arm.r*(1.-contact);
	AO_LIGHT_AFFECT=.51;
}
