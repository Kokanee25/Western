shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 spirit : source_color;
uniform float seed = 0.0;
void fragment() {
	float face = abs(dot(NORMAL,VIEW));
	float root = smoothstep(0.0,0.11,UV.y);
	float edge = pow(1.0-face,1.65);
	float shallow = 0.68+0.76*edge+0.37*(1.0-root);
	vec3 side = spirit * shallow;
	float surface = smoothstep(0.45,0.95,abs(NORMAL.y));
	ALBEDO = side * (0.57+0.4*surface);
	ROUGHNESS = 0.19 - 0.08*surface;
	SPECULAR = 0.26;
	BACKLIGHT = side*1.4;
	// Light diffuses at the heavy heel and the edge of the meniscus.
	EMISSION = side*(0.085 + 0.24*(1.0-root) + 0.10*surface + 0.11*edge);
}
