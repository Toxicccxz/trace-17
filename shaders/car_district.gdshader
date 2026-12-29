shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic;
uniform sampler2D dust_map : filter_linear_mipmap_anisotropic;
uniform bool flash_bar;
uniform bool optics;
uniform vec2 flash = vec2(0.);
// Repaint of the sheet metal. The response map marks every painted panel in
// blue, so the old colours and lettering of the scan can be dropped there.
uniform bool livery = false;
uniform sampler2D livery_map : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 panel;
varying vec3 outward;

void vertex() {
	panel = VERTEX;
	outward = NORMAL;
}

vec3 livery_at(vec2 px) {
	return texture(livery_map,px/vec2(2160.,960.)).rgb;
}

void fragment() {
	vec3 a=texture(base_map,UV).rgb;
	vec3 response=texture(arm_map,UV).rgb;
	vec3 bumps=texture(normal_map,UV).rgb;
	if(livery){
		// A coarse mip bridges the scan's scuffs; trim and rubber stay below .25.
		float sheet=smoothstep(.30,.44,max(response.b,textureLod(arm_map,UV,4.).b));
		vec3 coat=vec3(.74,.75,.76)*mix(.70,1.,smoothstep(.12,.55,textureLod(arm_map,UV,2.).r));
		vec3 mark=vec3(0.);
		float side=smoothstep(.40,.62,abs(outward.z))*step(panel.y,1.06)*step(.42,panel.y);
		float up=(1.10-panel.y)/.0025;
		if(side>0.){
			mark.rg=livery_at(vec2((panel.x+2.75)/.0025,up)).rg;
			mark.b=panel.z>0. ? livery_at(vec2((panel.x+2.75)/.0025,up)).b : livery_at(vec2((2.65-panel.x)/.0025,320.+up)).b;
			mark*=side;
		}else if(outward.x<-.25&&panel.y>.90&&panel.y<1.05){
			mark.b=livery_at(vec2(400.+panel.z/.0025,640.+up)).b;
		}
		coat=mix(coat,vec3(.016,.050,.215),smoothstep(.35,.65,mark.r));
		coat=mix(coat,vec3(.46,.014,.020),smoothstep(.35,.65,mark.g));
		coat=mix(coat,vec3(.014,.036,.145),smoothstep(.35,.65,mark.b));
		a=mix(a,coat,sheet);
		response.b=mix(response.b,.12,sheet);
	}
	float dust=texture(dust_map,panel.xy*.94+panel.zz*.363).r;
	float floor_spray=1.-smoothstep(.21,.76,panel.y);
	float wear=dust*(.035+.34*floor_spray);
	ALBEDO=mix(a*vec3(.79,.78,.82)+vec3(.0038,.0042,.0053),vec3(.12,.086,.052),wear);
	AO=response.r;
	AO_LIGHT_AFFECT=.37;
	METALLIC=min(.54,.18+.4*response.b);
	ROUGHNESS=.145+.35*response.g+wear;
	SPECULAR=.43;
	CLEARCOAT=.75-.40*wear;
	CLEARCOAT_ROUGHNESS=.085+.103*dust+.17*wear;
	NORMAL_MAP=vec3(bumps.x,1.-bumps.y,bumps.z);
	NORMAL_MAP_DEPTH=.69;
	if(optics){
		float facets=sin(panel.y*407.+panel.z*6.)*sin(panel.z*553.);
		float red=smoothstep(.024,.145,a.r-a.g*2.);
		float tail=step(panel.x,-1.94)*red;
		float lamp=step(1.95,panel.x);
		ROUGHNESS=.129+.042*dust+.035*facets;
		METALLIC=.27;
		CLEARCOAT=1.;
		float strip=1.-smoothstep(.018,.051,abs(panel.y-.80));
		EMISSION=vec3(.93,.047,.01)*(.226+.061*facets+.51*strip)*tail+a*lamp*.078;
	}
	if(flash_bar){
		float red=smoothstep(.013,.135,a.r-a.b);
		float blue=smoothstep(.011,.102,a.b-a.r);
		float flutes=.93+.07*sin(panel.z*458.);
		float roll=.4+.60*pow(abs(cos(panel.z*15.6)),2.);
		EMISSION=(vec3(1.,.026,.012)*red*(flash.x+.017)+vec3(.029,.12,1.)*blue*(flash.y+.022))*flutes*roll*8.;
		ROUGHNESS=.14+.12*dust;
		CLEARCOAT=1.;
	}
}
