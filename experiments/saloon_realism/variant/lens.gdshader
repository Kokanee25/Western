shader_type canvas_item;
render_mode unshaded;
uniform float falloff = 0.14;

void fragment() {
	// Optical falloff only at the outside of the image. No scene texture
	// lookup, extra blur, frame bars or screen-space tint over the centre.
	vec2 p = (UV-0.5) * vec2(1.68, 1.16);
	float vignette = smoothstep(0.12,1.13,dot(p,p));
	COLOR = vec4(0.012,0.009,0.007,vignette*falloff);
}
