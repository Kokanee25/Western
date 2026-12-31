extends TestCase
## What a building's members cost in memory (#1259; tools/member_memory.gd): the hotel built on its own
## (the game's biggest building, 15.7k members) comes in under the frame budget's memory a member
## (config/frame_budget.tres `kb_per_member_held`, the step to `kb_per_member`), and the mesh batches'
## shadow, merged from each member's own arrays and place, is the batches' vertices as they were.
# run_shard: alone (a memory measure counts what the file before it left: 20.1 KB a member after test_gang, #1678)

const Lib := preload("res://tools/member_memory_lib.gd")
const SpecBuilding := preload("res://src/structures/spec_building.gd")


func test_the_hotel_costs_under_the_budget_a_member() -> void:
	var fb: FrameBudget = load("res://config/frame_budget.tres")
	# What the first building loads once (scripts, materials, textures) isn't a member's: a small one first.
	await Lib.measure(self, "res://config/buildings/doctor.json")
	var once := await _load_props("res://config/buildings/hotel.json")
	var r: Dictionary = await Lib.measure(self, "res://config/buildings/hotel.json")
	once.free()
	Lib.print_report(r)
	check(int(r.members) > 12000, "the hotel is built (%d members)" % r.members)
	check(float(r.kb_per_member) <= fb.kb_per_member_held, "%.1f KB a member, held to %.1f (the aim %.1f)" % [
			r.kb_per_member, fb.kb_per_member_held, fb.kb_per_member])


## One of each kit prop a building's furnished with, made and kept till the measure's done: its model, maps and shared meshes
## (`Structure.shared_mesh`), there once for the whole town, aren't its members' (#2178: the hotel has over 80 kinds of ChatGPT's). The
## town's own peak counts them (tools/town_memory_run.gd --guard, tools/valley_memory.gd).
func _load_props(spec_path: String) -> Node3D:
	var once := Node3D.new()
	add_child(once)
	# (a floor: without one they broke up and fell, and those removed on the way down were counted as the hotel's own)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = Layers.WORLD
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	once.add_child(floor_body)
	var ids := {}
	var look := [JSON.parse_string(FileAccess.get_file_as_string(spec_path))]
	while not look.is_empty():
		var v: Variant = look.pop_back()
		if v is Dictionary:
			if v.get("kit") is String:
				ids[StringName(v.kit)] = true
			look.append_array((v as Dictionary).values())
		elif v is Array:
			look.append_array(v)
	for id: StringName in ids:
		if PropKit.definition(id).is_empty():
			continue
		var p := PropKit.make(id)
		once.add_child(p)
		var n := once.get_child_count()
		p.position = Vector3(200.0 + 5.0 * (n % 40), 0.0, 5.0 * (n / 40))
	await physics_frames(120)  # (what hangs on a wall comes down: at rest before the measure)
	return once


## At rest (#2200): its plain members rows, a cell's shape each, the batches still drawing it. Without its dressing (#2178: 135 props,
## whose own nodes are none of the members the cost's shared over; the town's peak counts them).
func test_the_hotel_at_rest_costs_less() -> void:
	var fb: FrameBudget = load("res://config/frame_budget.tres")
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/buildings/hotel.json"))
	spec.erase("dressing")
	const BARE := "user://hotel_undressed.json"
	var out := FileAccess.open(BARE, FileAccess.WRITE)
	out.store_string(JSON.stringify(spec))
	out.close()
	var once := await _load_props(BARE)
	var m0 := OS.get_static_memory_usage()
	var b := SpecBuilding.new()
	b.spec_path = BARE
	b.structure_id = &"hotel_rest"
	add_child(b)
	await physics_frames(30)
	if b._shadow_task >= 0:
		WorkerThreadPool.wait_for_task_completion(b._shadow_task)
		b._shadow_task = -1
	await physics_frames(30)
	var n := b.member_count()
	var whole := (OS.get_static_memory_usage() - m0) / 1024.0 / n
	b.sleep = StructureSleep.new(b)
	b.sleep.sleep_now(StructureSleep.pins_of(b))
	await physics_frames(10)
	var rows := b.sleep.asleep_n()
	var resting := (OS.get_static_memory_usage() - m0) / 1024.0 / n
	print("  the hotel: %.1f KB a member whole, %.1f at rest (%d of its %d members rows)" % [whole, resting, rows, n])
	check(rows > n * 9 / 10, "nearly all of the hotel rests (%d of %d)" % [rows, n])
	check(resting <= fb.kb_per_resting_member_held, "%.1f KB a member at rest, held to %.1f" % [resting, fb.kb_per_resting_member_held])
	b.free()
	once.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BARE))
	await physics_frames(3)
	StructureSleep.made_us = 0


func test_the_shadow_is_the_batches_vertices() -> void:
	var b := SpecBuilding.new()
	b.spec_path = "res://config/buildings/doctor.json"
	b.structure_id = &"doctor_shadow"
	add_child(b)
	await physics_frames(2)
	var sources := 0
	# The built shadow itself (#2209: the batches' arrays aren't kept beside it, only where each batch's
	# stretch is): its vertices against each batch's own.
	check(b._batch_arrays.is_empty(), "no batch keeps its arrays once the shadow's built (%d do)" % b._batch_arrays.size())
	var shadow: Array = (b._shadow.mesh as ArrayMesh).surface_get_arrays(0)
	var got_v: PackedVector3Array = shadow[Mesh.ARRAY_VERTEX]
	var covered := 0
	var worst := 0.0
	var short := 0
	for key: Array in b._shadow_ranges:
		var span: Vector2i = b._shadow_ranges[key]
		var want_v: PackedVector3Array
		if b._batch_axes.has(key):
			sources += 1
			# As it was before #1259: the batch's own vertices, put in the structure's space.
			var inputs: Variant = b._member_inputs(b._batch_members[key], b._batch_axes[key])
			var old: Array = Structure._in_structure(Structure._merge_members(inputs, false), b._batch_axes[key])
			want_v = old[Mesh.ARRAY_VERTEX]
		else:
			want_v = ((b._batches[key] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if span.y != want_v.size():
			short += 1
			continue
		covered += span.y
		for i in span.y:
			worst = maxf(worst, got_v[span.x + i].distance_to(want_v[i]))
	check(sources > 0, "the board batches' shadow comes from their members (%d)" % sources)
	# (Boards shared by shape are drawn as instances since #1262: their shadow is their boxes', test_board_instances.)
	check_eq(short, 0, "every batch's stretch of the shadow is as long as the batch")
	check_eq(covered, got_v.size(), "as many shadow vertices as the batches have")
	check(worst < 0.0005, "every shadow vertex where its batch's is (worst %.6f m)" % worst)
	check_eq((shadow[Mesh.ARRAY_NORMAL] as PackedVector3Array).size(), got_v.size(), "a normal at every vertex")
	# A batch drawn again: its stretch of the built shadow goes, and it casts from the merge of the
	# batches drawn again alone, which are the only ones to keep their arrays.
	var again: Array = []
	for key: Array in b._shadow_ranges:
		if not b._batch_axes.has(key) and not (b._batch_members[key] as Array).is_empty():
			again = key
			break
	check(not again.is_empty(), "a merged batch to draw again")
	if not again.is_empty():
		var n: int = (b._shadow_ranges[again] as Vector2i).y
		var ranges_before := b._shadow_ranges.size()
		b._build_batch(again)
		check_eq(b._batch_arrays.size(), 1, "the batch drawn again keeps its arrays, alone")
		b._shadow_wanted = true
		b._shadow_start()
		await wait_until(func() -> bool: return b._shadow_task < 0, 600)
		check_eq(b._shadow_ranges.size(), ranges_before - 1, "its stretch of the built shadow is given up")
		check(b._shadow_new != null and (b._shadow_new.mesh as ArrayMesh).surface_get_array_len(0) == n,
				"and it casts from the merge of the batches drawn again (%d vertices)" % n)
	b.queue_free()
	await physics_frames(2)


## Two shots into one merged batch, the second while the first's merge is out on a worker (#2209;
## ChatGPT's review of #2221): the first board is shown the moment the batch is drawn without it,
## the second stays in the batch that still draws it, and neither is ever drawn by nothing.
func test_a_second_shot_while_the_first_merge_is_out_leaves_no_board_undrawn() -> void:
	var was := World.deterministic
	World.deterministic = false  # (the merge on a worker, as in play)
	var b := SpecBuilding.new()
	b.spec_path = "res://config/buildings/doctor.json"
	b.structure_id = &"doctor_two_shots"
	add_child(b)
	await physics_frames(2)
	await wait_until(func() -> bool: return b._batch_task < 0 and b._batch_dirty.is_empty(), 600)
	# A batch merged on a worker (not boards drawn as instances), with members to spare.
	var key: Array = []
	for k: Array in b._batch_members:
		var list: Array = b._batch_members[k]
		if not b._batch_inst.has(k) and list.size() >= 4 and b._member_inputs(list, b._batch_axes.get(k)) != null:
			key = k
			break
	check(not key.is_empty(), "a batch merged on a worker")
	if key.is_empty():
		World.deterministic = was
		b.free()
		return
	var first: StructureMember = b._batch_members[key][0]
	var second: StructureMember = b._batch_members[key][1]
	var shown := func(m: StructureMember) -> bool:
		return m.get_child_count() > 0 and (m.get_child(0) as MeshInstance3D).visible
	b.unbatch(first, true)
	b._rebuild_dirty_batches()
	check(b._batch_task >= 0, "the first board's merge is out")
	check(not shown.call(first), "the first board still drawn by its batch")
	b.unbatch(second, true)  # (the batch changes again before that merge is in)
	await wait_until(func() -> bool: return b._batch_task < 0, 600)
	# The first merge is in: the batch draws the second board, not the first.
	var drawn: int = ((b._batches[key] as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0)
	check(shown.call(first), "the first board is shown the moment its batch is drawn without it")
	check(b._show_after.has(second) and not shown.call(second), "the second, still in the mesh, waits its turn")
	await wait_until(func() -> bool: return b._batch_task < 0 and b._batch_dirty.is_empty() and not b._show_after.has(second), 600)
	check(shown.call(second), "and is shown when the batch is drawn without it")
	var now: int = ((b._batches[key] as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0)
	check(now < drawn, "the batch drawn without either (%d vertices, %d with the second)" % [now, drawn])
	World.deterministic = was
	b.free()
