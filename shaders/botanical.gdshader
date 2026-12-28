shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The atlas carries actual reflectance, vein relief and photographed cutouts.
// Use broad changes of hue within each crown instead of tinting the whole tree.
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D cutout : filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic;
uniform float season;
uniform float height_m;
uniform float lightness=1.0;
uniform float threshold=0.33;
varying float shade;
varying float chlorophyll;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float h=clamp(VERTEX.y/height_m,0.0,1.0);
	float a=sin(world.x*1.23+world.z*1.8+world.y*.76);
	float b=sin(world.y*3.55-world.z*2.3+world.x*1.34);
	float wave=sin(TIME*1.81+world.x*0.67+world.z*1.02);
	// Anchor the base. Smooth displacement across connected twigs.
	VERTEX.xz += vec2(.0024,.0011)*height_m*h*(wave+.23*b*sin(TIME*3.1+a));
	shade=(.56+.54*smoothstep(0.1,0.95,h)+.081*a+.07*b)*lightness;
	chlorophyll=clamp(season*(0.51+h*.46+.24*a+.21*b),0.0,1.0);
}
void fragment() {
	float mask=texture(cutout,UV).r;
	ALPHA=mask;
	ALPHA_SCISSOR_THRESHOLD=threshold;
	vec3 col=texture(pigment,UV).rgb;
	float y=dot(col,vec3(.27,.65,.08));
	vec3 golden=y*mix(vec3(1.53,1.12,.34),vec3(2.02,.68,.18),smoothstep(.64,1.0,chlorophyll));
	vec3 albedo=mix(mix(col,vec3(y),.13),golden,chlorophyll)*shade;
	ALBEDO=albedo;
	ROUGHNESS=.74;
	SPECULAR=.19;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
	NORMAL=normalize(n+up*.42);
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=.48;
	BACKLIGHT=albedo*vec3(.73,.66,.33);
	AO=clamp(shade+.09,.42,1.0);
}
