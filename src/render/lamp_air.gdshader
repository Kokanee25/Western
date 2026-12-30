// Clear air round each lit lamp's flame (#2176; LampAir sets the lamps): no haze within `w` metres of each.
// The engine's fog lights each froxel at one point, moved every frame, and a lamp's light there is
// 1 / distance^falloff with nothing to stop it at the flame: a point a centimetre from a lamp that falls off as
// the inverse square (#1768) is lit ten thousand times a point a metre off, and the fog's own smoothing over
// frames kept that one froxel bright for a third of a second: the square that flashed by saloon B's chandelier.
// With no haze there the froxel takes no light at all that frame, and its mean over the frames is the haze round
// the flame, as it should be. (The fog's volumes are sampled at the same moved points as its lights.)
shader_type fog;

// xyz: a lamp's flame (world), w: the clear air's radius (m).
uniform vec4 lamps[32];
// How many of them are set. A float: a loop bound by an int uniform crashed llvmpipe (sun_shaft.gdshader's note).
uniform float count = 0.0;
// The haze taken away inside (more than any room's and any smoke's).
uniform float clear = 8.0;

void fog() {
	float gone = 0.0;
	for (int i = 0; i < 32; i++) {
		if (float(i) >= count) {
			break;
		}
		vec3 d = WORLD_POSITION - lamps[i].xyz;
		float r2 = lamps[i].w * lamps[i].w;
		gone = max(gone, 1.0 - smoothstep(r2 * 0.6, r2, dot(d, d)));
	}
	DENSITY = -clear * gone;
}
