extends TestCase
## A man's walk to his post (CivilianBrain's home route) when he's caught: past a point he can't
## reach only by a way he can walk straight (#1341). Caught under the store's raised walk, the
## loudmouth gave up his route's points one by one and walked straight at one out in the street,
## over a freight wagon's wheel, and fell off it ("a man down by the bakery" all afternoon).

var world: Node3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	_box(Vector3(0.0, -0.5, 0.0), Vector3(60, 1, 60))


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _box(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	world.add_child(body)


func test_caught_he_goes_on_only_by_a_way_he_can_walk() -> void:
	# A pen round him: no step out of it, and nothing in a straight line beyond it.
	for w: Array in [[Vector3(0.0, 1.0, -0.7), Vector3(1.6, 2.0, 0.2)], [Vector3(0.0, 1.0, 0.7), Vector3(1.6, 2.0, 0.2)],
			[Vector3(-0.7, 1.0, 0.0), Vector3(0.2, 2.0, 1.6)], [Vector3(0.7, 1.0, 0.0), Vector3(0.2, 2.0, 1.6)]]:
		_box(w[0], w[1])
	var man := HumanBody.new()
	man.body_model = &"storekeeper_s1_talking"
	man.person_id = &"caught"
	man.rng_seed = 7
	man.has_gun = false
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	brain.post = Vector3(0.0, 0.0, 12.0)
	brain.faces = Vector3(0.0, 1.5, 20.0)
	var places := Waypoints.new()
	places.add(&"far", Vector3(10.0, 0.0, 12.0))
	brain.places = places
	man.add_child(brain)
	world.add_child(man)
	man.global_position = Vector3.ZERO
	await physics_frames(30)
	var a := Vector3(0.0, 0.0, -4.0)  # the way's point he's caught short of
	var b := Vector3(0.0, 0.0, 6.0)  # the next: through the pen's side
	check(not Waypoints._walkable(World.space(man), man.global_position, b, FireFlight.exclude(man)), "the pen's side is in the way")
	brain._home_route = [a, b] as Array[Vector3]
	brain._home_detours = 4  # (his sidesteps already tried)
	brain._home_detour = Vector3.INF
	var moved := await wait_until(func() -> bool: return brain._home_route.size() != 2 or brain._home_route[0] != a, 60 * 4)
	check(moved, "caught a while, he gives that point up (%s)" % [brain._home_route])
	check(brain._home_route.is_empty() or brain._home_route[0] != b,
			"and doesn't walk straight at the next through what's in the way: a fresh route (%s)" % [brain._home_route])


## Shoved back and forth at a table's edge he moves every tick and gets nowhere: that's caught too, and his
## sidestep goes the way that's clear, whichever side's turn it is (#2158: the miner on his way to the cards).
func test_jostled_on_the_spot_he_s_caught_and_steps_the_clear_way() -> void:
	_box(Vector3(0.0, 0.5, 1.0), Vector3(1.2, 1.0, 1.0))  # the table, in his way
	_box(Vector3(0.9, 1.0, 0.0), Vector3(0.2, 2.0, 4.0))  # a wall on one side of him
	var man := HumanBody.new()
	man.body_model = &"storekeeper_s1_talking"
	man.person_id = &"jostled"
	man.rng_seed = 7
	man.has_gun = false
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	brain.post = Vector3(0.0, 0.0, 6.0)
	man.add_child(brain)
	world.add_child(man)
	man.global_position = Vector3.ZERO
	await physics_frames(5)
	for n in 2:
		check(brain._sidestep(Vector3(0.0, 0.0, 1.0), n).x < 0.0, "turn %d: away from the wall" % n)
	# (Held to the spot, a hand's breadth to and fro: far more than a stood man's step a tick.)
	var at := man.global_position
	var caught := false
	for i in 60 * 4:
		man.global_position = at + Vector3(0.06 if i % 2 == 0 else -0.06, 0.0, 0.0)
		await physics_frames(1)
		if brain._home_detours > 0:
			caught = true
			break
	check(caught, "caught within four seconds")
	check(brain._home_detour.x < 0.0, "round the clear side (%s)" % brain._home_detour)
