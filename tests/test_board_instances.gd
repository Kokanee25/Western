extends TestCase
## Boards drawn as instances (#1262, Structure._apply_instances, PropKit.unit_board): a building's boards
## and strips shared by shape are drawn as instances of one board a metre each way, each instance's
## transform, colour and custom data what scan_wood.gdshader turns back into the board: worked out here
## as the shader does, every vertex and channel is what the batch's merge of the boards' own meshes gave.

const SpecBuilding := preload("res://src/structures/spec_building.gd")


func _building(id: StringName) -> Structure:
	var b := SpecBuilding.new()
	b.spec_path = "res://config/buildings/doctor.json"
	b.structure_id = id
	add_child(b)
	return b


## The arrays scan_wood's vertex() makes of a unit board's instance (positions in the structure).
static func _as_the_shader_draws(unit: Array, xf: Transform3D, color: Color, custom: Color) -> Dictionary:
	var size := Vector3(custom.r, custom.g, custom.b)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var uc0: PackedFloat32Array = unit[Mesh.ARRAY_CUSTOM0]
	var uc2: PackedFloat32Array = unit[Mesh.ARRAY_CUSTOM2]
	var uv_in: PackedVector3Array = unit[Mesh.ARRAY_VERTEX]
	for i in uv_in.size():
		var p := uv_in[i] * size
		var face := uc0[i * 4 + 3]
		uv.append(Vector2(p.x, p.y) if face < 0.5 else (Vector2(p.y, p.z) if face < 1.5 else Vector2(p.x, p.z)))
		v.append(xf * p)
		c0.append_array([custom.a, uc0[i * 4 + 1], uc0[i * 4 + 2], face])
		c1.append_array([size.x, size.y, size.z, color.r])
		c2.append_array([color.g, color.b, color.a, uc2[i * 4 + 3]])
	return {"v": v, "uv": uv, "c0": c0, "c1": c1, "c2": c2}


static func _worst(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	if a.size() != b.size():
		return INF
	var w := 0.0
	for i in a.size():
		w = maxf(w, absf(a[i] - b[i]))
	return w


func test_instances_are_the_boards_own_meshes() -> void:
	var b := _building(&"doctor_instances")
	await physics_frames(2)
	var keys := b._batch_inst.keys()
	check(keys.size() > 3, "the doctor's boards are drawn as instances (%d batches)" % keys.size())
	var boards := 0
	var strips := 0
	var worst_v := 0.0
	var worst_uv := 0.0
	var worst_c := 0.0
	for key: Array in keys:
		var node := b._batches[key] as MultiMeshInstance3D
		var mm := node.multimesh
		var unit: Array = mm.mesh.surface_get_arrays(0)
		var got := {"v": PackedVector3Array(), "uv": PackedVector2Array(), "c0": PackedFloat32Array(), "c1": PackedFloat32Array(), "c2": PackedFloat32Array()}
		# Read from its buffer as the renderer does (the dummy renderer, headless, answers no get_instance_*):
		# a 3x4 transform by rows, then the colour, then the custom data.
		var buf := mm.buffer
		check_eq(buf.size(), mm.instance_count * 20, "20 floats an instance")
		for i in mm.instance_count:
			var f := buf.slice(i * 20, i * 20 + 20)
			var xf := Transform3D(Basis(Vector3(f[0], f[4], f[8]), Vector3(f[1], f[5], f[9]), Vector3(f[2], f[6], f[10])), Vector3(f[3], f[7], f[11]))
			var one := _as_the_shader_draws(unit, xf, Color(f[12], f[13], f[14], f[15]), Color(f[16], f[17], f[18], f[19]))
			for k: String in got:
				got[k].append_array(one[k])
		# As the batch's merge made them before #1262: the boards' own arrays with their own values in.
		var inputs: Variant = b._member_inputs(b._batch_members[key], null)
		var want: Array = Structure._merge_members(inputs, false)
		for m: StructureMember in b._batch_members[key]:
			if m.drawn_node().mesh.has_meta(&"strips_shared"):
				strips += 1
			else:
				boards += 1
		var wv: PackedVector3Array = want[Mesh.ARRAY_VERTEX]
		check_eq(got.v.size(), wv.size(), "as many vertices as the boards' own meshes (%s)" % [key])
		for i in mini(got.v.size(), wv.size()):
			worst_v = maxf(worst_v, (got.v[i] as Vector3).distance_to(wv[i]))
			worst_uv = maxf(worst_uv, (got.uv[i] as Vector2).distance_to((want[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i]))
		worst_c = maxf(worst_c, _worst(got.c0, want[Mesh.ARRAY_CUSTOM0]))
		worst_c = maxf(worst_c, _worst(got.c1, want[Mesh.ARRAY_CUSTOM1]))
		worst_c = maxf(worst_c, _worst(got.c2, want[Mesh.ARRAY_CUSTOM2]))
		check(mm.custom_aabb.has_point(wv[0]) and mm.custom_aabb.has_point(wv[wv.size() - 1]), "its box holds its boards")
	check(boards > 50 and strips > 0, "plain boards (%d) and strips (%d) both drawn as instances" % [boards, strips])
	check(worst_v < 0.00002, "every vertex where the board's own is (worst %.7f m)" % worst_v)
	check(worst_uv < 0.00002, "every UV the board's own (worst %.7f)" % worst_uv)
	check(worst_c < 0.000002, "seed, size, warp, nails, ground and role the board's own (worst %.8f)" % worst_c)
	check(b._inst_shadow_node != null and b._inst_shadow_node.multimesh.instance_count > boards,
			"the far lamps' shadow has a box a board")
	b.queue_free()
	await physics_frames(2)


func test_a_hit_board_leaves_its_instances_and_draws_itself() -> void:
	var b := _building(&"doctor_instances_hit")
	await physics_frames(2)
	var key: Array = b._batch_inst.keys()[0]
	var m: StructureMember = b._batch_members[key][0]
	var before: int = (b._batches[key] as MultiMeshInstance3D).multimesh.instance_count
	var own := m.drawn_node()
	check(not own.visible, "a board in its instances isn't drawn on its own")
	b.unbatch(m)
	await physics_frames(2)
	var after: int = (b._batches[key] as MultiMeshInstance3D).multimesh.instance_count if b._batches.has(key) else 0
	check(after < before, "its instances drawn without it (%d -> %d)" % [before, after])
	own = m.drawn_node()
	check(own.visible and not own.mesh.has_meta(&"board_shared") and not own.mesh.has_meta(&"strips_shared"),
			"it's drawn on its own, its own mesh")
	b.queue_free()
	await physics_frames(2)


## A buffer of instances (20 floats each) as a sorted list of its rows, to compare two whatever their order.
static func _sorted_rows(buf: PackedFloat32Array) -> Array:
	var out: Array = []
	for i in range(0, buf.size(), 20):
		out.append(Array(buf.slice(i, i + 20)))
	out.sort()
	return out


## (#2209) Boards out of an instanced batch one after another: the first has the batch drawn again from
## its list (it holds no copy of its instances till then); each one after is its last instances moved
## into its place and the count brought down, the rest exactly as they were, the far lamps' boxes too.
func test_boards_out_of_an_instanced_batch_leave_the_rest_as_they_were() -> void:
	var b := _building(&"doctor_instances_swap")
	await physics_frames(2)
	var key: Array = []
	for k: Array in b._batch_inst:
		if key.is_empty() or (b._batch_members[k] as Array).size() > (b._batch_members[key] as Array).size():
			key = k
	var list: Array = (b._batch_members[key] as Array).duplicate()
	if not check(list.size() >= 6, "an instanced batch with members to spare (%d)" % list.size()):
		b.queue_free()
		return
	var rows_of := {}  # member -> its instances as its batch draws them
	for m: StructureMember in list:
		var buf := PackedFloat32Array()
		b._board_rows(m, buf, PackedFloat32Array(), [Vector3.INF, -Vector3.INF])
		rows_of[m] = buf
	var mm := (b._batches[key] as MultiMeshInstance3D).multimesh
	var left := func(but: Array) -> PackedFloat32Array:
		var all := PackedFloat32Array()
		for m: StructureMember in list:
			if not m in but:
				all.append_array(rows_of[m])
		return all
	check(_sorted_rows(mm.buffer) == _sorted_rows(left.call([])), "as built it draws each member's instances")
	var first: StructureMember = list[0]
	var remakes := Structure.batch_remakes
	var edits := Structure.batch_edits
	b.unbatch(first)
	await physics_frames(2)
	check_eq(Structure.batch_remakes - remakes, 1, "the first board out: drawn again from its list, once")
	check(b._inst_live.has(key), "and it keeps its instances from then on")
	mm = (b._batches[key] as MultiMeshInstance3D).multimesh
	check(_sorted_rows(mm.buffer) == _sorted_rows(left.call([first])), "without the first board, the rest as they were")
	# The next ones (one from the middle, the last, and the one moved into the middle one's place).
	var out: Array = [first]
	for m: StructureMember in [list[list.size() / 2], list[-1], list[-2]]:
		out.append(m)
		b.unbatch(m)
		await physics_frames(2)
		mm = (b._batches[key] as MultiMeshInstance3D).multimesh
		var want: PackedFloat32Array = left.call(out)
		check_eq(mm.instance_count, want.size() / 20, "%s out: its instances fewer by its own" % m.member_id)
		check(_sorted_rows(mm.buffer) == _sorted_rows(want), "and every other board's as they were")
		check_eq((b._inst_shadow[key] as PackedFloat32Array).size(), mm.instance_count * 12, "a far lamp's box for each still")
		check((m.get_child(0) as MeshInstance3D).visible, "it's drawn on its own")
	check_eq(Structure.batch_remakes - remakes, 1, "none of those drew the batch again from its list")
	check_eq(Structure.batch_edits - edits, 3, "each was taken out where it was")
	# A board added (a cut's end) has it drawn again whole, the boards out still out.
	b._dirty_batch(key)
	b._rebuild_dirty_batches()
	mm = (b._batches[key] as MultiMeshInstance3D).multimesh
	check(_sorted_rows(mm.buffer) == _sorted_rows(left.call(out)), "drawn again whole, it's the same boards")
	b.queue_free()
	await physics_frames(2)


## (#2118) A joined batch's member's rows in its group's buffer: [group, first float, floats], kept to look at
## after it's left (Structure._wood_rows).
static func _rows_of(b: Structure, m: StructureMember, key: Array) -> Array:
	var rows: Array = b._wood_rows[key]
	var i := (rows[0] as PackedInt64Array).find(m.get_instance_id())
	return [b._wood_group_of[key], (rows[1] as PackedInt32Array)[i] * 20, absi((rows[2] as PackedInt32Array)[i]) * 20]


static func _zero(b: Structure, r: Array) -> bool:
	var buf: PackedFloat32Array = b._wood_shadows[r[0]].buf
	for i in range(r[1], r[1] + r[2]):
		if buf[i] != 0.0:
			return false
	return true


## A member of a joined batch and its batch (skipping `but`).
static func _joined_member(b: Structure, but: Array = []) -> Array:
	for key: Array in b._wood_group_of:
		for m: StructureMember in b._batch_members[key]:
			if not m in but and (b._wood_rows[key][0] as PackedInt64Array).has(m.get_instance_id()):
				return [m, key]
	return []


func test_batches_of_one_shape_and_warp_cast_as_one_shadow() -> void:
	var b := _building(&"doctor_wood_shadow")
	await physics_frames(2)
	var joined := b.wood_shadow_count()
	check(joined.x > 0 and joined.y > joined.x, "its batches cast through joined shadows (%d shadows for %d batches)" % [joined.x, joined.y])
	var by := {}
	for key: Array in b._wood_group_of:
		by.get_or_add(b._wood_group_of[key], []).append(key)
		check_eq((b._batches[key] as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a joined batch draws without casting")
	for g: String in by:
		var e: Dictionary = b._wood_shadows[g]
		var node := e.node as MultiMeshInstance3D
		check_eq(node.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "its shadow is shadow-only")
		var mats: Array = (by[g] as Array).map(func(k: Array) -> Material: return k[0])
		check(node.material_override in mats, "drawn by one of its batches' own materials")
		var want := PackedFloat32Array()
		var mesh: Mesh = null
		for key: Array in by[g]:
			var mm := (b._batches[key] as MultiMeshInstance3D).multimesh
			want.append_array(mm.buffer)
			check(mesh == null or mm.mesh == mesh, "one board shape a group")
			mesh = mm.mesh
			for dial: StringName in [&"warp_gain", &"joint_close", &"raw_cut"]:
				check_eq(Structure._wood_dial(key[0], dial), Structure._wood_dial(node.material_override, dial), "the same %s" % dial)
		check(node.multimesh.mesh == mesh, "its board the batches' own")
		check(node.multimesh.buffer == want, "every instance its batches' own, float for float (%s)" % g)
		check(e.box.encloses((b._batches[by[g][0]] as MultiMeshInstance3D).multimesh.custom_aabb), "its box holds its batches'")
	b.queue_free()
	await physics_frames(2)


func test_off_each_batch_casts_its_own() -> void:
	Structure.wood_shadows = false
	var b := _building(&"doctor_wood_shadow_off")
	await physics_frames(2)
	Structure.wood_shadows = true
	check_eq(b.wood_shadow_count(), Vector2i.ZERO, "nothing joined")
	for key: Array in b._batch_inst:
		check_eq((b._batches[key] as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "each batch casts")
	b.queue_free()
	await physics_frames(2)


func test_a_board_shot_burnt_or_broken_casts_its_own_shadow_at_once() -> void:
	var b := _building(&"doctor_wood_shadow_hit")
	await physics_frames(2)
	# Shot: out of its batch at once, its own mesh casting; its rows zeroed that frame.
	var j := _joined_member(b)
	var shot: StructureMember = j[0]
	var r := _rows_of(b, shot, j[1])
	var whole: PackedFloat32Array = (b._wood_shadows[r[0]].buf as PackedFloat32Array).duplicate()
	b.member_damaged(shot)
	check(_zero(b, r), "a shot board's rows zeroed at once")
	check(shot.drawn_node().visible and shot.drawn_node().cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "and it draws and casts its own")
	await process_frames(1)
	var sent := (b._wood_shadows[r[0]].node as MultiMeshInstance3D).multimesh.buffer
	var others := 0
	var zeros := 0
	for i in sent.size():
		if i >= r[1] and i < r[1] + r[2]:
			zeros += 1 if sent[i] == 0.0 else 0
		elif sent[i] != whole[i]:
			others += 1
	check_eq(zeros, r[2], "sent before the next frame is drawn")
	check_eq(others, 0, "no other board's rows touched")
	# Burnt: the fire's heat takes it out `soon`: its batch still draws it, so its rows stay till it's shown.
	j = _joined_member(b, [shot])
	var burnt: StructureMember = j[0]
	r = _rows_of(b, burnt, j[1])
	b.unbatch(burnt, true)
	check(not _zero(b, r), "a heated board drawn by its batch till the rebuild keeps its rows")
	await get_tree().create_timer(Structure.BATCH_REBUILD_GAP + 0.3).timeout
	await physics_frames(2)
	check(burnt.drawn_node().visible, "shown on its own once its batch is rebuilt")
	check(_zero(b, r), "and its rows zeroed then")
	# Broken: snapped and thrown, its pieces each casting their own.
	j = _joined_member(b, [shot, burnt])
	r = _rows_of(b, j[0], j[1])
	b.break_member(j[0])
	check(_zero(b, r), "a broken board's rows zeroed at once")
	b.queue_free()
	await physics_frames(2)


func test_a_door_leaf_back_at_rest_casts_where_it_rests() -> void:
	var b := _building(&"doctor_wood_shadow_door")
	await physics_frames(2)
	var j := _joined_member(b)
	var m: StructureMember = j[0]
	var r := _rows_of(b, m, j[1])
	b.unbatch(m)  # (swung open)
	b._batch_new(m)  # (shut again: Doors._settled)
	await physics_frames(3)
	var key: Variant = b._batched.get(m)
	if b._wood_group_of.has(key):
		check(not _zero(b, r), "back in a joined batch: its rows written back")
		check_eq((b._batches[key] as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and its batch draws without casting")
	else:
		check(_zero(b, r), "drawn by a batch of its own mesh's: its rows stay zeroed")
		var node: Variant = b._batches.get(key) if key != null else m.drawn_node()
		check(node != null and (node as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "and what draws it casts")
	b.queue_free()
	await physics_frames(2)


func test_a_batch_taking_a_new_board_casts_its_own_again() -> void:
	var b := _building(&"doctor_wood_shadow_new")
	await physics_frames(2)
	var j := _joined_member(b)
	var m: StructureMember = j[0]
	var key: Array = j[1]
	var mates: Array = (b._batch_members[key] as Array).map(func(o: StructureMember) -> Array: return _rows_of(b, o, key))
	var p := b.add_member("%s/new" % m.member_id, m.kind, m.wood, m.size, m.transform.origin + Vector3(0.0, 0.0, 0.3), m.transform.basis)
	b._batch_new(p)
	if b._batched.get(p) == key:
		check(not b._wood_group_of.has(key), "the batch left its joined shadow")
		check_eq((b._batches[key] as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "and casts its own")
		check(mates.all(func(r: Array) -> bool: return _zero(b, r)), "its boards' rows zeroed in the joined shadow")
	else:
		check(not b._wood_group_of.has(b._batched.get(p)), "a new board's own new batch casts its own")
	b.queue_free()
	await physics_frames(2)
