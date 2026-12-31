extends RefCounted
## Load the existing bay atlas once for both materials. Only wake the listed
## saloon members, never the whole structure. See surfaces-1/README.md.
const ATLAS := "res://surfaces-1/saloon-bay.png"
const PAINT := preload("res://lighting-1/paint.gdshader")
const FRONT := "valley_saloon/front/"
const WINDOW := "window_808_154/"
const TRIM := "trim_808_154/"
const JAMB := Vector4(704, 0, 64, 1920)
const HEAD := Vector4(0, 2624, 832, 64)
const SILL := Vector4(0, 2560, 832, 64)
const POST := Vector4(384, 0, 80, 1920)

var _house: FalseFrontBuilding
var _loading := false
var _failed := false
var _painted := false
var _contacts := false
var _refined := true
var _trim: Array[StructureMember] = []
var _bounds := PackedVector4Array()
var _wood: Array[Dictionary] = []
var atlas: Texture2D


func _init(house: FalseFrontBuilding) -> void:
	_house = house
	for name: String in ["stool", "head", "jamb0", "jamb1"]:
		_trim.append(house.get_member(StringName(FRONT + TRIM + name)))
	_bounds.resize(_trim.size())


func update(eye: Vector3, paint: bool, contacts: bool, refined: bool) -> void:
	if _failed or not is_instance_valid(_house):
		return
	if not atlas:
		var range_sq := eye.distance_squared_to(_house.global_position)
		if range_sq > 55.0 * 55.0:
			return
		if not _loading:
			_loading = ResourceLoader.load_threaded_request(ATLAS, "Texture2D") == OK
			_failed = not _loading
			return
		if range_sq > 36.0 * 36.0 or ResourceLoader.load_threaded_get_status(ATLAS) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		atlas = ResourceLoader.load_threaded_get(ATLAS) as Texture2D
		_loading = false
		if not atlas:
			_failed = true
			return
	if refined != _refined:
		_refined = refined
		for item in _wood:
			item.mat.set_shader_parameter(&"refined", refined)
	if paint:
		# Reproject when trim is removed or moves, including after damage.
		var changed := false
		for i in _trim.size():
			var m := _trim[i]
			var rect := Vector4.ZERO
			if is_instance_valid(m) and not m.broken and not m.consumed and m.get_parent() == _house:
				var center := m.global_position
				rect = Vector4(center.x, center.y, m.size.x * 0.5, m.size.y * 0.5)
			if rect != _bounds[i]:
				_bounds[i] = rect
				changed = true
		if changed or contacts != _contacts:
			_contacts = contacts
			for item in _wood:
				_set_contact(item.mat)
	if paint != _painted:
		_painted = paint
		if paint:
			_bind_wood()
		else:
			_clear_wood()


func _set_contact(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter(&"contacts", _contacts)
	if mat.get_shader_parameter(&"siding"):
		mat.set_shader_parameter(&"trim", _bounds)


func _bind_wood() -> void:
	# The board ends below the deck are visible from the street. Cover
	# the whole member so no texel stretches across the exposed skirt.
	for i in 3:
		_bind(FRONT + "siding/c%d_0" % (28 + i), Vector4(128 * i, 0, 128, 1920))
	for i in 9:
		var strip := Vector4(128 * (i % 6), 1920 if i < 6 else 2240, 128, 320)
		_bind(FRONT + "siding/c%d_0" % (31 + i), strip)
		_bind(FRONT + "siding/c%d_1" % (31 + i), Vector4(384 + 128 * (i % 3), 2240, 128, 320), i >= 3 and i < 6)
	_bind(FRONT + TRIM + "head", HEAD)
	_bind(FRONT + TRIM + "stool", SILL)
	_bind(FRONT + WINDOW + "lining_sill", SILL)
	_bind(FRONT + WINDOW + "lining_head", HEAD)
	for side in 2:
		var jamb := JAMB + Vector4(side * 64, 0, 0, 0)
		_bind(FRONT + TRIM + "jamb%d" % side, jamb)
		_bind(FRONT + WINDOW + "lining_jamb%d" % side, jamb)
		for row: String in ["upper/", "lower/"]:
			_bind(FRONT + WINDOW + row + "stile%d" % side, jamb, row == "lower/")
	for row: String in ["upper/", "lower/"]:
		_bind(FRONT + WINDOW + row + "rail_hi", HEAD)
		_bind(FRONT + WINDOW + row + "rail_lo", HEAD, true)
		_bind(FRONT + WINDOW + row + "bar_v1_0", JAMB)
	_bind("valley_saloon/street/post/3", POST)
	_bind("valley_saloon/street/post/2", POST, true)


func _bind(path: String, strip: Vector4, flip := false) -> void:
	var m := _house.get_member(StringName(path))
	if not m or m.broken or m.burning or m.consumed or m.char_depth > 0.0 or not m.holes.is_empty():
		return
	_house.unbatch(m)
	var mesh := m.drawn_node()
	if not mesh:
		return
	var mat := ShaderMaterial.new()
	mat.shader = PAINT
	mat.set_shader_parameter(&"pigment", atlas)
	mat.set_shader_parameter(&"maps", atlas)
	mat.set_shader_parameter(&"origin", m.global_position)
	mat.set_shader_parameter(&"span", m.size)
	mat.set_shader_parameter(&"strip", strip)
	mat.set_shader_parameter(&"flip", flip)
	mat.set_shader_parameter(&"siding", path.contains("/siding/"))
	mat.set_shader_parameter(&"post", strip == POST)
	# Stable across launches, even after restoring damaged neighbours.
	var rng := RandomNumberGenerator.new()
	rng.seed = path.hash()
	mat.set_shader_parameter(&"variation", Vector2(rng.randf(), rng.randf()))
	mat.set_shader_parameter(&"refined", _refined)
	_set_contact(mat)
	var restore := _restore.bind(mesh, mat, mesh.material_override)
	_wood.append({"member": m, "restore": restore, "mat": mat})
	m.damaged.connect(restore, CONNECT_ONE_SHOT)
	mesh.material_override = mat


# Never overwrite a new material installed by damage or fire.
func _restore(mesh: MeshInstance3D, mat: Material, original: Material) -> void:
	if is_instance_valid(mesh) and mesh.material_override == mat:
		mesh.material_override = original
		# A non-voxel hit tried to draw its hole before emitting damaged.
		# Let the restored game shader pick up the recorded hole now.
		var m := mesh.get_parent() as StructureMember
		if m and m.voxels == null and not m.holes.is_empty():
			m._draw_holes()


func _clear_wood() -> void:
	for item in _wood:
		if not is_instance_valid(item.member):
			continue
		if item.member.damaged.is_connected(item.restore):
			item.member.damaged.disconnect(item.restore)
		item.restore.call()
	_wood.clear()


func dispose() -> void:
	_clear_wood()
	if _loading:
		ResourceLoader.load_threaded_get(ATLAS)
