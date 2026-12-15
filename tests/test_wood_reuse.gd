extends TestCase
## Wood that cracks, on things other than a door (#1921, WoodFracture's reuse; Sean 2026-12-14): a
## hitching rail and the card table, the same paths any wooden thing brought in later takes (every kit
## prop, or a structure with meta `wood_cracks`). A kick short of breaking it cracks it; a ball square on
## punches a hole (the voxel carve) but one grazing along the grain splits the wood, a furrow and
## splinters; a man falling onto a table cracks its top's boards, a board split its length.

var world: Node3D
var ballistics: Ballistics
var player: Player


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
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	await physics_frames(1)


func after_each() -> void:
	world.queue_free()
	player = null
	await physics_frames(2)


func _rail(at: Vector3) -> StructureMember:
	var r := HitchingRail.new()
	world.add_child(r)
	r.global_position = at
	await physics_frames(3)
	for c in r.get_children():
		if c is StructureMember and String((c as StructureMember).member_id).ends_with("rail"):
			return c
	return null


func _fire(from: Vector3, to: Vector3) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	ballistics.fire(from, (to - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	await physics_frames(6)


func _table(at: Vector3) -> KitProp:
	var table := PropLibrary.spawn(&"card_table") as KitProp
	world.add_child(table)
	table.global_position = at
	await physics_frames(5)
	return table


func _top_boards(t: KitProp) -> Array[StructureMember]:
	var out: Array[StructureMember] = []
	for m in t.get_members():
		if String(m.member_id).contains("/top_"):
			out.append(m)
	return out


## Square on a ball holes the rail (the voxel carve, no crack); grazing along its grain at a low angle
## it splits the wood instead: cracks along the grain, no hole, splinters thrown.
func test_a_square_shot_holes_a_rail_and_a_grazing_one_splits_it() -> void:
	var square := await _rail(Vector3(0, 0, 0))
	var grazed := await _rail(Vector3(6.0, 0, -3.0))  # (off the square ball's line)
	var top := grazed.global_position.y + grazed.size.y * 0.5
	var g := WoodFracture.graze(grazed, Vector3(7.2, top, -3.0), (Vector3(7.2, top, -3.0) - Vector3(4.2, top + 0.5, -3.0)).normalized())
	await _fire(Vector3(1.0, square.global_position.y, 3.0), Vector3(1.0, square.global_position.y, 0.0))
	var chips0 := get_tree().get_nodes_in_group(&"wood_chips").size()
	await _fire(Vector3(4.2, top + 0.5, -3.0), Vector3(7.2, top - 0.005, -3.0))
	var chips := get_tree().get_nodes_in_group(&"wood_chips").size() - chips0
	print("  square: holes %d, cracks %d; grazing (%.0f deg off its face, %.0f off its grain): holes %d, cracks %s, chips %d" % [
			square.holes.size(), (WoodFracture.on(square).get("list", []) as Array).size(), g.x, g.y,
			grazed.holes.size(), WoodFracture.on(grazed).get("list", []).size(), chips])
	check(not square.holes.is_empty() and not WoodFracture.cracked(square), "square on: a hole, no split")
	check(g.x < float(WoodFracture.cfg().get("graze_deg", 20.0)), "the second came in grazing (%.0f deg)" % g.x)
	check(WoodFracture.cracked(grazed) and grazed.holes.is_empty(), "grazing: split along its grain, no neat hole")
	check(chips >= 2, "splinters thrown (%d)" % chips)


## A tabletop's board, grazed along its grain, splits its whole length (a board: thin enough).
func test_a_grazing_shot_splits_a_table_board() -> void:
	var t := await _table(Vector3(0, 0, -2.0))
	var b: StructureMember = null
	for m in _top_boards(t):
		if String(m.member_id).ends_with("top_c"):
			b = m
	var top := b.global_position.y + b.size.y * 0.5
	var c := b.global_position
	await _fire(Vector3(c.x, top + 0.25, c.z + 1.6), Vector3(c.x, top - 0.004, c.z - 0.1))
	print("  the board: %s; split at %s" % [WoodFracture.on(b), WoodFracture.split_at(b)])
	check(WoodFracture.split_at(b) > -INF, "the middle board split its length")
	check(b.holes.is_empty(), "no neat hole")


## Sean: "a person could splinter [the table] if they fell on it". A man limp and thrown down onto the
## card table: its top's boards crack along their grain where he lands (and a board may split), not
## broken whole, splinters about.
func test_a_man_falling_onto_a_table_cracks_its_boards() -> void:
	var t := await _table(Vector3(0, 0, -2.0))
	var man := HumanBody.new()
	world.add_child(man)
	# (Lying along -z, over the top, landing ~3 m/s: from 1.85 m at 3.5 he came down at ~5.6 and, since
	# #1962 breaks it by how hard he lands, smashed it.)
	man.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.0, -1.15))
	await physics_frames(2)
	man.go_limp()
	for rb: Variant in man.parts.values():
		(rb as RigidBody3D).linear_velocity = Vector3(0, -2.5, 0)
	await physics_frames(90)
	var cracked := 0
	var split := 0
	var broken := 0
	for m in t.get_members():
		if m.broken:
			broken += 1
		if WoodFracture.cracked(m):
			cracked += 1
			if WoodFracture.split_at(m) > -INF:
				split += 1
	print("  parts cracked %d (split %d), broken %d" % [cracked, split, broken])
	check(cracked >= 1, "where he landed its wood cracked (%d)" % cracked)
	check(t.to_dict().has("cracks") or t.maybe_changed(), "and it's kept")


## Any wooden thing brought in gets it with nothing of its own: every kit prop's wood, a structure that
## asks; never a building's frame, never iron or glass, and a member can be kept out.
func test_what_takes_it() -> void:
	var t := await _table(Vector3(3, 0, 0))
	var wood := 0
	for m in t.get_members():
		if WoodFracture.takes(m):
			wood += 1
	var rail := await _rail(Vector3(-3, 0, 0))
	var s := Structure.new()
	world.add_child(s)
	var stud := s.add_member("stud", &"stud", &"framing", Vector3(0.038, 2.4, 0.089), Vector3(0, 1.2, 0))
	print("  the card table: %d of %d parts take it" % [wood, t.get_members().size()])
	check(wood >= 5, "a kit prop's wood takes it (%d)" % wood)
	check(WoodFracture.takes(rail), "the rail (meta wood_cracks)")
	check(not WoodFracture.takes(stud), "a building's frame doesn't")
	rail.set_meta(&"wood_cracks", false)
	check(not WoodFracture.takes(rail), "a member kept out")


## A hitching rail kicked short of breaking it cracks along its grain where the boot landed (#1921:
## WoodFracture reused); the kick's still held; a harder one cracks it further; its building keeps them.
func test_a_kicked_rail_cracks() -> void:
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	await physics_frames(10)
	var m := await _rail(Vector3(-1.2, 0.0, -0.75))
	var rail := m.get_parent() as Structure
	check(m != null, "the rail's a member")
	if m == null:
		return
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	var at := Vector3(0.0, m.global_position.y, m.global_position.z)
	var e := 0.5 * 28.0 * 25.0  # (a light kick, 5 m/s: a sound one, 686 J, breaks a rail of 608 J)
	player.shove._on_member(m, at, Vector3.FORWARD, true, 28.0, 5.0, {"move": &"kick"})
	var one := WoodFracture.on(m).duplicate(true)
	player.shove._on_member(m, at, Vector3.FORWARD, true, 28.0, 5.0, {"move": &"kick"})
	var two := WoodFracture.on(m)
	print("  capacity %.0f J against a kick's %.0f J; cracks %s then %s" % [BodyImpacts.capacity(rail, m), e, (one.get("list", []) as Array).size(), (two.get("list", []) as Array).size()])
	check(not m.broken, "short of breaking it, it holds")
	check(WoodFracture.cracked(m), "and cracks along its grain")
	check(float(two.get("dmg", 0.0)) > float(one.get("dmg", 0.0)), "a second kick adds to it")
	check((rail.to_dict().get("cracks", {}) as Dictionary).has(m.member_id), "its structure keeps its cracks")


## Sean, on wood-1921d's film: the card table "changed from a green table top to different coloured wood
## boards". A cracked top board keeps its shape (cut round) and its baize; the boards beside it keep theirs.
func test_a_cracked_table_keeps_its_baize() -> void:
	var t := await _table(Vector3(0, 0, -2.0))
	t.rests = true  # (as the valley's are: at rest, drawn with its neighbours, PropBatch)
	await physics_frames(60)
	print("  resting %s, in a PropBatch %s" % [t.resting, t._prop_batch != null and t._prop_batch.has(t)])
	var b: StructureMember = null
	for m in _top_boards(t):
		if String(m.member_id).ends_with("top_c"):
			b = m
	var felt_before := _felt_drawn(t)
	WoodFracture.blow(b, b.global_position + Vector3.UP * 0.014, Vector3.DOWN, 600.0, 647.0)
	WoodFracture.finish()
	await physics_frames(3)
	var felt_after := _felt_drawn(t)
	var mi := b.drawn_node()
	print("  after: resting %s, joined %s, the board batched %s, its node shown %s" % [t.resting, t._prop_batch != null and t._prop_batch.has(t), b in t._batched, mi.is_visible_in_tree()])
	print("  felt drawn on %d boards before, %d after; the cracked board's mesh %s, its extent %s" % [
			felt_before, felt_after, mi.mesh, mi.mesh.get_aabb().size if mi.mesh else Vector3.ZERO])
	check(WoodFracture.cracked(b), "the board cracked")
	check(felt_after == felt_before and felt_before == 5, "the baize still on every board (%d of %d)" % [felt_after, felt_before])
	check(is_equal_approx(mi.mesh.get_aabb().size.y, b.size.y), "the board still cut round under it, not redrawn as a box (%s)" % [mi.mesh.get_aabb().size])


## How many top boards' baize is drawn: in the prop's dress batch, or on a board drawn on its own.
func _felt_drawn(t: KitProp) -> int:
	var n := 0
	for m in _top_boards(t):
		var mi := m.drawn_node()
		var own := mi.visible and m.is_visible_in_tree()
		var joined := t._prop_batch != null and is_instance_valid(t._prop_batch) and t._prop_batch.has(t)
		var dress_shown := false
		for d: Variant in t._dress.values():
			dress_shown = dress_shown or (is_instance_valid(d) and (d as MeshInstance3D).is_visible_in_tree())
		for c in mi.get_children():
			if c is MeshInstance3D and c.name.begins_with("Dress") and (c as MeshInstance3D).mesh != null:
				if own and (c as MeshInstance3D).visible:
					n += 1
				elif m in t._batched and (joined or dress_shown):
					n += 1
	return n

