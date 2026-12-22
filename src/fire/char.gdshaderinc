// The char's look (docs/briefs/flames.md, #2166), shared by char_overlay.gdshader (a member drawn on its own)
// and char_batch.gdshader (members drawn in their structure's batch, #434). Wood scorches brown, then
// blackens, the char creeping over a board in patches streaked along its grain; charred deep it has shrunk
// and cracked into blocks. Where it still burns, the edge the char is taking glows and embers breathe in the
// cracks, brighter and dimmer as the draught takes them. From char_map.png (tools/textures/char_map.py), in
// the member's own UVs (metres, the grain along U), so it sticks to the timber as it falls.

// (the game's own: project.godot's shader globals, so no material has to set it)
global uniform sampler2D fire_char_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float texels_per_meter = 32.0; // (Structure still sets it: the old drawn wood's)
const vec3 CHAR_BROWN = vec3(0.22, 0.12, 0.06);
const vec3 CHAR_BLACK = vec3(0.04, 0.032, 0.03);
// How bright a glowing crack is at its hottest (the flames' own light units: FireLookTuning.flame_energy's).
uniform float ember_light = 5.0;

// The overlay's depth a little nearer the eye, along its own line of sight, so it moves nowhere on the screen: a
// scanned board bows, cups and lifts its corners by up to a centimetre in its vertex shader (scan_wood.gdshader)
// and this mesh doesn't, so the char fell behind the wood in stripes.
const float CHAR_NEARER = 0.014;

vec4 char_position(mat4 projection, vec3 view) {
	return projection * vec4(view * (1.0 - min(CHAR_NEARER / max(length(view), 0.001), 0.5)), 1.0);
}

// `char_amount` 0 sound .. 1 charred through; `glow` how hot its burning front is (0 out).
void char_look(vec2 uv, float char_amount, float glow, float time, out vec3 albedo, out vec3 emission, out float alpha) {
	vec3 near = texture(fire_char_map, uv / 0.64).rgb; // cracks, lead, shade
	float broad = texture(fire_char_map, uv / 2.9 + vec2(0.37, 0.11)).g;
	float lead = clamp(broad * 0.7 + near.g * 0.3, 0.0, 1.0);
	// 0 sound, 1 charred through: the char reaches the places with the highest lead first (RoomLight's
	// charred_albedo works the same sum).
	float depth = clamp((char_amount * 1.3 - (1.0 - lead)) * 2.2, 0.0, 1.0);
	float deep = smoothstep(0.55, 1.0, depth);
	vec3 burnt = mix(CHAR_BROWN, CHAR_BLACK, smoothstep(0.1, 0.7, depth));
	// Each block its own black, a little ash on some; the cracks darker still.
	burnt *= mix(1.0, 0.55 + 0.9 * near.b, deep);
	burnt = mix(burnt, vec3(0.2, 0.19, 0.18), deep * smoothstep(0.78, 1.0, near.b) * 0.5 * (1.0 - glow));
	burnt *= 1.0 - 0.75 * near.r * deep;
	albedo = burnt;
	alpha = smoothstep(0.0, 0.55, depth);
	emission = vec3(0.0);
	if (glow > 0.0) {
		// The draught: slow patches of brighter and duller, each place in its own time.
		float draught = texture(fire_char_map, uv / 1.7 + vec2(time * 0.021, time * -0.013)).g;
		float breath = 0.35 + 1.1 * smoothstep(0.25, 0.85, draught) * (0.8 + 0.2 * sin(time * 2.1 + lead * 40.0));
		float front = smoothstep(0.02, 0.14, depth) * (1.0 - smoothstep(0.16, 0.5, depth)) * (0.35 + 0.65 * near.g);
		float cracks = near.r * near.r * deep;
		float hot = max(front * 0.55, cracks) * breath * glow;
		// Dull red to orange-yellow as it's hotter.
		emission = mix(vec3(1.0, 0.07, 0.004), vec3(1.0, 0.34, 0.06), clamp(hot * 1.3, 0.0, 1.0)) * hot * ember_light;
	}
}
