class_name ContactGrid
extends RefCounted
## A solid as a grid of small cubes, for closing a hand's fingers onto what it holds (#1466): every
## triangle of a node's meshes laid into `CELL` m cubes in that node's own space (big triangles
## sampled across, so a flat grip panel is solid too, not only its corners). A point touches it when
## a cube within one of its own holds the surface (within about 1.5 cells). Building takes about a
## second for the Colt's 96k triangles, so the game loads it baked (`BAKED`, written by
## tools/bake_contact.gd; tests/test_gun_reload_hands.gd checks it still matches the gun) and keeps it.

const CELL := 0.002

var _cells := {}
var _inv := 1.0 / CELL

static var _cache := {}


## The grid of `root`'s meshes (and its children's) in `root`'s space, skipping any node in
## `skip` (by name) and its children. Kept under `key` once built.
static func of(root: Node3D, key: String, skip: Array = []) -> ContactGrid:
	if _cache.has(key):
		return _cache[key]
	var g := load_baked(baked_path(key))
	if g == null:
		g = build(root, skip)
	_cache[key] = g
	return g


## Where `key`'s grid is baked.
static func baked_path(key: String) -> String:
	return "res://assets/weapons/%s_contact.bin" % key


static func build(root: Node3D, skip: Array = []) -> ContactGrid:
	var g := ContactGrid.new()
	g._add_node(root, Transform3D.IDENTITY, skip, true)
	return g


## The cells as x, y, z a cell (sorted, so a bake of the same gun is the same file).
func packed() -> PackedInt32Array:
	var keys: Array = _cells.keys()
	keys.sort()
	var out := PackedInt32Array()
	out.resize(keys.size() * 3)
	for i in keys.size():
		var c: Vector3i = keys[i]
		out[i * 3] = c.x
		out[i * 3 + 1] = c.y
		out[i * 3 + 2] = c.z
	return out


func save(path: String) -> Error:
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return FileAccess.get_open_error()
	f.store_var(packed())
	return OK


static func load_baked(path: String) -> ContactGrid:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var a: Variant = f.get_var()
	if not a is PackedInt32Array:
		return null
	var g := ContactGrid.new()
	var p: PackedInt32Array = a
	for i in range(0, p.size() - 2, 3):
		g._cells[Vector3i(p[i], p[i + 1], p[i + 2])] = true
	return g


func _add_node(n: Node, xf: Transform3D, skip: Array, top: bool) -> void:
	var t := xf
	if not top and n is Node3D:
		t = xf * (n as Node3D).transform
	if not top and skip.has(String(n.name)):
		return
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
		_add_mesh((n as MeshInstance3D).mesh, t)
	for c in n.get_children():
		_add_node(c, t, skip, false)


func _add_mesh(m: Mesh, t: Transform3D) -> void:
	for s in m.get_surface_count():
		if m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := m.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		for i in range(0, idx.size() - 2, 3):
			var a := t * v[idx[i]]
			var b := t * v[idx[i + 1]]
			var c := t * v[idx[i + 2]]
			var n := int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) * _inv))
			if n <= 1:
				_put(a)
				_put(b)
				_put(c)
				continue
			for p in n + 1:
				for q in n + 1 - p:
					_put(a + (b - a) * (float(p) / n) + (c - a) * (float(q) / n))


func _put(p: Vector3) -> void:
	_cells[Vector3i((p * _inv).floor())] = true


func size() -> int:
	return _cells.size()


## True when any of `points` (in the grid's space) is on the surface: a cube within one of its own holds it.
func touches(points: PackedVector3Array) -> bool:
	for p in points:
		var c := Vector3i((p * _inv).floor())
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					if _cells.has(c + Vector3i(dx, dy, dz)):
						return true
	return false

