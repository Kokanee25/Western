// The cloth on your own arms (#1557): the shirt's cuff and the coat's sleeve of the first-person hands
// (tools/blender/fp_arms.py, HeldHand). The weave's albedo, normal and roughness; the grime and the
// folds' shading multiply it from the vertex colours; no gloss (wool and homespun have no highlight:
// the old tube's sheen was half of why it read as a pipe). The vertex colour's alpha is how far each
// point swings with the sway (SleeveSway sets `sway`, metres in the mesh's own space, per instance).
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float normal_strength = 1.0;
uniform float specular = 0.12;
instance uniform vec3 sway = vec3(0.0);

void vertex() {
	VERTEX += sway * COLOR.a;
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint * COLOR.rgb;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = texture(orm_tex, UV).g;
	SPECULAR = specular;
	METALLIC = 0.0;
}
