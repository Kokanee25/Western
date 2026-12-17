extends TestCase
## #2020 (Sean 2026-12-17: a shot plank in saloon B's card table turned a darker, different wood and its
## hole was a pale blocky patch): a carved member keeps its own look. Its outside is its own mesh, in its
## own material, every texel where it was (each piece's UV the source's at that point), with the hole cut
## out of it; nothing is swapped to WoodMaterials' generic wood; the hole's faces are raw wood in the
## realistic look (the library shader's `raw_cut`), not the texel-grid tile. Needs the native plugin.

var world: Node3D
var wall: Structure


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	wall = Structure.new()
	wall.structure_id = &"wall"
	world.add_child(wall)
	await physics_frames(1)


func after_each() -> void:
	world.queue_free()
	await physics_frames(1)


func _plugin() -> bool:
	check(StructureMember.voxels_available(), "the native plugin carves (VoxelMember registered, voxel damage on)")
	return StructureMember.voxels_available()


## A ball straight through `m` at `at` (its own space, on its thinnest axis), its mesh swapped in.
func _shoot(m: StructureMember, at: Vector3) -> void:
	var a := CarvedSkin._order(m.size)[2] as int
	var d := Vector3.ZERO
	d[a] = 1.0
	var from := at - d * (m.size[a] * 0.5 + 0.01)
	var to := at + d * (m.size[a] * 0.5 + 0.01)
	m.carve_hit(m.to_global(from), m.to_global(to), true, (m.global_basis * d).normalized(), 0.0057, 60.0, 0.0)
	var works := m.get_parent().get_node_or_null(^"VoxelWorks") as VoxelWorks
	if works:
		works.finish()
	await physics_frames(1)


## The values of `slot` (UV, UV2 or a CUSTOM channel) at `p` on the source mesh's faces with normal `n`
## (both in the mesh's space): one for each source triangle there.
static func _source_at(arrays: Array, slot: int, width: int, p: Vector3, n: Vector3) -> Array:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var found := []  # (a model can have two copies of a face, each its own UVs: any of them)
	for t in range(0, idx.size(), 3):
		var a := v[idx[t]]
		var b := v[idx[t + 1]]
		var c := v[idx[t + 2]]
		var tn := (b - a).cross(c - a)
		if tn.length_squared() < 1e-14 or tn.normalized().dot(n) < 0.9999 or absf(tn.normalized().dot(p - a)) > 2e-5:
			continue
		# Barycentric in the triangle's plane.
		var v0 := b - a
		var v1 := c - a
		var v2 := p - a
		var d00 := v0.dot(v0)
		var d01 := v0.dot(v1)
		var d11 := v1.dot(v1)
		var d20 := v2.dot(v0)
		var d21 := v2.dot(v1)
		var den := d00 * d11 - d01 * d01
		var wb := (d11 * d20 - d01 * d21) / den
		var wc := (d00 * d21 - d01 * d20) / den
		var wa := 1.0 - wb - wc
		if minf(wa, minf(wb, wc)) < -1e-3:
			continue
		var one := PackedFloat32Array()
		for k in width:
			one.append(_val(arrays[slot], idx[t], k, width) * wa + _val(arrays[slot], idx[t + 1], k, width) * wb + _val(arrays[slot], idx[t + 2], k, width) * wc)
		found.append(one)
	return found


static func _val(data: Variant, i: int, k: int, width: int) -> float:
	if data is PackedVector2Array:
		return (data as PackedVector2Array)[i][k]
	return (data as PackedFloat32Array)[i * width + k]


## Every piece of the carved outside is the source's surface, its channels the source's there: checked
## at each triangle's middle. Returns [pieces checked, pieces wrong].
func _same_texels(before: Array, after: Array, slots: Array) -> Array:
	var v: PackedVector3Array = after[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = after[Mesh.ARRAY_INDEX]
	var checked := 0
	var wrong := 0
	for t in range(0, idx.size(), 3):
		var a := v[idx[t]]
		var b := v[idx[t + 1]]
		var c := v[idx[t + 2]]
		var n := (b - a).cross(c - a)
		if n.length() < 2e-8:
			continue  # (a sliver: no texels to speak of)
		var g := (a + b + c) / 3.0
		for sw: Array in slots:
			var slot: int = sw[0]
			var width: int = sw[1]
			if before[slot] == null:
				continue
			if after[slot] == null:
				wrong += 1  # (a channel lost)
				continue
			var wants := _source_at(before, slot, width, g, n.normalized())
			checked += 1
			var ok := false
			for want: PackedFloat32Array in wants:
				var same := true
				for k in width:
					var got := (_val(after[slot], idx[t], k, width) + _val(after[slot], idx[t + 1], k, width) + _val(after[slot], idx[t + 2], k, width)) / 3.0
					if absf(got - want[k]) > 2e-3:
						same = false
				ok = ok or same
			if not ok:
				wrong += 1
				if wrong <= 3:
					print("  slot %d at %s: %s" % [slot, g, wants])
	return [checked, wrong]


## Whether any triangle of `arrays` (drawn at `xf` in the member) covers the member-space point `p` seen
## along axis `a` (the ball's way through).
static func _covers(arrays: Array, xf: Transform3D, p: Vector3, a: int) -> bool:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var b := (a + 1) % 3
	var c := (a + 2) % 3
	var q := Vector2(p[b], p[c])
	for t in range(0, idx.size(), 3):
		var A := xf * v[idx[t]]
		var B := xf * v[idx[t + 1]]
		var C := xf * v[idx[t + 2]]
		var a2 := Vector2(A[b], A[c])
		var b2 := Vector2(B[b], B[c])
		var c2 := Vector2(C[b], C[c])
		var s1 := (b2 - a2).cross(q - a2)
		var s2 := (c2 - b2).cross(q - b2)
		var s3 := (a2 - c2).cross(q - c2)
		if absf((b2 - a2).cross(c2 - a2)) < 1e-10:
			continue
		if (s1 >= 0.0 and s2 >= 0.0 and s3 >= 0.0) or (s1 <= 0.0 and s2 <= 0.0 and s3 <= 0.0):
			return true
	return false


## One member shot through at `at` (its own space): its look kept, its texels where they were, a hole
## where the ball went, the hole's faces raw wood. `what` names it in the checks.
## Returns where the hole is (the middle of the cell it went through, in the member's space).
func _check_kept(m: StructureMember, at: Vector3, what: String) -> Vector3:
	at[CarvedSkin._order(m.size)[2] as int] = 0.0  # (through its thinnest way)
	m.grounded = true  # (held where it is: it's its look on trial, not its fall)
	m.realise()
	var mi := m.drawn_node()
	PropKit.own_board(mi)
	var mat := mi.material_override
	var src: Mesh = mi.get_meta(&"carve_src")[0] if mi.has_meta(&"carve_src") else mi.mesh  # (as built)
	var xf: Transform3D = mi.get_meta(&"carve_src")[1] if mi.has_meta(&"carve_src") else mi.transform
	var before := MemberMesh.arrays_of(src)
	await _shoot(m, at)
	check(m.voxels != null and not m.holes.is_empty(), "%s: carved" % what)
	mi = m.drawn_node()
	check(mi.material_override == mat, "%s: drawn in its own material, not swapped (%s)" % [what, mi.material_override.resource_name if mi.material_override else "none"])
	check(mi.transform.is_equal_approx(xf), "%s: in its own frame" % what)
	check(src.has_meta(&"board_frame") == mi.mesh.has_meta(&"board_frame"), "%s: still a library board if it was one" % what)
	var after := MemberMesh.arrays_of(mi.mesh)
	var slots := [[Mesh.ARRAY_TEX_UV, 2], [Mesh.ARRAY_TEX_UV2, 2], [Mesh.ARRAY_CUSTOM0, 4], [Mesh.ARRAY_CUSTOM1, 4], [Mesh.ARRAY_CUSTOM2, 4]]
	var r := _same_texels(before, after, slots)
	check(int(r[0]) > 0 and int(r[1]) == 0, "%s: every piece of its outside has the texels it had there (%d of %d wrong)" % [what, r[1], r[0]])
	# Where the ball went in, nothing of the outside is left.
	var a := CarvedSkin._order(m.size)[2] as int
	# (the middle of the cell the ball went through, not a grid line between two)
	var cell: Vector3 = m.voxels.cell_size()
	var c := at
	for k in 3:
		if k != a:
			c[k] = -m.size[k] * 0.5 + (floorf((at[k] + m.size[k] * 0.5) / cell[k]) + 0.5) * cell[k]
	check(_covers(before, xf, c, a) and not _covers(after, xf, c, a), "%s: a hole right through it where the ball went (%s: before %s, after %s)" % [what, c, _covers(before, xf, c, a), _covers(after, xf, c, a)])
	var inner := mi.get_node_or_null(^"Carved") as MeshInstance3D
	check(inner != null and inner.mesh != null and inner.mesh.get_surface_count() > 0, "%s: the hole has faces" % what)
	if inner:
		var im := inner.material_override as ShaderMaterial
		check(im != null and im.shader == Structure.WOOD_SHADER and bool(im.get_shader_parameter(&"raw_cut")),
				"%s: the hole's faces raw wood in the library shader, not the texel tile" % what)
		# The hole's faces sit in the hole (the member's space): their middle near where the ball went.
		var box := (mi.transform * inner.transform) * inner.mesh.get_aabb()
		check(box.grow(0.01).has_point(at), "%s: the hole's faces are where the hole is (%s, the hole at %s)" % [what, box, at])
	return c


func test_a_library_wall_board_keeps_its_look() -> void:
	if not _plugin():
		return
	var m := wall.add_member("board", &"board", &"weathered_pine", Vector3(1.2, 0.15, 0.022), Vector3(0.0, 1.0, 0.0))
	PropKit.dress_lib(m, "lib:common_pine_lap/few")
	await physics_frames(1)
	await _check_kept(m, Vector3(0.11, 0.013, 0.0), "a wall board")


func test_a_library_floor_board_keeps_its_look() -> void:
	if not _plugin():
		return
	var m := wall.add_member("floor", &"floor_board", &"weathered_pine", Vector3(0.14, 0.025, 2.4), Vector3(0.0, 0.5, 0.0))
	PropKit.dress_lib(m, "lib:floor_fir_worn/old")
	await physics_frames(1)
	await _check_kept(m, Vector3(0.02, 0.0, -0.37), "a floor board")


func test_a_texel_grid_board_keeps_its_texture() -> void:
	if not _plugin():
		return
	var m := wall.add_member("plain", &"board", &"weathered_pine", Vector3(1.2, 0.15, 0.022), Vector3(0.0, 1.0, 0.0))
	await physics_frames(1)
	await _check_kept(m, Vector3(-0.2, 0.0, 0.0), "a plain board")


func _kit_member(id: StringName, part: String) -> StructureMember:
	var p := PropKit.make(id)
	world.add_child(p)
	for m: StructureMember in (p as Structure).get_members():
		if String(m.member_id).ends_with("/" + part):
			return m
	return null


func test_the_card_tables_plank_keeps_its_look() -> void:
	if not _plugin():
		return
	var m := _kit_member(&"card_table", "top_c")
	await physics_frames(1)
	check(m != null, "the card table has its middle top board")
	if m:
		var c: Vector3 = await _check_kept(m, Vector3(0.03, 0.0, 0.1), "the card table's plank")
		# Its baize (a dress layer glued on, KitProp) holed with it, the rest of it where it was.
		var mi := m.drawn_node()
		var felt: MeshInstance3D = null
		for k in mi.get_children():
			if k is MeshInstance3D and String(k.name).begins_with("Dress"):
				felt = k
		check(felt != null and felt.has_meta(&"carve_src"), "the card table's plank: its baize was cut with it")
		if felt and felt.has_meta(&"carve_src"):
			var a := CarvedSkin._order(m.size)[2] as int
			var xf: Transform3D = mi.transform * felt.transform
			var was := MemberMesh.arrays_of(felt.get_meta(&"carve_src")[0])
			var now := MemberMesh.arrays_of(felt.mesh)
			var away := c
			away[CarvedSkin._order(m.size)[0] as int] += 0.15
			check(_covers(was, xf, c, a) and not _covers(now, xf, c, a), "the baize has the hole through it (before %s, after %s)" % [_covers(was, xf, c, a), _covers(now, xf, c, a)])
			check(_covers(now, xf, away, a), "the baize is whole away from the hole")
			# Round the hole, cell by cell: the baize is there just where the board's top under it is.
			var cell: Vector3 = m.voxels.cell_size()
			var b := (a + 1) % 3
			var e := (a + 2) % 3
			var d := Vector3.ZERO
			d[a] = 1.0
			var wrong := 0
			for i in range(-4, 5):
				for j in range(-4, 5):
					var p := c
					p[b] += i * cell[b]
					p[e] += j * cell[e]
					var wood := false
					for s: float in [1.0, -1.0]:
						var r: PackedFloat32Array = m.voxels.runs(p + d * s * (m.size[a] * 0.5 + 0.002), -d * s, cell[a] * 1.5)
						wood = wood or r.size() >= 2
					if wood != _covers(now, xf, p, a):
						wrong += 1
			check(wrong == 0, "the baize is cut just where the wood under it went (%d of 81 cells wrong)" % wrong)


func test_a_mesh_kit_props_board_keeps_its_atlas() -> void:
	if not _plugin():
		return
	var m := _kit_member(&"handle_board", "board")
	await physics_frames(1)
	check(m != null, "the handle board has its board")
	if m:
		# (where its model has wood: a handle board is mostly openings): the middle of its biggest face
		var at := Vector3.ZERO
		var arrays := MemberMesh.arrays_of(m.drawn_node().mesh)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var most := 0.0
		for t in range(0, idx.size(), 3):
			var n := (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]])
			if absf(n.normalized().z) > 0.9 and n.length() > most:
				most = n.length()
				at = m.drawn_node().transform * ((v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0)
		await _check_kept(m, at, "a mesh kit prop's board")


func test_shot_twice_cuts_from_the_board_as_built() -> void:
	if not _plugin():
		return
	var m := wall.add_member("board", &"board", &"weathered_pine", Vector3(1.2, 0.15, 0.022), Vector3(0.0, 1.0, 0.0))
	PropKit.dress_lib(m, "lib:common_pine_lap/few")
	await physics_frames(1)
	await _check_kept(m, Vector3(0.3, 0.0, 0.0), "a wall board's first hole")
	await _check_kept(m, Vector3(-0.3, 0.0, 0.0), "and its second")


func test_raw_wood_is_the_library_shader_for_torn_faces_and_chips() -> void:
	var m := wall.add_member("plain", &"board", &"oak", Vector3(1.2, 0.15, 0.022), Vector3(0.0, 1.0, 0.0))
	await physics_frames(1)
	var torn := WoodFracture.raw_material(m) as ShaderMaterial
	check(torn != null and torn.shader == Structure.WOOD_SHADER and bool(torn.get_shader_parameter(&"raw_cut")), "a crack's torn faces: raw wood, the library shader")
	check(float(torn.get_shader_parameter(&"raw_dim")) > 0.0, "darker than a clean cut (in the crack's shadow)")
	check(m._fresh_material() == m._fresh_material(), "one raw material a wood, shared")
	var stone := wall.add_member("stone", &"wall", &"stone", Vector3(0.4, 0.3, 0.3), Vector3(2.0, 0.15, 0.0))
	check(not (stone._fresh_material() is ShaderMaterial and (stone._fresh_material() as ShaderMaterial).shader == Structure.WOOD_SHADER),
			"stone's fresh faces aren't wood")
