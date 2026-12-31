extends RefCounted
## Keep the experiment local to the two existing Valley materials. In particular,
## let their owners continue updating the sun and rain on the original resources.
const PROFILE := "float road_profile("
const FRAGMENT := "void fragment() {"
const SURFACE := "vec3 col = g.albedo;"
const WEAR := "res://lighting-1/earth/wear.png"
const LAYERS := "res://lighting-1/earth/road.gdshaderinc"

var _original: Shader
var _revised: Shader
var _materials: Array[ShaderMaterial] = []


func apply() -> void:
	if not ValleyWorld.ground_art_default:
		return
	var art := ValleyGroundArt.main()
	if not art.ready or art.material.shader != art.tile_material.shader:
		return
	_original = art.material.shader
	var base := _original.code
	# Reuse the game's terrain shader, including its parallax, shadows and wetness.
	# Leave it intact if a later game revision has moved any of the insertion points.
	for hook: String in [PROFILE, FRAGMENT, SURFACE]:
		if base.count(hook) != 1:
			push_warning("Main Street ground skipped. Valley shader changed at " + hook)
			return
	var layers := load(LAYERS) as ShaderInclude
	var wear := load(WEAR) as Texture2D
	if not layers or not wear:
		return
	base = base.replace(PROFILE, "float valley_profile(")
	base = base.replace(FRAGMENT, layers.code + "\n" + FRAGMENT)
	base = base.replace(SURFACE, """
	if (cls > 0.5 && cls < 1.5 && on_road > 0.0) {
		street_soil(g, txz, on_road, travel, rut_h, gather, px);
	}
	""" + SURFACE)
	_revised = Shader.new()
	_revised.code = base
	_revised.set_default_texture_parameter(&"street_wear", wear)
	_materials.assign([art.material, art.tile_material])
	for material in _materials:
		material.shader = _revised


func dispose() -> void:
	for material in _materials:
		if material.shader == _revised:
			material.shader = _original
	_materials.clear()
