shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D slate : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D lap : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D response : filter_linear_mipmap_anisotropic;
varying vec3 site;
void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	// Pull strips from the field of the slate sample, excluding its ridge cap.
	float strip=UV.y/2.73;
	float j=floor(strip);
	vec2 coords=vec2(UV.x/3.89+fract(j*.327),.181+fract(strip)*.689);
	vec2 scale=vec2(1./3.89,.689/2.73);
	vec3 stone=textureGrad(slate,coords,dFdx(UV)*scale,dFdy(UV)*scale).rgb;
	vec3 arm=textureGrad(response,coords,dFdx(UV)*scale,dFdy(UV)*scale).rgb;
	vec3 local=texture(slate,site.xz*.055).rgb;
	float soot=exp(-2.*abs(site.x+4.8))*smoothstep(4.9,5.75,site.z)*(1.-smoothstep(6.,9.,site.z));
	vec3 tint=mix(vec3(.42,.51,.61),vec3(.79,.78,.76),smoothstep(.036,.342,local.r));
	ALBEDO=stone*tint*mix(.63,1.16,COLOR.r)*(1.-soot*.48);
	NORMAL_MAP=textureGrad(lap,coords,dFdx(UV)*scale,dFdy(UV)*scale).xyz;
	NORMAL_MAP_DEPTH=1.23;
	AO=arm.r;
	AO_LIGHT_AFFECT=.46;
	ROUGHNESS=clamp(arm.g*.92,.55,.96);
	SPECULAR=.31;
}
