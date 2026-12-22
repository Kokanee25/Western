shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Salt Creek in flood (#1825): thick brown water, opaque a hand down, its surface broken by the current: long
// ridges down the run and chop across it, foam drawn out in streaks where it's fastest and along the banks. `run` is
// how far it has flowed (WeatherCreek moves it: it stops with the game). UV: metres across from the middle, and along.

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform float run = 0.0;
uniform float rough_water : hint_range(0.0, 1.0) = 0.6;
uniform vec3 silt : source_color = vec3(0.36, 0.25, 0.155);
uniform vec3 foam : source_color = vec3(0.62, 0.53, 0.42);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float surface(vec2 p) {
	// The slow boils, the ridges down the run, the chop.
	float a = noise(vec2(p.x * 0.45, (p.y - run * 0.8) * 0.22));
	float b = noise(vec2(p.x * 1.6 + a, (p.y - run) * 0.55));
	float c = noise(vec2(p.x * 4.5, (p.y - run * 1.15) * 2.6 + b * 2.0));
	return a * 0.5 + b * 0.34 + c * 0.16 * (0.4 + rough_water);
}

void fragment() {
	float e = 0.08;
	float h = surface(UV);
	float hx = surface(UV + vec2(e, 0.0));
	float hy = surface(UV + vec2(0.0, e));
	float far = length(VERTEX);
	float bump = mix(0.05, 0.16, rough_water) * exp(-far / 60.0) + 0.012;
	vec3 n = normalize(vec3(-(hx - h) / e * bump, 1.0, -(hy - h) / e * bump) );
	vec3 world_n = normalize(TANGENT * n.z + BINORMAL * n.x + NORMAL * n.y);
	// How much water's under it here.
	float d = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float deep = max(-v.z / v.w + VERTEX.z, 0.0);
	float streak = smoothstep(0.60, 0.82, noise(vec2(UV.x * 2.2, (UV.y - run) * 0.16)) * 0.6 + h * 0.55);
	float edge = smoothstep(0.35, 0.05, deep) * smoothstep(0.45, 0.7, noise(vec2(UV.x * 3.0, (UV.y - run * 0.5) * 0.9)));
	float white = clamp(streak * rough_water + edge * 0.5, 0.0, 1.0) * smoothstep(0.35, 0.65, noise(vec2(UV.x * 9.0, (UV.y - run) * 3.0)));
	ALBEDO = mix(silt * mix(0.72, 1.1, h), foam, white * 0.8);
	ROUGHNESS = mix(0.16, 0.75, white);
	SPECULAR = 0.5;
	NORMAL = FRONT_FACING ? world_n : -world_n;
	ALPHA = clamp(deep * 7.0, 0.0, 1.0);
}
