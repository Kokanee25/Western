extends TestCase
## A paper served in the valley (#2272, TownPapers; its rules are test_town_papers.gd's): of a payday evening the doctor
## comes out and gives it to you out loud, with how to serve it on the screen; in the saloon T at the shift boss hands it
## over and he answers out loud; the next Saturday morning, after a save and a load, the doctor asks, a nod answers him,
## and the dollar is in the wage that goes into your purse, once.

const BOSS := &"shift_boss"

var holder: Node
var valley: ValleyWorld
var player: Player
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
	player = null
	await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([(who as HumanBody).person_id if who is HumanBody else &"", text])


func _valley(day: int, hour: float) -> void:
	ValleyFolk.murder_auto = false
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	player = get_tree().get_first_node_in_group(&"player") as Player
	await _at(day, hour)


func _at(day: int, hour: float) -> void:
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = day
	clock.set_time(hour)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 2)


func _until(cond: Callable, s: float) -> bool:
	for i in int(s * 10.0):
		if cond.call():
			return true
		await physics_frames(6)
	return bool(cond.call())


func _job() -> TownDeputy:
	return valley.folk.badge.job


func _by_doctors() -> void:
	player.global_position = player.clear_spot_near((valley.folk.doctor_where().at as Vector3) + Vector3(4, 0, 4))
	await physics_frames(5)


func _said(who: StringName, id: String) -> bool:
	return said.any(func(x: Array) -> bool: return x[0] == who and TownScript.words(id).has(x[1]))


func _on_screen(text: String) -> bool:
	return player.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains(text))


## Look at `at` (the head's own pitch with it), `down` degrees under it.
func _face(at: Vector3, down := 0.0) -> void:
	var to := at - player.camera.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - down - player.get_pitch_degrees()), false)


## Nod at the doctor till he's done asking.
func _nod() -> void:
	var man := valley.folk.folk_man(FetchHelp.DOCTOR)
	for i in 4:
		if valley.folk.badge.cur.get("phase", "") != "ask":
			return
		for k in 24:
			_face(man.global_position + Vector3.UP * 1.5, 14.0 * sin(PI * k / 12.0))
			await physics_frames(1)


func test_a_paper_given_served_asked_after_and_paid_for() -> void:
	StoryState.clear()
	await _valley(1, 18.6)
	StoryState.set_fact("nolaw.deputy", true, 1, 9.0)
	_job().asked_from = 1  # (the round's asked for already: his other matter)
	_job().asked_day = 1
	await _by_doctors()
	check(await _until(func() -> bool: return _job().papers.in_hand() == "hundred_eighteen", 90.0), "he comes out with it: %s" % [valley.folk.badge.report()])
	check(_said(FetchHelp.DOCTOR, "deputy.paper.give.hundred_eighteen") and _said(FetchHelp.DOCTOR, "deputy.paper.fee.hundred_eighteen"), "out loud: %s" % [said.slice(-4)])
	check(await _until(func() -> bool: return _on_screen("A paper for the shift boss."), 8.0), "and how to serve it is on the screen: %s" % [player.wounds._lines])
	# The saloon, the shift boss at his glass.
	await _at(1, 20.0)
	valley.folk.happen.due.clear()
	valley.folk.happen.stand_aside("test")
	valley.folk.overheard.running.clear()
	valley.folk.overheard._try_at = INF
	var boss := valley.folk.folk_man(BOSS)
	if not check(boss != null, "he's in tonight"):
		return
	player.global_position = boss.global_position + Vector3(1.6, 0.0, 0.0)
	player.velocity = Vector3.ZERO
	await physics_frames(3)
	check(await _until(func() -> bool:
		_face(boss.global_position + Vector3.UP * 1.1)
		return valley.folk.happen.replies.options(player) == ["reply.paper.serve"], 15.0), "T is the paper, to him: %s" % [valley.folk.happen.replies.options(player)])
	check(await _until(func() -> bool: return _on_screen("T: \"This is for you."), 4.0), "and the screen says so: %s" % [player.wounds._lines])
	player.wounds.word.tap()
	check(player.wounds.word.said_line == "reply.paper.serve", "said: %s" % player.wounds.word.said_line)
	check_eq(_job().papers.in_hand(), "", "it's his")
	check(await _until(func() -> bool: return ["takes", "sour", "throws"].any(func(h: String) -> bool: return _said(BOSS, "reply.paper.%s.hundred_eighteen" % h)), 8.0), "and he answers out loud: %s" % [said.slice(-4)])
	check(valley.folk.happen.replies.options(player).is_empty(), "nothing more to hand him")
	# A week's end, saved and loaded, and nobody's told the doctor.
	var rid := int(_job().papers.held.hundred_eighteen.rid)
	check(rid > 0, "it's news")
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 8
	clock.set_time(8.0)
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.capture(get_tree())))
	holder.queue_free()
	await physics_frames(3)
	StoryState.clear()
	await _valley(8, 8.0)
	SaveGame.apply(get_tree(), kept)
	await _at(8, 8.5)
	for k: String in _job().nights:
		_job().nights[k].answered = "heard"
	(valley.folk.news.versions.get(FetchHelp.DOCTOR, {}) as Dictionary).erase(rid)
	check_eq(String(_job().papers.held.hundred_eighteen.state), "served", "loaded")
	said = []
	var cents := player.purse.cents
	await _by_doctors()
	check(await _until(func() -> bool: return valley.folk.badge.cur.get("phase", "") == "ask", 150.0), "he comes and asks: he's %s, you %s; %s" % [valley.folk.folk_man(FetchHelp.DOCTOR).global_position if valley.folk.folk_man(FetchHelp.DOCTOR) != null else null, player.global_position, valley.folk.badge.report()])
	check(await _until(func() -> bool: return _on_screen("Nod: he's got it."), 8.0), "how to answer's on the screen: %s" % [player.wounds._lines])
	await _nod()
	check(await _until(func() -> bool: return _said(FetchHelp.DOCTOR, "deputy.paper.good"), 10.0), "a nod: %s" % [said])
	check(await _until(func() -> bool: return player.purse.cents >= cents + 8 * 250 + 100, 25.0), "eight days and a dollar: %d, %s" % [player.purse.cents - cents, said])
	check(await _until(func() -> bool: return valley.folk.badge.cur.is_empty(), 20.0), "he goes back to his day")
	check_eq(player.purse.cents - cents, 8 * 250 + 100, "and no more than that")
	valley.folk.badge.from_dict(bytes_to_var(var_to_bytes(valley.folk.badge.to_dict())))
	check(_job().wage_due() == 0 and _job().papers.unpaid().is_empty(), "paid still after a load")
