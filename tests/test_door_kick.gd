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
	var grew := k.bar.drawn_node().get_aabb().size - k.bar.size
	check(maxf(grew.x, maxf(grew.y, grew.z)) > 0.01, "the bar's bent behind it (%s)" % grew)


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


## Every face of the leaf's parts after the kicks, in the structure's space: [point, normal, part].
func _faces(d: DoorLeaf) -> Array:
	var k := d.kick
	var out := []
	var parts: Array = d.members.duplicate()
	if k.bar:
		parts.append(k.bar)
	for m: StructureMember in parts:
		if not is_instance_valid(m) or m.broken:
			continue
		var mi := m.drawn_node()
		var t: Transform3D = k._bar_rest if m == k.bar else d.rest_transform(m, k._rest_deg)
		var a := mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var part: StringName = &"bar" if m == k.bar else m.get_meta(&"door_part", &"")
		for i in vs.size():
			out.append([t * (mi.transform * vs[i]), (t.basis * (mi.transform.basis * ns[i])).normalized(), part])
	return out


## How far in a point stands (m the way the kicks drove it) and where on the leaf.
func _depth(k: DoorKick, s: Vector3) -> float:
	return (s - k.leaf.hinge).dot(k._rest_normal()) * k.way


## Sean, 2026-12-13: "if there's something behind it it can't show through". However far the planks
## are driven, the battens, the brace and the bar behind them are driven as far, and the straps and
## the pull in front of them never sink into them.
func test_nothing_behind_the_planks_shows_through() -> void:
	for seed in 3:
		var d := await _shack(300 + seed)
		var k := d.kick
		for i in 3:
			_kick(d, 0.6 + 0.15 * i, 0.8 + 0.3 * i)
		check(not k.burst, "seed %d: still standing" % seed)
		k.bend_all()
		var n := k._rest_normal() * k.way
		var faces := _faces(d)
		var front: Array = []  # (the planks' faces toward where they're driven, and away)
		var back: Array = []
		for f: Array in faces:
			if f[2] == &"plank":
				var c := (f[1] as Vector3).dot(n)
				if c > 0.7:
					front.append(f)
				elif c < -0.7:
					back.append(f)
		var worst := 0.0
		var what := ""
		for f: Array in faces:
			if f[2] == &"plank":
				continue
			var c := (f[1] as Vector3).dot(n)
			var ahead: bool = f[2] in [&"batten", &"brace", &"bar"]
			if (ahead and c > -0.7) or (not ahead and c < 0.7):
				continue  # (only the face against the planks)
			var at := k.uv(f[0])
			var dq := _depth(k, f[0])
			for g: Array in (front if ahead else back):
				if k.uv(g[0]).distance_to(at) > 0.03:
					continue
				var over := (_depth(k, g[0]) - dq) if ahead else (dq - _depth(k, g[0]))
				if over > worst:
					worst = over
					what = "%s at %s" % [f[2], at]
		print("  seed %d: the most a part sinks into the planks %.1f mm (%s)" % [seed, worst * 1000.0, what])
		check(worst < 0.004, "seed %d: nothing behind shows through (%.1f mm, %s)" % [seed, worst * 1000.0, what])
		after_each()
		await physics_frames(2)


## Something standing close behind the door (a crate, a man): the bend stops at it.
func test_the_bend_stops_at_what_stands_behind() -> void:
	var d := await _shack(5)
	var k := d.kick
	var n := k._rest_normal()
	var gap := 0.02
	# (way is set by the first kick: kick once, then stand the crate there)
	_kick(d, 0.8, 1.0)
	var s := d.hinge + d.dir_at(k._rest_deg) * k.width() * 0.75 + n * k._mid + n * k.way * ((k._reach.x if k.way > 0.0 else k._reach.y) + gap)
	s.y = d.y0 + 1.5
	var crate := StaticBody3D.new()
	crate.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.4, 0.5)
	cs.shape = box
	crate.add_child(cs)
	d.building.add_child(crate)
	crate.basis = Basis.looking_at(n, Vector3.UP)
	crate.position = s + n * k.way * 0.25
	await physics_frames(2)
	for i in 3:
		_kick(d, 0.75, 1.4)
	k.bend_all()
	check(not k.burst, "still standing")
	var most := -1.0
	for f: Array in _faces(d):
		var at := k.uv(f[0])
		if absf(at.y - 1.5) < 0.1 and absf(at.x - k.width() * 0.75) < 0.1:
			most = maxf(most, _depth(k, f[0]) - _depth(k, s))
	print("  the leaf's furthest part by the crate: %.1f mm past where it stood (the crate %.0f mm back)" % [most * 1000.0, gap * 1000.0])
	check(most > -0.015 and most < 0.002, "it came up against the crate and stopped (%.1f mm)" % (most * 1000.0))
	check(k.depth_at(k.width() * 0.75, 1.5) * k.way > gap + 0.01, "where, but for the crate, it would have gone on")


## The bend reads: the planks stand stepped against each other, and the faces turn to the light.
func test_the_planks_step_and_turn() -> void:
	var d := await _shack(7)
	var k := d.kick
	for i in 3:
		_kick(d, 0.7, 1.2)
	k.bend_all()
	var n := k._rest_normal() * k.way
	var step := 0.0
	var tilt := 0.0
	var by_plank := {}
	for p in k.planks:
		var m: StructureMember = p.m
		var t := d.rest_transform(m, k._rest_deg)
		var mi := m.drawn_node()
		var a := mi.mesh.surface_get_arrays(0)
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			var q: Vector3 = t * (mi.transform * a[Mesh.ARRAY_VERTEX][i])
			var nn: Vector3 = (t.basis * a[Mesh.ARRAY_NORMAL][i]).normalized()
			if nn.dot(n) < -0.7:
				tilt = maxf(tilt, rad_to_deg(acos(clampf(-nn.dot(n), -1.0, 1.0))))
			if nn.dot(n) > 0.7 or nn.dot(n) < -0.7:
				by_plank.get_or_add(m, []).append([k.uv(q), _depth(k, q), nn.dot(n) > 0.0])
	# Where two planks meet, at the same height and face, how far one stands from the next.
	var ps: Array = by_plank.keys()
	for i in ps.size():
		for j in range(i + 1, ps.size()):
			for a: Array in by_plank[ps[i]]:
				for c: Array in by_plank[ps[j]]:
					if a[2] == c[2] and (a[0] as Vector2).distance_to(c[0]) < 0.02:
						step = maxf(step, absf(float(a[1]) - float(c[1])))
	print("  planks stand %.1f mm proud of each other; faces turned %.1f deg" % [step * 1000.0, tilt])
	check(step > 0.004, "the planks are stepped, not one sheet (%.1f mm)" % (step * 1000.0))
	check(tilt > 3.0, "the bent faces turn to the light (%.1f deg)" % tilt)
