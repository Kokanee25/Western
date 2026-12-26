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
## id -> newtons coming down through the member (its own weight and everything it carries)
var load := {}
## id -> demand / capacity, for checked members
var utilisation := {}
## id -> &"bending", &"compression", &"buckling" or &"joint": what's governing
var mode := {}
## id -> t along the member where it's working hardest (for where it snaps)
var critical_t := {}
## Members with no load path to the ground.
var falling: Array[StringName] = []
## Total load delivered to the ground (N): should equal the structure's weight.
var ground_load := 0.0
## What each member was handed from above last time, support id -> its loads, a contributor's
## together: kept between runs for the members `begin_update` doesn't work out again. Packed, 24
## bytes a load (`_LOAD`): the contributor's number (`_number_of`, int32), where in structure space
## (three float32, as a Vector3 holds them) and N (float64), so what's read back is what was put in.
## (#2209: as [id, where, N, ...] in an Array it was 72 bytes a load and four fifths of what a
## building's analysis keeps: the hotel's 160,000 loads 13.7 MB of its 15.4.)
var _received := {}
const _LOAD := 24
## A contributor's number in `_received` is its row in the structure's support graph as this analysis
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
	if _recs.size() != _sorted.size():
		_recs.resize(_sorted.size())
	for i in range(_prepared, to):
		var m := _sorted[i]
		_recs[i] = _structure.load_record(m) if is_instance_valid(m) else null
	_prepared = to
	return _prepared >= _sorted.size()


## How many members' records are still to copy.
func unprepared() -> int:
	return _sorted.size() - _prepared


## The rest of the analysis on a worker, as far as its records are prepared (`warm_analysis` goes a
## slice at a time; everyone else prepares every one first). Its numbers are read only
## after `wait()`; the structure waits for it before anything else touches this analysis or its
## records (Structure.wait_analysis).
func run_async() -> void:
	assert(_prepared > _next and _task < 0)
	# High priority (issue #392: a low-priority task queued at quit can hang the game).
	_task = WorkerThreadPool.add_task(_run_rest, true, "structural analysis")


func _run_rest() -> void:
	_advance(_prepared - _next)


## Done with the worker (blocks till it is).
func wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func busy() -> bool:
	return _task >= 0


## On a worker and not finished (busy() stays true till it's waited for).
func running() -> bool:
	return _task >= 0 and not WorkerThreadPool.is_task_completed(_task)


# An analysis can also be done a slice at a time (`begin`, then `advance` until it says it's
# done: FireSystem checks burning buildings that way, so a big one isn't one long frame).
var _structure: Structure
var _gone := {}
var _sorted: Array[StructureMember] = []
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
	# Top-down: the structure's stack order (sorted once) the other way round.
	_sorted.clear()
	var up := structure.by_stack()
	for i in range(up.size() - 1, -1, -1):
		if not _gone.has(up[i].member_id):
			_sorted.append(up[i])
	load.clear()
	utilisation.clear()
	mode.clear()
	critical_t.clear()
	_received.clear()
	_rows = structure.support_graph.ids if structure.support_graph != null else ([] as Array[StringName])
	_number = {}
	_ids = []
	_fresh = true
	ground_load = 0.0
	_next = 0
	_recs.clear()
	_prepared = 0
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
	_fresh = false
	var seeds := {}
	var newly_gone: Array[StringName] = []
	# A run left unfinished (a slice a frame, then something gave way): its remainder is done again.
	for i in range(_next, _sorted.size()):
		var m := _sorted[i]
		if is_instance_valid(m) and not _gone.has(m.member_id):
			seeds[m.member_id] = true
	for id: StringName in dirty:
		var m := structure.get_member(id)
		if m == null:
			return false
		if m.broken:
			if _gone.has(id):
				falling.erase(id)  # dropped since it was found falling
			else:
				_gone[id] = true
				newly_gone.append(id)
			seeds.erase(id)
			for n in m.touches():
				if not _gone.has(n):
					seeds[n] = true
		else:
			seeds[id] = true
	# What has lost its last support falls, and what rested on it with it, upward: the dirty
	# members themselves (the ground dug from under one) and what rested on the newly gone.
	var queue: Array[StringName] = newly_gone.duplicate()
	for id: StringName in seeds.keys():
		var m := structure.get_member(id)
		if m != null and not m.grounded and not _held(m):
			_fall(structure, id, seeds, queue)
	while not queue.is_empty():
		var g: StringName = queue.pop_back()
		var gm := structure.get_member(g)
		if gm == null:
			continue
		for d: StringName in gm.holds_up():
			if _gone.has(d):
				continue
			var dm := structure.get_member(d)
			if dm == null:
				continue
			if dm.broken:
				_gone[d] = true  # broken behind the structure's back: gone all the same
				continue
			if not dm.grounded and not _held(dm):
				_fall(structure, d, seeds, queue)
	Prof.stop(&"bu_seeds", t_seeds)
	var t_closure := Prof.start()
	# Down through the supports: everything the seeds hand their load to.
	var set := {}
	var stack: Array = seeds.keys()
	while not stack.is_empty():
		var id: StringName = stack.pop_back()
		if set.has(id) or _gone.has(id):
			continue
		var m := structure.get_member(id)
		if m == null or m.broken:
			continue
		set[id] = true
		if stop.has(id):
			continue
		for sup in m.rests_on():
			if not _gone.has(sup) and not set.has(sup):
				stack.append(sup)
	Prof.stop(&"bu_closure", t_closure)
	var t_forget := Prof.start()
	# Those gone take their numbers (and what they handed down) with them; those to do again start
	# clean, their loads from above kept but for what the set itself hands down, worked out afresh.
	for id: StringName in newly_gone:
		_forget(id, structure.get_member(id))
		_received.erase(id)
	for id: StringName in falling:
		_forget(id, structure.get_member(id))
		_received.erase(id)
	# Top-down, as the whole is (a member's supports always come lower in the stack).
	_sorted.clear()
	for id: StringName in set:
		var m := structure.get_member(id)
		_sorted.append(m)
		_forget(id, m)
	Prof.stop(&"bu_forget", t_forget)
	_sorted.sort_custom(func(a: StructureMember, b: StructureMember) -> bool: return a.stack_key > b.stack_key)
	last_set = set.size()
	last_seeds = seeds.size()
	_next = 0
	_recs.clear()
	_prepared = 0
	return true


## Has `m` a support still standing?
func _held(m: StructureMember) -> bool:
	for s in m.rests_on():
		if not _gone.has(s):
			return true
	return false


func _fall(structure: Structure, id: StringName, seeds: Dictionary, queue: Array[StringName]) -> void:
	_gone[id] = true
	falling.append(id)
	queue.append(id)
	seeds.erase(id)
	var m := structure.get_member(id)
	if m == null:
		return
	for n in m.touches():
		if not _gone.has(n):
			seeds[n] = true


## A member's numbers out of the tables (gone, or about to be worked out again), and what it
## handed down out of its supports' loads.
## (What it handed down comes off its supports as it's worked out again, in `advance`: a gone
## member's supports are gone with it or worked out again themselves, and a support worked out
## again reads only the live members' loads.)
func _forget(id: StringName, m: StructureMember) -> void:
	if m != null and m.grounded:
		ground_load -= float(load.get(id, 0.0))
	load.erase(id)
	utilisation.erase(id)
	mode.erase(id)
	critical_t.erase(id)


## Work out the next `count` members (top-down), their records copied first. True when they're
## all done. (Main thread; the worker's is `_advance`.)
func advance(count: int) -> bool:
	var to := mini(_next + count, _sorted.size())
	if _prepared < to:
		prepare(to - _prepared)
	return _advance(count)


## The next `count` members worked out from their records: no Node read.
func _advance(count: int) -> bool:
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
		var from_above: Variant = _received.get(m.member_id)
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
		load[m.member_id] = total
		var supports: Array[StringName] = []
		for s in m.supported_by:
			if not gone.has(s):
				supports.append(s)
				# Last pass's loads from this member off the support, before this pass's go on.
				if not fresh:
					var onto: Variant = _received.get(s)
					if onto != null:
						var less := _take_back(onto, _number_of(m, false))
						if less.size() != (onto as PackedByteArray).size():
							_received[s] = less
		if m.masonry:
			if m.grounded:
				ground_load += total
			elif not supports.is_empty():
				_masonry(m, loads, supports, gone, total)
			continue
		if m.grounded:
			ground_load += total
			if m.compression and m.upright:
				_check_compression(m, total)
			continue
		if supports.is_empty():
			continue  # can't happen: it would be falling
		if m.upright:
			if m.compression:
				_check_compression(m, total)
			var share := total / supports.size()
			for s in supports:
				_deliver(m, s, m.bears_at(s), share)
		else:
			_bend(m, loads, supports, gone)
	_next = to
	return _next >= _recs.size()


## The records already worked from, and their members' geometry notes, let go (a warming's slice).
func let_go_of_done() -> void:
	for i in range(_next - 1, -1, -1):
		if _recs[i] == null:
			break
		_recs[i] = null
		if is_instance_valid(_sorted[i]):
			_sorted[i].forget_analysis()
	if left() <= 0:
		let_go()


## Done: its working copies let go (the members' records, the order it went in); what it found stays,
## which is all `begin_update` reads.
func let_go() -> void:
	assert(_task < 0 and left() <= 0)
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


## `m`'s number in `_received` (above): the same every time it's asked. -1 for one with none yet, when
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


## Is anything overloaded? Returns the ids over capacity, worst first (two worked as hard, to a
## part in a billion, by their ids: the same one first whichever way the loads were summed).
func overloaded() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in utilisation:
		if utilisation[id] > 1.0:
			out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ua := roundi(float(utilisation[a]) * 1e9)
		var ub := roundi(float(utilisation[b]) * 1e9)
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
func _masonry(m: LoadRecord, loads: Array, supports: Array[StringName], gone: Dictionary, total: float) -> void:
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
		utilisation[m.member_id] = absf(line - (lo + hi) * 0.5) / maxf((hi - lo) * 0.5, 1e-6)
		mode[m.member_id] = &"bearing"
		return
	var lever := maxf(outside, 0.0)
	if share < m.min_share:
		lever = maxf(lever, (m.min_share - share) * m.half)
	var holds := 0.0
	for bj: Array in m.bond:
		if not gone.has(bj[0]):
			holds += float(bj[1])
	utilisation[m.member_id] = total * lever / maxf(holds, 1e-6)
	mode[m.member_id] = &"bond"


## (Its capacity, crushing or buckling, worked out with its record: LoadRecord.take.)
func _check_compression(m: LoadRecord, force: float) -> void:
	utilisation[m.member_id] = force / maxf(m.c_capacity, 1.0)
	mode[m.member_id] = m.c_mode
	critical_t[m.member_id] = m.weakest()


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
		var s := on[k_on]
		# Where along the member it bears on this support: a point, or both ends of a long
		# contact (lying along a beam, a plank on a sleeper it crosses at an angle...).
		var ts_here: Array[float] = []
		var box := m.bearing_box(k_on)
		if box.size.x >= 0.0:
			var lo := INF
			var hi := -INF
			for k in 8:
				var t := (box.get_endpoint(k) - origin).dot(axis)
				lo = minf(lo, t)
				hi = maxf(hi, t)
			lo = clampf(lo, -half, half)
			hi = clampf(hi, -half, half)
			ts_here.append((lo + hi) * 0.5)
			if hi - lo > 0.1:
				ts_here = [lo, hi]
		else:
			ts_here.append(clampf((m.bearing_point(k_on) - origin).dot(axis), -half, half))
		support_t[s] = ts_here
	var partners: Array[StringName] = []
	if m.kind == &"rafter":
		for id in m.touches():
			var o := structure.get_member(id)
			if o != null and o.kind == &"rafter" and not o.axis().is_equal_approx(axis):
				partners.append(id)
	c = {"transform": m.transform, "size": m.size, "length": length, "half": half, "axis": axis,
			"origin": origin, "support_t": support_t, "partners": partners}
	m.analysis_cache = c
	return c


func _bend(m: LoadRecord, loads: Array, supports: Array[StringName], gone: Dictionary) -> void:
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
	utilisation[m.member_id] = float(result.moment) / maxf(capacity, 0.01)
	mode[m.member_id] = &"joint" if one_support else &"bending"
	var lift := float(result.uplift) / tuning.joint_uplift
	if lift > utilisation[m.member_id]:
		utilisation[m.member_id] = lift
		mode[m.member_id] = &"joint"
	critical_t[m.member_id] = m.weakest(result.at)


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
