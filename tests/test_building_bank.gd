extends TestCase
## The bank's three layouts in the lab (#2187; experiments/building_lab/bank/, not in the game yet): each is members
## through and through, stands with a crowd in it, is built right, fits a man at every door, stair and use point, and is
## inside the member cap; and the back way in is where the plan says: the rubble at the back breached at its foot
## brings down only what was over the hole. Each writes its members to build/bank_<layout>_members.json for the
## README's table and the drawings (draw_layouts.py).

const Lab := preload("res://experiments/building_lab/bank/bank_lab.gd")
const Checks := preload("res://experiments/building_lab/checks.gd")
const DIR := "res://experiments/building_lab/bank/layout_%s.json"
const CAP := 16000

var lab: Node3D


func _open(k: String) -> void:
	Lab.spec_path = DIR % k
	lab = Lab.new()
	add_child(lab)
	await physics_frames(3)


func after_each() -> void:
	if lab:
		lab.queue_free()
	lab = null
	await physics_frames(2)


func test_layout_a() -> void:
	await _open("a")
	_whole("a")
	_breach(7.9)


func test_layout_b() -> void:
	await _open("b")
	_whole("b")
	_breach(3.0)


func test_layout_c() -> void:
	await _open("c")
	_whole("c")
	_breach(6.0 - 1.6)


func _whole(k: String) -> void:
	var b: Structure = lab.building
	var r := Checks.destructible(b, b)
	print("  %s: %d members, %d fittings allowed; by kind %s" % [k, r.members, r.allowed.size(), _kinds(b)])
	check((r.bad as Array).is_empty(), "%s: nothing but members and fittings: %s" % [k, (r.bad as Array).slice(0, 8)])
	check(int(r.members) > 1000 and int(r.members) < CAP, "%s: members inside the cap (%d)" % [k, r.members])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	Checks.export_members(b, ProjectSettings.globalize_path("res://build/bank_%s_members.json" % k))
	var s := Checks.stands(b)
	check(int(s.dead.falling) == 0, "%s: every member has a load path (%d don't): %s" % [k, s.dead.falling, s.dead.get("falling_first", []).slice(0, 4)])
	check(int(s.dead.over) == 0, "%s: none over its limit: %s" % [k, (s.dead.worst as Array).slice(0, 4)])
	check(int(s.crowd.over) == 0, "%s: nor with a crowd: %s" % [k, (s.crowd.worst as Array).slice(0, 4)])
	var br := Checks.built_right(b, lab.spec)
	check(br.ok, "%s: built right (%d openings, %d framed): %s" % [k, br.openings, br.framed, (br.failures as Array).slice(0, 12)])
	var fit := Checks.people_fit(b, lab.spec)
	check(fit.ok, "%s: people fit (%d doors, %d stairs, %d points): %s" % [k, fit.doors, fit.stairs, fit.use_points, (fit.failures as Array).slice(0, 6)])
	var used := Checks.used(b, lab.spec)
	check(used.ok, "%s: every room is used: %s" % [k, used.failures])


func _kinds(b: Structure) -> Dictionary:
	var out := {}
	for m in b.get_members():
		var g := String(m.member_id).get_slice("/", 1)
		out[g] = int(out.get(g, 0)) + 1
	return out


## A hole 1.5 m wide and 1.8 m high at the back wall's foot, at x: what falls is over it.
func _breach(x: float) -> void:
	var b: Structure = lab.building
	var gone := {}
	for m in b.get_members():
		var p := m.transform.origin
		if String(m.member_id).get_slice("/", 1) == "back" and absf(p.x - x) < 0.7 + m.size.x * 0.5 and p.y > 0.9 and p.y < 2.7:
			gone[m.member_id] = true
	check(gone.size() >= 2, "a hole's worth of pieces (%d)" % gone.size())
	var far := []
	for id: StringName in b.members_without_load_path(gone):
		var p := b.get_member(id).transform.origin
		if absf(p.x - x) > 2.6 or p.z < 10.5:
			far.append(String(id))
	check(far.is_empty(), "only what was over the hole falls: %s" % [far.slice(0, 8)])
