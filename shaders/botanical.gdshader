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
varying float sky;
varying float sunward;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float h=clamp(VERTEX.y/height_m,0.0,1.0);
	float a=sin(world.x*1.23+world.z*1.8+world.y*.76);
	float b=sin(world.y*3.55-world.z*2.3+world.x*1.34);
	float wave=sin(TIME*1.38+world.x*0.67+world.z*1.02);
	// New scanned crowns carry a sampled sky-visibility term in COLOR.
	// Meshes without COLOR use 1.0 and retain the approximate canopy shade.
	sky=clamp(COLOR.r,.22,1.);
	sunward=smoothstep(.02,.86,h*.6+.22*a+.11*b+.2);
	// Anchor the base. Smooth displacement across connected twigs.
	VERTEX.xz += vec2(.0022,.00082)*height_m*h*(wave+.19*b*sin(TIME*3.1+a));
	shade=(.51+.60*smoothstep(0.1,0.95,h)+.10*a+.075*b)*lightness*(.59+.41*sky);
	chlorophyll=clamp(season*(0.46+h*.51+.31*a+.24*b+.12*sunward),0.0,1.0);
}
void fragment() {
	float mask=texture(cutout,UV).r;
	ALPHA=mask;
	// Preserve leaf coverage as the atlas falls into coarse mip levels in the aerial view.
	float far_view=smoothstep(12.,48.,CAMERA_POSITION_WORLD.y);
	ALPHA_SCISSOR_THRESHOLD=threshold*(1.-.39*far_view);
	vec3 col=texture(pigment,UV).rgb;
	float y=dot(col,vec3(.27,.65,.08));
	vec3 golden=y*mix(vec3(1.66,1.10,.31),vec3(2.65,.65,.15),smoothstep(.57,.97,chlorophyll));
	vec3 albedo=mix(mix(col,vec3(y),.13),golden,chlorophyll)*shade;
	ALBEDO=albedo*mix(vec3(.84,.92,.92),vec3(1.09,1.04,.95),sunward);
	ROUGHNESS=.74;
	SPECULAR=.19;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
	NORMAL=normalize(n+up*.53);
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=.48;
	BACKLIGHT=albedo*vec3(.97,.81,.40)*(.45+.68*sky);
	AO=clamp(sky*.58+shade*.47,.38,1.0);
}
