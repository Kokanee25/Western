// The motes in a bullet hole's pencil of sun (#2163; SunShafts' `HoleMotes`, a MultiMesh a building). The hero
// shot's second blind critic: the shafts are "dusty air only by half: each is one brightness and width from hole
// to floor, with no motes, drift". A window's motes (dust_mote.gdshader) are particles lit by the shadowed sun;
// film's way (`hole_wall_reach`) the sun's own line doesn't run through a level shot's hole, so the shadow map
// would leave a pencil's motes dark. These are lit by the pencil itself: the same pinhole image the shaft's
// shader draws (sun_shaft.gdshader's `pencil` branch: a disc that widens by the sun's half angle and dims as its
// area grows, its glow round it), read at the mote's own place.
// Nothing is simulated: an instance is its hole (its transform's origin the hole's mouth; its custom data the
// pencil's run, the hole's radius, the hole's seed and the mote's number), and its place is worked out here from
// `air_clock`: somewhere along the pencil, crossing a tube `tube` times the beam's width on a straight slow line
// (wrapped: it is dark out there when it wraps), sinking a little, with a slow wobble. So a mote is faint in the
// glow, flares as it crosses the beam and goes out past it. Sized and blurred as a window's motes are.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The sun's light in the pencil (colour x energy, linear, warmed as the shaft's) and the way it travels.
uniform vec3 sun_light = vec3(0.0);
uniform vec3 sun_dir = vec3(0.0, -1.0, 0.0);
uniform float gain = 0.0;
uniform float phase_g = 0.55;
uniform float phase_share = 0.7;
// The pencil's shape (the shaft shader's own).
uniform float sun_half = 0.00465;
uniform float edge_soft = 0.006;
uniform float fade_in = 0.03;
uniform float extinction = 0.06;
uniform float halo = 0.0;
uniform float halo_size = 0.03;
// The air's seconds (quicker while the room is stirred), the tube a mote wanders in (x the beam's radius there,
// + `margin` m), how fast it crosses (m/s), sinks, creeps along and wobbles (m).
uniform float air_clock = 0.0;
uniform float tube = 3.0;
uniform float margin = 0.01;
uniform float drift = 0.012;
uniform float fall = 0.0015;
uniform float creep = 0.01;
uniform float wobble = 0.004;
// A mote's size and how they vary (dust_mote.gdshader's).
uniform float min_px = 1.4;
uniform float mote_size = 0.0035;
uniform float big_share = 0.06;
uniform float big = 3.5;
uniform float glint = 0.6;
uniform float focus = 1.6;
uniform float blur = 0.004;
// The most a mote is drawn (pixels across, its blur with it), and the distance it is gone by (m; fading from
// half of it). The first blind critic of the pencils' dust (#2163): "specks too big near", and far off they "cut
// the thin beams into dashes, strings of beads": a mote is a sparkle on the beam, never the beam.
uniform float max_px = 5.0;
uniform float far = 8.0;

varying float glow;

// An integer hash (no sine: the stone's trap).
float hash11(uint n) {
	n = (n ^ 61u) ^ (n >> 16u);
	n *= 9u;
	n ^= n >> 4u;
	n *= 0x27d4eb2du;
	n ^= n >> 15u;
	return float(n & 0xffffu) / 65535.0;
}

void vertex() {
	vec3 mouth = MODEL_MATRIX[3].xyz;
	float run = max(INSTANCE_CUSTOM.x, 0.01);
	float r = INSTANCE_CUSTOM.y;
	uint id = uint(INSTANCE_CUSTOM.z * 65535.0 + 0.5) * 977u + uint(INSTANCE_CUSTOM.w + 0.5) * 8u;
	float h0 = hash11(id);
	float h1 = hash11(id + 1u);
	float h2 = hash11(id + 2u);
	float h3 = hash11(id + 3u);
	float h4 = hash11(id + 4u);
	float h5 = hash11(id + 5u);
	float h6 = hash11(id + 6u);
	float h7 = hash11(id + 7u);
	vec3 l = normalize(sun_dir);
	// (the frame SunShafts builds a pencil's box on)
	vec3 ux = normalize(cross(l, vec3(0.0, 1.0, 0.0)));
	vec3 vx = normalize(cross(l, ux));
	float t = air_clock;
	float along = fract(h0 + (h3 - 0.5) * 2.0 * creep * t / run) * run;
	float wide = r + sun_half * along;
	float w = tube * wide + margin;
	vec2 vel = (vec2(h4, h5) - 0.5) * 2.0 * drift + vec2(-ux.y, -vx.y) * fall;
	vec2 q = (fract(vec2(h1, h2) + vel * t / (2.0 * w)) - 0.5) * 2.0 * w;
	q += wobble * vec2(sin(t * (0.3 + h3) + 6.2832 * h4), cos(t * (0.23 + h5) + 6.2832 * h0));
	vec3 centre = mouth + l * along + ux * q.x + vx * q.y;
	// The pencil's light there: the beam's disc and the glow round it (sun_shaft.gdshader).
	float dist = length(q);
	float soft = clamp(edge_soft + 2.0 * sun_half * along, 1e-4, wide);
	float full = wide - 0.5 * soft;
	float lit = (r * r) / (full * full) * (1.0 - smoothstep(wide - soft, wide, dist));
	float hw = wide + halo_size;
	lit += halo * (r * r) / (hw * hw) * exp(-dist * dist / (hw * hw));
	lit *= smoothstep(0.0, fade_in, along) * exp(-extinction * along) * (1.0 - smoothstep(0.92, 1.0, along / run));
	// Its size on screen (dust_mote.gdshader: never under `min_px`, out of focus near the eye, its light kept).
	float size = mote_size * (0.6 + 0.8 * h6) * (h7 < big_share ? big : 1.0);
	vec4 view_c = VIEW_MATRIX * vec4(centre, 1.0);
	float depth = max(-view_c.z, 0.01);
	float px = 2.0 * depth / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float coc = blur * max(focus - depth, 0.0) / max(depth, 0.05);
	float drawn = min(max(max(size, px * min_px), coc), px * max(max_px, min_px));
	// Scattered toward the eye, as the shaft's air is (Henyey and Greenstein 1941).
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float c = dot(l, normalize(cam - centre));
	float g = phase_g;
	float hg = (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * c, 1e-4), 1.5);
	glow = gain * lit * mix(1.0, hg, phase_share) * min((size * size) / (drawn * drawn), 1.0) * (1.0 + glint * (2.0 * h1 - 1.0))
			* (1.0 - smoothstep(0.5 * far, far, depth));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * drawn, INV_VIEW_MATRIX[1] * drawn, INV_VIEW_MATRIX[2] * drawn, vec4(centre, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	float rr = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = sun_light * (glow * (1.0 - smoothstep(0.35, 1.0, rr)));
}
