extends TestCase
## The baize tears (#1954; Sean 2026-12-15 on #1949: B). A board drawn as a shape with a dress laid on it
## (the card table's top: boards cut round, baize glued on) keeps its drawing when it cracks; split its
## whole length, its shape is cut along the split (a gap through it, its torn faces in fresh wood) and the
## baize over it tears along the same line, wider and ragged, the wood showing through. A crack short of
## a split shows nothing; any kit prop's dressed wood gets it; a load draws it again.

var world: Node3D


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
	await physics_frames(1)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _spawn(p: KitProp, at: Vector3) -> KitProp:
	world.add_child(p)
	p.global_position = at
	await physics_frames(5)
	return p


func _board(t: KitProp, ends: String) -> StructureMember:
	for m in t.get_members():
		if String(m.member_id).ends_with(ends):
			return m
	return null


## The node's triangles seen down its thickness (member frame, 2D: along, across): does any cover `p`?
func _covers(m: StructureMember, node: MeshInstance3D, to_m: Transform3D, p: Vector2) -> bool:
	var f := WoodFracture.frame(m.size)
	if node.mesh == null or node.mesh.get_surface_count() == 0:
		return false
	var a := node.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var n := idx.size() if not idx.is_empty() else vs.size()
	for i in range(0, n, 3):
		var q: Array[Vector2] = []
		for j in 3:
			var v := to_m * vs[idx[i + j] if not idx.is_empty() else i + j]
			q.append(Vector2(v[f.x], v[f.y]))
		if absf((q[1] - q[0]).cross(q[2] - q[0])) > 1e-9 and Geometry2D.point_is_inside_triangle(p, q[0], q[1], q[2]):
			return true
	return false


func _felt(mi: MeshInstance3D) -> MeshInstance3D:
	for c in mi.get_children():
		if c is MeshInstance3D and String(c.name).begins_with("Dress"):
			return c
	return null


## Along the split, the baize is open over the gap and wider than the wood's; off it, both are whole.
func _check_torn(b: StructureMember, what: String) -> void:
	var mi := b.drawn_node()
	var felt := _felt(mi)
	var f := WoodFracture.frame(b.size)
	var L := b.size[f.x]
	var r: Dictionary = DressTear.splits(b)[0]
	var open_wood := 0
	var open_felt := 0
	var open_felt_beside := 0
	var whole_off := 0
	var n := 9
	for i in n:
		var y := lerpf(-L * 0.4, L * 0.4, float(i) / (n - 1))
		var c := WoodFracture._x(r, y)
		var h := WoodFracture._open(r, y, L)
		if not _covers(b, mi, mi.transform, Vector2(y, c)):
			open_wood += 1
		if felt and not _covers(b, felt, mi.transform * felt.transform, Vector2(y, c)):
			open_felt += 1
		# just beyond the wood's gap the board's there, the baize pulled back off it
		var beside := c + h * 0.5 * 1.5 + 0.0012
		if felt and _covers(b, mi, mi.transform, Vector2(y, beside)) and not _covers(b, felt, mi.transform * felt.transform, Vector2(y, beside)):
			open_felt_beside += 1
		var off := c + 0.05 if c < 0.0 else c - 0.05
		if _covers(b, mi, mi.transform, Vector2(y, off)) and (felt == null or _covers(b, felt, mi.transform * felt.transform, Vector2(y, off))):
			whole_off += 1
	print("  %s: along the split, the wood open at %d of %d, the baize at %d, the baize back off the wood at %d; whole 5 cm off at %d" % [
			what, open_wood, n, open_felt, open_felt_beside, whole_off])
	check(DressTear.torn(b), "%s: drawn torn" % what)
	check(open_wood >= n - 1, "%s: a gap through the board along its split (%d of %d)" % [what, open_wood, n])
	if felt:
		check(open_felt == n, "%s: the baize torn over it (%d of %d)" % [what, open_felt, n])
		check(open_felt_beside >= n / 2, "%s: torn wider than the wood, the board showing (%d of %d)" % [what, open_felt_beside, n])
	check(whole_off >= n - 1, "%s: the rest of it whole (%d of %d)" % [what, whole_off, n])
	var walls := mi.get_node_or_null(DressTear.WALLS_NODE) as MeshInstance3D
	check(walls != null and walls.mesh != null and walls.mesh.get_surface_count() > 0, "%s: the gap's torn faces drawn" % what)


func test_a_split_board_tears_its_baize() -> void:
	var t := await _spawn(PropLibrary.spawn(&"card_table") as KitProp, Vector3(0, 0, -2.0))
	var b := _board(t, "top_c")
	var before := _felt(b.drawn_node()).mesh
	var t0 := Time.get_ticks_usec()
	WoodFracture.blow(b, b.global_position + Vector3.UP * 0.014, Vector3.DOWN, 620.0, 647.0)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	WoodFracture.finish()
	await physics_frames(3)
	print("  split at %.3f; the blow with its tear %.1f ms" % [WoodFracture.split_at(b), ms])
	check(WoodFracture.split_at(b) > -INF, "the board split its length")
	_check_torn(b, "card table")
	check(_felt(b.drawn_node()).mesh != before, "the baize redrawn")
	# Cut on a worker: the frame that asks pays only for gathering it, the frame that puts it on for the meshes.
	t0 = Time.get_ticks_usec()
	DressTear.tear(b)
	var ask_ms := (Time.get_ticks_usec() - t0) / 1000.0
	while DressTear.busy() and DressTear._jobs.any(func(j: Array) -> bool: return not WorkerThreadPool.is_task_completed(j[1])):
		OS.delay_msec(1)
	t0 = Time.get_ticks_usec()
	DressTear.finish()
	var put_ms := (Time.get_ticks_usec() - t0) / 1000.0
	print("  the tear asked for in %.2f ms, put on in %.2f ms" % [ask_ms, put_ms])
	check(ask_ms < 2.0 and put_ms < 2.0, "torn without a hitch (%.2f, %.2f ms)" % [ask_ms, put_ms])
	_check_torn(b, "torn again")
	var aabb := b.drawn_node().mesh.get_aabb()
	check(is_equal_approx(aabb.size.y, b.size.y) and aabb.size.z > 1.0, "still its round board, not a box (%s)" % [aabb.size])


## A crack short of splitting it shows nothing (the baize hides it, as #1921 left it).
func test_a_crack_short_of_a_split_shows_nothing() -> void:
	var t := await _spawn(PropLibrary.spawn(&"card_table") as KitProp, Vector3(0, 0, -2.0))
	var b := _board(t, "top_l1")
	WoodFracture.blow(b, b.global_position + Vector3.UP * 0.014, Vector3.DOWN, 300.0, 647.0)
	WoodFracture.finish()
	await physics_frames(2)
	check(WoodFracture.cracked(b) and WoodFracture.split_at(b) == -INF, "cracked, not split (%s)" % [WoodFracture.on(b)])
	check(not DressTear.torn(b), "nothing torn")


## Any kit prop with a dress over its wood: a plain board (a box, no shape) with oilcloth laid over it.
func test_any_dressed_board_tears() -> void:
	var p := KitProp.new()
	p.kit_id = &"tear_test"
	p.structure_id = &"tear_test_0"
	p.definition = {"id": "tear_test", "kind": "members", "wood": "pine", "look": "prop:dark_wood", "members": [
		{"id": "leg", "kind": "post", "size": [0.05, 0.7, 0.05], "at": [0.0, 0.35, 0.0]},
		{"id": "board", "kind": "furniture_top", "size": [0.2, 0.025, 0.9], "at": [0.0, 0.7125, 0.0],
			"dress": [{"look": "prop:felt", "draw": {"shape": "disc", "radius": 0.6, "segments": 24, "above": 0.003}}]}]}
	await _spawn(p, Vector3(2, 0, 0))
	var b := _board(p, "board")
	check(WoodFracture.shaped(b), "a dressed board draws as its shape")
	WoodFracture.blow(b, b.global_position + Vector3.UP * 0.013, Vector3.DOWN, 640.0, 647.0)
	WoodFracture.finish()
	await physics_frames(2)
	check(WoodFracture.split_at(b) > -INF, "split")
	_check_torn(b, "dressed board")


## Saved and loaded: the tear drawn again from the record, the same.
func test_a_load_tears_it_again() -> void:
	var t := await _spawn(PropLibrary.spawn(&"card_table") as KitProp, Vector3(0, 0, -2.0))
	var b := _board(t, "top_r1")
	WoodFracture.blow(b, b.global_position + Vector3.UP * 0.014, Vector3.DOWN, 620.0, 647.0)
	WoodFracture.finish()
	var saved := WoodFracture.state(t)
	var t2 := await _spawn(PropLibrary.spawn(&"card_table") as KitProp, Vector3(3, 0, -2.0))
	var ids := {}
	for id: String in saved:
		ids[String(id).replace(String(t.structure_id), String(t2.structure_id))] = saved[id]
	WoodFracture.restore(t2, ids)
	WoodFracture.finish()
	await physics_frames(2)
	var b2 := _board(t2, "top_r1")
	check(WoodFracture.split_at(b2) > -INF, "the split restored")
	_check_torn(b2, "loaded")
	var n1 := (_felt(b.drawn_node()).mesh as ArrayMesh).surface_get_array_len(0)
	var n2 := (_felt(b2.drawn_node()).mesh as ArrayMesh).surface_get_array_len(0)
	check(n1 == n2, "drawn the same (%d, %d vertices)" % [n1, n2])
