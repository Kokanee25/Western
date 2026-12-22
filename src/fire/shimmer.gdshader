shader_type spatial;
// The air shaking over a fire near you (FireLook; only the nearest few, docs/briefs/flames.md): what's behind
// drawn back a little shifted, by a wobble that climbs. Drawn before the flames, so they stay sharp.
// In its transform: x (width, height, strength), y (seed); its origin the fire's foot.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, blend_mix;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float now = 0.0;
// The most it bends the view, as a share of the screen's height at a metre off.
uniform float bend = 0.007;

varying vec3 at;
varying flat vec2 much; // strength, seed
varying float eye_z;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 span = MODEL_MATRIX[0].xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - foot;
	vec3 right = normalize(vec3(to_eye.z, 0.0, -to_eye.x) + vec3(1e-5, 0.0, 0.0));
	at = vec3(VERTEX.x * span.x, (VERTEX.y + 0.5) * span.y, 0.0);
	vec4 v = VIEW_MATRIX * vec4(foot + right * at.x + vec3(0.0, at.y, 0.0), 1.0);
	much = vec2(span.z, MODEL_MATRIX[1].x);
	eye_z = v.z;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec2 edge = abs(UV - 0.5) * 2.0;
	float here = (1.0 - smoothstep(0.3, 1.0, edge.x)) * (1.0 - smoothstep(0.2, 1.0, 1.0 - UV.y)) * smoothstep(0.0, 0.15, 1.0 - UV.y) * much.x;
	vec2 p = vec2(at.x * 5.0, (at.y - now * 1.7) * 3.2) + much.y * 19.0;
	vec2 w = vec2(noise(p) + 0.5 * noise(p * 2.3), noise(p + vec2(5.2, 1.3)) + 0.5 * noise(p * 2.3 + 4.0)) - 0.75;
	vec2 shift = w * bend * here / max(-eye_z * 0.35, 0.6);
	shift.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	// Not from something in front of it.
	float d = texture(depth_tex, SCREEN_UV + shift).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4((SCREEN_UV + shift) * 2.0 - 1.0, d, 1.0);
	shift *= step(v.z / v.w, eye_z);
	ALBEDO = textureLod(screen_tex, SCREEN_UV + shift, 0.0).rgb;
	ALPHA = clamp(here * 4.0, 0.0, 1.0);
}
