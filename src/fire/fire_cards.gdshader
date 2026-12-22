shader_type spatial;
// Every fire and its smoke, drawn as one batch of cards (FireLook, docs/briefs/flames.md, #2166): flames
// from the flipbooks baked off our own Mantaflow fires (tools/blender/fire/), smoke as billows of the same
// making, lit from six sides. The cards come sorted far to near, so one draw does for a street alight.
//
// A flame is light, not paint: its card adds what the sheet says it gives off, a black body's colour at the
// sheet's heat, and takes away only what its soot covers (premultiplied blending), through the game's own
// exposure and tone curve: its thick low middle goes to pale yellow, its thin tips stay deep orange, as
// film has it. Frames meet along their motion (each pushed toward the moment between, as games' VFX
// flipbooks do: Guerrilla's and SideFX's talks), so 30 a second never steps.
//
// The smoke's light from six sides (Unity's VFX team describe the idea in "Realistic smoke lighting with
// 6-way lighting", 2023; this is our own): the sun or the moon from where it stands, the sky from above,
// the fire from below.
//
// A card's numbers ride in its transform (FireLook._put): x (width, height, layer), y (heat, seed, fuel),
// z (facing x, facing z, a smoke card's age offset), its origin the foot.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, blend_premul_alpha;

uniform sampler2DArray sheets : filter_linear_mipmap, repeat_disable; // 0-4 flames, 5 and 6 the smoke
uniform sampler2DArray motion : filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float mv_range[5];
uniform float rounded[5]; // how far up its frame a flame's foot curves at the sides
uniform float now = 0.0; // the fire's own clock (FireLook), so the lights flicker in step with it
uniform float fps = 30.0;
uniform float smoke_fps = 14.0;
// How bright a flame's brightest is, and how much of the fire's light its own smoke gives back.
uniform float energy = 1.0;
// Its colours by heat, dull red to yellow (linear), picked through the game's tone curve and grade: together they
// turn an orange with any blue in it salmon, one too bright or too yellow straw, and one too dim brown.
uniform vec3 flame_of[3];
uniform float smoke_glow = 0.5;
// How much of what's behind the flame itself hides (its soot): by day it stands against the sky, not in it.
uniform float body = 0.75;
uniform vec3 wind = vec3(0.3, 0.0, 0.0);
// The light on the smoke: toward the sun or moon, its colour times its strength, and the sky's.
uniform vec3 sun_way = vec3(0.4, 0.8, 0.4);
uniform vec3 sun_light = vec3(1.0);
uniform vec3 sky_light = vec3(0.3);
// The air between: its colour and how much a metre takes.
uniform vec3 haze_light = vec3(0.3);
uniform float haze = 0.0;
// Fuel 0 dry pine, 1 painted wood, 2 kerosene (and 3, a coat): the smoke's own colour and its thickness.
uniform vec4 smoke_of[4];
// A fuel's flame against dry pine's: how much cooler (0..1).
uniform float cooler[4];
uniform float soft = 0.25;
uniform vec3 room_glow = vec3(0.11, 0.048, 0.018);

varying vec2 uv;
varying flat vec4 card; // layer, heat (a billow: how sheltered from the wind), seed, fuel
varying flat vec3 frames; // the frame before, the frame after, how far between
varying flat vec4 lit_by; // the sun from the right, from above, from behind (each signed); how much shows
varying flat vec4 air; // haze share, the fire's light on this billow, mirrored (1 or -1), its age
varying float eye_z;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec2 size = MODEL_MATRIX[0].xy;
	float layer = MODEL_MATRIX[0].z;
	float heat = MODEL_MATRIX[1].x;
	float seed = MODEL_MATRIX[1].y;
	float fuel = MODEL_MATRIX[1].z;
	vec2 q = vec2(VERTEX.x, VERTEX.y + 0.5); // -0.5..0.5 across, 0..1 up
	vec3 to_eye = CAMERA_POSITION_WORLD - foot;
	vec3 at;
	float shows = 1.0;
	float t;
	float mirrored = hash(seed + 0.7) < 0.5 ? -1.0 : 1.0;
	vec3 right;
	air = vec4(0.0);
	if (layer < 4.5) {
		// A flame stands up, turned to the eye; looked down on, it leans back to be seen.
		vec3 flat_way = normalize(vec3(to_eye.x, 0.0, to_eye.z) + vec3(1e-5, 0.0, 0.0));
		vec2 facing = vec2(MODEL_MATRIX[2].x, MODEL_MATRIX[2].y);
		if (dot(facing, facing) > 0.01) {
			// Out of an opening: it keeps to its wall, turned only part way to the eye.
			vec3 out_way = vec3(facing.x, 0.0, facing.y);
			flat_way = normalize(out_way * 1.2 + flat_way * step(0.0, dot(out_way, flat_way)));
		}
		foot += flat_way * step(3.5, layer) * 0.24; // a man alight: the card's before him, he shows through it
		right = normalize(cross(vec3(0.0, 1.0, 0.0), flat_way));
		float down = clamp((normalize(to_eye).y - 0.45) * 2.0, 0.0, 0.85);
		vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), -flat_way, down));
		// The wind bends it more the higher it is; a small fire more than a big one.
		float bend = q.y * q.y * size.y * 0.16 / (0.6 + sqrt(size.y));
		float sway = sin(now * (1.1 + hash(seed)) + seed * 40.0) * 0.35 + 1.0;
		// It puffs, a small fire two or three times a second and a big one slower.
		float puff = sin(now * 9.4 / sqrt(max(size.y, 0.3)) + seed * 50.0) + 0.5 * sin(now * 5.3 / sqrt(max(size.y, 0.3)) + seed * 23.0);
		size *= vec2(1.0 - 0.03 * puff, 1.0 + 0.09 * puff);
		at = foot + right * q.x * size.x + up * q.y * size.y + wind * MODEL_MATRIX[2].z * bend * sway;
		t = now * fps * (0.92 + 0.16 * hash(seed + 3.1)) + seed * 64.0;
		shows = smoothstep(0.35, 1.1, length(to_eye));
	} else {
		// A billow: how old it is says where it has got to: up, out, over with its share of the wind (size.y), turning.
		float life = MODEL_MATRIX[2].x;
		float height = MODEL_MATRIX[2].y;
		float age = fract(now / life + MODEL_MATRIX[2].z);
		float born = seed + floor(now / life + MODEL_MATRIX[2].z) * 0.137;
		float climbed = height * (1.0 - pow(1.0 - age, 1.6));
		vec2 off = vec2(hash(born) - 0.5, hash(born + 5.0) - 0.5) * size.x * (0.25 + 1.5 * age);
		foot += vec3(off.x, climbed, off.y) + wind * size.y * life * age * (0.6 + 1.3 * age);
		float r = size.x * (0.62 + 2.7 * pow(age, 0.8)) * (0.8 + 0.4 * hash(born + 2.0));
		to_eye = CAMERA_POSITION_WORLD - foot;
		vec3 way = normalize(to_eye);
		right = normalize(cross(vec3(0.0, 1.0, 0.0), way) + vec3(1e-5, 0.0, 0.0));
		vec3 up = cross(way, right);
		float turn = (hash(born + 8.0) - 0.5) * 1.6 + (hash(born + 9.0) - 0.5) * age * 1.4;
		vec2 p = vec2(q.x, q.y - 0.5) * 2.0 * r;
		p = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
		at = foot + right * p.x + up * p.y;
		// In out of the flames, out as it thins; never against the lens.
		shows = heat * smoothstep(0.0, 0.05, age) * pow(1.0 - age, 1.5) * smoothstep(0.5, 2.5, length(to_eye) - r * 0.5);
		t = now * smoke_fps * 0.8 + born * 64.0;
		// The sun's way in the card's own turned axes.
		vec3 s = vec3(dot(sun_way, right), dot(sun_way, up), dot(sun_way, way));
		s.xy = vec2(s.x * cos(turn) + s.y * sin(turn), -s.x * sin(turn) + s.y * cos(turn));
		s.x *= mirrored;
		lit_by = vec4(s, 0.0);
		// The fire under it lights it, less the higher it's gone.
		float over = climbed / (size.x * 2.2 + 0.6);
		air.y = heat / (1.0 + over * over * 7.0);
		air.w = age;
	}
	lit_by.w = shows;
	float f0 = floor(t);
	frames = vec3(mod(f0, 64.0), mod(f0 + 1.0, 64.0), t - f0);
	air.x = 1.0 - exp(-haze * length(to_eye));
	air.z = mirrored;
	card = vec4(layer, layer < 4.5 ? heat : 1.0 - size.y, seed, fuel);
	uv = vec2(0.5 + q.x * mirrored, 1.0 - q.y);
	vec4 v = VIEW_MATRIX * vec4(at, 1.0);
	eye_z = v.z;
	POSITION = PROJECTION_MATRIX * v;
}

vec2 cell(float f, vec2 p) {
	return (vec2(mod(f, 8.0), floor(f / 8.0)) + clamp(p, 0.012, 0.988)) / 8.0;
}

void fragment() {
	int layer = int(card.x + 0.5);
	int fuel = int(card.w + 0.5);
	// The mip by the card's own pixels (a cell's edges break the sheet's derivatives); none past 32 a frame.
	vec2 px = fwidth(uv) * 256.0;
	float lod = clamp(log2(max(max(px.x, px.y), 1.0)), 0.0, 3.0);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float gap = eye_z - behind.z / behind.w;
	vec3 light;
	float cover;
	if (layer < 5) {
		vec2 m0 = (textureLod(motion, vec3(cell(frames.x, uv), card.x), 0.0).rg - 0.5) * 2.0 * mv_range[layer];
		vec2 m1 = (textureLod(motion, vec3(cell(frames.y, uv), card.x), 0.0).rg - 0.5) * 2.0 * mv_range[layer];
		vec4 a = textureLod(sheets, vec3(cell(frames.x, uv - m0 * frames.z), card.x), lod);
		vec4 b = textureLod(sheets, vec3(cell(frames.y, uv + m1 * (1.0 - frames.z)), card.x), lod);
		vec4 s = mix(a, b, frames.z); // hot, cover, the fire's light on its smoke, bright
		float near = clamp(gap / soft, 0.0, 1.0) * lit_by.w;
		// The foot's no ruled line: it's the near edge of something with some depth, and it's lapped at.
		float x = uv.x * 2.0 - 1.0;
		float foot = 1.0 - uv.y - rounded[layer] * (x * x + 0.35 * sin(uv.x * 23.0 + card.z * 40.0) * sin(uv.x * 9.0 + now * 3.0));
		near *= smoothstep(0.0, rounded[layer] + 0.015, foot);
		// It thins at its edges by letting more through, not by dimming (dim orange is brown).
		float bright = smoothstep(0.1, 0.62, s.a);
		float hot = clamp(s.r - cooler[fuel] + (s.a - 0.45) * 0.9, 0.0, 1.0) * 2.0;
		light = mix(mix(flame_of[0], flame_of[1], min(hot, 1.0)), flame_of[2], max(hot - 1.0, 0.0)) * bright * energy;
		if (fuel == 2) {
			// Kerosene burns blue where it leaves the floor.
			light += vec3(0.02, 0.09, 0.5) * bright * smoothstep(0.86, 0.95, uv.y) * 0.06;
		}
		cover = clamp(s.g * smoke_of[fuel].a, 0.0, 1.0);
		light += (vec3(0.9, 0.2, 0.02) * s.b * s.b * smoke_glow + sky_light * 0.5) * smoke_of[fuel].rgb * cover;
		cover = 1.0 - (1.0 - cover) * (1.0 - body * bright);
		light *= near * (1.0 - air.x);
		cover *= near;
	} else {
		vec4 a = mix(textureLod(sheets, vec3(cell(frames.x, uv), 5.0), lod), textureLod(sheets, vec3(cell(frames.y, uv), 5.0), lod), frames.z);
		vec3 b = mix(textureLod(sheets, vec3(cell(frames.x, uv), 6.0), lod), textureLod(sheets, vec3(cell(frames.y, uv), 6.0), lod), frames.z).rgb;
		cover = a.a * lit_by.w;
		// It thins from its edges in as it ages, not all over at once.
		cover = clamp((cover - 0.25 * air.w * (1.0 - a.a)) * smoke_of[fuel].a, 0.0, 0.96) * clamp(gap / (soft * 4.0), 0.0, 1.0);
		if (cover < 0.004) {
			discard;
		}
		vec3 side = mix(b, a.rgb, step(0.0, lit_by.xyz)); // from the right, above, the eye's side; else left, below, behind
		vec3 way = lit_by.xyz * lit_by.xyz;
		float sun = dot(side, way);
		vec3 in_light = sun_light * sun + sky_light * (a.g * 0.7 + b.g * 0.15 + 0.15);
		// Sooty at the flame, paler as the air gets into it; and lit from under by the fire.
		in_light *= mix(0.4, 1.35, smoothstep(0.0, 0.7, air.w));
		light = in_light * smoke_of[fuel].rgb + vec3(1.0, 0.26, 0.02) * b.g * air.y * smoke_glow * (0.4 + 2.0 * smoke_of[fuel].rgb);
		// In a room it hangs in the fire's own light off the floor and the walls: brown, not a shadow.
		light += room_glow * card.y * (0.25 * a.a + b.g * b.g * 1.6 + dot(b.rb, vec2(0.3))) * mix(1.0, 0.45, air.w);
		light = mix(light, haze_light, air.x) * cover;
	}
	ALBEDO = light;
	ALPHA = cover;
}
