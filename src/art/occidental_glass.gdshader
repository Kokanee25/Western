shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Cylinder glass. One shared material per pane size. The centre of the
// member gives each pane its own draw lines, even when the sash moves.
uniform sampler2D street : hint_screen_texture, repeat_disable, filter_linear;
uniform bool clean_glass = false;
uniform vec3 half_size = vec3(0.4, 0.5, 0.0015);
varying vec3 local;
varying vec2 offset;

void vertex() {
	local = VERTEX;
	offset = fract(MODEL_MATRIX[3].xy * vec2(1.71, 0.83) + MODEL_MATRIX[3].z * 0.71) * 17.0;
}

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(cell), grain(cell + vec2(1.0, 0.0)), t.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0)), t.x), t.y);
}

void fragment() {
	bool wide = half_size.x > half_size.z;
	vec2 p = vec2(wide ? local.x : local.z, local.y);
	vec2 clearance = vec2(max(half_size.x, half_size.z), half_size.y) - abs(p);
	float edge = min(clearance.x, clearance.y);
	vec2 q = p + offset;
	// Uneven draw thickness and a shallow bow down each sheet.
	float drawn = noise2(q * vec2(21.0, 1.6));
	vec2 bend = vec2(drawn + 0.34 * sin(q.y * 7.0 + q.x * 14.0) - 0.5,
		noise2(q * vec2(3.5, 6.5)) - 0.5);
	vec3 across = wide ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 slope = mat3(VIEW_MATRIX * MODEL_MATRIX) * (across * bend.x + vec3(0.0, bend.y, 0.0));
	NORMAL = normalize(NORMAL + slope * (clean_glass ? 0.021 : 0.058));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float grazing = pow(1.0 - facing, 3.0);
	float streak = smoothstep(0.59, 0.87, noise2(q * vec2(106.0, 3.2)));
	float sill = exp(-max(p.y + half_size.y, 0.0) * 10.0);
	float dirt = clamp((0.49 * exp(-max(edge, 0.0) * 22.0) + 0.31 * sill
		+ 0.093 * streak) * (0.51 + noise2(q * 39.0)), 0.0, 0.91);
	// Refract a little of the real room. Taper at the putty to avoid
	// pulling the jamb or painted lettering across the pane.
	vec2 delta = slope.xy * (0.0031 + 0.003 * grazing) * smoothstep(0.0, 0.035, edge);
	if (clean_glass) {
		// Wiped centres still have putty dust at the edges and a dirty sill.
		delta *= 0.28;
		dirt *= mix(0.37, 1.0, max(sill, 1.0 - smoothstep(0.0, 0.04, edge)));
	}
	vec3 through = textureLod(street, SCREEN_UV + delta, 0.0).rgb;
	float clear = (1.0 - dirt) * (1.0 - 0.89 * grazing);
	EMISSION = through * vec3(0.82, 0.925, 0.89) * clear;
	ALBEDO = mix(vec3(0.014, 0.029, 0.033), vec3(0.24, 0.181, 0.101), dirt);
	ROUGHNESS = 0.055 + 0.039 * drawn + 0.53 * dirt;
	SPECULAR = mix(0.83, 0.25, dirt);
	ALPHA = 0.59 + 0.39 * (1.0 - clear);
	if (clean_glass) {
		// Let the real room show through at normal incidence. At a
		// glancing angle the reflection takes over across the whole pane.
		ALPHA = mix(0.23, 0.95, 1.0 - clear);
		SPECULAR = mix(0.54, 0.26, dirt);
	}
}
