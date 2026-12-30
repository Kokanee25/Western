shader_type spatial;
// The valley's trees' foliage (#2301; ValleyTrees): sprays of cottonwood leaf or pine needles on cards
// (tools/textures/leaf_sprays.py). A card's light is the crown's: its normal runs out from the
// crown's middle, so the lit side reads as one mass with sky through it, and the leaves glow with the sun behind them.
// COLOR: r how open to the sky the card is (0 deep in the crown, 1 at its rim), g its place in the gust, b how far it
// sways, as a share of `sway_m`. The MultiMesh's instance custom data is a tint and a seed, as foliage.gdshader's.
render_mode cull_disabled;

uniform sampler2D sprays : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.42;
uniform float sheet_px = 1024.0;
uniform vec3 deep = vec3(0.55, 0.62, 0.58);
uniform vec3 open = vec3(1.0, 0.98, 0.90);
uniform float through = 0.95;
// The wind: metres at a card's tip, and how fast a gust comes and goes (radians a second).
uniform float sway_m = 0.07;
uniform float gust = 1.3;

varying vec3 tint;

void vertex() {
	tint = INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.g + INSTANCE_CUSTOM.b > 0.01 ? INSTANCE_CUSTOM.rgb : vec3(1.0);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * gust;
	// One gust down the valley, and each card's own flutter on it.
	float wind = 0.6 + 0.4 * sin(t * 0.37 - at.x * 0.06 + at.z * 0.03);
	float flutter = sin(t * 3.7 + COLOR.g * 6.2832) * 0.35 + sin(t - at.x * 0.4 + at.z * 0.3);
	VERTEX += vec3(1.0, -0.15, 0.4) * flutter * wind * COLOR.b * sway_m;
}

void fragment() {
	// A card seen on its edge is a streak, not leaves: left out.
	vec3 face = cross(dFdx(VERTEX), dFdy(VERTEX));
	if (abs(dot(normalize(face), VIEW)) < 0.17) {
		discard;
	}
	vec4 s = texture(sprays, UV);
	// Leaves smaller than a pixel would thin out of the mips: their cover kept.
	vec2 dx = dFdx(UV) * sheet_px;
	vec2 dy = dFdy(UV) * sheet_px;
	float mip = max(0.0, 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-6)));
	if (s.a * (1.0 + mip * 0.22) < cut) {
		discard;
	}
	vec3 c = s.rgb * tint * mix(deep, open, COLOR.r);
	ALBEDO = c;
	// (a leaf's shine taken small: a card's flat sheen paled the whole sunlit side)
	ROUGHNESS = 0.9;
	SPECULAR = 0.08;
	BACKLIGHT = c * vec3(1.05, 1.1, 0.55) * through;
	// (both faces lit by the crown's own normal)
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
