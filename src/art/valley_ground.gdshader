shader_type spatial;
// The valley's ground drawn real (#891; ValleyGroundArt sets it on ValleyGround's blocks and the dug
// tiles). Six CC0 scans from Poly Haven (assets/textures/scans/<id>/: albedo, normal, roughness), laid
// from world XZ (the ground has no UVs), each broken of its repeat; which shows where comes from the
// ground map (tools/textures/valley_ground_map.gd: the roads' across-offsets, the water, the pads, the
// town's lots, the rail bed) and the slope and height. The town's streets and the valley's roads are
// rutted from the map's across-offset: wheel ruts in lanes that wander, hoof prints between them,
// packed and darker where they're travelled, manure, straw and dried puddles, and loose dust gathered
// along the boardwalks; ragged at their edges, never ruled.

render_mode cull_back;

// --- The map (ValleyGroundArt): texel (i, j) is the bake point at map_origin + (i, j) * map_spacing.
global uniform float weather_wet;  // (`try weather`, #1825: the rain on it, 0..1)
global uniform vec3 weather_flash;  // (and the cloud's light from a flash, that standing water mirrors)
uniform sampler2D map_a : filter_linear, repeat_disable;
uniform sampler2D map_b : filter_linear, repeat_disable;
uniform vec2 map_origin = vec2(-2000.0, -1400.0);
uniform vec2 map_size = vec2(2241.0, 1857.0);
uniform float map_spacing = 2.0;

// --- The scans: albedo, normal (OpenGL), roughness; metres a tile.
uniform sampler2D dirt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform float dirt_m = 2.0;
uniform sampler2D dry_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform float dry_m = 4.0;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform float grass_m = 2.0;
uniform sampler2D trail_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform float trail_m = 2.0;
uniform sampler2D mud_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform float mud_m = 2.0;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_rough : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform float rock_m = 3.0;

// --- Dials (config/valley_ground_art.tres, ValleyGroundArtTuning, sets them).
// Slope (degrees) where rock starts showing, and where it's all rock.
uniform float rock_from = 30.0;
uniform float rock_full = 44.0;
// Metres from a water bed's edge within which the grass is greener and the ground darker.
uniform float water_near = 25.0;
// The ground's colour graded: the scans' own, toward the valley's warm dry ochre.
uniform vec3 grade = vec3(1.04, 0.97, 0.88);
uniform float grade_sat = 0.9;
// The town's streets' dirt warmer (red-orange, churned), and the stony lots' and tracks' scan darker.
uniform vec3 street_tint = vec3(1.08, 0.95, 0.82);
uniform vec3 trail_tint = vec3(0.86, 0.8, 0.72);
// Packed: how much darker the travelled dirt is, and the ruts' bottoms.
uniform float packed_dark = 0.8;
uniform float rut_dark = 0.72;
// Ruts: depth (m), half-width (m), the wheels' gauge (m, centre to centre).
uniform float rut_depth = 0.05;
uniform float rut_half = 0.09;
// The dirt a rut pushed up either side (its height, a share of the rut's depth), how much its top
// catches the light, and how dark the trench's shadowed side is (#962).
uniform float berm_h = 0.35;
uniform float berm_light = 0.0;
uniform float rut_shadow = 0.0;
// Toward the sun (world; ValleyScatter keeps it the DayCycle's): the trenches' shadows.
uniform vec3 sun_dir = vec3(0.3, 0.8, 0.2);
uniform float gauge = 1.55;
// Main Street's wagon lanes: their middles each side of the street's (m), how far they wander.
uniform float street_lane = 2.4;
uniform float lane_wander = 0.45;
// Main Street's boardwalks' street edge, from the street's middle (m): the dust gathers against it.
uniform bool occidental_verge = false;
uniform bool occidental_relief = false;
uniform bool occidental_surface = false;
uniform bool occidental_patina = false;
uniform bool occidental_road = false;
uniform bool occidental_landscape = false;
uniform float walk_edge = 7.65;
// Hoof prints: how many a square metre in a lane, their depth (m).
uniform float hoof_density = 0.9;
uniform float hoof_depth = 0.018;
// Manure piles a hundred square metres of street, straw strands a square metre near the walks.
uniform float manure_density = 1.6;
uniform float straw_density = 6.0;
// Dried puddle stains: how much of the street they cover (0..1).
uniform float puddle_cover = 0.18;
// How far (m) the fine marks (prints, straw, the scans' normals) fade out.
uniform float detail_far = 60.0;
// The grassland's two colours (a tuft's shaded base, its pale top), how much it covers near and far,
// and how much its tufts darken the soil between them (#962).
uniform vec3 grassland_a = vec3(0.46, 0.40, 0.26);
uniform vec3 grassland_b = vec3(0.66, 0.57, 0.37);
uniform float grassland_near = 0.3;
uniform float grassland_far = 0.75;
uniform float grassland_tufts = 0.55;
// The withered-grass scan's share of the open land, before the land's slow patches move it.
uniform float grass_cover = 0.55;
// The dug tiles (ValleyGroundArt's second material): fresh loose earth by COLOR.r (loose depth).
uniform bool dug_tile = false;

varying vec3 world_pos;
varying vec3 world_nrm;

// --- Noise (hash after Dave Hoskins, "Hash without Sine", shadertoy 4djSRW; value noise, fbm).
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return s / 0.9375;
}

// --- A scan without its repeat: two lookups at offsets chosen by a slow noise and blended
// (Inigo Quilez, "Texture repetition", technique 3, iquilezles.org/articles/texturerepetition).
// How much wider than a pixel a scan's lookup reaches (#1266): 1 the pixel's own footprint; more takes
// a coarser mip (log2 of it) where a texel is already finer than a pixel, so the scans' grain doesn't
// sparkle as the camera moves or the anti-aliasing jitters; where a texel is bigger than a pixel (the
// near ground) the lookup is mip 0 either way and nothing blurs.
uniform float scan_soft = 0.7;
struct Tap {
	vec2 a;
	vec2 b;
	float f;
	vec2 dx;
	vec2 dy;
};
Tap tap(vec2 xz, float metres) {
	vec2 uv = xz / metres;
	float k = vnoise(xz * 0.07) * 8.0;
	float i = floor(k);
	float f = fract(k);
	Tap t;
	t.a = uv + hash22(vec2(i, 3.7)) * 7.0;
	t.b = uv + hash22(vec2(i + 1.0, 3.7)) * 7.0;
	t.f = smoothstep(0.2, 0.8, f);
	t.dx = dFdx(uv) * scan_soft;
	t.dy = dFdy(uv) * scan_soft;
	return t;
}
// One per kind of map: Godot wants a sampler argument always given textures of the same hints.
vec4 look_a(sampler2D s, Tap t) {
	return mix(textureGrad(s, t.a, t.dx, t.dy), textureGrad(s, t.b, t.dx, t.dy), t.f);
}
vec4 look_n(sampler2D s, Tap t) {
	return mix(textureGrad(s, t.a, t.dx, t.dy), textureGrad(s, t.b, t.dx, t.dy), t.f);
}
vec4 look_r(sampler2D s, Tap t) {
	return mix(textureGrad(s, t.a, t.dx, t.dy), textureGrad(s, t.b, t.dx, t.dy), t.f);
}

struct Layer {
	vec3 albedo;
	vec2 nrm; // tangent-space x, y (OpenGL), unit length's share
	float rough;
	float height; // 0..1, the albedo's lightness as a stand-in for height (for blending)
};
Layer layer(sampler2D al, sampler2D nm, sampler2D rg, vec2 xz, float metres) {
	Tap t = tap(xz, metres);
	Layer l;
	l.albedo = look_a(al, t).rgb;
	l.nrm = look_n(nm, t).xy * 2.0 - 1.0;
	l.rough = look_r(rg, t).r;
	l.height = dot(l.albedo, vec3(0.3, 0.5, 0.2));
	return l;
}
void add(inout Layer acc, Layer l, float w) {
	acc.albedo += l.albedo * w;
	acc.nrm += l.nrm * w;
	acc.rough += l.rough * w;
	acc.height += l.height * w;
}

// The rock on steep ground, laid on the two vertical planes too (triplanar).
Layer rock_layer(vec3 p, vec3 n) {
	vec3 b = pow(abs(n), vec3(4.0));
	b /= (b.x + b.y + b.z);
	Layer l;
	l.albedo = vec3(0.0);
	l.nrm = vec2(0.0);
	l.rough = 0.0;
	l.height = 0.0;
	if (b.y > 0.02) add(l, layer(rock_albedo, rock_normal, rock_rough, p.xz, rock_m), b.y);
	if (b.x > 0.02) add(l, layer(rock_albedo, rock_normal, rock_rough, vec2(p.z, -p.y), rock_m), b.x);
	if (b.z > 0.02) add(l, layer(rock_albedo, rock_normal, rock_rough, vec2(p.x, -p.y), rock_m), b.z);
	return l;
}

// The map at a world point.
vec4 map_at(sampler2D m, vec2 xz) {
	vec2 uv = ((xz - map_origin) / map_spacing + 0.5) / map_size;
	return texture(m, uv);
}
float road_class(vec2 xz) {
	ivec2 ij = ivec2(round((xz - map_origin) / map_spacing));
	ij = clamp(ij, ivec2(0), ivec2(map_size) - 1);
	return texelFetch(map_a, ij, 0).b;
}

// A wheel rut's profile across it (0 at its middle's bottom ... 1 on the crown), churned along.
float rut(float d, float churn) {
	float w = rut_half * (0.8 + churn * 0.8);
	// The trench, and the dirt it pushed up either side (a berm half as high).
	float berm = exp(-pow((abs(d) - 1.9 * w) / (0.8 * w), 2.0)) * berm_h;
	return 1.0 - exp(-(d * d) / (w * w)) + berm;
}

// Prints in a lane: dents at random points in cells `cell` m across, kept where `keep` > the cell's
// die; returns how deep (0..1) at p.
// The road's height across it here (0 the land, -1 a rut's bottom, a berm's top above 0), by the
// map's across-offset `across` (m) and its class: lanes of ruts in a town street, one pair on a road,
// and how travelled it is (`travel`), the lanes' middles (`lane_mid`, the hooves') and a grass crown.
// A function of (xz, across) alone, so the parallax and the sun's shadow can ask it elsewhere (#962).
float road_profile(vec2 xz, float across, float cls, float half_w, out float lane_mid, out float travel, out float crown, out vec2 wheels) {
	wheels = vec2(0.0);
	lane_mid = 0.0;
	travel = 0.0;
	crown = 0.0;
	float churn = vnoise(xz * 1.7);
	float wander = (vnoise(xz * 0.045 + 11.0) - 0.5) * 2.0 * lane_wander;
	if (cls < 2.5) {
		// The town's streets: lanes each side of the middle (and a third down it on Main Street),
		// each two ruts; several sets so it's churned, not ruled.
		float lanes = cls < 1.5 ? street_lane : street_lane * 0.6;
		float rr = 1.0;
		for (int s = 0; s < 5; s++) {
			float fs = float(s);
			float off = s == 0 ? lanes : (s == 1 ? -lanes : (s == 2 ? 0.15 * lanes : (s == 3 ? 1.75 * lanes : -1.6 * lanes)));
			float depth = s < 2 ? 1.0 : (s == 2 ? 0.6 : 0.45);
			// Each set comes and goes along the street (wheels leave a line and join another).
			float there = smoothstep(0.25, 0.55, vnoise(xz * 0.035 + fs * 13.1));
			depth *= mix(0.35, 1.0, there);
			float wv = wander * (s >= 2 ? 1.6 : 1.0) + (vnoise(xz * 0.11 + fs * 7.0) - 0.5) * 0.6
				+ (vnoise(xz * 0.021 + fs * 3.3) - 0.5) * 1.4;
			float c = across - off - wv;
			float g = gauge * 0.5 + (vnoise(xz * 0.3 + fs) - 0.5) * 0.1;
			vec2 pair = (1.0 - vec2(rut(c - g, churn), rut(c + g, churn))) * depth;
			float cut = max(pair.x, pair.y);
			rr = min(rr, 1.0 - cut);
			// Keep the raised lips separately. Taking the lowest of five lanes
			// otherwise flattens every ridge back to the undisturbed surface.
			wheels = max(wheels, vec2(cut, -min(pair.x, pair.y)));
			lane_mid = max(lane_mid, (1.0 - smoothstep(0.25, 0.6, abs(c))) * depth);
			travel = max(travel, (1.0 - smoothstep(g + 0.2, g + 1.4, abs(c))) * depth);
		}
		// Churned between the ruts: clods and hollows where hooves and wheels have worked it.
		rr += (fbm(xz * 2.6) - 0.5) * 0.6 * travel + (fbm(xz * 0.9 + 4.0) - 0.5) * 1.2 * travel;
		return rr - 1.0;
	} else if (cls < 5.5) {
		// A wagon road, lane or track: one pair of ruts with a crown of grass between them.
		float c = across - wander * min(1.0, half_w * 0.25);
		float g = gauge * 0.5;
		float rr = min(rut(c - g, churn), rut(c + g, churn));
		float depth = cls < 3.5 ? 1.0 : (cls < 4.5 ? 0.8 : 0.6);
		lane_mid = 1.0 - smoothstep(0.2, 0.5, abs(c));
		travel = (1.0 - smoothstep(g + 0.25, g + 0.9, abs(c))) * depth;
		crown = (1.0 - smoothstep(0.15, 0.45, abs(c))) * (cls < 3.5 ? 0.35 : 0.8);
		return (rr - 1.0) * depth;
	}
	// A path: one trodden line.
	travel = 1.0 - smoothstep(0.15, 0.55, abs(across - wander * 0.3));
	return 0.0;
}

// Alternate left and right along a wandering line. Keep the mark inside
// its stride cell, with an open heel, shallow sole and a deeper iron rim.
float shoe_track(vec2 p, float seed, float px) {
	float step_id = floor(p.x / 0.66);
	vec2 die = hash22(vec2(step_id, seed));
	vec2 q = p - vec2((step_id + 0.35 + die.x * 0.3) * 0.66,
			(mod(step_id, 2.0) - 0.5) * 0.26 + (die.y - 0.5) * 0.15);
	q.y -= (vnoise(vec2(p.x * 0.32, seed)) - 0.5) * 0.8;
	q.y += q.x * (die.x - 0.5) * 0.8;
	q /= vec2(0.086, 0.074);
	float aa = 0.08 + px * 7.0;
	float rim = 1.0 - smoothstep(0.9 - aa, 0.9 + aa, length(q));
	float sole = smoothstep(0.56 - aa, 0.56 + aa, length(q + vec2(0.31, 0.0)));
	return rim * (0.23 + 0.77 * sole) * smoothstep(-0.79, -0.43, q.x)
			* smoothstep(0.08, 0.46, hash12(vec2(seed, step_id)));
}

float prints(vec2 p, float cell, float keep, float r) {
	vec2 c = floor(p / cell);
	float h = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 k = c + vec2(float(i), float(j));
			vec2 o = hash22(k);
			if (hash12(k + 91.3) > keep) continue;
			vec2 q = p - (k + o) * cell;
			// a hoof's oval, its long axis turned by the die
			float a = hash12(k + 7.1) * 6.2832;
			vec2 rq = vec2(cos(a) * q.x + sin(a) * q.y, -sin(a) * q.x + cos(a) * q.y);
			float e = length(rq / vec2(r, r * 1.25));
			// A hoof's wall cuts deep in a horseshoe; the frog in its middle less.
			float inner = length((rq - vec2(0.0, r * 0.35)) / vec2(r * 0.55, r * 0.7));
			h = max(h, (1.0 - smoothstep(0.6, 1.0, e)) * mix(0.35, 1.0, smoothstep(0.5, 1.0, inner)));
		}
	}
	return h;
}

// Blobs (manure) in cells `cell` m across, one in a cell with chance `chance`; .x cover, .y height.
vec2 blobs(vec2 p, float cell, float chance) {
	vec2 c = floor(p / cell);
	vec2 best = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 k = c + vec2(float(i), float(j));
			if (hash12(k + 13.7) > chance) continue;
			vec2 q = p - (k + hash22(k + 2.1)) * cell;
			float r = 0.08 + hash12(k + 5.5) * 0.14;
			float e = length(q) / r + (vnoise(p * 30.0) - 0.5) * 0.5;
			float cov = 1.0 - smoothstep(0.7, 1.0, e);
			best = max(best, vec2(cov, cov * (1.0 - e * e) * 0.04));
		}
	}
	return best;
}

// Straw strands: short bright lines in cells `cell` m across.
float straw(vec2 p, float cell, float chance) {
	vec2 c = floor(p / cell);
	float s = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 k = c + vec2(float(i), float(j));
			if (hash12(k + 41.0) > chance) continue;
			vec2 q = p - (k + hash22(k + 9.0)) * cell;
			float a = hash12(k + 3.0) * 3.1416;
			vec2 dir = vec2(cos(a), sin(a));
			float along = dot(q, dir);
			float across = abs(dot(q, vec2(-dir.y, dir.x)));
			float len = 0.05 + hash12(k + 4.0) * 0.07;
			s = max(s, (1.0 - smoothstep(0.0012, 0.003, across)) * (1.0 - smoothstep(len * 0.8, len, abs(along))));
		}
	}
	return s;
}

// Only the fine grid carries a nonzero weight. Reuse the same wheel
// paths as the fragment pass so shadows, ridges and damp hollows agree.
varying float road_mesh;
varying float shoulder_height;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	road_mesh = 0.0;
	shoulder_height = 0.0;
	if (occidental_relief && UV.x > 0.0) {
		vec2 p = world_pos.xz;
		vec4 map = textureLod(map_a, ((p - map_origin) / map_spacing + 0.5) / map_size, 0.0);
		float cls = road_class(p);
		if (cls > 0.5 && cls < 1.5) {
			float lane, busy, crown;
			vec2 wheels;
			float r = road_profile(p, map.r, cls, map.g, lane, busy, crown, wheels);
			float verge = smoothstep(3.4, 6.6, abs(p.y));
			float bank = fbm(p * vec2(1.8, 3.7));
			float grit = vnoise(p * 10.7);
			road_mesh = UV.x;
			shoulder_height = road_mesh * ((bank - 0.46) * 0.075 + (grit - 0.48) * 0.022
					+ smoothstep(0.50, 0.77, bank) * 0.032) * mix(0.33, 1.0, verge);
			float rut = r * (0.7 + vnoise(p * 0.6) * 0.6) + wheels.y * 0.42 * (1.0 - wheels.x);
			float dy = clamp(road_mesh * rut * rut_depth + shoulder_height, -0.045, 0.053);
			VERTEX.y += dy;
			world_pos.y += dy;
		}
	}
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 xz = world_pos.xz;
	vec3 n = normalize(world_nrm);
	float dist = length(world_pos - CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(detail_far * 0.5, detail_far, dist);
	// What one pixel covers of the ground (m, its longer side): a mark finer than this can't be drawn
	// without sparkling as the camera moves or the anti-aliasing jitters it, so each fades to its own
	// average as the pixel outgrows it (#1266, Sean: "the ground looks like it's moving"). Up close the
	// pixel is a few millimetres and every mark is drawn as before.
	vec2 fw = fwidth(xz);
	float px = max(fw.x, fw.y);
	vec4 ma = map_at(map_a, xz);
	vec4 mb = map_at(map_b, xz);
	float across = ma.r;
	float half_w = ma.g;
	float cls = road_class(xz);
	float water = ma.a;
	// Which way across the road is (world xz, unit): the across-offset's gradient from the map a
	// half metre either way (smooth; the screen's derivatives, constant over each 2x2 of pixels, drew
	// the trench's shadow as a zip, #962's first judge).
	vec2 across_dir = vec2(0.0);
	if (cls > 0.5) {
		vec2 gr = vec2(map_at(map_a, xz + vec2(0.5, 0.0)).r - map_at(map_a, xz - vec2(0.5, 0.0)).r,
			map_at(map_a, xz + vec2(0.0, 0.5)).r - map_at(map_a, xz - vec2(0.0, 0.5)).r);
		across_dir = dot(gr, gr) > 1e-4 ? normalize(gr) : vec2(0.0);
	}
	float road = 0.0;
	if (occidental_road) {
		// Feather into the unmodified valley along both arms of the crossroads.
		float main_st = (1.0 - smoothstep(20.0, 31.0, abs(xz.x - 15.0)))
				* (1.0 - smoothstep(6.5, 9.2, abs(xz.y)));
		float side_st = (1.0 - smoothstep(3.5, 6.0, abs(xz.x)))
				* (1.0 - smoothstep(9.0, 18.0, abs(xz.y + 10.0)));
		road = max(main_st, side_st);
	}
	float rut_scale = 0.7 + vnoise(xz * 0.6) * 0.6;
	// How many pixels across a rut is here: under a few, its walls' slope (a height read by the
	// screen's 2x2 derivatives) and the parallax alias into a zip along it (#962's judge), so both fade.
	float rut_fine = smoothstep(3.0, 9.0, rut_half / max(fwidth(across), 1e-4));
	rut_scale *= 1.0 + 0.24 * road;
	float pad = mb.r;
	float lot = mb.g;
	float rail = mb.b;
	float ford = mb.a;

	// Slow variation over the land: patches, a slope's rock, the bottoms near water.
	float macro = fbm(xz * 0.013);
	float patch = fbm(xz * 0.06 + 3.1);
	float slope = degrees(acos(clamp(n.y, -1.0, 1.0)));
	float w_rock = smoothstep(rock_from - 6.0 * patch, rock_full, slope);
	float wet = 1.0 - smoothstep(0.0, water_near, water);

	// The road here: inside it by its ragged edge (noise along it, wider roads more ragged).
	float on_road = 0.0;
	float travel = 0.0;
	float rut_h = 0.0;
	vec2 wheels = vec2(0.0);
	float lane_mid = 0.0;
	float gather = 0.0;
	float crown = 0.0;
	float rut_shade = 0.0;
	// Where the ground's textures are read: shifted by the ruts' depth as the eye sees it (parallax).
	vec2 txz = xz;
	if (cls > 0.5 && half_w > 0.1) {
		float rag = (vnoise(xz * 0.45) - 0.5) * (0.35 + half_w * 0.08) + (vnoise(xz * 2.3) - 0.5) * 0.25;
		float e = half_w + rag;
		float a = abs(across);
		on_road = 1.0 - smoothstep(e - 0.5, e + 0.35, a);
		rut_h = road_profile(xz, across, cls, half_w, lane_mid, travel, crown, wheels) * on_road;
		if (on_road > 0.02 && near > 0.0 && dot(across_dir, across_dir) > 0.25) {
			// Parallax occlusion along the road's across (the ruts run along it, #962): the eye's ray
			// stepped into the trench twice, so a rut's near wall hides its bottom and a berm stands up.
			vec3 v = normalize(CAMERA_POSITION_WORLD - world_pos);
			vec2 per_m = -v.xz / max(v.y, 0.18);
			vec2 shift = vec2(0.0);
			float lm;
			float tr;
			float cr;
			for (int k = 0; k < 2; k++) {
				float depth = -rut_h * rut_depth * rut_scale;
				shift = per_m * depth * near * rut_fine * (1.0 - road_mesh);
				rut_h = road_profile(xz + shift, across + dot(across_dir, shift), cls, half_w, lm, tr, cr, wheels) * on_road;
			}
			txz = xz + shift;
			// The sun's shadow in the trench: its height along the sun's way across the road.
			if (sun_dir.y > 0.03) {
				vec2 sh = normalize(sun_dir.xz + vec2(1e-4));
				float rise = sun_dir.y / max(length(sun_dir.xz), 1e-3);
				float h0 = rut_h * rut_depth;
				// Along the sun's way across the road only (the trench runs along it), so the profile
				// is asked at the same xz: its noise stays put and the shadow's edge is smooth.
				vec2 probe;
				float along = dot(sh, across_dir);
				for (int k = 1; k <= 4; k++) {
					float d = rut_half * 0.8 * float(k);
					float hk = road_profile(xz + shift, across + dot(across_dir, shift) + along * d, cls, half_w, lm, tr, cr, probe) * on_road * rut_depth;
					rut_shade = max(rut_shade, smoothstep(0.0, rut_depth * 0.35, hk - h0 - d * rise));
				}
				rut_shade *= near;
			}
		}
		if (cls < 1.5) {
			// The boardwalks' edge: dust and litter gathered against it.
			gather = smoothstep(walk_edge - 1.4, walk_edge - 0.1, a) * (1.0 - smoothstep(walk_edge + 0.2, walk_edge + 0.8, a));
		}
		travel *= on_road;
	}
	bool street = cls > 0.5 && cls < 2.5 && (on_road > 0.01 || lot > 0.5);

	// The layers' weights.
	float w_grass = clamp(grass_cover + (macro - 0.5) * 1.2 + wet * 0.6 - patch * 0.3, 0.0, 1.0);
	float w_dry = 1.0 - w_grass;
	float w_trail = 0.0;
	float w_dirt = 0.0;
	float w_mud = 0.0;
	// The town's lots, pads and the rail bed: trodden, stony, little grass.
	float worked = max(max(lot * 0.85, pad * 0.75), rail * 0.9);
	// A lot right by a town street carries the street's dirt up to the fronts; the rest of the lots
	// stony and trodden; pads and the rail bed bared dirt.
	float by_street = (cls > 0.5 && cls < 2.5) ? 1.0 - smoothstep(half_w + 2.0, half_w + 5.0, abs(across)) : 0.0;
	w_trail = lot * (0.5 + patch * 0.5) * (1.0 - by_street);
	w_dirt = max(max(pad * 0.75, rail * 0.9), lot * by_street);
	w_grass *= 1.0 - worked * 0.85;
	w_dry *= 1.0 - worked * 0.4;
	// On the roads: packed dirt where they're travelled, stony at the edges, grass on a crown.
	if (on_road > 0.0) {
		float packed = street ? 1.0 : clamp(travel * 1.3 + 0.15, 0.0, 1.0);
		w_dirt = max(w_dirt, on_road * packed * (1.0 - crown * 0.7));
		w_trail = max(w_trail, on_road * (1.0 - packed) * 0.8 + gather * 0.6);
		w_grass *= 1.0 - on_road * (1.0 - crown);
		w_dry *= 1.0 - on_road * 0.9;
	}
	// The sheltered north edge of the saloon walk. The fine dirt on the
	// approach stays packed, with coarser grit in pockets beside the steps.
	float verge = 0.0;
	float grit = 0.0;
	if (occidental_verge) {
		float edge = xz.y + walk_edge;
		verge = smoothstep(2.0, 6.0, xz.x) * (1.0 - smoothstep(19.5, 23.5, xz.x))
				* smoothstep(-4.0, -1.0, edge) * (1.0 - smoothstep(3.0, 6.5, edge));
		if (verge > 0.0) {
			float pockets = fbm(xz * 2.7);
			float worn = smoothstep(0.68, 1.35, abs(xz.x - 8.9) + (pockets - 0.5) * 0.6);
			grit = verge * worn * smoothstep(0.23, 0.7, pockets)
					* (1.0 - smoothstep(0.12, 2.6, abs(edge)));
			w_trail += grit * 1.8;
			w_dry += grit * 0.9;
		}
	}
	// The water's beds and banks, and a ford: cracked mud and stones.
	float bed = 1.0 - smoothstep(0.0, 3.0, water);
	w_mud = max(bed * 0.8, ford * 0.6);
	// Dried puddles in the streets' low spots (where the slow noise is lowest).
	float puddle = 0.0;
	if (street) {
		float pn = fbm(xz * 0.09 + 5.0);
		puddle = (1.0 - smoothstep(puddle_cover * 0.55, puddle_cover * 0.55 + 0.08, pn)) * on_road * (1.0 - gather);
		w_mud = max(w_mud, puddle * 0.85);
	}
	float sum = w_grass + w_dry + w_trail + w_dirt + w_mud + 1e-4;
	w_grass /= sum;
	w_dry /= sum;
	w_trail /= sum;
	w_dirt /= sum;
	w_mud /= sum;
	w_grass *= 1.0 - w_rock;
	w_dry *= 1.0 - w_rock;
	w_trail *= 1.0 - w_rock;
	w_dirt *= 1.0 - w_rock;
	w_mud *= 1.0 - w_rock;

	Layer g;
	g.albedo = vec3(0.0);
	g.nrm = vec2(0.0);
	g.rough = 0.0;
	g.height = 0.0;
	if (w_grass > 0.01) add(g, layer(grass_albedo, grass_normal, grass_rough, txz, grass_m), w_grass);
	if (w_dry > 0.01) add(g, layer(dry_albedo, dry_normal, dry_rough, txz, dry_m), w_dry);
	if (w_trail > 0.01) {
		Layer tl = layer(trail_albedo, trail_normal, trail_rough, txz, trail_m);
		tl.albedo *= trail_tint;
		add(g, tl, w_trail);
	}
	if (w_dirt > 0.01) {
		Layer dl = layer(dirt_albedo, dirt_normal, dirt_rough, txz, dirt_m);
		// A country road's dirt is the land's own, bared and dusty: lighter than the town's churned street.
		if (!(cls > 0.5 && cls < 1.5)) {
			dl.albedo *= vec3(1.42, 1.34, 1.24);
		}
		add(g, dl, w_dirt);
	}
	if (w_mud > 0.01) add(g, layer(mud_albedo, mud_normal, mud_rough, txz, mud_m), w_mud);
	if (w_rock > 0.01) {
		Layer r = rock_layer(world_pos, n);
		add(g, r, w_rock);
	}
	float wsum = w_grass + w_dry + w_trail + w_dirt + w_mud + w_rock;
	g.albedo /= max(wsum, 1e-3);
	g.nrm /= max(wsum, 1e-3);
	g.rough /= max(wsum, 1e-3);

	vec3 col = g.albedo;
	if (street) {
		col *= mix(vec3(1.0), street_tint, on_road);
	}
	float rough = g.rough;
	float h = 0.0;
	// Travelled: packed, darker, smoother (the town's streets; a country road's bare dirt is as light as
	// the land round it); ruts' bottoms darker still.
	float town_road = cls > 0.5 && cls < 1.5 ? 1.0 : 0.35;
	col *= mix(1.0, packed_dark, travel * 0.8 * town_road);
	rough = mix(rough, rough * 0.85, travel);
	h += rut_h * rut_depth * rut_scale * rut_fine;
	col *= mix(1.0, rut_dark, clamp(-rut_h, 0.0, 1.0) * mix(0.3, 1.0, town_road));
	// The trench's side away from the sun in its own shadow; a berm's top catching it, lighter and drier.
	col *= 1.0 - rut_shade * rut_shadow;
	col *= 1.0 + clamp(rut_h, 0.0, 1.0) * berm_light;
	// Hoof prints between the ruts, boot prints toward the walks.
	if (on_road > 0.05 && near > 0.0) {
		float hp = prints(xz, 0.38, hoof_density * 0.3 * lane_mid * on_road, 0.065);
		// (a print's wall is ~2.5 cm: its height, drawn as the normal's slope, only where a pixel is finer)
		float print_px = 1.0 - smoothstep(0.008, 0.025, px);
		h -= hp * hoof_depth * near * print_px;
		col *= 1.0 - hp * 0.12 * near;
		if (street) {
			float boots = smoothstep(walk_edge - 3.5, walk_edge - 0.6, abs(across)) * (cls < 1.5 ? 1.0 : 0.4);
			float bp = prints(xz * vec2(1.0, 1.0) + 31.0, 0.3, 0.35 * boots, 0.05);
			h -= bp * 0.008 * near * print_px;
			col *= 1.0 - bp * 0.08 * near;
		}
	}
	// Manure in the lanes and by the walks (where the horses stand), straw by the walks.
	if (street) {
		float chance = manure_density * 0.0004 * 4.0 * (lane_mid * 0.6 + gather * 1.8 + 0.1);
		vec2 mb2 = blobs(xz, 2.0, chance);
		// (its grain 2.5 cm across: its average where a pixel is wider)
		float grain = mix(vnoise(xz * 40.0), 0.5, smoothstep(0.008, 0.025, px));
		col = mix(col, vec3(0.16, 0.12, 0.07) * (0.8 + grain * 0.4), mb2.x * 0.9);
		h += mb2.y;
		rough = mix(rough, 0.75, mb2.x);
		if (near > 0.0) {
			// (a strand is 2-3 mm wide: drawn only while a pixel is about that fine; past it, too few
			// to tint the ground)
			float st = straw(xz, 0.18, straw_density * 0.0324 * (gather + mb2.x * 2.0 + 0.04)) * near
					* (1.0 - smoothstep(0.003, 0.008, px));
			col = mix(col, vec3(0.62, 0.52, 0.30), st * 0.85);
		}
		// Mottled: damp-dark and dusty-light patches a metre or two across, loose pale dust off the lanes.
		float mott = fbm(xz * 0.45 + 2.0);
		col *= 0.82 + mott * 0.36;
		float loose = smoothstep(0.4, 0.7, fbm(xz * 0.09 + 8.0)) * (1.0 - travel * 0.7);
		col = mix(col, col * vec3(1.32, 1.22, 1.08), loose * 0.75);
		// Dust kicked out of the lanes, streaked along them.
		float streak = smoothstep(0.55, 0.85, vnoise(vec2(xz.x * 0.08, across * 2.2) + 3.0)) * travel;
		col = mix(col, col * vec3(1.18, 1.12, 1.04), streak * 0.5);
		rough = mix(rough, 1.0, loose * 0.5);
		// Dust and litter gathered against the walks, darkest right at their edge (the shade under them).
		col *= 1.0 - gather * 0.18;
		float contact = 1.0 - smoothstep(0.0, 0.45, abs(abs(across) - walk_edge));
		col *= 1.0 - contact * 0.35 * (cls < 1.5 ? 1.0 : 0.0);
		// Dried puddle stains: a darker rim, a smoother middle.
		col *= 1.0 - puddle * 0.12;
		rough = mix(rough, rough * 0.8, puddle);
	}
	// Grassland (#962: it read as pale sand to the horizon): bunch grass in tufts with soil between,
	// the tufts' bases in their own shade and their tops pale straw; past the drawn grass, the tufts too
	// small to see apart, their average: a darker, olive-tan cover broken by the land's slow patches.
	float grassland = (w_grass + w_dry * 0.6) * (1.0 - on_road) * (1.0 - w_rock) * (1.0 - worked);
	float tuft_fine = vnoise(xz * 3.1) * 0.6 + vnoise(xz * 7.3 + 2.0) * 0.4;
	float tuft_px = fwidth(xz.x * 3.1) + fwidth(xz.y * 3.1);
	float tuft = mix(smoothstep(0.35, 0.75, tuft_fine), 0.5, smoothstep(0.3, 0.8, tuft_px));
	float bunch = smoothstep(0.3, 0.7, fbm(xz * 0.35 + 7.0));
	vec3 gcol = mix(grassland_a, grassland_b, tuft * 0.7 + patch * 0.3) * (0.85 + macro * 0.3);
	gcol *= 1.0 - grassland_tufts * (1.0 - tuft) * 0.35 * (1.0 - smoothstep(0.3, 0.8, tuft_px));
	float gmix = mix(grassland_near, grassland_far, smoothstep(12.0, 110.0, dist)) * (0.55 + bunch * 0.45);
	col = mix(col, gcol, grassland * gmix);
	// Wet ground near water: darker.
	col *= 1.0 - wet * 0.12;
	// The land's slow variation and the valley's grade.
	col *= 0.84 + macro * 0.32;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, grade_sat) * grade;
	if (verge > 0.0) {
		float value = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 dust = mix(vec3(value), col, 0.46) * vec3(1.07, 1.06, 1.06);
		col = mix(col, dust, verge) * (1.0 - 0.28 * grit);
	}
	if (road > 0.0) {
		// Blend cooler silt and warmer dry dust in broken patches. Preserve
		// the lighting, old boot marks and ruts in the underlying dirt.
		float wash = fbm(xz * vec2(0.52, 0.83) + 6.7);
		float clods = fbm(xz * vec2(3.2, 5.3));
		float dust = smoothstep(0.24, 0.75, wash * 0.66 + clods * 0.34);
		vec3 earth = mix(vec3(0.91, 0.71, 0.57), vec3(1.58, 1.16, 0.81), dust);
		// A second scale of the valley's rocky trail scan, strongest in pockets
		// of loose gravel out of the wheel beds.
		Tap chips = tap(xz, 2.35);
		float grains = dot(look_a(trail_albedo, chips).rgb, vec3(0.30, 0.50, 0.20));
		float loose = smoothstep(0.24, 0.69, clods + 0.14 * (wash - 0.5));
		wheels *= on_road;
		float wheel_bed = wheels.x * (0.66 + 0.65 * clods);
		float lip = wheels.y * loose * (1.0 - wheels.x);
		float grit_strength = (0.33 + loose * 0.65) * (1.0 - 0.68 * wheel_bed);
		float relief = clamp((grains - 0.24) * 4.6, -0.72, 1.0);
		vec3 soil = mix(vec3(dot(col, vec3(0.30, 0.55, 0.15))), col, 0.12) * earth;
		soil *= (1.0 + grit_strength * relief) * (1.0 - 0.49 * wheel_bed + 0.52 * lip);
		col = mix(col, soil, road);
		g.nrm += (look_n(trail_normal, chips).xy * 2.0 - 1.0) * road * grit_strength * near;
		h += road * lip * rut_depth * 0.58 * rut_fine;
		rough = mix(rough, 0.94 - 0.18 * wheel_bed, 0.6 * road);

		float fine = near * (1.0 - smoothstep(0.009, 0.038, px));
		if (fine > 0.0) {
			float tracks = max(shoe_track(xz + vec2(0.0, street_lane), 31.0, px),
					shoe_track(-xz + vec2(0.0, street_lane), 67.0, px));
			float tether = (1.0 - smoothstep(2.5, 4.6, abs(xz.x - 13.0)))
					* (1.0 - smoothstep(0.7, 1.8, abs(xz.y + 4.9)));
			float mark = max(tracks, prints(xz, 0.36, tether * 0.65, 0.08)) * fine * road * hoof_density;
			h -= mark * hoof_depth;
			col *= 1.0 - mark * 0.55;
		}
	}
	if (occidental_landscape) {
		// Faded ochre and straw on the approach to the gorge. Narrow the
		// town's ochre band to the wheel lanes as the country opens up.
		float outskirts = smoothstep(28.0, 114.0, xz.x) * (1.0 - smoothstep(180.0, 265.0, xz.x))
				* (1.0 - smoothstep(48.0, 93.0, abs(xz.y)));
		if (outskirts > 0.0) {
			float cover = fbm(xz * 0.21 + 21.0);
			float meadow = smoothstep(0.27, 0.68, cover * 0.76 + tuft_fine * 0.24);
			vec3 straw = mix(vec3(0.53, 0.48, 0.30), vec3(1.15, 0.91, 0.55), meadow);
			float silt = dot(col, vec3(0.30, 0.55, 0.15));
			vec3 dry = mix(straw, vec3(1.26, 0.96, 0.70), on_road);
			Tap fines = tap(xz, 3.2);
			float grain = dot(look_a(trail_albedo, fines).rgb, vec3(0.30, 0.50, 0.20));
			float grains = clamp(0.72 + 1.45 * grain, 0.70, 1.34);
			vec3 dust = (col * 0.20 + silt * dry * 0.80) * grains;
			col = mix(col, dust * (0.66 + 0.30 * cover), outskirts * (1.0 - w_rock));
			g.nrm += (look_n(trail_normal, fines).xy * 2.0 - 1.0) * near * outskirts * 0.55;
		}
	}
	if (occidental_patina && verge > 0.0) {
		// Runoff along the drip line and churned soil where the team stands.
		// Leave the boot path to the steps dry and compact.
		float lumps = fbm(xz * 3.4);
		float pools = fbm(xz * 1.08 + 17.2);
		float path = smoothstep(0.38, 1.09, abs(xz.x - 8.9) + 0.42 * (lumps - 0.5));
		float drip = 1.0 - smoothstep(0.12, 1.47, abs(xz.y + walk_edge) + 0.8 * (pools - 0.5));
		vec2 stable = (xz - vec2(13.4, -5.15)) / vec2(3.45, 1.42);
		float worn = 1.0 - smoothstep(0.48, 1.12, length(stable) + (lumps - 0.5) * 0.42);
		float soil = max(drip, worn) * path * verge;
		float dark = soil * smoothstep(0.18, 0.67, pools * 0.53 + lumps * 0.47);
		col *= mix(vec3(1.0), vec3(0.34, 0.28, 0.23), dark);
		rough = mix(rough, 0.64, dark);
		h += soil * (lumps - 0.5) * 0.021;
	}
	if (occidental_surface && road > 0.0 && near > 0.0) {
		// Where the cart wheels press the fines flat, dry clay shows through.
		// Off their line, broken crust and coarse gravel catch the grazing sun.
		float mask = road * near;
		float shoulder = smoothstep(2.8, 5.7, abs(xz.y));
		float bed_wear = clamp(wheels.x + 0.25 * travel, 0.0, 1.0);
		float bank = fbm(txz * vec2(0.88, 1.48) + vec2(1.6, 3.1));
		float coarse = smoothstep(0.28, 0.74, bank + 0.18 * shoulder - 0.27 * bed_wear);
		Layer stone = layer(dry_albedo, dry_normal, dry_rough, txz, 1.74);
		Layer clay = layer(mud_albedo, mud_normal, mud_rough, txz + vec2(3.1, 0.5), 1.42);
		// Both scans average around 0.20 linear. Modulate the underlying
		// soil so old prints, wheel beds and the patina pass still read.
		float chips = clamp((stone.height - 0.20) * 4.0, -0.58, 0.80);
		float flakes = clamp((clay.height - 0.20) * 7.8, -0.60, 0.58);
		float relief = mix(flakes, chips, coarse);
		float fine_mask = 1.0 - smoothstep(0.012, 0.055, px);
		float silt = smoothstep(0.25, 0.71, bank + 0.17 * relief);
		vec3 mineral = mix(vec3(0.68, 0.66, 0.66), vec3(1.16, 1.11, 1.03), silt);
		col *= mix(vec3(1.0), mineral * (1.0 + 0.91 * relief), mask);
		g.nrm += mask * mix(clay.nrm * 1.12, stone.nrm * 1.28, coarse);
		h += mask * fine_mask * (relief * 0.004 + (bank - 0.5) * 0.028);
		rough = mix(rough, clamp(mix(clay.rough, stone.rough, coarse) - 0.17 * bed_wear, 0.57, 0.97), 0.8 * mask);
	}
	if (road_mesh > 0.0) {
		// The fine rut profile already contributes its slope below. Only
		// add the coarse earth here, darkening the hollows between clods.
		h += shoulder_height * near;
		col *= 1.0 + clamp(shoulder_height * 8.0, -0.26, 0.21);
	}
	if (dug_tile) {
		float loose = clamp(COLOR.r * 4.0, 0.0, 1.0);
		col = mix(col, col * vec3(0.78, 0.72, 0.66), loose);
		rough = mix(rough, 1.0, loose);
	}

	// Rain on it (`try weather`, #1825; none at 0): soaked, the dirt goes dark and close, water stands in the ruts, the
	// prints and the low places and lies there smooth.
	float pool = 0.0;
	if (weather_wet > 0.0) {
		// (A rut holds it in stretches, not end to end: it drains where the street falls.)
		float low = fbm(xz * 0.35 + 4.0);
		float holds = smoothstep(0.38, 0.62, fbm(xz * 0.22 + 21.0));
		float lies = smoothstep(0.45, 0.8, clamp(-rut_h, 0.0, 1.0) * mix(0.15, 0.85, holds) + low * 0.7) * max(on_road, 0.25);
		pool = lies * smoothstep(0.35, 1.0, weather_wet) * (1.0 - w_rock);
		col *= mix(1.0, 0.44, weather_wet);
		col = mix(col, col * vec3(0.62, 0.6, 0.58), pool);
		// The film of water fills the scan's fine bumps (left sharp, each a wet glint, they sparkle and ring).
		g.nrm *= mix(1.0, 0.18, weather_wet);
		rough = mix(rough, 0.78, weather_wet);  // (mud: the shine's the standing water's, not all the ground's)
		rough = mix(rough, 0.12, pool);
	}
	ALBEDO = clamp(col, 0.0, 1.0);
	ROUGHNESS = clamp(rough, weather_wet > 0.0 ? 0.06 : 0.35, 1.0);
	SPECULAR = mix(0.3, mix(0.16, 0.5, pool), weather_wet);
	// The scans' normals laid on the ground's own (x east, the image's up north), fading with distance.
	vec2 tn = g.nrm * mix(0.35, 1.0, near);
	vec3 t = normalize(vec3(1.0, 0.0, 0.0) - n * n.x);
	vec3 b = normalize(cross(t, n));
	vec3 wn = normalize(n + t * tn.x - b * tn.y);
	vec3 vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	// And the ruts, prints and piles as a height, by the screen's derivatives (Mikkelsen 2010).
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhdx = dFdx(h);
	float dhdy = dFdy(h);
	vec3 r1 = cross(dpdy, vn);
	vec3 r2 = cross(vn, dpdx);
	float det = dot(dpdx, r1);
	if (abs(det) > 1e-12) {
		vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
		vn = normalize(abs(det) * vn - grad);
	}
	if (pool > 0.0) {
		vn = normalize(mix(vn, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), pool));
		// (Fresnel's share of the lit cloud over it: that cloud is a drawn thing, not in the sky's own reflection.)
		EMISSION = weather_flash * pool * (0.02 + 0.98 * pow(1.0 - clamp(dot(vn, VIEW), 0.0, 1.0), 5.0));
	}
	NORMAL = vn;
}
