// Material layers (docs/briefs/material-layers.md; #1631 M1): dirt, wear, damp, soot and dust by a building's age
// and use and by where a surface is, for scan_wood.gdshader (included after its uniforms: it reads `bisect`,
// `big_noise`, `paint_*` and `furniture_dust`). One place a mark is drawn. The layers, in order: 1 the material at
// its age, 2 chips and edge wear, 3 abrasion and polish, 4 grime and grease, 5 damp, 6 soot and smoke, 7 dust, 8
// the player's and the past's (decals, over all of it). M1 moved what was already drawn here, unchanged: the use
// pass (layers 2-4 at the member's scale, #901), the floor's traffic (layer 3's floor branch, #825), paint's peel
// (where its film fails: layer 2's paint branch) and its street dust (layer 7 outside). M2 (#1556) added layers 4-6 on
// the walls and ceilings inside (`wl_walls`); M3 and M4 add the floors', furniture's and the chips.
//
// The wear context (WearContext, src/render/wear_context.gd), one a building, set on its own material copies:
// its age and use, its plan map (the traffic map grown: R feet, G by a wall, B damp, at 10 cm over its plan),
// its heat and smoke sources (lamps, stoves) and its openings (doors and windows, from `light_openings`).

// Floors (#825; the doctor's room review, cause 2): feet scour a floor's oil and dirt off along the
// ways people walk (door to desk, door to door) and leave the boards there paler, greyer and matte,
// their soft earlywood worn below the latewood; by the walls, where nobody treads, the old oil and the
// dust stay dark. `traffic` the strength at full age; `traffic_map` a building's own ways (R: feet,
// G: by a wall; MaterialLibrary.traffic_map paints it from its rooms, doors and use points), in the
// world's floor plane: uv = (dot(p - origin, u), dot(p - origin, v)). Without a map, a patchy wear only.
// After the Wood Handbook ch. 16 (oil finishes: they darken as they age and wear off where abraded) and
// period floors left oiled or bare (Moxon / Nicholson's carpentry manuals: deal floors, scoured).
uniform float traffic = 0.0;
uniform bool has_traffic_map = false;
uniform sampler2D traffic_map : filter_linear, repeat_disable;
uniform vec3 traffic_origin = vec3(0.0);
uniform vec3 traffic_u = vec3(1.0, 0.0, 0.0);
uniform vec3 traffic_v = vec3(0.0, 0.0, 1.0);
// The map's floor height in the world: another level over the same plane (a loft) keeps a patchy wear only.
uniform float traffic_y = 0.0;
// The wear atlas (#964 M3; tools/textures/wear_atlas.py): R grime, G speckle, B scuff, A cracks; tileable breakup.
uniform sampler2D wear_atlas : filter_linear_mipmap, repeat_enable;

// Use and knocks (#901): `use_wear` how hard the place is used (a saloon's 1, a
// doctor's a half; a building's spec `materials.wear.use`), `dings` how knocked about its wood is (dents,
// gouges, crushed arrises). Both grow with age; 0 draws none of it.
uniform float use_wear : hint_range(0.0, 1.0) = 0.0;
uniform float dings : hint_range(0.0, 1.0) = 0.0;

// --- The wear context (WearContext.apply) ---------------------------------------------------------------------
// The plan map is the floors' traffic map: `traffic_map` and its frame (traffic_origin, _u, _v, _y). Every
// library material of a building carries it; only a floor with `traffic` draws from it today.
// How dusty the building's air and ledges are, 0-1 (the context's `dust`, SunShafts' too).
uniform float wear_dust : hint_range(0.0, 1.0) = 0.0;
// Heat and smoke in the world: xyz where, w how much (a smoky lamp or a stove 1, a clean lamp less). Up to 8.
uniform int wear_source_count = 0;
uniform vec4 wear_sources[8];
// Doors and windows in the world (up to 16): `wear_open_at` the middle of its foot (the sill's top for a
// window), w half its width; `wear_open_dir` x, z along the wall, its height, its kind (0 a door, 1 a window).
uniform int wear_opening_count = 0;
uniform vec4 wear_open_at[16];
uniform vec4 wear_open_dir[16];
// The ground floor's top, the cellar's floor (far below: none) and the ground floor's ceiling, in the world.
uniform float wear_ground_y = 0.0;
uniform float wear_cellar_y = -100000.0;
uniform float wear_ceiling_y = 3.0;
// The debug view (`wear_debug N` on the bridge, `--wear-debug=N` in the shots; WearContext.set_debug): 0 off;
// 1 all at once (soot red, damp blue, door and window edges green, feet yellow, by a wall magenta, dust white);
// 2 feet, 3 by a wall, 4 damp, 5 soot, 6 openings, 7 dust, 8 the bands (kick red, hands green, ceiling blue),
// 9 the use pass. Drawn as light over a dark grey of the surface, so it reads in an unlit room.
uniform int wear_debug = 0;


// The before of M3's before-and-after (#964, `-- --wear-m3=off`): the floors and furniture as M2 drew them. Goes
// with M5's re-approved goldens.
uniform bool wear_m3 = true;

// --- Hashes and letters for the use pass (wood_use.gdshaderinc's, folded in here) ---------------------------
// Every mark is the board's own, from its flat seed (the weave's lesson: a per-board hash must come from a flat
// varying), so no two boards match and nothing floats over the wood. The use roles (CUSTOM2.w, mod 10): 3 a door's
// leaf, 4 a stair's tread, 5 a walk's middle board, 6 a kick board, 7 a bar's top, 8 a chair's seat, 9 a grip.
// Period sources for where wear goes: Nicholson's Mechanic's Companion (arrises and treads), the USDA Wood Handbook
// ch. 16 (abrasion, finishes wearing through), photographs of saloon bars and stairs of the 1880s (Library of
// Congress HABS surveys: dished treads, bar fronts kicked dark).

float wu_hash(float s, float k) {
	return fract(sin(s * 127.1 + k * 311.7) * 43758.5453);
}

float wu_hash2(float s, vec2 c, float k) {
	return fract(sin(s * 157.3 + c.x * 12.9898 + c.y * 78.233 + k * 37.719) * 43758.5453);
}

// A segment's distance and where along it (0..1) p falls.
vec2 wu_seg(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-8), 0.0, 1.0);
	return vec2(length(p - a - ab * t), t);
}

// A letter cut in the wood, on a box 1 wide and 1.4 tall: the strokes' nearest distance (box units).
// Segments: 0 top, 1 middle, 2 bottom, 3 upper left, 4 upper right, 5 lower left, 6 lower right,
// 7 the rising diagonal, 8 the falling one, 9 the middle upright. Thirteen letters a knife cuts easily.
int wu_letter(float h) {
	int masks[13] = int[](
		1 + 2 + 8 + 16 + 32 + 64,  // A
		1 + 4 + 8 + 32,            // C
		1 + 2 + 4 + 8 + 32,        // E
		1 + 2 + 8 + 32,            // F
		2 + 8 + 16 + 32 + 64,      // H
		4 + 16 + 64,               // J
		4 + 8 + 32,                // L
		8 + 16 + 32 + 64 + 256,    // N
		1 + 2 + 8 + 16 + 32,       // P
		1 + 512,                   // T
		4 + 8 + 16 + 32 + 64,      // U
		128 + 256,                 // X
		1 + 4 + 128);              // Z
	return masks[int(floor(h * 12.999))];
}

float wu_letter_dist(vec2 p, int mask) {
	vec2 a[10] = vec2[](vec2(0.0, 1.4), vec2(0.0, 0.7), vec2(0.0, 0.0), vec2(0.0, 0.7), vec2(1.0, 0.7),
			vec2(0.0, 0.0), vec2(1.0, 0.0), vec2(0.0, 0.0), vec2(0.0, 1.4), vec2(0.5, 0.0));
	vec2 b[10] = vec2[](vec2(1.0, 1.4), vec2(1.0, 0.7), vec2(1.0, 0.0), vec2(0.0, 1.4), vec2(1.0, 1.4),
			vec2(0.0, 0.7), vec2(1.0, 0.7), vec2(1.0, 1.4), vec2(1.0, 0.0), vec2(0.5, 1.4));
	float d = 10.0;
	for (int i = 0; i < 10; i++) {
		if ((mask & (1 << i)) != 0) {
			d = min(d, wu_seg(p, a[i], b[i]).x);
		}
	}
	return d;
}

// --- The layers that are drawn today (moved, unchanged) ---------------------------------------------------

// Layer 3, the floor's branch (moved from scan_wood, #1631 M1): `tr` where feet have worn a floor, `by_wall`
// where none have (the plan map's R and G), as vec2(tr, by_wall).
vec2 wl_traffic(vec3 world, vec3 wnormal, bool floor_face, float face, vec2 q, float n2, float ag, float age_layer) {
	float tr = 0.0;
	float by_wall = 0.0;
	if (traffic > 0.0 && floor_face && wnormal.y > 0.0 && face < 0.5 && bisect >= 9) {
		vec2 tq = vec2(dot(world - traffic_origin, traffic_u), dot(world - traffic_origin, traffic_v));
		// (No map, no path: the ways come from the plan map alone, never guessed; Sean, 2026-12-09.)
		vec2 tm = wear_m3 ? vec2(0.0) : vec2(0.3, 0.0);
		if (has_traffic_map) {
			bool inside_map = all(greaterThanEqual(tq, vec2(0.0))) && all(lessThanEqual(tq, vec2(1.0)))
					&& abs(world.y - traffic_y) < 0.4;
			tm = inside_map ? texture(traffic_map, tq).rg : vec2(0.0);
		}
		// A path's edge is ragged and its middle uneven, never a painted band.
		float rag = wear_m3 ? texture(wear_atlas, q / 0.9 + 0.13).r - 0.5 : texture(big_noise, q / 0.5 + 0.13).r - 0.5;
		float feet = clamp(tm.r * (1.0 + 1.1 * rag) + 0.4 * (n2 - 0.5) * tm.r, 0.0, 1.0);
		tr = traffic * feet * mix(0.25, 1.0, smoothstep(0.0, 0.6, ag));
		by_wall = traffic * tm.g * age_layer;
	}
	return vec2(tr, by_wall);
}

// Paint's peel: where it fails (moved from scan_wood, #1631 M1; layer 2's paint branch). `years` its age,
// `outside` 1 - paint_inside, `sunk` the sun's share, `hp` the height over the ground, `pag` its coat's age.
float wl_paint_drive(float years, float outside, float sunk, float pag, float hp, bool floor_face, float face, vec3 axis,
		vec3 yaxis, float across, vec2 vm, float blen) {
	// Where water sits: the foot, a horizontal board's lower (drip) edge, the arrises, the ends; little
	// mid-face (paint round 2: the judge's "chips spread evenly, not where water works").
	float foot = pow(1.0 - smoothstep(0.03, 0.45, hp), 2.0);
	float drip = 0.0;
	if (!floor_face && abs(axis.y) < 0.5 && face < 0.5) {
		drip = smoothstep(0.72, 0.98, -across * sign(yaxis.y + 1e-4));
	}
	float arr = face < 0.5 ? smoothstep(0.9, 1.0, abs(across)) : 1.0;
	float endz = face < 0.5 ? 1.0 - smoothstep(0.0, 0.09, min(vm.x, blen - vm.x)) : 1.0;
	float olds = smoothstep(0.45, 1.0, pag);
	float drive = years * (outside * (0.22 * sunk * olds + 0.9 * foot + 0.75 * drip + 0.5 * arr + 0.6 * endz)
			+ paint_inside * (0.15 * foot + 0.55 * endz * olds));
	drive *= paint_peel;
	return drive;
}

// Whether a face is a room's (#2305, scan_wood's `paint_scan_rooms`), by the building's plan (the traffic map's
// frame: the house's footprint): more than a wall's thickness in from the plan's edge, or in the wall and facing in.
float wl_indoors(vec3 world, vec3 wn) {
	vec3 d = world - traffic_origin;
	vec2 size = vec2(1.0 / max(length(traffic_u), 1e-4), 1.0 / max(length(traffic_v), 1e-4));
	vec2 tq = vec2(dot(d, traffic_u), dot(d, traffic_v));
	vec2 din = min(tq, 1.0 - tq) * size;
	float deep = min(din.x, din.y);
	vec2 np = vec2(dot(wn, traffic_u) * size.x, dot(wn, traffic_v) * size.y);
	float facing = din.x < din.y ? np.x * sign(0.5 - tq.x) : np.y * sign(0.5 - tq.y);
	return deep > 0.3 ? 1.0 : (deep > -0.05 && facing > 0.3 ? 1.0 : 0.0);
}

// Paint's peel on a front in use (#2305, scan_wood's `paint_scan`): added to wl_paint_drive's, each board a
// little more or less than the next. `k` the dial times outside.
float wl_paint_used(float drive, float years, float k, float hp, bool floor_face, float face, float seed, vec3 axis,
		vec3 wnormal, vec2 vm, float blen, float width, float n2) {
	float own = 0.75 + 0.5 * fract(sin(seed * 913.7 + 2.1) * 43758.5453);
	float d = 0.0;
	// A standing board's foot at the walk: its lower end's half metre, where splash and wet boots reach.
	if (abs(axis.y) > 0.7 && face < 0.5) {
		// (its own foot, or the walk's boards where it stands behind them: `hp` is over the walk there)
		float lower = min(axis.y > 0.0 ? vm.x : blen - vm.x, max(hp, 0.0));
		d = max(d, 0.9 * pow(1.0 - smoothstep(0.02, 0.5 + 0.2 * (n2 - 0.5), lower), 2.0));
		// The hand's height on a post or a jamb (anything standing and narrow), worn on its arrises most.
		float band = smoothstep(wear_band.x - 0.25, wear_band.x, hp) * (1.0 - smoothstep(wear_band.y, wear_band.y + 0.35, hp));
		d = max(d, 0.55 * band * (1.0 - smoothstep(0.12, 0.3, width)) * (0.5 + 0.5 * n2));
	}
	// The top of anything narrow that faces up (a sill, a rail's cap): water sits, hands and elbows rest.
	if (wnormal.y > 0.7 && width < 0.3) {
		d = max(d, 0.95);
	}
	// Up under a porch roof the rain and the sun reach it least, and no hand does: the coat holds best there,
	// and goes again where the front stands clear over the roof.
	float high = 1.0 - 0.6 * k * smoothstep(1.3, 2.4, hp) * (1.0 - smoothstep(3.6, 4.6, hp));
	return max(drive * high, drive * own * high + paint_peel * years * k * d * own);
}

// Paint's street dust (moved from scan_wood, #1631 M1; layer 7's outside branch): splashed up from the street,
// speckled at the foot, a film higher.
vec3 wl_paint_dust(vec3 c, vec2 q, float hp, float ag, float n2, float outside, float ghp) {
	float spk = smoothstep(0.5, 0.62, texture(big_noise, q / 0.16 + 0.3).r);
	float dust = outside * (0.12 + 0.88 * smoothstep(0.0, 0.5, ag)) * (1.0 - smoothstep(0.0, 0.35 + 0.3 * n2, hp)) * (0.35 + 0.65 * spk);
	c = mix(c, paint_dust * mix(1.0, ghp, 0.3), dust * 0.6);
	return c;
}

// A floor board's edges sit inside its joint: dark, never lit by the sun raking through the gap (round 1 and 2:
// bright dashes along every joint at 5 m). The floor's top is wl_floor's (#964 M3).
// M2's floor (the before, `wear_m3` off): a pale wash over the path, dark by the walls.
void wl_traffic_before(inout vec3 col, inout vec3 nrm, inout float rough, float tr, float by_wall, float ag, float n2, float across) {
	col *= 1.0 - 0.22 * traffic * smoothstep(0.5, 1.0, ag);
	if (tr > 0.0 || by_wall > 0.0) {
		float lt = dot(col, vec3(0.3, 0.59, 0.11));
		vec3 worn = mix(col, vec3(lt), 0.45) * 1.45 + vec3(0.02, 0.018, 0.013);
		col = mix(col, worn, smoothstep(0.0, 0.9, tr) * 0.85);
		float margin = smoothstep(0.08, 0.4, tr) * (1.0 - smoothstep(0.45, 0.85, tr));
		col = mix(col, col * vec3(0.76, 0.72, 0.66), margin * 0.4);
		col *= 1.0 - 0.45 * tr * smoothstep(0.75, 1.0, abs(across));
		col *= 1.0 - 0.45 * by_wall;
		col = mix(col, furniture_dust * 0.7, 0.12 * by_wall * smoothstep(0.4, 0.7, n2));
		nrm.xy *= 1.0 + 1.3 * tr;
		rough = mix(rough, 0.88, clamp(tr, 0.0, 1.0) * 0.75);
	}
}

void wl_traffic_draw(inout vec3 col, inout float rough, float face) {
	if (traffic > 0.0 && face > 1.5) {
		col *= 0.3;
		rough = 1.0;
	}
}

// Layer 2-4's member-scale use pass (#901, moved from scan_wood, #1631 M1): `urub` the finish rubbed through (into
// the varnish's wear), `ugloss` polished by hands and seats, `ugrime` hands' and boots' dirt, `upale` bare wood
// worn pale, `ucut` a cut's or dent's dark, `uburn` a cigarette's; `use_tilt` their relief (tangent space) and
// `knock_r` the eased edge's radius grown where the arris is knocked. The board's own varyings come in as arguments.
void wl_use_pass(inout float urub, inout float ugloss, inout float ugrime, inout float upale, inout float ucut,
		inout float uburn, inout vec2 use_tilt, inout float knock_r, float seed, float ag, float face, float n2, float tr,
		vec2 vm, float width, float blen, float side, float vrole, vec3 wnormal, vec3 world, float ground, float across) {
	if ((use_wear > 0.0 || dings > 0.0) && face < 0.5 && bisect >= 9) {
		float yrs = 0.25 + 0.75 * smoothstep(0.0, 1.0, ag);
		float up = smoothstep(0.6, 0.9, wnormal.y);
		float px = max(max(fwidth(vm.x), fwidth(vm.y)), 1e-5);  // metres a pixel
		float has_ground = step(-500.0, ground);
		float role = floor(vrole + 0.5);
		vec2 c_mid = vec2(blen * 0.5, 0.0);
		// The arrises, worn uneven along their length (over tens of centimetres) and knocked here and
		// there: one knock a 25 cm of arris at most, on one of the board's four long arrises.
		float along_n = texture(big_noise, vec2(vm.x / 0.35 + seed * 7.0, seed * 5.0 + 0.4)).r;
		knock_r = max(0.4, 1.0 + 1.4 * use_wear * (along_n - 0.5) * yrs);
		float dy_arris = width * 0.5 - abs(vm.y);
		if (dings > 0.0 && dy_arris < 0.02 && px < 0.008) {
			float kc = floor(vm.x / 0.25);
			float key = sign(vm.y) + 3.0 * side;
			// (A thin rail or a drawer's divider less: on it a knock reads as a dash drawn along it.)
			float kp = dings * yrs * (0.2 + 0.5 * use_wear) * smoothstep(0.03, 0.09, width);
			if (wu_hash2(seed, vec2(kc, key), 1.0) < kp) {
				float x0 = (kc + 0.25 + 0.5 * wu_hash2(seed, vec2(kc, key), 2.0)) * 0.25;
				float hl = 0.008 + 0.025 * wu_hash2(seed, vec2(kc, key), 3.0);
				float kd = 0.004 + 0.008 * wu_hash2(seed, vec2(kc, key), 4.0);
				float ax = abs(vm.x - x0) / hl;
				// A notch: deepest in its middle, ragged along it.
				float prof = (1.0 - smoothstep(0.5, 1.0, ax)) * (0.7 + 0.3 * texture(big_noise, vec2(vm.x / 0.006, seed)).r);
				float inside = prof * (1.0 - smoothstep(kd * 0.6, kd, dy_arris));
				knock_r = max(knock_r, 1.0 + 3.0 * prof);
				// Bruised fibre: dirty when old, a torn pale when fresh.
				bool fresh = wu_hash2(seed, vec2(kc, key), 5.0) > 0.85;
				ucut = max(ucut, fresh ? 0.0 : inside * 0.7);
				upale = max(upale, fresh ? inside * 0.4 : 0.0);
				urub = max(urub, inside);
			}
		}
		// Dents and gouges: one cell in a 14 cm grid, a mark in some of them; floors and tops most.
		if (dings > 0.0 && px < 0.006) {
			// (Across a narrow board one row of cells its own width, so a mark is never placed off it.)
			vec2 cell = vec2(0.14, min(width, 0.14));
			vec2 m0 = vm + vec2(0.0, width * 0.5);
			vec2 cc = floor(m0 / cell);
			float hp = wu_hash2(seed, cc, 11.0);
			float dens = dings * yrs * mix(0.1, 0.42, up) * (0.5 + use_wear) * (role > 5.5 && role < 6.5 ? 2.5 : 1.0);
			// Where the use is: a floor's dents and spur cuts on its ways (the traffic map's feet), few by the
			// walls; a thin rail or divider hardly any (one row of cells along it reads as a dashed line).
			if (traffic > 0.0 && up > 0.5) {
				dens *= 0.15 + 2.2 * clamp(tr / max(traffic, 0.01), 0.0, 1.0);
			}
			dens *= smoothstep(0.03, 0.09, width);
			if (hp < dens) {
				vec2 ctr = (cc + 0.5 + 0.42 * (vec2(wu_hash2(seed, cc, 12.0), wu_hash2(seed, cc, 13.0)) - 0.5)) * cell;
				float kind = wu_hash2(seed, cc, 14.0);
				vec2 dv = m0 - ctr;
				if (kind < 0.5) {
					// A dent: a shallow bowl, its sides tilted to its middle, dirt packed in it.
					float r = 0.004 + 0.007 * wu_hash2(seed, cc, 15.0);
					float dn = length(dv) / r;
					float vis = smoothstep(1.0, 2.5, r / px);
					if (dn < 1.0) {
						float rim = 1.0 - smoothstep(0.75, 1.0, dn);
						vec2 t = -dv / r * 0.65 * rim * vis;
						use_tilt += vec2(t.x, t.y * side);
						ucut = max(ucut, (1.0 - dn * dn) * 0.6 * vis);
					}
				} else {
					// A cut or a gouge: a V groove a few centimetres long, any way across the grain.
					float an = wu_hash2(seed, cc, 16.0) * 3.14159;
					vec2 dir = vec2(cos(an), sin(an));
					float hl = 0.015 + 0.035 * wu_hash2(seed, cc, 17.0);
					float hw = 0.0008 + 0.0016 * wu_hash2(seed, cc, 18.0);
					float sa = dot(dv, dir);
					float s = dot(dv, vec2(-dir.y, dir.x));
					float taper = 1.0 - smoothstep(0.6, 1.0, abs(sa) / hl);
					float w = hw * taper;
					float vis = smoothstep(0.4, 1.5, hw / px) * step(abs(sa), hl);
					// Under a pixel wide it's drawn as a faint line a pixel wide, never sparkling.
					float wd = max(w, px * 0.75);
					float g = (1.0 - smoothstep(wd * 0.6, wd, abs(s))) * taper * mix(0.35, 1.0, vis);
					if (g > 0.0) {
						vec2 nd = vec2(-dir.y, dir.x) * -sign(s) * 0.55 * vis;
						use_tilt += vec2(nd.x, nd.y * side) * g;
						bool fresh = wu_hash2(seed, cc, 19.0) > 0.65;
						ucut = max(ucut, fresh ? 0.0 : g * 0.95);
						upale = max(upale, fresh ? g * 0.45 : 0.0);
						urub = max(urub, g);
					}
				}
			}
		}
		if (use_wear > 0.0) {
			float uw = use_wear * yrs;
			if (role > 2.5 && role < 3.5) {
				// A door's leaf (its latch at +Y): hands' grease round the push at 0.9-1.4 m by the latch
				// edge, boots at its foot.
				float hy = (width * 0.5 - vm.y);
				float hz = has_ground > 0.5 ? (world.y - ground) : vm.x;
				vec2 dp = vec2((hz - 1.1) / 0.32, (hy - 0.1) / 0.14);
				float push = (1.0 - smoothstep(0.3, 1.0, length(dp))) * (0.75 + 0.5 * n2);
				ugrime = max(ugrime, push * 0.8 * uw);
				ugloss = max(ugloss, push * 0.6 * uw);
				urub = max(urub, push * 0.7 * uw);
				float foot = (1.0 - smoothstep(0.05, 0.32, hz)) * smoothstep(0.35, 0.65, texture(big_noise, vm / vec2(0.12, 0.05) + seed * 3.0).r);
				ugrime = max(ugrime, foot * 0.7 * uw);
			} else if (role > 3.5 && role < 4.5 && up > 0.5) {
				// A tread dished where every foot lands: the middle of its width, a little to its front.
				vec2 e2 = (vm - c_mid) / vec2(blen * 0.34, width * 0.45);
				float e = length(e2);
				float dish = (1.0 - smoothstep(0.15, 1.0, e)) * uw;
				upale = max(upale, dish * 0.8);
				urub = max(urub, dish);
				vec2 t = -e2 / max(e, 1e-3) * 0.22 * dish * smoothstep(0.1, 0.6, e);
				use_tilt += vec2(t.x, t.y * side);
				knock_r *= 1.0 + 1.5 * uw;
			} else if (role > 4.5 && role < 5.5 && up > 0.5) {
				// One of a walk's middle boards (the builder's): worn along it, ragged, less toward its ends.
				float mid = smoothstep(0.0, 0.8, min(vm.x, blen - vm.x)) * clamp(0.7 + 0.9 * (n2 - 0.5), 0.0, 1.0);
				upale = max(upale, mid * 0.7 * uw);
				urub = max(urub, mid * uw);
				ugrime = max(ugrime, (1.0 - mid) * smoothstep(0.75, 1.0, abs(across)) * 0.4 * uw);
			} else if (role > 5.5 && role < 6.5 && up < 0.5) {
				// A kick board: boots' black heel marks, long smears along it.
				vec2 sc = floor(vm / vec2(0.09, 0.05));
				float sh = wu_hash2(seed, sc, 31.0);
				if (sh < 0.55 * uw) {
					vec2 o = (vm - (sc + 0.5) * vec2(0.09, 0.05)) / vec2(0.035 + 0.02 * wu_hash2(seed, sc, 32.0), 0.008 + 0.008 * sh);
					float smear = (1.0 - smoothstep(0.4, 1.0, length(o))) * (0.6 + 0.4 * wu_hash2(seed, sc, 33.0));
					ugrime = max(ugrime, smear);
				}
				ugrime = max(ugrime, 0.35 * uw * smoothstep(0.3, 0.7, n2));
			} else if (role > 6.5 && role < 7.5) {
				// A bar's top: its front's bullnose (the shaped top's curve) rubbed and dark with forearms,
				// cigarettes left burning on that edge, a pair of initials cut in the top now and then.
				float nose = smoothstep(0.2, 0.45, wnormal.y) * (1.0 - smoothstep(0.85, 0.97, wnormal.y));
				ugrime = max(ugrime, nose * 0.55 * uw * (0.7 + 0.6 * n2));
				ugloss = max(ugloss, nose * 0.8 * uw);
				urub = max(urub, nose * 0.8 * uw);
				float bc = floor(vm.x / 0.4);
				float bh = wu_hash2(seed, vec2(bc, 0.0), 41.0);
				if (bh < 0.6 * uw && wnormal.y > 0.3) {
					vec2 bctr = vec2((bc + 0.2 + 0.6 * wu_hash2(seed, vec2(bc, 0.0), 42.0)) * 0.4, 0.0);
					// A burn: a short dark oval across the edge where the cigarette lay (the nose's curve).
					float bl = 0.018 + 0.012 * bh;
					float bo = abs(vm.x - bctr.x) / bl;
					float bn = nose * (1.0 - smoothstep(0.5, 1.0, bo));
					uburn = max(uburn, bn * (0.6 + 0.4 * wu_hash2(seed, vec2(bc, 0.0), 43.0)));
				}
				// Initials: one pair a 1.5 m of top at most, on the top, cut and gone dark.
				float ic = floor(vm.x / 1.5);
				if (wnormal.y > 0.95 && wu_hash2(seed, vec2(ic, 7.0), 51.0) < 0.5 * uw && px < 0.003) {
					float lh = 0.028;
					vec2 org = vec2((ic + 0.3 + 0.4 * wu_hash2(seed, vec2(ic, 7.0), 52.0)) * 1.5, 0.0);
					vec2 lp = (vm - org) / (lh / 1.4);
					// Read from the customers' side: the letters' up is the top's -Y or +Y by the seed.
					lp.y = wu_hash2(seed, vec2(ic, 7.0), 53.0) > 0.5 ? lp.y : -lp.y;
					lp += vec2(1.2, 0.7);
					if (lp.x > -0.3 && lp.x < 2.6 && lp.y > -0.3 && lp.y < 1.7) {
						float k2 = step(1.2, lp.x);
						int mask = wu_letter(wu_hash2(seed, vec2(ic, 8.0 + k2), 54.0));
						float d = wu_letter_dist(lp - vec2(k2 * 1.4, 0.0), mask) * (lh / 1.4);
						float wd = max(0.0008, px * 0.75);
						float g = 1.0 - smoothstep(wd * 0.6, wd, d);
						ucut = max(ucut, g * 0.85);
						urub = max(urub, g);
					}
				}
			} else if (role > 7.5 && role < 8.5 && up > 0.5) {
				// A chair's seat: polished where you sit (its middle, toward the back), the front edge
				// rubbed by legs.
				vec2 so = (vm - vec2(blen * 0.5, -width * 0.06)) / vec2(blen * 0.36, width * 0.34);
				float sit = (1.0 - smoothstep(0.3, 1.0, length(so))) * uw;
				ugloss = max(ugloss, sit * 0.8);
				urub = max(urub, sit * 0.55);
				float front = smoothstep(width * 0.5 - 0.03, width * 0.5, vm.y) * uw;
				urub = max(urub, front * 0.8);
				ugrime = max(ugrime, front * 0.3);
			} else if (role > 8.5) {
				// A grip: polished all over (a chair's crest), or at the hand's height on a building's
				// member (a door's jamb), and grimy there.
				float band = has_ground > 0.5
						? smoothstep(0.75, 0.95, world.y - ground) * (1.0 - smoothstep(1.35, 1.6, world.y - ground))
						: 1.0;
				ugloss = max(ugloss, band * 0.7 * uw);
				ugrime = max(ugrime, band * (0.35 + 0.3 * n2) * uw * has_ground);
				urub = max(urub, band * 0.5 * uw);
			}
		}
	}
}

// The use pass, drawn (moved from scan_wood, #1631 M1): bare wood worn pale, polish warmer and lighter, grime and
// cuts dark, burns charred black-brown at their middle with a scorched halo.
void wl_use_draw(inout vec3 col, inout float rough, inout float wear, float urub, float ugloss, float ugrime, float upale,
		float ucut, float uburn) {
	if (upale + ugloss + ugrime + ucut + uburn > 0.0) {
		float lw = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(col, mix(col, vec3(lw), 0.35) * 1.35 + vec3(0.02, 0.017, 0.012), clamp(upale, 0.0, 1.0) * 0.75);
		col = mix(col, col * vec3(1.12, 1.06, 0.98), ugloss);
		col = mix(col, col * vec3(0.5, 0.45, 0.39), clamp(ugrime, 0.0, 1.0) * 0.75);
		col = mix(col, col * vec3(0.42, 0.37, 0.32), clamp(ucut, 0.0, 1.0));
		float char_ = smoothstep(0.45, 0.9, uburn);
		col = mix(col, col * vec3(0.55, 0.42, 0.3), smoothstep(0.0, 0.5, uburn) * 0.7);
		col = mix(col, vec3(0.035, 0.028, 0.022), char_ * 0.9);
		rough = mix(rough, 0.32, ugloss * 0.8);
		rough = mix(rough, 0.9, max(ucut, char_) * 0.7);
		wear = max(wear, char_);
	}
}

// --- The masks: the debug view's (wear_debug > 0), and the soot plume layer 6 draws ---------------------------------

// The plan map at a point: (feet, by a wall, damp), 0 outside it or off its floor's level (under it: the joists).
vec3 wl_plan(vec3 world) {
	if (!has_traffic_map) {
		return vec3(0.0);
	}
	vec2 tq = vec2(dot(world - traffic_origin, traffic_u), dot(world - traffic_origin, traffic_v));
	bool inside = all(greaterThanEqual(tq, vec2(0.0))) && all(lessThanEqual(tq, vec2(1.0))) && world.y - traffic_y > -0.03 && world.y - traffic_y < 0.6;
	return inside ? texture(traffic_map, tq).rgb : vec3(0.0);
}

// A plume over each source: narrow over it, widening as it rises, spread under the ceiling.
float wl_soot(vec3 world) {
	float s = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= wear_source_count) {
			break;
		}
		vec4 src = wear_sources[i];
		float dy = world.y - src.y;
		float r = 0.25 + 0.45 * max(dy, 0.0);
		float dh = length(world.xz - src.xz);
		float rise = smoothstep(-0.15, 0.25, dy);
		float ceil_k = 1.0 + 1.5 * smoothstep(wear_ceiling_y - 0.6, wear_ceiling_y, world.y);
		s = max(s, src.w * rise * exp(-pow(dh / (r * ceil_k), 2.0)));
	}
	return clamp(s, 0.0, 1.0);
}

// The edges of each door and window: its jambs and head a hand's width out from it, and under a window's sill.
float wl_openings(vec3 world) {
	float e = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= wear_opening_count) {
			break;
		}
		vec4 at = wear_open_at[i];
		vec4 dir = wear_open_dir[i];
		vec2 al = dir.xy;
		vec2 d = world.xz - at.xz;
		float s = abs(dot(d, al)) - at.w;
		float off = abs(dot(d, vec2(-al.y, al.x)));
		float h = world.y - at.y;
		float near_wall = 1.0 - smoothstep(0.25, 0.4, off);
		float jamb = (1.0 - smoothstep(0.0, 0.18, abs(s - 0.06))) * step(0.0, h) * step(h, dir.z + 0.15);
		float head = (1.0 - smoothstep(0.0, 0.15, abs(h - dir.z - 0.06))) * step(s, 0.15);
		float under = dir.w > 0.5 ? (1.0 - smoothstep(0.0, 0.5, -h)) * step(h, 0.0) * step(s, 0.05) : 0.0;
		e = max(e, near_wall * max(max(jamb, head), under));
	}
	return e;
}

// The height bands over the floor below (the cellar's or the ground floor's): kick, hands, the ceiling's top.
vec3 wl_bands(vec3 world) {
	float fl = world.y < wear_ground_y - 0.2 ? wear_cellar_y : wear_ground_y;
	float h = world.y - fl;
	float kick = 1.0 - smoothstep(0.3, 0.38, h);
	float hands = smoothstep(0.85, 0.92, h) * (1.0 - smoothstep(1.55, 1.62, h));
	float top = world.y < wear_ground_y - 0.2 ? 0.0 : smoothstep(wear_ceiling_y - 0.52, wear_ceiling_y - 0.48, world.y);
	return vec3(kick, hands, top) * step(0.0, h);
}

// Damp: the plan map's B on the ground floor (by outer doors and under windows), and a cellar from its floor up.
float wl_damp(vec3 world, vec3 plan) {
	float cellar = world.y < wear_ground_y - 0.2 ? 0.45 + 0.55 * (1.0 - smoothstep(0.0, 1.2, world.y - wear_cellar_y)) : 0.0;
	return max(plan.b, cellar);
}

// The false colour (wear_debug's note).
vec3 wl_debug(vec3 col, vec3 world, vec3 wnormal, float use_mask, out vec3 glow) {
	vec3 plan = wl_plan(world) * step(-0.5, wnormal.y);  // (not a floor board's underside)
	float soot = wl_soot(world);
	float damp = wl_damp(world, plan);
	float edges = wl_openings(world);
	float up = smoothstep(0.6, 0.95, wnormal.y);
	float dust = wear_dust * up * (1.0 - plan.r) * (0.4 + 0.6 * max(plan.g, 1.0 - step(0.001, plan.r + plan.g)));
	vec3 bands = wl_bands(world);
	vec3 g = vec3(0.0);
	if (wear_debug == 1) {
		g = max(g, vec3(1.0, 0.1, 0.05) * soot);
		g = max(g, vec3(0.1, 0.3, 1.0) * damp);
		g = max(g, vec3(0.1, 1.0, 0.2) * edges);
		g = max(g, vec3(1.0, 0.9, 0.1) * plan.r);
		g = max(g, vec3(0.9, 0.1, 0.9) * plan.g);
		g = max(g, vec3(0.8) * dust);
	} else if (wear_debug == 2) {
		g = vec3(1.0, 0.9, 0.1) * plan.r;
	} else if (wear_debug == 3) {
		g = vec3(0.9, 0.1, 0.9) * plan.g;
	} else if (wear_debug == 4) {
		g = vec3(0.1, 0.3, 1.0) * damp;
	} else if (wear_debug == 5) {
		g = vec3(1.0, 0.1, 0.05) * soot;
	} else if (wear_debug == 6) {
		g = vec3(0.1, 1.0, 0.2) * edges;
	} else if (wear_debug == 7) {
		g = vec3(0.8) * dust;
	} else if (wear_debug == 8) {
		g = bands;
	} else {
		g = vec3(1.0, 0.5, 0.1) * clamp(use_mask, 0.0, 1.0);
	}
	glow = g;
	return vec3(dot(col, vec3(0.3, 0.59, 0.11))) * 0.35;
}


// --- Layers 4-6 on the walls and ceilings inside (#1556 M2) -------------------------------------------------
// Grime and grease (4), damp (5), soot and smoke (6), drawn from the wear context alone on a building's inside
// walls and ceilings (its `inside*`, `ceiling` and `joists` finishes: SpecBuilding keys their copies apart and sets
// `wear_inside`), never painted by hand: hands' grease where men lean and beside the doors, boots at the foot;
// damp rising from the floor to a ragged tide line, under each window's sill and where the roof leaks; soot over
// each stove and lamp and along the ceiling, tobacco yellowing up the walls. All by the building's age, its `use`
// and cut by its `clean` (the hotel's public rooms nearly clean). What the period photographs show
// (docs/concept/lived-in-walls-references.md): walls and ceilings darkest over stoves and lamps (The Care of a House:
// ceilings "above a chandelier, stove, or register" go first), grease and wear by the doors and where men
// stand, whitewash yellowing overhead. Dials: config/wear_layers.json (WearContext.apply).
uniform float wear_inside = 0.0;
// The context's age 0-1, and its use: traffic, smoking, damp, lean; how clean it's kept.
uniform float wear_age = 0.5;
uniform vec4 wear_use = vec4(0.5, 0.0, 0.25, 0.0);
uniform float wear_clean = 0.0;
// Roof leaks (old buildings): xz where, y the top ceiling, w the stain's radius. Up to 4.
uniform int wear_leak_count = 0;
uniform vec4 wear_leaks[4];
// How strong each layer is drawn: grime, damp, soot (the dials' `gain`).
uniform vec3 wear_gain = vec3(1.0);
uniform vec3 wear_grease : source_color = vec3(0.46, 0.41, 0.35);
uniform vec3 wear_scuff : source_color = vec3(0.42, 0.39, 0.36);
uniform vec3 wear_wet : source_color = vec3(0.7, 0.7, 0.71);
uniform vec3 wear_tide : source_color = vec3(0.55, 0.45, 0.34);
uniform vec3 wear_soot : source_color = vec3(0.26, 0.23, 0.2);
uniform vec3 wear_tobacco : source_color = vec3(0.86, 0.7, 0.47);

// A few octaves of the library's noise: soft blotches, never a repeat a man would see in a room.
float wl_fbm(vec2 p) {
	return 0.5 * texture(big_noise, p).r + 0.3 * texture(big_noise, p * 2.31 + 0.17).r + 0.2 * texture(big_noise, p * 5.13 + 0.41).r;
}

// How near a door a point on a wall is (0-1, gone 2 m along the wall from its jambs): where men stand and lean.
float wl_door_near(vec3 world) {
	float e = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= wear_opening_count) {
			break;
		}
		vec4 dir = wear_open_dir[i];
		if (dir.w > 0.5) {
			continue;
		}
		vec4 at = wear_open_at[i];
		vec2 d = world.xz - at.xz;
		float s = abs(dot(d, dir.xy)) - at.w;
		float off = abs(dot(d, vec2(-dir.y, dir.x)));
		e = max(e, (1.0 - smoothstep(0.0, 2.0, s)) * (1.0 - smoothstep(0.4, 1.5, off)));
	}
	return e;
}

// Beside each door's jambs at hand height (and on its reveal), where it's pushed and held: 0-1.
float wl_door_hands(vec3 world) {
	float e = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= wear_opening_count) {
			break;
		}
		vec4 dir = wear_open_dir[i];
		if (dir.w > 0.5) {
			continue;
		}
		vec4 at = wear_open_at[i];
		vec2 al = dir.xy;
		vec2 d = world.xz - at.xz;
		float along = dot(d, al);
		float s = abs(along) - at.w;
		float off = abs(dot(d, vec2(-al.y, al.x)));
		float h = world.y - at.y;
		// One side the latch's (more), by the door: a hand's reach out from the jamb, fading.
		float side = (along > 0.0) == (fract(float(i) * 0.618 + at.x * 3.1) > 0.5) ? 1.0 : 0.55;
		float beside = (1.0 - smoothstep(0.05, 0.45, s)) * step(-0.12, s);
		float hh = smoothstep(0.75, 0.95, h) * (1.0 - smoothstep(1.55, 1.85, h));
		e = max(e, side * beside * hh * (1.0 - smoothstep(0.3, 0.45, off)));
	}
	return e;
}

// Under each window's sill: water off the sill and through its joints, a stain down the wall: (stain, tide rim).
vec2 wl_sill_damp(vec3 world, float brk) {
	vec2 r = vec2(0.0);
	for (int i = 0; i < 16; i++) {
		if (i >= wear_opening_count) {
			break;
		}
		vec4 dir = wear_open_dir[i];
		if (dir.w < 0.5) {
			continue;
		}
		vec4 at = wear_open_at[i];
		vec2 al = dir.xy;
		vec2 d = world.xz - at.xz;
		float s = abs(dot(d, al)) - at.w;
		float off = abs(dot(d, vec2(-al.y, al.x)));
		float dd = at.y - world.y;
		// How far down it reaches: each window its own, ragged across.
		float reach = (0.25 + 0.55 * fract(at.x * 7.13 + at.z * 3.7)) * (0.7 + 0.6 * brk);
		float across = 1.0 - smoothstep(-0.02, 0.1, s);
		float down = step(-0.03, dd) * (1.0 - smoothstep(reach * 0.75, reach, dd));
		float near = 1.0 - smoothstep(0.3, 0.45, off);
		float st = across * down * near;
		float rim = across * near * step(0.0, dd) * smoothstep(reach * 0.6, reach * 0.8, dd) * (1.0 - smoothstep(reach * 0.85, reach, dd));
		r = max(r, vec2(st, rim));
	}
	return r;
}

// The soot over each source as it's drawn: a column a hand wide over a lamp's chimney, a stove's wider, opening as
// it rises and spreading a little under the ceiling (the debug view's `wl_soot` is the wider reach of the smoke).
float wl_plume(vec3 world) {
	float s = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= wear_source_count) {
			break;
		}
		vec4 src = wear_sources[i];
		float dy = world.y - src.y;
		float r = (0.16 + 0.5 * src.w * src.w) + 0.32 * max(dy, 0.0);
		float ceil_k = 1.0 + 0.7 * smoothstep(wear_ceiling_y - 0.4, wear_ceiling_y, world.y);
		float rise = smoothstep(0.05, 0.4, dy);
		float d = length(world.xz - src.xz) / (r * ceil_k);
		s += (0.35 + 0.65 * src.w) * rise * exp(-d * d);
	}
	return clamp(s, 0.0, 1.0);
}

// Layers 4-6 drawn on an inside wall or ceiling. `ground` the floor under the member (the room's), `pcov` how much
// of it is painted. Returns how much of a coat's gleam is left (soot and grease dull it).
float wl_walls(inout vec3 col, inout float rough, vec3 world, vec3 wnormal, float ground) {
	if (wear_inside < 0.5 || bisect < 9 || ground < -500.0) {
		return 1.0;
	}
	bool ceil_face = wnormal.y < -0.6;
	bool wall = abs(wnormal.y) < 0.5;
	if (!ceil_face && !wall) {
		return 1.0;
	}
	float a = 0.3 + 0.7 * smoothstep(0.0, 1.0, wear_age);
	float kc = 1.0 - 0.8 * wear_clean;
	float tu_ = wear_use.x;
	float smoking = wear_use.y;
	float damp = wear_use.z;
	float lean = max(wear_use.w, 0.6 * tu_);
	// The room's ceiling over this floor: the ground floor's, the cellar's (the ground floor over it), an upper
	// floor's as tall as the ground floor's.
	float storey = wear_ceiling_y - wear_ground_y;
	float top = abs(ground - wear_ground_y) < 0.3 ? wear_ceiling_y : (ground < wear_ground_y - 0.3 ? wear_ground_y - 0.2 : ground + storey);
	float h = world.y - ground;
	// The wall's own plane (along it, up), or the ceiling's.
	vec2 t2 = normalize(vec2(-wnormal.z, wnormal.x) + vec2(1e-4, 0.0));
	vec2 wq = wall ? vec2(dot(world.xz, t2), world.y) : world.xz;
	float b1 = wl_fbm(wq / 1.1 + 0.23);
	float b2 = wl_fbm(wq / 0.3 + 0.71);
	float lum0 = dot(col, vec3(0.3, 0.59, 0.11));
	float l4 = 0.0;
	float l6 = 0.0;

	// 4. Grime and grease: the hands band where men lean (ragged, patchy), beside the doors; boots at the foot.
	if (wall) {
		float hj = h + (b1 - 0.5) * 0.18;
		float hands = smoothstep(0.82, 1.02, hj) * (1.0 - smoothstep(1.4, 1.7, hj));
		float door = wl_door_hands(world);
		// (Critic round 1: an even band reads painted on. Patchy, and most where men stand: by the doors and the stoves.)
		float patch = smoothstep(0.42, 0.75, b1) * (0.5 + 0.5 * smoothstep(0.3, 0.7, wl_fbm(wq / 0.55 + 0.9)));
		float near = max(wl_door_near(world), wl_plume(world + vec3(0.0, 1.2, 0.0)));
		float g4 = a * (0.35 + 0.65 * tu_) * (hands * (0.35 + 0.65 * lean) * patch * (0.25 + 0.75 * near) * (0.6 + 0.4 * b2) * 1.6 + door * (0.55 + 0.45 * b2));
		g4 = clamp(g4 * wear_gain.x * kc, 0.0, 1.0);
		col = mix(col, col * wear_grease, g4 * 0.85);
		rough = mix(rough, 0.48, g4 * 0.55);
		// Boots: black scuffs along the foot, long and low, more on a busy floor.
		float kick = 1.0 - smoothstep(0.12, 0.32 + 0.12 * b1, h);
		float sc = smoothstep(0.58, 0.74, texture(big_noise, vec2(wq.x / 0.55, wq.y / 0.06) + 0.33).r);
		float gk = clamp((0.35 + 0.65 * tu_) * a * kick * (0.3 + 0.7 * sc) * wear_gain.x * kc, 0.0, 1.0);
		col = mix(col, col * wear_scuff, gk * 0.8);
		rough = mix(rough, 0.85, gk * 0.4);
		l4 = max(g4, gk);
	}

	// 5. Damp: rising from the floor to a ragged tide line (the ground floor and a cellar), under the sills,
	// and where the roof leaks.
	float wet = 0.0;
	float rim = 0.0;
	if (wall) {
		float low = ground < wear_ground_y + 0.3 ? 1.0 : 0.15;
		float cellar = ground < wear_ground_y - 0.3 ? 1.6 : 1.0;
		float tl = (0.12 + 0.4 * damp * cellar) * (0.6 + 0.8 * wl_fbm(vec2(wq.x / 2.2, 0.37)));
		float rise = (1.0 - smoothstep(tl - 0.05, tl, h)) * low;
		float r1 = smoothstep(tl - 0.07, tl - 0.02, h) * (1.0 - smoothstep(tl - 0.01, tl + 0.015, h)) * low;
		float k = a * smoothstep(0.08, 0.3, damp) * (0.5 + 0.5 * damp);
		wet = max(wet, rise * k * (0.7 + 0.3 * b1));
		rim = max(rim, r1 * k * 0.7);
		vec2 sill = wl_sill_damp(world, b1) * damp * a * 1.4;
		// Its drips: runs down from the sill, not a flat patch.
		float runs = smoothstep(0.35, 0.7, texture(big_noise, vec2(wq.x / 0.06, wq.y / 1.2) + 0.59).r);
		wet = max(wet, sill.x * (0.35 + 0.65 * runs));
		rim = max(rim, sill.y * (0.5 + 0.5 * runs));
	}
	for (int i = 0; i < 4; i++) {
		if (i >= wear_leak_count) {
			break;
		}
		vec4 lk = wear_leaks[i];
		float dh = length(world.xz - lk.xz);
		if (ceil_face && abs(world.y - lk.y) < 0.5) {
			// A ring on the boards over the room: browner at its rim, irregular.
			float rr = lk.w * (0.75 + 0.5 * b1);
			wet = max(wet, (1.0 - smoothstep(rr * 0.85, rr, dh)) * a * 0.8);
			rim = max(rim, smoothstep(rr * 0.7, rr * 0.92, dh) * (1.0 - smoothstep(rr * 0.92, rr * 1.05, dh)) * a);
		} else if (wall && world.y < lk.y && world.y > lk.y - 1.6) {
			// Down a wall under it: runs from the ceiling, longest in the middle.
			float wide = lk.w * 0.8;
			float runs = smoothstep(0.3, 0.65, texture(big_noise, vec2(wq.x / 0.05, wq.y / 1.5) + 0.21).r);
			float reach = 0.5 + 1.0 * (1.0 - smoothstep(0.0, wide, dh)) * (0.5 + 0.5 * b1);
			float st = (1.0 - smoothstep(wide * 0.6, wide, dh)) * (1.0 - smoothstep(reach * 0.7, reach, lk.y - world.y));
			wet = max(wet, st * (0.3 + 0.7 * runs) * a);
			rim = max(rim, st * smoothstep(reach * 0.5, reach * 0.7, lk.y - world.y) * (1.0 - smoothstep(reach * 0.7, reach, lk.y - world.y)) * a * runs);
		}
	}
	wet = clamp(wet * wear_gain.y * kc, 0.0, 1.0);
	rim = clamp(rim * wear_gain.y * kc, 0.0, 1.0);
	col = mix(col, col * wear_wet, wet * 0.75);
	col = mix(col, col * wear_tide, rim * 0.7);
	rough = mix(rough, 0.9, max(wet, rim) * 0.3);

	// 6. Soot and smoke: a plume over each source, the ceiling's band (by how many sources and the smokers), tobacco
	// up the walls; uneven, strongest overhead.
	float plume = wl_plume(world) * (0.55 + 0.45 * b2) * (0.7 + 0.6 * b1);
	float fires = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= wear_source_count) {
			break;
		}
		fires += wear_sources[i].w;
	}
	float room_smoke = clamp(0.1 * fires + 0.6 * smoking, 0.0, 1.0);
	float band = ceil_face ? 1.0 : smoothstep(top - 0.9, top - 0.05, world.y);
	float cs = band * room_smoke * (0.45 + 0.55 * b1);
	l6 = clamp((plume * 1.4 + cs * 0.75) * a * wear_gain.z * kc, 0.0, 1.0);
	col = mix(col, col * wear_soot, l6 * 0.8);
	rough = mix(rough, 0.92, l6 * 0.5);
	float tob = smoking * a * (ceil_face ? 1.0 : smoothstep(1.0, max(top, 1.5), h)) * (0.6 + 0.4 * b1);
	tob = clamp(tob * wear_gain.z * kc, 0.0, 1.0);
	// (Yellowing shows on what's pale: a white paint, a pale plaster; little on dark wood.)
	col = mix(col, col * wear_tobacco, tob * (0.35 + 0.65 * smoothstep(0.2, 0.6, lum0)));
	return 1.0 - 0.8 * max(l6, l4);
}

// --- Layers 3, 4 and 7 on the floors, 7 on the furniture, and the oak's pores (layer 1) (#964 M3) ---------------
// Drawn from the wear context's plan map alone (Sean, 2026-12-09: the worn paths, the dirt and the dust come only from
// the traffic map, #1760's footfall once it's baked; nothing guessed): no map, no path and no wall band, only the
// still air's film of dust by age. Breakup from the wear atlas (tools/textures/wear_atlas.py: R grime blotches, G
// speckle, B scuff, A cracks; tileable, from the library's CC0 ground and plaster scans).
// Layer 1, the oak's own figure (FN1, #964): `pores` the open earlywood pores, a fine dark stipple along the grain;
// `ray_fleck` the medullary rays, pale lustrous flakes on a quartersawn board's face and short dark ticks on a
// flatsawn one. 0 draws neither. After the Wood Handbook ch. 2 (red oak: ring-porous, large earlywood pores, rays up
// to an inch high on the quartersawn face) and the period's quartered-oak office furniture.
uniform float pores : hint_range(0.0, 1.0) = 0.0;
uniform float ray_fleck : hint_range(0.0, 1.0) = 0.0;
// #1790: the floors made stronger (a path seen from the doorway, the sheen broken by wear); false draws M3's floors
// as merged (`-- --wear-floors=m3`, the before).
uniform bool wear_floor_b = true;
// How the scour takes the lane (#1790): 0 round 1 (the whole lane scoured pale), 1 round 2 (only its trodden core;
// the whole lane dull). Sean's pick, #1790's issue.
uniform float wear_floor_core : hint_range(0.0, 1.0) = 1.0;
// #1818 (round 3, `--wear-floors=r3`): every board its own tone and wear, and the oak's flakes gone to their mean
// before they're a pixel or two (the drawers' pale dashes at 5 m).
uniform bool wear_floor_r3 = true;

// An integer hash (PCG-style): the same on every triangle and GPU, unlike a sine on a lattice (#928's trap).
float wl_ihash(vec2 c, float s) {
	uvec3 v = uvec3(ivec3(int(floor(c.x)), int(floor(c.y)), int(floor(s * 1000.0))));
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	return float(v.x & 0xFFFFFFu) / 16777215.0;
}

// The plan map anywhere in a storey over its floor (furniture's tops, a bench): (feet, by a wall), 0 off it.
vec2 wl_plan_storey(vec3 world) {
	if (!has_traffic_map) {
		return vec2(0.0);
	}
	vec2 tq = vec2(dot(world - traffic_origin, traffic_u), dot(world - traffic_origin, traffic_v));
	bool inside = all(greaterThanEqual(tq, vec2(0.0))) && all(lessThanEqual(tq, vec2(1.0))) && world.y - traffic_y > -0.05 && world.y - traffic_y < 2.6;
	return inside ? texture(traffic_map, tq).rg : vec2(0.0);
}

// Layer 3's relief: how hard the wood is at a point (latewood dark and hard 1, earlywood pale and soft 0), from the
// scan's value against its neighbourhood (`lum`, `mean`).
float wl_hardness(float lum, float mean) {
	return clamp(0.5 - (lum / max(mean, 1e-3) - 1.0) * 2.8, 0.0, 1.0);
}

// Layers 3, 4 and 7 on a floor's top (FL1, `traffic` > 0). `tr` feet's wear (wl_traffic: the plan's R by age),
// `by_wall` the plan's G by age, `feet` the plan's R as it is; `hard` the wood's hardness here and `dhard` its slope
// across the grain (per metre; 0 far off, `rfade`). Returns what's left of the boards' sheen (dust and scouring dull it).
// Real scoured fir (#964, the judge on #901): the soft earlywood worn below the latewood, the grain standing up in
// relief, matte, the colour the bare wood's own pale tan, not a milky lift; dirt packed in the hollows, the path's
// margins and the joints; by the walls, where nobody treads, the old oil dark and the dust lying on it.
// (M3 as merged, #964: the before of #1790, `--wear-floors=m3`.)
float wl_floor_m3(inout vec3 col, inout vec3 nrm, inout float rough, vec3 world, float tr, float by_wall, float feet,
		float hard, float dhard, float rfade, float ag, float across, float seed) {
	vec4 a1 = texture(wear_atlas, world.xz / 1.3 + 0.17);
	vec4 a2 = texture(wear_atlas, world.xz / 0.41 + 0.53);
	float agk = smoothstep(0.0, 1.0, ag);
	// Layer 1 at its age: an oiled fir floor darkens and loses its red as its oil ages and takes dirt.
	float lt0 = dot(col, vec3(0.3, 0.59, 0.11));
	// (Round 1, the judge: every board one saturated orange-red, an ipe deck's stain; the critic: old went cold
	// silver-grey. Oiled fir browns as its oil ages: toward a warm brown, less red, each board its own.)
	col *= 1.0 - 0.22 * traffic * smoothstep(0.5, 1.0, ag);
	vec3 brown = vec3(lt0) * vec3(1.12, 0.97, 0.76);
	float bk = wl_ihash(vec2(17.0, 29.0), seed);
	col = mix(col, brown, traffic * (0.32 + 0.25 * smoothstep(0.2, 1.0, ag) + 0.15 * (bk - 0.5)));
	col *= 1.0 + 0.14 * traffic * (wl_ihash(vec2(31.0, 7.0), seed) - 0.5);
	float sheen = 1.0;

	// 3. Abrasion: the path scoured to the bare wood, the soft wood worn below the hard.
	float s = smoothstep(0.0, 0.9, tr) * (0.8 + 0.4 * a1.r);
	s = clamp(s, 0.0, 1.0);
	if (s > 0.001) {
		float lt = dot(col, vec3(0.3, 0.59, 0.11));
		vec3 bare = lt * vec3(1.2, 1.0, 0.74) * 1.2 + vec3(0.012, 0.009, 0.004);
		// (Round 0, software: a whole-path mix to the bare colour read as a grey haze again. The soft earlywood is
		// scoured to the bare tan; the hard latewood keeps its old oil's darker colour, so the grain stands out.)
		col = mix(col, bare * 1.12, 0.88 * s * (1.0 - 0.45 * hard));
		// A little grey dirt in the hollows (the soft wood), most at the path's edges.
		col *= mix(vec3(1.0), vec3(0.93, 0.91, 0.88), (1.0 - hard) * s * (1.0 - smoothstep(0.5, 1.0, tr)));
		// The relief: about 0.3 mm between the hard and the soft (a tilt of its slope), fading off as the grain
		// gets finer than a pixel.
		nrm.y -= clamp(0.0003 * dhard, -0.6, 0.6) * s * rfade;
		nrm.xy *= 1.0 + 0.35 * s;
		rough = mix(rough, mix(0.97, 0.9, hard), 0.9 * s);
		// (Round 1: the path a glossy whitish haze in the lamplight: scoured wood is dull.)
		sheen *= 1.0 - 0.75 * s;
	}

	// 4. Dirt packed in the path's margins (pushed aside by the feet) and in the joints, deepest along the path.
	float margin = smoothstep(0.04, 0.3, tr) * (1.0 - smoothstep(0.4, 0.85, tr));
	float m4 = margin * (0.45 + 0.75 * a1.r) * (0.5 + 0.5 * agk);
	col = mix(col, col * vec3(0.7, 0.66, 0.6), clamp(m4, 0.0, 1.0) * 0.55);
	float joint = smoothstep(0.8, 0.98, abs(across));
	float j4 = joint * (0.25 + 0.75 * agk) * (0.45 + 0.55 * a2.a) * (0.5 + 1.2 * smoothstep(0.0, 0.5, tr) + 0.6 * by_wall);
	col = mix(col, col * vec3(0.46, 0.42, 0.38), clamp(j4, 0.0, 1.0) * 0.6);
	rough = mix(rough, 1.0, clamp(max(m4, j4), 0.0, 1.0) * 0.4);

	// 7. Dust: thick by the walls and in the corners (the plan's G) on the dark old oil, a thin film wherever feet
	// don't go, nothing on the path; speckled and blotched, rough, the sheen gone under it.
	float away = 1.0 - smoothstep(0.02, 0.3, feet);
	col *= 1.0 - 0.45 * by_wall * (0.6 + 0.4 * a1.r);
	float d7 = (0.08 + 0.22 * wear_dust) * agk * away + 0.75 * by_wall;
	d7 *= (0.45 + 0.75 * a1.r) * (0.75 + 0.5 * a2.b);
	d7 = clamp(d7, 0.0, 1.0);
	float grit = smoothstep(0.7, 0.95, a2.g) * d7;
	col = mix(col, furniture_dust * mix(0.75, 1.0, a1.g), d7 * 0.48);
	col = mix(col, furniture_dust * 1.1, grit * 0.35);
	rough = mix(rough, 1.0, d7 * 0.85);
	sheen *= 1.0 - 0.75 * d7;
	return sheen;
}

float wl_floor(inout vec3 col, inout vec3 nrm, inout float rough, vec3 world, float tr, float by_wall, float feet,
		float hard, float dhard, float rfade, float ag, float across, float seed, float along, out float froug) {
	if (!wear_floor_b) {
		froug = -1.0;
		return wl_floor_m3(col, nrm, rough, world, tr, by_wall, feet, hard, dhard, rfade, ag, across, seed);
	}
	vec4 a1 = texture(wear_atlas, world.xz / 1.3 + 0.17);
	vec4 a2 = texture(wear_atlas, world.xz / 0.41 + 0.53);
	// The oil's own unevenness over metres (a floor oiled by hand, patchily, for years).
	vec4 a3 = texture(wear_atlas, world.xz / 3.7 + 0.71);
	float agk = smoothstep(0.0, 1.0, ag);
	float bk = wl_ihash(vec2(17.0, 29.0), seed);
	float bk2 = wl_ihash(vec2(31.0, 7.0), seed);
	// Layer 1 at its age: an oiled fir floor browns and darkens as its oil ages and takes dirt; each board its own.
	float lt0 = dot(col, vec3(0.3, 0.59, 0.11));
	col *= 1.0 - 0.22 * traffic * smoothstep(0.5, 1.0, ag);
	vec3 brown = vec3(lt0) * vec3(1.12, 0.97, 0.76);
	col = mix(col, brown, traffic * (0.32 + 0.25 * smoothstep(0.2, 1.0, ag) + 0.15 * (bk - 0.5)));
	col *= 1.0 + 0.14 * traffic * (bk2 - 0.5);
	// #1818, board to board (both judges, every round: "stained decking, one tone"): each board its own tone. Most
	// within a few percent; one in five darker, soaked with more oil and dirt over the years; one in six paler and
	// drier, sanded or scrubbed more; one in fifteen replaced, younger and warmer, its oil not yet gone brown. Soft
	// along the board (the oil soaked in unevenly over a metre or two), so no board is a pasted rectangle; its sheen
	// and its share of the path's wear its own too (below).
	float bt = 0.0;
	float brep = 0.0;
	float bwear = 1.0;
	if (wear_floor_r3) {
		float b3 = wl_ihash(vec2(43.0, 11.0), seed);
		float b4 = wl_ihash(vec2(5.0, 61.0), seed);
		float b5 = wl_ihash(vec2(71.0, 23.0), seed);
		float dark = smoothstep(0.78, 0.82, b4);
		float pale = 1.0 - smoothstep(0.15, 0.19, b4);
		// (GPU round 1, the judge: still one tone board to board at 1 and 5 m: a wider spread.)
		bt = (b3 - 0.5) * 0.24 - dark * (0.26 + 0.16 * b3) + pale * (0.18 + 0.14 * b3);
		float soft = texture(big_noise, vec2(along / 2.3 + seed * 5.3, seed * 1.7)).r;
		bt *= 0.7 + 0.6 * soft;
		bt *= traffic;
		col *= 1.0 + bt;
		// Dark boards a little warmer (the oil), pale ones drier, toward a straw grey.
		col *= mix(vec3(1.0), bt < 0.0 ? vec3(1.04, 0.98, 0.9) : vec3(0.97, 1.0, 1.05), clamp(abs(bt) * 3.0, 0.0, 1.0));
		// Each board's own hue too: some redder heart pine, some yellower fir.
		float hb = (wl_ihash(vec2(29.0, 83.0), seed) - 0.5) * 0.12 * traffic;
		col *= vec3(1.0 + hb, 1.0, 1.0 - hb);
		brep = step(b5, 0.065) * traffic * smoothstep(0.2, 0.7, ag);
		// (Software round 1: a whole replaced board orange read as a pasted rectangle: only a little warmer and paler.)
		col = mix(col, col * vec3(1.08, 1.02, 0.93) * 1.06, brep * (0.6 + 0.4 * soft));
		// (GPU round 1: from 0.7 the path on an old floor broke into dark blotches, read as stains.)
		bwear = (0.85 + 0.3 * wl_ihash(vec2(13.0, 97.0), seed)) * (1.0 - 0.4 * brep);
	}

	// #1790: the path read from the doorway. `p` the walked path, graded at its edges (the plan's R is soft since
	// #1789, so it starts low) and ragged by the atlas at two scales, never a stripe. Where feet don't go the boards
	// keep their old oil: darker, warmer, a broken satin; on the path the oil is scoured off to the bare wood, pale
	// and dead matte (Sean, 2026-12-10: the dull-where-walked sheen matters more than a darker path).
	float edge_brk = (a1.r - 0.5) * 0.5 + (a2.b - 0.5) * 0.3;
	float p = smoothstep(0.03, 0.55, tr + 0.12 * edge_brk * smoothstep(0.0, 0.2, tr));
	// (GPU round 1, both judges: the broad lanes scoured pale wall to wall read as a white frost. The dull sheen keeps
	// the whole lane (`p`); the scour's colour only its trodden core, `pc`.)
	float pc = mix(p, smoothstep(0.15, 0.8, tr + 0.15 * edge_brk), wear_floor_core);
	float oil = (1.0 - p) * (0.75 + 0.5 * (a3.r - 0.5)) * (0.55 + 0.45 * agk);
	col *= 1.0 - 0.16 * oil;
	col = mix(col, col * vec3(1.04, 0.97, 0.88), 0.5 * oil);

	// 3. Abrasion: the path scoured to the bare wood, the soft wood worn below the hard.
	// (Software round 1: blotched by the atlas at 1.3 m the path read as worn paint; a gentle unevenness only.)
	float s = clamp(pc * (0.9 + 0.2 * a3.b) * bwear, 0.0, 1.0);
	if (s > 0.001) {
		float lt = dot(col, vec3(0.3, 0.59, 0.11));
		// (Software round 1: a grey-white; scoured fir is a warm pale tan, its latewood a darker brown.)
		vec3 bare = mix(lt * vec3(1.26, 1.0, 0.68) * 1.25 + vec3(0.016, 0.011, 0.004), lt * vec3(1.24, 1.0, 0.7) * 1.12 + vec3(0.012, 0.008, 0.003), wear_floor_core);
		// The soft earlywood scoured to the bare tan; the hard latewood keeps some old oil, so the grain stands out.
		// (#1818, software round 1: halfway, the lane still a pale haze on a few years' floor; Sean: the dullness matters
		// more than a paler path. Round 3 scours its colour a little less.)
		col = mix(col, bare, mix(0.85, 0.7, wear_floor_core) * (wear_floor_r3 ? 0.8 : 1.0) * s * (1.0 - 0.45 * hard));
		// A little brown dirt in the hollows (the soft wood), most at the path's edges.
		col *= mix(vec3(1.0), vec3(0.93, 0.9, 0.85), (1.0 - hard) * s * (1.0 - smoothstep(0.4, 0.9, p)));
		// The relief: about 0.3 mm between the hard and the soft, fading as the grain gets finer than a pixel.
		nrm.y -= clamp(0.0003 * dhard, -0.6, 0.6) * s * rfade;
		nrm.xy *= 1.0 + 0.35 * s;
	}

	// 4. Dirt packed in the path's margins (pushed aside by the feet) and in the joints, deepest along the path.
	float margin = smoothstep(0.02, 0.22, tr) * (1.0 - smoothstep(0.3, 0.75, p));
	float m4 = margin * (0.45 + 0.75 * a1.r) * (0.5 + 0.5 * agk);
	col = mix(col, col * vec3(0.72, 0.68, 0.62), clamp(m4, 0.0, 1.0) * 0.5);
	float joint = smoothstep(0.8, 0.98, abs(across));
	float j4 = joint * (0.25 + 0.75 * agk) * (0.45 + 0.55 * a2.a) * (0.5 + 1.2 * smoothstep(0.0, 0.5, tr) + 0.6 * by_wall);
	col = mix(col, col * vec3(0.46, 0.42, 0.38), clamp(j4, 0.0, 1.0) * 0.6);

	// 7. Dust: thick by the walls and in the corners (the plan's G) on the darker old oil, a faint film where feet
	// don't go, none on the path; speckled and blotched.
	float away = 1.0 - smoothstep(0.02, 0.3, feet);
	col *= 1.0 - 0.4 * by_wall * (0.6 + 0.4 * a1.r);
	float d7 = (0.04 + 0.12 * wear_dust) * agk * away + 0.7 * by_wall;
	d7 *= (0.45 + 0.75 * a1.r) * (0.75 + 0.5 * a2.b);
	d7 = clamp(d7, 0.0, 1.0);
	float grit = smoothstep(0.7, 0.95, a2.g) * d7;
	col = mix(col, furniture_dust * mix(0.75, 1.0, a1.g), d7 * 0.45);
	col = mix(col, furniture_dust * 1.1, grit * 0.35);

	// The sheen, all of it from the above (the boards' rough_min doesn't hold here). The old oil a satin, uneven by
	// board and by the hand that oiled it, never an even wet gloss; duller by the walls, where it lies under dust;
	// the path dead matte; the margins' and joints' dirt rough.
	// (Software round 1: at 1.3 times the boards' specular and 0.64 rough the oil took the sky's blue over the whole
	// floor; a low satin, the path's dullness the contrast.)
	float r_oil = 0.7 + 0.16 * a3.g + 0.12 * (bk - 0.5) + 0.1 * (a1.r - 0.5) + 0.05 * agk;
	// (#1818: the dark boards hold more oil, a little glossier; the pale ones drier; a replaced one a fresh satin.)
	r_oil += 0.35 * bt - 0.08 * brep;
	r_oil = mix(r_oil, 0.86, 0.6 * by_wall);
	float r_path = mix(0.98, 0.92, hard);
	froug = mix(r_oil, r_path, max(s, 0.9 * p));
	froug = mix(froug, 1.0, clamp(max(m4, j4), 0.0, 1.0) * 0.45);
	froug = mix(froug, 1.0, d7 * 0.85);
	froug = clamp(froug, 0.3, 1.0);
	float sheen = (0.95 + 0.7 * (a3.r - 0.5) + 0.35 * (bk2 - 0.5) - 1.2 * bt + 0.25 * brep) * (1.0 - 0.35 * by_wall);
	sheen *= 1.0 - 0.85 * max(s, 0.9 * p);
	sheen *= 1.0 - 0.8 * d7;
	sheen *= 1.0 - 0.5 * clamp(max(m4, j4), 0.0, 1.0);
	return sheen;
}

// Layer 7 on furniture: how much more or less dust a top holds by the plan map. A top where men stand and work (the
// feet round it) is wiped; one against a wall or in a corner (G) is not. Breakup from the atlas.
float wl_furniture_dust(vec3 world, float fdust) {
	if (!wear_m3) {
		return fdust;
	}
	vec2 pl = wl_plan_storey(world);
	vec4 a = texture(wear_atlas, world.xz / 0.9 + 0.29);
	float k = (1.0 - 0.65 * smoothstep(0.05, 0.5, pl.r)) * (1.0 + 0.6 * pl.g) * (0.6 + 0.3 * wear_dust);
	return clamp(fdust * k * (0.55 + 0.9 * a.r) + 0.25 * smoothstep(0.75, 0.95, a.g) * fdust, 0.0, 1.0);
}

// #1790: where hands go on a piece of furniture, from the plan map alone: the most-trodden of the feet round it, the
// plan's R in two rings 0.3 and 0.55 m out (a top's side toward the floor where men stand sees them, its back against a
// wall doesn't). 0-1. (Software round 1: the ring's mean at 0.35 m was mostly the piece's own cells, nothing showed.)
float wl_furniture_hands(vec3 world) {
	if (!wear_m3 || !wear_floor_b || !has_traffic_map) {
		return 0.0;
	}
	float r = 0.0;
	for (int i = 0; i < 8; i++) {
		float an = float(i) * 0.785398;
		vec3 d = vec3(cos(an), 0.0, sin(an));
		r = max(r, wl_plan_storey(world + d * 0.3).r);
		r = max(r, 0.7 * wl_plan_storey(world + d * 0.55).r);
	}
	return smoothstep(0.05, 0.45, r);
}

// Layer 1: the oak's pores and rays, on a board's faces (`m` metres along and across it, `seed` the board's). `hard`
// as above: the pores lie in the earlywood. Each mark fades to its mean darkening as it gets under a pixel.
void wl_oak(inout vec3 col, inout float rough, vec2 m, float seed, float hard, float face, float width) {
	if (!wear_m3 || face > 0.5 || (pores <= 0.0 && ray_fleck <= 0.0)) {
		return;
	}
	vec2 fw = fwidth(m);
	// Pores: rows of open pores along the grain in the soft earlywood, each row a run of dark dashes 2-7 mm long and
	// 0.3 mm wide. (Software round 0: dots faded to their mean vanished at a metre, a pixel a millimetre.) Drawn as lines
	// widened to at least a pixel, their darkness scaled by what they cover of it: the same mean, no shimmer.
	if (pores > 0.0) {
		float pitch = 0.0008;
		float row = floor(m.y / pitch);
		float rs = wl_ihash(vec2(row, 7.0), seed);
		float dens = smoothstep(0.75, 0.2, hard) * 0.85 + 0.08;
		float on_row = step(1.0 - dens, rs);
		float cl = 0.008;
		float ax = m.x / cl + rs * 17.0;
		vec2 c = vec2(floor(ax), row);
		float fx = fract(ax);
		float len = 0.25 + 0.6 * wl_ihash(c, seed + 0.2);
		float st = wl_ihash(c, seed + 0.25) * (1.0 - len);
		float dash = step(0.2, wl_ihash(c, seed + 0.1)) * smoothstep(st, st + 0.05, fx) * (1.0 - smoothstep(st + len - 0.05, st + len, fx));
		float w = 0.0003;
		float ww = max(w, fw.y * 1.2);
		float dy = abs(m.y - (row + 0.5) * pitch);
		float line = (1.0 - smoothstep(ww * 0.35, ww * 0.6, dy)) * (w / ww);
		float k = on_row * dash * line * pores;
		// (#1790: rows finer than a pixel aliased into dashes along the drawer fronts at a few metres: under a pixel
		// the pores fade to their mean, the rows' share times the dashes' times the line's.)
		if (wear_floor_b) {
			float under = smoothstep(0.45, 1.0, max(fw.y / pitch, fw.x / cl));
			k = mix(k, dens * 0.8 * 0.5 * (w * 0.95 / pitch) * pores, under);
		}
		col *= 1.0 - 0.62 * k;
		rough = mix(rough, 0.8, k * 0.4);
	}
	// Rays: a quartersawn board (about two in five) shows flakes, pale and lustrous, 6-25 mm long; a flatsawn one
	// short dark ticks across its figure.
	// (#1818 round 1, the judge: pale dashed lines along every drawer rail at 1.5 m: a rail's few centimetres held a
	// flake or two across, a row of dashes. Rails and stiles under 6 cm are flatsawn stock, no flakes.)
	float rays = ray_fleck * (wear_floor_r3 ? smoothstep(0.045, 0.08, width) : 1.0);
	if (rays > 0.0) {
		bool quarter = wl_ihash(vec2(3.0, 5.0), seed) < 0.6;
		vec2 cs = quarter ? vec2(0.05, 0.01) : vec2(0.005, 0.0016);
		vec2 pm = m / cs;
		pm.x += wl_ihash(vec2(floor(pm.y), 11.0), seed) * 7.0;
		vec2 c = floor(pm);
		vec2 f = fract(pm) - 0.5;
		// (Software round 1: every cell's fleck read as an even stipple. Sparse, in clusters where the rays run.)
		float clump = texture(wear_atlas, vec2(m.x * 3.0, m.y * 9.0) + seed * 3.7).r;
		float here = step(quarter ? 0.55 + 0.4 * (1.0 - clump) : 0.7, wl_ihash(c, seed + 0.3));
		vec2 o = vec2(wl_ihash(c, seed + 0.4), wl_ihash(c, seed + 0.5)) - 0.5;
		vec2 r = quarter ? vec2(0.12 + 0.3 * wl_ihash(c, seed + 0.6), 0.18 + 0.18 * wl_ihash(c, seed + 0.7))
				: vec2(0.16 + 0.12 * wl_ihash(c, seed + 0.6), 0.12);
		float d = length((f - o * vec2(0.4, 0.3)) / r);
		float edge = 0.75 + 0.25 * texture(wear_atlas, m * 4.0 + seed).g;
		float px = max(fw.x / (cs.x * r.x * 2.0), fw.y / (cs.y * r.y * 2.0));
		float fade = smoothstep(0.6, 1.6, px);
		// (#1818: a flake a pixel or two high still drew at half strength, a row of pale dashes along the drawers' rails
		// at 5 m, FN1_few_P_far.png 60 60 345 40. Whole only when it's four pixels across, its mean by one and a half.)
		if (wear_floor_r3) {
			fade = smoothstep(0.25, 0.7, px);
		}
		float fl = here * (1.0 - smoothstep(edge * 0.8, edge, d));
		float mean = (quarter ? 0.2 : 0.3) * 0.25;
		float k = mix(fl, mean, fade) * rays;
		if (quarter) {
			// (#1818: softer in round 3, the judge's "even fleck stipple".)
			col = mix(col, col * (wear_floor_r3 ? vec3(1.24, 1.2, 1.1) : vec3(1.38, 1.32, 1.16)), k);
			rough = mix(rough, rough * 0.7, k);
		} else {
			col *= 1.0 - 0.4 * k;
		}
	}
}
