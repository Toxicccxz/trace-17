shader_type spatial;
render_mode cull_disabled,diffuse_burley;
// Large features follow the tree's original photogrammetry. A second 1 m
// patch gives the lower stem close-up fissures without stretching the fork.
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;
uniform sampler2D fissures : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D pores : filter_linear_mipmap_anisotropic;
uniform float strength=.6;
uniform float tint=1.;
varying vec3 p;
varying vec3 n;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 base=texture(pigment,UV).rgb;
	vec3 arm=texture(finish,UV).rgb;
	// Project up along the stem with two orthogonal planes. Vertical faces
	// transition to the original scan instead of receiving smeared grooves.
	float w=smoothstep(.22,.92,abs(n.x));
	vec2 a=p.xy*vec2(-sign(n.z),-1.)*1.14;
	vec2 b=p.zy*vec2(sign(n.x),-1.)*1.14;
	vec3 patina=mix(texture(fissures,a).rgb,texture(fissures,b).rgb,w);
	vec3 ridges=mix(texture(pores,a).rgb,texture(pores,b).rgb,w);
	vec2 x=texture(detail,a).rg*2.-1.;
	vec2 z=texture(detail,b).rg*2.-1.;
	vec3 result=mix(vec3(-sign(n.z)*x.x,x.y,0.),vec3(0.,z.y,sign(n.x)*z.x),w);
	vec3 closeup=(VIEW_MATRIX*vec4(result,0.)).xyz;
	float mixin=strength*(1.-smoothstep(.32,.91,abs(n.y)))*(1.-smoothstep(2.15,6.9,p.y));
	vec3 grain=clamp(patina*8.55,vec3(.3),vec3(2.5));
	vec3 weathered=mix(base,base*grain,.73)+patina*.092;
	float moisture=smoothstep(-.04,.45,p.y);
	ALBEDO=tint*mix(base,weathered,mixin)*mix(vec3(.54,.56,.49),vec3(.96,.96,.94),moisture);
	ROUGHNESS=clamp(mix(arm.g,ridges.g,mixin*.61),.63,1.);
	SPECULAR=.235;
	AO=arm.r*mix(1.,ridges.r,mixin*.68)*(.82+.18*moisture);
	AO_LIGHT_AFFECT=.45;
	NORMAL=normalize(NORMAL+closeup*.87*mixin);
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=.95;
}
