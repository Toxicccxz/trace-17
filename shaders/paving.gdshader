shader_type spatial;
// Meter coordinates from the district builder. Overlay a second, differently
// sized capture to break the repeat of individual cracks and mineral stains.
uniform sampler2D base_map : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D base_n : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D base_arm : filter_linear_mipmap_anisotropic;
uniform sampler2D wear_map : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D wear_n : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D wear_arm : filter_linear_mipmap_anisotropic;
uniform bool roadway = false;
varying vec3 meters;
void vertex(){
	meters=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 a=floor(p),b=fract(p);
	b=b*b*(3.-2.*b);
	return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),
	           mix(hash(a+vec2(0,1)),hash(a+vec2(1)),b.x),b.y);
}
void fragment(){
	vec2 p=meters.xz;
	float from_axis=abs(mod(p.y+28.,100.)-50.);
	float soil=noise(p*.61)*.58+noise(p*3.41)*.27+noise(p*21.)*.15;
	float patch=noise(p*.217)*.65+.35*soil;
	vec2 uv=UV/(roadway?3.:1.8);
	vec2 uv2=UV/(roadway?4.04:2.);
	// Adjacent sidewalk bays were poured separately.
	float bay=hash(vec2(floor(p.x/1.52),sign(p.y-22.)));
	if(!roadway)uv2+=vec2(bay,.63*bay);
	float blend=roadway?smoothstep(.25,.71,patch)*.86+.12:.82;
	vec3 a=mix(texture(base_map,uv).rgb,texture(wear_map,uv2).rgb,blend);
	vec3 n=mix(texture(base_n,uv).xyz,texture(wear_n,uv2).xyz,blend);
	vec3 arm=mix(texture(base_arm,uv).rgb,texture(wear_arm,uv2).rgb,blend);
	float occl=arm.r;
	float r=arm.g;
	if(roadway){
		// Fine soot pools against the gutter. Only the travel tracks are
		// compacted, and their width fades towards the aerial view.
		float gutter=1.-smoothstep(0.,.31,abs(from_axis-3.55)-soil*.15);
		float shift=.18*noise(p*.107)+.05*sin(p.x*.31);
		float track=1.-smoothstep(.0,.44,abs(abs(from_axis-1.54-shift)-.76));
		a*=vec3(.82,.835,.86)*(.85+.30*soil)*(1.-track*.11);
		a*=mix(vec3(1.),vec3(.68,.62,.53),gutter);
		r=clamp(r*(.93-.16*track-.18*gutter)+.07*soil,.43,.95);
		occl*=1.-.45*gutter;
	}else{
		bool sidewalk=from_axis>4.97 && from_axis<6.53;
		bool entry=abs(p.x+1.)<.612 && p.y>=10.45 && p.y<15.502;
		float w=sidewalk?1.52:(entry?1.25:2.64);
		float coord=sidewalk?p.x:(entry?p.y-10.5:p.y+.43);
		float line=abs(fract(coord/w+.5)-.5)*w;
		float aa=max(fwidth(coord),.0003);
		float seam=1.-smoothstep(.002,.005+aa,line-.005*soil);
		seam*=1.-smoothstep(.022,.095,aa);
		float edge=sidewalk?abs(abs(from_axis-5.75)-.75):abs(abs(p.x+1.)-.60);
		float stain=1.-smoothstep(.002,.17,edge-.086*soil);
		if(!sidewalk&&!entry){
			// Dust lodges against the lawn at the sides of the drive.
			float marked=abs(abs(p.x)-25.5);
			float edge_line=min(abs(marked-2.50),abs(abs(p.x-9.)-1.50));
			stain=(1.-smoothstep(.015,.225,edge_line-.12*soil))*smoothstep(8.,9.,p.y)*(1.-smoothstep(15.5,18.5,p.y));
		}
		a=mix(a,vec3(dot(a,vec3(.25,.66,.09))),.71)*vec3(1.09,1.08,1.05);
		// The scans average 0.12 reflectance. Weathered concrete sits near 0.26.
		a*=2.05;
		a*=(.67+soil*.64)*mix(.91,1.06,bay);
		a*=mix(vec3(1.),vec3(.69,.61,.54),smoothstep(.6,.76,patch));
		a*=mix(vec3(1.),vec3(.64,.55,.42),stain*.83);
		a*=1.-.71*seam;
		occl*=1.-.43*seam;
		r=clamp(r+.08,.63,.98);
	}
	ALBEDO=a;
	ROUGHNESS=r;
	SPECULAR=.36;
	AO=occl;
	AO_LIGHT_AFFECT=.46;
	NORMAL_MAP=n;
	NORMAL_MAP_DEPTH=roadway?1.08:.91;
}
