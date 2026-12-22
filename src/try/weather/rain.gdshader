shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;

// A drop as the eye takes it: a streak as long as it falls in a thirtieth of a second, clear, so it's seen only by the
// light it passes on (a lamp behind it, the flash, the day's grey): lit from any side, brightest against its light.

uniform float seen = 0.35;
// A streak thinner than a pixel is drawn a pixel wide and as much fainter, so it doesn't break into dots.
uniform float width = 0.009;
// Many drops on one card, for the rain farther off (0: a single streak): how many across.
uniform float drops = 0.0;
uniform vec2 near_far = vec2(0.9, 2.6);

varying flat float v_faint;
varying flat float v_seed;
varying float v_d;

void vertex() {
	vec4 mid = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	v_d = length(mid.xyz);
	float one = v_d * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float grow = max(one * 1.3 / width, 1.0);
	v_faint = drops > 0.5 ? 1.0 : 1.0 / grow;
	VERTEX.x *= drops > 0.5 ? 1.0 : grow;
	v_seed = fract(float(INSTANCE_ID) * 0.61803);
}

float rand(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	float shape;
	if (drops > 0.5) {
		float x = UV.x * drops;
		float n = floor(x) + v_seed * 531.0;
		float l = 0.035 + 0.03 * rand(n + 3.0);
		float row = UV.y * 4.0 + rand(n);
		float y = fract(row) / 4.0;
		// (a streak wider than its gap to the next is a grey card: its light's kept, its edges let go)
		float w = clamp(fwidth(x) * 0.7, 0.06, 0.5);
		float gx = abs(fract(x) - 0.2 - 0.6 * rand(n + 7.0));
		// (each its own chance to be there, so the cards show no rows; their edges let go wide, so no card shows)
		shape = step(rand(n + floor(row) * 17.0), 0.5) * smoothstep(w, 0.0, gx) * (0.11 / w) * smoothstep(0.0, l * 0.3, y) * smoothstep(l, l * 0.6, y);
		shape *= smoothstep(0.0, 0.4, UV.x) * smoothstep(1.0, 0.6, UV.x) * smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.6, UV.y);
	} else {
		shape = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.6, UV.y);
	}
	// (A drop bends nearly the whole sky into the eye, so it's about as bright as the sky: Garg & Nayar 2007.)
	ALBEDO = vec3(0.90, 0.94, 0.97);
	ALPHA = seen * shape * v_faint * smoothstep(near_far.x, near_far.y, v_d) * COLOR.a;
	ROUGHNESS = 1.0;
}

void light() {
	// Water passes light on whichever side it comes from, most of it forward.
	float through = max(dot(LIGHT, -VIEW), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.22 + 0.9 * pow(through, 6.0)) / PI;
}
