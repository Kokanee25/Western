shader_type spatial;
// The original UVs follow the rig. Use the paint for markings and broad
// pigment, with short hairs or leather grain anchored to that same skin.
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 bay : source_color;
uniform float offset;
uniform bool leather = false;
uniform bool blanket = false;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	vec3 paint = texture(pigment, UV).rgb;
	vec2 p = UV + offset;
	float mottling = texture(grain, p * 2.8).r;
	float pores = texture(grain, p * 37.0).r;
	float relief;
	if (leather || blanket) {
		// Paler rubbed hide on the high spots, wax held in the grain.
		float scuff = smoothstep(0.47, 0.89, 0.78 * mottling + 0.22 * pores);
		float wear = texture(grain, p * vec2(9.0, 38.0)).r;
		vec3 saddle = paint * vec3(0.28, 0.32, 0.36) + vec3(0.014, 0.009, 0.006);
		ALBEDO = saddle * (0.58 + 0.31 * pores + 0.42 * mottling) + scuff * vec3(0.031, 0.016, 0.007);
		ROUGHNESS = 0.44 + 0.24 * pores - 0.07 * scuff;
		SPECULAR = 0.32;
		if (blanket) {
			ALBEDO = paint * vec3(0.68, 0.59, 0.50) * (0.48 + wear);
			ROUGHNESS = 0.94;
		}
		relief = (pores + 0.45 * wear) * 0.00045;
	} else {
		// Reduce the painted brush strokes on the barrel without blurring
		// the eyes, dark points, blaze or stockings.
		vec3 soft = texture(pigment, UV, 3.0).rgb;
		float body = smoothstep(0.017, 0.064, paint.r - paint.b)
				* (1.0 - smoothstep(0.25, 0.41, paint.r));
		float value = clamp(0.40 + 3.05 * soft.r + 0.26 * paint.r, 0.47, 1.38);
		float flow = texture(grain, p * 3.6).r - 0.5;
		float hair = texture(grain, (p + vec2(flow * 0.003, 0.0)) * vec2(64.0, 12.0)).r;
		vec3 base = mix(paint * vec3(0.46, 0.46, 0.42), bay * value, body);
		float dirt = (1.0 - smoothstep(0.04, 0.38, height + 0.14 * flow)) * (0.4 + 0.5 * mottling);
		base = mix(base, vec3(0.066, 0.044, 0.029), dirt);
		ALBEDO = base * (0.66 + 0.29 * mottling + 0.13 * pores + 0.24 * hair);
		ROUGHNESS = 0.46 + 0.16 * hair + 0.18 * dirt;
		SPECULAR = 0.25;
		RIM = 0.11;
		RIM_TINT = 0.85;
		relief = hair * 0.00041 + pores * 0.00013;
	}
	// Surface gradient in view space. The subdivided coat has no tangent array.
	vec3 a = cross(dFdy(VERTEX), NORMAL);
	vec3 b = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), a);
	vec3 slope = dFdx(relief) * a + dFdy(relief) * b;
	NORMAL = normalize(NORMAL - sign(det) * slope / max(abs(det), 1e-9));
}
