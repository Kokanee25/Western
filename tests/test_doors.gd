extends TestCase
## The door system (#1883, Doors, DoorLeaf, PlayerDoors): the doctor's house built as the valley builds
## it (its ways in shut before its batch), on flat ground, with Harlan at its street door. E opens and
## shuts a leaf with a swing (not a snap); a shut leaf stands in a sight line and an open one doesn't;
## a locked door refuses without its key and opens with it; a man walking up to a shut door opens it
## and pulls it to behind him; a ball by the latch shoots the lock off; the save keeps it all.

const SpecBuilding := preload("res://src/structures/spec_building.gd")

var world: Node3D
var b: SpecBuilding
var doors: Doors


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	b = SpecBuilding.new()
	b.load_spec("res://config/buildings/doctor.json")
	b.spec_path = "res://config/buildings/doctor.json"
	b.structure_id = &"t_doctor"
	b.doors_on = true
	world.add_child(b)
	doors = Doors.new()
	world.add_child(doors)
	doors.add_buildings({"doctor": b})
	await physics_frames(3)


func after_each() -> void:
	Input.action_release(&"interact")
	world.queue_free()
	await physics_frames(2)


## The street door: the outside leaf nearest the front wall's middle.
func _front() -> DoorLeaf:
	var best: DoorLeaf = null
	for d in doors.leaves:
		if d.outside and d.walled and (best == null or d.middle().z < best.middle().z):
			best = d
	return best


func _player_at(d: DoorLeaf) -> Player:
	var p: Player = load("res://scenes/player.tscn").instantiate()
	world.add_child(p)
	# Out in front of it (the side away from its inside), looking at it at chest height.
	var w := b.global_transform.basis
	var out := -(w * d.into).normalized()
	var at := d.middle() + out * 1.1
	p.global_position = at
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	_face(p, d.middle() + Vector3.UP * 1.2)
	await physics_frames(2)
	return p


func _face(p: Player, target: Vector3) -> void:
	var to := target - p.camera.global_position
	var flat := Vector3(to.x, 0.0, to.z)
	p.rotation.y = atan2(-flat.x, -flat.z)
	p.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, flat.length())) - p.get_pitch_degrees()))


func _press() -> void:
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(1)


func test_ways_in_stand_shut_and_rooms_open() -> void:
	check(doors.leaves.size() >= 10, "the doctor's leaves are doors (%d)" % doors.leaves.size())
	var out_shut := 0
	var rooms_open := 0
	for d in doors.leaves:
		if d.outside and d.walled:
			out_shut += 1 if d.is_shut() else 0
		elif not d.outside:
			rooms_open += 1 if d.deg > 60.0 else 0
	check(out_shut >= 3, "the ways in stand shut (%d)" % out_shut)
	check(rooms_open >= 5, "the rooms' doors stand open as built (%d)" % rooms_open)
	var f := _front()
	check(f != null and f.lock == &"latch", "the street door is on its latch (%s)" % (f.lock if f else &"none"))


func test_e_opens_and_shuts_with_a_swing() -> void:
	var d := _front()
	var p := await _player_at(d)
	await physics_frames(12)
	check(p.doors.aimed == d, "the street door is under the crosshair (%s)" % p.doors.report())
	await _press()
	check_eq(p.doors.last, &"open", "E opens it")
	await physics_frames(6)
	check(d.deg > 5.0 and d.deg < 80.0, "it swings, not a snap (%.0f deg after 0.1 s)" % d.deg)
	await wait_until(func() -> bool: return d.deg > 85.0, 180)
	check(d.deg > 85.0, "it's open (%.0f)" % d.deg)
	_face(p, d.latch_point())  # (the leaf where it stands now, swung in)
	await physics_frames(12)
	check(p.doors.aimed == d, "the open leaf under the crosshair (%s)" % p.doors.report())
	await _press()
	check_eq(p.doors.last, &"shut", "E shuts it")
	await wait_until(func() -> bool: return d.is_shut(), 180)
	check(d.is_shut(), "it's shut (%.0f)" % d.deg)


func test_a_shut_door_blocks_sight() -> void:
	var d := _front()
	var w := b.global_transform.basis
	var into := (w * d.into).normalized()
	var from := d.middle() - into * 2.0 + Vector3.UP * 1.5
	var to := d.middle() + into * 2.0 + Vector3.UP * 1.5
	await physics_frames(2)
	check(not Sight.clear(world, from, to), "shut, the doorway's line is blocked")
	doors.put(d, 88.0)
	await physics_frames(3)
	check(Sight.clear(world, from, to), "open, the line's clear")


func test_a_locked_door_refuses_without_its_key() -> void:
	var d := _front()
	doors.lock(d)
	d.key = &"doctor"
	var p := await _player_at(d)
	await physics_frames(12)
	await _press()
	check_eq(p.doors.last, &"locked", "E at it: Locked.")
	await physics_frames(30)
	check(d.is_shut(), "it stays shut (%.0f)" % d.deg)
	doors.give_key("player", &"doctor")
	await physics_frames(12)
	await _press()
	check_eq(p.doors.last, &"unlocked", "with his key he unlocks it")
	await wait_until(func() -> bool: return d.deg > 60.0, 180)
	check(d.deg > 60.0, "and it opens (%.0f)" % d.deg)


func test_a_barred_door_opens_only_from_inside() -> void:
	var d := _front()
	doors.lock(d, true)
	var w := b.global_transform.basis
	var into := (w * d.into).normalized()
	var outside := Node3D.new()
	world.add_child(outside)
	outside.global_position = d.middle() - into * 1.0
	check(not doors.open(d, outside), "barred: not from outside")
	outside.global_position = d.middle() + into * 1.0
	check(doors.open(d, outside), "from inside, the bar lifted")
	outside.queue_free()


func test_a_man_opens_it_in_his_way_and_shuts_it_behind_him() -> void:
	var d := _front()
	var man := Node3D.new()  # (a man walking: Doors reads where he is)
	man.add_to_group(&"people")
	world.add_child(man)
	var w := b.global_transform.basis
	var into := (w * d.into).normalized()
	man.global_position = d.middle() - into * 4.0
	await physics_frames(20)
	check(d.is_shut(), "shut with nobody by it")
	man.global_position = d.middle() - into * 1.2
	await wait_until(func() -> bool: return d.deg > 60.0, 120)
	check(d.deg > 60.0, "he opens it coming up to it (%.0f)" % d.deg)
	man.global_position = d.middle() + into * 4.0  # (through, and on into the house)
	await wait_until(func() -> bool: return d.is_shut(), 60 * 5)
	check(d.is_shut(), "pulled to behind him (%.0f)" % d.deg)
	man.queue_free()


func test_a_ball_by_the_latch_shoots_the_lock_off() -> void:
	var d := _front()
	doors.lock(d)
	var at := d.latch_point() + Vector3.UP * 0.0
	Events.bullet_hit.emit({"collider": d.members[0], "position": at})
	check(d.lock_broken, "the lock's shot off")
	check(not d.refuses(-1), "and it no longer refuses")


func test_the_save_keeps_a_door() -> void:
	var d := _front()
	doors.put(d, 88.0)
	var room: DoorLeaf = null
	for e in doors.leaves:
		if not e.outside:
			room = e
			break
	doors.put(room, 0.0)
	room.lock = &"locked"
	var sd := doors.save_dict()
	check((sd.doors as Dictionary).has(String(d.id)) and (sd.doors as Dictionary).has(String(room.id)), "both kept (%s)" % [sd.doors.keys()])
	var round: Dictionary = JSON.parse_string(JSON.stringify(sd))
	doors.put(d, 0.0)
	doors.put(room, 90.0)
	room.lock = &"none"
	doors.load_dict(round)
	check(d.deg > 85.0, "the street door's open again (%.0f)" % d.deg)
	check(room.is_shut() and room.lock == &"locked", "the room's door shut and locked (%.0f, %s)" % [room.deg, room.lock])


## #1879 (round 2's critic, a minute and a half getting out of a bedroom): a room's door opening in, E'd open by you;
## brushing its face on your way out doesn't swing it back across the doorway. Nobody's: it swings as it did.
func test_the_door_you_opened_isn_t_pushed_shut_by_your_walk() -> void:
	var d := _front()
	var p := await _player_at(d)
	check(doors.open(d, p), "you open it")
	await wait_until(func() -> bool: return d.deg > 85.0, 180)
	await physics_frames(60 * 3)
	var w := b.global_transform.basis
	var r := deg_to_rad(d.deg)
	var shutting := -(w * (-d.shut_dir * sin(r) + d.open_dir * cos(r))).normalized()
	doors.pushed(d, p, shutting * 1.4)
	await physics_frames(60)
	check(d.deg > 85.0, "still open (%.0f)" % d.deg)
	d.opened_by = null
	doors.pushed(d, p, shutting * 1.4)
	await physics_frames(60)
	check(d.deg < 60.0, "one you didn't open swings with you (%.0f)" % d.deg)


## #1879 (the same: Doc's door shut on him with Earl over his shoulder, and only "E: put him down"): laden, a shut
## door says it opens to your walk, and it does; a locked one doesn't.
func test_with_a_man_on_your_shoulder_you_walk_a_door_open() -> void:
	var d := _front()
	var p := await _player_at(d)
	var man := HumanBody.new()
	world.add_child(man)
	man.global_position = p.global_position - (d.middle() - p.global_position).normalized() * 1.0
	await physics_frames(5)
	man.go_limp()
	await physics_frames(5)
	p.carry.him = man
	man.dragged_by = p
	await physics_frames(20)
	check(p.carry.carrying(), "you have him")
	check_eq(p.doors.aimed, d, "at the door")
	check_eq(p.wounds.hint_up(), PlayerDoors.SHOULDER, "it says how")
	doors.lock(d)
	d.key = &"doctor"
	check(not p.doors.shoulders(d), "not a locked one")
	d.lock = &"latch"
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return d.deg > 45.0, 60 * 4)
	Input.action_release(&"move_forward")
	check(d.deg > 45.0, "your shoulder opens it (%.0f; you %.2f m off it)" % [d.deg, Vector2(p.global_position.x - d.middle().x, p.global_position.z - d.middle().z).length()])
	check(p.carry.carrying(), "and you've still got him")
