shader_type spatial;
render_mode cull_disabled;

// The same gust runs down both streets. UV.x is flexibility, UV.y is
// the phase of one leaf or stem. The shadow pass sees the same displacement.
uniform float study_time = -1.0;
uniform bool foothills = false;
uniform bool grass = false;
uniform bool summer = false;
uniform bool cottonwood = false;
uniform bool branch_light = false;
uniform bool leaf_detail = false;
uniform bool canopy = false;
varying vec3 pigment;

void vertex() {
	float t = (study_time < 0.0 ? TIME : study_time) * 1.57079633;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(t - p.x * 0.53 + p.z * 0.37) + 0.35 * sin(t * 2.0 - p.z * 1.2);
	float rustle = sin(t * 5.0 + UV.y);
	float bend = UV.x * (wind + 0.28 * rustle);
	if (foothills) {
		// Broad travelling fronts with quieter spells, then flutter at the tips.
		float gust = smoothstep(-0.86, 0.84, sin(t - 0.21 * p.x + 0.15 * p.z));
		bend *= mix(0.29, 1.42, gust);
		float twist = UV.x * sin(3.0 * t + 0.6 * p.x + UV.y) * (0.25 + gust);
		VERTEX.z += twist * (grass ? 0.028 : 0.018);
		NORMAL = normalize(NORMAL + vec3(twist * 0.17, 0.0, twist * 0.22));
	}
	VERTEX += vec3(0.098, -0.017, 0.036) * bend;
	pigment = COLOR.rgb * (1.0 + 0.08 * rustle * UV.x);
	if (summer) {
		// Coherent patches of silver and olive, with less random
		// variation from one leaf to the next. Keep the lower blades cool.
		float clump = sin(p.x * 2.6 + p.z * 1.9) * cos(p.z * 3.8 + p.y * 2.4);
		pigment *= mix(vec3(0.53, 0.64, 0.60), vec3(1.07, 0.98, 0.79), 0.5 + 0.5 * clump);
		if (grass) {
			pigment *= mix(vec3(0.57, 0.67, 0.61), vec3(1.05), smoothstep(0.0, 0.51, UV.x));
		}
	}
	if (cottonwood) {
		// Soft sky occlusion inside the crown. Keep the low, outer
		// leaves translucent when viewed from the road looking up.
		float open = smoothstep(0.74, 4.9, length(VERTEX.xz) + 0.45 * (VERTEX.y - 4.1));
		pigment *= mix(vec3(0.55, 0.70, 0.65), vec3(1.16, 1.21, 0.93), open);
	} else if (canopy) {
		// Lower leaves near the leader receive less sky than exposed tips.
		float edge = smoothstep(1.0, 4.6, length(VERTEX.xz));
		float top = smoothstep(5.5, 10.0, VERTEX.y);
		pigment *= mix(vec3(0.32, 0.44, 0.48), vec3(0.96, 1.05, 1.04), max(edge, top));
	}
	if (leaf_detail && !cottonwood) {
		// Keep neighbouring leaves in the same pocket of light. Use the
		// undeformed position so colour stays with the branch in wind.
		float pocket = 0.5 + 0.5 * sin(p.x * 1.65 + p.y * 2.1) * cos(p.z * 2.65 - p.y);
		float tip = smoothstep(0.32, 0.86, UV.x);
		if (grass) {
			pigment *= mix(vec3(0.48, 0.55, 0.58), vec3(0.92, 0.86, 0.69), tip);
		} else if (branch_light) {
			float outer = smoothstep(2.1, 5.3, length(VERTEX.xz) + 0.43 * (VERTEX.y - 5.0));
			float sky = clamp(outer * 0.64 + 0.5 * pocket, 0.0, 1.0);
			pigment *= mix(vec3(0.42, 0.61, 0.76), vec3(1.12, 1.04, 0.72), sky);
			pigment *= 0.78 + 0.32 * tip;
		}
	}
}

void fragment() {
	if ((!FRONT_FACING && !branch_light) || (cottonwood && dot(NORMAL, VIEW) < 0.0)) {
		NORMAL = -NORMAL;
	}
	ALBEDO = pigment;
	ROUGHNESS = 0.88;
	SPECULAR = 0.12;
	BACKLIGHT = pigment * (grass ? 0.24 : (branch_light ? (leaf_detail ? 0.61 : 0.38) : 0.55));
	if (cottonwood) {
		BACKLIGHT = pigment * vec3(1.32, 1.52, 0.82);
		ROUGHNESS = 0.69;
		SPECULAR = 0.21;
	}
}
