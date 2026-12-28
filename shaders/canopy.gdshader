shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 shade : source_color = vec3(0.21,0.24,0.10);
uniform vec3 sunlit : source_color = vec3(0.56,0.48,0.17);

varying float zone;
void vertex() {
	vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	zone = sin(w.x*2.2+w.z*1.5) * 0.12 + sin(w.y*3.1-w.x)*0.10;
	float t = TIME * 1.63 + w.x * 0.61 + w.z * 0.54;
	VERTEX.xz += vec2(0.019,0.012) * (sin(t) + 0.36*sin(2.6*t+w.y) + 0.13*sin(5.6*t+UV.x*65.)) * UV.y;
}
void fragment() {
	float rim = clamp(UV.y,0.,1.);
	vec3 leaf = mix(shade,sunlit,clamp(UV.x*0.76+rim*.32+zone,0.,1.));
	leaf *= 0.56 + rim*.59;
	ALBEDO = leaf;
	if (!FRONT_FACING) {NORMAL = -NORMAL;}
	ROUGHNESS = 0.69;
	BACKLIGHT = leaf * vec3(1.07,0.88,0.33);
	SPECULAR = 0.24;
	AO = 0.5 + rim*0.50;
	AO_LIGHT_AFFECT = 0.3;
}
