// The sun through an opening, in the room's dusty air (#1576; SunShafts builds the mesh).
// Each shaft is an oblique box: the lit part of an opening (a window's, a board gap's, a hole's)
// pushed along the sun's direction into the room. Its vertices carry the map from world space into
// the box's own unit cube (CUSTOM0-2: three rows) and its size (CUSTOM3: strength, |u|, |v|, |length|).
// Per pixel the view ray's run inside the box is worked out analytically (a slab test in the unit
// cube: the map is affine, so the ray's parameter is the same in both), cut short by the scene's
// depth, and the dust along it is summed in a few steps: soft at the shaft's edges (the sun's own
// penumbra widening with distance), in slow clumps, scattered forward (Henyey and Greenstein 1941).
// A bullet hole's shafts (`pencil`, #2176) are the sun's image through a pinhole instead: a box's strength is its
// hole's radius, and across the sun's way its light is a disc that widens by the sun's own half angle a metre
// (0.267 degrees: Meeus, Astronomical Algorithms, the sun's semidiameter), its edge blurred by as much and
// its brightness down as its area goes up, so a needle at the wall is a soft dim beam across the room. A box of
// negative strength is the dust lit round the hole's mouth (a ball of that radius, soft), and a box whose
// strength is 1 + the hole's radius is the dust's glow round its beam (`halo`: a wide box of its own, so the
// beam's stays tight and its few steps all fall in it). The beam and its glow are uneven along their length
// (`fine`: the room's dust in finer clumps, drifting), and motes cross them (hole_mote.gdshader).
// Only the exit fragment draws (the entry face discards), whichever way the faces wind, so a pixel
// counts its shaft once, and the camera inside one still sees it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
// The sun's light (colour x energy, linear) and the way it travels.
uniform vec3 sun_light = vec3(0.0);
uniform vec3 sun_dir = vec3(0.0, -1.0, 0.0);
// The building's dust (0-1) x the tuning's gain.
uniform float gain = 0.0;
uniform float phase_g = 0.55;
uniform float phase_share = 0.7;
uniform float edge_soft = 0.012;
uniform float penumbra = 0.0093;
uniform float fade_in = 0.12;
// Light lost a metre along the shaft (ln 2 / half length).
uniform float extinction = 0.08;
uniform float clump_scale = 0.55;
uniform float clump = 0.55;
// A bullet hole's pencils: 1 the pinhole's beam (above), the sun's half angle (radians), and the mouth's glow.
uniform float pencil = 0.0;
uniform float sun_half = 0.00465;
uniform float aureole = 0.0;
// The dust's own glow round a pencil (its light scattered again on the way out): `halo` of the beam's light,
// spread `halo_size` (m) past its edge. 0: the bare beam.
uniform float halo = 0.0;
uniform float halo_size = 0.03;
// A pencil's air (#2163; the hero shot's second critic: "one brightness and width from hole to floor"): finer
// clumps than a window's (`fine_scale`, m), `fine` of the way to clear air between them, carried on the room's
// slow air (`fine_drift`, m/s; `air_clock` its seconds, quicker while the room is stirred). A beam a thumb wide
// crosses one clump at a time, so it is bright and faint by turns along its length, and the turns move.
// `fine` 0: one brightness, as it was. A window's shafts never take this branch.
uniform float fine = 0.0;
uniform float fine_scale = 0.14;
uniform vec3 fine_drift = vec3(0.0);
uniform float air_clock = 0.0;
// Steps along the ray (at most MAX_STEPS). A float: a loop bound by an int uniform crashed llvmpipe
// (lavapipe, #1576), so the loop's bound is a constant and it breaks early.
uniform float steps = 8.0;
const int MAX_STEPS = 12;

varying flat vec4 row0;
varying flat vec4 row1;
varying flat vec4 row2;
varying flat vec4 info;

void vertex() {
	row0 = CUSTOM0;
	row1 = CUSTOM1;
	row2 = CUSTOM2;
	info = CUSTOM3;
}

// An integer hash (no sine: a sine hash on a lattice differs across GPUs, the stone's trap).
float hash31(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(4096));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2741598923u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 0xffffu) / 65535.0;
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x);
	float b = mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x);
	float c = mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x);
	float d = mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

float edge(float x, float s) {
	return smoothstep(0.0, s, x) * smoothstep(0.0, s, 1.0 - x);
}

// A trial's flat colour over every box (`-- --sun-dust-parts=debug`): where the shafts are.
uniform float debug = 0.0;

void fragment() {
	if (debug > 0.0 && debug < 1.5) {
		ALBEDO = vec3(debug, 0.0, debug);
	} else {
		// The camera and this fragment from the view matrix and VERTEX (the same frame the depth is in).
		vec3 cam = INV_VIEW_MATRIX[3].xyz;
		vec3 d = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - cam;
		vec3 uo = vec3(dot(row0.xyz, cam) + row0.w, dot(row1.xyz, cam) + row1.w, dot(row2.xyz, cam) + row2.w);
		vec3 ud = vec3(dot(row0.xyz, d), dot(row1.xyz, d), dot(row2.xyz, d));
		vec3 safe = mix(vec3(1e-6), vec3(-1e-6), lessThan(ud, vec3(0.0)));
		vec3 inv = 1.0 / mix(ud, safe, lessThan(abs(ud), vec3(1e-6)));
		vec3 t0 = -uo * inv;
		vec3 t1 = (vec3(1.0) - uo) * inv;
		vec3 tmin = min(t0, t1);
		vec3 tmax = max(t0, t1);
		float s_enter = max(max(tmin.x, tmin.y), tmin.z);
		float s_exit = min(min(tmax.x, tmax.y), tmax.z);
		// The entry face (this fragment is where the ray goes in): the exit face draws it.
		if (abs(s_enter - 1.0) < abs(s_exit - 1.0)) {
			discard;
		}
		float s_in = max(s_enter, 0.0);
		float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
	#else
		vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	#endif
		vp.xyz /= vp.w;
		float s_scene = length(vp.xyz) / max(length(VERTEX), 1e-4);
		float s_out = min(s_exit, s_scene);
		if (debug > 2.5) {
			ALBEDO = vec3(s_scene <= s_in ? 1.0 : 0.0, (s_exit - s_in) * length(d) * 0.5, clamp(s_scene * 0.25, 0.0, 1.0));
		} else if (s_out <= s_in) {
			discard;
		}
		float dist = length(d);
		float run = (s_out - s_in) * dist;
		// A step's jitter (interleaved gradient noise; the anti-aliasing averages it).
		float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float acc = 0.0;
		float len = max(info.w, 0.01);
		float n_steps = clamp(floor(steps), 1.0, float(MAX_STEPS));
		for (int i = 0; i < MAX_STEPS; i++) {
			if (float(i) >= n_steps) {
				break;
			}
			float s = mix(s_in, s_out, (float(i) + jit) / n_steps);
			vec3 u = uo + ud * s;
			float along = clamp(u.z, 0.0, 1.0) * len;
			float lit;
			if (pencil > 0.5 && info.x < 0.0) {
				vec3 q = (u - vec3(0.5)) * info.yzw;
				lit = aureole * exp(-dot(q, q) / (info.x * info.x));
			} else if (pencil > 0.5 && info.x >= 1.0) {
				// The glow round a beam: `halo` of its light (the hole's area's worth), in a soft skirt.
				float r = info.x - 1.0;
				float hw = r + sun_half * along + halo_size;
				vec2 q = (u.xy - vec2(0.5)) * info.yz;
				lit = halo * (r * r) / (hw * hw) * exp(-dot(q, q) / (hw * hw));
				lit *= smoothstep(0.0, fade_in, along) * exp(-extinction * along);
				lit *= 1.0 - smoothstep(0.92, 1.0, u.z);
			} else if (pencil > 0.5) {
				float wide = info.x + sun_half * along;
				float soft = clamp(edge_soft + 2.0 * sun_half * along, 1e-4, wide);
				float full = wide - 0.5 * soft;
				lit = (info.x * info.x) / (full * full) * (1.0 - smoothstep(wide - soft, wide, length((u.xy - vec2(0.5)) * info.yz)));
				lit *= smoothstep(0.0, fade_in, along) * exp(-extinction * along);
				lit *= 1.0 - smoothstep(0.92, 1.0, u.z);
			} else {
				float spread = edge_soft + penumbra * along;
				lit = edge(u.x, min(spread / max(info.y, 1e-3), 0.5)) * edge(u.y, min(spread / max(info.z, 1e-3), 0.5));
				lit *= smoothstep(0.0, fade_in, along) * exp(-extinction * along);
				// The far end fades (a shaft cast long stops on what it meets, the depth does the rest).
				lit *= 1.0 - smoothstep(0.92, 1.0, u.z);
			}
			vec3 p = cam + d * s;
			float n = value_noise(p / clump_scale + vec3(0.0, TIME * 0.015, TIME * 0.01));
			// Clumps with clear air between (#1669: `mix(1, n * 1.6, clump)` never reached 0, so every
			// box glowed evenly and their sum read as a haze). Value noise averages 0.5: the ramp's x2 keeps
			// the mean.
			lit *= mix(1.0, smoothstep(0.3, 0.7, n) * 2.0, clump);
			if (pencil > 0.5 && fine > 0.0 && info.x > 0.0) {
				// (two sizes of clump, the smaller a third of the larger: billows, and wisps on them)
				vec3 pa = p - fine_drift * air_clock;
				float f = 0.65 * value_noise(pa / fine_scale + vec3(37.0, 11.0, 5.0)) + 0.35 * value_noise(pa / (fine_scale * 0.31) + vec3(3.0, 71.0, 19.0));
				lit *= mix(1.0, smoothstep(0.34, 0.66, f) * 2.0, fine);
			}
			acc += lit;
		}
		acc *= run / n_steps;
		// Scattered toward the eye: the angle between the sun's way and the way back to the camera.
		float c = dot(sun_dir, -d / max(dist, 1e-4));
		float g = phase_g;
		float hg = (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * c, 1e-4), 1.5);
		float phase = mix(1.0, hg, phase_share);
		if (debug < 2.5) {
			ALBEDO = sun_light * (gain * (pencil > 0.5 ? 1.0 : info.x) * phase * acc);
		}
		if (debug > 1.5 && debug < 2.5) {
			ALBEDO = vec3(0.25, clamp(run, 0.0, 1.0) * 0.5, clamp(acc, 0.0, 1.0) * 0.5);
		}
	}
}
