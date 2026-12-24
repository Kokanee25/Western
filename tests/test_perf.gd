extends TestCase
## The street mustn't creep back to costing what it did (tools/perf_bench.gd measures it properly;
## this guards it). Counts are exact and budgeted close; times are on whatever machine runs the
## tests, so their budgets leave room for a slow CI runner: about 3x what this workspace's 2.1 GHz
## core takes now. 2026-10-24, here: 1,573 visible meshes, ~16,000 nodes; with four times the
## kit props 1,635 and ~20,000 (docs/briefs/props-scale.md).

const CALM_FRAME_MS := 16.0
const FIRE_FRAME_MS := 30.0
const FIRE_WORST_MS := 250.0
const VISIBLE_MESHES := 1800  # was 3,686 before the performance pass
## Body ~11, fingers 30, and an armed man's revolver 45 parts (was ~140 with the body in pieces).
const MESHES_A_PERSON := 95
## A member at rest is its body alone (StructureMember.rest, docs/briefs/props-scale.md): the
## street was ~31,700 with every member three nodes (body, mesh, collision), ~16,000 since; the
## street with four times its kit props ~20,000 (was 32,000, then 30,000).
const NODES := 24000

var street: Node3D


func before_each() -> void:
	street = load("res://scenes/test_street.tscn").instantiate()
	add_child(street)
	await process_frames(3)
	(street.get_node(^"Player") as Player).input_enabled = false
	(street.get_node(^"TownLife") as TownLife).bring_gang()
	await process_frames(90)


func after_each() -> void:
	street.queue_free()
	await process_frames(2)


## Frame times (ms) over `n` frames, wall clock.
func _frames(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frames(1)
		var now := Time.get_ticks_usec()
		out.append((now - last) / 1000.0)
		last = now
	return out


func _avg(t: PackedFloat32Array) -> float:
	var s := 0.0
	for x in t:
		s += x
	return s / maxf(t.size(), 1)


func test_the_calm_street_stays_cheap() -> void:
	var visible := 0
	for mi: MeshInstance3D in street.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree():
			visible += 1
	check(visible <= VISIBLE_MESHES, "visible meshes %d (budget %d)" % [visible, VISIBLE_MESHES])
	var worst := 0
	for p: Node in get_tree().get_nodes_in_group(&"people"):
		var n := 0
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			if mi.is_visible_in_tree():
				n += 1
		worst = maxi(worst, n)
	check(worst <= MESHES_A_PERSON, "the most meshes on one person %d (budget %d)" % [worst, MESHES_A_PERSON])
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(nodes <= NODES, "nodes %d (budget %d)" % [nodes, NODES])
	var t: PackedFloat32Array = await _frames(180)
	check(_avg(t) <= CALM_FRAME_MS, "calm: %.1f ms a frame (budget %.0f)" % [_avg(t), CALM_FRAME_MS])


## Four times the street's kit props (tools/prop_clutter.gd's rows down the street) inside the
## same counts: at rest they're their members' bodies, drawn with their neighbours (PropBatch).
func test_a_cluttered_street_stays_cheap() -> void:
	await physics_frames(1)  # (it finds each one's floor: World.space's rule)
	var made: Array = load("res://tools/prop_clutter.gd").lay(street, 4)
	check(made.size() >= 150, "four times the kit props (%d more)" % made.size())
	await process_frames(30)
	var standing := made.filter(func(p: KitProp) -> bool: return is_instance_valid(p) and not p.loose)
	check(standing.size() == made.size(), "every one stands where it was put (%d of %d)" % [standing.size(), made.size()])
	var visible := 0
	for mi: MeshInstance3D in street.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree():
			visible += 1
	check(visible <= VISIBLE_MESHES, "visible meshes %d (budget %d)" % [visible, VISIBLE_MESHES])
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(nodes <= NODES, "nodes %d (budget %d)" % [nodes, NODES])
	var t: PackedFloat32Array = await _frames(180)
	check(_avg(t) <= CALM_FRAME_MS, "cluttered: %.1f ms a frame (budget %.0f)" % [_avg(t), CALM_FRAME_MS])


func test_a_burning_street_stays_playable() -> void:
	var fire := street.find_child("FireSystem", true, false) as FireSystem
	var lit := 0
	for b: FalseFrontBuilding in street.find_children("*", "FalseFrontBuilding", true, false):
		var members := b.find_children("*", "StructureMember", true, false)
		if members.is_empty():
			continue
		for k in 20:  # the fire spreads slowly now (fire_tuning.gd): enough lit to burn hard at once
			fire.ignite(members[(members.size() * (k + 1)) / 23])
		lit += 1
		if lit >= 3:
			break
	check_eq(lit, 3, "three buildings alight")
	await process_frames(60 * 8)  # well caught
	var t: PackedFloat32Array = await _frames(60 * 6)
	var worst := 0.0
	for x in t:
		worst = maxf(worst, x)
	check(fire.burning_members().size() > 50, "burning hard (%d members)" % fire.burning_members().size())
	check(_avg(t) <= FIRE_FRAME_MS, "burning: %.1f ms a frame (budget %.0f)" % [_avg(t), FIRE_FRAME_MS])
	check(worst <= FIRE_WORST_MS, "burning: worst frame %.0f ms (budget %.0f)" % [worst, FIRE_WORST_MS])


## The budget's scale for the machine it runs on (#1580): the probe's time is steady and the scale
## follows it (a machine twice as slow, half the scale), held between its bounds.
func test_the_budget_scales_to_the_machine() -> void:
	var fb: FrameBudget = load("res://config/frame_budget.tres")
	var a := FrameBudget.probe_us()
	var b := FrameBudget.probe_us()
	check(a > 0.0 and b > 0.0, "the probe takes time (%.0f, %.0f us)" % [a, b])
	check(maxf(a, b) / minf(a, b) < 1.5, "its best of a hundred is steady (%.0f, %.0f us)" % [a, b])
	var s := fb.machine_scale()
	check(s >= fb.clock_scale * 0.4 and s <= fb.clock_scale * 1.5, "the scale in its bounds (%.3f)" % s)
	print("    the probe %.0f us here (the workspace's %.0f): scale %.3f against clock_scale %.2f" % [minf(a, b), fb.probe_ref_us, s, fb.clock_scale])


## The engine's own share is its own row (#2159, Sean's A): the gaps between our scripts, less what has a row
## already, never more than the frame has left; shown, held to no number.
func test_the_engine_has_its_own_row() -> void:
	var fb: FrameBudget = load("res://config/frame_budget.tres")
	check(fb.shown.has(&"engine") and not fb.budgets.has(&"engine"), "shown, with no limit")
	check_near(float(fb.budgets[&"else"]), 1.0, 0.0001, "our own code keeps its 1.0")
	check(fb.saloon_night_gate.has(&"else_engine"), "the gate holds both together: nothing of ours hides in the engine's")
	check_near(FrameBudget.engine_ms(5.0, 2.0, 0.0, 0.5, 9.0), 2.5, 0.0001, "the gaps, less physics and our timers in them")
	check_near(FrameBudget.engine_ms(9.0, 2.0, 3.0, 0.0, 9.0), 4.0, 0.0001, "less the render CPU")
	check_near(FrameBudget.engine_ms(9.0, 1.0, 0.0, 0.0, 3.0), 3.0, 0.0001, "no more than the frame has left")
	check_near(FrameBudget.engine_ms(1.0, 2.0, 0.0, 0.0, 3.0), 0.0, 0.0001, "never under nothing")


## The saloon gate's speed factor (#2228): by the rays probe against the middle runner's, never by more than
## half; a probe that didn't run moves nothing. (By the script probe the gate followed the runner it got.)
func test_the_gates_speed_factor_is_the_rays_probes() -> void:
	var fb: FrameBudget = load("res://config/frame_budget.tres")
	check(fb.rays_ref_us > 0.0, "the middle runner's rays probe is in the data")
	check_eq(fb.gate_scale(fb.rays_ref_us), 1.0, "the middle runner reads as it is")
	check(fb.gate_scale(fb.rays_ref_us * 0.8) > 1.0, "a faster machine's milliseconds count for more")
	check(fb.gate_scale(fb.rays_ref_us * 1.25) < 1.0, "a slower machine's for less")
	check_eq(fb.gate_scale(fb.rays_ref_us * 0.1), 1.6, "held to a sensible range above")
	check_eq(fb.gate_scale(fb.rays_ref_us * 10.0), 0.6, "and below")
	check_eq(fb.gate_scale(-1.0), 1.0, "no probe, no factor")
	var world := World3D.new()
	var us := FrameBudget.probe_rays_us(PhysicsServer3D.space_get_direct_state(world.space), Vector3.UP, 200, 2)
	check(us > 0.0 and us < 1.0e6, "the probe runs and times itself (%.0f us)" % us)


## The gate's answer over its runners (#2228, tools/gate_verdict.py): a row is over only when the least of
## them is; a runner with no figure fails it, and so does no reading at all.
func test_the_gate_is_the_least_of_its_runners() -> void:
	var dir := OS.get_cache_dir().path_join("saltcreek_gate_verdict_%d" % OS.get_process_id())
	var busy := "   gate: people 3.83 of 3.60 ms (least of 3 windows; 3.74 before this machine's speed, x1.02) OVER\n" \
			+ "   gate: else_engine 2.69 of 2.80 ms (least of 3 windows)\n"
	var quiet := "   gate probes: rays 7791 us (1.0 at 7950), script 1349 us\n   gate: people 3.23 of 3.60 ms (least of 3 windows)\n" \
			+ "   gate: else_engine 1.99 of 2.80 ms (least of 3 windows)\n"
	var slow := "   gate: people 4.40 of 3.60 ms (least of 3 windows) OVER\n   gate: else_engine 2.10 of 2.80 ms (least of 3 windows)\n"
	var one := _verdict(dir.path_join("a"), {"saloon-gate-1": busy, "saloon-gate-2": quiet})
	check_eq(one.code, 0, "one busy runner and one quiet: under")
	check(one.text.contains("gate: people 3.23 of 3.60 ms (the least of 2 runners)"), "by the least of the two (%s)" % one.text)
	var two := _verdict(dir.path_join("b"), {"saloon-gate-1": busy, "saloon-gate-2": slow})
	check_eq(two.code, 1, "over on both: over")
	check(two.text.contains("people 3.83 of 3.60 ms (the least of 2 runners) OVER"), "and it says which row")
	check_eq(_verdict(dir.path_join("c"), {"saloon-gate-1": quiet, "saloon-gate-2": "   gate probes: rays 7000 us\n"}).code, 1,
			"a runner with no figure fails it")
	check_eq(_verdict(dir.path_join("d"), {}).code, 1, "and so does no reading at all")
	OS.execute("rm", ["-rf", dir])


func _verdict(dir: String, readings: Dictionary) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(dir)
	for runner: String in readings:
		DirAccess.make_dir_recursive_absolute(dir.path_join(runner))
		var f := FileAccess.open(dir.path_join(runner).path_join("gate.txt"), FileAccess.WRITE)
		f.store_string(readings[runner])
		f.close()
	var out: Array = []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/gate_verdict.py"), dir], out, true)
	return {"code": code, "text": String(out[0]) if not out.is_empty() else ""}

