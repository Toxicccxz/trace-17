shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 dye : source_color;
uniform int pattern = 0;
uniform float metres = 0.46;

// Widths are specified in metres. Integrate the smallest threads over a pixel.
float stripe(float dist, float half_width, float footprint) {
	float edge = max(0.0003, footprint * 0.56);
	return 1.0 - smoothstep(half_width - edge, half_width + edge, dist);
}

void fragment() {
	vec2 uv = UV / metres;
	vec2 fw = fwidth(UV);
	vec3 texel = texture(cloth, uv).rgb;
	vec3 fibre = texture(weave, uv).rgb;
	vec3 orm = texture(arm, uv).rgb;
	float luma = dot(texel, vec3(0.25, 0.56, 0.19));
	float mottling = texture(cloth, uv * 0.24 + vec2(0.153, 0.678)).g;
	vec3 color = dye.rgb;
	float stitching = 1.0;

	if (pattern == 1) {
		// Narrow woven ticking on the shams and bed base.
		float d = abs(mod(UV.y + 0.009, 0.018) - 0.009);
		color *= 1.0 - stripe(d, 0.0024, fw.y) * 0.5;
		color *= 1.0 - stripe(abs(d - 0.0051), 0.00064, fw.y) * 0.37;
	}
	if (pattern == 2) {
		// A loose quilt stitched diagonally, including the puckering near the needle line.
		vec2 bias = vec2(UV.x + UV.y, UV.x - UV.y) * 0.707107;
		vec2 d = mod(bias + 0.083, 0.166) - 0.083;
		vec2 a = abs(d);
		float seam = min(a.x, a.y);
		float thread = stripe(seam, 0.0012, length(fw));
		stitching = 1.0 - 0.21 * thread - 0.18 * exp(-seam * 86.0);
		vec2 pull = sign(d) * exp(-a * 108.0) * smoothstep(vec2(0.0), vec2(0.004), a);
		fibre.xy -= vec2(pull.x + pull.y, pull.x - pull.y) * 0.18;
	}
	if (pattern == 3) {
		// Brushed wool throw, old ochre borders and paired dark stripes.
		float edge = abs(UV.x - 0.32);
		float broad = stripe(abs(edge - 0.212), 0.029, fw.x);
		float thin = stripe(abs(abs(edge - 0.212) - 0.045), 0.0042, fw.x);
		float gold = stripe(abs(edge - 0.212), 0.004, fw.x);
		color = mix(color, vec3(0.052, 0.070, 0.067), broad * 0.92 + thin * 0.78);
		color = mix(color, vec3(0.32, 0.153, 0.046), gold * 0.87);
	}
	if (pattern == 4) {
		vec2 d = abs(mod(UV + 0.035, 0.07) - 0.035);
		float x = stripe(d.x, 0.015, fw.x);
		float y = stripe(d.y, 0.015, fw.y);
		float light = max(stripe(abs(d.x - 0.021), 0.0015, fw.x), stripe(abs(d.y - 0.021), 0.0015, fw.y));
		color = mix(color, vec3(0.016, 0.021, 0.023), 0.47 * (x + y));
		color = mix(color, vec3(0.49, 0.356, 0.21), light * 0.47);
	}
	float yarn = 1.0 + (luma - 0.425) * 2.93 + (mottling - 0.404) * 0.82;
	ALBEDO = color * clamp(yarn, 0.54, 1.59) * stitching * COLOR.r;
	ROUGHNESS = 0.76 + 0.23 * orm.g;
	SPECULAR = 0.21;
	AO = orm.r * mix(0.45, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.21;
	NORMAL_MAP = fibre;
	NORMAL_MAP_DEPTH = 0.78;
	RIM = 0.075;
	RIM_TINT = 0.72;
}
