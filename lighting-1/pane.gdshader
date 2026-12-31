shader_type spatial;
render_mode cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D packed_bay : filter_linear_mipmap, repeat_disable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform sampler2D room : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 plane;
uniform vec3 center;
uniform vec2 span;
uniform vec2 tile;
uniform bool refined = true;
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}

float map_at(vec2 xy, float band, float lod) {
	vec2 uv = vec2(xy.x, 5376.0 + xy.y + 672.0 * band) / vec2(832., 8064.);
	return textureLod(packed_bay, uv, lod).b;
}

// Unpolarized dielectric reflectance at an air / glass interface.
float glass_reflection(float c) {
	const float ior = 1.52;
	float transmitted = sqrt(1. - (1. - c * c) / (ior * ior));
	float rs = (c - ior * transmitted) / (c + ior * transmitted);
	float rp = (ior * c - transmitted) / (ior * c + transmitted);
	return 0.5 * (rs * rs + rp * rp);
}

void fragment() {
	if (face.z < 0.8) discard;
	vec2 st = vec2(0.5) + vec2(1., -1.) * (world.xy - center.xy) / span;
	vec2 xy = tile + 3.5 + clamp(st, 0., 1.) * vec2(409., 329.);
	float lod = clamp(log2(max(1.0, max(length(dFdx(xy)), length(dFdy(xy))))), 0., 2.5);
	// Low frequency waviness steers the reflection. Fine dirt scatters it.
	vec2 slope = (vec2(map_at(xy, 0., max(1.25, lod)), map_at(xy, 1., max(1.25, lod))) - 0.5) * 0.022;
	float dust = map_at(xy, 2., lod);
	float edge = map_at(xy, 3., lod);
	float haze = clamp(dust * 1.24 + (1.0 - edge) * 0.38, 0.0, 1.0);
	if (refined) {
		// Uneven sheet glass. The low, elongated ripple belongs to the
		// pane, so it stays in place when the player moves.
		float phase = dot(tile, vec2(0.013, 0.021));
		slope *= vec2(0.72, 0.86);
		slope.x += 0.00135 * sin(17. * st.x + 1.9 * st.y + phase);
		slope.y += 0.00065 * sin(10. * st.y + 2.5 * st.x - phase);
		vec2 rim = min(st, 1. - st) * span;
		float border = exp2(-max(0., min(rim.x, rim.y)) / 0.027);
		float bottom = exp2(-max(0., 1. - st.y) * span.y / 0.056);
		float deposit = border + 0.65 * bottom;
		haze = clamp(dust * (0.55 + 0.70 * deposit) + 0.10 * deposit
				+ 0.21 * (1. - edge), 0., 0.92);
	}
	vec3 n = normalize(vec3(slope, 1.0));
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	vec3 ray = CAMERA_POSITION_WORLD - world;
	float cosine = clamp(dot(n, normalize(ray)), 0., 1.);
	// Air to glass, index 1.52. Sum front and rear surface reflections.
	float f = 0.0426 + 0.9574 * pow(1.0 - cosine, 5.0);
	if (refined) f = glass_reflection(cosine);
	float fresnel = 2.0 * f / (1.0 + f);
	vec2 spot = world.xy - ray.xy * (world.z - plane.z) / max(0.01, ray.z);
	vec2 uv = vec2(0.5) - (spot - plane.xy) / vec2(4.088, 2.92) - slope * vec2(2.1, 2.95);
	float blur = refined ? 0.22 + 3.6 * haze : 0.48 + 3.4 * haze;
	vec2 radius = vec2(blur) / vec2(textureSize(mirror, 0));
	vec2 across = vec2(radius.x, 0.);
	vec2 down = vec2(0., radius.y);
	vec3 reflected = texture(mirror, uv).rgb * 0.4
			+ 0.15 * (texture(mirror, uv + across).rgb + texture(mirror, uv - across).rgb
			+ texture(mirror, uv + down).rgb + texture(mirror, uv - down).rgb);
	float bend = refined ? 0.22 : 0.036;
	vec3 through = textureLod(room, SCREEN_UV + vec2(-1., 1.) * slope * bend, 0.14 + haze * 2.8).rgb;
	vec3 tint = pow(vec3(0.65, 0.75, 0.71), vec3(1.0 / max(cosine, 0.24)));
	if (refined) {
		tint = pow(vec3(0.78, 0.84, 0.80), vec3(1. / max(cosine, 0.24)));
	}
	// Both images are already lit. Only the dust and fine surface reflection
	// receive additional lighting from the game. Mirror exposure is 0.25.
	EMISSION = edge * (through * tint * (1. - fresnel) * (1. - 0.72 * haze)
			+ 4.0 * reflected * fresnel * (1. - 0.58 * haze));
	ALBEDO = vec3(0.32, 0.276, 0.208) * haze * edge;
	ROUGHNESS = mix(0.10, 0.62, haze);
	SPECULAR = 0.0;
	ALPHA = 1.0;
}

// Keep direct glints separate from the planar scene reflection.
void light() {
	float nl = max(0.0, dot(NORMAL, LIGHT));
	vec3 half_dir = normalize(LIGHT + VIEW);
	float nh = max(0.0, dot(NORMAL, half_dir));
	float a2 = pow(max(0.16, ROUGHNESS), 4.0);
	float den = nh * nh * (a2 - 1.0) + 1.0;
	float peak = min(4.0, 0.0426 * a2 / (4.0 * PI * den * den));
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * nl / PI;
	SPECULAR_LIGHT += ATTENUATION * LIGHT_COLOR * nl * peak * SPECULAR_AMOUNT;
}
