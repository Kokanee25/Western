extends RefCounted
## tools/loads_time.gd's work (#2324), loaded at run time (the structures need the autoloads).

const SpecBuilding := preload("res://src/structures/spec_building.gd")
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
