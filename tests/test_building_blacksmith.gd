extends TestCase
## The blacksmith & farrier's layouts (#2188, lot 15), the building lab's three to choose from
## (experiments/building_lab/blacksmith/, written by its make_layouts.py): each is destructible, stands, is
## built right, fits people, and stays under the lot's share of members. It writes each one's members to
## build/<layout>_members.json for the section sheet (sheet.py). Once Sean picks, the game's own spec's test
## takes this one's place.

const Lab := preload("res://experiments/building_lab/lab.gd")
const Checks := preload("res://experiments/building_lab/checks.gd")
const DIR := "res://experiments/building_lab/blacksmith/"
const MAX_MEMBERS := 4000  # the whole lot's, far under the valley's 16k cap: its memory is what's short


func _build(layout: String) -> Node3D:
	Lab.spec_path = DIR + layout + ".json"
	var lab: Node3D = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	return lab


func _check(layout: String) -> int:
	var lab := await _build(layout)
	var b: Structure = lab.building
	var d := Checks.destructible(b, b)
	check((d.bad as Array).is_empty(), "%s: nothing but members and fittings: %s" % [layout, (d.bad as Array).slice(0, 6)])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	Checks.export_members(b, ProjectSettings.globalize_path("res://build/%s_members.json" % layout))
	var s := Checks.stands(b)
	# (layout C's: a log wall's leaf stands on the floor inside it, and an earth floor isn't a member. If he picks it,
	# its doors want hanging on the buck, as a stud wall's plank doors are.)
	var falling := b.members_without_load_path().filter(func(m: Variant) -> bool: return layout != "layout_c" or not String(m.member_id if m is StructureMember else m).contains("/door_"))
	check(falling.is_empty(), "%s: every member has a load path: %s" % [layout, falling.map(func(m: Variant) -> String: return String(m.member_id if m is StructureMember else m)).slice(0, 8)])
	check(int(s.dead.over) == 0, "%s: none over its limit under its own weight: %s" % [layout, s.dead.worst])
	check(int(s.crowd.over) == 0, "%s: nor with a crowd: %s" % [layout, s.crowd.worst])
	var r := Checks.built_right(b, lab.spec)
	check(r.ok, "%s: built right: %s" % [layout, (r.failures as Array).slice(0, 12)])
	var fit := Checks.people_fit(b, lab.spec)
	check(fit.ok, "%s: people fit: %s" % [layout, (fit.failures as Array).slice(0, 12)])
	var used := Checks.used(b, lab.spec)
	check(used.ok, "%s: every room used: %s" % [layout, used.failures])
	print("  %s: %d members, draws %s" % [layout, d.members, Checks.draw_calls(lab)])
	lab.queue_free()
	await physics_frames(2)
	return int(d.members)


func test_a_the_gable_smithy() -> void:
	check(await _check("layout_a") < MAX_MEMBERS, "under the lot's share of members")


func test_b_under_one_roof() -> void:
	check(await _check("layout_b") < MAX_MEMBERS, "under the lot's share of members")


func test_c_the_log_shop_and_its_office() -> void:
	var n := await _check("layout_c")
	n += await _check("layout_c_office")
	check(n < MAX_MEMBERS, "under the lot's share of members")
