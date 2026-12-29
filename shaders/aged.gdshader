shader_type spatial;
// Scanned surface plus project-made weathering in world metres. The large
// scale stain, drips and scuffs never follow the repeat of the scan.
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 size_m = vec2(2.0);
uniform float normal_scale = 1.0;
uniform float roughness_scale = 1.0;
uniform float contrast = 1.0;
uniform bool shuffle = false;      // only for scans without courses or boards
uniform float stains = 0.35;
uniform float drips = 0.0;
uniform float cracks = 0.0;
uniform float damp = 0.0;          // tide mark rising from ground_y
uniform float ground_y = 0.0;
uniform float gloss_spread = 0.25;
uniform float speckle = 0.17;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec2 face = abs(n.y) > 0.7 ? at.xz : vec2(at.x * abs(n.z) + at.z * abs(n.x), -at.y);
	vec3 broad = texture(weather, face / 4.3 + vec2(0.17, 0.41)).rgb;
	vec3 mid = texture(weather, face.yx / 1.37 + 0.23).rgb;
	vec3 fine = texture(weather, face / 0.47).rgb;
	vec2 uv = UV / size_m;
	vec3 a = texture(diffuse_map, uv).rgb;
	vec3 r = texture(arm_map, uv).rgb;
	vec3 nm = texture(normal_map, uv).rgb;
	if (shuffle) {
		vec2 other = vec2(-uv.y, uv.x) * 0.83 + vec2(0.37, 0.61);
		float k = smoothstep(0.42, 0.58, mid.r);
		a = mix(a, texture(diffuse_map, other).rgb, k);
		r = mix(r, texture(arm_map, other).rgb, k);
		vec3 m2 = texture(normal_map, other).rgb;
		m2.xy = vec2(m2.y, 1.0 - m2.x);
		nm = mix(nm, m2, k);
	}
	vec3 mean = textureLod(diffuse_map, uv, 11.0).rgb;
	a = mean * pow(max(a / max(mean, vec3(0.003)), vec3(0.0)), vec3(contrast));
	float rise = damp * (1.0 - smoothstep(0.04, 0.85, at.y - ground_y + (broad.r - 0.5) * 0.7));
	float vertical = 1.0 - abs(n.y);
	float dirt = stains * clamp((0.54 - broad.r) * 2.1 + (0.52 - mid.r) * 0.75, -0.55, 1.0);
	float run = drips * vertical * texture(weather, face / vec2(2.6, 3.4)).b;
	float hair = cracks * smoothstep(0.10, 0.8, mid.g);
	vec3 color = a * tint.rgb;
	color *= 1.0 - dirt * vec3(0.50, 0.55, 0.62);
	color *= 1.0 - run * vec3(0.42, 0.50, 0.57);
	color *= 1.0 - rise * vec3(0.40, 0.42, 0.44);
	color *= 1.0 - 0.62 * hair;
	color *= 1.0 + (fine.r - 0.5) * speckle;
	ALBEDO = color;
	NORMAL_MAP = vec3(nm.xy + (fine.rg - vec2(0.5, 0.1)) * 0.045, 1.0);
	NORMAL_MAP_DEPTH = normal_scale;
	ROUGHNESS = clamp(r.g * roughness_scale + (mid.r - 0.5) * gloss_spread + (fine.r - 0.5) * 0.16 - 0.24 * run - 0.20 * rise, 0.14, 1.0);
	SPECULAR = 0.42;
	AO = r.r * (1.0 - 0.45 * hair);
	AO_LIGHT_AFFECT = 0.38;
}
