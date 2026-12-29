shader_type spatial;

// Poly Haven 001 / ceiling provide broad, continuous detail. The second
// 4:1 scan is sampled at the scale of the stipple left by a paint roller.
uniform sampler2D surface_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mottling : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool ceiling = false;
// Each surface has a room rectangle and the two nearest openings. Index
// lives in vertex alpha, so even a wall with two windows stays in one draw.
uniform vec4 surfaces[108];
varying vec4 distances;
varying flat vec4 opening_a;
varying flat vec4 opening_b;
varying vec3 paint;
varying vec2 offset;

void vertex() {
	int index = int(round(COLOR.a * 255.0));
	vec4 room = surfaces[index];
	vec4 edges = vec4(VERTEX.xz - room.xy, room.zw - VERTEX.xz);
	distances = ceiling ? edges : vec4(mix(edges.yw, edges.xz, abs(NORMAL.z)), VERTEX.y - 0.602, 3.0 - VERTEX.y);
	opening_a = surfaces[index + 1];
	opening_b = surfaces[index + 2];
	paint = pow(COLOR.rgb, vec3(2.2));
	// Translate adjacent planes independently, never individual wall pieces.
	offset = vec2(0.393, 0.187) * dot(VERTEX, NORMAL);
}

float trim_distance(vec4 rect, vec2 pos) {
	vec2 d = max(rect.xy - pos, pos - rect.zw);
	return length(max(d, vec2(0.0)));
}

void fragment() {
	vec2 uv = UV / (ceiling ? 1.46 : 2.94) + offset;
	vec2 fine = UV / vec2(1.60, 0.40) - offset;
	vec2 arm = texture(surface_arm, uv).rg;
	vec2 grain = texture(grain_arm, fine).rg;
	float tone = texture(surface_color, uv).g;
	float stipple = texture(grain_color, fine).g - 0.158;
	// Keep the original variation and blemishes, decoupled from the color
	// cast in the scans. Near the skirting there is a little more handling.
	float wear = ceiling ? 0.0 : exp(-3.6 * max(distances.z, 0.0));
	float pigment = ceiling ? (tone - 0.158) * 1.55 : (tone - 0.262) * 3.8;
	pigment += stipple * 2.2 + (grain.r - 0.93) * 0.35;
	// Put the scuffed strip of the third scan just above the skirting.
	float patina = texture(mottling, UV / 3.34 + vec2(offset.x,0.0), 0.8).g - 0.365;
	pigment += patina * (ceiling ? 0.48 : 1.18 + 1.55 * wear);
	// Settlement cracks, filled nail heads, scuffs at chair height and faint
	// hand marks around the switches. None of these repeat with the scan.
	vec3 far = texture(weather, UV / 4.3 + offset.yx * 1.7).rgb;
	vec3 close = texture(weather, UV.yx / 1.37 + offset).rgb;
	float hair = ceiling ? 0.0 : smoothstep(0.10, 0.80, close.g);
	float reach = exp(-pow((distances.z - 0.60) * 2.4, 2.0));
	pigment -= 0.11 * hair * (0.35 + 0.65 * wear + 0.4 * reach);
	pigment -= 0.055 * clamp((0.52 - far.r) * 2.0, -0.4, 1.0) + 0.05 * far.b * float(!ceiling);
	float corner = min(min(distances.x, distances.y), min(distances.z, distances.w));
	float edge = min(trim_distance(opening_a, UV), trim_distance(opening_b, UV));
	if (!ceiling) {
		edge = min(edge, min(distances.z, distances.w - 0.029));
	} else {
		edge = corner - 0.027;
	}
	// A short, dark seam against woodwork and a broader falloff where the
	// room blocks the sky. Light through the windows still reaches corners.
	float contact = exp(-56.0 * max(edge, 0.0));
	float recess = exp(-5.1 * max(corner, 0.0));
	ALBEDO = paint * clamp(1.0 + pigment, 0.62, 1.22)
			* (1.0 - 0.23 * contact - 0.074 * recess) * (1.0 - vec3(0.038,0.044,0.055) * wear);
	AO = mix(1.0, arm.r * grain.r, 0.48) * (1.0 - 0.28 * recess - 0.35 * contact);
	AO_LIGHT_AFFECT = 0.31;
	vec2 broad_n = texture(surface_normal, uv).rg - 0.5;
	vec2 fine_n = texture(grain_normal, fine).rg - 0.5;
	NORMAL_MAP = vec3(0.5 + broad_n * (ceiling ? 0.24 : 0.68) + fine_n * 0.38, 1.0);
	ROUGHNESS = clamp((ceiling ? 0.84 : 0.63) + (arm.g - (ceiling ? 0.76 : 0.62)) * 1.3
			+ (grain.g - 0.666) * 1.65 - 0.04 * wear - patina, 0.48, 0.97);
	SPECULAR = ceiling ? 0.28 : 0.37;
}
