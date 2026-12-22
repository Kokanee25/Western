shader_type fog;

// A dust storm's air (`try weather`, #1825): one volume round the eye, thick everywhere under the open sky and none in the
// rooms near you (`room_n`: each its inverse frame and half its size). `glow` is the sky's own light that the dust hands on
// from every side (the engine's fog takes the lamps' and the sun's light, not the sky's), so it's as bright as the sky is.

uniform float thick = 0.0;
uniform vec3 dust : source_color = vec3(0.66, 0.47, 0.29);
uniform vec3 glow = vec3(0.0);
uniform sampler3D shape : repeat_enable, filter_linear;
uniform vec3 drift = vec3(0.0);
uniform mat4 room_in[6];
uniform vec3 room_half[6];
uniform int rooms = 0;

void fog() {
	float d = thick;
	for (int i = 0; i < rooms; i++) {
		vec3 p = abs((room_in[i] * vec4(WORLD_POSITION, 1.0)).xyz) - room_half[i];
		if (max(p.x, max(p.y, p.z)) < 0.0) {
			d = 0.0;
		}
	}
	// It comes in gusts: thicker and thinner sheets of it going by.
	float g = texture(shape, (WORLD_POSITION - drift) / vec3(26.0, 13.0, 26.0)).r;
	d *= 0.55 + 0.9 * g;
	DENSITY = d;
	ALBEDO = dust;
	EMISSION = d > 0.0 ? glow : vec3(0.0);  // (what the eye gets through a depth of it: the engine weighs it by the density)
}
