shader_type spatial;
render_mode cull_disabled;
// Only the distant skyline uses the baked scans. Present ONE of the four
// views to the camera. Keep the chosen atlas tile constant per tree.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform float autumn = 0.85;
uniform float brightness = 1.0;

varying float vh;
varying float crown_x;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 axis = normalize(MODEL_MATRIX[0].xyz);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	vec3 right = normalize(cross(vec3(0.,1.,0.),eye));
	// Keep the stem vertical on foot. Tilt only for aerial shots.
	vec3 up = normalize(mix(vec3(0.,1.,0.),cross(eye,right),smoothstep(.15,.82,abs(eye.y))));
	vec3 forward_axis = cross(right,up);
	float view = floor(fract(axis.x * 52.9 + axis.z * 43.7) * 4.);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right*scale.x,0.),vec4(up*scale.y,0.),vec4(forward_axis*scale.z,0.),MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX=mat3(VIEW_MATRIX)*mat3(right,up,forward_axis);
	vh = 1.-UV.y;
	crown_x = (UV.x-.5)*2.;
	NORMAL = normalize(vec3(crown_x,.15+vh*.72,.62));
	UV.x = (clamp(UV.x,.001,.999) + view)*.25;
}

void fragment() {
	vec4 c = texture(atlas, UV,-.43);
	float vcore=abs(crown_x);
	if (c.a < 0.13) {
		discard;
	}
	vec3 col = c.rgb;
	float greenness = clamp((col.g - col.b) * 7.75, 0.0, 1.0);
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	vec3 fall = COLOR.rgb * lum * 2.6;
	col = mix(col, fall, greenness * autumn * COLOR.a);
	// 树冠下部与中心更暗（自遮挡近似）
	col *= mix(.61,1.19,smoothstep(0.0,.95,vh))*mix(.81,1.09,vcore);
	ALBEDO = col * brightness * 1.18;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.43;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	BACKLIGHT = col * 0.35;
}
