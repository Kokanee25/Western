extends TestCase
## A building's collapse comes out the same whatever ran in the physics engine before it (#1357).
## The Railroad Saloon's sawn girder (test_building_railroad_saloon.gd) once brought down the front
## and back bays after some runs and not others: a test before it that made and freed 500 bodies
## left the engine's ids and the solver's order otherwise, and the falling floor, its whole 264 kg
## counted against a post it caught with one edge, broke the post. Here the same collapse is run
## after churning the engine by 0, 10, 500 and 5,000 bodies made and freed, and what came down must
## be the same each time (`differences`).

const Lab := preload("res://experiments/building_lab/lab.gd")
const SPEC := "res://config/buildings/railroad_saloon.json"
const CHURNS := [0, 10, 500, 5000]
## Finish work that carries nothing: what the falling joists clip of it is the engine's chaos, not the
## collapse spreading (#1476, Sean's A: run 6049's shard order had joist 001 pivot on the stair wall's
## window header and swing its end into the sash's 32 mm rail at ~4 m/s, 38 J against its 22; other
## runs only grazed it. That order failed the same with the code before #1473.)
const FINISH := [&"trim", &"glass"]


## Bodies made and freed: what an earlier test leaves in the physics server's state.
func _churn(n: int) -> void:
	var bodies: Array[Node] = []
	for i in n:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		sb.add_child(cs)
		sb.position = Vector3(i % 50, -50.0, i / 50)
		add_child(sb)
		bodies.append(sb)
	await physics_frames(2)
	for b in bodies:
		b.queue_free()
	await physics_frames(2)


## The sawn girder under a dancing crowd (test_building_railroad_saloon.gd's), and what came down:
## the middle bay's joists and boards counted, every other member that broke by name (but `FINISH`). (Rubble
## striking a standing member breaks nothing here: what lands where isn't the analysis.)
func _saw() -> Dictionary:
	Lab.spec_path = SPEC
	var lab: Node3D = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	var b = lab.building
	var sid := String(b.structure_id) + "/"
	# What the analysis brings down, not where its rubble lands: a joist falling on the stair's
	# rail broke it after one churn (in CI's order after test_card_play, 2026-12-03) and grazed it
	# after the others. Where a falling piece lands is the solver's to spread; struck members are
	# left standing here (on a copy of the tuning: the building's own is shared).
	b.tuning = b.tuning.duplicate()
	b.tuning.impact_toughness = INF
	for m: StructureMember in b.get_members():
		if m.kind == &"floor_board" and String(m.member_id).contains("/floor/dance"):
			m.extra_load += 3352.0 * m.size.x * m.size.z
	b.invalidate_analysis()
	b.settle()
	b.saw_girder()
	for k in 24:
		b.settle()
		await physics_frames(15)
	var out := {"joists": 0, "boards": 0, "outside": []}
	for m: StructureMember in b.get_members():
		if not m.broken:
			continue
		var id := String(m.member_id).trim_prefix(sid)
		if id.begins_with("floor/dance_mid/joist/"):
			out.joists += 1
		elif id.begins_with("floor/dance_mid/board/"):
			out.boards += 1
		elif m.kind in FINISH:
			continue
		elif not id.begins_with("beam/spine/1") and not id.begins_with("floor/ground/"):
			(out.outside as Array).append(id)
	(out.outside as Array).sort()
	lab.queue_free()
	await physics_frames(2)
	return out


## What differs between the outcomes (churn -> outcome) and the first's, one line each.
static func differences(outcomes: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var keys := outcomes.keys()
	if keys.is_empty():
		return lines
	var first: Dictionary = outcomes[keys[0]]
	for k in keys.slice(1):
		var o: Dictionary = outcomes[k]
		for f: String in ["joists", "boards", "outside"]:
			if o[f] != first[f]:
				lines.append("after %s, %s %s (after %s: %s)" % [k, f, o[f], keys[0], first[f]])
	return lines


func test_the_sawn_girder_comes_down_the_same_after_any_churn() -> void:
	var outcomes := {}
	for n: int in CHURNS:
		await _churn(n)
		outcomes[n] = await _saw()
		print("  after %d bodies: %d joists, %d boards; outside the bay: %s" % [n, outcomes[n].joists, outcomes[n].boards, outcomes[n].outside])
	var diff := differences(outcomes)
	check(diff.is_empty(), "the same comes down whatever the engine ran before: %s" % [diff])


func test_the_check_sees_a_collapse_that_changed() -> void:
	var same := {"joists": 16, "boards": 34, "outside": []}
	check(differences({0: same, 500: same.duplicate(true)}).is_empty(), "the same outcomes are the same")
	var worse := {"joists": 16, "boards": 34, "outside": ["beam/spine/2", "post/01"]}
	var diff := differences({0: same, 10: same, 500: worse})
	check(diff.size() == 1 and diff[0].begins_with("after 500, outside"), "a collapse that took more after a churn is caught: %s" % [diff])
	check(not differences({0: same, 5000: {"joists": 12, "boards": 34, "outside": []}}).is_empty(), "and one that took less")
