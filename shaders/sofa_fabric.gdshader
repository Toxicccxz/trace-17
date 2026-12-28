shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D diff : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D nor_gl : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D occlusion : hint_default_white,filter_linear_mipmap;
uniform vec2 repeat_m;
uniform bool drape;
uniform bool accent;
uniform bool seats;
uniform bool period = false;
uniform bool plain = false;
varying vec3 p;
varying vec3 axis;
void vertex(){
	p=VERTEX;
	axis=NORMAL;
}
// The original atlas supplies compression and seam shading. Registration of
// the much finer textile follows the grain on the upholstery panels.
void fragment(){
	vec3 weights=pow(abs(axis),vec3(5.0));
	weights/=max(dot(weights,vec3(1.)),.0001);
	vec2 a=p.zy*vec2(1.,-1.)/repeat_m;
	vec2 b=p.xz/repeat_m;
	vec2 c=p.xy*vec2(1.,-1.)/repeat_m;
	vec3 fiber;
	vec3 packed_tex;
	vec3 finish;
	float contact=1.;
	if(drape){
		vec2 path=UV/repeat_m;
		fiber=texture(diff,path).rgb;
		packed_tex=texture(arm,path).rgb;
		NORMAL_MAP=texture(nor_gl,path).rgb;
		NORMAL_MAP_DEPTH=.91;
		float hem=min(min(UV.x,.41-UV.x),UV.y);
		finish=fiber*vec3(1.36,1.15,.89)*mix(.51,1.,smoothstep(.001,.003,abs(hem-.008)));
		contact=1.-.24*(1.-smoothstep(.03,.09,hem));
	}else{
		fiber=texture(diff,a).rgb*weights.x+texture(diff,b).rgb*weights.y+texture(diff,c).rgb*weights.z;
		packed_tex=texture(arm,a).rgb*weights.x+texture(arm,b).rgb*weights.y+texture(arm,c).rgb*weights.z;
		vec2 x=texture(nor_gl,a).rg*2.-1.;
		vec2 y=texture(nor_gl,b).rg*2.-1.;
		vec2 z=texture(nor_gl,c).rg*2.-1.;
		vec3 bump=vec3(.0,-x.y,x.x)*weights.x+vec3(y.x,.0,y.y)*weights.y+vec3(z.x,-z.y,.0)*weights.z;
		NORMAL_MAP=vec3(.5,.5,1.0);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(bump*.81,.0)).xyz);
		contact=clamp(texture(occlusion,UV).r*1.11,.14,1.);
		// Warm grey wool with linen cushions. Avoid a uniform colour along
		// the bottom behind the frame and where the throw crosses the back.
		finish=accent?fiber*COLOR.rgb*vec3(1.1,.76,.505):fiber*vec3(1.025,.964,.822);
		if(accent){
			contact*=mix(.39,1.,smoothstep(.382,.448,p.y));
		}
		if(seats){
			// The source bake includes the old end cushion positions.
			// Replace that region with the footprint of the settled cushions.
			float side=smoothstep(.289,.395,abs(p.x));
			contact=mix(contact,1.,side*smoothstep(.37,.396,p.y));
			float edge=1.-smoothstep(.041,.133,abs(abs(p.x)-.47));
			float under=1.-smoothstep(.19,.288,p.z);
			float back=1.-smoothstep(-.001,.107,p.z);
			float beneath=1.-smoothstep(.159,.24,abs(p.x-.185));
			float draped=beneath*(1.-smoothstep(.19,.26,p.z));
			float shading=max(.73*max(under*edge,back),.64*draped);
			contact*=1.-shading*smoothstep(.321,.391,p.y);
		}
		if(p.z<-.26){
			float cover=1.-smoothstep(.176,.245,abs(p.x-.19));
			contact*=1.-.51*cover*smoothstep(.125,.24,p.y);
		}
	}
	if (plain) {
		if (!accent) {
			contact = mix(.64,1.,contact);
			finish *= vec3(.85,.78,.73);
		} else {
			finish *= vec3(.71,1.01,1.15);
		}
	}
	if (period && !drape) {
		if (!accent) {
			finish*=vec3(.325,.242,.216);
		} else {
			float weave=cos(308.*p.x+cos(p.y*46.))*cos(318.*p.y+p.x*14.);
			finish*=mix(vec3(.6,.51,.41),vec3(.78,.70,.56),smoothstep(-.32,.19,weave));
		}
	}
	ALBEDO=finish*mix(.40,1.,contact);
	AO=contact*packed_tex.r;
	AO_LIGHT_AFFECT=.51;
	SPECULAR=.24;
	ROUGHNESS=clamp(.43+.55*packed_tex.g,.66,.98);
	RIM=.105;
	RIM_TINT=.68;
}
