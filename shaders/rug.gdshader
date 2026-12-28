shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D warp : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nap : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 pt;
void vertex(){
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz-vec2(-4.5,5.4);
	float a=radians(5.);
	pt=vec2(dot(p,vec2(cos(a),-sin(a))),dot(p,vec2(sin(a),cos(a))));
}
float line(float p,float w){
	float aa=max(.0002,fwidth(p));
	return 1.-smoothstep(w-aa,w+aa,abs(p));
}
void fragment(){
	vec2 p=floor(pt*475.)/475.;
	vec2 m=vec2(1.3,1.)-abs(p);
	float d=min(m.x,m.y);
	float along=m.x<m.y?p.y:p.x;
	vec3 oatmeal=vec3(.431,.295,.167);
	vec3 faded=vec3(.172,.051,.027);
	vec3 base=vec3(.035,.064,.068);
	vec3 dye=mix(base, oatmeal, line(d-.025,.004)+line(d-.126,.005)+line(d-.152,.002));
	dye=mix(dye,faded,line(d-.074,.038));
	float x=abs(fract(along/.103)-.5);
	dye=mix(dye,oatmeal,line(x*.076+abs(d-.074)-.026,.005)*line(d-.074,.034));
	vec2 q=abs(fract(p/vec2(.111,.114))-.5);
	float stitch=line((q.x+q.y-.33)*.11,.0035);
	vec3 field=mix(vec3(.157,.127,.093),oatmeal,stitch*.44);
	dye=mix(dye,field,smoothstep(.161,.166,d));
	float yarn=texture(warp,p*3.3).r;
	float age=texture(wear,p*1.38).r;
	ALBEDO=dye*(.58+age*.83)*(.66+yarn*.63);
	NORMAL_MAP=texture(nap,p*3.3).rgb;
	NORMAL_MAP_DEPTH=.56;
	ROUGHNESS=.93;
	SPECULAR=.16;
}
