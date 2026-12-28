shader_type spatial;
render_mode cull_disabled;

// Poly Haven diffuse JPGs are black outside the plant. Use the matching alpha
// maps for coverage, and undo black edge filtering before lighting the blade.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D opacity_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lawn_map : source_color, filter_linear_mipmap, repeat_enable;
uniform bool deciduous = false;
uniform bool broadleaf = false;
uniform float fade_start = 13.0;
uniform float fade_end = 21.0;

#include "res://shaders/meadow.gdshaderinc"
varying float blade;
varying float variation;
varying float dryness;
varying vec2 atlas_uv;
varying vec2 turf_uv;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	variation = 0.5 + 0.5 * sin(dot(root.xz, vec2(36.5, 27.8)));
	dryness = 0.5 + 0.5 * sin(root.x * 2.13 + root.z * 1.23 + variation * 2.63);
	float fade = 1.0 - smoothstep(fade_start, fade_end, distance(root, CAMERA_POSITION_WORLD));
	atlas_uv = UV;
	turf_uv = root.xz / 1.40;
	if (deciduous) {
		float cell = INSTANCE_CUSTOM.x;
		atlas_uv = (UV + vec2(mod(cell, 3.0), floor(cell / 3.0))) / 3.0;
		VERTEX *= fade;
		blade = 1.0;
	} else {
		blade = smoothstep(0.0, broadleaf ? 0.038 : 0.060, VERTEX.y);
		float phase = dot(root.xz, vec2(1.03, 0.74)) + TIME * 1.56;
		float breeze = sin(phase) + 0.31 * sin(phase * 2.13 + root.x * 3.2);
		VERTEX.xz += vec2(0.008, 0.004) * breeze * blade * blade;
		VERTEX *= fade;
		VERTEX.y -= .003*(1.-fade);
		dryness = mix(dryness,1.-meadow_tone(root.xz),.54);
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), broadleaf ? 0.26 : 0.68));
	}
}

void fragment() {
	float mask = texture(opacity_map, atlas_uv, -0.45).r;
	if (mask < (deciduous ? 0.5 : 0.39)) { discard; }
	vec3 col = texture(albedo_map, atlas_uv, -0.45).rgb;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	if (deciduous) {
		// Dry green patches to ochre, keeping the spots and veins of the scan.
		float luminance = dot(col, vec3(0.36, 0.54, 0.1));
		vec3 dried = luminance * mix(vec3(1.45, 0.29, 0.11), vec3(1.22, 0.79, 0.25), dryness);
		col = mix(col, dried, 0.48 + 0.33 * variation);
		col *= mix(.31,.86,variation);
	} else {
		// At oblique angles a mip can be mostly black even inside the mask.
		// Keep its leaf detail but anchor the colour to a 3 cm patch of turf.
		vec3 sod = textureLod(lawn_map, turf_uv, 5.7).rgb;
		sod *= mix(vec3(0.88, 1.05, 0.90), vec3(1.70, 1.10, 0.68), dryness * dryness);
		vec3 foliage = 1.37 * col / max(mask,.52);
		// A backlit tuft can be smaller than one pixel from the pavement.
		// Don't sample a black border where the coverage texture is sparse.
		col = mix(sod, max(foliage,sod*.46), broadleaf ? .69 : .43);
		col *= mix(.83,1.32,blade)*mix(.91,1.12,variation);
		vec3 up = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
		NORMAL = normalize(mix(up, NORMAL, broadleaf ? .41 : .17));
	}
	ALBEDO = col;
	NORMAL_MAP = texture(normal_map, atlas_uv).rgb;
	NORMAL_MAP_DEPTH = (deciduous || broadleaf) ? 0.66 : 0.08;
	BACKLIGHT = col * blade * (deciduous ? 0.08 : 0.52);
	ROUGHNESS = 0.76;
	SPECULAR = 0.25;
	AO = mix(0.72, 1.0, blade);
	AO_LIGHT_AFFECT = 0.5;
}
