shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The real look's clouds (#918): one layer of cloud on a flat sheet `height` metres over the eye,
// drifting with the wind (RealSky moves `wind_offset` each frame: no TIME, so it stops with the
// game). Drawn on a dome round the camera pushed to the far plane (behind the far land: far_land.gdshader), so all the land, near and far,
// stands in front of it and it stands in front of the sky. Shape: two scales of a tiling noise and
// a `coverage` from clear (0) to closed overcast (1). Light (after Schneider 2015, "The Real-time
// Volumetric Cloudscapes of Horizon Zero Dawn", SIGGRAPH Advances, cut to a single sheet): the
// cloud's depth toward the light read by two taps along it, Beer's law with the "powder" darkening
// of thin edges facing the light, a forward-and-back phase for the silver lining, the sky's blue
// from above and the land's warm bounce from below. The light is the sun's colour at the cloud's own
// height (SkyModel), so a sheet three kilometres up is still lit red after the street's sunset.
// A weather system later moves `coverage` and the wind; a storm cell is its own work (#918's
// handover).

uniform sampler2D shape_noise : filter_linear_mipmap, repeat_enable;
uniform float coverage = 0.3;
uniform float height = 2600.0;
// Metres a repeat of the large and small noise.
uniform float scale = 9000.0;
uniform float detail_scale = 2300.0;
uniform vec2 wind_offset = vec2(0.0);
// How far the clouds go on toward the horizon (metres; then they fade into the sky's haze).
uniform float fade_distance = 26000.0;
// Optical thickness of a full cloud toward the light, and of its body as seen.
uniform float thickness = 4.0;
uniform float opacity = 0.95;
uniform vec3 light_dir = vec3(0.0, 1.0, 0.0);
// The light on the cloud (linear radiance, the sun's or moon's at the cloud's height, x the scene's
// sun energy), the sky's light from above and the ground's from below.
uniform vec3 light_color = vec3(1.0);
uniform vec3 sky_light = vec3(0.3, 0.4, 0.6);
uniform vec3 ground_light = vec3(0.15, 0.12, 0.09);
// The weather's (`try weather`, #1825; nothing at 0): a thunderhead building over the peaks (`cell` how far, `cell_off` its
// middle from town in metres), how much thicker than overcast the sheet overhead is, lightning in it (`flash` its
// light, `flash_at` where), and dust that hides it all (`veil`).
uniform float cell = 0.0;
uniform vec2 cell_off = vec2(0.0);
uniform float gloom = 0.0;
uniform vec3 flash = vec3(0.0);
uniform vec2 flash_at = vec2(0.0);
uniform float veil = 0.0;

varying vec3 v_dir;

void vertex() {
	// The dome's points are directions; RealSky keeps the dome on the camera.
	v_dir = VERTEX;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX * 50.0, 1.0));
	// At the far plane (Godot's depth is reversed: 0 is far), behind everything.
	POSITION.z = POSITION.w * 1e-10;
}

// The cloud's cover at p (0..1) and its thickness (the raw noise: under a closed sky the cover is
// full everywhere and the thickness still rolls). A third, broad noise bunches them: fields of
// cloud and open sky between, not an even scatter.
vec2 cloud(vec2 p) {
	float a = texture(shape_noise, p / scale).r;
	float b = texture(shape_noise, p / detail_scale + vec2(0.37, 0.71)).r;
	float field = texture(shape_noise, p / (scale * 3.7) + vec2(0.53, 0.19)).r;
	float n = a * 0.65 + b * 0.35;
	float cov = clamp(coverage * mix(0.55, 1.45, field), 0.0, 1.0);
	float edge = 1.0 - cov;
	float c = smoothstep(edge - 0.05, edge + 0.2, n + 0.2 * cov * cov);
	return vec2(c, clamp((n - edge + 0.25) * 1.6, 0.0, 1.0));
}

float hg(float c, float g) {
	float g2 = g * g;
	return (1.0 - g2) / (4.0 * 3.14159265 * pow(1.0 + g2 - 2.0 * g * c, 1.5));
}

// The lumps of a towering cloud at p (metres on the plane facing the eye): rounded heads, not wisps.
float heads(vec2 p) {
	float a = texture(shape_noise, p / 9000.0 + vec2(0.13, 0.57)).r;
	float b = texture(shape_noise, p / 3300.0 + vec2(0.71, 0.29)).r;
	float c = texture(shape_noise, p / 1100.0 + vec2(0.31, 0.83)).r;
	return (1.0 - abs(a * 2.0 - 1.0)) * 0.5 + (1.0 - abs(b * 2.0 - 1.0)) * 0.32 + (1.0 - abs(c * 2.0 - 1.0)) * 0.18;
}

// How far inside the head's outline p is (x metres along, y up): a trunk swelling as it climbs, its top spread flat at the
// ceiling once it's grown, its base level.
float tower(vec2 p) {
	float top = mix(3200.0, 10500.0, cell);
	float lump = (heads(p) - 0.62) * 2600.0;
	float half_w = mix(1500.0, 4300.0, cell) * (0.75 + 0.35 * sin(clamp(p.y / top, 0.0, 1.0) * 2.6));
	float anvil = smoothstep(0.75, 1.0, cell) * smoothstep(top * 0.80, top * 0.93, p.y) * 5200.0;
	float side = half_w + anvil - abs(p.x + p.y * 0.12) + lump;
	float cap = (top - p.y) * 1.3 + lump * mix(1.0, 0.35, smoothstep(0.75, 1.0, cell));
	return min(side, cap);
}

// The thunderhead along `d` (rgb its light, a its cover).
vec4 thunderhead(vec3 d) {
	float off = length(cell_off);
	float up = cell * smoothstep(3500.0, 8000.0, off);
	if (up < 0.01) {
		return vec4(0.0);
	}
	vec2 at = cell_off / off;
	float ahead = dot(d.xz, at);
	if (ahead < 0.2) {
		return vec4(0.0);
	}
	vec2 side = vec2(-at.y, at.x);
	vec2 p = vec2(dot(d.xz, side), d.y) / ahead * off;
	float in_m = tower(p);
	float a = smoothstep(-60.0, 260.0, in_m) * smoothstep(1500.0, 2100.0, p.y);
	if (a < 0.004) {
		return vec4(0.0);
	}
	// Its lumps' slope, for the light: bright on the sun's side, blue in the hollows, dark and flat underneath.
	float e = 130.0;
	vec2 g = vec2(tower(p + vec2(e, 0.0)) - in_m, tower(p + vec2(0.0, e)) - in_m) / e;
	float deep = clamp(in_m / 2600.0, 0.0, 1.0);
	vec3 n = normalize(vec3(-g * mix(1.0, 0.55, deep), 0.75));
	vec3 l = normalize(vec3(dot(light_dir.xz, side), light_dir.y, -dot(light_dir.xz, at)));
	float lit = clamp(dot(n, l) * 0.6 + 0.4, 0.0, 1.0);
	float rim = pow(1.0 - deep, 4.0) * pow(max(dot(d, light_dir), 0.0), 8.0) * 2.0;
	float low = smoothstep(6000.0, 1800.0, p.y);
	vec3 c = light_color * (lit * mix(0.85, 0.28, low) + rim) + sky_light * mix(0.85, 0.35, low) * (0.7 + 0.3 * n.y) + ground_light * low * 0.4;
	// Lightning in it, from inside.
	vec2 f = vec2(dot(flash_at, side), 4200.0) - p;
	c += flash * exp(-dot(f, f) / (2600.0 * 2600.0)) * (0.5 + heads(p * 1.3)) * 1.4;
	// The air between.
	float air = exp(-off / 34000.0);
	return vec4(mix(sky_light, c, air), a * smoothstep(0.0, 0.25, up));
}

void fragment() {
	vec3 d = normalize(v_dir);
	if (d.y < 0.004) {
		discard;
	}
	vec3 cam = NODE_POSITION_WORLD;
	float t = max(height - cam.y, 50.0) / d.y;
	vec2 p = cam.xz + d.xz * t + wind_offset;
	vec2 cc = cloud(p);
	float c = cc.x;
	vec4 head = cell > 0.0 ? thunderhead(d) : vec4(0.0);
	if (c < 0.002 && head.a < 0.004) {
		discard;
	}
	// Toward the light along the sheet (a low light crosses more of it).
	vec2 toward = normalize(light_dir.xz + vec2(1e-5)) * 900.0;
	vec2 c1 = cloud(p + toward);
	vec2 c2 = cloud(p + toward * 2.5);
	float slant = 1.0 / max(abs(light_dir.y), 0.12);
	float thick = cc.y;
	float depth = (thick * 0.6 + c1.y * c1.x + c2.y * c2.x * 0.6) * thickness * mix(0.5, 1.0, min(slant / 4.0, 1.0));
	float beer = exp(-depth);
	float powder = 1.0 - exp(-depth * 2.0);
	float mu = dot(d, light_dir);
	float phase = mix(hg(mu, 0.6), hg(mu, -0.25), 0.3) * 4.0 * 3.14159265;
	// A light under the sheet lights its underside from the side; one below the horizon, from under.
	float under = smoothstep(0.15, -0.05, light_dir.y);
	vec3 direct = light_color * beer * mix(1.0, powder, 0.6) * phase * mix(1.0, 1.6, under);
	// We see the bases: thick cloud's are dark grey, thin edges take the sky's blue, the land's
	// warm light comes up under them.
	float belly = clamp(thick * (0.7 + coverage * 0.6), 0.0, 1.0);
	vec3 ambient = sky_light * mix(1.15, 0.45, belly) + ground_light * belly;
	vec3 col = direct + ambient;
	// A storm's cloud overhead: its base torn and lumped, darker the thicker.
	col *= mix(1.0, mix(1.15, 0.5, thick), gloom);
	vec2 off_flash = p - wind_offset - flash_at;
	col += flash * exp(-dot(off_flash, off_flash) / (3200.0 * 3200.0)) * (0.35 + thick) + flash * 0.14 * thick;
	// The rain under it hides its far base, and takes the flash's light as the cloud does.
	col = mix(col, sky_light * 0.8 + flash * 0.13, gloom * (1.0 - exp(-t / 11000.0)));
	float fade = exp(-t / mix(fade_distance, 60000.0, gloom));
	float a = clamp(c * opacity * fade * smoothstep(0.004, mix(0.05, 0.012, gloom), d.y), 0.0, 1.0);
	// The sheet over the head (it's nearer).
	float whole = a + head.a * (1.0 - a);
	ALBEDO = head.a > 0.0 ? (col * a + head.rgb * head.a * (1.0 - a)) / max(whole, 1e-4) : col;
	ALPHA = whole * (1.0 - veil);
}
