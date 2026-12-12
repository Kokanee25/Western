extends TestCase
## Day 2's way in at the doctor's (#1525; SheriffDies's lead, PlayerCarry's pick at a door): the
## whole-slice playtest stopped there with Earl dead inside the street door (his "E: take him up"
## caught the E meant for the door) and the doctor gone on into the back room without him. Walked,
## not put: Harlan's feet on the doctor's way in, over whatever lies on the floor.
## With two men down in the front room (stand-ins for Earl and the road's sheriff: one inside the
## street door, one in the hall's doorway) E at the door is the door's while you look at it and the
## man's when you look down at him, and you walk in over them to the sick room; a Harlan who's late
## finds the doctor waiting in the way, calling him through; a clean run still goes straight in.

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	for a: StringName in [&"move_forward", &"interact", &"shove", &"kick"]:
		Input.action_release(a)
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[0] == id).map(func(s: Array) -> String: return s[1])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## The valley, the sheriff's last day set up (care poor: the report's), the runner's word had.
func _scene() -> SheriffDies:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var m := valley.folk.start_sheriff_dies({"set_up": true, "care": "poor", "pace": 0.25}) as SheriffDies
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	if m == null or m.done:
		return null
	var came := await wait_until(func() -> bool: return m.state == &"go", 60 * 40)
	check(came, "the runner's word (%s)" % m.state)
	return m if came else null


## Harlan stood at `at` facing `look` (level, or pitched to look at it).
func _put(at: Vector3, look: Vector3, pitched := false) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var to := look - at
	p.rotation.y = atan2(-to.x, -to.z)
	var want := 0.0
	if pitched:
		var eye := p.camera.global_position
		var d := look - eye
		want = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	p.add_look(Vector2(0.0, want - p.get_pitch_degrees()))


## A man dead on the floor at the building's [x, z].
func _down(m: SheriffDies, id: String, xz: Array, yaw: float) -> HumanBody:
	var man := HumanBody.new()
	man.rng_seed = 900 + int(yaw * 10.0)
	man.person_id = StringName(id)
	man.has_gun = false
	man.enter(valley, m._local(xz, 0.05), yaw)
	await physics_frames(3)
	man.physiology._die(&"gunshot")
	man.go_limp()
	await physics_frames(40)
	return man


## Walk the way (keys, the view turned to each point) till there; false if not there in `max_s`.
func _walk(way: Array[Vector3], max_s: float) -> bool:
	var p := _player()
	for i in int(max_s * 60.0):
		while not way.is_empty() and Vector2(p.global_position.x - way[0].x, p.global_position.z - way[0].z).length() < 0.4:
			way.pop_front()
		if way.is_empty():
			Input.action_release(&"move_forward")
			return true
		var to := way[0] - p.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		Input.action_press(&"move_forward")
		await physics_frames(1)
	Input.action_release(&"move_forward")
	return false


## The doctor's own way in, from his door to your place by the cot.
func _way_in(m: SheriffDies) -> Array[Vector3]:
	var way: Array[Vector3] = []
	for ab: Array in m.data.lead:
		way.append(m._local(ab))
	way.append(m._local(m.data.you_spot))
	return way


func _tap_e() -> void:
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(3)


func test_bodies_on_the_front_room_floor() -> void:
	var m := await _scene()
	if m == null:
		return
	var p := _player()
	var earl := await _down(m, "earl_standin", [4.7, 0.9], 0.4)
	# (On the floor, clear of the inner doorway: at [4.62, 3.4] his fall broke its trim in some runs, and the
	# rubble jammed the way in: main's run 6582, the order of the shard's files before it.)
	var road := await _down(m, "road_sheriff_standin", [4.62, 2.8], 1.6)
	# At the street door, looking at it: E is the door's (a bang), not "take him up".
	var at_door := m._local([4.71, -0.35])
	_put(at_door, m._local([4.71, 0.4], 1.2))
	await physics_frames(20)
	var door := p.knock.door_here(true)
	check(not door.is_empty(), "at the doctor's door (%s)" % [p.global_position])
	check(p.carry.man_here() == null, "the door, not the man inside it, while you look at the door")
	var bangs := p.knock.count
	await _tap_e()
	check(not p.carry.carrying(), "E at the door didn't take him up")
	check_eq(p.knock.count, bangs + 1, "E at the door banged on it")
	# Looking down at him: E is his.
	_put(at_door, PlayerCarry.collar(earl), true)
	await physics_frames(2)
	check(p.carry.man_here() == earl, "looking down at him: E takes him up (%s)" % p.carry.man_here())
	check(not p.knock.claims_use(p), "and isn't a bang")
	_put(at_door, m._local([4.71, 0.4], 1.2))
	# The doctor at his door, his word; you follow him in over them both.
	var led := await wait_until(func() -> bool: return m.state == &"lead", 60 * 5)
	check(led, "the doctor at his door leads you in (%s)" % m.result())
	await physics_frames(60 * 3)
	var walked := await _walk(_way_in(m), 40.0)
	check(walked, "walked in over them (stopped at %s)" % [p.global_position])
	var in_room := await wait_until(func() -> bool: return m.state == &"room", 60 * 20)
	check(in_room, "the room's scene starts (%s)" % m.result())
	check(m.doctor.global_position.distance_to(m._local(m.data.doctor_spot)) < 1.0, "the doctor at his place by the cot")
	check(is_instance_valid(earl) and is_instance_valid(road), "the bodies stay where they lay")


func test_the_doctor_waits_for_a_late_harlan() -> void:
	var m := await _scene()
	if m == null:
		return
	var p := _player()
	_put(m._local([4.71, -3.0]), m.doctor.global_position)
	var led := await wait_until(func() -> bool: return m.state == &"lead", 60 * 5)
	check(led, "the doctor's word at his door (%s)" % m.result())
	# You stay out on the walk 40 s (the old lead gave you up at 40 and put him by the cot).
	await physics_frames(60 * 40)
	check_eq(m.state, &"lead", "still waiting for you")
	var spot := m._local(m.data.doctor_spot)
	check(m.doctor.global_position.distance_to(spot) > 1.0, "he's not gone on to the cot without you (%s)" % [m.doctor.global_position])
	check(_lines_of("doctor").has("Harlan. Back here, and be quick about it."), "he calls you through (%s)" % [_lines_of("doctor")])
	var waits_at := m.doctor.global_position
	await physics_frames(60 * 5)
	check(m.doctor.global_position.distance_to(waits_at) < 0.3, "and stands where he stopped")
	# You come: he goes on ahead of you; the room once you're by the cot.
	var walked := await _walk(_way_in(m), 40.0)
	check(walked, "walked in after him (stopped at %s)" % [p.global_position])
	var in_room := await wait_until(func() -> bool: return m.state == &"room", 60 * 20)
	check(in_room, "the room's scene starts (%s)" % m.result())
	check(m.doctor.global_position.distance_to(spot) < 1.0, "the doctor at his place by the cot")


func test_a_clean_run_goes_straight_in() -> void:
	var m := await _scene()
	if m == null:
		return
	var p := _player()
	_put(m._local([4.71, -3.0]), m.doctor.global_position)
	var led := await wait_until(func() -> bool: return m.state == &"lead", 60 * 5)
	check(led, "the doctor's word at his door (%s)" % m.result())
	await physics_frames(60 * 2)
	var walked := await _walk(_way_in(m), 30.0)
	check(walked, "walked in behind him (stopped at %s)" % [p.global_position])
	var in_room := await wait_until(func() -> bool: return m.state == &"room", 60 * 20)
	check(in_room, "the room's scene starts (%s)" % m.result())
	check(not _lines_of("doctor").any(func(l: String) -> bool: return l.begins_with("Harlan. Back here")), "no call: you were with him")
