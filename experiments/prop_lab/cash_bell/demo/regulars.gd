extends RefCounted
## One library per shop. The source scene is the untouched Tuttle pose.
## All cups share one material and atlas. Only the 32 front quads change UVs.
var owners: Dictionary = {}
var _cups: Dictionary = {}
var _template: Node3D

func load_set(path: String) -> Error:
	var roster = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("regulars.json")))
	if not roster is Array or roster.size() != 16:
		return ERR_INVALID_DATA
	var entries := {}
	var seen := {}
	for person in roster:
		var tile := int(person.tile)
		if tile < 0 or tile > 15 or seen.has(tile) or entries.has(person.id):
			return ERR_INVALID_DATA
		entries[person.id] = person
		seen[tile] = true
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var result := doc.append_from_file(path.path_join("shaving_mug.glb"), state)
	if result != OK:
		return result
	var new_root := doc.generate_scene(state) as Node3D
	if not new_root:
		return ERR_INVALID_DATA
	if not new_root.has_node("cup") or not new_root.has_node("soap"):
		new_root.free()
		return ERR_INVALID_DATA
	if is_instance_valid(_template):
		_template.free()
	_template = new_root
	owners = entries
	_cups.clear()
	return OK

func _cup_for(tile: int) -> Mesh:
	if _cups.has(tile):
		return _cups[tile]
	var source := (_template.get_node("cup") as MeshInstance3D).mesh
	if tile == 0:
		return source
	var arrays := source.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV].duplicate()
	var shift := Vector2(256 * (tile % 4), 168 * floori(tile / 4.0)) / 1024.0
	for i in uv.size():
		if uv[i].y < 0.16:
			uv[i] += shift
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, source.surface_get_material(0))
	_cups[tile] = mesh
	return mesh

func make_mug(person_id: String) -> Node3D:
	if not owners.has(person_id):
		return null
	var person: Dictionary = owners[person_id]
	var mug := _template.duplicate() as Node3D
	mug.name = "mug_" + person_id
	mug.set_meta("person_id", person_id)
	mug.set_meta("slot", int(person.slot))
	(mug.get_node("cup") as MeshInstance3D).mesh = _cup_for(int(person.tile))
	var soap := mug.get_node("soap") as MeshInstance3D
	var amount := clampf(person.soap, 0.1, 1.0)
	soap.scale.y = amount
	soap.position.y = 0.016 * (1.0 - amount)
	return mug

## Slots 1–4 across the top left to right as seen from the customer side.
func shelf_point(person_id: String) -> Vector3:
	var j := int(owners[person_id].slot) - 1
	return Vector3((j % 4 - 1.5) * 0.138, -0.509 + (4 - floori(j / 4.0)) * 0.159, 0.118)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_template):
		_template.free()
