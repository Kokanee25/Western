shader_type spatial;
render_mode cull_disabled;

// The same gust runs down both streets. UV.x is flexibility, UV.y is
// the phase of one leaf or stem. The shadow pass sees the same displacement.
uniform float study_time = -1.0;
uniform bool grass = false;
uniform bool canopy = false;
varying vec3 pigment;

void vertex() {
	float t = (study_time < 0.0 ? TIME : study_time) * 1.57079633;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(t - p.x * 0.53 + p.z * 0.37) + 0.35 * sin(t * 2.0 - p.z * 1.2);
	float rustle = sin(t * 5.0 + UV.y);
	float bend = UV.x * (wind + 0.28 * rustle);
	VERTEX += vec3(0.098, -0.017, 0.036) * bend;
	pigment = COLOR.rgb * (1.0 + 0.08 * rustle * UV.x);
	if (canopy) {
		// Lower leaves near the leader receive less sky than exposed tips.
		float edge = smoothstep(1.0, 4.6, length(VERTEX.xz));
		float top = smoothstep(5.5, 10.0, VERTEX.y);
		pigment *= mix(vec3(0.32, 0.44, 0.48), vec3(0.96, 1.05, 1.04), max(edge, top));
	}
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = pigment;
	ROUGHNESS = 0.88;
	SPECULAR = 0.12;
	BACKLIGHT = pigment * (grass ? 0.24 : 0.55);
}
