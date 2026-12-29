shader_type spatial;
render_mode cull_disabled;
// Faded ticking above a dark valance. UV.y runs from the wall to the
// roller (0..1), then down to the scalloped hem (1..2).
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform vec3 dye : source_color = vec3(0.125, 0.263, 0.235);
uniform vec3 flax : source_color = vec3(0.87, 0.77, 0.57);

void fragment() {
	float fade = texture(noise_map, UV * vec2(1.35, 0.38)).r;
	float dirt = texture(noise_map, UV * vec2(4.6, 1.72)).r;
	float panel = abs(fract(UV.x * 8.0) - 0.5);
	float aa = clamp(fwidth(UV.x) * 4.0, 0.002, 0.16);
	float stripe = 1.0 - smoothstep(0.15 - aa, 0.15 + aa, panel);
	float piping = 1.0 - smoothstep(0.016, 0.032, abs(UV.y - 1.89));
	float border = 1.0 - smoothstep(0.0, 0.024, abs(UV.y - 1.055));
	float tape = UV.y < 1.0 ? stripe : max(border, piping);
	vec3 cloth = mix(dye, flax, tape);
	ALBEDO = cloth * (0.60 + 0.55 * fade + 0.26 * dirt) + vec3(0.029, 0.021, 0.014) * fade;
	ROUGHNESS = 0.94;
	SPECULAR = 0.13;
	BACKLIGHT = ALBEDO * 0.32;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
