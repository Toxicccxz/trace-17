shader_type spatial;
render_mode cull_disabled;
// Only the distant skyline uses the baked scans. Present ONE of the four
// views to the camera. Keep the chosen atlas tile constant per tree.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform float autumn = 0.85;
uniform float brightness = 1.0;

varying float vh;
varying float vcore;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 axis = normalize(MODEL_MATRIX[0].xyz);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	vec3 right = normalize(cross(vec3(0.,1.,0.),eye));
	vec3 up = normalize(cross(eye,right));
	float view = floor(fract(axis.x * 52.9 + axis.z * 43.7) * 4.);
	vec3 pos = MODEL_MATRIX[3].xyz + right * VERTEX.x * scale.x + up*VERTEX.y*scale.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos,1.);
	vh = 1.-UV.y;
	vcore = abs(UV.x-.5)*2.;
	NORMAL = normalize(vec3(UV.x-.5,.65,vh-.25));
	UV.x = (clamp(UV.x,.001,.999) + view)*.25;
}

void fragment() {
	vec4 c = texture(atlas, UV);
	if (c.a < 0.13) {
		discard;
	}
	vec3 col = c.rgb;
	float greenness = clamp((col.g - max(col.r, col.b)) * 6.0, 0.0, 1.0);
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	vec3 fall = COLOR.rgb * lum * 2.6;
	col = mix(col, fall, greenness * autumn * COLOR.a);
	// 树冠下部与中心更暗（自遮挡近似）
	col *= mix(0.55, 1.0, smoothstep(0.0, 0.8, vh)) * mix(0.75, 1.0, vcore);
	ALBEDO = col * brightness * 1.18;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.37;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	BACKLIGHT = col * 0.35;
}
