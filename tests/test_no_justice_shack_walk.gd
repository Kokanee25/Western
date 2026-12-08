extends TestCase
## #1091's must (#1250): in the line shack, the front door kicked in, Joe walks from the door down the
## west lane, through the back storeroom's door (shut by Kett; Joe lifts its latch) to Kett, ten runs
## with the door's pieces wherever they land (each run kicked from a different spot along the door,
## the shack's own dice seeded anew). He gets there on his own feet every time: never stuck on the
## sill or the pieces (the cabin's step-over fallbacks, "Joe over the ...", never fire).

var holder: Node
var valley: Node


func after_each() -> void:
	StoryState.clear()
	var p := _player()
	if p:
		p.input_enabled = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3, look_at := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if look_at != Vector3.INF:
		var to := look_at - at
		p.rotation.y = atan2(-to.x, -to.z)


## Near `at` (within `most_m`), a spot with none of the door's pieces within 0.6 m and room to stand
## (Player.clear_spot_near): put on or into a loose board, you shove it and it comes back at you
## (#1402's CI: a 7.7 kg board, a broken foot and pelvis, out cold). `at` if there's none.
func _clear_of_pieces(at: Vector3, most_m: float) -> Vector3:
	var p := _player()
	var pieces := get_tree().get_nodes_in_group(&"rubble").filter(func(n: Node) -> bool: return n is Node3D and n.is_inside_tree())
	for r: float in [0.0, 0.3, 0.6, 0.9, 1.25]:
		if r > most_m:
			break
		var n := 1 if r == 0.0 else 12
		for i in n:
			var a := TAU * float(i) / float(n)
			var c := p.clear_spot_near(at + Vector3(cos(a), 0.0, sin(a)) * r, 0.0)
			var near := pieces.any(func(b: Node3D) -> bool: return _flat_to_piece(b, c) < 0.6)
			if not near and absf(c.y - at.y) < 0.08:
				return c
	return at


## How far (flat) `c` is from the nearest edge of a piece's boxes, not its middle (#1707's CI, run 9: a
## 7.7 kg door board whose middle was 0.66 m off reached under the spot, and put beside it you shoved it,
## a broken foot). Its middle for a piece with no box.
func _flat_to_piece(b: Node3D, c: Vector3) -> float:
	var best := Vector2(b.global_position.x - c.x, b.global_position.z - c.z).length()
	var boxed := false
	for cs in b.get_children():
		if not (cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D):
			continue
		var t := (cs as CollisionShape3D).global_transform
		var h := ((cs as CollisionShape3D).shape as BoxShape3D).size * 0.5
		var l := t.affine_inverse() * Vector3(c.x, t.origin.y, c.z)
		var q := t * l.clamp(-h, h)
		var d := Vector2(q.x - c.x, q.z - c.z).length()
		best = d if not boxed else minf(best, d)
		boxed = true
	return best


func _start() -> NoJusticeCabin:
	# The last run's valley out first (#1402's CI: they were all kept, ten valleys stacked in one physics
	# space, and `_player()` found run 0's player; on CI's slower machine Joe or Kett was freed mid-run 2).
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	return Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25}) as NoJusticeCabin


func _kick_in(m: NoJusticeCabin, side: float) -> void:
	var p := _player()
	var along := m.shack.global_basis.x * side
	var door := m.hideout._shack_door(0.0) + along
	for i in 6:
		if m.door_open():
			break
		_put(m.hideout._shack_door(0.75) + along, door + Vector3.UP * 0.8)
		p.add_look(Vector2(0.0, -8.0 - p.get_pitch_degrees()))
		await physics_frames(2)
		var was := m.kicks
		p.shove.wants = &"kick"
		await wait_until(func() -> bool: return m.kicks > was or p.shove.move == &"", 90)
		await wait_until(func() -> bool: return p.shove.move == &"", 120)
		await physics_frames(20)


func test_joe_walks_from_the_door_to_kett_ten_times() -> void:
	var reached := 0
	var sides := [0.0, 0.3, -0.3, 0.15, -0.15, 0.4, -0.4, 0.05, -0.25, 0.25]
	for run in 10:
		var m := await _start()
		check(m != null and not m.done, "run %d starts" % run)
		if m == null:
			return
		(m.shack.get(&"_rng") as RandomNumberGenerator).seed = 7000 + run * 31
		var out_cold := [false]
		_player().wounds.knocked_out.connect(func() -> void: out_cold[0] = true)
		check(m.hideout.in_storeroom(m.kett.global_position), "run %d: Kett hides in the storeroom" % run)
		check(m.store_shut(), "run %d: he's pulled its door to" % run)
		await _kick_in(m, sides[run])
		check(m.door_open(), "run %d: the door's in (%s)" % [run, m.result()])
		await physics_frames(60)  # (the pieces down)
		# In (he gives up), then aside by the east wall, out of the lane.
		# (Put where the door's pieces leave room to stand, as you'd step in among them: put into a 7.7 kg
		# board, #1402's CI threw you off it, a broken foot and pelvis, out cold, and Joe sent off in the hours.)
		var in_at := _clear_of_pieces(m._local([2.1, 1.3]), 1.25)
		check(m.hideout.in_shack(in_at), "run %d: a clear spot in the shack (%s)" % [run, in_at])
		_put(in_at, m.kett.global_position)
		await physics_frames(10)
		var aside := _clear_of_pieces(m._local([3.0, 1.0]), 0.9)
		_put(aside, m.kett.global_position)
		var got := await wait_until(func() -> bool: return m.state == &"ask" or m.done or not is_instance_valid(m.joe) \
				or not is_instance_valid(m.kett), 60 * 45)
		if not is_instance_valid(m.joe) or not is_instance_valid(m.kett):
			# (#1402's CI, run 2: you put into the door's pieces, out cold, and in the hours Joe sent off his way)
			check(false, "run %d: %s freed in state %s (%s)" % [run, "Joe" if not is_instance_valid(m.joe) else "Kett",
					m.state, m.timeline.slice(-14)])
			return
		var d := NoJusticeCabin._flat(m.joe.global_position, m.kett.global_position)
		var hops := m.timeline.filter(func(e: Array) -> bool: return String(e[1]).begins_with("Joe over the"))
		# (he asks from his place 0.8 m short of Kett, within 0.5 of it: NoJusticeCabin's knife step; in the
		# storeroom's doorway) Then the shake: he goes on to Kett with the knife (in reach: 0.95 m).
		var asked_d := d
		if got and m.state == &"ask":
			var p := _player()
			for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
				p.add_look(Vector2(12.0 * k, 0.0))
				await physics_frames(3)
			got = await wait_until(func() -> bool: return m.stabs > 0 or m.done, 60 * 30)
			d = NoJusticeCabin._flat(m.joe.global_position, m.kett.global_position)
			hops = m.timeline.filter(func(e: Array) -> bool: return String(e[1]).begins_with("Joe over the"))
		# (A piece of the door may bruise you as it goes in; never more: #1402's CI, put among them, out cold.)
		var hurt := String(_player().wounds.last_hurt.get("words", ""))
		check(not out_cold[0] and not hurt.contains("broken"), "run %d: not knocked out or broken by the pieces (%s)" % [run, hurt])
		var ok := got and m.stabs > 0 and d < 0.95 and hops.is_empty() and not m.store_shut()
		print("  run %d (kicked at %+.2f): %s, asked %.2f m from Kett, at the knife %.2f m (in the storeroom %s), its door shut %s, step-overs %d" % [
				run, sides[run], m.state, asked_d, d, m.hideout.in_storeroom(m.joe.global_position), m.store_shut(), hops.size()])
		check(ok, "run %d: Joe walked to Kett (%s; %.2f m; %s)" % [run, m.state, d, hops])
		if ok:
			reached += 1
		await after_each()
	print("  Joe reached Kett %d of 10" % reached)
	check(reached == 10, "every run (%d of 10)" % reached)
