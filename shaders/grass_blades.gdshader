shader_type spatial;
render_mode cull_disabled;

// The cutout of each photographed blade is approximated by seven vertices.
// Keep a grassy, sky-facing normal on both sides at oblique viewing angles.
uniform sampler2D lawn_alb : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D green_alb : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D leaf_colour : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D leaf_relief : hint_normal,filter_linear_mipmap,repeat_disable;
uniform sampler2D leaf_scatter : source_color,filter_linear_mipmap,repeat_disable;
uniform float wind = 1.0;

#include "res://shaders/meadow.gdshaderinc"
varying vec2 ground;
varying float fresh;
varying float shade;
varying vec3 facing;
varying float scan_lod;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	ground = root.xz;
	float dist = distance(CAMERA_POSITION_WORLD,root);
	float rim = edge_distance(ground);
	float edge = smoothstep(.005,.19,rim);
	float grow = meadow_tone(ground);
	float under_tree = exposed_root(ground);
	float fade = 1.-smoothstep(6.7,11.8,dist);
	float pocket = sin(dot(ground,vec2(-9.3,13.6))+grow*8.)*.5+.5;
	float patch = smoothstep(.10,.78,.65*grow+.35*pocket);
	float rise = mix(.59,1.26,patch)*mix(1.14,1.,edge)*(1.-.9*under_tree);
	if(abs(root.z-22.)<3.65 || rim<-.015) { fade=0.; }
	fresh = clamp(.78*grow+.22*pocket-.24*(1.-edge),0.,1.);
	float phase = dot(root.xz,vec2(1.03,.74))+TIME*1.56;
	float breeze = sin(phase)+.31*sin(phase*2.13+root.x*3.2);
	// Lean in the direction of the last mower pass and then flex in the wind.
	VERTEX.xz += vec2(.005,.0023)*breeze*wind*UV.y*UV.y;
	VERTEX.y *= rise;
	VERTEX *= fade;
	VERTEX.y -= .003*(1.-fade);
	shade = mix(.88,1.,edge)*(1.-.20*under_tree);
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	scan_lod = clamp(log2(1.+3.1*dist),.9,4.0);
}

void fragment() {
	float tip=UV.y;
	float id=UV.x;
	vec3 sod=textureLod(green_alb,ground/1.4,5.).rgb;
	vec3 straw=textureLod(lawn_alb,ground/2.51,5.).rgb;
	vec3 blade=textureLod(leaf_colour,UV2,scan_lod).rgb;
	vec2 rib=textureLod(leaf_relief,UV2,scan_lod).rg*2.-1.;
	vec3 translucency=textureLod(leaf_scatter,UV2,scan_lod).rgb;
	vec3 colour=mix(straw*1.1,sod,.26+.63*fresh);
	colour=mix(colour,blade*vec3(1.25,1.12,1.18),.32);
	float dry=smoothstep(.67,1.08,id+(.52-fresh)*.56);
	colour=mix(colour,straw*vec3(1.48,1.36,1.04),dry*(.39+.61*tip));
	colour*=mix(.38,1.29,tip)*mix(.86,1.14,fract(id*4.78))*shade;
	vec3 n=normalize(facing+vec3(rib.x,0.,rib.y)*.16);
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	ALBEDO=colour;
	ROUGHNESS=.82;
	SPECULAR=.19;
	BACKLIGHT=mix(colour,translucency,.25)*(.10+.36*tip);
	AO=mix(.81,1.,tip);
	AO_LIGHT_AFFECT=.21;
}
