extends RefCounted
## The lab draws one replaceable visual for each bottle at its kit pivot.
const Shapes := preload("res://experiments/saloon_realism/variant/bottle_shapes.gd")
const Labels := preload("res://experiments/saloon_realism/variant/labels.gd")
const GLASS := preload("res://experiments/saloon_realism/variant/bottle_wall.gdshader")
const SPIRITS := preload("res://experiments/saloon_realism/variant/spirits.gdshader")
# Glass tint, absorption, liquor and capsule.
const TYPES := {
	"liquor_quart":["956131",0.67,"94551c","6d2117"],
	"liquor_quart_flint":["cde2cc",0.25,"ab6b22","552c1c"],
	"liquor_flask":["9a6a34",0.66,"995b19","37503c"],
	"beer_bottle":["73401b",0.67,"7a340c","714636"],
	"bitters_bottle":["7e4319",0.54,"82280d","a24821"],
	"gin_case_bottle":["297044",0.72,"27563a","3b4031"],
	"ginger_beer_bottle":["d4af82",0.54,"846651","714522"],
	"decanter":["d8e7e5",0.20,"ab691a","ac7626"]
}
var shapes := Shapes.new()
var labels := Labels.new()
var finishes := {}
var sizes := {}
var counts := {}


func _solid(color: String, roughness: float, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = roughness
	mat.metallic = metal
	return mat


func _mats(kind: String, i: int) -> Dictionary:
	var group := kind + str(i%3)
	if not finishes.has(group):
		var recipe: Array = TYPES[kind]
		var glass := ShaderMaterial.new()
		glass.shader = GLASS
		glass.set_shader_parameter("beer_glass",Color(recipe[0]))
		glass.set_shader_parameter("dark",recipe[1])
		glass.set_shader_parameter("seed",float(i%3)*3.3)
		glass.render_priority = 1
		var liquid := ShaderMaterial.new()
		liquid.shader = SPIRITS
		liquid.set_shader_parameter("spirit",Color(recipe[2]))
		var seal := _solid(recipe[3],0.52)
		if kind == "ginger_beer_bottle":
			seal.roughness = 0.32
		finishes[group] = {"glass":glass,"liquid":liquid,"seal":seal,
			"cork":_solid("a37b50",0.89),"stone":_solid("e2c99b",0.34),
			"accent":_solid("d2a45d",0.31,0.73)}
	var materials: Dictionary = finishes[group].duplicate()
	if kind != "decanter":
		materials.paper = labels.paper(kind,i)
	return materials


func make(kind: String, featured := false) -> Node3D:
	if not sizes.has(kind):
		var path := "res://assets/props/kit/"+kind+".json"
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		assert(spec.kind == "shatters")
		sizes[kind] = Vector3(spec.size[0],spec.size[1],spec.size[2])
	var variant_id := int(counts.get(kind,0))
	counts[kind] = variant_id+1
	if featured:
		variant_id = 0
	return shapes.build(kind,variant_id,sizes[kind],_mats(kind,variant_id))
