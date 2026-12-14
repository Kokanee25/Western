extends TestCase
## Kicking a door in (#1882; Sean, 2026-12-11): Kett's shack door is a batten door of members
## (BattenDoor); each kick cracks it further (DoorKick and WoodFracture, #1914: the wood stays rigid,
## cracks along the grain lengthen and open, planks split), the bar goes on a kick inside the data's
## range, it bursts into plank-sized pieces torn through their fibres, and the same door kicked from
## three spots with three seeds breaks three different ways.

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


## The cracks in a part: how many, their length along it all told (m), their widest opening (m).
func _cracks(m: StructureMember) -> Vector3:
	var out := Vector3.ZERO
	for r: Dictionary in WoodFracture.on(m).get("list", []):
		out.x += 1.0
		out.y += float(r.b) - float(r.a)
		out.z = maxf(out.z, float(r.w))
	return out


func _all_cracks(d: DoorLeaf) -> Vector3:
	var out := Vector3.ZERO
	for m in d.members:
		var c := _cracks(m)
		out.x += c.x
		out.y += c.y
		out.z = maxf(out.z, c.z)
	return out


## Sean, 2026-12-14 (#1921): restraint. The first kick only rattles it; the second leaves one small
## crack near the boot; the third grows that crack (longer, wider) and the door loosens; never a shredded plank.
func test_each_kick_cracks_it_further() -> void:
	var d := await _shack(3)
	var k := d.kick
	var holds: Array[float] = []
	var seen: Array[Vector3] = []
	for i in 3:
		_kick(d)
		holds.append(k.hold)
		seen.append(_all_cracks(d))
	k.draw_all()
	print("  the hold %s; cracks (n, m long, widest m) %s" % [holds, seen])
	check(not k.burst, "three standing kicks don't burst a barred door")
	check(seen[0].x == 0.0, "the first kick only rattles it (%s)" % seen[0])
	check(seen[1].x >= 1.0 and seen[1].x <= 2.0, "the second leaves a small crack or two (%s)" % seen[1])
	check(seen[2].y > seen[1].y and seen[2].z >= seen[1].z, "the third grows it (m of cracks %s)" % [seen])
	check(seen[2].x <= 3.0 and seen[2].y < 0.9 and seen[2].z <= 0.009, "never shredded: few, short, narrow (%s)" % seen[2])
	check(holds[1] > holds[0] and holds[2] > holds[1], "the bar gives a little more each time: %s" % [holds])
	check(k._give > 0.0, "it loosens: it sits %.2f deg further in" % rad_to_deg(k._give))
	# Drawn: the torn faces in fresh wood beside the boards' own.
	var raw := 0
	for m in d.members:
		var mi := m.drawn_node()
		var f := mi.get_node_or_null(WoodFracture.RAW_NODE) as MeshInstance3D if mi else null
		if f and f.mesh and f.mesh.get_surface_count() > 0:
			raw += f.mesh.surface_get_array_len(0)
	check(raw > 20, "the crack's torn faces are drawn (%d vertices of fresh wood)" % raw)


## No plank bends (#1914): every face of a board lies flat, at most a strip set over rigid where it's
## split its whole length, a hair (`free_m`).
func test_no_plank_bends() -> void:
	var d := await _shack(4)
	var k := d.kick
	for i in 4:
		_kick(d, 0.6 + 0.1 * i, 0.8 + 0.25 * i)
	if k.burst:
		return
	k.draw_all()
	var limit := float(DoorKick.config().get("free_m", 0.006)) + 0.0005
	var worst := 0.0
	var flat_worst := 0.0
	for p in k.planks:
		var m: StructureMember = p.m
		var fa := WoodFracture.frame(m.size)
		var half := m.size[fa.z] * 0.5
		var whole := WoodFracture.split_at(m) == -INF
		var a := m.drawn_node().mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for q in vs:
			var off := absf(q[fa.z]) - half
			worst = maxf(worst, off)
			if whole:
				flat_worst = maxf(flat_worst, absf(off))
	print("  the most a board's face stands off its plane: %.2f mm (whole boards %.3f mm)" % [worst * 1000.0, flat_worst * 1000.0])
	check(worst <= limit, "no plank bends past %.1f mm (%.2f mm)" % [limit * 1000.0, worst * 1000.0])
	check(flat_worst < 0.0001, "a board not split through is dead flat (%.3f mm)" % (flat_worst * 1000.0))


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


## Sean, 2026-12-14 (#1921): "the most satisfying moment should be that heavy door suddenly giving way":
## only the hold breaks (the bar snapped or dropped off its torn bracket), the leaf swings in whole, its
## planks on it, bangs off what's behind it, rebounds a little and settles.
func test_only_the_hold_breaks_and_it_swings_in_whole() -> void:
	var ways := {}
	for seed in 4:
		var d := await _shack(200 + seed)
		var parts := d.members.size()
		var ids: Array = []
		for m in d.members:
			ids.append(m.member_id)
		_kick_in(d)
		var most := 0.0
		for i in 150:
			await physics_frames(1)
			most = maxf(most, d.deg)
		var whole := d.members.size() == parts and d.members.all(func(m: StructureMember) -> bool: return is_instance_valid(m) and not m.broken)
		var pieces := _pieces_of(d, ids)
		print("  seed %d: %s; swung to %.0f deg, settled at %.0f (max %.0f); leaf pieces %d" % [seed, d.kick.how, most, d.deg, d.max_deg, pieces.size()])
		ways[d.kick.how.bar] = true
		check(d.kick.burst and d.kick.bar.broken, "seed %d: the bar's gone (%s)" % [seed, d.kick.how.bar])
		check(whole and pieces.is_empty(), "seed %d: the leaf is whole, every part on it (%d of %d)" % [seed, d.members.size(), parts])
		check(most >= d.max_deg - 0.5, "seed %d: it swings in to what's behind it (%.0f)" % [seed, most])
		check(d.deg < most - 3.0 and d.deg > most - 40.0, "seed %d: rebounds a little and settles (%.0f off it)" % [seed, most - d.deg])
		check(not d.kick.moving(), "seed %d: at rest" % seed)
		after_each()
		await physics_frames(2)
	check(ways.size() == 2, "the bar snaps or its bracket tears, by the door (%s)" % [ways.keys()])


func test_never_the_same_twice() -> void:
	var ways := {}
	var firsts := {}
	for spot in [Vector2(0.55, 0.7), Vector2(0.8, 1.05), Vector2(0.92, 1.4)]:
		for seed in [11, 12, 13]:
			var d := await _shack(seed)
			var first := -1
			var kicks := 0
			for i in 12:
				_kick(d, spot.x, spot.y)
				kicks += 1
				if first < 0:
					for j in d.kick.planks.size():
						if WoodFracture.cracked(d.kick.planks[j].m):
							first = j
				if d.kick.burst:
					break
			var how := "%d|%d|%s|%.2f" % [first, kicks, d.kick.how.bar, _all_cracks(d).y]
			ways[how] = true
			firsts[first] = true
			check(kicks >= 3 and kicks <= 8, "spot %s seed %d: in the data's range from anywhere fair (%d)" % [spot, seed, kicks])
			after_each()
			await physics_frames(2)
	print("  %d ways out of 9; first planks to crack: %s" % [ways.size(), firsts.keys()])
	check(ways.size() >= 7, "three spots, three seeds: different breaks (%d of 9)" % ways.size())
	check(firsts.size() >= 2, "a different plank cracks first by where the boot lands: %s" % [firsts.keys()])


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
	_kick(d)
	var saved := d.to_dict()
	check(saved.has("kick") and int(saved.kick.kicks) == 3, "its kicks kept: %s" % [saved.get("kick")])
	var k2 := DoorKick.new()
	k2._setup(d, d.kick.bar)
	k2.from_dict(saved.kick)
	check(absf(k2.hold - d.kick.hold) < 0.001, "and put back as it was")
	# Its cracks: kept by its building, the same drawn again in a fresh one.
	var b := d.building
	var bd := b.to_dict()
	check((bd.get("cracks", {}) as Dictionary).size() >= 1, "its building keeps its cracked parts (%d)" % (bd.get("cracks", {}) as Dictionary).size())
	check(not Structure.untouched(bd) and b.maybe_changed(), "a save asks for it")
	var want := {}
	for m in d.members:
		if WoodFracture.cracked(m):
			want[m.member_id] = [WoodFracture.on(m).duplicate(true), m.drawn_node().mesh.surface_get_array_len(0)]
	after_each()
	await physics_frames(2)
	var d2 := await _shack(9)
	d2.building.from_dict(bd)
	var same := 0
	for m in d2.members:
		if want.has(m.member_id):
			var w: Array = want[m.member_id]
			if str(WoodFracture.on(m)) == str(w[0]) and m.drawn_node().mesh.surface_get_array_len(0) == int(w[1]):
				same += 1
	check(same == want.size() and same > 0, "loaded, every cracked part is as it was (%d of %d)" % [same, want.size()])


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
		k.draw_all()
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


## The cracks read as wood (#1914): along the grain (long, wandering little across it), some branching,
## some open wide enough to see through, torn fibres standing out of them.
func test_the_cracks_follow_the_grain() -> void:
	var d := await _shack(7)
	var k := d.kick
	for i in 3:
		_kick(d, 0.7, 1.2)
	k.draw_all()
	var n := 0
	var straight := 0
	var lens: Array[float] = []
	for m in d.members:
		var fa := WoodFracture.frame(m.size)
		var L := m.size[fa.x]
		for r: Dictionary in WoodFracture.on(m).get("list", []):
			n += 1
			var long := float(r.b) - float(r.a)
			lens.append(snappedf(long, 0.01))
			var across := absf(WoodFracture._x(r, float(r.b)) - WoodFracture._x(r, float(r.a)))
			if across < long * 0.2:
				straight += 1
	print("  %d cracks, along the grain %d; lengths %s" % [n, straight, lens])
	check(n >= 1 and n <= 4 and straight == n, "the cracks run along the grain (%d of %d)" % [straight, n])
	var distinct := {}
	for x in lens:
		distinct[x] = true
	check(distinct.size() >= mini(n, 3), "of different lengths, not one crack copied (%s)" % [lens])


## Your own kick at the shack's door (#1914): the boot's contact, the cracks, the dust and the noise
## all on the one frame; one hit-stop; the cracks drawn before the hit-stop lets go.
func test_contact_cracks_dust_and_noise_on_one_frame() -> void:
	var d := await _shack()
	var k := d.kick
	_kick(d)  # (the first only rattles it, #1921: the player's is the second, the one that cracks it)
	await physics_frames(30)
	var dir := (d.building.global_transform.basis * k.normal()).normalized()
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	var face := k.face_point(0.8, 1.0)
	var player: Player = load("res://scenes/player.tscn").instantiate()
	lab.add_child(player)
	player.global_position = Vector3(face.x, d.building.global_position.y + d.y0, face.z) - dir * 0.95
	player.global_basis = Basis.looking_at(dir)
	await physics_frames(10)
	var at := {}
	var planks: Array = d.kick.planks.map(func(p: Dictionary) -> StructureMember: return p.m)
	var cracked := func() -> bool: return planks.any(func(m: StructureMember) -> bool: return WoodFracture.cracked(m))
	var puffs := func() -> int: return lab.find_children("*", "GPUParticles3D", false, false).size()
	var puffs0: int = puffs.call()
	# (the frame it lands: what the door shows is looked at as the boot's contact is told)
	var on_land := func(i: Dictionary) -> void:
		if i.has("door") and not at.has("land"):
			at.land = Engine.get_physics_frames()
			if cracked.call():
				at.cracks = at.land
			if puffs.call() > puffs0:
				at.dust = at.land
	var on_noise := func(_p: Vector3, _r: float, kind: StringName, _by: Node) -> void:
		if kind == &"crash" and not at.has("noise"):
			at.noise = Engine.get_physics_frames()
	player.shove.landed.connect(on_land)
	Events.noise.connect(on_noise)
	var stops := player.shove.hit_stops
	player.shove._start(&"kick")
	var drawn := -1
	for i in 90:
		await physics_frames(1)
		var now := Engine.get_physics_frames()
		if not at.has("cracks") and cracked.call():
			at.cracks = now
		if not at.has("dust") and puffs.call() > puffs0:
			at.dust = now
		if drawn < 0 and planks.any(func(m: StructureMember) -> bool:
				var mi := WoodFracture.mesh_of(m)
				return mi != null and mi.has_node(WoodFracture.RAW_NODE)):
			drawn = now
		if drawn >= 0 and at.has("land"):
			break
	player.shove.landed.disconnect(on_land)
	Events.noise.disconnect(on_noise)
	print("  frames: landed %s, cracks %s, dust %s, noise %s, drawn %s; hit-stop %.0f ms" % [at.get("land"), at.get("cracks"),
			at.get("dust"), at.get("noise"), drawn, (player.shove.tuning.hit_stop + player.shove.tuning.hit_stop_hard) * 1000.0])
	check(at.has("land"), "the kick lands on the door")
	check(at.get("cracks") == at.get("land") and at.get("dust") == at.get("land") and at.get("noise") == at.get("land"),
			"contact, cracks, dust and noise on one frame")
	check(player.shove.hit_stops - stops == 1, "one hit-stop")
	var stop_frames := ceili(player.shove.tuning.hit_stop * 60.0) + 1
	check(drawn >= 0 and drawn - int(at.get("land", 0)) <= stop_frames, "the cracks drawn within the hit-stop (%d frames)" % (drawn - int(at.get("land", 0))))
	player.queue_free()
