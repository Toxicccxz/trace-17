shader_type spatial;

// The source is an object atlas. Mirror a seam-free patch from the reverse
// panel to retain the scanned grain without projecting its stitching or legs.
uniform sampler2D leather : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform vec3 caramel : source_color = vec3(0.708, 0.396, 0.204);
uniform bool drinks = false;

void fragment() {
	// Positions are in panel metres. The two dark wells have actual liners
	// and floors below this opening, so their rims show parallax at eye level.
	float lip = 1.0;
	if (drinks && UV2.x > 0.0) {
		float radius = length(vec2(UV.x, abs(UV.y - 0.214) - 0.081));
		if (radius < 0.050) { discard; }
		lip = smoothstep(0.050, 0.066, radius);
	}
	vec2 p = UV + UV2.x * vec2(0.24, 0.73);
	vec2 cell = fract(p * vec2(4.2, 1.67));
	vec2 patch_uv = vec2(0.472, 0.606) + abs(cell - 0.5) * vec2(0.206, 0.632);
	vec3 texel = texture(leather, patch_uv).rgb;
	vec2 grain = texture(relief, patch_uv).rg * 2.0 - 1.0;
	grain *= sign(cell - 0.5);
	float polish = texture(arm, patch_uv).g;
	float detail = clamp((texel.r - 0.021) * 5.1, -0.094, 0.11);
	// Two lines of saddle stitching follow the accumulated length of the
	// rolled seam, with the thread fading beyond its screen resolution.
	float edge = abs(UV2.x);
	float width = max(fwidth(edge), 0.0002);
	float thread = 1.0 - smoothstep(0.00032, 0.0006 + width, abs(edge - 0.0057));
	thread *= (1.0 - smoothstep(0.00048, 0.0028, width)) *
			smoothstep(-0.65, -0.22, cos(UV2.y * 1172.0));
	float crease = (1.0 - smoothstep(0.0002, 0.0022 + width, edge)) *
			(1.0 - smoothstep(0.001, 0.006, width));
	float dye = (1.0 + detail) * (1.0 - 0.45 * crease + 0.24 * thread) *
			mix(0.58, 1.0, lip);
	ALBEDO = caramel * COLOR.rgb * dye;
	ROUGHNESS = clamp(0.165 + polish * 0.85 + 0.033 * crease, 0.46, 0.66);
	SPECULAR = 0.27;
	CLEARCOAT = 0.019;
	CLEARCOAT_ROUGHNESS = 0.62;
	NORMAL_MAP = vec3(0.5 + grain * 0.39, 1.0);
}
