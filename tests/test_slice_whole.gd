extends "res://tests/slice_whole.gd"
## The slice whole, its first half (#1390; the steps in tests/slice_whole.gd): from a plain start (the
## table on, the story wiped) the road, No Law's night by the clock, day 2, the funeral, the free
## evening, and sleep in a bed (the save, dawn asking the table). test_slice_whole_load.gd goes on from
## that evening: the load and No Justice.


func test_no_law_from_a_plain_start_to_the_nights_sleep() -> void:
	await _valley()
	_seam("start")
	if not await _the_road():
		return
	if not await _no_law_night():
		return
	if not await _day_two():
		return
	if not await _funeral():
		return
	if not await _sleep():
		return
	# What the save holds is the story as played (the second half starts from it).
	var d := SaveGame.read(SLOT)
	var story: Dictionary = (d.get("story", {}) as Dictionary).get("facts", d.get("story", {}))
	for k: String in ["sheriff.care", "nolaw.murder", "nolaw.carried_earl", "nolaw.sheriff", "nolaw.deputy", "nolaw.funeral"]:
		check(str(story).contains(k), "the save has %s" % k)
