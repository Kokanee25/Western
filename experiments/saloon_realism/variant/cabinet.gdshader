shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D oak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pore : filter_linear_mipmap, repeat_enable;

void fragment() {
	// The millwork carries a colour per board, with its own local grain.
	// Alpha marks hardware or rubbed edges. Nothing is self-illuminated.
	vec3 scan = texture(oak, UV).rgb;
	float polish = texture(pore, UV).r - 0.52;
	float oil = texture(pore, UV * vec2(0.23, 0.32)).r;
	float wear = smoothstep(0.27, 0.76, oil + 0.32 * polish);
	if (COLOR.a < 0.2) {
		vec3 old = mix(vec3(0.12,0.074,0.033), vec3(0.72,0.345,0.072), wear);
		ALBEDO = old * COLOR.rgb;
		ROUGHNESS = clamp(0.42 - 0.18 * wear + 0.24 * polish,0.22,0.53);
		METALLIC = 0.63 + 0.25 * wear;
		SPECULAR = 0.39;
	} else {
		float edge = 2.0 * (1.0 - COLOR.a);
		vec3 grain = max(vec3(0.01), (scan - vec3(0.36,0.21,0.097))*1.48
				+ vec3(0.36,0.21,0.097));
		ALBEDO = grain * COLOR.rgb * (0.88 + 0.21 * wear + 0.12 * edge);
		ROUGHNESS = clamp(0.405 + 0.56*polish - 0.097*edge,0.23,0.62);
		SPECULAR = 0.32 + 0.074*edge;
		CLEARCOAT = 0.23 + 0.19*edge;
		CLEARCOAT_ROUGHNESS = 0.39 + 0.25*polish;
	}
}
