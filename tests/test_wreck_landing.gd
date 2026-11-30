extends TestCase
## The trestle's landing, step 1 (#1383; TrainWreck._soil, TrainTuning's landing group): an iron car
## off a bridge coming down on the ground digs in, the soil giving as soil does (Poncelet's
## F = (q + rho v^2 / 2) A), not as the rock Jolt's contact makes of it: a crater, a stop over its
## depth rather than in a tick, and the car turned over the point that struck.

const LINE := preload("res://experiments/train_lab/test_line.gd")

var world: Node3D
var tuning: TrainTuning
var ground: Ground


func before_each() -> void:
	tuning = load("res://config/train.tres")
	world = Node3D.new()
	add_child(world)
	ground = Ground.new()
	world.add_child(ground)
	await physics_frames(2)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


## A train on the test line, off its rails as off a bridge (kind `fell`), its engine alone (the
## couplers gone), `up` m over the ground, nose down `pitch` degrees, coming down at `v`.
func _falling_engine(up: float, pitch: float, v: Vector3) -> TrainWreck:
	var line := LINE.make(tuning, LINE.ROUTE)
	world.add_child(line)
	line.build()
	var train := Train.new()
	train.name = "Train"
	line.add_child(train)
	train.setup(line, tuning)
	train.place(340.0)
	await physics_frames(2)
	train.leave_rails({"kind": "fell", "what": "rail gone"}, 330.0)
	var w := train.wreck
	for c: Dictionary in w.couplers:
		(c.joint as Node).queue_free()
	w.couplers.clear()
	var e := w.body(0)
	# Its other cars out of the way, and it high over the line's ground as if off a bridge there.
	for i in range(1, w.bodies.size()):
		var rb := w.body(i)
		if rb:
			rb.freeze = true
			rb.global_position += Vector3(0.0, 0.0, 60.0 + 20.0 * i)
	var at := e.global_position
	e.global_transform = Transform3D(Basis(e.global_basis.x, deg_to_rad(-pitch)) * e.global_basis, Vector3(at.x, up, at.z))
	e.linear_velocity = v
	e.angular_velocity = Vector3.ZERO
	w._y0[0] = up + 20.0  # (it left the rails 20 m over where it is)
	return w


func test_a_31_t_engine_at_14_m_s_goes_its_poncelet_depth() -> void:
	var w: TrainWreck = await _falling_engine(6.0, 60.0, Vector3.ZERO)
	# d = m / (rho A) ln(1 + rho v^2 / (2 q)): 31,000 / (1,900 x 2) x ln(1 + 1,900 x 196 / 1,600,000)
	var d := w._dig_depth(31000.0, 14.0)
	check_near(d, 1.71, 0.05, "about 1.7 m into sand and gravel (%.2f)" % d)
	check(w._dig_depth(31000.0, 7.0) < d * 0.35, "a quarter the depth or so at half the speed (%.2f)" % w._dig_depth(31000.0, 7.0))


func test_the_engine_digs_in_and_turns_over_its_nose() -> void:
	var w: TrainWreck = await _falling_engine(6.0, 60.0, Vector3(0.0, -14.0, 0.0))
	var e := w.body(0)
	var fwd0 := -e.global_basis.z
	var first_touch := -1.0
	var slow := -1.0
	var t := 0.0
	for k in 60 * 4:
		await physics_frames(1)
		t += 1.0 / 60.0
		if first_touch < 0.0 and not w.craters.get(0, []).is_empty():
			first_touch = t
		if first_touch > 0.0 and slow < 0.0 and e.linear_velocity.y > -1.0:
			slow = t
	var made: Array = w.craters.get(0, [])
	check(not made.is_empty(), "it dug in")
	if made.is_empty():
		return
	var c: Dictionary = made[0]
	print("  crater: %.2f m deep, %.2f m across its middle, %.1f m3, at %.1f m/s; stopped over %.2f s" % [float(c.depth), float(c.radius), float(c.m3), float(c.v), slow - first_touch])
	check(float(c.depth) > 0.4 and float(c.depth) <= ground.tuning.earth_depth, "a crater, down to the hardpan at most (%.2f m)" % float(c.depth))
	var at: Vector3 = c.at
	check(ground.height_at(at.x, at.z) < at.y - 0.2, "the ground's lower there (%.2f under)" % (at.y - ground.height_at(at.x, at.z)))
	# The soil stops it over the crater's depth, not in a tick (rigid: one or two ticks).
	check(slow - first_touch > 0.05, "stopped over %.2f s, not dead" % (slow - first_touch))
	# Nose first with its weight behind it, it goes over: its line turned from where it struck.
	var turned := rad_to_deg(fwd0.angle_to(-e.global_basis.z))
	check(turned > 20.0, "turned over its nose (%.0f degrees)" % turned)
	check(e.global_position.y > -1.0, "not through the ground (%.2f)" % e.global_position.y)


func test_slow_it_lands_as_on_the_ground() -> void:
	var w: TrainWreck = await _falling_engine(0.3, 0.0, Vector3.ZERO)  # (dropped 0.3 m: ~2.4 m/s)
	await physics_frames(60 * 2)
	check(w.craters.get(0, []).is_empty(), "under dig_speed: no crater")
