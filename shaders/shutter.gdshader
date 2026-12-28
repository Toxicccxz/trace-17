shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal,filter_linear_mipmap_anisotropic;
void fragment(){
	vec2 uv=UV/.94;
	vec3 flakes=texture(pigment,uv).rgb;
	float chalk=dot(flakes,vec3(.23,.68,.09));
	float wear=1.-smoothstep(.005,.024,chalk);
	ALBEDO=mix(vec3(.031,.060,.052)*(.85+chalk*1.2),vec3(.095,.079,.044),wear*.34);
	NORMAL_MAP=texture(grain,uv).rgb;
	NORMAL_MAP_DEPTH=.38;
	SPECULAR=.29;
	ROUGHNESS=.66+wear*.16;
}
