extends TestCase
## Day 2's reload (#2001; ChatGPT's third playtest, `tests/saves/day2_docs_cot.save`: a real save from Doc's
## spare cot, day 2 06:00, the sheriff left on the road and Earl carried in that night). Continue started
## the sheriff's scene at once, on the fresh valley's noon before the save's clock and town were on: an
## empty cast (FolkSave freed the men it had taken), "Hold E" beside "Stay about town", a script error each
## frame. Now: nothing starts while the save's coming in (SaveGame.load_waits); the scene at its hour
## (07:30) with Doc and the wife, and it plays to its end.

const SAVE := "res://tests/saves/day2_docs_cot.save"

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
	GameReset.clear_statics()
	Missions.forced = true
	ValleyFolk.murder_auto = true
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	Input.action_release(&"interact")
	var f := valley.folk if valley != null and is_instance_valid(valley) else null
	if f != null and f.sheriff_scene != null and is_instance_valid(f.sheriff_scene):
		f.sheriff_scene.reset()
	Missions.forced = null
	SaveGame.pending = {}
	GameReset.clear_statics()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[0] == id).map(func(s: Array) -> String: return s[1])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(h: float, frames := 60) -> void:
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(frames)


## Continue, as the game does it: the save read, the story put back, a fresh valley with the save left for
## it (SaveGame.pending), till it's on. False if it isn't.
func _continue() -> bool:
	var d := SaveGame._read_file(SAVE)
	check(not d.is_empty(), "the playtest's save reads (%s)" % SaveGame.last_error)
	if d.is_empty():
		return false
	GameReset.clear_for_load(d)
	SaveGame.last_load = {}
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	# The load window frame by frame: no story scene starts in it (the playtest's started here at "12:00").
	var started_in_window := false
	for i in 60 * 3:
		await physics_frames(1)
		var f := valley.folk
		if f != null and f.sheriff_scene != null and is_instance_valid(f.sheriff_scene):
			started_in_window = true
		if not SaveGame.last_load.is_empty():
			break
	check(not SaveGame.last_load.is_empty(), "the save's on")
	check(not started_in_window, "the sheriff's scene didn't start while the save came in")
	return not SaveGame.last_load.is_empty()


func test_continue_at_dawn_waits_for_07_30_then_the_scene_with_its_cast() -> void:
	if not await _continue():
		return
	var f := valley.folk
	var c := _clock()
	check_eq(c.day, 2, "day 2")
	check(absf(c.time_of_day - 6.0) < 0.1, "06:00 by the save (%.2f)" % c.time_of_day)
	check(StoryState.has_fact("nolaw.morning") and not StoryState.has_fact("nolaw.sheriff"), "the morning, the sheriff not yet sent for")
	await physics_frames(60 * 4)
	check(f.sheriff_scene == null or not is_instance_valid(f.sheriff_scene), "not at 06:00 (%s)" % (f.sheriff_scene.result() if f.sheriff_scene else {}))
	check(not StoryState.has_fact("nolaw.sheriff"), "nothing dying yet")
	var p := _player()
	check(p.wounds.hint_up() == "" or not p.wounds.hint_up().begins_with("Hold E"), "no 'Hold E' at dawn (%s)" % p.wounds.hint_up())
	await _at(7.2)
	check(f.sheriff_scene == null or not is_instance_valid(f.sheriff_scene), "not at 07:12")
	await _at(7.55, 30)
	var started := await wait_until(func() -> bool: return f.sheriff_scene != null and is_instance_valid(f.sheriff_scene), 60 * 3)
	check(started, "at 07:30 the scene starts")
	if not started:
		return
	var m := f.sheriff_scene as SheriffDies
	m.opts["pace"] = 0.25
	check(is_instance_valid(m.doctor) and is_instance_valid(m.wife) and is_instance_valid(m.sheriff), "Doc, the wife and the sheriff there")
	var cast: Array = m.hold.cast if m.hold != null else []
	check(cast.has(m.doctor) and cast.has(m.wife), "its cast: Doc and the wife (%s)" % [cast])
	# You're by Doc's spare cot already: in to the sick room (the scene's spot), and your part.
	var in_room := false
	for i in 40:
		if m.state == &"room":
			in_room = true
			break
		p.global_position = m._local(m.data.you_spot) + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		await physics_frames(30)
	check(in_room, "the room's beats (%s)" % m.result())
	var asked := await wait_until(func() -> bool: return m._wait in [&"hold", &"answer"] or m.done, 60 * 90)
	check(asked, "to your part (%s)" % m.result())
	if m._wait == &"hold":
		var out := m._local(m.data.you_spot) - m.cot.global_position
		out.y = 0.0
		p.global_position = m.cot.global_position + out.normalized() * 1.5
		await physics_frames(5)
		p.sleep.refused = ""
		Input.action_press(&"interact")
		await wait_until(func() -> bool: return m._wait != &"hold", 60 * 6)
		Input.action_release(&"interact")
		check(m.held_him, "held him")
		# (#2016: the playtest's hold by the cot also got the bed's "Not now: there's something going on.")
		check_eq(p.sleep.refused, "", "the bed said nothing over the hold")
	var over := await wait_until(func() -> bool: return m.done, 60 * 180)
	check(over, "it plays out (%s)" % m.result())
	check_eq(StoryState.get_fact("nolaw.sheriff"), "dead", "he dies")
	check_eq(StoryState.get_fact("nolaw.acting"), "doctor", "Doc's the law")
	check(StoryState.get_fact("nolaw.deputy", false), "you're his deputy")
	check(not StoryState.has_fact("nolaw.sheriff_broken"), "not broken: its cast was there (%s)" % StoryState.get_fact("nolaw.sheriff_broken", ""))
	check(_lines_of("doctor").has("He's gone, ma'am."), "Doc: he's gone")
	check(StoryState.get_fact("nolaw.funeral_told", false), "the funeral's hour said")
	check(StoryState.has_fact("note.sheriff_dead") or Notebook.written().any(func(e: Dictionary) -> bool: return e.id == "sheriff_dead"), "the notebook has it")
