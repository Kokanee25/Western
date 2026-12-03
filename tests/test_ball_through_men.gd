extends TestCase
## A .45 ball down a line of men (#1459: in saloon B one ball was counted on four people). Each time
## it goes through a man's skin, in and out, it pays the skin's toll (Anatomy.SKIN_J_PER_CM2: DiMaio
## and Copeland 1982, a lead round nose ball perforates skin from about 58 m/s); with less it bruises
## and drops, no wound; one through him but for the far skin stops under it. Through one man's belly
## it keeps what's left after ~26 cm of him; it stops in the second, or the third at most.

var world: Node3D
var ballistics: Ballistics
var men: Array[HumanBody] = []
var hits: Array[Dictionary] = []


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	men.clear()
	for i in 4:
		var m := HumanBody.new()
		m.name = "Man%d" % i
		m.position = Vector3(0.0, 0.0, -3.0 - 1.0 * i)
		world.add_child(m)
		men.append(m)
	hits.clear()
	Events.bullet_hit.connect(_on_hit)
	await physics_frames(3)


func after_each() -> void:
	Events.bullet_hit.disconnect(_on_hit)
	world.queue_free()
	await physics_frames(1)


func _on_hit(info: Dictionary) -> void:
	if info.has("person") and not info.get("hat", false):
		hits.append(info)


func _fire(from: Vector3, to: Vector3) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	hits.clear()
	var b := ballistics.fire(from, (to - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	await wait_until(func() -> bool: return not b.alive, 60)


func _people() -> Dictionary:
	var out := {}
	for h in hits:
		out[(h.person as Node).name] = true
	return out


func test_a_ball_through_one_belly_keeps_little_and_stops_in_the_next_man() -> void:
	var a := (men[0].parts[&"abdomen"] as Node3D).global_position
	await _fire(Vector3(a.x, a.y, 2.0), a)
	check(hits.size() >= 1 and hits[0].person == men[0], "it hit the first man")
	var r: float = (load("res://config/revolver.tres") as RevolverTuning).bullet_diameter * 0.5
	var toll := Anatomy.skin_joules(r)
	check_near(toll, 17.8, 1.0, "his skin costs a .45 ball ~18 J each way (DiMaio and Copeland's 58 m/s for a .38)")
	if hits.size() >= 1:
		var kept: float = hits[0].energy_after
		var lost: float = hits[0].energy_before - kept
		check(lost > 2.0 * toll + 20.0 * 13.0, "through his belly it spent the two skins and ~20 cm of him or more (%.0f J)" % lost)
		check(kept < hits[0].energy_before * 0.6, "it keeps under 60%% of what it came in with (%.0f of %.0f J)" % [kept, hits[0].energy_before])
	check(_people().size() <= 2, "it stops in the second man (%s)" % [_people().keys()])


func test_a_spent_ball_bruises_and_drops() -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	var c := men[0].parts[&"chest"] as Node3D
	var wounds := men[0].wounds.size()
	var res: Dictionary = men[0].take_bullet(c, c.global_position + Vector3(0, 0, 0.3), Vector3.FORWARD, 12.0,
			t.bullet_diameter * 0.5, t.bullet_mass, 30.0)
	check(res.get("spent", false), "12 J doesn't break his skin")
	check_eq(men[0].wounds.size(), wounds, "and leaves no wound")


func test_no_ball_reaches_four_men_down_a_line() -> void:
	# Forty lines down the four of them, as they'd stand bunched in a doorway: belly, chest, arms.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1459
	var most := 0
	var past_two := 0
	for k in 40:
		for m in men:
			if not m.limp:
				m.rotation.y = rng.randf_range(-PI, PI)
		await physics_frames(2)
		var aim := Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0.95, 1.5), -3.0)
		await _fire(Vector3(aim.x, aim.y + rng.randf_range(-0.03, 0.03), 2.0), aim)
		most = maxi(most, _people().size())
		if _people().size() > 2:
			past_two += 1
	check(most <= 3, "no ball wounds four men (most %d)" % most)
	check(past_two <= 6, "past a second man in a few lines at most (%d of 40)" % past_two)
