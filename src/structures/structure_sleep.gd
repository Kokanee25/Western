class_name StructureSleep
extends RefCounted
## One structure's members going to rows and coming back (#2200; `Structure.sleep`, made the first time
## it's let go; TownMemory decides when). A structure nobody has touched and nobody is near keeps no
## member nodes: its batches go on drawing it, a StructureCell a batch piece keeps it solid, and its
## members are rows (MemberRows). Whatever needs a member makes it again:
##   - `wake_row` / `wake_id`: one member, now (a ball's hit, `Structure.get_member`);
##   - `wake_piece`: a batch piece's, now (its batch is being drawn again);
##   - `wake_some`: all of them a slice a tick, piece by piece (someone's coming near);
##   - `wake_all`: all of them now (`Structure.get_members`, a blast): counted in `whole_wakes`, since on a
##     big building it's a long frame and play should never need it.
## Only members `MemberRows.can_sleep` passes go (plain boards and framing at rest in their batch);
## panes, door leaves, anything hit, cut, charred, moving or held by something else stay nodes, so a
## building's damage is never lost: it's still there, on nodes, and the rows are what was untouched.
##
## While some are rows the structure's `members` holds the ones that are nodes, and its `_order` is
## those in build order (put right when read: `fix_order`); `member_count` still counts them all.

var st: Structure
var rows: MemberRows
## Batch piece -> its batch key (the structure's `_batch_members` key), and back.
var keys: Array = []
var key_i := {}
## Batch piece -> the cell that stands for its sleeping rows.
var cells := {}
## Members added since the table was made (a cut's ends), in the order they came: after the rows' in `_order`.
var extras: Array[StructureMember] = []
## `st._order` isn't its live members in build order any more (some went or came back).
var order_stale := false
## It's been asked to be whole (a settle with no analysis to bring up to date): TownMemory wakes it a
## slice a tick however far off it is, then settles it if `want_settle`.
var want_whole := false
var want_settle := false
## Who wakes and rests it (TownMemory), if anyone: without one, whatever needs it whole wakes it at once.
var manager: Node
## Members made again so far (TownMemory rests it again only once it's been still a while since).
var wakes := 0
var last_wake := -INF
## Members that never go to rows whatever else (id -> true): its door leaves' boards (Doors reads a
## building's leaves from its nodes, and a leaf holds its boards by the node).
var keep := {}
# Row -> where its member's boards are in its batch's joined shadow (`Structure._wood_rows`), -1 none:
# the member made again takes its place there (the rows are found by the member's instance).
var _wood_i := PackedInt32Array()

## Every whole wake done at once: [structure id, how many rows, why]. Play should add none (the bench and
## the tests read it); `wake_some` is the way in.
static var whole_wakes: Array = []
## Members made again one at a time (a far shot's), and by the piece.
## `-- --trace-wakes`: each whole wake printed with who asked (finding what makes a building whole).
static var trace := "--trace-wakes" in OS.get_cmdline_user_args()
static var single_wakes := 0
static var piece_wakes := 0

# The wake under way, a slice a tick: the pieces still to do (the first one in hand), and how far
# through its list.
var _waking: Array = []
var _wake_near := Vector3.INF
var _wake_i := 0
var _wake_len := -1
var _ordering := -1
var _ordered: Array[StructureMember] = []
# The sleep pass under way: the batch keys still to look at, and the piece in hand's members to go.
var _sleeping: Array = []
var _sleep_started := false
var _going: Array = []
var _go_i := 0
var _go_at := PackedInt32Array()
var _go_tick := -1
var _go_key: Variant = null


func _init(structure: Structure) -> void:
	st = structure


func asleep_n() -> int:
	return rows.asleep_n if rows != null else 0


## Every member a node and `_order` as built.
func whole() -> bool:
	return asleep_n() == 0 and not order_stale


func note_added(m: StructureMember) -> void:
	if rows != null and not rows.row_of.has(m.member_id):
		extras.append(m)


## Gone with a rebuild: the cells freed, nothing kept.
func drop() -> void:
	for p: int in cells:
		if is_instance_valid(cells[p]):
			(cells[p] as Node).free()
	cells.clear()
	rows = null
	want_whole = false
	want_settle = false
	keys.clear()
	key_i.clear()
	extras.clear()
	order_stale = false
	_waking.clear()
	_sleeping.clear()
	_going.clear()
	_sleep_started = false
	_ordering = -1
	_ordered = []


func _piece_of(key: Array) -> int:
	var p: int = key_i.get(key, -1)
	if p < 0:
		p = keys.size()
		keys.append(key)
		key_i[key] = p
	return p


# --- waking -----------------------------------------------------------------------------------------

# A row's member made and in the structure again (not yet in its batch's list: the caller's).
func _make(row: int) -> StructureMember:
	var m := rows.make(row)
	st.add_child(m)
	st.members[m.member_id] = m
	var key: Array = keys[rows.piece[row]]
	st._batched[m] = key
	var wi := _wood_i[row]
	if wi >= 0:
		var wr: Variant = st._wood_rows.get(key)
		if wr != null and wi < (wr[0] as PackedInt64Array).size():
			var of: PackedInt64Array = wr[0]
			of[wi] = m.get_instance_id()
			wr[0] = of
	order_stale = true
	wakes += 1
	last_wake = World.now()
	return m


## One member, now. Its cell's shape for it is off (it has its own body again).
func wake_row(row: int) -> StructureMember:
	if rows == null or row < 0 or row >= rows.size():
		return null
	if rows.asleep[row] == 0:
		return st.members.get(rows.ids[row])
	var p := rows.piece[row]
	var list: Array = st._batch_members[keys[p]]
	var at := list.find(row)
	var m := _make(row)
	if at >= 0:
		list[at] = m
	else:
		push_error("StructureSleep: row %d of %s wasn't in its batch's list" % [row, st.structure_id])
	single_wakes += 1
	var cell: StructureCell = cells.get(p)
	if cell != null:
		cell.asleep -= 1
		if cell.asleep <= 0 and not _has_rows(list):
			cell.free()
			cells.erase(p)
		else:
			cell.off(row)
	return m


func wake_id(id: StringName) -> StructureMember:
	if rows == null:
		return null
	var row: int = rows.row_of.get(id, -1)
	if row < 0 or rows.asleep[row] == 0:
		return null
	return wake_row(row)


static func _has_rows(list: Array) -> bool:
	for e: Variant in list:
		if e is int:
			return true
	return false


## A batch piece's sleeping members, now (its batch is about to be read: Structure._piece_awake).
func wake_key(key: Array) -> void:
	var p: int = key_i.get(key, -1)
	if p >= 0 and cells.has(p):
		_wake_piece(p)
		piece_wakes += 1


func _wake_piece(p: int) -> void:
	var list: Array = st._batch_members.get(keys[p], [])
	for i in list.size():
		if list[i] is int:
			list[i] = _make(list[i])
	var cell: StructureCell = cells.get(p)
	if cell != null and is_instance_valid(cell):
		cell.free()
	cells.erase(p)


## All of them, now: `why` is who needed it (counted: `whole_wakes`).
func wake_all(why: StringName) -> void:
	if rows == null:
		return
	var n := asleep_n()
	if n > 0:
		whole_wakes.append([st.structure_id, n, why])
		if trace:
			print("StructureSleep: %s made whole at once (%d rows) for %s" % [st.structure_id, n, why])
			print_stack()
		for p: int in cells.keys():
			_wake_piece(p)
	_waking.clear()
	_wake_i = 0
	_ordering = -1
	_ordered = []
	if order_stale:
		fix_order()


## Some more of them, within `budget` (a unit a member made), the pieces nearest `near` (world) first:
## true once it's whole.
func wake_some(budget: WorkBudget, near := Vector3.INF) -> bool:
	if rows == null:
		return true
	if not _sleeping.is_empty() or not _going.is_empty():
		stop_sleeping()
	if asleep_n() > 0 and (_waking.is_empty() or (near != Vector3.INF and near.distance_squared_to(_wake_near) > 9.0)):
		# (the order again once you've moved 3 m: the piece in hand first, the rest by how near)
		var hand: Variant = _waking[0] if not _waking.is_empty() and _wake_i > 0 else null
		_waking = cells.keys()
		_waking.sort()
		if near != Vector3.INF:
			_wake_near = near
			var local := st.global_transform.affine_inverse() * near
			var by: Array = []
			for p: int in _waking:
				by.append([(cells[p] as StructureCell).middle.distance_squared_to(local), p])
			by.sort()
			_waking = by.map(func(e: Array) -> int: return e[1])
		if hand != null and cells.has(hand):
			_waking.erase(hand)
			_waking.push_front(hand)
		else:
			_wake_i = 0
			_wake_len = -1
	while not _waking.is_empty():
		var p: int = _waking[0]
		var cell: StructureCell = cells.get(p)
		if cell == null:
			_waking.pop_front()
			_wake_i = 0
			_wake_len = -1
			continue
		var list: Array = st._batch_members.get(keys[p], [])
		if list.size() != _wake_len:
			_wake_i = 0  # (something left or joined its batch since: from its start)
			_wake_len = list.size()
		while _wake_i < list.size():
			if list[_wake_i] is int:
				if budget.over():
					return false
				list[_wake_i] = _make(list[_wake_i])
				budget.spend(1)
			_wake_i += 1
		cell.free()
		cells.erase(p)
		_waking.pop_front()
		_wake_i = 0
		_wake_len = -1
	if asleep_n() > 0:
		return false  # (rows with no cell: none should be; the next call looks again)
	# Every member a node: `_order` as built, a slice at a time (a lookup a row).
	if order_stale:
		if _ordering < 0:
			_ordering = 0
			_ordered = []
		var n := rows.size()
		while _ordering < n:
			if budget.over():
				return false
			var to := mini(_ordering + 256, n)
			for row in range(_ordering, to):
				var m: StructureMember = st.members.get(rows.ids[row])
				if m != null:
					_ordered.append(m)
			budget.spend(8)
			_ordering = to
		_set_order(_ordered)
	return true


## `st._order` put right: the members that are nodes, the table's in row order, then the ones added since.
func fix_order() -> void:
	order_stale = false  # (first: `st._order`'s getter asks this while it's stale)
	if rows == null:
		return
	var out: Array[StructureMember] = []
	for row in rows.size():
		var m: StructureMember = st.members.get(rows.ids[row])
		if m != null:
			out.append(m)
	_set_order(out)


func _set_order(out: Array[StructureMember]) -> void:
	order_stale = false
	var kept: Array[StructureMember] = []
	for m in extras:
		if is_instance_valid(m) and st.members.get(m.member_id) == m:
			out.append(m)
			kept.append(m)
	extras = kept
	st._order = out
	st._by_stack = []
	st._panes_of = -1
	_ordering = -1
	_ordered = []


# --- sleeping ---------------------------------------------------------------------------------------

## A pass under way (some pieces looked at, more to go).
func sleeping() -> bool:
	return _sleep_started


## The pass under way given up (touched, or wanted awake): what's gone to rows stays so.
func stop_sleeping() -> void:
	if not _going.is_empty():
		_finish_piece()
	_sleeping.clear()
	_sleep_started = false


## Some more of its members to rows, within `budget` (a unit a member gone): true once the pass has
## looked at every batch piece. `pinned` are members something else holds (member -> true: a prop's
## floor board, a stair's ramp's treads, a door's leaf): they stay. The caller has found it quiet
## (`Structure.quiet`) this tick.
func sleep_some(budget: WorkBudget, pinned: Dictionary) -> bool:
	if not _sleep_started:
		if not order_stale and asleep_n() == 0 and rows != null and rows.size() != st.members.size() - extras.size():
			rows = null  # (members were taken out or the build changed since: a table of what's there now)
		if rows == null:
			if st._order.is_empty():
				return true
			rows = MemberRows.new(st._order, st.structure_id)
			keys.clear()
			key_i.clear()
			extras.clear()
			_wood_i = PackedInt32Array()
			_wood_i.resize(rows.size())
			_wood_i.fill(-1)
			keep.clear()
			for l: DoorLeaf in Doors.leaves_of(st):
				for m: StructureMember in l.members:
					keep[m.member_id] = true
			for m: StructureMember in st._order:
				# (a door's bar and its brackets: DoorKick finds them among the building's nodes)
				if m.kind == &"bar" or String(m.member_id).contains("bar_bracket"):
					keep[m.member_id] = true
		# What the last analysis found stays; the nodes it looked at are let go (they're about to be freed).
		st.wait_analysis()
		if st.last_analysis != null:
			st.last_analysis.let_go()
		st._records.clear()
		st._record_stale.clear()
		_sleeping = st._batch_members.keys()
		_sleep_started = true
	while true:
		if not _going.is_empty():
			if not _go_some(budget, pinned):
				return false
			continue
		if _sleeping.is_empty():
			break
		if budget.over():
			return false
		var key: Array = _sleeping.pop_front()
		_begin_piece(key, budget, pinned)
	_sleep_started = false
	st._by_stack = []
	st._panes_of = -1
	return true


func _may_sleep(m: StructureMember, key: Array, pinned: Dictionary) -> bool:
	return rows.row_of.has(m.member_id) and not pinned.has(m) and not keep.has(m.member_id) and st._batched.get(m) == key and not st._fire_look.has(m) \
			and not st._hide_after.has(m) and not st._show_after.has(m) \
			and m.collision_layer == rows.layer and m.collision_mask == rows.mask and MemberRows.can_sleep(m)


# A batch piece looked at: the cell for everything of it that will be rows (those already, and those
# about to go) made and in the world first, so it's solid throughout; then its members go (`_go_some`).
func _begin_piece(key: Array, budget: WorkBudget, pinned: Dictionary) -> void:
	if not st._batch_members.has(key) or st._fire_mats.has(key) or st._batch_dirty.has(key):
		return
	var list: Array = st._batch_members[key]
	var going: Array = []
	var at := PackedInt32Array()
	var of_rows := PackedInt32Array()
	for i in list.size():
		var e: Variant = list[i]
		if e is int:
			of_rows.append(e)
		elif _may_sleep(e, key, pinned):
			going.append(e)
			at.append(i)
			of_rows.append(rows.row_of[(e as StructureMember).member_id])
	budget.spend(1 + list.size() / 8)
	if going.is_empty():
		return
	var p := _piece_of(key)
	# (The rows' shapes come from the table, the members' from themselves: taken now, so the cell is whole.)
	for m: StructureMember in going:
		rows.take(rows.row_of[m.member_id], m, p)  # (a row only once it's gone: `_go_some`)
	_go_at = at
	_go_tick = Engine.get_physics_frames()
	var cell := StructureCell.make(st, p, of_rows, rows)
	cell.asleep = of_rows.size() - going.size()
	st.add_child(cell, false, Node.INTERNAL_MODE_BACK)
	var old: StructureCell = cells.get(p)
	if old != null and is_instance_valid(old):
		old.free()
	cells[p] = cell
	_going = going
	_go_i = 0
	_go_key = key


func _go_some(budget: WorkBudget, pinned: Dictionary) -> bool:
	var key: Array = _go_key
	var p: int = key_i[key]
	var list: Array = st._batch_members.get(key, [])
	var cell: StructureCell = cells.get(p)
	while _go_i < _going.size():
		if budget.over():
			return false
		var m: StructureMember = _going[_go_i]
		var at := _go_at[_go_i]
		_go_i += 1
		# (On the tick its cell was made nothing has touched it since it was looked at; on a later one,
		# it's looked at again and written down as it is now.)
		var later := Engine.get_physics_frames() != _go_tick
		if later and (not is_instance_valid(m) or not _may_sleep(m, key, pinned)):
			if cell != null:
				cell.stale = true  # (touched since the cell was made: it stays a node, the cell's made again)
			continue
		if at >= list.size() or not is_same(list[at], m):
			at = list.find(m)
		if at < 0:
			if cell != null:
				cell.stale = true
			continue
		var row: int = rows.row_of[m.member_id]
		if later:
			rows.take(row, m, p)
		rows.gone(row)
		var wi := st._wood_row(m, key)
		_wood_i[row] = wi
		if wi >= 0:
			var wr: Array = st._wood_rows[key]
			var of: PackedInt64Array = wr[0]
			of[wi] = 0  # (nobody's till it's made again)
			wr[0] = of
		list[at] = row
		st._batched.erase(m)
		st.members.erase(m.member_id)
		order_stale = true
		if cell != null:
			cell.asleep += 1
		m.free()
		budget.spend(1)
	_finish_piece()
	return true


# The piece in hand done (or stopped part way): its cell made again if it holds a shape whose member
# didn't go after all.
func _finish_piece() -> void:
	var key: Array = _go_key
	var p: int = key_i.get(key, -1)
	var part_way := _go_i < _going.size()
	_going = []
	_go_i = 0
	_go_key = null
	if p < 0:
		return
	var cell: StructureCell = cells.get(p)
	if cell == null:
		return
	if not cell.stale and not part_way:
		return
	var of_rows := PackedInt32Array()
	for e: Variant in st._batch_members.get(key, []):
		if e is int:
			of_rows.append(e)
	cell.free()
	cells.erase(p)
	if of_rows.is_empty():
		return
	var again := StructureCell.make(st, p, of_rows, rows)
	st.add_child(again, false, Node.INTERNAL_MODE_BACK)
	cells[p] = again


## All of it that can be, now (a load: before anyone's there to see a long frame).
func sleep_now(pinned: Dictionary) -> void:
	var all := WorkBudget.new(INF, 1 << 40)
	for i in 4:
		if sleep_some(all, pinned):
			return


## The members something else holds by the node, whatever structure they're of (member -> true): the
## boards a kit prop's feet stand on and its own grounded ones, what a glass prop stands on and hangs
## from, a stair's ramp's stringers, a door leaf's boards, what a stick of dynamite is stuck to. These
## stay nodes (their holders read a freed member as a lost footing, a fallen stair, a broken door).
static func pins_of(of: Structure) -> Dictionary:
	var out := {}
	if not of.is_inside_tree():
		return out
	var tree := of.get_tree()
	for s: Node in tree.get_nodes_in_group(&"structures"):
		var feet: Variant = s.get(&"_feet")  # (KitProp)
		if feet is Dictionary:
			for m: Variant in feet:
				out[m] = true
				for u: Variant in feet[m]:
					if u is Array and not (u as Array).is_empty() and u[0] != null:
						out[u[0]] = true
		var ramps: Variant = s.get(&"ramps")  # (SpecBuilding)
		if ramps is Array:
			for r: Variant in ramps:
				if r is Array and (r as Array).size() > 1 and r[1] is Array:
					for m: Variant in r[1]:
						out[m] = true
	for g: Node in tree.get_nodes_in_group(&"glass_props"):
		var under: Variant = g.get(&"_under")
		if under is Array:
			for u: Variant in under:
				if u is Array and not (u as Array).is_empty() and u[0] != null:
					out[u[0]] = true
		var anchor: Variant = g.get(&"_anchor")
		if anchor != null:
			out[anchor] = true
	var doors := Doors.find(tree)
	if doors != null:
		for l: DoorLeaf in doors.leaves:
			if l.building == of:
				for m: Variant in l.members:
					out[m] = true
	for d: Node in tree.get_nodes_in_group(&"dynamite"):
		var to: Variant = d.get(&"stuck_to")
		if to != null:
			out[to] = true
	return out


## Its resting pieces whose middle is within `radius` of `at` (world) made now (you're on top of them: a
## ride's end, a load). How many members that made.
func wake_within(at: Vector3, radius: float) -> int:
	if rows == null or cells.is_empty():
		return 0
	var local := st.global_transform.affine_inverse() * at
	var before := asleep_n()
	for p: int in cells.keys():
		if (cells[p] as StructureCell).middle.distance_to(local) <= radius:
			_wake_piece(p)
			piece_wakes += 1
	if _waking.size() > 0:
		_waking.clear()
		_wake_i = 0
		_wake_len = -1
	return before - asleep_n()
