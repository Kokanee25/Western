class_name FrameBudget
extends Resource
## What each part of the frame may cost (config/frame_budget.tres; CLAUDE.md "Frame budget"):
## milliseconds a frame at 60 fps on one 3.25 GHz core (Sean's Shadow), with headroom under
## 16.7. `tools/perf_bench.gd` reports every scene against it (the "budget" lines); Prof's timers
## are summed into these parts by `parts`. The physics engine and render CPU aren't script timers:
## the bench measures the engine by pausing the physics server for a stretch, and render CPU only
## with --render (a real or software GPU).

## part -> ms a frame on the 3.25 GHz core.
@export var budgets := {
	&"people": 4.0, &"physics": 2.0, &"structures": 1.0, &"fire_effects": 2.0,
	&"render_cpu": 4.0, &"else": 1.0,
}
## Rows measured and shown but held to no number of their own (Sean's A on #2159): `engine`, the engine's own
## work between our scripts (`engine_ms`), which our cuts can't reach. It still counts in `total`.
@export var shown: Array[StringName] = [&"engine"]
## The whole frame (every part, the engine's own too).
@export var total := 14.0
## part -> Prof systems (timer names) summed into it; anything not listed is "else".
@export var parts := {
	&"people": [&"people_body", &"people_skeleton", &"senses", &"outlaw_brain", &"civilian_brain",
			&"player", &"town_life", &"valley_folk", &"blood", &"cloth", &"mop", &"faces", &"people_prep", &"people_pose_native", &"people_bands",
			&"card_game", &"saloon_room", &"band", &"garment", &"glove_handoff", &"hostage_brain", &"men_sounds", &"weather_town"],
	&"structures": [&"structures", &"voxels", &"ballistics", &"floor_marks", &"rubble_rest", &"spawn_queue", &"settle_queue",
			&"shadow_set", &"kit_blast", &"kit_balance", &"town_memory"],
	&"fire_effects": [&"fire", &"fire_look", &"smoke", &"dynamite", &"char_looks", &"weather", &"weather_sky"],
}
## Timers taken inside another one (a system's own parts: the fire's tick and loads inside `fire`,
## a settle's rounds, the analysis's steps, a brain's look for fire): already in their system's
## time, so in no part (each was counted again in "else": the blaze's "else" was mostly the fire's
## own tick, #434). By prefix, and by name; `people_prep_sum` is the workers' summed time.
@export var inside_prefixes: Array[String] = ["fire_", "smoke_", "blast_", "cut_", "settle_", "bu_", "analysis_", "rr_"]
## (#1323: the train's own steps are inside `train`; `sight_sync` inside whichever system asks Sight first
## in a tick. Each was counted again in "else". #1439: `people_grid`, the shared list, inside the first look's `senses`.
## #2145: `people_sight`, inside `people_bands`, was in people twice.)
@export var inside: Array[StringName] = [&"lines_senses", &"people_sight", &"people_grid", &"civ_fire_look", &"people_prep_sum", &"card_say",
		&"train_strike", &"train_carry", &"train_bridge", &"train_lookout", &"train_rails", &"sight_sync"]
## The hard rooms' head count (#1781, sixty-people step 19; Sean's F on #1773): the most people the town may have
## in one hall at once (by the book's hall: a block's `in` or its spot's `hall`), and in the valley, where a
## full room's whole frame (every part, render CPU too) passes `total` at Sean's. Measured (the brief's step
## 19): with the renderer on the main thread (as the game is set) no count fits, the Silver Spike empty
## ~15.8 ms (render CPU ~7 of it, ~9,000 draws); with the renderer on its own thread it fits at about 30.
## PROPOSED, these are the render thread's numbers, for Sean's answer (#1783). tests/test_crowd_frame.gd holds
## the town's book to them; perf_bench's rr_crowd fills the Railroad Saloon to its cap unless --townsfolk.
@export var room_caps := {&"railroad_saloon": 30}
## The town's head count at night (night's whole frame: +11 over the book's 28 fits with the render thread).
@export var town_cap := 39
## Memory (#1259, Sean 2026-11-25: "the buildings are taking too much memory"): what a building may cost a
## member, in KB of Godot's static memory (tools/member_memory.gd builds one alone and takes it apart;
## tests/test_member_memory.gd holds the hotel to it), and the valley's peak RSS on load with every
## building placed, in MB (perf_bench's `memory` line after the valley's load). Headless the rendering
## server keeps each mesh's arrays in RAM (a GPU keeps them in video memory): both count them.
@export var kb_per_member := 15.0
## Back at 4,096 after the hotel's 4,352 (#2121). Two readings, both held to it: on load (`memory`), and once
## every building's first analysis is in (`memory_warmed`, a second or so into play), which nothing read
## before: 5,244 MB on main then, against 4,135 on load.
@export var valley_peak_mb := 4096.0
## What the suite holds a building to until the cuts reach `kb_per_member` (#1259's handover): the
## measured cost with a little headroom, so a change that adds memory a member fails the build.
## The dressed hotel 22.0 -> 17.0, built in a run of its own (#2121: the support graph packed, the wood scans' normals in BC5, the
## furniture's resting nodes freed). 17.0 -> 14.7 (#2209: a board in a batch of instances holds what its
## mesh is made from, not the mesh; the box meshes' cache holds weakly). 14.7 -> 14.5 (#2209's second
## piece: no batch keeps its arrays once the shadow is built).
## The test makes one of each of its props first (#2178): their models and maps, loaded once for the town, aren't its members'.
@export var kb_per_member_held := 15.0
## A member at rest as a row (#2200: StructureSleep), a dressed building's every member counted, in KB of
## Godot's static memory (its row, its cell's shape, and what its building keeps for it: its mesh, its
## place in the batches and the graph). tests/test_member_memory.gd holds the hotel to it: 14.2 whole,
## 9.4 to 9.8 at rest, measured in turn; 11.7 whole and 7.4 at rest once its boards' meshes went (#2209);
## 11.6 and 7.3 without the batches' kept arrays; 11.6 and 6.6 with a resting board's values columns of
## its table (#2209's tenth piece), 5.4 to 5.6 measured after other files.
@export var kb_per_resting_member_held := 7.2
## The valley's warmed peak RSS with the planned town's sixteen more buildings stood in at about their
## member counts (#2200; `tools/town_memory_run.gd -- --stand-ins --no-run --guard`, the nightly), in MB:
## held to what's reached (4,688 after #2200, 4,949 with every building whole; 4,457 after #2209's first
## piece; 4,346 to 4,359 after its second, of which Godot's own count is 3,643; 4,222 to 4,249 with the kit
## props' meshes shared, own count 3,656; 4,173 to 4,181 with their members' meshes and dress layers shared
## too, own count 3,585; 4,081 to 4,099 over six runs, at `valley_peak_mb`, with the analysis's kept loads
## and the rows' board values packed, own count 3,508; 4,061 to 4,071 with what the analysis found kept
## packed by graph row, own count 3,497; 4,067 to 4,078 with the loads handed down one packed list a
## building, own count 3,490; 4,059 to 4,068 with a light reading resting boards from their rows, own count
## 3,488), the step to `valley_peak_mb`.
@export var town_peak_held_mb := 4100.0
## This workspace's core against Sean's (2.1 / 3.25 GHz): the bench scales its wall-clock numbers
## by this before comparing them with the budgets.
@export var clock_scale := 0.65
## The probe's time (`probe_us`) on this workspace's core, where `clock_scale` holds (#1580: 1,111-1,163 us
## over fifteen calls, 2026-12-05).
@export var probe_ref_us := 1120.0

## Saloon B at night with its crowd (perf_bench `--scene=night --gate`, the nightly's `saloon_b_people` leg):
## the bench's night is a payday, and since #2206 the room's crowd is the town's own, 22 men with the nine who
## come in, 19 to 21 of them near you: more than the 17 it had with 12 stand-ins on the street when the room
## held 13, so the gate adds none. The most its rows may read, ms, by the least of the bench's windows, this
## machine's speed (`gate_scale`: its rays probe against `rays_ref_us`) and the least of the nightly's two
## runners (`tools/gate_verdict.py`). Not the budgets, and set for GitHub's runners, where the gate runs.
## `else_engine` is "else" and `engine` together, what "else" was before #2159, so nothing of ours can hide in
## the engine's row.
## **How it reads (#2228, twenty runners on one commit, 2026-12-24):** people 2.23 to 3.23 on nineteen (mean
## 2.80) and 3.83 on one whose neighbours were busy; else_engine 1.30 to 2.11, and 2.69 on that one. Scaled by
## the script probe, as it was till then, the twenty read people 2.25 to 3.64: the fastest kind of runner read
## 3.42 to 3.77 on four nights and runs and was over on three, the same room (the 3.77 was first put down to
## three stand-ins, wrongly). Between runners of one kind a reading still moves by a sixth: the room's own
## evening is not the same twice.
@export var saloon_night_gate := {&"people": 3.6, &"else_engine": 2.8}
## The rays probe (`probe_rays_us`, from the bench's spot in saloon B at night) that reads as 1.0: where the
## twenty runners of 2026-12-24 (5,938 to 9,398 us, median 7,760) have the mean they had by the script probe
## (people 2.80), so the gate's limits mean what they meant.
@export var rays_ref_us := 7950.0

static var _machine := 0.0


## The gate's speed factor for this machine: how its rays probe (`rays_us`) stands to `rays_ref_us`, held to
## a sensible range (a probe gone wrong moves no gate by more than half). 1.0 with no probe.
func gate_scale(rays_us: float) -> float:
	if rays_us <= 0.0 or rays_ref_us <= 0.0:
		return 1.0
	return clampf(rays_ref_us / rays_us, 0.6, 1.6)


## `clock_scale` for the machine this runs on (#1580, Sean's A: CI's shared runners are slower than
## this workspace, and four men playing cards came out 0.62 ms over a 0.5 ms budget there, 0.3 here):
## the probe timed here against `probe_ref_us`, so a slower machine's milliseconds count for less.
## Timed once a run (static). Use it where a test holds wall-clock ms to a budget.
func machine_scale() -> float:
	if _machine <= 0.0:
		var here := probe_us()
		_machine = clock_scale * (probe_ref_us / here if probe_ref_us > 0.0 and here > 0.0 else 1.0)
		_machine = clampf(_machine, clock_scale * 0.4, clock_scale * 1.5)
		print("FrameBudget: this machine's probe %.0f us (this workspace's %.0f): scale %.3f" % [here, probe_ref_us, _machine])
	return _machine


## A fixed piece of script work like a brain's tick (vectors, a dictionary, an array), its best time
## of `runs` short runs (a hundred: ~0.1 s) in microseconds: the least the machine needs for it, a busy runner's stalls left out.
static func probe_us(runs := 100) -> float:
	var best := INF
	for run in runs:
		var t0 := Time.get_ticks_usec()
		var d := {}
		var a: Array[Vector3] = []
		var v := Vector3(0.3, 1.0, -0.7)
		for i in 4000:
			v = (v.cross(Vector3.UP) + Vector3(i % 7, 0.5, -1.0)).normalized() * 1.0001
			d[i % 97] = v.length_squared() + float(d.get((i * 31) % 97, 0.0))
			if i % 4 == 0:
				a.append(v)
		if a.size() != 1000 or d.size() != 97:
			push_error("FrameBudget: the probe went wrong")
		best = minf(best, float(Time.get_ticks_usec() - t0))
	return best


## The gate's machine probe (#2228): `n` rays through `space` from `from`, round the compass and a little down
## (the people's sight, cover and footing), the best of `runs`, us. The same scene from the same spot is the
## same work on any machine, and it is the work a crowd's frame is made of: over twenty of GitHub's runners on
## one commit (2026-12-24) the people row over this probe varied by 9% (the busy runner left out), over the
## script probe (`probe_us`) by 16%, as much as with no probe at all: that one calls the newest Xeons 1.8x the
## EPYCs, whose people rows were 1.2x apart. Probes of engine calls (the same as the script's) and of memory
## (worse) were tried on the first ten and dropped.
static func probe_rays_us(space: PhysicsDirectSpaceState3D, from: Vector3, n := 1500, runs := 8) -> float:
	var best := INF
	for run in runs:
		var t0 := Time.get_ticks_usec()
		var hits := 0
		for i in n:
			var a := TAU * float(i) / float(n) * 7.0
			var to := from + Vector3(cos(a), -0.15 * float(i % 5), sin(a)) * 18.0
			var q := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
			if not space.intersect_ray(q).is_empty():
				hits += 1
		best = minf(best, float(Time.get_ticks_usec() - t0))
	return best


## The engine's own share of a frame (ms): the stretches where none of our frame scripts run (`gaps`: from the last
## physics script to the first process script, and from the last process script to the next tick's first), less
## the physics server's step and render CPU, which have their rows, and less our own timers that ran in them
## (`timed`: a signal's or a deferred call's). Never more than the frame has left once every part is out
## (`rest`). A deferred call of ours that no timer covers is still in here.
static func engine_ms(gaps: float, physics: float, render_cpu: float, timed: float, rest: float) -> float:
	return clampf(gaps - physics - render_cpu - timed, 0.0, maxf(rest, 0.0))


## Which part a Prof system belongs to (&"" for a count, not a time: `q_*` lines, `n_*`; and for
## a timer inside another, `inside`).
func part_of(system: StringName) -> StringName:
	if String(system).begins_with("q_") or String(system).begins_with("n_") or inside.has(system):
		return &""
	for pre in inside_prefixes:
		if String(system).begins_with(pre):
			return &""
	for p: StringName in parts:
		if (parts[p] as Array).has(system):
			return p
	return &"else"
