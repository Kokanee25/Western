// The cloth on your own arms with ChatGPT's folds (the playable first-person project, `chatgpt/fps-1`
// in the private Studio; made by ChatGPT, ported for #2091 behind `try fps`): the game's own sleeve
// shader (src/bodies/shaders/held_cloth.gdshader: the weave, the grime, the sway) with ChatGPT's
// ridges added along the forearm, which deepen as the arm moves (`sway`'s length), and their shading.
// `linen` is the shirt's cuff, whose folds are a quarter of the wool's.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float normal_strength = 1.0;
uniform float specular = 0.12;
uniform bool linen = false;
// Not an instance uniform (#1270's budget): TrySleeve gives each sleeve mesh its own material copy and
// SleeveSway sets `sway` on it.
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
	ALBEDO = texture(albedo_tex, UV).rgb * tint * COLOR.rgb * shading;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = texture(orm_tex, UV).g;
	SPECULAR = specular;
	METALLIC = 0.0;
}
