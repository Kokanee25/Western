extends TestCase
## The Colt's trigger (combat C3, #1443): a pull that can't drop the hammer answers (the dead
## trigger's click and the hand's small start), a squeeze just before the gun's ready is kept and
## goes off when it is, a squeeze on a ready gun leaves in one physics tick, no random cone on your
## shot, and the hurt hold's numbers come from data. On the real test street with the player's gun.

const GUN_ACTIONS := [&"fire", &"aim", &"cock", &"reload", &"holster"]

var street: Node3D
var player: Player
var gun: RevolverViewmodel
var shots: Array[Dictionary] = []
var _auto_cock := false


func before_each() -> void:
	_auto_cock = Settings.auto_cock
	Settings.auto_cock = false
	street = load("res://scenes/test_street.tscn").instantiate()
	add_child(street)
	player = street.get_node(^"Player")
	gun = player.revolver()
	gun.needs_captured_mouse = false
	# No misfires (the gun's dice are seeded by its node path, which shifts with the suite).
	gun.tuning = gun.tuning.duplicate()
	gun.tuning.misfire_chance = 0.0
	gun.state.tuning = gun.tuning
	player.select_weapon(gun)
	gun.take_out()
	await wait_until(func() -> bool: return gun.is_ready_in_hand(), 60)
	player.global_position = street.get_node(^"TargetBoard").global_position + Vector3(-16.0, 0.0, 0.0)
	player.rotation = Vector3(0, deg_to_rad(-90), 0)
	player.velocity = Vector3.ZERO
	shots.clear()
	Events.shot_fired.connect(_on_shot)
	await physics_frames(5)


func after_each() -> void:
	for a in GUN_ACTIONS:
		Input.action_release(a)
	Events.shot_fired.disconnect(_on_shot)
	Settings.auto_cock = _auto_cock
	street.queue_free()
	await physics_frames(2)


func _on_shot(origin: Vector3, dir: Vector3, shooter: Node) -> void:
	if shooter == player:
		shots.append({"origin": origin, "dir": dir, "tick": Engine.get_physics_frames()})


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await process_frames(2)
	Input.action_release(action)
	await process_frames(1)


func _cock_and_settle() -> void:
	await _tap(&"cock")
	await wait_until(func() -> bool: return gun.state.ready() and gun.state.hammer == RevolverState.Hammer.FULL_COCK, 60)


func test_a_dead_trigger_answers() -> void:
	check_eq(gun.state.hammer, RevolverState.Hammer.DOWN, "the hammer's down")
	var heard := {"n": 0}
	gun.dead_trigger.connect(func() -> void: heard.n += 1)
	await _tap(&"fire")
	await physics_frames(20)
	check(shots.is_empty(), "single action: no shot without cocking")
	check_eq(heard.n, 1, "the trigger answered once")
	check_eq(gun.dead_pulls, 1, "counted")
	var click := gun.get_node_or_null(^"Sound_dead_trigger") as AudioStreamPlayer3D
	check(click != null and click.stream != null, "the dead trigger has its own small click")
	# The gate open: dead too.
	gun.state.tick(10.0)
	gun.state.open_gate()
	gun.state.tick(10.0)
	gun.pull_trigger()
	check_eq(gun.dead_pulls, 2, "with the gate open the trigger's dead")


func test_the_hand_starts_at_a_dead_trigger() -> void:
	await process_frames(30)
	var before := gun.position
	gun.pull_trigger()
	await process_frames(4)
	var moved := gun.position.distance_to(before)
	check(moved > 0.001, "the hand gives a small start (%.1f mm)" % (moved * 1000.0))
	await process_frames(40)
	check(gun.position.distance_to(before) < 0.0015, "and settles back")


func test_a_squeeze_just_before_ready_is_kept() -> void:
	# Cock, and squeeze while the hammer is still coming back: kept, it fires as the hammer sets.
	Input.action_press(&"cock")
	await process_frames(2)
	Input.action_release(&"cock")
	check(not gun.state.ready(), "the hammer is still coming back")
	gun.pull_trigger()
	check_eq(gun.dead_pulls, 0, "not a dead trigger: the squeeze is kept")
	await wait_until(func() -> bool: return not shots.is_empty(), 60)
	check_eq(shots.size(), 1, "it went off once the gun was ready")
	# Too early (the hammer down, nothing cocking it): dead, not kept.
	await physics_frames(30)
	gun.pull_trigger()
	check_eq(gun.dead_pulls, 1, "uncocked: a dead trigger")
	await physics_frames(30)
	check_eq(shots.size(), 1, "and nothing went off later")


func test_a_kept_squeeze_with_auto_cock() -> void:
	Settings.auto_cock = true
	await _cock_and_settle()
	gun.pull_trigger()
	await wait_until(func() -> bool: return shots.size() == 1, 30)
	# The auto-cock brings the hammer back after the shot: a squeeze while it does is kept.
	await wait_until(func() -> bool: return gun.state.hammer == RevolverState.Hammer.FULL_COCK and not gun.state.ready(), 60)
	gun.pull_trigger()
	check_eq(gun.dead_pulls, 0, "kept while the auto-cock brings the hammer back")
	await wait_until(func() -> bool: return shots.size() == 2, 60)
	check_eq(shots.size(), 2, "the second went off")


func test_press_to_shot_is_one_tick_when_ready() -> void:
	await _cock_and_settle()
	await physics_frames(1)
	var pressed := Engine.get_physics_frames()
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return not shots.is_empty(), 30)
	Input.action_release(&"fire")
	if check(not shots.is_empty(), "it fired"):
		check_eq(int(shots[0].tick) - pressed, 1, "the ball leaves the next physics tick after the press")


func test_no_random_cone_on_your_shot() -> void:
	# Held dead still (no sway), the kick let settle each time: every ball leaves along one line.
	gun.steady_hands = true
	var dirs: Array[Vector3] = []
	for i in 4:
		await _cock_and_settle()
		await physics_frames(90)  # the kick and the climb settled
		player.add_look(Vector2(0, -player.get_pitch_degrees()))
		await physics_frames(2)
		shots.clear()
		gun.pull_trigger()
		await wait_until(func() -> bool: return not shots.is_empty(), 30)
		if shots.is_empty():
			break
		dirs.append(shots[0].dir)
		await physics_frames(30)  # the hand free again to cock
		if gun.state.rounds_loaded() == 0:
			break
	check(dirs.size() >= 3, "shots fired (%d)" % dirs.size())
	for d in dirs:
		check(rad_to_deg(d.angle_to(dirs[0])) < 0.02, "the same line every shot (%.3f°)" % rad_to_deg(d.angle_to(dirs[0])))


func test_the_hurt_hold_numbers_are_data() -> void:
	player.tuning = player.tuning.duplicate()
	var rt: RevolverTuning = load("res://config/revolver.tres")
	var energy := 0.5 * rt.bullet_mass * rt.muzzle_velocity * rt.muzzle_velocity
	player.wounds.take_bullet(null, player.global_transform * Vector3(-0.2, 1.32, 0.0), player.global_basis.z, energy, rt.bullet_diameter * 0.5)
	await physics_frames(10)
	var hurt := gun.extra_spread
	check(hurt > 0.1, "a ball through the arm unsteadies the hold (%.2f°)" % hurt)
	player.tuning.wound_pain_wobble = 0.0
	player.tuning.wound_shock_wobble = 0.0
	player.tuning.wound_arm_wobble = 0.0
	await physics_frames(3)
	check_near(gun.extra_spread, 0.0, 0.0001, "with the tuning's wound numbers at 0, none")
	player.tuning.wound_pain_wobble = 3.0
	await physics_frames(3)
	check(gun.extra_spread > 0.0, "and they're read from the tuning (%.2f°)" % gun.extra_spread)


## #633: put away cocked, it still read "hammer cocked". Holstered, the hammer's let down.
func test_holstered_the_hammer_is_let_down() -> void:
	await _cock_and_settle()
	gun.put_away()
	check_eq(gun.state.hammer, RevolverState.Hammer.DOWN, "let down before it goes in the holster")
	gun.take_out()
	await wait_until(func() -> bool: return gun.is_ready_in_hand(), 60)
	gun.pull_trigger()
	await physics_frames(10)
	check(shots.is_empty(), "drawn again, it needs cocking")
