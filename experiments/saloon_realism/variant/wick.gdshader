shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
varying float height;

void vertex() {
	height = clamp(VERTEX.y/0.052,0.0,1.0);
}

void fragment() {
	float edge = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
	float center = smoothstep(0.05,0.98,edge);
	float mantle = smoothstep(0.015,0.19,height) * (1.0-smoothstep(0.34,1.06,height));
	float core = center * mantle;
	vec3 hue = mix(vec3(1.0,0.22,0.021),vec3(1.0,0.70,0.27),core);
	hue = mix(vec3(0.27,0.43,0.72),hue,smoothstep(0.015,0.105,height));
	float foot = smoothstep(0.0,0.08,height);
	ALBEDO = hue * (1.2 + 3.8*mantle + 4.7*core);
	ALPHA = (0.38 + 0.62*smoothstep(0.02,0.58,edge)) *
			(0.5+0.5*foot) * (1.0-smoothstep(0.65,1.0,height));
}
