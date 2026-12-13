extends TestCase
## The town's doors in the valley (#1883): every slice building's leaves are doors; the ways in stand
## shut and the rooms' open; the store's opens in its hours and is locked at night, the doctor's locked
## at night; the doctor called out walks through his own street door (it opens before him and he
## pulls it to behind him); a sleep's save keeps a door's state.

var holder: Node
var valley: ValleyWorld


func after_each() -> void:
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _clock() -> DayCycle:
	return get_tree().get_first_node_in_group(&"day_cycle") as DayCycle


func test_the_slice_buildings_doors() -> void:
	await _valley()
	var ds := valley.doors
	check(ds != null, "the town has its doors")
	if ds == null:
		return
	print("  doors: %s" % ds.report())
	var places := {}
	for d in ds.leaves:
		places[String(d.place)] = int(places.get(String(d.place), 0)) + 1
	print("  by place: %s" % places)
	for p: String in ["general_store", "doctor", "undertaker", "jail"]:
		check(places.has(p), "%s's ways in are doors" % p)
	check(ds.leaves.size() >= 40, "every leaf a door (%d)" % ds.leaves.size())
	var doc := ds.door_of(&"doctor", valley.folk.places.at(&"doctor"))
	check(doc != null, "the doctor's street door")
	_clock().set_time(12.0)
	await physics_frames(70)
	var store := ds.door_of(&"general_store", valley.folk.places.at(&"general_store"))
	check(store != null and store.deg > 60.0 and store.lock == &"latch", "the store's way in stands open by day (%s)" % (store.to_dict() if store else {}))
	check(doc != null and doc.is_shut() and doc.lock == &"latch", "the doctor's is shut on its latch by day (%s)" % (doc.to_dict() if doc else {}))
	_clock().set_time(22.5)
	await physics_frames(70)
	await wait_until(func() -> bool: return store.is_shut(), 180)
	check(store.is_shut() and store.lock == &"locked", "the store's shut and locked at night (%s)" % store.to_dict())
	check(doc.is_shut() and doc.lock == &"locked", "the doctor's locked at night (%s)" % doc.to_dict())


func test_the_doctor_comes_out_through_his_door() -> void:
	await _valley()
	_clock().set_time(22.5)
	await physics_frames(70)
	var ds := valley.doors
	var doc := ds.door_of(&"doctor", valley.folk.places.at(&"doctor"))
	check(doc.is_shut() and doc.lock == &"locked", "his door's locked (%s)" % doc.to_dict())
	var man := valley.folk.call_out(&"doctor", true)
	check(man != null, "called out")
	if man == null:
		return
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	var bz: Vector3 = (valley.buildings["doctor"] as Node3D).global_basis.z
	var out: Vector3 = valley.folk.places.at(&"doctor") - bz * 3.0
	brain.go_to(out, out)
	var opened := await wait_until(func() -> bool: return doc.deg > 45.0, 60 * 8)
	check(opened, "it opens before him (%.0f; he's at %s)" % [doc.deg, man.global_position])
	var through := await wait_until(func() -> bool: return man.global_position.distance_to(out) < 0.8, 60 * 15)
	check(through, "he walks out through it (%s, %.1f m off)" % [man.global_position, man.global_position.distance_to(out)])
	brain.go_to(out - bz * 3.0)
	var shut := await wait_until(func() -> bool: return doc.is_shut(), 60 * 10)
	check(shut, "and pulls it to behind him (%.0f)" % doc.deg)


func test_a_sleep_keeps_a_door() -> void:
	await _valley()
	_clock().set_time(12.0)
	await physics_frames(70)
	var ds := valley.doors
	var doc := ds.door_of(&"doctor", valley.folk.places.at(&"doctor"))
	ds.put(doc, 88.0)
	var room: DoorLeaf = null
	for d in ds.leaves:
		if d.place == &"" and String(d.id).contains("valley_doctor"):
			room = d
			break
	ds.put(room, 0.0)
	var saved := SaveGame.capture(get_tree())
	check((saved.get("doors", {}) as Dictionary).has("doors"), "the save has the doors")
	ds.put(doc, 0.0)
	ds.put(room, 90.0)
	SaveGame.apply(get_tree(), saved)
	check(doc.deg > 85.0, "the doctor's door open as saved (%.0f)" % doc.deg)
	check(room.is_shut(), "a room's door shut as saved (%.0f)" % room.deg)
