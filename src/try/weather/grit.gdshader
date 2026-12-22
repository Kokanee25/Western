shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;

// Blowing sand near the eye (#1825's dust storm): the coarse grains, drawn out by their speed; the dust itself is the
// air's (the volumetric fog WeatherSky thickens).

uniform vec3 colour : source_color = vec3(0.6, 0.44, 0.28);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = clamp(1.0 - dot(p, p), 0.0, 1.0);
	ALBEDO = colour;
	ALPHA = a * 0.55 * COLOR.a * smoothstep(0.3, 1.0, length(VERTEX));
	ROUGHNESS = 1.0;
}
