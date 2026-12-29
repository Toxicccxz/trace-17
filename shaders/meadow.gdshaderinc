// All masks use world XZ, after Birchwood moves six metres along Z.
uniform bool period_yard = false;

float plot_edge(vec2 p, vec2 center, vec2 extent) {
	vec2 d = abs(p - center) - extent;
	return max(d.x, d.y);
}

float drive_edge(vec2 p) {
	float t = clamp((p.y-14.0)/10.5, 0., 1.);
	return max(abs(p.y-19.25)-5.25, max(mix(-3.26,-3.5,t)-p.x,p.x-mix(1.5,1.8,t)));
}

float edge_distance(vec2 p) {
	float street = abs(p.y - 28.0);
	float d = min(street - 3.65, abs(street - 5.75) - 0.75);
	d = min(d, drive_edge(p));
	d = min(d, plot_edge(p,vec2(2.96,19.695),vec2(.71,1.805)));
	d = min(d, plot_edge(p,vec2(3.11,16.845),vec2(1.56,1.045)));
	d = min(d, plot_edge(p,vec2(5.81,16.38),vec2(1.09,.58)));
	// Drives of 236 and 240.
	d = min(d, plot_edge(p,vec2(-12.735,18.63),vec2(2.905,2.87)));
	d = min(d, plot_edge(p,vec2(11.25,17.8),vec2(2.43,3.7)));
	if (period_yard) {
		d = min(d, plot_edge(p,vec2(.83,-5.32),vec2(5.93,3.36)));
		d = min(d, plot_edge(p,vec2(-4.23,6.04),vec2(.87,8.41)));
		d = min(d, plot_edge(p,vec2(-4.94,14.52),vec2(.16,.36)));
		d = min(d, plot_edge(p,vec2(-3.554,14.),vec2(.18,.37)));
	}
	return d;
}

// Moisture bands are bent by the underlying drainage pattern. They agree
// across geometry and ground so the colour survives when blades fade out.
float meadow_tone(vec2 p) {
	float k = sin(p.y * 1.43 + p.x * .79) + sin(dot(p, vec2(2.21, -.78)));
	float bend = sin(p.x*.72+sin(p.y*.6)+k);
	return clamp(.50+k*.127+bend*.205+.081*sin(5.65*p.y+3.23*p.x+2.6*bend),.02,.98);
}

// Bare soil round the mulch of the two front maples and the rear tree.
float exposed_root(vec2 p) {
	float d1=min(distance(p,vec2(7.75,19.85)), distance(p,vec2(-8.2,19.6)));
	float d2=distance(p,vec2(6.42,period_yard ? -11.3 : -5.3))*.86;
	return 1.-smoothstep(.22,.80,min(d1,d2));
}
