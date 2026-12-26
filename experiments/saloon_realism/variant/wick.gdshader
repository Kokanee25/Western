shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
// Set per light. The original still remains the default.
instance uniform vec2 tip_offset = vec2(0.0);
instance uniform float output_scale = 1.0;
varying float height;

void vertex() {
	height = clamp(VERTEX.y/0.052,0.0,1.0);
	VERTEX.xz += tip_offset * height * height;
	VERTEX.y *= 1.0 + (output_scale - 1.0) * height;
}

void fragment() {
	float edge = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
	float center = smoothstep(0.33,1.0,edge);
	float mantle = smoothstep(0.015,0.19,height) * (1.0-smoothstep(0.34,1.06,height));
	float core = center * mantle;
	vec3 hue = mix(vec3(1.0,0.106,0.002),vec3(1.0,0.56,0.086),core);
	hue = mix(vec3(0.15,0.28,0.67),hue,smoothstep(0.015,0.135,height));
	float foot = smoothstep(0.0,0.08,height);
	ALBEDO = hue * (0.39 + 0.54*mantle + 0.96*core) * output_scale;
	ALPHA = (0.22 + 0.78*smoothstep(0.07,0.86,edge)) *
			(0.5+0.5*foot) * (1.0-smoothstep(0.65,1.0,height));
}
