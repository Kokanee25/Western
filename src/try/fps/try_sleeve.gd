class_name TrySleeve
## The sleeve's material with ChatGPT's folds (sleeve_folds.gdshader, #2091 behind `try fps`): the
## game's own cloth material (its weave, grime and tint kept), drawn by the try shader. A copy for each sleeve mesh (its `sway` is a
## material uniform, not an instance one).
extends RefCounted

const SHADER := "res://src/try/fps/sleeve_folds.gdshader"

static func folded(own: ShaderMaterial, cuff: bool) -> ShaderMaterial:
	var m := own.duplicate() as ShaderMaterial
	m.shader = load(SHADER) as Shader
	# Named, since a copy made where nothing is drawn (the tests) carries no parameters over.
	for p: String in ["albedo_tex", "normal_tex", "orm_tex", "tint", "normal_strength", "specular"]:
		var v: Variant = own.get_shader_parameter(p)
		if v != null:
			m.set_shader_parameter(p, v)
	m.set_shader_parameter("linen", cuff)
	return m
