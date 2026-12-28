shader_type spatial;
render_mode unshaded;
// A simulated small CRT with a regional weather graphic. Use the same
// licensed satellite texture as the map, without any recorded broadcast.
uniform sampler2D region : source_color,filter_linear_mipmap;

void fragment() {
	vec2 p = UV - .5;
	vec2 uv = p*(1.0+.055*dot(p,p)) + .5;
	float t = floor(TIME*24.0)/24.0;
	vec3 map = texture(region,uv*vec2(.84,.63)+vec2(.1+.04*sin(t*.085),.19)).rgb;
	float lake = smoothstep(.004,.033,map.b-map.r);
	vec3 col = mix(map*vec3(1.45,1.61,1.54)+vec3(.046,.068,.025),vec3(.04,.17,.41),lake);
	if(uv.y>.81) col = mix(vec3(.025,.06,.19),vec3(.165,.284,.42),uv.x);
	if(abs(uv.y-.81)<.007) col = vec3(.87,.64,.16);
	float scan = .95+.05*cos(uv.y*850.0);
	float edge = 1.-smoothstep(.49,.51,max(abs(uv.x-.5),abs(uv.y-.5)));
	ALBEDO = 1.38*col*edge*scan*(1.-dot(p,p)*1.16);
}
