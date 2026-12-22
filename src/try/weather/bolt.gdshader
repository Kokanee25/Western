shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// A stroke's channel (#1825): the bolt itself, a thing in the world with the land and the roofs in front of it. Past
// the far plane it's set at it (behind the far land's painted ranges, before the clouds). `light` is its brightness
// now; the shell's edge falls off to a glow. UV.x across, 0..1.

uniform vec3 light = vec3(0.0);

void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (POSITION.z < POSITION.w * 2e-6) {
		POSITION.z = POSITION.w * 2e-6;
	}
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float core = smoothstep(0.55, 0.2, x);
	float glow = pow(1.0 - x, 2.0) * 0.16;
	ALBEDO = light * (core + glow) * COLOR.r;
	ALPHA = 1.0;
}
