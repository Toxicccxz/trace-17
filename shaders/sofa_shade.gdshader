shader_type spatial;
render_mode blend_mix,unshaded,depth_draw_never;
void fragment() {
	vec2 q=abs(UV-.5)*vec2(1.89,.95)-vec2(.71,.27);
	float d=length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.);
	ALBEDO=vec3(.008,.005,.003);
	ALPHA=.72*(1.-smoothstep(-.033,.17,d));
}
