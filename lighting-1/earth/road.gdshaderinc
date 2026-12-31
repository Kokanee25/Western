// The whole 256 x 16 m strip is sampled in world space. R is the signed
// surface profile, G compaction, B loose dust and A exposed aggregate.
uniform sampler2D street_wear : filter_linear_mipmap_anisotropic, repeat_disable;

vec2 street_uv(vec2 p) {
	return (p + vec2(125.5, 8.0)) / vec2(256.0, 16.0);
}

float street_fade(vec2 p) {
	return (1.0 - smoothstep(7.25, 8.0, abs(p.y)))
	     * (1.0 - smoothstep(124.0, 127.5, abs(p.x - 2.5)));
}

// Called for the original point, both parallax steps and the sun ray.
// The shadow pass changes only 'across', so take Z from that argument.
float road_profile(vec2 xz, float across, float cls, float half_w,
		out float lane_mid, out float travel, out float crown) {
	vec2 p = vec2(xz.x, across);
	float fade = street_fade(p);
	if (cls < 0.5 || cls > 1.5 || fade <= 0.0) {
		return valley_profile(xz, across, cls, half_w, lane_mid, travel, crown);
	}
	vec2 profile = textureLod(street_wear, street_uv(p), 0.0).rg;
	float h = profile.r - 192.0 / 255.0;
	travel = profile.g;
	lane_mid = travel * (1.0 - smoothstep(0.035, 0.14, -h));
	crown = 0.0;
	if (fade < 1.0) {
		float middle;
		float packed;
		float ridge;
		float base = valley_profile(xz, across, cls, half_w, middle, packed, ridge);
		h = mix(base, h, fade);
		travel = mix(packed, travel, fade);
		lane_mid = mix(middle, lane_mid, fade);
	}
	return h;
}

void street_soil(inout Layer ground, vec2 p, float road, float travel, float rut_h,
		float gather, float px) {
	float amount = road * street_fade(p);
	vec4 wear = texture(street_wear, street_uv(p));
	float depth_here = mix(rut_h, wear.r - 192.0 / 255.0, smoothstep(.02, .09, px));
	float track = smoothstep(.025, .38, -depth_here);
	float dust = wear.b * (1.0 - .68 * track);
	// Use the game's gritty trail scan at a smaller grain size on the road.
	// Let the tops of the stones poke through patches of finer material.
	Layer grit = layer(trail_albedo, trail_normal, trail_rough, p, trail_m * .58);
	float relief = (grit.height - .22) * (1.0 - smoothstep(.012, .066, px));
	float exposed = smoothstep(.06, .98, wear.a + .62 * relief + .17 * gather);
	float gravel = (.08 + .72 * exposed) * (1.0 - .73 * track);
	vec3 earth = ground.albedo * vec3(1.11, 1.22, 1.32);
	vec3 stones = grit.albedo * vec3(.68, .73, .77);
	vec3 soil = mix(earth, stones, gravel);
	// Powder lightens and flattens the scan. Wheel pressure exposes darker
	// earth underneath. Leave the base shader's rain and pooling downstream.
	soil *= mix(vec3(.83, .84, .86), vec3(1.77, 1.98, 2.13), dust);
	soil *= 1.0 - .22 * track;
	ground.albedo = mix(ground.albedo, soil, amount);
	vec2 detail = mix(ground.nrm, grit.nrm, gravel) * (1.05 - .31 * dust - .25 * track);
	ground.nrm = mix(ground.nrm, detail, amount);
	float rough = mix(.94, grit.rough, gravel) + .045 * dust - .07 * travel - .06 * track;
	ground.rough = mix(ground.rough, rough, amount);
}
