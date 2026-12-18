extends TestCase
## Every room of the slice's buildings the player could walk to, he still can (#1849): the room walker
## (tools/room_walker.gd: his own body and keys, stepped cell to cell from the street door, every door
## opened as a hand opens it) walks each building on the building lab's set, quick (no stuck spots,
## a coarser grid), and every room config/walk_rooms.json lists as reached must be reached. A room
## that's meant to change: remake the list (its `_doc` says how) in the same merge.

const BASELINE := "res://config/walk_rooms.json"
const WalkRooms := preload("res://tools/walk_rooms.gd")


func _walk(id: String) -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASELINE))
	check((base.buildings as Dictionary).has(id), "%s is in the list" % id)
	var want: Array = (base.buildings as Dictionary).get(id, [])
	var r: Dictionary = await WalkRooms.walk_one(self, id, float(base.cell), true)
	print("  ", WalkRooms.summary(r))
	var got := WalkRooms.reached_rooms(r)
	for room: String in want:
		check(got.has(room), "%s: %s is reached from the street door" % [id, room])


func test_doctor() -> void:
	await _walk("doctor")


func test_store() -> void:
	await _walk("store")


func test_jail() -> void:
	await _walk("jail")


func test_hotel() -> void:
	await _walk("hotel")


func test_church() -> void:
	await _walk("church")


func test_railroad_saloon() -> void:
	await _walk("railroad_saloon")


func test_line_shack() -> void:
	await _walk("line_shack")


func test_harlan_cabin() -> void:
	await _walk("harlan_cabin")


func test_harlan_barn() -> void:
	await _walk("harlan_barn")


func test_saloon_b() -> void:
	await _walk("saloon_b")


func test_undertaker() -> void:
	await _walk("undertaker")


func test_barber() -> void:
	await _walk("barber")
