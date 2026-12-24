extends TestCase
## `try brawl` (#2141, src/try/brawl/): ChatGPT's brawl on the game's player, arms and men. Off (the default)
## nothing of it is made and the game's shove and keys are as they were; on, a smoke test a move on real
## buttons (the game's actions): fists up, a jab and a haymaker, the grab and the hold, a hold broken, the
## wall pin, the throw, a townsman swinging back; the town's fist fight on the brawl's blow. Saloon B's
## window, gallery rail and stair are test_try_brawl_saloon.gd.

var world: Node3D
var player: Player


func before_each() -> void:
	world = Node3D.new()
	world.name = "Arena"
	get_tree().root.add_child(world)
	_box(Vector3(40, 1, 40), Vector3(0, -0.5, 0))


func after_each() -> void:
	for a: StringName in [&"fire", &"aim", &"jump", &"shove", &"move_forward", &"move_back", &"run", &"crouch"]:
		Input.action_release(a)
	Try.all_off()
	world.queue_free()
	player = null
	await physics_frames(3)


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	b.add_child(shape)
	b.position = at
	world.add_child(b)
	return b


func _player(at := Vector3.ZERO) -> void:
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	player.global_position = at
	player.rotation = Vector3.ZERO
	await physics_frames(10)


## A townsman (his own CivilianBrain) facing you at `at`.
func _man(id: String, at: Vector3, dials := {}) -> HumanBody:
	var man := HumanBody.new()
	man.person_id = StringName(id)
	man.name = id.capitalize()
	man.rng_seed = 900 + id.hash() % 97
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	brain.post = at
	brain.faces = at + Vector3(0, 1.5, 2)
	if not dials.is_empty():
		brain.dials = dials
	man.add_child(brain)
	# (Turned to face you, +Z, before he's in: turned after, his posed arms sweep you off your spot.)
	man.position = at
	man.rotation.y = PI
	world.add_child(man)
	return man


func _tap(action: StringName, frames := 3) -> void:
	Input.action_press(action)
	await physics_frames(frames)
	Input.action_release(action)


func _logged(kind: String) -> Array:
	return player.brawl.log.filter(func(e: Array) -> bool: return String(e[0]) == kind) if player.brawl else []


func test_off_nothing_of_it_is_made_and_the_buttons_are_the_games() -> void:
	check(not Try.on(&"brawl"), "the switch is off by default")
	await _player()
	var man := _man("off_man", Vector3(0, 0, -0.9))
	await physics_frames(20)
	check(player.brawl == null and player.get_node_or_null(^"Brawl") == null, "no brawl on the player")
	var harm := man.physiology.wounds
	await _tap(&"fire")
	await _tap(&"aim")
	await physics_frames(40)
	check_eq(man.physiology.wounds, harm, "left and right mouse holstered do nothing to him")
	check(not (man.get_node(^"Brain") as CivilianBrain).held, "his brain is his own")
	# V is still the game's shove.
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	await _tap(&"shove", 2)
	await physics_frames(30)
	check(not got.is_empty() and got[0].what == &"man", "V shoves him, as the game's: %s" % [got])


func test_on_mid_game_it_is_fitted_and_off_again_it_goes() -> void:
	await _player()
	Try.set_on(&"brawl", true, false)
	await physics_frames(2)
	check(player.brawl != null, "switched on: the player has it")
	Try.set_on(&"brawl", false, false)
	await physics_frames(2)
	check(player.brawl == null, "and off: gone")


func test_fists_come_up_holstered_by_a_man_and_a_tap_jabs_a_hold_winds_a_haymaker() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("jabbed", Vector3(0, 0, -0.85), {"nerve": 0.5, "nosy": 0.5, "duty": 0.5, "temper": 0.2})
	await physics_frames(30)
	check(player.brawl.near == man, "he's the man in front of you")
	check(player.brawl.up > 0.9, "fists up, the gun holstered (%.2f)" % player.brawl.up)
	check(not player.arm_swing.empty_handed(), "the running arms stand down for them")
	# A tap: the jab.
	await _tap(&"fire", 4)
	await physics_frames(30)
	var landed := _logged("landed")
	check(landed.size() == 1 and landed[0][1] == &"jab", "a tap lands a jab: %s" % [player.brawl.log])
	var jab_j: float = landed[0][4] if not landed.is_empty() else 0.0
	check(jab_j > 15.0 and jab_j < 45.0, "a jab's %.0f J (a bruise, a nose; under a concussion's 45)" % jab_j)
	check(man.get_node_or_null(^"BrawlTook") != null, "his head goes back with it (BRW-10)")
	check((man.get_node(^"Brain") as CivilianBrain).held, "he's the brawl's while it lasts")
	await physics_frames(60)
	# Held: the haymaker, harder.
	Input.action_press(&"aim")
	await physics_frames(40)
	check(player.brawl.winding(), "held, it winds up")
	Input.action_release(&"aim")
	await physics_frames(40)
	landed = _logged("landed")
	check(landed.size() == 2 and landed[1][1] == &"haymaker", "let go, a haymaker: %s" % [player.brawl.log])
	if landed.size() == 2:
		check(float(landed[1][4]) > jab_j, "harder than the jab (%.0f J, left hand)" % float(landed[1][4]))
	check(man.physiology.wounds >= 2, "both are the game's blows on him")


func test_both_buttons_take_his_lapels_and_letting_go_frees_him() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("lapels", Vector3(0, 0, -0.85), {"nerve": 0.3, "nosy": 0.5, "duty": 0.8})
	await physics_frames(30)
	Input.action_press(&"fire")
	Input.action_press(&"aim")
	await physics_frames(60)
	check(player.brawl.holding_man() == man, "both held: his lapels, secure by the lab's 0.75 s: %s" % [player.brawl.log])
	check(_logged("landed").is_empty(), "no punch thrown")
	check(player.brawl.arms.visible, "your hands on him")
	# Walk back (S): he comes with you, held at arm's length.
	Input.action_press(&"move_back")
	await physics_frames(60)
	Input.action_release(&"move_back")
	var gap := Vector2(man.global_position.x - player.global_position.x, man.global_position.z - player.global_position.z).length()
	check(player.global_position.z > 0.15, "you drew back (%.2f m)" % player.global_position.z)
	check(gap < 0.9, "and he came with you (%.2f m off)" % gap)
	# One let go: one hand keeps him.
	Input.action_release(&"aim")
	await physics_frames(5)
	check(player.brawl.holding() and player.brawl.one_hand(), "one hand on him")
	Input.action_release(&"fire")
	await physics_frames(5)
	check(not player.brawl.holding(), "both let go: he's free")


func test_held_one_handed_a_man_breaks_it() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("breaker", Vector3(0, 0, -0.85), {"nerve": 0.9, "nosy": 0.5, "duty": 0.1, "temper": 0.9})
	await physics_frames(30)
	Input.action_press(&"fire")
	Input.action_press(&"aim")
	await physics_frames(55)
	Input.action_release(&"aim")
	await physics_frames(2)
	check(player.brawl.one_hand(), "a one-handed hold: %s" % [player.brawl.log])
	var broke := false
	for i in 60 * 8:
		await physics_frames(1)
		if not _logged("broke_free").is_empty() or player.brawl.log.any(func(e: Array) -> bool: return e[0] == "let_go" and e[1] == &"broke"):
			broke = true
			break
	check(broke, "a hot, strong man fights a one-hand hold off (the lab's contest): %s" % [player.brawl.log.slice(-6)])
	check(man.global_position.z < 0.0, "and he's still there")


func test_driven_into_a_wall_he_is_pinned_and_let_go_after_he_slides_down() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	_box(Vector3(6, 3, 0.3), Vector3(0, 1.5, -2.4))  # a wall 1.3 m behind him
	var man := _man("pinned", Vector3(0, 0, -0.85), {"nerve": 0.2, "nosy": 0.5, "duty": 0.9})
	await physics_frames(30)
	Input.action_press(&"fire")
	Input.action_press(&"aim")
	await physics_frames(55)
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	var pinned := false
	for i in 60 * 3:
		await physics_frames(1)
		if not _logged("pin").is_empty():
			pinned = true
			break
	check(pinned, "driven back into the wall: the pin: %s" % [player.brawl.log])
	await physics_frames(20)
	check(not man.limp and player.brawl.holding(), "held there on his feet")
	check(man.global_position.z > -2.3, "and not through it (%.2f)" % man.global_position.z)
	var pin := _logged("pin")
	if not pin.is_empty():
		check(String(pin[0][1]) == "wall", "it's a wall")
	Input.action_release(&"move_forward")
	Input.action_release(&"run")


func test_a_throw_on_the_move_puts_him_off_his_feet() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("thrown", Vector3(0, 0, -0.85), {"nerve": 0.2, "nosy": 0.5, "duty": 0.9})
	await physics_frames(30)
	Input.action_press(&"fire")
	Input.action_press(&"aim")
	await physics_frames(55)
	Input.action_press(&"move_forward")
	await physics_frames(40)
	await _tap(&"jump", 2)
	await physics_frames(5)
	Input.action_release(&"move_forward")
	check(not _logged("throw").is_empty(), "Space while driving: the throw: %s" % [player.brawl.log])
	check(man.limp, "he's off his feet, the game's ragdoll")
	check(not player.brawl.holding(), "and out of your hands")
	await physics_frames(60)
	check(man.global_position.z < -1.0 or (man.parts[&"pelvis"] as Node3D).global_position.z < -1.2, "gone the way you drove him")


func test_standing_still_space_is_the_games_shove() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	_man("shoved", Vector3(0, 0, -0.85), {"nerve": 0.2, "nosy": 0.5, "duty": 0.9})
	await physics_frames(30)
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	Input.action_press(&"fire")
	Input.action_press(&"aim")
	await physics_frames(55)
	var y := player.global_position.y
	await _tap(&"jump", 2)
	await physics_frames(30)
	check(not _logged("shove_off").is_empty(), "still: you shove him off: %s" % [player.brawl.log])
	check(not got.is_empty() and got[0].what == &"man", "with the game's own shove (PlayerShove): %s" % [got])
	check(absf(player.global_position.y - y) < 0.05, "and you didn't jump")


func test_a_hot_man_swings_back_and_your_cover_takes_it() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("swinger", Vector3(0, 0, -0.9), {"nerve": 0.9, "nosy": 0.5, "duty": 0.1, "temper": 1.0})
	await physics_frames(30)
	await _tap(&"fire", 4)
	await physics_frames(20)
	var foe: TryBrawlFoe = player.brawl.foes.get(man.get_instance_id())
	check(foe != null and foe.fights(), "a hot man squares up to you (will %.2f)" % (foe.will if foe else -1.0))
	Input.action_press(&"crouch")
	var seen := false
	for i in 60 * 6:
		await physics_frames(1)
		if not _logged("blocked").is_empty() or not _logged("hit_you").is_empty():
			seen = true
			break
	check(seen, "he swings: %s" % [player.brawl.log.slice(-6)])
	check(not _logged("blocked").is_empty(), "and crouched, your guard takes it")
	Input.action_release(&"crouch")


## #2206 (the long run's first evening): a man the brawl knocks cold is his own brain's again at once, so it
## gets him up or has him call for help; held by the brawl he lay awake on the saloon floor for an hour.
func test_a_man_knocked_cold_is_let_go_to_his_own_mind() -> void:
	await _player()
	Try.set_on(&"brawl", true, false)
	var man := _man("cold", Vector3(0, 0, -0.85))
	await physics_frames(30)
	var brain := man.get_node(^"Brain") as CivilianBrain
	var f := player.brawl.engage(man)
	check(brain.held and player.brawl.foes.size() == 1, "in the fight he's the brawl's")
	man.physiology.blow(&"head", 400.0, RandomNumberGenerator.new())
	man.go_limp()
	await physics_frames(5)
	check(f.laid_out and f.state == &"done", "put down hurt, the fight's over for him (%s, rise_ok %s)" % [f.state, man.rise_ok])
	check(not brain.held and player.brawl.foes.is_empty(), "and his own brain has him again")
	check(not _logged("laid_out").is_empty(), "logged")


func test_joe_and_a_scenes_men_are_never_the_brawls() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var joe := _man("joe", Vector3(0, 0, -0.85))
	await physics_frames(30)
	check(player.brawl.near == null and player.brawl.up < 0.1, "no fists for Joe")
	check(not TryBrawlFoe.may_fight(joe), "Joe's never a man to fight")
	var held := _man("held_one", Vector3(3, 0, -0.85))
	(held.get_node(^"Brain") as CivilianBrain).held = true
	check(not TryBrawlFoe.may_fight(held), "nor a man a scene holds")


func test_the_towns_fist_fight_uses_the_brawls_blow_with_the_switch_on() -> void:
	var a := _man("ta", Vector3(0, 0, 0))
	var b := _man("tb", Vector3(0, 0, -0.8))
	await physics_frames(20)
	Try.set_on(&"brawl", true, false)
	TryBrawl.town_punch(a, b, false, {"mass": 4.0, "speed": 7.0, "joules": 45.0}, 0.6)
	await physics_frames(2)
	check(b.physiology.wounds >= 1, "the blow is the game's harm on him")
	check(b.get_node_or_null(^"BrawlTook") != null, "his head snaps back (BRW-10)")
	check(a.get_node_or_null(^"BrawlSwing") != null, "the hitter's fist goes out")
	# His cry is a struck man's, never a blast's "What hit me?" (#2206: the miner, punched by the man before him).
	check_eq((b.get_node(^"Brain") as CivilianBrain).hurt_line(), &"hurt_fist", "the man struck cries as a struck man")
	await physics_frames(100)
	check(b.get_node_or_null(^"BrawlTook") == null and not b.pose_offsets.has(&"neck"), "and it's gone after, his pose his own")
	b.take_blow(b.parts.get(&"chest"), 30.0, b.global_position + Vector3.UP * 1.3)
	check((b.get_node(^"Brain") as CivilianBrain).hurt_line() != &"hurt_fist", "and a later blow from nowhere isn't a fist's")


# --- The long run's fights (#2206): the quiet ends, the reach, the haymaker read ---------------------------

## A fight you don't fight ends: three of his blows unanswered and he's made his point.
func test_a_man_beating_you_unanswered_makes_his_point_and_leaves_it() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("winner", Vector3(0, 0, -0.9), {"nerve": 0.9, "nosy": 0.5, "duty": 0.1, "temper": 1.0})
	await physics_frames(30)
	await _tap(&"fire", 4)
	await physics_frames(20)
	var foe: TryBrawlFoe = player.brawl.foes.get(man.get_instance_id())
	check(foe != null and foe.fights(), "a hot man squares up to you")
	var ended := -1
	for i in 60 * 30:
		await physics_frames(1)
		if player.brawl.foes.is_empty():
			ended = i
			break
	check(ended > 0, "the fight ends by itself (%s)" % [player.brawl.log.slice(-4)])
	check_eq(_logged("hit_you").size(), int(TryBrawl.cfg("foe").point_blows), "after his three blows, no more")
	check(not _logged("made_his_point").is_empty(), "he's made his point")
	check(not (man.get_node(^"Brain") as CivilianBrain).held, "and his own brain has him again")


## Behind your guard the whole time, he gives it up after `point_s`.
func test_swinging_at_your_guard_he_gives_it_up() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("tired", Vector3(0, 0, -0.9), {"nerve": 0.9, "nosy": 0.5, "duty": 0.1, "temper": 1.0})
	await physics_frames(30)
	await _tap(&"fire", 4)
	await physics_frames(20)
	check(not player.brawl.foes.is_empty(), "he's in it")
	Input.action_press(&"crouch")
	var ended := -1
	for i in 60 * 30:
		await physics_frames(1)
		if player.brawl.foes.is_empty():
			ended = i
			break
	Input.action_release(&"crouch")
	check(ended > 0 and float(ended) / 60.0 <= float(TryBrawl.cfg("foe").point_s) + 3.0, "it ends (%.1f s)" % (float(ended) / 60.0))
	check(_logged("hit_you").is_empty() and not _logged("blocked").is_empty(), "nothing got through: %s" % [player.brawl.log.slice(-4)])


## A man who's stopped fighting and is let be steps off, a wall behind him or not.
func test_a_man_who_has_had_enough_and_is_let_be_steps_off() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	_box(Vector3(6, 3, 0.4), Vector3(0, 1.5, -1.5))  # a wall at his back
	var man := _man("meek", Vector3(0, 0, -0.9), {"nerve": 0.5, "nosy": 0.5, "duty": 0.6})
	await physics_frames(30)
	var foe := player.brawl.engage(man)
	foe.will = 0.4  # (stopped fighting, not yet backing)
	foe.state = &"square"
	var ended := -1
	for i in 60 * 20:
		await physics_frames(1)
		if player.brawl.foes.is_empty():
			ended = i
			break
	var fo := TryBrawl.cfg("foe")
	check(ended > 0 and float(ended) / 60.0 <= float(fo.let_be_s) + float(fo.back_s) + 1.0, "over in %.1f s, his back to a wall" % (float(ended) / 60.0))
	check(_logged("hit_you").is_empty() and _logged("made_his_point").is_empty(), "no blow, no point made: he'd had enough")


## Your jab reaches a man stood at his own reach.
func test_your_jab_reaches_a_man_at_his_own_reach() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("far", Vector3(0, 0, -float(TryBrawl.cfg("foe").reach_m)))
	await physics_frames(30)
	await _tap(&"fire", 4)
	await physics_frames(20)
	check(not _logged("landed").is_empty(), "it lands at %.2f m: %s" % [float(TryBrawl.cfg("foe").reach_m), player.brawl.log.slice(-3)])
	check(player.wounds.hint_up() == TryBrawl.HINT, "and the fight's keys are on the screen")
	check(man != null, "")


## A wound haymaker is read by a man still fighting, by his nerve, once a wind; never by a man mid-swing.
func test_a_fighting_man_reads_a_wound_haymaker_by_his_nerve() -> void:
	Try.set_on(&"brawl", true, false)
	await _player()
	var man := _man("reader", Vector3(0, 0, -0.9), {"nerve": 0.9, "nosy": 0.5, "duty": 0.1, "temper": 1.0})
	await physics_frames(30)
	var foe := player.brawl.engage(man)
	foe.will = 0.9
	var read := 0
	for n in 20:
		foe.next_swing = 99.0  # (not swinging: free to see it)
		foe.swing_t = -1.0
		foe.quiet = 0.0
		Input.action_press(&"fire")
		await physics_frames(20)
		if foe._reads_it:
			read += 1
		Input.action_release(&"aim")
		# (let go without throwing it at him: the wind's what he reads)
		player.brawl._btn[0].down = false
		Input.action_release(&"fire")
		await physics_frames(8)
		if player.brawl.foes.is_empty():
			break
	check(read >= 9 and read <= 20, "a man of nerve 0.9 reads most of them (%d of 20)" % read)
	if player.brawl.foes.is_empty():
		return
	foe.swing_t = 0.1
	foe._wind_seen = false
	Input.action_press(&"fire")
	await physics_frames(16)
	check(not foe._reads_it, "mid-swing he can't")
	player.brawl._btn[0].down = false
	Input.action_release(&"fire")
