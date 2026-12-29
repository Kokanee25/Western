extends RefCounted
## Local materials for the two painted street fronts. Preserve the building
## library's choice of paint and leave the inside copies and other lots alone.
const WOOD := preload("res://src/art/occidental_wood.gd")


static func dress(saloon: Node3D, street: ValleyStreetDressing) -> void:
	_paint(saloon, 1.0)
	var hotel := saloon.get_parent().get_node_or_null("Building_hotel") as Node3D
	if hotel:
		_paint(hotel, 0.61)
	var walk := street.town.get_node("Walk_saloon") as Boardwalk
	for m: StructureMember in walk.get_members():
		var wood := m.drawn_material() as ShaderMaterial
		if wood and wood.get_shader_parameter(&"patina") == true:
			wood.set_shader_parameter(&"street_wear", 0.84)
	for item in street.made:
		if item.node is WaterTrough and item.at.x > 17.0 and item.at.x < 22.0:
			_trough(item.node)


static func _paint(house: Node3D, exposure: float) -> void:
	for part in ["exterior", "trim"]:
		var finish: Dictionary = house.finish(part)
		if not String(finish.get("entry", "")).begins_with("painted_"):
			continue
		var paint: ShaderMaterial = house._lib_material(finish, house.global_position.y)
		paint.set_shader_parameter(&"street_wear", exposure)
		paint.set_shader_parameter(&"paint_brush", 0.88)
		paint.set_shader_parameter(&"paint_crack", exposure)
		paint.set_shader_parameter(&"paint_relief", 0.91)
		paint.set_shader_parameter(&"joint_dirt", 0.95)
		paint.set_shader_parameter(&"normal_strength", 1.25)


## The reservoir, skids and breakable pieces stay in place. Only its boards
## take the darker, water-worn pine. Each plank has its own grain direction.
static func _trough(trough: WaterTrough) -> void:
	var wood := WOOD._pine(0.88)
	wood.set_shader_parameter(&"street_wear", 0.95)
	wood.set_shader_parameter(&"trough_base", trough.global_position.y)
	wood.set_shader_parameter(&"checks", 0.84)
	for m: StructureMember in trough.get_members():
		trough.unbatch(m)
		PropKit.dress_lib(m, "lib:rough_pine_batten/old")
		m.drawn_node().material_override = wood


static func relief(saloon: Node3D, street: ValleyStreetDressing, grove: Node3D) -> void:
	for house in [saloon, saloon.get_parent().get_node_or_null("Building_hotel")]:
		if house:
			for part in ["exterior", "trim"]:
				var finish: Dictionary = house.finish(part)
				if String(finish.get("entry", "")).begins_with("painted_"):
					house._lib_material(finish, house.global_position.y).set_shader_parameter(&"wane", true)
	var walk := street.town.get_node("Walk_saloon") as Boardwalk
	for m: StructureMember in walk.get_members():
		var part := String(m.member_id).get_slice("/", 1)
		if part == "plank" or part == "fascia":
			var mat := m.drawn_material() as ShaderMaterial
			if mat and mat.get_shader_parameter(&"patina") == true:
				mat.set_shader_parameter(&"wane", true)
		if part == "step" or part == "end_step":
			# Patina has already oriented and unbatched both flights.
			var s := m.size
			if part == "end_step":
				s = Vector3(s.z, s.y, s.x)
			var p := m.global_position
			var grain := float(posmod(hash(m.member_id), 100000)) / 100000.0
			m.drawn_node().mesh = WOOD._step(s, grain, ValleyTerrain.main().height(p.x, p.z), true, true, true)
	preload("res://src/art/occidental_meadow.gd").plant(grove)


## The chipped edges previously opened sight lines through the hotel.
## Let the long edges lap behind one another, then shade the joint on
## the face. Keep the gaps between actual floorboards and stair treads.
static func detail(saloon: Node3D, grove: Node3D) -> void:
	for house in [saloon, saloon.get_parent().get_node_or_null("Building_hotel")]:
		if not house:
			continue
		var finish: Dictionary = house.finish("exterior")
		if String(finish.get("entry", "")).begins_with("painted_"):
			var paint: ShaderMaterial = house._lib_material(finish, house.global_position.y)
			paint.set_shader_parameter(&"joint_close", 0.006)
			paint.set_shader_parameter(&"lap_wear", true)
	for mi: MeshInstance3D in grove.find_children("*", "MeshInstance3D", true, false):
		var wind := mi.material_override as ShaderMaterial
		if wind and wind.shader == preload("res://src/art/occidental_wind.gdshader"):
			wind.set_shader_parameter(&"leaf_detail", true)
		if mi.name == &"Bark" and mi.material_override is StandardMaterial3D:
			var bark := mi.material_override as StandardMaterial3D
			bark.roughness_texture = preload("res://assets/textures/scans/Wood086/rough.jpg")
			bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			bark.uv1_scale = Vector3(1.62, 0.84, 1.62)
			bark.normal_scale = 1.48
