extends SceneTree
## Round 4's measurements (#1961): the unarmed player on a flat floor, headless at 60 Hz, one preset a run
## (experiments/locomotion/presets/NAME.json, the same dials the bridge's `preset` sets), a JSON of what it
## did: speeds, the time to 95% of a pace, stopping time and distance, steps a second, the head's travel
## (peak to peak, up and down and side to side), the most roll and pitch, the footfall to the head's low,
## and the motion's cost. Nothing is written to config/.
##
##   godot --headless --fixed-fps 60 -s res://tools/locomotion_measure.gd -- --preset=b --out=build/loco/b.json

var player
var preset := "control"
var out := "build/loco_measure.json"
var result := {}
var _max_roll := 0.0
var _max_pitch := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--preset="):
			preset = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			out = a.get_slice("=", 1)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		_max_roll = maxf(_max_roll, absf(player.motion.head_turn.z))
		_max_pitch = maxf(_max_pitch, absf(player.motion.head_turn.x))


func _apply(name: String) -> void:
	var path := "res://experiments/locomotion/presets/%s.json" % name
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	var k := LocomotionTuning.current()
	for n: String in (d.get("loco", {}) as Dictionary):
		k.set(n, float(d.loco[n]))
	for n: String in (d.get("player", {}) as Dictionary):
		player.tuning.set(n, float(d.player[n]))


## Rested: a run winds him (PlayerComposure), and a winded run sags; every trial starts fresh.
func _fresh() -> void:
	player.composure.winded = 0.0


func _hold(move: float, run: bool) -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"move_back")
	Input.action_release(&"run")
	if move > 0.0:
		Input.action_press(&"move_forward", move)
	if run:
		Input.action_press(&"run")


## Speed up from rest to `move`/`run`: the time to 95% of where it settles, and the settled speed.
func _accelerate(move: float, run: bool) -> Dictionary:
	_hold(0.0, false)
	await _frames(90)
	_fresh()
	_hold(move, run)
	var t := 0
	var v95_t := -1.0
	var top := 0.0
	for i in 150:
		await _frames(1)
		top = maxf(top, player.get_horizontal_speed())
		t += 1
	var target := top
	# (Again from rest, timing the 95%.)
	_hold(0.0, false)
	await _frames(90)
	_fresh()
	_hold(move, run)
	for i in 150:
		await _frames(1)
		if v95_t < 0.0 and player.get_horizontal_speed() >= 0.95 * target:
			v95_t = float(i + 1) / 60.0
	return {"speed": snappedf(target, 0.01), "t95": snappedf(v95_t, 0.01)}


## Let go from the pace now held: the time and the distance to a stop.
func _stop() -> Dictionary:
	var from: Vector3 = player.global_position
	_hold(0.0, false)
	var frames := 0
	while player.get_horizontal_speed() >= 0.05 and frames < 300:
		await _frames(1)
		frames += 1
	return {"s": snappedf(frames / 60.0, 0.01), "m": snappedf(player.global_position.distance_to(from), 0.01)}


## Steady at a pace for 3 s: steps a second, the head's travel and the footfall to its low.
func _steady(move: float, run: bool) -> Dictionary:
	_fresh()
	_hold(move, run)
	await _frames(240)
	var s0: float = player.motion.steps
	var lo := Vector3(9, 9, 9)
	var hi := Vector3(-9, -9, -9)
	var trace: Array[float] = []
	var falls: Array[int] = []
	for i in 180:
		await _frames(1)
		var h: Vector3 = player.motion.head_pos
		lo = Vector3(minf(lo.x, h.x), minf(lo.y, h.y), minf(lo.z, h.z))
		hi = Vector3(maxf(hi.x, h.x), maxf(hi.y, h.y), maxf(hi.z, h.z))
		trace.append(h.y)
		if player.motion.footfall:
			falls.append(i)
	# From each footfall to the lowest the head gets before the next one.
	var delays: Array[float] = []
	for j in falls.size() - 1:
		var lowest := 9.0
		var at := 0
		for i in range(falls[j], falls[j + 1]):
			if trace[i] < lowest:
				lowest = trace[i]
				at = i - falls[j]
		delays.append(at * 1000.0 / 60.0)
	var mean_delay := 0.0
	for d in delays:
		mean_delay += d
	mean_delay /= maxf(delays.size(), 1)
	return {"steps_s": snappedf((player.motion.steps - s0) / 3.0, 0.01),
			"vertical_mm": snappedf((hi.y - lo.y) * 1000.0, 0.1), "lateral_mm": snappedf((hi.x - lo.x) * 1000.0, 0.1),
			"footfall_to_low_ms": snappedf(mean_delay, 1.0)}


func _run() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1000, 1, 1000)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	arena.add_child(floor_body)
	player = load("res://scenes/player.tscn").instantiate()
	arena.add_child(player)
	await _frames(10)
	_apply(preset)
	var k := LocomotionTuning.current()
	k.arms_walk = 0.0
	k.arms_jog = 0.0
	k.arms_sprint = 0.0
	var jog: float = k.jog_speed / player.tuning.run_speed
	result = {"preset": preset}
	var walk := await _accelerate(1.0, false)
	result["walk_speed"] = walk.speed
	result["walk_t95_s"] = walk.t95
	result["walk_stop"] = await _stop()
	var run := await _accelerate(1.0, true)
	result["sprint_speed"] = run.speed
	result["sprint_t95_s"] = run.t95
	result["sprint_stop"] = await _stop()
	await _frames(60)
	_max_roll = 0.0
	_max_pitch = 0.0
	result["walk"] = await _steady(1.0, false)
	result["jog"] = await _steady(jog, true)
	result["sprint"] = await _steady(1.0, true)
	# A reversal at a run: forward, then back at once: the time to turn round and the distance it carries on.
	_fresh()
	_hold(1.0, true)
	await _frames(180)
	var rv0: Vector3 = player.global_position
	_hold(0.0, false)
	Input.action_press(&"move_back")
	var rf := 0
	while player.get_horizontal_speed() > 0.3 and rf < 300 or player.velocity.dot(-player.global_basis.z) > 0.0 and rf < 300:
		await _frames(1)
		rf += 1
	result["reversal_run"] = {"s": snappedf(rf / 60.0, 0.01), "m": snappedf(player.global_position.distance_to(rv0), 0.01)}
	_hold(0.0, false)
	await _frames(120)
	result["max_roll_deg"] = snappedf(_max_roll, 0.01)
	result["max_pitch_deg"] = snappedf(_max_pitch, 0.01)
	# The motion's cost: a step of PlayerMotion in a tight loop (µs, this machine).
	var m := PlayerMotion.new()
	var t0 := Time.get_ticks_usec()
	for i in 20000:
		m.step(player.tuning, 1.0 / 60.0, Vector3(0, 0, -5.0 - sin(i * 0.01)), true, false, false, 0.0, 0.0)
	result["motion_step_us"] = snappedf((Time.get_ticks_usec() - t0) / 20000.0, 0.1)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	f.close()
	print(JSON.stringify(result))
	quit()
