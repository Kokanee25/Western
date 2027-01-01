shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Striped awning canvas (#2305, art's StreetFront): cotton ticking a few summers out. Its stripes run
// down the slope (UV.x across the awning in metres, UV.y down it); the sun fades the top of the slope
// and comes through the cloth (BACKLIGHT: the underside glows in the stripes' colours), dust and the
// rain's runs lie down the slope and gather at the hem, the weave shows close up. COLOR.r marks the plain
// band a valance's words are painted on, COLOR.g how free the cloth hangs (0 laced to its bar, 1 at the
// hem), COLOR.b the bound edge, COLOR.a 0 its iron frame.
// What's been done to it (#2312, StreetAwning) is in the weave's own metres too, so it stays on its stripe
// however the cloth hangs: balls' holes, tears, fire.

uniform vec3 stripe_a : source_color = vec3(0.2, 0.36, 0.27);
uniform vec3 stripe_b : source_color = vec3(0.84, 0.8, 0.68);
uniform vec3 band : source_color = vec3(0.84, 0.8, 0.68);
uniform vec3 dust : source_color = vec3(0.6, 0.52, 0.4);
uniform vec3 iron : source_color = vec3(0.05, 0.045, 0.04);
// A stripe's width, m (ticking and awning stripe of the 1880s ran 2 to 6 inches).
uniform float stripe_m = 0.105;
// How much the sun has taken out of the slope's top, and how much light the cloth lets through.
uniform float fade = 0.4;
uniform float through = 0.5;
// How far the hem stirs, m (0: still).
uniform float wind = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// The words on the valance: the type's mask, where it lies on the cloth (left, top, wide, tall) and its paint.
uniform sampler2D words : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec4 words_at = vec4(0.0);
uniform vec3 ink : source_color = vec3(0.15, 0.27, 0.2);
// Its make: its length, the slope's depth and the valance's (m).
uniform vec3 make = vec3(1.0);
// Come loose: drawn from the worked-out sheet, whose hem is cut here (scallops) and whose tears are `rips`
// (each a line in the weave: from, to), ragged by a thread's length.
uniform bool sheet = false;
uniform vec4 rips[24];
uniform int rip_n = 0;
// The balls' holes: CanvasHoles' table (a cell 0.12 m, eight holes each: from the cell's corner, and how wide).
uniform bool holed = false;
uniform sampler2D holes : repeat_disable, filter_nearest;
// Where it caught fire (along, down), how far out it's burnt away, and whether it's burning still.
uniform vec4 burns[6];
uniform int burn_n = 0;
uniform vec2 burn_way = vec2(1.9, 0.75);

// Its iron's bends (StreetAwning.bent): where along, how far down, how wide each side, how far back; `reach` how far
// out its head and its front bar are.
uniform vec4 bends[4];
uniform int bend_n = 0;
uniform vec2 reach = vec2(0.0, 1.0);

const float PANEL = 0.735;  // a width of duck, seam to seam
const float EYELET = 0.21;
const float CELL = 0.12;
const int SLOTS = 8;

float hash1(float x) {
	return fract(sin(x * 12.9898) * 43758.5453);
}

void vertex() {
	if (bend_n > 0 && COLOR.a < 0.5) {
		float s = clamp((VERTEX.z - reach.x) / (reach.y - reach.x), 0.0, 1.0);
		vec3 p = VERTEX;
		for (int i = 0; i < bend_n; i++) {
			p -= vec3(0.0, bends[i].y, bends[i].w) * max(1.0 - abs(VERTEX.x - bends[i].x) / bends[i].z, 0.0) * s * s;
		}
		VERTEX = p;
	}
	if (wind > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float t = TIME * 1.3 + w.x * 1.7 + w.z * 0.9;
		VERTEX.z += wind * COLOR.g * (sin(t) + 0.5 * sin(t * 2.3 + 1.0));
	}
}

void fragment() {
	bool cloth = COLOR.a > 0.5;
	float n1 = texture(noise, UV * vec2(0.31, 0.23)).r;
	vec2 foot = fwidth(UV);
	float px = max(foot.x, foot.y);
	vec3 marks = COLOR.rgb;
	float shade = 1.0;   // soiled, scorched
	float charred = 0.0;
	float pale = 0.0;    // broken threads
	float glow = 0.0;
	float doubled = 0.0; // two thicknesses: a seam, a hem
	float stitch = 0.0;
	float rust = 0.0;
	if (cloth) {
		float deep = make.z * (0.7 + 0.3 * sqrt(abs(sin(UV.x * 3.14159265 / 0.305))));
		float t = (UV.y - make.y) / deep;
		float tp = px / make.z;
		marks = vec3(smoothstep(0.05 - tp, 0.05 + tp, t) * (1.0 - smoothstep(0.87 - tp, 0.87 + tp, t)), clamp(t, 0.0, 1.0), smoothstep(0.87 - tp, 0.87 + tp, t));
		// Its widths sewn together, the head turned over its rope, and the eyelets it's laced by, a little rust run
		// down from each.
		float seam = abs(fract(UV.x / PANEL + 0.31) - 0.5) * PANEL;
		float hemmed = min(abs(UV.y - make.y), UV.y);
		doubled = max(1.0 - smoothstep(0.011, 0.011 + px, seam), 1.0 - smoothstep(0.022, 0.022 + px, hemmed));
		stitch = (1.0 - smoothstep(0.0012, 0.0012 + px, abs(seam - 0.0095))) * clamp(0.0024 / px, 0.0, 1.0);
		float ey = (fract(UV.x / EYELET) - 0.5) * EYELET;
		float which = hash1(floor(UV.x / EYELET) + 3.0);
		rust = which * (1.0 - smoothstep(0.004, 0.016 + 0.02 * which, abs(ey + 0.012 * (n1 - 0.5)))) * (1.0 - smoothstep(0.03, 0.12 + 0.55 * which * which, UV.y));
		if (sheet) {
			if (t > 1.0) {
				discard;
			}
			for (int i = 0; i < rip_n; i++) {
				vec2 a = rips[i].xy;
				vec2 ab = rips[i].zw - a;
				float run = max(length(ab), 1e-4);
				float s = clamp(dot(UV - a, ab) / (run * run), 0.0, 1.0);
				float d = distance(UV, a + ab * s);
				// A torn edge: gone back a few millimetres, unevenly, a fringe of threads standing out of it.
				float thread = hash1(floor(s * run / 0.0021) + float(i) * 37.0 + (dot(UV - a, vec2(-ab.y, ab.x)) > 0.0 ? 0.0 : 91.0));
				float ragged = 0.003 + 0.016 * texture(noise, vec2(s * run * 1.7 + float(i) * 0.31, 0.3)).r;
				float back = mix(ragged + 0.009 * (1.0 - thread * thread), ragged + 0.005, smoothstep(0.001, 0.003, px));
				if (d < back * min(1.0, 0.25 + (1.0 - abs(s * 2.0 - 1.0)) * 6.0)) {
					discard;
				}
				shade *= mix(0.82, 1.0, smoothstep(0.0, 0.02, d - back));
			}
		}
		if (holed) {
			ivec2 c = ivec2(floor(UV / CELL));
			vec2 in_cell = UV - vec2(c) * CELL;
			for (int i = 0; i < SLOTS; i++) {
				vec4 h = texelFetch(holes, ivec2(c.x * SLOTS + i, c.y), 0);
				if (h.w < 0.5) {
					break;
				}
				vec2 to = in_cell - h.xy;
				float d = length(to);
				// Split where the ball went, out of round along the weave, its broken threads standing into it; the lead and
				// powder black it wiped off on the rim, pale broken cotton past that, and the cloth drawn up round it.
				float ang = atan(to.y, to.x);
				float spun = h.x * 900.0;
				float split = pow(abs(cos(ang * 1.5 + spun)), 6.0) * 0.55;
				float fray = h.z * (0.62 + split + 0.3 * hash1(floor(ang * 4.5) + spun));
				float cover = clamp((h.z * h.z * 3.14) / max(px * px, 1e-9), 0.0, 1.0);
				if (px < h.z) {
					if (d < fray) {
						discard;
					}
				} else if (d < px) {
					shade *= 1.0 - 0.8 * cover;  // (smaller than a pixel: a dark speck, never a shimmer)
				}
				shade *= mix(0.3, 1.0, smoothstep(fray, fray + 0.0075, d));
				pale = max(pale, (1.0 - smoothstep(fray + 0.002, fray + 0.007, d)) * smoothstep(fray, fray + 0.003, d));
				float drawn = 1.0 - smoothstep(h.z, h.z + 0.019, d);
				shade *= 1.0 - 0.34 * drawn * (0.5 + 0.5 * sin(ang * 7.0 + spun));
			}
		}
		for (int i = 0; i < burn_n; i++) {
			vec2 to = UV - burns[i].xy;
			to.y /= to.y < 0.0 ? burn_way.x : burn_way.y;
			float ragged = texture(noise, UV * 1.3 + 0.21).r * 0.09 + texture(noise, UV * 6.1).r * 0.03 - 0.06;
			float d = length(to) - burns[i].z + ragged * smoothstep(0.0, 0.2, burns[i].z);
			if (d < 0.0) {
				discard;
			}
			charred = max(charred, 1.0 - smoothstep(0.015, 0.17, d));
			glow = max(glow, burns[i].w * (1.0 - smoothstep(0.004, 0.014, d)) * texture(noise, UV * 9.0 + TIME * 0.35).r);
		}
	}
	float s = UV.x / stripe_m;
	float aa = fwidth(s);
	float tri = abs(fract(s) - 0.5) * 2.0;
	float k = smoothstep(0.5 - aa * 1.5, 0.5 + aa * 1.5, tri);
	// Far off the stripes go to their mean, never a shimmer.
	k = mix(k, 0.5, smoothstep(0.35, 1.0, aa));
	vec3 c = mix(stripe_a, stripe_b, k);
	// (the band the words stand on: the ground colour, the stripes still showing through it)
	c = mix(c, mix(band, c, 0.35), marks.r);
	c = mix(c, stripe_a * 0.8, marks.b);
	// The sun's fade: the dye goes first (toward the grey of its own value), most at the top of the slope
	// and in broad patches.
	float n2 = texture(noise, UV * vec2(2.9, 0.37) + 0.37).r;
	float sun = fade * (1.0 - marks.g) * (0.55 + 0.9 * n1);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, mix(vec3(l), c, 0.35) * 1.12 + 0.03, clamp(sun, 0.0, 0.85));
	// Dust and the rain's runs down the slope, the hem's tide.
	float runs = smoothstep(0.52, 0.8, n2) * (0.35 + 0.65 * n1);
	c = mix(c, dust, 0.09 + 0.26 * runs + 0.2 * marks.g * marks.g);
	// The words, on the street's side.
	vec2 wv_at = (UV - words_at.xy) / max(words_at.zw, vec2(1e-4));
	if (words_at.z > 0.0 && FRONT_FACING && all(greaterThan(wv_at, vec2(0.0))) && all(lessThan(wv_at, vec2(1.0)))) {
		float paint = textureGrad(words, wv_at, dFdx(UV) / words_at.zw, dFdy(UV) / words_at.zw).a;
		c = mix(c, ink, smoothstep(0.3, 0.7, paint) * (0.9 - 0.25 * n2));
	}
	// The weave, close up.
	vec2 wv = UV / 0.0016;
	float near = 1.0 - smoothstep(0.25, 0.9, max(fwidth(wv.x), fwidth(wv.y)));
	float weave = (sin(wv.x * 6.2832) * sin(wv.y * 6.2832)) * near;
	c *= 1.0 + 0.07 * weave;
	c = mix(c, c * vec3(0.62, 0.4, 0.24), 0.75 * rust);
	c = mix(c, vec3(0.66, 0.62, 0.53), 0.45 * pale);
	c *= 1.0 - 0.14 * doubled - 0.3 * stitch;
	c *= shade;
	// Scorched brown, then black toward the burnt edge.
	c = mix(c, c * vec3(0.45, 0.3, 0.18), smoothstep(0.0, 0.45, charred));
	c = mix(c, vec3(0.012, 0.01, 0.009), smoothstep(0.4, 0.9, charred));
	ALBEDO = c;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = c * through * (1.0 - charred) * (1.0 - 0.45 * doubled);
	EMISSION = vec3(1.0, 0.24, 0.03) * glow * 5.0;
	if (!cloth) {
		// Its iron (the frame's bars and arms are in the cloth's mesh): black paint gone dull, a little rust.
		ALBEDO = mix(iron, vec3(0.2, 0.1, 0.06), 0.35 * n1);
		ROUGHNESS = 0.7;
		SPECULAR = 0.4;
		BACKLIGHT = vec3(0.0);
	}
}
