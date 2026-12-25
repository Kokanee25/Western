shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform sampler2D support : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 here;
void vertex() {
	here = VERTEX;
}
void fragment() {
	// A lamp cannot cast the hard shadow of its own reservoir in the game.
	// Retain the short contact penumbra only on a surface under the foot.
	float depth = textureLod(support, SCREEN_UV, 0.0).r;
	vec4 point = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.0-1.0, depth, 1.0);
	float gap = abs(point.z / point.w - VERTEX.z);
	float near = 1.0 - smoothstep(0.002,0.013,gap);
	float weight = 1.0 - smoothstep(0.063,0.094,length(here.xz));
	ALBEDO = vec3(0.004,0.0018,0.0009);
	ALPHA = near*weight*0.83;
}
