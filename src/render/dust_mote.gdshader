// A mote of dust (#1576; SunShafts' particles). Lit only by the sun's own (shadowed) light, never the
// ambient or the rooms' fill lights: it shows in a shaft and goes dark as it drifts out. Scattered
// forward as the shaft's air is (Henyey and Greenstein 1941). A camera-facing dot, never smaller than
// `min_px` pixels (its light spread over what it covers, so a far mote fades instead of flickering in
// and out of the raster).
// #1669: each mote knows its own shaft (its box's index in the particle's colour, the box's map into
// its unit cube in `boxes`) and fades as it leaves it, whatever the shadow map lets through indoors.
// Motes vary: a few big soft ones, a spread of glints, and near the eye out of focus (a wider, dimmer
// disc: its light kept, spread over the disc).
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, ambient_light_disabled, specular_disabled, fog_disabled;

uniform float gain = 0.6;
uniform float lamp_share = 0.0;
uniform float phase_g = 0.55;
uniform float phase_share = 0.7;
uniform float min_px = 1.4;
// A mote's size (metres) at scale 1: the quad is a unit one (round 1 drew a quad `mote_size` across but
// took the particle's scale, ~1, for metres, so `min_px` never acted and every mote was the same dot).
uniform float mote_size = 0.0035;
uniform float big_share = 0.06;
uniform float big = 3.5;
uniform float glint = 0.6;
uniform float focus = 1.6;
uniform float blur = 0.004;
uniform float edge = 0.03;
// A box a column: rows 0-2 the map into its unit cube, row 3 its sizes (SunShafts.box_maps).
uniform sampler2D boxes : filter_nearest, repeat_disable;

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
	vec3 centre = MODEL_MATRIX[3].xyz;
	uint id = uint(INSTANCE_ID);
	float h0 = hash11(id * 3u + 1u);
	float h1 = hash11(id * 3u + 2u);
	float size = length(MODEL_MATRIX[0].xyz) * mote_size * (h0 < big_share ? big : 1.0);
	vec4 view_c = VIEW_MATRIX * vec4(centre, 1.0);
	float depth = max(-view_c.z, 0.01);
	// One pixel's size there (metres), and the blur disc of a mote nearer than the focus.
	float px = 2.0 * depth / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float coc = blur * max(focus - depth, 0.0) / max(depth, 0.05);
	float drawn = max(max(size, px * min_px), coc);
	float life = INSTANCE_CUSTOM.y;
	glow = (size * size) / (drawn * drawn) * smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.82, 1.0, life));
	glow *= 1.0 + glint * (2.0 * h1 - 1.0);
	// In its own box (a soft `edge` in metres on each side).
	int k = int(round(COLOR.r * 255.0)) + 256 * int(round(COLOR.g * 255.0));
	vec4 r0 = texelFetch(boxes, ivec2(k, 0), 0);
	vec4 r1 = texelFetch(boxes, ivec2(k, 1), 0);
	vec4 r2 = texelFetch(boxes, ivec2(k, 2), 0);
	vec3 sz = max(texelFetch(boxes, ivec2(k, 3), 0).xyz, vec3(1e-3));
	vec3 u = vec3(dot(r0.xyz, centre) + r0.w, dot(r1.xyz, centre) + r1.w, dot(r2.xyz, centre) + r2.w);
	vec3 m = min(u, 1.0 - u) * sz;
	vec3 inside = smoothstep(vec3(-0.25 * edge), vec3(edge), m);
	glow *= inside.x * inside.y * inside.z;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * drawn, INV_VIEW_MATRIX[1] * drawn, INV_VIEW_MATRIX[2] * drawn, vec4(centre, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float dot_ = 1.0 - smoothstep(0.35, 1.0, r);
	ALBEDO = vec3(glow * dot_);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void light() {
	// Scattered toward the eye: the light's way (-LIGHT) against the way back to the camera (VIEW).
	float c = dot(-LIGHT, VIEW);
	float g = phase_g;
	float hg = (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * c, 1e-4), 1.5);
	float phase = mix(1.0, hg, phase_share);
	float share = LIGHT_IS_DIRECTIONAL ? 1.0 : lamp_share;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * phase * gain * share;
}
