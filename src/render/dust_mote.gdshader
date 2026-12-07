// A mote of dust (#1576; SunShafts' particles). Lit only by the lights' own light, never the
// ambient: the sun's shadowed light reaches it only inside a shaft, so it shows there and goes dark
// as it drifts out. Scattered forward as the shaft's air is (Henyey and Greenstein 1941). A camera-
// facing dot, never smaller than `min_px` pixels (its light spread over what it covers, so a far
// mote fades instead of flickering in and out of the raster).
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, ambient_light_disabled, specular_disabled, fog_disabled;

uniform float gain = 0.6;
uniform float lamp_share = 0.15;
uniform float phase_g = 0.55;
uniform float phase_share = 0.7;
uniform float min_px = 1.4;

varying float glow;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec4 view_c = VIEW_MATRIX * vec4(centre, 1.0);
	float depth = max(-view_c.z, 0.01);
	// One pixel's size there (metres).
	float px = 2.0 * depth / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float drawn = max(size, px * min_px);
	float life = INSTANCE_CUSTOM.y;
	glow = (size * size) / (drawn * drawn) * smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.82, 1.0, life));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * drawn, INV_VIEW_MATRIX[1] * drawn, INV_VIEW_MATRIX[2] * drawn, vec4(centre, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float dot_ = 1.0 - smoothstep(0.35, 1.0, r);
	ALBEDO = vec3(glow * dot_);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void light() {
	// Scattered toward the eye: the light's way (-LIGHT) against the way back to the camera (VIEW).
	float c = dot(-LIGHT, VIEW);
	float g = phase_g;
	float hg = (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * c, 1e-4), 1.5);
	float phase = mix(1.0, hg, phase_share);
	float share = LIGHT_IS_DIRECTIONAL ? 1.0 : lamp_share;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * phase * gain * share;
}
