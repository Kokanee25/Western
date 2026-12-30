shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Same packed image, two interpretations. The lower panels are linear data.
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D maps : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 strip; // inset-free pixel rectangle within each panel
uniform vec3 origin;
uniform vec3 span;
uniform bool siding;
uniform bool post;
uniform bool flip;

varying vec3 position_world;
varying vec3 face_world;

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face_world = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(face_world);
	vec3 right = abs(n.y) > 0.8 ? vec3(1., 0., 0.) : normalize(cross(vec3(0., 1., 0.), n));
	vec3 up = cross(n, right);
	vec3 p = (position_world - origin) / span;
	vec2 st = vec2(dot(p, right), -dot(p, up));
	if (flip) {
		st.x = -st.x;
		right = -right;
	}
	vec2 offset = strip.xy;
	if (post) {
		float side = abs(n.z) > 0.5 ? (n.z > 0. ? 0. : 2.) : (n.x > 0. ? 1. : 3.);
		offset.x += 80.0 * (flip ? 3.0 - side : side);
	}
	vec2 xy = offset + 3.5 + (strip.zw - 7.0) * clamp(st + 0.5, 0.0, 1.0);
	// Cap the footprint to avoid bleeding from adjacent jambs or map panels.
	float lod = clamp(log2(max(1.0, max(length(dFdx(xy)), length(dFdy(xy))))), 0.0, 2.5);
	vec2 uv = xy / vec2(832., 8064.);
	vec3 base = textureLod(pigment, uv, lod).rgb;
	vec3 normal = textureLod(maps, uv + vec2(0., 1./3.), lod).xyz * 2.0 - 1.0;
	vec2 finish = textureLod(maps, uv + vec2(0., 2./3.), lod).rg;

	// Intact paint has a broader continuous film. Exposed fibres and chalk
	// scatter the highlight and retain more of the scanned grain relief.
	float worn = smoothstep(0.60, 0.88, finish.g);
	float relief = mix(0.65, 1.08, worn);
	NORMAL = normalize(mat3(VIEW_MATRIX) * (right * normal.x * relief + up * normal.y * relief + n * normal.z));
	vec3 oxide = mix(vec3(0.87, 0.51, 0.49), vec3(0.90, 0.84, 0.80), worn);
	ALBEDO = base * (siding ? oxide : vec3(1.03, 1.06, 1.10));
	ROUGHNESS = clamp(finish.g * 1.12 - 0.15 + worn * 0.06 + lod * 0.026, 0.38, 0.96);
	SPECULAR = mix(0.44, 0.26, worn);
	AO = finish.r;
	AO_LIGHT_AFFECT = 0.20;
}
