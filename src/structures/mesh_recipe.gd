class_name MeshRecipe
extends RefCounted
## A shared board's (or shared strips') mesh by what it's made from (#2209): PropKit makes one mesh a
## shape (`shared_board`: length, width, thickness, role; `shared_strips`: and the strip, the widths),
## the same every time, so a member at rest in an instanced batch needn't hold the mesh at all. Its
## batch draws it as instances of a unit board and reads only the shape (`_inst_group`,
## `_board_rows`); the mesh is wanted again only when the board is drawn on its own (hit, cut, burning,
## fallen) or its nodes are asked for, and `mesh()` makes it then, as PropKit made it the first time.
## A resting member (StructureMember's `_rest_data`) and a resting row (MemberRows) hold this in the
## mesh's place: one recipe a shape, shared as the mesh was. The hotel's boards came in ~4,000 shapes
## of ~20 KB each (the mesh and its kept arrays), held for nothing while the building stood untouched.
##
## One recipe a mesh (kept on it, meta `recipe`), so every member of a shape holds the same one; the
## recipe holds its mesh weakly, PropKit's own caches too: the mesh lives while something draws with it.

## PropKit's `board_shared` key ([length, width, thickness, role]); empty for strips.
var board: Array = []
## PropKit's `strips_shared` key ([length, width, thickness, strip, widths]); empty for a board.
var strips: Array = []
## The strips' widths (the mesh's `strip_widths`).
var strip_widths: Array = []
## The mesh's box (a resting member's `world_aabb` without the mesh).
var aabb := AABB()
var _mesh: WeakRef

## Meshes made again, and the time it took (us): a measure reads them and zeroes them.
static var made := 0
static var made_us := 0
# The last few made again, held: a blast's boards come one after another, many of a shape, each
# drawn on its own the moment it's asked for (its own mesh then, and the shape's let go).
const RECENT := 64
static var _recent: Array[ArrayMesh] = []
# Shape (PropKit's key: a board's has four entries, strips' five) -> its recipe.
static var _by_shape := {}
static var _recent_at := 0


## The recipe of `mesh` if it's a shared board's or shared strips' (null for any other mesh).
static func of(mesh: Mesh) -> MeshRecipe:
	if mesh == null:
		return null
	if mesh.has_meta(&"recipe"):
		return mesh.get_meta(&"recipe")
	var key: Array
	if mesh.has_meta(&"board_shared"):
		key = mesh.get_meta(&"board_shared")
	elif mesh.has_meta(&"strips_shared"):
		key = mesh.get_meta(&"strips_shared")
	else:
		return null
	# One recipe a shape for the whole run, whichever building asks (a shape's mesh comes and goes with
	# what draws it; the town's boards are a few thousand shapes).
	var r: MeshRecipe = _by_shape.get(key)
	if r == null:
		r = MeshRecipe.new()
		if mesh.has_meta(&"board_shared"):
			r.board = key
		else:
			r.strips = key
			r.strip_widths = mesh.get_meta(&"strip_widths")
		r.aabb = mesh.get_aabb()
		_by_shape[key] = r
	if r._mesh == null or r._mesh.get_ref() == null:
		r._mesh = weakref(mesh)
	mesh.set_meta(&"recipe", r)
	return r


## The board's length (its batch groups by it: PropKit.board_segments).
func length() -> float:
	return board[0] if not board.is_empty() else strips[0]


## The board's role (0 for strips).
func role() -> float:
	return float(board[3]) if not board.is_empty() else 0.0


## The mesh, made again if nothing holds it any more.
func mesh() -> ArrayMesh:
	var m: ArrayMesh = _mesh.get_ref() if _mesh != null else null
	if m != null:
		return m
	var t0 := Time.get_ticks_usec()
	var mi := MeshInstance3D.new()
	if not board.is_empty():
		PropKit.shared_board(mi, board[0], board[1], board[2], 0.0, 0.0, Vector2.ZERO, 0.0, board[3])
	else:
		PropKit.shared_strips(mi, strips[0], strips[1], strips[2], strips[3], 0, 0.0, Vector2.ZERO, 0.0,
				strips[4] if strips.size() > 4 else PackedFloat32Array())
	m = mi.mesh
	mi.free()
	m.set_meta(&"recipe", self)
	_mesh = weakref(m)
	if _recent.size() < RECENT:
		_recent.append(m)
	else:
		_recent[_recent_at] = m
		_recent_at = (_recent_at + 1) % RECENT
	made += 1
	made_us += Time.get_ticks_usec() - t0
	return m


## For PropKit.own_board alone (StructureMember.own_mesh): the mesh if something holds it, else an
## empty one that says the shape, which is all own_board reads of it before it makes the board's own.
func shape_only() -> ArrayMesh:
	var m: ArrayMesh = _mesh.get_ref() if _mesh != null else null
	if m != null:
		return m
	m = ArrayMesh.new()
	if not board.is_empty():
		m.set_meta(&"board_shared", board)
	else:
		m.set_meta(&"strips_shared", strips)
	return m


## The meshes held a while after being made again, let go (a measure; a rebuild).
static func forget_recent() -> void:
	_recent.clear()
	_recent_at = 0
