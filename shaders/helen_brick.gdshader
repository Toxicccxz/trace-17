shader_type spatial;
// Keep the scanned joint normals. The rear elevation has the muted buff colour of
// the masonry in the court photo, with a darker course where water collects.
uniform sampler2D diffuse_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stains : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz; }
void fragment(){
 vec2 st = UV / vec2(2.88,2.95);
 vec3 pigment = texture(diffuse_map,st).rgb;
 vec3 response = texture(arm,st).rgb;
 vec3 oxide = vec3(0.99,1.75,2.38)*pigment;
 vec3 ochre = vec3(1.,.765,.545)*dot(pigment,vec3(.59,.32,.09));
 float shift = texture(stains,st*.317).r;
 float base = 1.-smoothstep(.22,.96,at.y+.13*shift);
 float joint = 1.-smoothstep(.008,.037,pigment.r-pigment.b);
 vec3 brick = mix(ochre,oxide,clamp(.09+.63*shift,0.,.44));
 brick = mix(brick,pigment*vec3(.76,.82,.86),joint);
 ALBEDO = brick*(.845 + .38*shift - .27*base);
 ROUGHNESS = clamp(response.g*.91,.5,.99);
 SPECULAR = .29;
 NORMAL_MAP = texture(normal_map,st).xyz;
 NORMAL_MAP_DEPTH = .76;
 AO = response.r;
 AO_LIGHT_AFFECT = .35;
}
