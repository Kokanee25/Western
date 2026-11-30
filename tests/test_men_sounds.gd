extends TestCase
## MenSounds (combat C6, #1375): what you hear of other men. Each sound plays at the man's place
## (his feet, his gun, his body, what he dropped) and is muffled with a wall between him and you.

var world: Node3D
var ears: Camera3D


func before_each() -> void:
	var holder := get_viewport().get_node_or_null(^"GameAudio")
	if holder != null:
		for c: Node in holder.get_children():
			if c is AudioStreamPlayer3D:
				(c as AudioStreamPlayer3D).stop()
				c.free()
	world = Node3D.new()
	add_child(world)
	_box(Vector3(0, -0.5, 0), Vector3(200, 1, 200))  # the ground
	ears = Camera3D.new()
	world.add_child(ears)
	ears.make_current()
	await physics_frames(2)


func after_each() -> void:
	for group: StringName in [&"spent_cases", &"dropped_guns", &"glass_shards"]:
		for n in get_tree().get_nodes_in_group(group):
			n.queue_free()
	world.queue_free()
	await physics_frames(2)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	b.add_child(shape)
	world.add_child(b)
	b.global_position = at
	return b


## The man at the origin, heard from 4 m east in the open, or from 10 m east with a wall at 5 m.
func _listen(walled: bool) -> void:
	if walled:
		_box(Vector3(5, 2, 0), Vector3(0.2, 4, 40))
		ears.global_position = Vector3(10, 1.6, 0)
	else:
		ears.global_position = Vector3(4, 1.6, 0)
	await physics_frames(2)


func _man(holstered := true, brain := false) -> HumanBody:
	var man := HumanBody.new()
	man.start_holstered = holstered
	if brain:
		var b := OutlawBrain.new()
		b.name = "Brain"
		man.add_child(b)
	man.enter(world, Vector3.ZERO)
	return man


## The placed sounds playing (or on their way) whose stream is one of `ids`.
func _heard(ids: Array) -> Array[AudioStreamPlayer3D]:
	var streams := ids.map(func(id: StringName) -> AudioStream: return SynthSounds.get_sound(id))
	var out: Array[AudioStreamPlayer3D] = []
	var holder := get_viewport().get_node_or_null(^"GameAudio")
	if holder == null:
		return out
	for c: Node in holder.get_children():
		var p := c as AudioStreamPlayer3D
		if p != null and not p.is_queued_for_deletion() and p.stream in streams:
			out.append(p)
	return out


func _steps(surface: String) -> Array:
	return range(4).map(func(i: int) -> StringName: return StringName("step_%s_%d" % [surface, i]))


## Walks him north `frames` ticks at `speed`, keeping what each step heard was as it started (its
## place, bus and level: a step's player frees itself when done).
func _walk(man: HumanBody, speed: float, frames: int, ids: Array) -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	var seen := {}
	for i in frames:
		man.walk_to(Vector3(0, 0, -30), speed, 1.0 / Engine.physics_ticks_per_second)
		await physics_frames(1)
		for p in _heard(ids):
			if not seen.has(p.get_instance_id()):
				seen[p.get_instance_id()] = true
				got.append({"at": p.global_position, "bus": p.bus, "db": p.volume_db, "man": man.global_position})
	return got


func _check_at(p: Variant, where: Vector3, within: float, what: String, walled: bool) -> void:
	var at: Vector3 = p.at if p is Dictionary else (p as AudioStreamPlayer3D).global_position
	var bus: StringName = p.bus if p is Dictionary else (p as AudioStreamPlayer3D).bus
	check(at.distance_to(where) < within, "%s at its place (%s, %s)" % [what, at.snappedf(0.01), where.snappedf(0.01)])
	check_eq(bus, &"Muffled" if walled else &"Master", "%s %s" % [what, "muffled through the wall" if walled else "heard in the open"])


func _steps_case(walled: bool) -> void:
	await _listen(walled)
	var man := _man()
	await physics_frames(2)
	var walks := await _walk(man, 1.4, 90, _steps("dirt"))
	check(walks.size() >= 2, "his steps on the dirt are heard walking (%d)" % walks.size())
	if walks.is_empty():
		return
	var p: Dictionary = walks.back()
	_check_at(p, p.man, 1.2, "his step", walled)
	var runs := await _walk(man, 4.0, 60, _steps("dirt"))
	check(not runs.is_empty() and float(runs.back().db) > float(p.db), "louder running than walking")


func test_his_steps_on_the_dirt() -> void:
	await _steps_case(false)


func test_his_steps_through_a_wall() -> void:
	await _steps_case(true)


func test_his_steps_on_boards() -> void:
	# A floor of boards, a hand high (a porch, a boardwalk).
	var floor := StructureMember.new()
	floor.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4, 0.1, 40)
	cs.shape = bs
	floor.add_child(cs)
	world.add_child(floor)
	floor.global_position = Vector3(0, 0.05, -10)
	await _listen(false)
	var man := _man()
	man.global_position = Vector3(0, 0.1, 0)
	await physics_frames(2)
	var got := await _walk(man, 1.4, 90, _steps("boards"))
	check(got.size() >= 2, "on boards, the boards' knock (%d)" % got.size())


func _hammer_case(walled: bool) -> void:
	await _listen(walled)
	var man := _man(true)
	await physics_frames(3)
	man.draw_gun()
	var cock: Array[AudioStreamPlayer3D] = []
	for i in 10:
		await physics_frames(1)
		cock = _heard([&"cock"])
		if not cock.is_empty():
			break
	check_eq(cock.size(), 1, "the hammer back as he draws")
	if cock.size() == 1:
		_check_at(cock[0], man.held_gun.global_position, 0.3, "the hammer", walled)


func test_the_hammer_as_he_draws() -> void:
	await _hammer_case(false)


func test_the_hammer_through_a_wall() -> void:
	await _hammer_case(true)


func _reload_case(walled: bool) -> void:
	await _listen(walled)
	var man := _man(false, true)
	var brain := man.get_node(^"Brain") as OutlawBrain
	await physics_frames(3)
	brain.reload_seconds = 1.5
	brain.rounds = 2
	brain._reload_left = 1.5
	var cases_before := get_tree().get_nodes_in_group(&"spent_cases").size()
	var seen := {}
	for i in int(2.2 * Engine.physics_ticks_per_second):
		await physics_frames(1)
		for id: StringName in [&"gate", &"ratchet", &"insert", &"case_dirt"]:
			for p in _heard([id]):
				if not seen.has(p):
					seen[p] = id
	var count := func(id: StringName) -> int: return seen.values().count(id)
	check_eq(brain.rounds, brain.rounds_per_load, "loaded")
	check_eq(count.call(&"gate"), 2, "the gate open, then shut")
	check_eq(count.call(&"insert"), 3, "a round going in for each he'd fired")
	check_eq(get_tree().get_nodes_in_group(&"spent_cases").size() - cases_before, 3, "three spent cases knocked out")
	check(count.call(&"case_dirt") >= 1, "a case heard landing on the dirt (%d)" % count.call(&"case_dirt"))
	for p: Variant in seen:
		if is_instance_valid(p):
			_check_at(p as AudioStreamPlayer3D, man.global_position + Vector3.UP * 0.6, 1.6, String(seen[p]), walled)
			break


func test_his_reload_and_the_cases() -> void:
	await _reload_case(false)


func test_his_reload_through_a_wall() -> void:
	await _reload_case(true)


func _fall_case(walled: bool) -> void:
	await _listen(walled)
	var man := _man(false)
	await physics_frames(3)
	man.go_limp()
	var fell := {}
	var gun := {}
	man.drop_gun()
	for i in int(2.0 * Engine.physics_ticks_per_second):
		await physics_frames(1)
		for p in _heard([&"body_fall_dirt"]):
			if fell.is_empty():
				fell = {"at": p.global_position, "bus": p.bus, "where": (man.parts[&"pelvis"] as Node3D).global_position}
		for p in _heard([&"gun_drop_dirt"]):
			if gun.is_empty() and man.dropped_gun != null:
				gun = {"at": p.global_position, "bus": p.bus, "where": man.dropped_gun.global_position}
	check(not fell.is_empty(), "his body heard going down on the dirt")
	if not fell.is_empty():
		_check_at(fell, fell.where, 0.8, "his body", walled)
	check(not gun.is_empty(), "his gun heard landing")
	if not gun.is_empty():
		_check_at(gun, gun.where, 0.6, "the gun", walled)


func test_a_body_and_a_gun_going_down() -> void:
	await _fall_case(false)


func test_a_body_going_down_through_a_wall() -> void:
	await _fall_case(true)


func _glass_case(walled: bool) -> void:
	await _listen(walled)
	for z in range(0, 6):
		var shard := Node3D.new()
		shard.add_to_group(&"glass_shards")
		world.add_child(shard)
		shard.global_position = Vector3(0, 0.01, -0.5 * z)
	var man := _man()
	await physics_frames(2)
	var got := await _walk(man, 1.4, 90, [&"glass_crunch"])
	check(not got.is_empty(), "glass crunching under his boots")
	if not got.is_empty():
		_check_at(got[0], Vector3(0, 0, -1.5), 2.0, "the glass", walled)


func test_glass_underfoot() -> void:
	await _glass_case(false)


func test_glass_underfoot_through_a_wall() -> void:
	await _glass_case(true)


func test_two_sizes_of_room() -> void:
	# A cell 3.6 x 3.6 and a bar room 12 x 10, each roofed and walled round; the street outside.
	for r: Array in [[Vector3(-20, 0, 0), Vector3(3.6, 3, 3.6)], [Vector3(20, 0, 0), Vector3(12, 4, 10)]]:
		var c: Vector3 = r[0]
		var s: Vector3 = r[1]
		_box(c + Vector3(0, s.y + 0.1, 0), Vector3(s.x + 0.4, 0.2, s.z + 0.4))
		_box(c + Vector3(s.x * 0.5 + 0.1, s.y * 0.5, 0), Vector3(0.2, s.y, s.z + 0.4))
		_box(c + Vector3(-s.x * 0.5 - 0.1, s.y * 0.5, 0), Vector3(0.2, s.y, s.z + 0.4))
		_box(c + Vector3(0, s.y * 0.5, s.z * 0.5 + 0.1), Vector3(s.x + 0.4, s.y, 0.2))
		_box(c + Vector3(0, s.y * 0.5, -s.z * 0.5 - 0.1), Vector3(s.x + 0.4, s.y, 0.2))
	await physics_frames(2)
	check_eq(GameAudio.room(world, Vector3(-20, 1.5, 0)), &"small", "the cell rings small")
	check_eq(GameAudio.room(world, Vector3(20, 1.5, 0)), &"big", "the bar room rings big")
	check_eq(GameAudio.room(world, Vector3(0, 1.5, 0)), &"", "the street: outdoors")
	ears.global_position = Vector3(-20.5, 1.6, 0)
	check_eq(GameAudio.play(world, &"cock", Vector3(-19.5, 1.5, 0)).bus, &"RoomSmall", "in the cell: its own short ring")
	ears.global_position = Vector3(0, 1.6, 0)
	check_eq(GameAudio.play(world, &"cock", Vector3(-19.5, 1.5, 0)).bus, &"RoomSmallMuffled", "from the street, through its wall")
	check(AudioServer.get_bus_index(&"RoomSmall") >= 0 and AudioServer.get_bus_index(&"Room") >= 0, "both rooms' buses made")
	var small := AudioServer.get_bus_effect(AudioServer.get_bus_index(&"RoomSmall"), 0) as AudioEffectReverb
	var big := AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Room"), 0) as AudioEffectReverb
	check(small != null and big != null and small.room_size < big.room_size, "the cell's reverb smaller than the bar room's")
