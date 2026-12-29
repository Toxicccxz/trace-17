shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Cut-pile carpet in metres. Yarn ends up close, heathered clumps further away,
// then the marks people leave: vacuum lanes, trodden patches and old spills.
uniform sampler2D nap : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D loops : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cotton : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D weather : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 base = vec3(.315,.262,.215);

vec3 rnd(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yxz+33.33);
	return fract((q.xxy+q.yzz)*q.zyx);
}

float value(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rnd(i).x,rnd(i+vec2(1,0)).x,f.x),mix(rnd(i+vec2(0,1)).x,rnd(i+vec2(1,1)).x,f.x),f.y);
}

// x height, yz slope, w yarn tone
vec4 yarn(vec2 p){
	vec2 cell=floor(p),f=p-cell;
	vec4 best=vec4(0.,0.,0.,.5);
	for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){
		vec2 o=vec2(float(i),float(j));
		vec3 r=rnd(cell+o);
		vec2 d=o+.12+.76*r.xy-f;
		float h=1.-dot(d,d)*1.65;
		if(h>best.x) best=vec4(h,d*1.6,r.z);
	}
	return best;
}

void fragment(){
	float px=length(fwidth(UV));
	float near=1.-smoothstep(.0016,.0062,px);
	vec2 warp=vec2(value(UV*9.),value(UV*9.+31.))*.011;
	vec4 tuft=near>0. ? yarn((UV+warp)*172.) : vec4(.5,0.,0.,.5);
	float clump=value(UV*61.)*.55+value(UV*137.+9.)*.45;
	float heather=dot(texture(nap,UV*2.3).rgb,vec3(.3333));
	vec3 broad=texture(weather,UV/3.9+vec2(.31,.17)).rgb;
	vec3 mid=texture(weather,UV.yx/1.13+vec2(.63,.09)).rgb;
	// The pile leans one way in each pass of the vacuum. Feet comb it back.
	float lane=sin((UV.x+.10*sin(UV.y*1.7)+.05*broad.r)*TAU/.62);
	float lean=smoothstep(-.35,.35,lane)-.5;
	lean=mix(lean,(mid.r-.5)*2.2,smoothstep(.40,.62,broad.r));
	float tread=smoothstep(.45,.72,mid.r*.6+broad.r*.4);
	float spill=smoothstep(.55,.95,broad.b)*.5+smoothstep(.62,.30,broad.r)*.35;
	vec3 color=base*(.74+.80*heather);
	color*=1.+(clump-.5)*.34;
	color*=1.+(tuft.w-.5)*.30*near;
	color*=mix(1.,.56+.56*tuft.x,near*.9);
	color*=1.+lean*.13;
	color*=1.-spill*vec3(.16,.20,.25)-tread*.06;
	ALBEDO=color;
	NORMAL_MAP=vec3(texture(loops,UV*2.3).rg*.5+.25+(clump-.5)*.10+tuft.yz*.24*near+vec2(lean*.05,0.),1.);
	NORMAL_MAP_DEPTH=.85;
	ROUGHNESS=.97;
	SPECULAR=.12;
	AO=mix(.86,.48+.55*tuft.x,near);
	AO_LIGHT_AFFECT=.5;
	BACKLIGHT=base*.03;
}
