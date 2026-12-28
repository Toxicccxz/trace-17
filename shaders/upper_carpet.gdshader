shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D nap : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D loops : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cotton : source_color,filter_linear_mipmap_anisotropic,repeat_enable;

void fragment(){
	vec2 p=UV*.85;
	float fleck=dot(texture(nap,p*2.71).rgb,vec3(.3333));
	float mottling=dot(texture(nap,p*.28+vec2(.28,.71)).rgb,vec3(.3333));
	float fibre=texture(cotton,UV*4.2).g;
	vec3 base=vec3(.32,.264,.219);
	ALBEDO=base*(.68+fleck*.93+.39*mottling+.32*fibre);
	NORMAL_MAP=texture(loops,p*2.71).rgb;
	NORMAL_MAP_DEPTH=.46;
	ROUGHNESS=.95;
	SPECULAR=.17;
	BACKLIGHT=base*.03;
}
