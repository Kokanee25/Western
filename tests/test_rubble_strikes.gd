extends TestCase
## What a falling piece gives the member it lands on (Structure.struck_energy, #1357): what its point
## of contact brings into the struck face, ½·m_eff·vₙ², not all the energy it carries. A box landing
## flat brings nearly all of it; a long timber landing on one end brings about a quarter (a thin rod
## struck at its end, m_eff = m/4); a box sliding along a face brings next to nothing.

var world: Node3D
var got := []


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	got = []


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _static(size: Vector3, at: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	sb.add_child(cs)
	sb.position = at
	world.add_child(sb)
	return sb


## A piece of `size` and `mass` at `at`, moving at `v`; what it strikes `target` with, as the rubble
## does (its velocity before the step kept as `v`/`w` meta), against all it carries.
func _drop(size: Vector3, mass: float, at: Vector3, v: Vector3, target: Node, frames := 60) -> Vector2:
	var rb := RigidBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	rb.add_child(cs)
	rb.mass = mass
	rb.contact_monitor = true
	rb.max_contacts_reported = 8
	rb.position = at
	rb.linear_velocity = v
	rb.body_entered.connect(func(o: Node) -> void:
		if o == target and got.is_empty():
			var pre: Vector3 = rb.get_meta(&"v")
			var whole := 0.5 * rb.mass * pre.length_squared()
			got.append(Vector2(Structure.struck_energy(rb, o, pre, whole), whole)))
	world.add_child(rb)
	for i in frames:
		rb.set_meta(&"v", rb.linear_velocity)
		rb.set_meta(&"w", rb.angular_velocity)
		await get_tree().physics_frame
		if not got.is_empty():
			break
	return got[0] if not got.is_empty() else Vector2(-1, -1)


func test_a_box_landing_flat_brings_nearly_all_it_carries() -> void:
	var slab := _static(Vector3(3, 0.2, 3), Vector3(0, 0, 0))
	var e := await _drop(Vector3(1, 0.2, 1), 20.0, Vector3(0, 0.6, 0), Vector3(0, -4, 0), slab)
	print("  flat: %.0f of %.0f J" % [e.x, e.y])
	check(e.y > 0.0, "it lands on the slab")
	check(e.x > 0.85 * e.y, "landing flat, it strikes with nearly all it carries (%.0f of %.0f J)" % [e.x, e.y])


func test_a_timber_landing_on_its_end_brings_a_quarter() -> void:
	var post := _static(Vector3(0.1, 1.0, 0.3), Vector3(1.45, 0, 0))
	var e := await _drop(Vector3(3, 0.1, 0.1), 20.0, Vector3(0, 0.6, 0), Vector3(0, -4, 0), post)
	print("  on its end: %.0f of %.0f J" % [e.x, e.y])
	check(e.y > 0.0, "it lands on the post")
	check(e.x > 0.15 * e.y and e.x < 0.4 * e.y, "caught at its end, a timber strikes with about a quarter (%.0f of %.0f J)" % [e.x, e.y])


func test_a_piece_sliding_along_a_face_brings_next_to_nothing() -> void:
	var wall := _static(Vector3(0.2, 3, 3), Vector3(0, 1.5, 0))
	# Falling down the wall's face, just touching it: what it carries goes past, not into it.
	var e := await _drop(Vector3(0.2, 0.5, 0.5), 20.0, Vector3(0.21, 2.0, 0), Vector3(-0.5, -5, 0), wall)
	print("  sliding past: %.0f of %.0f J" % [e.x, e.y])
	check(e.y > 0.0, "it touches the wall")
	check(e.x < 0.05 * e.y, "sliding down its face it strikes it with next to nothing (%.0f of %.0f J)" % [e.x, e.y])


# --- A man struck (Structure._on_rubble_hit -> HumanBody.take_blow, #1364) --------------------------

## A man standing on the ground at the origin, facing -z, and a structure whose rubble it is.
func _man_and_rubble() -> Array:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	gs.shape = WorldBoundaryShape3D.new()
	ground.add_child(gs)
	world.add_child(ground)
	var s := Structure.new()
	s.structure_id = &"rig"
	world.add_child(s)
	var man := HumanBody.new()
	man.person_id = &"struck"
	man.enter(world, Vector3.ZERO, 0.0)
	await physics_frames(10)
	return [man, s]


## A board of the hideout's kicked door (7.7 kg) thrown at `v` from `at`; the blows he took.
func _throw_board(man: HumanBody, s: Structure, size: Vector3, at: Vector3, v: Vector3) -> Array:
	var blows := []
	var on_hit := func(info: Dictionary) -> void:
		if info.get("person") == man and info.get("kind") == &"blow":
			blows.append(info)
	man.hit.connect(on_hit)
	var rb := s._new_rubble([&"rig/door_shut"])
	rb.mass = 7.7
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	rb.add_child(cs)
	rb.global_position = at
	rb.linear_velocity = v
	await physics_frames(40)
	man.hit.disconnect(on_hit)
	return blows


## The board thrown along past his legs, grazing his side (#1364: one swept up from beside Joe's feet at
## 7 m/s broke his foot with all of its 190 J, and the scene waited on him for good): it brings next
## to nothing into him.
func test_a_board_swept_past_his_side_doesnt_break_him() -> void:
	var got := await _man_and_rubble()
	var man: HumanBody = got[0]
	var blows := await _throw_board(man, got[1], Vector3(0.7, 0.12, 0.03), Vector3(-1.0, 0.3, 0.28), Vector3(7.0, 0.0, 0.0))
	var broke := blows.filter(func(b: Dictionary) -> bool: return str(b.harm).contains("broken"))
	var j: float = blows.reduce(func(a: float, b: Dictionary) -> float: return a + float(b.joules), 0.0)
	print("  swept past: %d blow(s), %.0f J, %s" % [blows.size(), j, blows.map(func(b: Dictionary) -> String: return "%s %s" % [b.segment, b.harm])])
	check(j < 40.0, "it gives him little (%.0f J of its %.0f)" % [j, 0.5 * 7.7 * 49.0])
	check(broke.is_empty(), "nothing broken")
	check(not man.limp and not man.prone and man.physiology.can_stand(), "he's on his feet")


## ... while the same board dropped flat on his head strikes him with nearly all it has.
func test_the_board_dropped_on_his_head_still_hurts() -> void:
	var got := await _man_and_rubble()
	var man: HumanBody = got[0]
	var blows := await _throw_board(man, got[1], Vector3(0.7, 0.03, 0.25), Vector3(0.0, 2.3, 0.0), Vector3(0.0, -7.0, 0.0))
	var j: float = blows.reduce(func(a: float, b: Dictionary) -> float: return a + float(b.joules), 0.0)
	print("  on his head: %d blow(s), %.0f J, %s" % [blows.size(), j, blows.map(func(b: Dictionary) -> String: return "%s %s" % [b.segment, b.harm])])
	check_eq(blows.size(), 1, "it strikes him once")
	check(j > 0.6 * 0.5 * 7.7 * 49.0, "with most of what it carries (%.0f J)" % j)
