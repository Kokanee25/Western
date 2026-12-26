shader_type fog;
uniform float mass = 0.016;
uniform float seconds = 0.0;

float random_at(vec3 p) {
	p = fract(p * vec3(0.153,0.183,0.127));
	p += dot(p, p.zyx + 31.7);
	return fract((p.x+p.z)*p.y);
}

float smoke(vec3 p) {
	vec3 u = fract(p);
	u = u*u*(3.0-2.0*u);
	vec3 b = floor(p);
	vec3 d = vec3(1.0,0.0,0.0);
	return mix(mix(mix(random_at(b),random_at(b+d.xyy),u.x),
		mix(random_at(b+d.yxy),random_at(b+d.xxy),u.x),u.y),
		mix(mix(random_at(b+d.yyx),random_at(b+d.xyx),u.x),
		mix(random_at(b+d.yxx),random_at(b+d.xxx),u.x),u.y),u.z);
}

void fog() {
	// Building-space currents rise into a layer above eye height. There is
	// little suspended smoke at the floor. Keep the volume clear of outer walls.
	vec3 cell = UVW * vec3(12.65, 5.90, 13.42);
	vec3 wind = vec3(0.051,-0.027,0.032) * seconds;
	float large = smoke(cell*vec3(0.64,1.87,0.59)+wind);
	float curl = smoke(cell*vec3(1.51,4.8,1.34)+wind*2.1+large*1.8);
	float layer = smoothstep(0.38,2.17,cell.y+large*0.6);
	float edge = smoothstep(0.0,0.32,-SDF);
	DENSITY = mass * edge * (0.24+layer) * (0.49+large*0.71+curl*0.36);
	ALBEDO = vec3(0.88,0.89,0.92);
	EMISSION = vec3(0.0);
}
