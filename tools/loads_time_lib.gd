extends RefCounted
## tools/loads_time.gd's work (#2324), loaded at run time (the structures need the autoloads).

const SpecBuilding := preload("res://src/structures/spec_building.gd")
const Lab := preload("res://experiments/building_lab/lab.gd")
const ANALYSIS := "res://src/structures/structural_analysis.gd"


## One spec: built under `parent`, then its loads from the top `runs` times each way. Lines of text.
static func run(parent: Node, spec: String, runs: int, script_too: bool) -> Array[String]:
	World.deterministic = true
	var out: Array[String] = []
	var b := SpecBuilding.new()
	b.spec_path = "res://config/buildings/%s.json" % spec
	b.structure_id = StringName(spec + "_time")
	parent.add_child(b)
	for i in 3:
		await parent.get_tree().physics_frame
	var sa: GDScript = load(ANALYSIS)
	var has_switch := "native" in sa
	var was: bool = sa.get("native") if has_switch else false
	var ways: Array = [was]
	if script_too and was:
		ways.append(false)
	for native: bool in ways:
		if has_switch:
			sa.set("native", native)
		var best := [INF, INF, INF, INF]
		for r in runs:
			var t0 := Time.get_ticks_usec()
			var a := b.start_analysis(true)
			var t1 := Time.get_ticks_usec()
			a.prepare(a.left())
			var t2 := Time.get_ticks_usec()
			a.advance(a.left())
			var t3 := Time.get_ticks_usec()
			var parts := [t1 - t0, t2 - t1, t3 - t2, t3 - t0]
			if parts[3] < best[3]:
				best = parts
		out.append("%s: %d members, the loads from the top, %s, best of %d: %.1f ms (setting up %.1f, records %.1f, sums %.1f); ground %.2f N" % [
				spec, b.member_count(), "native" if native else "script", runs, best[3] / 1000.0, best[0] / 1000.0, best[1] / 1000.0,
				best[2] / 1000.0, b.last_analysis.ground_load])
	if has_switch:
		sa.set("native", was)
	b.free()
	for i in 2:
		await parent.get_tree().physics_frame
	return out


## The parts of a tick the queue's rounds are made of (Prof's names), worst tick and sum each.
const PARTS: Array[StringName] = [&"fire_analyse", &"bu_seeds", &"bu_closure", &"bu_forget", &"analysis_full_begin", &"fire_wait",
		&"fire_apply", &"settle_loosen", &"settle_snap", &"settle_drop", &"settle_wake", &"structures", &"batches", &"rubble_sleep"]


## A corner's fall (the study's: the 25 ground members nearest the building's least corner released at once; `far`:
## the 60 at its greatest, three quarters of a small building's), in the building lab with the valley's settle
## queue, seeded: what the queue takes of the main thread (Prof's `settle_queue`: the setting-up, the records,
## waiting for the sums, each round put on the building) over the fall, a tick, and on its worst tick; the least
## of `runs` falls. Then what it left (over their limit, hanging), its pieces, and where the time went.
static func fall(tree: SceneTree, spec: String, runs: int, script_too: bool, far := false) -> Array[String]:
	var out: Array[String] = []
	var sa: GDScript = load(ANALYSIS)
	var has_switch := "native" in sa
	var was: bool = sa.get("native") if has_switch else false
	var ways: Array = [was]
	if script_too and was:
		ways.append(false)
	for native: bool in ways:
		var best := {}
		var same := true
		for r in runs:
			if has_switch:
				sa.set("native", native)
			var got: Dictionary = await one_fall(tree, spec, far)
			same = same and (best.is_empty() or got.events == best.events)
			if best.is_empty() or got.total < best.total:
				best = got
		out.append("%s: %s of %d released, %s, the least of %d: the settle queue %.1f ms of the main thread over %d ticks (%.3f ms a tick; its worst tick %.1f ms); %d failures, the last on tick %d; left %d over, %d hanging; %d of %d members broken, %d pieces, the record %08x%s" % [
				spec, "the far corner" if far else "a corner", best.released, "native" if native else "script", runs, best.total, best.ticks,
				best.total / maxf(best.ticks, 1.0), best.worst, best.failures, best.last, best.over, best.hanging, best.failures, best.members,
				best.pieces, hash(str(best.events)), "" if runs < 2 else ("; the same every run" if same else "; NOT the same every run")])
		var line := "   "
		for k: StringName in PARTS:
			if best.parts.has(k):
				line += " %s %.1f (worst %.1f);" % [k, best.parts[k][0], best.parts[k][1]]
		out.append(line)
		out.append("    ticks over 1 / 2 / 4 / 8 ms: %d / %d / %d / %d; ms by 100 ticks: %s; broken by 100 ticks: %s" % [best.overs[0], best.overs[1],
				best.overs[2], best.overs[3], best.by_100, best.broken_by_100])
	if has_switch:
		sa.set("native", was)
	return out


## The ground members released: the nearest 25 to the least corner, or 60 (at most three quarters) to the greatest.
static func corner_of(b: Structure, far: bool) -> Array[StructureMember]:
	var grounded: Array[StructureMember] = []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for m in b.get_members():
		var box := m.structure_aabb()
		lo = Vector2(minf(lo.x, box.position.x), minf(lo.y, box.position.z))
		hi = Vector2(maxf(hi.x, box.end.x), maxf(hi.y, box.end.z))
		if m.grounded and m.kind != &"glass":
			grounded.append(m)
	var corner := hi if far else lo
	grounded.sort_custom(func(x: StructureMember, y: StructureMember) -> bool:
		var dx := Vector2(x.transform.origin.x, x.transform.origin.z).distance_squared_to(corner)
		var dy := Vector2(y.transform.origin.x, y.transform.origin.z).distance_squared_to(corner)
		return dx < dy if dx != dy else String(x.member_id) < String(y.member_id))
	var list: Array[StructureMember] = []
	list.assign(grounded.slice(0, mini(60, grounded.size() * 3 / 4) if far else 25))
	return list


## One corner's fall to its end, and what came of it (tests/test_collapse_runs_on.gd reads it too).
## `no_strikes`: nothing breaks for a falling piece landing on it, only what the loads break (where a piece lands
## follows the physics engine's history, test_collapse_steady.gd, so two falls in one game can differ by a board).
## `each_tick`: called with the lab, the queue and the tick.
static func one_fall(tree: SceneTree, spec: String, far := false, no_strikes := false, each_tick := Callable()) -> Dictionary:
	World.deterministic = true
	seed(7)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.disable_3d = false
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree.root.add_child(sv)
	Lab.spec_path = "res://config/buildings/%s.json" % spec
	Lab.settles_with = &"queue"
	var lab := Lab.new()
	sv.add_child(lab)
	Lab.spec_path = ""
	Lab.settles_with = &"fire"
	for i in 10:
		await tree.physics_frame
	var b: Structure = lab.building
	var q := SettleQueue.find(tree)
	for i in 900:
		if q == null or q.idle():
			break
		await tree.physics_frame
	b.warm_now()
	if b.last_analysis == null or b.last_analysis.left() > 0:
		var a := b.start_analysis(true)
		a.advance(a.left())
	if no_strikes:
		b.tuning = b.tuning.duplicate()
		b.tuning.impact_toughness = INF
	var list := corner_of(b, far)
	var members := b.member_count()
	var failures := [0, 0, 0]  # how many, the tick of the last, the tick now
	var events := []
	var on_broken := func(id: StringName) -> void:
		if b.members.has(id):
			failures[0] += 1
			failures[1] = failures[2]
			events.append([failures[2], id])
	Events.member_broken.connect(on_broken)
	var prof_was := Prof.on
	Prof.on = true
	await tree.physics_frame
	var pushes: Array[Vector3] = []
	b.break_members(list, pushes)
	var at := int(Prof._sum.get(&"settle_queue", 0))
	var first := at
	var worst := 0
	var idle := 0
	var ticks := 0
	var overs := [0, 0, 0, 0]
	var parts := {}
	var parts_at := {}
	for k: StringName in PARTS:
		parts_at[k] = int(Prof._sum.get(k, 0))
	var by_100: Array[int] = [0]
	var broken_by_100: Array[int] = [0]
	for t in range(1, 20000):
		await tree.physics_frame
		failures[2] = t
		if each_tick.is_valid():
			each_tick.call(lab, q, t)
		var now := int(Prof._sum.get(&"settle_queue", 0))
		var d := now - at
		worst = maxi(worst, d)
		for i in 4:
			overs[i] += 1 if d > [1000, 2000, 4000, 8000][i] else 0
		for k: StringName in PARTS:
			var v := int(Prof._sum.get(k, 0))
			var e: Array = parts.get_or_add(k, [0.0, 0.0])
			e[0] += (v - parts_at[k]) / 1000.0
			e[1] = maxf(e[1], (v - parts_at[k]) / 1000.0)
			parts_at[k] = v
		if t / 100 >= by_100.size():
			by_100.append(0)
			broken_by_100.append(0)
		by_100[-1] += d
		broken_by_100[-1] = failures[0]
		at = now
		ticks = t
		idle = idle + 1 if q == null or q.idle() else 0
		if idle >= 40:
			break
	Events.member_broken.disconnect(on_broken)
	Prof.on = prof_was
	for i in 600:
		if q == null or not q.check_running():
			break
		await tree.physics_frame
	by_100.assign(by_100.map(func(us: int) -> int: return us / 1000))
	var left := b.start_analysis(true)
	left.advance(left.left())
	var broken: Array[String] = []
	for m in b.get_members():
		if m.broken:
			broken.append(String(m.member_id))
	broken.sort()
	var out := {"broken": broken, "total": (at - first) / 1000.0, "ticks": ticks - 40, "worst": worst / 1000.0, "failures": failures[0], "last": failures[1],
			"over": left.overloaded().size(), "hanging": left.falling.size(), "members": members, "pieces": b.rubble.size(), "released": list.size(),
			"parts": parts, "overs": overs, "by_100": by_100, "broken_by_100": broken_by_100, "events": events}
	sv.queue_free()
	for i in 4:
		await tree.physics_frame
	return out
