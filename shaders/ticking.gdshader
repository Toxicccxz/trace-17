shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D albedo: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 fabric;

void vertex(){
	fabric = vec2(VERTEX.y,VERTEX.z);
}

void fragment(){
	vec2 p=fabric*vec2(8.25,7.05);
	p.x+=0.017*sin(p.y*2.7);
	vec2 cell=vec2(p.x-p.y,p.x+p.y)*.5;
	vec2 line=fract(cell+.5)-.5;
	float w=max(.014,length(fwidth(cell)));
	float seam=(1.0-smoothstep(0.,w+.012,min(abs(line.x),abs(line.y))))*min(1.,.04/w);
	float pleat=cos(6.283*cell.x)*cos(6.283*cell.y);
	vec3 dye=texture(albedo,fabric*1.54).rgb;
	ALBEDO=vec3(.68,.611,.484)*mix(vec3(1.),dye*2.14,.41)*(1.-.29*seam-.037*pleat);
	vec3 n=texture(grain,fabric*1.54).rgb*2.-1.;
	vec2 relief=sin(6.283*cell);
	n.xy=n.xy*.46+vec2(relief.x+relief.y,relief.y-relief.x)*.092;
	NORMAL_MAP=normalize(n)*.5+.5;
	ROUGHNESS=.89;
	SPECULAR=.24;
}
