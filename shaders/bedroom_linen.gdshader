shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Atlas UVs retain the artist's sculpted folds. Secondary, repeated UVs sample
// the close-range textile photographs at the scale of the weave.
uniform sampler2D folds : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D stitched : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pockets : filter_linear_mipmap_anisotropic;
uniform sampler2D yarn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thread_normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fibre_response : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color;
uniform float repeat_count;
uniform float yarn_mean;
uniform float swatch_mean;
uniform float nap;

void fragment(){
	vec2 tiled=UV*repeat_count;
	vec2 maps=texture(pockets,UV).rg;
	vec2 relief=texture(folds,UV).rg*2.-1.;
	vec2 detail=texture(thread_normals,tiled).rg*2.-1.;
	vec2 response=texture(fibre_response,tiled).rg;
	vec3 base=texture(stitched,UV).rgb;
	vec3 sample_color=texture(yarn,tiled).rgb;
	// Retain fibre contrast without introducing the scan's original dye.
	vec3 weights=vec3(.25,.56,.19);
	float stitch=dot(base,weights)/swatch_mean;
	float strand=dot(sample_color,weights)/yarn_mean;
	float value=clamp(1.+(stitch-1.)*.48+(strand-1.)*1.22,.32,1.60);
	float occlusion=smoothstep(.015,1.,maps.r);
	vec3 pigment=tint.rgb*value*(.64+.36*occlusion);
	// Cloth scatters a little extra diffuse light at oblique angles.
	float grazing=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
	ALBEDO=pigment+sqrt(pigment)*grazing*nap;
	AO=mix(.19,1.,maps.r)*mix(.60,1.,response.x);
	AO_LIGHT_AFFECT=.33;
	ROUGHNESS=clamp(.61*maps.g+.39*response.y,.67,.97);
	SPECULAR=.175;
	vec2 xy=relief*.94+detail*.59;
	NORMAL_MAP=vec3(xy,sqrt(max(.001,1.-dot(xy,xy))))*.5+.5;
	NORMAL_MAP_DEPTH=1.;
}
