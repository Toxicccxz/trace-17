shader_type spatial;
render_mode diffuse_burley;
// District metres. The two scans only supply aggregate; seams, sealant, trench
// cuts, gutter pan and oil are placed once along the actual street.
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D base_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D base_arm : filter_linear_mipmap_anisotropic;
uniform sampler2D wear_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wear_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D wear_arm : filter_linear_mipmap_anisotropic;
uniform sampler2D weather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool roadway = false;
uniform float side_street = 28.7;
varying vec3 spot;

void vertex() { spot = VERTEX; }

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

float line(float d, float radius, float px) {
	return 1.0 - smoothstep(radius - px * 0.6, radius + px * 0.6 + 0.0015, abs(d));
}

void fragment() {
	vec2 p = spot.xz;
	float px = max(max(fwidth(p.x), fwidth(p.y)), 0.0003);
	vec3 broad = texture(weather, p / 11.3 + 0.21).rgb;
	vec3 mid = texture(weather, p.yx / 2.9 + 0.47).rgb;
	vec3 near = texture(weather, p / 0.83).rgb;
	vec3 fine = texture(weather, p.yx / 0.23).rgb;
	bool upright = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) < 0.5;
	float axis = abs(mod(p.y + 28.0, 100.0) - 50.0);
	bool minor = p.y > -74.5 && p.y < 17.0 && abs(p.x - side_street) < 3.52;
	float across = minor ? p.x - side_street : mod(p.y + 28.0, 100.0) - 50.0;
	float along = minor ? p.y : p.x;
	axis = minor ? abs(across) : axis;
	float k = smoothstep(0.40, 0.60, mid.r);
	vec2 uv = p / (roadway ? 2.3 : 1.7);
	vec2 uv2 = vec2(-p.y, p.x) / (roadway ? 3.1 : 2.3) + 0.37;
	vec3 n = mix(texture(base_n, uv).xyz, texture(wear_n, uv2).xyz, k);
	vec3 arm = mix(texture(base_arm, uv).rgb, texture(wear_arm, uv2).rgb, k);
	// Each scan is levelled by its own mean, so the blend leaves no patches.
	const vec3 LUMA = vec3(0.30, 0.59, 0.11);
	float grit = mix(dot(texture(base_map, uv).rgb, LUMA) / max(dot(textureLod(base_map, uv, 9.0).rgb, LUMA), 0.01),
			dot(texture(wear_map, uv2).rgb, LUMA) / max(dot(textureLod(wear_map, uv2, 9.0).rgb, LUMA), 0.01), k);
	grit = clamp(mix(1.0, grit, 0.72), 0.45, 1.7);
	float r = arm.g;
	// Same for roughness: at a grazing angle two scans would read as puddles.
	if (roadway) {
		float level = mix(textureLod(base_arm, uv, 9.0).g, textureLod(wear_arm, uv2, 9.0).g, k);
		r = 0.80 + (r - level) * 0.8 + (mid.r - 0.52) * 0.10;
	}
	float cavity = arm.r;
	vec3 color;
	float gloss = 0.0;
	if (roadway) {
		bool drive = spot.y > -0.05;
		color = vec3(0.071, 0.071, 0.074) * grit * (0.72 + 0.56 * broad.r) * (0.86 + 0.28 * mid.r);
		// Sun-bleached stone tops against the binder.
		color += vec3(0.050, 0.047, 0.043) * smoothstep(0.60, 0.92, fine.r) * (1.0 - smoothstep(0.003, 0.02, px));
		float seal = 0.0;
		float crack = 0.0;
		if (!drive) {
			float side = across + 0.16 * sin(along * 0.23) + (mid.r - 0.5) * 0.10;
			float path = 1.0 - smoothstep(0.0, 0.42, abs(abs(abs(side) - 1.62) - 0.74));
			color *= 1.0 + 0.17 * path;
			r -= 0.10 * path;
			color *= 1.0 - 0.17 * (1.0 - smoothstep(0.0, 0.5, abs(abs(side) - 1.62)));
			// Paving joint down the crown. Sealed in runs, open elsewhere.
			float crown = across + (mid.r - 0.5) * 0.055 + (near.r - 0.5) * 0.018;
			float sealed = smoothstep(0.42, 0.50, texture(weather, vec2(along / 17.0, 0.3)).r);
			seal = max(seal, sealed * line(crown, 0.037 + 0.018 * (near.r - 0.5), px));
			crack = max(crack, (1.0 - sealed) * line(crown, 0.006, px));
			// Thermal cracks across the lanes, about every eight metres.
			for (int i = 0; i < 2; i++) {
				float pitch = i == 0 ? 8.3 : 13.7;
				float bend = (texture(weather, vec2(across / 6.1, float(i) * 0.37)).r - 0.5) * 1.5
						+ (texture(weather, vec2(across / 1.3, 0.7)).r - 0.5) * 0.24;
				float t = along + bend;
				float cell = floor(t / pitch);
				float where = (0.25 + 0.5 * hash(vec2(cell, float(i) + (minor ? 31.0 : 2.0)))) * pitch;
				float gap = t - cell * pitch - where;
				float kind = hash(vec2(cell, 5.0 + float(i)));
				float reach = step(abs(across), kind > 0.72 ? 1.2 : 4.0);
				seal = max(seal, step(0.38, kind) * reach * line(gap, 0.039 + 0.026 * (near.r - 0.5), px));
				crack = max(crack, step(kind, 0.62) * reach * line(gap, 0.0065 + 0.006 * near.r, px));
			}
			// Trench reinstatement: a finer, darker rectangle with tacked edges.
			float block = floor(along / 24.0);
			vec2 cut = vec2(along - (block + 0.3 + 0.4 * hash(vec2(block, 9.0))) * 24.0, across - (hash(vec2(block, 4.0)) - 0.5) * 3.2);
			vec2 size = vec2(0.7 + 1.5 * hash(vec2(block, 14.0)), 0.6 + 0.7 * hash(vec2(block, 21.0)));
			vec2 q = abs(cut) - size + (near.r - 0.5) * 0.02;
			float inside = 1.0 - smoothstep(-0.01, 0.01 + px, max(q.x, q.y));
			inside *= step(0.35, hash(vec2(block, 77.0)));
			color = mix(color, vec3(0.043, 0.043, 0.046) * (0.7 + 0.6 * near.r) * (0.75 + 0.35 * grit), inside * 0.86);
			seal = max(seal, step(0.35, hash(vec2(block, 77.0))) * line(max(q.x, q.y), 0.026, px));
			crack = max(crack, smoothstep(0.16, 0.62, mid.g) * (1.0 - inside) * 0.30);
		} else {
			// Sealed domestic asphalt: blacker, rolled, with a ragged edge.
			color *= vec3(0.62, 0.62, 0.65);
			crack = max(crack, smoothstep(0.24, 0.72, mid.g) * 0.34);
			r -= 0.07;
		}
		// Drips under parked engines and along the tracks.
		float oil = smoothstep(0.74, 0.86, texture(weather, p / 1.61 + 0.77).r) * smoothstep(0.54, 0.68, broad.r);
		oil = max(oil, smoothstep(0.76, 0.84, near.r) * smoothstep(0.62, 0.74, mid.r) * 0.6);
		color *= 1.0 - 0.40 * oil;
		gloss = max(gloss, oil * 0.55);
		color *= 1.0 - 0.72 * crack;
		cavity *= 1.0 - 0.6 * crack;
		color = mix(color, vec3(0.018, 0.018, 0.020) * (0.8 + 0.5 * fine.r), seal * 0.93);
		n = mix(n, vec3(0.5, 0.5, 1.0), seal * 0.72);
		gloss = max(gloss, seal * 0.72);
		if (!drive && (minor || abs(axis) < 3.6)) {
			// Cast gutter pan in front of the curb.
			float pan = smoothstep(3.185 - px, 3.20 + px, axis + (near.r - 0.5) * 0.012);
			vec3 cement = vec3(0.255, 0.247, 0.228) * (0.62 + 0.68 * mid.r) * (0.75 + 0.30 * grit);
			float bay = line(fract(along / 3.0) * 3.0 - 1.5, 0.006, px);
			cement *= 1.0 - 0.6 * bay;
			// Silt, brake dust and tannin settle against the face of the curb.
			float silt = smoothstep(3.28, 3.50, axis + (mid.r - 0.5) * 0.24);
			cement = mix(cement, vec3(0.062, 0.050, 0.036) * (0.6 + 0.8 * near.r), silt * 0.82);
			color = mix(color, cement, pan);
			gloss *= 1.0 - pan;
			color *= 1.0 - 0.7 * line(axis - 3.19, 0.006, px);
		}
		r = mix(r, 0.30 + 0.20 * near.r, gloss);
	} else {
		bool walk = !upright && axis > 4.94 && axis < 6.56;
		float pour = walk ? floor(along / 1.5) : floor(along / 3.0);
		float tone = hash(vec2(pour, sign(across) + (minor ? 7.0 : 0.0)));
		color = vec3(0.268, 0.261, 0.243) * mix(1.0, grit, 0.62) * (0.66 + 0.62 * mid.r) * (0.80 + 0.38 * broad.r) * (0.84 + 0.30 * tone);
		// Broom drag across the walk, a smooth tooled border round each bay.
		float seam_x = abs(fract(along / (walk ? 1.5 : 3.0) + 0.5) - 0.5) * (walk ? 1.5 : 3.0);
		float seam_z = walk ? 0.75 - abs(axis - 5.75) : 1.0;
		float border = min(seam_x, seam_z);
		float tooled = walk ? 1.0 - smoothstep(0.050, 0.058, border) : 0.0;
		float broom = texture(weather, vec2(along / 0.047, across / 1.9)).r - 0.5;
		broom *= (1.0 - tooled) * (1.0 - smoothstep(0.002, 0.010, px));
		color *= 1.0 + broom * 0.22;
		color *= 1.0 + 0.06 * tooled;
		float seam = line(seam_x, 0.0048 + 0.003 * near.r, px) * (1.0 - smoothstep(0.03, 0.12, px));
		if (upright) seam *= 0.8;
		float hair = smoothstep(0.14, 0.62, texture(weather, p / 1.9 + tone * 3.0).g) * step(0.52, tone);
		color *= 1.0 - 0.74 * seam;
		color *= 1.0 - 0.58 * hair;
		cavity *= 1.0 - 0.5 * max(seam, hair);
		// Leaf tannin, gum, iron and soil creeping in from the turf.
		float soil = 1.0 - smoothstep(0.0, 0.20, seam_z + (near.r - 0.5) * 0.17);
		color *= mix(vec3(1.0), vec3(0.48, 0.41, 0.31), soil * 0.62 * float(walk));
		float tannin = smoothstep(0.59, 0.72, texture(weather, p.yx / 0.71 + 0.31).r) * smoothstep(0.44, 0.62, mid.r);
		color *= mix(vec3(1.0), vec3(0.60, 0.49, 0.36), tannin * 0.75);
		vec2 spit = floor(p / 0.37);
		float gum = step(0.93, hash(spit)) * (1.0 - smoothstep(0.011, 0.017 + px, length(fract(p / 0.37) - 0.5) * 0.37));
		color *= 1.0 - 0.55 * gum * float(walk);
		if (upright) {
			// Curb face: tyre rubber, splash and spalled arris.
			float h = clamp((spot.y + 0.13) / 0.13, 0.0, 1.0);
			color *= mix(vec3(0.42, 0.37, 0.30), vec3(1.0), smoothstep(0.05, 0.8, h + (near.r - 0.5) * 0.9));
			color *= 1.0 - 0.45 * smoothstep(0.52, 0.7, texture(weather, vec2(p.x / 1.3, h * 0.12)).r);
		}
		n.xy += vec2(broom * 0.22, 0.0);
		r = clamp(r * 0.95 + 0.05, 0.62, 0.98);
	}
	ALBEDO = color;
	ROUGHNESS = clamp(r + (fine.r - 0.5) * 0.14, 0.22, 1.0);
	SPECULAR = 0.40;
	AO = cavity;
	AO_LIGHT_AFFECT = 0.46;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = roadway ? 1.15 : 0.9;
}
