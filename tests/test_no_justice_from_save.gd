extends TestCase
## No Justice's morning from a save (#2016; ChatGPT's fifth playtest, `tests/saves/day4_dawn.save`: a real
## save, day 4 06:00, the day after the funeral). On Continue the Missions table starts Joe's scene at Doc's
## from its hour; walk in and he asks. The playtest nodded as Joe said "You coming?" and it didn't count
## (the nod was finished before the prompt was up), and after you'd gone with him the notebook still sent
## you to Doc's office till the trail.

const SAVE := "res://tests/saves/day4_dawn.save"

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
	GameReset.clear_statics()
	Missions.forced = true
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	Missions.forced = null
	SaveGame.pending = {}
	GameReset.clear_statics()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _camp() -> NoJusticeCamp:
	for n in get_tree().get_nodes_in_group(&"moment"):
		if n is NoJusticeCamp and not (n as NoJusticeCamp).done:
			return n as NoJusticeCamp
	return null


func _nod(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(0.0, -12.0 * k - p.get_pitch_degrees()))
		await physics_frames(3)


func test_continue_day_four_a_nod_as_joe_asks_and_the_notebook_goes_with_you() -> void:
	var d := SaveGame._read_file(SAVE)
	check(not d.is_empty(), "the playtest's save reads (%s)" % SaveGame.last_error)
	if d.is_empty():
		return
	GameReset.clear_for_load(d)
	SaveGame.last_load = {}
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	var on := await wait_until(func() -> bool: return not SaveGame.last_load.is_empty(), 60 * 3)
	check(on, "the save's on")
	if not on:
		return
	var clock := valley.get_node(^"DayCycle") as DayCycle
	check_eq(clock.day, 4, "day 4")
	clock.set_time(10.6)
	var m: NoJusticeCamp = null
	for i in 60 * 30:
		await physics_frames(1)
		m = _camp()
		if m != null:
			break
	check(m != null, "Joe's scene at Doc's starts from its hour")
	if m == null:
		return
	var started := await wait_until(func() -> bool: return m.state == &"walk_in", 60 * 60)
	check(started, "waiting for you to come in (%s)" % m.result())
	var p := _player()
	p.global_position = m._local([4.6, 1.2]) + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var heard := await wait_until(func() -> bool: return said.has(["joe", "I'm going today. You coming?"]), 60 * 120)
	check(heard, "Joe asks (%s)" % m.result())
	# Nod as he says it, before the prompt is up.
	check(not m._waiting, "the prompt isn't up yet")
	await _nod(p)
	var out := await wait_until(func() -> bool: return m.state == &"out", 60 * 30)
	check(out, "the early nod was his answer (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.met"), "nod", "nojustice.met")
	check(not said.has(["joe", "No. ... All right."]), "Joe didn't take it for no")
	await physics_frames(60 * 3)
	var top: Dictionary = Notebook.written()[0] if not Notebook.written().is_empty() else {}
	check_eq(String(top.get("id", "")), "with_joe", "the notebook goes with Joe, not to Doc's office")
