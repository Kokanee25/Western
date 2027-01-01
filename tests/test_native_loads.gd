extends TestCase
## The native load solver (LoadCore, #2324) held to the script's analysis it stands in for. On a small
## building: every member's load, utilisation, weakest point and mode the same to the bit from the top
## and through breaks, a cut and a man's weight; a member read from the support graph by the core the
## same record as one handed in whole; the loads handed down kept as one list. On saloon B, built as
## the valley builds it (the settle queue, seeded), with the native analysis and with the script's: a
## shot, a corner released, a forced break and a save and load mid-collapse give the same failures in
## the same order on the same ticks, the same bearings lost and the same pieces.

const Lab := preload("res://experiments/building_lab/lab.gd")
## The study's ball (tools/structure_core): 14.6 g at 260 m/s.
const SPEED := 260.0
const MASS := 0.0146
const DIAMETER := 0.0114
## A collapse is given this long (ticks) at most, and is over once the queue's been idle this long.
const TICKS := 700
const IDLE_TICKS := 40

var _was_native := false
var _was_rows := true
var _was_deterministic := false


## Runs what's handed to it after everything else in the tree this physics frame (the settle queue,
## the balls), before the physics step.
class Late:
	extends Node
	var todo: Array[Callable] = []

	func _init() -> void:
		process_physics_priority = 1000

	func _physics_process(_delta: float) -> void:
		var now := todo
		todo = []
		for c in now:
			c.call()


func before_each() -> void:
	_was_native = StructuralAnalysis.native
	_was_rows = StructuralAnalysis.native_rows
	_was_deterministic = World.deterministic


func after_each() -> void:
	StructuralAnalysis.native = _was_native
	StructuralAnalysis.native_rows = _was_rows
	World.deterministic = _was_deterministic
	await physics_frames(2)


func _can() -> bool:
	if ClassDB.class_exists(&"LoadCore"):
		return true
	check(true, "no native plugin in this build: nothing to hold to the script")
	return false


# --- A small building -------------------------------------------------------------------------------

func _store(under: Node, native: bool) -> FalseFrontBuilding:
	StructuralAnalysis.native = native
	var store := FalseFrontBuilding.new()
	store.structure_id = &"store"
	store.build_seed = 7
	under.add_child(store)
	await physics_frames(2)
	return store


# A physics space of its own with ground in it (tests/test_loads.gd: a fall is the same every run there).
func _space() -> Node3D:
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.disable_3d = false
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sv)
	var world := Node3D.new()
	sv.add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	return world


# Every number an analysis holds, by member: equal only if each is the same to the bit.
static func _all(a: StructuralAnalysis) -> Array:
	var falling: Array = a.falling.duplicate()
	falling.sort()
	return [_bits(a.load), _bits(a.utilisation), _bits(a.critical_t), a.mode, a.ground_load, falling, a.overloaded()]


static func _bits(table: Dictionary) -> Dictionary:
	var out := {}
	for id: StringName in table:
		var b := PackedByteArray()
		b.resize(8)
		b.encode_double(0, table[id])
		out[id] = b.hex_encode()
	return out


# What differs between two `_all`s, in words ("" for nothing).
static func _differs(a: Array, b: Array) -> String:
	var names := ["load", "utilisation", "critical_t", "mode", "ground_load", "falling", "overloaded"]
	for k in names.size():
		if a[k] is Dictionary:
			var da: Dictionary = a[k]
			var db: Dictionary = b[k]
			if da.size() != db.size():
				return "%s: %d members against %d" % [names[k], da.size(), db.size()]
			for id: StringName in da:
				if da[id] != db.get(id):
					return "%s of %s: %s against %s" % [names[k], id, da[id], db.get(id)]
		elif a[k] != b[k]:
			return "%s: %s against %s" % [names[k], a[k], b[k]]
	return ""


func _board(s: Structure, part: float) -> StructureMember:
	var boards := s.get_members().filter(func(m: StructureMember) -> bool: return m.kind == &"board" and not m.broken)
	boards.sort_custom(func(x: StructureMember, y: StructureMember) -> bool: return String(x.member_id) < String(y.member_id))
	return boards[int(part * boards.size())]


func _first(s: Structure, kind: StringName) -> StructureMember:
	var found: Array[StructureMember] = []
	for m in s.get_members():
		if not m.broken and m.kind == kind:
			found.append(m)
	found.sort_custom(func(x: StructureMember, y: StructureMember) -> bool: return String(x.member_id) < String(y.member_id))
	return found[found.size() / 2] if not found.is_empty() else null


## Two stores, one analysed by the script and one by the core, taken through the same things: every
## number the same to the bit after each.
func test_every_number_is_the_scripts_to_the_bit() -> void:
	if not _can():
		return
	var world := _space()
	var by_script: FalseFrontBuilding = await _store(world, false)
	var by_core: FalseFrontBuilding = await _store(world, true)
	by_core.position.x = 30.0
	var steps: Array[Callable] = [
		func(s: Structure) -> void:
			var a := s.start_analysis(true)
			a.advance(a.left()),
		func(s: Structure) -> void: s.break_member(_board(s, 0.25)),
		func(s: Structure) -> void: s.break_member(_board(s, 0.5)),
		func(s: Structure) -> void:
			var joist := _first(s, &"joist")
			joist.extra_load = 800.0  # (a man standing on it)
			s.mark_dirty(joist.member_id)
			s.settle(),
		func(s: Structure) -> void:
			var joist := _first(s, &"joist")
			s.cut_member(joist, -0.2, 0.2, Vector3.ZERO)  # (its ends are new members with links of their own)
			s.settle(),
		func(s: Structure) -> void: s.break_member(_first(s, &"stud")),
		func(s: Structure) -> void: s.break_member(_first(s, &"post")),
		func(s: Structure) -> void: s.break_member(_first(s, &"rafter")),
		func(s: Structure) -> void:
			var a := s.start_analysis(true)  # (from the top again, broken as it is)
			a.advance(a.left()),
	]
	var names := ["from the top", "a board broken", "another board", "a man on a joist", "a joist cut", "a stud broken",
			"a post broken", "a rafter broken", "from the top again"]
	for k in steps.size():
		StructuralAnalysis.native = false
		steps[k].call(by_script)
		StructuralAnalysis.native = true
		steps[k].call(by_core)
		check(by_script.last_analysis._core == null and by_core.last_analysis._core != null, "(one is the script's, one the core's)")
		var d := _differs(_all(by_script.last_analysis), _all(by_core.last_analysis))
		check(d == "", "%s: every number the same to the bit (%s)" % [names[k], d if d != "" else "%d loads" % by_core.last_analysis.load.size()])
		var lists := 0
		var same := true
		for m in by_script.get_members():
			var got := by_script.last_analysis.received_by(m.member_id)
			lists += 1 if not got.is_empty() else 0
			same = same and (m.broken or got == by_core.last_analysis.received_by(m.member_id))
		check(same and lists > 50, "%s: and what each standing member was handed, load for load in the same order" % names[k])
	world.get_parent().queue_free()


## A member whose links are the graph's own is read from the graph by the core; handed in whole from
## its LoadRecord instead, it's the same record, byte for byte.
func test_a_member_read_from_the_graph_is_its_record() -> void:
	if not _can():
		return
	var world := _space()
	var store: FalseFrontBuilding = await _store(world, true)
	var bytes: Array = []
	for rows: bool in [true, false]:
		StructuralAnalysis.native_rows = rows
		var a := store.start_analysis(true)
		a.prepare(a.left())
		var got: Array[PackedByteArray] = []
		for i in a._sorted.size():
			got.append(a._core.rec_bytes(i))
		bytes.append(got)
		a.advance(a.left())
	var differ := 0
	var first := ""
	for i in (bytes[0] as Array).size():
		if bytes[0][i] != bytes[1][i] or (bytes[0][i] as PackedByteArray).is_empty():
			differ += 1
			if first == "":
				first = String(store.last_analysis._rows[i]) if i < store.last_analysis._rows.size() else str(i)
	check((bytes[0] as Array).size() == store.member_count() and differ == 0,
			"%d members' records read from the graph, %d differ from their LoadRecords' (%s)" % [(bytes[0] as Array).size(), differ, first])
	world.get_parent().queue_free()


## The loads handed down are one packed list a building in the core too (#2209's, tests/test_loads.gd):
## a support's packed as it's worked out, what an update changes taken out of it, and packed again.
func test_the_core_keeps_the_loads_as_one_list() -> void:
	if not _can():
		return
	var world := _space()
	var store: FalseFrontBuilding = await _store(world, true)
	var a := store.start_analysis(true)
	a.advance(a.left() / 2)
	var kept: PackedInt64Array = a._core.kept()  # [loads packed, of them dead, lists beside the packed one]
	check(kept[2] > 0, "half way, the lists still being handed to are on their own (%d)" % kept[2])
	a.advance(a.left())
	kept = a._core.kept()
	var loads := 0
	for m in store.get_members():
		loads += a.received_by(m.member_id).size() / StructuralAnalysis._LOAD
	check(kept[2] == 0 and kept[1] == 0 and kept[0] == loads and loads > 100,
			"from the top, every list ends up packed and the packed list is those and nothing else (%d loads)" % loads)
	for part: float in [0.25, 0.5, 0.75]:
		store.break_member(_board(store, part))
	kept = store.last_analysis._core.kept()
	check(kept[1] > 0 and kept[2] > 0, "an update's lists are taken out of the packed one (%d dead, %d beside it)" % [kept[1], kept[2]])
	# An update after it gives the loads from the top.
	var now: Dictionary = store.last_analysis.load
	var top: Dictionary = StructuralAnalysis.new(store.tuning).analyse(store).load
	var worst := 0.0
	for id: StringName in top:
		worst = maxf(worst, absf(float(now.get(id, INF)) - float(top[id])))
	check(now.size() == top.size() and worst < 0.01, "and its loads are the loads from the top (%.6f N apart at most)" % worst)
	world.get_parent().queue_free()


# Structure.members_without_load_path as it was written before #2324: every member's supports by name.
static func _falling_by_name(s: Structure, broken: Dictionary) -> Array[StringName]:
	var held := {}
	var falling: Array[StringName] = []
	for m: StructureMember in s.by_stack():
		if broken.has(m.member_id):
			continue
		var ok := m.grounded
		if not ok:
			for sup in m.rests_on():
				if held.has(sup):
					ok = true
					break
		if ok:
			held[m.member_id] = true
		else:
			falling.append(m.member_id)
	return falling


## What would fall is read from the graph's rows (#2324), the same members in the same order as by name:
## whole, with members gone, and with a cut's ends (links of their own) in it.
func test_what_falls_is_read_from_the_graphs_rows() -> void:
	var world := _space()
	var store: FalseFrontBuilding = await _store(world, StructuralAnalysis.native)
	check_eq(store.members_without_load_path(), _falling_by_name(store, {}), "whole: nothing falls either way")
	var gone := {}
	for kind: StringName in [&"post", &"stud", &"joist", &"plate"]:
		gone[_first(store, kind).member_id] = true
	var by_rows := store.members_without_load_path(gone)
	check(by_rows == _falling_by_name(store, gone) and not by_rows.is_empty(), "four members gone: the same %d fall, in the same order" % by_rows.size())
	var joist := _first(store, &"rafter")
	store.cut_member(joist, -0.2, 0.2, Vector3.ZERO)
	var cut := {}
	for m in store.get_members():
		if m.broken:
			cut[m.member_id] = true
	cut[_first(store, &"post").member_id] = true
	by_rows = store.members_without_load_path(cut)
	check(by_rows == _falling_by_name(store, cut), "with a cut's ends in it: the same %d fall, in the same order" % by_rows.size())
	world.get_parent().queue_free()


# --- Saloon B, as the valley builds it ----------------------------------------------------------------

var _lab: Node3D
var _b: Structure
var _late: Late
var _tick := 0
var _events: Array = []
var _pieces: Array = []
var _hits: Array = []
var _seen := {}
var _in_clumps := {}  # members that fell as part of a clump
var _scan_queued := false


func _on_broken(id: StringName) -> void:
	if _b == null or not _b.members.has(id):
		return
	_events.append([_tick, id])
	if not _scan_queued:
		_scan_queued = true
		_scan.call_deferred()


func _on_hit(info: Dictionary) -> void:
	if _b == null:
		return
	_hits.append([_tick, String(info.get("member_id", "")), bool(info.get("penetrated", false)), float(info.get("energy_before", 0.0)),
			float(info.get("energy_after", 0.0))])


# The bodies made since the last look, as they're launched (before the physics step moves them).
func _scan() -> void:
	_scan_queued = false
	if _b == null:
		return
	for rb in _b.rubble:
		if _seen.has(rb) or not is_instance_valid(rb):
			continue
		_seen[rb] = true
		var of: Array = rb.get_meta(&"members", [])
		if of.size() == 1 and _in_clumps.has(of[0]):
			continue  # (a clump that broke up where it landed: the physics', not the loads')
		if of.size() > 1:
			for id: StringName in of:
				_in_clumps[id] = true
		_pieces.append([_tick, rb.get_meta(&"members", []), rb.mass, rb.global_transform, rb.linear_velocity, rb.angular_velocity])


# Saloon B in the building lab with the valley's settle queue, seeded, its first analysis whole, in a
# physics space of its own.
func _build(native: bool) -> void:
	StructuralAnalysis.native = native
	World.deterministic = true
	seed(7)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.disable_3d = false
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sv)
	Lab.spec_path = "res://config/buildings/saloon_b.json"
	Lab.settles_with = &"queue"
	_lab = Lab.new()
	sv.add_child(_lab)
	Lab.spec_path = ""
	Lab.settles_with = &"fire"
	_late = Late.new()
	sv.add_child(_late)
	await physics_frames(10)
	_b = _lab.building
	# What the loads bring down, not what its rubble breaks where it lands: that follows the physics engine's
	# history (#1357), and a collapse runs on to its end now (#2326), rubble landing all through it.
	_b.tuning = _b.tuning.duplicate()
	_b.tuning.impact_toughness = INF
	var q := SettleQueue.find(get_tree())
	for i in 900:
		if q == null or q.idle():
			break
		await physics_frames(1)
	_b.warm_now()
	if _b.last_analysis == null or _b.last_analysis.left() > 0:
		var a := _b.start_analysis(true)
		a.advance(a.left())
	_tick = 0
	_events = []
	_pieces = []
	_hits = []
	_seen = {}
	_in_clumps = {}
	for rb in _b.rubble:
		_seen[rb] = true


func _free_lab() -> void:
	var q := SettleQueue.find(get_tree())
	for i in 600:
		if q == null or not q.check_running():
			break
		await physics_frames(1)
	_b = null
	_lab.get_parent().queue_free()
	_lab = null
	await physics_frames(4)


# `act` done after everything else on a tick, then the ticks run till the queue has been idle a while.
func _collapse(act: Callable, at_most := TICKS) -> void:
	await physics_frames(1)
	_tick = 0
	_late.todo.append(act)
	var q := SettleQueue.find(get_tree())
	var idle := 0
	for t in range(1, at_most):
		await physics_frames(1)
		_tick = t
		idle = idle + 1 if q == null or q.idle() else 0
		if idle >= IDLE_TICKS:
			break
	await physics_frames(1)


# The 25 ground members nearest the building's least corner (the study's corner).
func _corner() -> Array[StructureMember]:
	var grounded: Array[StructureMember] = []
	var lo := Vector2(INF, INF)
	for m in _b.get_members():
		var box := m.structure_aabb()
		lo = Vector2(minf(lo.x, box.position.x), minf(lo.y, box.position.z))
		if m.grounded and m.kind != &"glass":
			grounded.append(m)
	grounded.sort_custom(func(x: StructureMember, y: StructureMember) -> bool:
		var dx := Vector2(x.transform.origin.x, x.transform.origin.z).distance_squared_to(lo)
		var dy := Vector2(y.transform.origin.x, y.transform.origin.z).distance_squared_to(lo)
		return dx < dy if dx != dy else String(x.member_id) < String(y.member_id))
	var list: Array[StructureMember] = []
	list.assign(grounded.slice(0, 25))
	return list


# What a run left: the failures by tick, the pieces as launched, what's broken, the bearings lost (a
# bearing either end of which is broken), what balls met, and every number of the last analysis.
func _result() -> Dictionary:
	var broken: Array = []
	var gone := {}
	for m in _b.get_members():
		if m.broken:
			broken.append(m.member_id)
			gone[m.member_id] = true
	broken.sort()
	var g := _b.support_graph
	var lost: Array = []
	for row in g.ids.size():
		for k in range(g.rest_at[row], g.rest_at[row + 1]):
			if gone.has(g.ids[row]) or gone.has(g.ids[g.rest[k]]):
				lost.append(Vector2i(row, g.rest[k]))
	_b.wait_analysis()
	return {"events": _events.duplicate(), "pieces": _pieces.duplicate(), "broken": broken, "lost": lost, "hits": _hits.duplicate(),
			"numbers": _all(_b.last_analysis), "random": _b._rng.state}


# The two runs held to each other, each part named.
func _held_to(script: Dictionary, core: Dictionary, what: String, least_failures: int) -> void:
	var se: Array = script.events
	var ce: Array = core.events
	var same_order := 0
	while same_order < mini(se.size(), ce.size()) and se[same_order][1] == ce[same_order][1]:
		same_order += 1
	var same_tick := 0
	for i in mini(se.size(), ce.size()):
		same_tick += 1 if se[i] == ce[i] else 0
	check(se.size() >= least_failures, "%s: something fails (%d members)" % [what, se.size()])
	check(se.size() == ce.size() and same_order == se.size(), "%s: the same failures in the same order (%d by the script, %d by the core, %d the same from the start)" % [
			what, se.size(), ce.size(), same_order])
	check(same_tick == se.size() and se.size() == ce.size(), "%s: each on the same tick (%d of %d)" % [what, same_tick, se.size()])
	check(script.broken == core.broken, "%s: the same members broken (%d, %d)" % [what, (script.broken as Array).size(), (core.broken as Array).size()])
	check(script.lost == core.lost, "%s: the same bearings lost (%d, %d)" % [what, (script.lost as Array).size(), (core.lost as Array).size()])
	var sp: Array = script.pieces
	var cp: Array = core.pieces
	var same_pieces := 0
	for i in mini(sp.size(), cp.size()):
		same_pieces += 1 if sp[i] == cp[i] else 0
	check(sp.size() == cp.size() and same_pieces == sp.size(), "%s: the same pieces, each launched the same on the same tick (%d of %d; %d by the core)" % [
			what, same_pieces, sp.size(), cp.size()])
	check(script.random == core.random, "%s: the structure's random stream is left at the same place" % what)
	var d := _differs(script.numbers, core.numbers)
	check(d == "", "%s: every load, utilisation, weakest point and mode the same to the bit after (%s)" % [what, d if d != "" else "%d loads" % (
			script.numbers[0] as Dictionary).size()])


func _both(scenario: Callable) -> Array:
	var out := []
	Events.member_broken.connect(_on_broken)
	Events.bullet_hit.connect(_on_hit)
	for native: bool in [false, true]:
		await _build(native)
		check((_b.last_analysis._core != null) == native, "(the analysis is the %s)" % ("core's" if native else "script's"))
		await scenario.call()
		out.append(_result())
		await _free_lab()
	Events.member_broken.disconnect(_on_broken)
	Events.bullet_hit.disconnect(_on_hit)
	return out


func test_a_corner_released_falls_the_same() -> void:
	if not _can():
		return
	var runs: Array = await _both(func() -> void:
		var list := _corner()
		var b := _b
		await _collapse(func() -> void:
			var pushes: Array[Vector3] = []
			b.break_members(list, pushes)))
	_held_to(runs[0], runs[1], "a corner released", 60)


func test_a_forced_break_falls_the_same() -> void:
	if not _can():
		return
	var runs: Array = await _both(func() -> void:
		var m := _corner()[0]  # (the ground member at the corner: what stood on it comes down)
		var b := _b
		await _collapse(func() -> void: b.break_member(m), 300))
	_held_to(runs[0], runs[1], "a forced break", 10)


func test_shots_do_the_same() -> void:
	if not _can():
		return
	var runs: Array = await _both(func() -> void:
		var bal: Ballistics = _lab.ballistics
		var at := _b.global_transform
		var centre := AABB()
		var first := true
		for m in _b.get_members():
			centre = m.structure_aabb() if first else centre.merge(m.structure_aabb())
			first = false
		var mid := centre.get_center()
		var aims: Array[StructureMember] = [_first(_b, &"board"), _first(_b, &"stud"), _first(_b, &"post"), _first(_b, &"joist")]
		for k in aims.size():
			var to := aims[k].transform.origin
			var away := Vector3(to.x - mid.x, 0.0, to.z - mid.z)
			away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
			var from := to + away * 4.0 + Vector3(away.z, 0.0, -away.x) * 0.15 + Vector3(0.0, 0.1, 0.0)
			bal.fire(at * from, at.basis * (to - from).normalized(), SPEED, MASS, DIAMETER)
			for t in 36:
				await physics_frames(1)
				_tick += 1
		var q := SettleQueue.find(get_tree())
		for i in 600:
			if q == null or q.idle():
				break
			await physics_frames(1)
		# The loads again from the top, with the holes in.
		var a := _b.start_analysis(true)
		a.advance(a.left()))
	check((runs[0].hits as Array).size() >= 4 and runs[0].hits == runs[1].hits, "four balls: what each met, and the energy in and out, the same (%d hits, %d)" % [
			(runs[0].hits as Array).size(), (runs[1].hits as Array).size()])
	_held_to(runs[0], runs[1], "four balls", 0)


func test_a_save_and_load_mid_collapse_goes_on_the_same() -> void:
	if not _can():
		return
	var runs := []
	Events.member_broken.connect(_on_broken)
	for native: bool in [false, true]:
		await _build(native)
		var list := _corner()
		var b := _b
		await _collapse(func() -> void:
			var pushes: Array[Vector3] = []
			b.break_members(list, pushes), 30)
		var before := _events.size()
		var saved: Dictionary = _b.to_dict().duplicate(true)
		await _free_lab()
		# A new game: the building as built, then the save put on it, and the collapse goes on.
		await _build(native)
		var missed := _b.from_dict(saved)
		_b.settle_soon()
		await _collapse(func() -> void: pass)
		var r := _result()
		r["before"] = before
		r["missed"] = missed
		runs.append(r)
		await _free_lab()
	Events.member_broken.disconnect(_on_broken)
	check(runs[0].before > 25 and runs[0].before == runs[1].before and runs[0].missed == runs[1].missed,
			"saved mid-collapse, %d failures in (the core's %d)" % [runs[0].before, runs[1].before])
	_held_to(runs[0], runs[1], "after the load", 1)
