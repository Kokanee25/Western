class_name MemberRows
extends RefCounted
## A structure's members kept as rows of packed arrays while nobody needs them (#2200): a building nobody
## has touched and nobody is near holds no member nodes. A row is everything `make` needs to make the
## member again exactly as its build left it: its id, kind, wood, look, size and place, its band, its
## rung in the stack, its row in the support graph, its metas, and what its resting mesh and shape
## were (StructureMember's `_rest_data`). Only a member at rest in its batch with nothing done to it
## and nothing else holding it goes to a row (`can_sleep`); the rest stay nodes.
##
## A row's number is its member's place in the structure's `_order` when the table was made (the order
## the build made them in), for good: the members come back in that order. ~0.15 KB a row; the node it
## stands for was ~6 KB (its body, its script's 28 variables, its resting row).

const GROUNDED := 1
const SHAPE_OFF := 2
const BOARD := 4  # (its resting mesh's metas are a board's, kept in `_board` and `_ground`, not in `_rare`)
const BOARD_RNG := 8  # (and its strips' `strips_rng`, in `_rng`)
const STRIPS := 16  # (its only metas are a strips member's `strips` and `strips_across`, in `_strip` and `_across`)

## Row -> member id, every member the structure had when the table was made (asleep or not).
var ids: Array[StringName] = []
var row_of := {}  # id -> row
## 1: this row's member is a row now (no node).
var asleep := PackedByteArray()
var asleep_n := 0

# What many rows share, kept once: names (kind, wood, look), objects (meshes, materials, shapes, the
# resting nodes' `alike` arrays) and places (a mesh's and a shape's transform under the member).
var _names: Array[StringName] = []
var _name_i := {}
var _objs: Array = []
var _obj_i := {}
var _places: Array[Transform3D] = []
var _place_i := {}

var _kind := PackedInt32Array()
var _wood := PackedInt32Array()
var _look := PackedInt32Array()
var _size := PackedVector3Array()
var _xf := PackedFloat32Array()  # 12 a row: the member's transform (basis x, y, z, origin)
var _band := PackedInt32Array()
var _flags := PackedByteArray()
var _stack := PackedFloat64Array()
var _link := PackedInt32Array()  # its row in the SupportGraph; -1 none; -2 lists of its own (in `_rare`)
var _mesh := PackedInt32Array()
var _mat := PackedInt32Array()
var _mesh_at := PackedInt32Array()
var _alike := PackedInt32Array()
var _shape := PackedInt32Array()
var _shape_at := PackedInt32Array()
## The batch piece it's drawn in (an index into StructureSleep's `keys`).
var piece := PackedInt32Array()
## A board's resting mesh's metas, which four rows in five have and nothing else (#2209: in `_rare`
## they were a dictionary and an array a row, 37.7 MB for the planned town's 45,000 resting boards):
## `board` (a Vector4, four floats a row), `board_ground` (a float) and a strips member's `strips_rng`
## (an int), where `_flags` says so (BOARD, BOARD_RNG). `rest_meta` and `make` give them back as they were.
var _board := PackedFloat32Array()
var _ground := PackedFloat64Array()
var _rng := PackedInt64Array()
## A strips member's own two metas (`strips`, a float: its strip's width; `strips_across`, an int), where
## they are all it has (STRIPS): one row in five of a boarded building, a dictionary of dictionaries each.
var _strip := PackedFloat64Array()
var _across := PackedInt64Array()
## What few rows have: row -> {name, layers ([layer, mask]), metas ({name: value}), rest_metas (the
## resting mesh's, [name, value, ...], when they aren't a board's), links, extra_load, extra_points}.
var _rare := {}
## The collision layer and mask nearly every member has (the first one's).
var layer := 1
var mask := 1
var _prefix := 0  # (the structure id's length and its slash: a member's node name comes from the rest)

## What a member's meta may hold and still go to a row (plain values: nothing that points at a node).
const PLAIN_TYPES: Array[int] = [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2,
		TYPE_VECTOR2I, TYPE_VECTOR3, TYPE_VECTOR3I, TYPE_VECTOR4, TYPE_RECT2, TYPE_COLOR, TYPE_AABB, TYPE_BASIS, TYPE_TRANSFORM3D,
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY]


## Metas that say something's been done to a member, or that something holds it (a save looks for them on
## the nodes: Structure.maybe_changed): it stays a node.
const MARKS: Array[StringName] = [&"cut", &"dents", &"dent_torn", &"held", &"cracks", &"wood_fracture", &"hinge", &"leaf_parts"]


## `fill_now` off: the ids come a slice at a time (`fill`: a big building's table isn't one tick's work).
func _init(order: Array, structure_id: StringName, fill_now := true) -> void:
	var n := order.size()
	ids.resize(n)
	if fill_now:
		fill(order, 0, n)
	_prefix = String(structure_id).length() + 1
	asleep.resize(n)
	_kind.resize(n)
	_wood.resize(n)
	_look.resize(n)
	_band.resize(n)
	_link.resize(n)
	_mesh.resize(n)
	_mat.resize(n)
	_mesh_at.resize(n)
	_alike.resize(n)
	_shape.resize(n)
	_shape_at.resize(n)
	piece.resize(n)
	_size.resize(n)
	_xf.resize(n * 12)
	_flags.resize(n)
	_stack.resize(n)
	_board.resize(n * 4)
	_ground.resize(n)
	_rng.resize(n)
	_strip.resize(n)
	_across.resize(n)
	if n > 0:
		layer = (order[0] as StructureMember).collision_layer
		mask = (order[0] as StructureMember).collision_mask


func size() -> int:
	return ids.size()


## Rows `from` up to `to` named after `order`'s members.
func fill(order: Array, from: int, to: int) -> void:
	for i in range(from, to):
		var id: StringName = (order[i] as StructureMember).member_id
		ids[i] = id
		row_of[id] = i


func _name(s: StringName) -> int:
	var i: int = _name_i.get(s, -1)
	if i < 0:
		i = _names.size()
		_names.append(s)
		_name_i[s] = i
	return i


func _obj(o: Variant) -> int:
	if o == null:
		return -1
	var i: int = _obj_i.get(o, -1)
	if i < 0:
		i = _objs.size()
		_objs.append(o)
		_obj_i[o] = i
	return i


func _place(t: Transform3D) -> int:
	var i: int = _place_i.get(t, -1)
	if i < 0:
		i = _places.size()
		_places.append(t)
		_place_i[t] = i
	return i


## Whether `m` can be a row: at rest in a batch as built (its nodes freed, kept as data), nothing done
## to it (no hole, break, char, water, fire, voxels, weight on it kept elsewhere), no child, no group,
## nothing listening to it, and only plain metas. What else may hold it (a door's leaf, a prop standing
## on it) is StructureSleep's to know (`pins`).
## Why a member can't go to a row ("" it can): `can_sleep`'s checks by name, for a measure's table.
static func why_not(m: StructureMember) -> String:
	if m._rest_data == null:
		return "not at rest in its batch"
	if m._rest_nodes != null:
		return "its resting nodes kept"
	if m.broken or m.consumed or m.voxels != null or not m.holes.is_empty() or m.pieces.size() != 0 \
			or m.solid_share != 1.0 or m.voxel_section != Vector2(1.0, 0.0):
		return "damaged"
	if m.burning or m.fire_slot >= 0 or m.char_depth != 0.0 or m.burn_time != 0.0:
		return "fire"
	if m.wet != 0.0:
		return "wet"
	if m.temperature != 20.0:
		return "not at 20 degrees"
	if m.kind == &"glass":
		return "glass"
	if m.get_child_count(true) > 0:
		return "has a child"
	if not m.get_groups().is_empty():
		return "in a group"
	if m.has_connections(&"damaged") or m.has_connections(&"tree_exiting") or m.has_connections(&"tree_exited") \
			or not m.get_incoming_connections().is_empty():
		return "listened to"
	for k: StringName in m.get_meta_list():
		if k in MARKS:
			return "marked %s" % k
		if not typeof(m.get_meta(k)) in PLAIN_TYPES:
			return "meta %s" % k
	if m.get_shape_owners().size() != 1 or m.shape_owner_get_shape_count(m._rest_data[StructureMember._R_OWNER]) != 1:
		return "more shapes than one"
	return ""


static func can_sleep(m: StructureMember) -> bool:
	if m._rest_data == null or m._rest_nodes != null or m.broken or m.consumed or m.burning or m.fire_slot >= 0 \
			or m.voxels != null or not m.holes.is_empty() or m.char_depth != 0.0 or m.wet != 0.0 or m.burn_time != 0.0 \
			or m.temperature != 20.0 or m.solid_share != 1.0 or m.voxel_section != Vector2(1.0, 0.0) \
			or m.get_child_count(true) > 0 or m.kind == &"glass":
		return false
	if m.pieces.size() != 0:
		return false
	if not m.get_groups().is_empty():
		return false
	if m.has_connections(&"damaged") or m.has_connections(&"tree_exiting") or m.has_connections(&"tree_exited") \
			or not m.get_incoming_connections().is_empty():
		return false
	var metas := m.get_meta_list()
	if not metas.is_empty():
		for k: StringName in metas:
			if k in MARKS or not typeof(m.get_meta(k)) in PLAIN_TYPES:
				return false
	if m.get_shape_owners().size() != 1 or m.shape_owner_get_shape_count(m._rest_data[StructureMember._R_OWNER]) != 1:
		return false
	return true


## `m` (row `row`, drawn in batch piece `piece_i`) written down; `gone` once its node is (the caller frees it).
func take(row: int, m: StructureMember, piece_i: int) -> void:
	assert(ids[row] == m.member_id)
	_kind[row] = _name(m.kind)
	_wood[row] = _name(m.wood)
	_look[row] = _name(m.look)
	_size[row] = m.size
	var t := m.transform
	var at := row * 12
	_xf[at] = t.basis.x.x
	_xf[at + 1] = t.basis.x.y
	_xf[at + 2] = t.basis.x.z
	_xf[at + 3] = t.basis.y.x
	_xf[at + 4] = t.basis.y.y
	_xf[at + 5] = t.basis.y.z
	_xf[at + 6] = t.basis.z.x
	_xf[at + 7] = t.basis.z.y
	_xf[at + 8] = t.basis.z.z
	_xf[at + 9] = t.origin.x
	_xf[at + 10] = t.origin.y
	_xf[at + 11] = t.origin.z
	_band[row] = m.band
	_stack[row] = m.stack_key
	var d: Array = m._rest_data
	var owner_id: int = d[StructureMember._R_OWNER]
	_flags[row] = (GROUNDED if m.grounded else 0) | (SHAPE_OFF if m.is_shape_owner_disabled(owner_id) else 0)
	_mesh[row] = _obj(d[StructureMember._R_MESH])
	_mat[row] = _obj(d[StructureMember._R_MATERIAL])
	_mesh_at[row] = _place(d[StructureMember._R_PLACE])
	_alike[row] = _obj(d[StructureMember._R_ALIKE])
	_shape[row] = _obj(m.shape_owner_get_shape(owner_id, 0))
	_shape_at[row] = _place(m.shape_owner_get_transform(owner_id))
	piece[row] = piece_i
	var rare := {}
	if m._links is int:
		_link[row] = m._links
	elif m._links == null:
		_link[row] = -1
	else:
		_link[row] = -2
		rare[&"links"] = m._links
	if String(m.name) != node_name(m.member_id):
		rare[&"name"] = m.name
	if m.collision_layer != layer or m.collision_mask != mask:
		rare[&"layers"] = [m.collision_layer, m.collision_mask]
	var metas := m.get_meta_list()
	if metas.size() == 2 and metas[0] == &"strips" and metas[1] == &"strips_across" and m.get_meta(&"strips") is float \
			and m.get_meta(&"strips_across") is int:
		_strip[row] = m.get_meta(&"strips")
		_across[row] = m.get_meta(&"strips_across")
		_flags[row] |= STRIPS
	elif not metas.is_empty():
		var kept := {}
		for k: StringName in metas:
			kept[k] = m.get_meta(k)
		rare[&"metas"] = kept
	var rest_metas: Array = d[StructureMember._R_METAS]
	if not rest_metas.is_empty():
		var count := rest_metas.size()
		if (count == 4 or (count == 6 and rest_metas[4] == &"strips_rng" and rest_metas[5] is int)) and rest_metas[0] == &"board" \
				and rest_metas[1] is Vector4 and rest_metas[2] == &"board_ground" and rest_metas[3] is float:
			var board: Vector4 = rest_metas[1]
			_board[row * 4] = board.x
			_board[row * 4 + 1] = board.y
			_board[row * 4 + 2] = board.z
			_board[row * 4 + 3] = board.w
			_ground[row] = rest_metas[3]
			_flags[row] |= BOARD
			if count == 6:
				_rng[row] = rest_metas[5]
				_flags[row] |= BOARD_RNG
		else:
			rare[&"rest_metas"] = rest_metas
	if m.extra_load != 0.0:
		rare[&"extra_load"] = m.extra_load
	if not m.extra_points.is_empty():
		rare[&"extra_points"] = m.extra_points
	if rare.is_empty():
		_rare.erase(row)
	else:
		_rare[row] = rare


## The row's member's node is gone: it's a row from here.
func gone(row: int) -> void:
	if asleep[row] == 0:
		asleep[row] = 1
		asleep_n += 1


## The sleeping rows of a kind.
func asleep_of_kind(kind: StringName) -> PackedInt32Array:
	var out := PackedInt32Array()
	var k: int = _name_i.get(kind, -1)
	if k < 0 or asleep_n == 0:
		return out
	for row in asleep.size():
		if asleep[row] == 1 and _kind[row] == k:
			out.append(row)
	return out


## The row's member's box in the structure's space (StructureMember's `transform * AABB(-size / 2, size)`).
func box_of(row: int) -> AABB:
	return transform_of(row) * AABB(-_size[row] * 0.5, _size[row])


## A row's member's box in the world, as `StructureMember.world_aabb` gives it for one standing at rest
## (the same sums in the same order: the fire places a member by it whether it's a row or a node).
## `st`: its structure's transform.
func world_box(row: int, st: Transform3D) -> AABB:
	var i := _mesh[row]
	var kept: Variant = _objs[i] if i >= 0 else null
	var mesh_box: AABB = (kept as MeshRecipe).aabb if kept is MeshRecipe else ((kept as Mesh).get_aabb() if kept != null else AABB())
	return st * transform_of(row) * _places[_mesh_at[row]] * mesh_box


func shape_off(row: int) -> bool:
	return (_flags[row] & SHAPE_OFF) != 0


## The node name `Structure.add_member` gives a member of this id.
func node_name(id: StringName) -> String:
	return String(id).substr(_prefix).validate_node_name().replace("/", "_")


func transform_of(row: int) -> Transform3D:
	var at := row * 12
	return Transform3D(Vector3(_xf[at], _xf[at + 1], _xf[at + 2]), Vector3(_xf[at + 3], _xf[at + 4], _xf[at + 5]),
			Vector3(_xf[at + 6], _xf[at + 7], _xf[at + 8]), Vector3(_xf[at + 9], _xf[at + 10], _xf[at + 11]))


func kind_of(row: int) -> StringName:
	return _names[_kind[row]]


func wood_of(row: int) -> StringName:
	return _names[_wood[row]]


## The wood it's drawn in (StructureMember.drawn_wood).
func drawn_wood_of(row: int) -> StringName:
	var l := _names[_look[row]]
	return l if l != &"" else _names[_wood[row]]


func size_of(row: int) -> Vector3:
	return _size[row]


func shape_of(row: int) -> Shape3D:
	return _objs[_shape[row]]


## Where its shape sits in the structure's space.
func shape_place(row: int) -> Transform3D:
	return transform_of(row) * _places[_shape_at[row]]


func layers_of(row: int) -> Vector2i:
	var rare: Dictionary = _rare.get(row, {})
	if rare.has(&"layers"):
		return Vector2i(rare.layers[0], rare.layers[1])
	return Vector2i(layer, mask)


## What a resting row's batch reads of it without making the member (Structure._board_rows, _merged_note):
## what its mesh is made from if it's a shared board's (null for any other mesh), its own mesh if it kept
## one (null for a board kept by its recipe), where its mesh sits under it, and a meta of its mesh node.
func recipe_of(row: int) -> MeshRecipe:
	var i := _mesh[row]
	if i < 0:
		return null
	var kept: Variant = _objs[i]
	return kept if kept is MeshRecipe else MeshRecipe.of(kept)


func mesh_of(row: int) -> Mesh:
	var i := _mesh[row]
	return _objs[i] as Mesh if i >= 0 else null


## The material it's drawn in (StructureMember.drawn_material; its mesh's own where it has none over it).
func drawn_material_of(row: int) -> Material:
	var i := _mat[row]
	if i >= 0 and _objs[i] != null:
		return _objs[i]
	var recipe := recipe_of(row)
	var mesh: Mesh = recipe.mesh() if recipe != null else mesh_of(row)
	return mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null


func mesh_place(row: int) -> Transform3D:
	return _places[_mesh_at[row]]


func rest_meta(row: int, name: StringName, default: Variant = null) -> Variant:
	var flags := _flags[row]
	if (flags & BOARD) != 0:
		if name == &"board":
			return Vector4(_board[row * 4], _board[row * 4 + 1], _board[row * 4 + 2], _board[row * 4 + 3])
		if name == &"board_ground":
			return _ground[row]
		if name == &"strips_rng" and (flags & BOARD_RNG) != 0:
			return _rng[row]
		return default
	var rare: Variant = _rare.get(row)
	if rare != null and (rare as Dictionary).has(&"rest_metas"):
		var metas: Array = rare.rest_metas
		for i in range(0, metas.size(), 2):
			if metas[i] == name:
				return metas[i + 1]
	return default


# --- What the settle's analysis reads of a resting row, none made (#2209) ----------------------------
# Each is the member's own of the same name (StructureMember: `grounded`, `stack_key`, `touches`,
# `rests_on`, `holds_up`, `bearing_*`, `axis`), read from the row's columns and the structure's support
# graph `g`: a resting row has nothing done to it, so its row says all the analysis asks.

## The row `id` rests as, -1 if its member is a node or it isn't in the table.
func resting(id: StringName) -> int:
	var row: int = row_of.get(id, -1)
	return row if row >= 0 and asleep[row] == 1 else -1


func grounded(row: int) -> bool:
	return (_flags[row] & GROUNDED) != 0


func stack_of(row: int) -> float:
	return _stack[row]


## Its row in the support graph (StructureMember._links as an int), -1 with lists of its own or none.
func link_of(row: int) -> int:
	return maxi(_link[row], -1)


func touches(row: int, g: SupportGraph) -> Array[StringName]:
	var link := _link[row]
	if link >= 0:
		return g.names(g.touch, g.touch_at, link)
	return (_rare[row][&"links"] as Array)[StructureMember._TOUCH] if link == -2 else StructureMember._NO_IDS


func rests_on(row: int, g: SupportGraph) -> Array[StringName]:
	var link := _link[row]
	if link >= 0:
		return g.names(g.rest, g.rest_at, link)
	return (_rare[row][&"links"] as Array)[StructureMember._REST] if link == -2 else StructureMember._NO_IDS


func holds_up(row: int, g: SupportGraph) -> Array[StringName]:
	var link := _link[row]
	if link >= 0:
		return g.names(g.hold, g.hold_at, link)
	return (_rare[row][&"links"] as Array)[StructureMember._HOLD] if link == -2 else StructureMember._NO_IDS


## The contact region with its `k`th support (StructureMember.bearing_box).
func bearing_box(row: int, k: int, g: SupportGraph) -> AABB:
	var link := _link[row]
	if link == -2:
		var b: PackedVector3Array = (_rare[row][&"links"] as Array)[StructureMember._BEAR]
		return AABB(b[k * 3 + 1], b[k * 3 + 2])
	var at := (g.rest_at[link] + k) * 2
	return AABB(g.boxes[at], g.boxes[at + 1])


## Where it bears on its `k`th support (StructureMember.bearing_point).
func bearing_point(row: int, k: int, g: SupportGraph) -> Vector3:
	if _link[row] == -2:
		return ((_rare[row][&"links"] as Array)[StructureMember._BEAR] as PackedVector3Array)[k * 3]
	return bearing_box(row, k, g).get_center()


## Where it bears on each of its supports, in their order (StructureMember.bearing_points).
func bearing_points(row: int, g: SupportGraph) -> PackedVector3Array:
	var out := PackedVector3Array()
	var link := _link[row]
	if link == -1:
		return out
	if link == -2:
		var b: PackedVector3Array = (_rare[row][&"links"] as Array)[StructureMember._BEAR]
		out.resize(b.size() / 3)
		for k in out.size():
			out[k] = b[k * 3]
		return out
	var from := g.rest_at[link]
	out.resize(g.rest_at[link + 1] - from)
	for k in out.size():
		out[k] = AABB(g.boxes[(from + k) * 2], g.boxes[(from + k) * 2 + 1]).get_center()
	return out


## Unit vector along its length (StructureMember.axis).
func axis_of(row: int) -> Vector3:
	var at := row * 12 + StructureMember.axis_index_of(_size[row]) * 3
	return Vector3(_xf[at], _xf[at + 1], _xf[at + 2]).normalized()


func extra_load_of(row: int) -> float:
	var rare: Variant = _rare.get(row)
	return float((rare as Dictionary).get(&"extra_load", 0.0)) if rare != null else 0.0


func extra_points_of(row: int) -> PackedVector2Array:
	var rare: Variant = _rare.get(row)
	return (rare as Dictionary).get(&"extra_points", PackedVector2Array()) if rare != null else PackedVector2Array()


## The row's member made again as it was when it was taken: at rest, its nodes kept as data, not yet
## in the tree. The row is awake from here (its member is the caller's to keep).
func make(row: int) -> StructureMember:
	assert(asleep[row] == 1)
	var rare: Dictionary = _rare.get(row, {})
	var m := StructureMember.new()
	var id := ids[row]
	m.name = rare.name if rare.has(&"name") else node_name(id)
	m.member_id = id
	m.kind = _names[_kind[row]]
	m.wood = _names[_wood[row]]
	m.size = _size[row]
	m.transform = transform_of(row)
	var look := _names[_look[row]]
	if look != &"":
		m.look = look  # (before its resting data: the setter would make its nodes to dress them)
	m.band = _band[row]
	m.grounded = (_flags[row] & GROUNDED) != 0
	m.stack_key = _stack[row]
	var link := _link[row]
	if link >= 0:
		m._links = link
	elif link == -2:
		m._links = rare.links
	if rare.has(&"layers"):
		m.collision_layer = rare.layers[0]
		m.collision_mask = rare.layers[1]
	else:
		m.collision_layer = layer
		m.collision_mask = mask
	if (_flags[row] & STRIPS) != 0:
		m.set_meta(&"strips", _strip[row])
		m.set_meta(&"strips_across", _across[row])
	elif rare.has(&"metas"):
		var metas: Dictionary = rare.metas
		for k: StringName in metas:
			m.set_meta(k, metas[k])
	if rare.has(&"extra_load"):
		m.extra_load = rare.extra_load
	if rare.has(&"extra_points"):
		m.extra_points = rare.extra_points
	var owner_id := m.create_shape_owner(m)
	m.shape_owner_add_shape(owner_id, _objs[_shape[row]])
	m.shape_owner_set_transform(owner_id, _places[_shape_at[row]])
	if (_flags[row] & SHAPE_OFF) != 0:
		m.shape_owner_set_disabled(owner_id, true)
	var mesh_i := _mesh[row]
	var mat_i := _mat[row]
	var rest_metas: Array = StructureMember._NO_METAS
	if (_flags[row] & BOARD) != 0:
		rest_metas = [&"board", Vector4(_board[row * 4], _board[row * 4 + 1], _board[row * 4 + 2], _board[row * 4 + 3]),
				&"board_ground", _ground[row]]
		if (_flags[row] & BOARD_RNG) != 0:
			rest_metas.append(&"strips_rng")
			rest_metas.append(_rng[row])
	elif rare.has(&"rest_metas"):
		rest_metas = rare.rest_metas
	m._rest_data = [_objs[mesh_i] if mesh_i >= 0 else null, _objs[mat_i] if mat_i >= 0 else null, _places[_mesh_at[row]],
			rest_metas, _objs[_alike[row]], owner_id]
	asleep[row] = 0
	asleep_n -= 1
	return m
