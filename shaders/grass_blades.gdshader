shader_type spatial;
render_mode cull_disabled;

// Blade roots stay fixed. The glTF plants and these ribbons sway in the same breeze.
uniform sampler2D lawn_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lawn_mix = 0.24;
uniform float lawn_size = 2.0;
uniform float wind = 1.0;
uniform vec3 tint : source_color = vec3(1.0);

#include "res://shaders/meadow.gdshaderinc"
varying vec2 ground;
varying float fresh;
varying float shade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	ground = root.xz;
	fresh = meadow_tone(ground);
	float edge = smoothstep(0.0, 0.17, edge_distance(ground));
	float dist = distance(CAMERA_POSITION_WORLD, root);
	float fold = 1.0 - smoothstep(7.0, 12.0, dist);
	float rise = mix(0.74, 1.0, edge) * mix(0.99, 1.30, fresh);
	float phase = dot(root.xz, vec2(1.03, 0.74)) + TIME * 1.56;
	float breeze = sin(phase) + 0.31 * sin(phase * 2.13 + root.x * 3.2);
	VERTEX.y *= rise * fold;
	VERTEX.xz += vec2(0.006, 0.003) * breeze * wind * UV.y * UV.y;
	if (abs(root.z - 22.0) < 3.65 || edge_distance(ground) < -0.015) { VERTEX.y -= 0.4; }
	shade = mix(0.81, 1.0, edge);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.72));
}

void fragment() {
	float tip = UV.y;
	float id = UV.x;
	vec3 sod = textureLod(green_alb, ground / 1.14 + vec2(id * 0.09), 4.4).rgb;
	vec3 thatch = textureLod(lawn_alb, ground / lawn_size + vec2(0.17, id * 0.13), 3.7).rgb;
	vec3 col = mix(sod, thatch, lawn_mix * (1.15 - fresh));
	col *= mix(vec3(1.04, 0.93, 0.79), vec3(0.82, 1.09, 0.97), fresh);
	float dry = smoothstep(0.71, 1.0, id + (0.48 - fresh) * 0.32);
	col = mix(col, vec3(0.33, 0.219, 0.087), dry * smoothstep(0.2, 1.0, tip));
	col *= mix(0.35, 1.76, tip) * mix(0.74, 1.26, fract(id * 4.78)) * shade;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = col * tint;
	ROUGHNESS = 0.74;
	SPECULAR = 0.26;
	BACKLIGHT = col * tip * 0.58;
	AO = mix(0.55, 1.0, tip);
	AO_LIGHT_AFFECT = 0.46;
}
