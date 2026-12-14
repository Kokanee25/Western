extends TestCase
## Locomotion's layers 1-5 (#1927, docs/briefs/locomotion.md): the rules each layer keeps, not its
## quality (the films judge that). The pace and the steps a second are what they were (layers 1-2: the
## footsteps' noise counts on them); setting off, the first foot comes down soon; a stop ends on a foot,
## a run's on a plant; walking the head is lowest at the heel strike, running mid-stance; a stop carries
## the head on and brings it back; stairs shorten the steps, never past a sprint's cadence; the
## footsteps never play the same take twice running; the arms' dials can hide them at every pace.

const ACTIONS := [&"move_forward", &"move_back", &"move_left", &"run"]

var arena: Node3D
var player: Player


func before_each() -> void:
	arena = Node3D.new()
	arena.name = "Arena"
	get_tree().root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	arena.add_child(floor_body)
	player = load("res://scenes/player.tscn").instantiate()
	arena.add_child(player)
	await physics_frames(10)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	var k := LocomotionTuning.current()
	k.arms_walk = 0.0
	k.arms_jog = 0.45
	k.arms_sprint = 1.0
	arena.queue_free()
	await physics_frames(2)


## Footfalls a second, held at a pace for 3 s.
func _cadence(run: bool) -> float:
	Input.action_press(&"move_forward")
	if run:
		Input.action_press(&"run")
	await wait_until(func() -> bool: return player.get_horizontal_speed() > (player.tuning.run_speed if run else player.tuning.walk_speed) * 0.99, 300)
	var from := player.motion.steps
	await physics_frames(180)
	return (player.motion.steps - from) / 3.0


func test_the_steps_a_second_are_unchanged() -> void:
	# (Layer 2 keeps the cadence: the noise people hear comes a footfall at a time.)
	var t := player.tuning
	check_near(await _cadence(false), t.walk_speed / t.step_walk, 0.05, "walking, %.2f steps a second" % (t.walk_speed / t.step_walk))
	check_near(await _cadence(true), t.run_speed / t.step_run, 0.05, "running, %.2f steps a second" % (t.run_speed / t.step_run))


func test_setting_off_the_first_foot_comes_down_soon() -> void:
	var first := -1
	Input.action_press(&"move_forward")
	for i in 60:
		await get_tree().physics_frame
		if player.motion.footfall:
			first = i
			break
	check(first > 0 and first < 33, "the first footfall %.2f s after setting off (a short first step)" % (first / 60.0))


func _stop_from(run: bool) -> Dictionary:
	Input.action_press(&"move_forward")
	if run:
		Input.action_press(&"run")
	await physics_frames(150)
	# (Caught mid-step: the foot that's in the air comes down.)
	await wait_until(func() -> bool: return fposmod(player.motion.steps, 1.0) > 0.45, 60)
	Input.action_release(&"move_forward")
	Input.action_release(&"run")
	var kinds := []
	for i in 120:
		await get_tree().physics_frame
		if player.motion.footfall:
			kinds.append(player.motion.footfall_kind)
	return {"kinds": kinds, "phase": fposmod(player.motion.steps, 1.0)}


func test_a_walks_stop_ends_on_a_foot() -> void:
	var r := await _stop_from(false)
	check(r.phase == 0.0, "stopped, the stride's finished: on a foot, not frozen mid-step (%.2f)" % r.phase)
	check(&"settle" in r.kinds, "the trailing foot set down (%s)" % str(r.kinds))
	check(not (&"plant" in r.kinds), "a walk's stop is no plant")


func test_a_runs_stop_is_a_plant() -> void:
	var r := await _stop_from(true)
	check(r.phase == 0.0, "stopped from a run, on a foot (%.2f)" % r.phase)
	check(r.kinds.count(&"plant") == 1, "one plant (%s)" % str(r.kinds))


## The phase of the step (0..1) where the head is lowest, over two seconds at a pace.
func _low_phase(run: bool) -> float:
	Input.action_press(&"move_forward")
	if run:
		Input.action_press(&"run")
	await physics_frames(240)
	var bins := PackedFloat32Array()
	var counts := PackedInt32Array()
	bins.resize(20)
	counts.resize(20)
	for i in 120:
		await get_tree().physics_frame
		var b := int(fposmod(player.motion.steps, 1.0) * 20.0) % 20
		bins[b] += player.motion.head_pos.y
		counts[b] += 1
	var lowest := 0
	for b in 20:
		if counts[b] > 0 and (counts[lowest] == 0 or bins[b] / counts[b] < bins[lowest] / counts[lowest]):
			lowest = b
	return (lowest + 0.5) / 20.0


func test_walking_the_head_is_lowest_at_the_heel_running_mid_stance() -> void:
	var walk := await _low_phase(false)
	check(walk < 0.25 or walk > 0.9, "walking, lowest just after the heel strikes (phase %.2f)" % walk)
	Input.action_release(&"move_forward")
	await physics_frames(90)
	var run := await _low_phase(true)
	check(run > 0.15 and run < 0.5, "running, lowest mid-stance, after the foot lands (phase %.2f)" % run)


func test_a_stop_carries_the_head_on_and_back() -> void:
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await physics_frames(150)
	Input.action_release(&"move_forward")
	Input.action_release(&"run")
	var ahead := 0.0
	var nod := 0.0
	for i in 40:
		await get_tree().physics_frame
		ahead = minf(ahead, player.motion.head_pos.z)
		nod = minf(nod, player.motion.head_turn.x)
	check(ahead < -0.01, "braking, the head carries on ahead (%.1f cm)" % (-ahead * 100.0))
	check(ahead > -0.05, "...a few cm, no more (%.1f cm)" % (-ahead * 100.0))
	check(nod < -0.3, "and nods (%.2f°)" % nod)
	await physics_frames(120)
	check(absf(player.motion.head_pos.z) < 0.003, "then it's back (%.1f mm)" % (player.motion.head_pos.z * 1000.0))


func test_stairs_shorten_the_steps_never_past_a_sprints_cadence() -> void:
	var m := PlayerMotion.new()
	var k := m.loco
	var t := PlayerTuning.new()
	m.grade = 0.0
	check_near(m._step_on_grade(k, 1.0, 1.4), 1.0, 0.001, "level, the step is the step")
	m.grade = 0.7
	check_near(m._step_on_grade(k, 1.0, 1.4), k.stair_step, 0.001, "on a stair, two treads a step (%.2f m)" % k.stair_step)
	m.grade = -0.7
	check_near(m._step_on_grade(k, 1.0, 1.4), k.stair_step, 0.001, "going down the same")
	var fast := m._step_on_grade(k, 1.0, t.walk_speed)
	check(t.walk_speed / fast <= k.max_cadence + 0.001, "at a walk's pace, %.1f steps a second at most (%.2f)" % [k.max_cadence, t.walk_speed / fast])


func test_the_footsteps_never_play_the_same_take_twice_running() -> void:
	var takes := []
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	for i in 300:
		await get_tree().physics_frame
		if player.motion.footfall:
			takes.append(player._step_take)
	check(takes.size() >= 12, "%d footsteps heard" % takes.size())
	var repeats := 0
	for i in range(1, takes.size()):
		if takes[i] == takes[i - 1]:
			repeats += 1
	check(repeats == 0, "no take twice running (%s)" % str(takes))
	check(takes.max() != takes.min(), "and more than one take")


func test_the_arms_dials_hide_them_at_every_pace() -> void:
	var k := LocomotionTuning.current()
	var t := player.tuning
	check(k.arms_at(t, t.walk_speed) == k.arms_walk, "at a walk, arms_walk")
	check_near(k.arms_at(t, k.jog_speed), k.arms_jog, 0.001, "at a jog, arms_jog")
	check_near(k.arms_at(t, t.run_speed), k.arms_sprint, 0.001, "at a sprint, arms_sprint")
	k.arms_walk = 0.0
	k.arms_jog = 0.0
	k.arms_sprint = 0.0
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	var most := 0.0
	for i in 200:
		await get_tree().physics_frame
		most = maxf(most, player.arm_swing.amount)
	check(most == 0.0, "all three at 0, running empty-handed shows no arm (%.2f)" % most)
