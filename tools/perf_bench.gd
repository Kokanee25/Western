extends SceneTree
## The performance bench: the real game (main scene, test street) with the townsfolk and the gang
## in, run for a while in two scenes, (a) the calm street and (b) the street after dynamite, with
## buildings burning and rubble down. For each: average and 99th-percentile frame time, Godot's
## monitors (process/physics time, objects, physics bodies, draw calls when rendering), a census
## of what's in the scene, and what each system costs, found by switching it off for a while and
## seeing what the frame saves ("ablation": it catches what a system makes others do as well).
##
##   godot --headless --fixed-fps 60 -s res://tools/perf_bench.gd -- [--seconds=30] [--out=file.json]
##   xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 -s res://tools/perf_bench.gd -- --render
## --quick: shorter runs and no ablation (for the CI guard). --no-ablate: full length, no ablation.
## --hour=H: the street starts at that hour (23: night, every lamp lit).
## --scene=blast: dynamite and no fire (the game since #458): a stick in each of three buildings,
## 20 s for the rubble to come down and lie, then measured.
## --scene=calm|fire: just one; --scene=blaze: the fire left 45 s first, till the whole town
## burns; --scene=wall: a shotgun charge into the store's front from 3 m every half second while it
## measures (voxel damage, docs/DESTRUCTION_BRIEF.md step 2); --no-voxels: drawn holes instead.
## --clutter=N: the street with N times its kit props (tools/prop_clutter.gd: the copies in rows
## along the street; docs/briefs/props-scale.md). --no-prop-batch: kit props drawn each its own;
## --no-member-rest: members keep their mesh and shape nodes at rest (both the before).
## --no-perf-ring: without the bug report's frame-timing ring and its viewport measuring (PerfRing, #437).
## --folk=N: the street's townsfolk N times over, the copies standing two streets off
## (tools/folk_copies.gd; more-cores step 4b: far men ticking less often, `--people-bands=off` the before).
## --census-by: the census's particles, visible meshes and collision shapes by what owns them.
## --by-ticks: waits and measures in physics ticks, not frames (drawn, without --fixed-fps: the cap's
## before and after over the same game time, #435).
## --spikes=MS: each frame longer than that, with what each system took in it. "timed" is each system's own frame entries (Prof), the rest is
## the engine's (physics, culling, the scene tree) and anything not timed. Godot's process/physics time monitors read nonsense headless (the
## loop's not paced), so the frame is wall clock; draw calls and render CPU need --render.
## Untyped on purpose: -s scripts compile before autoloads exist.
##
## THE VALLEY (#865, the review's R4): `-- --world=valley` runs the valley instead, its scenes
## `day` (Main Street at two in the afternoon, you by the saloon's yard looking west down it), `night`
## (nine at night in saloon B's bar room, #1230: its bar and card table, the lamps lit), `gunfight`
## (the day's street, two crews of three shooting it out 20 to 40 m from you) and `blast` (the day's
## street, a stick in the saloon's front and one in the doctor's, measured from 3 s after), each
## after the valley's load; `chaos` (#1117, only by --scene=chaos, here or in the town): the gunfight,
## three sticks in the saloon, the store alight 15 s on (the town only: the valley has no fire), a line
## a second for --chaos-seconds=200 (the chaos playtest's slowdown, docs/reviews/2026-11-chaos-bench.md), (`load`: the bake, the scene, and the scene by part, ValleyWorld.load_ms).
## `brawl` (#2141, only by --scene=brawl): the night with `try brawl` on and a man in your hands throughout (`_brawl`).
## `rr_crowd` (#1538, only by --scene=rr_crowd): the hard case, the Railroad Saloon on its pad at night full: its
## cap's civilians in it (FrameBudget.room_caps, #1781; --townsfolk=60 for the old 60), you inside the upstairs back door (`_rr_crowd`).
## --townsfolk=N: N more townsfolk on Main Street (tools/valley/valley_townsfolk.gd), half near you
## and half far (--band=near|far: all in one band). --bodies: the collision bodies (Jolt's
## max_bodies counts them) by what owns them. tools/valley/bench_runs.py runs the counts and scenes
## one game at a time and writes the table.
## --frame-parts (#1323): the frame cut into physics scripts, the physics step, process scripts and the tail,
## the scripts that run each tick or frame by class, and what the untimed ones cost (switched off in turn).
## --phys-probe (#1323): the physics step by what's in it: each kind of body, the soft bodies, each kind
## out of the space in turn (spoils the run for anything after it).

var seconds := 30.0
var quick := false
var ablate := true
var render := false
var only := ""
var out_path := ""
var main: Node
var street: Node
var report := {}
var _voxel_tuning: Resource
## Print frames longer than this (ms) with what each system took in them (0 = off).
var spikes := 0.0
## --by-ticks: every wait and measure counted in physics ticks, not frames (a drawn run in real time,
## where the catch-up cap changes how many ticks a frame runs: the same game time either way, #435).
var by_ticks := false
## Each scene against config/frame_budget.tres (off with --no-budget, and with --quick).
var budget_report := true
## Leave out the render time read (viewport_get_measured_render_time_cpu makes a separate render
## thread wait for the main one every frame, so it hides what the thread gains): --no-render-time (--heads-ab too).
var render_time := true
## Times the street's kit props (1: as it is).
var clutter := 1
## Times the street's townsfolk (1: as it is).
var folk := 1
## --census-by: the census's particles, visible meshes and collision shapes counted by what owns
## them (the nearest scripted node up the tree: its class, or its script's file).
var census_by := false
## The valley's bench (#865): N more townsfolk, where they stand, the bodies census.
var townsfolk := 0
var band := "mix"
var folk_models := []
var folk_far_models := []
var folk_dress := false
var bodies := false
var valley := false
## --extra-bodies=N: N more static boxes at rest off the town (what more bodies cost Jolt, #865).
var extra_bodies := 0
## --scene=chaos (#1117): how long the timeline runs after the blast (game seconds).
var chaos_seconds := 200.0
var catch_up_guard := false
## --phys-probe (#1323): after a valley scene's budget, the physics engine's share again with each kind of
## body the men carry taken out of the physics in turn (their shapes disabled), and Jolt's monitors.
var phys_probe := false
## --frame-parts (#1323): the frame cut into physics scripts, step, process scripts and the tail.
var frame_parts := false
## --strangers (#2279): with `night`, three rough men ridden in, stood at the bar and leaning on the barkeep before it measures; =guns (#2286): their guns on the room.
## `--gate` (#2145): the scene measured in GATE_WINDOWS windows, the least of each row by this machine's speed
## against `FrameBudget.saloon_night_gate`; over, the bench exits 1.
var gate := false
var strangers := false
var strangers_guns := false
const GATE_WINDOWS := 3
var _gate_failed := false
## --parts-ab (#1471): after a valley scene's budget, the frame with the men's standing hitboxes parked
## (PartsSync) against moved with them every tick, in alternating blocks.
var parts_ab := false
## --sight-ab (#1482): after a valley scene's budget, the people's tick with the tier by sight on
## (PeopleTick.by_sight) against by distance alone, in alternating blocks.
var sight_ab := false
## --dead=N (#1486): before a valley scene's measure, the N men nearest you shot dead and down where they
## stand (a fight's end), and given --dead-wait=S (30) to lie still (a ragdoll on the valley's ground takes
## 6-30 s to settle enough for Jolt to sleep it: at 6 s half of ten were at rest, at 30 s nine).
var dead := 0
var dead_wait := 30.0
## --ab-blocks=N: each way's blocks in --rest-ab (8; at +56 the frame's noise wants 20 or more).
var ab_blocks := 8
## --rest-ab (#1486): after a valley scene's budget, the frame and the people's row with the men at rest
## ticking now and then (PeopleTick.rest_on) against every tick, in alternating blocks.
var rest_ab := false
## --flat-ab (sixty-people step 5): after a valley scene's budget, the skeletons' deform rigs and shoulder
## helpers worked out flat (HumanBody.flat_skeleton) and the looks' maths inline (Senses.flat_look) against
## as before, in alternating blocks (--ab-blocks); --threads-ab, Settings.people_threads (the first halves
## on the worker pool) against one thread.
var flat_ab := false
var threads_ab := false
## --rig-ab (step 5b, #1496): the deform rigs native (HumanBody.native_rig, the plugin's RigCore) against
## the flat GDScript; --rig-wide-ab, RigCore's maths across the worker pool (wide_from 1) against one thread.
var rig_ab := false
var rig_wide_ab := false
## --bones-ab (step 5c, #1505): the 17 bones set by RigCore (HumanBody.native_bones) against the loop in
## GDScript, the rig native both ways.
var bones_ab := false
## --pose-ab (step 5d, #1515): the joints of a man wholly on his library clip set by the plain path
## (HumanBody.flat_pose, `_pose_writes_lib`) against the general loop.
var pose_ab := false
## --checks-ab (#1538, the 60 in one room): an unhurt man's stand and muscle checks the quick way
## (Physiology.quick_checks) against building their names each time.
var checks_ab := false
## --props-ab (#1535): after a valley scene's budget, the frame with the kit and glass props resting (each
## woken by its event, one shared look four times a second) against each ticking, in alternating blocks.
var props_ab := false
## --sight-tree-ab (#1542, saloon B's fight): Sight's tree rebuilt on its own thread (`Sight.background`)
## against on the spot, in alternating blocks (--ab-blocks); each block moves 300 members of the building
## nearest you 1 mm (up, then back down the next) so that the next question rebuilds the tree, as a fight's
## broken and carved members do, and keeps the block's frame and its worst frame.
var sight_tree_ab := false
## --cap-ab (#1670, sixty-people step 12): the cap on men ticking full near you (PeopleTick.cap_on,
## `PeopleTickTuning.full_cap`) against no cap, in alternating blocks (--ab-blocks): people, the frame
## and its p99 and max each way, and how many ticked full and how many the cap dropped a band.
var cap_ab := false
## --cap-far-ab (#1694, sixty-people step 13): past the cap, the men you'd notice least every 4th tick
## (PeopleTick.cap_far_on) against step 12's cap (all every 2nd), in alternating blocks: as --cap-ab's,
## plus how many tick at 1, 2 and 4 and, for each frame of the four, the men ticked and people ms (the
## stagger's spread). --no-stagger: the 4th-frame men on their index (PeopleTick.cap_stagger off).
var cap_far_ab := false
## --cap-size-ab=N (#1735, sixty-people step 17): the cap's numbers as the game has them
## (`PeopleTickTuning.full_cap` and `cap_middle`, config/people_tick.tres) against both at N (step 12's 12),
## in alternating blocks: as --cap-ab's.
var cap_size_ab := 0
var no_stagger := false
## --strip=DIR (#1670, with --render under xvfb): before the measure, you turn slowly across the room
## (8 degrees in 24 frames, at the game's 60 ticks a second however slow the drawing; nothing is drawn
## before them: software takes ~40 s a frame of the valley), every frame saved to DIR/f_NN.png, and each
## man's `tick_every` a frame in DIR/ticks.json (1: full; 2: the cap's middle band; 4: far).
var strip_dir := ""
## --quiet-fingers-ab, --lean-pose-ab (sixty-people step 14, #1700): HumanBody's `quiet_fingers` (and
## the hidden drawn fingers of the men already made, told of their moves or not) and `lean_pose`, each
## alternated
## by `_switch_ab`, each frame's wall clock kept for the p99 and the max. --native-pose-ab (step 15, #1714):
## `native_pose`, the library men's pose native (PoseCore) or the script's. --native-look-ab (step 16, #1717):
## Senses' `native_look`, the look's maths native (LookCore) or the script's. --sparse-leans-ab (step 18,
## #1762): `sparse_leans`, a native man's leans summed from the keys there are or joint by joint.
var tick_abs: Array[String] = []
## --heads-ab=K[,K2...] (#1781, sixty-people step 19): the head count in one game, not run against run (the
## workspace's speed drifts ~10-15% between games: the player standing still read 2.07 and 2.37 ms). After a
## valley scene's budget, in blocks of 30 frames, K of the men the scene added (spread evenly through the
## list: upstairs and below alike) are taken out of the tree and put back after (as the roster's `_gone` and
## `_bring`: their ticks, rigs and bodies leave the world with them). The levels run 0, K, K2... then back,
## each round, so a drifting scene weighs on all alike. The whole frame, its p99 and max, and the people's
## row at each count (ms a frame here).
var heads_ab: Array[int] = []


func _initialize() -> void:
	if not NativeGuard.require(self):  # the plain stop (#1328)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seconds="):
			seconds = float(a.substr(10))
		elif a == "--quick":
			quick = true
			ablate = false
		elif a == "--no-ablate":
			ablate = false
		elif a == "--render":
			render = true
		elif a.begins_with("--scene="):
			only = a.substr(8)
		elif a in ["--strangers", "--strangers=guns"]:
			strangers = true
			strangers_guns = a.ends_with("=guns")
		elif a.begins_with("--out="):
			out_path = a.substr(6)
		elif a == "--no-budget":
			budget_report = false
		elif a == "--census-by":
			census_by = true
		elif a.begins_with("--townsfolk="):
			townsfolk = int(a.substr(12))
		elif a.begins_with("--band="):
			band = a.substr(7)
		elif a.begins_with("--folk-model="):
			# The townsfolk all made of these men instead (#889: one MetaHuman repeated), the far band
			# of --folk-far-model's (his lighter level), re-dressed with --folk-dress.
			folk_models = Array(a.substr(13).split(","))
		elif a.begins_with("--folk-far-model="):
			folk_far_models = Array(a.substr(17).split(","))
		elif a == "--folk-dress":
			folk_dress = true
		elif a == "--bodies":
			bodies = true
		elif a.begins_with("--extra-bodies="):
			extra_bodies = int(a.substr(15))
		elif a == "--world=valley":
			valley = true
		elif a == "--no-render-time":
			render_time = false
		elif a.begins_with("--clutter="):
			clutter = int(a.substr(10))
		elif a.begins_with("--folk="):
			folk = int(a.substr(7))
		elif a == "--no-prop-batch":
			pass  # PropBatch reads it itself
		elif a == "--no-perf-ring":
			pass  # BugRecorder reads it itself: no frame-timing ring (PerfRing), no viewport measuring
		elif a == "--by-ticks":
			by_ticks = true
		elif a.begins_with("--catch-up="):
			# Physics ticks a frame may run to catch up (the bridge's 40, project.godot's 2).
			Engine.max_physics_steps_per_frame = int(a.substr(11))
		elif a == "--gate":
			gate = true
		elif a == "--frame-parts":
			frame_parts = true
		elif a == "--phys-probe":
			phys_probe = true
		elif a == "--parts-ab":
			parts_ab = true
		elif a == "--sight-ab":
			sight_ab = true
		elif a == "--rest-ab":
			rest_ab = true
		elif a == "--flat-ab":
			flat_ab = true
		elif a == "--rig-ab":
			rig_ab = true
		elif a == "--pose-ab":
			pose_ab = true
		elif a == "--sight-tree-ab":
			sight_tree_ab = true
		elif a.begins_with("--strip="):
			strip_dir = a.substr(8)
			RenderingServer.render_loop_enabled = false  # (drawn only in the strip)
		elif a == "--cap-ab":
			cap_ab = true
		elif a.begins_with("--cap-size-ab="):
			cap_size_ab = int(a.get_slice("=", 1))
		elif a == "--cap-far-ab":
			cap_far_ab = true
		elif a == "--no-stagger":
			no_stagger = true
		elif a == "--checks-ab":
			checks_ab = true
		elif a == "--bones-ab":
			bones_ab = true
		elif a == "--rig-wide-ab":
			rig_wide_ab = true
		elif a == "--threads-ab":
			threads_ab = true
		elif a == "--quiet-fingers-ab":
			tick_abs.append("quiet_fingers")
		elif a == "--lean-pose-ab":
			tick_abs.append("lean_pose")
		elif a == "--native-pose-ab":
			tick_abs.append("native_pose")
		elif a == "--native-look-ab":
			tick_abs.append("native_look")
		elif a == "--sparse-leans-ab":
			tick_abs.append("sparse_leans")
		elif a.begins_with("--heads-ab="):
			for k in a.substr(11).split(","):
				heads_ab.append(int(k))
		elif a.begins_with("--dead="):
			dead = int(a.substr(7))
		elif a.begins_with("--ab-blocks="):
			ab_blocks = int(a.substr(12))
		elif a.begins_with("--dead-wait="):
			dead_wait = float(a.substr(12))
		elif a == "--props-ab":
			props_ab = true
		elif a.begins_with("--stand-in="):
			# (#1940) kit props built from another kit file in their place, the same id kept (every
			# chair ChatGPT's): `--stand-in=chair:saloon_chair_v2,card_table:saloon_table_v3`.
			var si: Dictionary = load("res://src/props/prop_kit.gd").get(&"stand_ins")
			for pair in a.substr(11).split(","):
				si[StringName(pair.get_slice(":", 0))] = StringName(pair.get_slice(":", 1))
		elif a == "--catch-up-guard":
			# The bridge's limit (CatchUp): it follows what a tick costs.
			catch_up_guard = true
		elif a.begins_with("--chaos-seconds="):
			chaos_seconds = float(a.substr(16))
		elif a.begins_with("--spikes="):
			spikes = float(a.substr(9))
		elif a.begins_with("--day-at="):
			var xz := a.substr(9).split(",")
			day_at = Vector3(float(xz[0]), 0.0, float(xz[1]))
		elif a.begins_with("--hour="):
			# The hour the street starts at (the day cycle's 17:00 otherwise): 23 for the lamps lit.
			(load("res://config/day_cycle.tres") as DayCycleConfig).start_hour = float(a.substr(7))
		elif a == "--no-smoke":
			# Fire's smoke as the old particles, no SmokeField (the cost of the smoke).
			(load("res://config/fire.tres") as FireTuning).smoke_fields = 0
		elif a == "--no-voxels":
			# Before voxel damage: holes drawn by the shader (as without the plugin).
			_voxel_tuning = load("res://config/voxel_damage.tres")  # kept: the members load the same
			_voxel_tuning.set(&"enabled", false)
	if quick:
		seconds = minf(seconds, 8.0)
		budget_report = false
	_run.call_deferred()


func _frames(n: int) -> void:
	if by_ticks:
		var t0 := Engine.get_physics_frames()
		while Engine.get_physics_frames() - t0 < n:
			await process_frame
		return
	for i in n:
		await process_frame


## Frame times (ms) over `n` frames, wall clock, plus the monitors averaged.
func _measure(n: int) -> Dictionary:
	var times := PackedFloat32Array()
	var mon := {"render_cpu_ms": 0.0, "render_gpu_ms": 0.0, "draw_calls": 0.0, "objects_in_frame": 0.0, "primitives": 0.0,
			"process_ms": 0.0, "physics_ms": 0.0, "ticks": 0.0}
	# The frame's own process and physics, from the bug report's ring (#435; Godot's monitors are a
	# second's worst frame and worst tick): none with --no-perf-ring.
	var rec = main.get_node_or_null(^"BugRecorder") if main else null
	var ring = rec.perf if rec and rec.perf_on else null
	var ticks0 := Engine.get_physics_frames()
	var vp: Viewport = main.get_node_or_null(^"GameViewport") if main else null
	var vp_rid: RID = vp.get_viewport_rid() if vp and render_time else RID()
	if vp_rid.is_valid():
		RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var prof = load("res://src/debug/prof.gd")
	prof.on = true
	await process_frame
	prof.roll()
	var last := Time.get_ticks_usec()
	var before := {}
	ticks0 = Engine.get_physics_frames()
	var i := 0
	while (Engine.get_physics_frames() - ticks0 < n) if by_ticks else i < n:
		await process_frame
		var now := Time.get_ticks_usec()
		# Never rolled while it measures: the systems are the whole run's mean (with the default
		# second, they were only the last second's).
		prof.tally()
		times.append((now - last) / 1000.0)
		if spikes > 0.0:
			# What each system took in this frame, for frames over the limit.
			var sums: Dictionary = prof._sum.duplicate()
			if (now - last) / 1000.0 > spikes:
				var parts := []
				for k in sums:
					var d: float = (float(sums[k]) - float(before.get(k, 0))) / 1000.0
					if d > 0.5:
						parts.append("%s %.1f" % [k, d])
				print("   spike: frame %d %.1f ms: %s" % [i, (now - last) / 1000.0, ", ".join(parts)])
			before = sums
		i += 1
		mon.draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME) / n
		mon.objects_in_frame += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME) / n
		mon.primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / n
		# The main thread's own work (headless the loop isn't paced: one tick a frame).
		if ring:
			var row: Dictionary = ring.last_frame()
			mon.process_ms += float(row.get("process_ms", 0.0)) / n
			mon.physics_ms += float(row.get("physics_ms", 0.0)) / n
		if vp_rid.is_valid():
			mon.render_cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) / n
			mon.render_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid) / n
		# The next frame from here: this loop's own bookkeeping (~0.4 ms here) isn't the game's (#2145).
		last = Time.get_ticks_usec()
	if by_ticks:  # the sums above were over n; there were i frames
		for k in mon:
			mon[k] *= float(n) / maxf(i, 1)
	mon.ticks = float(Engine.get_physics_frames() - ticks0) / maxf(i, 1)  # physics ticks a frame (the catch-up, #435)
	mon["frames_measured"] = i
	# Memory after the run (#889): the engine's static memory and, drawn, the video memory.
	mon["static_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	mon["video_mb"] = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	mon["texture_mb"] = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	var sorted := times.duplicate()
	sorted.sort()
	var avg := 0.0
	for t in times:
		avg += t / times.size()
	prof.roll()
	prof.on = false
	var out := {"systems_ms": prof.per_frame.duplicate(), "avg_ms": avg, "p99_ms": sorted[int(sorted.size() * 0.99) - 1] if sorted.size() > 1 else avg,
			"max_ms": sorted[sorted.size() - 1]}
	out.merge(mon)
	return out


func _census() -> Dictionary:
	var c := {}
	var count := func(key: String) -> void: c[key] = int(c.get(key, 0)) + 1
	var by := {}
	var count_by := func(key: String, n: Node) -> void:
		if not census_by:
			return
		var o := n.get_parent()
		while o and o.get_script() == null:
			o = o.get_parent()
		var s: Script = o.get_script() if o else null
		var who := "none" if s == null else (String(s.get_global_name()) if s.get_global_name() != &"" else s.resource_path.get_file())
		if not by.has(key):
			by[key] = {}
		by[key][who] = int(by[key].get(who, 0)) + 1
	var on_body := func(key: String, n: Node) -> void:
		# A mesh or shape on a loose body: whether that's asleep, awake or frozen, and its group.
		var p := n.get_parent()
		if not census_by or not p is RigidBody3D:
			return
		var rb := p as RigidBody3D
		var g := "rubble" if rb.is_in_group(&"rubble") else ("glass_shards" if rb.is_in_group(&"glass_shards") else ("wood_chips" if rb.is_in_group(&"wood_chips") else "other"))
		var st := "frozen" if rb.freeze else ("asleep" if rb.sleeping else "awake")
		if rb.has_meta(&"resting_in"):
			st += ", in a cell"  # (RubbleRest: its shapes or its own meshes not off it yet)
		by.get_or_add(key + "_on_bodies", {})[g + " " + st] = int(by.get(key + "_on_bodies", {}).get(g + " " + st, 0)) + 1
	for n in street.find_children("*", "", true, false):
		if n is MeshInstance3D:
			count.call("meshes")
			if (n as MeshInstance3D).is_visible_in_tree():
				count.call("meshes_visible")
				count_by.call("meshes_visible", n)
				on_body.call("meshes_visible", n)
		elif n is MultiMeshInstance3D:
			count.call("multimeshes")
		elif n is GPUParticles3D or n is CPUParticles3D:
			count.call("particles")
			count_by.call("particles", n)
		elif n is Light3D:
			count.call("lights")
		if n is RigidBody3D:
			count.call("rigid_bodies")
			if not (n as RigidBody3D).sleeping and not (n as RigidBody3D).freeze:
				count.call("rigid_awake")
				if census_by:
					# What's still moving (it can't rest in a cell: RubbleRest, #459), by its group.
					var g := "rubble" if n.is_in_group(&"rubble") else ("glass_shards" if n.is_in_group(&"glass_shards") else n.get_class())
					by.get_or_add("rigid_awake", {})[g] = int(by.get("rigid_awake", {}).get(g, 0)) + 1
		elif n is StaticBody3D:
			count.call("static_bodies")
		elif n is AnimatableBody3D:
			count.call("animatable_bodies")
		if n is CollisionShape3D:
			count.call("collision_shapes")
			count_by.call("collision_shapes", n)
			on_body.call("collision_shapes", n)
		if n.get_script() != null:
			var g: String = (n.get_script() as Script).get_global_name()
			if g in ["StructureMember", "HumanBody", "Structure", "FireFX", "GunSmoke", "BloodJet"]:
				count.call(g)
	# The shader instance-variable buffer (#1260): every instance in the world, hidden ones too.
	var iu = InstanceUniforms.census(street.get_tree().root)
	c["iu_instances"] = iu.instances
	c["iu_slots"] = iu.slots
	c["iu_by"] = iu.by
	if census_by:
		c["by"] = by
		var rest := street.get_node_or_null(^"RubbleRest")
		if rest:
			c["rubble_rest"] = {"pieces": rest.piece_count(), "meshes": rest.mesh_count(), "waiting": rest._waiting.size(), "refused": rest.refused, "counts": rest.counts, "state": rest.state()}
	c["nodes"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	c["objects"] = Performance.get_monitor(Performance.OBJECT_COUNT)
	c["physics_active"] = Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)
	c["physics_pairs"] = Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)
	return c


## The systems, by the nodes that run them; each is switched off (or hidden) for a stretch.
func _groups() -> Array:
	var by_class := func(names: Array, mode := "process") -> Array:
		var out := []
		for n in root.find_children("*", "", true, false):
			var s = n.get_script()
			if s != null and (s as Script).get_global_name() in names:
				out.append(n)
		return out
	var g := [
		["HumanBody (physiology, pose)", by_class.call(["HumanBody"]), "physics"],
		["HumanBody (skeleton, pieces)", by_class.call(["HumanBody"]), "process"],
		["Senses", by_class.call(["Senses"]), "physics"],
		["OutlawBrain + Crew", by_class.call(["OutlawBrain"]), "physics"],
		["CivilianBrain", by_class.call(["CivilianBrain"]), "physics"],
		["Structure.settle + analysis", by_class.call(["Structure", "FalseFrontBuilding", "SaloonBuilding", "Boardwalk", "TargetBoard", "RangeCover", "HitchingRail", "WaterTrough"]), "physics"],
		["FireSystem", by_class.call(["FireSystem"]), "physics"],
		["Ballistics", by_class.call(["Ballistics"]), "physics"],
		["DayCycle", by_class.call(["DayCycle"]), "both"],
		["OilLamp", by_class.call(["OilLamp"]), "process"],
		["GunSmoke", by_class.call(["GunSmoke"]), "process"],
		["BloodJet", by_class.call(["BloodJet"]), "physics"],
		["DynamiteStick", by_class.call(["DynamiteStick"]), "physics"],
		["Player (+wounds, composure, deeds, guns)", by_class.call(["Player", "PlayerWounds", "PlayerComposure", "PlayerDeeds", "RevolverViewmodel", "ShotgunViewmodel", "Winchester73Viewmodel", "DynamiteViewmodel"]), "both"],
		["TownLife", by_class.call(["TownLife"]), "process"],
		["Debug overlay/traces/spawns", by_class.call(["DebugOverlay", "BulletTraces", "DebugSpawns", "OutlawSpawner", "DebugBreaker"]), "process"],
		["Art: Backdrop, DepthMosaic", by_class.call(["Backdrop", "DepthMosaic"]), "process"],
	]
	if valley:
		g.append_array([
			["FaceLife (blinks, breath, mouth)", by_class.call(["FaceLife"]), "physics"],
			["FaceGaze (eyes)", by_class.call(["FaceGaze"]), "process"],
			["FaceSpeech", by_class.call(["FaceSpeech"]), "both"],
			["ValleyFolk (the clock, talk)", by_class.call(["ValleyFolk"]), "process"],
			["CardGame", by_class.call(["CardGame"]), "both"],
			["RoomLight", by_class.call(["RoomLight"]), "both"],
			["ValleyGround (levels)", by_class.call(["ValleyGround", "Ground"]), "both"],
			["ValleyRailway (the train)", by_class.call(["ValleyRailway"]), "both"],
		])
	if render:
		g.append(["(hidden) people", by_class.call(["HumanBody"]), "hide"])
		g.append(["(hidden) structures", by_class.call(["Structure", "FalseFrontBuilding", "SaloonBuilding", "Boardwalk", "TargetBoard", "RangeCover", "HitchingRail", "WaterTrough"]), "hide"])
		g.append(["(hidden) dressing", by_class.call(["StreetDressing", "StreetScenery"]), "hide"])
	return g


func _switch(nodes: Array, mode: String, on: bool) -> void:
	for n in nodes:
		if not is_instance_valid(n):
			continue
		if mode == "process" or mode == "both":
			n.set_process(on)
		if mode == "physics" or mode == "both":
			n.set_physics_process(on)
		if mode == "hide" and n is Node3D:
			n.visible = on


func _ablate(scene_name: String, base: Dictionary) -> Array:
	var rows := []
	var n := int(5.0 * 60.0)
	for grp in _groups():
		var nodes: Array = grp[1]
		if nodes.is_empty():
			continue
		_switch(nodes, grp[2], false)
		await _frames(10)
		var m: Dictionary = await _measure(n)
		_switch(nodes, grp[2], true)
		await _frames(10)
		# Measured against a fresh baseline each time (the scene keeps changing as it plays).
		var b: Dictionary = await _measure(n)
		rows.append({"system": grp[0], "nodes": nodes.size(), "saves_ms": b.avg_ms - m.avg_ms,
				"render_cpu_ms": b.render_cpu_ms - m.render_cpu_ms, "draw_calls": b.draw_calls - m.draw_calls})
	rows.sort_custom(func(a, b) -> bool: return a.saves_ms > b.saves_ms)
	return rows


func _run() -> void:
	if valley:
		await _run_valley()
		return
	root.get_node(^"Settings").autosave = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	street = main.find_child("TestStreet", true, false)
	var player = street.get_node(^"Player")
	player.input_enabled = false
	var town = street.get_node(^"TownLife")
	town.bring_gang()
	# Stand in the street looking down it, at the saloon and the store.
	player.global_position = Vector3(11.0, 0.0, -9.0)
	player.rotation = Vector3(0, deg_to_rad(121.0), 0)
	await _frames(120)
	if clutter > 1:
		await physics_frame  # (it finds each one's floor: World.space's rule)
		var made: Array = load("res://tools/prop_clutter.gd").lay(street, clutter)
		print("clutter: %d more kit props" % made.size())
		await _frames(120)
	if folk > 1:
		await physics_frame  # (it finds each one's ground: World.space's rule)
		var copies: Array = load("res://tools/folk_copies.gd").lay(street, folk)
		print("folk: %d more townsfolk, two streets off" % copies.size())
		await _frames(120)
	var scenes := []
	if only == "" or only == "calm":
		scenes.append("calm")
	if only == "" or only == "fire":
		scenes.append("fire")
	if only == "blaze":
		scenes.append("blaze")
	if only == "wall":
		scenes.append("wall")
	if only == "blast":
		scenes.append("blast")
	if only == "chaos":
		var c: Dictionary = await _town_chaos(player)
		report["chaos"] = c
		scenes = []
	for s in scenes:
		if s == "fire":
			_set_off_dynamite_and_fires()
			await _frames(180)
		elif s == "blast":
			_set_off_dynamite()
			await _frames(60 * 20)
		elif s == "blaze":
			# The fire left to spread till the whole town's alight.
			_set_off_dynamite_and_fires()
			await _frames(60 * 45)
		var frames := int(seconds * 60.0)
		if s == "wall":
			process_frame.connect(_shoot_the_wall)
		var m: Dictionary = await _measure(frames)
		if s == "wall":
			process_frame.disconnect(_shoot_the_wall)
			m["charges"] = _charges
		var entry := {"frames": m, "census": _census()}
		if budget_report:
			entry["budget"] = await _budget(m)
		if phys_probe:
			entry["phys_probe"] = await _phys_probe()
		if ablate:
			entry["systems"] = await _ablate(s, m)
		report[s] = entry
		_print(s, entry)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(report, "  "))
	quit()


var _wall_frame := 0
var _charges := 0
var _wall_rng := RandomNumberGenerator.new()


## Every 30 frames a shotgun charge from 3 m into one of the store's front boards (in turn, low to
## high), as the player's gun fires it.
func _shoot_the_wall() -> void:
	_wall_frame += 1
	if _wall_frame % 30 != 1:
		return
	var store = null
	for b in street.get_children():
		if b.get(&"structure_id") == &"store":
			store = b
	var boards: Array = store.get_members().filter(func(m) -> bool:
			return String(m.member_id).contains("front") and m.kind == &"board" and not m.broken)
	if boards.is_empty():
		return
	var m = boards[(_charges * 7) % boards.size()]
	var thin := 0
	for i in 3:
		if m.size[i] < m.size[thin]:
			thin = i
	var n: Vector3 = m.global_basis[thin].normalized()
	var player = street.get_node(^"Player")
	if n.dot(player.global_position - m.global_position) < 0.0:
		n = -n
	var gun: Resource = load("res://config/shotgun.tres")
	_wall_rng.seed = 40 + _charges
	var at: Vector3 = m.global_position + n * 3.0
	var none: Array[RID] = []
	root.get_tree().get_first_node_in_group(&"ballistics").fire_charge(at, -n, gun.pellets, deg_to_rad(gun.pattern_degrees),
			gun.muzzle_velocity, gun.pellet_mass, gun.pellet_diameter, none, _wall_rng, gun.blast_joules, gun.blast_reach)
	_charges += 1


## Two sticks against the store's front, a third at the saloon's; the store, the saloon and one
## more building set alight; a few rounds fired (brass on the ground).
## A stick in each of the first three buildings, where `_set_off_dynamite_and_fires` puts its two,
## and nothing lit (#459: fire is out of play).
func _set_off_dynamite() -> void:
	var blast = load("res://src/blast/blast.gd")
	var done := 0
	for b in street.get_children():
		var sname: String = (b.get_script() as Script).get_global_name() if b.get_script() else ""
		if sname not in ["FalseFrontBuilding", "SaloonBuilding"]:
			continue
		var members: Array = b.find_children("*", "StructureMember", true, false)
		if members.is_empty():
			continue
		blast.detonate(street, (members[members.size() / 3] as Node3D).global_position + Vector3(0, 0.3, 0), 0.2)
		done += 1
		if done >= 3:
			break


func _set_off_dynamite_and_fires() -> void:
	var blast = load("res://src/blast/blast.gd")
	var fire = street.find_child("FireSystem", true, false)
	var lit := 0
	for b in street.get_children():
		var sname: String = (b.get_script() as Script).get_global_name() if b.get_script() else ""
		if sname not in ["FalseFrontBuilding", "SaloonBuilding"]:
			continue
		var members: Array = b.find_children("*", "StructureMember", true, false)
		if members.is_empty():
			continue
		var m = members[members.size() / 3]
		if lit < 2:
			blast.detonate(street, (m as Node3D).global_position + Vector3(0, 0.3, 0), 0.2)
		for k in 4:
			fire.ignite(members[(members.size() * (k + 1)) / 7])
		lit += 1
		if lit >= 3:
			break
	var gun = street.get_node(^"Player").revolver()
	if gun:
		gun.needs_captured_mouse = false
		gun.take_out()
		for k in 3:
			gun.state.busy = 0.0
			gun.state.cock()
			gun.state.busy = 0.0
			gun.pull_trigger()


## The physics engine's share of the frame (not a script timer): the physics server's step timed where it
## runs, with the server running less paused, in alternating blocks (_step_gap; #1323: the old way, the
## whole frame 3 s paused against 3 s running, read ±1 ms with 25 men in and its error went to "else").
func _physics_engine_ms() -> float:
	var g: Dictionary = await _step_gap()
	return maxf(g.step, 0.0)


## The scene's frame in the budget's parts, scaled to Sean's core (FrameBudget.clock_scale).
func _budget(m: Dictionary) -> Dictionary:
	var fb = load("res://config/frame_budget.tres")
	var physics: float = await _physics_engine_ms()
	var parts := {}
	var timed := 0.0
	for k in m.systems_ms:
		var p: StringName = fb.part_of(k)
		if p == &"":
			continue  # a count (lines asked, men ticked), not a time
		parts[p] = float(parts.get(p, 0.0)) + float(m.systems_ms[k])
		timed += float(m.systems_ms[k])
	parts[&"physics"] = physics
	# What no timer covers: the engine's own work between our scripts (the scene tree, culling) is `engine`
	# (#2159), the rest, our untimed scripts, "else"; headless there's no render: the simulation alone.
	var render_cpu: float = m.get("render_cpu_ms", 0.0)
	parts[&"render_cpu"] = render_cpu
	var rest: float = m.avg_ms - timed - physics - (render_cpu if render else 0.0)
	var fp: Dictionary = await _frame_parts(180, false)
	var engine: float = fb.engine_ms(fp.step + fp.tail, physics, render_cpu if render else 0.0, fp.timed, rest)
	parts[&"engine"] = engine
	parts[&"else"] = float(parts.get(&"else", 0.0)) + maxf(rest, 0.0) - engine
	var out := {}
	for p in fb.budgets.keys() + fb.shown:
		out[p] = float(parts.get(p, 0.0)) * fb.clock_scale
	out[&"else_engine"] = out[&"else"] + out[&"engine"]
	out[&"total"] = m.avg_ms * fb.clock_scale
	return out


## The people and "else" (with the engine's) rows held where #2145 left them: the least of a few windows (`first` and
## GATE_WINDOWS - 1 more), by this machine's speed (`FrameBudget.gate_scale`). The nightly takes the least of two runners.
func _gate(first: Dictionary) -> Dictionary:
	var fb = load("res://config/frame_budget.tres")
	var least := {}
	var b := first
	for w in GATE_WINDOWS:
		if w > 0:
			b = await _budget(await _measure(int(seconds * 60.0)))
		for p in fb.saloon_night_gate:
			least[p] = minf(float(least.get(p, INF)), float(b[p]))
	# This machine's speed by the rays probe, from where the bench stands in the room (#2228: the script probe
	# called a fast runner 1.9x a slow one whose people row was 1.25x, and the gate followed the runner).
	var who := root.get_tree().get_first_node_in_group(&"player") as Node3D
	var rays := FrameBudget.probe_rays_us(who.get_world_3d().direct_space_state, who.global_position + Vector3.UP) if who != null else -1.0
	var k: float = fb.gate_scale(rays)
	print("   gate probes: rays %.0f us (1.0 at %.0f), script %.0f us" % [rays, fb.rays_ref_us, FrameBudget.probe_us()])
	var out := {}
	for p in fb.saloon_night_gate:
		var most: float = fb.saloon_night_gate[p]
		out[p] = float(least[p]) * k
		var over: bool = out[p] > most
		_gate_failed = _gate_failed or over
		print("   gate: %s %.2f of %.2f ms (least of %d windows; %.2f before this machine's speed, x%.2f)%s" % [
				p, out[p], most, GATE_WINDOWS, least[p], k, " OVER" if over else ""])
	return out


func _print_budget(b: Dictionary) -> void:
	var fb = load("res://config/frame_budget.tres")
	var bits := []
	for p in fb.budgets:
		var over: bool = float(b[p]) > float(fb.budgets[p])
		bits.append("%s %.2f/%.1f%s" % [p, b[p], fb.budgets[p], " OVER" if over else ""])
	for p in fb.shown:
		bits.append("%s %.2f (no limit)" % [p, b[p]])
	bits.append("total %.2f/%.1f%s" % [b.total, fb.total, " OVER" if b.total > fb.total else ""])
	print("   budget (ms at 3.25 GHz%s): %s" % ["" if render else ", no render", "  ".join(bits)])


## The valley's memory after its load against the budget (#1259): Godot's static memory, peak and
## current RSS, the structures' members and what they come to a member.
func _memory_report(as_key := "memory") -> void:
	var fb = load("res://config/frame_budget.tres")
	var hwm := 0.0
	var now := 0.0
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f and not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("VmHWM:"):
			hwm = float(line.split(":")[1].strip_edges().split(" ")[0]) / 1024.0
		elif line.begins_with("VmRSS:"):
			now = float(line.split(":")[1].strip_edges().split(" ")[0]) / 1024.0
	var members := 0
	var biggest := {}
	for st in root.get_tree().get_nodes_in_group(&"structures"):
		var n: int = st.member_count()
		members += n
		if n > 2000:
			biggest[String(st.name)] = n
	var static_mb := OS.get_static_memory_usage() / 1048576.0
	report[as_key] = {"static_mb": static_mb, "peak_rss_mb": hwm, "rss_mb": now, "members": members, "big": biggest}
	print("   " + as_key + ": static %.0f MB, RSS %.0f MB, peak RSS %.0f MB; %d members in structures (over 2,000: %s)" % [
			static_mb, now, hwm, members, JSON.stringify(biggest)])
	print("   " + as_key + " budget: peak RSS %.0f/%.0f MB%s" % [hwm, fb.valley_peak_mb, " OVER" if hwm > fb.valley_peak_mb else ""])


func _print(s: String, e: Dictionary) -> void:
	var f: Dictionary = e.frames
	if f.has("charges"):
		print("\n   %d charges into the store's front" % f.charges)
	print("\n== %s: avg %.2f ms (%.0f fps), p99 %.2f ms, max %.1f ms; render cpu %.2f ms, draw calls %.0f, objects in frame %.0f" % [
			s, f.avg_ms, 1000.0 / maxf(f.avg_ms, 0.001), f.p99_ms, f.max_ms, f.render_cpu_ms, f.draw_calls, f.objects_in_frame])
	if render or by_ticks:
		print("   main thread: process %.2f ms, physics %.2f ms a frame (%.2f ticks, %d frames)" % [f.get("process_ms", 0.0), f.get("physics_ms", 0.0), f.get("ticks", 0.0), int(f.get("frames_measured", 0))])
	print("   census: %s" % JSON.stringify(e.census))
	if e.has("budget"):
		_print_budget(e.budget)
	var sys: Dictionary = f.systems_ms
	var keys := sys.keys()
	keys.sort_custom(func(a, b) -> bool: return sys[a] > sys[b])
	print("   timed (ms a frame): %s" % "  ".join(keys.map(func(k) -> String: return "%s %.2f" % [k, sys[k]])))
	if e.has("systems"):
		for r in e.systems:
			print("   %-42s %4d nodes  saves %6.2f ms  (render cpu %5.2f, draws %5.0f)" % [
					r.system, r.nodes, r.saves_ms, r.render_cpu_ms, r.draw_calls])



# --- The valley (#865) ----------------------------------------------------------------------------

## Where you stand by day: Main Street by the saloon's yard, looking west down the street (the
## saloon, the store's row, the crossroads); at night: in saloon B's bar room (the folk's room place).
const DAY_AT := Vector3(40.0, 0.0, 2.0)
## --day-at=X,Z (#2081): the valley's day scene stood elsewhere on Main Street, heading as DAY_HEADING (west):
## 78,2 before the doctor's, the hotel and saloon B both in view down the street.
var day_at := DAY_AT
const DAY_HEADING := 270.0
const NIGHT_AT := Vector3(29.2, 0.0, -8.0)
const NIGHT_HEADING := 355.0
## `--scene=road` (art's, #891: the land's scatter): the East Road by the sheriff's opening site,
## looking up it to the east-north-east, at two in the afternoon. Only when asked for.
const ROAD_AT := Vector3(450.0, 0.0, 95.0)
const ROAD_HEADING := 68.0


## `--scene=west_fire` (#2166, only when asked for): on the crossroads looking west down Main Street, every lot
## west of you alight, both sides (tools/fire_sites.gd). Then the same with the fire's look off: what it costs.
const WEST_FIRE_AT := Vector3(2.0, 0.0, 2.0)


## The look of all that fire, best of three turns each: what the frame and the render cost with it and without.
func _west_fire_cost(first: Dictionary) -> Dictionary:
	var look = street.get_tree().get_first_node_in_group(&"fire_look")
	var on := [first]
	var off := []
	for i in 2:
		_show_fire_look(look, false)
		await _frames(30)
		off.append(await _measure(int(seconds * 30.0)))
		_show_fire_look(look, true)
		await _frames(30)
		on.append(await _measure(int(seconds * 30.0)))
	var out := {"census": look.census()}
	for k: String in ["avg_ms", "render_cpu_ms", "render_gpu_ms", "draw_calls"]:
		if not first.has(k):
			continue
		var a: float = on.map(func(m: Dictionary) -> float: return float(m[k])).min()
		var b: float = off.map(func(m: Dictionary) -> float: return float(m[k])).min()
		out[k] = {"with": snappedf(a, 0.01), "without": snappedf(b, 0.01), "the_fire": snappedf(a - b, 0.01)}
	out["fire_look_ms"] = on.map(func(m: Dictionary) -> float: return float(m.systems_ms.get("fire_look", 0.0))).min()
	print("west_fire (best of 3 with, 2 without): %s" % JSON.stringify(out))
	return {"west_fire": out}


func _show_fire_look(look: Node3D, on: bool) -> void:
	look.set_process(on)
	for n in look.get_children():
		if n is MultiMeshInstance3D:
			n.layers = 1 if on else 0
		elif n is Light3D and not on:
			n.visible = false


func _run_valley() -> void:
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	var t0 := Time.get_ticks_usec()
	load("res://src/world/valley_terrain.gd").main()
	var t1 := Time.get_ticks_usec()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var t2 := Time.get_ticks_usec()
	await _frames(3)
	var t3 := Time.get_ticks_usec()
	street = main.find_child("Valley", true, false)
	var folk = street.get("folk")
	report["load"] = {"bake_ms": (t1 - t0) / 1000.0, "scene_ms": (t2 - t1) / 1000.0, "first_frames_ms": (t3 - t2) / 1000.0,
			"parts_ms": street.get("load_ms"), "folk_ms": folk.build_ms if folk else {}}
	print("load: bake %.0f ms, scene %.0f ms, first 3 frames %.0f ms; parts %s; folk %s" % [
			report.load.bake_ms, report.load.scene_ms, report.load.first_frames_ms, JSON.stringify(report.load.parts_ms), JSON.stringify(report.load.folk_ms)])
	var player = street.get_node(^"Player")
	player.input_enabled = false
	if extra_bodies > 0:
		_add_extra_bodies(extra_bodies)
		await _frames(3)
	var clock = street.get_node_or_null(^"DayCycle")
	var scenes := ["day", "night", "gunfight", "blast"] if only == "" else [only]
	if only == "load":
		scenes = []
	for s: String in scenes:
		var night := s == "night" or s == "rr_crowd" or s == "brawl"
		var at: Vector3 = NIGHT_AT if night else (ROAD_AT if s == "road" else (WEST_FIRE_AT if s == "west_fire" else day_at))
		_stand(player, at, NIGHT_HEADING if night else (ROAD_HEADING if s == "road" else DAY_HEADING))
		if clock:
			clock.set_time(21.0 if night else 14.0)
		if folk:
			folk._look = 0.0  # (the folk read the clock now, not in half a second)
		if (s == "night" or s == "brawl") and folk and folk.room_place() != &"":
			# In saloon B's bar room by its bar, looking at the card table (#1230: the night moved in).
			var ra: Vector3 = folk.places.at(folk.room_place())
			player.global_position = ra + Vector3.UP * 0.1
			var to: Vector3 = folk.props.table.global_position - ra
			player.rotation.y = atan2(-to.x, -to.z)
		await _frames(60)
		var made: Array = []
		var lay_ms := 0.0
		if s == "rr_crowd":
			var tl := Time.get_ticks_usec()
			made = await _rr_crowd(player, townsfolk if townsfolk > 0 else rr_crowd_default())
			lay_ms = (Time.get_ticks_usec() - tl) / 1000.0
		elif townsfolk > 0:
			await physics_frame
			var vt = load("res://tools/valley/valley_townsfolk.gd")
			vt.models = folk_models
			vt.far_models = folk_far_models
			vt.dress = folk_dress
			var tl := Time.get_ticks_usec()
			made = vt.lay(street, townsfolk, player.global_position,
					band, Vector3(NIGHT_AT.x, 0.0, NIGHT_AT.z) if night else Vector3.INF)
			lay_ms = (Time.get_ticks_usec() - tl) / 1000.0
		if s == "west_fire":
			var lit: Array = load("res://tools/fire_sites.gd").light(street, "street")
			print("west_fire: %d members alight on the lots west of the crossroads" % lit.size())
		await _frames(120)
		if strangers and s == "night":
			await _strangers(folk)
		if strip_dir != "":
			await _strip(player, made)
		var extra := {}
		if s == "gunfight":
			extra = await _gunfight(player)
		elif s == "brawl":
			extra = await _brawl(player)
		elif s == "blast":
			await physics_frame  # (a blast asks the world: in the physics frame)
			extra = _valley_blast()
			await _frames(180)
		if dead > 0 and s != "chaos":
			extra["dead"] = await _kill_nearest(player, dead)
		elif s == "chaos":
			# Its own measure: the timeline through the spike. No budget or ablation after it.
			extra = await _valley_chaos(player)
			report[s] = extra
			continue
		var m: Dictionary = await _measure(int(seconds * 60.0))
		if s == "brawl":
			extra.merge(_brawl_end(player), true)
		if s == "west_fire":
			extra.merge(await _west_fire_cost(m), true)
		var entry := {"frames": m, "census": _census(), "people": _people_census(player)}
		entry.people["townsfolk_added"] = made.size()
		entry.people["townsfolk_lay_ms"] = lay_ms
		entry.merge(extra)
		if bodies:
			entry["bodies"] = _bodies_census()
		if budget_report:
			entry["budget"] = await _budget(m)
		if gate:
			entry["gate"] = await _gate(entry["budget"] if budget_report else await _budget(m))
		if frame_parts:
			var pc := _processing_census()
			entry["processing"] = pc
			for k in ["physics", "process"]:
				var d: Dictionary = pc[k]
				var ks := d.keys()
				ks.sort_custom(func(a, b): return d[a] > d[b])
				var bits := []
				for c in ks.slice(0, 25):
					bits.append("%s %d" % [c, d[c]])
				print("   %s scripts: %s" % [k, ", ".join(bits)])
			entry["frame_parts"] = await _frame_parts()
			var unt := {}
			for cl in [[&"GlassProp"], [&"FaceLife"], [&"FaceGaze"], [&"TrackChunk"], [&"Boardwalk", &"HitchingRail"]]:
				unt["+".join(cl)] = await _untimed_cost(cl)
			entry["untimed"] = unt
			print("   untimed scripts (ms a frame here, off vs on): %s" % JSON.stringify(unt))
			print("   frame parts (ms a frame here): %s" % JSON.stringify(entry.frame_parts))
		if phys_probe:
			entry["phys_probe"] = await _phys_probe()
		if parts_ab:
			entry["parts_ab"] = await _parts_ab()
		if sight_ab:
			entry["sight_ab"] = await _sight_ab()
		if rest_ab:
			entry["rest_ab"] = await _rest_ab(ab_blocks)
		if flat_ab:
			entry["flat_ab"] = await _switch_ab(ab_blocks, "flat")
		if rig_ab:
			entry["rig_ab"] = await _switch_ab(ab_blocks, "rig")
		if bones_ab:
			entry["bones_ab"] = await _switch_ab(ab_blocks, "bones")
		if pose_ab:
			entry["pose_ab"] = await _switch_ab(ab_blocks, "pose")
		if cap_ab:
			entry["cap_ab"] = await _cap_ab(ab_blocks)
		if cap_far_ab:
			entry["cap_far_ab"] = await _cap_ab(ab_blocks, "cap_far_on")
		if cap_size_ab > 0:
			entry["cap_size_ab"] = await _cap_ab(ab_blocks, "size")
		if checks_ab:
			entry["checks_ab"] = await _switch_ab(ab_blocks, "checks")
		if rig_wide_ab:
			entry["rig_wide_ab"] = await _switch_ab(ab_blocks, "rig_wide")
		if threads_ab:
			entry["threads_ab"] = await _switch_ab(ab_blocks, "threads")
		for w in tick_abs:
			entry[w + "_ab"] = await _switch_ab(ab_blocks, w)
		if props_ab:
			entry["props_ab"] = await _props_ab()
		if sight_tree_ab:
			entry["sight_tree_ab"] = await _sight_tree_ab(ab_blocks, street.get_node(^"Player"))
		if not heads_ab.is_empty():
			entry["heads_ab"] = await _heads_ab(ab_blocks, made)
		if ablate:
			entry["systems"] = await _ablate(s, m)
		report[s] = entry
		_print(s, entry)
		print("   people: %s" % JSON.stringify(entry.people))
		if extra:
			print("   %s" % JSON.stringify(extra))
		if bodies:
			print("   bodies: %s" % JSON.stringify(entry.bodies))
		for man in made:
			if is_instance_valid(man):
				man.queue_free()
		await _frames(2)
	if only == "load":
		_memory_report()
		# And once every building's first analysis is in (ValleyWorld._warm_buildings, a few frames after the
		# load): what play starts from, and the peak the budget's read against (#2121: it was read before).
		var quiet := 0
		while quiet < 30:
			await _frames(1)
			quiet = 0 if root.get_tree().get_nodes_in_group(&"structures").any(func(st: Node) -> bool:
					return st.last_analysis != null and st.last_analysis.running()) else quiet + 1
		await _frames(200)
		_memory_report("memory_warmed")
	if only == "load" and bodies:
		await _frames(60)
		report["bodies"] = _bodies_census()
		print("   bodies: %s" % JSON.stringify(report.bodies))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(report, "  "))
	quit(1 if _gate_failed else 0)


## The physics step timed where it runs (#1323): from the last physics script of a tick (a node run last)
## to the first process script of the frame (a node run first). Headless at --fixed-fps 60 that gap holds
## the physics server's step, the scene tree's flushes after its physics scripts and the navigation step.
class GapEnd extends Node:
	var t := 0
	func _ready() -> void:
		process_physics_priority = 1 << 30
	func _physics_process(_d: float) -> void:
		t = Time.get_ticks_usec()

class GapStart extends Node:
	var end: GapEnd
	var sum := 0.0
	var n := 0
	func _ready() -> void:
		process_priority = -(1 << 30)
	func _process(_d: float) -> void:
		if end.t > 0:
			sum += Time.get_ticks_usec() - end.t
			n += 1
			end.t = 0


## The frame cut at four marks (#1323: where "else" goes): the first and last process scripts and the
## first and last physics scripts. Headless at --fixed-fps 60 a frame is one tick, then the process:
## `physics` the physics scripts; `step` from the last of them to the first process script (the physics
## server's step, the scene tree's flushes after its physics scripts, navigation); `process` the process
## scripts; `tail` from the last process script to the next tick's first physics script (the scene tree's
## flushes after the process, the rendering server's frame, the physics server's sync and its callbacks).
class Mark extends Node:
	var stamps: Dictionary
	var key := &""
	var physics := false
	## Our own timers' sum so far (us), read at each mark outside the gaps: `timed` is what ran in them.
	static var costs := {}
	static func timed_us() -> float:
		var fb = load("res://config/frame_budget.tres")
		var prof = load("res://src/debug/prof.gd")
		var t := 0.0
		for k: StringName in prof._sum:
			if not costs.has(k):
				costs[k] = fb.part_of(k) != &""
			if costs[k]:
				t += float(prof._sum[k])
		return t
	func _stamp() -> void:
		var before := timed_us() if key == &"pl" or key == &"rl" else 0.0
		stamps[key] = Time.get_ticks_usec()
		stamps["t_" + key] = before if key == &"pl" or key == &"rl" else timed_us()
	func _init(k: StringName, on_physics: bool, first: bool, d: Dictionary) -> void:
		key = k
		stamps = d
		physics = on_physics
		if physics:
			process_physics_priority = -(1 << 30) if first else (1 << 30)
		else:
			process_priority = -(1 << 30) if first else (1 << 30)
	func _ready() -> void:
		# (Godot turns on each callback a script has as it enters the tree: one of them off here.)
		set_process(not physics)
		set_physics_process(physics)
	func _physics_process(_d: float) -> void:
		_stamp()
		if stamps.has(&"log"):
			stamps[&"log"].append("%s %d" % [key, stamps[key]])
	func _process(_d: float) -> void:
		_stamp()
		if stamps.has(&"log"):
			stamps[&"log"].append("%s %d" % [key, stamps[key]])

class Splitter extends Node:
	var st := {}
	var sums := {&"physics": 0.0, &"step": 0.0, &"process": 0.0, &"tail": 0.0, &"timed": 0.0}
	var n := 0
	var _last_tail_start := 0
	var _last_tail_timed := 0.0
	func _ready() -> void:
		process_priority = (1 << 30) + 1  # after the last process mark
		for m in [[&"pf", true, true], [&"pl", true, false], [&"rf", false, true], [&"rl", false, false]]:
			add_sibling.call_deferred(Mark.new(m[0], m[1], m[2], st))
	func _process(_d: float) -> void:
		if st.has(&"pf") and st.has(&"pl") and st.has(&"rf") and st.has(&"rl") and _last_tail_start > 0:
			sums[&"tail"] += st.pf - _last_tail_start
			sums[&"physics"] += st.pl - st.pf
			sums[&"step"] += st.rf - st.pl
			sums[&"process"] += st.rl - st.rf
			sums[&"timed"] += st.t_rf - st.t_pl + st.t_pf - _last_tail_timed
			n += 1
		_last_tail_start = st.get(&"rl", 0)
		_last_tail_timed = st.get("t_rl", 0.0)


## The frame in its four parts (ms a frame, over `frames`), with the whole frame they add to, and `timed`: our own
## timers' time inside `step` and `tail`.
func _frame_parts(frames := 300, say := true) -> Dictionary:
	var prof = load("res://src/debug/prof.gd")
	var was_on: bool = prof.on
	prof.on = true
	var sp := Splitter.new()
	root.add_child(sp)
	await _frames(5)
	sp.st[&"log"] = []
	await _frames(3)
	if say:
		print("   frame parts order: %s" % ", ".join(sp.st[&"log"]))
	sp.st.erase(&"log")
	sp.n = 0
	for k in sp.sums:
		sp.sums[k] = 0.0
	await _frames(frames)
	var out := {}
	var total := 0.0
	for k in sp.sums:
		out[k] = sp.sums[k] / maxf(sp.n, 1) / 1000.0
		if k != &"timed":
			total += out[k]
	out["total"] = total
	prof.on = was_on
	for c in root.get_children():
		if c is Mark or c == sp:
			c.queue_free()
	return out


## The step's gap (ms a frame) with the physics server running less paused, in alternating blocks of
## 30 frames (the machine drifts and the men's work swings: one long block each way read ±1 ms).
## Returns {on, off, step} (step = on - off: the server's own step, not clamped).
func _step_gap(blocks := 6) -> Dictionary:
	var e := GapEnd.new()
	var st := GapStart.new()
	st.end = e
	root.add_child(e)
	root.add_child(st)
	var sums := {true: 0.0, false: 0.0}
	var ns := {true: 0, false: 0}
	for b in blocks * 2:
		var on := b % 2 == 0
		PhysicsServer3D.set_active(on)
		await _frames(5)
		st.sum = 0.0
		st.n = 0
		await _frames(30)
		sums[on] += st.sum
		ns[on] += st.n
	PhysicsServer3D.set_active(true)
	e.queue_free()
	st.queue_free()
	var on_ms: float = sums[true] / maxf(ns[true], 1) / 1000.0
	var off_ms: float = sums[false] / maxf(ns[false], 1) / 1000.0
	return {"on": on_ms, "off": off_ms, "step": on_ms - off_ms}


## Which scripts run each tick or frame, by class, and how many of each (#1323: what "else" is made of).
func _processing_census() -> Dictionary:
	var phys := {}
	var proc := {}
	for n in root.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s == null:
			continue
		var who := String(s.get_global_name()) if s.get_global_name() != &"" else s.resource_path.get_file()
		if n.is_physics_processing():
			phys[who] = int(phys.get(who, 0)) + 1
		if n.is_processing():
			proc[who] = int(proc.get(who, 0)) + 1
	return {"physics": phys, "process": proc}


## What an untimed kind of script costs a frame (#1323): its callbacks off and on in alternating blocks of
## 30 frames, the whole frame's wall clock each way (ms here; on less off).
func _untimed_cost(classes: Array, blocks := 6) -> Dictionary:
	var nodes := []
	for n in root.find_children("*", "", true, false):
		var s: Script = n.get_script()
		while s:
			if classes.has(s.get_global_name()):
				nodes.append([n, n.is_physics_processing(), n.is_processing()])
				break
			s = s.get_base_script()
	var sums := {true: 0.0, false: 0.0}
	for b in blocks * 2:
		var on := b % 2 == 0
		for e in nodes:
			if is_instance_valid(e[0]):
				e[0].set_physics_process(e[1] and on)
				e[0].set_process(e[2] and on)
		await _frames(5)
		var t := Time.get_ticks_usec()
		await _frames(30)
		sums[on] += (Time.get_ticks_usec() - t) / 30.0
	for e in nodes:
		if is_instance_valid(e[0]):
			e[0].set_physics_process(e[1])
			e[0].set_process(e[2])
	return {"nodes": nodes.size(), "ms": (sums[true] - sums[false]) / blocks / 1000.0}


## The men's standing hitboxes parked (PartsSync, #1471) against moved with their pose every tick: the
## whole frame's wall clock and the physics step's (`_step_gap`'s way: the server on less off) each way, in
## alternating blocks of 30 frames (ms here).
func _parts_ab(blocks := 8) -> Dictionary:
	var ps: Variant = load("res://src/bodies/parts_sync.gd")  # (not by name: this script compiles before the autoloads)
	var sums := {true: 0.0, false: 0.0}
	var was: bool = ps.enabled
	for b in blocks * 2:
		var on := b % 2 == 0
		ps.enabled = on
		await _frames(10)
		var t := Time.get_ticks_usec()
		await _frames(30)
		sums[on] += (Time.get_ticks_usec() - t) / 30.0
	ps.enabled = true
	var out := {"parked": sums[true] / blocks / 1000.0, "moved": sums[false] / blocks / 1000.0}
	out["saved"] = out.moved - out.parked
	ps.enabled = false
	out["step_moved"] = await _step_gap()
	ps.enabled = true
	await _frames(10)
	out["step_parked"] = await _step_gap()
	ps.enabled = was
	print("   parts a/b (ms a frame here): %s" % JSON.stringify(out))
	return out


## The tier by sight (#1482) on against off (by distance alone): the whole frame's wall clock, the
## people row's timers, people_body and the brains, and how many men ticked a tick and were dropped to
## far unseen, each way, in alternating blocks of 30 frames (ms a frame here).
func _sight_ab(blocks := 10) -> Dictionary:
	var pt: Variant = load("res://src/people/people_tick.gd")  # (not by name: it needs the autoloads)
	var prof: Variant = load("res://src/debug/prof.gd")
	var fb: Variant = load("res://config/frame_budget.tres")
	var people: Array = fb.parts[&"people"]
	var keys := {"people": people, "people_body": [&"people_body"], "brains": [&"civilian_brain", &"outlaw_brain"],
			"senses": [&"senses"], "sight": [&"people_sight"]}
	var was_on: bool = prof.on
	var was: bool = pt.by_sight
	prof.on = true
	var sums := {true: {}, false: {}}
	for b in blocks * 2:
		var on := b % 2 == 0
		pt.by_sight = on
		await _frames(10)
		var before: Dictionary = (prof._sum as Dictionary).duplicate()
		var t := Time.get_ticks_usec()
		await _frames(30)
		var wall := (Time.get_ticks_usec() - t) / 30.0
		var after: Dictionary = prof._sum
		var acc: Dictionary = sums[on]
		acc["frame"] = float(acc.get("frame", 0.0)) + wall
		for k in keys:
			var us := 0.0
			for sys in keys[k]:
				us += float(after.get(sys, 0)) - float(before.get(sys, 0))
			acc[k] = float(acc.get(k, 0.0)) + us / 30.0
		for c in ["n_people_ticked", "n_unseen"]:
			acc[c] = float(acc.get(c, 0.0)) + (float(after.get(c, 0)) - float(before.get(c, 0))) / 1000.0 / 30.0
	pt.by_sight = was
	prof.on = was_on
	var out := {}
	for on in [true, false]:
		var side := {}
		for k in sums[on]:
			side[k] = snappedf(float(sums[on][k]) / blocks / (1.0 if String(k).begins_with("n_") else 1000.0), 0.001)
		out["by_sight" if on else "by_distance"] = side
	var saved := {}
	for k in out.by_distance:
		if not String(k).begins_with("n_"):
			saved[k] = snappedf(float(out.by_distance[k]) - float(out.by_sight.get(k, 0.0)), 0.001)
	out["saved"] = saved
	print("   sight a/b (ms a frame here): %s" % JSON.stringify(out))
	return out


## A fight's end (#1486): the `n` men nearest the player dead and down where they stand, then `dead_wait`
## for them to lie still. How many went down, how many are at rest after it, and why the rest aren't.
func _kill_nearest(player: Node3D, n: int) -> Dictionary:
	var pt: Variant = load("res://src/people/people_tick.gd")  # (not by name: this compiles before the autoloads)
	var men: Array = pt.people()
	men.sort_custom(func(a, b): return a.global_position.distance_squared_to(player.global_position) \
			< b.global_position.distance_squared_to(player.global_position))
	var down := 0
	await physics_frame
	for man in men:
		if down >= n:
			break
		if not is_instance_valid(man) or man.limp or not man.physiology.alive:
			continue
		man.physiology._die(&"bench")
		man.go_limp()
		down += 1
	await _frames(int(dead_wait * 60.0))
	var resting := 0
	var why := {}
	for man in pt.people():
		if is_instance_valid(man) and man.resting:
			resting += 1
		elif is_instance_valid(man) and man.limp:
			var r: StringName = man.rest_reason()
			why[r] = int(why.get(r, 0)) + 1
	print("   dead: %d down, %d at rest, not: %s" % [down, resting, JSON.stringify(why)])
	return {"down": down, "resting": resting, "not": why}


## The men at rest ticking now and then (PeopleTick.rest_on, #1486) against every tick as before: the whole
## frame's wall clock and the people's row (Prof, the budget's parts) each way, in alternating blocks of 30
## frames (ms here).
func _rest_ab(blocks := 8) -> Dictionary:
	var pt: Variant = load("res://src/people/people_tick.gd")
	var fb = load("res://config/frame_budget.tres")
	var frame := {true: 0.0, false: 0.0}
	var people := {true: 0.0, false: 0.0}
	var prof = load("res://src/debug/prof.gd")
	prof.on = true
	prof.roll()
	for b in blocks * 2:
		var on := b % 2 == 0
		pt.rest_on = on
		await _frames(10)
		var before := _people_us(prof, fb)
		var t := Time.get_ticks_usec()
		await _frames(30)
		frame[on] += (Time.get_ticks_usec() - t) / 30.0
		people[on] += (_people_us(prof, fb) - before) / 30.0
	pt.rest_on = true
	prof.roll()
	prof.on = false
	var k := 1000.0 * blocks
	var out := {"frame_rest": frame[true] / k, "frame_every": frame[false] / k,
			"people_rest": people[true] / k, "people_every": people[false] / k}
	out["frame_saved"] = out.frame_every - out.frame_rest
	out["people_saved"] = out.people_every - out.people_rest
	print("   rest a/b (ms a frame here): %s" % JSON.stringify(out))
	return out


## A switch on against off (sixty-people step 5): `flat`, HumanBody.flat_skeleton (the deform rig and
## shoulder helpers worked out flat) and Senses.flat_look (the look's maths inline); `threads`,
## Settings.people_threads (the men's first halves on the worker pool). The whole frame's wall clock, the people's row and the timers they move (people_skeleton;
## senses and its lines; people_prep, the first halves' wall time, and people_prep_sum, theirs summed),
## each way, in alternating blocks of 30 frames (ms a frame here).
func _switch_ab(blocks: int, which: String) -> Dictionary:
	var hb: Variant = load("res://src/bodies/human_body.gd")  # (not by name: it needs the autoloads)
	var se: Variant = load("res://src/people/senses.gd")
	var ph: Variant = load("res://src/bodies/physiology.gd")
	var settings: Node = root.get_node("/root/Settings")
	var fb = load("res://config/frame_budget.tres")
	var prof = load("res://src/debug/prof.gd")
	var keys := [&"people_body", &"people_skeleton", &"senses", &"lines_senses", &"people_prep", &"people_prep_sum",
			&"people_pose_native"]
	var sums := {true: {}, false: {}}
	var frames := {true: [], false: []}
	var was_threads: bool = settings.people_threads
	prof.on = true
	prof.roll()
	for b in blocks * 2:
		# On, off, off, on (step 14): a scene that drifts (rr_crowd's men leave the room) weighs on both alike.
		var on := b % 4 == 0 or b % 4 == 3
		if which == "flat":
			hb.flat_skeleton = on
			se.flat_look = on
		elif which == "rig":
			hb.native_rig = on
		elif which == "bones":
			hb.native_bones = on
		elif which == "pose":
			hb.flat_pose = on
		elif which == "checks":
			ph.quick_checks = on
		elif which == "rig_wide":
			if hb.rig_core != null:
				hb.rig_core.wide_from = 1 if on else 0
		elif which == "quiet_fingers":
			hb.quiet_fingers = on
			_quiet_fingers(on)
		elif which == "lean_pose":
			hb.lean_pose = on
		elif which == "native_pose":
			hb.native_pose = on
		elif which == "native_look":
			se.native_look = on
		elif which == "sparse_leans":
			hb.sparse_leans = on
		else:
			settings.people_threads = on
		await _frames(10)
		var before := _people_us(prof, fb)
		var was: Dictionary = (prof._sum as Dictionary).duplicate()
		var t := Time.get_ticks_usec()
		var t_last := t
		for f in 30:
			await _frames(1)
			var now := Time.get_ticks_usec()
			(frames[on] as Array).append((now - t_last) / 1000.0)
			t_last = now
		var acc: Dictionary = sums[on]
		acc["frame"] = float(acc.get("frame", 0.0)) + (t_last - t) / 30.0
		acc["people"] = float(acc.get("people", 0.0)) + (_people_us(prof, fb) - before) / 30.0
		for k in keys:
			acc[k] = float(acc.get(k, 0.0)) + (float(prof._sum.get(k, 0)) - float(was.get(k, 0))) / 30.0
	hb.flat_skeleton = true
	se.flat_look = true
	hb.native_rig = true
	hb.native_bones = true
	hb.flat_pose = true
	ph.quick_checks = true
	if hb.rig_core != null:
		hb.rig_core.wide_from = 0
	hb.quiet_fingers = true
	if which == "quiet_fingers":
		_quiet_fingers(true)
	hb.lean_pose = true
	hb.native_pose = true
	se.native_look = true
	hb.sparse_leans = true
	settings.people_threads = was_threads
	prof.roll()
	prof.on = false
	var out := {"switch": which, "blocks": blocks, "on": {}, "off": {}, "saved": {}}
	for on in [true, false]:
		for k in sums[on]:
			out["on" if on else "off"][k] = snappedf(float(sums[on][k]) / blocks / 1000.0, 0.001)
		var fs: Array = frames[on]
		fs.sort()
		out["on" if on else "off"]["p99"] = snappedf(float(fs[mini(fs.size() - 1, int(fs.size() * 0.99))]), 0.1)
		out["on" if on else "off"]["max"] = snappedf(float(fs[-1]), 0.1)
	for k in out.off:
		out.saved[k] = snappedf(float(out.off[k]) - float(out.on[k]), 0.001)
	print("   %s a/b (ms a frame here): %s" % [which, JSON.stringify(out)])
	return out


## The hidden drawn fingers of every man made (their skinned hands draw them) told of their moves or not
## (`HumanBody.quiet_fingers` for the men made from now on).
func _quiet_fingers(on: bool) -> void:
	for man in root.get_tree().get_nodes_in_group(&"people"):
		if man.has_method(&"quiet_hidden_fingers"):
			man.quiet_hidden_fingers(on)


## --strip: see its flag.
func _strip(player: Node3D, men: Array) -> void:
	DirAccess.make_dir_recursive_absolute(strip_dir)
	RenderingServer.render_loop_enabled = true
	var y0 := player.rotation.y
	var at := player.global_position  # (held there: the strip turns the view, it doesn't walk; GPU run 1 fell)
	var ticks := []
	var n := 24
	for f in n:
		player.global_position = at
		player.set(&"velocity", Vector3.ZERO)
		player.rotation.y = y0 + deg_to_rad(lerpf(4.0, -4.0, float(f) / float(n - 1)))
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/f_%02d.png" % [strip_dir, f])
		var row := []
		for man in men:
			row.append(int(man.tick_every) if is_instance_valid(man) else 0)
		ticks.append(row)
	var fh := FileAccess.open(strip_dir + "/ticks.json", FileAccess.WRITE)
	fh.store_string(JSON.stringify(ticks))
	player.rotation.y = y0
	print("strip: %d frames to %s" % [n, strip_dir])


## --cap-ab, --cap-far-ab: see their flags (`which`: the PeopleTick switch alternated). Each frame's wall
## clock kept for the p99 and the max; each frame's people ms and men ticked by the frame of the four.
func _cap_ab(blocks: int, which := "cap_on") -> Dictionary:
	var pt: Variant = load("res://src/people/people_tick.gd")  # (not by name: it needs the autoloads)
	var prof: Variant = load("res://src/debug/prof.gd")
	var fb: Variant = load("res://config/frame_budget.tres")
	var was_on: bool = prof.on
	prof.on = true
	pt.cap_stagger = not no_stagger
	var sums := {true: {}, false: {}}
	var frames := {true: [], false: []}
	var slots := {true: [[], [], [], []], false: [[], [], [], []]}  # (people ms, men ticked) a frame
	var counts := ["n_people_ticked", "n_people_owed", "n_capped", "n_capped_far", "n_unseen", "n_full_near_player", "n_full_seen",
			"n_full_woken", "n_full_chore", "n_full_clip", "n_due4_0", "n_due4_1", "n_due4_2", "n_due4_3"]
	var tn: PeopleTickTuning = load("res://config/people_tick.tres")
	var game_cap := Vector2i(tn.full_cap, tn.cap_middle)
	for b in blocks * 2:
		var on := b % 2 == 0
		if which == "size":
			on = b % 4 == 0 or b % 4 == 3  # (on-off-off-on: the crowd drifts, step 14)
		if which == "cap_on":
			pt.cap_on = on
		elif which == "size":
			tn.full_cap = game_cap.x if on else cap_size_ab
			tn.cap_middle = game_cap.y if on else cap_size_ab
		else:
			pt.cap_far_on = on
		await _frames(10)
		var before: Dictionary = (prof._sum as Dictionary).duplicate()
		var people0 := _people_us(prof, fb)
		var t := Time.get_ticks_usec()
		var t_last := t
		for f in 30:
			var p_us := _people_us(prof, fb)
			var n0 := float((prof._sum as Dictionary).get("n_people_ticked", 0))
			var tick: int = pt._ticks
			await _frames(1)
			var now := Time.get_ticks_usec()
			(frames[on] as Array).append((now - t_last) / 1000.0)
			t_last = now
			if pt._ticks == tick + 1:  # (one tick this frame: its slot)
				(slots[on][pt._ticks % 4] as Array).append(Vector2((_people_us(prof, fb) - p_us) / 1000.0,
						(float((prof._sum as Dictionary).get("n_people_ticked", 0)) - n0) / 1000.0))
		var acc: Dictionary = sums[on]
		acc["frame"] = float(acc.get("frame", 0.0)) + (t_last - t) / 30.0
		acc["people"] = float(acc.get("people", 0.0)) + (_people_us(prof, fb) - people0) / 30.0
		var after: Dictionary = prof._sum
		for c in counts:
			acc[c] = float(acc.get(c, 0.0)) + (float(after.get(c, 0)) - float(before.get(c, 0))) / 1000.0 / 30.0
	pt.cap_on = true
	pt.cap_far_on = true
	pt.cap_stagger = true
	tn.full_cap = game_cap.x
	tn.cap_middle = game_cap.y
	prof.on = was_on
	var names := ["no_cap", "cap"] if which == "cap_on" else (["cap_%d" % cap_size_ab, "cap_%d_%d" % [game_cap.x, game_cap.y]] if which == "size" else ["every_2nd", "every_4th"])
	var out := {"blocks": blocks, "stagger": not no_stagger}
	for on in [true, false]:
		var side := {}
		for k in sums[on]:
			side[k] = snappedf(float(sums[on][k]) / blocks / (1.0 if String(k).begins_with("n_") else 1000.0), 0.01)
		var fs: Array = frames[on]
		fs.sort()
		side["p99"] = snappedf(float(fs[mini(fs.size() - 1, int(fs.size() * 0.99))]), 0.1)
		side["max"] = snappedf(float(fs[-1]), 0.1)
		var spread := []
		for sl in 4:
			var xs: Array = slots[on][sl]
			var m := Vector2.ZERO
			for v: Vector2 in xs:
				m += v
			m /= maxf(xs.size(), 1)
			spread.append({"people": snappedf(m.x, 0.01), "ticked": snappedf(m.y, 0.1), "frames": xs.size()})
		side["by_frame"] = spread
		out[names[1] if on else names[0]] = side
	print("   %s a/b (ms a frame here): %s" % [which, JSON.stringify(out)])
	return out


## --sight-tree-ab: see its flag. The worst frame of a block is the rebuild's when it's on the spot.
func _sight_tree_ab(blocks: int, player: Node3D) -> Dictionary:
	var sight: Variant = load("res://src/people/sight.gd")
	var near: Node = null
	var nd := INF
	for st in root.get_tree().get_nodes_in_group(&"structures"):
		var d: float = (st as Node3D).global_position.distance_to(player.global_position)
		if d < nd and st.member_count() > 600:
			nd = d
			near = st
	var members: Array = []
	for m in near.get_members():
		if m.kind != &"glass" and not m.broken:
			members.append(m)
		if members.size() >= 300:
			break
	var w = sight._world_of(player)
	var sums := {true: {}, false: {}}
	var worst := {true: [], false: []}
	var up := 1.0
	for b in blocks * 2:
		var on := b % 2 == 0
		w.native.set_background(on)
		await _frames(10)
		for m in members:
			m.global_position.y += 0.001 * up
			sight.changed(m, true)
		up = -up
		var t := Time.get_ticks_usec()
		var top := 0
		for i in 30:
			var f0 := Time.get_ticks_usec()
			await _frames(1)
			top = maxi(top, Time.get_ticks_usec() - f0)
		var acc: Dictionary = sums[on]
		acc["frame"] = float(acc.get("frame", 0.0)) + (Time.get_ticks_usec() - t) / 30.0
		acc["worst"] = float(acc.get("worst", 0.0)) + top
		(worst[on] as Array).append(snappedf(top / 1000.0, 0.1))
	w.native.set_background(bool(sight.background))
	var out := {"switch": "sight_tree", "building": String(near.name), "members": members.size(), "blocks": blocks,
		"on": {}, "off": {}, "saved": {}, "worst_on": worst[true], "worst_off": worst[false], "stats": w.native.stats()}
	for on in [true, false]:
		for k in sums[on]:
			out["on" if on else "off"][k] = snappedf(float(sums[on][k]) / blocks / 1000.0, 0.001)
	for k in out.off:
		out.saved[k] = snappedf(float(out.off[k]) - float(out.on[k]), 0.001)
	print("   sight_tree a/b (ms a frame here; worst: the block's worst frame): %s" % JSON.stringify(out))
	return out


## The people's row's microseconds summed so far (Prof's running sums; a roll empties them, so read
## within a block: the bench doesn't roll while it measures).
## --heads-ab: see its flag. `made`: the men the scene added.
func _heads_ab(blocks: int, made: Array) -> Dictionary:
	var fb = load("res://config/frame_budget.tres")
	var prof = load("res://src/debug/prof.gd")
	var men: Array = made.filter(func(m) -> bool: return m is Node and is_instance_valid(m) and (m as Node).is_inside_tree())
	var levels: Array[int] = [0]
	for k in heads_ab:
		levels.append(clampi(k, 0, men.size()))
	var order: Array[int] = []
	for i in levels.size():
		order.append(i)
	var back := order.duplicate()
	back.reverse()
	var frames := {}
	var people := {}
	var rcpu := {}
	var draws := {}
	var vp: Viewport = main.get_node_or_null(^"GameViewport") if main and render and render_time else null
	var vp_rid: RID = vp.get_viewport_rid() if vp else RID()
	if vp_rid.is_valid():
		RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var out_now: Array = []  # [man, parent]
	prof.on = true
	prof.roll()
	for b in blocks:
		for li in (order if b % 2 == 0 else back):
			var k: int = levels[li]
			for e in out_now:
				(e[1] as Node).add_child(e[0])
			out_now.clear()
			for i in k:
				var man: Node = men[int(float(i) * men.size() / k)]
				if is_instance_valid(man) and man.is_inside_tree():
					out_now.append([man, man.get_parent()])
					man.get_parent().remove_child(man)
			await _frames(10)
			var before := _people_us(prof, fb)
			var t_last := Time.get_ticks_usec()
			for f in 30:
				await _frames(1)
				var now := Time.get_ticks_usec()
				(frames.get_or_add(k, []) as Array).append((now - t_last) / 1000.0)
				t_last = now
				draws[k] = float(draws.get(k, 0.0)) + Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
				if vp_rid.is_valid():
					rcpu[k] = float(rcpu.get(k, 0.0)) + RenderingServer.viewport_get_measured_render_time_cpu(vp_rid)
			people[k] = float(people.get(k, 0.0)) + (_people_us(prof, fb) - before) / 30.0
	for e in out_now:
		(e[1] as Node).add_child(e[0])
	prof.roll()
	prof.on = false
	var out := {}
	for k in frames:
		var fs: Array = frames[k]
		fs.sort()
		var heads := men.size() - int(k)
		out[heads] = {"frame": fs.reduce(func(a, x): return a + x, 0.0) / fs.size(), "p99": fs[int(fs.size() * 0.99)],
				"max": fs[fs.size() - 1], "people": float(people[k]) / 1000.0 / blocks,
				"render_cpu": float(rcpu.get(k, 0.0)) / fs.size(), "draw_calls": float(draws.get(k, 0.0)) / fs.size()}
	# This machine against the workspace (a GPU pod's core isn't Sean's either): ms here x `scale` = Sean's.
	out["scale"] = fb.machine_scale()
	print("   heads a/b (ms a frame here, by men in the scene): %s" % JSON.stringify(out))
	return out


func _people_us(prof, fb) -> float:
	var us := 0.0
	for k in prof._sum:
		if fb.part_of(k) == &"people":
			us += float(prof._sum[k])
	return us


## The kit and glass props resting (#1535: KitProp/GlassProp.rest_all) against each ticking: the whole
## frame's wall clock and the physics scripts' share (`_frame_parts`' way is too coarse; the wall clock
## of 30 frames) each way, in alternating blocks, and how many rested (ms here).
func _props_ab(blocks := 8) -> Dictionary:
	var kp: Variant = load("res://src/props/kit_prop.gd")  # (not by name: this script compiles before the autoloads)
	var gp: Variant = load("res://src/props/glass_prop.gd")
	var sums := {true: 0.0, false: 0.0}
	var was := [kp.rest_all, gp.rest_all]
	var resting := [0, 0]
	var ticking := {}
	for b in blocks * 2:
		var on := b % 2 == 0
		kp.set_rest_all(on)
		gp.set_rest_all(on)
		await _frames(30)  # (a prop comes to rest at its next quarter-second look)
		if on:
			resting = [kp._resting.size(), gp._resting.size()]
			ticking = _processing_census().physics
		var t := Time.get_ticks_usec()
		await _frames(30)
		sums[on] += (Time.get_ticks_usec() - t) / 30.0
	kp.set_rest_all(was[0])
	gp.set_rest_all(was[1])
	var out := {"resting": sums[true] / blocks / 1000.0, "ticking": sums[false] / blocks / 1000.0,
			"kit_resting": resting[0], "glass_resting": resting[1],
			"kit_ticking": int(ticking.get("KitProp", 0)),
			"glass_ticking": int(ticking.get("GlassProp", 0)) + int(ticking.get("LooseProp", 0))}
	out["saved"] = out.ticking - out.resting
	print("   props a/b (ms a frame here): %s" % JSON.stringify(out))
	return out


## The physics engine's share with each kind of collision object out in turn (#1323), by its owner:
## what in the tree makes the step cost what it does.
func _phys_probe() -> Dictionary:
	var kinds := {}
	for n in root.find_children("*", "CollisionObject3D", true, false):
		var co := n as CollisionObject3D
		var k := _probe_kind(co)
		if not kinds.has(k):
			kinds[k] = []
		(kinds[k] as Array).append(co)
	var counts := {}
	for k in kinds:
		counts[k] = (kinds[k] as Array).size()
	print("   phys_probe kinds: %s" % JSON.stringify(counts))
	var out := {"counts": counts, "all": await _step_gap()}
	print("   phys_probe all in: %s" % JSON.stringify(out.all))
	# Soft bodies aren't collision objects: each listed, then the step without them (#1323: one hand towel
	# hung wrong was 2-3 ms of it).
	var softs: Array = root.find_children("*", "SoftBody3D", true, false)
	for sb in softs:
		print("   phys_probe soft body %s: %d points, mask %d, precision %d" % [String(sb.get_path()).right(90),
				sb.get_point_count() if sb.has_method("get_point_count") else -1, sb.collision_mask, sb.simulation_precision])
	if not softs.is_empty():
		# (Out of the space a soft body's points go back to its mesh's rest: read only, the run's spoilt after.)
		for sb in softs:
			PhysicsServer3D.soft_body_set_space(sb.get_physics_rid(), RID())
		await _frames(10)
		out["without_soft_bodies"] = await _step_gap()
		print("   phys_probe without the %d soft bodies: %s" % [softs.size(), JSON.stringify(out.without_soft_bodies)])
		for sb in softs:
			PhysicsServer3D.soft_body_set_space(sb.get_physics_rid(), sb.get_world_3d().space)
	# Each kind that moves (or many of a kind) out of the space in turn, then back.
	for k in kinds:
		if String(k).begins_with("static:") or ((kinds[k] as Array).size() < 20 and not String(k).contains("HumanBody")):
			continue
		var gone := []
		for co in kinds[k]:
			if is_instance_valid(co) and co.is_inside_tree():
				PhysicsServer3D.body_set_space(co.get_rid(), RID())
				gone.append(co)
		await _frames(10)
		var g: Dictionary = await _step_gap()
		out[k] = g
		print("   phys_probe without %s (%d out of the space): %s" % [k, gone.size(), JSON.stringify(g)])
		for co in gone:
			if is_instance_valid(co) and co.is_inside_tree():
				PhysicsServer3D.body_set_space(co.get_rid(), co.get_world_3d().space)
		await _frames(10)
	return out


## A collision object's kind for the probe: its class, its name, and what owns it.
func _probe_kind(co: CollisionObject3D) -> String:
	var n: Node = co.get_parent()
	var who := "none"
	while n:
		var s: Script = n.get_script()
		if s:
			who = String(s.get_global_name()) if s.get_global_name() != &"" else s.resource_path.get_file()
			break
		n = n.get_parent()
	var cls := co.get_class()
	if cls == "StaticBody3D":
		return ("static:" if who != "HumanBody" else "") + "%s %s" % [cls, who]
	return "%s %s/%s" % [cls, who, co.name.rstrip("0123456789@")]


## N static boxes (0.3 m, like a member's piece) at rest in a grid 300 m south of the town, each its
## own body as the members are: what N more bodies cost Jolt's step, queries and memory.
func _add_extra_bodies(n: int) -> void:
	var holder := Node3D.new()
	holder.name = "BenchExtraBodies"
	street.add_child(holder)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.3, 0.3, 0.3)
	var side := int(ceil(sqrt(float(n))))
	for i in n:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = shape
		b.add_child(c)
		b.position = Vector3(-150.0 + float(i % side) * 0.5, 2.0, 300.0 + float(i / side) * 0.5)
		holder.add_child(b)
	print("extra bodies: %d" % n)


func _stand(player: Node3D, at: Vector3, heading: float) -> void:
	var ground = street.get_node_or_null(^"Ground")
	if ground:
		at.y = ground.height_at(at.x, at.z) + 0.05
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.rotation = Vector3(0.0, -deg_to_rad(heading), 0.0)


## Three strangers in the bar room and at it (#2279, TownStrangers), as an evening of theirs has them.
func _strangers(folk: Node) -> void:  # (untyped, as all here: a class named in this script loads before the autoloads)
	load("res://src/missions/story_state.gd").set_fact("nolaw.murder", "done")  # (its night's behind them: nobody rides in on it)
	load("res://src/missions/story_state.gd").set_fact("nolaw.morning", true)
	var st: Variant = folk.happen.strangers
	st.d.visit.merge({"drink_s": 1.0, "lean_s": 600.0}, true)
	st.come(["stranger_harve", "stranger_lon", "stranger_newt"])
	var t := 0
	while t < 60 * 90 and not bool(st.h.get("up", false)):
		await _frames(30)
		t += 30
	await _frames(300)  # (the third's at the bar by now)
	if strangers_guns:
		# (#2286: held at the worst of it, their guns on the room and nobody going for them.)
		st.d.leans.guns.share = 100.0
		st.d.rough.merge({"shot_s": 3.0, "goes_at": 9.0}, true)
		st._drop_lean()
		st._begin("guns", st.lead(), st._victim("room"))
		await _frames(400)
	print("strangers: %s" % [st.report()])


## `brawl` (#2141, only by --scene=brawl; with --townsfolk=12 --band=near, the issue's case): the night's bar
## room with `try brawl` on and a man in your hands the whole measure, on the game's buttons: his lapels taken,
## driven and dragged, the left let go to punch twice, let go, the next man (or him again) taken; one put in
## front of you each round (the nearest the brawl may fight).
var _brawling := false
var _brawl_rounds := 0


func _brawl(player: Node3D) -> Dictionary:
	load("res://src/try/try.gd").set_on(&"brawl", true, false)
	await _frames(2)
	if player.get(&"brawl") == null:
		return {"brawl": "not fitted"}
	player.input_enabled = true
	_brawling = true
	_brawl_loop(player)  # (not awaited: it runs through the measure)
	await _frames(60)
	return {}


func _brawl_loop(player: Node3D) -> void:
	var foe_script = load("res://src/try/brawl/foe.gd")
	while _brawling:
		var man: Node3D = null
		var best := INF
		for p in get_nodes_in_group(&"people"):
			if p == player or not foe_script.may_fight(p):
				continue
			var d: float = (p as Node3D).global_position.distance_to(player.global_position)
			if d < best:
				best = d
				man = p
		if man == null:
			return
		var fwd: Vector3 = -player.global_transform.basis.z
		fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
		man.global_position = player.global_position + fwd * 0.85
		man.call(&"face", player.global_position + Vector3.UP * 1.5)
		await _frames(10)
		Input.action_press(&"fire")
		Input.action_press(&"aim")
		await _frames(50)
		for k in 3:
			for a: StringName in [&"move_forward", &"move_back"]:
				Input.action_press(a)
				await _frames(20)
				Input.action_release(a)
		Input.action_release(&"aim")
		await _frames(10)
		for k in 2:
			Input.action_press(&"aim")
			await _frames(4)
			Input.action_release(&"aim")
			await _frames(30)
		Input.action_release(&"fire")
		await _frames(40)
		_brawl_rounds += 1


func _brawl_end(player: Node3D) -> Dictionary:
	_brawling = false
	for a: StringName in [&"fire", &"aim", &"move_forward", &"move_back"]:
		Input.action_release(a)
	player.input_enabled = false
	var b = player.get(&"brawl")
	var kinds := {}
	if b != null:
		for e: Array in b.log:
			kinds[String(e[0])] = int(kinds.get(String(e[0]), 0)) + 1
	print("brawl: %d rounds; %s" % [_brawl_rounds, kinds])
	return {"brawl": {"rounds": _brawl_rounds, "log": kinds}}


## The hard case (#1538, the sixty-people brief's step 7): the Railroad Saloon (the Silver Spike, off its lot in
## the game till #1298) put on its pad, and `n` townsfolk in it: three in four upstairs in the dance hall (the
## band's and the reel's places, then dancers and men on the benches round them, never two within 0.55 m),
## the rest below at the bar's places and standing between the tables. You stand inside the upstairs back
## door looking down the hall: a crowd that is all near and mostly seen, where the grid and the tier by sight
## save least. Every man a civilian's mind at his place, facing the room's middle.
const RR_SPEC := "res://config/buildings/railroad_saloon.json"
## The room's count: its cap (FrameBudget.room_caps, #1781) unless --townsfolk=N (60 the old hard case).
static func rr_crowd_default() -> int:
	var fb: Variant = load("res://config/frame_budget.tres")
	return int(fb.room_caps.get(&"railroad_saloon", 60))


func _rr_crowd(player: Node3D, n: int) -> Array:
	var b: Node3D = street.get_node_or_null(^"Building_railroad_saloon")
	if b == null:
		b = load("res://src/structures/spec_building.gd").new()
		var sp: Dictionary = b.load_spec(RR_SPEC)
		b.set(&"spec_path", RR_SPEC)
		b.set(&"structure_id", &"valley_railroad_saloon")
		b.name = "Building_railroad_saloon"
		var at: Array = (sp.lot as Dictionary).at
		b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(sp.lot.get("facing", 0.0)))),
				Vector3(float(at[0]), float(at[1]), float(at[2])))
		street.add_child(b)
		await _frames(30)
		if b.has_method(&"settle"):
			b.settle()
		await _frames(30)
	var spec: Dictionary = b.get(&"spec")
	var w := float(spec.lot.width)
	var d := float(spec.lot.depth)
	var g_top := float(spec.levels.ground.top)
	var u_top := float(spec.levels.upper.top)
	var me := Vector3(5.3, u_top, d - 0.8)  # inside the upstairs back door
	var mid := Vector3(w * 0.5, u_top, d * 0.5)
	player.global_position = b.global_transform * me + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	var look: Vector3 = b.global_transform * mid - player.global_position
	player.rotation = Vector3(0.0, atan2(-look.x, -look.z), 0.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1538
	var up_n := (n * 3 + 3) / 4
	var up: Array = []
	var down: Array = []
	for u: Dictionary in spec.use_points:
		var p := Vector3(float(u.at[0]), float(u.at[1]), float(u.at[2]))
		if p.y > u_top - 0.05:
			if up.size() < up_n:
				up.append(Vector3(p.x, u_top, p.z))
		elif down.size() < n - up_n:
			down.append(Vector3(p.x, g_top, p.z))
	var clear := func(list: Array, p: Vector3, gap: float) -> bool:
		if Vector2(p.x - me.x, p.z - me.z).length() < 1.0 and absf(p.y - me.y) < 0.1:
			return false
		for q: Vector3 in list:
			if Vector2(p.x - q.x, p.z - q.z).length() < gap:
				return false
		return true
	var tries := 0
	while up.size() < up_n and tries < 8000:
		tries += 1
		var p := Vector3(dice.randf_range(0.5, w - 0.5), u_top, dice.randf_range(0.6, d - 0.7))
		if p.x < 3.1 and p.z > d - 1.5:
			continue  # the piano's corner
		if clear.call(up, p, 0.55):
			up.append(p)
	tries = 0
	while down.size() < n - up_n and tries < 8000:
		tries += 1
		var p := Vector3(dice.randf_range(2.6, w - 0.6), g_top, dice.randf_range(0.8, d - 0.8))
		var ok: bool = clear.call(down, p, 0.7)
		for f: Dictionary in spec.furniture:
			ok = ok and Vector2(p.x - float(f.at[0]), p.z - float(f.at[1])).length() > 0.9
		if ok:
			down.append(p)
	var vt = load("res://tools/valley/valley_townsfolk.gd")
	vt.models = folk_models
	vt.dress = folk_dress
	var places = street.get("folk").places if street.get("folk") else null
	var made := []
	await physics_frame
	for p: Vector3 in up + down:
		var post: Vector3 = b.global_transform * p
		var faces: Vector3 = b.global_transform * Vector3(mid.x, p.y + 1.5, mid.z)
		made.append(vt.make(street, made.size(), post, faces, true, places))
	print("rr_crowd: %d upstairs, %d below in the Railroad Saloon (asked %d)" % [up.size(), down.size(), n])
	return made


## Everyone in the world by band (PeopleTick's: within 25 m every tick, past 60 m every 4th), and how
## many of each have a face that lives (FaceLife).
func _people_census(player: Node3D) -> Dictionary:
	var out := {"men": 0, "near_25": 0, "mid": 0, "far_60": 0, "faces": 0, "dead": 0}
	for n in street.find_children("*", "", true, false):
		var s = n.get_script()
		if s == null:
			continue
		var g: String = (s as Script).get_global_name()
		if g == "HumanBody":
			out.men += 1
			var d: float = (n as Node3D).global_position.distance_to(player.global_position)
			if d <= 25.0:
				out.near_25 += 1
			elif d >= 60.0:
				out.far_60 += 1
			else:
				out.mid += 1
			if n.get("physiology") != null and not n.physiology.alive:
				out.dead += 1
		elif g == "FaceLife":
			out.faces += 1
	return out


## Two crews of three on the street west of you, 20 to 40 m off, turned on each other: the gang's
## three (TownLife.GANG's men) by the saloon's front and three more outlaws across by the jail.
func _gunfight(player: Node3D) -> Dictionary:
	var town_life = load("res://src/people/town_life.gd")
	var folk = street.get("folk")
	var crews := [[], []]
	var brains := [[], []]
	var spots := [[Vector3(16, 0, -6), Vector3(19, 0, -3), Vector3(13, 0, -2)],
			[Vector3(2, 0, 6), Vector3(-1, 0, 3), Vector3(4, 0, 2)]]
	var ground = street.get_node_or_null(^"Ground")
	for c in 2:
		for i in 3:
			var g: Dictionary = town_life.GANG[i]
			var man = load("res://src/bodies/human_body.gd").new()
			var id := "%s_%d" % [g.id, c]
			man.name = id.capitalize()
			man.person_id = StringName(id)
			man.rng_seed = 700 + 10 * c + i
			man.shirt_color = g.shirt
			man.coat_color = g.coat
			man.hat_color = g.hat
			man.body_model = g.model
			man.has_gun = true
			var brain = load("res://src/bodies/outlaw_brain.gd").new()
			brain.name = "Brain"
			brain.temper = g.temper
			brain.nerve = maxf(g.nerve, 0.7)  # (a fight that lasts the measure, not one that runs off)
			brain.proud = g.proud
			var friends: Array[StringName] = []
			for k in 3:
				if k != i:
					friends.append(StringName("%s_%d" % [town_life.GANG[k].id, c]))
			brain.friends = friends
			if folk:
				brain.places = folk.places
			man.add_child(brain)
			var at: Vector3 = spots[c][i]
			if ground:
				at.y = ground.height_at(at.x, at.z) + 0.05
			var other: Vector3 = spots[1 - c][0]
			man.enter(street, at, man.yaw_toward(at, other))
			crews[c].append(man)
			brains[c].append(brain)
	await _frames(60)
	for c in 2:
		for i in 3:
			brains[c][i].turn_on(crews[1 - c][i])
	await _frames(120)
	return {"crews": 6}


## A stick in the saloon's front and one in the doctor's (the valley's two spec buildings on Main
## Street), as the old street's blast scene puts one in each of three buildings.
func _valley_blast() -> Dictionary:
	var blast = load("res://src/blast/blast.gd")
	var out := {"sticks": []}
	var bs: Dictionary = street.get("buildings")
	for id in ["saloon", "doctor"]:
		var b: Node3D = bs.get(id)
		if b == null:
			continue
		var members: Array = b.find_children("*", "StructureMember", true, false)
		if members.is_empty():
			continue
		# The member nearest the street at about waist height: the front.
		var best: Node3D = null
		var best_d := INF
		var front := b.global_position + Vector3(0.0, 1.0, 0.0)
		front.z = 0.0
		for m: Node3D in members:
			var d := m.global_position.distance_to(front)
			if d < best_d:
				best_d = d
				best = m
		blast.detonate(street, best.global_position + Vector3(0, 0.3, 0), 0.2)
		out.sticks.append(id)
	return out


## The chaos round's slowdown (#1117, docs/playtests/2026-11-20-chaos.md finding 2): the gang
## shooting it out by the saloon, a bundle of three sticks in saloon B, and the general store set
## alight 15 s on; then each frame timed for `chaos_seconds`, a line a second (the second's mean and
## worst frame, the physics ticks a frame ran, the systems' share, members broken and burning, nodes)
## and the frames over --spikes with what each system took.
func _valley_chaos(player: Node3D) -> Dictionary:
	await _gunfight(player)
	var bs: Dictionary = street.get("buildings")
	return await _chaos(bs.get("saloon"), bs.get("general_store"))


## The same in the old town (where the playtest's bridge was, and the only world with a FireSystem):
## the gang turned on you, three sticks in the Saloon, the Store alight 15 s on.
func _town_chaos(player: Node3D) -> Dictionary:
	for n in street.find_children("*", "OutlawBrain", true, false):
		if n.has_method(&"turn_on"):
			n.turn_on(player)
	return await _chaos(street.get_node(^"Saloon"), street.get_node(^"Store"))


func _chaos(saloon: Node3D, store: Node3D) -> Dictionary:
	var prof = load("res://src/debug/prof.gd")
	var rec = main.get_node_or_null(^"BugRecorder")
	var ring = rec.perf if rec and rec.perf_on else null
	var members: Array = street.find_children("*", "StructureMember", true, false)
	var at := _middle(saloon)
	await physics_frame
	var stick = load("res://src/blast/dynamite_stick.gd").make(street, at, Vector3.ZERO, 0.05, 3)
	stick.light()
	print("chaos: three sticks at %s, %d members in the world" % [at, members.size()])
	prof.on = true
	prof.roll()
	var lit := false
	var frames := int(chaos_seconds * 60.0)
	var sec := {}
	var sec_frames := 0
	var sec_ms := 0.0
	var sec_worst := 0.0
	var sec_phys := 0.0
	var timeline := []
	var worst := {"frame_ms": 0.0}
	var last := Time.get_ticks_usec()
	var total_ms := 0.0
	var over_budget := 0
	var t_start := Engine.get_physics_frames()
	var i := 0
	var sec_ticks := 0
	var sec_start := 0
	while (Engine.get_physics_frames() - t_start < frames) if by_ticks else i < frames:
		var game := (Engine.get_physics_frames() - t_start) if by_ticks else i
		if not lit and game >= 15 * 60:
			lit = true
			var fire = load("res://src/fire/fire_system.gd").find(self)
			var m: Node = _nearest_timber(store, _middle(store), fire)
			if fire and m:
				fire.ignite(m)
			print("chaos: the store alight at %s (%s)" % [m.get(&"member_id") if m else "nothing", "fire" if fire else "no FireSystem"])
		var ticks0 := Engine.get_physics_frames()
		await process_frame
		i += 1
		prof.frame(1 << 30, 1e9)
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		total_ms += ms
		sec_ticks += Engine.get_physics_frames() - ticks0
		if catch_up_guard and ring:
			var row: Dictionary = ring.last_frame()
			load("res://src/main/catch_up.gd").after_frame(float(row.get("physics_ms", 0.0)), int(row.get("ticks", 0)))
		var phys := float(ring.last_frame().get("physics_ms", 0.0)) if ring else 0.0
		for k in prof.frame_ms:
			sec[k] = float(sec.get(k, 0.0)) + float(prof.frame_ms[k])
		sec_frames += 1
		sec_ms += ms
		sec_phys += phys
		sec_worst = maxf(sec_worst, ms)
		if ms > 33.3:
			over_budget += 1
		if spikes > 0.0 and ms > spikes:
			var parts := []
			for k in prof.frame_ms:
				if float(prof.frame_ms[k]) > 0.5 and not String(k).begins_with("n_") and not String(k).begins_with("q_"):
					parts.append("%s %.1f" % [k, float(prof.frame_ms[k])])
			print("   spike t %.1f: %.1f ms, %d ticks (physics %.1f): %s" % [game / 60.0, ms, Engine.get_physics_frames() - ticks0, phys, ", ".join(parts)])
		if ms > float(worst.frame_ms):
			worst = {"frame_ms": ms, "t": game / 60.0, "systems": prof.frame_ms.duplicate()}
		var game_now := (Engine.get_physics_frames() - t_start) if by_ticks else i
		if game_now - sec_start >= 60:
			sec_start = game_now
			var broken := 0
			var burning := 0
			for m: Node in members:
				if not is_instance_valid(m):
					continue
				if m.get(&"broken"):
					broken += 1
				if m.get(&"burning"):
					burning += 1
			# The loose bodies (a broken piece, a shard, a body thrown): all, and those Jolt still steps.
			var loose := 0
			var awake := 0
			for b: RigidBody3D in street.find_children("*", "RigidBody3D", true, false):
				loose += 1
				if not b.sleeping and not b.freeze:
					awake += 1
			var top := []
			for k in sec:
				if not String(k).begins_with("n_") and not String(k).begins_with("q_") and float(sec[k]) / sec_frames > 0.3:
					top.append([k, float(sec[k]) / sec_frames])
			top.sort_custom(func(a, b) -> bool: return a[1] > b[1])
			var row := {"t": game_now / 60.0, "avg_ms": sec_ms / sec_frames, "worst_ms": sec_worst,
					"physics_ms": sec_phys / sec_frames, "ticks_a_frame": float(sec_ticks) / sec_frames, "frames": sec_frames,
					"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
					"broken": broken, "burning": burning, "loose": loose, "awake": awake, "top": top.slice(0, 6)}
			timeline.append(row)
			var tops := []
			for t in row.top:
				tops.append("%s %.1f" % [t[0], t[1]])
			print("t %5.0f  frames %3d avg %6.1f  worst %6.1f  physics %6.1f  ticks %4.1f  nodes %5d  broken %4d burning %3d loose %4d awake %4d | %s" % [
					row.t, sec_frames, row.avg_ms, row.worst_ms, row.physics_ms, row.ticks_a_frame, row.nodes,
					broken, burning, loose, awake, ", ".join(tops)])
			sec = {}
			sec_ticks = 0
			sec_frames = 0
			sec_ms = 0.0
			sec_worst = 0.0
			sec_phys = 0.0
	prof.on = false
	var w_parts := []
	for k in worst.get("systems", {}):
		if float(worst.systems[k]) > 1.0:
			w_parts.append([k, float(worst.systems[k])])
	w_parts.sort_custom(func(a, b) -> bool: return a[1] > b[1])
	frames = i
	print("chaos: %d frames, mean %.1f ms, %d over 33 ms, worst %.1f ms at t %.1f: %s" % [frames, total_ms / frames,
			over_budget, worst.frame_ms, worst.get("t", 0.0), JSON.stringify(w_parts.slice(0, 8))])
	return {"mean_ms": total_ms / frames, "frames_over_33": over_budget, "worst": {"ms": worst.frame_ms, "t": worst.get("t", 0.0),
			"systems": w_parts.slice(0, 8)}, "timeline": timeline}


## The middle of a building's members, a metre over its floor.
func _middle(b: Node3D) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for m: Node3D in b.find_children("*", "StructureMember", true, false):
		sum += m.global_position
		n += 1
	var c := sum / maxf(n, 1)
	c.y = b.global_position.y + 1.0
	return c


## The building's unbroken timber nearest a point (what the bridge's `ignite X Y Z` takes).
func _nearest_timber(b: Node3D, at: Vector3, fire) -> Node:
	var best: Node = null
	var best_d := INF
	for m in b.find_children("*", "StructureMember", true, false):
		if m.broken or (fire and not fire.flammable(m)):
			continue
		var d: float = m.world_aabb().get_center().distance_to(at)
		if d < best_d:
			best_d = d
			best = m
	return best


## The collision bodies in the world (each a Jolt body, against project.godot's max_bodies) by what
## owns them: the valley's own children, the spec buildings, the grey-box town, the kit props, people.
func _bodies_census() -> Dictionary:
	var by := {}
	var kinds := {}
	var total := 0
	for n in street.find_children("*", "CollisionObject3D", true, false):
		total += 1
		var k: String = n.get_class()
		kinds[k] = int(kinds.get(k, 0)) + 1
		var owner_name := _body_owner(n)
		by[owner_name] = int(by.get(owner_name, 0)) + 1
	var keys := by.keys()
	keys.sort_custom(func(a, b) -> bool: return by[a] > by[b])
	var sorted := {}
	for k in keys:
		sorted[k] = by[k]
	return {"total": total, "max_bodies": ProjectSettings.get_setting("physics/jolt_physics_3d/limits/max_bodies", 0),
			"kinds": kinds, "by": sorted}


## What a body belongs to: a person, a kit prop (its prop id), a spec building, or the valley's child
## it hangs under (the ground, the railway, the markers' town by its child).
func _body_owner(n: Node) -> String:
	var p := n
	var kit := ""
	while p != null and p != street:
		var s = p.get_script()
		if s != null:
			var g: String = (s as Script).get_global_name()
			if g == "HumanBody":
				return "people"
			if g == "KitProp" and kit == "":
				kit = "kit:" + String(p.get(&"prop_id")) if p.get(&"prop_id") != null else "kit"
		if p.get_parent() == street:
			var top := String(p.name)
			if top == "Markers" and n != p:
				var q := n
				while q.get_parent() != p:
					q = q.get_parent()
				top = "Markers/" + String(q.name).rstrip("0123456789_")
			return top + (" (" + kit + ")" if kit != "" else "")
		p = p.get_parent()
	return "?"

