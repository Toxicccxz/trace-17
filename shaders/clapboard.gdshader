shader_type spatial;
render_mode diffuse_burley;
// Eight lapped planks from a 4096x2048 photogrammetric sample.
// UV.y is the measured distance down the face. UV2 holds board length and
// position, so a board cut by a window keeps the same grain beyond the jamb.
uniform sampler2D paint : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D occlusion : filter_linear_mipmap_anisotropic;
uniform sampler2D gloss : filter_linear_mipmap_anisotropic;
uniform sampler2D chalk : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D scuff : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D joints : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D fired : filter_linear_mipmap_anisotropic;
uniform bool district=false;
varying vec3 site;
varying vec3 wall;
void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wall=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	float along=dot(site.xz,vec2(wall.z,-wall.x));
	vec2 p=vec2(along,-site.y);
	float lot=floor((site.x+10.)/20.)+step(22.,site.z)*5.;
	float course=(site.y-.452)/.156;
	bool masonry=district && abs(lot)<10. && (abs(lot-1.)<.1 || abs(lot-5.)<.1 || abs(lot+2.)<.1 || abs(lot-7.)<.1);
	vec2 uv=UV;
	vec3 hue=COLOR.rgb;
	float t=clamp(UV2.x,0.,1.);
	float end=min(UV2.y,1.-UV2.y);
	if(district){
		float row=floor(course);
		t=1.-fract(course);
		uv=vec2(along/2.50+fract(row*.4371),(.055-course)*.125);
		hue=pow(hue,vec3(2.2));
		end=1.;
	}
	float rain=texture(chalk,vec2((along+site.y*.018)*.807,site.y*.244)).r;
	float dirt=1.-smoothstep(.35,.955,site.y-.123*rain);
	float shadow=mix(.65,1.,smoothstep(.015,.165,t));
	float joint=smoothstep(0.,.00145,end);
	if(masonry){
		vec2 buv=p/2.72;
		vec3 baked=texture(brick,buv).rgb;
		vec3 barm=texture(fired,buv).rgb;
		vec3 shade=abs(lot-1.)<.1 ? vec3(.465,.55,.575) : vec3(.67,.63,.597);
		if(abs(lot-5.)<.1)shade=vec3(.62,.78,.88);
		ALBEDO=baked*shade*(1.-dirt*.34);
		NORMAL_MAP=texture(joints,buv).rgb;
		ROUGHNESS=clamp(barm.g,.59,.95);
		AO=barm.r;
		NORMAL_MAP_DEPTH=1.18;
	}else{
		vec3 coat=texture(paint,uv).rgb;
		float value=dot(coat,vec3(.26,.61,.13));
		vec2 patina=vec2(p.y*.85,along*.86);
		float wear=texture(chalk,patina).g;
		float chip=clamp((.065-wear)*4.7,0.,.23)*(.25+.75*smoothstep(.68,.98,t));
		vec3 painted=hue*clamp(.13+1.64*value,.32,1.29);
		painted=mix(painted,vec3(.139,.093,.055),chip);
		float depth=texture(occlusion,uv).r*shadow*mix(.61,1.,joint);
		ALBEDO=painted*(.906+.315*rain)*mix(1.,depth,.39)*mix(vec3(1.),vec3(.66,.69,.61),dirt*.85);
		vec2 bumps=texture(relief,uv).rg-.5;
		// The near boards already tilt and cast a shadow at the lap.
		vec2 dry=texture(scuff,patina).gr-.5;
		NORMAL_MAP=vec3(clamp(.5+bumps*(district?1.:.68)+dry*vec2(.155,-.155),0.,1.),1.);
		ROUGHNESS=clamp(texture(gloss,uv).r*.68+.245+chip,.49,.93);
		AO=depth;
	}
	AO_LIGHT_AFFECT=.48;
	SPECULAR=.29;
}
