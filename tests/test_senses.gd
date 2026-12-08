extends TestCase
## Senses: eyes that look where he's facing, need a clear line and light, and pick out a moving man
## faster than a still, crouched one; ears for gunfire across town and footsteps close by, muffled
## by walls; and where he last saw you.

var world: Node3D
var player: Player
var man: HumanBody
var senses: Senses


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	_box(Vector3(0, -0.5, 0), Vector3(120, 1, 120))
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	player.global_position = Vector3.ZERO
	man = HumanBody.new()
	man.has_gun = false
	world.add_child(man)
	man.global_position = Vector3(0, 0, -10)
	man.rotation_degrees.y = 180.0  # facing +Z, towards you
	senses = Senses.new()
	man.add_child(senses)
	senses.light = 1.0
	await physics_frames(3)


func after_each() -> void:
	Input.action_release(&"crouch")
	world.queue_free()
	await physics_frames(2)


func _box(center: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.position = center
	world.add_child(b)
	return b


func test_sees_you_in_front_of_him() -> void:
	var spotted := await wait_until(func() -> bool: return senses.sees(player), 90)
	check(spotted, "picks you out at 10 m in daylight within a second and a half")
	check(senses.last_known(player).distance_to(player.global_position) < 0.1, "and knows where you are")


func test_not_behind_him() -> void:
	man.rotation_degrees.y = 0.0  # his back to you
	await physics_frames(120)
	check(not senses.sees(player), "eyes in the front of his head only")


func test_not_through_a_wall() -> void:
	_box(Vector3(0, 1.5, -5), Vector3(4, 3, 0.2))
	await physics_frames(120)
	check(not senses.sees(player), "a wall between you")


## A window pane (issue #565; the perception lab's fix 3): he sees you through unbroken glass, as
## a little less plain than in the open (Sight.see), where a wall the same size hides you.
func test_sees_you_through_a_window_pane() -> void:
	var pane := StructureMember.new()
	pane.kind = &"glass"
	pane.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4, 3, 0.006)
	cs.shape = bs
	pane.add_child(cs)
	pane.position = Vector3(0, 1.5, -5)
	world.add_child(pane)
	await physics_frames(2)
	var eye := senses.eye()
	var at := player.global_position + Vector3.UP * 1.2
	var ex: Array[RID] = [player.get_rid()]
	check(not World.space(man).intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, Layers.WORLD)).is_empty(), "the pane's solid to the physics")
	check(Sight.clear(man, eye, at, ex), "a sight line passes it")
	var through := Sight.see(man, eye, at, ex, 0.15, 0.8)
	check(is_equal_approx(through, 0.8), "and says it went through glass (%.2f)" % through)
	var spotted := await wait_until(func() -> bool: return senses.sees(player), 150)
	check(spotted, "picks you out through the window")


func test_night_shortens_his_sight() -> void:
	senses.light = 0.0
	player.global_position = Vector3(0, 0, 10)  # 20 m off
	await physics_frames(150)
	check(not senses.sees(player), "can't make you out at 20 m in the dark")
	player.global_position = Vector3(0, 0, -4)  # 6 m
	var spotted := await wait_until(func() -> bool: return senses.sees(player), 180)
	check(spotted, "but does close up")


## Seen by the light on him: at night, standing 20 m off under a lit lamp, he's picked out; the same
## lamp put out, he isn't; lit, but with a wall between it and him, he isn't either. The perception
## lab's baseline (2026-10-22): lamps lit nobody.
func test_a_lamp_lights_you_at_night() -> void:
	senses.light = 0.0
	player.global_position = Vector3(0, 0, 10)  # 20 m off: past his reach under the night sky
	var lamp := OilLamp.new()
	world.add_child(lamp)
	lamp.global_position = Vector3(1.2, 1.6, 10.5)
	await physics_frames(2)
	check(lamp.shines(), "(the lamp is lit)")
	var spotted := await wait_until(func() -> bool: return senses.sees(player), 480)
	check(spotted, "under a lit lamp at 20 m he picks you out (%.2f lux on you)" % senses.light_on(player))
	lamp.set_lit(false)
	senses.known.clear()
	await physics_frames(360)
	check(not senses.sees(player), "the lamp out, you're dark again (%.3f lux)" % senses.light_on(player))
	lamp.set_lit(true)
	_box(Vector3(0.6, 1.5, 10.25), Vector3(0.1, 3, 3))  # a wall between the lamp and you
	senses.known.clear()
	await physics_frames(360)
	check(not senses.sees(player), "a wall keeps its light off you (%.3f lux)" % senses.light_on(player))


## A shut room at night with no lamp is black, though the sky's the same outside it.
func test_a_dark_room_at_night() -> void:
	senses.light = 0.0
	player.global_position = Vector3(0, 0, -4)  # 6 m: seen under the open night sky
	var open_sky := senses.range_to(player)
	_box(Vector3(0, 3.1, -4), Vector3(4, 0.2, 4))  # a roof over you
	for side: Vector3 in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
		_box(Vector3(0, 1.5, -4) + side, Vector3(0.1 if side.x != 0.0 else 4, 3, 0.1 if side.z != 0.0 else 4))
	await physics_frames(SightLight.tune().lines_frames + 5)  # its sky is looked for again
	check(open_sky > 6.0, "under the open sky he'd see you at 6 m (%.1f m)" % open_sky)
	check(senses.range_to(player) < 3.0, "in a shut room his eye reaches %.1f m of you" % senses.range_to(player))


func test_crouched_and_still_is_harder_to_spot() -> void:
	senses.light = 0.3
	player.global_position = Vector3(0, 0, 4)  # 14 m
	Input.action_press(&"crouch")
	await physics_frames(60)
	senses.known.clear()
	var frames := 0
	while not senses.sees(player) and frames < 600:
		await physics_frames(1)
		frames += 1
	var crouched := frames
	check(player.is_crouching, "(you were crouched)")
	Input.action_release(&"crouch")
	await physics_frames(60)
	senses.known.clear()
	frames = 0
	while not senses.sees(player) and frames < 600:
		await physics_frames(1)
		frames += 1
	print("  frames to spot you at 14 m, dusk: crouched %d, standing %d" % [crouched, frames])
	check(crouched > frames, "crouched takes longer to spot")


func test_hears_a_shot_behind_him_roughly_where() -> void:
	man.rotation_degrees.y = 0.0
	player.global_position = Vector3(0, 0, 20)  # 30 m behind him
	await physics_frames(2)
	Events.noise.emit(player.global_position + Vector3.UP * 1.5, DeedWatch.GUNSHOT, &"gunshot", player)
	var shot := senses.last_sound([&"gunshot"])
	check(not shot.is_empty(), "heard it")
	check(not senses.sees(player), "without seeing you")
	check(not shot.is_empty() and (shot.at as Vector3).distance_to(player.global_position) < 5.0, "and roughly where")
	check(not senses.knows(player), "but not who fired: he didn't see you")


## A shot from a man he can see: he knows who fired. The perception lab's baseline (2026-10-22)
## found every listener knew, seen or not.
func test_knows_who_fired_only_if_he_sees_him() -> void:
	var who := [null]
	senses.heard.connect(func(_at: Vector3, _k: StringName, w: Node) -> void: who[0] = w)
	Events.noise.emit(player.global_position + Vector3.UP * 1.5, DeedWatch.GUNSHOT, &"gunshot", player)
	check(who[0] == player, "you, 10 m in front of him: he knows it was you")
	check(senses.knows(player), "and where you are")
	_box(Vector3(0, 1.5, -5), Vector3(6, 3, 0.3))  # a wall between
	await physics_frames(2)
	senses.known.clear()
	who[0] = null
	Events.noise.emit(player.global_position + Vector3.UP * 1.5, DeedWatch.GUNSHOT, &"gunshot", player)
	check(who[0] == null and not senses.knows(player), "the same shot behind a wall: a shot, not you")
	check(not senses.last_sound([&"gunshot"], 0.5).is_empty(), "heard all the same")


func test_footsteps() -> void:
	man.rotation_degrees.y = 0.0
	player.global_position = Vector3(0, 0, -2)  # 8 m behind him
	await physics_frames(2)
	Events.noise.emit(player.global_position, 13.0, &"footsteps", player)
	check(not senses.last_sound([&"footsteps"]).is_empty(), "hears you running at 8 m")
	check(not senses.knows(player), "steps behind him: somebody's, not yours")
	senses.sounds.clear()
	Events.noise.emit(player.global_position, 2.0, &"footsteps", player)
	check(senses.last_sound([&"footsteps"]).is_empty(), "not creeping crouched")


## People come and go (the gang rides out, is freed, rides in again, often where the last ones
## were in memory): he forgets the gone, and his look never walks round in a circle. The nightly
## soak froze for hours in the knocked-out man's loop over who he knew (2026-10-14): a Dictionary
## keyed by freed objects can loop for ever in Godot 4.7.
func test_forgets_people_who_are_gone() -> void:
	var others: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var me := senses.body
	for round in 40:
		for i in 3:
			var n := Node3D.new()
			others.append(n)
			senses._entry(n)
		while others.size() > 6:
			var k := rng.randi_range(0, others.size() - 1)
			(others[k] as Node).free()
			others.remove_at(k)
		# Knocked out (no body to look with): the loop that froze.
		senses.body = null
		senses._t = 0.0
		senses._physics_step(0.0)
		senses.body = me
	senses._t = 0.0
	senses._physics_step(0.0)
	var gone := senses.known.keys().filter(func(w: Variant) -> bool: return not is_instance_valid(w))
	check_eq(gone.size(), 0, "nobody gone is still known")
	check(senses.known.size() <= others.size() + 2, "only the living (and you) are (%d known)" % senses.known.size())
	for n: Node in others:
		n.free()


## A planted stick's hiss (issue #537, Sean): heard only really close (Blast.t().fuse_heard, 3 m)
## and only on its side of the wall it's set on, however thin: the wall-side noise is made a hand
## off the face the stick is on, and none of a fuse's hiss gets through a wall.
func test_a_fuse_is_heard_only_close_and_on_its_side_of_the_wall() -> void:
	var wall := _box(Vector3(0, 1.5, -8.0), Vector3(12, 3, 0.15))
	await physics_frames(2)
	var hissed := []
	senses.heard.connect(func(_at: Vector3, kind: StringName, _w: Node) -> void:
		if kind == &"fuse":
			hissed.append(kind))
	# [where on the wall's face, the face's way out, heard?, what]; he stands at (0, 0, -10).
	var cases := [[Vector3(0.3, 1.2, -7.92), Vector3(0, 0, 1), false, "the far side of the wall, 2 m from him"],
			[Vector3(0.3, 1.2, -8.08), Vector3(0, 0, -1), true, "his side of the wall, 2 m off"],
			[Vector3(4.4, 1.2, -8.08), Vector3(0, 0, -1), false, "his side, 4.5 m along it"]]
	for c: Array in cases:
		hissed.clear()
		var s := DynamiteStick.make(world, c[0], Vector3.ZERO, 30.0)
		var n: Vector3 = c[1]
		s.global_basis = Basis(n, Vector3.UP, n.cross(Vector3.UP))  # as planted: its x the face's normal
		s.stick_to(wall)
		s.light()
		await physics_frames(40)
		check_eq(not hissed.is_empty(), c[2], "%s: %s" % [c[3], "heard" if not hissed.is_empty() else "not heard"])
		s.queue_free()
		await physics_frames(2)


func _man_at(at: Vector3) -> HumanBody:
	var h := HumanBody.new()
	h.has_gun = false
	world.add_child(h)
	h.global_position = at
	return h


## The shared look (#1439): the men looked at come from this frame's list and grid, and every line
## of a look is asked in one batch, yet each man's answer is the one he'd get looked at alone, along
## the same line (`_visibility`, one line at a time as before): in the open, off to the side,
## behind a wall, through a pane, behind his back and out of his reach.
func test_a_shared_look_gives_the_same_answers() -> void:
	man.tick_calm = false
	var front := _man_at(Vector3(3, 0, 5))
	var walled := _man_at(Vector3(-4, 0, 2))
	_box(Vector3(-2, 1.5, -4), Vector3(1.5, 3, 0.2))
	var glazed := _man_at(Vector3(5, 0, 4))
	var pane := StructureMember.new()
	pane.kind = &"glass"
	pane.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 3, 0.006)
	cs.shape = bs
	pane.add_child(cs)
	pane.position = Vector3(2.5, 1.5, -3)
	world.add_child(pane)
	var behind := _man_at(Vector3(0, 0, -20))
	var side := _man_at(Vector3(8, 0, -8))
	var far := _man_at(Vector3(0, 0, 70))
	await physics_frames(3)
	senses.known.clear()
	senses._minded.clear()
	senses.keep_looks = true
	man.tick_calm = false  # (PeopleTick sets it each tick: every man looked at, not each in his turn)
	senses._look(Senses.TICK)
	var from := senses.eye()
	var fwd := senses.facing()
	var space := World.space(man)
	var names := {player: "you", front: "front", walled: "walled", glazed: "glazed", behind: "behind",
			side: "side", far: "far"}
	for who: Node3D in names:
		var ref := senses._visibility(who, from, fwd, senses.range_to(who), space)
		var got: Array = senses.last_looks.get(who.get_instance_id(), [0.0, -1])
		check(is_equal_approx(float(got[0]), ref), "%s: as plainly as alone (%.4f, alone %.4f)" % [names[who], got[0], ref])
		check_eq(int(got[1]), senses._vis_pick, "%s: by the same line" % names[who])
	var plain: Array = senses.last_looks[player.get_instance_id()]
	check(float(plain[0]) > 0.0 and float(senses.last_looks[front.get_instance_id()][0]) > 0.0, "you and the man in front are in view")
	check(float(senses.last_looks[side.get_instance_id()][0]) > 0.0, "the man off to his side is, dimly")
	check(float(senses.last_looks[glazed.get_instance_id()][0]) > 0.0, "the man behind the pane is")
	check_eq(float(senses.last_looks[walled.get_instance_id()][0]), 0.0, "the man behind the wall isn't")
	check(not senses.known.has(behind), "nor the man behind his back (out of view and mind: left alone)")
	check(not senses.known.has(far), "a man 80 m off, out of his reach, isn't looked at at all")


## The look's maths native (`LookCore`, sixty-people step 16) and the script's give each man the same
## answer, to the last bit: the scene above (you, in the open, off to the side, behind a wall, through
## a pane, behind his back, out of reach) looked at both ways from the same place, a few looks each,
## the man in front quickening between them.
func test_the_native_look_is_the_scripts() -> void:
	if Senses.look_core == null:
		check(true, "no plugin: the script's look only")
		return
	man.tick_calm = false
	var front := _man_at(Vector3(3, 0, 5))
	_man_at(Vector3(-4, 0, 2))
	_box(Vector3(-2, 1.5, -4), Vector3(1.5, 3, 0.2))
	_man_at(Vector3(5, 0, 4))
	var pane := StructureMember.new()
	pane.kind = &"glass"
	pane.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 3, 0.006)
	cs.shape = bs
	pane.add_child(cs)
	pane.position = Vector3(2.5, 1.5, -3)
	world.add_child(pane)
	_man_at(Vector3(0, 0, -20))
	_man_at(Vector3(8, 0, -8))
	_man_at(Vector3(0, 0, 70))
	await physics_frames(3)
	senses.keep_looks = true
	var runs := {}
	var looks_before: int = Senses.look_core.looks
	for native: bool in [true, false]:
		Senses.native_look = native
		senses.known.clear()
		senses._minded.clear()
		senses._looks = 0
		senses._dt_sum = 0.0
		var got := []
		for step in 5:
			man.tick_calm = false
			front.move_speed = 0.4 * step  # (his pace counts)
			PeopleGrid.invalidate()
			senses._look(Senses.TICK)
			var row := {}
			for id: int in senses.last_looks:
				row[id] = senses.last_looks[id].duplicate()
			for who: Variant in senses.known:
				var k: Dictionary = senses.known[who]
				row[(who as Object).get_instance_id() + 1] = [k.awareness, k.seen, k.get("counted", -1.0), k.last_time]
			got.append(row)
		runs[native] = got
	Senses.native_look = true
	check(int(Senses.look_core.looks) - looks_before == 5, "the native looked (%d)" % (int(Senses.look_core.looks) - looks_before))
	check(not (runs[true] as Array)[0].is_empty(), "he looked at someone")
	check_eq(var_to_str(runs[true]), var_to_str(runs[false]), "every look's answers and what he made of each man: the same")


## A man he has in mind keeps fading when he's out of reach (the grid leaves him out, the look
## doesn't), and a man out of reach and mind is taken in where he is once he's near again.
func test_a_man_out_of_reach_still_fades() -> void:
	man.tick_calm = false
	var other := _man_at(Vector3(0, 0, 80))
	await physics_frames(3)
	senses.known.clear()
	senses._minded.clear()
	var k := senses._entry(other)
	k.awareness = 0.5
	senses._minded[other.get_instance_id()] = other
	man.tick_calm = false
	senses._look(1.0)
	check(is_equal_approx(float(k.awareness), 0.45), "his awareness fades out of reach (%.3f)" % k.awareness)
	other.global_position = Vector3(0, 0, 0)
	player.global_position = Vector3(3, 0, -3)
	await physics_frames(2)
	man.tick_calm = false
	senses._look(1.0)
	check(float(k.awareness) > 0.45, "near again, in plain view, it builds (%.3f)" % k.awareness)


## The grid: everyone within the reach asked (and its slack), in the list's order, nobody beyond.
func test_the_grid_finds_those_within_reach() -> void:
	var men: Array[HumanBody] = []
	for i in 12:
		men.append(_man_at(Vector3(float(i) * 9.0 - 40.0, 0, float(i % 3) * 20.0 - 20.0)))
	await physics_frames(2)
	PeopleGrid.invalidate()
	var at := Vector3(5, 1.6, 3)
	var got := PeopleGrid.near(get_tree(), at, 25.0)
	var want := PackedInt32Array()
	for i in PeopleGrid.people.size():
		var p := PeopleGrid.people[i].global_position
		if Vector2(p.x - at.x, p.z - at.z).length() <= 25.0 + PeopleGrid.SLACK:
			want.append(i)
	check_eq(got, want, "the grid finds who's within 25 m, in order")
	check(want.size() > 2 and want.size() < PeopleGrid.people.size(), "(some in reach, some not: %d of %d)" % [want.size(), PeopleGrid.people.size()])


## Calm looks (#881), shared: a calm man takes in another calm man every other look (each pair on
## its own turn), and when he does, the time since the last (what he sees builds as fast).
func test_calm_men_look_at_each_other_in_turn() -> void:
	var other := _man_at(Vector3(0, 0, 0))
	player.global_position = Vector3(30, 0, -30)  # (out of the way)
	await physics_frames(3)
	senses.known.clear()
	senses._minded.clear()
	senses.keep_looks = true
	var took: Array[bool] = []
	for n in 4:
		man.tick_calm = true
		other.tick_calm = true
		senses._look(0.1)
		took.append(senses.last_looks.has(other.get_instance_id()))
	check_eq(took.count(true), 2, "taken in on two looks of four (%s)" % [took])
	check(took[0] != took[1] and took[1] != took[2], "every other look")
	var calm_aware := senses.aware_of(other)
	senses.known.clear()
	senses._minded.clear()
	for n in 4:
		man.tick_calm = false
		senses._look(0.1)
	var awake_aware := senses.aware_of(other)
	check(calm_aware > 0.0 and calm_aware >= awake_aware * 0.7,
			"what he sees builds near as fast (calm %.3f, not %.3f)" % [calm_aware, awake_aware])
