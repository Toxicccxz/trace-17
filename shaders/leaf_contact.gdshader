shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,world_vertex_coords;
uniform sampler2D mask : filter_linear_mipmap,repeat_disable;
varying vec2 coord;
varying float penumbra;
varying float coverage;

void vertex() {
	vec3 origin=MODEL_MATRIX[3].xyz;
	float cell=INSTANCE_CUSTOM.x;
	coord=(UV+vec2(mod(cell,3.),floor(cell/3.)))/3.;
	float street=abs(origin.z-22.);
	bool drive=origin.x>7.5 && origin.x<10.5 && origin.z>-.99 && origin.z<18.5;
	bool walk=abs(origin.x+1.)<.60 && origin.z>=10.5 && origin.z<=15.5;
	float ground=street<3.5 ? -.13 : (abs(street-5.75)<.75 ? .008 : .0);
	if(walk || drive) { ground=drive ? .012 : .01; }
	penumbra=smoothstep(.001,.036,origin.y-ground);
	coverage=1.-smoothstep(5.,10.,distance(CAMERA_POSITION_WORLD,origin));
	VERTEX.xz=origin.xz+(VERTEX.xz-origin.xz)*(1.048+.2*penumbra)*coverage;
	VERTEX.xz+=vec2(.003,-.002)*(1.+penumbra);
	VERTEX.y=ground+.0012;
}

void fragment() {
	vec2 region=abs(UV-.5);
	float fade=1.-smoothstep(.34,.50,max(region.x,region.y));
	float shape=textureLod(mask,coord,4.2+penumbra*1.45).r;
	ALBEDO=vec3(.009,.006,.004);
	ALPHA=coverage*fade*shape*mix(.62,.46,penumbra);
}
