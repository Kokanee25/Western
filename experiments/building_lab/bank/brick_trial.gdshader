shader_type spatial;
// A TRIAL brick for the bank's lab renders only (#2187): common bond (a course of headers every sixth), lime joints, in
// the building's space. The game has no brick finish yet; the library's brick is a step of its own (README).
uniform mat4 to_building;
uniform vec3 inside_lo;
uniform vec3 inside_hi;
uniform vec4 vault;
varying vec3 bp;
varying vec3 bn;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	mat4 m = to_building * MODEL_MATRIX;
	bp = (m * vec4(VERTEX, 1.0)).xyz;
	bn = normalize(mat3(m) * NORMAL);
}

void fragment() {
	vec3 n = normalize(bn);
	vec3 q = bp + n * 0.01;
	vec2 uv = abs(n.x) > 0.5 ? vec2(bp.z, bp.y) : (abs(n.y) > 0.5 ? bp.xz : vec2(bp.x, bp.y));
	float course = 0.067;
	float row = floor(uv.y / course);
	bool head = mod(row, 6.0) < 0.5;
	float len = head ? 0.107 : 0.213;
	float off = head ? 0.05 : (mod(row, 2.0) < 0.5 ? 0.0 : 0.107);
	float col = floor((uv.x + off) / len);
	vec2 f = vec2(fract((uv.x + off) / len) * len, fract(uv.y / course) * course);
	vec2 e = min(f, vec2(len, course) - f);
	float px = max(fwidth(uv.x), fwidth(uv.y));
	float joint = 1.0 - smoothstep(0.004, 0.006 + px, min(e.x, e.y));
	joint *= clamp(0.02 / max(px, 0.001), 0.15, 1.0);
	float r = h(vec2(col, row));
	vec3 brick = mix(vec3(0.30, 0.115, 0.07), vec3(0.42, 0.18, 0.105), r);
	brick *= 0.88 + 0.2 * h(floor(uv * 3.0));
	vec3 c = mix(brick, vec3(0.46, 0.41, 0.34), joint);
	bool in_room = all(greaterThan(q, inside_lo)) && all(lessThan(q, inside_hi));
	bool in_vault = q.x > vault.x && q.z > vault.y && q.x < vault.z && q.z < vault.w && q.y < 5.0;
	if (in_room && !in_vault) {
		c = vec3(0.56, 0.51, 0.40) * (0.95 + 0.08 * h(floor(uv * 2.0)));
		if (bp.y < inside_lo.y + 1.0) { c *= 0.78; }
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
