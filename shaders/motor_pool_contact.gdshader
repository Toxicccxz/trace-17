shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

// The front and rear axles differ on each chassis. Keep four distinct
// tyre shadows at ground level, including when the sun is in front.
uniform vec2 size_m;
uniform vec3 axles;
uniform float length_m;
void fragment(){
	vec2 p=(UV-.5)*size_m;
	vec2 d=abs(p)-vec2(length_m*.418,.696);
	float dist=length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
	float occlusion=.79*(1.-smoothstep(-.14,.48,dist));
	vec2 q=vec2(min(abs(p.x-axles.x),abs(p.x-axles.y)),abs(p.y)-axles.z);
	float contact=.95*(1.-smoothstep(.066,.273,length(q*vec2(.84,1.14))));
	ALBEDO=vec3(.002,.002,.0025);
	ALPHA=1.-(1.-occlusion)*(1.-contact);
}
