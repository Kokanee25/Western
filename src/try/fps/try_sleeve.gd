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


## True for a material SleeveSway moves by its own `sway` uniform (the try shaders: the folds on the
## game's sleeve, and ChatGPT's own hands' cloth), not by an instance uniform.
static func sways_by_material(m: Material) -> bool:
	var sm := m as ShaderMaterial
	return sm != null and sm.shader != null and sm.shader.resource_path in [SHADER, TryRig.CLOTH_SHADER]
