shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Striped awning canvas (#2305, art's StreetFront): cotton ticking a few summers out. Its stripes run
// down the slope (UV.x across the awning in metres, UV.y down it); the sun fades the top of the slope
// and comes through the cloth (BACKLIGHT: the underside glows in the stripes' colours), dust and the
// rain's runs lie down the slope and gather at the hem, the weave shows close up. One material for
// every awning of a front; COLOR.r marks the plain band a valance's words are painted on, COLOR.g how
// free the cloth hangs (0 laced to its bar, 1 at the hem), COLOR.b the bound edge, COLOR.a 0 its iron frame.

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
// How far the hem stirs, m (0: still; the cloth's own motion is the awnings' second step).
uniform float wind = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void vertex() {
	if (wind > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float t = TIME * 1.3 + w.x * 1.7 + w.z * 0.9;
		VERTEX.z += wind * COLOR.g * (sin(t) + 0.5 * sin(t * 2.3 + 1.0));
	}
}

void fragment() {
	float s = UV.x / stripe_m;
	float aa = fwidth(s);
	float tri = abs(fract(s) - 0.5) * 2.0;
	float k = smoothstep(0.5 - aa * 1.5, 0.5 + aa * 1.5, tri);
	// Far off the stripes go to their mean, never a shimmer.
	k = mix(k, 0.5, smoothstep(0.35, 1.0, aa));
	vec3 c = mix(stripe_a, stripe_b, k);
	// (the band the words stand on: the ground colour, the stripes still showing through it)
	c = mix(c, mix(band, c, 0.35), COLOR.r);
	c = mix(c, stripe_a * 0.8, COLOR.b);
	// The sun's fade: the dye goes first (toward the grey of its own value), most at the top of the slope
	// and in broad patches.
	float n1 = texture(noise, UV * vec2(0.31, 0.23)).r;
	float n2 = texture(noise, UV * vec2(2.9, 0.37) + 0.37).r;
	float sun = fade * (1.0 - COLOR.g) * (0.55 + 0.9 * n1);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, mix(vec3(l), c, 0.35) * 1.12 + 0.03, clamp(sun, 0.0, 0.85));
	// Dust and the rain's runs down the slope, the hem's tide.
	float runs = smoothstep(0.52, 0.8, n2) * (0.35 + 0.65 * n1);
	c = mix(c, dust, 0.09 + 0.26 * runs + 0.2 * COLOR.g * COLOR.g);
	// The weave, close up.
	vec2 wv = UV / 0.0016;
	float near = 1.0 - smoothstep(0.25, 0.9, max(fwidth(wv.x), fwidth(wv.y)));
	float weave = (sin(wv.x * 6.2832) * sin(wv.y * 6.2832)) * near;
	c *= 1.0 + 0.07 * weave;
	ALBEDO = c;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = c * through;
	if (COLOR.a < 0.5) {
		// Its iron (the frame's bars and arms are in the cloth's mesh): black paint gone dull, a little rust.
		ALBEDO = mix(iron, vec3(0.2, 0.1, 0.06), 0.35 * n1);
		ROUGHNESS = 0.7;
		SPECULAR = 0.4;
		BACKLIGHT = vec3(0.0);
	}
}
