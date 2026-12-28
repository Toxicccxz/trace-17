shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic;
uniform sampler2D dust_map : filter_linear_mipmap_anisotropic;
uniform bool flash_bar;
uniform bool optics;
uniform vec2 flash = vec2(0.);
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	vec3 a=texture(base_map,UV).rgb;
	vec3 response=texture(arm_map,UV).rgb;
	vec3 bumps=texture(normal_map,UV).rgb;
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
