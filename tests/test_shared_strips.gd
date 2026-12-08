extends TestCase
## Strips shared by their shape (#1259, PropKit.shared_strips): a member drawn as several boards side by
## side (#826) takes one mesh per (length, width, thickness, strip), its strips' seeds, warp, nails and
## ground on its node. Merged into a batch it comes out float for float as its own strips mesh did (so
## scan_wood draws it as before); drawn on its own it gets its own mesh back.


func _strips(length: float, width: float, rng: int, warp: float, nails: Vector2, ground: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	PropKit.shared_strips(mi, length, width, 0.019, 0.09, rng, warp, nails, ground)
	return mi


func test_members_of_one_shape_share_a_mesh() -> void:
	var a := _strips(2.4, 0.27, 11, 0.5, Vector2(1, 0.6), 0.0)
	var b := _strips(2.4, 0.27, 987654321, 0.2, Vector2(2, 0.4), 0.95)
	var c := _strips(2.4, 0.31, 11, 0.5, Vector2(1, 0.6), 0.0)
	check(a.mesh == b.mesh, "two members of one shape share their mesh")
	check(a.mesh != c.mesh, "a wider member has its own")
	check(a.mesh.has_meta(&"board_frame") and a.mesh.has_meta(&"strip_widths"), "it batches as a board and keeps its strips' widths")
	for mi in [a, b, c]:
		mi.free()


func test_a_batch_of_shared_strips_is_their_own_meshes_merged() -> void:
	# (the last strip ripped narrower in some: 0.31 = 3 x 0.09 + 0.04; 0.2 = 2 x 0.09 + 0.02 taken in)
	var specs := [[2.4, 0.27, 11, 0.5, Vector2(1, 0.6), 0.0], [2.4, 0.27, -4611686018427387, 0.2, Vector2(2, 0.4), 0.95],
			[1.1, 0.31, 4242424242, 1.0, Vector2(0, 0.6), -3.2], [3.05, 0.2, 7, 0.0, Vector2(1, 0.5), 12.25]]
	var shared: Array = []
	var own: Array = []
	for i in specs.size():
		var s: Array = specs[i]
		var xf := Transform3D(Basis.from_euler(Vector3(0.1 * i, 0.7 * i, 0.0)), Vector3(i * 0.3, 1.0, -i))
		var mi := _strips(s[0], s[1], s[2], s[3], s[4], s[5])
		shared.append([MemberMesh.arrays_of(mi.mesh), xf, PropKit.board_values(mi)])
		var m := PropKit.strips_mesh(s[0], s[1], 0.019, 0.09, s[2], s[3], s[4], s[5])
		own.append([MemberMesh.arrays_of(m), xf])
		mi.free()
	# Mixed with plain shared boards in one batch, as a wall's are.
	var board := MeshInstance3D.new()
	PropKit.shared_board(board, 2.4, 0.15, 0.022, 0.37, 0.5, Vector2(1, 0.6), 1.25, 3.0)
	shared.append([MemberMesh.arrays_of(board.mesh), Transform3D(), PropKit.board_values(board)])
	own.append([MemberMesh.arrays_of(PropKit.board_mesh(2.4, 0.15, 0.022, 0.37, 0.5, Vector2(1, 0.6), 1.25, 3.0)), Transform3D()])
	board.free()
	var got: Array = Structure._merge_members(shared, false)
	var want: Array = Structure._merge_members(own, false)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX,
			Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]:
		check(got[slot] == want[slot], "the batch's channel %d is the members' own, float for float" % slot)


func test_strips_drawn_on_their_own_get_their_own_mesh() -> void:
	var mi := _strips(2.4, 0.31, 31337, 0.5, Vector2(1, 0.6), 1.25)
	var shape := mi.mesh
	PropKit.own_board(mi)
	check(mi.mesh != shape and not mi.mesh.has_meta(&"strips_shared"), "its own mesh now")
	check(not mi.has_meta(&"board") and not mi.has_meta(&"strips_rng"), "its values are in its mesh, not on its node")
	var got: Array = MemberMesh.arrays_of(mi.mesh)
	var want: Array = MemberMesh.arrays_of(PropKit.strips_mesh(2.4, 0.31, 0.019, 0.09, 31337, 0.5, Vector2(1, 0.6), 1.25))
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_INDEX]:
		check(got[slot] == want[slot], "channel %d is strips_mesh's" % slot)
	PropKit.own_board(mi)  # (twice: nothing)
	check(not mi.mesh.has_meta(&"strips_shared"), "still its own")
	mi.free()


## Mixed widths (#1707, Sean 2026-12-08): period rough-sawn stock, each board its own width in the entry's
## `board_mix`, neighbours unlike, the last never a sliver; a few patterns a shape, shared as the plain are.
func test_mixed_widths_vary_board_to_board() -> void:
	var mix := Vector2(0.15, 0.3)
	var seen := {}
	for pat in PropKit.MIX_PATTERNS:
		for width: float in [0.675, 0.6, 0.31, 0.12, 1.1]:
			var ws := PropKit.strip_widths(width, 0.225, mix, pat)
			var sum := 0.0
			for i in ws.size():
				sum += ws[i]
				check(ws[i] >= mix.x * 0.6 - 0.0001 or ws.size() == 1, "no sliver (%d %.3f: %s)" % [pat, width, ws])
				check(ws[i] <= mix.y * 1.15 + 0.0001, "none much wider than the widest (%s)" % [ws])
				if i > 0 and i < ws.size() - 1:
					check(absf(ws[i] - ws[i - 1]) >= (mix.y - mix.x) * 0.25 - 0.0001, "neighbours unlike (%s)" % [ws])
			check(absf(sum - width) < 0.0001, "they fill the member (%s = %.3f)" % [ws, width])
			check(ws == PropKit.strip_widths(width, 0.225, mix, pat), "the same each time")
		seen[str(PropKit.strip_widths(0.675, 0.225, mix, pat))] = true
	check(seen.size() == PropKit.MIX_PATTERNS, "each pattern its own widths")
	check(PropKit.strip_widths(0.27, 0.09).size() == 3 and absf(PropKit.strip_widths(0.27, 0.09)[2] - 0.09) < 0.0001, "without a mix, as judged")


func test_mixed_members_share_a_few_meshes() -> void:
	var meshes := {}
	var mis: Array = []
	for i in 40:
		var mi := MeshInstance3D.new()
		PropKit.shared_strips(mi, 2.4, 0.675, 0.019, 0.225, 1000 + i * 7, 0.5, Vector2(1, 0.6), 0.0, Vector2(0.15, 0.3), i % 7)
		meshes[mi.mesh] = true
		mis.append(mi)
	check(meshes.size() <= PropKit.MIX_PATTERNS, "40 members, %d meshes" % meshes.size())
	# Drawn on its own, a mixed member keeps its widths.
	var mi: MeshInstance3D = mis[3]
	var w: Array = mi.mesh.get_meta(&"strip_widths")
	PropKit.own_board(mi)
	check(mi.mesh.get_meta(&"strip_widths") == w, "its own mesh has its widths")
	for m: MeshInstance3D in mis:
		m.free()
