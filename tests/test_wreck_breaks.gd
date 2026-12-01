extends TestCase
## What breaks in a wreck off a bridge (#1399, WreckBreaks; TrainTuning's "What breaks" group): each
## part from its own blow against a published strength, nothing scripted. Frames split where their
## sills break, trucks tear at the king bolt, wheels come off their axles, the engine's stack, dome,
## cab and boiler go when what strikes them passes what holds them.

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


## A train off its rails as off a bridge (kind `fell`), its couplers gone, every car held out of the
## way but body `i`, set `up` m over the ground turned by `turn`, coming down at `v`.
func _one(i: int, up: float, turn: Basis, v: Vector3) -> TrainWreck:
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
	var rb := w.body(i)
	for k in w.bodies.size():
		if k != i and w.body(k):
			w.body(k).freeze = true
			w.body(k).global_position += Vector3(0.0, 0.0, 60.0 + 20.0 * k)
	var at := rb.global_position + rb.global_basis.x * 30.0  # (off the line: on the bare ground)
	rb.global_transform = Transform3D(turn * rb.global_basis, Vector3(at.x, up, at.z))
	rb.linear_velocity = v
	rb.angular_velocity = Vector3.ZERO
	w._y0[i] = up + 20.0
	w._hist.erase(i)
	return w


func _events(w: TrainWreck, what: String) -> Array:
	return w.events.filter(func(e: Dictionary) -> bool: return e.what == what)


## The beam's statics: a 12 m, 14 t car carried on its trucks 1.5 m in from each end bends at its
## middle by F (6 - 1.5) less its own weight's (m / l) g 6^2 / 2: 309 - 206 = 103 kN m, a fifth of
## its sills' 540.
func test_a_car_on_its_trucks_bends_its_sills_a_fifth_of_their_hold() -> void:
	var f := 14000.0 * 9.81 * 0.5
	var mm := WreckBreaks._moments([1.5, 10.5] as Array[float], [f, f] as Array[float], 14000.0, 12.0)
	check_near(mm[11], 103000.0, 2000.0, "103 kN m at its middle (%.0f)" % mm[11])
	check(absf(mm[0]) < mm[11], "less toward its ends")


## The contacts' impulses are what the ground puts on the body (up, under it): the engine set down
## reads its own weight.
func test_resting_nothing_comes_off() -> void:
	var w: TrainWreck = await _one(0, 1.0, Basis.IDENTITY, Vector3.ZERO)
	await physics_frames(90)
	check(w.breaks._forces(0, w.body(0)).is_empty(), "resting, no blow to share out")
	check(w.events.filter(func(ev: Dictionary) -> bool: return ev.what == "torn off").is_empty(), "set down, nothing comes off: %s" % [w.events])


## The pushes: two equal supports either side of the centre under a blow carry half each, pushing.
func test_two_supports_share_the_blow() -> void:
	var pts := [[null, Vector3(0, -1, -4), Vector3.UP, Vector3(0, -1, -4).cross(Vector3.UP)],
		[null, Vector3(0, -1, 4), Vector3.UP, Vector3(0, -1, 4).cross(Vector3.UP)]]
	var p := WreckBreaks._pushes(pts, Vector3(0, 100000.0, 0), Vector3.ZERO)
	check_near(p[0], 50000.0, 1500.0, "half each (%.0f)" % p[0])
	check_near(p[1], 50000.0, 1500.0, "half each (%.0f)" % p[1])


## A coach set down on its wheels stays whole: its sills well inside their hold, its trucks on.
func test_a_coach_set_down_stays_whole() -> void:
	var w: TrainWreck = await _one(6, 1.0, Basis.IDENTITY, Vector3.ZERO)
	await physics_frames(120)
	check(_events(w, "sills broke").is_empty() and _events(w, "torn off").is_empty(), "nothing broke: %s" % [w.events])
	check(float(w.breaks.worst_bend.get(6, 0.0)) < 0.8, "its worst bend %.2f of its hold" % float(w.breaks.worst_bend.get(6, 0.0)))


## Dropped flat across a timber under its middle at 8 m/s, a coach's frame breaks over it.
func test_a_coach_across_a_timber_splits_over_it() -> void:
	var w: TrainWreck = await _one(6, 2.5, Basis.IDENTITY, Vector3(0.0, -8.0, 0.0))
	var c := w.body(6)
	var beam := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 1.2, 0.4)  # (a heap of timber: up to its frame over its wheels)
	cs.shape = box
	beam.add_child(cs)
	world.add_child(beam)
	var mid := c.global_transform * c.center_of_mass
	beam.global_position = Vector3(mid.x, ground.height_at(mid.x, mid.z) + 0.6, mid.z)
	beam.global_basis = Basis(Vector3.UP, c.global_basis.get_euler().y)
	for k in 90:
		await physics_frames(1)
		if not _events(w, "sills broke").is_empty():
			break
	var s := _events(w, "sills broke")
	check(not s.is_empty(), "its sills broke: %s" % [w.events])
	if s.is_empty():
		return
	var car: Dictionary = w.train.sim.cars[6]
	check(absf(float(s[0].at_u) - float(car.length) * 0.5) < 3.0, "near its middle, over the timber (%.1f m of %.1f)" % [float(s[0].at_u), float(car.length)])
	check(w.bodies.any(func(b: Dictionary) -> bool: return b.part == "front" and absf(float(b.get("cut", 0.0)) - float(s[0].at_u)) < 0.2), "cut there")


## Thrown down on its side at 9 m/s, a coach's trucks shear their king bolts and go on with their
## wheels; the save keeps them.
func test_a_coach_on_its_side_throws_its_trucks() -> void:
	var w: TrainWreck = await _one(6, 2.0, Basis(Vector3.FORWARD, deg_to_rad(90.0)), Vector3(0.0, -9.0, 0.0))
	for k in 120:
		await physics_frames(1)
	var torn := _events(w, "torn off").filter(func(e: Dictionary) -> bool: return e.part == "truck")
	check(not torn.is_empty(), "a truck came off: %s" % [w.events])
	if torn.is_empty():
		return
	check(float(torn[0].shear_kn) > 0.0, "sheared off its bolt (%s kN)" % torn[0].shear_kn)
	var trucks := w.bodies.filter(func(b: Dictionary) -> bool: return b.part == "truck")
	var tb := trucks[0].body as RigidBody3D
	var wheels := tb.get_children().filter(func(n: Node) -> bool: return n.has_meta(&"wheel"))
	check(wheels.size() >= 2, "with its wheels (%d)" % wheels.size())
	var saved := w.to_dict()
	var parts: Array = (saved.bodies as Array).map(func(b: Dictionary) -> String: return b.part)
	check(parts.has("truck"), "the save has it: %s" % [parts])
	check(w.bodies.any(func(b: Dictionary) -> bool: return (b.get("lost", []) as Array).any(func(x: String) -> bool: return x.begins_with("truck"))), "and what it came off knows")
	# Laid again from the save: a truck with its wheels and frame.
	var rb := RigidBody3D.new()
	world.add_child(rb)
	WreckBreaks.restore_piece(rb, {"car": 6, "part": "truck"}, w.train)
	check_eq(rb.get_children().filter(func(n: Node) -> bool: return n is CollisionShape3D).size(), 5, "four wheels and its frame")


## Dropped on its back from 4 m, the engine's stack strikes first and is torn off its smokebox,
## taking the stack's triangles of the model with it.
func test_the_engine_on_its_back_loses_its_stack() -> void:
	var w: TrainWreck = await _one(0, 5.0, Basis(Vector3.FORWARD, PI), Vector3(0.0, -9.0, 0.0))
	for k in 90:
		await physics_frames(1)
	var gone := _events(w, "torn off").map(func(e: Dictionary) -> String: return e.part)
	check(gone.has("stack"), "the stack torn off: %s" % [w.events])
	for e: Dictionary in _events(w, "torn off"):
		print("  %s torn off at %s kN, built in %s ms" % [e.part, e.kn, e.get("build_ms", "?")])
	var st := w.bodies.filter(func(b: Dictionary) -> bool: return b.part == "stack")
	if st.is_empty():
		return
	var model := (st[0].body as Node).find_child("Model", false, false)
	check(model != null and model.get_child_count() > 0, "drawn: the stack's own triangles")
	check(not w.body(0).get_children().any(func(n: Node) -> bool: return n is CollisionShape3D and StringName(n.get_meta(&"part", &"")) == &"stack"), "gone from the engine")
