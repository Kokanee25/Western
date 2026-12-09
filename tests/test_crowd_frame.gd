extends TestCase
## The hard rooms' head count (#1781, sixty-people step 19; Sean's F on #1773): where a full room's whole
## frame doesn't fit 14 ms at Sean's, the town never puts more in it than res://config/frame_budget.tres's
## `room_caps`. The town's book (res://config/valley_folk.json: each man's blocks, a block's hall its `in` or
## its spot's `hall`) is counted at every quarter hour of every kind of day; the Railroad Saloon's 60 of the
## bench (perf_bench's rr_crowd) are filled to the cap unless asked for more.

var fb: FrameBudget = load("res://config/frame_budget.tres")
var folk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json"))


func _hall(b: Dictionary) -> String:
	if b.has("in"):
		return str(b["in"])
	var at: Variant = b.get("at")
	var spots: Dictionary = folk.get("spots", {})
	if at is String and spots.get(at) is Dictionary:
		return str((spots[at] as Dictionary).get("hall", ""))
	return ""


## hall -> the most the book has in it at once: [count, kind, hour]. Every block counts, a block with an
## `if` (the story's) too, so the count is the most the story could ever put there.
func _fullest() -> Dictionary:
	var kinds: Array[StringName] = [&"ordinary"]
	for k: Dictionary in (folk.calendar as Dictionary).get("kinds", []):
		kinds.append(StringName(k.id))
	var most := {}
	for kind in kinds:
		for q in 96:
			var h := q / 4.0
			var n := {}
			for p: Dictionary in folk.people:
				var bl: Array = FolkDayBook.blocks_of(p, kind)
				if bl.is_empty():
					continue
				var now: Dictionary = bl[bl.size() - 1]
				for b: Dictionary in bl:
					if float(b.from) <= h:
						now = b
				var hall := _hall(now)
				if hall != "":
					n[hall] = int(n.get(hall, 0)) + 1
			for hall in n:
				if int(n[hall]) > int((most.get(hall, [0]) as Array)[0]):
					most[hall] = [n[hall], kind, h]
	return most


func test_the_hard_rooms_have_a_cap() -> void:
	check(fb.room_caps.has(&"railroad_saloon"), "the Railroad Saloon (the Silver Spike) has a cap")
	for hall in fb.room_caps:
		var cap := int(fb.room_caps[hall])
		check(cap > 0 and cap < 60, "%s's cap %d is below the 60 that didn't fit" % [hall, cap])


func test_the_book_keeps_to_the_caps() -> void:
	var most := _fullest()
	check(int((most.get("saloon", [0]) as Array)[0]) >= 5, "the book's night fills saloon B (the count reads the book)")
	for hall in fb.room_caps:
		var m: Array = most.get(String(hall), [0, &"", 0.0])
		check(int(m[0]) <= int(fb.room_caps[hall]), "%s holds %d on a %s day at %.2f h: over its cap %d" % [
				hall, m[0], m[1], m[2], fb.room_caps[hall]])


func test_the_town_keeps_to_its_head_count() -> void:
	var n: int = (folk.people as Array).size()
	check(n <= fb.town_cap, "the town's book has %d people: over its head count %d" % [n, fb.town_cap])


func test_the_bench_fills_the_silver_spike_to_its_cap() -> void:
	var pb: GDScript = load("res://tools/perf_bench.gd")
	check_eq(pb.rr_crowd_default(), int(fb.room_caps[&"railroad_saloon"]), "rr_crowd's room is the cap's")
