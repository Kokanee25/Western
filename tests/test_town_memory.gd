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
	_world.add_child(b)
	return b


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
	# A light's look at it (a room's light reads its wood and keeps hold of it): the member, in no tree,
	# the row still resting; and it's that same object that goes in when the board is made.
	var looked := Structure.look(hit.duplicate()).collider as StructureMember
	check(looked != null and not looked.is_inside_tree() and b.sleep.asleep_n() == asleep, "a look gets the member without making it a node")
	check(is_same(Structure.look(hit.duplicate()).collider, looked), "a second look gets the same one")
	var m := Structure.resolve(hit).collider as StructureMember
	check(m != null and b.sleep.asleep_n() == asleep - 1, "the member it stands for is made, and only that one")
	check(is_same(m, looked) and m.is_inside_tree() and m.get_parent() == b, "and it's the one the look held")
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
		bal.fire(from, dir, 380.0, 0.0162, 0.0115)
		await physics_frames(30)
		check(not m.holes.is_empty() or m.broken, "a ball along the same line holes it")
		check_eq(StructureSleep.whole_wakes.size(), 0, "and the building wasn't made whole for the shot or its settle (%s)" % [StructureSleep.whole_wakes])
		print("  the shot and its settle made %d more members of %d" % [asleep_now - b.sleep.asleep_n(), b.member_count()])
		check(b.maybe_changed(), "a save sees it changed")
		bal.queue_free()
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


# What a prop's own batches draw: each one's vertices (none: its mesh is let go).
func _own_verts(p: KitProp) -> Array:
	var out: Array = []
	for mi: MeshInstance3D in p.batch_nodes():
		var has := mi.mesh != null and mi.mesh.get_surface_count() > 0
		out.append((mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if has else PackedVector3Array())
	return out


# The furthest any vertex of `b` is from `a`'s (INF: not the same meshes).
func _verts_apart(a: Array, b: Array) -> float:
	if a.size() != b.size():
		return INF
	var worst := 0.0
	for i in a.size():
		var va: PackedVector3Array = a[i]
		var vb: PackedVector3Array = b[i]
		if va.size() != vb.size():
			return INF
		for k in va.size():
			worst = maxf(worst, va[k].distance_to(vb[k]))
	return worst


## The duplicates (#2209): furniture at rest is drawn in its PropBatch cell, and far from you its own
## hidden batches (the same vertices again) are let go. Touched, it draws itself at once, from its
## members, the same; come near, it has them back before you can touch it.
func test_far_furniture_lets_its_own_batches_go_and_makes_them_again_the_same() -> void:
	var was := World.deterministic
	World.deterministic = true
	var tm := TownMemory.new()
	tm.hold_s = 0.2
	add_child(tm)
	var b := _building("harlan_cabin")
	var props: Array[KitProp] = []
	for i in 3:
		var p := PropKit.spawn(&"barrel" if i == 2 else &"crate")
		p.position = Vector3(-31.0 - i * 1.5, 0, 5)
		_world.add_child(p)
		props.append(p)
	await physics_frames(KitProp.SETTLE_FRAMES + 3)
	await process_frames(1)
	var pb := _world.get_node_or_null(^"PropBatch") as PropBatch
	check(pb != null and props.all(func(p: KitProp) -> bool: return pb.has(p)), "three props at rest, drawn together")
	if pb == null:
		World.deterministic = was
		tm.queue_free()
		return
	var before: Array = props.map(func(p: KitProp) -> Array: return _own_verts(p))
	var drawn := pb.mesh_count()
	var hidden := func(p: KitProp) -> Array:
		return p.batch_nodes().filter(func(mi: MeshInstance3D) -> bool: return not mi.visible)
	check((hidden.call(props[0]) as Array).size() > 0, "its own batches hidden, their meshes held")
	# Far from you: let go, a few a tick.
	tm.start = Vector3(-31, 0, 5) + Vector3(tm.release_m + 60.0, 0, 0)
	tm.add(b)
	for i in 1200:
		await physics_frames(1)
		if props.all(func(p: KitProp) -> bool: return p.batches_gone()):
			break
	check(props.all(func(p: KitProp) -> bool: return p.batches_gone()), "far off, each lets its own batches go (%d in all)" % pb.let_go_n)
	for p in props:
		check((hidden.call(p) as Array).all(func(mi: MeshInstance3D) -> bool: return mi.mesh == null), "no mesh held under the cell's")
	check_eq(pb.mesh_count(), drawn, "the cell draws them as before")
	# One coming to rest in that cell draws itself and waits: the cell has nothing to be built again from.
	var joined := pb.prop_count()
	var late := PropKit.spawn(&"crate")
	late.position = Vector3(-36.0, 0, 5)
	_world.add_child(late)
	await physics_frames(KitProp.SETTLE_FRAMES + 3)
	await process_frames(1)
	check(pb.has(late) and pb.prop_count() == joined, "a prop come to rest there waits (%d joined, %d before)" % [pb.prop_count(), joined])
	check(late.batch_nodes().any(func(mi: MeshInstance3D) -> bool: return mi.visible and mi.mesh != null), "drawing itself")
	# Moved, one draws itself at once: the same meshes, made from its members.
	props[1].global_position += Vector3(0, 0, 1.0)
	await process_frames(1)
	check(not pb.has(props[1]), "moved, it left")
	check(props[1].batch_nodes().all(func(mi: MeshInstance3D) -> bool: return mi.visible and mi.mesh != null), "its own batches drawn again, on the spot")
	var apart := _verts_apart(before[1], _own_verts(props[1]))
	check(apart < 0.0005, "vertex for vertex what they were (%.6f m apart)" % apart)
	# Shot, one is holed as any other: its own batches drawn, the struck board on its own.
	var m: StructureMember = props[0].get_members()[0]
	var at := m.global_transform.origin
	m.add_hole(at + Vector3(0, 0, 0.3), at - Vector3(0, 0, 0.3), 0.006)
	await process_frames(2)
	check(not pb.has(props[0]), "shot, it left")
	check(props[0].batch_nodes().any(func(mi: MeshInstance3D) -> bool: return mi.visible and mi.mesh != null), "and draws itself")
	check(not props[0]._batched.has(m), "the struck board out of its batch")
	# Come near: the last has its own back, still hidden; the one that waited joins.
	tm.start = Vector3(-34, 0, 5)
	for i in 1200:
		await physics_frames(1)
		if not props[2].batches_gone() and pb._props.has(late):
			break
	await process_frames(1)
	check(not props[2].batches_gone(), "near, the barrel's own batches are made again (%d in all)" % pb.taken_back_n)
	check((hidden.call(props[2]) as Array).all(func(mi: MeshInstance3D) -> bool: return mi.mesh != null), "held, hidden, as before")
	apart = _verts_apart(before[2], _own_verts(props[2]))
	check(apart < 0.0005, "vertex for vertex what they were (%.6f m apart)" % apart)
	check(pb._props.has(late), "and the prop that waited is drawn with it")
	World.deterministic = was
	tm.queue_free()
	b.free()
