shader_type spatial;
// A lamp's glass chimney, as the saloon painting draws it: lit, clear glass glowing gold from the
// flame inside, near-white over the flame, its edges catching the light (smooth since 2026-10-17,
// painted illustration: it was drawn in squares, the critic's "frosted beige blob"); unlit, it's
// faint clear glass. Lit, it takes no light (its glow is its own, EMISSION: lit by a flame a few centimetres
// inside it, shaded glass burns white); out, it's glass in the room's light (#2163: unshaded, an unlit chimney
// showed pale grey in a dark room, the one thing lit in a shuttered showroom).
// `glow` is the material's: a lit lamp's chimney wears its material's lit twin (PropModels.chimney_lit,
// set by OilLamp; not an instance uniform: each one took 16 slots of a 4,096 buffer, #1260). No fog on it: the room's haze, lit by a flame
// centimetres away, laid cream over the whole glass (the halo shows on what's behind it). Round the
// flame it's drawn well over white (`bloom`), so the glow pass gives it the painting's halo.
render_mode cull_disabled, depth_draw_never, fog_disabled;

#include "res://src/render/aces.gdshaderinc"

uniform float glow = 0.0;
// The flame's height in the lamp's own space.
uniform float flame_y = 0.205;
// How much the glass's edges (where it turns away from the eye) catch the light.
uniform float rim = 0.6;
// How far over display white the glass goes round the flame (scene-linear): the one thing in the
// room that blooms (the environment's glow threshold sits above every lit surface).
uniform float bloom = 3.0;

varying vec3 local_pos;
varying vec3 local_eye;

void vertex() {
	local_pos = VERTEX;
	local_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 p = local_pos;
	float y = p.y;
	// How near the flame: hot over it, cooling up the chimney and quickly below.
	float heat = y > flame_y ? exp(-(y - flame_y) * 26.0) : exp(-(flame_y - y) * 40.0);
	// The flame seen through the glass: how close the line of sight through this square passes
	// to the flame's middle (a teardrop, taller than it's wide).
	vec3 dir = normalize(p - local_eye);
	vec3 f = vec3(0.0, flame_y + 0.015, 0.0);
	vec3 off = (local_eye + dir * dot(f - local_eye, dir)) - f;
	float flame = exp(-(off.x * off.x + off.z * off.z) / (0.016 * 0.016) - off.y * off.y / (0.03 * 0.03));
	// The glass's edge: where it turns away from the eye it's seen through more glass and
	// catches the light (the painting's bright outline round the chimney).
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	// The painting's colours as they show on screen, turned back through the tonemap so they land
	// as painted (a bright orange through ACES comes out cream). Clear glass glowing gold round
	// the flame and on its outline, near-white only over the flame itself (round 3 of the light
	// pass, 2026-10-27: the whole chimney was drawn near-white and nearly opaque, the critic's
	// "milky white tube"; clear all over, it read as a bare flame with no glass).
	vec3 sheen = mix(vec3(0.92, 0.62, 0.26), vec3(1.0, 0.84, 0.5), heat);
	vec3 shown = mix(sheen, vec3(1.0, 0.96, 0.82), clamp(flame * 1.6, 0.0, 1.0));
	vec3 lit = aces_inverse(from_srgb(clamp(shown, 0.0, 1.0)));
	// The flame's core goes well over white (the halo), the glass round it and its outline a little.
	lit *= 1.0 + bloom * clamp(flame * 1.2 + heat * 0.2 + edge * rim * 0.3, 0.0, 1.0);
	vec3 clear = aces_inverse(from_srgb(vec3(0.5, 0.52, 0.5)));
	ALBEDO = clear * (1.0 - glow);
	EMISSION = lit * glow;
	// (No highlight on a lit one: the flame's own light would burn it white. Out, the window's on the glass.)
	SPECULAR = 0.5 * (1.0 - glow);
	ROUGHNESS = 0.12;
	// Clear glass: the room shows through away from the flame and its glow; the outline and the
	// flame's light on the glass read.
	float lit_alpha = 0.14 + 0.45 * heat + 0.85 * flame + rim * edge * 1.1;
	ALPHA = mix(0.16 + 0.3 * edge, clamp(lit_alpha, 0.0, 1.0), glow);
}
