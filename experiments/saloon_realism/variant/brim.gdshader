shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 brim_plane;
varying float above;

void vertex() {
	// The skinning pass has already placed this vertex in its current pose.
	above = dot(brim_plane, MODEL_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	if (above > 0.0) discard;
	vec4 hair = texture(strands, UV) * tint;
	ALBEDO = hair.rgb;
	ALPHA = hair.a * (1.0 - smoothstep(-0.003, 0.0, above));
	SPECULAR = 0.19;
	ROUGHNESS = 0.64;
}
