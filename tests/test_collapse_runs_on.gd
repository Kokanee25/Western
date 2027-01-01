extends TestCase
## A collapse runs on until nothing is over its limit and nothing hangs with nothing under it (#2326; Sean's
## B on #2323). The settle queue stopped after 64 rounds, one member snapped a round: a corner kicked out of
## saloon B left 67 members over their limit and 549 in the air, standing. Here, in the building lab with the
## valley's queue, seeded: saloon B's corner and its far corner, the barber's far corner (the whole building);
## a save and load halfway; and another building asked to settle meanwhile, which doesn't wait for the end.
## The falls are tools/loads_time_lib.gd's (what tools/loads_time.gd --fall times).

const Falls := preload("res://tools/loads_time_lib.gd")
const Lab := preload("res://experiments/building_lab/lab.gd")
## A corner's fall is over within this many ticks (348 and 757 when this was written: a round every two
## ticks and a bit, inside structures' frame budget).
const CORNER_TICKS := 450
const FAR_TICKS := 950

var _was_deterministic := false


func before_each() -> void:
	_was_deterministic = World.deterministic


func after_each() -> void:
	World.deterministic = _was_deterministic
	await physics_frames(2)


func _ended(r: Dictionary, what: String, least: int, within: int) -> void:
	print("  %s: %d of %d members down, %d pieces, in %d ticks; the queue %.2f ms a tick, its worst %.1f" % [what, r.failures, r.members,
			r.pieces, r.last, r.total / maxf(r.ticks, 1.0), r.worst])
	check(r.over == 0 and r.hanging == 0, "%s: nothing left over its limit or hanging (%d, %d)" % [what, r.over, r.hanging])
	check(r.failures >= least, "%s: it ran past where the 64 rounds stopped it (%d down)" % [what, r.failures])
	check(r.last <= within, "%s: done in %d ticks (%d at most)" % [what, r.last, within])


func test_saloon_bs_corner_comes_down_to_the_end_the_same_every_time() -> void:
	var a: Dictionary = await Falls.one_fall(get_tree(), "saloon_b", false, true)
	_ended(a, "saloon B's corner", 600, CORNER_TICKS)
	var b: Dictionary = await Falls.one_fall(get_tree(), "saloon_b", false, true)
	check(a.events == b.events, "the same members on the same ticks the second time (%d, %d)" % [a.failures, b.failures])


func test_saloon_bs_far_corner_comes_down_to_the_end() -> void:
	var r: Dictionary = await Falls.one_fall(get_tree(), "saloon_b", true, true)
	_ended(r, "saloon B's far corner", 1800, FAR_TICKS)


func test_the_barbers_far_corner_brings_the_building_down() -> void:
	var r: Dictionary = await Falls.one_fall(get_tree(), "barber", true, true)
	_ended(r, "the barber's far corner", 2300, 60)


## Saved halfway down and loaded into a new game: what the loads bring down in the end is the same.
func test_a_save_and_load_halfway_ends_the_same() -> void:
	var saved := {}
	var whole: Dictionary = await Falls.one_fall(get_tree(), "saloon_b", false, true, func(lab: Node3D, _q: SettleQueue, t: int) -> void:
		if t == 120:
			saved["at"] = lab.building.to_dict().duplicate(true))
	var before: int = (saved.at.broken as Array).size()
	check(before > 90 and before < whole.failures, "saved halfway (%d of %d down)" % [before, whole.failures])
	World.deterministic = true
	Lab.spec_path = "res://config/buildings/saloon_b.json"
	Lab.settles_with = &"queue"
	var lab := Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	Lab.settles_with = &"fire"
	await physics_frames(10)
	var b: Structure = lab.building
	b.tuning = b.tuning.duplicate()
	b.tuning.impact_toughness = INF
	check(b.from_dict(saved.at) == 0, "the save lays on the building")
	var q := SettleQueue.find(get_tree())
	var idle := 0
	for t in 1500:
		await physics_frames(1)
		idle = idle + 1 if q.idle() else 0
		if idle >= 40:
			break
	var broken: Array[String] = []
	for m in b.get_members():
		if m.broken:
			broken.append(String(m.member_id))
	broken.sort()
	check(broken == whole.broken, "loaded, it comes down to the same end (%d down, %d without the load)" % [broken.size(), (whole.broken as Array).size()])
	var left := b.start_analysis(true)
	left.advance(left.left())
	check(left.overloaded().is_empty() and left.falling.is_empty(), "nothing over or hanging after it (%d, %d)" % [left.overloaded().size(), left.falling.size()])
	lab.queue_free()
	await physics_frames(2)


## A collapse of hundreds of rounds takes turns with another building that's been asked to settle.
func test_another_building_doesnt_wait_for_the_end() -> void:
	var seen := {"asked": -1, "done": -1}
	var r: Dictionary = await Falls.one_fall(get_tree(), "saloon_b", false, true, func(lab: Node3D, q: SettleQueue, t: int) -> void:
		if t == 20:
			seen.asked = t
			q.queue_settle(lab.boardwalk)
		elif seen.asked >= 0 and seen.done < 0 and not q.settling(lab.boardwalk):
			seen.done = t)
	check(seen.done > 0 and seen.done < r.last - 60, "the boardwalk's turn came mid-collapse (asked at %d, done at %d, the saloon at %d)" % [
			seen.asked, seen.done, r.last])
	_ended(r, "the saloon's corner, its turn given up once", 600, CORNER_TICKS + 20)
