shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D linen : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic;
varying vec3 local;
void vertex(){
	local = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz-vec3(6.542,1.394,-1.292);
}
void fragment(){
	vec2 uv=vec2(UV.x*3.,local.y/.27);
	float warp=clamp(texture(linen,uv).g/.418,.56,1.45);
	// The bulb illuminates the centre of the cone through the weave.
	float heat=.014/max(.006,dot(local,local));
	float binding=smoothstep(.0,.012,min(local.y+.086,.105-local.y));
	float seam=smoothstep(.0,.014,min(UV.x,1.-UV.x));
	float glow=mix(.23,.96,binding)*(.78+.22*seam)*(.38+.62*heat);
	ALBEDO=vec3(.41,.30,.17)*warp;
	EMISSION=vec3(.94,.59,.27)*glow*(.30+.70*warp);
	ROUGHNESS=.87;
	SPECULAR=.14;
	NORMAL_MAP=texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH=.43;
}
