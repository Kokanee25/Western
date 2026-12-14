extends TestCase
## Wood that cracks instead of bending (#1914, WoodFracture): any wooden member, not only a door's
## plank. A fence rail and a crate's board crack along their grain from where they're struck, the cracks
## add up blow by blow, the same blows on the same board crack it the same way (a save's load), a board
## broken across tears through its fibres (never a square cut), and drawing it costs the frame little.

var world: Node3D
var s: Structure


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	s = Structure.new()
	s.structure_id = &"fracture_test"
	s.collapses = false
	world.add_child(s)
	await physics_frames(2)


func after_each() -> void:
	WoodFracture.finish()
	world.queue_free()
	await physics_frames(1)


func _rail(id := "rail") -> StructureMember:
	# A 2x6 rail 2.4 m long along x, its face toward +z.
	return s.add_member(id, &"rail", &"weathered_pine", Vector3(2.4, 0.14, 0.04), Vector3(0, 1, 0))


func test_a_fence_rail_cracks_along_its_grain() -> void:
	var m := _rail()
	var r := WoodFracture.hit(m, Vector3(0.3, 1.02, 0.02), Vector3(0, 0, -1), 1.0, 5)
	check(not r.is_empty() and int(r.cracks) >= 1, "a sound kick on a rail cracks it (%s)" % [r])
	var f := WoodFracture.frame(m.size)
	check(f.x == 0 and f.y == 1 and f.z == 2, "its grain is its length (%s)" % f)
	for c: Dictionary in WoodFracture.on(m).list:
		var long := float(c.b) - float(c.a)
		check(long > 0.05 and absf(WoodFracture._x(c, float(c.b)) - WoodFracture._x(c, float(c.a))) < long * 0.2,
				"each crack runs along the grain (%.2f m long)" % long)
		check(absf(float(c.o) - 0.3) < 0.6, "from about where it was struck (%.2f)" % float(c.o))
	# Drawn: its own wood rigid and flat, the torn faces in the fresh wood.
	var a := m.drawn_node().mesh.surface_get_arrays(0)
	var worst := 0.0
	for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
		worst = maxf(worst, absf(q.z) - 0.02)
	check(worst < 0.0001, "nothing bends: its faces stay flat (%.3f mm off)" % (worst * 1000.0))
	var raw := m.drawn_node().get_node_or_null(WoodFracture.RAW_NODE) as MeshInstance3D
	check(raw != null and raw.mesh.get_surface_count() == 1, "the cracks' torn faces are drawn")


func test_cracks_add_up_and_never_start_again() -> void:
	var m := _rail()
	var seen: Array[Vector2] = []
	for i in 4:
		WoodFracture.hit(m, Vector3(0.1 * i, 1.0, 0.02), Vector3(0, 0, -1), 0.7, 3)
		var total := 0.0
		var widest := 0.0
		for c: Dictionary in WoodFracture.on(m).list:
			total += float(c.b) - float(c.a)
			widest = maxf(widest, float(c.w))
		seen.append(Vector2(total, widest))
	print("  m of cracks and the widest, blow by blow: %s" % [seen])
	for i in range(1, seen.size()):
		check(seen[i].x > seen[i - 1].x and seen[i].y >= seen[i - 1].y, "blow %d adds to what was there (%s)" % [i + 1, seen])


func test_the_same_blows_crack_it_the_same_way() -> void:
	var a := _rail("a")
	var b := _rail("b")
	b.position = Vector3(0, 1, 1)
	for m in [a, b]:
		m.member_id = &"fracture_test/same"  # (the same board: the seed is its id)
	for m: StructureMember in [a, b]:
		WoodFracture.hit(m, m.global_transform * Vector3(0.2, 0.0, 0.02), Vector3(0, 0, -1), 0.9, 11)
		WoodFracture.hit(m, m.global_transform * Vector3(-0.1, 0.03, 0.02), Vector3(0, 0, -1), 0.6, 11)
	check(str(WoodFracture.on(a)) == str(WoodFracture.on(b)), "the same board, the same blows: the same cracks")
	var c := _rail("c")
	WoodFracture.hit(c, Vector3(0.2, 1.0, 0.02), Vector3(0, 0, -1), 0.9, 12)
	WoodFracture.hit(c, Vector3(-0.1, 1.03, 0.02), Vector3(0, 0, -1), 0.6, 12)
	check(str(WoodFracture.on(c).list) != str(WoodFracture.on(a).list), "another board (or game) cracks its own way")
	# Saved with its structure and put back.
	var d := s.to_dict()
	check((d.cracks as Dictionary).has("fracture_test/c"), "its structure's save keeps it")
	var before: int = c.drawn_node().mesh.surface_get_array_len(0)
	c.remove_meta(WoodFracture.META)
	s.from_dict(d)
	check(str(WoodFracture.on(c)) != "{}" and c.drawn_node().mesh.surface_get_array_len(0) == before, "and a load draws it as it was")


func test_broken_across_it_tears_through_its_fibres() -> void:
	var m := _rail()
	WoodFracture.hit(m, Vector3(0.0, 1.0, 0.0), Vector3(0, 0, -1), 1.2, 2, true)
	var ps := WoodFracture.pieces(m, true, 0.15, 2)
	check(ps.size() == 4, "split along its grain and broken across: four pieces (%d)" % ps.size())
	# At the break, the pieces' ends: fibres of different lengths, not one square cut.
	var ends := {}
	for p: Dictionary in ps:
		var at: Vector3 = p.at
		for q: Vector3 in p.raw[Mesh.ARRAY_VERTEX]:
			var x := q.x + at.x
			if absf(x - 0.15) < 0.08:
				ends[snappedf(x, 0.002)] = true
	print("  %d different ends at the break" % ends.size())
	check(ends.size() >= 8, "its ends torn ragged (%d lengths)" % ends.size())
	for p: Dictionary in ps:
		var box: AABB = p.box
		check(box.size.x > 0.9, "every piece a piece of board, not a chip (%.2f m)" % box.size.x)


## The frame's share (#1914; config/frame_budget.tres structures 1 ms): a cracked board's mesh is built
## on a worker; the frame only puts it on.
func test_drawing_it_costs_the_frame_little() -> void:
	var m := _rail()
	for i in 6:
		WoodFracture.hit(m, Vector3(-0.4 + 0.15 * i, 1.0, 0.02), Vector3(0, 0, -1), 1.0, 7, i == 3, false)
	var t0 := Time.get_ticks_usec()
	WoodFracture.redraw(m)
	var asked := Time.get_ticks_usec() - t0
	var built := WoodFracture.build(m.size, WoodFracture.on(m), 1)
	t0 = Time.get_ticks_usec()
	WoodFracture.apply(m, built)
	var put: int = Time.get_ticks_usec() - t0
	print("  asking %d us, putting it on %d us (%d + %d vertices)" % [asked, put, (built[0][0] as PackedVector3Array).size(),
			(built[1][0] as PackedVector3Array).size()])
	check(asked < 400, "asking for it is next to nothing (%d us)" % asked)
	check(put < 1500, "putting it on fits the structures' 1 ms with room on a PC (%d us here)" % put)
	# (in real time: a headless frame isn't a sixtieth of a second, and the worker's build is real work)
	var since := Time.get_ticks_msec()
	while WoodFracture.drawing(m) and Time.get_ticks_msec() - since < 3000:
		await physics_frames(1)
	var ms := Time.get_ticks_msec() - since
	print("  drawn %d ms after it was asked for" % ms)
	check(not WoodFracture.drawing(m) and ms < 500, "drawn within a few frames on a worker (%d ms)" % ms)
