extends TestCase
## The first house in town's three layouts (#2190; written by experiments/building_lab/house/make_spec.py):
## each is destructible through and through, stands with a crowd on its floors, is built right, fits a man at
## every door, on its stair and at every use point, has people's places in every room, and keeps inside a
## house's share of the lot's members. Each is built once and every check run on it; its members go to
## build/house_<x>_members.json for the section (tools/buildings/xray.py). Once Sean picks, the picked one's
## spec moves to config/buildings/ and this test with it.

const Lab := preload("res://experiments/building_lab/lab.gd")
const Checks := preload("res://experiments/building_lab/checks.gd")
const DIR := "res://experiments/building_lab/house/specs/"
## A house with its lean-to: a lot holds 16,384 (docs/briefs/valley-plan.md); four on the strip must fit the valley.
const MOST := 4000


func test_a_the_upright() -> void:
	await _check_layout("house_a", 2)


func test_b_the_long_front() -> void:
	await _check_layout("house_b", 3)


func test_c_the_cottage() -> void:
	await _check_layout("house_c", 1)


func _check_layout(id: String, stairs: int) -> void:
	Lab.spec_path = DIR + id + ".json"
	var lab: Node3D = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	var b: Structure = lab.building
	var d := Checks.destructible(b, b)
	print("  %s: %d members; draws %s" % [id, d.members, Checks.draw_calls(lab)])
	check((d.bad as Array).is_empty(), "%s: nothing but members and fittings: %s" % [id, (d.bad as Array).slice(0, 8)])
	check(int(d.members) > 1000 and int(d.members) < MOST, "%s: %d members, under %d" % [id, d.members, MOST])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	Checks.export_members(b, ProjectSettings.globalize_path("res://build/%s_members.json" % id))
	var right := Checks.built_right(b, lab.spec)
	_list(id + " built right", right.failures)
	check(right.ok, "%s: nothing across an opening, every opening framed and glazed (%d)" % [id, (right.failures as Array).size()])
	var fit := Checks.people_fit(b, lab.spec)
	_list(id + " people fit", fit.failures)
	check(fit.ok, "%s: doors, stairs and use points clear a man (%d)" % [id, (fit.failures as Array).size()])
	check(int(fit.stairs) >= stairs, "%s: its stairs (%d)" % [id, fit.stairs])
	var used := Checks.used(b, lab.spec)
	check(used.ok, "%s: every room has its people's places: %s" % [id, used.failures])
	var st := Checks.stands(b)
	print("  %s dead load: %s; with a crowd: %s" % [id, st.dead, st.crowd])
	check(int(st.dead.falling) == 0, "%s: every member has a load path (%d don't): %s" % [id, st.dead.falling, st.dead.get("falling_first", [])])
	check(int(st.dead.over) == 0, "%s: none over its limit under its own weight: %s" % [id, st.dead.worst])
	check(int(st.crowd.over) == 0, "%s: nor with a crowd on its floors: %s" % [id, st.crowd.worst])
	var gave: Array = b.settle()
	check(gave.is_empty(), "%s: the game's settle finds nothing to give (%d: %s)" % [id, gave.size(), gave.slice(0, 4)])
	lab.queue_free()
	await physics_frames(2)


func _list(what: String, failures: Array) -> void:
	for f: String in failures.slice(0, 30):
		print("    %s: %s" % [what, f])
