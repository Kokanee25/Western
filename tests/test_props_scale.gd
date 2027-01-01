extends TestCase
## Props that scale (docs/briefs/props-scale.md): a member at rest in its structure's batch is its
## body alone (its mesh and shape nodes out of the tree, the shape held on the body), made real as
## built the moment anything touches it; kit props at rest are drawn with their neighbours
## (PropBatch) and leave the moment anything happens to them.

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


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _place(id: StringName, at := Vector3.ZERO) -> KitProp:
	var p := PropKit.spawn(id)
	p.position = at
	world.add_child(p)
	await physics_frames(KitProp.SETTLE_FRAMES + 2)
	await process_frames(1)
	return p


func _batch() -> PropBatch:
	return world.get_node_or_null(^"PropBatch") as PropBatch


func test_a_member_at_rest_is_its_body_alone_and_still_solid() -> void:
	var p: KitProp = await _place(&"crate")
	var resting := p.get_members().filter(func(m: StructureMember) -> bool: return m.resting())
	check(resting.size() == p.member_count(), "every member at rest (%d of %d)" % [resting.size(), p.member_count()])
	var m: StructureMember = resting[0]
	check(m.find_children("*", "MeshInstance3D", false, false).is_empty() and m.find_children("*", "CollisionShape3D", false, false).is_empty(),
			"no mesh or shape node in the tree")
	check_eq(m.get_shape_owners().size(), 1, "its shape on its body")
	check(m.drawn_node() != null and m.drawn_node().mesh != null, "its mesh kept for the batch")
	# A ray at it finds the member itself (what ballistics, blows and footings ask for).
	await physics_frames(1)  # queries in the physics frame (World.space)
	var c := m.global_transform.origin
	var space := world.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(3, 0, 0), c, Layers.WORLD))
	check(not hit.is_empty() and hit.collider is StructureMember and (hit.collider as StructureMember).get_parent() == p, "a ray stops on one of its members")


func test_touched_it_is_made_real_as_built() -> void:
	var p: KitProp = await _place(&"crate")
	var m: StructureMember = p.get_members()[0]
	var size := m.size
	p.unbatch(m)  # what a hole, heat or a break does first
	await process_frames(2)
	check(not m.resting(), "made real")
	check(m.get_child(0) is MeshInstance3D and m.get_child(1) is CollisionShape3D, "its mesh child 0, its shape child 1, as built")
	check_eq(m.get_shape_owners().size(), 1, "one shape: its own node's")
	check((m.get_child(0) as MeshInstance3D).visible, "drawn on its own")
	var cs := m.get_child(1) as CollisionShape3D
	check(cs.shape is BoxShape3D and (cs.shape as BoxShape3D).size.is_equal_approx(size) or cs.shape is ConcavePolygonShape3D, "its shape as it was (or carved)")
	# The others are still at rest.
	check(p.get_members().slice(1).all(func(o: StructureMember) -> bool: return o.resting()), "the rest still at rest")


func test_props_at_rest_are_drawn_together_and_leave_when_touched() -> void:
	var a: KitProp = await _place(&"crate", Vector3(0, 0, 0))
	var b: KitProp = await _place(&"crate", Vector3(1.0, 0, 0))
	var c: KitProp = await _place(&"barrel", Vector3(-1.0, 0, 0))
	await process_frames(1)
	var pb := _batch()
	check(pb != null, "a PropBatch in the world")
	if pb == null:
		return
	check(pb.has(a) and pb.has(b) and pb.has(c), "all three in it")
	var joined := func(mi: MeshInstance3D) -> bool:
		return mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or PropBatch.joins(mi.material_override, mi.mesh)
	check(a.batch_nodes().all(func(mi: MeshInstance3D) -> bool: return not joined.call(mi) or not mi.visible), "its own batches hidden")
	var own := a.batch_nodes().size() + b.batch_nodes().size() + c.batch_nodes().size()
	check(pb.mesh_count() < own, "fewer meshes together (%d) than their own (%d)" % [pb.mesh_count(), own])
	# A ball through one: it draws itself again, the others stay in.
	var m: StructureMember = a.get_members()[0]
	var at := m.global_transform.origin
	m.add_hole(at + Vector3(0, 0, 0.3), at - Vector3(0, 0, 0.3), 0.006)
	await process_frames(2)
	check(not pb.has(a), "the shot one left")
	check(pb.has(b) and pb.has(c), "the others still in")
	check(a.batch_nodes().any(func(mi: MeshInstance3D) -> bool: return mi.visible), "its own batches drawn again")
	# Moved by hand, it leaves too.
	b.global_position += Vector3(0, 0, 2.0)
	await process_frames(1)
	check(not pb.has(b), "a moved one left")
	# Freed, it goes; the last one gone, the cells are gone.
	c.queue_free()
	await process_frames(2)
	check_eq(pb.prop_count(), 0, "a freed one left")
	check_eq(pb.mesh_count(), 0, "nothing left to draw")


func test_a_kicked_prop_leaves_and_its_rubble_draws_itself() -> void:
	var p: KitProp = await _place(&"crate")
	var pb := _batch()
	check(pb != null and pb.has(p), "in")
	var bodies := p.go_loose(Vector3(1.5, 0, 0))
	await physics_frames(2)
	check(pb == null or not pb.has(p), "gone loose, it left")
	var drawn := 0
	for rb in bodies:
		for mi: MeshInstance3D in rb.find_children("*", "MeshInstance3D", false, false):
			if mi.is_visible_in_tree():
				drawn += 1
	check(drawn >= p.member_count() - 2, "its members drawn in their rubble (%d)" % drawn)


# --- Shadows joined whatever the material (#2105) -------------------------------------------------

## A material the cell can't draw a prop's batch with (not one PropBatch.joins), whose shadow is its
## geometry's alone.
func _own_look() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.5); }\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _shadow_cells(pb: PropBatch) -> Array:
	return pb.get_children().filter(func(n: Node) -> bool:
		return n is MeshInstance3D and (n as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY \
				and (n as MeshInstance3D).layers & 1 != 0)


## Its triangles' corners (its index's length; its vertices' if it has none).
static func _flat_count(mesh: Mesh) -> int:
	var n: int = (mesh as ArrayMesh).surface_get_array_index_len(0)
	return n if n > 0 else mesh.surface_get_array_len(0)


func test_a_props_shadow_is_cast_from_its_cell_and_its_own_again_shot_burnt_or_knocked_off() -> void:
	var own := _own_look()
	var props: Array[KitProp] = []
	var expect := 0
	for i in 3:
		var p := PropKit.spawn(&"crate")
		p.position = Vector3(1.2 * i, 0, 0)
		world.add_child(p)
		for mi: MeshInstance3D in p.batch_nodes():
			if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				mi.material_override = own
				expect += _flat_count(mi.mesh)
		props.append(p)
	await physics_frames(KitProp.SETTLE_FRAMES + 2)
	await process_frames(1)
	var pb := _batch()
	check(pb != null and props.all(func(p: KitProp) -> bool: return pb.has(p)), "all three joined")
	if pb == null:
		return
	var mine := props[0].batch_nodes().filter(func(mi: MeshInstance3D) -> bool: return mi.material_override == own)
	check(not mine.is_empty() and mine.all(func(mi: MeshInstance3D) -> bool:
		return mi.visible and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "its own batch drawn, not casting")
	var cells := _shadow_cells(pb)
	check_eq(cells.size(), 1, "one shadow mesh for the three")
	if cells.size() == 1:
		check_eq(_flat_count((cells[0] as MeshInstance3D).mesh), expect, "every triangle of theirs in it")
		check((cells[0] as MeshInstance3D).material_override == null, "culled as their material is (back faces)")
	var casts := func(p: KitProp) -> bool:
		return p.batch_nodes().all(func(mi: MeshInstance3D) -> bool:
			return mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# Shot: it leaves and casts its own shadow again.
	var m := props[0].get_members()[0]
	var at := m.global_transform.origin
	m.add_hole(at + Vector3(0, 0, 0.3), at - Vector3(0, 0, 0.3), 0.006)
	await process_frames(2)
	check(not pb.has(props[0]) and casts.call(props[0]), "shot, it casts its own")
	# Burnt.
	props[1].show_fire(props[1].get_members()[0], 0.5, 0.3)
	await process_frames(2)
	check(not pb.has(props[1]) and casts.call(props[1]), "burnt, it casts its own")
	# Knocked off: its pieces cast as they fly.
	var bodies := props[2].go_loose(Vector3(1.5, 0, 0))
	await physics_frames(2)
	check(not pb.has(props[2]), "knocked off, it left")
	var dark := 0
	for rb in bodies:
		for mi: MeshInstance3D in rb.find_children("*", "MeshInstance3D", true, false):
			if mi.is_visible_in_tree() and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				dark += 1
	check_eq(dark, 0, "none of its pieces without a shadow")
	check_eq(pb.mesh_count(), 0, "the last gone, nothing left to draw")


func test_loose_and_glass_props_join_at_rest_and_draw_as_before_when_they_leave() -> void:
	var cup := PropKit.make(&"tin_cup") as LooseProp
	world.add_child(cup)
	cup.global_position = Vector3(0, 0, 0)
	var bottle := PropKit.make(&"whiskey_bottle") as GlassProp
	world.add_child(bottle)
	bottle.global_position = Vector3(0.6, 0, 0)
	var before := {}
	for p: GlassProp in [cup, bottle]:
		for mi: MeshInstance3D in p.batch_nodes():
			before[mi] = [mi.visible, mi.cast_shadow]
	await physics_frames(GlassProp.SETTLE_FRAMES + 30)
	await process_frames(1)
	var pb := _batch()
	check(pb != null and pb.has(cup) and pb.has(bottle), "both joined at rest")
	if pb == null:
		return
	var as_before := func(p: GlassProp) -> bool:
		return p.batch_nodes().all(func(mi: MeshInstance3D) -> bool:
			return [mi.visible, mi.cast_shadow] == before[mi])
	var in_cell := func(p: GlassProp) -> bool:
		return p.batch_nodes().all(func(mi: MeshInstance3D) -> bool:
			return not mi.visible or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	check(in_cell.call(cup) and in_cell.call(bottle), "each part in the cell's mesh, or drawing itself with its shadow in the cell's")
	check(cup.batch_nodes().any(func(mi: MeshInstance3D) -> bool: return not mi.visible), "the cup's tin drawn in the cell")
	# Kicked: the cup draws and casts itself; knocked over, the bottle too.
	cup.take_blow(cup.global_position + Vector3(0.04, 0.05, 0), Vector3(1.5, 0, 0))
	bottle.wake(Vector3(0.4, 0, 0))
	await process_frames(2)
	check(not pb.has(cup) and as_before.call(cup), "kicked, the cup drawn and casting as before")
	check(not pb.has(bottle) and as_before.call(bottle), "knocked, the bottle drawn and casting as before")
	check_eq(pb.mesh_count(), 0, "nothing left in the cell")


## Scanned wood furnishings (#2220): one mesh a wood for all of them, each vertex with its board's turn; the one
## touched leaves and draws itself, and nothing of it is left in the mesh.
func test_scanned_wood_is_joined_with_its_boards_turns() -> void:
	var a: KitProp = await _place(&"lookout_stool", Vector3(0, 0, 0))
	var b := PropKit.spawn(&"lookout_stool")
	b.position = Vector3(1.5, 0, 0)
	b.rotation.y = 0.7
	world.add_child(b)
	await physics_frames(KitProp.SETTLE_FRAMES + 2)
	await process_frames(1)
	var pb := _batch()
	check(pb != null and pb.has(a) and pb.has(b), "both joined")
	if pb == null:
		return
	var boards := func(p: KitProp) -> Array:
		return p.batch_nodes().filter(func(mi: MeshInstance3D) -> bool: return PropBatch.joins_boards(mi.material_override, mi.mesh))
	var own: Array = boards.call(a) + boards.call(b)
	check(own.size() > 2, "drawn a mesh a way its boards lie by itself (%d)" % own.size())
	check(own.all(func(mi: MeshInstance3D) -> bool: return not mi.visible), "its own hidden")
	var woods := {}
	var want := 0
	for mi: MeshInstance3D in own:
		woods[mi.material_override] = true
		want += mi.mesh.surface_get_array_len(0)
	var together := pb.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and woods.has((n as MeshInstance3D).material_override))
	check_eq(together.size(), woods.size(), "one mesh a wood for the two")
	var got := 0
	for mi: MeshInstance3D in together:
		got += mi.mesh.surface_get_array_len(0)
		check(mi.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM3 != 0, "each vertex with its board's turn")
	check_eq(got, want, "every vertex of theirs in it")
	# The turn is the board's own: its long way in the world is what its own mesh's X was.
	var src: MeshInstance3D = boards.call(b)[0]
	var arrays := PropBatch._boards([[src.mesh, src.global_transform]]).surface_get_arrays(0)
	var t: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM3]
	var q := Quaternion(t[0], t[1], t[2], t[3])
	check((q * Vector3.RIGHT).distance_to(src.global_basis.x) < 0.001 and (q * Vector3.UP).distance_to(src.global_basis.y) < 0.001, "turned as its board is")
	var m := a.get_members()[0]
	var at := m.global_transform.origin
	m.add_hole(at + Vector3(0, 0, 0.3), at - Vector3(0, 0, 0.3), 0.006)
	await process_frames(2)
	check(not pb.has(a) and pb.has(b), "the shot one left, the other still in")
	check(boards.call(a).any(func(mi: MeshInstance3D) -> bool: return mi.visible), "it draws its own boards again")
	# Siding whose joints are drawn shut, and a cut's raw face, read the vertex where its own mesh has it: never joined.
	var mat := (src.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter(&"joint_close", 0.004)
	check(not PropBatch.joins_boards(mat, src.mesh), "not with its joints drawn shut")
	mat.set_shader_parameter(&"joint_close", 0.0)
	mat.set_shader_parameter(&"raw_cut", true)
	check(not PropBatch.joins_boards(mat, src.mesh), "not a raw cut")


## A building's furnishings are drawn a storey at a time, apart from the street's.
func test_a_buildings_furnishings_have_cells_of_their_own() -> void:
	var house := FalseFrontBuilding.new()
	house.width = 6.0
	house.depth = 8.0
	var pb := PropBatch.new()
	var inside := Node3D.new()
	var porch := Node3D.new()
	house.add_child(inside)
	house.add_child(porch)
	var root := Node3D.new()
	world.add_child(root)
	root.add_child(pb)
	house.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(house)
	inside.position = Vector3(3, 0.2, 4)
	porch.position = Vector3(3, 0.2, -1)
	check(pb.cell_of(inside).y >= PropBatch.INDOORS, "a room's is the building's")
	check(pb.cell_of(porch).y < PropBatch.INDOORS, "the porch's is the street's")
	root.queue_free()
	await process_frames(1)
