extends TestCase
## Loads and strength: the weight of a building comes down through its members to the ground,
## nothing is overloaded as built, and taking away what holds something up brings it down: the
## overloaded snap, the unsupported fall, what's nailed together falls together, and the rubble
## stays where it lands.

var world: Node3D
var store: FalseFrontBuilding
## Each test's world in a physics space of its own: the falls here (a porch's rubble, a wall's) are
## chaotic, and in the test run's shared space they hung on every body the tests before had made
## (Jolt's ids and broadphase): #653's new tests, run earlier, landed the porch's pile on 78% down,
## the same to the centimetre every run, where it was 97%+ alone (as #604's and train-sound-2's
## CI flake). The rules tested are the same; only the history is gone.
var _space: SubViewport
# Which analysis the run is on (a test of the script's own lists turns the core off for itself).
var _was_native := StructuralAnalysis.native


func before_each() -> void:
	_space = SubViewport.new()
	_space.own_world_3d = true
	_space.disable_3d = false
	_space.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_space)
	world = Node3D.new()
	_space.add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	store = FalseFrontBuilding.new()
	store.structure_id = &"store"
	store.build_seed = 7
	world.add_child(store)
	await physics_frames(2)


func after_each() -> void:
	StructuralAnalysis.native = _was_native
	_space.queue_free()
	await physics_frames(1)


func _porch() -> Array[StructureMember]:
	var out: Array[StructureMember] = []
	for m in store.get_members():
		if String(m.member_id).begins_with("store/porch/"):
			out.append(m)
	return out


func test_beam_rules() -> void:
	var sup: Array[float] = [-1.0, 1.0]
	var r := StructuralAnalysis.beam(2.0, 0.0, [[0.0, 1000.0]], sup)
	check_near(r.moment, 500.0, 0.01, "PL/4 for a point load mid-span")
	check_near(r.reactions[0] + r.reactions[1], 1000.0, 0.01, "reactions carry the load")
	r = StructuralAnalysis.beam(2.0, 100.0, [], sup)
	check_near(r.moment, 50.0, 0.01, "wL²/8 for its own weight")
	var one: Array[float] = [-1.0]
	r = StructuralAnalysis.beam(2.0, 0.0, [[1.0, 100.0]], one)
	check_near(r.moment, 200.0, 0.01, "a cantilever: load times reach")
	check_near(r.reactions[0], 100.0, 0.01, "one support takes it all")


func test_as_built_it_all_stands() -> void:
	for s: Structure in [store, SaloonBuilding.new(), Boardwalk.new(), HitchingRail.new(), WaterTrough.new()]:
		if s != store:
			world.add_child(s)
		var a := StructuralAnalysis.new().analyse(s)
		var total := 0.0
		for m in s.get_members():
			total += m.weight(a.tuning) + m.extra_load
		var name: String = s.get_script().get_global_name()
		check_near(a.ground_load, total, total * 0.001, "%s: all its weight reaches the ground" % name)
		check(a.overloaded().is_empty(), "%s: nothing overloaded as built: %s" % [name, a.overloaded().slice(0, 5)])
		check(a.falling.is_empty(), "%s: nothing unsupported" % name)


func test_the_street_buildings_stand_as_built() -> void:
	for b: Array in StreetDressing.BUILDINGS:
		var s := FalseFrontBuilding.new()
		s.structure_id = StringName((b[0] as String).to_snake_case())
		s.width = (b[2] as float) - (b[1] as float)
		s.furnished = false
		var settings: Dictionary = b[4]
		for k in settings:
			s.set(k, settings[k])
		world.add_child(s)
		var a := StructuralAnalysis.new().analyse(s)
		check(a.overloaded().is_empty(), "%s: nothing overloaded as built: %s" % [b[0], a.overloaded().slice(0, 5)])
		check(a.falling.is_empty(), "%s: nothing unsupported: %s" % [b[0], a.falling.slice(0, 5)])
		s.queue_free()


func test_untouched_members_are_drawn_together_until_something_happens_to_one() -> void:
	# One mesh per material: a wood has up to seven board strips (WoodMaterials), so a store with
	# four or five woods draws in ~20-25 meshes, not ~500; the inside floor and framing in their
	# own woods (#405: int_r1_floor's 7 strips, int_r1_framing's 3) about ten more.
	check(store.batch_count() > 0 and store.batch_count() < 42,
			"%d members in %d meshes" % [store.member_count(), store.batch_count()])
	var post := store.get_member(&"store/porch/post0")
	var own := post.drawn_node()
	check(not own.visible, "a post in the batch isn't drawn on its own")
	post.add_hole(post.global_position + Vector3(0, 0, -0.07), null, 0.006)
	check(own.visible, "holed, it's drawn on its own (with the hole)")
	await physics_frames(2)
	var batched := 0
	for c in store.get_children(true):
		if c is MeshInstance3D and c.name.begins_with("Batch"):
			batched += (c as MeshInstance3D).mesh.get_faces().size()
	check(batched > 0, "the rest still drawn together")
	var glass := store.members_of_kind(&"glass")[0]
	check((glass.get_child(0) as MeshInstance3D).visible, "glass is always its own")


func test_porch_comes_down_without_its_posts() -> void:
	var a := StructuralAnalysis.new().analyse(store, {&"store/porch/post0": true, &"store/porch/post1": true})
	check(&"store/porch/beam" in a.falling, "the beam has nothing under it")
	var rafter := &"store/porch/rafter/03"
	check(a.utilisation.get(rafter, 0.0) > 1.0, "the rafters can't hang off the ledger's nails alone (%.1f×)" % a.utilisation.get(rafter, 0.0))
	check_eq(a.mode.get(rafter), &"joint", "it's the nails that give")
	store.break_member(store.get_member(&"store/porch/post0"))
	store.break_member(store.get_member(&"store/porch/post1"))
	var standing := 0
	for m in _porch():
		if not m.broken and m.kind != &"ledger":
			standing += 1
	check_eq(standing, 0, "the whole awning comes down")
	check(not store.get_member(&"store/roof/ridge").broken and not store.get_member(&"store/front/sign").broken, "the store stands")
	check(store.rubble.size() >= 2, "as rubble (%d pieces)" % store.rubble.size())
	# Down on the ground: every piece's lowest corner near the ground (a rafter may end up leaning
	# on the wall).
	# By the body's shape owners: a piece lying still in RubbleRest's cell has its shape nodes set
	# aside, its shapes held as owners on the body (the CI run of #538 had them all down, asleep,
	# with no shape nodes left: read from those, every piece was "nowhere").
	var lowest := func(rb: RigidBody3D) -> float:
		var y := INF
		for owner_id: int in rb.get_shape_owners():
			var at := rb.global_transform * rb.shape_owner_get_transform(owner_id)
			for k in rb.shape_owner_get_shape_count(owner_id):
				var box := rb.shape_owner_get_shape(owner_id, k) as BoxShape3D
				if box == null:
					continue
				var half: Vector3 = box.size * 0.5
				for i in 8:
					var corner := Vector3(half.x * (1 if i & 1 else -1), half.y * (1 if i & 2 else -1), half.z * (1 if i & 4 else -1))
					y = minf(y, (at * corner).y)
		return y
	# Nearly all of it (a piece can end up propped on the post that's left or leaning on the wall).
	var down_share := func() -> float:
		var n := 0
		var down := 0
		for rb in store.rubble:
			if is_instance_valid(rb):
				n += 1
				if lowest.call(rb) < 0.6:
					down += 1
		return float(down) / maxf(n, 1)
	await wait_until(func() -> bool: return down_share.call() >= 0.95, 60 * 6)
	var share: float = down_share.call()
	# (What each piece is doing, in the message when it fails: #538's CI failed here and nowhere else.)
	var pieces: Array[String] = []
	for rb in store.rubble:
		if is_instance_valid(rb):
			var shapes := rb.get_shape_owners().size()
			pieces.append("y %.2f low %.2f v %.2f%s%s %d shapes" % [rb.global_position.y, lowest.call(rb), rb.linear_velocity.length(),
					" asleep" if rb.sleeping else "", " frozen" if rb.freeze else "", shapes])
	check(share >= 0.85, "and it's on the ground within a few seconds (%.0f%% of pieces: %s)" % [share * 100.0, "; ".join(pieces)])
	var asleep := func() -> Vector2i:
		var n := Vector2i.ZERO
		for rb in store.rubble:
			if is_instance_valid(rb):
				n.y += 1
				if rb.sleeping:
					n.x += 1
		return n
	await wait_until(func() -> bool: var n: Vector2i = asleep.call(); return n.x >= n.y * 0.8, 60 * 12)
	var count: Vector2i = asleep.call()
	var sleeping := count.x
	var alive := count.y
	check(alive > 0 and sleeping >= alive * 0.8, "then it lies still (%d of %d asleep)" % [sleeping, alive])


func test_one_stud_is_nothing() -> void:
	var gone := store.break_member(store.get_member(&"store/left/stud/05"))
	var framing := gone.filter(func(id: StringName) -> bool: return store.get_member(id).kind != &"board")
	check_eq(framing, [&"store/left/stud/05"] as Array[StringName], "the wall shrugs off one stud (lost %s)" % [gone])


func test_holes_weaken_until_it_snaps() -> void:
	# A 2-inch plank across a 3 m gap with a 150 kg load on it: holds, until it's shot through.
	var bridge := Structure.new()
	bridge.structure_id = &"bridge"
	world.add_child(bridge)
	bridge.add_member("left", &"post", &"framing", Vector3(0.2, 1.0, 0.3), Vector3(-1.6, 0.5, 0))
	bridge.add_member("right", &"post", &"framing", Vector3(0.2, 1.0, 0.3), Vector3(1.6, 0.5, 0))
	var plank := bridge.add_member("plank", &"floor_board", &"floor", Vector3(3.4, 0.05, 0.25), Vector3(0, 1.025, 0))
	plank.extra_load = 150.0 * 9.81
	bridge.infer_supports()
	var a := StructuralAnalysis.new().analyse(bridge)
	var sound: float = a.utilisation[plank.member_id]
	check(sound < 1.0, "a sound plank takes it (%.0f%%)" % (sound * 100.0))
	var shots := 0
	# Seeded, so the holes land in the same places every run (unseeded, the odd run missed).
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	while not plank.broken and shots < 30:
		# Straight down through the middle.
		var x := rng.randf_range(-0.2, 0.2)
		plank.add_hole(plank.to_global(Vector3(x, 0.025, rng.randf_range(-0.1, 0.1))), plank.to_global(Vector3(x, -0.025, 0.0)), 0.0057)
		shots += 1
		await physics_frames(1)
	check(plank.broken, "shot through enough times it snaps (%d holes)" % shots)
	check(shots >= 3, "but not from one hole")
	check_eq(bridge.rubble.size(), 2, "in two halves")


func test_changes_are_saved() -> void:
	store.break_member(store.get_member(&"store/porch/post0"))
	store.break_member(store.get_member(&"store/porch/post1"))
	var d := store.to_dict()
	check(d.broken.has("store/porch/beam"), "broken members listed")
	check(not d.rubble.is_empty(), "rubble positions kept")


## The analysis keeps what doesn't change about a standing member (where it bears on its supports,
## its axis); it must come out the same as working it all out afresh, however the building's been
## knocked about and charred.
func test_what_the_analysis_keeps_gives_the_same_answer() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var members := store.get_members()
	var answer := func() -> String:
		var a := StructuralAnalysis.new(store.tuning).analyse(store)
		var out := str(a.falling) + var_to_str(a.ground_load)
		var loads: Dictionary = a.load
		for id: StringName in loads:
			out += "%s %s %s %s %s|" % [id, var_to_str(loads[id]), var_to_str(a.utilisation_of(id, -1.0)),
					a.mode_of(id), var_to_str(a.critical_t_of(id))]
		return out
	for round_ in 3:
		var kept: String = answer.call()  # second time round, from what it kept
		kept = answer.call()
		for m in members:
			m.analysis_cache = {}
		check_eq(answer.call(), kept, "round %d: the same as afresh" % round_)
		# Knock it about: a few members gone, some charred, some loaded.
		for k in 3:
			var m: StructureMember = members[rng.randi() % members.size()]
			if not m.broken:
				store.break_member(m)
		for k in 20:
			members[rng.randi() % members.size()].char_depth += rng.randf() * 0.004
		await physics_frames(1)


## What a member was handed from above is kept packed (#2209: 24 bytes a load where an Array's three
## values were 72): it reads back to the bit as it was put in, a contributor's loads together, and one
## contributor's come off its support's list without the others'.
func test_loads_from_above_read_back_as_they_went_in() -> void:
	var a := StructuralAnalysis.new()
	var who: Array[StringName] = [&"t/joist_a", &"t/joist_a", &"t/joist_b", &"t/board", &"t/board", &"t/board"]
	var put := []
	for i in who.size():
		var r := LoadRecord.new()
		r.member_id = who[i]
		var at := Vector3(1.0 / 3.0 + i, -0.1 * i, 7.25 + 1.0 / (i + 7.0))
		var newtons := 1234.56789012345 * (i + 1) + 1.0 / 3.0
		a._deliver(r, &"t/beam", at, newtons)
		put.append([who[i], at, newtons])
	var list: PackedByteArray = a.received_by(&"t/beam")
	check_eq(list.size(), who.size() * StructuralAnalysis._LOAD, "a load is %d bytes" % StructuralAnalysis._LOAD)
	var same := true
	for i in put.size():
		var k := i * StructuralAnalysis._LOAD
		var at := Vector3(list.decode_float(k + 4), list.decode_float(k + 8), list.decode_float(k + 12))
		same = same and a._ids[list.decode_s32(k)] == put[i][0] and at == put[i][1] and list.decode_double(k + 16) == put[i][2]
	check(same, "who, where and how much read back as they were put in")
	var less := StructuralAnalysis._take_back(list, int(a._number[&"t/joist_b"]))
	check_eq(less.size(), 5 * StructuralAnalysis._LOAD, "one contributor's load comes off")
	check(less.slice(0, 2 * StructuralAnalysis._LOAD) == list.slice(0, 2 * StructuralAnalysis._LOAD)
			and less.slice(2 * StructuralAnalysis._LOAD) == list.slice(3 * StructuralAnalysis._LOAD), "the others' are left as they were, in their order")
	less = StructuralAnalysis._take_back(less, int(a._number[&"t/board"]))
	check_eq(less.size(), 2 * StructuralAnalysis._LOAD, "a contributor's three loads come off together")
	check_eq(StructuralAnalysis._take_back(less, 99).size(), less.size(), "one that handed nothing down takes nothing off")
	# A contributor's number is its row in the support graph, with no table of the analysis's own; one
	# the graph doesn't hold gets a number past the rows, and one whose record has lost its row keeps its number.
	var b := StructuralAnalysis.new()
	b._rows = [&"t/post", &"t/joist_a", &"t/joist_b"] as Array[StringName]
	var in_graph := LoadRecord.new()
	in_graph.member_id = &"t/joist_b"
	in_graph.row = 2
	var a_cut_end := LoadRecord.new()
	a_cut_end.member_id = &"t/joist_a#1"
	b._deliver(in_graph, &"t/beam", Vector3.ONE, 10.0)
	b._deliver(a_cut_end, &"t/beam", Vector3.ONE, 20.0)
	var both: PackedByteArray = b.received_by(&"t/beam")
	check_eq(both.decode_s32(0), 2, "a member in the graph is numbered by its row")
	check_eq(b._number.size(), 1, "and only the one the graph doesn't hold is in the analysis's own table")
	check_eq(both.decode_s32(StructuralAnalysis._LOAD), 3, "which gets the next number past the rows")
	check_eq(b._ids[3 - b._rows.size()], &"t/joist_a#1", "its id read back from it")
	check_eq(b._number_of(a_cut_end, false), 3, "the same number the next time")
	in_graph.row = -1  # (links of its own since: its record has no row)
	check_eq(b._number_of(in_graph, false), 2, "one whose record has lost its row keeps the number it had")
	in_graph.row = 0  # (a row that isn't its own, were the graph another: looked up by its id)
	check_eq(b._number_of(in_graph, false), 2, "and a row that isn't its own isn't believed")
	var nobody := LoadRecord.new()
	nobody.member_id = &"t/never"
	check_eq(b._number_of(nobody, false), -1, "one that has handed nothing down has no number")


## What every member of the store was handed, id -> its loads.
func _handed_down(a: StructuralAnalysis) -> Dictionary:
	var out := {}
	for m in store.get_members():
		var got := a.received_by(m.member_id)
		if not got.is_empty():
			out[m.member_id] = got
	return out


## The loads handed down are one packed list a building (#2209), a support's packed as it's worked out;
## what an update changes comes out of it, and goes back when it's packed again, to the byte. (The
## script's own lists: the core's are held to the same in tests/test_native_loads.gd, #2324.)
func test_the_loads_handed_down_are_one_packed_list() -> void:
	_was_native = StructuralAnalysis.native
	StructuralAnalysis.native = false
	var a := store.start_analysis(true)
	a.advance(a.left() / 2)
	check(not a._received.is_empty(), "half way, the lists still being handed to are on their own")
	a.advance(a.left())
	check(a._received.is_empty(), "from the top, every support's list ends up packed")
	var whole := _handed_down(a)
	var bytes := 0
	for id: StringName in whole:
		bytes += StructuralAnalysis._HEAD + (whole[id] as PackedByteArray).size()
	check(whole.size() > 100 and a._packed.size() == bytes, "and the packed list is those and nothing else")
	# Broken into: what changes is taken out, packed again or not the same.
	var boards := store.get_members().filter(func(m: StructureMember) -> bool: return m.kind == &"board" and not m.broken)
	for k in 3:
		store.break_member(boards[(k + 1) * boards.size() / 4])
	a = store.last_analysis
	check(a._dead > 0 and not a._received.is_empty(), "an update's lists are taken out of the packed one")
	var both := false
	for id: StringName in a._received:
		var n := a._number_of_id(id)
		both = both or (n >= 0 and a._at[n] >= 0)
	check(not both, "each is in one place only")
	var changed := _handed_down(a)
	check(changed != whole, "(the loads have moved)")
	a._repack()
	check(a._dead == 0 and a._received.is_empty(), "packed again: nothing dead in it, nothing beside it")
	check(_handed_down(a) == changed, "and every member's loads read back as they were")
	# An update after it finds them where they are now: the same as one from the top.
	store.break_member(boards[boards.size() / 3])
	var now: Dictionary = store.last_analysis.load
	var top: Dictionary = StructuralAnalysis.new(store.tuning).analyse(store).load
	var worst := 0.0
	for id: StringName in top:
		worst = maxf(worst, absf(float(now.get(id, INF)) - float(top[id])))
	check(now.size() == top.size() and worst < 0.01, "an update after it gives the loads from the top (%.6f N apart at most)" % worst)


## A support handed more after its list was packed (one an update doesn't work out: `stop`'s) has both.
func test_a_support_handed_more_once_its_packed() -> void:
	var a := StructuralAnalysis.new()
	a._rows = [&"t/post", &"t/joist"] as Array[StringName]
	a._room(1)
	var r := LoadRecord.new()
	r.member_id = &"t/joist"
	r.row = 1
	a._deliver(r, &"t/post", Vector3.ONE, 10.0)
	a._pack(0, a._received[&"t/post"])
	a._received.erase(&"t/post")
	a._deliver(r, &"t/post", Vector3.ZERO, 20.0)
	var list := a.received_by(&"t/post")
	check(list.size() == 2 * StructuralAnalysis._LOAD and list.decode_double(16) == 10.0
			and list.decode_double(StructuralAnalysis._LOAD + 16) == 20.0, "both, in the order they came")
	a._in_one_place()  # (as an update begins)
	check(a._handed(&"t/post") == list and a._at[0] == -1, "taken out to be changed, it's all of them, and out of the packed list")
	check_eq(a.received_by(&"t/post"), list, "read the same after")
	check(a._handed(&"t/joist").is_empty(), "nothing on the joist")
