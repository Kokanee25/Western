class_name StructureCell
extends StaticBody3D
## The members of one batch piece that are rows now (MemberRows, #2200), solid as one body: each row's
## shape a shape of this body, where the member's own body held it. It stands in for them to everything
## that only needs something solid there (feet, rubble, a sight line); whatever needs the member itself (a
## ball, a blow, a blast) asks `Structure.member_at(collider, shape)`, which makes that member again.
## Made whole before it enters the world (a compound built a shape at a time is rebuilt each time).

var structure: Structure
## The batch piece it stands for (an index into the structure's sleep's `keys`).
var piece := -1
## Shape index -> row (one shape a row, in the order they were added).
var rows := PackedInt32Array()
var _shape_of := {}  # row -> shape index
## How many of its rows are still rows.
var asleep := 0
## The middle of its rows' shapes, in the structure's space (the nearest cells to you wake first).
var middle := Vector3.ZERO
var _sum := Vector3.ZERO
## Its rows' members' boxes together (the structure's space): a blast asks what's in its reach.
var bounds := AABB()
## A member it was made with turned out not to sleep (hit between the cell's making and its going):
## made again from what did, once its piece's pass is done.
var stale := false


static func make(st: Structure, piece_i: int, of_rows: PackedInt32Array, table: MemberRows) -> StructureCell:
	var c := begin(st, piece_i, table)
	c.add(of_rows, 0, of_rows.size(), table)
	c.done()
	return c


## A cell with no shapes yet, not in the world: `add` its rows' (a slice at a time if they're many), then
## `done`, then into the tree.
static func begin(st: Structure, piece_i: int, table: MemberRows) -> StructureCell:
	var c := StructureCell.new()
	c.name = "Cell"
	c.structure = st
	c.piece = piece_i
	c.collision_layer = table.layer
	c.collision_mask = table.mask
	return c


## The shapes of `of_rows[from]` up to `of_rows[to]`.
func add(of_rows: PackedInt32Array, from: int, to: int, table: MemberRows) -> void:
	for i in range(from, to):
		var row := of_rows[i]
		var owner_id := create_shape_owner(self)
		var place := table.shape_place(row)
		shape_owner_add_shape(owner_id, table.shape_of(row))
		shape_owner_set_transform(owner_id, place)
		if table.shape_off(row):
			shape_owner_set_disabled(owner_id, true)
		_shape_of[row] = rows.size()
		rows.append(row)
		_sum += place.origin
		var box := table.box_of(row)
		bounds = box if rows.size() == 1 else bounds.merge(box)


func done() -> void:
	asleep = rows.size()
	if rows.size() > 0:
		middle = _sum / rows.size()


## The row whose shape a query hit (its `shape`), or -1.
func row_at(shape_index: int) -> int:
	return rows[shape_index] if shape_index >= 0 and shape_index < rows.size() else -1


## A row's member is a node again with a body of its own: its shape here is off.
func off(row: int) -> void:
	var i: int = _shape_of.get(row, -1)
	if i >= 0 and not is_shape_owner_disabled(shape_find_owner(i)):
		shape_owner_set_disabled(shape_find_owner(i), true)


## The row whose box is nearest `at` (world), for what hit it without saying which shape (a body's
## `body_entered`); -1 if none of its rows is one still.
func row_near(at: Vector3, table: MemberRows) -> int:
	var local := global_transform.affine_inverse() * at
	var best := -1
	var best_d := INF
	for row in rows:
		if table.asleep[row] == 0:
			continue
		var p := table.transform_of(row).affine_inverse() * local
		var h := table.size_of(row) * 0.5
		var d := p.clamp(-h, h).distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = row
	return best
