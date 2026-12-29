extends RefCounted
## Only the saloon's own paint and street-facing panes. The other buildings
## keep the library defaults, including panes that share the same dimensions.
const WORDS := {
	"front/window_808_154": ["BEER", "LAGER"],
	"front/window_488_154": ["LIQUORS", "WINES"],
	"front/window_151_154": ["MEALS", "HOT"],
	"side/window_353_170": ["TO LET", "ROOMS"],
	"side/window_713_170": ["DANCING", "CARDS"],
}
const LETTERS := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")


static func dress(saloon: Node3D) -> void:
	for part in ["exterior", "trim"]:
		var finish: Dictionary = saloon.finish(part)
		if not String(finish.get("entry", "")).begins_with("painted_"):
			continue
		var mat: ShaderMaterial = saloon._lib_material(finish, saloon.global_position.y)
		mat.set_shader_parameter(&"paint_color", Color("763d32" if part == "exterior" else "c2af89"))
		mat.set_shader_parameter(&"age", 0.55 if part == "exterior" else 0.64)
		mat.set_shader_parameter(&"paint_thin", 0.87)
		mat.set_shader_parameter(&"paint_relief", 0.92)
		mat.set_shader_parameter(&"paint_peel", 0.82)
		mat.set_shader_parameter(&"joint_dirt", 0.87)
		mat.set_shader_parameter(&"grain_contrast", 1.24)
		mat.set_shader_parameter(&"albedo_bias", 0.05)
	var local := {}
	for m: StructureMember in saloon.get_members():
		if m.kind != &"glass":
			continue
		var id := String(m.member_id).trim_prefix(String(saloon.structure_id) + "/")
		if not (id.begins_with("front/window_") or id.begins_with("side/window_")):
			continue
		var pane := m.drawn_node()
		if not pane or not pane.material_override is ShaderMaterial:
			continue
		_glaze(pane, id, local)


static func _glaze(pane: MeshInstance3D, id: String, local: Dictionary) -> void:
	var shared := pane.material_override
	if not local.has(shared):
		var glass := shared.duplicate() as ShaderMaterial
		glass.set_shader_parameter(&"tint", Color("374845"))
		glass.set_shader_parameter(&"clear_alpha", 0.12)
		glass.set_shader_parameter(&"film", 0.043)
		glass.set_shader_parameter(&"edges", 0.33)
		glass.set_shader_parameter(&"bottom", 0.28)
		glass.set_shader_parameter(&"frontage", true)
		local[shared] = glass
	pane.material_override = local[shared]
	var window := id.split("/lower/pane")
	if window.size() != 2 or not WORDS.has(window[0]) or pane.has_node("Lettering"):
		return
	# The street sees these two columns in reverse member order.
	if window[1] in ["0_0", "1_0"]:
		var column := int(window[1].get_slice("_", 0))
		_letter(pane, WORDS[window[0]][column], id.begins_with("side/"))


## Lettering follows its own destructible pane, just outside the glass.
static func _letter(pane: MeshInstance3D, word: String, side: bool) -> void:
	var ink := Label3D.new()
	ink.name = "Lettering"
	ink.text = word
	ink.font = LETTERS
	ink.font_size = 96
	ink.pixel_size = minf(0.00186, (0.54 if side else 0.73) / LETTERS.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	ink.shaded = true
	ink.double_sided = false
	ink.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	ink.modulate = Color("e8c782")
	ink.outline_size = 5
	ink.outline_modulate = Color("493426")
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.add_child(ink)
	var face := Basis(Vector3.UP, -PI * 0.5 if side else 0.0)
	ink.global_transform = Transform3D(face, pane.global_position + face.z * 0.006)
