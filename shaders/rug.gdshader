shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D pattern : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D warp : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nap : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool east_room = false;
uniform vec2 centre = vec2(-4.5,5.4);
uniform float turn = 5.0;      // degrees
uniform float shrink = 1.0;    // full size over actual size
uniform float foot = 1.0;
varying vec2 pt;
void vertex(){
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz-centre;
	p*=shrink;
	float a=radians(turn);
	pt=vec2(dot(p,vec2(cos(a),-sin(a))),dot(p,vec2(sin(a),cos(a))));
	if(east_room) pt=((MODEL_MATRIX*vec4(VERTEX,1.)).xz-vec2(5.055,5.98))*vec2(1.255,1.449);
}
void fragment(){
	// Adapt the woven end of the long runner to a 2.60 x 2.00 m rug.
	// The medallion centre falls on the join. The weave continues across it.
	vec2 p=pt;
	float age=texture(wear,p*1.38).r;
	vec2 uv=vec2(.509+p.y*.468,.010+(1.-abs(p.x)/1.30)*.187);
	vec3 dye=texture(pattern,uv).rgb;
	float lum=dot(dye,vec3(.24,.65,.11));
	dye=mix(vec3(lum),dye,.68)*vec3(.91,1.03,1.10)+vec3(.011,.010,.009);
	if (east_room) {
		float border=max(abs(p.x)/1.3,abs(p.y));
		float band=smoothstep(.81,.84,border)*(1.-smoothstep(.92,.95,border));
		dye=mix(vec3(lum)*vec3(.85,.85,.75),dye,.30)*mix(1.,.53,band);
	}
	float yarn=texture(warp,p*3.3).r;
	float edge=smoothstep(.0001,.008,min(1.3-abs(p.x),1.-abs(p.y)));
	ALBEDO=dye*(.81+age*.94)*(.76+yarn*.72)*mix(.52,1.,edge);
	// Cloth shade touching the pile at its broad rim, outside the table shadow.
	vec2 lamp=p-vec2(.954,.60);
	float contact=length(vec2(lamp.x-.342*lamp.y,lamp.y*1.23));
	AO=1.-.52*foot*(1.-smoothstep(.024,.235,contact));
	AO_LIGHT_AFFECT=.34;
	NORMAL_MAP=texture(nap,p*3.3).rgb;
	NORMAL_MAP_DEPTH=.69;
	ROUGHNESS=clamp(.97-.21*age,.78,.97);
	SPECULAR=.17;
}
