extends TestCase
## The body under a steady head (#1911, phase 1: PlayerTorso, LocomotionTuning, PlayerArmSwing): the
## horizon holds at a run; the arms swing out of phase and aren't mirror images; they follow through
## and settle after a stop; nothing snaps through walk, run, a running turn, a stop, a reversal and a
## side step; speed and stopping distance are what they were (an animation pass, gameplay untouched);
## the Colt's stride is one wave a stride at about half its old pitch; the torso's frame cost is small.

const ACTIONS := [&"move_forward", &"move_back", &"move_left", &"run"]
## Measured on main before #1911 (the middle preset, 60 Hz): a full run's speed and the run's stop.
const RUN_SPEED := 6.0
const STOP_RUN_M := 1.95
const STOP_RUN_S := 0.67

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
	arena.queue_free()
	await physics_frames(2)


func _run_up() -> void:
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await wait_until(func() -> bool: return player.get_horizontal_speed() > player.tuning.run_speed * 0.97, 300)
	await physics_frames(30)


func test_the_horizon_holds_at_a_run() -> void:
	await _run_up()
	var most := 0.0
	var bob_lo := 9.0
	var bob_hi := -9.0
	for i in 120:
		await get_tree().physics_frame
		most = maxf(most, absf(rad_to_deg(player.head.rotation.z)))
		bob_lo = minf(bob_lo, player.motion.head_pos.y)
		bob_hi = maxf(bob_hi, player.motion.head_pos.y)
	var k := player.motion.loco
	check(most <= k.horizon_limit, "running straight, the horizon rolls %.2f° at most (limit %.2f°)" % [most, k.horizon_limit])
	# Steady, not frozen: the head still rides the steps a little (comfort's view_bob scales it).
	check(bob_hi - bob_lo > 0.01, "the head still rides the steps (%.1f cm)" % ((bob_hi - bob_lo) * 100.0))
	check(bob_hi - bob_lo < 0.08, "...but no heavy bob (%.1f cm)" % ((bob_hi - bob_lo) * 100.0))


func test_the_arms_swing_out_of_phase_and_not_mirrored() -> void:
	await _run_up()
	var rz: Array[float] = []
	var lz: Array[float] = []
	var xs := 0.0
	for i in 120:
		await get_tree().physics_frame
		var t := player.motion.torso
		rz.append(t.arm_pos[0].z)
		lz.append(t.arm_pos[1].z)
		xs = maxf(xs, absf(t.arm_pos[0].x + t.arm_pos[1].x))  # mirror images: x always equal and opposite
	check(player.arm_swing.amount > 0.9, "running empty-handed, the arms are in sight (%.2f)" % player.arm_swing.amount)
	var corr := _correlation(rz, lz)
	check(corr < -0.8, "one fist forward as the other goes back (correlation %.2f)" % corr)
	var r_range: float = rz.max() - rz.min()
	var l_range: float = lz.max() - lz.min()
	check(r_range > 0.15, "the right fist swings (%.0f cm)" % (r_range * 100.0))
	check(l_range < r_range * 0.95, "the left is the lesser arm (%.0f vs %.0f cm)" % [l_range * 100.0, r_range * 100.0])
	check(xs > 0.004, "and not the right's mirror image (x apart by up to %.1f cm)" % (xs * 100.0))


func test_the_arms_follow_through_and_settle_after_a_stop() -> void:
	await _run_up()
	Input.action_release(&"move_forward")
	Input.action_release(&"run")
	await wait_until(func() -> bool: return player.get_horizontal_speed() < 0.05, 120)
	# Not frozen the moment the feet stop: the swing carries on a little...
	var before := player.motion.torso.arm_pos[0]
	await physics_frames(3)
	check(player.motion.torso.arm_pos[0].distance_to(before) > 0.0005, "the fist still moves just after the stop")
	# ...then settles within its time.
	var k := player.motion.loco
	var ok := await wait_until(func() -> bool: return player.motion.torso.settled(), int((k.settle_s + 0.6) * 60.0))
	check(ok, "the arms have settled within %.1f s of stopping" % (k.settle_s + 0.6))
	await physics_frames(int((k.linger_s + 0.6) * 60.0))
	check(player.arm_swing.amount <= 0.0, "and dropped out of sight (%.2f)" % player.arm_swing.amount)


func test_no_snap_through_the_moves() -> void:
	# Per frame at 60 Hz: the fists, the head, the horizon and the gun's ride move a bounded amount.
	var worst := {"arm": 0.0, "head": 0.0, "roll": 0.0, "gun": 0.0}
	var last := _pose()
	var moves: Array[Array] = [
		[[&"move_forward"], 60, 0.0], [[&"move_forward", &"run"], 90, 0.0], [[&"move_forward", &"run"], 30, 3.0],
		[[&"move_forward", &"run"], 30, 0.0], [[], 60, 0.0], [[&"move_back"], 50, 0.0], [[], 20, 0.0],
		[[&"move_left"], 15, 0.0], [[], 15, 0.0], [[&"move_left"], 15, 0.0], [[&"move_forward", &"run"], 60, 0.0],
		[[&"move_back"], 60, 0.0], [[], 90, 0.0]]
	for m in moves:
		for a in ACTIONS:
			if a in m[0]:
				Input.action_press(a)
			else:
				Input.action_release(a)
		for i in int(m[1]):
			if m[2] != 0.0:
				player.add_look(Vector2(m[2], 0.0))
			await get_tree().physics_frame
			var now := _pose()
			worst.arm = maxf(worst.arm, maxf(now.r.distance_to(last.r), now.l.distance_to(last.l)))
			worst.head = maxf(worst.head, now.head.distance_to(last.head))
			worst.roll = maxf(worst.roll, absf(now.roll - last.roll))
			worst.gun = maxf(worst.gun, now.gun.distance_to(last.gun))
			last = now
	# (A running fist moves ~2 m/s, 3-4 cm a frame; a snap is a jump no arm makes: 4.5 cm is 2.7 m/s.)
	check(worst.arm < 0.045, "a fist moves under 4.5 cm a frame (%.1f)" % (worst.arm * 100.0))
	check(worst.head < 0.01, "the head under 1 cm a frame (%.2f)" % (worst.head * 100.0))
	check(worst.roll < 0.25, "the horizon under 0.25° a frame (%.2f)" % worst.roll)
	# (The gun's push on a reversal, as before #1911, is ~1.2 cm a frame.)
	check(worst.gun < 0.02, "the gun's ride under 2 cm a frame (%.2f)" % (worst.gun * 100.0))


func _pose() -> Dictionary:
	var t := player.motion.torso
	return {"r": t.arm_pos[0], "l": t.arm_pos[1], "head": player.head.position,
			"roll": rad_to_deg(player.head.rotation.z), "gun": player.motion.hand_pos}


func test_speed_and_stopping_are_unchanged() -> void:
	await _run_up()
	check_near(player.get_horizontal_speed(), RUN_SPEED, 0.05, "a full run is still %.1f m/s" % RUN_SPEED)
	var from := player.global_position
	Input.action_release(&"move_forward")
	Input.action_release(&"run")
	var frames := 0
	while player.get_horizontal_speed() >= 0.05 and frames < 300:
		await get_tree().physics_frame
		frames += 1
	var dist := from.distance_to(player.global_position)
	check_near(dist, STOP_RUN_M, 0.03, "a run's stop still carries you %.2f m (%.3f)" % [STOP_RUN_M, dist])
	check_near(frames / 60.0, STOP_RUN_S, 0.03, "in %.2f s (%.3f)" % [STOP_RUN_S, frames / 60.0])


func test_the_colt_swings_once_a_stride_at_half_the_pitch() -> void:
	var c := GunCarry.new(&"pistol")
	c.forced = Vector2(1.0, 1.0)
	var pitch := {}
	for st in [0.0, 0.5, 1.0, 1.5]:
		c.step(1.0 / 60.0, Vector2.ONE, st, 1.0, 0.0)
		pitch[st] = c.rot.x - c.vec("run_rot").x
	var sw := c.vec("swing").x
	var lo: float = pitch.values().min()
	var hi: float = pitch.values().max()
	check(hi - lo <= sw * 0.55, "the pitch's travel is about half the old (%.1f° of %.1f°)" % [hi - lo, sw])
	check(signf(pitch[0.5]) != signf(pitch[1.5]), "one wave a stride: up on one step, down on the next (%.1f, %.1f)" % [pitch[0.5], pitch[1.5]])


func test_the_torso_is_cheap() -> void:
	var t := PlayerTuning.new()
	var motion := PlayerMotion.new()
	var t0 := Time.get_ticks_usec()
	for i in 2000:
		motion.looked(Vector2(0.5, 0.0))
		motion.step(t, 1.0 / 60.0, Vector3(0.4, 0.0, -5.5), true, false, false, 0.0, 0.0)
	var us := float(Time.get_ticks_usec() - t0) / 2000.0
	# The player's whole motion (head, gun, torso and arms) a frame: well inside the 1 ms the player's
	# share of "everything else" has (config/frame_budget.tres), even on a slow CI machine.
	check(us < 60.0, "the body's motion a frame: %.1f µs" % us)


static func _correlation(a: Array[float], b: Array[float]) -> float:
	var n := a.size()
	var ma := 0.0
	var mb := 0.0
	for i in n:
		ma += a[i]
		mb += b[i]
	ma /= n
	mb /= n
	var sab := 0.0
	var saa := 0.0
	var sbb := 0.0
	for i in n:
		sab += (a[i] - ma) * (b[i] - mb)
		saa += (a[i] - ma) * (a[i] - ma)
		sbb += (b[i] - mb) * (b[i] - mb)
	return sab / sqrt(maxf(saa * sbb, 1e-12))
