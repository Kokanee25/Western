shader_type spatial;
// A street window's pane (#2305, art's; StreetGlass, a spec's `materials.glass.look` "street"): the town's pane
// (src/structures/window_glass.gdshader: the faint green film, the dust in its corners and along its bottom) seen
// as old glass is from a street. Three things more:
// - It is cylinder glass (blown as a cylinder, slit and flattened; all window glass before the 1900s' drawn sheet):
//   never flat. Ripples a finger apart run one way down the sheet, over a slow bow, so what it mirrors bends and
//   breaks as you walk past. By the normal only: the pane, its hole and what a ball hits are as they were.
// - It mirrors the street: a pane is off the building's indoor light (Layers.VIS_GLASS, out of the interior probes'
//   `reflection_mask`), so its sheen is the sky's and the far land's, not the dim room's. Faint face on (two faces
//   of glass give back 8%), a mirror at a glancing angle (Schlick's Fresnel), and what stands behind it dims as
//   the mirror takes over.
// - Its sheen isn't thinned by how clear it is (blend_premul_alpha: the film and dust cover by `PREMUL_ALPHA_FACTOR`,
//   the mirror lies over both), as a real pane's isn't.
render_mode blend_premul_alpha, depth_draw_opaque, cull_back;

uniform vec3 half_size = vec3(0.3, 0.4, 0.002);
uniform vec3 tint : source_color = vec3(0.55, 0.65, 0.60);
uniform float clear_alpha = 0.06;
uniform vec3 dust : source_color = vec3(0.60, 0.55, 0.46);
// How much dust: the film over all, in the corners and edges, along the bottom.
uniform float film = 0.06;
uniform float edges = 0.45;
uniform float bottom = 0.35;
// How far in from an edge the dust reaches (metres).
uniform float reach = 0.05;
// The ripple's slope (the normal's tilt at its steepest, about a degree and a half: old sheet glass).
uniform float wave = 0.03;
// The mirror's strength (1: glass's own).
uniform float mirror = 0.8;

varying vec3 v_local;
varying vec2 v_off;

void vertex() {
	v_local = VERTEX;
	// Each pane its own sheet: its place in the world moves its ripples.
	v_off = fract(MODEL_MATRIX[3].xy * vec2(1.71, 0.83) + MODEL_MATRIX[3].z * 0.71) * 17.0;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// The pane's plane: its two longer axes (y is always up; across is x or z, whichever is wider).
	bool along_x = half_size.x > half_size.z;
	float across = along_x ? v_local.x : v_local.z;
	float half_a = along_x ? half_size.x : half_size.z;
	float ex = half_a - abs(across);
	float ey = half_size.y - abs(v_local.y);
	float eb = v_local.y + half_size.y;
	// Dust in from the edges, most in the corners (where two edges' dust meet), more at the bottom.
	float de = exp(-ex / reach) + exp(-ey / reach);
	float db = exp(-eb / (reach * 1.6));
	vec2 p = vec2(across, v_local.y);
	float mottle = 0.55 + 0.9 * noise(p * 23.0) * noise(p * 5.0 + 3.1);
	float d = clamp((film + edges * de + bottom * db) * mottle, 0.0, 0.9);
	float dusty = clamp(d * 1.4, 0.0, 1.0);
	// The sheet's ripples (down the pane, ~3 cm apart) over its bow, as a slope across and a lesser one up.
	vec2 q = p + v_off;
	vec2 bend = vec2(noise(q * vec2(34.0, 2.3)) - 0.5 + 0.7 * (noise(q * vec2(4.1, 6.7) + 5.3) - 0.5),
			0.6 * (noise(q * vec2(3.3, 5.1) + 1.7) - 0.5));
	vec3 across_dir = along_x ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 slope = (VIEW_MATRIX * MODEL_MATRIX * vec4(across_dir * bend.x + vec3(0.0, bend.y, 0.0), 0.0)).xyz;
	NORMAL = normalize(NORMAL + slope * wave * 2.0);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = (0.08 + 0.92 * pow(1.0 - ndv, 5.0)) * mirror * (1.0 - 0.7 * dusty);
	float cover = clamp(clear_alpha + d, 0.0, 0.92);
	ALBEDO = mix(tint, dust, clamp(d * 1.6, 0.0, 1.0));
	ROUGHNESS = mix(0.05, 0.85, dusty);
	SPECULAR = mix(0.7, 0.3, dusty);
	METALLIC = 0.0;
	ALPHA = 1.0 - (1.0 - cover) * (1.0 - clamp(fres, 0.0, 1.0));
	PREMUL_ALPHA_FACTOR = cover;
}
