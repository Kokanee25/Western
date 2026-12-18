extends TestCase
## The barber's and bathhouse (#2049, lot 13): built from its spec (config/buildings/barber.json, written by
## experiments/building_lab/barber/make_spec.py from docs/briefs/buildings/barber-plan.md) it is destructible
## through and through, stands with a man's load on his floor, is built right, fits a man at every door, the
## stair to his room and every use point, and every room has its people's places. It writes every member to
## build/barber_members.json for the X-ray sheet (tools/buildings/xray.py).

const Lab := preload("res://experiments/building_lab/lab.gd")
const Checks := preload("res://experiments/building_lab/checks.gd")
const SPEC := "res://config/buildings/barber.json"

var lab: Node3D


func before_each() -> void:
	Lab.spec_path = SPEC
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)


func after_each() -> void:
	lab.queue_free()
	await physics_frames(2)


func test_the_barbers_is_built_and_destructible() -> void:
	var b: Structure = lab.building
	var r := Checks.destructible(b, b)
	for k: StringName in r.allowed:
		print("  allowed: %d x %s" % [r.allowed[k], k])
	print("  %d members; not things: %d" % [r.members, r.not_things])
	check((r.bad as Array).is_empty(), "nothing but members and fittings: %s" % [(r.bad as Array).slice(0, 8)])
	for k: StringName in r.allowed:
		check(Checks.EXCEPTIONS.has(k), "%s is a listed exception" % k)
	check(int(r.members) > 1000, "the building is members (%d)" % r.members)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var n := Checks.export_members(b, ProjectSettings.globalize_path("res://build/barber_members.json"))
	print("  exported %d members to build/barber_members.json" % n)
	print("  draws: %s" % [Checks.draw_calls(lab)])


func test_the_barbers_stands() -> void:
	var r := Checks.stands(lab.building)
	print("  dead load: %s; with a crowd: %s" % [r.dead, r.crowd])
	check(int(r.dead.falling) == 0, "every member has a load path (%d don't): %s" % [r.dead.falling, r.dead.get("falling_first", [])])
	check(int(r.dead.over) == 0, "none over its limit under its own weight: %s" % [r.dead.worst])
	check(int(r.crowd.over) == 0, "nor with a crowd on its floors: %s" % [r.crowd.worst])
	var gave: Array = lab.building.settle()
	check(gave.is_empty(), "the game's own settle finds nothing to give (%d: %s)" % [gave.size(), gave.slice(0, 4)])


func test_the_barbers_is_built_right() -> void:
	var r := Checks.built_right(lab.building, lab.spec)
	print("  %d openings, %d framed" % [r.openings, r.framed])
	for f: String in (r.failures as Array).slice(0, 40):
		print("    ", f)
	check(r.ok, "nothing across an opening, every opening framed and glazed (%d failures)" % (r.failures as Array).size())


func test_people_fit_the_barbers() -> void:
	var b: Structure = lab.building
	var fit := Checks.people_fit(b, lab.spec)
	print("  %d doors, %d stairs, %d use points" % [fit.doors, fit.stairs, fit.use_points])
	for f: String in (fit.failures as Array).slice(0, 40):
		print("    ", f)
	check(fit.ok, "doors, stairs and use points clear a man (%d failures)" % (fit.failures as Array).size())
	check(int(fit.stairs) >= 2, "the stair to his room and the back steps (%d)" % fit.stairs)
	var used := Checks.used(b, lab.spec)
	check(used.ok, "every room has its people's places: %s" % [used.failures])


## The plan's lamps (#2019's lighting audit, R5): seven, a room each where the plan lights one, one shadowed
## (the hung lamp over the chairs; the heater room's, lit all day, put the street over the render budget),
## every kit prop the dressing names placed.
func test_the_barbers_lamps_and_dressing_keep_the_plan() -> void:
	var b = lab.building
	var lamps: Array = b.lamps
	var shadowed := 0
	for l: OilLamp in lamps:
		if l.casts_shadows:
			shadowed += 1
	var dressed := 0
	for n: Node in b.find_children("*", "OilLamp", true, false):
		if n.has_meta(&"dress_id"):
			dressed += 1
			if (n as OilLamp).casts_shadows:
				shadowed += 1
	print("  %d kit lamps, %d dressing lamps, %d shadowed" % [lamps.size(), dressed, shadowed])
	check(lamps.size() + dressed == 7, "the plan's seven lamps (%d)" % (lamps.size() + dressed))
	check(shadowed == 1, "one shadowed, under the rule's cap of two (%d)" % shadowed)
	var placed: Dictionary = b.dressed.get("B1", {})
	for e: Dictionary in lab.spec.dressing.batches.B1:
		check(placed.has(e.id), "%s placed" % e.id)
	for e: Dictionary in lab.spec.dressing.waiting:
		check(not placed.has(e.id), "%s waits for #2047's review" % e.id)
