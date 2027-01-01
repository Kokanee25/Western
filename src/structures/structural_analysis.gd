class_name StructuralAnalysis
extends RefCounted
## How the weight of a structure comes down through its members to the ground, and how hard each
## member is working. Pure rules over a Structure's members (no physics), so they're tested
## headless. What's broken, what falls, which members a change reaches and their order are worked out
## here (`begin`, `begin_update`); the sums are the native plugin's (`_core`, a LoadCore:
## addons/saltcreek_native/src/loads.rs, #2324, the only ones since #2330), which keeps the tables and
## the loads handed down. Without the plugin there are no loads: `NativeGuard` stops such a run.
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
## - bullet holes weaken the section they pass through;
## - a stone in a masonry structure is checked by its bed and its mortar, never as timber
##   (MasonryStructure; LoadCore's `bed`).
## Utilisation = demand / capacity; over 1 it breaks.

const BENDING_KINDS := [&"joist", &"floor_board", &"plate", &"beam", &"header", &"ledger", &"rafter",
		&"roof_board", &"ridge", &"furniture_top", &"cap", &"bent_sill", &"stringer", &"girt"]
const COMPRESSION_KINDS := [&"post", &"stud", &"cripple"]
const BRACED_KINDS := [&"stud", &"cripple"]

var tuning: TimberTuning
## What it found, a member at a time: `load_of(id)` newtons coming down through the member (its own
## weight and everything it carries), `utilisation_of` demand / capacity for a checked member,
## `mode_of` what's governing (&"bending", &"compression", &"buckling", &"joint"; masonry's &"bearing",
## &"bond"), `critical_t_of` t along the member where it's working hardest (for where it snaps).
## Kept by the core, packed, by the member's number (`_number_of_id`: its row in the support graph);
## NaN, or mode 0, where a member has none.
const MODES: Array[StringName] = [&"", &"bending", &"compression", &"buckling", &"joint", &"bearing", &"bond"]
## The same as dictionaries by id, made for the asking (a test, a lab's table, a tool): every member's
## at once. Whatever asks about one member in play asks `load_of` and the rest.
var load: Dictionary:
	get:
		return _table(_core.table(0))
var utilisation: Dictionary:
	get:
		return _table(_core.table(1))
var critical_t: Dictionary:
	get:
		return _table(_core.table(2))
var mode: Dictionary:
	get:
		var out := {}
		var modes: PackedByteArray = _core.modes()
		for n in modes.size():
			if modes[n] != 0:
				out[_id_of(n)] = MODES[modes[n]]
		return out
## Members with no load path to the ground.
var falling: Array[StringName] = []
## Total load delivered to the ground (N): should equal the structure's weight.
var ground_load: float:
	get:
		return _core.ground()
## A load handed down, as `received_by(id)` gives them (kept between runs for the members `begin_update`
## doesn't work out again, a contributor's together): this many bytes, the contributor's number
## (`_number_of_id`, int32), where in structure space (three float32) and N (float64).
const _LOAD := 24
## A contributor's number in its loads is its row in the structure's support graph as this analysis
## began (`_rows`, row -> id: the graph's own list, not a copy), so nearly none needs a table (id -> int
## for every member was 104 bytes each). One the graph doesn't hold (a cut's new end) gets the next
## number past the rows, its id back from `_ids[number - _rows.size()]`; that one, and one whose record
## has lost its row (links of its own since: looked up by its id, so it's the number it had), is in
## `_number`.
var _rows: Array[StringName] = []
var _number := {}
var _ids: Array[StringName] = []

## This analysis's sums (LoadCore): it's handed each member a run works out (`_hand`), on the main thread,
## and works them out on one of the plugin's workers (`run_async`) or on the caller (`advance`).
var _core: Object = ClassDB.instantiate(&"LoadCore")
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


# How many of `_sorted` have been handed to the core (`prepare`, a slice at a time on the main thread), so
# the sums read no Node and run on a worker (`run_async`, more-cores step 8).
var _prepared := 0


## Hand the core the next `count` members (those that have changed since it last had them).
## True when every one is ready.
func prepare(count: int) -> bool:
	_structure.wait_analysis()  # (another analysis of it on a worker reads the records)
	var to := mini(_prepared + count, _sorted.size())
	for i in range(_prepared, to):
		_hand(i, _sorted[i])
	_prepared = to
	return _prepared >= _sorted.size()


# The `i`th member of the run handed to the core. A member whose links are the graph's own (nearly
# every one) hands over only what changes it (LoadRecord.take_state, the member's own sums, or its
# row's): the core reads its supports and where it bears on them from the graph (`take_row`). One with
# links of its own (a cut's ends, a hinged lid), and every stone of a masonry structure (its record reads
# its wall), hands over its whole record (`_hand_record`). The core keeps what it's handed, and the
# structure knows which still stand (Structure.record_held, the rule its LoadRecords are kept by), so a
# round hands over only what changed.
func _hand(i: int, id: StringName) -> void:
	var st := _structure
	if st.record_held(id) and _core.keep(i, _number_of_id(id)):
		return  # (unchanged since the core was last handed it)
	if st is MasonryStructure:
		_hand_record(i, st.record_of(id))
		return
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
# handed (gone for good while this analysis lasts). A stone's beds and mortar go after it.
func _hand_record(i: int, r: LoadRecord) -> void:
	if r == null:
		return  # freed: nothing's worked out for it
	var number := _number_for(r.member_id)
	var geo := r.geo
	var lying := not geo.is_empty()
	var sup := PackedInt32Array()
	var sup_at := PackedVector3Array()
	var taps := PackedFloat64Array()
	var beds := PackedVector2Array()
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
		if r.masonry:
			beds.append(r.beds.get(s, Vector2.ZERO))
	_core.take(i, number, _flags_of(r), PackedFloat64Array([r.weight, r.extra_load, r.c_capacity, r.b_capacity, r.weak_t,
			geo.length if lying else 0.0, geo.half if lying else r.half if r.masonry else 0.0]), r.origin, geo.axis if lying else r.axis if r.masonry else Vector3.ZERO,
			r.extra_points, sup, sup_at, taps, _standing(geo.partners) if lying else _NO_PARTNERS)
	if not r.masonry:
		return
	var across := PackedInt32Array()
	var holds := PackedFloat64Array()
	for joint: Array in r.bond:
		if not _gone.has(joint[0]):
			across.append(_number_for(joint[0]))
			holds.append(joint[1])
	_core.take_stone(i, beds, r.min_share, across, holds)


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
	if n >= 0:
		_core.set_gone(n)


## How many members' records are still to copy.
func unprepared() -> int:
	return _sorted.size() - _prepared


## The rest of the analysis on a worker, as far as its records are prepared (`warm_analysis` goes a
## slice at a time; everyone else prepares every one first). Its numbers are read only
## after `wait()`; the structure waits for it before anything else touches this analysis or its
## records (Structure.wait_analysis).
func run_async() -> void:
	assert(_prepared > _next and not _core_run)
	_run_to = _prepared
	_core_run = true
	_core.start(_prepared - _next)


## Done with the worker (blocks till it is).
func wait() -> void:
	if _core_run:
		_core.wait()
		_core_run = false
		_next = _run_to


func busy() -> bool:
	return _core_run


## On a worker and not finished (busy() stays true till it's waited for).
func running() -> bool:
	return _core_run and _core.running()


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
	# Top-down: the structure's stack order (sorted once) the other way round.
	_sorted.clear()
	var up := structure.by_stack()
	for i in range(up.size() - 1, -1, -1):
		if not _gone.has(up[i].member_id):
			_sorted.append(up[i].member_id)
	_rows = structure.support_graph.ids if structure.support_graph != null else ([] as Array[StringName])
	_number = {}
	_ids = []
	_next = 0
	_prepared = 0
	_notes_gone = 0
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
	_core.start_run(_sorted.size(), tuning.joint_moment, tuning.joint_uplift)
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
		numbers.append(link if link >= 0 else _number_for(id))  # (a cut's new end gets its number here)
		if stop.has(id):
			continue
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
	# (What a member handed down comes off its supports as it's worked out again: a gone member's supports
	# are gone with it or worked out again themselves, and read only the live members' loads.)
	for id: StringName in newly_gone:
		_core.forget(_number_of_id(id), _grounded(id, nodes, tab))
	for i in range(hung, falling.size()):
		_core.forget(_number_of_id(falling[i]), _grounded(falling[i], nodes, tab))
	# Top-down, as the whole is (a member's supports always come lower in the stack): the set's places
	# sorted by their members' rungs (the same comparisons in the same order as the members themselves
	# sorted, so two on one rung come out as they always did).
	for at in places:
		_core.forget(numbers[at], on_ground[at] != 0)
	Prof.stop(&"bu_forget", t_forget)
	places.sort_custom(func(a: int, b: int) -> bool: return rungs[a] > rungs[b])
	_sorted.clear()
	for at in places:
		_sorted.append(in_set[at])
	last_set = set.size()
	last_seeds = seeds.size()
	_next = 0
	_prepared = 0
	_notes_gone = 0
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


## Work out the next `count` members (top-down), handed over first. True when they're all done.
func advance(count: int) -> bool:
	var to := mini(_next + count, _sorted.size())
	if _prepared < to:
		prepare(to - _prepared)
	_core.advance(count)
	_next = to
	return _next >= _sorted.size()


## The records already worked from, and their members' geometry notes, let go (a warming's slice).
func let_go_of_done() -> void:
	for i in range(_notes_gone, _next):
		var m: StructureMember = _structure.members.get(_sorted[i])
		if m != null and is_instance_valid(m):
			m.forget_analysis()
	_notes_gone = _next
	_core.let_go_done()
	if left() <= 0:
		let_go()


## Done: its working copies let go (the members' records, the order it went in); what it found stays,
## which is all `begin_update` reads.
func let_go() -> void:
	assert(not _core_run and left() <= 0)
	_core.let_go()
	_sorted.clear()
	_prepared = 0
	_next = 0


## How many members are still to do (0 when it's done).
func left() -> int:
	return _sorted.size() - _next


## What member `id` was handed from above, `_LOAD` bytes a load (empty: nothing). Main thread.
func received_by(id: StringName) -> PackedByteArray:
	return _core.list(_number_of_id(id))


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


func _table(of: PackedFloat64Array) -> Dictionary:
	var out := {}
	for n in of.size():
		if not is_nan(of[n]):
			out[_id_of(n)] = of[n]
	return out


## Newtons coming down through member `id` (0 for one with none: gone, or not worked out).
func load_of(id: StringName) -> float:
	return _or(_core.load_at(_number_of_id(id)), 0.0)


## Demand over capacity for a checked member, `none` for any other.
func utilisation_of(id: StringName, none := 0.0) -> float:
	return _or(_core.util_at(_number_of_id(id)), none)


## What governs a checked member (MODES), &"" for any other.
func mode_of(id: StringName) -> StringName:
	return MODES[_core.mode_at(_number_of_id(id))]


## Where along a checked member it's working hardest, `none` for any other.
func critical_t_of(id: StringName, none := 0.0) -> float:
	return _or(_core.crit_at(_number_of_id(id)), none)


static func _or(v: float, none: float) -> float:
	return v if not is_nan(v) else none


## The worst overloaded member (`overloaded()`'s first), or &"" if none is.
func worst_over() -> StringName:
	var worst := &""
	var by := 0
	for n: int in _core.over():
		var u := roundi(_core.util_at(n) * 1e9)
		if worst == &"" or u >= by:
			var id := _id_of(n)
			if worst == &"" or u > by or String(id) < String(worst):
				worst = id
				by = u
	return worst


## Is anything overloaded? Returns the ids over capacity, worst first (two worked as hard, to a
## part in a billion, by their ids: the same one first whichever way the loads were summed).
func overloaded() -> Array[StringName]:
	var out: Array[StringName] = []
	var over := {}
	for n: int in _core.over():
		var id := _id_of(n)
		out.append(id)
		over[id] = roundi(_core.util_at(n) * 1e9)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ua: int = over[a]
		var ub: int = over[b]
		return ua > ub if ua != ub else String(a) < String(b))
	return out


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
