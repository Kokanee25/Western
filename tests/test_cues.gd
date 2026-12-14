extends TestCase
## The slice's cues (#1630; Cues, config/cues.json; the whole-slice playtest of 2026-12-03, row 5): each
## fires once at its moment. The funeral's hour on its day before the mourners set out; his horse on the
## road (near it, or with him over your shoulder, and E there with him carried takes him in); the word
## sending you to the saloon once day 1's scene is over; E at the shack's barred door before a kick; G
## the first time a man who's given up is in reach.

var holder: Node
var valley: ValleyWorld
var shown: Array[String] = []


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	Cues.told_log.clear()
	shown.clear()


func after_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	Input.action_release(&"interact")
	var p := _player()
	if p:
		p.input_enabled = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	_player().wounds.shown.connect(func(text: String) -> void: shown.append(text))


func _put(at: Vector3, look_at := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if look_at != Vector3.INF:
		var to := look_at - at
		p.rotation.y = atan2(-to.x, -to.z)


func _times(id: String) -> int:
	return Cues.told_log.filter(func(x: Array) -> bool: return x[0] == id).size()


func _tap_e() -> void:
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(3)


func _nod(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(0.0, -12.0 * k - p.get_pitch_degrees()))
		await physics_frames(3)


# --- 1. The funeral's hour -------------------------------------------------------------------------

func test_the_funeral_s_hour_is_told_on_its_day() -> void:
	StoryState.set_fact("sheriff.care", "good")
	StoryState.set_fact("nolaw.murder", "done")
	await _valley()
	var c := valley.get_node(^"DayCycle") as DayCycle
	StoryState.set_fact("nolaw.sheriff", "dead", c.day - 1, 9.0)
	c.set_time(6.5)
	valley.folk._look = 0.0
	await physics_frames(60)
	check(not Cues.told("funeral"), "not before its hour (%s)" % [Cues.told_log])
	check_eq(StoryState.get_fact("nolaw.funeral_due"), "today", "the folk know it's today")
	c.set_time(7.6)
	valley.folk._look = 0.0
	await physics_frames(60)
	check(Cues.told("funeral"), "told at 07:36 (%s)" % [Cues.told_log])
	var said := shown.filter(func(x: String) -> bool: return x.contains("sheriff") and x.contains("ten"))
	check(said.size() == 1, "on screen: when and where (%s)" % [shown])
	valley.folk._look = 0.0
	await physics_frames(120)
	check_eq(_times("funeral"), 1, "once")


# --- 5 and 2. His horse, and the evening -----------------------------------------------------------

func _sheriff() -> SheriffOnRoad:
	await _valley()
	var m := Moment.start_named(&"the_sheriff", valley, null, {"pace": 0.1}) as SheriffOnRoad
	await physics_frames(10)
	var p := _player()
	_put(m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he asks")
	await _nod(p)
	check_eq(m.answer, "nod", "you nod")
	return m


func test_his_horse_is_told_near_it_and_the_sheriff_names_the_saloon() -> void:
	var m := await _sheriff()
	check(not Cues.told("horse"), "not yet: by him, not his horse")
	var to_him := (m._sheriff_at() - m.horse.global_position)
	to_him.y = 0.0
	_put(m.horse.global_position + to_him.normalized() * 4.0)
	await physics_frames(10)
	check(Cues.told("horse") and shown.any(func(x: String) -> bool: return x.begins_with("His horse.")), "near his horse: told (%s)" % [shown])
	check(not shown.any(func(x: String) -> bool: return x.contains("ride somewhere")), "not the ride's word at his horse (%s)" % [shown])
	_put(m.horse.global_position + Vector3(1.5, 0, 0))
	await physics_frames(2)
	await _tap_e()
	check(m.taken, "E by his horse: taken in")
	check(await wait_until(func() -> bool: return m.done, 60 * 30), "the doctor takes him (%s)" % m.state)
	# (#1874: the cue `evening` is retired: the sheriff on the cot says tonight, and the doctor after him)
	var said := m.timeline.map(func(x: Array) -> String: return String(x[1]))
	check(said.any(func(x: String) -> bool: return x.begins_with("shown: ") and x.contains("Occidental")), "the sheriff names the saloon (%s)" % [said])
	check(StoryState.get_fact("sheriff.meet", false) == true, "his errand's a fact (the notebook's)")
	await physics_frames(60)
	check(not Cues.told("evening"), "no evening cue any more")
	check_eq(_times("horse"), 1, "the horse once")


func test_carried_to_his_horse_e_puts_him_across_the_saddle() -> void:
	var m := await _sheriff()
	var p := _player()
	check(p.carry.take(m.sheriff), "you take him up")
	await physics_frames(10)
	check(Cues.told("horse") and shown.any(func(x: String) -> bool: return x.begins_with("Carry him to the doctor's") and x.contains("his horse")), "told the doctor's or his horse (#1845: not only the horse) (%s)" % [shown])
	_put(m.horse.global_position + Vector3(1.5, 0, 0))
	await physics_frames(5)
	check(p.carry.carrying(m.sheriff), "still over your shoulder by the horse")
	await _tap_e()
	check(m.taken, "E at his horse with him carried: across the saddle (%s)" % m.state)
	check(not p.carry.carrying(), "not left over your shoulder")


# --- 4 and 3. The shack's door, and G --------------------------------------------------------------

func test_the_barred_door_says_kick_and_g_is_shown_by_the_man_given_up() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25}) as NoJusticeCabin
	check(m != null and not m.done, "the cabin starts")
	if m == null:
		return
	var p := _player()
	var door := m.hideout._shack_door(0.0)
	_put(m.hideout._shack_door(5.0), door)
	await physics_frames(10)
	check(not Cues.told("kick"), "not before E at it")
	_put(m.hideout._shack_door(0.75), door + Vector3.UP * 0.8)
	await physics_frames(2)
	await _tap_e()
	check(Cues.told("kick") and shown.any(func(x: String) -> bool: return x.contains("Kick it")), "E at the barred door: kick it (%s)" % [shown])
	for i in 9:
		if m.door_open():
			break
		_put(m.hideout._shack_door(0.75), door + Vector3.UP * 0.8)
		p.add_look(Vector2(0.0, -8.0 - p.get_pitch_degrees()))
		await physics_frames(2)
		var was := m.kicks
		p.shove.wants = &"kick"
		await wait_until(func() -> bool: return m.kicks > was or p.shove.move == &"", 90)
		await wait_until(func() -> bool: return p.shove.move == &"", 120)
		await physics_frames(20)
	check(m.door_open(), "kicked in (%s)" % m.result())
	check_eq(_times("kick"), 1, "the kick told once")
	check(not Cues.told("law"), "no G yet")
	_put(m._local([2.1, 1.3]), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 10)
	check(gave, "Kett's given up (%s)" % m.result())
	var to_him := m.kett.global_position - p.global_position
	to_him.y = 0.0
	_put(m.kett.global_position - to_him.normalized() * 1.2, m.kett.global_position + Vector3.UP * 1.0)
	var g := await wait_until(func() -> bool: return Cues.told("law"), 60 * 2)
	check(g and shown.any(func(x: String) -> bool: return x.contains("G: bind him")), "G shown by the man given up (%s)" % [shown])
	await physics_frames(30)
	check_eq(_times("law"), 1, "once")
