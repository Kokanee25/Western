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
## The cells that stand for its sleeping rows, each by a number of its own (`_cell_of` a row).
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
## A member made on its own because something touched or looked at it (a light's ray, a foot, a ball)
## stays a node this long before it may be a row again (TownMemory sets it: a light looks at the same
## boards every time, and letting them go between looks would make them over and over).
var touched_hold_s := 0.0
var _woke_at := PackedFloat64Array()
var _touched := {}  # (id -> when, till there's a table)
# Row -> its member made to be looked at (`look_row`), in no tree, till the row's made a node.
var _views := {}
# Row -> where it is in its batch's list (`Structure._batch_members`), and the cell it rests in.
var _list_at := PackedInt32Array()
var _cell_of := PackedInt32Array()
var _next_cell := 0
var _piece_cells := {}  # batch piece -> the cells made for it (PackedInt32Array of keys)

## A cell stands for at most this many members, neighbours in their batch piece's list: turning one
## shape of a body off has Jolt build the body's whole shape again (134 us for a piece's 512, 4 for 32).
const CELL_ROWS := 32
var _now := 0.0

## Every whole wake done at once: [structure id, how many rows, why]. Play should add none (the bench and
## the tests read it); `wake_some` is the way in.
static var whole_wakes: Array = []
## Members made again one at a time (a far shot's), and by the piece.
## `-- --trace-wakes`: each whole wake printed with who asked (finding what makes a building whole).
static var trace := "--trace-wakes" in OS.get_cmdline_user_args()
static var single_wakes := 0
## With the trace on: who asked for each member made one at a time, "function (file:line)" -> how many
## (the first caller outside this file and outside the structure's own `get_member`, `member_at`,
## `resolve`): which call of a settle makes how many.
static var wake_callers := {}
const _ASKERS: Array[String] = ["get_member", "member_at", "member_near", "resolve", "wake_id", "wake_row"]
## Members made to be looked at (`look_row`).
static var looks := 0
static var piece_wakes := 0
## The time spent making members, whoever asked (us): a measure reads it a tick and zeroes it.
static var made_us := 0
## Where a tick's share went, stage by stage (µs), while `timing` is on (TownMemory zeroes it each
## tick and keeps the ticks over its limit: `tools/town_memory_run.gd -- --stages`).
static var timing := false
static var stage_us := {}
static var _burst_tick := -1
static var _burst := 0

# The wake under way, a slice a tick: the pieces still to do (the first one in hand), and how far
# through its list.
var _waking: Array = []
var _wake_near := Vector3.INF
var _wake_i := -1
# Each cell's middle by its number (`cells`' key), side by side for the order by how near (`wake_some`).
var _cell_mid := PackedVector3Array()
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
var _go_b := -1
# The piece being looked at, a slice a call (`_begin_piece`).
var _bp_key: Variant = null
var _bp_c := 0
var _bp_i := 0
var _bp_going: Array = []
var _bp_at := PackedInt32Array()
var _bp_rows := PackedInt32Array()
var _bp_cell: StructureCell
var _bp_ci := 0
var _bp_tick := -1
# The table being made, a slice a call (`sleep_some`), till it's `rows`.
var _table: MemberRows
var _table_i := 0
var _table_keep := {}
var _tabled := false


func _init(structure: Structure) -> void:
	st = structure


func asleep_n() -> int:
	return rows.asleep_n if rows != null else 0


## Every member a node and `_order` as built.
func whole() -> bool:
	return asleep_n() == 0 and not order_stale and cells.is_empty()


func note_added(m: StructureMember) -> void:
	if rows != null and not rows.row_of.has(m.member_id):
		extras.append(m)


## Gone with a rebuild: the cells freed, nothing kept.
func drop() -> void:
	for p: int in cells:
		if is_instance_valid(cells[p]):
			(cells[p] as Node).free()
	cells.clear()
	free_views()
	rows = null
	_touched.clear()
	want_whole = false
	want_settle = false
	keys.clear()
	key_i.clear()
	_piece_cells.clear()
	extras.clear()
	order_stale = false
	_waking.clear()
	_sleeping.clear()
	_going.clear()
	_drop_begun()
	_table = null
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


# `t0` to now put down against `stage`; now.
static func lap(stage: StringName, t0: int) -> int:
	var t := Time.get_ticks_usec()
	if timing:
		stage_us[stage] = int(stage_us.get(stage, 0)) + t - t0
	return t


# --- waking -----------------------------------------------------------------------------------------

# A row's member made and in the structure again (not yet in its batch's list: the caller's).
func _make(row: int) -> StructureMember:
	var t0 := Time.get_ticks_usec()
	var m: StructureMember = _views.get(row)
	if m != null and is_instance_valid(m):
		# What a light has been looking at is the member now: the same object, so whoever holds it
		# (a lamp's list of what its rays touch) holds the member.
		_views.erase(row)
		rows.woke(row)
		_woke_at[row] = World.now()
	else:
		m = rows.make(row)
	var t1 := lap(&"make.row", t0)
	st.add_child(m)
	t1 = lap(&"make.add", t1)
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
	made_us += lap(&"make.lists", t1) - t0
	return m


## One member, now. Its cell's shape for it is off (it has its own body again).
func wake_row(row: int) -> StructureMember:
	if rows == null or row < 0 or row >= rows.size():
		return null
	if rows.asleep[row] == 0:
		return st.members.get(rows.ids[row])
	var m := _put(row)
	_woke_at[row] = World.now()
	single_wakes += 1
	if trace:
		for f: Dictionary in get_stack():
			if not String(f.function) in _ASKERS:
				var who := "%s (%s:%d)" % [f.function, String(f.source).get_file(), f.line]
				wake_callers[who] = int(wake_callers.get(who, 0)) + 1
				break
		if Engine.get_physics_frames() != _burst_tick:
			_burst_tick = Engine.get_physics_frames()
			_burst = 0
		_burst += 1
		if _burst == 40:
			print("StructureSleep: 40 members of %s made one at a time on a tick" % st.structure_id)
			print_stack()
	var b := _cell_of[row]
	var cell: StructureCell = cells.get(b)
	if cell != null:
		cell.asleep -= 1
		if cell.asleep <= 0:
			cell.free()
			cells.erase(b)
		else:
			cell.off(row)
	return m


# A row's member made and put where the row was in its batch's list.
func _put(row: int) -> StructureMember:
	var t0 := Time.get_ticks_usec()
	var list: Array = st._batch_members[keys[rows.piece[row]]]
	var at := _at_of(row, list)
	lap(&"wake.place", t0)
	var m := _make(row)
	if at >= 0:
		list[at] = m
	else:
		push_error("StructureSleep: row %d of %s wasn't in its batch's list" % [row, st.structure_id])
	return m


# Where a row is in its batch's list: as written down when it went, or, a member having left the list
# since (the rest moved up), found again, every row of the list at once.
func _at_of(row: int, list: Array) -> int:
	var at := _list_at[row]
	if at >= 0 and at < list.size() and list[at] is int and list[at] == row:
		return at
	for i in list.size():
		if list[i] is int:
			_list_at[list[i]] = i
	at = _list_at[row]
	return at if at >= 0 and at < list.size() and list[at] is int and list[at] == row else -1


func wake_id(id: StringName) -> StructureMember:
	if rows == null:
		return null
	var row: int = rows.row_of.get(id, -1)
	if row < 0 or rows.asleep[row] == 0:
		return null
	return wake_row(row)


## A batch piece's sleeping members, now (its batch is about to be read: Structure._dirty_batch).
func wake_key(key: Array) -> void:
	var p: int = key_i.get(key, -1)
	if p < 0:
		return
	var list: Array = st._batch_members.get(key, [])
	var any := false
	for i in list.size():
		if list[i] is int:
			list[i] = _make(list[i])
			any = true
	for b: int in _piece_cells.get(p, []):
		var cell: StructureCell = cells.get(b)
		if cell != null:
			if is_instance_valid(cell):
				cell.free()
			cells.erase(b)
	_piece_cells.erase(p)
	if any:
		piece_wakes += 1


# A cell's members made, and the cell gone.
func _wake_block(b: int) -> void:
	var cell: StructureCell = cells.get(b)
	if cell == null:
		return
	for row in cell.rows:
		if rows.asleep[row] == 1:
			_put(row)
	if is_instance_valid(cell):
		cell.free()
	cells.erase(b)


## All of them, now: `why` is who needed it (counted: `whole_wakes`).
func wake_all(why: StringName) -> void:
	if rows == null:
		return
	var n := asleep_n()
	if n > 0:
		if whole_wakes.size() < 256:  # (a record to read, not a log to grow all evening)
			whole_wakes.append([st.structure_id, n, why])
		if trace:
			print("StructureSleep: %s made whole at once (%d rows) for %s" % [st.structure_id, n, why])
			print_stack()
		for b: int in cells.keys():
			_wake_block(b)
	_waking.clear()
	_wake_i = -1
	_ordering = -1
	_ordered = []
	if order_stale:
		fix_order()


## Some more of them, within `budget` (a unit a member made), the cells nearest `near` (world) first:
## true once it's whole. With `within`, only the cells whose middle is that near (the ones right by you
## in every building before the far end of any).
func wake_some(budget: WorkBudget, near := Vector3.INF, within := INF) -> bool:
	if rows == null:
		return true
	var t0 := Time.get_ticks_usec()
	var here := st.global_transform.affine_inverse() * near if near != Vector3.INF else Vector3.ZERO
	if _sleep_started:
		stop_sleeping()
		t0 = lap(&"wake.stop_rest", t0)
	# (the order again once you've moved 3 m, on this building's tick of eight, so a street's buildings
	# don't all sort their cells on one: the cell in hand first, the rest by how near)
	var turn := (Engine.get_physics_frames() + int(st.get_instance_id())) % 8 == 0
	if asleep_n() > 0 and (_waking.is_empty() or (turn and near != Vector3.INF and near.distance_squared_to(_wake_near) > 9.0)):
		var hand: Variant = _waking[-1] if not _waking.is_empty() and _wake_i >= 0 else null
		_waking = cells.keys()
		if near == Vector3.INF:
			_waking.sort()
			_waking.reverse()  # (taken from the back: the first made first)
		else:
			# By how near, the nearest last. (Their middles read from one packed list and sorted as
			# packed pairs: asking each cell for its middle was 1.0 to 1.3 ms for the hotel's, each
			# 3 m you walked.)
			_wake_near = near
			var n := _waking.size()
			var by := PackedVector2Array()
			by.resize(n)
			for i in n:
				var b: int = _waking[i]
				by[i] = Vector2(_cell_mid[b].distance_squared_to(here), b)
			by.sort()
			for i in n:
				_waking[n - 1 - i] = int(by[i].y)
		if hand != null and cells.has(hand):
			_waking.erase(hand)
			_waking.append(hand)
		else:
			_wake_i = -1
		t0 = lap(&"wake.order", t0)
	while not _waking.is_empty():
		var b: int = _waking[-1]
		var cell: StructureCell = cells.get(b)
		if cell == null:
			_waking.pop_back()
			_wake_i = -1
			continue
		if within < INF and _wake_i < 0 and cell.middle.distance_to(here) > within:
			return false
		if _wake_i < 0:
			_wake_i = 0
		while _wake_i < cell.rows.size():
			var row := cell.rows[_wake_i]
			if rows.asleep[row] == 1:
				if budget.over():
					return false
				_put(row)
				budget.spend(1)
			_wake_i += 1
		if budget.over():
			# (The cell's body let go is a call's work of its own, 0.15 to 0.3 ms with its 32 shapes: on
			# top of the members just made it took a tick's share to 0.9 ms. The next call begins with
			# it. Its members are all nodes meanwhile and it stands where they do, as it has while
			# they were being made.)
			return false
		var t1 := Time.get_ticks_usec()
		cell.free()
		cells.erase(b)
		_waking.pop_back()
		_wake_i = -1
		lap(&"wake.cell_freed", t1)
	if asleep_n() > 0:
		return false  # (rows with no cell: none should be; the next call looks again)
	# Every member a node: `_order` as built, a slice at a time (a lookup a row).
	if order_stale:
		t0 = Time.get_ticks_usec()
		if _ordering < 0:
			_ordering = 0
			_ordered = []
		var n := rows.size()
		var by_id := st.members
		var ids := rows.ids
		while _ordering < n:
			if budget.over():
				lap(&"wake.order_rows", t0)
				return false
			# (64 a look at the clock: 256 of them ran 0.2 to 0.35 ms past the tick's share)
			var to := mini(_ordering + 64, n)
			for row in range(_ordering, to):
				var m: StructureMember = by_id.get(ids[row])
				if m != null:
					_ordered.append(m)
			budget.spend(2)
			_ordering = to
		t0 = lap(&"wake.order_rows", t0)
		_set_order(_ordered)
		lap(&"wake.set_order", t0)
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
	_table = null
	_drop_begun()


## Some more of its members to rows, within `budget` (a unit a member gone): true once the pass has
## looked at every batch piece. `pinned` are members something else holds (member -> true: a prop's
## floor board, a stair's ramp's treads, a door's leaf): they stay. The caller has found it quiet
## (`Structure.quiet`) this tick.
func sleep_some(budget: WorkBudget, pinned: Dictionary) -> bool:
	_now = World.now()
	_tabled = false
	var t0 := Time.get_ticks_usec()
	if not _sleep_started:
		if not order_stale and asleep_n() == 0 and rows != null and rows.size() != st.members.size() - extras.size():
			# (members were taken out or the build changed since: a table of what's there now, what was
			# touched still touched)
			for row in rows.size():
				if _woke_at[row] > -1e17:
					_touched[rows.ids[row]] = _woke_at[row]
			rows = null
		if rows == null:
			# The table of what's there now, a slice a call (the hotel's 15,700 ids are 15 ms at once).
			var order := st._order
			if order.is_empty():
				return true
			if _table == null or _table.size() != order.size():
				_table = MemberRows.new(order, st.structure_id, false)
				_table_i = 0
				_table_keep = {}
			var filled := false
			while _table_i < order.size():
				if budget.over():
					lap(&"rest.table", t0)
					return false
				filled = true
				var to := mini(_table_i + 128, order.size())
				_table.fill(order, _table_i, to)
				for i in range(_table_i, to):
					var m: StructureMember = order[i]
					# (a door's bar and its brackets: DoorKick finds them among the building's nodes)
					if m.kind == &"bar" or String(m.member_id).contains("bar_bracket"):
						_table_keep[m.member_id] = true
				_table_i = to
				budget.spend(3)
			t0 = lap(&"rest.table", t0)
			if filled and budget.over():
				return false  # (the table's end is a call's work of its own: 0.5 ms for the hotel's)
			rows = _table
			_table = null
			_tabled = true
			keys.clear()
			key_i.clear()
			_piece_cells.clear()
			if cells.is_empty():
				_next_cell = 0
				_cell_mid = PackedVector3Array()
			extras.clear()
			_wood_i = PackedInt32Array()
			_wood_i.resize(rows.size())
			_wood_i.fill(-1)
			_woke_at = PackedFloat64Array()
			_woke_at.resize(rows.size())
			_woke_at.fill(-1e18)
			for id: StringName in _touched:
				var row: int = rows.row_of.get(id, -1)
				if row >= 0:
					_woke_at[row] = _touched[id]
			_touched.clear()
			_list_at = PackedInt32Array()
			_list_at.resize(rows.size())
			_list_at.fill(-1)
			_cell_of = PackedInt32Array()
			_cell_of.resize(rows.size())
			_cell_of.fill(-1)
			keep = _table_keep
			_table_keep = {}
			# (A door leaf's boards: with a Doors in the world they're pinned each pass, `pins_last`; with
			# none, a lab's or a test's, they're found here, once.)
			if not st.is_inside_tree() or Doors.find(st.get_tree()) == null:
				for l: DoorLeaf in Doors.leaves_of(st):
					for m: StructureMember in l.members:
						keep[m.member_id] = true
		if _tabled:
			lap(&"rest.table_end", t0)
			return false  # (the table's last slice was this call's work: the pass starts on the next)
		# What the last analysis found stays; the nodes it looked at are let go (they're about to be freed).
		st.wait_analysis()
		if st.last_analysis != null:
			st.last_analysis.let_go()
		st._records.clear()
		st._record_stale.clear()
		# Every batch piece's list in runs of CELL_ROWS: a cell each.
		_sleeping = []
		for key: Array in st._batch_members:
			var n := (st._batch_members[key] as Array).size()
			for c in range((n + CELL_ROWS - 1) / CELL_ROWS):
				_sleeping.append([key, c])
		_sleep_started = true
		t0 = lap(&"rest.begin", t0)
	while true:
		if not _going.is_empty():
			t0 = Time.get_ticks_usec()
			var went := _go_some(budget, pinned)
			lap(&"rest.go", t0)
			if not went:
				return false
			continue
		if _bp_key != null:
			if not _begin_piece(_bp_key, _bp_c, budget, pinned):
				return false
			continue
		if _sleeping.is_empty():
			break
		if budget.over():
			return false
		var next: Array = _sleeping.pop_back()
		if not _begin_piece(next[0], next[1], budget, pinned):
			return false
	_sleep_started = false
	st._by_stack = []
	st._panes_of = -1
	return true


func _may_sleep(m: StructureMember, key: Array, pinned: Dictionary) -> bool:
	var row: int = rows.row_of.get(m.member_id, -1)
	if row < 0 or _now - _woke_at[row] < touched_hold_s:
		return false
	return not pinned.has(m) and not keep.has(m.member_id) and st._batched.get(m) == key and not st._fire_look.has(m) \
			and not st._hide_after.has(m) and not st._show_after.has(m) \
			and m.collision_layer == rows.layer and m.collision_mask == rows.mask and MemberRows.can_sleep(m)


# A run of a batch piece's list looked at (CELL_ROWS of it), a slice a call: which of its members will
# go, their rows written; then a cell for those, made off to one side and put in the world whole, so
# it's solid throughout; then the members go (`_go_some`). True once that's ready, or there's nothing
# of it to go. (The ones of the run that rest already stay in the cells they went to.)
func _begin_piece(key: Array, c: int, budget: WorkBudget, pinned: Dictionary) -> bool:
	if _bp_key == null:
		if not st._batch_members.has(key) or st._fire_mats.has(key) or st._batch_dirty.has(key):
			return true
		if c * CELL_ROWS >= (st._batch_members[key] as Array).size():
			return true
		_bp_key = key
		_bp_c = c
		_bp_i = c * CELL_ROWS
		_bp_going = []
		_bp_at = PackedInt32Array()
		_bp_rows = PackedInt32Array()
		_bp_tick = Engine.get_physics_frames()
	var t0 := Time.get_ticks_usec()
	var list: Array = st._batch_members.get(key, [])
	var p := _piece_of(key)
	var end := mini((c + 1) * CELL_ROWS, list.size())
	var looked := false
	while _bp_i < end:
		if budget.over():
			lap(&"rest.look", t0)
			return false
		looked = true
		# (2 at a time: a look at a member and its row written is 0.04 to 0.08 ms, and 8 of them ran a
		# resting tick's share from 0.25 ms to 0.7)
		var to := mini(_bp_i + 2, end)
		for i in range(_bp_i, to):
			var e: Variant = list[i]
			if not e is int and _may_sleep(e, key, pinned):
				var row: int = rows.row_of[(e as StructureMember).member_id]
				rows.take(row, e, p)  # (a row only once it's gone: `_go_some`)
				_bp_going.append(e)
				_bp_at.append(i)
				_bp_rows.append(row)
		_bp_i = to
		if to % 8 == 0 or to == end:
			budget.spend(1)  # (a unit for 8 looked at, as it was: the count's pace under World.deterministic is unchanged)
	t0 = lap(&"rest.look", t0)
	if _bp_going.is_empty():
		_bp_key = null
		return true
	if looked and budget.over():
		# (The cell's making is a call's work of its own: the look and the cell together were 0.75 to
		# 1.1 ms of a tick. `_go_some` looks at each again, as it does whenever the tick has moved on.)
		return false
	var cell := StructureCell.make(st, p, _bp_rows, rows)
	cell.asleep = 0
	st.add_child(cell, false, Node.INTERNAL_MODE_BACK)
	var b := _next_cell
	_next_cell += 1
	cells[b] = cell
	_cell_mid.append(cell.middle)
	if not _piece_cells.has(p):
		_piece_cells[p] = PackedInt32Array()
	(_piece_cells[p] as PackedInt32Array).append(b)
	_going = _bp_going
	_go_at = _bp_at
	_go_tick = _bp_tick
	_go_i = 0
	_go_key = key
	_go_b = b
	_bp_key = null
	_bp_going = []
	budget.spend(1)
	lap(&"rest.cell", t0)
	return true


func _drop_begun() -> void:
	if _bp_cell != null and is_instance_valid(_bp_cell):
		_bp_cell.free()
	_bp_cell = null
	_bp_key = null
	_bp_going = []


func _go_some(budget: WorkBudget, pinned: Dictionary) -> bool:
	var key: Array = _go_key
	var p: int = key_i[key]
	var list: Array = st._batch_members.get(key, [])
	var cell: StructureCell = cells.get(_go_b)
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
		_list_at[row] = at
		_cell_of[row] = _go_b
		st._batched.erase(m)
		st.members.erase(m.member_id)
		order_stale = true
		if cell != null:
			cell.asleep += 1
		m.free()
		budget.spend(1)
	_finish_piece()
	return true


# The cell in hand done (or stopped part way): made again if it holds a shape whose member didn't go
# after all.
func _finish_piece() -> void:
	var key: Variant = _go_key
	var b := _go_b
	var part_way := _go_i < _going.size()
	_going = []
	_go_i = 0
	_go_key = null
	_go_b = -1
	if key == null or b < 0:
		return
	var cell: StructureCell = cells.get(b)
	if cell == null:
		return
	if not cell.stale and not part_way:
		return
	var of_rows := PackedInt32Array()
	for row in cell.rows:
		if rows.asleep[row] == 1 and _cell_of[row] == b:
			of_rows.append(row)
	cell.free()
	cells.erase(b)
	if of_rows.is_empty():
		return
	var again := StructureCell.make(st, key_i[key], of_rows, rows)
	st.add_child(again, false, Node.INTERNAL_MODE_BACK)
	cells[b] = again
	_cell_mid[b] = again.middle


## Its resting members in cells that come within `radius` of `at` (world) made now: a blast is about to
## ask the physics what's in its reach, and what it breaks has to be members. How many that made.
func wake_within(at: Vector3, radius: float) -> int:
	if rows == null or cells.is_empty():
		return 0
	var local := st.global_transform.affine_inverse() * at
	var before := asleep_n()
	for b: int in cells.keys():
		var box: AABB = (cells[b] as StructureCell).bounds
		var near := local.clamp(box.position, box.end)
		if near.distance_to(local) <= radius:
			_wake_block(b)
	if before != asleep_n():
		_waking.clear()
		_wake_i = -1
	return before - asleep_n()


## Its resting members whose own boxes touch `box` (world) made now, one at a time out of their cells
## (a cell with none left goes): the fire's grid, placing what heat could reach
## (FireSystem._place_resting). How many that made; the members themselves onto `made`.
func wake_in(box: AABB, made: Array = []) -> int:
	if rows == null or cells.is_empty():
		return 0
	var xf := st.global_transform
	# (A cell's bounds are its members' sizes; a dressed board's mesh can stand a little proud of that.)
	var local := (xf.affine_inverse() * box).grow(0.3)
	var before := asleep_n()
	for b: int in cells.keys():
		var cell: StructureCell = cells[b]
		if not cell.bounds.intersects(local):
			continue
		for row in cell.rows:
			if rows.asleep[row] == 0 or not rows.world_box(row, xf).intersects(box):
				continue
			made.append(_put(row))
			cell.asleep -= 1
			if cell.asleep > 0:
				cell.off(row)
		if cell.asleep <= 0:
			cell.free()
			cells.erase(b)
	if before != asleep_n():
		_waking.clear()
		_wake_i = -1
	return before - asleep_n()


## The member of a row for something that only looks at it (a room's light: its ray reads the board's
## wood and its drawn colour, and keeps hold of it to hear of its breaking): the member itself if it's a
## node; if it's a row, the member made but kept to one side, in no tree and no physics space, the row
## still resting and its cell still what's solid there. When the row is next made a node, that same
## object is the one that goes in (`_make`). A third of a wake's cost, and a room's light looks at a
## hundred boards of a wall on one tick.
func look_row(row: int) -> StructureMember:
	if rows == null or row < 0 or row >= rows.size():
		return null
	if rows.asleep[row] == 0:
		_woke_at[row] = World.now()
		return st.members.get(rows.ids[row])
	var v: StructureMember = _views.get(row)
	if v == null or not is_instance_valid(v):
		var t0 := Time.get_ticks_usec()
		v = rows.make(row, false)
		_views[row] = v
		looks += 1
		made_us += Time.get_ticks_usec() - t0
	return v


## The row a looked-at member stands for (`look_row` made it), -1 if it isn't one.
func looked_row(m: StructureMember) -> int:
	if rows == null or m.is_inside_tree():
		return -1
	var row: int = rows.row_of.get(m.member_id, -1)
	return row if row >= 0 and _views.get(row) == m else -1


## The looked-at members freed (they're in no tree: the structure's going, or being built again).
func free_views() -> void:
	for v: Variant in _views.values():
		if is_instance_valid(v):
			(v as Node).free()
	_views.clear()


## Something looked at or touched this member while it was a node (a light's ray, a ball): it stays one
## (`touched_hold_s`), as one made for a look does.
func note_touched(m: StructureMember) -> void:
	if touched_hold_s <= 0.0:
		return
	if rows != null:
		var row: int = rows.row_of.get(m.member_id, -1)
		if row >= 0:
			_woke_at[row] = World.now()
	else:
		_touched[m.member_id] = World.now()


## How many of its members rest in pieces whose middle is within `radius` of `at` (world).
func resting_near(at: Vector3, radius: float) -> int:
	var n := 0
	var local := st.global_transform.affine_inverse() * at
	for p: int in cells:
		var c: StructureCell = cells[p]
		if c.middle.distance_to(local) <= radius:
			n += c.asleep
	return n


## Why its members that are nodes are nodes (reason -> how many), for a measure's table.
func why_awake() -> Dictionary:
	var out := {}
	for m: StructureMember in st.members.values():
		var why := MemberRows.why_not(m)
		if why == "":
			if keep.has(m.member_id):
				why = "kept (a door's)"
			elif not st._batched.has(m):
				why = "in no batch"
			elif st._fire_look.has(m) or st._hide_after.has(m) or st._show_after.has(m):
				why = "its look changing"
			elif rows != null and not rows.row_of.has(m.member_id):
				why = "added since the table"
			elif rows != null and (m.collision_layer != rows.layer or m.collision_mask != rows.mask):
				why = "its own collision layers"
			else:
				why = "could rest"
		out[why] = int(out.get(why, 0)) + 1
	return out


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
	var nodes := of.get_tree().get_nodes_in_group(&"structures")
	pins_some(nodes, 0, out, WorkBudget.new(INF, 1 << 40))
	pins_last(of, out)
	return out


## `pins_of` a slice at a time (the valley's 700 structures are 2 ms at once, its glass 1.4 to 2 ms):
## `nodes` the structures group and the glass (`pin_nodes`), from `from`; returns where it got to
## (`nodes.size()`: done, then `pins_tail`). `only`: just this building's members are written down
## (the pass that rests it asks of no others, and the town's pins were 1.2 ms to let go of at its end).
static func pins_some(nodes: Array, from: int, out: Dictionary, budget: WorkBudget, only: Structure = null) -> int:
	var i := from
	while i < nodes.size():
		if i % 8 == 0:
			if budget.over():
				return i
			budget.spend(1)
		var s: Node = nodes[i]
		i += 1
		if not is_instance_valid(s):
			continue
		var feet: Variant = s.get(&"_feet")  # (KitProp)
		if feet is Dictionary:
			for m: Variant in feet:
				_pin(out, m, only)
				for u: Variant in feet[m]:
					if u is Array and not (u as Array).is_empty() and u[0] != null:
						_pin(out, u[0], only)
		var ramps: Variant = s.get(&"ramps")  # (SpecBuilding)
		if ramps is Array:
			for r: Variant in ramps:
				if r is Array and (r as Array).size() > 1 and r[1] is Array:
					for m: Variant in r[1]:
						_pin(out, m, only)
		var under: Variant = s.get(&"_under")  # (GlassProp: what it stands on)
		if under is Array:
			for u: Variant in under:
				if u is Array and not (u as Array).is_empty() and u[0] != null:
					_pin(out, u[0], only)
		var anchor: Variant = s.get(&"_anchor")  # (GlassProp: what it hangs from)
		if anchor != null:
			_pin(out, anchor, only)
	return i


static func _pin(out: Dictionary, m: Variant, only: Structure) -> void:
	if only == null or (m is Node and (m as Node).get_parent() == only):
		out[m] = true


## What `pins_some` goes through: the structures, then the glass.
static func pin_nodes(tree: SceneTree) -> Array:
	var nodes := tree.get_nodes_in_group(&"structures")
	nodes.append_array(tree.get_nodes_in_group(&"glass_props"))
	return nodes


## The glass's pins, a door leaf's boards and what dynamite is stuck to, at once (`pins_of`, a tool).
static func pins_last(of: Structure, out: Dictionary) -> void:
	if not of.is_inside_tree():
		return
	pins_some(of.get_tree().get_nodes_in_group(&"glass_props"), 0, out, WorkBudget.new(INF, 1 << 40))
	pins_tail(of, out)


## `of`'s door leaves' boards and what dynamite is stuck to (few: not sliced).
static func pins_tail(of: Structure, out: Dictionary) -> void:
	if not of.is_inside_tree():
		return
	var tree := of.get_tree()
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
