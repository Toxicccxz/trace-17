shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,world_vertex_coords;
uniform sampler2D mask : filter_linear_mipmap,repeat_disable;
#include "res://shaders/meadow.gdshaderinc"
varying vec2 coord;
varying float penumbra;
varying float coverage;

void vertex() {
	vec3 origin=MODEL_MATRIX[3].xyz;
	float cell=INSTANCE_CUSTOM.x;
	coord=(UV+vec2(mod(cell,3.),floor(cell/3.)))/3.;
	float street=abs(origin.z-28.);
	float ground=street<3.5 ? -.13 : (abs(street-5.75)<.75 ? .008 : .0);
	if (drive_edge(origin.xz) <= 0.) { ground=.012; }
	if (plot_edge(origin.xz,vec2(1.96,19.695),vec2(.71,1.805)) <= 0.) { ground=.013; }
	if (plot_edge(origin.xz,vec2(2.01,16.845),vec2(1.66,1.045)) <= 0.) { ground=.016; }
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
