shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, skip_vertex_transform, fog_disabled, shadows_disabled;

// The far land (#918, FarLand): the ground past the camera's far plane and the ranges round the
// valley to 45 km. Lit here, not by the engine (RealSky sends the light: the sun's or moon's colour
// and energy and the sky's light above and round the horizon), as the clouds are; too far for
// shadows. Drawn in the transparent pass at the
// very back of the depth range, so the depth test lets it only where the sky shows; it writes no
// depth, and its meshes are in the painter's order (FarLand sorts them).
// Its cover is worked out here from the world height, slope and distance (desert tan low, pinon and
// juniper on the benches and out across the plain, spruce high, grey rock where steep and over the
// tree line, snow over ~3,650 m with the valley at ~2,070 m), broken by noise so its bands don't
// read as stripes.
// Its haze is its own, by its true distance (fog_disabled: the scene's fog and volumetric fog read
// its depth, at the back of the range, and turned all of it the fog's colour): the air's extinction
// at the valley's height (SkyModel's Rayleigh and dust at ~2 km, x `haze`) toward the sky's
// radiance round the horizon (RealSky sends it).

uniform vec3 haze_color = vec3(0.6, 0.7, 0.8);
// (#2163) the sky's radiance low on the sun's side, and the sun's bearing on the ground: the land that way is seen
// through the sun's glow in the dust, the rest through `haze_color` (the horizon's away from the sun).
uniform vec3 haze_sun = vec3(0.6, 0.7, 0.8);
uniform vec2 sun_bearing = vec2(1.0, 0.0);
// How evenly the air takes the horizon's colour whatever the bearing: 0 by day (the short waves first), 1 with the
// sun on the horizon or under it.
uniform float haze_even = 0.0;
uniform vec3 light_dir = vec3(0.0, 1.0, 0.0);
// (linear, the energy in it, as a lit surface of albedo 1 facing it would show)
uniform vec3 light_color = vec3(1.6);
uniform vec3 sky_up = vec3(0.2, 0.3, 0.5);
uniform vec3 sky_side = vec3(0.5, 0.6, 0.7);
uniform float haze = 1.6;
instance uniform bool occidental_horizon = false;
instance uniform bool occidental_landscape = false;
// The snow line and the tree line, metres over the valley's ground.
uniform float snow_line = 1650.0;
uniform float tree_line = 1450.0;

varying vec3 v_world;
varying vec3 v_world_normal;

void vertex() {
	// The mesh is in world space; FarLand keeps its node on the camera (for a steady sort), so the
	// node's own transform is left out.
	v_world = VERTEX;
	v_world_normal = NORMAL;
	vec4 view = VIEW_MATRIX * vec4(VERTEX, 1.0);
	VERTEX = view.xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * view;
	// Godot's depth is reversed (0 far) and cleared to 0: only the sky's pixels pass.
	POSITION.z = 0.0;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.5 + vnoise(p * 2.1 + 3.7) * 0.3 + vnoise(p * 4.3 + 9.1) * 0.2;
}

vec3 srgb(vec3 c) {
	return pow(c, vec3(2.2));
}

void fragment() {
	vec2 xz = v_world.xz;
	// (the curve of the Earth took this much off the drawn height out there)
	float d_centre = length(xz);
	float y = v_world.y + d_centre * d_centre / (2.0 * 6371000.0 * 7.0 / 6.0);
	float up = normalize(v_world_normal).y;
	float n1 = fbm(xz / 1800.0);
	float n2 = fbm(xz / 600.0 + 17.0);
	float yn = y + (n1 - 0.5) * 420.0;
	vec3 tan = srgb(vec3(0.58, 0.49, 0.38));
	vec3 pinon = srgb(vec3(0.30, 0.31, 0.22));
	vec3 spruce = srgb(vec3(0.16, 0.21, 0.17));
	vec3 rock = srgb(vec3(0.47, 0.45, 0.43));
	vec3 snow = srgb(vec3(0.90, 0.92, 0.95));
	float cover = clamp(smoothstep(60.0, 380.0, yn) + smoothstep(3000.0, 12000.0, d_centre) * 0.6, 0.0, 1.0);
	vec3 c = mix(tan, pinon, cover * (0.45 + 0.55 * n2));
	c = mix(c, spruce, smoothstep(650.0, 1000.0, yn) * (1.0 - smoothstep(tree_line - 150.0, tree_line + 80.0, yn)));
	c = mix(c, rock, max((1.0 - smoothstep(0.68, 0.86, up)) * 0.85, smoothstep(tree_line - 100.0, tree_line + 120.0, yn)));
	float s = smoothstep(snow_line - 80.0, snow_line + 120.0, yn + (up - 0.75) * 400.0 + (n2 - 0.5) * 200.0);
	c = mix(c, snow, s);
	// Lit land seen through the air: its light times what the air lets through, plus what the air
	// scatters in (the sky's own colour low down).
	float dist = length(VERTEX);
	vec3 ext = (vec3(5.802e-6, 13.558e-6, 33.1e-6) * 0.77 + vec3(4.44e-6 * 0.18)) * haze;
	vec3 tr = exp(-ext * dist);
	if (occidental_landscape) {
		// Dust between the foothills and the higher range. Follow the real
		// sky radiance so the ridges still darken with the rest of the valley.
		float air = smoothstep(2300.0, 15500.0, dist);
		tr *= exp(-vec3(0.24, 0.29, 0.36) * (0.38 + air) * haze);
		float scree = fbm(xz / 82.0 + y * 0.006);
		c = mix(c, pinon, (1.0 - s) * 0.23);
		c *= (0.71 + 0.44 * scree) * vec3(0.82, 0.88, 0.98);
	}
	vec3 nrm = normalize(v_world_normal);
	if (occidental_horizon) {
		// Dry grass, stands of pinon and exposed stone break up the
		// nearer valley. Exclude the snowfields and the bare cliff faces.
		float trees = smoothstep(0.42, 0.69, fbm(xz / 156.0 + n1 * 3.8) + (n2 - 0.5) * 0.35);
		float timber = smoothstep(0.56, 0.81, up) * (1.0 - s) * smoothstep(200.0, 1060.0, dist);
		c = mix(c, mix(pinon, spruce, smoothstep(100.0, 800.0, yn)), 0.83 * trees * timber);
		// Project rock detail along the slope. Reduce contrast when a pixel
		// spans several outcrops, especially looking across the plain.
		float span = max(length(dFdx(v_world)), length(dFdy(v_world)));
		float stone = fbm(xz * 0.009 + vec2(0.003, 0.006) * y + n2 * 1.6);
		float strata = mix(smoothstep(0.26, 0.78, stone), 0.50, smoothstep(14.0, 79.0, span));
		c *= mix(0.73, 1.09, strata) * (0.84 + 0.30 * n2);
		// Ground dust stays low. The high ridges see clearer air,
		// while the distant ranges gradually take on the sky colour.
		float dust = exp(-max(v_world.y, 0.0) / 370.0);
		float air = 0.28 * dust * (1.0 - exp(-dist / 1400.0)) + 0.52 * smoothstep(4300.0, 15700.0, dist);
		tr = exp(-ext * dist - vec3(0.92, 0.96, 1.02) * air * haze);
	}
	// The sky's light in the shade, half its blue taken out (the land round about bounces warm).
	vec3 sky = mix(sky_side, sky_up, 0.5 + 0.5 * nrm.y);
	sky = mix(vec3(dot(sky, vec3(0.2126, 0.7152, 0.0722))), sky, 0.5);
	vec3 lit = light_color * max(dot(nrm, light_dir), 0.0) + sky * 0.9;
	// What the air scatters in. By day and away from the sun it is the air's own (the short waves first: far hills
	// go blue). Toward the sun it is the dust's forward glow, which takes every colour alike: the sun's colour, not
	// teal. And with the sun low its light reaches the air between here and the hills by a long path that has lost
	// its blue, so the air scatters in the horizon's colour evenly: grey-blue hills, not turquoise ones.
	vec3 wd = (INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz;
	float toward = pow(max(dot(normalize(wd.xz + vec2(1e-6)), sun_bearing), 0.0), 4.0);
	vec3 in_air = 1.0 - tr;
	if (occidental_horizon) {
		// Soft self-shadow on the lee faces. Keep RealSky's moon and dusk.
		float day = smoothstep(0.04, 0.52, light_dir.y) * (1.0 - haze_even);
		float lee = smoothstep(-0.17, 0.50, dot(nrm, light_dir));
		lit *= mix(vec3(1.0), mix(vec3(0.57, 0.71, 0.87), vec3(1.07, 1.02, 0.94), lee), day);
	}
	ALBEDO = c * lit * tr + mix(haze_color, haze_sun, toward) * mix(in_air, vec3(dot(in_air, vec3(1.0 / 3.0))), max(toward, haze_even));
	ALPHA = 1.0;
}
