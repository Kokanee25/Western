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
			&"shadow_set", &"kit_blast", &"kit_balance"],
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
## furniture's resting nodes freed).
@export var kb_per_member_held := 17.5
## This workspace's core against Sean's (2.1 / 3.25 GHz): the bench scales its wall-clock numbers
## by this before comparing them with the budgets.
@export var clock_scale := 0.65
## The probe's time (`probe_us`) on this workspace's core, where `clock_scale` holds (#1580: 1,111-1,163 us
## over fifteen calls, 2026-12-05).
@export var probe_ref_us := 1120.0

## Saloon B at night with its crowd (perf_bench `--scene=night --gate`, the nightly's `saloon_b_people` leg):
## the bench's night is a payday, and since #2206 the room's crowd is the town's own, 22 men with the nine who
## come in, 19 of them near you, so the gate adds no stand-ins (till then 12 on the street outside, 17 near;
## with 3 more, 22 near, GitHub's runner read people 3.77, 2026-12-23): the most its rows may read, ms at Sean's core, by the least of the bench's
## windows and this machine's speed (`machine_scale`). Not the budgets, and set for GitHub's runner, where the gate
## runs. `else_engine` is "else" and `engine` together, what "else" was before #2159, so nothing of ours can hide
## in the engine's row: it read 2.51-3.05 and 1.80-2.35 as #2145 left it, 2.28-3.07 and 1.36-2.11 after #2160 (three runs each,
## 2026-12-22): 2.8 is the highest of those and a third. Before #2145 main cost 1.2x the people and 1.8x the "else". Another machine reads otherwise (#2145's container, probe 875 us: 4.9 and 4.0).
@export var saloon_night_gate := {&"people": 3.6, &"else_engine": 2.8}

static var _machine := 0.0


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


## Three more probes, each the best of a few runs (us), for holding `machine_scale` to what a crowd's frame
## really costs from machine to machine (#2228: the script probe alone called a fast runner 1.9x a slow one
## when the saloon's people row differed by 1.25x, and the gate went red or green by the runner it got).
## Calls: engine objects' properties and methods, StringName-keyed dictionaries, a Callable: a brain's glue.
static func probe_calls_us(runs := 40) -> float:
	var best := INF
	var n := Node3D.new()
	var keys: Array[StringName] = [&"post", &"state", &"mood", &"near", &"told", &"hour", &"who"]
	var d := {}
	for k: StringName in keys:
		d[k] = Vector3.ONE
	var add := func(a: float, b: float) -> float: return a + b * 0.5
	for run in runs:
		var t0 := Time.get_ticks_usec()
		var x := 0.0
		for i in 3000:
			n.position = n.position + Vector3(0.001, 0.0, 0.002)
			x += n.position.distance_to(d[keys[i % 7]])
			n.rotation.y = wrapf(n.rotation.y + 0.01, -PI, PI)
			x = add.call(x, n.basis.z.x)
			d[keys[(i * 3) % 7]] = n.transform.origin if i % 16 == 0 else d[keys[i % 7]]
		best = minf(best, float(Time.get_ticks_usec() - t0))
		if is_nan(x):
			push_error("FrameBudget: the calls probe went wrong")
	n.free()
	return best


## Memory: a scatter through 32 MB, more than a core's cache: what a busy frame's misses cost here.
static func probe_memory_us(runs := 12) -> float:
	var a := PackedInt64Array()
	a.resize(1 << 22)
	for i in a.size():
		a[i] = i & 1023
	var best := INF
	var mask := a.size() - 1
	for run in runs:
		var t0 := Time.get_ticks_usec()
		var sum := 0
		var at := run * 7919
		for i in 60000:
			at = (at * 1103515245 + 12345) & mask
			sum += a[at]
		best = minf(best, float(Time.get_ticks_usec() - t0))
		if sum < 0:
			push_error("FrameBudget: the memory probe went wrong")
	return best


## Rays: `n` of them through `space` from `from`, round the compass and a little down (the people's sight,
## cover and footing). The same scene from the same spot is the same work on any machine.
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
