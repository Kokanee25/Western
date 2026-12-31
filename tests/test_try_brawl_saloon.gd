extends TestCase
## `try brawl` (#2141) in saloon B, the game's own building (config/buildings/saloon_b.json): a man driven
## into the front's sash goes through it (the glass shatters, Structure.break_member); a man run into the
## gallery's rail breaks it and goes over, down to the bar room; a man driven back off the open stair's head
## goes down it. A smoke test a place, no script error; the numbers are ChatGPT's (brawl.json `place`).

const Lab := preload("res://experiments/building_lab/lab.gd")
const SPEC := "res://config/buildings/saloon_b.json"

## (Prints what's behind him each 0.1 s.)
const DEBUG := false

var lab: Node3D
var player: Player


func before_each() -> void:
	Try.set_on(&"brawl", true, false)
	Lab.spec_path = SPEC
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)


func after_each() -> void:
	for a: StringName in [&"fire", &"aim", &"jump", &"move_forward", &"run"]:
		Input.action_release(a)
	Try.all_off()
	lab.queue_free()
	player = null
	await physics_frames(3)


## You at `at` facing `dir` (flat), a townsman an arm's length ahead of you facing you, his back to the place.
func _face_off(at: Vector3, dir: Vector3, id: String) -> HumanBody:
	var b: Node3D = lab.building
	var you := b.to_global(at)
	player = load("res://scenes/player.tscn").instantiate()
	lab.add_child(player)
	player.global_position = you
	player.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
	var man := HumanBody.new()
	man.person_id = StringName(id)
	man.name = id.capitalize()
	man.rng_seed = 700 + id.hash() % 89
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	var his := you + dir * 0.85
	brain.post = his
	brain.faces = you + Vector3.UP * 1.5
	brain.dials = {"nerve": 0.2, "nosy": 0.5, "duty": 0.9, "temper": 0.1}
	man.add_child(brain)
	man.position = his
	man.rotation.y = atan2(dir.x, dir.z)
	lab.add_child(man)
	await physics_frames(20)
	return man


func _logged(kind: String) -> Array:
	return player.brawl.log.filter(func(e: Array) -> bool: return String(e[0]) == kind) if player.brawl else []


## Both buttons, then run at it until he's gone over or `frames` pass.
func _grab_and_run(frames: int) -> void:
	Input.action_press(&"fire")
	Input.action_press(&"aim")
	await physics_frames(55)
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	for i in frames:
		await physics_frames(1)
		if DEBUG and i % 2 == 0 and player.brawl.grip.has("man"):
			print("  seen at %s: %s" % [(player.brawl.grip.man as Node3D).global_position.snappedf(0.01), player.brawl.grip.get("seen", {})])
		if not _logged("launched").is_empty():
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"run")
	Input.action_release(&"fire")
	Input.action_release(&"aim")


func _broken(prefix: String) -> int:
	var b: Structure = lab.building
	var sid := String(b.structure_id) + "/"
	var n := 0
	for m: StructureMember in b.get_members():
		if m.broken and String(m.member_id).begins_with(sid + prefix):
			n += 1
	return n


func test_run_into_the_front_window_he_goes_through_it_and_the_glass_breaks() -> void:
	# The bar room's front window by the corner door (window_808_154: x 8.09 to 9.92, its sill 0.6 m off the
	# floor): the walk beyond. You 2.7 m in (under rush07's 1.43 m of backpedal at a run, past which he goes over on the floor), running him back at it.
	var b: Node3D = lab.building
	var floor_y := float(b._lv.ground)
	var man := await _face_off(Vector3(9.0, floor_y, 2.7), Vector3(0, 0, -1), "through_glass")
	check(player.brawl != null and player.brawl.near == man, "he's the man in front of you")
	await _grab_and_run(60 * 3)
	print("  log: %s" % [player.brawl.log])
	var launched := _logged("launched")
	check(not launched.is_empty() and String(launched[0][1]) == "window", "run back into the sash: through it: %s" % [launched])
	check(man.limp, "off his feet")
	await physics_frames(90)
	check(_broken("front/window_808_154") >= 1, "the sash broke (the game's Structure.break_member)")
	var pelvis := (man.parts[&"pelvis"] as Node3D).global_position
	check(b.to_local(pelvis).z < 0.2, "and he's out through it (%.2f)" % b.to_local(pelvis).z)


func test_run_into_the_gallery_rail_it_gives_and_he_goes_over_to_the_bar_room() -> void:
	# The well's west rail at x 7.23, its top 36 in over the gallery's floor (13 ft over the bar room): you on
	# the gallery west of it, running him back at it.
	var b: Node3D = lab.building
	var upper := float(b._lv.upper)
	# (z 7.0, art's, #2313: it was 8.5, under the edge of the bar room's chandelier since that was hung at 3.7 m
	# (#2163; its wheel's z 8.44 to 9.84). He clipped the wheel and its lamps and came down on the open stair's
	# rail, and the fall counted or didn't by which frame the wheel let its lamps go: with saloon B's outside
	# lamps changed his middle never passed Falls' min_speed, 4.5 m down and no fall. Clear of both here.)
	var man := await _face_off(Vector3(5.6, upper, 7.0), Vector3(1, 0, 0), "over_rail")
	check(player.brawl.near == man, "he's the man in front of you")
	await _grab_and_run(60 * 3)
	print("  log: %s" % [player.brawl.log])
	var launched := _logged("launched")
	check(not launched.is_empty() and String(launched[0][1]) == "rail", "run back into the rail: over it: %s" % [launched])
	await physics_frames(150)
	check(_broken("gallery/rail") >= 1, "the rail gave (%d members)" % _broken("gallery/rail"))
	var chest := b.to_local((man.parts[&"chest"] as Node3D).global_position) as Vector3
	check(chest.y < float(b._lv.ground) + 1.2 and chest.x > 7.23, "and he's down in the bar room (%s)" % chest.snappedf(0.01))
	check(not man.last_fall.is_empty(), "a fall from height: %s" % [man.last_fall])


func test_driven_back_off_the_open_stairs_head_he_goes_down_it() -> void:
	# The open stair (#1917) in the well, x 10.35 to 11.35, up to the link at z 12.19: you on the link,
	# running him back at its head.
	var b: Node3D = lab.building
	var upper := float(b._lv.upper)
	var man := await _face_off(Vector3(10.85, upper, 13.5), Vector3(0, 0, -1), "down_stair")
	check(player.brawl.near == man, "he's the man in front of you")
	await _grab_and_run(60 * 3)
	print("  log: %s" % [player.brawl.log])
	var launched := _logged("launched")
	check(not launched.is_empty() and String(launched[0][1]) in ["edge", "rail"], "run back off its head: he goes: %s" % [launched])
	await physics_frames(150)
	var pelvis := b.to_local((man.parts[&"pelvis"] as Node3D).global_position) as Vector3
	check(pelvis.y < upper - 1.0, "down the stair (%s)" % pelvis.snappedf(0.01))
