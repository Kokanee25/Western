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


# --- #1936: weight, footsteps, the sprinting arms, the restrained sprint carry ---

func test_the_footsteps_have_eight_takes_a_surface_and_clothes_and_leather() -> void:
	for surface in ["dirt", "boards"]:
		for i in 8:
			check(StringName("step_%s_%d" % [surface, i]) in SynthSounds.ALL, "step_%s_%d is made ahead" % [surface, i])
	for id in [&"scuff_dirt", &"scuff_boards", &"cloth_0", &"cloth_3", &"leather_0", &"leather_3"]:
		check(id in SynthSounds.ALL and SynthSounds.get_sound(id) != null, "%s exists" % id)
	var seen := {}
	var takes := []
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	for i in 900:
		await get_tree().physics_frame
		if player.motion.footfall:
			seen[player._step_take] = true
			takes.append(player._step_take)
	check(seen.size() >= 6, "at least six of the eight takes heard in a run (%d)" % seen.size())
	var near_repeats := 0
	for i in range(2, takes.size()):
		if takes[i] == takes[i - 2]:
			near_repeats += 1
	check(near_repeats == 0, "never the take before last either (%s)" % str(takes))


func test_the_dirt_takes_are_softer_than_the_boards() -> void:
	# Dirt: a slow attack, no hard transient (Sean: "a pronounced repetitive impact on dirt").
	var d := SynthSounds.get_sound(&"step_dirt_0").data
	var b := SynthSounds.get_sound(&"step_boards_0").data
	var rise := func(bytes: PackedByteArray) -> float:
		var first := 0.0
		var peak := 0.0
		for i in range(0, bytes.size() - 1, 2):
			var v := absf(float(bytes.decode_s16(i))) / 32768.0
			peak = maxf(peak, v)
			if i < 2 * 44100 * 0.003:
				first = maxf(first, v)
		return first / maxf(peak, 0.0001)
	check(rise.call(d) < rise.call(b), "dirt's first 3 ms are quieter against its peak than the boards' (%.2f, %.2f)" % [rise.call(d), rise.call(b)])


func test_a_stop_settles_readably_and_the_bob_is_no_bigger() -> void:
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return player.get_horizontal_speed() > player.tuning.walk_speed * 0.99, 300)
	var lo := 9.0
	var hi := -9.0
	for i in 120:
		await get_tree().physics_frame
		lo = minf(lo, player.motion.head_pos.y)
		hi = maxf(hi, player.motion.head_pos.y)
	check(hi - lo < 0.045, "walking, the head's peak to peak is %.1f mm (no more than before)" % ((hi - lo) * 1000.0))
	Input.action_release(&"move_forward")
	var low := 9.0
	for i in 90:
		await get_tree().physics_frame
		low = minf(low, player.motion.head_pos.y)
	check(low < -0.003, "the stop's last foot dips the head %.1f mm: readable" % (-low * 1000.0))
	check(low > -0.05, "and not big")


func test_a_step_up_is_met_with_a_dip_not_only_the_eyes_lag() -> void:
	var m := PlayerMotion.new()
	m.stepped(0.25)
	var low := 0.0
	var t := player.tuning
	for i in 40:
		m.step(t, 1.0 / 60.0, Vector3.ZERO, true, false, false, 0.0, 0.0)
		low = minf(low, m.head_pos.y)
	m = PlayerMotion.new()
	m.loco = LocomotionTuning.new()
	m.loco.step_up_dip = 0.0
	m.stepped(0.25)
	var lag_only := 0.0
	for i in 40:
		m.step(t, 1.0 / 60.0, Vector3.ZERO, true, false, false, 0.0, 0.0)
		lag_only = minf(lag_only, m.head_pos.y)
	check(low < lag_only - 0.003, "the lift gives a compression beyond the lag's (%.3f vs %.3f m)" % [low, lag_only])


func test_the_sprint_carry_travels_a_third_less() -> void:
	# Before #1936 the rifle's run pose was 0.058 m and 17.9° (the length of its change) from its walk's.
	for kind in [&"rifle", &"pistol"]:
		var c := GunCarry.new(kind)
		var dpos := (c.vec("run_pos") - c.vec("walk_pos")).length()
		var drot := (c.vec("run_rot") - c.vec("walk_rot")).length()
		var old_pos := 0.0583 if kind == &"rifle" else 0.0640
		var old_rot := 20.7 if kind == &"rifle" else 15.6
		check(dpos <= old_pos * 0.7, "%s: the run pose is %.3f m from the walk's (was %.3f)" % [kind, dpos, old_pos])
		check(drot <= old_rot * 0.72, "%s: and %.1f° (was %.1f°)" % [kind, drot, old_rot])


func test_the_sprinting_arms_are_asymmetric_with_loose_fists() -> void:
	var k := LocomotionTuning.current()
	k.arms_sprint = 1.0
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await wait_until(func() -> bool: return player.get_horizontal_speed() > player.tuning.run_speed * 0.99, 300)
	var differ := 0
	var open_max := 0.0
	for i in 240:
		await get_tree().physics_frame
		var tor := player.motion.torso
		if absf(absf(tor.arm_pos[0].z) - absf(tor.arm_pos[1].z)) > 0.003:
			differ += 1
		open_max = maxf(open_max, absf(tor.fist[0]))
	check(differ > 100, "the two fists don't travel alike (%d of 240 frames)" % differ)
	check(open_max > 0.3, "the fists open and close through the stride (%.2f)" % open_max)
	check(k.curl_index < k.curl_little and k.curl_little < 100.0, "loosely curled: the index least, the little most")


# --- #1961, round 4's experiments: the dials default to round 3 and a preset only moves what it names ---

func test_round_four_dials_default_to_round_three() -> void:
	var t := player.tuning
	var k := LocomotionTuning.current()
	check(t.decel_run == 0.0, "decel_run 0: one deceleration at every pace")
	check(is_equal_approx(player._decel_at(t.run_speed), t.ground_decel), "so a run's stop is ground_decel's (%.1f)" % player._decel_at(t.run_speed))
	check(k.foot_asym == 0.0 and k.stair_thud == 1.0 and k.stair_down_mult == 1.0 and k.stair_bob == 0.0, "the stair and foot dials are neutral")


func test_the_presets_name_real_dials_and_control_names_none() -> void:
	var k := LocomotionTuning.current()
	for name in ["control", "b", "c", "d"]:
		var path := "res://experiments/locomotion/presets/%s.json" % name
		check(FileAccess.file_exists(path), "%s exists" % path)
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for n: String in d.player:
			check(n in player.tuning, "%s: PlayerTuning has %s" % [name, n])
		for n: String in d.loco:
			check(n in k, "%s: LocomotionTuning has %s" % [name, n])
		if name == "control":
			check(d.player.is_empty() and d.loco.is_empty(), "control sets nothing")
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/locomotion/presets/b.json"))
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/locomotion/presets/c.json"))
	check(c.player.is_empty() and not b.player.is_empty(), "C moves no physical dial and B does")
	check(not b.loco.has("thud_mult"), "B moves no camera dial of C's")


func test_a_faster_decel_at_a_run_takes_the_speed_off_quicker_and_the_walk_is_unchanged() -> void:
	var t := player.tuning
	var walk := player._decel_at(t.walk_speed)
	t.ground_decel = 11.0
	t.decel_run = 22.0
	check_near(player._decel_at(t.walk_speed), 11.0, 0.001, "at a walk, ground_decel")
	check_near(player._decel_at(t.run_speed), 22.0, 0.001, "at a full run, decel_run")
	check(player._decel_at(4.4) > 11.0 and player._decel_at(4.4) < 22.0, "between, in between")
	t.ground_decel = walk
	t.decel_run = 0.0


func test_stairs_have_a_rhythm_and_a_descent_lands_firmer() -> void:
	var k := LocomotionTuning.current()
	var t := player.tuning
	k.stair_thud = 1.3
	k.stair_down_mult = 1.4
	k.stair_bob = 0.9
	var lows := {}
	for g in [0.0, 0.5, -0.5]:
		var m := PlayerMotion.new()
		m.loco = k
		m.grade = g
		var low := 0.0
		for i in 240:
			m.step(t, 1.0 / 60.0, Vector3(0, 0, -t.walk_speed), true, false, false, 0.0, 0.0)
			m.grade = g
			low = minf(low, m.head_pos.y)
		lows[g] = low
	check(lows[0.5] < lows[0.0] - 0.001, "climbing, each step is felt more than flat (%.4f vs %.4f)" % [lows[0.5], lows[0.0]])
	check(lows[-0.5] < lows[0.5], "and a descent lands firmer than a climb (%.4f vs %.4f)" % [lows[-0.5], lows[0.5]])
	k.stair_thud = 1.0
	k.stair_down_mult = 1.0
	k.stair_bob = 0.0


func test_the_two_feet_land_a_little_differently_when_asked() -> void:
	var k := LocomotionTuning.current()
	var t := player.tuning
	k.foot_asym = 0.1
	var m := PlayerMotion.new()
	m.loco = k
	var kicks := []
	var last_v := 0.0
	for i in 400:
		m.step(t, 1.0 / 60.0, Vector3(0, 0, -t.walk_speed), true, false, false, 0.0, 0.0)
		if m.footfall:
			kicks.append(m._foot.v)
	k.foot_asym = 0.0
	check(kicks.size() >= 6, "%d footfalls" % kicks.size())
	var even := absf(float(kicks[2]))
	var odd := absf(float(kicks[3]))
	check(absf(even - odd) > 0.01 * maxf(even, odd), "alternate feet differ (%.4f, %.4f)" % [even, odd])


func test_the_round_four_key_switches_blind_numbers_and_back_to_the_games_own() -> void:
	var own_walk := player.tuning.walk_speed
	var own_thud := LocomotionTuning.current().thud_mult
	var seen := {}
	for i in 4:
		var n := LocoExperiment.next(player)
		check(n == i + 1, "press %d is blind number %d" % [i + 1, n])
		seen[LocoExperiment.name_of(n)] = true
	check(seen.size() == 4, "the four numbers are four different presets")
	check(LocoExperiment.next(player) == 1, "and round again")
	# Each switch starts from the game's own: control puts every dial back.
	LocoExperiment.apply(player, "d")
	check_near(player.tuning.walk_speed, 2.0, 0.001, "D walks at 2.0")
	LocoExperiment.apply(player, "control")
	check_near(player.tuning.walk_speed, own_walk, 0.001, "control puts the walk back")
	check_near(LocomotionTuning.current().thud_mult, own_thud, 0.001, "and the camera dials")
	LocoExperiment.number = 0
