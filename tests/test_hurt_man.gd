extends TestCase
## The man you laid out (#2230, FetchHelp, CivilianBrain), in the valley of an ordinary evening. The blind playtest's lay
## on the saloon's boards from half past seven till past midnight, the doctor a metre off and nothing done:
## - out cold a moment and nobody gone for the doctor: he comes to, says so, sits where he is, and goes home for the night;
## - out for hours, the doctor come: he tends him and says so, and he's got home once nobody's looking.

var holder: Node
var valley: ValleyWorld
var said: Array = []


func before_each() -> void:
	said = []
	Events.spoke.connect(_on_spoke)


func after_each() -> void:
	Events.spoke.disconnect(_on_spoke)
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([who, text])


func _until(cond: Callable, s: float) -> bool:
	for i in int(s * 60.0):
		if cond.call():
			return true
		await physics_frames(1)
	return cond.call()


func _room_man(but: Array) -> HumanBody:
	var f := valley.folk
	for id: StringName in f.room.ins:
		var m := f.folk_man(id)
		if m != null and id != BarService.BARKEEP and id != TownDrunk.ID and not but.has(id) and not m.limp \
				and not f._person(id).has("act") and f.state.get(id) == &"in" and not f.news._is_story(id):
			return m
	return null


## A blow that puts him out for `cold_s`.
func _lay_out(m: HumanBody, cold_s: float) -> void:
	m.take_blow(m.parts.get(&"head"), 90.0, m.global_position + Vector3.UP * 1.6, Vector3.RIGHT)
	m.physiology.concussion = cold_s
	m.go_limp()


func test_a_man_knocked_cold_is_seen_to_and_got_home() -> void:
	ValleyFolk.murder_auto = false
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = 3
	c.set_time(20.0)
	await physics_frames(1)
	var f := valley.folk
	f._look = 0.0
	await physics_frames(60 * 4)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	# Out cold a few seconds, and nobody with the duty to run.
	for id: StringName in f.people:
		var b := TownManners._brain(f.folk_man(id))
		if b != null:
			b.dials["duty"] = 0.0
	var m := _room_man([])
	if m == null:
		check(false, "a man in the room")
		return
	var b := TownManners._brain(m)
	_lay_out(m, 3.0)
	check(await _until(func() -> bool: return not m.limp and not m.rising and m.physiology.is_conscious(), 45.0), "he comes to and gets up (limp %s, awake %s, hurt %s)" % [m.limp, m.physiology.is_conscious(), b.hurt])
	check(f.fetch.trail.any(func(x: Array) -> bool: return x[1] == "comes round" and x[2] == m.person_id), "come round (%s)" % [f.fetch.trail.slice(-4)])
	check(await _until(func() -> bool: return m.pose == &"sit_ground", 3.0), "he sits where he is")
	# (He minds his head and nothing else: the blind evening's got up to crowd Harlan out of his spot at the bar.)
	check(not f.manners.notices(m, p, m.global_position, true), "sat hurt, he answers nothing you do")
	check(await _until(func() -> bool: return f.fetch.home.has(m.person_id), FetchHelp.SIT_FOR + 5.0), "nobody gone for the doctor: he takes himself off home (%s)" % [f.fetch.trail.slice(-4)])
	check(f.state.get(m.person_id) != &"in", "off out of the room (%s)" % f.state.get(m.person_id))
	# Another, out for hours; the doctor sent for.
	var n := _room_man([m.person_id])
	if n == null:
		check(false, "another man in the room")
		return
	var id := n.person_id
	_lay_out(n, 1.0e6)
	await physics_frames(60 * 3)
	f.fetch._call_doctor(n)
	check(await _until(func() -> bool: return f.fetch.calls.any(func(x: Dictionary) -> bool: return x.down == n and x.man is HumanBody), 30.0), "the doctor's out on it (%s)" % [f.fetch.report()])
	var call: Dictionary = f.fetch.calls.filter(func(x: Dictionary) -> bool: return x.down == n)[0] if not f.fetch.calls.is_empty() else {}
	if call.is_empty():
		return
	# (Walked there: the way's test_runner's.)
	(call.man as HumanBody).global_position = n.global_position + Vector3(0.9, 0.1, 0.0)
	check(await _until(func() -> bool: return call.stage == &"tend", 30.0), "he's at him (%s)" % call.stage)
	var words: Array = TownScript.words("doctor.tend.out")
	check(await _until(func() -> bool: return said.any(func(x: Array) -> bool: return x[0] == call.man and words.has(x[1])), 5.0), "and says how he is (%s)" % [said.slice(-3)])
	call.t = FetchHelp.TEND_FOR - 1.0
	p.global_position = ValleyFolk._body_at(n) + Vector3(2.0, 0.2, 0.0)
	await physics_frames(60 * 4)
	check(not f.fetch.home.has(id), "you stood over him, nobody vanishes")
	p.global_position = f.places.at(&"saloon") + Vector3(80.0, 1.0, 80.0)
	check(await _until(func() -> bool: return f.fetch.home.has(id), 20.0), "nobody looking: he's got home (%s; seen %s)" % [f.fetch.trail.slice(-4), f.seen_man_at(ValleyFolk._body_at(n)) if is_instance_valid(n) else "-"])
	check(f.fetch.calls.is_empty(), "and the doctor's done")
	c.set_time(23.5)
	f._look = 0.0
	await physics_frames(60 * 3)
	check(not f.room.ins.has(id) and not f.room.ins.has(m.person_id), "neither's back at the bar that night")
