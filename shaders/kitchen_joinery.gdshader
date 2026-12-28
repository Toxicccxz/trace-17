shader_type spatial;
render_mode diffuse_burley;
// UV follows the grain of each stile, rail and panel. UV2 spans the board
// in object space, so the inset's occlusion is independent of grain direction.
uniform sampler2D veneer : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oak_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuff : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float value=1.0;
uniform bool recessed=false;
uniform bool relief=false;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 old_uv=UV.yx*vec2(.97,1.82);
	vec3 fresh=texture(veneer,UV).rgb;
	vec3 age=texture(worn,old_uv).rgb;
	vec2 response=texture(oak_arm,UV).rg;
	vec2 marking=texture(worn_arm,old_uv).rg;
	vec2 edge=min(UV2,1.-UV2);
	float clearance=min(edge.x,edge.y);
	float wear=1.-smoothstep(0.,.042,clearance);
	float corner=max(0.,1.-smoothstep(.0,.16,edge.x+edge.y));
	float dirt=clamp(.23+1.8*(.086-age.r)+.58*(1.-marking.r),.0,.64);
	// The face of an inset panel catches light. Its trough holds oil,
	// especially along the bottom where the wood meets the moulding.
	float lip=recessed ? .36*(1.-smoothstep(.0,.066,clearance))+.16*(1.-smoothstep(.0,.093,UV2.y)) : .0;
	float ash=clamp(fresh.r*1.95-.52,.06,1.);
	vec3 stain=vec3(.55,.38,.257)*mix(.79,1.24,ash);
	vec3 oak=fresh*stain+age*vec3(.26,.23,.18);
	float shade=clamp(1.-lip-.36*dirt-.12*corner-.045*wear,.37,1.);
	if(point.y<1.372){
		shade*=.7+.3*smoothstep(.58,.89,point.y);
		shade*=.65+.35*(1.-smoothstep(1.285,1.365,point.y));
	}
	if(point.y>1.9){
		shade*=1.-.17*smoothstep(2.62,2.72,point.y);
	}
	ALBEDO=oak*value*shade*(1.+wear*age.r*.8);
	vec2 n=texture(pores,UV).rg-.5;
	vec2 scratches=texture(scuff,old_uv).gr-.5;
	NORMAL_MAP=vec3(.5+.74*n+scratches*(.13+.33*dirt),1.);
	NORMAL_MAP_DEPTH=relief?.34:.59;
	AO=response.r*(1.-lip*.72)*mix(1.,marking.r,.26);
	AO_LIGHT_AFFECT=.28;
	ROUGHNESS=clamp(.19+.34*response.g+.13*marking.g+.14*dirt-.057*wear,.32,.71);
	SPECULAR=.32;
	CLEARCOAT=.19;
	CLEARCOAT_ROUGHNESS=.35+.12*dirt;
}
