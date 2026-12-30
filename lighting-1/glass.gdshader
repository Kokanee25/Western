shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D packed_bay : filter_linear, repeat_disable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform sampler2D room : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 plane;
uniform vec3 center;
uniform vec2 span;
uniform vec2 tile;
uniform float daylight;
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}

// The four linear glass maps occupy the blue channel below the timber normals.
float glass_map(vec2 xy, float row) {
	return texture(packed_bay, vec2(xy.x, 5376.0 + xy.y + 672.0 * row) / vec2(832.0, 8064.0)).b;
}

void fragment() {
	if (face.z < 0.8) discard;
	vec2 xy = tile + vec2(1.5) + clamp(vec2(0.5) + vec2(1.0, -1.0) * (world.xy - center.xy) / span, 0.0, 1.0) * vec2(413.0, 333.0);
	vec2 slope = (vec2(glass_map(xy, 0.0), glass_map(xy, 1.0)) - 0.5) * 0.014;
	float dust = glass_map(xy, 2.0);
	float edge = glass_map(xy, 3.0);
	vec3 ray = CAMERA_POSITION_WORLD - world;
	float cosine = clamp(dot(normalize(vec3(slope, 1.0)), normalize(ray)), 0.0, 1.0);
	float fresnel = 0.078 + 0.922 * pow(1.0 - cosine, 5.0);
	// Project the two offset sashes back onto their common mirror plane.
	vec2 spot = world.xy - ray.xy * (world.z - plane.z) / max(0.01, ray.z);
	vec2 uv = vec2(0.5) - (spot - plane.xy) / vec2(4.088, 2.92) - slope * vec2(2.1, 2.95);
	vec3 reflected = texture(mirror, uv).rgb * 4.0;
	vec3 through = textureLod(room, SCREEN_UV + vec2(-1.0, 1.0) * slope * 0.034, 0.4 + dust * 2.2).rgb;
	vec3 transmitted = through * vec3(0.51, 0.61, 0.58) * (1.0 - fresnel) * (1.0 - 0.54 * dust);
	vec3 film = vec3(0.17, 0.161, 0.137) * dust * daylight;
	ALBEDO = (transmitted + reflected * fresnel * (1.0 - 0.39 * dust) + film) * edge;
	ALPHA = 1.0;
}
