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
	_space.queue_free()
	await physics_frames(1)


func _porch() -> Array[StructureMember]:
	var out: Array[StructureMember] = []
	for m in store.get_members():
		if String(m.member_id).begins_with("store/porch/"):
			out.append(m)
	return out


# The core (LoadCore) handed a beam along x, `length` m and `weight` N, resting on a post at each of
# `supports`, with `points` (t, N) standing on it, and worked out from the top: [the worst moment in it, where
# that is, [what each post takes]]. Its numbers: the beam 0, the posts after it. (It's held to 1 N m, so how
# hard it works is the moment.)
func _beam(length: float, weight: float, points: PackedVector2Array, supports: Array[float]) -> Array:
	var core: Object = ClassDB.instantiate(&"LoadCore")
	core.begin(1 + supports.size())
	core.start_run(1 + supports.size(), 1.0, INF)
	var numbers := PackedInt32Array()
	var at := PackedVector3Array()
	var taps := PackedFloat64Array()
	for k in supports.size():
		numbers.append(1 + k)
		at.append(Vector3(supports[k], 0.0, 0.0))
		taps.append_array([supports[k], NAN])
	core.take(0, 0, StructuralAnalysis.F_BENDING, PackedFloat64Array([weight, 0.0, 0.0, 1.0, 0.0, length, length * 0.5]),
			Vector3.ZERO, Vector3.RIGHT, points, numbers, at, taps, PackedInt32Array())
	for k in supports.size():
		core.take(1 + k, 1 + k, StructuralAnalysis.F_GROUNDED | StructuralAnalysis.F_UPRIGHT, PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
				at[k], Vector3.ZERO, PackedVector2Array(), PackedInt32Array(), PackedVector3Array(), PackedFloat64Array(), PackedInt32Array())
	core.advance(1 + supports.size())
	var takes: Array[float] = []
	for k in supports.size():
		takes.append(core.load_at(1 + k))
	return [core.util_at(0), core.crit_at(0), takes]


func test_beam_rules() -> void:
	var sup: Array[float] = [-1.0, 1.0]
	var r := _beam(2.0, 0.0, [Vector2(0.0, 1000.0)], sup)
	check_near(r[0], 500.0, 0.01, "PL/4 for a point load mid-span")
	check_near(r[2][0] + r[2][1], 1000.0, 0.01, "reactions carry the load")
	r = _beam(2.0, 200.0, [], sup)
	check_near(r[0], 50.0, 0.01, "wL²/8 for its own weight")
	check_near(r[1], 0.0, 0.01, "at the middle")
	r = _beam(2.0, 0.0, [Vector2(0.5, 100.0)], sup)
	check_near(r[2][1], 75.0, 0.01, "the nearer post takes the more of it")
	var one: Array[float] = [-1.0]
	r = _beam(2.0, 0.0, [Vector2(1.0, 100.0)], one)
	check_near(r[0], 200.0, 0.01, "a cantilever: load times reach")
	check_near(r[2][0], 100.0, 0.01, "one support takes it all")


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


## What a member was handed from above reads back as it was put in (#2209: 24 bytes a load): who, where and
## how much. A contributor's number is its row in the support graph, with no table of the analysis's own; one the
## graph doesn't hold (a cut's new end) gets a number past the rows, the same each time it's asked.
func test_loads_from_above_read_back_as_they_went_in() -> void:
	var a := store.start_analysis(true)
	a.advance(a.left())
	check_eq(a._ids.size(), 0, "as built, every member's numbered by its row")
	var checked := 0
	var right := true
	for m in store.get_members():
		var total := m.weight(store.tuning) + m.extra_load
		var list := a.received_by(m.member_id)
		right = right and list.size() % StructuralAnalysis._LOAD == 0
		for k in range(0, list.size(), StructuralAnalysis._LOAD):
			var from := store.get_member(a._id_of(list.decode_s32(k)))
			var at := Vector3(list.decode_float(k + 4), list.decode_float(k + 8), list.decode_float(k + 12))
			right = right and from != null and m.member_id in from.rests_on() \
					and at == from.bearing_points()[from.rests_on().find(m.member_id)]
			total += list.decode_double(k + 16)
			checked += 1
		right = right and a.load_of(m.member_id) == total
	check(right and checked > 300, "each load names a member that rests there, where it bears, and they add up to what comes down (%d loads)" % checked)
	var joist := store.members_of_kind(&"joist")[0]
	store.cut_member(joist, -0.2, 0.2, Vector3.ZERO)
	store.settle()
	a = store.last_analysis
	check(a._ids.size() > 0 and a._rows.size() < store.get_members().size(), "a cut's ends aren't in the graph (%d)" % a._ids.size())
	for k in a._ids.size():
		check_eq(a._number_of_id(a._ids[k]), a._rows.size() + k, "%s's number is past the rows, and its own" % a._ids[k])
		check_eq(a._id_of(a._rows.size() + k), a._ids[k], "its id read back from it")
	check_eq(a._number_of_id(&"t/never"), -1, "one that has handed nothing down has no number")
	check(a.load_of(&"t/never") == 0.0 and a.utilisation_of(&"t/never", -1.0) == -1.0 and a.mode_of(&"t/never") == &""
			and a.received_by(&"t/never").is_empty(), "and nothing's known of it")


## A support handed more after its list was packed (one on a rung with what it holds up, or under a member of an
## update's `stop`) has both, in the order they came, and an update takes one contributor's off it and no other's.
func test_a_support_handed_more_once_its_packed() -> void:
	var core: Object = ClassDB.instantiate(&"LoadCore")
	var none := PackedInt32Array()
	# Numbers: 0 the post, worked out between the two that stand on it, 1 and 2.
	var hand := func(i: int, n: int, newtons: float) -> void:
		var on := none if n == 0 else PackedInt32Array([0])
		var at := PackedVector3Array() if n == 0 else PackedVector3Array([Vector3(n, 1.0 / 3.0, -0.1)])
		core.take(i, n, StructuralAnalysis.F_UPRIGHT | (StructuralAnalysis.F_GROUNDED if n == 0 else 0),
				PackedFloat64Array([newtons, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]), Vector3.ZERO, Vector3.ZERO, PackedVector2Array(), on, at,
				PackedFloat64Array() if n == 0 else PackedFloat64Array([NAN, NAN]), none)
	core.begin(3)
	core.start_run(3, 1.0, 1.0)
	hand.call(0, 1, 1234.56789012345 + 1.0 / 3.0)
	hand.call(1, 0, 0.0)
	hand.call(2, 2, 20.0)
	core.advance(3)
	var list: PackedByteArray = core.list(0)
	check(list.size() == 2 * StructuralAnalysis._LOAD and list.decode_s32(0) == 1 and list.decode_double(16) == 1234.56789012345 + 1.0 / 3.0
			and list.decode_s32(StructuralAnalysis._LOAD) == 2 and list.decode_double(StructuralAnalysis._LOAD + 16) == 20.0,
			"both, in the order they came")
	check(Vector3(list.decode_float(4), list.decode_float(8), list.decode_float(12)) == Vector3(1.0, 1.0 / 3.0, -0.1), "where, to the bit")
	# The first of them lighter: its own comes off and goes on anew, the other's left as it was.
	core.updating()
	for n: int in [1, 0]:
		core.forget(n, n == 0)
	core.start_run(2, 1.0, 1.0)
	hand.call(0, 1, 5.0)
	hand.call(1, 0, 0.0)
	core.advance(2)
	var now: PackedByteArray = core.list(0)
	check(now.size() == list.size() and now.slice(0, StructuralAnalysis._LOAD) == list.slice(StructuralAnalysis._LOAD)
			and now.decode_s32(StructuralAnalysis._LOAD) == 1 and now.decode_double(StructuralAnalysis._LOAD + 16) == 5.0,
			"an update takes its own off and puts it back, and leaves the other's")
	check(core.load_at(0) == 25.0 and core.ground() == 25.0, "and the post carries the two")
