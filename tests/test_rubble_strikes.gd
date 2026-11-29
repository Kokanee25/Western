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
