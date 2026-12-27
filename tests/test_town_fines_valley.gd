extends TestCase
## The county's money in the valley (#2272, TownFines; its rules are test_town_fines.gd's): in the saloon of an evening T at a
## man who's been at fists takes three dollars off him into your purse, and at the barkeep over his bar the card table's five;
## after a save and a load the doctor asks, a nod hands over the one, and the same morning's wage is paid whole.

const MAN := &"miner"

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


## Beside `m` and looking at him till T is `line`; then T, and he answers out loud with one of `ways`.
func _ask(m: HumanBody, line: String, prompt: String, ways: Array) -> void:
	check(await _until(func() -> bool:
		_face(m.global_position + Vector3.UP * 1.2)
		return valley.folk.happen.replies.options(player) == [line], 15.0), "T is %s: %s" % [line, valley.folk.happen.replies.options(player)])
	check(await _until(func() -> bool: return _on_screen(prompt), 4.0), "and the screen says so: %s" % [player.wounds._lines])
	player.wounds.word.tap()
	check_eq(player.wounds.word.said_line, line, "said")
	check(await _until(_answered.bind(m, ways), 8.0), "he answers out loud: %s" % [said.slice(-4)])


## Has he said one of `ways` (its words after any {sum})?
func _answered(m: HumanBody, ways: Array) -> bool:
	for w: String in ways:
		for words: String in TownScript.words(w):
			var end := words.get_slice("}", words.get_slice_count("}") - 1)
			if said.any(func(x: Array) -> bool: return x[0] == m.person_id and String(x[1]).ends_with(end)):
				return true
	return false


## He's walked up to where you were, and you've stepped by him as he came (played: he stood two minutes with his back to
## you): he comes round to you.
func _step_past_him() -> void:
	var b := valley.folk.badge
	check(await _until(func() -> bool: return b.cur.get("phase", "") == "come", 60.0), "he sets out: %s" % [b.report()])
	var man: HumanBody = b.cur.man
	var to: Vector3 = b.cur.to
	var dir := (man.global_position - to) * Vector3(1, 0, 1)
	dir = dir.normalized()
	player.global_position = to + dir * 1.4 + dir.cross(Vector3.UP) * 0.5
	man.global_position = to + dir * 1.1
	man.look_at(man.global_position - dir, Vector3.UP, true)
	b.cur.brain.go_to(man.global_position, to)  # (he's there: nowhere left to walk)
	b.cur.brain.senses.known.erase(player)
	await physics_frames(60)
	check(b.cur.get("phase", "") == "come" and not b.cur.brain.senses.sees(player), "his back's to you: %s" % [b.report()])
	check(await _until(func() -> bool: return b.cur.get("phase", "") != "come", 20.0), "he finds you at his elbow: %s" % [b.report()])


func test_a_fine_and_the_tables_fee_taken_and_one_turned_in() -> void:
	StoryState.clear()
	await _valley(7, 20.0)
	StoryState.set_fact("nolaw.deputy", true, 1, 9.0)
	_job().asked_from = 1
	_job().asked_day = 7
	_job().d.papers.list = []
	var hp := valley.folk.happen
	hp.due.clear()
	hp.stand_aside("test")
	valley.folk.overheard.running.clear()
	valley.folk.overheard._try_at = INF
	var man := valley.folk.folk_man(MAN)
	var keeper := valley.folk.folk_man(TownFines.KEEPER)
	if not check(man != null and keeper != null, "both in tonight"):
		return
	hp.money.cents[MAN] = 900
	hp.money.cents[TownFines.KEEPER] = 2000
	# A mild man: he pays.
	valley.folk._person(MAN)["dials"] = {"temper": 0.0, "nerve": 0.0}
	# Another who fought stands at his elbow, and was first: it's the man you face who's fined.
	var other: HumanBody = null
	for pid: StringName in valley.folk.people:
		if valley.folk.state.get(pid) == &"in" and not pid in [MAN, TownFines.KEEPER] and hp.may_cast(pid):
			other = valley.folk.folk_man(pid)
			break
	check(other != null, "a second man")
	other.global_position = player.clear_spot_near(man.global_position + Vector3(0.0, 0.0, 1.0))
	hp.offence([other.person_id, MAN])
	var cents := player.purse.cents
	player.global_position = player.clear_spot_near(man.global_position + Vector3(1.6, 0.0, 0.0))
	await physics_frames(3)
	await _ask(man, "reply.fine.fight", "You've been fighting. That's three dollars.", ["reply.fine.pays", "reply.fine.sour"])
	check_eq([player.purse.cents - cents, hp.money.has(MAN)], [300, 600], "out of his pocket and into yours")
	valley.folk.badge.job.fines.answered(other.person_id)
	check(await _until(func() -> bool: return _on_screen("$3.00 of it the county's"), 4.0), "and you're told whose it is: %s" % [player.wounds._lines])
	# Over the bar.
	_job().fines.table = {"month": "1882-06", "asked": 7, "word": -1, "n": 0}
	var bar := valley.folk.places.at(&"bar_north") if valley.folk.places.has(&"bar_north") else keeper.global_position + Vector3(0, 0, 2)
	player.global_position = player.clear_spot_near(Vector3(keeper.global_position.x, bar.y, bar.z))
	await physics_frames(3)
	await _ask(keeper, "reply.fine.table", "I've come for the county's five dollars.", ["reply.table.pays", "reply.table.sour"])
	check_eq(player.purse.cents - cents, 800, "five more")
	# Saturday, saved and loaded: he's heard of the fine.
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.capture(get_tree())))
	holder.queue_free()
	await physics_frames(3)
	StoryState.clear()
	await _valley(8, 8.0)
	SaveGame.apply(get_tree(), kept)
	await _at(8, 8.5)
	_job().d.papers.list = []
	for k: String in _job().nights:
		_job().nights[k].answered = "heard"
	check_eq(_job().fines.in_pocket(), 800, "the county's eight dollars, loaded")
	valley.folk.news._told(MAN, FetchHelp.DOCTOR, int(_job().fines.takes[0].rid))
	said = []
	cents = player.purse.cents
	await _by_doctors()
	await _step_past_him()
	check(await _until(func() -> bool: return valley.folk.badge.cur.get("phase", "") == "ask", 150.0), "he comes and asks: %s" % [valley.folk.badge.report()])
	check(await _until(func() -> bool: return _on_screen("Nod: hand over what you took."), 8.0), "how to answer's on the screen: %s" % [player.wounds._lines])
	await _nod()
	check(await _until(func() -> bool: return valley.folk.badge.cur.is_empty(), 40.0), "he says it all")
	check_eq(valley.folk.happen.money.county, 300, "three dollars in the book")
	check_eq(player.purse.cents - cents, 8 * 250 - 300, "and his days' pay whole: %s" % [said])
	check_eq(_job().fines.in_pocket(), 500, "the table's still to be asked for")
