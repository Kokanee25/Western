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
func _falling_engine(up: float, pitch: float, v: Vector3, at_m := 340.0) -> TrainWreck:
	var line := LINE.make(tuning, LINE.ROUTE)
	world.add_child(line)
	line.build()
	var train := Train.new()
	train.name = "Train"
	line.add_child(train)
	train.setup(line, tuning)
	train.place(at_m)
	await physics_frames(2)
	train.leave_rails({"kind": "fell", "what": "rail gone"}, at_m - 10.0)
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
	_moved_by_hand(w)
	return w


## Bodies set by hand: what breaks (#1399) reads no blow from the move.
func _moved_by_hand(w: TrainWreck) -> void:
	if w.breaks:
		for i in w.bodies.size():
			w.breaks.moved_by_hand(i)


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


## The pile (#1395): a coach coming down nose first on the engine lying on the bed telescopes into
## it (TrainTuning's pile group): it goes in against the crush, over a stretch, not stopped in a tick
## and broken into sections as on rock, and they're locked as one heap.
func test_a_coach_coming_down_end_on_onto_the_engine_telescopes() -> void:
	# The engine set down on its wheels on the bed: where the town's ground is drawn (290 m along, z -286),
	# not at 340 m past its edge, where the far slab west of the line stands at the rise's 4 m and the
	# engine started half in it, was thrown 1 m across, and rolled over its rail before the coach came, by
	# how the solver took the overlap: what ran before decided it (#1735). And on the rails' height (0.78 m),
	# not into them, nor as off a bridge (its own height, landed already: the soil would dig it in).
	var w: TrainWreck = await _falling_engine(0.8, 0.0, Vector3.ZERO, 290.0)
	var e := w.body(0)
	w._y0[0] = e.global_position.y
	w.landed[0] = w.time
	await physics_frames(60)  # (the engine down on its wheels)
	check(e.global_basis.y.y > 0.99, "the engine on its wheels (its up %s)" % e.global_basis.y)
	var coach := 6  # (the last car: what breaks may have added parts after it, #1399)
	check_eq(w.bodies[coach].kind, &"coach", "the last car's the coach")
	var c := w.body(coach)
	c.freeze = false
	var top := e.global_position.y + 3.5
	# Nose down 80 degrees along the line, its front end (6.4 m ahead of its middle) just over the
	# engine's boiler, coming down at 10 m/s.
	var along := -e.global_basis.z
	along.y = 0.0
	along = along.normalized()
	var fwd := (Vector3.DOWN * cos(deg_to_rad(10.0)) + along * sin(deg_to_rad(10.0))).normalized()
	c.global_transform = Transform3D(Basis.looking_at(fwd, along), Vector3.ZERO)
	var nose := c.global_transform * Vector3(0.0, 1.0, -6.4)
	c.global_position = Vector3(e.global_position.x, top + 0.3, e.global_position.z) - nose
	c.linear_velocity = Vector3(0.0, -10.0, 0.0)
	c.angular_velocity = Vector3.ZERO
	w._y0[coach] = c.global_position.y + 20.0
	w._hist.erase(coach)  # (its speed while it was held out of the way isn't a jolt)
	_moved_by_hand(w)
	var y0 := c.global_position.y
	print("DBG0 t=", w.time, " e=", e.global_transform, " ev=", e.linear_velocity, " av=", e.angular_velocity, " sleep=", e.sleeping, " ev0=", w.events)
	for k in 60 * 3:
		await physics_frames(1)
		if w.events.any(func(ev: Dictionary) -> bool: return ev.what == "telescoped"):
			break
	print("DBGEV ", w.events, " e=", e.global_position, " c=", c.global_position)
	var into: Array = w.events.filter(func(ev: Dictionary) -> bool: return ev.what == "telescoping")
	check(not into.is_empty(), "it telescopes: %s" % [w.events])
	var done: Array = w.events.filter(func(ev: Dictionary) -> bool: return ev.what == "telescoped")
	check(not done.is_empty(), "and stops in it")
	if done.is_empty():
		return
	var d: Dictionary = done[0]
	var nose_y := (c.global_transform * Vector3(0.0, 1.0, -6.4)).y - e.global_position.y
	check(nose_y > 0.0, "its nose still in the engine, not through it to the bed (%.2f m over)" % nose_y)
	print("  telescoped %.2f m in %.2f s from %.1f m/s" % [float(d.m), float(d.s), float(d.v)])
	check_eq([int(d.car), int(d.into)], [6, 0], "the coach into the engine")
	# m v^2 / 2F: the pair's reduced mass (13.5 t and 31 t: 9.4 t) from 10 m/s against 300 kN, ~1.6 m,
	# its own weight on top a little more; never past the most a frame goes into an engine standing
	# on its wheels (its height, ~4 m, not its length: `telescope_max` of it).
	check(float(d.m) > 0.8 and float(d.m) <= 4.5 * tuning.telescope_max + 0.2, "went in %.2f m" % float(d.m))
	check(float(d.s) > 0.1, "over %.2f s, not a tick" % float(d.s))
	check(not w.events.any(func(ev: Dictionary) -> bool: return ev.what == "car broken"), "not broken into sections as on rock")
	await physics_frames(60)
	check(c.global_position.y < y0, "lying in it, not thrown off (%.1f from %.1f)" % [c.global_position.y, y0])
	check(c.linear_velocity.length() < 3.0 and e.linear_velocity.length() < 3.0, "the heap still (%.1f, %.1f m/s)" % [c.linear_velocity.length(), e.linear_velocity.length()])
	var saved := w.to_dict()
	check_eq((saved.heaps as Array).size(), 1, "the heap kept in a save")


## A knock end on (two cars bunching, under TELESCOPE_IN into each other) isn't a telescoping: they part
## again and aren't welded.
func test_a_knock_end_on_parts_again() -> void:
	var w: TrainWreck = await _falling_engine(0.4, 0.0, Vector3.ZERO)
	await physics_frames(30)
	w._v_tick = {0: Vector3.ZERO, 6: Vector3(0.0, -5.0, 0.0)}
	w._w_tick = {0: Vector3.ZERO, 6: Vector3.ZERO}
	var e := w.body(0)
	print("  set down 0.4 m: %s" % [w.events])
	var ci := 6  # (the coach: what breaks may have added parts after it, #1399)
	var c := w.body(ci)
	c.freeze = false
	w._telescope(ci, 0, Vector3.DOWN, 5.0, e.global_position)
	check(w.telescoped.has(0), "a crush started")
	# Stopped against each other before it's gone a tenth of a metre.
	c.linear_velocity = Vector3.ZERO
	e.linear_velocity = Vector3.ZERO
	w._crush(1.0 / 60.0)
	check(not w.telescoped.has(0), "parted again: %s" % [w.telescoped])
	check(w._heaps.is_empty(), "not welded")
	check(not w.events.any(func(ev: Dictionary) -> bool: return ev.what == "telescoping" or ev.what == "telescoped"), "nothing logged: %s" % [w.events])
