extends TestCase
## The boardwalks in the material library's wood (#2301, WalkWood): a look over the same members, so what a boot or a
## ball meets hasn't moved, and one instanced batch a walk's deck.

var walk: Boardwalk


func before_each() -> void:
	walk = Boardwalk.new()
	walk.structure_id = &"woodwalk"
	walk.length = 9.0
	walk.top = 0.6
	walk.steps = [Vector2(4.5, 1.8)]
	walk.max_riser = true
	add_child(walk)
	await physics_frames(2)


func after_each() -> void:
	walk.free()


func _part(name: String) -> Array[StructureMember]:
	var out: Array[StructureMember] = []
	for m in walk.get_members():
		if String(m.member_id).get_slice("/", 1) == name:
			out.append(m)
	return out


func test_the_deck_is_library_boards_in_few_batches() -> void:
	var planks := _part("plank")
	check(planks.size() > 30, "a plank every 0.2 m (%d)" % planks.size())
	var batches := {}
	for m in planks:
		check(m.drawn_material() == WalkWood.material("deck"), "drawn in the walk's own library wood")
		batches[walk._batched.get(m)] = true
	check(not batches.has(null), "every plank is in a batch")
	check(batches.size() <= 2, "the deck is one batch or two (%d)" % batches.size())
	var seeds := {}
	for m in planks:
		seeds[WalkWood.seed_of(m)] = true
	check(seeds.size() > planks.size() * 0.9, "each plank its own board")


func test_a_step_is_drawn_inside_its_own_box() -> void:
	var steps := _part("step")
	check(steps.size() >= 2, "a flight (%d steps)" % steps.size())
	for m in steps:
		WalkWood._step(m, WalkWood.material("deck"), Vector3.FORWARD, 0.0)
		var mi := m.drawn_node()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for v: Vector3 in (mi.mesh.get_meta(&"arrays") as Array)[Mesh.ARRAY_VERTEX]:
			var p := mi.transform * v
			lo = lo.min(p)
			hi = hi.max(p)
		var half := m.size * 0.5
		check((hi - half).max_axis_index() >= 0 and hi.x <= half.x + 0.001 and hi.y <= half.y + 0.001 and hi.z <= half.z + 0.001,
				"%s: drawn no higher or wider than it stands (%s of %s)" % [m.member_id, hi, half])
		check(lo.x >= -half.x - 0.001 and lo.y >= -half.y - 0.001 and lo.z >= -half.z - 0.001, "%s: nor lower (%s)" % [m.member_id, lo])
		check(half.y - hi.y < 0.005, "%s: its top is where the boot lands" % m.member_id)
		check(mi.transform.basis.determinant() > 0.99, "%s: not turned inside out" % m.member_id)


func test_a_plank_shot_out_leaves_the_rest_drawn() -> void:
	var m := _part("plank")[12]
	walk.unbatch(m)
	check(not walk._batched.has(m), "out of its batch")
	check(m.drawn_node() != null and m.drawn_node().mesh != null, "drawn by its own mesh")
	check(walk._batched.has(_part("plank")[13]), "its neighbour still in it")
