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

// Low-frequency variation in moisture. Shared by the close blades and turf.
float meadow_tone(vec2 p) {
	float k = sin(p.y * 1.43 + p.x * 0.79) + sin(dot(p, vec2(2.21, -0.78)));
	return 0.5 + k * 0.14 + 0.22 * sin(p.x * 0.72 + sin(p.y * 0.6) + k);
}
