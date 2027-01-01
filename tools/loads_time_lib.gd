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


## A corner's fall (the study's: the 25 ground members nearest the building's least corner released at once),
## in the building lab with the valley's settle queue, seeded: what the queue takes of the main thread
## (Prof's `settle_queue`: the setting-up, the records, waiting for the sums, each round put on the
## building) over the fall, a tick, and on its worst tick; the least of `runs` falls each way.
static func fall(tree: SceneTree, spec: String, runs: int, script_too: bool) -> Array[String]:
	var out: Array[String] = []
	var sa: GDScript = load(ANALYSIS)
	var has_switch := "native" in sa
	var was: bool = sa.get("native") if has_switch else false
	var ways: Array = [was]
	if script_too and was:
		ways.append(false)
	var was_on := Prof.on
	for native: bool in ways:
		var best := {}
		for r in runs:
			if has_switch:
				sa.set("native", native)
			var got: Dictionary = await _one_fall(tree, spec)
			if best.is_empty() or got.total < best.total:
				best = got
		out.append("%s: a corner of 25 released, %s, the least of %d: the settle queue %.1f ms of the main thread over %d ticks (%.3f ms a tick; its worst tick %.1f ms); %d failures, the last on tick %d" % [
				spec, "native" if native else "script", runs, best.total, best.ticks, best.total / maxf(best.ticks, 1.0), best.worst, best.failures, best.last])
	if has_switch:
		sa.set("native", was)
	Prof.on = was_on
	return out


static func _one_fall(tree: SceneTree, spec: String) -> Dictionary:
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
	var grounded: Array[StructureMember] = []
	var lo := Vector2(INF, INF)
	for m in b.get_members():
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
	var failures := [0, 0, 0]  # how many, the tick of the last, the tick now
	var on_broken := func(id: StringName) -> void:
		if b.members.has(id):
			failures[0] += 1
			failures[1] = failures[2]
	Events.member_broken.connect(on_broken)
	Prof.on = true
	await tree.physics_frame
	var pushes: Array[Vector3] = []
	b.break_members(list, pushes)
	var at := int(Prof._sum.get(&"settle_queue", 0))
	var first := at
	var worst := 0
	var idle := 0
	var ticks := 0
	for t in range(1, 700):
		await tree.physics_frame
		failures[2] = t
		var now := int(Prof._sum.get(&"settle_queue", 0))
		worst = maxi(worst, now - at)
		at = now
		ticks = t
		idle = idle + 1 if q == null or q.idle() else 0
		if idle >= 40:
			break
	Events.member_broken.disconnect(on_broken)
	for i in 600:
		if q == null or not q.check_running():
			break
		await tree.physics_frame
	sv.queue_free()
	for i in 4:
		await tree.physics_frame
	return {"total": (at - first) / 1000.0, "ticks": ticks - 40, "worst": worst / 1000.0, "failures": failures[0], "last": failures[1]}
