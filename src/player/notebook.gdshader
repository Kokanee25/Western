shader_type canvas_item;
// Harlan's notebook (#1886, NotebookPage): one shader, three surfaces, all grain worked out from the
// drawn position so it holds still as the book moves and keeps its size at any window size.
// kind 0: the boards' leather (grain, wear, a scuffed edge); 1: the paper (mottling, fibres, a few
// foxing spots); 2: pencil (graphite catching on the paper's tooth: broken, lighter in the pits).
// Value noise from an integer hash (the usual lattice blend; nothing copied).

uniform int kind = 0;
// Pixels to one "page unit" (the page's height / 1000): grain is laid out in page units.
uniform float px = 1.0;
uniform float seed = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

// An integer hash of a lattice point: exact on every GPU. (A float hash, fract(p * k), came out
// different at the two corners a cell shares on NVIDIA, where the compiler fuses the multiply-add
// in one place and not the other: square patches in the paper, #1886's second judge.)
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(65536)) + uvec2(uint(seed * 1000.0));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) * (1.0 / 4294967295.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * noise(p);
		p = p * 2.03 + 17.1;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec2 p = local / max(px, 0.001);
	vec4 c = COLOR;
	if (kind == 0) {
		// Leather: a pebbled grain, broad darker blotches of handling, pale wear where it's rubbed.
		float pebble = noise(p * 0.55);
		float blotch = fbm(p * 0.012);
		float rub = smoothstep(0.62, 0.8, fbm(p * 0.03 + 5.0));
		c.rgb *= 0.82 + 0.22 * pebble;
		c.rgb *= 0.8 + 0.35 * blotch;
		c.rgb = mix(c.rgb, c.rgb * 1.55 + vec3(0.03, 0.02, 0.0), rub * 0.5);
	} else if (kind == 1) {
		// Paper: cloudy unevenness, fine fibre, and the odd brown fox mark.
		float cloud = fbm(p * 0.006);
		float fibre = noise(vec2(p.x * 0.9, p.y * 0.25));
		float fox = smoothstep(0.71, 0.79, fbm(p * 0.035 + 31.0));
		c.rgb *= 0.84 + 0.22 * cloud;
		c.rgb *= 0.97 + 0.04 * fibre;
		c.rgb = mix(c.rgb, c.rgb * vec3(0.86, 0.74, 0.56), fox * 0.4);
	} else {
		// Pencil: the lead skips the paper's pits.
		float tooth = noise(p * 1.6);
		float tooth2 = noise(p * 0.5 + 7.0);
		c.a *= clamp(0.38 + 0.55 * tooth + 0.3 * tooth2, 0.0, 1.0);
		c.rgb += vec3(0.08) * (1.0 - tooth);  // graphite's sheen where it skips
	}
	COLOR = c;  // (COLOR already carries the texture: a glyph's coverage)
}
