shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D porcelain : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D contour : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D response : filter_linear_mipmap_anisotropic;
varying vec2 point;
void vertex(){
	point=VERTEX.xy;
}
void fragment(){
	// A quarter turn and a small offset place the bottom course above
	// the caulk. Preserve the photographed grout and mineral deposits.
	vec2 uv=vec2((point.y-1.395)/1.62+.015,point.x/1.62);
	vec3 tile=texture(porcelain,uv).rgb;
	vec3 values=texture(response,uv).rgb;
	vec2 n=texture(contour,uv).rg-.5;
	float falloff=.68+.32*smoothstep(1.38,1.50,point.y);
	if(point.x< -5.235 && point.x> -6.) {
		falloff*=1.-.42*smoothstep(1.89,2.10,point.y);
	} else {
		falloff*=1.-.52*smoothstep(1.73,1.969,point.y);
	}
	ALBEDO=tile*vec3(.75,.80,.84)*falloff;
	AO=values.r;
	AO_LIGHT_AFFECT=.35;
	ROUGHNESS=clamp(values.g*.69,.19,.68);
	SPECULAR=.34;
	CLEARCOAT=.12;
	CLEARCOAT_ROUGHNESS=.36;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(-n.y,n.x,0.,0.)).xyz*1.08);
}
