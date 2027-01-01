extends TestCase
## An analysis carried over (StructuralAnalysis.begin_update: only what a change reaches is worked
## out again, Structure.start_analysis) gives a building the same loads as one done from the top,
## through a break, a cut, a hole and a blast; and a blast settles the same members whichever way.
## Issue #374: a stick in the spec saloon settled in 64 rounds of all 5,150 members, 10 s on one
## frame; a round of the carried-over analysis is the few dozen members near the damage.

const Lab := preload("res://experiments/building_lab/lab.gd")

var world: Node3D
var ballistics: Ballistics


func before_each() -> void:
	Structure.incremental = true
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	await physics_frames(2)


func after_each() -> void:
	Structure.incremental = true
	world.queue_free()
	await physics_frames(2)


func _store() -> FalseFrontBuilding:
	var store := FalseFrontBuilding.new()
	store.structure_id = &"store"
	store.build_seed = 7
	world.add_child(store)
	await physics_frames(2)
	return store


func _find(s: Structure, has: String, kind: StringName = &"") -> StructureMember:
	var found: Array[StructureMember] = []
	for m in s.get_members():
		if not m.broken and String(m.member_id).contains(has) and (kind == &"" or m.kind == kind):
			found.append(m)
	return found[found.size() / 2] if not found.is_empty() else null


## A point `off` m outside a wall board, knee high (as test_dynamite's).
func _outside(store: FalseFrontBuilding, board: StructureMember, off: float) -> Vector3:
	var inside := store.global_transform * Vector3(0, 1.0, 0)
	var c := board.global_position
	var out := c - inside
	out.y = 0.0
	var n := Vector3.ZERO
	var t := INF
	for i in 3:
		if board.size[i] < t:
			t = board.size[i]
			n = board.global_transform.basis[i].normalized()
	if n.dot(out) < 0.0:
		n = -n
	return Vector3(c.x, 0.5, c.z) + n * off


## The carried-over analysis against one from the top, member by member.
func _same_as_full(s: Structure, what: String) -> void:
	var inc := s.last_analysis
	var full := StructuralAnalysis.new(s.tuning).analyse(s)
	check(inc != null and inc.left() == 0, "%s: the kept analysis is finished" % what)
	if inc == null:
		return
	var inc_falling := inc.falling.duplicate()
	var full_falling := full.falling.duplicate()
	inc_falling.sort()
	full_falling.sort()
	check(inc_falling == full_falling, "%s: the same members falling (%s vs %s)" % [what, inc_falling.slice(0, 4), full_falling.slice(0, 4)])
	var missing := 0
	var extra := 0
	var off := 0
	var worst := 0.0
	# (The tables as dictionaries, each made once: an analysis keeps them packed, #2209.)
	var full_load: Dictionary = full.load
	var inc_load: Dictionary = inc.load
	for id: StringName in full_load:
		if not inc_load.has(id):
			missing += 1
			continue
		var d: float = absf(float(inc_load[id]) - float(full_load[id])) / maxf(1.0, absf(float(full_load[id])))
		worst = maxf(worst, d)
		if d > 1e-6:
			off += 1
	for id: StringName in inc_load:
		if not full_load.has(id):
			extra += 1
	check(missing == 0 and extra == 0, "%s: the same members carry loads (%d missing, %d extra of %d)" % [what, missing, extra, full_load.size()])
	check(off == 0, "%s: every load the same (%d differ, worst %.9f)" % [what, off, worst])
	var u_off := 0
	var u_worst := 0.0
	var m_off := 0
	var full_u: Dictionary = full.utilisation
	var inc_u: Dictionary = inc.utilisation
	var full_mode: Dictionary = full.mode
	var inc_mode: Dictionary = inc.mode
	for id: StringName in full_u:
		if not inc_u.has(id):
			u_off += 1
			continue
		var d: float = absf(float(inc_u[id]) - float(full_u[id])) / maxf(1.0, absf(float(full_u[id])))
		u_worst = maxf(u_worst, d)
		if d > 1e-6:
			u_off += 1
		if inc_mode.get(id) != full_mode.get(id):
			m_off += 1
	check(u_off == 0 and inc_u.size() == full_u.size(), "%s: every utilisation the same (%d differ of %d, worst %.9f)" % [what, u_off, full_u.size(), u_worst])
	check(m_off == 0, "%s: the same governing mode (%d differ)" % [what, m_off])
	check_near(inc.ground_load, full.ground_load, maxf(1.0, full.ground_load * 1e-6), "%s: the same load on the ground" % what)


func test_a_carried_over_analysis_matches_one_from_the_top() -> void:
	var store := await _store()
	store.settle()  # the first: from the top, kept
	_same_as_full(store, "as built")
	var full_n := store.member_count()
	# A stud knocked out.
	var stud := _find(store, "left/stud", &"stud")
	check(stud != null, "a stud to break")
	var worked := []
	if stud:
		store.break_member(stud)
		worked.append(store.last_analysis._sorted.size())
		_same_as_full(store, "a stud broken")
	# A board cut (a charge's hole).
	var board := _find(store, "left/siding", &"board")
	check(board != null, "a board to cut")
	if board:
		store.cut_member(board, -0.3, 0.3)
		store.settle()
		worked.append(store.last_analysis._sorted.size())
		_same_as_full(store, "a board cut")
	# A stud's head torn off (#2326): what leaned on it leans on its stump, and is summed so.
	var torn := _find(store, "right/stud", &"stud")
	check(torn != null, "a stud to tear")
	if torn:
		var stump: Array[StructureMember] = store.cut_member(torn, torn.length() * 0.5 - 0.6, torn.length() * 0.5)
		check(stump.size() == 1 and not stump[0].holds_up().is_empty(), "its stump holds something up")
		store.settle()
		_same_as_full(store, "a stud's head torn off")
	# A joist shot through: weaker, the same loads.
	var joist := _find(store, "joist", &"joist")
	check(joist != null, "a joist to hole")
	if joist:
		joist.add_hole(joist.global_position + Vector3.UP * 0.2, joist.global_position + Vector3.DOWN * 0.2, 0.02)
		await physics_frames(1)  # the hole's settle_soon (deferred)
		store.settle()
		worked.append(store.last_analysis._sorted.size())
		_same_as_full(store, "a joist holed")
	# A stick by the wall: cuts, snaps and drops in one settle.
	var siding := _find(store, "left/siding", &"board")
	if siding:
		Blast.detonate(world, _outside(store, siding, 0.25), 0.15)
		worked.append(store.last_analysis._sorted.size())
		_same_as_full(store, "a blast")
	print("  members worked a round, carried over: %s of %d" % [worked, full_n])
	check(worked.all(func(n: int) -> bool: return n < full_n / 2), "each round works a part of the building, not all of it (%s of %d)" % [worked, full_n])


func test_a_blast_breaks_the_same_members_either_way() -> void:
	var results := []
	for mode in [true, false]:
		Structure.incremental = mode
		var store := await _store()
		var siding := _find(store, "left/siding", &"board")
		var report := Blast.detonate(world, _outside(store, siding, 0.25), 0.15)
		var broken: Array = []
		for m in store.get_members():
			if m.broken:
				broken.append(String(m.member_id))
		broken.sort()
		var direct: Array = Array(report.broken).map(func(id: StringName) -> String: return String(id))
		direct.sort()
		results.append({"broken": broken, "direct": direct, "rubble": store.rubble.size()})
		store.queue_free()
		await physics_frames(2)
	Structure.incremental = true
	print("  the blast: %d broken (%d in the report), %d pieces" % [results[0].broken.size(), results[0].direct.size(), results[0].rubble])
	check(results[0].broken.size() > 2, "the stick breaks something (%d)" % results[0].broken.size())
	check(results[0].broken == results[1].broken, "the same members broken carried over as from the top (%d vs %d)" % [results[0].broken.size(), results[1].broken.size()])
	check(results[0].direct == results[1].direct, "and the blast's report names the same")
	check_eq(results[0].rubble, results[1].rubble, "the same pieces")


## Sean's freeze (issue #374): a stick on the spec saloon's hall floor froze the game for seconds
## (11.6 s on this workspace's core, the settle's 64 rounds over 5,150 members). The frame it goes
## off on is now bounded, and the collapse still comes, over the frames after.
func test_a_stick_in_the_spec_saloon_doesnt_freeze_the_frame() -> void:
	var lab := Lab.new()
	add_child(lab)
	await physics_frames(10)
	var saloon: Structure = lab.building
	var members := saloon.member_count()
	var t0 := Time.get_ticks_usec()
	var report := Blast.detonate(lab, Vector3(6.0, 0.8, 6.0), 0.15)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var direct := 0
	for id: StringName in report.broken:
		if saloon.members.has(id):
			direct += 1
	await physics_frames(300)
	var broken := 0
	for m in saloon.get_members():
		if m.broken:
			broken += 1
	print("  the stick's frame: %.0f ms (%d members); %d broken by the blast, %d broken 5 s on, %d pieces" % [ms, members, direct, broken, saloon.rubble.size()])
	check(members > 4000, "the spec saloon (%d members)" % members)
	check(direct >= 10, "the blast holes the floor (%d)" % direct)
	check(ms < 400.0, "the frame the stick goes off on is bounded (%.0f ms; was 11,600)" % ms)
	# The collapse comes over the frames after: by then the game's own settle finds nothing left to
	# give. (Not "more broken than the blast broke": the stick's holes in the ground floor leave
	# nothing unsupported, and what made it more was flung boards glancing off their own stubs,
	# counted by all their energy until #1357.)
	check(broken >= direct, "what the blast broke stays broken (%d of %d)" % [broken, direct])
	var left: Array = saloon.settle()
	check(left.is_empty(), "and over the frames after, the collapse is done: a settle finds nothing left to give (%d: %s)" % [left.size(), left.slice(0, 4)])
	check(lab.fire.settles.idle(), "the settle is finished 5 s on")
	lab.queue_free()
	await physics_frames(2)


## The fire's load checks on a worker (more-cores step 8): its results come on a tick fixed by the
## count of members, so the spec saloon's stick comes down the same with the worker as without
## (`--analysis-worker=off`: the same work on the main thread, on the same ticks).
## What the analysis decides, not where the rubble lands (#1214): a piece falling on a standing member
## breaks it (Structure._on_rubble_hit), and which pieces hit which boards, and how hard, follows the
## engine's body order, which the files run before this one change (shard 2 after the suite's earlier
## files: two ground-floor boards broken on the main thread's run and not the worker's, both before the
## settle finished). Here no impact is hard enough to break timber, on a copy of the saloon's tuning
## (the rest the same); rubble breaking what it lands on is test_rubble's.
static func _no_impact_breaks(s: Structure) -> void:
	s.tuning = s.tuning.duplicate()
	s.tuning.impact_toughness = INF


static func _broken_ids(s: Structure) -> Array:
	var out: Array = []
	for m in s.get_members():
		if m.broken:
			out.append(String(m.member_id))
	out.sort()
	return out


func test_the_worker_brings_it_down_the_same_as_the_main_thread() -> void:
	var results := []
	# The blast it was written with, in free air (#220 counts the floor under it: then the saloon
	# takes ~290 frames to settle, and a floor board or two broken late differs run to run, with the
	# worker or without, which is the rubble's doing, not the analysis's).
	var ground := Blast.t().ground_factor
	Blast.t().ground_factor = 1.0
	for worker in [true, false]:
		SettleQueue.analysis_worker = worker
		var lab := Lab.new()
		add_child(lab)
		await physics_frames(10)
		var saloon: Structure = lab.building
		_no_impact_breaks(saloon)
		Blast.detonate(lab, Vector3(6.0, 0.8, 6.0), 0.15)
		var settled_at := -1
		var settled: Array = []  # what the analysis brought down, as it finished
		for f in 400:
			await physics_frames(1)
			if settled_at < 0 and lab.fire.settles.idle():
				settled_at = f
				settled = _broken_ids(saloon)
		results.append({"broken": _broken_ids(saloon), "settled_at": settled_at, "settled": settled})
		lab.queue_free()
		await physics_frames(2)
	SettleQueue.analysis_worker = true
	Blast.t().ground_factor = ground
	print("  worker / main thread: %d / %d broken, settled after %d / %d frames" % [results[0].broken.size(),
			results[1].broken.size(), results[0].settled_at, results[1].settled_at])
	check(results[0].broken.size() > 10, "the stick brings something down (%d)" % results[0].broken.size())
	if results[0].broken != results[1].broken:
		var only_w: Array = (results[0].broken as Array).filter(func(x: String) -> bool: return not (results[1].broken as Array).has(x))
		var only_m: Array = (results[1].broken as Array).filter(func(x: String) -> bool: return not (results[0].broken as Array).has(x))
		print("  broken with the worker only: %s; on the main thread only: %s" % [only_w, only_m])
	# What the analysis brought down, as it finished, is compared member for member. After it, rubble
	# still landing can break a floor board in one run and not the other: the two runs are one after
	# the other, so the engine's body order differs (a full suite, 2026-11-06: one board, 77 / 76).
	check(results[0].settled_at >= 0 and results[1].settled_at >= 0, "it settles, worker and main thread")
	check(results[0].settled == results[1].settled, "the same members broken with the worker as without, as the analysis finished")
	for r: Dictionary in results:
		check((r.settled as Array).all(func(x: String) -> bool: return (r.broken as Array).has(x)), "and nothing it brought down stood again")
	check_eq(results[0].settled_at, results[1].settled_at, "and done on the same frame")


## The valley has no FireSystem, whose queue sliced a settle: saloon B's three sticks were ~600 ms
## on one frame (#1128). A SettleQueue on its own (the valley's) slices it as the fire's did: the
## stick's frame bounded, and the same members brought down as with the fire's queue, as the
## analysis finished, and as a settle done whole on its frame (no queue at all).
func test_a_settle_queue_without_the_fire_slices_the_same_collapse() -> void:
	var ground := Blast.t().ground_factor
	Blast.t().ground_factor = 1.0  # (free air, as the worker's test: no floor board broken late)
	var results := {}
	for how: StringName in [&"fire", &"queue", &"none"]:
		Lab.settles_with = how
		var lab := Lab.new()
		add_child(lab)
		await physics_frames(10)
		var saloon: Structure = lab.building
		_no_impact_breaks(saloon)
		var q := SettleQueue.find(get_tree())
		var t0 := Time.get_ticks_usec()
		Blast.detonate(lab, Vector3(6.0, 0.8, 6.0), 0.15)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var settled: Array = []
		var settled_at := -1
		for f in 400:
			await physics_frames(1)
			if settled_at < 0 and (q == null or q.idle()) and not saloon.breaking():
				settled_at = f
				settled = _broken_ids(saloon)
		results[how] = {"ms": ms, "settled": settled, "settled_at": settled_at, "broken": _broken_ids(saloon)}
		lab.queue_free()
		await physics_frames(2)
	Lab.settles_with = &"fire"
	Blast.t().ground_factor = ground
	for how: StringName in results:
		var r: Dictionary = results[how]
		print("  %s: the stick's frame %.0f ms, %d brought down by frame %d (%d in the end)" % [how, r.ms,
				(r.settled as Array).size(), r.settled_at, (r.broken as Array).size()])
	check((results[&"queue"].settled as Array).size() > 10, "the stick brings something down")
	check(results[&"queue"].settled_at > 0, "over the frames after the stick's")
	check(results[&"queue"].ms < results[&"none"].ms * 0.5,
			"the stick's frame, sliced: %.0f ms (whole on it: %.0f)" % [results[&"queue"].ms, results[&"none"].ms])
	check(results[&"queue"].settled == results[&"fire"].settled, "the same members down as with the fire's queue")
	check(results[&"queue"].settled == results[&"none"].settled, "and as settled whole on its frame")
