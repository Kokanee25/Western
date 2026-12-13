extends TestCase
## Carrying a gun on the move (#1885, GunCarry): at the ready standing still, the walk's carry and
## the run's by gait, per gun; the stride's bob growing with speed; the sights or a squeeze bring it
## up within its raise time, the shot waiting for it (never fired from a lowered gun); no snap: the
## gun moves a bounded amount each frame through every change.

const ACTIONS := [&"move_forward", &"run", &"aim", &"fire", &"crouch"]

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


# --- The carry on its own (GunCarry) -------------------------------------------------------------

func _settle(c: GunCarry, want: Vector2, seconds: float) -> void:
	for i in int(seconds * 60.0):
		c.step(1.0 / 60.0, want, 0.0, 0.0, 0.0)


func test_each_gun_has_its_carries() -> void:
	for kind in [&"pistol", &"rifle", &"shotgun"]:
		var c := GunCarry.new(kind)
		var walk := c.target(1.6, 2.8, 6.0, false, false, false)
		var run := c.target(6.0, 2.8, 6.0, false, false, false)
		check_eq(c.target(0.0, 2.8, 6.0, false, false, false), Vector2.ZERO, "%s: standing, at the ready" % kind)
		check(walk.x > 0.9 and walk.y < 0.01, "%s: walking, the walk's carry (%s)" % [kind, walk])
		check(run.x > 0.99 and run.y > 0.99, "%s: running, the run's carry (%s)" % [kind, run])
		check_eq(c.target(6.0, 2.8, 6.0, false, true, false).x, 0.0, "%s: aimed, up whatever the gait" % kind)
		check_eq(c.target(0.0, 2.8, 6.0, false, false, true), Vector2.ONE, "%s: kicking, pulled in" % kind)
		check(c.target(1.6, 2.8, 6.0, true, false, false).x < walk.x, "%s: crouched, carried less" % kind)
		_settle(c, walk, 2.0)
		check(c.raised() == false and c.rot.length() > 15.0, "%s: the walk's carry turns it well off the line (%.0f°)" % [kind, c.rot.length()])
		var walk_rot := c.rot
		_settle(c, run, 2.0)
		check(c.rot.distance_to(walk_rot) > 8.0, "%s: the run's carry differs from the walk's" % kind)
	var pistol := GunCarry.new(&"pistol")
	_settle(pistol, Vector2(1.0, 0.0), 2.0)
	check(pistol.rot.x < -20.0, "the pistol walks muzzle down (%.0f°)" % pistol.rot.x)
	var rifle := GunCarry.new(&"rifle")
	_settle(rifle, Vector2(1.0, 1.0), 2.0)
	check(rifle.rot.x > 20.0 and rifle.rot.y > 20.0, "the rifle runs at the port, muzzle up and left (%s)" % rifle.rot)
	var shotgun := GunCarry.new(&"shotgun")
	check_eq(shotgun.vec("run_rot"), rifle.vec("run_rot"), "the shotgun's carried as the rifle")


func test_used_keeps_it_up_at_a_walk_not_at_a_run() -> void:
	var c := GunCarry.new(&"pistol")
	c.used()
	check_eq(c.target(1.6, 2.8, 6.0, false, false, false).x, 0.0, "just fired, walking: still up")
	check(c.target(6.0, 2.8, 6.0, false, false, false).x > 0.99, "just fired, running: down to the run's carry")
	_settle(c, Vector2.ZERO, c.num("ready_hold", 2.5) + 0.1)
	check(c.target(1.6, 2.8, 6.0, false, false, false).x > 0.9, "a while after: carried again")


func test_raised_within_its_time_and_eased() -> void:
	for kind in [&"pistol", &"rifle"]:
		var c := GunCarry.new(kind)
		_settle(c, Vector2.ONE, 2.0)
		check_near(c.amount, 1.0, 0.001, "%s: fully carried" % kind)
		var t := 0.0
		var biggest := 0.0
		var last := c.eased()
		while not c.raised() and t < 3.0:
			c.step(1.0 / 60.0, Vector2(0.0, 1.0), 0.0, 0.0, 0.0)
			t += 1.0 / 60.0
			biggest = maxf(biggest, absf(c.eased() - last))
			last = c.eased()
		var raise := c.num("raise_time", 0.25)
		check(t <= raise + 0.02, "%s: up within its raise time (%.2f s of %.2f)" % [kind, t, raise])
		check(t >= raise * 0.85, "%s: and not quicker: a real cost (%.2f s)" % [kind, t])
		# Eased: no frame moves more than 1.5x the even rate's share.
		check(biggest <= 1.5 / (raise * 60.0) + 0.001, "%s: no frame jumps (%.3f a frame)" % [kind, biggest])


func test_a_squeeze_waits_for_the_gun() -> void:
	var c := GunCarry.new(&"pistol")
	_settle(c, Vector2.ONE, 2.0)
	check(c.hold_shot(), "carried: the squeeze is kept, not fired")
	check(not c.take_shot(), "not due while it's still down")
	var frames := 0
	while not c.take_shot() and frames < 120:
		c.step(1.0 / 60.0, c.target(6.0, 2.8, 6.0, false, false, false), float(frames) * 0.1, 1.0, 0.0)
		frames += 1
	check(frames < 120, "the kept squeeze brings it up and goes (%d frames)" % frames)
	check(c.aim_off().length() < 2.0, "the ball leaves with the gun on the line (%.2f° off)" % c.aim_off().length())


func test_landing_jolts_it() -> void:
	var c := GunCarry.new(&"rifle")
	c.step(1.0 / 60.0, Vector2.ZERO, 0.0, 0.0, 4.0)
	var low := 0.0
	for i in 20:
		c.step(1.0 / 60.0, Vector2.ZERO, 0.0, 0.0, 0.0)
		low = minf(low, c.rot.x)
	check(low < -3.0, "a 4 m/s landing dips the muzzle (%.1f°)" % low)
	for i in 60:
		c.step(1.0 / 60.0, Vector2.ZERO, 0.0, 0.0, 0.0)
	check(absf(c.rot.x) < 0.3, "and it comes back")


# --- In the player's hands -------------------------------------------------------------------------

func _gun_out() -> RevolverViewmodel:
	var colt := player.revolver()
	player.select_weapon(colt)
	colt.needs_captured_mouse = false
	colt.take_out()
	await physics_frames(60)
	return colt


func test_the_revolver_carried_walking_and_running() -> void:
	var colt := await _gun_out()
	check(colt.carry.amount < 0.01, "standing: at the ready")
	Input.action_press(&"move_forward")
	await physics_frames(90)
	check(colt.carry.amount > 0.9 and colt.carry.run < 0.2, "walking: the walk's carry (%.2f, run %.2f)" % [colt.carry.amount, colt.carry.run])
	Input.action_press(&"run")
	await physics_frames(90)
	check(colt.carry.run > 0.9, "running: the run's carry (run %.2f)" % colt.carry.run)
	Input.action_press(&"aim")
	await physics_frames(int(colt.carry.num("raise_time", 0.25) * 60.0) + 3)
	check(colt.carry.raised(), "aimed from a run: up within its raise time")


func test_bob_rises_with_speed() -> void:
	var colt := await _gun_out()
	# [the gun's rise and fall (m), its swing with the stride (degrees)] over a second and a half.
	var range_at := func(run: bool) -> Vector2:
		Input.action_press(&"move_forward")
		if run:
			Input.action_press(&"run")
		await physics_frames(60)
		var lo := Vector2(INF, INF)
		var hi := -lo
		for i in 90:
			await physics_frames(1)
			var v := Vector2(colt._body_pos().y, colt.carry.rot.x)
			lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
			hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
		Input.action_release(&"move_forward")
		Input.action_release(&"run")
		await physics_frames(60)
		return hi - lo
	var walk: Vector2 = await range_at.call(false)
	var run: Vector2 = await range_at.call(true)
	check(walk.x > 0.002 and walk.y > 1.0, "walking, it bobs and swings (%.4f m, %.1f°)" % [walk.x, walk.y])
	check(run.x > walk.x * 1.3, "running, it bobs more (%.4f m against %.4f)" % [run.x, walk.x])
	check(run.y > walk.y * 2.0, "and swings more (%.1f° against %.1f°)" % [run.y, walk.y])


func test_first_shot_from_a_run_waits_for_the_gun() -> void:
	var colt := await _gun_out()
	colt.state.cock()
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await physics_frames(90)
	var before := colt.state.chambers.count(RevolverState.Chamber.LOADED)
	check_eq(colt.pull_trigger(), RevolverState.Shot.NONE, "carried low: no ball yet")
	check_eq(colt.state.chambers.count(RevolverState.Chamber.LOADED), before, "nothing fired from a lowered gun")
	var frames := 0
	while colt.state.chambers.count(RevolverState.Chamber.LOADED) == before and frames < 60:
		await physics_frames(1)
		frames += 1
	var raise := colt.carry.num("raise_time", 0.25)
	check(frames < 60, "the kept squeeze goes once it's up (%d frames)" % frames)
	check(frames >= int(raise * 60.0 * 0.6), "and costs the moment to bring it up (%d frames, raise %.2f s)" % [frames, raise])


func test_no_snap_through_the_changes() -> void:
	var colt := await _gun_out()
	var last := colt.transform
	var worst := 0.0
	var worst_turn := 0.0
	var plan := [[&"move_forward", 60], [&"run", 60], [&"aim", 40], [&"", 40]]
	for step in plan:
		if step[0] == &"":
			Input.action_release(&"aim")
			Input.action_release(&"run")
		else:
			Input.action_press(step[0])
		for i in int(step[1]):
			await physics_frames(1)
			worst = maxf(worst, colt.transform.origin.distance_to(last.origin))
			worst_turn = maxf(worst_turn, rad_to_deg(colt.transform.basis.get_rotation_quaternion().angle_to(last.basis.get_rotation_quaternion())))
			last = colt.transform
	# The sights' own rise (the revolver's aim, tuned for its feel) is the quickest part: ~3 m/s at most.
	check(worst < 0.05, "the gun's place never jumps (%.3f m in a frame)" % worst)
	check(worst_turn < 9.0, "nor its turn (%.1f° in a frame)" % worst_turn)


func test_empty_hands_swing_running() -> void:
	player.revolver().put_away()
	await physics_frames(40)
	check(player.arm_swing.empty_handed(), "the gun's put away: empty hands")
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await physics_frames(90)
	check(player.arm_swing.amount > 0.8, "running empty-handed, the arms swing (%.2f)" % player.arm_swing.amount)
	Input.action_release(&"run")
	Input.action_release(&"move_forward")
	await physics_frames(90)
	check(player.arm_swing.amount < 0.05, "stopped, they drop away")
