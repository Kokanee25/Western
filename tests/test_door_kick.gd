extends TestCase
## Kicking a door in (#1882; Sean, 2026-12-11): Kett's shack door is a batten door of members
## (BattenDoor); each kick drives it further in (DoorKick: the bar bending, planks bowing and splitting),
## the bar goes on a kick inside the data's range, it bursts into plank-sized pieces, and the same door
## kicked from three spots with three seeds breaks three different ways.

const Lab := preload("res://experiments/building_lab/lab.gd")
const SHACK := "res://config/buildings/line_shack.json"

var lab: Node3D
var _seed_was := 0


func before_each() -> void:
	_seed_was = DoorKick.play_seed


func after_each() -> void:
	DoorKick.play_seed = _seed_was
	if lab:
		lab.queue_free()
		lab = null
	await physics_frames(2)


## The shack built, its door shut and barred, hung as the cabin hangs it.
func _shack(seed := 1) -> DoorLeaf:
	DoorKick.play_seed = seed
	Lab.spec_path = SHACK
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	var b: Structure = lab.building
	b.call(&"shut_door", true)
	await physics_frames(2)
	var first := b.get_member(StringName("%s/front/door_shut" % b.structure_id))
	var bar := b.get_member(StringName("%s/front/door_bar" % b.structure_id))
	return DoorKick.hung(b, first, bar)


## A sound standing kick straight in, at `across` of its width from the hinge, the boot `v` m up.
func _kick(d: DoorLeaf, across := 0.8, v := 1.0, joules := 686.0, slant := 0.0) -> Dictionary:
	var k := d.kick
	var n := (d.building.global_transform.basis * k.normal()).normalized()
	var dir := n.rotated(Vector3.UP, deg_to_rad(slant))
	return k.take(k.face_point(across, v), dir, joules, d.building.global_position.y + d.y0 + v)


func _kick_in(d: DoorLeaf, across := 0.8, v := 1.0, most := 12) -> int:
	for i in most:
		_kick(d, across, v)
		if d.kick.burst:
			return i + 1
	return -1


func _pieces_of(d: DoorLeaf, ids: Array) -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	for rb: Node in get_tree().get_nodes_in_group(&"rubble"):
		for id: Variant in rb.get_meta(&"members", []):
			if ids.has(id):
				out.append(rb as RigidBody3D)
				break
	return out


func test_kett_s_door_is_a_batten_door_of_members() -> void:
	var d := await _shack()
	check(d != null, "the shack's door hangs as a leaf")
	if d == null:
		return
	var kinds := {}
	for m in d.members:
		var what := String(m.get_meta(&"door_part", "?"))
		kinds[what] = int(kinds.get(what, 0)) + 1
	print("  the door: %s" % [kinds])
	check(int(kinds.get("plank", 0)) >= 3, "planks side by side (%s)" % [kinds])
	check(int(kinds.get("batten", 0)) >= 2 and int(kinds.get("brace", 0)) >= 1, "battens and a Z brace (%s)" % [kinds])
	check(int(kinds.get("strap", 0)) == 2 and int(kinds.get("pull", 0)) == 1, "two strap hinges and a pull (%s)" % [kinds])
	var b := d.building
	for m in d.members:
		check(b.has_load_path(m.member_id), "%s hangs on something" % m.member_id)
	check(d.kick.bar != null and d.kick.hold_kind == &"bar", "barred: the bar holds it")


func test_each_kick_drives_it_further_in() -> void:
	var d := await _shack(3)
	var k := d.kick
	var plank: StructureMember = null
	for m in d.members:
		if m.get_meta(&"door_part", &"") == &"plank" and not m.has_meta(&"leaf_parts"):
			plank = m
	var before := k.depth_at(k.width() * 0.85, k.hold_v())
	var mesh_before := plank.drawn_node().get_aabb()
	var holds: Array[float] = []
	var depths: Array[float] = []
	for i in 3:
		_kick(d)
		holds.append(k.hold)
		depths.append(k.depth_at(k.width() * 0.85, k.hold_v()))
	k.bend_all()
	print("  the hold %s; in at the latch %s m" % [holds, depths])
	check(not k.burst, "three standing kicks don't burst a barred door")
	check(depths[0] > before and depths[1] > depths[0] and depths[2] > depths[1], "each kick drives it further in: %s" % [depths])
	check(holds[1] > holds[0] and holds[2] > holds[1], "the bar gives a little more each time: %s" % [holds])
	check(depths[2] > 0.03, "you see it: it's in %.0f mm at the latch" % (depths[2] * 1000.0))
	var mesh_after := plank.drawn_node().get_aabb()
	check(mesh_after.size.z > mesh_before.size.z + 0.01 or mesh_after.size.x > mesh_before.size.x + 0.01,
			"its planks are drawn bowed (the member's own mesh: %s -> %s)" % [mesh_before.size, mesh_after.size])
	# The bar bends with it, its mesh too.
	check(k.bar.drawn_node().get_aabb().size.length() > k.bar.size.length() + 0.005, "the bar's bent behind it")


func test_the_bar_goes_on_a_kick_in_the_range() -> void:
	var counts: Array[int] = []
	for seed in 6:
		var d := await _shack(100 + seed)
		var n := _kick_in(d, 0.75 + 0.04 * seed, 0.9 + 0.05 * seed)
		counts.append(n)
		check(d.kick.bar.broken, "seed %d: the bar's broken or down" % seed)
		after_each()
		await physics_frames(2)
	print("  kicks to burst it: %s" % [counts])
	for n in counts:
		check(n >= 4 and n <= 6, "a barred door takes 4-6 good kicks (%d)" % n)


func test_it_bursts_into_planks_never_chips() -> void:
	var least := float(DoorKick.config().get("min_piece_m", 0.3))
	for seed in 4:
		var d := await _shack(200 + seed)
		var ids: Array = []
		for m in d.members:
			ids.append(m.member_id)
		ids.append(d.kick.bar.member_id)
		_kick_in(d)
		await physics_frames(90)
		var pieces := _pieces_of(d, ids)
		var smallest := INF
		for rb in pieces:
			# A piece is a body (a plank with its pull screwed on is one piece): its longest side.
			var longest := 0.0
			for c in rb.get_children():
				if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
					var sz := ((c as CollisionShape3D).shape as BoxShape3D).size
					longest = maxf(longest, maxf(sz.x, maxf(sz.y, sz.z)))
			smallest = minf(smallest, longest)
		print("  seed %d: %d pieces, %s; the shortest %.2f m" % [seed, pieces.size(), d.kick.how, smallest])
		check(pieces.size() >= 2, "seed %d: it comes away in pieces (%d)" % [seed, pieces.size()])
		check(smallest >= least - 0.001, "seed %d: none shorter than %.2f m (%.2f)" % [seed, least, smallest])
		var open := d.kick.burst and (d.members.is_empty() or d.deg > 30.0 or bool(d.kick.how.torn))
		check(open, "seed %d: the way's open (swung in %.0f deg, torn %s)" % [seed, d.deg, d.kick.how.torn])
		after_each()
		await physics_frames(2)


func test_never_the_same_twice() -> void:
	var ways := {}
	var firsts := {}
	for spot in [Vector2(0.55, 0.7), Vector2(0.8, 1.05), Vector2(0.92, 1.4)]:
		for seed in [11, 12, 13]:
			var d := await _shack(seed)
			var first := -1
			var kicks := 0
			for i in 12:
				var r := _kick(d, spot.x, spot.y)
				kicks += 1
				if first < 0 and not (r.split as Array).is_empty():
					first = int(r.split[0])
				if d.kick.burst:
					break
			var how := "%d|%d|%s|%s|%s" % [first, kicks, d.kick.how.bar, d.kick.how.torn, d.kick.how.planks]
			ways[how] = true
			firsts[first] = true
			check(kicks >= 3 and kicks <= 8, "spot %s seed %d: in the data's range from anywhere fair (%d)" % [spot, seed, kicks])
			after_each()
			await physics_frames(2)
	print("  %d ways out of 9; first planks to split: %s" % [ways.size(), firsts.keys()])
	check(ways.size() >= 7, "three spots, three seeds: different breaks (%d of 9)" % ways.size())
	check(firsts.size() >= 2, "a different plank goes first by where the boot lands: %s" % [firsts.keys()])


func test_a_kick_from_the_side_counts_less() -> void:
	var d := await _shack(5)
	var square: float = _kick(d).worth
	var side: float = _kick(d, 0.8, 1.0, 686.0, 60.0).worth
	check(side < square * 0.4, "60 degrees off its face: %.2f of a sound kick against %.2f" % [side, square])
	var hinge: float = _kick(d, 0.12, 1.0).worth
	check(hinge < square * 0.85, "at the hinge side less: %.2f" % hinge)


func test_an_unbarred_door_goes_sooner() -> void:
	DoorKick.play_seed = 7
	Lab.spec_path = SHACK
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	var b: Structure = lab.building
	b.call(&"shut_door", false)
	await physics_frames(2)
	var d := DoorKick.hung(b, b.get_member(StringName("%s/front/door_shut" % b.structure_id)))
	var n := _kick_in(d)
	check(n >= 1 and n <= 3, "on its latch it goes in 1-3 sound kicks (%d)" % n)


func test_a_kicked_door_s_damage_is_saved() -> void:
	var d := await _shack(9)
	_kick(d)
	_kick(d)
	var saved := d.to_dict()
	check(saved.has("kick") and int(saved.kick.kicks) == 2, "its kicks kept: %s" % [saved.get("kick")])
	var k2 := DoorKick.new()
	k2._setup(d, d.kick.bar)
	k2.from_dict(saved.kick)
	check(absf(k2.hold - d.kick.hold) < 0.001 and absf(k2.bow - d.kick.bow) < 0.0001, "and put back as it was")
