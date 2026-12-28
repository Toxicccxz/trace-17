shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never;
uniform float opacity = .56;
void fragment(){
	vec2 d = UV*2.-1.;
	float r=dot(d,d);
	float fade=1.-smoothstep(.04,1.,r);
	ALBEDO=vec3(.009,.006,.003);
	ALPHA=opacity*fade*fade;
}
