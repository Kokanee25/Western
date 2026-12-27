extends TestCase
## The deputy's job in the valley (#2259, TownDeputy; its rules are test_town_deputy.gd's): the doctor comes out of an
## evening and asks for the round out loud; its doors tried with E, the store's found standing open and pulled to, and a
## lamp left burning put out; the next morning, after a save and a load, he comes and asks, a nod answers him, and
## payday's wage goes into the purse, once.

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
	valley.folk.badge.job.d.papers.list = []  # (papers to serve are test_town_papers_valley.gd's)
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


func _doctor_said(id: String) -> bool:
	return said.any(func(x: Array) -> bool: return x[0] == FetchHelp.DOCTOR and TownScript.words(id).has(x[1]))


func _on_screen(text: String) -> bool:
	return player.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains(text))


## Look at `at` (as the mouse does: the head's own pitch goes with it), `down` degrees under it.
func _face(at: Vector3, down := 0.0) -> void:
	var to := at - player.camera.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - down - player.get_pitch_degrees()), false)


## At `place`'s door, facing its leaf (or the front), a pace off.
func _at_door(place: String) -> void:
	var l := _job()._leaf(place)
	var at := l.middle() if l != null else valley.folk.places.at(StringName(place)) + Vector3(0, 1.2, -1.5 if valley.folk.places.at(StringName(place)).z < 0.0 else 1.5)
	var out := Vector3(0, 0, 1.0 if at.z < 0.0 else -1.0)
	player.global_position = (at + out * 1.2) if l != null else valley.folk.places.at(StringName(place)) + Vector3.UP * 0.1
	if l != null:
		player.global_position.y = valley.folk.places.at(StringName(place)).y + 0.1
	player.velocity = Vector3.ZERO
	await physics_frames(20)
	_face(at)
	await physics_frames(3)


func _press_e() -> void:
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	await physics_frames(3)


func test_the_round_asked_walked_and_told_and_the_wage_after_a_load() -> void:
	StoryState.clear()
	await _valley(7, 18.0)
	StoryState.set_fact("nolaw.deputy", true, 3, 9.0)
	await _by_doctors()
	check(await _until(func() -> bool: return _job().asked_from == 7, 90.0), "he comes out and asks: %s" % [valley.folk.badge.report()])
	check(_doctor_said("deputy.round.ask") and _doctor_said("deputy.round.doors"), "out loud: %s" % [said.slice(-4)])
	check(await _until(func() -> bool: return _on_screen("The round, after ten"), 8.0), "and what to do is on the screen: %s" % [player.wounds._lines])
	# Out on the street after ten, by the bank: the store's put open out of sight.
	_job()._night(7).find = {"kind": "door", "place": "general_store", "up": false, "done": false}
	player.global_position = player.clear_spot_near(valley.folk.places.at(&"bank") + Vector3(6, 0, -6))
	player.rotation.y = -PI / 2.0  # (east, away from it)
	await _at(7, 22.2)
	check(await _until(func() -> bool: return bool(_job()._night(7).find.up), 10.0), "the store's door stands open: %s, seen %s" % [_job().report(), valley.folk.seen(valley.folk.places.at(&"general_store"))])
	var leaf := _job()._leaf("general_store")
	check(leaf != null and not leaf.is_shut(), "on its hinge")
	await _at_door("bank")
	check(await _until(func() -> bool: return player.wounds.hint_up() == "E: try the door", 3.0), "at the bank's front the key's up: \"%s\"" % player.wounds.hint_up())
	await _press_e()
	check(_job()._night(7).tried == ["bank"], "E tries it: %s" % [_job()._night(7)])
	check(_on_screen("The bank's door: locked."), "and says so: %s" % [player.wounds._lines])
	await _at_door("undertaker")
	var knocks := player.knock.count
	check(await _until(func() -> bool: return player.wounds.hint_up() == "E: try the door", 3.0), "at the undertaker's too: \"%s\"" % player.wounds.hint_up())
	await _press_e()
	check(_job()._night(7).tried == ["bank", "undertaker"] and player.doors.last == &"tried" and player.knock.count == knocks, "the undertaker's, tried and not banged on: %s, %s" % [_job()._night(7).tried, player.doors.last])
	check(_job().walked(_job()._night(7)), "that's the street walked")
	# The store's, standing open: E pulls it to, and it's seen to.
	player.global_position = valley.folk.places.at(&"general_store") + Vector3(0, 0.1, 0.3)
	player.velocity = Vector3.ZERO
	await physics_frames(10)
	_face(valley.folk.places.at(&"general_store") + Vector3(0, 1.2, -2.0))
	check(await _until(func() -> bool: return player.wounds.hint_up() == "E: pull the door to", 3.0), "at the open one the key's up: \"%s\"" % player.wounds.hint_up())
	await _press_e()
	check(await _until(func() -> bool: return bool(_job()._night(7).find.get("done", false)), 6.0), "shut by you: %s" % [_job()._night(7)])
	check(await _until(func() -> bool: return _on_screen("standing open. You pull it to. That's the round."), 6.0), "said so: %s" % [player.wounds._lines])
	# Slept, saved, loaded: a Saturday morning, the first of July.
	valley.folk.news.overnight()
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 8
	clock.set_time(8.0)
	(valley.folk.news.versions.get(FetchHelp.DOCTOR, {}) as Dictionary).erase(int(_job()._night(7).round))  # (nobody's told him)
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.capture(get_tree())))  # (as SaveGame.write does)
	holder.queue_free()
	await physics_frames(3)
	StoryState.clear()
	await _valley(8, 8.0)
	SaveGame.apply(get_tree(), kept)
	await _at(8, 8.5)
	(valley.folk.news.versions.get(FetchHelp.DOCTOR, {}) as Dictionary).erase(int(_job()._night(7).round))
	check(_job().asked_from == 7 and _job().walked(_job()._night(7)), "loaded: %s" % [_job().report()])
	said = []
	var cents := player.purse.cents
	await _by_doctors()
	check(await _until(func() -> bool: return valley.folk.badge.cur.get("phase", "") == "ask", 90.0), "he comes and asks: %s" % [valley.folk.badge.report()])
	check(await _until(func() -> bool: return _on_screen("Nod: you walked it"), 8.0), "how to answer's on the screen: %s" % [player.wounds._lines])
	var man := valley.folk.folk_man(FetchHelp.DOCTOR)
	for i in 4:
		if valley.folk.badge.cur.get("phase", "") != "ask":
			break
		for k in 24:
			_face(man.global_position + Vector3.UP * 1.5, 14.0 * sin(PI * k / 12.0))
			await physics_frames(1)
	check(_job()._night(7).answered == "yes", "a nod: %s, %s, %s off" % [_job()._night(7), _job().log.slice(-4), man.global_position.distance_to(player.global_position)])
	check(await _until(func() -> bool: return said.any(func(x: Array) -> bool: return String(x[1]).begins_with("Good. The store's door standing open")), 10.0), "he says it's what the round's for: %s" % [said])
	check(await _until(func() -> bool: return player.purse.cents > cents, 20.0), "payday: %s" % [said])
	check_eq(player.purse.cents - cents, 6 * 250, "six days at 75 dollars a month")
	check(await _until(func() -> bool: return _on_screen("The county pays you $15.00"), 5.0), "on the screen: %s" % [player.wounds._lines])
	check(await _until(func() -> bool: return valley.folk.badge.cur.is_empty(), 20.0), "he goes back to his day")
	check(not await _until(func() -> bool: return not valley.folk.badge.cur.is_empty(), 12.0), "and has no more to say: %s" % [_job().lines()])
	var again: Dictionary = bytes_to_var(var_to_bytes(valley.folk.badge.to_dict()))
	valley.folk.badge.from_dict(again)
	check(_job().wage_due() == 0, "paid, and paid still after a load")


func test_a_lamp_left_burning_goes_out_when_you_try_the_door() -> void:
	StoryState.clear()
	await _valley(3, 21.9)
	StoryState.set_fact("nolaw.deputy", true, 2, 9.0)
	_job().asked_from = 3
	_job().asked_day = 3
	_job()._night(3).find = {"kind": "lamp", "place": "undertaker", "up": false, "done": false}
	player.global_position = player.clear_spot_near(valley.folk.places.at(&"bank") + Vector3(-6, 0, -6))
	player.rotation.y = PI / 2.0
	await _at(3, 22.3)
	check(await _until(func() -> bool: return bool(_job()._night(3).find.up), 10.0), "put there: %s" % [_job().report()])
	check(await _until(func() -> bool: return bool(valley.folk.lights.report().undertaker.lit), 4.0), "a light at the undertaker's, and him abed")
	await _at_door("undertaker")
	await _press_e()
	check(bool(_job()._night(3).find.done), "the door tried: %s" % [_job()._night(3)])
	check(_on_screen("the lamp goes out"), "%s" % [player.wounds._lines])
	check(await _until(func() -> bool: return not bool(valley.folk.lights.report().undertaker.lit), 4.0), "and it's dark")
