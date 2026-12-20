// The cuff and sleeve of ChatGPT's hands (TryRig, `try fps on`, #2091): ChatGPT's own cloth shader
// from its playable first-person project (the private Studio's `chatgpt/fps-1`,
// fps/src/weapons/sleeve.gdshader; made by ChatGPT, its numbers kept): its fabric texture, ridges
// along the forearm that deepen as the arm moves (`sway`'s length) and their shading. `linen` is the
// shirt's cuff, whose folds are a quarter of the wool's. One change: `sway` is a material uniform,
// not an instance one (#1270's budget): each sleeve mesh has its own material and SleeveSway sets it.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool linen = false;
uniform vec3 sway = vec3(0.0);
varying float shading;

void vertex() {
	float t = COLOR.a;
	float x = VERTEX.z + 0.009 * sin(44.0 * VERTEX.y + 0.6) + 0.004 * sin(81.0 * VERTEX.x);
	float compress = clamp(length(sway) * 62.0, 0.0, 1.0);
	float phase = 110.0 * x + 30.0 * VERTEX.y + 26.0 * sway.y;
	float ridge = 0.0025 * sin(phase) + 0.00165 * sin(164.0 * x - 30.0 * VERTEX.x)
			- 0.0023 * exp(-pow(abs((x - 0.146) / 0.008), 2.0));
	VERTEX += t * NORMAL * ridge * (linen ? 0.22 : 0.8 + 0.43 * compress);
	shading = 1.0 + t * 0.10 * sin(phase + 1.57);
	VERTEX += sway * t;
}

void fragment() {
	ALBEDO = texture(fabric, UV).rgb * (linen ? vec3(0.81, 0.73, 0.61) : vec3(0.84, 0.75, 0.69)) * shading;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}
