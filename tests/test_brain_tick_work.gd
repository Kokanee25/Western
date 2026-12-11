extends TestCase
## No outlaw's tick asks the world a whole search at once (#1867, the nightly's saloon B gate red
## three times: #1796's way to a down friend, #1827's drag spot, each one tick of 12-55 ms). What he
## looks for that's big (cover, a way round, where to drag a friend) is asked a piece a tick under the
## shared budgets, so the most one man's tick asks (OutlawBrain._tick_asks_max: Cover.asked +
## Waypoints.asked) stays a few hundred. Counts, not milliseconds: the same on any machine. Runs on
## every PR that touches the gang's brain, cover or ways (config/test_map.json), so a new whole
## search fails here, not in the nightly.

## The shared budgets under World.deterministic (Cover.STEP_ASKS 400, Waypoints.STEP_ASKS 200), with
## room for the few rays a tick asks outside them (a look, a line, a sweep of nine ways when stuck).
const CAP := 700

var world: Node3D
var ballistics: Ballistics
var player: Player
var men := {}


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	_box(Vector3(0, -0.5, 0), Vector3(90, 1, 90))
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	player.global_position = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.remove_meta(&"human_body")  # balls stop on you: the fight's about them
	men.clear()
	OutlawBrain._tick_asks_max = 0
	OutlawBrain._tick_asks_why = ""
	await physics_frames(2)


func after_each() -> void:
	OutlawBrain.ways_spread = true
	OutlawBrain._tick_asks_max = 0
	OutlawBrain._tick_asks_why = ""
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


## As test_gang's: two friends, steady (nerve 99), facing you.
func _man(id: StringName, at: Vector3) -> HumanBody:
	var m := HumanBody.new()
	m.name = String(id).capitalize()
	m.person_id = id
	m.rng_seed = 300 + men.size() * 7
	var b := OutlawBrain.new()
	b.name = "Brain"
	b.nerve = 99.0
	var friends: Array[StringName] = []
	for other: StringName in [&"a", &"b"]:
		if other != id:
			friends.append(other)
	b.friends = friends
	m.add_child(b)
	world.add_child(m)
	m.global_position = at
	m.rotation_degrees.y = 180.0
	men[id] = m
	return m


func _brain(id: StringName) -> OutlawBrain:
	return (men[id] as HumanBody).get_node("Brain") as OutlawBrain


## A round past his head from you: that starts it.
func _shoot_past(m: HumanBody) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	var ex: Array[RID] = [player.get_rid()]
	var head := m.global_position + Vector3.UP * 1.6
	var from := player.camera.global_position + Vector3(0, 0, -0.5)
	var b := ballistics.fire(from, (head + Vector3(0.9, 0.1, 0) - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter, ex)
	b.shooter = player
	await wait_until(func() -> bool: return not b.alive, 90)


## Two of them behind a crate, one goes down in the open and the other drags him to cover: the
## drag spot and the way to him (#1827's and #1796's ticks), then the fight on.
func _drag_fight() -> bool:
	_box(Vector3(4.0, 0.6, -9.0), Vector3(1.0, 1.2, 1.0))  # a crate, chest high to a crouching man
	_man(&"a", Vector3(-1.0, 0, -11.0))
	_man(&"b", Vector3(4.0, 0, -10.5))
	await physics_frames(5)
	await _shoot_past(men[&"a"])
	var a := men[&"a"] as HumanBody
	await wait_until(func() -> bool: return _brain(&"a").target == player, 30)
	a.physiology.broken[&"femur_r"] = true
	await wait_until(func() -> bool: return a.prone, 60)
	var b := _brain(&"b")
	var grabbed := await wait_until(func() -> bool: return a.dragged_by == men[&"b"], 60 * 10)
	await wait_until(func() -> bool: return b.rescuing == null, 60 * 20)
	await physics_frames(60)
	return grabbed


func test_no_tick_of_a_fight_asks_a_whole_search() -> void:
	var grabbed := await _drag_fight()
	check(grabbed, "the drag happened (the ticks under test)")
	print("  spread: the most one tick asked %d (%s)" % [OutlawBrain._tick_asks_max, OutlawBrain._tick_asks_why])
	check(OutlawBrain._tick_asks_max > 0, "the fight asked the world something (%d)" % OutlawBrain._tick_asks_max)
	check(OutlawBrain._tick_asks_max <= CAP, "the most one tick asked: %d, at most %d (%s)" % [
			OutlawBrain._tick_asks_max, CAP, OutlawBrain._tick_asks_why])


## The check has teeth: the same fight with the searches asked whole (the lab's A/B before #1796
## and #1827) goes over it.
func test_a_whole_search_in_one_tick_is_caught() -> void:
	OutlawBrain.ways_spread = false
	var grabbed := await _drag_fight()
	check(grabbed, "the drag happened")
	check(OutlawBrain._tick_asks_max > CAP, "asked whole, one tick asked %d, over %d (%s)" % [
			OutlawBrain._tick_asks_max, CAP, OutlawBrain._tick_asks_why])


## A man running with nowhere clear to run (boxed in: every way off blocked within a few metres)
## looks again for a way out each time he's been stuck a while, not every tick he stands there
## (#1867: nine sweeps a tick, 5-17 ms a tick in saloon B's bar room).
func test_a_man_boxed_in_looks_for_a_way_out_now_and_then() -> void:
	var c := Vector3(0, 0, -12.0)
	for w: Array in [[Vector3(0, 1, -1.4), Vector3(3, 2, 0.2)], [Vector3(0, 1, 1.4), Vector3(3, 2, 0.2)],
			[Vector3(-1.4, 1, 0), Vector3(0.2, 2, 3)], [Vector3(1.4, 1, 0), Vector3(0.2, 2, 3)]]:
		_box(c + (w[0] as Vector3), w[1] as Vector3)
	var m := _man(&"a", c)
	await physics_frames(5)
	var b := _brain(&"a")
	b.relations.provoke(player)
	b.target = player
	b._start_fleeing()
	check_eq(b.mood, OutlawBrain.Mood.FLEEING, "he runs for it")
	var asked := Cover.asked
	await physics_frames(60 * 3)
	asked = Cover.asked - asked
	check_eq(b.mood, OutlawBrain.Mood.FLEEING, "still trying to get away, boxed in")
	check(m.global_position.distance_to(c) < 1.4, "and still in the box")
	# Nine ways each look, once per 0.8 s stuck: a few looks in 3 s, not one every tick (~1,000).
	check(asked <= 9 * 6, "asked %d in 3 s boxed in (nine ways a look)" % asked)


## The marks a first volley paints and the guns' puffs are loaded as the world comes up (a world with
## guns has its Ballistics), so the first hit of a fight loads nothing from disk mid-frame (#1867:
## the first wound 5-11 ms of its hit here, the same wound later 0.6).
func test_the_first_wound_loads_nothing_mid_fight() -> void:
	var keys := Ballistics.blood_keys()
	check(keys.size() >= 20 and "stain0" in keys and "wound_entry" in keys, "the painted marks listed (%d)" % keys.size())
	for k in keys:
		check(PixelArt._cache.has(k), "%s loaded with the world" % k)
	for k: String in Ballistics.GUN_PUFFS:
		check(PixelArt._cache.has(k), "the %s puff painted with the world" % k)
