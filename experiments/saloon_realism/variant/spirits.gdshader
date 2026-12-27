shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 spirit : source_color;
void fragment() {
	float face = clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
	float root = smoothstep(0.0,0.11,UV.y);
	float edge = pow(1.0-face,1.65);
	float shallow = 0.29+0.80*edge+0.21*(1.0-root);
	vec3 side = spirit * shallow * vec3(0.78,1.26,1.12);
	float surface = smoothstep(0.45,0.95,abs((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).y));
	ALBEDO = side * (0.34-0.21*surface);
	ROUGHNESS = 0.26 - 0.14*surface;
	SPECULAR = 0.16;
	BACKLIGHT = side*0.28;
	// Light diffuses at the heavy heel and the edge of the meniscus.
	EMISSION = side*(0.051 + 0.145*(1.0-root) + 0.08*surface + 0.095*edge);
}
