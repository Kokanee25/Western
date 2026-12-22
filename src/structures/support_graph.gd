class_name SupportGraph
extends RefCounted
## A structure's support graph as built, packed (#2121): each member a row (its place in the
## structure's `_order` when the graph was worked out), its neighbours the rows of others in shared
## int arrays, where it bears on each support a box. ~0.15 KB a member; as three arrays of names and
## two dictionaries on every member it was ~2.6. Read through the member (StructureMember.touches,
## rests_on, holds_up, bearing_point, bearing_box), which takes a copy of its own the first time its
## links change (a cut's neighbours, a hinge's); a row itself never changes.

## Row -> member id, as they were when it was made.
var ids: Array[StringName] = []
# Each list as CSR: a row's neighbours are `x[x_at[row]] .. x[x_at[row + 1] - 1]`, in the order found.
var touch := PackedInt32Array()
var touch_at := PackedInt32Array([0])
var rest := PackedInt32Array()
var rest_at := PackedInt32Array([0])
var hold := PackedInt32Array()
var hold_at := PackedInt32Array([0])
## Two a support (`rest`'s order): the contact box's position and size, structure space.
var boxes := PackedVector3Array()


## Everything's in `touch`, `rest` and `boxes`, row by row: who rests on each worked out from it (in
## row order, as each was found), and the arrays' room to spare given back.
func close(row_ids: Array[StringName]) -> void:
	ids = row_ids
	var n := ids.size()
	var count := PackedInt32Array()
	count.resize(n + 1)
	for j in rest:
		count[j + 1] += 1
	for i in n:
		count[i + 1] += count[i]
	hold_at = count.duplicate()
	hold.resize(rest.size())
	for i in n:
		for k in range(rest_at[i], rest_at[i + 1]):
			var j := rest[k]
			hold[count[j]] = i
			count[j] += 1
	for a: StringName in [&"touch", &"rest", &"boxes", &"touch_at", &"rest_at"]:
		var full: Variant = get(a)
		var exact: Variant = full.slice(0, 0)
		exact.append_array(full)
		set(a, exact)


## `row`'s neighbours in one of the lists, by name (an array of its own).
func names(of: PackedInt32Array, at: PackedInt32Array, row: int) -> Array[StringName]:
	var from := at[row]
	var n := at[row + 1] - from
	var out: Array[StringName] = []
	out.resize(n)
	for k in n:
		out[k] = ids[of[from + k]]
	return out
