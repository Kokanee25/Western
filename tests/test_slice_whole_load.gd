extends "res://tests/slice_whole.gd"
## The slice whole, its second half (#1390; the steps in tests/slice_whole.gd): the story as the first
## half (test_slice_whole.gd) leaves it on the funeral's evening, then sleep in a bed, quit and load, No
## Justice's camp at 10:30 by the table, the hideout and the cabin to Joe's revenge.


## The facts the first half's run left, on the days it set them (the road day 1, the murder that night,
## the sheriff dead on day 2, his funeral on day 3).
func _no_law_played() -> void:
	var facts := [
		["sheriff.care", "good", 1, 7.3], ["sheriff.packed", true, 1, 7.0], ["sheriff.answer", "nod", 1, 6.5],
		["sheriff.shook", false, 1, 6.5], ["sheriff.blood_loss", 0.15, 1, 7.3],
		["nolaw.murder", "done", 1, 22.6], ["nolaw.seen_from", "yard", 1, 22.6], ["nolaw.witnessed", true, 1, 22.6],
		["nolaw.carried_earl", "yes", 1, 22.7], ["nolaw.earl_died", "door", 1, 23.0], ["nolaw.earl", "undertaker", 2, 7.6],
		["nolaw.morning", true, 2, 5.0], ["nolaw.sheriff", "dead", 2, 7.9], ["nolaw.deputy", true, 2, 7.9],
		["nolaw.revolver", "given", 2, 7.9], ["nolaw.accepted", "nod", 2, 7.9], ["nolaw.acting", "doctor", 2, 7.9],
		["nolaw.funeral_due", "today", 3, 6.0], ["nolaw.funeral", "attended", 3, 10.4], ["nolaw.offer_heard", true, 3, 10.4],
	]
	for f: Array in facts:
		StoryState.set_fact(String(f[0]), f[1], int(f[2]), float(f[3]))


func test_after_the_funeral_sleep_load_and_no_justice() -> void:
	_no_law_played()
	await _valley()
	_seam("start")
	check(valley.missions_started.is_empty(), "nothing at the start: the story's past the road (%s)" % [valley.missions_started])
	var c := _clock()
	c.day = 3
	await _at(18.0)
	if not _folk().gone_for_good.has(&"earl"):
		_folk().to_undertaker(&"earl")
	_player().give(&"revolver")
	check_eq(Missions.now(3), &"evening", "the funeral's evening: free roam")
	check(valley.missions_due.is_empty() and not valley.mission_running(), "nothing due or running")
	if not await _sleep():
		return
	await _load_and_no_justice()
