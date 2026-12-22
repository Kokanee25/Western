shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Washing on a line (#1825): held along its top edge, the drop swinging and rippling with the wind, darker and
// stiller wet. The vertex's y is 0 at the line, -`drop` at the hem.

uniform vec3 colour : source_color = vec3(0.7);
uniform float drop = 1.2;
uniform float seed = 0.0;
uniform float t = 0.0;
uniform float wind = 0.1;
uniform float wet = 0.0;

float push(vec2 p) {
	float down = clamp(-p.y / drop, 0.0, 1.0);
	float gust = 0.55 + 0.45 * sin(t * 0.7 + seed * 3.1);
	float swing = wind * gust * 0.75 * down * down * drop;
	float ripple = sin(p.x * 5.0 + t * 2.3 + seed * 7.0 - down * 3.0) * 0.05 * (0.3 + wind) * down
			+ sin(p.x * 11.0 - t * 3.7 + down * 6.0) * 0.018 * down;
	return (swing + ripple) * mix(1.0, 0.45, wet) + sin(p.x * 9.0 + seed) * 0.02;
}

void vertex() {
	vec2 p = VERTEX.xy;
	float z = push(p);
	float e = 0.02;
	float dx = (push(p + vec2(e, 0.0)) - z) / e;
	float dy = (push(p + vec2(0.0, e)) - z) / e;
	VERTEX.z += z;
	VERTEX.y += abs(z) * 0.35;
	NORMAL = normalize(vec3(-dx, -dy, 1.0));
}

void fragment() {
	ALBEDO = colour * mix(1.0, 0.62, wet);
	ROUGHNESS = mix(0.95, 0.6, wet);
	BACKLIGHT = colour * 0.35;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
