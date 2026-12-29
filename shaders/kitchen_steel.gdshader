shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D residue : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuff : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 alloy : source_color;
uniform float finish=.31;
varying vec3 local;
varying vec3 direction;
void vertex(){
	local=VERTEX;
	direction=abs(NORMAL);
}
void fragment(){
	vec3 w=pow(direction,vec3(5.));
	w/=max(.001,dot(w,vec3(1.)));
	vec3 p=local*.78;
	float grime=dot(w,vec3(texture(residue,p.zy).r,texture(residue,p.xz).r,texture(residue,p.xy).r));
	vec2 uv=local.xy+vec2(.57,.83)*local.z;
	// Fine parallel grinding marks interrupted by handling and water spots.
	vec2 mark=texture(scuff,uv*vec2(1.4,9.2)).rg-.5;
	float band=texture(residue,uv*vec2(.53,14.)).r;
	float trace=clamp(.52*grime+.33*band,0.,.79);
	vec3 tint=mix(alloy.rgb,alloy.rgb*vec3(.59,.56,.52),trace);
	float sill=1.-smoothstep(.0,.055,local.y-.5);
	float shadow=1.;
	if(local.y<1.401 && local.y>1.20 && abs(local.x+4.)<.402 && abs(local.z+1.48)<.229){
		vec2 d=abs(local.xz+vec2(4.,1.48));
		shadow=.64+.36*smoothstep(1.22,1.395,local.y);
		shadow*=.69+.31*smoothstep(.0,.076,min(.38-d.x,.206-d.y));
	}
	ALBEDO=tint*(1.-.3*sill)*shadow;
	AO=shadow;
	METALLIC=.9-.13*trace;
	ROUGHNESS=clamp(finish+.25*trace+mark.y*.14,.14,.64);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(mark.x,mark.y,-mark.y*.26,0.)).xyz*.075);
}
