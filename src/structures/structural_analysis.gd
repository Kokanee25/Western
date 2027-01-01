class_name StructuralAnalysis
extends RefCounted
## How the weight of a structure comes down through its members to the ground, and how hard each
## member is working. Pure rules over a Structure's members (no physics), so they're tested
## headless.
##
## Loads flow top-down through the support graph (a member rests on lower tiers, or on the same kind
## stacked underneath it): each member
## carries its own weight, any `extra_load` on it, and the share of everything resting on it at the
## point where it rests. Then:
## - upright members (posts, studs) are checked in compression: crushing, or buckling for slender
##   ones (sheathed studs are braced by the boards nailed to them);
## - lying members (joists, beams, rafters, boards) are checked in bending over their spans between
##   supports, with overhangs as cantilevers; a member left hanging off one support is held only by
##   its nails (TimberTuning.joint_moment);
## - bullet holes weaken the section they pass through.
## Utilisation = demand / capacity; over 1 it breaks.

const BENDING_KINDS := [&"joist", &"floor_board", &"plate", &"beam", &"header", &"ledger", &"rafter",
		&"roof_board", &"ridge", &"furniture_top", &"cap", &"bent_sill", &"stringer", &"girt"]
const COMPRESSION_KINDS := [&"post", &"stud", &"cripple"]
const BRACED_KINDS := [&"stud", &"cripple"]
## Supports closer than this along a member count as one.
const SAME_SUPPORT := 0.03
## Bearing points closer than this (m) are one bearing (a post's top, a beam's width: the widest
## timber a member rests across here is 0.16 m): one support for tipping (#1459).
const ONE_BEARING := 0.2

var tuning: TimberTuning
## What it found, a member at a time: `load_of(id)` newtons coming down through the member (its own
## weight and everything it carries), `utilisation_of` demand / capacity for a checked member,
## `mode_of` what's governing (&"bending", &"compression", &"buckling", &"joint"; masonry's &"bearing",
## &"bond"), `critical_t_of` t along the member where it's working hardest (for where it snaps).
## Kept packed by the member's number (`_number_of`: its row in the support graph), 25 bytes a member
## (#2209: as four dictionaries by id they were 83 bytes a load and 64 each of the rest, 2.1 MB of the
## hotel's kept analysis); NaN, or mode 0, where a member has none.
var _load := PackedFloat64Array()
var _util := PackedFloat64Array()
var _crit := PackedFloat64Array()
var _mode := PackedByteArray()
const MODES: Array[StringName] = [&"", &"bending", &"compression", &"buckling", &"joint", &"bearing", &"bond"]
enum {_NONE, _BENDING, _COMPRESSION, _BUCKLING, _JOINT, _BEARING, _BOND}
## The same as dictionaries by id, made for the asking (a test, a lab's table, a tool): every member's
## at once. Whatever asks about one member in play asks `load_of` and the rest.
var load: Dictionary:
	get:
		return _table(_core.table(0) if _core != null else _load)
var utilisation: Dictionary:
	get:
		return _table(_core.table(1) if _core != null else _util)
var critical_t: Dictionary:
	get:
		return _table(_core.table(2) if _core != null else _crit)
var mode: Dictionary:
	get:
		var out := {}
		var modes: PackedByteArray = _core.modes() if _core != null else _mode
		for n in modes.size():
			if modes[n] != 0:
				out[_id_of(n)] = MODES[modes[n]]
		return out
## Members with no load path to the ground.
var falling: Array[StringName] = []
## Total load delivered to the ground (N): should equal the structure's weight.
var ground_load := 0.0:
	get:
		return _core.ground() if _core != null else ground_load
## What each member was handed from above last time, a contributor's loads together: kept between runs
## for the members `begin_update` doesn't work out again (`received_by(id)`). A load is packed, 24
## bytes a load (`_LOAD`): the contributor's number (`_number_of`, int32), where in structure space
## (three float32, as a Vector3 holds them) and N (float64), so what's read back is what was put in.
## (#2209: as [id, where, N, ...] in an Array it was 72 bytes a load and four fifths of what a
## building's analysis keeps: the hotel's 160,000 loads 13.7 MB of its 15.4.)
##
## Kept as one list a building (#2209: a list a support was an allocation each and a dictionary over
## them, 31 MB in the planned town for 18 of loads). `_packed` holds every worked-out support's loads,
## each support's behind how many bytes they are (int32, `_HEAD`); `_at[number]` is where a support's
## begin, -1 for none. From the top, a member's list is packed as it's worked out: everything over it
## has been by then, so nothing more comes. `_received` (support id -> its loads) holds the lists still
## being handed to, and those an update has changed: `begin_update` takes what it works out again out of
## the packed list (`_unpack`), and `_repack` puts them back once enough of the packed list is dead.
var _packed := PackedByteArray()
var _at := PackedInt32Array()
## The bytes of `_packed` no support's any more.
var _dead := 0
## `_packed` has been added to since it was last cut to its size (`_trim`).
var _loose := false
var _received := {}
const _LOAD := 24
const _HEAD := 4
## Packed again (on the worker) once more than one part in this many of `_packed` is dead.
const REPACK_PART := 4
## A contributor's number in its loads is its row in the structure's support graph as this analysis
## began (`_rows`, row -> id: the graph's own list, not a copy), so nearly none needs a table (id -> int
## for every member was 104 bytes each). One the graph doesn't hold (a cut's new end) gets the next
## number past the rows, its id back from `_ids[number - _rows.size()]`; that one, and one whose record
## has lost its row (links of its own since: looked up by its id, so it's the number it had), is in
## `_number`.
var _rows: Array[StringName] = []
var _number := {}
var _ids: Array[StringName] = []
## From the top (`begin`): every member is worked out once, so none has last time's loads to take
## back off its supports (`begin_update`'s members have).
var _fresh := true

## The sums in the native plugin (#2324): `LoadCore` (addons/saltcreek_native/src/loads.rs), the load
## solver of Sean's Rust structure core held to this script operation for operation, so every number
## is the script's to the bit (tools/loads_sum.gd, tests/test_native_loads.gd). What's broken, what
## falls, which members a change reaches and their order stay here (`begin`, `begin_update`); the core
## keeps the tables and the loads handed down, and works the members out, on one of the plugin's
## workers where the script's ran on Godot's. A masonry structure's analysis stays the script's. Off
## (`-- --analysis=script`, or a build without the plugin): this script does it all, as before.
static var native := ClassDB.class_exists(&"LoadCore") and not "--analysis=script" in OS.get_cmdline_user_args()
## This analysis's LoadCore, or null: the sums are the script's.
var _core: Object
## The core is working on one of the plugin's workers, up to `_run_to` of `_sorted`.
var _core_run := false
var _run_to := 0
## How far `let_go_of_done` has let the members' geometry notes go (the core's).
var _notes_gone := 0
## A record's flags as the core reads them (loads.rs, F_*).
const F_GROUNDED := 1
const F_UPRIGHT := 2
const F_COMPRESSION := 4
const F_BUCKLING := 8
const F_BENDING := 16
const F_WEAK := 32


func _init(t: TimberTuning = null) -> void:
	tuning = t if t != null else load_tuning()


static func load_tuning() -> TimberTuning:
	return load("res://config/timber.tres")


func analyse(structure: Structure, extra_broken := {}) -> StructuralAnalysis:
	begin(structure, extra_broken)
	advance(_sorted.size())
	return self


# The members' records (LoadRecord), one for each of `_sorted`, copied a slice at a time on the main
# thread (`prepare`), so `advance` reads no Node and can run on a worker (`run_async`, more-cores
# step 8): an analysis's numbers are the records', worked out by the members' own methods.
var _recs: Array = []
var _prepared := 0
## The worker's task while it's working the rest out (-1: none).
var _task := -1


## Copy the next `count` members' records (the structure's, taken again where they've changed).
## True when every one is ready.
func prepare(count: int) -> bool:
	_structure.wait_analysis()  # (another analysis of it on a worker reads the records)
	var to := mini(_prepared + count, _sorted.size())
	if _core != null:
		for i in range(_prepared, to):
			_hand(i, _sorted[i])
		_prepared = to
		return _prepared >= _sorted.size()
	if _recs.size() != _sorted.size():
		_recs.resize(_sorted.size())
	for i in range(_prepared, to):
		_recs[i] = _structure.record_of(_sorted[i])
	_prepared = to
	return _prepared >= _sorted.size()


# The `i`th member of the run handed to the core. A member whose links are the graph's own (nearly
# every one) hands over only what changes it (LoadRecord.take_state, the member's own sums, or its
# row's): the core reads its supports and where it bears on them from the graph (`take_row`). One with
# links of its own (a cut's ends, a hinged lid) hands over its whole record (`_hand_record`). The core
# keeps what it's handed, and the structure knows which still stand (Structure.record_held, the rule
# its script records are kept by), so a round hands over only what changed.
func _hand(i: int, id: StringName) -> void:
	var st := _structure
	if st.record_held(id) and _core.keep(i, _number_of_id(id)):
		return  # (unchanged since the core was last handed it)
	var m: StructureMember = st.members.get(id)
	var r := _state
	var link := -1
	var axis := Vector3.ZERO
	var length := 0.0
	var partners := _NO_PARTNERS
	if m != null:
		if not is_instance_valid(m):
			return  # freed: nothing's worked out for it
		if m._links is int:
			link = m._links
		if not native_rows or link < 0 or link >= _rows.size() or _rows[link] != id:
			_hand_record(i, st.record_of(id))
			return
		r.take_state(m, tuning, false)
		if not r.upright:
			axis = m.axis()
			length = m.length()
			if m.kind == &"rafter":
				partners = _standing(_ridge_partners(m.touches(), axis, st))
	else:
		var rows: MemberRows = st.sleep.rows if st.sleep != null else null
		var row := rows.resting(id) if rows != null else -1
		if row < 0:
			return  # gone
		link = rows.link_of(row)
		if not native_rows or link < 0 or link >= _rows.size() or _rows[link] != id:
			_hand_record(i, st.record_of(id))
			return
		r.take_row_state(rows, row, tuning, false)
		if not r.upright:
			axis = rows.axis_of(row)
			var size := rows.size_of(row)
			length = size[StructureMember.axis_index_of(size)]
			if rows.kind_of(row) == &"rafter":
				partners = _standing(_ridge_partners(rows.touches(row, st.support_graph), axis, st))
	st.record_read(id)
	_core.take_row(i, link, _flags_of(r), r.weight, r.extra_load, r.c_capacity, r.b_capacity, r.weak_t, length, r.origin, axis,
			r.extra_points, partners)


## Members whose links are the graph's own are read from it by the core (`_hand`); off, every member
## hands over its whole LoadRecord (a test holds the two to each other, record for record).
static var native_rows := true
# What `_hand` reads a member's state into, each in turn.
var _state := LoadRecord.new()
const _NO_PARTNERS: PackedInt32Array = []


# A record's flags for the core.
static func _flags_of(r: LoadRecord) -> int:
	var flags := 0
	if r.grounded:
		flags |= F_GROUNDED
	if r.upright:
		flags |= F_UPRIGHT
	if r.compression:
		flags |= F_COMPRESSION
		if r.c_mode == &"buckling":
			flags |= F_BUCKLING
	if r.bending:
		flags |= F_BENDING
	if r.weak_given:
		flags |= F_WEAK
	return flags


# The numbers of those of `ids` still standing.
func _standing(ids: Array[StringName]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for id in ids:
		if not _gone.has(id):
			out.append(_number_for(id))
	return out


# The `i`th member of the run handed to the core from its LoadRecord: its supports, where it bears on
# each and where that is along it, and its partners, by their numbers. A support that's gone isn't
# handed (gone for good while this analysis lasts).
func _hand_record(i: int, r: LoadRecord) -> void:
	if r == null:
		return  # freed: nothing's worked out for it
	assert(not r.masonry)
	var number := _number_of(r, true)
	var geo := r.geo
	var lying := not geo.is_empty()
	var sup := PackedInt32Array()
	var sup_at := PackedVector3Array()
	var taps := PackedFloat64Array()
	for k in r.supported_by.size():
		var s := r.supported_by[k]
		if _gone.has(s):
			continue
		sup.append(_number_for(s))
		sup_at.append(r.support_at[k])
		var t0 := NAN
		var t1 := NAN
		if lying:
			var ts: Array = geo.support_t[s]
			t0 = ts[0]
			if ts.size() > 1:
				t1 = ts[1]
		taps.append(t0)
		taps.append(t1)
	_core.take(i, number, _flags_of(r), PackedFloat64Array([r.weight, r.extra_load, r.c_capacity, r.b_capacity, r.weak_t,
			geo.length if lying else 0.0, geo.half if lying else 0.0]), r.origin, geo.axis if lying else Vector3.ZERO,
			r.extra_points, sup, sup_at, taps, _standing(geo.partners) if lying else _NO_PARTNERS)


## Broken, or with nothing under it (found falling).
func is_gone(id: StringName) -> bool:
	return _gone.has(id)


# The number of a standing member the core is told of as another's support or partner: its own, or
# the next one free (a cut's new end that hasn't been worked out yet).
func _number_for(id: StringName) -> int:
	var n := _number_of_id(id)
	if n < 0:
		n = _rows.size() + _ids.size()
		_ids.append(id)
		_number[id] = n
	return n


# `id` is gone (broken, or fallen): the core is told its number, if it has one (one with none has
# handed nothing down, and is never handed as a support).
func _went(id: StringName) -> void:
	_gone[id] = true
	var n := _number_of_id(id)
	if n >= 0 and n < _gone_row.size():
		_gone_row[n] = 1
	if _core != null and n >= 0:
		_core.set_gone(n)


## How many members' records are still to copy.
func unprepared() -> int:
	return _sorted.size() - _prepared


## The rest of the analysis on a worker, as far as its records are prepared (`warm_analysis` goes a
## slice at a time; everyone else prepares every one first). Its numbers are read only
## after `wait()`; the structure waits for it before anything else touches this analysis or its
## records (Structure.wait_analysis).
func run_async() -> void:
	assert(_prepared > _next and _task < 0 and not _core_run)
	if _core != null:
		_run_to = _prepared
		_core_run = true
		_core.start(_prepared - _next)
		return
	# High priority (issue #392: a low-priority task queued at quit can hang the game).
	_task = WorkerThreadPool.add_task(_run_rest, true, "structural analysis")


func _run_rest() -> void:
	_advance(_prepared - _next)
	if left() <= 0 and _dead * REPACK_PART > _packed.size():
		_repack()


## Done with the worker (blocks till it is).
func wait() -> void:
	if _core_run:
		_core.wait()
		_core_run = false
		_next = _run_to
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func busy() -> bool:
	return _task >= 0 or _core_run


## On a worker and not finished (busy() stays true till it's waited for).
func running() -> bool:
	if _core_run:
		return _core.running()
	return _task >= 0 and not WorkerThreadPool.is_task_completed(_task)


# An analysis can also be done a slice at a time (`begin`, then `advance` until it says it's
# done: FireSystem checks burning buildings that way, so a big one isn't one long frame).
var _structure: Structure
var _gone := {}
## The same by the graph's rows (1: gone), for an update's walks over the graph: a byte read, no name looked up.
var _gone_row := PackedByteArray()
## The members to work out, top-down, by id: a record is taken from the node, or from the row of one
## at rest as a row (Structure.record_of), so an update makes none (#2209).
var _sorted: Array[StringName] = []
var _next := 0
## The last begin_update's seeds and the members it works (for the labs).
var last_seeds := 0
var last_set := 0


## Set up: what's broken and what's fallen, the members top-down, nothing worked out yet.
func begin(structure: Structure, extra_broken := {}) -> void:
	structure.wait_analysis()
	_structure = structure
	var broken := extra_broken.duplicate()
	for m in structure.get_members():
		if m.broken:
			broken[m.member_id] = true
	falling = structure.members_without_load_path(broken)
	_gone = broken.duplicate()
	for id in falling:
		_gone[id] = true
	wait()
	_core = ClassDB.instantiate(&"LoadCore") if native and not structure is MasonryStructure else null
	# Top-down: the structure's stack order (sorted once) the other way round.
	_sorted.clear()
	var up := structure.by_stack()
	for i in range(up.size() - 1, -1, -1):
		if not _gone.has(up[i].member_id):
			_sorted.append(up[i].member_id)
	_received = {}
	_packed = PackedByteArray()
	_at = PackedInt32Array()
	_dead = 0
	_loose = true
	_rows = structure.support_graph.ids if structure.support_graph != null else ([] as Array[StringName])
	_number = {}
	_ids = []
	_load.clear()
	_util.clear()
	_crit.clear()
	_mode.clear()
	_fresh = true
	ground_load = 0.0
	_next = 0
	_recs.clear()
	_prepared = 0
	_notes_gone = 0
	if _core != null:
		var g := structure.support_graph
		_core.begin(_rows.size())
		if g != null:
			_core.set_graph(g.rest, g.rest_at, g.boxes)
	_gone_row = PackedByteArray()
	_gone_row.resize(_rows.size())
	for id: StringName in broken:
		_went(id)
	for id: StringName in falling:
		_went(id)
	if _core != null:
		_core.start_run(_sorted.size(), tuning.joint_moment, tuning.joint_uplift)
	else:
		_room(_rows.size() - 1)
	structure.records_all_stale()  # from the top: every member's record taken again


## The analysis brought up to date after a change, instead of done again from the top (`advance`
## finishes it, as after `begin`): only the members whose loads can have changed are worked out
## again. `dirty` (id -> true) is what changed since the last run: a member broken (snapped,
## dropped, cut, burnt away, shattered), one whose weight or strength changed (char, a hole, a man
## sitting on it), one that lost the ground under it, or one newly added (a cut's ends). A member's
## load comes only from what rests on it, so a change spreads downward through the supports, and
## what has lost its last support falls, and what rested on that with it, upward. Everything else
## keeps last time's loads. (A blast in the spec saloon settled in 64 rounds of all 5,150 members,
## 10 s on one frame, 2026-10-25; a round of this is the few dozen near the damage.) False when it
## can't: no run of this structure yet, or a dirty member has been freed.
##
## `stop` (id -> true): members worked out again whose supports aren't, for this update's sake
## (the trestle's caps over bents with nothing broken in them, while a train's weight moves along
## its deck: a load-only change; the bents' loads catch up the next time they're reached).
func begin_update(structure: Structure, dirty: Dictionary, stop := {}) -> bool:
	if _structure != structure or _structure == null:
		return false
	var t_seeds := Prof.start()
	if _fresh:
		_in_one_place()
	_fresh = false
	if _core != null:
		_core.updating()
	# A member is read where it is: its node, or, at rest as a row, its row (MemberRows: `tab`, none
	# made for the reading; #2209: a ball through a resting barber's wall made 193 members here, the
	# hit board's supports down to the ground). What rests as a row has nothing done to it: not broken.
	var nodes := structure.members
	var tab: MemberRows = structure.sleep.rows if structure.sleep != null and structure.sleep.asleep_n() > 0 else null
	var g := structure.support_graph
	var seeds := {}
	var newly_gone: Array[StringName] = []
	var dropped := {}  # found falling before, and fallen since
	# A run left unfinished (a slice a frame, then something gave way): its remainder is done again.
	for i in range(_next, _sorted.size()):
		var id := _sorted[i]
		if not _gone.has(id) and (is_instance_valid(nodes.get(id)) or (tab != null and tab.resting(id) >= 0)):
			seeds[id] = true
	for id: StringName in dirty:
		var m: StructureMember = nodes.get(id)
		if m == null:
			if tab == null or tab.resting(id) < 0:
				return false
			seeds[id] = true
		elif m.broken:
			if _gone.has(id):
				dropped[id] = true  # (what it touched was seeded when it was found)
				seeds.erase(id)
				continue
			_went(id)
			newly_gone.append(id)
			seeds.erase(id)
			for n in m.touches():
				if not _gone.has(n):
					seeds[n] = true
		elif not _gone.has(id):  # (one found falling falls, whatever's changed about it since)
			seeds[id] = true
	if not dropped.is_empty():
		falling.assign(falling.filter(func(id: StringName) -> bool: return not dropped.has(id)))
	var hung := falling.size()  # (those before it hung already, their numbers gone)
	# What has lost its last support falls, and what rested on it with it, upward: the dirty
	# members themselves (the ground dug from under one) and what rested on the newly gone.
	var queue: Array[StringName] = newly_gone.duplicate()
	for id: StringName in seeds.keys():
		if _unheld(id, nodes.get(id), tab, g):
			_fall(id, seeds, queue)
	while not queue.is_empty():
		var gone_id: StringName = queue.pop_back()
		var gm: StructureMember = nodes.get(gone_id)
		var link := _link_of(gone_id, gm, tab)
		if link >= 0:
			for k in range(g.hold_at[link], g.hold_at[link + 1]):
				var on := g.hold[k]
				if _gone_row[on] == 0:
					_look_up(g.ids[on], nodes, tab, g, seeds, queue)
		else:
			for d: StringName in _names_of(gone_id, gm, tab, g, 1):
				if not _gone.has(d):
					_look_up(d, nodes, tab, g, seeds, queue)
	# What those falling touched is worked out again, where it stands.
	for i in range(hung, falling.size()):
		var id := falling[i]
		var fm: StructureMember = nodes.get(id)
		var link := _link_of(id, fm, tab)
		if link >= 0:
			for k in range(g.touch_at[link], g.touch_at[link + 1]):
				var on := g.touch[k]
				if _gone_row[on] == 0:
					seeds[g.ids[on]] = true
		else:
			for n: StringName in _names_of(id, fm, tab, g, 2):
				if not _gone.has(n):
					seeds[n] = true
	Prof.stop(&"bu_seeds", t_seeds)
	var t_closure := Prof.start()
	# Down through the supports: everything the seeds hand their load to. (`stack`: a member by its row in
	# the graph, an int, or by its name; `in_it`: the rows already in the set.)
	var set := {}
	var in_set: Array[StringName] = []
	var rungs := PackedFloat64Array()
	var places: Array[int] = []
	var numbers := PackedInt32Array()
	var on_ground := PackedByteArray()
	var in_it := PackedByteArray()
	in_it.resize(_rows.size())
	var stack: Array = seeds.keys()
	while not stack.is_empty():
		var top: Variant = stack.pop_back()
		var id: StringName
		if top is int:
			if in_it[top] != 0:
				continue
			id = _rows[top]
			if set.has(id):
				continue
		else:
			id = top
			if set.has(id) or _gone.has(id):
				continue
		var m: StructureMember = nodes.get(id)
		var row := -1
		if m != null:
			if m.broken:
				continue
		else:
			row = tab.resting(id) if tab != null else -1
			if row < 0:
				continue
		set[id] = true
		var link := _link_of(id, m, tab)
		if link >= 0:
			in_it[link] = 1
		places.append(in_set.size())
		in_set.append(id)
		rungs.append(m.stack_key if m != null else tab.stack_of(row))
		on_ground.append(1 if (m.grounded if m != null else tab.grounded(row)) else 0)
		numbers.append(link if link >= 0 else _number_for(id))  # (a cut's new end gets its number here, whoever sums it)
		if stop.has(id):
			continue  # (what it rests on is taken out of the packed list as it's handed to: `_handed`)
		if link >= 0:
			for k in range(g.rest_at[link], g.rest_at[link + 1]):
				var on := g.rest[k]
				if in_it[on] == 0 and _gone_row[on] == 0:
					stack.append(on)
			continue
		for sup in _names_of(id, m, tab, g, 0):
			if not _gone.has(sup) and not set.has(sup):
				stack.append(sup)
	Prof.stop(&"bu_closure", t_closure)
	var t_forget := Prof.start()
	# Those gone take their numbers (and what they handed down) with them; those to do again start
	# clean, their loads from above kept but for what the set itself hands down, worked out afresh.
	for id: StringName in newly_gone:
		var n := _number_of_id(id)
		_forget(n, _grounded(id, nodes, tab))
		_unpack(id, n)
		_received.erase(id)
	for i in range(hung, falling.size()):
		var id := falling[i]
		var n := _number_of_id(id)
		_forget(n, _grounded(id, nodes, tab))
		_unpack(id, n)
		_received.erase(id)
	# Top-down, as the whole is (a member's supports always come lower in the stack): the set's places
	# sorted by their members' rungs (the same comparisons in the same order as the members themselves
	# sorted, so two on one rung come out as they always did).
	for at in places:
		_forget(numbers[at], on_ground[at] != 0)
		if _core == null:
			_unpack(in_set[at], numbers[at])
	Prof.stop(&"bu_forget", t_forget)
	places.sort_custom(func(a: int, b: int) -> bool: return rungs[a] > rungs[b])
	_sorted.clear()
	for at in places:
		_sorted.append(in_set[at])
	last_set = set.size()
	last_seeds = seeds.size()
	_next = 0
	_recs.clear()
	_prepared = 0
	_notes_gone = 0
	if _core != null:
		_core.start_run(_sorted.size(), tuning.joint_moment, tuning.joint_uplift)
	return true


# A standing member's row in the graph, where its links are the graph's own (its node's word, or its
# resting row's); -1: it has links of its own (a cut's ends, a hinged lid), or there's no such member.
func _link_of(id: StringName, m: StructureMember, tab: MemberRows) -> int:
	var link := -1
	if m != null:
		if m._links is int:
			link = m._links
	elif tab != null:
		var row := tab.resting(id)
		if row >= 0:
			link = tab.link_of(row)
	return link if link >= 0 and link < _rows.size() and _rows[link] == id else -1


# A member's neighbours by name, in a list of their own: what it rests on (0), what rests on it (1),
# what it touches (2).
func _names_of(id: StringName, m: StructureMember, tab: MemberRows, g: SupportGraph, which: int) -> Array[StringName]:
	if m != null:
		return m.rests_on() if which == 0 else m.holds_up() if which == 1 else m.touches()
	var row := tab.resting(id) if tab != null else -1
	if row < 0:
		return []
	return tab.rests_on(row, g) if which == 0 else tab.holds_up(row, g) if which == 1 else tab.touches(row, g)


# Is a member (`m`, or at rest as a row) off the ground with no support left standing?
func _unheld(id: StringName, m: StructureMember, tab: MemberRows, g: SupportGraph) -> bool:
	if m != null:
		if m.grounded:
			return false
	else:
		var row := tab.resting(id) if tab != null else -1
		if row < 0 or tab.grounded(row):
			return false
	var link := _link_of(id, m, tab)
	if link >= 0:
		for k in range(g.rest_at[link], g.rest_at[link + 1]):
			if _gone_row[g.rest[k]] == 0:
				return false
		return true
	for s in _names_of(id, m, tab, g, 0):
		if not _gone.has(s):
			return false
	return true


# `d` rested on something that's gone: it falls too if nothing else holds it.
func _look_up(d: StringName, nodes: Dictionary, tab: MemberRows, g: SupportGraph, seeds: Dictionary, queue: Array[StringName]) -> void:
	var m: StructureMember = nodes.get(d)
	if m != null and m.broken:
		_went(d)  # broken behind the structure's back: gone all the same, and so is what it did for the rest
		queue.append(d)
		for n in m.touches():
			if not _gone.has(n):
				seeds[n] = true
	elif _unheld(d, m, tab, g):
		_fall(d, seeds, queue)


# `id` falls: gone (what it touches is worked out again once all that falls with it is known).
func _fall(id: StringName, seeds: Dictionary, queue: Array[StringName]) -> void:
	_went(id)
	falling.append(id)
	queue.append(id)
	seeds.erase(id)


# Is `id` on the ground (its node's word, or its row's)? False for one that's neither.
static func _grounded(id: StringName, nodes: Dictionary, tab: MemberRows) -> bool:
	var m: StructureMember = nodes.get(id)
	if m != null:
		return m.grounded
	var row := tab.resting(id) if tab != null else -1
	return row >= 0 and tab.grounded(row)


## A member's numbers out of the tables (gone, or about to be worked out again), and what it
## handed down out of its supports' loads.
## (What it handed down comes off its supports as it's worked out again, in `advance`: a gone
## member's supports are gone with it or worked out again themselves, and a support worked out
## again reads only the live members' loads.)
func _forget(n: int, on_ground: bool) -> void:
	if _core != null:
		_core.forget(n, on_ground)
		return
	if n < 0 or n >= _load.size():
		return
	if on_ground and not is_nan(_load[n]):
		ground_load -= _load[n]
	_load[n] = NAN
	_util[n] = NAN
	_crit[n] = NAN
	_mode[n] = 0


## Work out the next `count` members (top-down), their records copied first. True when they're
## all done. (Main thread; the worker's is `_advance`.)
func advance(count: int) -> bool:
	var to := mini(_next + count, _sorted.size())
	if _prepared < to:
		prepare(to - _prepared)
	return _advance(count)


## The next `count` members worked out from their records: no Node read.
func _advance(count: int) -> bool:
	if _core != null:
		_core.advance(count)
		_next = mini(_next + count, _sorted.size())
		return _next >= _sorted.size()
	var gone := _gone
	var rows := _rows
	var n_rows := rows.size()
	var ids := _ids
	var fresh := _fresh
	var to := mini(_next + count, _recs.size())
	for i in range(_next, to):
		var m: LoadRecord = _recs[i]
		if m == null:
			continue  # freed
		var loads: Array = []
		var from_above: Variant = _received.get(m.member_id) if fresh else _handed(m.member_id)
		if from_above != null:
			var fa: PackedByteArray = from_above
			for k in range(0, fa.size(), _LOAD):
				var n := fa.decode_s32(k)
				if not gone.has(rows[n] if n < n_rows else ids[n - n_rows]):  # a gone member's last loads are still listed; they don't count
					loads.append(Vector3(fa.decode_float(k + 4), fa.decode_float(k + 8), fa.decode_float(k + 12)))
					loads.append(fa.decode_double(k + 16))
		var total := m.weight + m.extra_load
		for ep: Vector2 in m.extra_points:
			total += ep.y
		for li in range(1, loads.size(), 2):
			total += float(loads[li])
		var number := _number_of(m, true)
		_room(number)
		_load[number] = total
		if from_above != null and (fresh or (from_above as PackedByteArray).is_empty()):
			if fresh:  # all it will be handed: packed (`_packed`)
				_pack(number, from_above)
			_received.erase(m.member_id)
		var supports: Array[StringName] = []
		for s in m.supported_by:
			if not gone.has(s):
				supports.append(s)
				# Last pass's loads from this member off the support, before this pass's go on.
				if not fresh:
					var onto := _handed(s)
					var less := _take_back(onto, number)
					if less.size() != onto.size():
						_received[s] = less
		if m.masonry:
			if m.grounded:
				ground_load += total
			elif not supports.is_empty():
				_masonry(m, number, loads, supports, gone, total)
			continue
		if m.grounded:
			ground_load += total
			if m.compression and m.upright:
				_check_compression(m, number, total)
			continue
		if supports.is_empty():
			continue  # can't happen: it would be falling
		if m.upright:
			if m.compression:
				_check_compression(m, number, total)
			var share := total / supports.size()
			for s in supports:
				_deliver(m, s, m.bears_at(s), share)
		else:
			_bend(m, number, loads, supports, gone)
	_next = to
	if left() <= 0:
		_trim()
	return _next >= _recs.size()


## The records already worked from, and their members' geometry notes, let go (a warming's slice).
func let_go_of_done() -> void:
	if _core != null:
		for i in range(_notes_gone, _next):
			var m: StructureMember = _structure.members.get(_sorted[i])
			if m != null and is_instance_valid(m):
				m.forget_analysis()
		_notes_gone = _next
		_core.let_go_done()
		if left() <= 0:
			let_go()
		return
	for i in range(_next - 1, -1, -1):
		if _recs[i] == null:
			break
		_recs[i] = null
		var m: StructureMember = _structure.members.get(_sorted[i])
		if m != null and is_instance_valid(m):
			m.forget_analysis()
	if left() <= 0:
		let_go()


## Done: its working copies let go (the members' records, the order it went in); what it found stays,
## which is all `begin_update` reads.
func let_go() -> void:
	assert(_task < 0 and not _core_run and left() <= 0)
	if _core != null:
		_core.let_go()
	_recs.clear()
	_sorted.clear()
	_prepared = 0
	_next = 0


## How many members are still to do (0 when it's done).
func left() -> int:
	return _sorted.size() - _next


## `m` hands `newtons` down onto its support `s` at `at` (structure space): onto s's loads from
## above (by contributor, so `begin_update` can take m's back).
func _deliver(m: LoadRecord, s: StringName, at: Vector3, newtons: float) -> void:
	var n := _number_of(m, true)
	var got: Variant = _received.get(s)
	var onto: PackedByteArray = got if got != null else PackedByteArray()
	var k := onto.size()
	onto.resize(k + _LOAD)
	onto.encode_s32(k, n)
	onto.encode_float(k + 4, at.x)
	onto.encode_float(k + 8, at.y)
	onto.encode_float(k + 12, at.z)
	onto.encode_double(k + 16, newtons)
	_received[s] = onto


## What member `id` was handed from above, `_LOAD` bytes a load (empty: nothing). Main thread.
func received_by(id: StringName) -> PackedByteArray:
	var n := _number_of_id(id)
	if _core != null:
		return _core.list(n)
	var out := _packed_at(n)
	out.append_array(_received.get(id, PackedByteArray()))  # (both: handed more since it was packed)
	return out


# Number `n`'s loads in the packed list, a copy (empty: none there).
func _packed_at(n: int) -> PackedByteArray:
	var at := _at[n] if n >= 0 and n < _at.size() else -1
	return _packed.slice(at + _HEAD, at + _HEAD + _packed.decode_s32(at)) if at >= 0 else PackedByteArray()


# `list`, all that number `n` is handed, onto the end of the packed list.
func _pack(n: int, list: PackedByteArray) -> void:
	var at := _packed.size()
	_at[n] = at
	_packed.resize(at + _HEAD)
	_packed.encode_s32(at, list.size())
	_packed.append_array(list)


# Member `id`'s loads (its number `n`) out of the packed list into `_received`, to be changed: an empty
# list where it has none, so `_handed` knows it's been looked for.
func _unpack(id: StringName, n: int) -> void:
	if _core != null:
		return  # (the core keeps the lists: a gone member's are let go as it's told)
	var at := _at[n] if n >= 0 and n < _at.size() else -1
	if at < 0:
		if not _received.has(id):
			_received[id] = PackedByteArray()
		return
	var list := _packed_at(n)
	_dead += _HEAD + list.size()
	_at[n] = -1
	var since: Variant = _received.get(id)  # (handed to it since it was packed)
	if since != null:
		list.append_array(since)
	_received[id] = list


# From the top is over: a support handed more after its list was packed (one on a rung with what it holds
# up) has it all in `_received`, so an update finds each support's in one place or the other.
func _in_one_place() -> void:
	for id: StringName in _received.keys():
		_unpack(id, _number_of_id(id))


# An update's: what `id` has been handed. `begin_update` has taken out of the packed list everything it
# works out again; anything else handed to (under a member of `stop`) is taken out here, its number by
# its id alone (the worker reads no member).
func _handed(id: StringName) -> PackedByteArray:
	var got: Variant = _received.get(id)
	if got == null:
		var n: int = _number.get(id, -1)
		_unpack(id, n if n >= 0 else _rows.find(id))
		got = _received[id]
	return got


# The packed list written again without what's dead in it, and with the lists updates have changed.
func _repack() -> void:
	var old := _packed
	_packed = PackedByteArray()
	_dead = 0
	for n in _at.size():
		var at := _at[n]
		if at >= 0:
			_at[n] = _packed.size()
			_packed.append_array(old.slice(at, at + _HEAD + old.decode_s32(at)))
			continue
		var id := _id_of(n)
		var list: Variant = _received.get(id)
		if list != null:
			if not (list as PackedByteArray).is_empty():
				_pack(n, list)
			_received.erase(id)
	_loose = true
	_trim()


# The room the packed list grew into and didn't need, and the emptied table's, let go.
func _trim() -> void:
	if not _loose:
		return
	_loose = false
	_packed = _packed.slice(0)
	if _received.is_empty():
		_received = {}


## `m`'s number in its loads (`_LOAD`): the same every time it's asked. -1 for one with none yet, when
## `make` is off (it has handed nothing down).
func _number_of(m: LoadRecord, make: bool) -> int:
	var row := m.row
	if row >= 0 and row < _rows.size() and _rows[row] == m.member_id:
		return row
	var n: int = _number.get(m.member_id, -1)
	if n < 0:
		n = _rows.find(m.member_id)
		if n < 0:
			if not make:
				return -1
			n = _rows.size() + _ids.size()
			_ids.append(m.member_id)
		_number[m.member_id] = n
	return n


## The number of a member by its id, for a read or an update on the main thread (-1: it has none): its
## row in the graph where its node or its resting row still says so, else the one it was given.
func _number_of_id(id: StringName) -> int:
	var st := _structure
	if st != null:
		var link := -1
		var m: StructureMember = st.members.get(id)
		if m != null:
			if m._links is int:
				link = m._links
		elif st.sleep != null and st.sleep.rows != null:
			var row := st.sleep.rows.resting(id)
			if row >= 0:
				link = st.sleep.rows.link_of(row)
		if link >= 0 and link < _rows.size() and _rows[link] == id:
			return link
	var n: int = _number.get(id, -1)
	if n < 0:
		n = _rows.find(id)  # (every row looked at: kept, not looked for again)
		if n >= 0:
			_number[id] = n
	return n


# The member of a number.
func _id_of(n: int) -> StringName:
	return _rows[n] if n < _rows.size() else _ids[n - _rows.size()]


# Room in the tables for number `n` (one past the graph's rows: a cut's new end), empty.
func _room(n: int) -> void:
	var from := _load.size()
	if n < from:
		return
	_load.resize(n + 1)
	_util.resize(n + 1)
	_crit.resize(n + 1)
	_mode.resize(n + 1)
	_at.resize(n + 1)
	if from == 0:
		_at.fill(-1)
		_load.fill(NAN)
		_util.fill(NAN)
		_crit.fill(NAN)
		_mode.fill(0)
		return
	for i in range(from, n + 1):
		_load[i] = NAN
		_util[i] = NAN
		_crit[i] = NAN
		_mode[i] = 0
		_at[i] = -1


func _table(of: PackedFloat64Array) -> Dictionary:
	var out := {}
	for n in of.size():
		if not is_nan(of[n]):
			out[_id_of(n)] = of[n]
	return out


## Newtons coming down through member `id` (0 for one with none: gone, or not worked out).
func load_of(id: StringName) -> float:
	var n := _number_of_id(id)
	if _core != null:
		var v: float = _core.load_at(n) if n >= 0 else NAN
		return v if not is_nan(v) else 0.0
	return _load[n] if n >= 0 and n < _load.size() and not is_nan(_load[n]) else 0.0


## Demand over capacity for a checked member, `none` for any other.
func utilisation_of(id: StringName, none := 0.0) -> float:
	var n := _number_of_id(id)
	if _core != null:
		var v: float = _core.util_at(n) if n >= 0 else NAN
		return v if not is_nan(v) else none
	return _util[n] if n >= 0 and n < _util.size() and not is_nan(_util[n]) else none


## What governs a checked member (MODES), &"" for any other.
func mode_of(id: StringName) -> StringName:
	var n := _number_of_id(id)
	if _core != null:
		return MODES[_core.mode_at(n)] if n >= 0 else &""
	return MODES[_mode[n]] if n >= 0 and n < _mode.size() else &""


## Where along a checked member it's working hardest, `none` for any other.
func critical_t_of(id: StringName, none := 0.0) -> float:
	var n := _number_of_id(id)
	if _core != null:
		var v: float = _core.crit_at(n) if n >= 0 else NAN
		return v if not is_nan(v) else none
	return _crit[n] if n >= 0 and n < _crit.size() and not is_nan(_crit[n]) else none


## A support's loads without contributor `n`'s (they're together in it): the same list if it has none.
static func _take_back(onto: PackedByteArray, n: int) -> PackedByteArray:
	var size := onto.size()
	var from := 0
	while from < size and onto.decode_s32(from) != n:
		from += _LOAD
	if from >= size:
		return onto
	var to := from + _LOAD
	while to < size and onto.decode_s32(to) == n:
		to += _LOAD
	var less := onto.slice(0, from)
	if to < size:
		less.append_array(onto.slice(to))
	return less


## The worst overloaded member (`overloaded()`'s first), or &"" if none is.
func worst_over() -> StringName:
	var worst := &""
	var by := 0
	for n: int in (_core.over() if _core != null else _over_here()):
		var u := roundi((_core.util_at(n) if _core != null else _util[n]) * 1e9)
		if worst == &"" or u >= by:
			var id := _id_of(n)
			if worst == &"" or u > by or String(id) < String(worst):
				worst = id
				by = u
	return worst


# The script's own numbers over capacity (NaN, a member not checked, isn't).
func _over_here() -> PackedInt32Array:
	var out := PackedInt32Array()
	for n in _util.size():
		if _util[n] > 1.0:
			out.append(n)
	return out


## Is anything overloaded? Returns the ids over capacity, worst first (two worked as hard, to a
## part in a billion, by their ids: the same one first whichever way the loads were summed).
func overloaded() -> Array[StringName]:
	var out: Array[StringName] = []
	var over := {}
	for n: int in (_core.over() if _core != null else _over_here()):
		var id := _id_of(n)
		out.append(id)
		over[id] = roundi((_core.util_at(n) if _core != null else _util[n]) * 1e9)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ua: int = over[a]
		var ub: int = over[b]
		return ua > ub if ua != ub else String(a) < String(b))
	return out


## A masonry element (destruction-spec.md section 6; MasonryStructure): its load handed down to its
## supports by how much of its bed each carries, then checked.
## - S1 bearing: held if the standing supports carry at least `min_share` of its bed and the line of
##   its load (its own weight at its middle, and what rests on it where it rests) comes down inside
##   that bearing; utilisation = how far the line is from the bearing's middle / half its width.
## - S2 bond: else it hangs by its bonded bed and head joints if they hold the overturning moment
##   (its load x how far its line falls outside the bearing): utilisation = moment / what they hold.
## Mode &"bearing" or &"bond". Never the timber checks (TimberTuning's `stone` bending would break
## stones the mortar holds). The arch rule (S3) is the masonry lab's step 3.
func _masonry(m: LoadRecord, number: int, loads: Array, supports: Array[StringName], gone: Dictionary, total: float) -> void:
	var lo := INF
	var hi := -INF
	var bearing := 0.0
	for s in supports:
		var b: Vector2 = m.beds.get(s, Vector2.ZERO)
		bearing += maxf(b.y - b.x, 0.0)
		lo = minf(lo, b.x)
		hi = maxf(hi, b.y)
	for s in supports:
		var b: Vector2 = m.beds.get(s, Vector2.ZERO)
		var share := maxf(b.y - b.x, 0.0) / bearing if bearing > 1e-6 else 1.0 / supports.size()
		_deliver(m, s, m.bears_at(s), total * share)
	var moment := 0.0  # about its middle, along it
	for li in range(0, loads.size(), 2):
		moment += ((loads[li] as Vector3) - m.origin).dot(m.axis) * float(loads[li + 1])
	for ep: Vector2 in m.extra_points:
		moment += ep.x * ep.y
	var line := moment / maxf(total, 1e-6)
	var share := bearing / maxf(2.0 * m.half, 1e-6)
	var outside := maxf(lo - line, line - hi)
	if share >= m.min_share and outside <= 0.0:
		_util[number] = absf(line - (lo + hi) * 0.5) / maxf((hi - lo) * 0.5, 1e-6)
		_mode[number] = _BEARING
		return
	var lever := maxf(outside, 0.0)
	if share < m.min_share:
		lever = maxf(lever, (m.min_share - share) * m.half)
	var holds := 0.0
	for bj: Array in m.bond:
		if not gone.has(bj[0]):
			holds += float(bj[1])
	_util[number] = total * lever / maxf(holds, 1e-6)
	_mode[number] = _BOND


## (Its capacity, crushing or buckling, worked out with its record: LoadRecord.take.)
func _check_compression(m: LoadRecord, number: int, force: float) -> void:
	_util[number] = force / maxf(m.c_capacity, 1.0)
	_mode[number] = _BUCKLING if m.c_mode == &"buckling" else _COMPRESSION
	_crit[number] = m.weakest()


## A lying member: loads along it, supports under it, bending over each span.
## What doesn't change while a member stands, worked out once and kept on it (an analysis runs
## every second on a burning building): its axis and length, where along it it bears on each
## support, and for a rafter the rafters it meets at the ridge. Redone if it's moved or resized;
## Structure.infer_supports() clears it.
static func geometry_of(m: StructureMember, structure: Structure) -> Dictionary:
	var c: Dictionary = m.analysis_cache
	if not c.is_empty() and c.transform == m.transform and c.size == m.size:
		return c
	var length := m.length()
	var half := length * 0.5
	var axis := m.axis()
	var origin := m.transform.origin
	var support_t := {}
	var on := m.rests_on()
	for k_on in on.size():
		var box := m.bearing_box(k_on)
		support_t[on[k_on]] = _along(box, origin, axis, half) if box.size.x >= 0.0 \
				else _at_point(m.bearing_point(k_on), origin, axis, half)
	var partners: Array[StringName] = _ridge_partners(m.touches(), axis, structure) if m.kind == &"rafter" else ([] as Array[StringName])
	c = {"transform": m.transform, "size": m.size, "length": length, "half": half, "axis": axis,
			"origin": origin, "support_t": support_t, "partners": partners}
	m.analysis_cache = c
	return c


## `geometry_of` for a member at rest as a row (MemberRows): the same note from the row's size, place
## and links, none made and nothing kept (an update asks for the few dozen it works out again).
static func geometry_of_row(rows: MemberRows, row: int, structure: Structure) -> Dictionary:
	var g := structure.support_graph
	var size := rows.size_of(row)
	var transform := rows.transform_of(row)
	var length: float = size[StructureMember.axis_index_of(size)]
	var half := length * 0.5
	var axis := rows.axis_of(row)
	var origin := transform.origin
	var support_t := {}
	var on := rows.rests_on(row, g)
	for k_on in on.size():
		var box := rows.bearing_box(row, k_on, g)
		support_t[on[k_on]] = _along(box, origin, axis, half) if box.size.x >= 0.0 \
				else _at_point(rows.bearing_point(row, k_on, g), origin, axis, half)
	var partners: Array[StringName] = _ridge_partners(rows.touches(row, g), axis, structure) if rows.kind_of(row) == &"rafter" \
			else ([] as Array[StringName])
	return {"transform": transform, "size": size, "length": length, "half": half, "axis": axis,
			"origin": origin, "support_t": support_t, "partners": partners}


# Where along a member (from its middle `origin` along `axis`, `half` its half length) it bears on a
# support it meets over `box`: a point, or both ends of a long contact (lying along a beam, a plank on
# a sleeper it crosses at an angle...).
static func _along(box: AABB, origin: Vector3, axis: Vector3, half: float) -> Array[float]:
	var lo := INF
	var hi := -INF
	for k in 8:
		var t := (box.get_endpoint(k) - origin).dot(axis)
		lo = minf(lo, t)
		hi = maxf(hi, t)
	lo = clampf(lo, -half, half)
	hi = clampf(hi, -half, half)
	if hi - lo > 0.1:
		return [lo, hi]
	return [(lo + hi) * 0.5]


# The same for a bearing known only as a point.
static func _at_point(point: Vector3, origin: Vector3, axis: Vector3, half: float) -> Array[float]:
	return [clampf((point - origin).dot(axis), -half, half)]


# The rafters among `touching` that a rafter lying along `axis` meets at the ridge (another way up):
# each read where it is, its node or its row (none made: a rafter's record made everything it touched).
static func _ridge_partners(touching: Array[StringName], axis: Vector3, structure: Structure) -> Array[StringName]:
	var partners: Array[StringName] = []
	var tab: MemberRows = structure.sleep.rows if structure.sleep != null and structure.sleep.asleep_n() > 0 else null
	for id in touching:
		var o: StructureMember = structure.members.get(id)
		if o != null:
			if o.kind == &"rafter" and not o.axis().is_equal_approx(axis):
				partners.append(id)
		elif tab != null:
			var row := tab.resting(id)
			if row >= 0 and tab.kind_of(row) == &"rafter" and not tab.axis_of(row).is_equal_approx(axis):
				partners.append(id)
	return partners


func _bend(m: LoadRecord, number: int, loads: Array, supports: Array[StringName], gone: Dictionary) -> void:
	var geo := m.geo
	var length: float = geo.length
	var half: float = geo.half
	var axis: Vector3 = geo.axis
	var origin: Vector3 = geo.origin
	var w_self := (m.weight) / maxf(length, 0.01)
	var points: Array = []  # [t, newtons]
	for li in range(0, loads.size(), 2):
		points.append([clampf(((loads[li] as Vector3) - origin).dot(axis), -half, half), float(loads[li + 1])])
	if m.extra_load > 0.0:
		points.append([0.0, m.extra_load])
	for ep: Vector2 in m.extra_points:
		points.append([clampf(ep.x, -half, half), ep.y])
	# Supports grouped by where they are along the member: the same every time while none has
	# gone (kept with its geometry), worked out afresh when one has.
	var groups: Array
	if supports.size() == m.supported_by.size():
		if not geo.has("groups"):
			geo.groups = _group(supports, geo.support_t)
		groups = geo.groups
	else:
		groups = _group(supports, geo.support_t)
	var ts: Array[float] = []
	for g: Array in groups:
		ts.append(g[0])
	# A rafter meeting its partner at the ridge is held up there too (the pair is a truss); its
	# load still comes down at the wall.
	var virtual_top := false
	for id: StringName in geo.partners:
		if not gone.has(id):
			virtual_top = true
			break
	var top_t := 0.0
	if virtual_top:
		top_t = half if (axis.y >= 0.0) else -half
		ts.append(top_t)
		ts.sort()
	var result := beam(length, w_self, points, ts)
	var reactions: Array = result.reactions
	# Both in order along the member, and groups are at least SAME_SUPPORT apart, so at most one
	# matches each t: walk them together.
	var j := 0
	for i in ts.size():
		var r: float = reactions[i]
		while j < groups.size() and float(groups[j][0]) < ts[i] - 0.0001:
			j += 1
		var gi := j if j < groups.size() and absf(float(groups[j][0]) - ts[i]) < 0.0001 else -1
		if gi < 0:
			# The virtual ridge support: its share comes down through the nearest real support.
			gi = 0 if absf(float(groups[0][0]) - ts[i]) < absf(float(groups[-1][0]) - ts[i]) else groups.size() - 1
		var ids: Array = groups[gi][1]
		var each := r / ids.size()
		for s: StringName in ids:
			_deliver(m, s, m.bears_at(s), each)
	if not m.bending:
		return
	var capacity: float = m.b_capacity
	# (Both edges of one post's top are one bearing: it holds a member as one support does.)
	var one_support := ts.size() == 1 or ts[ts.size() - 1] - ts[0] <= ONE_BEARING
	if one_support:
		capacity = minf(capacity, tuning.joint_moment)
	var u := float(result.moment) / maxf(capacity, 0.01)
	var governs := _JOINT if one_support else _BENDING
	var lift := float(result.uplift) / tuning.joint_uplift
	if lift > u:
		u = lift
		governs = _JOINT
	_util[number] = u
	_mode[number] = governs
	_crit[number] = m.weakest(result.at)


## Supports (in order) grouped by where they bear along the member, within SAME_SUPPORT of the
## first in each group; sorted along it. [[t, [ids]], ...]: read-only once made (it's kept).
static func _group(supports: Array[StringName], support_t: Dictionary) -> Array:
	var groups: Array = []
	for s in supports:
		for t: float in support_t[s]:
			var placed := false
			for g: Array in groups:
				if absf(float(g[0]) - t) < SAME_SUPPORT:
					if not (g[1] as Array).has(s):
						(g[1] as Array).append(s)
					placed = true
					break
			if not placed:
				groups.append([t, [s]])
	groups.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return groups


## A beam along t in [-length/2, length/2] with its own weight `w` (N/m), point loads
## [[t, N]...] and supports at `supports` (sorted t). Spans between supports are treated as simply
## supported, overhangs as cantilevers. Returns {reactions: Array[float] per support,
## moment: the largest bending moment (N·m), at: t where it is, uplift: the pull (N) a support
## needs to hold an overhang from tipping the member up off it}.
static func beam(length: float, w: float, points: Array, supports: Array[float]) -> Dictionary:
	var half := length * 0.5
	var n := supports.size()
	var reactions: Array[float] = []
	reactions.resize(n)
	reactions.fill(0.0)
	if n == 0:
		return {"reactions": reactions, "moment": 0.0, "at": 0.0, "uplift": 0.0}
	var total := w * length
	for p: Array in points:
		total += float(p[1])
	var s0: float = supports[0]
	var s1: float = supports[n - 1]
	# Overhangs: everything beyond the end supports hangs off them as a cantilever.
	var left := w * pow(s0 + half, 2.0) * 0.5
	var right := w * pow(half - s1, 2.0) * 0.5
	for p: Array in points:
		var t: float = p[0]
		if t < s0:
			left += float(p[1]) * (s0 - t)
		elif t > s1:
			right += float(p[1]) * (t - s1)
	var worst := maxf(left, right)
	var at := s0 if left >= right else s1
	if n == 1:
		reactions[0] = total
		return {"reactions": reactions, "moment": worst, "at": at, "uplift": 0.0}
	# An overhang tips the member about its end support; what's on the span behind holds it down,
	# and if that's not enough the next support has to hold it down by its nails.
	var uplift := 0.0
	for side in 2:
		var pivot: float = s0 if side == 0 else s1
		# The next support that holds it down: past the bearing it tips on (a 12 cm post's two edges
		# are one bearing; levered over its own width a joist's overhang "lifted" it 30 times over,
		# and every valley walk on posts came down at its first analysis, #1459).
		var back := pivot
		for k in range(1, n):
			var tk: float = supports[k] if side == 0 else supports[n - 1 - k]
			if absf(tk - pivot) > ONE_BEARING:
				back = tk
				break
		var l := absf(back - pivot)
		if l < 1e-6:
			continue
		var over := left if side == 0 else right
		var counter := w * l * l * 0.5
		for p: Array in points:
			var t: float = p[0]
			if (side == 0 and t > pivot and t <= back) or (side == 1 and t < pivot and t >= back):
				counter += float(p[1]) * absf(t - pivot)
		uplift = maxf(uplift, (over - counter) / l)
	reactions[0] += w * (s0 + half)
	reactions[n - 1] += w * (half - s1)
	for p: Array in points:
		var t: float = p[0]
		if t < s0:
			reactions[0] += float(p[1])
		elif t > s1:
			reactions[n - 1] += float(p[1])
	# Spans between supports, each simply supported.
	for i in n - 1:
		var a: float = supports[i]
		var b: float = supports[i + 1]
		var l := b - a
		# A point load belongs to the span it's in (the last span takes its end support too).
		var last := i == n - 2
		if l < 1e-6:
			for p: Array in points:
				var t: float = p[0]
				if t >= a and (t < b or (last and t <= b)):
					reactions[i] += float(p[1])
			continue
		var m := w * l * l / 8.0
		reactions[i] += w * l * 0.5
		reactions[i + 1] += w * l * 0.5
		for p: Array in points:
			var t: float = p[0]
			if t >= a and (t < b or (last and t <= b)):
				var pn: float = p[1]
				m += pn * (t - a) * (b - t) / l
				reactions[i] += pn * (b - t) / l
				reactions[i + 1] += pn * (t - a) / l
		if m > worst:
			worst = m
			at = (a + b) * 0.5
	return {"reactions": reactions, "moment": worst, "at": at, "uplift": uplift}
