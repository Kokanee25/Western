extends TestCase
## The nightly soak's rules and what it watches (#863): nodes held out of the tree on purpose
## (members at rest, rubble drawn by its cell) aren't a leak, only what climbs past them is; the
## members' mesh cache keeps to its limit.

const Soak := preload("res://tools/soak.gd")


func _windows(orphans: Array, held: Array) -> Array:
	var out := []
	for i in orphans.size():
		out.append({"orphans": orphans[i], "held": held[i], "unheld": int(orphans[i]) - int(held[i])})
	return out


func test_held_orphans_falling_pass() -> void:
	# The nightly of Nov 11: 19,181 at load down to 5,909, nearly all of them members at rest.
	var w := _windows([19181, 15000, 12000, 9000, 7000, 5909], [18900, 14800, 11800, 8800, 6800, 5700])
	check_eq(Soak.orphans_problem(w), "", "a falling count held on purpose isn't a fault")


func test_a_big_held_count_flat_passes() -> void:
	var w := _windows([19174, 19174, 19174, 19174, 19174, 19174], [18877, 18877, 18877, 18877, 18877, 18877])
	check_eq(Soak.orphans_problem(w), "", "19,000 held, flat: passes (the old rule failed past 1,000)")


func test_unheld_orphans_climbing_fail() -> void:
	var w := _windows([300, 300, 900, 1500, 2100, 2700], [0, 0, 0, 0, 0, 0])
	check(Soak.orphans_problem(w) != "", "nodes lost out of the tree, climbing: a fault")


func test_held_growth_isnt_a_leak() -> void:
	# More of the town standing at rest as the night goes on: orphans and held climb together.
	var w := _windows([300, 300, 900, 1500, 2100, 2700], [0, 0, 600, 1200, 1800, 2400])
	check_eq(Soak.orphans_problem(w), "", "orphans climbing with what's held: no fault")


func _node_windows(nodes: Array, rubble_nodes: Array) -> Array:
	var out := []
	for i in nodes.size():
		out.append({"nodes": nodes[i], "rubble_nodes": rubble_nodes[i], "unrubbled": int(nodes[i]) - int(rubble_nodes[i])})
	return out


func test_rubble_landing_at_the_end_isnt_a_leak() -> void:
	# The nightly of Nov 29: a stick at 230:00, its rubble still landing as the run ended.
	var w := _node_windows([18763, 18016, 22823, 22830, 23376, 23597, 23604], [12, 12, 2630, 2630, 3100, 3370, 3380])
	check_eq(Soak.nodes_problem(w), "", "nodes climbing with the rubble: no fault")


func test_nodes_climbing_past_the_rubble_fail() -> void:
	var w := _node_windows([18763, 18016, 20000, 22000, 24000, 26000, 28000], [12, 12, 12, 12, 12, 12, 12])
	check(Soak.nodes_problem(w) != "", "nodes climbing with no rubble to show for it: a fault")


func test_member_mesh_cache_keeps_to_its_limit() -> void:
	var before := MemberMesh.cached()
	var keep := Vector3(0.123, 0.045, 2.345)
	var kept := MemberMesh.box(keep)
	for i in MemberMesh.CACHE_LIMIT + 50:
		MemberMesh.box(Vector3(0.05 + 0.001 * (i % 97), 0.1 + 0.001 * (i / 97), 3.0))
		if i % 500 == 0:
			MemberMesh.box(keep)  # asked for now and then: kept
	check(MemberMesh.cached() <= MemberMesh.CACHE_LIMIT, "at most its limit (%d, was %d)" % [MemberMesh.cached(), before])
	check(is_same(MemberMesh.box(keep), kept), "a size asked for lately is still the same mesh")
	var a := MemberMesh.box(Vector3(0.2, 0.3, 0.4))
	check(is_same(MemberMesh.box(Vector3(0.2, 0.3, 0.4)), a), "the same size twice: one mesh")
	check_eq(MemberMesh.box(Vector3(0.2, 0.3, 0.4)).get_aabb().size.snappedf(0.001), Vector3(0.2, 0.3, 0.4), "its size")


class _Two extends Structure:
	func build() -> void:
		for i in 2:
			add_member("plank%d" % i, &"plank", &"pine", Vector3(0.2, 0.03, 2.0), Vector3(i * 1.0, 0.5, 0.0))


## #924: the census counted two nodes held for every member at rest, but since #1262 a member at
## rest frees its mesh and shape (kept as data), so "held" ran past the orphans (18,926 against
## 3,009 at the start) and fell as members woke, and the rule saw a leak that wasn't there.
func test_a_member_at_rest_holds_only_the_nodes_it_kept() -> void:
	var s := _Two.new()
	add_child(s)
	await physics_frames(2)
	var ms: Array = s.get_members()
	var freed: StructureMember = ms[0]
	var kept: StructureMember = ms[1]
	for m: StructureMember in ms:
		m.realise()
	check(not freed.resting() and freed.held_nodes() == 0, "awake: holds nothing out of the tree")
	freed.rest(true)
	kept.rest(false)
	check(freed.resting() and kept.resting(), "both at rest")
	check_eq(freed.held_nodes(), 0, "at rest with its nodes freed: none held")
	check_eq(kept.held_nodes(), 2, "at rest with its mesh and shape kept aside: two held")
	s.queue_free()
	await physics_frames(1)

