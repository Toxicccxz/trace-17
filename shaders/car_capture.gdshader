shader_type spatial;
render_mode cull_disabled;
uniform sampler2D survey : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 paint : source_color=vec4(1.);
varying vec3 panel;

void vertex(){
	panel=VERTEX;
}
void fragment(){
	// Compensate for the blue cast of the overcast source photography.
	// Preserve tint in the glass, wheels, light lenses and grille.
	vec3 a=texture(survey,UV,-.6).rgb*vec3(1.13,1.02,.905);
	float luma=dot(a,vec3(.24,.67,.09));
	float body=smoothstep(.04,.21,luma)*(1.-smoothstep(.1,.2,a.r-a.b));
	float glass=step(.809,panel.y)*(1.-smoothstep(.13,.28,luma));
	float under=smoothstep(.04,.32,panel.y);
	ALBEDO=mix(a*.48,a*paint.rgb,body)*(.43+.57*under);
	METALLIC=.13*body;
	ROUGHNESS=clamp(.69-.165*body-.295*glass,.335,.83);
	SPECULAR=.27;
	CLEARCOAT=.24*under;
	CLEARCOAT_ROUGHNESS=.257;
}
