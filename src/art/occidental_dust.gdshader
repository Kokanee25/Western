shader_type spatial;
render_mode cull_disabled, depth_draw_never;

global uniform float weather_wet;
uniform float study_time = -1.0;
varying float amount;

// Low, soft eddies of dust blowing out of the wheel tracks. Each quad
// carries its own starting phase and size. Fade out before wrapping.
void vertex() {
	float t = (study_time < 0.0 ? TIME : study_time) * 0.25;
	float age = fract(t + COLOR.r);
	vec3 p = VERTEX + vec3(3.3, 0.19, -0.48) * age;
	p.y += 0.075 * sin(6.283185 * (age + COLOR.g));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	p += (right * (UV.x - 0.5) * 2.8 + vec3(0.0, UV.y - 0.5, 0.0)) * (0.38 + 0.54 * age);
	VERTEX = p;
	amount = sin(3.14159 * age) * (1.0 - weather_wet) * 0.12;
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	ALBEDO = vec3(0.61, 0.41, 0.23);
	ROUGHNESS = 1.0;
	ALPHA = amount * pow(max(0.0, 1.0 - dot(d, d)), 2.0);
}
