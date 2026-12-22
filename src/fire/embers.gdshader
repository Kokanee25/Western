shader_type spatial;
// The embers off every fire, one batch (FireLook, docs/briefs/flames.md): each a spark carried up out of the
// flames, wandering in the draught, streaked along its way, cooling from yellow to a dull red, gone. All of
// it worked out here from its own number and the fire's clock; nothing moves them but the time.
// In its transform: x (spread, rise, life), y (seed, size, share showing), its origin the fire's foot.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, blend_add;

uniform float now = 0.0;
uniform vec3 wind = vec3(0.3, 0.0, 0.0);
uniform float energy = 10.0;

varying flat vec3 glow;

float hash(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

vec3 spot(vec3 foot, vec3 span, float seed, float age) {
	float life = span.z;
	vec2 from = vec2(hash(seed) - 0.5, hash(seed + 1.0) - 0.5);
	from *= span.x * (0.25 + 1.5 * dot(from, from) + 0.6 * age); // most off the hot heart of it, spreading as they climb
	float up = span.y * (1.0 - pow(1.0 - age, 1.5)) * (0.2 + 1.0 * hash(seed + 2.0) * hash(seed + 7.0));
	float t = age * life;
	vec3 wander = vec3(sin(t * 2.3 + seed * 31.0) + 0.5 * sin(t * 5.1 + seed * 17.0), 0.6 * sin(t * 3.1 + seed * 11.0), cos(t * 1.9 + seed * 23.0) + 0.5 * cos(t * 4.3 + seed * 7.0));
	return foot + vec3(from.x, 0.2 + up, from.y) + wander * 0.16 * (0.3 + 1.6 * age) * (0.5 + span.x * 0.4) + wind * t * (0.3 + 0.9 * age);
}

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 span = MODEL_MATRIX[0].xyz;
	float seed = MODEL_MATRIX[1].x;
	float life = span.z * (0.6 + 0.8 * hash(seed + 4.0));
	float turn = now / life + hash(seed + 6.0);
	float age = fract(turn);
	float s = seed + floor(turn) * 1.618;
	vec3 at = spot(foot, span, s, age);
	vec3 next = spot(foot, span, s, min(age + 0.045 / life, 1.0)); // a film's shutter
	vec3 way = next - at;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float far = length(to_eye);
	float r = MODEL_MATRIX[1].y * (0.5 + hash(s + 3.0)) * (1.0 - 0.6 * age);
	// Never thinner than about a pixel: far ones dim instead of twinkling.
	float least = far * 0.0011;
	float drawn = max(r, least);
	vec3 along = normalize(way + vec3(0.0, 1e-5, 0.0));
	vec3 across = normalize(cross(along, to_eye));
	vec3 p = at + across * VERTEX.x * 2.0 * drawn + along * VERTEX.y * (2.0 * drawn + length(way));
	float flick = 0.65 + 0.35 * sin(now * (9.0 + 8.0 * hash(s)) + s * 50.0);
	vec3 c = mix(vec3(1.0, 0.45, 0.12), vec3(0.8, 0.08, 0.01), smoothstep(0.1, 0.9, age));
	float out_ = smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.65, 1.0, age));
	glow = c * energy * flick * out_ * step(hash(s + 9.0), MODEL_MATRIX[1].z) * min(r * r / (drawn * drawn) + 0.05, 1.0);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = glow * (1.0 - smoothstep(0.35, 1.0, d));
	ALPHA = 1.0;
}
