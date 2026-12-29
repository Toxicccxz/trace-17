shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fibers : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool hanging = false;
uniform bool period_table = false;
varying vec2 textile;
varying float layer;

void vertex() {
	vec3 position_m = VERTEX;    // the model is authored in place, then turned
	textile = hanging ? position_m.xy + vec2(5.689, -0.880) : position_m.xz + vec2(4.30, -1.30);
	layer = position_m.y;
}

// Distances are in metres so the dyed yarns wrap around the hem at
// their real width. Prefilter the narrow lines as they recede.
float rule(float d, float width) {
	float aa = max(fwidth(d) * 0.65, 0.0001);
	return 1.0 - smoothstep(width - aa, width + aa, abs(d));
}

// Contact darkening below the foot rings of the glasses and plates.
float contact(vec2 offset, float radius, float strength) {
	float d = length(offset);
	return 1.0 - strength * (1.0 - smoothstep(radius * 0.79, radius + 0.017, d));
}

void fragment() {
	vec2 uv = textile / 0.48;
	vec3 yarn = texture(cloth, uv).rgb;
	vec2 fiber = texture(fibers, uv).xy * 2.0 - 1.0;
	vec2 maps = texture(arm, uv).rg;
	vec2 hem = vec2(0.810, 0.445) - abs(textile);
	float d = min(hem.x, hem.y) + fiber.y * 0.00054;
	float border = rule(d - 0.031, 0.0045) + rule(d - 0.042, 0.0012)
		+ rule(d - 0.0215, 0.0012) + 0.63 * rule(d - 0.055, 0.0009);
	vec2 band = (fract((textile + fiber * 0.0005) / 0.044 + 0.5) - 0.5) * 0.044;
	float checks = rule(band.x, 0.0013) + rule(band.y, 0.0013);
	vec3 dye = mix(vec3(0.83, 0.94, 1.00), vec3(0.048, 0.127, 0.157), clamp(border, 0.0, 1.0));
	if (hanging) {
		float rim = textile.y + 0.011 * sin(27.0 * textile.x) + 0.005 * sin(74.0 * textile.x);
		float stripe = rule(rim - 0.027, 0.004) + rule(rim - 0.039, 0.0016);
		dye = mix(vec3(0.063, 0.244, 0.268), vec3(0.82, 0.90, 1.0), stripe);
	}
	float shade = .96;
	// Slight puckering along the woven hem. Keep the thread pattern stable
	// as the view moves from the doorway into the close-up.
	float ripple=sin(74.*textile.x+sin(18.*textile.y))*sin(31.*textile.y-5.3*textile.x);
	float creases=exp(-d*18.)*ripple;
	if (!hanging) {
		if (period_table) {
			vec2 p = textile - vec2(.47, .02);
			vec2 local = mat2(vec2(.704, .710), vec2(-.710, .704)) * p;
			float bag = length(max(abs(local) - vec2(.118,.023), vec2(0.)));
			shade *= mix(.37,1.,smoothstep(.026,.064,bag));
			shade *= contact(textile - vec2(-.48,-.21),.045,.57);
			shade *= contact(textile - vec2(-.38,.23),.048,.55);
			shade *= contact(textile - vec2(-.07,-.20),.037,.48);
		} else {
			shade *= contact(textile - vec2(-0.10, -0.25), 0.039, 0.35);
			shade *= contact(textile - vec2(0.45, 0.25), 0.039, 0.35);
			shade *= contact(textile - vec2(0.25, -0.10), 0.045, 0.59);
			shade *= contact(textile - vec2(-0.49, -0.265), 0.123, 0.53);
			shade *= contact(textile - vec2(-0.38, 0.258), 0.123, 0.53);
			shade *= contact((textile-vec2(.03,.07))*vec2(.60,1.3),.017,.51);
			shade *= contact((textile-vec2(.62,-.15))*vec2(.80,1.0),.063,.35);
			shade *= contact(textile-vec2(.26,-.091),.058,.31);
		}
		shade *= .93 + .07 * maps.r + .042*creases;
		fiber.x += .12*creases+.035*ripple;
		if (layer > 1.312 && abs(textile.y) < 0.35) {
			bool near_chair = textile.y > 0.0;
			vec2 fold = textile - (near_chair ? vec2(-0.634, 0.23) : vec2(-0.234, -0.25));
			float angle = near_chair ? 0.16 : -0.01;
			float along = abs(fold.y * cos(angle) + fold.x * sin(angle));
			float stripe = rule(along - 0.078, 0.0038) + rule(along - 0.068, 0.0013);
			dye = mix(vec3(0.086, 0.218, 0.248), vec3(0.82, 0.86, 0.85), stripe);
			shade *= mix(0.45, 1.0, smoothstep(1.313, 1.319, layer));
		}
	}
	ALBEDO = yarn * dye * (1.0 - checks * 0.174) * shade*.82;
	vec3 relief = hanging ? vec3(fiber, 0.0) : vec3(fiber.x, 0.0, -fiber.y);
	vec3 detail = (VIEW_MATRIX * MODEL_MATRIX * vec4(relief, 0.0)).xyz;
	NORMAL = normalize(NORMAL + detail * 0.69);
	AO = maps.r;
	ROUGHNESS = clamp(maps.g * 1.05, 0.68, 0.98);
	SPECULAR = 0.20;
}

