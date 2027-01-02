shader_type spatial;
// The material library's woods (#701; docs/briefs/material-library.md): scanned CC0 maps (Poly
// Haven, ambientCG: assets/textures/scans/) drawn board by board, for the real look.
//
// Every board is its own mesh in its own frame (SamplePanel.board_mesh): X along its length
// [0, L], Y across its face [-W/2, W/2], Z through it (the face it shows is +Z). Its vertices carry
//   CUSTOM0 = (seed in [0, 1), x / L, 2y / W, face: 0 a long face, 1 an end (end grain), 2 an edge)
//   CUSTOM1 = (L, W, T, warp: how far this board twists, cups, bows and crooks, 0 true .. 1 an old shed's)
//   CUSTOM2 = (nail rows: 0, 1 or 2; their place across the face, 0..1 of the half width; ground y;
//              role: 0 a board, 1 a bar's rail top: glass rings and elbow wear where it's varnished,
//              2 a drawer front: hands round its pulls, under `furniture`; +10 a shaped board, cut to
//              an outline or run to a profile (PropKit.lib_cut_mesh, lib_profile_mesh): its normals
//              its own and its edges its shape's, not eased as a box's)
// so a batch of boards draws the same as the boards one by one (part 5: in the vertex shader, from a
// seed, not unique meshes). Its collision is still its plain box.
//
// Part 1, no repeats: each board takes its own place in the scan (an offset along and across), a
// flip either way, a variant scan where the wood has two, and a slight shift of hue, value and
// roughness, all from its seed; over them a large-scale layer in the world's space (sun-fade,
// grime from the ground up, water streaks) so a long wall doesn't tile.
// Age (0 new, 0.5 a few years, 1 old) blends toward the weathered scan, opens the joints' dirt,
// rusts the nails and (for varnished woods) ambers and wears the varnish where hands go.

#include "res://src/render/real_look.gdshaderinc"

// The fresh scan, its variant and the weathered scan. Each scan's `tile` is the metres it covers
// (along its grain, across it); `grain_v` when its grain runs down the image (V), not across (U).
uniform sampler2D albedo_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_a : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
uniform vec2 tile_a = vec2(2.0, 2.0);
uniform bool grain_v_a = false;
uniform bool has_a2 = false;
uniform sampler2D albedo_a2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_a2 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_a2 : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
uniform vec2 tile_a2 = vec2(2.0, 2.0);
// The variant brought to the fresh scan's mean colour (MaterialLibrary, from the scans' meta).
uniform vec3 a2_gain = vec3(1.0);
uniform bool grain_v_a2 = false;
uniform bool has_b = false;
uniform sampler2D albedo_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_b : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
uniform vec2 tile_b = vec2(2.0, 2.0);
uniform bool grain_v_b = false;
// A seamless noise (NoiseTexture2D) for the large-scale layer.
uniform sampler2D big_noise : filter_linear_mipmap, repeat_enable;

// The wood's colour: multiplied on the fresh scan new and at a few years (the amber pine goes
// before it greys), and on the weathered scan.
uniform vec3 tint_new : source_color = vec3(1.0);
uniform vec3 tint_mid : source_color = vec3(1.0);
uniform vec3 tint_old : source_color = vec3(1.0);
uniform float age : hint_range(0.0, 1.0) = 0.0;
// How far age goes toward the weathered scan (0: a wood indoors keeps its own grain and only
// ambers and wears).
uniform float weathering : hint_range(0.0, 1.0) = 1.0;
// Per board (part 1): value, hue and roughness shifts at most.
uniform float value_jitter = 0.08;
uniform float hue_jitter = 0.04;
uniform float rough_jitter = 0.12;
uniform float roughness_add = 0.0;
// (#1639, the matte pass) the least roughness anywhere on the board, the wear's polish included: oiled
// floors and flat paint read dull in daylight, never varnished (0: no floor, as before).
uniform float rough_min : hint_range(0.0, 1.0) = 0.0;
uniform float normal_strength = 1.0;
// The large-scale layer, each at full age (scaled by age; `*_new` the share left new).
uniform float grime = 0.6;
uniform float sun_fade = 0.5;
uniform float streaks = 0.5;
uniform float joint_dirt = 0.5;
uniform float layer_new = 0.25;
// Varnish (the fine woods): a clear coat, amber that deepens with age, worn dull and through
// where hands and feet go (`wear_band`: the heights in metres above the ground hands rub).
uniform float varnish : hint_range(0.0, 1.0) = 0.0;
uniform vec3 varnish_amber : source_color = vec3(0.85, 0.62, 0.38);
uniform vec2 wear_band = vec2(0.85, 1.15);
// The lab's before/after switches: 0 turns off part 1 (every board the scan's same place, no
// flips, no shifts, no large-scale layer) or part 5 (every board true).
uniform float variety : hint_range(0.0, 1.0) = 1.0;
uniform float warp_gain = 1.0;
// Rough-sawn: a circular saw's arcs across the face (a 48 in blade, ~5 mm a tooth), worn down by age.
uniform float saw_marks = 0.0;
// How much old varnish darkens (1: not at all).
uniform float varnish_dark = 0.72;
// A few years against old (the judge, #721: "few can hardly be told from old"). `age_split`: at a few
// years the weathered scan's cracks shallower and its grey lighter (silvered, not yet split); old, its
// darks deeper. `checks`: old boards' sun-splits, long cracks along the grain, widest where they start,
// the most of them run in from a board's end. `end_rot`: old boards' feet by the ground dark and
// ragged, where splash and damp sit.
uniform float age_split = 0.0;
uniform float checks = 0.0;
uniform float end_rot = 0.0;
// Joints as shadowed gaps (the judge: "not lines drawn on"): where a neighbour covers a board's edge
// (the lap above, a batten: UV2 = the metres covered at the -Y and +Y edges) the face just past it
// sits in the neighbour's lee, a soft contact shadow `contact` deep; `arris`: the long edges' last
// millimetres rounded over, as a handled, weathered edge is.
uniform float contact = 0.0;
uniform float arris = 0.0;
// Eased edges (#873, Sean 2026-11-12: "we need to round the wood edges for sure"): no board has a
// razor 90 degree edge. A planed board's arrises are eased a couple of millimetres by the plane and
// the first handling; years of weather, hands and feet round them more. Every face of every board is
// drawn as if its four edges were rounded to a radius `edge_round` (metres; x new, y old, by age; a
// crosscut end's arrises `edge_round_end` of it), by the normal only: the box, its silhouette and its
// collision stay as they are. Each face takes its half of the round (0 to 45 degrees, the other face
// the rest), so the normal is continuous over the corner and the light catches the edge as a thin
// highlight (or a dark line on the shaded side) instead of a hard step.
uniform vec2 edge_round = vec2(0.002, 0.006);
uniform float edge_round_end = 0.6;
// The fresh grain's contrast against its own neighbourhood (a high mip): 1 the scan's, less to lose a
// figure that reads drawn on (Sean, #721: new pine "lose the drawn-on grain").
uniform float grain_contrast = 1.0;
// Shingles (#1142, the church's roof and spire): a course of sawn shingles drawn on one board (a roof
// board, a spire's course): butt joints across it every `shingle_w` metres on average (each shingle
// 0.65..1.35 of it, as a bundle's random widths, 3 to 10 in), each shingle its own place in the scan,
// its grain turned down the slope, its own weathering and a hair's lift, a dark gap of `shingle_gap` between; the course's butt (its
// lower edge as the panel and a roof lay it) a shade darker, its top edge (under the course above)
// darker still; old shingles split with the grain up from the butt. 0: a plain board. (Shingle widths and exposures from
// the USDA Wood Handbook ch. 15 and Hodgson's "Practical Carpentry" 1883: 16 in sawn shingles laid
// 4 1/2 to 5 in to the weather, joints broken by 1 1/2 in course to course.)
uniform float shingle_w = 0.0;
uniform float shingle_gap = 0.004;
// Weathering's shelter (Sean, #721: bare pine in desert sun goes silver-grey in a year or two; the
// orange survives only where sheltered): under the eaves (the top `eaves_m` of a wall `wall_top` m
// high) and beside battens and joints (`edge_shelter`), less of it as the years go on.
uniform float wall_top = 2.0;
uniform float eaves_m = 0.45;
uniform float edge_shelter = 0.8;
// The weathered scan sampled twice, the second turned half round and moved, blended along the board
// by noise, so no stretch of a board shows the scan's repeat (a short scan's knot came three times
// down one board). After Heitz and Neyret's stochastic texturing (HPG 2018): two decorrelated
// samples under a smooth blend, here without their histogram step (it's the same scan).
uniform float b_stochastic = 1.0;
// Planed wood takes a little sheen; rough-sawn none.
uniform float specular_wood = 0.35;
// The weave's bisect (#721, Sean 2026-11-10): the layers switched on one at a time, in order; 99 all.
// 0 a flat colour (the scan's mean), 1 the scan's colour, 2 + its grain contrast, 3 + the normal
// map, 4 + the roughness map, 5 + per-board variation, 6 + weathering, 7 + shelter, 8 + edge dirt
// (joints, splash), 9 + the rest (sun-fade, streaks, nails, varnish, end grain, lap shade).
uniform int bisect = 99;
// A building's boards shut at their joints (#1725, SpecBuilding's finishes but its floors'): each board drawn
// this much wider at both long edges (m), its +Y edge set back a quarter of it into the board, so where
// neighbours overlap (a run's boards all face one way: one's +Y on the next's -Y) one lies behind the other
// by half a millimetre, never level with it. Butted and tongued boards meet; only their members are kept a few millimetres
// apart, for their bodies. Through those gaps, and the hairline cracks between boards laid edge to edge
// (float rounding ~100 m from the origin), a board's edge face showed. It is vertical, and a window's
// level day spot (RoomLight, no shadow) lit it square-on while the faces took that light at a grazing
// angle: single bright pixels along every joint, a moiré across a ceiling. 0 leaves a board as cut.
uniform float joint_close = 0.0;

// Paint (#721's paint round, 2026-11-11; config/material_library.json's `paint` entries): a coat over
// the wood, aged as house paint ages. Oil paint (white lead in linseed, or earth and chrome pigments in
// it) doesn't wear evenly: the binder breaks down in UV first, so the sunny faces chalk (a pale, matte
// powder) and fade while the shaded ones keep their colour; water gets in where it sits (the foot by
// the ground, a lap's drip edge, board ends, the edges' arrises) and the film lets go there, cracking
// along the grain first (wood moves across its grain, the film can't) and then peeling in strips
// to the primer and the bare wood, which greys as bare wood does. Thin paint shows the grain under it,
// and rough-sawn wood's fibres through any coat. Inside, no sun: it yellows, rubs through where hands
// go and is scuffed at the foot. Sources: USDA Forest Products Lab, "Wood Handbook" ch. 16 (finishing,
// paint failure on wood); FPL's "Painting Outside Wood Surfaces" and Williams, "Finishes for Exterior
// Wood" (chalking, cracking with the grain, intercoat peeling, mill glaze); National Park Service
// Preservation Brief 10, "Exterior Paint Problems on Historic Woodwork" (the failure patterns by
// place: sills, drip edges, the sunny elevations).
uniform float paint : hint_range(0.0, 1.0) = 0.0;
// A bead along one edge of each board (beaded tongue and groove).
uniform float bead = 0.0;
uniform vec3 paint_color : source_color = vec3(0.9, 0.89, 0.84);
// The coat under it (primer, or an older colour) seen in the ring round each peel.
uniform vec3 paint_under : source_color = vec3(0.86, 0.84, 0.78);
// 0 outside, 1 inside (no sun, no rain).
uniform float paint_inside : hint_range(0.0, 1.0) = 0.0;
// Each at full age (old); a few years is about a third of chalk, cracks and peeling.
uniform float paint_chalk = 0.7;
uniform float paint_fade = 0.5;
uniform float paint_peel = 0.6;
uniform float paint_crack = 0.6;
// How much the grain shows through: new, and the most when old (a thin, eroded film).
uniform float paint_thin_new = 0.08;
uniform float paint_thin = 0.45;
// The wood's relief through the coat (rough-sawn more), new and old.
uniform float paint_relief = 0.45;
uniform float paint_brush = 0.5;
uniform float paint_rough_new = 0.42;
uniform float paint_yellow = 0.0;
uniform vec3 paint_dust : source_color = vec3(0.58, 0.49, 0.39);
// Where the sun works hardest, in the world (south-west: the afternoon's heat; DayCycle's south is -Z).
uniform vec3 paint_sun = vec3(-0.6, 0.0, -0.8);
// The coat on the scan (#2305, Sean: the New Occidental "as real as possible"; the look of ChatGPT's baked
// saloon bay, chatgpt/surfaces-1, made here from the board's own weathered scan so it covers a whole building
// with no atlas a board). Outside only, 0 as before. The film lies on the weathered scan's relief and takes its
// value (dirt in the grooves, the ridges rubbed pale); it is gone from the scan's open cracks, goes first from
// the ridges where anything drives it, and chips in the scan's own figure, so a chip runs along the real grain;
// what it leaves bare is the weathered scan itself. With it the film also fails where a front is used and
// rained on: a board's foot at the walk (its lower end, not only the street's ground), the top of anything
// narrow that faces up (a sill, a rail: water sits), the hand's height on a post or a jamb (`wear_band`), and
// each board a little more or less than the next (no two posts alike). The scan's relief stands in for its
// height: the library keeps no height map, and a weathered board's dark is its low (a crack, a soft band worn
// down), its pale the hard grain left proud (FPL Wood Handbook ch. 16: weathering erodes the earlywood first).
uniform float paint_scan : hint_range(0.0, 1.0) = 0.0;
// The walk's top over the ground (m; SpecBuilding sets its ground floor's): with `paint_scan`, what stands
// above it is splashed, dusted and handled from the walk up, not from the street's ground.
uniform float paint_walk = 0.0;
// 1 where some of the finish's boards are a room's (a building's trim: its casings and skirtings inside, the inner
// faces of its sashes): each face is asked whether it is one (wl_indoors, by the building's plan), and a room's
// keeps the coat as it was. Indoor paint doesn't change.
uniform float paint_scan_rooms : hint_range(0.0, 1.0) = 0.0;

// Furniture (#825; the review's cause 5): a joined piece's finish, not a wall board's. Its arrises and
// ends rubbed through to paler wood (or through the paint to primer and wood); round a drawer's pulls
// (a board of role 2: pulls at its quarters when it's over 0.6 m long, else its middle, as the kit sets
// them) dark with hands' grease and worn just under; dust on whatever faces up; the varnish duller in
// patches. Its scans are mapped smaller and straighter by the entry (its `metres`).
uniform float furniture = 0.0;
uniform vec3 furniture_dust : source_color = vec3(0.6, 0.56, 0.5);

#include "res://src/render/wear_layers.gdshaderinc"

// Flat: the seed is one number a board, and the fragment shader hashes it into the board's place in
// each scan. Interpolated, its last bits differed from pixel to pixel (a perspective-interpolated
// constant isn't exact), and the hash turned that into jumps of many texels in the rasteriser's
// triangles and blocks: the "weave", blocks and smudge of #721/#763 (the fresh scans' too).
varying flat float v_seed;
// Raw wood (#2020, gameplay: a shot's hole, a crack's torn faces, a chip; CarvedSkin.raw_material): the fresh
// scan in the wood's new colour, its grain and end grain as the board's, darker toward the middle of the board's
// thickness (`raw_inside` at `raw_deep_m` in from either face) and by `raw_dim` (a crack's own shadow); no age,
// paint, wear or the world's layers. Its faces keep their own normals; a mesh without the board's channels
// (a torn face's, a chip's) draws the scan along its UV in metres.
uniform bool raw_cut = false;
uniform float raw_dim : hint_range(0.0, 1.0) = 0.0;
uniform float raw_inside : hint_range(0.0, 1.0) = 0.6;
uniform float raw_deep_m = 0.008;
varying float v_face;
varying vec2 v_m;        // metres along and across the face it shows
varying float v_across;  // -1..1 across a long face
varying vec3 v_world;
varying vec3 v_wnormal;
varying float v_ground;
varying vec2 v_nails;
varying float v_role;
varying float v_width;
varying vec3 v_axis;   // the board's length in the world
varying vec3 v_yaxis;  // across its face in the world
varying flat vec2 v_cover;
varying flat float v_length;
varying flat float v_thick;
// Which side of the board a face is on (+1 or -1 along its own normal's axis: Z for a long face, Y
// for an edge, X for an end), for the rounded edges' directions in the face's tangent space.
varying flat float v_side;
varying flat float v_shaped;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

// A signed random in [-1, 1] for this board, the i-th of its kind.
float rnd(float seed, float i) {
	return hash11(seed * 9173.0 + i * 37.0 + 1.0) * 2.0 - 1.0;
}

// `v` turned by the quaternion `q`.
vec3 turned(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void vertex() {
	// Boards of many furnishings joined in one mesh (#2220, PropBatch): each vertex carries its own board's turn in
	// CUSTOM3 (a quaternion), so it's bowed, cupped and grained along its board and not along the mesh. Nothing
	// there (any other mesh) is no turn.
	vec4 turn = dot(CUSTOM3, CUSTOM3) > 0.25 ? CUSTOM3 : vec4(0.0, 0.0, 0.0, 1.0);
	NORMAL = turned(vec4(-turn.xyz, turn.w), NORMAL);
	float seed = CUSTOM0.x;
	vec4 c1 = CUSTOM1;
	vec4 c2 = CUSTOM2;
	if (CUSTOM1.x < 0.0) {
		// A board drawn as an instance (#1262, Structure's board instances; PropKit.unit_board): its mesh
		// is one metre each way, its own length, width, thickness and seed in INSTANCE_CUSTOM, its warp,
		// nails and ground in COLOR (the mesh's white times the instance's). Scaled here, and its UV the
		// metres board_mesh gives it, it's the board its own mesh would have been.
		seed = INSTANCE_CUSTOM.w;
		c1 = vec4(INSTANCE_CUSTOM.xyz, COLOR.x);
		c2 = vec4(COLOR.yzw, CUSTOM2.w);
		VERTEX *= c1.xyz;
		UV = CUSTOM0.w < 0.5 ? VERTEX.xy : (CUSTOM0.w < 1.5 ? VERTEX.yz : VERTEX.xz);
	}
	float a = CUSTOM0.y * 2.0 - 1.0;  // -1..1 along
	float w = clamp(CUSTOM0.z, -1.0, 1.0);
	float L = max(c1.x, 0.01);
	float W = max(c1.y, 0.01);
	float warp = c1.w * warp_gain;
	// Part 5: a few millimetres of bow (along), cup (across), twist and crook (the edge's curve),
	// longer boards bowing more; now and then a corner lifted where a nail let go.
	float bow = warp * 0.0035 * rnd(seed, 1.0) * clamp(L / 2.0, 0.3, 2.0);
	float cup = warp * 0.0018 * rnd(seed, 2.0) * clamp(W / 0.15, 0.4, 2.0);
	float twist = warp * 0.0030 * rnd(seed, 3.0) * clamp(L / 2.0, 0.3, 2.0);
	float crook = warp * 0.0025 * rnd(seed, 4.0) * clamp(L / 2.0, 0.3, 2.0);
	float lift_on = step(0.55, rnd(seed, 5.0)) * warp;
	float lift_end = sign(rnd(seed, 6.0) + 0.001);
	float lift_side = sign(rnd(seed, 7.0) + 0.001);
	float lift = 0.009 * lift_on;
	float corner = smoothstep(0.6, 1.0, a * lift_end) * smoothstep(0.0, 1.0, w * lift_side);
	float dz = bow * (1.0 - a * a) + cup * (w * w) + twist * a * w + lift * corner;
	float dy = crook * (1.0 - a * a);
	v_side = CUSTOM0.w < 0.5 ? sign(NORMAL.z + 1e-6) : (CUSTOM0.w < 1.5 ? sign(NORMAL.x + 1e-6) : sign(NORMAL.y + 1e-6));
	if (joint_close > 0.0 && abs(CUSTOM0.z) > 0.999 && c2.w < 9.5) {
		VERTEX.y += sign(CUSTOM0.z) * joint_close;
		VERTEX.z -= CUSTOM0.z > 0.0 ? sign(VERTEX.z) * joint_close * 0.25 : 0.0;
	}
	// (raw wood: how deep in the board's thickness, carried in v_cover's x: the varyings are at the limit, 32)
	float raw_depth = c1.z * 0.5 - abs(VERTEX.z);
	VERTEX += turned(turn, vec3(0.0, dy, dz));
	// The long faces' normals from the displacement's slope (z = f(x, y)); a shaped board keeps its own.
	v_shaped = step(9.5, c2.w);
	if (CUSTOM0.w < 0.5 && v_shaped < 0.5 && !raw_cut) {
		float fx = (bow * -2.0 * a + twist * w) * 2.0 / L;
		float fy = (cup * 2.0 * w + twist * a) * 2.0 / W;
		NORMAL = normalize(vec3(-fx, -fy, 1.0) * sign(NORMAL.z));
	}
	vec3 t = CUSTOM0.w > 0.5 && CUSTOM0.w < 1.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	if (raw_cut) {
		t = abs(NORMAL.x) > 0.7 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	}
	NORMAL = turned(turn, NORMAL);
	TANGENT = turned(turn, t);
	BINORMAL = cross(NORMAL, TANGENT);
	v_seed = seed;
	v_face = CUSTOM0.w;
	v_m = UV;
	v_across = w;
	v_width = W;
	v_axis = normalize((MODEL_MATRIX * vec4(turned(turn, vec3(1.0, 0.0, 0.0)), 0.0)).xyz);
	v_yaxis = normalize((MODEL_MATRIX * vec4(turned(turn, vec3(0.0, 1.0, 0.0)), 0.0)).xyz);
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_ground = c2.z;
	v_nails = c2.xy;
	v_role = c2.w - 10.0 * v_shaped;
	v_cover = raw_cut ? vec2(raw_depth, 0.0) : UV2;
	v_length = L;
	v_thick = max(c1.z, 0.001);
}

// A scan sampled at metres `m` (along the grain, across it) with this board's offset and flips;
// returns the uv and the flips' signs for the normal.
vec2 scan_uv(vec2 m, vec2 tile, bool grain_v, float seed, float k, out vec2 flip) {
	vec2 off = vec2(hash11(seed * 311.0 + k), hash11(seed * 577.0 + k + 3.0)) * variety;
	flip = vec2(rnd(seed, 20.0 + k) < 0.0 && variety > 0.5 ? -1.0 : 1.0, rnd(seed, 21.0 + k) < 0.0 && variety > 0.5 ? -1.0 : 1.0);
	vec2 uv = vec2(m.x * flip.x / tile.x + off.x, m.y * flip.y / tile.y + off.y);
	return grain_v ? uv.yx : uv;
}

// Fine relief and roughness sampled a little softer: at a metre, full-detail scan normals came out as
// single-pixel speckle (the cheap judge, 2026-11-08); a whole mip blurred the grain (Sean, #721), so 0.4.
uniform float detail_bias = 1.2;
// The fresh scans' colour sampled softer by this many mips (0: sharp). The probe (#721, round 3):
// pixel noise at 1 m 10.6 with both sharp, 6.8 with relief 2.0 and colour 1.0; 1.2 / 0.6 between.
uniform float albedo_bias = 0.6;
// The weathered scan's colour: was a mip softer against round 2's burlap (the judge, 2026-11-08), which
// blurred it (Sean, #721); round 3 replaced the scans instead, so sharp again. Long silvered grain and
// checks along the board on top.
uniform float weathered_bias = 0.0;
// Off since round 3: stretched over a board the 512 noise showed its grid as a woven crosshatch at
// 2560x1440 (the burlap); the new weathered scans carry real grain and checks.
uniform float weathered_grain = 0.0;

vec3 scan_normal(sampler2D tex, vec2 uv, vec2 flip, bool grain_v) {
	// (Two channels, BC5 since #2121: a third of the memory. The third is what's left of a unit normal.)
	vec3 n = vec3(texture(tex, uv, detail_bias).rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	// OpenGL maps: red along the image's U, green up it (-V). Grain along U: U is along the board, V
	// across it. Grain along V (the uv swapped): U is across, V along, so along = -green, across = red
	// (the swap with the same sign turned the relief half round: cracks lit as ridges).
	if (grain_v) {
		n.xy = vec2(-n.y, n.x);
	} else {
		n.y = -n.y;
	}
	n.xy *= flip;
	return n;
}

// The eased edges (`edge_round`): the face's normal tilted toward each edge within `r` of it, as a
// quarter round seen from this face (its half: the tilt's sine 0 at the round's start to 0.71 at the
// edge, a true round's projection, linear in the distance), in the face's tangent space (TANGENT the
// board's X on a long face and an edge, Y on an end; BINORMAL = NORMAL x TANGENT). `d` the distances to
// the face's edges (x: the tangent's way, y: the binormal's), `dir` which way each is (-1, 0, +1).
// Under a pixel the round is drawn a pixel wide and fainter, so it never sparkles.
vec2 eased_tilt(vec2 d, vec2 dir, vec2 r) {
	vec2 fw = max(fwidth(d), vec2(1e-6));
	vec2 re = max(r, fw * 1.5);
	vec2 t = clamp(1.0 - d / re, 0.0, 1.0) * (r / re);
	vec2 tilt = 0.7071 * t * dir;
	float l = length(tilt);
	return l > 0.8 ? tilt * (0.8 / l) : tilt;
}

void fragment() {
	float seed = v_seed;
	// Part 5: on an old wall now and then a board replaced, years newer than the rest.
	float ag = age;
	if (age > 0.6 && rnd(seed, 70.0) > 0.85) {
		ag = age * 0.3;
	}
	float face = v_face;
	vec2 m = v_m;
	float shingle_joint = 0.0;
	float shingle_lift = 0.0;
	vec2 shingle_uv = vec2(0.0);  // across the shingle (m from its left edge), its width
	if (shingle_w > 0.0 && face < 0.5) {
		float k = floor(m.x / shingle_w);
		float bk = (k + rnd(seed + k * 0.0137, 81.0) * 0.33) * shingle_w;
		float i = k;
		float lo = bk;
		float hi = (k + 1.0 + rnd(seed + (k + 1.0) * 0.0137, 81.0) * 0.33) * shingle_w;
		if (m.x < bk) {
			i = k - 1.0;
			hi = bk;
			lo = (k - 1.0 + rnd(seed + (k - 1.0) * 0.0137, 81.0) * 0.33) * shingle_w;
		} else if (m.x >= hi) {
			i = k + 1.0;
			lo = hi;
			hi = (k + 2.0 + rnd(seed + (k + 2.0) * 0.0137, 81.0) * 0.33) * shingle_w;
		}
		// Each keyway its own width (a shingle laid tight or open a finger's width as it dried).
		float gl = shingle_gap * (0.4 + 0.9 * (rnd(seed + i * 0.0137, 85.0) * 0.5 + 0.5));
		float gh = shingle_gap * (0.4 + 0.9 * (rnd(seed + (i + 1.0) * 0.0137, 85.0) * 0.5 + 0.5));
		shingle_joint = max(1.0 - smoothstep(gl * 0.5, gl * 0.5 + 0.0025, m.x - lo), 1.0 - smoothstep(gh * 0.5, gh * 0.5 + 0.0025, hi - m.x));
		shingle_uv = vec2(m.x - lo, hi - lo);
		seed = fract(seed * 7.13 + i * 0.6180339 + 0.31);
		// A shingle's grain runs down the roof, across the course (rived and sawn along the log).
		m = vec2(m.y + i * 0.83, m.x);
		// Each weathered its own way: a split one new, some greyer.
		ag = age > 0.6 && rnd(seed, 84.0) > 0.9 ? age * 0.45 : clamp(age + rnd(seed, 82.0) * 0.18, 0.0, 1.0);
		shingle_lift = rnd(seed, 83.0);
	}
	// End grain: the scan squeezed along the grain to the ends' tight rings, darker and dry.
	bool end_grain = face > 0.5 && face < 1.5;
	if (end_grain) {
		m = vec2(m.x * 6.0, m.y * 0.4);
	}
	vec2 fa;
	vec2 uva = scan_uv(m, tile_a, grain_v_a, seed, 0.0, fa);
	vec3 col = texture(albedo_a, uva, albedo_bias).rgb;
	if (bisect < 1) {
		col = textureLod(albedo_a, vec2(0.5), 12.0).rgb;
	}
	if (grain_contrast < 0.999 && bisect >= 2) {
		col = mix(textureLod(albedo_a, uva, 7.0).rgb, col, grain_contrast);
	}
	vec3 nrm = bisect >= 3 ? scan_normal(normal_a, uva, fa, grain_v_a) : vec3(0.0, 0.0, 1.0);
	// Where the wood is hard (latewood) and how that changes across the grain (#964 M3: the floor's worn relief, the
	// oak's pores): the scan, its step a millimetre across the grain in its uv, and which scan it is.
	vec2 rel_uv = uva;
	vec2 rel_du = grain_v_a ? vec2(fa.y / tile_a.y, 0.0) : vec2(0.0, fa.y / tile_a.y);
	bool rel_a2 = false;
	float rough = bisect >= 4 ? texture(rough_a, uva, detail_bias).r : 0.6;
	// The fresh grain against its neighbourhood, for paint thin enough to show it.
	float grain_hp = 1.0;
	if (paint > 0.0) {
		grain_hp = dot(col, vec3(0.333)) / max(dot(textureLod(albedo_a, uva, 6.0).rgb, vec3(0.333)), 0.01);
	}
	if (has_a2 && rnd(seed, 30.0) > 0.0 && variety > 0.5 && bisect >= 5) {
		vec2 f2;
		vec2 uv2 = scan_uv(m, tile_a2, grain_v_a2, seed, 1.0, f2);
		col = texture(albedo_a2, uv2, albedo_bias).rgb * a2_gain;
		if (grain_contrast < 0.999) {
			col = mix(textureLod(albedo_a2, uv2, 7.0).rgb * a2_gain, col, grain_contrast);
		}
		nrm = scan_normal(normal_a2, uv2, f2, grain_v_a2);
		rough = texture(rough_a2, uv2, detail_bias).r;
		rel_uv = uv2;
		rel_du = grain_v_a2 ? vec2(f2.y / tile_a2.y, 0.0) : vec2(0.0, f2.y / tile_a2.y);
		rel_a2 = true;
		if (paint > 0.0) {
			grain_hp = dot(col, vec3(0.333)) / max(dot(textureLod(albedo_a2, uv2, 6.0).rgb * a2_gain, vec3(0.333)), 0.01);
		}
	}
	// Raw wood (#2020): the fresh scan as it is here, set over everything at the end (`raw_cut`).
	vec3 raw_col = col * tint_new * (1.0 + value_jitter * variety * rnd(seed, 31.0))
			* (1.0 - raw_dim) * mix(1.0, raw_inside, smoothstep(0.0, raw_deep_m, v_cover.x));
	float raw_rough = clamp(rough + 0.15, 0.3, 1.0);
	vec3 raw_n = normalize(vec3(nrm.xy * normal_strength, max(nrm.z, 0.2)));
	// Saw arcs: centred off one edge every ~0.9 m along the board, rings 5 mm apart.
	if (saw_marks > 0.0 && face < 0.5 && bisect >= 5) {
		float kseg = floor(v_m.x / 0.9);
		vec2 c = vec2((kseg + 0.5) * 0.9 + rnd(seed, 60.0 + kseg) * 0.15, -0.55 * sign(rnd(seed, 61.0) + 0.01));
		vec2 dv = vec2(v_m.x, v_m.y) - c;
		float d = length(dv);
		float pitch = 0.0055 + 0.001 * rnd(seed, 62.0);
		float fw = fwidth(d) / pitch;
		float amp = saw_marks * (1.0 - smoothstep(0.2, 0.55, fw)) * (1.0 - 0.9 * ag);
		float ph = d / pitch * 6.2831853;
		col *= 1.0 + 0.035 * amp * sin(ph);
		vec2 g = dv / max(d, 1e-4);
		nrm.xy += g * cos(ph) * 0.08 * amp;
	}
	col *= mix(tint_new, tint_mid, smoothstep(0.0, 0.5, ag));
	// Per board: value and a warm-cool shift.
	if (bisect >= 5) {
		col *= 1.0 + value_jitter * variety * rnd(seed, 31.0);
		float h = hue_jitter * variety * rnd(seed, 32.0);
		col *= vec3(1.0 + h, 1.0, 1.0 - h);
		rough *= 1.0 + rough_jitter * variety * rnd(seed, 33.0);
	}
	// The wood's hardness here (#964 M3), for a worn floor's relief and the oak's pores: the scan's value against its
	// neighbourhood (a couple of centimetres), and on a floor its slope across the grain (two taps a millimetre apart).
	float hard = 0.5;
	float dhard = 0.0;
	float rfade = 0.0;
	bool wants_hard = bisect >= 9 && face < 0.5 && ((traffic > 0.0 && abs(v_wnormal.y) > 0.7) || pores > 0.0 || ray_fleck > 0.0);
	if (wants_hard) {
		vec3 lw = vec3(0.3, 0.59, 0.11);
		float mean = dot(rel_a2 ? textureLod(albedo_a2, rel_uv, 5.0).rgb : textureLod(albedo_a, rel_uv, 5.0).rgb, lw);
		float l0 = dot(rel_a2 ? texture(albedo_a2, rel_uv, albedo_bias).rgb : texture(albedo_a, rel_uv, albedo_bias).rgb, lw);
		hard = wl_hardness(l0, mean);
		rfade = 1.0 - smoothstep(0.0006, 0.0018, fwidth(v_m.y));
		if (traffic > 0.0 && rfade > 0.0) {
			vec2 du = rel_du * 0.0011;
			float lp = dot(rel_a2 ? texture(albedo_a2, rel_uv + du, albedo_bias).rgb : texture(albedo_a, rel_uv + du, albedo_bias).rgb, lw);
			float lm = dot(rel_a2 ? texture(albedo_a2, rel_uv - du, albedo_bias).rgb : texture(albedo_a, rel_uv - du, albedo_bias).rgb, lw);
			dhard = (wl_hardness(lp, mean) - wl_hardness(lm, mean)) / 0.0022;
		}
		// Layer 1: the oak's pores and rays (FN1).
		wl_oak(col, rough, v_m, seed, hard, face, v_width);
	}

	// The large-scale layer, in the world's space: a wall's (along it, up) or a floor's plane.
	bool floor_face = abs(v_wnormal.y) > 0.7;
	vec2 q = floor_face ? v_world.xz : vec2(v_world.x + v_world.z, v_world.y);
	float n1 = mix(0.5, texture(big_noise, q / 7.0).r, variety);
	float n2 = mix(0.5, texture(big_noise, q / 1.7 + 0.37).r, variety);
	float age_layer = mix(layer_new, 1.0, ag);

	// A floor's traffic (the uniforms' note): `tr` where feet have worn it, `by_wall` where none have.
	vec2 trw = wl_traffic(v_world, v_wnormal, floor_face, face, q, n2, ag, age_layer);
	float tr = trw.x;
	float by_wall = trw.y;
	// Furniture (the uniforms' note): `fwear` the finish rubbed through, `fgrime` hands' grease round
	// the pulls, `fdust` dust on what faces up.
	float fwear = 0.0;
	float fwear_edge = 0.0;
	float fgrime = 0.0;
	float fdust = 0.0;
	if (furniture > 0.0 && bisect >= 9) {
		float yrs = smoothstep(0.0, 1.0, ag);
		// The arrises: a long face's last centimetre each side and at its ends; an end's or an edge's
		// corners (their UV's y runs through the board's thickness).
		// (Soft, a few millimetres, and continuous: thin and patchy they read as dashes drawn on.)
		// (#964: on a 25 mm rail a centimetre each side was nearly the whole face, a pale dashed line: an eighth of it.)
		float ew = wear_m3 ? min(0.012, v_width * 0.125) : 0.012;
		float e_long = face < 0.5 ? pow(smoothstep(v_width * 0.5 - ew, v_width * 0.5, abs(v_m.y)), 2.0) : 0.0;
		float e_end = face < 0.5 ? pow(1.0 - smoothstep(0.0, 0.014, min(v_m.x, v_length - v_m.x)), 2.0) : 0.0;
		float e_side = face > 0.5 ? pow(smoothstep(v_thick * 0.5 - 0.006, v_thick * 0.5, abs(v_m.y)), 2.0) : 0.0;
		// (#1790: an arris band under a pixel or two aliased into pale dashes on a drawer's edges at a few metres:
		// under two pixels each band fades to its mean.)
		if (wear_m3 && wear_floor_b) {
			vec2 fwm = max(fwidth(v_m), vec2(1e-6));
			e_long = mix(0.3 * ew / max(v_width * 0.5, 1e-3), e_long, smoothstep(0.8, 2.5, ew / fwm.y));
			e_end = mix(0.3 * 0.014 / max(v_length * 0.5, 1e-3), e_end, smoothstep(0.8, 2.5, 0.014 / fwm.x));
			e_side = mix(0.3 * 0.006 / max(v_thick * 0.5, 1e-3), e_side, smoothstep(0.8, 2.5, 0.006 / fwm.y));
			e_long = face < 0.5 ? e_long : 0.0;
			e_end = face < 0.5 ? e_end : 0.0;
			e_side = face > 0.5 ? e_side : 0.0;
		}
		// Hands take some lengths of an edge more than others, over tens of centimetres.
		float along_n = texture(big_noise, vec2(v_m.x / 0.8 + seed * 7.0, seed * 3.0)).r;
		fwear = max(max(e_long, e_end), e_side) * clamp(0.55 + 0.9 * (along_n - 0.5), 0.0, 1.0) * 0.85 * (0.05 + 0.95 * yrs);
		// (#964 M3 round 1: a drawer rail's arris worn through read as a bright dashed line; a rail under 6 cm
		// keeps its finish, hands rub the drawer fronts and the top.)
		if (wear_m3) {
			fwear *= smoothstep(0.035, 0.07, v_width);
		}
		fwear_edge = fwear * furniture;
		// A drawer front's pulls: grease in an oval round each, a little low (fingers curl under it), and the
		// finish worn through just under it.
		if (v_role > 1.5 && face < 0.5 && abs(v_wnormal.y) < 0.5) {
			float L = v_length;
			float px = L > 0.6 ? (v_m.x < L * 0.5 ? L * 0.25 : L * 0.75) : L * 0.5;
			// Down and the ovals' radii in the board's own frame (a narrow drawer's front may stand on end).
			vec2 down = vec2(-v_axis.y, -v_yaxis.y);
			bool on_end = abs(v_axis.y) > 0.5;
			vec2 o = vec2(v_m.x - px, v_m.y);
			vec2 dg = (o - down * 0.014) / (on_end ? vec2(0.042, 0.06) : vec2(0.06, 0.042));
			float rg = length(dg) * (0.85 + 0.3 * texture(big_noise, v_m / 0.05 + seed).r);
			fgrime = (1.0 - smoothstep(0.3, 1.0, rg)) * (0.25 + 0.75 * yrs);
			if (wear_m3) {
				// (#964 M3 round 1: every pull's halo the same stamped dot. Each its own size, reach and strength,
				// smeared toward the hand's side, broken by the atlas's grime.)
				float pk = px + seed * 13.0;
				float big = 0.6 + 0.8 * wl_ihash(vec2(pk * 97.0, 3.0), seed);
				vec2 sm = vec2(0.02 * (wl_ihash(vec2(pk * 97.0, 4.0), seed) - 0.5), 0.0);
				float rg2 = length((o - sm - down * 0.014) / ((on_end ? vec2(0.042, 0.06) : vec2(0.06, 0.042)) * big));
				float brk = texture(wear_atlas, v_m / 0.12 + seed * 3.1).r;
				fgrime = (1.0 - smoothstep(0.2, 1.0, rg2 * (0.8 + 0.4 * brk))) * (0.25 + 0.75 * yrs) * (0.45 + 0.75 * wl_ihash(vec2(pk * 97.0, 5.0), seed)) * (0.6 + 0.6 * brk);
			}
			vec2 dw = (o - down * 0.02) / (on_end ? vec2(0.016, 0.035) : vec2(0.035, 0.016));
			fwear = max(fwear, (1.0 - smoothstep(0.4, 1.0, length(dw))) * (0.1 + 0.9 * yrs) * 0.85);
		}
		// #1790 (wear_layers.gdshaderinc's wl_furniture_hands): the pulls greasier and the tops rubbed dull, here and
		// there through, where men stand by the piece; a piece against a wall in a corner nobody walks to stays as is.
		float hands = wl_furniture_hands(v_world);
		if (wear_m3 && wear_floor_b) {
			fgrime *= 0.55 + 0.8 * hands;
			if (face < 0.5 && v_wnormal.y > 0.7) {
				float brh = texture(wear_atlas, v_world.xz / 0.35 + 0.41).r;
				float rub = hands * smoothstep(0.35, 0.85, 0.55 * brh + 0.6 * hands) * (0.2 + 0.8 * yrs);
				fwear = max(fwear, rub * 0.75);
				// Hands' grease darkening round the rubbed patch (its edges, where the coat holds the dirt).
				fgrime = max(fgrime, hands * smoothstep(0.25, 0.6, 0.55 * brh + 0.5 * hands) * (1.0 - 0.6 * rub) * 0.45 * (0.25 + 0.75 * yrs));
			}
		}
		// Dust on what faces up, thicker where nothing is set down or wiped (patchy), and along a top's
		// back and ends (here: its long edges and ends, where a cloth doesn't reach).
		float up = smoothstep(0.6, 0.9, v_wnormal.y);
		// (A film, even but for where things were set down and wiped: a broad, low-contrast patchiness.)
		float dn2 = texture(big_noise, q / 1.1 + 0.21).r;
		float corner = face < 0.5 ? max(smoothstep(0.6, 1.0, abs(v_across)), 1.0 - smoothstep(0.0, 0.06, min(v_m.x, v_length - v_m.x))) : 0.5;
		fdust = up * clamp(0.5 + 0.55 * (dn2 - 0.5) + 0.3 * corner, 0.0, 1.0) * smoothstep(0.1, 1.0, ag);
		// Layer 7 by the plan map: wiped where men stand, thick against the walls (#964 M3).
		fdust = wl_furniture_dust(v_world, fdust);
		fwear *= furniture;
		fgrime *= furniture;
		fdust *= furniture;
	}

	// The weathered scan here, kept for the paint over it (`paint_scan`): its colour, normal and roughness.
	bool sb_have = false;
	vec3 sb_col = vec3(0.0);
	vec3 sb_nrm = vec3(0.0, 0.0, 1.0);
	float sb_rough = 0.8;
	vec2 sb_uv = vec2(0.0);
	// Weathering: toward the grey scan, first where the sun and rain reach (patchy, the top and the
	// sun faces), all of it when old.
	if (has_b && weathering > 0.0 && bisect >= 6) {
		// Exposed wood is mostly grey by a few years; sheltered wood keeps its colour longer.
		float hw = v_world.y - v_ground;
		float eaves = floor_face ? 0.0 : smoothstep(wall_top - eaves_m, wall_top - 0.08, hw);
		float by_edge = face < 0.5 ? smoothstep(0.55, 0.95, abs(v_across)) * edge_shelter : 0.0;
		float shelter = clamp(max(eaves, by_edge), 0.0, 1.0) * (1.0 - 0.6 * smoothstep(0.5, 1.0, ag));
		if (bisect < 7) {
			shelter = 0.0;
		}
		float exposed_age = smoothstep(0.0, 0.42, ag);
		float wx = clamp(exposed_age * (1.0 - 0.85 * shelter) + (n1 - 0.5) * 0.35 + (n2 - 0.5) * 0.2, 0.0, 1.0) * weathering;
		if (wx > 0.001) {
			vec2 fb;
			vec2 uvb = scan_uv(m, tile_b, grain_v_b, seed, 2.0, fb);
			vec3 colb = texture(albedo_b, uvb, weathered_bias).rgb * tint_old;
			vec3 nb2 = vec3(0.0);
			float rb2 = 0.0;
			float sw = 0.0;
			if (b_stochastic > 0.0) {
				// The second sample: turned half round and moved by the board's seed.
				vec2 uvb2 = -uvb + vec2(hash11(seed * 71.0 + 0.3), hash11(seed * 53.0 + 0.7)) * 7.0;
				sw = smoothstep(0.3, 0.7, texture(big_noise, vec2(v_m.x / 0.9 + seed * 3.7, v_m.y / 0.5 + seed)).r) * b_stochastic;
				colb = mix(colb, texture(albedo_b, uvb2, weathered_bias).rgb * tint_old, sw);
				nb2 = scan_normal(normal_b, uvb2, -fb, grain_v_b);
				rb2 = texture(rough_b, uvb2, detail_bias).r;
			}
			// Long grain lines and checks (drying cracks) along the board, faded before they alias.
			if (face < 0.5 && weathered_grain > 0.0 && shingle_w <= 0.0) {
				float fade = 1.0 - smoothstep(0.3, 1.0, fwidth(v_m.y) / 0.003);
				float gl = texture(big_noise, vec2(v_m.x / 0.9 + seed * 7.0, v_m.y / 0.006)).r;
				colb *= mix(1.0, 0.82 + 0.36 * gl, weathered_grain * fade);
				float ck = smoothstep(0.86, 0.93, texture(big_noise, vec2(v_m.x / 0.5 + seed * 3.0, v_m.y / 0.0025) + 0.5).r);
				colb *= 1.0 - 0.45 * ck * weathered_grain * fade * wx;
			}
			float oldness = smoothstep(0.6, 1.0, ag);
			if (age_split > 0.0) {
				vec3 soft = textureLod(albedo_b, uvb, 5.0).rgb * tint_old;
				float lb = dot(colb, vec3(0.333)) / max(dot(soft, vec3(0.333)), 0.01);
				colb = mix(colb, mix(soft, colb, 0.5) * 1.22, age_split * (1.0 - oldness));
				colb *= mix(1.0, clamp(lb, 0.0, 1.0), 0.55 * age_split * oldness);
			}
			colb *= 1.0 + value_jitter * variety * rnd(seed, 34.0);
			vec3 nb = scan_normal(normal_b, uvb, fb, grain_v_b);
			nb.xy *= mix(1.0, 0.55, age_split * (1.0 - oldness));
			float rb = texture(rough_b, uvb, detail_bias).r;
			if (sw > 0.0) {
				nb = normalize(mix(nb, nb2, sw));
				rb = mix(rb, rb2, sw);
			}
			sb_have = true;
			sb_col = colb;
			sb_nrm = nb;
			sb_rough = rb;
			sb_uv = uvb;
			col = mix(col, colb, wx);
			nrm = normalize(mix(nrm, nb, wx * 0.5));
			rough = mix(rough, rb, wx);
		}
	}

	// The coat on the scan (#2305, `paint_scan`): how much of it this face takes (none indoors).
	float scan_k = 0.0;
	if (paint_scan > 0.0 && has_b && bisect >= 9) {
		scan_k = paint_scan * (1.0 - paint_inside);
		if (paint_scan_rooms > 0.5 && has_traffic_map) {
			scan_k *= 1.0 - wl_indoors(v_world, v_wnormal);
		}
	}
	// Paint (the uniforms' note): the coat by where it is on the wall and how long it's been there.
	float pcov = 0.0;
	vec3 pcol = paint_color;
	if (paint > 0.0 && bisect >= 9) {
		float hp = v_world.y - v_ground;
		float outside = 1.0 - paint_inside;
		// The sun's share: a wall by its facing (the shaded side keeps its colour), a deck by facing up.
		float sunk = floor_face ? clamp(v_wnormal.y, 0.0, 1.0)
				: mix(0.3, 1.0, clamp(dot(normalize(v_wnormal.xz + vec2(1e-4)), normalize(paint_sun.xz)), 0.0, 1.0));
		sunk *= outside * (1.0 - 0.7 * (floor_face ? 0.0 : smoothstep(wall_top - eaves_m, wall_top - 0.08, hp)));
		// A few years ~0.37 of old's failure, old all of it.
		// (A board replaced on an old wall was painted with it at some later coat: most of the wall's age.)
		float pag = mix(ag, age, 0.75);
		float years = 0.35 * smoothstep(0.0, 0.5, pag) + 0.65 * smoothstep(0.45, 1.0, pag);
		float drive = wl_paint_drive(years, outside, sunk, pag, hp, floor_face, face, v_axis, v_yaxis, v_across, v_m, v_length);
		// The coat on the scan (the uniform's note): the weathered scan's relief here, fine (`sh`: under 1 a crack
		// or a groove, over 1 a ridge) and broad (`shm`: the figure a chip follows), and where a front is used.
		float pscan = scan_k;
		float sh = 1.0;
		float shm = 1.0;
		float sh_run = 1.0;
		float board_k = 0.5;
		if (pscan > 0.0) {
			if (!sb_have) {
				vec2 fbs;
				sb_uv = scan_uv(m, tile_b, grain_v_b, seed, 2.0, fbs);
				sb_col = texture(albedo_b, sb_uv, weathered_bias).rgb * tint_old;
				sb_nrm = scan_normal(normal_b, sb_uv, fbs, grain_v_b);
				sb_rough = texture(rough_b, sb_uv, detail_bias).r;
			}
			float smean = max(dot(textureLod(albedo_b, sb_uv, 6.0).rgb * tint_old, vec3(0.333)), 0.01);
			sh = dot(sb_col, vec3(0.333)) / smean;
			shm = dot(textureLod(albedo_b, sb_uv, 2.5).rgb * tint_old, vec3(0.333)) / smean;
			// A crack runs with the grain: dark here and 7 mm either way along it. A dark fleck of the scan that
			// doesn't run on is no crack (the planed scans' pin knots drew the trim's chips as pepper).
			vec2 sgo = (grain_v_b ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * 0.007 / max(grain_v_b ? tile_b.y : tile_b.x, 0.01);
			sh_run = max(sh, max(dot(texture(albedo_b, sb_uv + sgo, weathered_bias).rgb * tint_old, vec3(0.333)),
					dot(texture(albedo_b, sb_uv - sgo, weathered_bias).rgb * tint_old, vec3(0.333))) / smean);
			hp = hp > paint_walk - 0.05 ? hp - paint_walk : hp;
			// Each board took the brush and the weather its own way: this one's share of the wall's wear.
			board_k = hash11(seed * 47.3 + 0.7);
			drive = wl_paint_used(drive, years, pscan, hp, floor_face, face, seed, v_axis, v_wnormal, v_m, v_length, v_width, n2);
			// One board in three has let go a good deal somewhere along it; the rest hold but for their cracks
			// and where they are used (a film that fails in spots on every board alike reads as spatter).
			drive = max(drive, paint_peel * years * pscan * 1.45 * smoothstep(0.6, 1.0, board_k));
		}
		// A painted piece of furniture chips and rubs through at its arrises and round its pulls.
		drive = max(drive, fwear_edge * 1.6 * smoothstep(0.15, 0.6, ag));
		// The film's failure field, in the board's own metres (flat seed: its own place), strips along
		// the grain over blots; the peel's edge sharp but never thinner than a pixel.
		vec2 pm = face < 0.5 ? v_m : m;
		vec2 so = vec2(hash11(seed * 13.7 + 0.1), hash11(seed * 29.1 + 0.2)) * 5.0;
		float strip = texture(big_noise, vec2(pm.x / 1.2, pm.y / 0.16) + so).r;
		float blot = texture(big_noise, pm / 0.4 + so * 1.3 + 0.5).r;
		float flake = texture(big_noise, vec2(pm.x / 0.12, pm.y / 0.05) + so * 0.7).r;
		// Stretched to about a 0.2 spread, so nothing peels where nothing drives it (no stray flecks).
		float field = (strip * 0.45 + blot * 0.4 + flake * 0.15 - 0.5) * 2.2 + 0.5;
		if (pscan > 0.0) {
			// On the scan a flake lifts in slivers along the grain, not in blots.
			field = mix(field, (strip * 0.5 + flake * 0.36 + blot * 0.14 - 0.5) * 2.2 + 0.5, pscan);
		}
		float thr = 1.02 - 0.6 * drive;
		if (pscan > 0.0) {
			// A chip takes the scan's figure, and the ridges go first.
			field += pscan * (1.1 * (shm - 1.0) + 0.45 * (sh - 1.0));
		}
		float fw = max(fwidth(field), 0.003);
		float bare_top = drive > 0.0 ? smoothstep(thr - fw, thr + fw, field) : 0.0;
		float bare_wood = drive > 0.0 ? smoothstep(thr + 0.03 - fw, thr + 0.03 + fw, field) : 0.0;
		// The film's lifted edge round each peel (lit), and its shadow on what's under it.
		float lip = drive > 0.0 ? smoothstep(thr - 0.018 - fw, thr - fw, field) * (1.0 - bare_top) : 0.0;
		float under = drive > 0.0 ? bare_top * (1.0 - smoothstep(thr + fw, thr + 0.012 + fw, field)) : 0.0;
		if (pscan > 0.0) {
			// No film bridges an open crack: bare in the scan's deep darks from the first years, faded out
			// before a crack is under a pixel (never a sparkle of dark specks far off).
			float sfw = fwidth(sh);
			float crack = (1.0 - smoothstep(0.5 - sfw, 0.72 + sfw, sh_run)) * pscan * smoothstep(0.0, 0.3, years)
					* (1.0 - smoothstep(0.25, 0.6, sfw));
			bare_top = max(bare_top, crack);
			bare_wood = max(bare_wood, crack);
		}
		// Cracks with the grain (a few years on), and across it as well when old (alligatoring), faded
		// before they'd alias.
		float near_k = 1.0 - smoothstep(0.35, 1.0, fwidth(pm.y) / 0.0015);
		float crk = 0.0;
		if (paint_crack > 0.0 && years > 0.0 && near_k > 0.0) {
			float cf = texture(big_noise, vec2(pm.x / 0.45, pm.y / 0.05) + so * 2.0).r;
			float cw = fwidth(cf);
			float line = 1.0 - smoothstep(0.006, 0.006 + cw, abs(cf - 0.5));
			float where = smoothstep(0.45, 0.62, texture(big_noise, pm / 0.5 + so + 0.25).r + 0.15 * sunk);
			crk = line * where * smoothstep(0.0, 0.5, years);
			float af = texture(big_noise, pm / 0.06 + so * 3.0).r;
			float aw = fwidth(af);
			float cell = 1.0 - smoothstep(0.008, 0.008 + aw, abs(af - 0.5));
			crk = max(crk, cell * smoothstep(0.55, 1.0, years) * (0.35 + 0.65 * sunk) * where);
			crk *= paint_crack * near_k;
		}
		// Brush marks along the grain: the ridges oil paint dries with.
		float bn = texture(big_noise, vec2(pm.x / 0.5, pm.y / 0.012) + so * 3.0).r - 0.5;
		float bfade = 1.0 - smoothstep(0.35, 1.0, fwidth(pm.y) / 0.0025);
		// The coat's colour: one bucket (a whisker a board), faded and chalked by the sun, yellowed
		// indoors, the grain under it showing as the film thins.
		pcol *= 1.0 + 0.02 * variety * rnd(seed, 35.0);
		pcol *= mix(vec3(1.0), vec3(1.0, 0.92, 0.76), paint_yellow * ag);
		float pl = dot(pcol, vec3(0.3, 0.59, 0.11));
		// Faded: duller and a little lighter, keeping its hue (an iron red goes brown-pink, not grey).
		pcol = mix(pcol, (mix(vec3(pl), pcol, 0.45) * 1.1 + 0.03) * vec3(1.04, 1.0, 0.9), paint_fade * years * sunk);
		float chalk = clamp(paint_chalk * years * sunk * (0.75 + 0.5 * (n1 - 0.5) + 0.7 * (n2 - 0.5)), 0.0, 1.0);
		pcol = mix(pcol, vec3(0.86, 0.83, 0.76), chalk * 0.25);
		float thin = mix(paint_thin_new, paint_thin, years) * (0.6 + 0.4 * sunk + 0.4 * paint_inside);
		float ghp = clamp(grain_hp, 0.45, 1.6);
		pcol *= mix(1.0, ghp, thin);
		pcol *= 1.0 + paint_brush * 0.07 * bn * bfade;
		if (pscan > 0.0) {
			// The film takes the weathered scan's value: dark in its grooves (dirt, and its own shadow), the ridges
			// rubbed thin and pale, the wood's colour coming through them as the years go.
			float sv = clamp(sh, 0.5, 1.45);
			pcol *= mix(1.0, sv, pscan * (0.5 + 0.3 * years));
			// One bucket, but no two boards took it alike: a shade and a breath of hue a board.
			pcol *= 1.0 + pscan * 0.11 * rnd(seed, 36.0);
			pcol *= mix(vec3(1.0), vec3(1.05, 0.98, 0.93), pscan * rnd(seed, 37.0));
			// The ridges rubbed through to the wood (the hard grain stands proud: hands, brooms, the weather).
			float ridge = smoothstep(1.0, 1.28, sh) * pscan * (0.3 + 0.7 * clamp(drive * 1.6 + 0.5 * board_k, 0.0, 1.0));
			pcol = mix(pcol, sb_col * 1.15, ridge * (0.35 + 0.45 * years));
		}
		vec3 prim = paint_under * mix(1.0, ghp, thin * 0.7);
		vec3 c = mix(pcol, prim, bare_top);
		// Bare wood out from under the coat greys in the sun as any bare wood does.
		vec3 bare = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * 1.12, 0.2 + 0.4 * sunk);
		if (pscan > 0.0) {
			// (the scan's own weathered wood, each board's shade its own)
			// (wood a few seasons out from under a film: between the board's own colour and the scan's silver)
			bare = mix(bare, sb_col * vec3(1.08, 1.0, 0.88) * (1.0 + value_jitter * variety * rnd(seed, 34.0)), pscan * 0.6);
		}
		c = mix(c, bare, bare_wood);
		c *= 1.0 + 0.1 * lip;
		c *= 1.0 - 0.45 * under;
		c *= 1.0 - 0.55 * crk * (1.0 - bare_wood);
		// Inside: hands' grime and polish in the rub band, scuffs at the foot (boots, chairs).
		float rub = 0.0;
		if (paint_inside > 0.0) {
			float band = smoothstep(wear_band.x - 0.1, wear_band.x, hp) * (1.0 - smoothstep(wear_band.y, wear_band.y + 0.1, hp));
			// (inside round 3: the ages read, the judge's "old barely differs from new")
			rub = paint_inside * ag * band * (0.45 + 0.55 * n2);
			c = mix(c, c * vec3(0.72, 0.68, 0.6), rub * 0.8);
			float sc = smoothstep(0.62, 0.7, texture(big_noise, vec2(q.x / 0.25, hp / 0.05) + so).r) * (1.0 - smoothstep(0.06, 0.35, hp));
			c *= 1.0 - 0.5 * sc * paint_inside * (0.2 + 0.8 * ag);
		}
		// Dust splashed up from the street, speckled at the foot, a film higher (outside).
		if (!floor_face) {
			if (pscan > 0.0) {
				// A dry street's dust: thick at the foot where boots and the broom throw it (a soft band, ragged with
				// the wall's own patches, never the speckle), lodged in the grain's grooves within a man's reach of
				// the walk, a breath of it to the top of the wall (under a porch no rain takes it off).
				float groove = 1.0 - smoothstep(0.78, 1.02, sh);
				float low = 1.0 - smoothstep(0.3, 2.6, hp);
				float foot_d = (1.0 - smoothstep(0.0, 0.3 + 0.35 * n2, hp)) * (0.55 + 0.45 * groove);
				float film_d = (0.1 + 0.9 * groove) * (0.1 + 0.3 * low) * (0.6 + 0.8 * n2);
				c = mix(c, paint_dust * mix(1.08, ghp, 0.2), pscan * clamp(max(0.86 * foot_d, film_d), 0.0, 0.9) * (1.0 - bare_wood * 0.4));
				// The last hand's breadth over the boards or the dirt: damp, and dark with it.
				c *= 1.0 - 0.3 * pscan * (1.0 - smoothstep(0.0, 0.07 + 0.05 * n2, hp));
				c = mix(wl_paint_dust(c, q, hp, ag, n2, outside, ghp), c, pscan);
			} else {
				c = wl_paint_dust(c, q, hp, ag, n2, outside, ghp);
			}
		}
		pcov = paint * (1.0 - bare_wood);
		col = mix(col, c, paint);
		// The wood's relief through the coat (more as it erodes), the brush's ridges, the cracks' and
		// the peels' edges.
		float relief = mix(paint_relief, min(paint_relief * 1.7, 1.0), years);
		if (pscan > 0.0) {
			// The film lies on the weathered wood: its relief is the scan's.
			nrm = normalize(mix(nrm, sb_nrm, pscan * 0.85));
		}
		nrm.xy *= mix(1.0, relief, pcov);
		nrm.y += pcov * paint_brush * 0.25 * bn * bfade * (1.0 - years);
		float g1 = texture(big_noise, vec2(pm.x / 0.7, (pm.y + 0.002) / 0.06) + so).r - strip;
		nrm.y -= paint * lip * clamp(g1 * 60.0, -1.0, 1.0) * 0.6;
		float pr = mix(paint_rough_new, 0.94, max(chalk, years * 0.55));
		pr = mix(pr, 0.3, rub * 0.6);
		if (pscan > 0.0) {
			rough = mix(rough, sb_rough, pscan * (1.0 - pcov));
			pr = mix(pr, max(pr, sb_rough), pscan * 0.5);
		}
		rough = mix(rough, pr, pcov);
	}

	float old_k = smoothstep(0.6, 1.0, ag);
	if (checks > 0.0 && old_k > 0.0 && face < 0.5 && bisect >= 9 && shingle_w <= 0.0) {
		float fw = fwidth(v_m.y);
		for (int i = 0; i < 5; i++) {
			float fi = float(i);
			if (hash11(seed * 131.0 + fi * 17.0) > 0.35 + 0.5 * checks) {
				continue;
			}
			// The first three run in from an end; the rest lie in the board's length.
			float len = (0.12 + 0.5 * hash11(seed * 211.0 + fi * 5.0)) * (i < 3 ? 1.0 : 0.6);
			float from_end = i < 3 ? (hash11(seed * 17.0 + fi) < 0.5 ? 0.0 : 1.0) : -1.0;
			float x0 = from_end < 0.0 ? hash11(seed * 419.0 + fi * 3.0) * max(v_length - len, 0.0) : (from_end < 0.5 ? 0.0 : v_length - len);
			float t = (v_m.x - x0) / len;
			if (t < 0.0 || t > 1.0) {
				continue;
			}
			// Widest where it starts (the end), tapering to nothing; in the length, a lens.
			float taper = from_end < 0.0 ? sin(t * 3.14159) : (from_end < 0.5 ? 1.0 - t : t);
			float yc = rnd(seed, 90.0 + fi) * 0.36 * v_width + (texture(big_noise, vec2(v_m.x / 1.1 + seed * 5.0 + fi * 0.37, seed * 3.0)).r - 0.5) * 0.03;
			float wdt = (0.0006 + 0.0016 * hash11(seed * 61.0 + fi * 7.0)) * sqrt(max(taper, 0.0)) * (0.5 + 0.5 * checks);
			float dy = v_m.y - yc;
			float mk = (1.0 - smoothstep(wdt - fw * 0.5, wdt + fw, abs(dy))) * old_k * step(0.02, taper);
			col *= 1.0 - 0.88 * mk;
			// Its lips: the face falls away into it.
			float lip = (1.0 - smoothstep(wdt, wdt * 3.0 + fw, abs(dy))) * (1.0 - mk) * old_k;
			nrm.y += sign(dy) * -0.5 * lip;
		}
	}
	if (end_rot > 0.0 && old_k > 0.0 && !floor_face && abs(v_axis.y) > 0.7 && bisect >= 9) {
		float hr = v_world.y - v_ground;
		float top = (0.05 + 0.2 * hash11(seed * 23.0)) * end_rot;
		float rag = (texture(big_noise, vec2(v_m.y / 0.11 + seed * 9.0, hr / 0.6 + seed)).r - 0.5) * 0.12;
		float rot = (1.0 - smoothstep(top * 0.3, top, hr + rag)) * old_k;
		col = mix(col, col * vec3(0.4, 0.34, 0.29), rot * 0.85);
		rough = mix(rough, 1.0, rot);
	}
	if (contact > 0.0 && face < 0.5 && bisect >= 8) {
		float ym = v_m.y + v_width * 0.5;
		float d_lo = ym - v_cover.x;
		float d_hi = (v_width - ym) - v_cover.y;
		float sh = 0.0;
		if (v_cover.x > 0.0005) {
			sh = max(sh, step(0.0, d_lo) * exp(-max(d_lo, 0.0) / 0.012));
		}
		if (v_cover.y > 0.0005) {
			sh = max(sh, step(0.0, d_hi) * exp(-max(d_hi, 0.0) / 0.012));
		}
		col *= 1.0 - 0.55 * contact * sh;
	}
	// Beaded boards (inside walls and ceilings): a quirk cut along one edge and the bead rounded
	// beside it, as a beading plane leaves (the doctor's office, #765).
	if (bead > 0.0 && face < 0.5) {
		float yb = v_width * 0.5 - 0.011;
		float d = v_m.y - yb;
		// (#1639, the moire: the quirk was drawn at least a pixel wide at full darkness however far off,
		// so on a ceiling or wall seen from across the room every 9 cm board left a dark pixel line that
		// beat against the pixel grid. Now its darkness is what the 1.4 mm cut covers of the pixel, and
		// the bead's tilt fades once the 9.5 mm bead is under a pixel: the same mean, no lines.)
		float fwq = fwidth(v_m.y);
		float quirk = (1.0 - smoothstep(0.0007, 0.0007 + fwq, abs(d))) * (0.0014 / (0.0014 + fwq));
		float tb = clamp(d / 0.0095, 0.0, 1.0);
		nrm.y += bead * step(0.0, d) * (0.5 - tb) * 1.4 * (1.0 - smoothstep(0.35, 1.0, fwq / 0.0095));
		col *= 1.0 - 0.45 * quirk * bead;
	}
	if (arris > 0.0 && face < 0.5) {
		// (#1639: as the quirk, its 3.5 mm dark kept to what it covers of a pixel far off, never a pixel line)
		float fwa = fwidth(v_m.y);
		float e = smoothstep(v_width * 0.5 - 0.0035 - fwa, v_width * 0.5, abs(v_m.y)) * sqrt(0.0035 / (0.0035 + fwa));
		// (Its tilt is the eased edges' now, `edge_round`, on every face and edge.)
		// Down in the joint it's dark (a tongue-and-groove's V most of all).
		col *= 1.0 - mix(0.25, 0.5, varnish) * e * e * arris * (1.0 - furniture);
	}
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	if (!floor_face && bisect >= 9) {
		// Sun-fade: paler and greyer in broad patches.
		float f = sun_fade * age_layer * smoothstep(0.35, 0.85, n1) * (1.0 - pcov);
		col = mix(col, vec3(luma) * 1.12, f * 0.45);
		// Water streaks: long dark runs down the wall.
		float s = mix(0.5, texture(big_noise, vec2(q.x / 0.3, q.y / 6.0) + 0.71).r, variety);
		col *= 1.0 - streaks * age_layer * smoothstep(0.58, 0.8, s) * 0.3;
	} else if (bisect >= 9 && (traffic <= 0.0 || !wear_m3)) {
		// A floor's dirt in blotches, dulled (a traffic floor's dirt is the plan map's, wl_floor).
		col *= 1.0 - grime * age_layer * smoothstep(0.45, 0.85, n2) * 0.25;
	}
	// Grime from the ground up (splash and dust), patchy.
	float hgt = v_world.y - v_ground;
	if (scan_k > 0.0 && hgt > paint_walk - 0.05) {
		// (#2305: over the walk the splash and the hand's band start at the walk)
		hgt -= paint_walk;
	}
	float g = grime * age_layer * (1.0 - smoothstep(0.0, 0.55, hgt)) * (0.55 + 0.45 * n2);
	if (!floor_face && bisect >= 8) {
		col = mix(col, col * vec3(0.62, 0.55, 0.47), g);
	}
	// Dirt in the joints (the long faces' edges).
	bool traffic_top = traffic > 0.0 && floor_face && v_wnormal.y > 0.0 && bisect >= 9 && wear_m3;
	if (face < 0.5 && bisect >= 8 && !traffic_top) {
		col *= 1.0 - joint_dirt * age_layer * smoothstep(0.72, 1.0, abs(v_across)) * 0.45;
	}
	// Layers 3, 4 and 7 on a traffic floor's top (#964 M3; wear_layers.gdshaderinc's wl_floor), from the plan map alone.
	float floor_sheen = 1.0;
	// (#1790: the floor's roughness whole from wl_floor, past the boards' rough_min: a satin oil off the path.)
	float floor_rough = -1.0;
	if (traffic_top && face < 0.5) {
		floor_sheen = wl_floor(col, nrm, rough, v_world, tr, by_wall, wl_plan(v_world).r, hard, dhard, rfade, ag, v_across, seed, v_m.x, floor_rough);
	} else if (!wear_m3 && traffic > 0.0 && floor_face && v_wnormal.y > 0.0 && bisect >= 9) {
		wl_traffic_before(col, nrm, rough, tr, by_wall, ag, n2, v_across);
	}
	wl_traffic_draw(col, rough, face);

	if (end_grain && bisect >= 9) {
		col *= mix(0.62, 0.85, pcov);
		rough = max(rough, 0.85);
	}

	// Use and knocks (#901; wear_layers.gdshaderinc's wl_use_pass). `urub` the finish rubbed through (into the
	// varnish's wear, below), `ugloss` polished by hands and seats, `ugrime` hands' and boots' dirt,
	// `upale` bare wood worn pale, `ucut` a cut's or dent's dark; `use_tilt` their relief (tangent space)
	// and `knock_r` the eased edge's radius grown where the arris is knocked.
	float urub = 0.0;
	float ugloss = 0.0;
	float ugrime = 0.0;
	float upale = 0.0;
	float ucut = 0.0;
	float uburn = 0.0;
	vec2 use_tilt = vec2(0.0);
	float knock_r = 1.0;
	wl_use_pass(urub, ugloss, ugrime, upale, ucut, uburn, use_tilt, knock_r, seed, ag, face, n2, tr,
			v_m, v_width, v_length, v_side, v_role, v_wnormal, v_world, v_ground, v_across);

	// Varnish: amber deepening with age, worn dull and then through where hands rub (the hand band,
	// its edges most); old varnish darkened and crazed. A board's edge faces sit inside a tight joint:
	// dark, no coat (they caught the sky as pale dashes, the judge 2026-11-08).
	float wear = 0.0;
	bool edge_face = face > 1.5;
	float reveal = 0.0;
	float fw_my = fwidth(v_m.y);
	float rings = 0.0;
	if (varnish > 0.0 && bisect >= 9) {
		float band = smoothstep(wear_band.x - 0.1, wear_band.x, hgt) * (1.0 - smoothstep(wear_band.y, wear_band.y + 0.1, hgt));
		float edge = face < 0.5 ? smoothstep(0.8, 1.0, abs(v_across)) : 0.0;
		wear = ag * band * (0.6 * (0.6 + 0.4 * n2) + 0.5 * edge);
		// The bar's rail top: elbows every stool's width, and glass rings.
		if (((v_role > 0.5 && v_role < 1.5) || (v_role > 6.5 && v_role < 7.5)) && face < 0.5 && v_wnormal.y > 0.7) {
			float ek = fract(v_m.x / 0.75 + hash11(seed * 91.0));
			float elbow = (1.0 - smoothstep(0.0, 0.3, abs(ek - 0.5))) * (0.7 + 0.3 * n2);
			wear += elbow * (0.15 + 0.85 * ag);
			float kr = floor(v_m.x / 0.3);
			vec2 cr = vec2((kr + 0.5) * 0.3 + rnd(seed, 80.0 + kr) * 0.09, rnd(seed, 81.0 + kr) * 0.01);
			vec2 dr = v_m - cr;
			float rr = 0.03 + 0.008 * rnd(seed, 82.0 + kr);
			float arc = smoothstep(-0.4, 0.5, sin(atan(dr.y, dr.x) + rnd(seed, 83.0 + kr) * 3.0));
			float here = step(-0.2, rnd(seed, 84.0 + kr));
			rings = here * arc * (1.0 - smoothstep(0.0012, 0.003, abs(length(dr) - rr))) * (0.25 + 0.75 * ag);
		}
		wear = max(wear, max(max(fwear, tr), urub));
		wear = clamp(wear, 0.0, 1.0);
		col *= mix(vec3(1.0), varnish_amber, varnish * (0.35 + 0.65 * ag) * (1.0 - wear * 0.6));
		// Old varnish darkens, and crazes into fine cracks.
		col *= mix(1.0, varnish_dark, varnish * smoothstep(0.5, 1.0, ag));
		float cz = abs(texture(big_noise, v_m * 2.2 + seed * 5.0).r - 0.5);
		float czw = fwidth(texture(big_noise, v_m * 2.2 + seed * 5.0).r);
		float craze = (1.0 - smoothstep(0.0, 0.012 + czw, cz)) * smoothstep(0.6, 1.0, ag) * (1.0 - smoothstep(0.02, 0.08, czw));
		craze *= 1.0 - furniture;
		col *= 1.0 - 0.3 * craze * varnish;
		// Worn through: paler raw wood; glass rings a pale haze in the coat.
		col = mix(col, col * mix(1.35, wear_m3 ? 1.4 : 1.7, furniture) + mix(0.02, 0.04, furniture), varnish * smoothstep(0.55, 0.95, wear) * 0.6);
		col = mix(col, col * 1.45 + 0.03, rings * 0.55);
		wear = max(wear, craze * 0.5);
		if (edge_face) {
			col *= mix(0.55, 0.8, furniture);
		}
		// (#1790, the judges: a drawer's edge face a pixel or two wide in its gap caught the light as bright dashes. Thin
		// on screen, it's a shadowed reveal: dark and without sheen.)
		if (edge_face && wear_m3 && wear_floor_b && furniture > 0.0) {
			reveal = 1.0 - smoothstep(1.5, 5.0, v_thick / max(fw_my, 1e-6));
			col *= 1.0 - 0.55 * reveal;
		}
	}

	// Use and knocks, drawn (the pass above): bare wood worn pale, polish warmer and lighter, grime and
	// cuts dark, burns charred black-brown at their middle with a scorched halo.
	wl_use_draw(col, rough, wear, urub, ugloss, ugrime, upale, ucut, uburn);

	// Nails: heads not quite in a line (the studs' 16 in), rusting and streaking with ag.
	float nail = 0.0;
	float rust = 0.0;
	if (v_nails.x > 0.5 && face < 0.5 && bisect >= 9) {
		// Along the board in the world, so a wall's nails fall on its studs or girts (16 in).
		float sp = 0.406;
		float along = dot(v_world, v_axis);
		float k = floor(along / sp + 0.5);
		float dx = along - (k * sp + rnd(seed, 40.0 + k) * 0.008);
		vec2 down = vec2(-v_axis.y, -v_yaxis.y);
		for (int r = 0; r < 2; r++) {
			if (float(r) >= v_nails.x) {
				break;
			}
			float side = (r == 0 || v_nails.x < 1.5) ? -1.0 : 1.0;
			// metres across from the row (v_m.y is metres across from the face's middle)
			float dy = v_m.y - side * v_nails.y * v_width * 0.5 + rnd(seed, 50.0 + k + float(r)) * 0.004;
			vec2 o = vec2(dx, dy);
			nail = max(nail, 1.0 - smoothstep(0.0035, 0.0048, length(o)));
			// A rust run below the head, down the wall.
			if (!floor_face && length(down) > 0.5) {
				vec2 dn = normalize(down);
				float t = dot(o, dn);
				float off = abs(dot(o, vec2(-dn.y, dn.x)));
				float run = 0.03 + 0.05 * hash11(k + seed * 13.0);
				rust = max(rust, ag * ag * (1.0 - smoothstep(0.0012, 0.0035, off)) * step(0.0, t) * (1.0 - smoothstep(0.0, run, t)));
			}
		}
	}
	col = mix(col, col * vec3(0.72, 0.5, 0.36), rust * 0.6);
	vec3 head = mix(vec3(0.16, 0.15, 0.14), vec3(0.28, 0.14, 0.07), ag);
	// Painted over with the wall, rust coming through it in a few years.
	head = mix(head, mix(pcol * 0.9, vec3(0.3, 0.15, 0.08), smoothstep(0.2, 0.9, ag) * 0.75), pcov);
	col = mix(col, head, nail);

	// The last millimetres beside a joint hold wax and dirt: no coat's gleam there (a cupped board's
	// raised edge caught the sky as a pale line along every joint, the judge's dashes).
	float by_joint = face < 0.5 ? smoothstep(0.8, 0.97, abs(v_across)) : 0.0;
	// Furniture's hands and dust, over wood and paint alike.
	float dull = 0.0;
	if (furniture > 0.0) {
		col = mix(col, col * vec3(0.5, 0.44, 0.37), fgrime * 0.7);
		col = mix(col, furniture_dust * mix(1.0, dot(col, vec3(0.333)) * 2.0, 0.2), fdust * 0.42);
		rough = mix(rough, 0.9, fdust * 0.8);
		dull = furniture * smoothstep(0.4, 0.75, texture(big_noise, q / 0.3 + 0.61).r) * smoothstep(0.3, 1.0, ag);
		by_joint = 0.0;
	}
	if (shingle_w > 0.0 && face < 0.5) {
		// The gap between shingles, the course's shadowed butt and its covered top, each shingle a
		// hair lighter or darker by how it lies.
		float across = v_across * v_side;
		col *= 1.0 + 0.13 * shingle_lift;
		col *= mix(vec3(1.0), vec3(1.07, 1.0, 0.9), rnd(seed, 86.0) * 0.5 + 0.5);
		// (+across is the butt, the course's lower edge; -across runs up under the course above)
		col *= mix(1.0, 0.72, smoothstep(-0.55, -1.0, across));
		col *= mix(1.0, 0.9, smoothstep(0.7, 1.0, across));
		// Splits with the grain, up from the butt, open and tapering, on old shingles.
		float split = 0.0;
		for (int j = 0; j < 2; j++) {
			float fj = float(j);
			if (rnd(seed, 87.0 + fj) * 0.5 + 0.5 > 0.25 * old_k) {
				continue;
			}
			float sx = (0.2 + 0.6 * (rnd(seed, 89.0 + fj) * 0.5 + 0.5)) * shingle_uv.y;
			float reach = 0.6 + 0.9 * (rnd(seed, 91.0 + fj) * 0.5 + 0.5);  // of the course's height (-1..1)
			float t = clamp((1.0 - across) / reach, 0.0, 1.0);
			float wob = (texture(big_noise, vec2(across * 0.7 + seed * 9.0, fj + seed)).r - 0.5) * 0.006;
			float wd = 0.0018 * (1.0 - t) + 0.0003;
			split = max(split, (1.0 - smoothstep(wd, wd + 0.0012, abs(shingle_uv.x - sx - wob))) * step(t, 0.999));
		}
		col = mix(col, col * 0.25, split);
		col = mix(col, col * 0.32, shingle_joint);
		rough = mix(rough, 1.0, shingle_joint);
	}
	// Layers 4-6 on the walls and ceilings inside (#1556 M2; wear_layers.gdshaderinc's wl_walls): grime and grease,
	// damp, soot and tobacco from the building's wear context.
	float coat_left = wl_walls(col, rough, v_world, v_wnormal, v_ground);
	ALBEDO = clamp(col, 0.0, 1.0);
	ROUGHNESS = max(clamp(rough + (roughness_add + 0.18 * ag * (1.0 - varnish)) * (1.0 - pcov) - nail * 0.2, 0.05, 1.0), rough_min * (1.0 - nail));
	if (floor_rough >= 0.0) {
		ROUGHNESS = floor_rough;
	}
	SPECULAR = floor_sheen * (1.0 - 0.85 * reveal) * mix(edge_face && (varnish > 0.0 || traffic > 0.0) && furniture < 0.5 ? 0.15 : mix(specular_wood, 0.5, varnish) * (1.0 - 0.6 * by_joint * varnish), 0.5, pcov);
	vec3 n = normalize(vec3(nrm.xy * normal_strength * (1.0 + 0.2 * ag * (1.0 - varnish)), max(nrm.z, 0.2)));
	// The eased edges (`edge_round`), the scan's detail laid over the round by reoriented normal
	// mapping (Barre-Brisebois and Hill, "Blending in Detail", 2012), so the grain follows the curve.
	float rr = mix(edge_round.x, edge_round.y, smoothstep(0.0, 1.0, ag)) * (1.0 + 0.25 * rnd(seed, 80.0) * variety) * knock_r;
	vec2 tilt = vec2(0.0);
	if (rr > 0.0 && bisect >= 3 && v_shaped < 0.5) {
		float rmax = 0.45 * min(v_width, v_thick);
		if (face < 0.5) {
			// A long face: its ends (along X, the tangent) and its long edges (across Y; the binormal is v_side Y).
			float dx = min(v_m.x, v_length - v_m.x);
			float dirx = v_m.x < v_length * 0.5 ? -1.0 : 1.0;
			tilt = eased_tilt(vec2(dx, v_width * 0.5 - abs(v_m.y)), vec2(dirx, sign(v_m.y) * v_side),
					vec2(min(rr * edge_round_end, rmax), min(rr, rmax)));
		} else if (face > 1.5) {
			// An edge: its ends, and its arrises with the long faces (across Z; the binormal is -v_side Z).
			float dx = min(v_m.x, v_length - v_m.x);
			float dirx = v_m.x < v_length * 0.5 ? -1.0 : 1.0;
			tilt = eased_tilt(vec2(dx, v_thick * 0.5 - abs(v_m.y)), vec2(dirx, -sign(v_m.y) * v_side),
					vec2(min(rr * edge_round_end, rmax), min(rr, rmax)));
		} else {
			// An end: its arrises with the edges (across Y, the tangent) and the long faces (across Z; the
			// binormal is v_side Z), a crosscut's.
			float re = min(rr * edge_round_end, rmax);
			tilt = eased_tilt(vec2(v_width * 0.5 - abs(v_m.x), v_thick * 0.5 - abs(v_m.y)), vec2(sign(v_m.x), sign(v_m.y) * v_side), vec2(re));
		}
	}
	tilt += use_tilt;
	float tl = length(tilt);
	tilt = tl > 0.85 ? tilt * (0.85 / tl) : tilt;
	if (dot(tilt, tilt) > 0.0) {
		vec3 tb = vec3(tilt, sqrt(max(1.0 - dot(tilt, tilt), 0.0))) + vec3(0.0, 0.0, 1.0);
		vec3 du = n * vec3(-1.0, -1.0, 1.0);
		n = normalize(tb * dot(tb, du) / tb.z - du);
	}
	NORMAL_MAP = n * 0.5 + 0.5;
	// (#964 M3 round 1: an edge face's coat caught the sky as dashes; a top's coat at 5 m was a grey-blue slab. The
	// tops' coat dulled by use and dust, the edge faces' gone.)
	float top_dull = wear_m3 ? furniture * smoothstep(0.6, 0.9, v_wnormal.y) * (0.35 + 0.5 * smoothstep(0.2, 1.0, ag)) : 0.0;
	CLEARCOAT = edge_face ? (wear_m3 ? 0.0 : mix(0.0, 0.4 * varnish, furniture)) : (1.0 - 0.5 * top_dull) * varnish * (1.0 - smoothstep(0.5, 1.0, wear)) * (1.0 - 0.85 * by_joint) * (1.0 - 0.8 * fdust) * coat_left;
	CLEARCOAT_ROUGHNESS = mix(0.06, 0.55, clamp(wear + ag * 0.25 + rings + dull * 0.6 + top_dull, 0.0, 1.0));
	if (raw_cut) {
		ALBEDO = clamp(raw_col, 0.0, 1.0);
		ROUGHNESS = raw_rough;
		SPECULAR = 0.3;
		NORMAL_MAP = raw_n * 0.5 + 0.5;
		CLEARCOAT = 0.0;
	}
	// The wear context's masks in false colour (wear_layers.gdshaderinc's wear_debug): debug only.
	if (wear_debug > 0) {
		vec3 glow;
		ALBEDO = wl_debug(ALBEDO, v_world, v_wnormal, max(max(urub, ugrime), max(ugloss, upale)), glow);
		EMISSION = glow * 0.8;
		ROUGHNESS = 1.0;
		CLEARCOAT = 0.0;
	}
}
