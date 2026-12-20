extends TestCase
## Joe, the companion (CompanionBrain, No Justice step 1, #843): he walks with you and waits when
## told; your deeds are never against him; your fights are his and theirs are his; he leaves your man
## to you and steps out of your line; and a wound that would kill him puts him down till it's over.

var world: Node3D
var ballistics: Ballistics
var player: Player
var joe: HumanBody
var brain: CompanionBrain


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(160, 1, 160)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	player.global_position = Vector3.ZERO
	player.rotation = Vector3.ZERO  # facing -Z
	joe = _joe(Vector3(2.0, 0.0, 2.5))
	brain = joe.get_node(^"Brain") as CompanionBrain
	await physics_frames(3)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _joe(at: Vector3) -> HumanBody:
	var man := HumanBody.new()
	man.name = "Joe"
	man.person_id = &"joe"
	var b := CompanionBrain.new()
	b.name = "Brain"
	b.follow_man(player)
	man.add_child(b)
	world.add_child(man)
	man.global_position = at
	return man


func _outlaw(at: Vector3) -> HumanBody:
	var man := HumanBody.new()
	man.name = "Kett"
	man.person_id = &"kett"
	var b := OutlawBrain.new()
	b.name = "Brain"
	b.nerve = 99.0
	man.add_child(b)
	world.add_child(man)
	man.global_position = at
	man.rotation_degrees.y = 180.0
	return man


func _draw() -> void:
	player.select_weapon(player.revolver())
	await wait_until(func() -> bool: return player.revolver().drawn, 120)


func _shoot(from: Vector3, to: Vector3, shooter: Node) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	var exclude: Array[RID] = []
	if shooter == player:
		exclude.append(player.get_rid())
	var b := ballistics.fire(from, (to - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter, exclude)
	b.shooter = shooter
	await wait_until(func() -> bool: return not b.alive, 60)


func test_spared_means_down_not_dead() -> void:
	var p := Physiology.new()
	p.spared = true
	p.brain_dead = true
	p._die(&"brain")
	check(p.alive, "a brain shot doesn't kill a spared man")
	check(not p.is_conscious(), "it puts him out")
	check_eq(p.spared_times, 1, "counted")
	p.blood_ml = 100.0
	p.step(0.1)
	check(p.alive, "nor does bleeding out (%d ml)" % int(p.blood_ml))
	check(p.blood_loss() < p.tuning.death_at_loss, "his blood is kept short of the loss that kills")
	for i in 60 * 30:
		p.step(1.0 / 60.0)
	check(p.is_conscious(), "and he comes to (%.2f lost)" % p.blood_loss())
	p.spared = false  # the rope
	p.brain_dead = true
	p._die(&"brain")
	check(not p.alive, "not spared, he dies like anyone")


func test_he_walks_with_you_and_waits_when_told() -> void:
	player.global_position = Vector3(0, 0, -25)
	var came := await wait_until(func() -> bool:
		return CompanionBrain._flat(joe.global_position, player.global_position) < float(brain.tune.follow_far) + 0.5, 60 * 15)
	check(came, "he comes after you (%.1f m off)" % CompanionBrain._flat(joe.global_position, player.global_position))
	await physics_frames(60 * 2)
	var d := CompanionBrain._flat(joe.global_position, player.global_position)
	check(d > 1.5, "not on top of you (%.1f m)" % d)
	check(not brain.in_your_line(), "nor in front of you")
	# "Wait here."
	var said := brain.told(player)
	check_eq(said, "\"Wait here.\"", "you tell him to wait")
	var at := joe.global_position
	player.global_position = Vector3(0, 0, -50)
	await physics_frames(60 * 6)
	check(CompanionBrain._flat(joe.global_position, at) < 1.5, "he waits where he was (%.1f m)" % CompanionBrain._flat(joe.global_position, at))
	player.look_at(joe.global_position + Vector3.UP * 1.2)
	check(CompanionBrain.in_view(player) == brain, "looked at from %.0f m, your word is for him (the playtest: past 10 m it wasn't)" % CompanionBrain._flat(joe.global_position, player.global_position))
	check_eq(brain.told(player), "\"Come on.\"", "then to come")
	var again := await wait_until(func() -> bool:
		return CompanionBrain._flat(joe.global_position, player.global_position) < float(brain.tune.follow_far) + 0.5, 60 * 15)
	check(again, "and he comes")


func test_your_deeds_are_never_against_him() -> void:
	await _draw()
	player.look_at(joe.global_position + Vector3.UP * 1.2)
	for i in 20:
		Events.deed.emit(player, &"aim_at", joe, player.camera.global_position)
		await physics_frames(6)
	Events.shouted.emit(player, &"drop_it")
	await _shoot(Vector3(0, 1.5, 0), joe.global_position + Vector3(0.6, 1.6, 0), player)
	await physics_frames(60)
	check_eq(brain.relations.stance(player), Relations.Stance.IGNORE, "your gun on him is nothing to him")
	check_eq(brain.mood, OutlawBrain.Mood.CALM, "he doesn't turn on you")
	check(joe.held_gun == null or joe.gun_holstered or brain.target == null, "nor cover you")


func test_your_fight_is_his_and_theirs_is_his() -> void:
	var kett := _outlaw(Vector3(0, 0, -14))
	var kb := kett.get_node(^"Brain") as OutlawBrain
	await physics_frames(30)
	kb.turn_on(player)  # he goes for you
	var joined := await wait_until(func() -> bool: return brain.target == kett, 60 * 6)
	check(joined, "Joe fights the man who's after you (%s)" % brain.describe().substr(0, 60))
	check_eq(kb.relations.stance(joe), Relations.Stance.FIGHT, "and that man fights Joe too")


func test_he_starts_when_you_do() -> void:
	var kett := _outlaw(Vector3(0, 0, -14))
	await physics_frames(30)
	Events.deed.emit(player, &"shoot_at", kett, player.camera.global_position)
	await physics_frames(10)
	check_eq(brain.relations.stance(kett), Relations.Stance.FIGHT, "you shoot at a man: he's Joe's fight")


func test_he_leaves_your_man_to_you() -> void:
	var kett := _outlaw(Vector3(0, 0, -14))
	await _draw()
	player.look_at(kett.global_position + Vector3.UP * 1.2)
	await physics_frames(5)
	check(brain.in_your_sights(kett), "the man in your sights ...")
	check(not brain.yours(kett), "... is fair game while he's whole")
	kett.physiology.wounds = 1
	check(brain.yours(kett), "hurt, he's yours to finish")
	brain.relations.side_with(kett)
	brain._start_fight(kett)
	check(not brain._can_shoot_at(kett), "Joe holds his fire on him")
	(kett.get_node(^"Brain") as OutlawBrain).target = joe
	check(brain._on_me(kett), "once that man's on Joe ...")
	var held := int(brain.stats.held_fire)
	brain._can_shoot_at(kett)
	check_eq(int(brain.stats.held_fire), held, "... Joe doesn't hold off him")
	(kett.get_node(^"Brain") as OutlawBrain).target = null
	player.look_at(Vector3(30, 1.2, 0))
	await physics_frames(5)
	check(not brain.yours(kett), "look away and he isn't")
	Events.bullet_hit.emit({"person": kett, "shooter": player})
	check(brain.yours(kett), "a man you've just hit is yours")
	var other := _outlaw(Vector3(6, 0, -14))
	await physics_frames(3)
	check(not brain.yours(other), "another man isn't")
	Events.deed.emit(player, &"shoot_at", other, player.camera.global_position)
	check(not brain.yours(other), "firing at him alone doesn't make him yours: Joe keeps his head down too (#859)")
	(other.get_node(^"Brain") as OutlawBrain).target = player
	check(brain._on_you(other), "a man whose fight is with you is on you: Joe would rather fight him (#859)")


func test_he_steps_out_of_your_line() -> void:
	await _draw()
	joe.global_position = Vector3(0.2, 0, -5)
	player.rotation = Vector3.ZERO
	await physics_frames(5)
	check(brain.in_your_line(), "stood in front of your gun")
	var out := await wait_until(func() -> bool: return not brain.in_your_line(), 60 * 3)
	check(out, "he's out of it within 3 s (%.1f m off the line)" % absf(brain.line_offset()))
	check(brain.stats.line_steps >= 1, "by stepping aside")


func test_a_killing_wound_puts_him_down_till_its_over() -> void:
	var kett := _outlaw(Vector3(0, 0, -14))
	var kb := kett.get_node(^"Brain") as OutlawBrain
	await physics_frames(30)
	kb.turn_on(player)
	await wait_until(func() -> bool: return brain.target == kett, 60 * 6)
	# A ball through his head.
	var head := (joe.parts[&"head"] as Node3D).global_position
	await _shoot(head + Vector3(0, 0, -3), head, kett)
	var p := joe.physiology
	check(p.alive, "alive (%s)" % p.cause_of_death)
	if not p.is_conscious():
		check(p.spared_times >= 1 or p.concussion > 0.0, "out, a near thing")
	else:
		p._die(&"brain")  # the ball found no brain: the test's killing wound
	check(not p.is_conscious(), "down")
	await physics_frames(60 * 12)
	check(not p.is_conscious(), "and he stays down while the fight's on (%.1f s out)" % brain.stats.out_cold_s)
	kett.queue_free()  # it's over
	var up := await wait_until(func() -> bool: return p.is_conscious() and not joe.limp, 60 * 25)
	check(up, "he comes to and gets up after it (conscious %s, limp %s)" % [p.is_conscious(), joe.limp])
	check(p.alive, "alive")


## Your shot, as the revolver fires it: the shot heard (Events.shot_fired: who was it at) and its ball.
func _fire(from: Vector3, to: Vector3) -> void:
	Events.shot_fired.emit(from, (to - from).normalized(), player)
	await _shoot(from, to, player)


## #1524 (the hideout): you fire at the men shooting at the two of you and Joe, beside your line, takes
## your strays (by him and in him). Never grounds to turn: a word, and he ducks.
func test_your_strays_in_a_shared_fight_never_turn_him() -> void:
	var kett := _outlaw(Vector3(0, 0, -30))
	var kb := kett.get_node(^"Brain") as OutlawBrain
	await _draw()
	await physics_frames(30)
	kb.turn_on(player)
	await wait_until(func() -> bool: return brain.target == kett, 60 * 6)
	check(brain.in_a_shared_fight(), "a fight the two of you share")
	var said: Array[String] = []
	var hear := func(who: Node, text: String) -> void:
		if who == joe:
			said.append(text)
	Events.spoke.connect(hear)
	var eye := Vector3(0, 1.5, 0)
	for i in 6:
		# Your shot at Kett (its line by him), its ball by Joe (or, every third, in him).
		var chest := (kett.parts[&"chest"] as Node3D).global_position
		Events.shot_fired.emit(eye, (chest + Vector3(0.5, 0, 0) - eye).normalized(), player)
		if i % 3 == 2:
			Events.bullet_hit.emit({"person": joe, "shooter": player, "kind": &"graze"})
		else:
			Events.near_miss.emit(joe, player, 0.8, joe.global_position + Vector3.UP * 1.3, 250.0, false)
		await physics_frames(40)
	# And near misses with no shot heard at all (a ball you fired, read late): in the fight, still a word.
	for i in 3:
		Events.near_miss.emit(joe, player, 1.0, joe.global_position + Vector3.UP * 1.3, 250.0, false)
		await physics_frames(40)
	Events.spoke.disconnect(hear)
	check(not brain.turned, "your strays by and in him, fired at Kett: he never turns (%s)" % brain.describe())
	check(not said.has("Then I stop you."), "nor says so (%s)" % [said])
	check(said.any(func(l: String) -> bool: return l in brain.data.lines.watch or l in brain.data.lines.your_shot), "a word (%s)" % [said])
	check(brain.relations.stance(player) != Relations.Stance.FIGHT, "your fight isn't his to settle with you")


## ... but two balls in him on purpose (nobody else on the line) and he turns, in a fight or not.
func test_two_balls_in_him_on_purpose_turn_him() -> void:
	await _draw()
	joe.global_position = Vector3(0, 0, -6)
	await physics_frames(10)
	var eye := Vector3(0, 1.5, 0)
	for i in 2:
		var chest := (joe.parts[&"chest"] as Node3D).global_position
		player.look_at(chest)
		Events.shot_fired.emit(eye, (chest - eye).normalized(), player)
		Events.bullet_hit.emit({"person": joe, "shooter": player, "kind": &"bullet"})
		await physics_frames(20)
	check(brain.turned, "twice in him at him: he turns (%s)" % brain.describe())
	check_eq(brain.target, player, "his fight's with you")


## ... in a fight too: your gun turned off Kett onto Joe, twice in him.
func test_two_balls_in_him_on_purpose_in_a_fight_turn_him() -> void:
	var kett := _outlaw(Vector3(0, 0, -30))
	var kb := kett.get_node(^"Brain") as OutlawBrain
	await _draw()
	await physics_frames(30)
	kb.turn_on(player)
	await wait_until(func() -> bool: return brain.target == kett, 60 * 6)
	joe.global_position = Vector3(8, 0, -4)
	await physics_frames(10)
	var eye := Vector3(0, 1.5, 0)
	for i in 2:
		var chest := (joe.parts[&"chest"] as Node3D).global_position
		Events.shot_fired.emit(eye, (chest - eye).normalized(), player)
		Events.bullet_hit.emit({"person": joe, "shooter": player, "kind": &"bullet"})
		await physics_frames(20)
	check(brain.turned, "twice in him at him, mid-fight: he turns (%s)" % brain.describe())


## And once you're down he puts no more into you (#1524: three more after you'd blacked out).
func test_no_fire_into_you_down() -> void:
	await _draw()
	brain._turn_on_you()
	await physics_frames(30)
	check(brain.turned, "turned")
	player.wounds.stays_down = true  # (no coming round in the 6 s: the blackout's 4 s)
	player.wounds.physiology.blood_ml = 2800.0  # out cold, blood short (as test_chaos_faults puts you down)
	await physics_frames(5)
	check(not player.wounds.physiology.is_conscious(), "you're out")
	check(not brain._can_shoot_at(player), "he won't fire into a man who's down")
	var shots := [0]
	var count := func(_o: Vector3, _d: Vector3, who: Node) -> void:
		if who == joe:
			shots[0] += 1
	Events.shot_fired.connect(count)
	await physics_frames(60 * 6)
	Events.shot_fired.disconnect(count)
	check_eq(shots[0], 0, "no shots from Joe in 6 s with you down")
	check(brain.target != player, "and he's done with you (%s)" % brain.describe())


## #1848 (Sean: Joe's back always to you): his model's face is on his body's front (-Z, the way face()
## and walk_to turn him), so a turn to you shows you his face.
func test_his_face_is_on_his_front() -> void:
	var rep := PeopleBodies.report(CompanionBrain.STAND_IN)
	var eyes: Dictionary = rep.get("eyes", {})
	check(eyes.has("left") and eyes.has("right"), "the stand-in's eyes are in his report (%s)" % [eyes.keys()])
	if eyes.has("left"):
		check(float(eyes.left[2]) < 0.0 and float(eyes.right[2]) < 0.0, "his eyes on his -Z side, his front (%s)" % [eyes])


## #1848: standing by you he faces you (not where you look: with you looking at him that was his back
## to you), and when you walk round him he turns to you.
func test_by_you_he_faces_you() -> void:
	player.global_position = Vector3.ZERO
	joe.global_position = Vector3(0.0, 0.0, -2.6)
	joe.rotation.y = 0.0  # (his front -Z: his back to you)
	player.look_at(joe.global_position + Vector3.UP * 1.5)
	await physics_frames(60 * 2)
	var off := brain.off_facing(player.camera.global_position)
	check(off < 30.0, "he's turned to you (%.0f deg off)" % off)
	# You walk round behind where he was facing: he turns again.
	player.global_position = Vector3(0.0, 0.0, -5.2)
	player.look_at(joe.global_position + Vector3.UP * 1.5)
	await physics_frames(60 * 2)
	off = brain.off_facing(player.camera.global_position)
	check(off < 30.0, "walked round him, he turns to you (%.0f deg off)" % off)


## You walking at him, step by step at a walk (your velocity his cue).
func _walk_at(dir: Vector3, seconds: float) -> void:
	player.set_physics_process(false)
	for i in int(seconds * 60.0):
		player.velocity = dir * 1.4
		player.global_position += dir * 1.4 / 60.0
		await physics_frames(1)
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)


## #1848 (Sean: Joe stood in the cabin's doorway, and the doctor's, and shut you in): you walk at him
## and he steps out of your way.
func test_he_gives_way_when_you_walk_at_him() -> void:
	player.global_position = Vector3.ZERO
	joe.global_position = Vector3(0.1, 0.0, -2.0)
	await physics_frames(10)
	await _walk_at(Vector3.FORWARD, 1.4)
	var side := absf(joe.global_position.x)
	check(side > 0.75 or joe.global_position.z < player.global_position.z - 0.8, "out of your way (%.2f m off your line, z %.2f)" % [side, joe.global_position.z])


## The same in a doorway: a wall across your way with a door's gap, Joe standing in it; you walk at him
## and he's out of the doorway (through it ahead of you and aside, the jambs either side of him).
func test_he_clears_a_doorway_you_walk_at() -> void:
	for x: float in [-2.6, 2.6]:
		var wall := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(4.2, 2.6, 0.2)
		cs.shape = bx
		wall.add_child(cs)
		world.add_child(wall)
		wall.global_position = Vector3(x, 1.3, -3.0)
	player.global_position = Vector3(0.0, 0.0, 0.5)
	joe.global_position = Vector3(0.05, 0.0, -3.0)
	joe.rotation.y = 0.0
	await physics_frames(10)
	await _walk_at(Vector3.FORWARD, 1.6)
	await physics_frames(60)
	var j := joe.global_position
	var in_door := absf(j.x) < 0.9 and absf(j.z + 3.0) < 0.6
	check(not in_door, "Joe's out of the doorway (%.2f, %.2f)" % [j.x, j.z])


## #1865 (the hideout's playtest: Pete and Amos gave up, died a minute on, and Joe said "That one is
## down."): the man Joe's fighting gives up in his sight and Joe holds fire on him; when that man dies of
## what broke him, Joe doesn't call it as a man he put down.
func test_he_holds_fire_on_a_man_who_gives_up() -> void:
	var kett := _outlaw(Vector3(0, 0, -16))
	var kb := kett.get_node(^"Brain") as OutlawBrain
	await physics_frames(30)
	kb.turn_on(player)
	var on := await wait_until(func() -> bool: return brain.target == kett and brain.senses.sees(kett), 60 * 6)
	check(on, "Joe's in it with him and sees him (%s)" % brain.describe())
	kb._said_at = -INF
	kb._surrender()
	check_eq(kb.mood, OutlawBrain.Mood.SURRENDERED, "his hands up")
	var shots := [0]
	var count := func(_o: Vector3, _d: Vector3, who: Node) -> void:
		if who == joe:
			shots[0] += 1
	var said: Array[String] = []
	var hear := func(who: Node, text: String) -> void:
		if who == joe:
			said.append(text)
	Events.shot_fired.connect(count)
	Events.spoke.connect(hear)
	await physics_frames(60 * 8)
	check(brain.senses.sees(kett), "Joe still sees him")
	check_eq(shots[0], 0, "no shot from Joe in 8 s at a man with his hands up")
	check(not brain._can_shoot_at(kett), "nor will he")
	kett.physiology._die(&"blood_loss")  # bled out of what broke him
	await physics_frames(20)
	Events.shot_fired.disconnect(count)
	Events.spoke.disconnect(hear)
	var downs: Array = brain.data.lines.down
	check(not said.any(func(l: String) -> bool: return l in downs), "no \"That one is down.\" for a man who'd quit (%s)" % [said])


## The direction pass (#1874, 6.8): his leg hit, "Tie it off. Quick."; not dressed `leg_again_s` later,
## "Harlan. My leg." once; dressed before it, never.
func test_his_leg_not_tied_off_he_asks_again_once() -> void:
	var said: Array[String] = []
	var on_spoke := func(who: Node, text: String) -> void:
		if who == joe:
			said.append(text)
	Events.spoke.connect(on_spoke)
	brain.tune["leg_again_s"] = 0.6
	joe.physiology._add_bleed(&"bullet", &"thigh_l", 1.0)
	joe.physiology.wounds += 1  # (a real hit counts one; "My leg" needs a wound on him, #2089)
	brain._on_my_hit({"segment": "thigh_l", "kind": &"bullet", "shooter": null})
	check(await wait_until(func() -> bool: return said.has("Harlan. My leg."), 60 * 4), "asked again (%s)" % [said])
	await physics_frames(90)
	check_eq(said.count("Harlan. My leg."), 1, "once")
	# Dressed before the stall: never.
	brain.leg_stalls.clear()
	said.clear()
	brain.tune["leg_again_s"] = 2.0
	await physics_frames(40)
	for b: Dictionary in joe.physiology.bleeds:
		b["pressure"] = true
	await physics_frames(60 * 3)
	check(not said.has("Harlan. My leg."), "dressed: not asked (%s)" % [said])
	Events.spoke.disconnect(on_spoke)
