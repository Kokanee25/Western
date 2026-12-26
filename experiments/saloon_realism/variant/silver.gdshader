shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// One reflected camera serves every coplanar pane of the back bar.
// Aged silver darkens mostly where moisture reaches the edge of the glass.
uniform sampler2D reflected : source_color, filter_linear, repeat_disable;
uniform sampler2D scuff : filter_linear_mipmap, repeat_enable;
varying vec2 coordinates;

void vertex() {
	coordinates = (MODEL_MATRIX * vec4(VERTEX,1.0)).zy;
}

void fragment() {
	vec2 grain = texture(scuff, coordinates * vec2(0.51, 0.83)).rg - 0.5;
	vec2 pick = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + grain * 0.003;
	vec3 image = texture(reflected, pick).rgb;
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float fade = smoothstep(0.0, 0.09, edge + 0.11 * grain.x);
	vec3 patina = mix(vec3(0.006, 0.004, 0.003), vec3(0.017, 0.020, 0.019), fade);
	ALBEDO = image * vec3(0.54, 0.63, 0.59) * (0.22 + fade * 0.78) + patina * 0.42;
}
