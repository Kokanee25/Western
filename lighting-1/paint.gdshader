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
uniform bool refined = true;
uniform vec2 variation;
uniform bool contacts;
uniform vec4 trim[4]; // sill, head, both jambs in world XY, centre and half-size

varying vec3 position_world;
varying vec3 face_world;

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face_world = MODEL_NORMAL_MATRIX * NORMAL;
}

// Estimate the fraction of diffuse light blocked by the projecting trim.
// Project onto the wall so a change of viewpoint cannot move the contact.
float blocked(vec4 rect, float reach) {
	if (rect.z <= 0.) return 0.;
	vec2 d = max(abs(position_world.xy - rect.xy) - rect.zw, vec2(0.));
	return exp2(-length(d) / reach);
}

float contact_visibility(vec3 p, vec3 n) {
	if (siding && n.z > 0.8) {
		float sill = blocked(trim[0], position_world.y < trim[0].y ? 0.043 : 0.017);
		float frame = max(blocked(trim[1], 0.018), max(blocked(trim[2], 0.018), blocked(trim[3], 0.018)));
		float gap = max(0., (0.5 - abs(p.x)) * span.x);
		float seam = 0.26 * exp2(-gap / 0.009);
		return (1. - max(0.61 * sill, 0.44 * frame)) * (1. - seam);
	}
	if (post) {
		float foot = max(0., (p.y + 0.5) * span.y);
		return 1. - 0.52 * exp2(-foot / 0.085);
	}
	return 1.;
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
	vec2 local = clamp(st + 0.5, 0.0, 1.0);
	if (refined) {
		// The lower strips have a baked shadow boundary at row 24. Start
		// below it in all three maps and keep the live sill contact.
		bool lower = siding && (strip.y == 1920. || (strip.y == 2240. && strip.x < 384.));
		if (lower) {
			local.y = mix(0.105, 1., local.y);
		} else if (!post && !siding) {
			// Rails and jambs share scans. Cut a different length for each.
			float cut = 0.10 + 0.28 * variation.y;
			if (strip.z > strip.w) {
				local.x = cut * variation.x + local.x * (1. - cut);
			} else {
				local.y = cut * variation.x + local.y * (1. - cut);
			}
		} else if (strip.y == 2240.) {
			local.y = 0.24 * variation.x + local.y * 0.76;
		}
	}
	vec2 xy = offset + 3.5 + (strip.zw - 7.0) * local;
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
	if (refined) {
		// Keep fibre-scale contrast in bare wood. A continuous paint film
		// covers fine pores but preserves larger chips and water stains.
		vec3 broad = textureLod(pigment, uv, max(lod, 2.25)).rgb;
		base = mix(broad, base, mix(0.36, 0.68, worn));
		relief = mix(0.26, 0.62, worn);
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * (right * normal.x * relief + up * normal.y * relief + n * normal.z));
	vec3 oxide = mix(vec3(0.87, 0.51, 0.49), vec3(0.90, 0.84, 0.80), worn);
	ALBEDO = base * (siding ? oxide : vec3(1.03, 1.06, 1.10));
	ROUGHNESS = clamp(finish.g * 1.12 - 0.15 + worn * 0.06 + lod * 0.026, 0.38, 0.96);
	SPECULAR = mix(0.44, 0.26, worn);
	if (refined) {
		// Separate the reddish paint from exposed stock using the scan's
		// pigment ratio. Work in linear light, before scene exposure.
		float red = smoothstep(0.37, 0.77, 1. - base.g / max(0.001, base.r));
		float paint = siding ? red * (1. - 0.42 * worn) : 0.;
		vec3 pigment_tint = mix(vec3(0.92, 0.91, 0.89), vec3(0.59, 0.83, 0.96), paint);
		vec3 surface = base * pigment_tint;
		float value = dot(surface, vec3(0.2126, 0.7152, 0.0722));
		float fade = 0.09 + (siding ? 0.19 : 0.035) * variation.y;
		ALBEDO = mix(surface, vec3(value), fade) * mix(0.91, 1.07, variation.x);
		float fibres = finish.g - 0.66;
		ROUGHNESS = clamp(0.54 + 0.28 * worn + 0.43 * fibres
				+ 0.055 * (variation.y - 0.5) + lod * 0.018, 0.42, 0.94);
		SPECULAR = mix(0.42, 0.29, worn);
	}
	float visibility = contacts ? contact_visibility(p, n) : 1.0;
	AO = finish.r * visibility;
	// Preserve the scan's 20% direct-light influence. Attenuate the broad
	// porch fills at contacts too, as Godot treats them as direct lights.
	AO_LIGHT_AFFECT = visibility < 1.0
			? (1. - mix(1., finish.r, 0.20) * visibility) / max(0.0001, 1. - AO)
			: 0.20;
}
