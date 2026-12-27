shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 spirit : source_color;
void fragment() {
	float face = abs(dot(NORMAL,VIEW));
	float root = smoothstep(0.0,0.11,UV.y);
	float edge = pow(1.0-face,1.65);
	float shallow = 0.29+0.80*edge+0.21*(1.0-root);
	vec3 side = spirit * shallow * vec3(0.72,1.12,1.10);
	float surface = smoothstep(0.45,0.95,abs(NORMAL.y));
	ALBEDO = side * (0.34-0.21*surface);
	ROUGHNESS = 0.26 - 0.14*surface;
	SPECULAR = 0.16;
	BACKLIGHT = side*0.28;
	// Light diffuses at the heavy heel and the edge of the meniscus.
	EMISSION = side*(0.04 + 0.075*(1.0-root) + 0.024*surface + 0.05*edge);
}
