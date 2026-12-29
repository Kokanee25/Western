shader_type spatial;
render_mode cull_disabled;
// Faded ticking above a dark valance. UV.y runs from the wall to the
// roller (0..1), then down to the scalloped hem (1..2).
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform vec3 dye : source_color = vec3(0.125, 0.263, 0.235);
uniform vec3 flax : source_color = vec3(0.87, 0.77, 0.57);

uniform bool wind = false;
uniform bool loose = false;
uniform vec3 roller_shift;
uniform vec3 roller_slope;
uniform float roller_end = 0.0;
uniform float study_time = -1.0;
uniform vec2 impact;
uniform float strain = 0.0;

void vertex() {
	if (wind) {
		// The same four-second wave and travelling front as the cottonwoods.
		float t = (study_time < 0.0 ? TIME : study_time) * 1.57079633;
		vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float wave = sin(t - p.x * 0.53 + p.z * 0.37) + 0.35 * sin(t * 2.0 - p.z * 1.2);
		float gust = smoothstep(-0.86, 0.84, sin(t - 0.21 * p.x + 0.15 * p.z));
		float flutter = sin(5.0 * t - 6.1 * p.x + 4.0 * UV.y);
		float billow = (wave + 0.24 * flutter) * mix(0.25, 1.0, gust);
		// Neither pinned seam moves. The painted name stays on the stiff
		// band around the roller, above the freely scalloping hem.
		float span = sin(3.14159265 * clamp(UV.y, 0.0, 1.0));
		float hem = smoothstep(1.65, 2.0, UV.y);
		float pulled = strain * exp(-dot((UV - impact) * vec2(4.5, 1.8),
				(UV - impact) * vec2(4.5, 1.8))) * smoothstep(0.0, 0.43, span);
		VERTEX.y += span * billow * (loose ? 0.022 : 0.055) + hem * abs(billow) * 0.033 - pulled;
		VERTEX.z += billow * (0.085 * hem + (loose ? 0.12 * span : 0.0));
		// A gust can push the wall flap against the timber. Leave the
		// stitched edge in place while keeping the folds outside the beam.
		if (loose && roller_end < 0.5) {
			VERTEX.z = max(VERTEX.z, 0.055 * smoothstep(0.0, 0.12, -VERTEX.y));
		}
		// Keep the free ends inside the front roller as they swing down.
		if (loose && VERTEX.y < -0.54) {
			float over = max(0.0, VERTEX.z - 1.185);
			VERTEX.z -= over * 1.35 * smoothstep(0.54, 0.59, -VERTEX.y);
		}
		float reach = loose ? roller_end : clamp(UV.y, 0.0, 1.0);
		vec3 delta = roller_shift + roller_slope * ((UV.x - 0.5) * 2.98);
		VERTEX += reach * delta;
		if (loose) {
			VERTEX.x += UV2.x * 0.027 * (flutter + wave);
			VERTEX.z += UV2.x * 0.042 * billow;
		}
		NORMAL.x -= reach * dot(roller_slope, NORMAL);
		if (!loose && UV.y < 1.0) NORMAL.z -= dot(delta, NORMAL) / 1.21;
		NORMAL = normalize(NORMAL + vec3(0.095 * flutter * (span + hem), 0.0,
				0.14 * billow * span));
	}
}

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
	if (loose && UV2.y > 0.5) {
		ALBEDO = mix(ALBEDO, flax, 0.47 + 0.25 * UV2.x);
	}
	ROUGHNESS = 0.94;
	SPECULAR = 0.13;
	BACKLIGHT = ALBEDO * 0.32;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
