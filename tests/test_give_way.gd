extends TestCase
## Never stuck behind a man (#1939, PlayerGiveWay; config/give_way.json): a man in a doorway gives way and you're
## through within a set time; walking into a man you slide round him (no dead stop); a man who won't or can't
## move gets a gentle push, never a hostile one; done often it's a small deed (`rude`); nobody's pushed through a
## wall; a packed bar on payday night is crossed from the door to the bar without a V shove.
const SpecBuilding := preload("res://src/structures/spec_building.gd")
var world: Node3D
var player: Player


func before_each() -> void:
	world = Node3D.new()
	world.name = "GiveWayWorld"
	add_child(world)
	_box(Vector3(80, 1, 80), Vector3(0, -0.5, 0))


func after_each() -> void:
	for a: StringName in [&"move_forward", &"shove"]:
		Input.action_release(a)
	world.queue_free()
	await physics_frames(2)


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


func _loose(size: Vector3, at: Vector3) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.collision_layer = Layers.WORLD
	b.freeze = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	b.add_child(shape)
	b.position = at
	world.add_child(b)
	return b


func _man(at: Vector3, facing_deg := 0.0) -> HumanBody:
	var man := HumanBody.new()
	man.position = at
	man.rotation.y = deg_to_rad(facing_deg)
	world.add_child(man)
	return man


func _player(at: Vector3, face: Vector3) -> Player:
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	player.global_position = at
	player.velocity = Vector3.ZERO
	_face(face)
	await physics_frames(4)
	return player


func _face(target: Vector3) -> void:
	var to := target - player.global_position
	player.global_rotation.y = atan2(-to.x, -to.z)


## Walk at `target` (turned to it each tick) till within `near` m of it or `seconds` are out: the time taken
## (INF if not there).
func _walk(target: Vector3, seconds: float, near := 0.5) -> float:
	Input.action_press(&"move_forward")
	var t := 0.0
	var dt := 1.0 / Engine.physics_ticks_per_second
	while t < seconds:
		_face(target)
		await physics_frames(1)
		t += dt
		var flat := target - player.global_position
		flat.y = 0.0
		if flat.length() < near:
			Input.action_release(&"move_forward")
			return t
	Input.action_release(&"move_forward")
	return INF


## Is his walk's sweep (a ball at his middle) inside a wall or anything fixed?
func _in_a_wall(man: HumanBody) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = HumanBody.WALK_RADIUS - 0.04
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, man.global_position + Vector3.UP * 0.75)
	q.collision_mask = Layers.WORLD
	return not World.space(man).intersect_shape(q, 1).is_empty()


func test_walking_into_a_man_you_slide_round_him() -> void:
	# Hostile: he won't step aside or be pushed, so all the headway is your squeeze round him.
	var man := _man(Vector3(0, 0, -2.0))
	man.set_meta(&"hostile", true)
	await _player(Vector3(0.03, 0, 0), Vector3(0, 0, -6))
	await physics_frames(10)
	var start := man.global_position
	var took := await _walk(Vector3(0.03, 0, -4.0), 5.0)
	check(took < 4.0, "past him in %.1f s (not a dead stop)" % took)
	check(man.global_position.distance_to(start) < 0.1, "he stood his ground (%.2f m)" % man.global_position.distance_to(start))
	check_eq(int(player.give_way.stats.nudged), 0, "a hostile man's never nudged")
	check(int(player.give_way.stats.squeezed) > 0, "you squeezed round him")


func test_a_man_ahead_steps_aside() -> void:
	var man := _man(Vector3(0.15, 0, -2.5))
	await _player(Vector3(0, 0, 0), Vector3(0, 0, -6))
	await physics_frames(10)
	var took := await _walk(Vector3(0, 0, -5.0), 5.0)
	check(took < 3.6, "by him at a near walk's pace in %.1f s" % took)
	check(man.global_position.x > 0.4, "he stepped aside to his own side (x %.2f)" % man.global_position.x)
	check_eq(int(player.give_way.stats.nudged), 0, "no push needed")
	await physics_frames(60)
	check(not man.give_way_hold, "and once you're by, his own day has him again")


func test_a_hostile_man_in_a_doorway_doesnt_yield() -> void:
	# A wall with a 1 m gap: he stands in it.
	_box(Vector3(6, 2.4, 0.2), Vector3(-3.5, 1.2, -2.0))
	_box(Vector3(6, 2.4, 0.2), Vector3(3.5, 1.2, -2.0))
	var man := _man(Vector3(0, 0, -2.0))
	man.set_meta(&"hostile", true)
	await _player(Vector3(0, 0, 0), Vector3(0, 0, -6))
	await physics_frames(10)
	var start := man.global_position
	var took := await _walk(Vector3(0, 0, -4.0), 4.0)
	check(took == INF, "he keeps you out")
	check(man.global_position.distance_to(start) < 0.1, "he didn't give an inch (%.2f m)" % man.global_position.distance_to(start))
	check(player.global_position.z > -1.7, "and you didn't go through him (z %.2f)" % player.global_position.z)
	check_eq(int(player.give_way.stats.nudged), 0, "nor push him")


## The shack's front door (#2000, #1761): its kicked leaf stood open into the room, you against the leaf's end. The
## way through is the doorway beside it, never the 0.9 m pocket on its hinge side, stood right at the leaf's end or
## held off it a hand (a piece of the broken door underfoot).
func test_the_pocket_behind_a_leaf_is_no_way_through() -> void:
	_box(Vector3(6, 2.4, 0.2), Vector3(-3.5, 1.2, -2.0))
	_box(Vector3(6, 2.4, 0.2), Vector3(3.35, 1.2, -2.0))
	_box(Vector3(0.05, 2.0, 0.9), Vector3(0.325, 1.0, -1.45))  # (the leaf: from the wall's face to z -1)
	await _player(Vector3(0.3, 0, 0), Vector3(0.3, 0, -6))
	await physics_frames(10)
	for slack: float in [0.01, 0.03, 0.05, 0.06, 0.08, 0.1]:
		player.global_position = Vector3(0.3, 0.02, -1.0 + player.tuning.radius + slack)
		await physics_frames(1)
		var legs := player.give_way._gap_spot(Vector3(0, 0, -1))
		check(not legs.is_empty() and legs[-1].x < 0.1, "%.2f m off the leaf's end: round by the doorway (%s)" % [slack, legs])


## Deeper in that pocket the doorway is further over than the first look reaches (#2212): held, it looks again, wider.
func test_deep_behind_a_leaf_the_walk_looks_again_and_you_get_out() -> void:
	_box(Vector3(6, 2.4, 0.2), Vector3(-3.5, 1.2, -2.0))
	_box(Vector3(6, 2.4, 0.2), Vector3(3.35, 1.2, -2.0))
	_box(Vector3(0.05, 2.0, 0.9), Vector3(0.325, 1.0, -1.45))  # (the leaf: from the wall's face to z -1)
	await _player(Vector3(1.15, 0, -1.55), Vector3(1.15, 0, -8))
	Input.action_press(&"move_forward")
	var out := await wait_until(func() -> bool: return player.global_position.z < -2.6, 60 * 8)
	Input.action_release(&"move_forward")
	check(out, "out of the pocket and through (at %s)" % player.global_position)


## A look for the way through is spread over ticks (#2334: saloon B's west wall, 20-50 ms in one): the same sweeps in
## the same order, so the same way round (or none) as all at once.
func test_a_look_spread_over_ticks_finds_what_it_would_at_once() -> void:
	_box(Vector3(6, 2.4, 0.2), Vector3(-3.5, 1.2, -2.0))
	_box(Vector3(6, 2.4, 0.2), Vector3(3.35, 1.2, -2.0))
	_box(Vector3(0.05, 2.0, 0.9), Vector3(0.325, 1.0, -1.45))  # (the leaf: from the wall's face to z -1)
	_box(Vector3(0.4, 0.9, 0.4), Vector3(-2.0, 0.45, -0.9))  # (a table by the wall)
	await _player(Vector3(0.3, 0, 0), Vector3(0.3, 0, -6))
	await physics_frames(10)
	var gw := player.give_way
	var found := 0
	var none := 0
	for at: Vector3 in [Vector3(0.3, 0.02, -0.65), Vector3(0.75, 0.02, -1.55), Vector3(1.15, 0.02, -1.55), Vector3(-1.1, 0.02, -1.55),
			Vector3(-2.0, 0.02, -1.55), Vector3(4.0, 0.02, -1.55), Vector3(-4.0, 0.02, -1.55)]:
		player.global_position = at
		await physics_frames(1)
		for skip: float in [0.0, 1.0, -1.0]:
			for most: float in [0.9, 1.35]:
				gw._gap_most = most
				var s0 := gw.sweeps
				var whole := gw._gap_spot(Vector3(0, 0, -1), skip)
				var whole_sweeps := gw.sweeps - s0
				var k := gw._new_look(player.global_transform, Vector3(0, 0, -1), skip)
				s0 = gw.sweeps
				var goes := 0
				while not k.done and goes < 1000:
					gw._look_on(k, gw._look_budget())
					goes += 1
				check(k.legs == whole, "at %s, side %d left out, %.2f m: %s as at once %s" % [at, skip, most, k.legs, whole])
				check_eq(gw.sweeps - s0, whole_sweeps, "by the same sweeps")
				found += 0 if whole.is_empty() else 1
				none += 1 if whole.is_empty() else 0
	check(found >= 5 and none >= 5, "both kinds looked at (%d found, %d none)" % [found, none])


## Pushing on into a wall with no way round it: the look goes on tick after tick, never the whole of it in one.
func test_held_at_a_wall_no_tick_does_the_whole_look() -> void:
	_box(Vector3(12, 2.4, 0.2), Vector3(0, 1.2, -1.0))
	await _player(Vector3(0, 0, -0.5), Vector3(0, 0, -8))
	var gw := player.give_way
	var before := gw.sweeps
	var most := 0
	Input.action_press(&"move_forward")
	for i in 180:
		var was := gw.sweeps
		await physics_frames(1)
		most = maxi(most, gw.sweeps - was)
	Input.action_release(&"move_forward")
	check(gw.sweeps - before > 300, "he looks, and looks again further (%d sweeps in 3 s)" % (gw.sweeps - before))
	check(most <= int(gw.d.gap_look_sweeps) + 2, "no tick makes more than its share (%d)" % most)
	check(player.global_position.z > -0.9 and absf(player.global_position.x) < 0.2, "and the wall holds you where you pushed (%s)" % player.global_position)


## Down flat in the middle of a look, before a gap only a crawling man fits under: on in under it, whatever tick of the
## look you got down on (begun crouched, it went on flat, found "a way round" and took you back from the gap).
func test_down_flat_in_the_middle_of_a_look_you_go_in_under() -> void:
	_box(Vector3(6, 0.2, 2.4), Vector3(0, 0.75, -3.0))
	for after: int in [1, 4, 8, 14, 20]:
		await _player(Vector3(0, 0, -1.0), Vector3(0, 0, -8))
		player.force_crouch = true
		Input.action_press(&"move_forward")
		var looking := await wait_until(func() -> bool: return player.give_way._gap_look != null, 60 * 4)
		check(looking, "held at its edge crouched, he looks for a way round")
		await physics_frames(after)
		player.force_crawl = true
		await physics_frames(150)
		Input.action_release(&"move_forward")
		check(player.is_crawling and player.global_position.z < -1.8, "down %d ticks into it: in under it (z %.2f)" % [after, player.global_position.z])
		player.queue_free()
		await physics_frames(2)


## The way round found, then blocked as you take it (#1752): back to where you looked from, the other side looked at on
## your way there, and through by it.
func test_the_way_round_blocked_you_go_by_the_other_side() -> void:
	_box(Vector3(0.9, 2.4, 0.2), Vector3(0, 1.2, -1.0))  # (a pier, open floor to both sides)
	await _player(Vector3(0, 0, -0.5), Vector3(0, 0, -8))
	var gw := player.give_way
	Input.action_press(&"move_forward")
	var took := await wait_until(func() -> bool: return gw._gap_to != Vector3.INF, 60 * 3)
	check(took, "a way round it found")
	var first := gw._gap_sgn
	var right := Vector3(1, 0, 0) * first
	_box(Vector3(0.1, 2.4, 3.0), Vector3(0, 1.2, 0.3) + right * (player.tuning.radius + 0.1))  # (that side shut, close by you)
	var most := 0
	var out := false
	for i in 60 * 8:
		var was := gw.sweeps
		await physics_frames(1)
		most = maxi(most, gw.sweeps - was)
		if player.global_position.z < -1.6:
			out = true
			break
	Input.action_release(&"move_forward")
	check(out, "round it and on (at %s)" % player.global_position)
	check(out and player.global_position.dot(right) < 0.2, "by the other side")
	check(most <= int(gw.d.gap_look_sweeps) + 4, "no tick made the whole look (%d sweeps at most)" % most)


## A slanted leg behind you, grazing your shoulder (#2212: a bunk's, in the shack): the look back slides past it.
func test_a_slanted_leg_behind_you_does_not_stop_the_look_back() -> void:
	_box(Vector3(6, 2.4, 0.2), Vector3(-3.5, 1.2, -2.0))
	_box(Vector3(6, 2.4, 0.2), Vector3(3.35, 1.2, -2.0))
	_box(Vector3(0.05, 2.0, 0.9), Vector3(0.325, 1.0, -1.45))
	var leg := _box(Vector3(0.05, 2.0, 0.8), Vector3(1.1, 1.0, -0.95))
	leg.rotation.y = deg_to_rad(-18.0)
	await _player(Vector3(0.75, 0, -1.55), Vector3(0.75, 0, -8))
	Input.action_press(&"move_forward")
	var out := await wait_until(func() -> bool: return player.global_position.z < -2.6, 60 * 8)
	Input.action_release(&"move_forward")
	check(out, "out of the pocket and through (at %s)" % player.global_position)


## Main's red of 2026-12-25 (the shack's front door again): a loose bit of the broken door underfoot. A sweep that starts
## in anything meets nothing after, so the look read clear through the leaf and the wall.
func test_a_loose_piece_underfoot_does_not_hide_the_wall() -> void:
	_box(Vector3(8, 2.4, 0.2), Vector3(0, 1.2, -1.0))
	await _player(Vector3(0, 0.05, 0), Vector3(0, 0, -5))
	var gw := player.give_way
	var bits: Array[RigidBody3D] = []
	for touch: float in [0.0, 0.002, 0.005, 0.01, 0.015, 0.02, 0.04]:
		for b in bits:
			b.position.y = -5.0
		bits = [_loose(Vector3(0.6, 0.1, 0.6), Vector3(0.0, 0.05, 0.0)), _loose(Vector3(0.1, 0.6, 0.6), Vector3(player.tuning.radius + 0.05 - touch, 0.4, 0.0))]
		player.global_position = Vector3(0, 0.1 - touch, 0)
		await physics_frames(1)
		var xf := Transform3D(player.global_basis, Vector3(0, 0.1 - touch, 0))
		check(not gw._through(xf, Vector3(0, 0, -2.0)), "a wall before you is a wall, with a loose piece touching you by %.3f m" % touch)
		check(gw._through(xf, Vector3(0, 0, 1.0)), "and the open way behind you is open (%.3f m)" % touch)


## Up on a loose board lying in a doorway, your head at its lintel, your shoulder a finger off its jamb (the shack's front
## door, 2026-12-25: the jamb stopped the stoop, and you were held there): you step off it, and through.
func test_up_on_a_loose_board_with_your_head_at_the_lintel_you_step_off_it() -> void:
	await _player(Vector3(0, 0.05, 3.0), Vector3(0, 0, -8))
	await physics_frames(10)
	var tall := player.collision.position.y + (player.collision.shape as CapsuleShape3D).height * 0.5
	_box(Vector3(6, 0.5, 0.3), Vector3(0, tall + 0.03 + 0.25, -0.5))  # (the lintel)
	_box(Vector3(1.0, 2.4, 0.3), Vector3(-0.5 - player.tuning.radius * 0.95 + 0.01, 1.2, -0.55))  # (the jamb, at your left)
	var board := _loose(Vector3(1.25, 0.23, 1.2), Vector3(0.36, 0.115, -0.35))
	board.mass = 4.0
	board.add_to_group(&"rubble")
	player.global_position = Vector3(0, 0.24, 0.1)
	player.velocity = Vector3.ZERO
	Input.action_press(&"move_forward")
	var out := await wait_until(func() -> bool: return player.global_position.z < -1.5, 60 * 6)
	Input.action_release(&"move_forward")
	check(out, "off it and through (you %s)" % player.global_position)
	await physics_frames(20)
	check(not player.wading_through(board), "clear of it, it's solid to you")


## And a man stood at the leaf's end, on the one way round it out of its pocket: he's asked to give way, and the way
## round isn't thrown away on touching him.
func test_a_man_on_the_way_round_a_leaf_gives_way() -> void:
	_box(Vector3(6, 2.4, 0.2), Vector3(-3.5, 1.2, -2.0))
	_box(Vector3(6, 2.4, 0.2), Vector3(3.35, 1.2, -2.0))
	_box(Vector3(0.05, 2.0, 0.9), Vector3(0.325, 1.0, -1.45))  # (the leaf: from the wall's face to z -1)
	_box(Vector3(0.2, 2.4, 6.0), Vector3(1.3, 1.2, 0.0))  # (the bunk's side of the pocket)
	for x: float in [0.0, 0.15, 0.3]:
		var man := _man(Vector3(x, 0.0, -0.6), 0.0)
		await _player(Vector3(0.78, 0.02, -1.55), Vector3(0.78, 0, -8))
		Input.action_press(&"move_forward")
		var out := await wait_until(func() -> bool: return player.global_position.z < -2.6, 60 * 8)
		Input.action_release(&"move_forward")
		check(out, "he's at %.2f: out of the pocket and through (you %s, he %s)" % [x, player.global_position, man.global_position])
		man.queue_free()
		player.queue_free()
		await physics_frames(2)


func test_a_man_in_a_doorway_backs_out_and_you_are_through() -> void:
	_box(Vector3(6, 2.4, 0.2), Vector3(-3.5, 1.2, -2.0))
	_box(Vector3(6, 2.4, 0.2), Vector3(3.5, 1.2, -2.0))
	var man := _man(Vector3(0.05, 0, -2.0))
	await _player(Vector3(0, 0, 0), Vector3(0, 0, -6))
	await physics_frames(10)
	var took := await _walk(Vector3(0, 0, -4.0), 6.0)
	check(took < 5.0, "through the doorway in %.1f s" % took)
	check(not _in_a_wall(man), "he's not in the wall (%s)" % man.global_position)
	check(absf(man.global_position.z + 2.0) > 0.3, "he backed out of it (z %.2f)" % man.global_position.z)


## The shack's door, Kett come back into it (2026-12-25): a man in a nook with nowhere to step, a wall
## on the side you'd been going round him by, the floor open on the other. Held there for as long as you walked;
## after a beat it's round him by the open side.
func test_held_between_a_man_who_cant_move_and_a_wall_you_go_round_the_other_side() -> void:
	_box(Vector3(0.2, 2.4, 30.0), Vector3(-0.45, 1.2, 0.0))  # the wall at your left
	_box(Vector3(0.36, 2.4, 0.3), Vector3(-0.17, 1.2, -0.75))  # and its return, at his left
	_box(Vector3(1.0, 2.4, 0.2), Vector3(0.1, 1.2, -1.0))  # behind him
	_box(Vector3(0.1, 2.4, 0.3), Vector3(0.66, 1.2, -0.75))  # at his right
	var man := _man(Vector3(0.32, 0.0, -0.6), 180.0)
	await _player(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.0, -5.0))
	var gw := player.give_way
	Input.action_press(&"move_forward")
	var held := await wait_until(func() -> bool: return gw.contact == man, 60)
	check(held, "you're against him")
	gw._side = -1.0  # by the wall (his right-hand side of the line to him is +x)
	var out := await wait_until(func() -> bool: return player.global_position.x > 0.6, 60 * 5)
	check(out, "round him by the open side within 5 s (you %s, he %s, %s)" % [player.global_position, man.global_position, gw.stats])


func test_a_slow_man_in_a_narrow_way_gets_a_gentle_push() -> void:
	# A gap 1.1 m wide and 1.6 m long (between a stove and a counter); he's drunk and busy (slow to move), so
	# you're on him before he steps.
	_box(Vector3(0.2, 2.4, 1.6), Vector3(-0.65, 1.2, -1.3))
	_box(Vector3(0.2, 2.4, 1.6), Vector3(0.65, 1.2, -1.3))
	var man := _man(Vector3(0.0, 0, -1.0))
	man.set_meta(&"drunk", true)
	man.set_meta(&"busy", true)
	await _player(Vector3(0, 0, 0.2), Vector3(0, 0, -6))
	await physics_frames(4)
	var pushes: Array = []
	player.give_way.nudged.connect(func(m: HumanBody, rude: bool) -> void: pushes.append([m, rude]))
	var took := await _walk(Vector3(0, 0, -5.0), 8.0)
	check(pushes.size() >= 1, "a hand on his shoulder (%d)" % pushes.size())
	check(took < 6.0, "and you're through in %.1f s" % took)
	check(not _in_a_wall(man), "not pushed into the wall (%s)" % man.global_position)
	check_eq(player.shove.phase(), &"", "never V's shove")


func test_pushing_by_often_is_rude() -> void:
	var men: Array[HumanBody] = []
	for i in 4:
		men.append(_man(Vector3(i * 3.0, 0, -0.7)))
	await _player(Vector3(0, 0, 0), Vector3(0, 0, -6))
	await physics_frames(10)
	var deeds: Array = []
	var on := func(actor: Node, kind: StringName, target: Node, _at: Vector3) -> void:
		if actor == player:
			deeds.append([kind, target])
	Events.deed.connect(on)
	for i in 4:
		player.global_position = men[i].global_position + Vector3(0, 0, 0.7)
		await physics_frames(2)
		player.give_way.nudge(men[i], Vector3(0, 0, -1))
		await physics_frames(2)
	Events.deed.disconnect(on)
	var rude := deeds.filter(func(x: Array) -> bool: return x[0] == &"rude")
	check_eq(int(player.give_way.stats.nudged), 4, "four nudges")
	check_eq(rude.size(), 2, "the third and fourth are rude (%d)" % rude.size())
	check(deeds.filter(func(x: Array) -> bool: return x[0] == &"shove").is_empty(), "never a shove deed")
	var hostile := _man(Vector3(20, 0, 0))
	hostile.set_meta(&"hostile", true)
	await physics_frames(2)
	check(not player.give_way.nudge(hostile, Vector3(0, 0, -1)), "a hostile man's never nudged")


## The doctor's house as the valley builds it, its street door open, and a man stood in it (#1944: ChatGPT's day 1
## playtest found Doc in his own doorway and walking forward got nowhere).
func test_doc_in_his_own_doorway_lets_you_in() -> void:
	var b := SpecBuilding.new()
	b.load_spec("res://config/buildings/doctor.json")
	b.spec_path = "res://config/buildings/doctor.json"
	b.structure_id = &"t_doctor"
	b.doors_on = true
	world.add_child(b)
	var doors := Doors.new()
	world.add_child(doors)
	doors.add_buildings({"doctor": b})
	await physics_frames(3)
	var d: DoorLeaf = null
	for x in doors.leaves:
		if x.outside and x.walled and (d == null or x.middle().z < d.middle().z):
			d = x
	check(d != null, "the street door")
	if d == null:
		return
	d.lock = &"none"
	doors.swing(d, 95.0)
	await physics_frames(90)
	var into := (b.global_transform.basis * d.into).normalized()
	into.y = 0.0
	into = into.normalized()
	var mid := d.middle()
	var doc := _man(mid + into * 0.1, rad_to_deg(atan2(into.x, into.z)))  # facing out at you
	# His stoop (the valley's ground comes up to his door; here, flat ground and a box under it).
	_box(Vector3(2.4, mid.y, 2.4), Vector3(mid.x, mid.y * 0.5, mid.z) - into * 1.45)
	await _player(mid - into * 1.2 + Vector3.UP * 0.05, mid + into * 3.0)
	await physics_frames(10)
	var took := await _walk(mid + into * 1.8, 6.0, 0.4)
	check(took < 5.0, "in past him in %.1f s (%s)" % [took, player.give_way.describe()])
	check(not _in_a_wall(doc), "he's not in his wall (%s)" % doc.global_position)
	check_eq(int(player.give_way.stats.rude), 0, "and nothing rude in getting by him")


## Saloon B packed on a payday night (#1939, Sean: "especially if we do crowded bar nights"): sixteen men stood
## between the corner doors and the bar; you cross from the doors to the bar within a set time, no V shove, nobody
## pushed into a wall, and men part for you.
func test_a_packed_bar_is_crossed_door_to_bar() -> void:
	var b := SpecBuilding.new()
	b.load_spec("res://config/buildings/saloon_b.json")
	b.spec_path = "res://config/buildings/saloon_b.json"
	b.structure_id = &"t_saloon_b"
	world.add_child(b)
	await physics_frames(5)
	var xf := b.global_transform
	var floor_y := 0.96
	# The corner doors' inside, a turn at the front windows, and the bar's front (barman_a's counter).
	var start := xf * Vector3(10.6, floor_y, 1.5)
	var turn := xf * Vector3(3.7, floor_y, 1.5)
	var lane := xf * Vector3(3.6, floor_y, 6.4)  # down the lane in front of the bar
	var bar := xf * Vector3(2.9, floor_y, 7.0)
	var space := World.space(b)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1939
	var spots: Array[Vector3] = []
	var cands: Array[Vector3] = []
	for zi in 7:
		for xi in 10:
			cands.append(Vector3(4.2 + xi * 0.62 + rng.randf_range(-0.12, 0.12), floor_y, 0.75 + zi * 0.3 * 2.0 * 0.5 + rng.randf_range(-0.1, 0.1)))
	for zi in 10:
		for xi in 3:
			cands.append(Vector3(2.75 + xi * 0.7 + rng.randf_range(-0.1, 0.1), floor_y, 2.6 + zi * 0.6 + rng.randf_range(-0.1, 0.1)))
	for i in range(cands.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := cands[i]
		cands[i] = cands[j]
		cands[j] = t
	for c: Vector3 in cands:
		if spots.size() >= 16:
			break
		var at := xf * c
		if at.distance_to(start) < 1.3 or at.distance_to(bar) < 0.5:
			continue
		var crowded := false
		for s: Vector3 in spots:
			if s.distance_to(at) < 0.75:
				crowded = true
		if crowded:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.32
		q.shape = sph
		q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.75)
		q.collision_mask = Layers.WORLD
		if not space.intersect_shape(q, 1).is_empty():
			continue
		spots.append(at)
	check(spots.size() >= 14, "a payday crowd between the doors and the bar (%d men)" % spots.size())
	for id: StringName in [&"cloth_0", &"cloth_1", &"cloth_2", &"cloth_3"]:
		SynthSounds.get_sound(id)  # (made ahead, as the game's start does: SynthSounds.warm_all)
	var men: Array[HumanBody] = []
	for s: Vector3 in spots:
		men.append(_man(s, rng.randf_range(0.0, 360.0)))
	await _player(start + Vector3.UP * 0.05, turn)
	player.give_way.profile = true
	await physics_frames(20)
	var t1 := await _walk(turn, 12.0, 0.6)
	var t2 := INF
	if t1 < INF:
		t2 = await _walk(lane, 12.0, 0.6)
	if t2 < INF:
		t2 += await _walk(bar, 6.0, 0.6)
	var took := t1 + t2
	print("  the bar crossed in %.1f s (%.1f + %.1f): %s" % [took, t1, t2, player.give_way.describe()])
	check(took < 16.0, "from the doors to the bar in %.1f s" % took)
	check_eq(player.shove.phase(), &"", "never V's shove")
	var walled := men.filter(func(m: HumanBody) -> bool: return _in_a_wall(m))
	check(walled.is_empty(), "nobody pushed into a wall or the bar (%d)" % walled.size())
	var moved := men.filter(func(m: HumanBody) -> bool: return m.global_position.distance_to(spots[men.find(m)]) > 0.3)
	check(moved.size() >= 2, "men parted for you (%d moved)" % moved.size())
	var gw := player.give_way
	var n := maxf(gw.cost_ticks, 1.0)
	var ticks := gw.own_ticks.duplicate()
	ticks.sort()
	var median := ticks[ticks.size() / 2] if not ticks.is_empty() else 0
	var p95 := ticks[int(ticks.size() * 0.95)] if not ticks.is_empty() else 0
	var own := float(gw.cost_us - gw.walk_us - gw.grid_us) / n
	print("  give way's own cost a tick: median %d us, p95 %d, mean %.1f, most %d (a sound's play, a side tried); the men's walks aside %.1f, the grid's look %.1f" % [median, p95, own, ticks[-1] if not ticks.is_empty() else 0, gw.walk_us / n, gw.grid_us / n])
	check(median < 80 and p95 < 300, "its own work is cheap with a full bar: median %d us, p95 %d (the men's walks are the people's)" % [median, p95])
