extends TestCase
## Members only where they're needed (#2200): a building nobody is near keeps its plain members as rows
## (MemberRows, StructureSleep) and they're made nodes again exactly as they were. The same building
## comes out of the pipeline the same twice; a member made again is the member that went, field for
## field; a ball into a resting building holes its board and makes nothing else; what's saved is the
## same resting or whole; furniture, stairs and doors stand through it; a stick in saloon B breaks the
## same members into the same pieces after a rest; TownMemory rests what's far and wakes what you
## come near a slice a tick, never a whole building on one frame.

const SPEC := "res://config/buildings/%s.json"


const SpecBuilding := preload("res://src/structures/spec_building.gd")


func _building(spec: String, id := "") -> SpecBuilding:
	var b := SpecBuilding.new()
	b.spec_path = SPEC % spec
	b.structure_id = StringName(id if id != "" else spec + "_tm")
	_the_world().add_child(b)
	return b


func _the_world() -> Node3D:
	if _world == null or not is_instance_valid(_world):
		_world = Node3D.new()
		add_child(_world)
		# (ground for what falls to lie on)
		var ground := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(400, 1, 400)
		cs.shape = box
		ground.add_child(cs)
		ground.position = Vector3(0, -0.5, 0)
		ground.collision_layer = Layers.WORLD
		_world.add_child(ground)
	return _world


var _world: Node3D


func after_each() -> void:
	if _world != null and is_instance_valid(_world):
		_world.free()
	_world = null


func after_all() -> void:
	StructureSleep.whole_wakes.clear()
	StructureSleep.single_wakes = 0
	StructureSleep.piece_wakes = 0
	StructureSleep.made_us = 0
	StructureSleep.looks = 0


# Everything a member is, as its build left it (objects by what they are: two builds share them).
static func _snap(st: Structure) -> Dictionary:
	var out := {}
	var order: Array[StringName] = []
	for m in st.get_members():
		var owners := m.get_shape_owners()
		var shape: Variant = null
		var shape_at := Transform3D()
		var off := false
		if owners.size() > 0 and m.shape_owner_get_shape_count(owners[0]) > 0:
			shape = m.shape_owner_get_shape(owners[0], 0)
			shape_at = m.shape_owner_get_transform(owners[0])
			off = m.is_shape_owner_disabled(owners[0])
		var metas := {}
		for k: StringName in m.get_meta_list():
			metas[k] = m.get_meta(k)
		var key: Variant = st._batched.get(m)
		out[m.member_id] = [String(m.name), m.kind, m.wood, m.look, m.size, m.transform, m.band, m.grounded, m.stack_key,
				m.collision_layer, m.collision_mask, metas, m.extra_load, m.extra_points, m.resting(), m.at_rest_as_row(),
				m.drawn_mesh(), m.drawn_material(), m.drawn_transform(), shape, shape_at, off, owners.size(),
				m.rests_on(), m.touches(), m.holds_up(), m.broken, m.holes.size(), key, st._wood_row(m, key) if key != null else -1,
				m.bearing_points()]
		order.append(m.member_id)
	out[&"_order"] = order
	return out


const FIELDS: Array[String] = ["name", "kind", "wood", "look", "size", "transform", "band", "grounded", "stack_key", "layer", "mask",
		"metas", "extra_load", "extra_points", "resting", "at_rest_as_row", "mesh", "material", "mesh place", "shape", "shape place",
		"shape off", "shape owners", "rests_on", "touches", "holds_up", "broken", "holes", "batch", "wood shadow row", "bearing points"]


# How many members differ between two snapshots (the first few said); `objects` false: meshes, materials
# and shapes by what they are, not which (two builds make their own).
func _differ(a: Dictionary, b: Dictionary, objects := true) -> int:
	var bad := 0
	if a[&"_order"] != b[&"_order"]:
		bad += 1
		print("    the members aren't the same ones in the same order (%d and %d)" % [(a[&"_order"] as Array).size(), (b[&"_order"] as Array).size()])
	for id: StringName in a:
		if id == &"_order" or not b.has(id):
			continue
		var x: Array = a[id]
		var y: Array = b[id]
		for i in x.size():
			var same: bool = x[i] == y[i]
			if not same and not objects and x[i] is Object and y[i] is Object:
				same = _alike(x[i], y[i])
			if not same and not objects and i == 28:
				same = (x[i] == null) == (y[i] == null) and (x[i] == null or x[i][1] == y[i][1])  # (its piece's number)
			if not same:
				bad += 1
				if bad <= 6:
					print("    %s: %s was %s, is %s" % [id, FIELDS[i], x[i], y[i]])
				break
	return bad


static func _alike(x: Object, y: Object) -> bool:
	if x.get_class() != y.get_class():
		return false
	if x is BoxShape3D:
		return (x as BoxShape3D).size == (y as BoxShape3D).size
	if x is Mesh:
		return (x as Mesh).get_aabb() == (y as Mesh).get_aabb() and (x as Mesh).get_surface_count() == (y as Mesh).get_surface_count()
	return true


func _rest(b: Structure) -> int:
	if b.sleep == null:
		b.sleep = StructureSleep.new(b)
	b.sleep.sleep_now(StructureSleep.pins_of(b))
	return b.sleep.asleep_n()


func test_the_same_building_twice() -> void:
	var a := _building("barber")
	await physics_frames(3)
	var first := _snap(a)
	a.free()
	await physics_frames(2)
	var b := _building("barber")
	await physics_frames(3)
	var second := _snap(b)
	check((first[&"_order"] as Array).size() > 2000, "the barber's is built (%d members)" % (first[&"_order"] as Array).size())
	check_eq(_differ(first, second, false), 0, "built twice, every member comes out the same: its place, its wood, its look, what it rests on")
	b.free()


func test_a_member_made_again_is_the_one_that_went() -> void:
	var b := _building("barber")
	await physics_frames(3)
	var n := b.member_count()
	var bounds := b.bounds()
	var before := _snap(b)
	var nodes_before := b.get_child_count(true)
	var asleep := _rest(b)
	print("  barber: %d members, %d rows, %d nodes kept; %d children were %d" % [n, asleep, n - asleep, b.get_child_count(true), nodes_before])
	check(asleep > n * 0.8, "most of its members rest as rows (%d of %d)" % [asleep, n])
	check_eq(b.member_count(), n, "it still counts every member")
	check_eq(b.bounds(), bounds, "and its bounds are its own")
	check_eq(b.awake_members().size(), n - asleep, "the ones still nodes are the rest")
	check(b.panes().size() > 0 and b.sleep.asleep_n() == asleep, "its panes are nodes still, and asking for them makes nothing")
	for m in b.awake_members():
		if not is_instance_valid(m):
			check(false, "a freed member is still listed")
			break
	# One by its id: that one, as it was.
	var some: StringName = b.sleep.rows.ids[b.sleep.rows.asleep.find(1)]
	var got := b.get_member(some)
	check(got != null and got.member_id == some and b.sleep.asleep_n() == asleep - 1, "asked for by its id, a resting member is made again, alone")
	StructureSleep.whole_wakes.clear()
	var after := _snap(b)  # (get_members: the whole of it, at once)
	check_eq(StructureSleep.whole_wakes.size(), 1, "asking for every member makes it whole, and says so")
	check_eq(b.sleep.asleep_n(), 0, "none rests now")
	check_eq(_differ(before, after), 0, "every member is as it was: the same mesh, shape, place, links, batch and shadow row")
	# And again: a second rest and wake is the same.
	_rest(b)
	check_eq(_differ(before, _snap(b)), 0, "and after a second rest")
	b.free()


static func _same_value(x: Variant, y: Variant) -> bool:
	return typeof(x) == typeof(y) and x == y


## A resting board's values (its seed and wear, its ground, a strips member's own number) are kept in the
## rows' packed columns, not in a dictionary and an array a row (#2209: 37.7 MB for the planned town's
## 45,000 resting boards): read at rest and again after a wake, each is what it was, to the bit.
func test_a_resting_boards_values_come_back_as_they_went() -> void:
	var b := _building("barber")
	await physics_frames(3)
	var names: Array[StringName] = [&"board", &"board_ground", &"strips_rng"]
	var before := {}
	var with_rng := 0
	for m in b.get_members():
		before[m.member_id] = names.map(func(n: StringName) -> Variant: return m.drawn_meta(n, &"none"))
		(before[m.member_id] as Array).append_array([m.get_meta(&"strips", &"none"), m.get_meta(&"strips_across", &"none"), m.get_meta_list().size()])
		if not _same_value(before[m.member_id][2], &"none"):
			with_rng += 1
	var asleep := _rest(b)
	var rows := b.sleep.rows
	var packed := 0
	var packed_rng := 0
	var packed_strips := 0
	var in_a_dictionary := 0
	var same := true
	for row in rows.size():
		if rows.asleep[row] != 1:
			continue
		var was: Array = before[rows.ids[row]]
		var is_board := (rows._flags[row] & MemberRows.BOARD) != 0
		var is_strips := (rows._flags[row] & MemberRows.STRIPS) != 0
		packed += 1 if is_board else 0
		packed_rng += 1 if (rows._flags[row] & MemberRows.BOARD_RNG) != 0 else 0
		packed_strips += 1 if is_strips else 0
		var rare: Dictionary = rows._rare.get(row, {})
		if (is_board and rare.has(&"rest_metas")) or (is_strips and rare.has(&"metas")):
			in_a_dictionary += 1
		same = same and (not is_strips or (_same_value(rows._strip[row], was[3]) and _same_value(rows._across[row], was[4])))
		for i in names.size():
			same = same and _same_value(rows.rest_meta(row, names[i], &"none"), was[i])
	print("  barber: %d rows, %d of them boards with their values packed (%d with a strips number, %d with their strip's width and way); %d rows keep a dictionary" % [
			asleep, packed, packed_rng, packed_strips, rows._rare.size()])
	check(with_rng == 0 or packed_strips > 0, "a strips member's own width and way are packed too (%d)" % packed_strips)
	check(packed > asleep / 2, "most resting rows are boards, their values packed (%d of %d)" % [packed, asleep])
	check(with_rng == 0 or packed_rng > 0, "a strips member's number is packed with them (%d)" % packed_rng)
	check_eq(in_a_dictionary, 0, "and none of them keeps them in a dictionary too")
	check(same, "read at rest, a row's board, ground and strips number are what its member had")
	var woke := true
	for m in b.get_members():
		var was: Array = before[m.member_id]
		for i in names.size():
			woke = woke and _same_value(m.drawn_meta(names[i], &"none"), was[i])
		woke = woke and _same_value(m.get_meta(&"strips", &"none"), was[3]) and _same_value(m.get_meta(&"strips_across", &"none"), was[4]) \
				and m.get_meta_list().size() == int(was[5])
	check(woke, "and woken, each member has them as it had")
	b.free()


func test_a_boards_mesh_let_go_is_made_again_the_same() -> void:
	# (#2209) A shared board drawn as an instance in its batch holds what its mesh is made from, not
	# the mesh (MeshRecipe): one recipe a shape, the mesh gone while nothing draws with it, and made
	# again exactly as PropKit made it the first time.
	var b := _building("barber")
	await physics_frames(3)
	MeshRecipe.forget_recent()
	var by_recipe := 0
	var gone := {}
	var shapes := {}
	for m in b.awake_members():
		var r := m.drawn_recipe()
		if r == null:
			continue
		by_recipe += 1
		shapes[r] = true
		if r._mesh.get_ref() == null:
			gone[r] = m
	print("  barber: %d of %d members by a recipe, %d shapes, %d of them with no mesh held" % [by_recipe, b.member_count(), shapes.size(), gone.size()])
	check(by_recipe > b.member_count() / 2, "most of its members are shared boards, held by what they're made from (%d of %d)" % [by_recipe, b.member_count()])
	check(gone.size() > shapes.size() / 2, "and most of the shapes' meshes are held by nothing (%d of %d)" % [gone.size(), shapes.size()])
	var board: MeshRecipe = null
	var strips: MeshRecipe = null
	for r: MeshRecipe in gone:
		if board == null and not r.board.is_empty():
			board = r
		if strips == null and not r.strips.is_empty():
			strips = r
	check(board != null and strips != null, "a board's and a strips' among them")
	if board == null or strips == null:
		b.free()
		return
	for r: MeshRecipe in [board, strips]:
		var what := "a board" if r == board else "strips"
		var k: Array = r.board if r == board else r.strips
		var first: ArrayMesh = PropKit.board_mesh(k[0], k[1], k[2], 0.0, 0.0, Vector2.ZERO, 0.0, k[3]) if r == board \
				else PropKit.strips_mesh(k[0], k[1], k[2], k[3], 0, 0.0, Vector2.ZERO, 0.0, k[4])
		var made := MeshRecipe.made
		var mesh := r.mesh()
		check_eq(MeshRecipe.made, made + 1, "%s: asked for, its mesh is made" % what)
		check(mesh.surface_get_arrays(0) == first.surface_get_arrays(0), "%s: vertex for vertex the mesh PropKit makes of that shape" % what)
		check_eq(mesh.get_aabb(), r.aabb, "%s: its box is the one the recipe kept" % what)
		check(r.mesh() == mesh and MeshRecipe.made == made + 1, "%s: asked again while it's held, the same mesh, nothing made" % what)
		check(MeshRecipe.of(mesh) == r, "%s: the mesh's recipe is that one" % what)
		# A new member of that shape draws with the same mesh and holds the same recipe.
		var mi := MeshInstance3D.new()
		if r == board:
			PropKit.shared_board(mi, k[0], k[1], k[2], 3.0, 0.1, Vector2.ONE, 0.0, k[3])
		else:
			PropKit.shared_strips(mi, k[0], k[1], k[2], k[3], 7, 0.1, Vector2.ONE, 0.0, k[4])
		check(mi.mesh == mesh and MeshRecipe.of(mi.mesh) == r, "%s: a new member of that shape shares the mesh and the recipe" % what)
		mi.free()
		# The member itself, made a node drawn on its own: that mesh, its box unchanged.
		var m: StructureMember = gone[r]
		var box := m.world_aabb()
		check(m.drawn_mesh() == mesh, "%s: its member draws with it" % what)
		check_eq(m.world_aabb(), box, "%s: and stands where it stood" % what)
	# A board taken out of its batch (hit, cut, burning) draws with a mesh of its own, and its shape's
	# isn't made on the way.
	MeshRecipe.forget_recent()
	var loose: StructureMember = null
	for r: MeshRecipe in gone:
		if r != board and r != strips and not r.board.is_empty() and r._mesh.get_ref() == null:
			loose = gone[r]
			break
	check(loose != null, "another board whose shape's mesh is gone")
	if loose != null:
		var r := loose.drawn_recipe()
		var k: Array = r.board
		var seed: Vector4 = loose.drawn_meta(&"board", Vector4.ZERO)
		var ground := float(loose.drawn_meta(&"board_ground", 0.0))
		var made := MeshRecipe.made
		b.unbatch(loose)
		var own := loose.drawn_node().mesh
		check_eq(MeshRecipe.made, made, "out of its batch, the shape's mesh isn't made")
		check(r._mesh.get_ref() == null, "nor held")
		check(not own.has_meta(&"board_shared") and own.get_surface_count() == 1, "it draws with a mesh of its own")
		var want := PropKit.board_mesh(k[0], k[1], k[2], seed.x, seed.y, Vector2(seed.z, seed.w), ground, k[3])
		check(own.surface_get_arrays(0) == want.surface_get_arrays(0), "the mesh PropKit makes for that board: its seed, its warp, its nails")
		check(loose.drawn_recipe() == null, "and it has no recipe any more")
	b.free()


func test_a_ball_into_a_resting_wall() -> void:
	var b := _building("barber")
	b.position = Vector3(40, 0, 0)
	await physics_frames(3)
	await b.warm_analysis()
	await physics_frames(2)
	var asleep := _rest(b)
	StructureSleep.whole_wakes.clear()
	# A ray at its front from the street: what's there is a cell, and the board it stands for.
	var box := b.global_transform * b.bounds()
	var mid := box.get_center()
	var hit := {}
	var from := Vector3.ZERO
	for dy: float in [1.4, 1.0, 1.8, 0.6, 2.4]:
		for dx: float in [0.9, -0.9, 1.7, -1.7, 2.5, -2.5]:
			for side: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
				var across := Vector3(side.z, 0, side.x) * dx
				from = Vector3(mid.x, box.position.y + dy, mid.z) + side * (box.size.length() + 2.0) + across
				var q := PhysicsRayQueryParameters3D.create(from, Vector3(mid.x, box.position.y + dy, mid.z) + across, Layers.BULLETS)
				hit = World.space(self).intersect_ray(q)
				if not hit.is_empty() and hit.collider is StructureCell:
					break
			if not hit.is_empty() and hit.collider is StructureCell:
				break
		if not hit.is_empty() and hit.collider is StructureCell:
			break
	if not check(not hit.is_empty() and hit.collider is StructureCell, "a ray from outside meets its resting members' cell"):
		b.free()
		return
	var surface := Structure.surface_at(hit.collider, hit.shape)
	check(surface[0] != &"" and b.sleep.asleep_n() == asleep, "what kind of board it is can be read without making it (%s)" % [surface])
	var at: Vector3 = hit.position
	var dir := (at - from).normalized()
	# A light's look at it: the row it rests as, to read its wood and its material from; no member is made.
	var looked := Structure.look(hit.duplicate())
	check(looked.has("row") and is_same(looked.collider, hit.collider) and b.sleep.asleep_n() == asleep, "a look gets its row, and makes nothing")
	var row: int = looked.row
	var drawn := [b.sleep.rows.drawn_material_of(row), b.sleep.rows.drawn_wood_of(row), RoomLight.hit_albedo(looked), RoomLight.hit_colour(looked)]
	var m := Structure.resolve(hit).collider as StructureMember
	check(m != null and b.sleep.asleep_n() == asleep - 1, "the member it stands for is made, and only that one")
	check(m.member_id == b.sleep.rows.ids[row] and m.is_inside_tree() and m.get_parent() == b, "and it's the one the look read")
	check(is_same(m.drawn_material(), drawn[0]) and m.drawn_wood() == drawn[1], "drawn in the material and the wood its row said")
	check(RoomLight.drawn_albedo(m, hit.normal) == drawn[2] and RoomLight.surface_colour(m) == drawn[3], "of the colour the light read of its row")
	check(hit.rid == m.get_rid(), "the hit's body is the member's own")
	if m != null:
		check_eq(m.kind, surface[0], "of the kind read")
		var local := m.global_transform.affine_inverse() * at
		check(absf(local.x) <= m.size.x * 0.5 + 0.01 and absf(local.y) <= m.size.y * 0.5 + 0.01 and absf(local.z) <= m.size.z * 0.5 + 0.01,
				"the board the ray struck (the point is on it)")
		# Shot for real: the ball holes it, the building settles by an update, and nothing is made whole.
		var bal := Ballistics.new()
		add_child(bal)
		var asleep_now := b.sleep.asleep_n()
		var were := b.members.duplicate()
		StructureSleep.wake_callers.clear()
		bal.fire(from, dir, 380.0, 0.0162, 0.0115)
		await physics_frames(30)
		check(not m.holes.is_empty() or m.broken, "a ball along the same line holes it")
		check_eq(StructureSleep.whole_wakes.size(), 0, "and the building wasn't made whole for the shot or its settle (%s)" % [StructureSleep.whole_wakes])
		# The settle's update reads the rows of what the holed board hands its load down to (193 members
		# made for the reading, before #2209's second part): only what the ball struck is a node now, and
		# what broke or fell for it.
		var made := asleep_now - b.sleep.asleep_n()
		var for_nothing: Array[StringName] = []
		for id: StringName in b.members:
			var am: StructureMember = b.members[id]
			if not were.has(id) and am.holes.is_empty() and not am.broken and am.voxels == null:
				for_nothing.append(id)
		print("  the shot and its settle made %d more members of %d; the update worked %d out again" % [made, b.member_count(),
				b.last_analysis.last_set])
		check(for_nothing.is_empty(), "the shot and its settle make only what the ball struck and what broke or fell (and %d more: %s)" % [
				for_nothing.size(), for_nothing.slice(0, 4)])
		check(b.last_analysis.last_set > made, "the update worked out more members than were made (%d, %d made): it read their rows" % [
				b.last_analysis.last_set, made])
		if StructureSleep.trace:
			for who: String in StructureSleep.wake_callers:
				print("    %4d  %s" % [StructureSleep.wake_callers[who], who])
		StructureSleep.wake_callers.clear()
		check(b.maybe_changed(), "a save sees it changed")
		bal.queue_free()
	b.free()


const RECORD_FIELDS: Array[StringName] = [&"member_id", &"row", &"weight", &"extra_load", &"extra_points", &"supported_by",
		&"support_at", &"grounded", &"upright", &"origin", &"compression", &"c_capacity", &"c_mode", &"bending", &"b_capacity",
		&"weak_given", &"weak_t", &"geo", &"masonry"]


# What the analysis reads of a member (its LoadRecord) taken from the row it rests as is what's taken
# from the member itself, every field to the bit: the weight, the capacities, where it bears, its
# geometry note (#2209: the settle's update reads rows and makes none).
func test_a_resting_rows_record_is_its_members() -> void:
	var b := _building("barber")
	await physics_frames(3)
	var asleep := _rest(b)
	var rows := b.sleep.rows
	var from_rows := {}
	var kinds := {}
	for row in rows.size():
		if rows.asleep[row] == 1:
			var r := LoadRecord.new()
			r.take_row(rows, row, b.tuning, b)
			from_rows[rows.ids[row]] = r
			kinds[rows.kind_of(row)] = true
	check(from_rows.size() > 2000 and kinds.size() >= 8, "the barber's rests (%d rows of %d kinds)" % [from_rows.size(), kinds.size()])
	check_eq(b.sleep.asleep_n(), asleep, "a record is taken from a row with no member made")
	check_eq(b.record_of(rows.ids[rows.asleep.find(1)]).member_id, rows.ids[rows.asleep.find(1)], "the structure hands out a resting member's record by its id")
	check_eq(b.sleep.asleep_n(), asleep, "making none")
	b.get_members()
	var differ: Array[String] = []
	for id: StringName in from_rows:
		var r := LoadRecord.new()
		r.take(b.get_member(id), b.tuning, b)
		for f in RECORD_FIELDS:
			if r.get(f) != (from_rows[id] as LoadRecord).get(f):
				differ.append("%s.%s: the member's %s, the row's %s" % [id, f, r.get(f), (from_rows[id] as LoadRecord).get(f)])
	check(differ.is_empty(), "every row's record is its member's, field for field (%d differ: %s)" % [differ.size(), differ.slice(0, 3)])
	b.free()


# The barber's with a member of each of `kinds` broken in turn (the middle one by id), each settled at
# once: what the kept analysis holds after each ([its four tables, the ground's load, what's broken]),
# and how many members the breaks and their settles made of those at rest.
func _break_in_turn(b: Structure, ids: Array[StringName]) -> Array:
	var out: Array = []
	var before := b.sleep.asleep_n() if b.sleep != null else 0
	for id in ids:
		b.break_member(b.get_member(id))
		var a := b.last_analysis
		var broken: Array[String] = []
		for mid: StringName in b.members:
			if (b.members[mid] as StructureMember).broken:
				broken.append(String(mid))
		broken.sort()
		out.append([a.load.duplicate(), a.utilisation.duplicate(), a.mode.duplicate(), a.critical_t.duplicate(), a.ground_load, broken])
	return [out, before - (b.sleep.asleep_n() if b.sleep != null else 0)]


# A member broken in a building at rest settles exactly as in one that's whole: the settle's update
# reads the rows of what the break reaches, so the loads come out the same to the bit, the same members
# fall, and only what broke or fell is made (#2209).
func test_a_break_in_a_resting_building_settles_as_in_a_whole_one() -> void:
	var was := World.deterministic
	World.deterministic = true
	var a := _building("barber")
	await physics_frames(3)
	await a.warm_analysis()
	var by_kind := {}
	for m in a.get_members():
		if not by_kind.has(m.kind):
			by_kind[m.kind] = []
		(by_kind[m.kind] as Array).append(String(m.member_id))
	var ids: Array[StringName] = []
	for kind: StringName in [&"board", &"stud", &"joist", &"rafter", &"post", &"plate"]:
		var of: Array = by_kind.get(kind, [])
		of.sort()
		if not of.is_empty():
			ids.append(StringName(of[of.size() / 2]))
	var whole: Array = _break_in_turn(a, ids)
	a.free()
	await physics_frames(3)
	var b := _building("barber")
	await physics_frames(3)
	await b.warm_analysis()
	var asleep := _rest(b)
	var at_rest := 0
	for id in ids:
		at_rest += 1 if b.members.get(id) == null else 0
	check(ids.size() >= 5 and at_rest >= 3, "a member of each kind to break, most of them at rest in the resting one (%d of %d)" % [at_rest, ids.size()])
	StructureSleep.whole_wakes.clear()
	var were := b.members.duplicate()
	var resting: Array = _break_in_turn(b, ids)
	World.deterministic = was
	var names: Array[String] = ["loads", "utilisation", "what governs", "weakest point", "the ground's load", "what's broken"]
	for i in ids.size():
		for k in names.size():
			if not check(resting[0][i][k] == whole[0][i][k], "after the %s breaks, %s the same at rest as whole" % [ids[i], names[k]]):
				break
	var broken := (resting[0][ids.size() - 1][5] as Array).size()
	print("  %d breaks in the resting barber's (%d rows): %d broken or fallen, %d members made" % [ids.size(), asleep, broken, resting[1]])
	check(broken > ids.size(), "something fell with what was broken (%d broken, %d breaks)" % [broken, ids.size()])
	var for_nothing: Array[StringName] = []
	for id: StringName in b.members:
		if not were.has(id) and not (b.members[id] as StructureMember).broken:
			for_nothing.append(id)
	check(resting[1] > 0 and for_nothing.is_empty(), "only what broke or fell was made (%d made; %d of them neither: %s)" % [resting[1],
			for_nothing.size(), for_nothing.slice(0, 4)])
	check(StructureSleep.whole_wakes.is_empty(), "and it wasn't made whole (%s)" % [StructureSleep.whole_wakes])
	b.free()


# A ray from outside `b` that meets one of its resting members' cells: [the hit, where it's from], or [].
func _ray_to_a_cell(b: Structure) -> Array:
	var box := b.global_transform * b.bounds()
	var mid := box.get_center()
	for dy: float in [1.4, 1.0, 1.8, 0.6, 2.4]:
		for dx: float in [0.9, -0.9, 1.7, -1.7, 2.5, -2.5]:
			for side: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
				var across := Vector3(side.z, 0, side.x) * dx
				var from := Vector3(mid.x, box.position.y + dy, mid.z) + side * (box.size.length() + 2.0) + across
				var q := PhysicsRayQueryParameters3D.create(from, Vector3(mid.x, box.position.y + dy, mid.z) + across, Layers.BULLETS)
				var hit := World.space(self).intersect_ray(q)
				if not hit.is_empty() and hit.collider is StructureCell:
					return [hit, from]
	return []


## (#2209, part 2: one board out of a batch.) A ball into a far hotel at rest: the boards it strikes are
## made, and the members the settle's update reads on the load's way down, each asked for by name. No
## batch piece's members are made to draw the piece without the board (a piece is up to 512), no building
## is made whole, and the only batches drawn again from their lists are the struck boards' own, their
## resting members read where they're written down.
func test_a_ball_into_a_far_hotel_wakes_only_what_it_needs() -> void:
	var b := _building("hotel")
	b.position = Vector3(120, 0, 0)
	await physics_frames(3)
	await b.warm_analysis()
	await physics_frames(2)
	var asleep := _rest(b)
	var found := _ray_to_a_cell(b)
	if not check(not found.is_empty(), "a ray from outside meets its resting members' cell"):
		b.free()
		return
	var hit: Dictionary = found[0]
	var from: Vector3 = found[1]
	var dir := ((hit.position as Vector3) - from).normalized()
	StructureSleep.whole_wakes.clear()
	StructureSleep.piece_wakes = 0
	StructureSleep.single_wakes = 0
	var remakes := Structure.batch_remakes
	var edits := Structure.batch_edits
	var bal := Ballistics.new()
	add_child(bal)
	bal.fire(from, dir, 380.0, 0.0162, 0.0115)
	await physics_frames(30)
	var struck := 0
	var out_of_batch := 0
	for m: StructureMember in b.members.values():
		if not m.holes.is_empty() or m.broken:
			struck += 1
		if not b._batched.has(m) and m.kind != &"glass" and (not m.holes.is_empty() or m.broken):
			out_of_batch += 1
	var made := asleep - b.sleep.asleep_n()
	var read := b.last_analysis.last_set if b.last_analysis != null else 0
	print("  the shot and its settle made %d members of %d: %d struck, the settle's update worked %d out again; %d batches drawn again from their lists, %d members taken out in place" % [
			made, b.member_count(), struck, read, Structure.batch_remakes - remakes, Structure.batch_edits - edits])
	check(struck >= 1, "the ball holes or breaks what it strikes (%d)" % struck)
	check_eq(StructureSleep.piece_wakes, 0, "no batch piece's members are made to draw it without the board")
	check_eq(StructureSleep.whole_wakes.size(), 0, "and the building isn't made whole (%s)" % [StructureSleep.whole_wakes])
	check_eq(StructureSleep.single_wakes, made, "every member made was asked for by itself (%d of %d)" % [StructureSleep.single_wakes, made])
	check(Structure.batch_remakes - remakes <= out_of_batch, "only the struck boards' batches are drawn again (%d for %d boards)" % [
			Structure.batch_remakes - remakes, out_of_batch])
	check(b._batch_dirty.is_empty() and b._batch_gone.is_empty(), "and each is drawn without its board")
	bal.queue_free()
	b.free()


# A batch (instanced or merged, as asked) with the most members at rest as rows: its key, or [].
static func _resting_batch(b: Structure, instanced: bool) -> Array:
	var best: Array = []
	var most := 1
	for k: Array in b._batch_members:
		if b._batch_inst.has(k) != instanced:
			continue
		var n := 0
		for e: Variant in b._batch_members[k]:
			if e is int:
				n += 1
		if n > most:
			most = n
			best = k
	return best


static func _sorted_rows(buf: PackedFloat32Array) -> Array:
	var out: Array = []
	for i in range(0, buf.size(), 20):
		out.append(Array(buf.slice(i, i + 20)))
	out.sort()
	return out


## (#2209) A board out of a resting instanced batch: the batch is drawn again from its list with its
## resting members read where they're written down, none of them made, and what it draws of them is
## what it drew when they were nodes.
func test_a_resting_instanced_batch_is_drawn_again_from_its_rows() -> void:
	var b := _building("doctor", "doctor_rows_drawn")
	b.position = Vector3(40, 0, 0)
	await physics_frames(3)
	await b.warm_analysis()
	await physics_frames(2)
	var built := {}  # instanced batch -> its instances as built, every member a node
	for k: Array in b._batch_inst:
		built[k] = (b._batches[k] as MultiMeshInstance3D).multimesh.buffer
	_rest(b)
	var key := _resting_batch(b, true)
	if not check(not key.is_empty(), "an instanced batch with members at rest"):
		b.free()
		return
	var list: Array = b._batch_members[key]
	var row := -1
	for e: Variant in list:
		if e is int:
			row = e
	StructureSleep.piece_wakes = 0
	var m := b.get_member(b.sleep.rows.ids[row])
	var asleep := b.sleep.asleep_n()
	var its := PackedFloat32Array()
	b._board_rows(m, its, PackedFloat32Array(), [Vector3.INF, -Vector3.INF])
	var remakes := Structure.batch_remakes
	b.unbatch(m)
	await physics_frames(2)
	check_eq(b.sleep.asleep_n(), asleep, "nobody else is made to draw the batch without it")
	check_eq(StructureSleep.piece_wakes, 0, "nor its piece")
	check_eq(Structure.batch_remakes - remakes, 1, "the batch is drawn again from its list")
	var was := _sorted_rows(built[key])
	for r: Array in _sorted_rows(its):
		was.erase(r)
	var now := _sorted_rows((b._batches[key] as MultiMeshInstance3D).multimesh.buffer)
	check_eq(now.size(), was.size(), "its instances fewer by the board's own (%d)" % (its.size() / 20))
	check(now == was, "every other board drawn as it was when it was a node, read from its row")
	# The next one out is taken out in place, its neighbours still rows.
	row = -1
	for e: Variant in b._batch_members[key]:
		if e is int:
			row = e
	var m2 := b.get_member(b.sleep.rows.ids[row])
	asleep = b.sleep.asleep_n()
	var its2 := PackedFloat32Array()
	b._board_rows(m2, its2, PackedFloat32Array(), [Vector3.INF, -Vector3.INF])
	var edits := Structure.batch_edits
	b.unbatch(m2)
	await physics_frames(2)
	for r: Array in _sorted_rows(its2):
		was.erase(r)
	now = _sorted_rows((b._batches[key] as MultiMeshInstance3D).multimesh.buffer)
	check(b.sleep.asleep_n() == asleep and Structure.batch_remakes - remakes == 1 and Structure.batch_edits - edits == 1,
			"the next board out is taken out where it is, nobody made, nothing drawn again whole")
	check(now == was, "and the rest are as they were")
	b.free()


## (#2209) A board out of a resting merged batch (posts, stone, framing: not boards drawn as instances):
## its stretch of the batch's vertices is collapsed where it is, in the shadow's too, the mesh not made
## again and none of the piece's other members made.
func test_a_board_out_of_a_resting_merged_batch_collapses_where_it_is() -> void:
	var b := _building("doctor", "doctor_collapse")
	b.position = Vector3(40, 0, 0)
	await physics_frames(3)
	await b.warm_analysis()
	await physics_frames(2)
	_rest(b)
	var key := _resting_batch(b, false)
	if not check(not key.is_empty(), "a merged batch with members at rest"):
		b.free()
		return
	var mesh := (b._batches[key] as MeshInstance3D).mesh as ArrayMesh
	var n := mesh.surface_get_array_len(0)
	var list: Array = b._batch_members[key]
	var rows: Array = list.filter(func(e: Variant) -> bool: return e is int)
	StructureSleep.piece_wakes = 0
	var remakes := Structure.batch_remakes
	var edits := Structure.batch_edits
	var span: Variant = b._shadow_ranges.get(key)
	var taken: Array = []  # [first vertex, how many] of each board out
	for row: int in [rows[0], rows[-1]]:
		var m := b.get_member(b.sleep.rows.ids[row])
		var asleep := b.sleep.asleep_n()
		b.unbatch(m)
		await physics_frames(2)
		check_eq(b.sleep.asleep_n(), asleep, "%s out: nobody else is made" % m.member_id)
		var at: Array = b._merged_at.get(key, [[], PackedInt32Array()])
		var gone := 0
		for j in (at[0] as Array).size():
			if at[0][j] == &"":
				gone += 1
		check_eq(gone, taken.size() + 1, "its stretch of the mesh is marked collapsed")
		check((m.get_child(0) as MeshInstance3D).visible, "it's drawn on its own")
		taken.append(m)
	check_eq(StructureSleep.piece_wakes, 0, "the piece's members aren't made to merge it again")
	check_eq(Structure.batch_remakes - remakes, 0, "the batch isn't drawn again from its list")
	check_eq(Structure.batch_edits - edits, 2, "each board is taken out where it is")
	check(is_same((b._batches[key] as MeshInstance3D).mesh, mesh) and mesh.surface_get_array_len(0) == n,
			"the mesh is the same one, as long as it was")
	if DisplayServer.get_name() != "headless":
		# (Only a real renderer keeps a changed stretch: read back, the boards' vertices are one point.)
		var at: Array = b._merged_at[key]
		var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var sv: PackedVector3Array = (b._shadow.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var zeroed := 0
		var kept := 0
		var shadow_zeroed := 0
		for j in (at[0] as Array).size():
			for k in range(at[1][j], at[1][j + 1]):
				if at[0][j] == &"":
					zeroed += 1 if v[k] == Vector3.ZERO else 0
					shadow_zeroed += 1 if span != null and sv[(span as Vector2i).x + k] == Vector3.ZERO else 0
				else:
					kept += 1 if v[k] != Vector3.ZERO else 0
		print("  read back: %d of the boards' vertices at a point, %d of the shadow's; %d others where they were" % [zeroed, shadow_zeroed, kept])
		check(zeroed > 0 and kept > 0 and shadow_zeroed == zeroed, "the boards' vertices are collapsed, the batch's others not")
	# Drawn again whole (a board added to it), it's the list's members and no more.
	b._dirty_batch(key)
	b._rebuild_dirty_batches()
	await physics_frames(2)
	var again := ((b._batches[key] as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0)
	check(again < n, "drawn again whole it's without them (%d vertices, %d before)" % [again, n])
	b.free()


## (#2209) Light a saloon and put it out: once nothing is hot, wet or burning the fire lets go of every
## member it met, and the ones it never charred rest as rows again. (Its grid gives a slot to
## everything it places, and a member with a slot can't be a row: after the first fire none ever was.)
func test_a_saloon_lit_and_put_out_rests_again() -> void:
	var b := _building("saloon_b", "saloon_b_lit")
	b.position = Vector3(40, 0, 0)
	var fire := FireSystem.new()
	_world.add_child(fire)
	await physics_frames(3)
	await b.warm_analysis()
	await physics_frames(2)
	var board: StructureMember = null
	for m in b.get_members():
		if m.kind == &"board" and fire.flammable(m) and m.size.x > 1.0:
			board = m
			break
	if not check(board != null, "a board of its wall to light"):
		b.free()
		return
	fire.ignite(board)
	for i in 24:
		fire.step(0.25)
	var met := {}  # id -> true: everything the fire gave a slot
	for m: StructureMember in b.members.values():
		if m.fire_slot >= 0:
			met[m.member_id] = true
	check(not fire.burning_members().is_empty(), "it burns (%d members alight)" % fire.burning_members().size())
	check(met.size() > 100, "and the fire has met the building (%d members with a slot)" % met.size())
	# Water on whatever burns till nothing does, then time for it to dry and cool.
	for round in 40:
		var alight := fire.burning_members()
		if alight.is_empty():
			break
		for m in alight:
			fire.douse(m.global_position, 0.8, 80.0)
		fire.step(0.25)
	check(fire.burning_members().is_empty(), "it's put out")
	var steps := 0
	while not fire.active.is_empty() and steps < 20000:
		fire.step(0.5)
		steps += 1
	check(fire.active.is_empty(), "and dries and cools (%d half seconds)" % steps)
	await physics_frames(30)  # (its loads looked at again, what was charred settled)
	await wait_until(func() -> bool: return b._letting_go == 0, 900)
	var held := 0
	var charred := 0
	for m: StructureMember in b.members.values():
		held += 1 if m.fire_slot >= 0 else 0
		charred += 1 if m.char_depth != 0.0 or m.consumed else 0
	check_eq(held, 0, "the fire, cold, holds no member")
	check(charred >= 1, "what burnt is charred still (%d)" % charred)
	_rest(b)
	var stuck := 0
	var rows := 0
	var why := {}
	for id: StringName in met:
		var m: StructureMember = b.members.get(id)
		if m == null:
			rows += 1 if b.sleep.rows.asleep[b.sleep.rows.row_of[id]] == 1 else 0
			continue
		if m.char_depth != 0.0 or m.burn_time != 0.0 or m.broken or m.consumed:
			continue
		var w := MemberRows.why_not(m)
		if w in ["fire", "wet", "not at 20 degrees"]:
			stuck += 1
			why[w] = int(why.get(w, 0)) + 1
	print("  of the %d members the fire met: %d rest as rows again, %d charred or burnt stay nodes" % [met.size(), rows, charred])
	check_eq(stuck, 0, "none it only met is kept a node by the fire (%s)" % [why])
	check(rows > met.size() / 2, "and most of them are rows again (%d of %d)" % [rows, met.size()])
	await wait_until(func() -> bool: return b._letting_go == 0, 900)
	b.free()


# A lamp smashed on saloon B's floor, the fire stepped for `seconds`: [ids alight, ids charred at all,
# members that are nodes after the first tick, FireSystem]. `rest` puts the building to rows first.
func _lamp_in_saloon_b(b: Structure, fire: FireSystem, at: Vector3, seconds: float) -> Array:
	fire.spill(at)
	var t := Time.get_ticks_usec()
	fire.step(0.25)
	_first_tick_ms = (Time.get_ticks_usec() - t) / 1000.0
	var made_first := b.members.size()
	for i in int(seconds / 0.25) - 1:
		fire.step(0.25)
	var alight := {}
	var charred := {}
	for m in fire.burning_members():
		alight[m.member_id] = true
	for m: StructureMember in b.members.values():
		if m.char_depth > 0.0 or m.consumed:
			charred[m.member_id] = true
	return [alight, charred, made_first]


var _first_tick_ms := 0.0


# Where a lamp would land in it: just over a long floor board near its middle.
func _lamp_spot(b: Structure, fire: FireSystem) -> Vector3:
	var mid := b.global_transform * b.bounds().get_center()
	var best := Vector3.INF
	for m in b.get_members():
		if m.kind != &"board" or not fire.flammable(m) or m.size.x < 1.0:
			continue
		var p := m.global_position
		if p.y > b.global_position.y + 0.6:
			continue
		if best == Vector3.INF or Vector2(p.x - mid.x, p.z - mid.z).length() < Vector2(best.x - mid.x, best.z - mid.z).length():
			best = p
	return best + Vector3(0, 0.15, 0)


# Each of a building's lamps: what its rays found ([its numbers, its surfaces' colours]).
static func _light_of(rl: RoomLight, b: FalseFrontBuilding) -> Dictionary:
	var out := {}
	for l: RoomLight.Lamp in rl._lamps.values():
		if l.room != b or not l.shines:
			continue
		var numbers: Array = [l.flux, l.rho]
		var colours: Array = []
		for h: Dictionary in l.hits:
			numbers.append_array([h.pos.x, h.pos.y, h.pos.z, h.gain])
			colours.append_array([h.sound, h.colour, h.char])
		for s: Array in l.seen:
			numbers.append(s[1])
			colours.append(s[2])
		out[l.node] = [numbers, colours]
	for z: RoomLight.Zone in (rl._rooms[b] as RoomLight.Room).zones:
		out[z.probe.name] = [[z.night, z.lamp_flux, z.rho, z.enclosure], []]
	return out


func _light_settled(rl: RoomLight) -> void:
	var least := int(ceil((RoomLight.tune().refresh_seconds + 0.05) * 60.0))
	for i in 600:
		await physics_frames(1)
		await process_frames(1)
		if not rl.busy() and i > least:
			break


static func _same_light(a: Array, b: Array) -> bool:
	if a[1] != b[1] or (a[0] as Array).size() != (b[0] as Array).size():
		return false
	for i in (a[0] as Array).size():
		if absf(float(a[0][i]) - float(b[0][i])) > 0.0001 * maxf(absf(float(a[0][i])), 1.0):
			return false
	return true


## #2262: every resting board's material and wood read from its row are its member's; a room's light worked
## out off the rows is the whole building's (its colours the same; its distances but for the last digits: a
## ray's hit on a cell isn't quite its hit on the board) and makes none of its members; and a lamp still hears of a board it saw at rest breaking or
## charring.
func test_the_light_reads_a_resting_buildings_boards() -> void:
	var was_real: bool = Settings.real_look
	var was_light: bool = Settings.room_light
	Settings.real_look = true
	Settings.room_light = true
	for spec: String in ["saloon_b", "undertaker"]:
		var b := _building(spec, spec + "_light")
		await physics_frames(3)
		await b.warm_analysis()
		# Lamps of its own, hung in the air (its furnishing's may shift where they stand, and are put out).
		for n: Node in get_tree().get_nodes_in_group(&"oil_lamps"):
			(n as OilLamp).set_lit(false)
		var lamps: Array[OilLamp] = []
		for at: Vector3 in [Vector3(0.3, 2.0, 0.25), Vector3(0.7, 1.6, 0.5), Vector3(0.4, 2.2, 0.8), Vector3(0.15, 1.2, 0.6), Vector3(0.85, 2.4, 0.15)]:
			var lamp := OilLamp.new()
			lamp.casts_shadows = false
			b.add_child(lamp)
			lamp.position = Vector3(at.x * b.width, b.floor_top + at.y, at.z * b.depth)
			lamp.set_lit(true)
			lamps.append(lamp)
		var rl := RoomLight.new()
		_world.add_child(rl)
		await _light_settled(rl)
		var whole := _light_of(rl, b)
		check(whole.size() > lamps.size(), "%s: its lamps' light worked out (%d)" % [spec, whole.size()])
		var drawn := {}
		for m in b.get_members():
			drawn[m.member_id] = [m.drawn_material(), m.drawn_wood(), RoomLight.drawn_albedo(m, Vector3.UP), RoomLight.surface_colour(m)]
		var asleep := _rest(b)
		var rows := b.sleep.rows
		var wrong := 0
		for row in rows.size():
			if rows.asleep[row] == 0:
				continue
			var was: Array = drawn[rows.ids[row]]
			var hit := {"rows": rows, "row": row, "normal": Vector3.UP}
			if not is_same(rows.drawn_material_of(row), was[0]) or rows.drawn_wood_of(row) != was[1] \
					or RoomLight.hit_albedo(hit) != was[2] or RoomLight.hit_colour(hit) != was[3]:
				wrong += 1
		check(wrong == 0 and asleep > 1000, "%s: every resting board's row says its member's material, wood and colour (%d wrong of %d)" % [spec, wrong, asleep])
		var single := StructureSleep.single_wakes
		var looks := StructureSleep.looks
		# (What the lamps saw as nodes has rested: they hold it by its id.)
		var rested := 0
		for l: RoomLight.Lamp in rl._lamps.values():
			for id: StringName in l.touches:
				rested += 1 if b.sleep.rows.resting(id) >= 0 else 0
		check(rested > 0, "%s: boards its lamps' rays met rest too, the light holding none of them (%d)" % [spec, rested])
		rl.redo()
		await _light_settled(rl)
		check(StructureSleep.looks - looks > 0, "%s: the light read its rows (%d)" % [spec, StructureSleep.looks - looks])
		# (A window's ray to the floor under it goes on past what stands there, and that board is made for it.)
		var past := StructureSleep.single_wakes - single
		check(past <= rl.openings_of(b).size() * 4 and asleep - b.sleep.asleep_n() == past, "%s: only what its windows look past was made (%d)" % [spec, past])
		single = StructureSleep.single_wakes
		await physics_frames(1)
		for l: RoomLight.Lamp in rl._lamps.values():
			if l.shines and l.room == b:
				rl._cast(l.node, l)
		check_eq(StructureSleep.single_wakes, single, "%s: every lamp cast again makes none" % spec)
		var resting := _light_of(rl, b)
		var bad := 0
		for k: Variant in whole:
			if not resting.has(k) or not _same_light(whole[k], resting[k]):
				bad += 1
				if bad < 4:
					print("    %s %s: whole %s, resting %s" % [spec, k, whole[k], resting.get(k)])
		check(bad == 0 and resting.size() == whole.size(), "%s: the light is the whole building's (%d differ of %d)" % [spec, bad, whole.size()])
		# A resting board a lamp saw made a node and charred, then broken.
		var lamp: RoomLight.Lamp = null
		var hit := {}
		for l: RoomLight.Lamp in rl._lamps.values():
			for h: Dictionary in l.hits:
				if l.room == b and l.shines and not (h.met as Array).is_empty() and b.sleep.rows.resting(h.met[2]) >= 0:
					lamp = l
					hit = h
		if check(lamp != null, "%s: a lamp's bounce off a resting board" % spec):
			check_eq(RoomLight.met_char(hit.met), 0.0, "at rest it's sound")
			var m := b.get_member(hit.met[2])
			b.show_fire(m, 1.0, 0.0)
			check(is_equal_approx(RoomLight.met_char(hit.met), 1.0), "made a node and charred, the lamp's hold on it says so (%.2f)" % RoomLight.met_char(hit.met))
			var hits := lamp.hits.duplicate()
			rl._on_member_broken(m.member_id)
			rl._recast_broken()
			check(lamp.dirty and hits.size() > 0, "%s: a board it saw at rest breaks: the lamp looks again" % spec)
		await wait_until(func() -> bool: return b._letting_go == 0, 900)
		rl.free()
		b.free()
		await physics_frames(3)
	Settings.room_light = was_light
	Settings.real_look = was_real


func test_a_lamp_lit_in_a_resting_saloon_wakes_no_far_building() -> void:
	var far := _building("barber", "barber_far")
	far.position = Vector3(-20, 0, 0)
	await physics_frames(3)
	await far.warm_analysis()
	var b := _building("saloon_b", "saloon_b_lamp")
	b.position = Vector3(40, 0, 0)
	await physics_frames(3)
	await b.warm_analysis()
	await physics_frames(2)
	# (The fire after the buildings' first look at their loads: a settle asked of one with a fire in the
	# world waits in the fire's queue, which runs on the fire's tick, and this test steps the fire itself.)
	var fire := FireSystem.new()
	_world.add_child(fire)
	var at := _lamp_spot(b, fire)
	if not check(at != Vector3.INF, "a floor board for the lamp to land on"):
		b.free()
		far.free()
		fire.free()
		return
	var all := b.member_count()
	var resting := _rest(b)
	var far_resting := _rest(far)
	var far_nodes := far.members.size()
	check(resting > all / 2 and far_resting > 1000, "both at rest (%d of the saloon's %d, %d of the barber's)" % [resting, all, far_resting])
	var nodes_before := b.members.size()
	var wholes := StructureSleep.whole_wakes.size()
	var got := await _lamp_in_saloon_b(b, fire, at, 30.0)
	var rest_ms := _first_tick_ms
	var alight: Dictionary = got[0]
	var charred: Dictionary = got[1]
	check_eq(StructureSleep.whole_wakes.size(), wholes, "no building is made whole for it")
	check_eq(far.sleep.asleep_n(), far_resting, "the barber's across the way rests as it did")
	check_eq(far.members.size(), far_nodes, "with not a member of it made")
	var made_first := int(got[2]) - nodes_before
	check(made_first > 0 and made_first < all / 8, "the lamp's first tick makes only what's round it (%d of %d)" % [made_first, all])
	check(not alight.is_empty(), "and the saloon burns (%d alight, %d charred, %d of its %d members nodes after 30 s)" % [alight.size(), charred.size(), b.members.size(), all])
	print("  a lamp in the resting saloon: %d of its %d members made on the first tick (%.1f ms, the fire's whole tick), %d nodes after 30 s; %d alight, %d charred; the barber's %d rows untouched" % [made_first, all, _first_tick_ms, b.members.size(), alight.size(), charred.size(), far_resting])
	var slots := 0
	for m: StructureMember in far.members.values():
		slots += 1 if m.fire_slot >= 0 else 0
	check_eq(slots, 0, "the fire holds none of the barber's")
	await wait_until(func() -> bool: return b._letting_go == 0, 900)
	fire.free()
	b.free()
	far.free()
	await physics_frames(3)
	# The same lamp in the same saloon, whole: the same boards alight and charred.
	var w := _building("saloon_b", "saloon_b_lamp")
	w.position = Vector3(40, 0, 0)
	var fire2 := FireSystem.new()
	_world.add_child(fire2)
	await physics_frames(3)
	await w.warm_analysis()
	await physics_frames(2)
	var whole := await _lamp_in_saloon_b(w, fire2, at, 30.0)
	print("  the lamp's first tick: %.1f ms in the saloon at rest, %.1f ms in it whole" % [rest_ms, _first_tick_ms])
	var only_rest := 0
	var only_whole := 0
	for id: StringName in alight:
		only_rest += 0 if (whole[0] as Dictionary).has(id) else 1
	for id: StringName in whole[0]:
		only_whole += 0 if alight.has(id) else 1
	check_eq(only_rest + only_whole, 0, "the same members are alight as in the saloon whole (%d there; %d only at rest, %d only whole)" % [(whole[0] as Dictionary).size(), only_rest, only_whole])
	var char_diff := 0
	for id: StringName in charred:
		char_diff += 0 if (whole[1] as Dictionary).has(id) else 1
	for id: StringName in whole[1]:
		char_diff += 0 if charred.has(id) else 1
	check_eq(char_diff, 0, "and the same ones charred (%d there)" % (whole[1] as Dictionary).size())
	await wait_until(func() -> bool: return w._letting_go == 0, 900)
	fire2.free()
	w.free()


func test_smoke_over_a_resting_building_is_drawn_from_its_rows() -> void:
	if not SmokeField.available():
		print("    (no native plugin: nothing to test)")
		return
	var b := _building("barber", "barber_smoke")
	await physics_frames(3)
	await b.warm_analysis()
	await physics_frames(2)
	var fire := FireSystem.new()
	_world.add_child(fire)
	# Whole: the fire's grid has every member, and the field draws them from it.
	fire._rebuild_grid()
	var whole_box := fire._box_of(b)
	var over_whole := SmokeField.around(fire, whole_box, b)
	await wait_until(func() -> bool: return over_whole._ready_cells, 600)
	var solid := over_whole._solid.duplicate()
	var filled := solid.count(1)
	over_whole.free()
	fire._go_cold()
	fire._building_box.clear()
	# At rest: the same box and the same cells solid, from the table, with nobody made.
	var resting := _rest(b)
	var nodes := b.members.size()
	check(resting > 1500, "the barber's rests (%d rows)" % resting)
	check_eq(fire._box_of(b), whole_box, "its box read from the rows is the box its members gave")
	fire._rebuild_grid()  # (as in a fire: what's whole, its furniture, is in the grid; the barber's own rows aren't)
	check_eq(b.members.size(), nodes, "the fire's grid, nothing hot near, makes none of it")
	var over_rows := SmokeField.around(fire, fire._box_of(b), b)
	await wait_until(func() -> bool: return over_rows._ready_cells, 600)
	check(filled > 500, "the walls fill cells (%d of %d)" % [filled, solid.size()])
	check(over_rows._solid == solid, "the same cells are solid to the smoke (%d against %d)" % [over_rows._solid.count(1), filled])
	check_eq(b.members.size(), nodes, "and not a member was made for it")
	check_eq(b.sleep.asleep_n(), resting, "every row rests still")
	over_rows.free()
	fire.free()
	b.free()


# What a save keeps of it, but for where its rubble lies (a piece still rocking lies a hair differently
# load to load, whole or resting): which members each piece is of.
static func _saved(st: Structure) -> Dictionary:
	var d := st.to_dict()
	var lists: Array = []
	for p: Dictionary in d.rubble:
		lists.append(p.members)
	lists.sort()
	d.rubble = lists
	return d


func test_a_save_across_a_rest() -> void:
	var b := _building("barber")
	await physics_frames(3)
	# Something done to it: a stud broken, a board holed.
	var studs := b.members_of_kind(&"stud")
	var boards := b.members_of_kind(&"board")
	if not check(studs.size() > 4 and boards.size() > 4, "it has studs and siding"):
		b.free()
		return
	b.break_member(studs[3], Vector3(0, 0, 1))
	var board := boards[5]
	board.add_hole(Vector3(0, 0, -board.size.z), Vector3(0, 0, board.size.z), 0.006)
	b.member_damaged(board)
	b.settle()
	await physics_frames(90)
	var whole := _saved(b)
	check(not Structure.untouched(whole), "it has something to save")
	await wait_until(func() -> bool: return b.quiet(), 600)
	var asleep := _rest(b)
	check(asleep > 0, "it rests with its damage (%d rows)" % asleep)
	check(b.maybe_changed(), "resting, a save still sees it changed")
	StructureSleep.whole_wakes.clear()
	var resting := _saved(b)
	check_eq(JSON.stringify(resting), JSON.stringify(whole), "and saves the same as it did whole")
	check_eq(StructureSleep.whole_wakes.size(), 0, "without being made whole for it")
	# Put back on the building as authored: on one whole and on one resting, the same building comes of it.
	await physics_frames(3)
	var text := JSON.stringify(b.to_dict())
	b.free()
	var c := _building("barber", "barber_tm")
	await physics_frames(3)
	var missed := c.from_dict(JSON.parse_string(text))
	await physics_frames(5)
	var loaded_whole := JSON.stringify(_saved(c))
	check_eq(missed, 0, "a save loads onto the building whole")
	c.free()
	await physics_frames(3)
	var d := _building("barber", "barber_tm")
	await physics_frames(3)
	var rows := _rest(d)
	StructureSleep.whole_wakes.clear()
	missed = d.from_dict(JSON.parse_string(text))
	await physics_frames(5)
	check_eq(missed, 0, "loaded onto the resting building, it finds every member it names")
	print("  the load made %d of its %d rows (with no analysis yet, its settle is of every member)" % [rows - d.sleep.asleep_n(), rows])
	check_eq(JSON.stringify(_saved(d)), loaded_whole, "and it's the same building as the save loaded onto it whole")
	d.get_members()
	check_eq(JSON.stringify(_saved(d)), loaded_whole, "made whole again too")
	d.free()


func test_furniture_stairs_and_doors_stand_through_a_rest() -> void:
	var b := _building("saloon_b")
	await physics_frames(20)
	var props: Array[KitProp] = []
	for n: Node in get_tree().get_nodes_in_group(&"structures"):
		if n is KitProp and b.is_ancestor_of(n):
			props.append(n as KitProp)
	var loose_before := props.filter(func(p: KitProp) -> bool: return p.loose).size()
	var ramps := b.ramps.size()
	var leaves := Doors.leaves_of(b)
	var n := b.member_count()
	var asleep := _rest(b)
	print("  saloon B: %d members, %d rows; %d kit props, %d stair ramps, %d door leaves" % [n, asleep, props.size(), ramps, leaves.size()])
	check(asleep > n * 0.7, "most of saloon B rests (%d of %d)" % [asleep, n])
	await physics_frames(90)
	check_eq(props.filter(func(p: KitProp) -> bool: return is_instance_valid(p) and p.loose).size(), loose_before, "no kit prop went loose")
	check_eq(b.ramps.size(), ramps, "every stair keeps its ramp")
	check_eq(Doors.leaves_of(b).size(), leaves.size(), "every door leaf is found on the resting building")
	check(not leaves.any(func(l: DoorLeaf) -> bool: return l.broken()), "and none reads as broken")
	b.get_members()
	await physics_frames(60)
	check_eq(props.filter(func(p: KitProp) -> bool: return is_instance_valid(p) and p.loose).size(), loose_before, "nor after it's whole again")
	check_eq(b.ramps.size(), ramps, "the ramps too")
	b.free()


# A kit prop's batch meshes by their key's material, its dress's and its shadow's, as they stand.
static func _prop_meshes(p: KitProp) -> Dictionary:
	var out := {}
	for key: Array in p._batches:
		out[key[0]] = (p._batches[key] as MeshInstance3D).mesh
	for mat: Variant in p._dress:
		out[["dress", mat]] = (p._dress[mat] as MeshInstance3D).mesh
	if p._shadow != null and is_instance_valid(p._shadow):
		out["shadow"] = p._shadow.mesh
	return out


## Every card table's batch is the same vertices as the next one's (#2209: the planned town's kit props
## held 321 MB of batch, shadow and dress meshes, 96 MB of them distinct): two of a kind draw one mesh
## (`Structure.shared_mesh`), its dress's too, a different kind its own, and a hole in one table leaves the
## other's meshes as they were: the holed one's is made again, and a mesh changed in place is copied first
## (`_own_mesh`).
func test_two_of_a_kind_draw_one_mesh_and_a_hole_in_one_leaves_the_other() -> void:
	var made := Structure.shared_made
	var props: Array[KitProp] = []
	for i in 3:
		var p := PropKit.spawn(&"card_table" if i < 2 else &"chair")
		p.position = Vector3(2.0 * i, 0.02, 30.0)
		_the_world().add_child(p)
		props.append(p)
	await physics_frames(KitProp.SETTLE_FRAMES + 40)
	var a := _prop_meshes(props[0])
	var b := _prop_meshes(props[1])
	var t := _prop_meshes(props[2])
	print("  two card tables and a chair: %d meshes a table, %d the chair's; %d distinct made" % [a.size(), t.size(), Structure.shared_made - made])
	check(a.size() >= 3 and a.size() == b.size(), "each table has its batch, its dress and its shadow (%d, %d)" % [a.size(), b.size()])
	check(a.keys().any(func(k: Variant) -> bool: return k is Array), "a table's dress is one of them")
	for k: Variant in a:
		check(b.has(k) and is_same(a[k], b[k]), "the two tables draw one mesh for %s" % [k])
	check(not t.values().any(func(m: Variant) -> bool: return a.values().any(func(n: Variant) -> bool: return is_same(m, n))),
			"the chair's meshes are its own")
	var was := {}
	for k: Variant in b:
		was[k] = [(b[k] as Mesh).get_rid(), var_to_bytes((b[k] as Mesh).surface_get_arrays(0))]
	# A hole in a board of the first table: its batch is drawn again without it.
	var seat: StructureMember = props[0].get_members().filter(func(m: StructureMember) -> bool: return props[0]._batched.has(m))[0]
	props[0].member_damaged(seat)
	await physics_frames(40)
	var a2 := _prop_meshes(props[0])
	var b2 := _prop_meshes(props[1])
	var same := true
	for k: Variant in was:
		same = same and b2.has(k) and (b2[k] as Mesh).get_rid() == was[k][0] and var_to_bytes((b2[k] as Mesh).surface_get_arrays(0)) == was[k][1]
	check(same, "the other table's meshes are the ones they were, vertex for vertex")
	check(a2.keys().any(func(k: Variant) -> bool: return not b2.has(k) or not is_same(a2[k], b2[k])), "the holed table's batch is its own now")
	# Changed in place (a board's stretch collapsed): copied first.
	var node := props[1]._batches.values()[0] as MeshInstance3D
	var shared := node.mesh
	var own := Structure._own_mesh(node)
	check(not is_same(own, shared) and is_same(node.mesh, own), "a shared mesh is copied before it's changed in place")
	check_eq(var_to_bytes(own.surface_get_arrays(0)), var_to_bytes(shared.surface_get_arrays(0)), "the copy holds the same vertices")
	check(is_same(Structure._own_mesh(node), own), "and its own is changed where it is")
	for p in props:
		p.free()


# Each drawn member's own mesh and its dress layers' (by its name in the prop, the layers by their place).
static func _member_meshes(p: KitProp) -> Dictionary:
	var out := {}
	for m: StructureMember in p.get_members():
		if not (m.get_meta(&"kit", {}) as Dictionary).has("draw"):
			continue
		var name := String(m.member_id).get_slice("/", 1)
		out[name] = m.drawn_mesh()
		if not m.at_rest_as_row():
			var at := 0
			for c in m.drawn_node().get_children():
				if c is MeshInstance3D and String(c.name).begins_with("Dress"):
					out[[name, at]] = (c as MeshInstance3D).mesh
					at += 1
	return out


## A drawn member's own mesh (a stave, a turned leg, a model's part) is the same vertices in the next prop
## of its kind and often in the next member (#2209: the valley's 757 kit props held 5,800 such meshes and
## dress layers, 114 MB of arrays, 62 MB of them distinct): two barrels hold one mesh a drawn member and one
## a dress layer between them (`Structure.shared_as_made`), fewer meshes than members, a keg its own; a
## stave hit in one barrel leaves the other's as they were, and one changed in place is copied first.
func test_two_of_a_kind_hold_one_mesh_a_drawn_member() -> void:
	var found := Structure.shared_found
	var props: Array[KitProp] = []
	for i in 3:
		var p := PropKit.spawn(&"barrel" if i < 2 else &"beer_keg")
		p.position = Vector3(2.0 * i, 0.02, 34.0)
		_the_world().add_child(p)
		props.append(p)
	await physics_frames(KitProp.SETTLE_FRAMES + 40)
	var a := _member_meshes(props[0])
	var b := _member_meshes(props[1])
	var k := _member_meshes(props[2])
	var distinct := {}
	for key: Variant in a:
		distinct[a[key]] = true
	print("  two barrels and a keg: %d drawn meshes and dress layers a barrel, %d distinct; %d found already made" % [
			a.size(), distinct.size(), Structure.shared_found - found])
	check(a.size() >= 8 and a.size() == b.size(), "each barrel has its drawn members and their dress (%d, %d)" % [a.size(), b.size()])
	check(a.keys().any(func(key: Variant) -> bool: return key is Array), "a dress layer is among them")
	for key: Variant in a:
		check(b.has(key) and is_same(a[key], b[key]), "the two barrels hold one mesh for %s" % [key])
	check(distinct.size() < a.size(), "and a barrel's staves are one mesh where they're the same (%d of %d)" % [distinct.size(), a.size()])
	check(not distinct.keys().any(func(m: Variant) -> bool: return k.values().any(func(n: Variant) -> bool: return is_same(m, n))),
			"the keg's meshes are its own")
	var was := {}
	for key: Variant in b:
		was[key] = [(b[key] as Mesh).get_rid(), var_to_bytes((b[key] as Mesh).surface_get_arrays(0))]
	# A stave of the first barrel hit: drawn on its own, the other barrel's meshes untouched.
	var stave: StructureMember = props[0].get_members().filter(func(m: StructureMember) -> bool:
			return (m.get_meta(&"kit", {}) as Dictionary).has("draw") and props[0]._batched.has(m))[0]
	props[0].member_damaged(stave)
	await physics_frames(40)
	var b2 := _member_meshes(props[1])
	var same := true
	for key: Variant in was:
		same = same and b2.has(key) and (b2[key] as Mesh).get_rid() == was[key][0] \
				and var_to_bytes((b2[key] as Mesh).surface_get_arrays(0)) == was[key][1]
	check(same, "the other barrel's meshes are the ones they were, vertex for vertex")
	# Changed in place: copied first, the others left holding the shared one.
	var node := stave.drawn_node()
	var shared := node.mesh
	var own := Structure._own_mesh(node)
	var kept := MemberMesh.made_arrays(shared)
	check(shared.has_meta(&"packed") or shared.has_meta(&"arrays"), "a shared mesh keeps what it was made of: rubble joins it with no read back (#1783)")
	check_eq(kept[Mesh.ARRAY_VERTEX], shared.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "and it's what's drawn")
	check(not is_same(own, shared) and is_same(node.mesh, own), "a member's shared mesh is copied before it's changed in place")
	check(not own.has_meta(&"packed") and not own.has_meta(&"arrays"), "the copy about to be changed doesn't keep it")
	check_eq(var_to_bytes(own.surface_get_arrays(0)), var_to_bytes(shared.surface_get_arrays(0)), "the copy holds the same vertices")
	for p in props:
		p.free()


## The keeper gathers a resting building's pins a slice a tick and keeps only that building's
## (`pins_some` with `only`, the glass among its nodes, then `pins_tail`): the same members of it as
## the town's pins found at once (`pins_of`), which is what the pass asks about.
func test_the_keepers_pins_are_the_buildings_own_of_the_towns() -> void:
	var b := _building("saloon_b")
	var far := _building("barber", "PinsBarber")
	far.position = Vector3(60, 0, 0)
	await physics_frames(20)
	var all := StructureSleep.pins_of(b)
	var want := {}
	for m: Variant in all:
		if m is Node and (m as Node).get_parent() == b:
			want[m] = true
	var nodes := StructureSleep.pin_nodes(get_tree())
	var got := {}
	var at := 0
	var calls := 0
	while at < nodes.size():
		at = StructureSleep.pins_some(nodes, at, got, WorkBudget.new(0.0, 0), b)
		calls += 1
	StructureSleep.pins_tail(b, got)
	print("  saloon B's pins: %d of the %d the town's nodes hold, gathered in %d slices of %d nodes" % [got.size(), all.size(), calls, nodes.size()])
	check(want.size() > 20, "saloon B has members held by the node (%d)" % want.size())
	check(calls > 4, "gathered in slices (%d)" % calls)
	check_eq(got.size(), want.size(), "as many as the town's pins have of it")
	check(want.keys().all(func(m: Variant) -> bool: return got.has(m)), "and the same ones")
	check(got.keys().all(func(m: Variant) -> bool: return (m as Node).get_parent() == b), "none of another building's")
	far.free()
	b.free()


# What a stick does to it: the members broken, in order, and the pieces that lie.
func _stick(b: Structure, at: Vector3) -> Array:
	Blast.detonate(_world, at, 0.2)
	await physics_frames(240)
	var broken: Array[String] = []
	for m in b.get_members():
		if m.broken:
			broken.append(String(m.member_id))
	# The pieces: each cut board's ends are members of their own (`<id>_0`, `_1`), so the broken list
	# names them; and which members lie as rubble. (How the clumps then come apart as they land goes
	# a little differently run to run on a building never rested: not compared.)
	var lying := {}
	for rb in b.rubble:
		if is_instance_valid(rb):
			for id: Variant in rb.get_meta(&"members", []):
				lying[String(id)] = true
	var pieces := lying.keys()
	pieces.sort()
	return [broken, pieces]


func test_the_stick_in_saloon_b_breaks_the_same() -> void:
	var was := World.deterministic
	World.deterministic = true
	seed(7)
	var a := _building("saloon_b")
	await physics_frames(6)
	var at := a.global_transform * (a.bounds().get_center() * Vector3(1, 0, 1) + Vector3(1.5, 0.6, 0.8))
	var first: Array = await _stick(a, at)
	a.free()
	await physics_frames(4)
	seed(7)
	var b := _building("saloon_b")
	await physics_frames(6)
	var asleep := _rest(b)
	b.get_members()  # (rested and made whole again, as a building you walked away from and back to)
	await physics_frames(2)
	var second: Array = await _stick(b, at)
	World.deterministic = was
	print("  the stick broke %d members, %d lying as rubble; after a rest of %d rows, %d and %d" % [(first[0] as Array).size(),
			(first[1] as Array).size(), asleep, (second[0] as Array).size(), (second[1] as Array).size()])
	check((first[0] as Array).size() > 20, "the stick breaks saloon B (%d members)" % (first[0] as Array).size())
	check_eq(second[0], first[0], "the same members break after a rest")
	check_eq(second[1], first[1], "and the same members lie as rubble")
	b.free()
	# And into it while it rests: the blast makes the members in its reach, no more, and breaks the same.
	await physics_frames(4)
	seed(7)
	World.deterministic = true
	var c := _building("saloon_b")
	await physics_frames(6)
	var resting := _rest(c)
	StructureSleep.whole_wakes.clear()
	var reach := c.sleep.wake_within(at, Blast.break_reach(0.2) + 0.5)
	check(reach > 0 and reach < resting, "the stick's reach is part of it (%d of its %d rows)" % [reach, resting])
	check(StructureSleep.whole_wakes.is_empty(), "and making them isn't making it whole")
	var third: Array = await _stick(c, at)
	World.deterministic = was
	print("  into it resting: %d rows in the stick's reach made, %d members broken, %d lying" % [reach, (third[0] as Array).size(), (third[1] as Array).size()])
	check_eq(third[0], first[0], "the same members break in a resting building")
	check_eq(third[1], first[1], "and the same members lie as rubble")
	c.free()


func test_town_memory_rests_the_far_and_wakes_the_near() -> void:
	var was := World.deterministic
	World.deterministic = true
	var tm := TownMemory.new()
	tm.hold_s = 0.2
	add_child(tm)
	var b := _building("barber")
	await physics_frames(3)
	var n := b.member_count()
	var where := b.global_transform * b.bounds().get_center()
	tm.start = where + Vector3(tm.release_m + 30.0, 0, 0)
	tm.add(b)
	check_eq(b.sleep.asleep_n(), 0, "added, it's whole")
	var most := 0
	var last := 0
	var ticks := 0
	for i in 1200:
		await physics_frames(1)
		ticks += 1
		most = maxi(most, b.sleep.asleep_n() - last)
		last = b.sleep.asleep_n()
		if last > n * 0.8 and not b.sleep.sleeping():
			break
	check(last > n * 0.8, "with you far off it rests (%d of %d rows after %d ticks)" % [last, n, ticks])
	check(most <= tm.rest_units + 70, "a slice a tick (%d at most)" % most)
	StructureSleep.whole_wakes.clear()
	tm.start = where + Vector3(b.bounds().size.length() * 0.5 + tm.wake_m - 5.0, 0, 0)
	most = 0
	ticks = 0
	for i in 2400:
		await physics_frames(1)
		ticks += 1
		most = maxi(most, last - b.sleep.asleep_n())
		last = b.sleep.asleep_n()
		if b.sleep.whole():
			break
	check(b.sleep.whole(), "come near, it's whole again (%d ticks)" % ticks)
	check(most <= tm.wake_units + 2, "a slice a tick (%d at most)" % most)
	check_eq(StructureSleep.whole_wakes.size(), 0, "never the whole of it on one frame")
	check_eq(b.get_members().size(), n, "every member there, in order")
	World.deterministic = was
	tm.queue_free()
	b.free()
