// Distances use the same world-space metres as Suburb._curb_edge and _hero_lot.
float edge_distance(vec2 p) {
	float street = abs(p.y - 22.0);
	float d = min(abs(street - 3.65), abs(street - 5.75) - 0.75);
	vec2 walk = abs(p - vec2(-1.0, 13.0)) - vec2(0.6, 2.5);
	vec2 drive = abs(p - vec2(9.0, 8.75)) - vec2(1.5, 9.75);
	vec2 bed = abs(p - vec2(0.0, 8.65)) - vec2(6.93, 0.735);
	d = min(d, min(max(walk.x, walk.y), max(drive.x, drive.y)));
	return min(d, max(bed.x, bed.y));
}

// Moisture bands are bent by the underlying drainage pattern. They agree
// across geometry and ground so the colour survives when blades fade out.
float meadow_tone(vec2 p) {
	float k = sin(p.y * 1.43 + p.x * .79) + sin(dot(p, vec2(2.21, -.78)));
	float bend = sin(p.x*.72+sin(p.y*.6)+k);
	return clamp(.50+k*.127+bend*.205+.081*sin(5.65*p.y+3.23*p.x+2.6*bend),.02,.98);
}

// Soil exposed between the pine-root scans at the four hero tree positions.
float exposed_root(vec2 p) {
	float d1=min(distance(p,vec2(-6.2,12.6)), distance(p,vec2(-15.6,12.5))*.77);
	float d2=min(distance(p,vec2(15.25,17.72)), distance(p,vec2(6.42,-11.3))*.86);
	return 1.-smoothstep(.22,.88,min(d1,d2));
}
