extends TestCase
## Tomorrow remembers tonight (#2256), in the valley with its real people, the screen and the keys (the rules are
## test_town_tomorrow.gd's, on the social lab's town):
## - a man laid out one evening walks over with his friend the next, says when it was on the screen, and a nod ends it;
## - the next payday's plan asks for the debt Harlan stepped into;
## - a man jailed for the night is at his bars in the morning, calls for his breakfast, and has it off the hotel's
##   landlady by way of Harlan; the badge opens the jail's iron doors; let out, he's out at its door.

const BED := Vector3(9.35, 0.4, 22.65)  # by the jail's own bed, where a sleep there wakes him

var holder: Node
var valley: ValleyWorld
var said: Array = []


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String(who.get("person_id")) if who.get("person_id") != null else "", text])


func _valley(day: int, hour: float) -> void:
	ValleyFolk.murder_auto = false
	StoryState.clear()
	said.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	await _clock(day, hour)
	Events.spoke.connect(_on_spoke)
	StoryState.set_fact("nolaw.deputy", true)


func _clock(day: int, hour: float) -> void:
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = day
	c.set_time(hour)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 4)
	valley.folk.overheard.running.clear()
	valley.folk.overheard._try_at = INF


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3) -> void:
	var p := _player()
	p.global_position = at
	p.velocity = Vector3.ZERO
	await physics_frames(2)


func _look(at: Vector3) -> void:
	var p := _player()
	var to := at - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _until(f: Callable, s: float) -> bool:
	for i in int(s * 10.0):
		if f.call():
			return true
		await physics_frames(6)
	return bool(f.call())


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _spoke(pid: StringName) -> Array:
	return said.filter(func(e: Array) -> bool: return e[0] == String(pid)).map(func(e: Array) -> String: return e[1])


func _on_screen(text: String) -> bool:
	return _player().wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains(text))


func test_he_comes_over_with_his_friend() -> void:
	await _valley(9, 21.0)
	var f := valley.folk
	var hp := f.happen
	var p := _player()
	# The rancher, on the floor by Harlan's hand last night (the blow and the fall: test_town_tomorrow's).
	hp.tomorrow.laid["rancher"] = {"day": 8, "h": 21.0, "n": 1, "came": 0, "done": false}
	hp.due.clear()
	hp.plan(9)
	check(hp.due.any(func(x: Dictionary) -> bool: return x.kind == "comeback" and x.with == ["rancher"]), "he's in tonight's plan: %s" % [hp.due])
	hp.due.clear()
	hp.stand_aside("test")
	if not check(f.folk_man(&"rancher") != null, "he's in tonight"):
		return
	check(not hp.start("comeback", ["rancher"]), "Harlan not in the room: he doesn't")
	var him := f.folk_man(&"rancher").global_position
	await _put(him + (f.room.centre() - him).normalized() * 3.5)
	if not check(await _until(func() -> bool: return hp.start("comeback", ["rancher"]), 10.0), "both in the room: he does (%s)" % [hp.log.slice(-4)]):
		return
	var h: Dictionary = hp.running[0]
	check(await _until(func() -> bool: return h.phase in ["talk", "wait"], 170.0), "up to him (%s, %s)" % [h.phase, hp.log.slice(-4)])
	var friend: StringName = h.b
	check(friend in hp.tomorrow.friends_of(&"rancher"), "with a friend of his: %s" % friend)
	check(f.folk_man(&"rancher").global_position.distance_to(p.global_position) < 3.2, "face to face (%.1f m)" % f.folk_man(&"rancher").global_position.distance_to(p.global_position))
	check(await _until(func() -> bool: return _spoke(&"rancher").any(func(x: String) -> bool: return x.contains("last night")), 10.0), "he says when it was: %s" % [said])
	check(await _until(func() -> bool: return _on_screen("last night"), 2.0), "on the screen: %s" % [p.wounds._lines])
	check(await _until(func() -> bool: return h.phase == "wait", 25.0) and _spoke(friend).size() >= 1, "his friend has his say too: %s" % [said])
	check(await _until(func() -> bool: return _on_screen("Nod: you were in the wrong"), 3.0), "and how to answer him is up: %s" % [p.wounds._lines])
	# In his place at the bar as he talks: that waits (played: he shoved at Harlan for it and floored his friend).
	check(f.manners.broke("bar_spot", p, p.global_position, {"owner": "rancher", "late": false}).is_empty() \
			and f.manners.broke("stare", p, p.global_position, {"owner": "rancher"}).is_empty(), "nor is he looked at too long, or stood in the way, meanwhile")
	# A nod: down and up again, looking at him.
	var y := f.folk_man(&"rancher").global_position + Vector3.UP * 1.6
	for i in 4:
		if hp.running.is_empty():
			break
		for k in 24:
			_look(y)
			p._pitch = rad_to_deg(p.camera.rotation.x) - 14.0 * sin(PI * k / 12.0)
			await physics_frames(1)
	check(not _on_screen("Nod: you were in the wrong"), "how to answer him is down again")
	check(hp.running.is_empty() and hp.history[-1].kind == "comeback" and hp.history[-1].end == "made_up", "a nod, and it's done: %s" % [hp.history.slice(-1)])
	var last: Array = f.heard.filter(func(e: Array) -> bool: return e[1] == "tomorrow.back.made_up")
	check(last.size() == 1 and await _until(func() -> bool: return _on_screen(String(last[0][2])), 8.0), "he says so, on the screen: %s, %s" % [last, said])
	check(await _until(func() -> bool: return f.state.get(friend) != &"called" and f.state.get(&"rancher") != &"called", 3.0), "both back to their evening")
	# And a payday's debt, stepped into the Saturday before: this Saturday's plan asks for that one.
	hp.stand_aside("test")
	await _clock(15, 13.0)
	hp.tomorrow.debts["section_hand>saloon_girl"] = {"day": 8, "h": 21.0, "how": "word", "cents": 0}
	hp.due.clear()
	hp.plan(15)
	var asked := hp.due.filter(func(x: Dictionary) -> bool: return x.kind == "dispute" and not (x.get("with", []) as Array).is_empty())
	check(asked.size() == 1 and asked[0].with == ["saloon_girl", "section_hand"], "the debt he stepped into is payday's: %s (%s)" % [asked, hp._debt_hours(&"section_hand", &"saloon_girl")])


func test_the_man_in_the_cell_has_his_breakfast() -> void:
	await _valley(9, 7.0)
	var f := valley.folk
	var hp := f.happen
	var tm := hp.tomorrow
	var p := _player()
	var man := &"miner"
	if f.folk_man(man) != null:
		f._gone(man)
	f.law.kept["miner"] = {"since": f._abs_hours() - 9.0, "why": "drunk", "whom": "miner", "name": "the miner", "folk": true, "until": f._abs_hours() + 2.0}
	f.book.put(man, &"jail", &"sit")
	await _put(f.places.at(&"hotel") + Vector3(0.0, 0.5, 0.0))
	await physics_frames(60)
	check(f.folk_man(man) == null, "nobody by: he's on the book (%.0f m off)" % p.global_position.distance_to(f.law.jail_door()))
	# Into the corridor: the badge opens the jail's iron.
	var gate := f.hall_point("jail", [7.335, 0.6, 13.6])
	var ds := valley.doors
	var iron: Array = ds.leaves.filter(func(l: DoorLeaf) -> bool: return l.iron)
	check(iron.size() == 4 and iron.all(func(l: DoorLeaf) -> bool: return ds.may_unlock(l, p)), "the deputy's ring opens the gate and the cells (%d)" % iron.size())
	StoryState.clear("nolaw.deputy")
	check(iron.all(func(l: DoorLeaf) -> bool: return not ds.may_unlock(l, p)), "no badge, no ring")
	StoryState.set_fact("nolaw.deputy", true)
	await _put(gate)
	check(await _until(func() -> bool: return f.folk_man(man) != null, 3.0), "with Harlan in the jail he's in his cell")
	var m := f.folk_man(man)
	if m == null:
		return
	await _put(f.hall_point("jail", [7.335, 0.6, 16.2]))
	_look(m.global_position + Vector3.UP * 1.4)
	var in_cell := f.hall_point("jail", [9.18, 0.6, 16.2])
	check(await _until(func() -> bool: return not _spoke(man).is_empty(), 5.0), "he calls for his breakfast: %s" % [hp.log.slice(-4)])
	check(await _until(func() -> bool: return _on_screen(_spoke(man)[0]), 2.0), "on the screen: %s" % [p.wounds._lines])
	check(await _until(func() -> bool: return _on_screen("The hotel does a plate"), 8.0), "and where it's to be had: %s" % [p.wounds._lines])
	check(not Speech.say(m, "My spot's still mine.", {"tier": Speech.Tier.PLAYER, "key": "manners.bar_spot.later"}), "no talk of his place at the bar from in there")
	await physics_frames(120)
	check(Vector2(m.global_position.x - in_cell.x, m.global_position.z - in_cell.z).length() < 1.4, "stood behind his bars (%s of %s)" % [m.global_position, in_cell])
	check_eq(hp.replies.options(p), [], "nothing to give him yet")
	# The hotel: she comes to her door, and T asks her.
	check(f.book.inside(&"hotel").has(&"landlady"), "(the landlady's in, of a morning)")
	var hotel := f.places.at(&"hotel")
	var off := hotel - f.roster.inside_door(&"hotel")
	off.y = 0.0
	await _put(hotel + off.normalized() * 0.1 + Vector3.UP * 0.1)
	check(await _until(func() -> bool: return f.folk_man(&"landlady") != null, 4.0), "she comes to her door: %s" % [hp.log.slice(-3)])
	var her := f.folk_man(&"landlady")
	if her == null:
		return
	check(f.folk_man(man) == null and f.book.inside(&"jail").has(man), "(the miner on the book again, Harlan gone from by him)")
	check(await _until(func() -> bool: _look(her.global_position + Vector3.UP * 1.3); return hp.replies.options(p) == ["reply.cell.ask"], 12.0), "T asks her for it: %s, %.1f m" % [hp.replies.options(p), her.global_position.distance_to(p.global_position)])
	check(await _until(func() -> bool: return _on_screen("wants his breakfast"), 3.0), "T's words up: %s" % [p.wounds._lines])
	await physics_frames(120)
	var leaf := ds.door_of(&"hotel", hotel)
	check(_flat(her.global_position, p.global_position) >= 0.9 and leaf.deg > 45.0, "she stands in her open door, not on his toes (%.2f m, the leaf %.0f deg)" % [_flat(her.global_position, p.global_position), leaf.deg])
	p.wounds.word.tap()
	check(p.wounds.word.said_line == "reply.cell.ask" and tm.plate, "said, and she's given it")
	check(await _until(func() -> bool: return _spoke(&"landlady").any(func(x: String) -> bool: return x.contains("plate")), 6.0), "she says so: %s" % [_spoke(&"landlady")])
	check(await _until(func() -> bool: return f.state.get(&"landlady") != &"called", 12.0), "and goes back to her work")
	# Back with it.
	await _put(f.hall_point("jail", [7.335, 0.6, 16.2]))
	check(await _until(func() -> bool: return f.folk_man(man) != null, 3.0), "he's at his bars again")
	m = f.folk_man(man)
	if m == null:
		return
	var before := _spoke(man).size()
	check(before == 1, "he doesn't ask twice in a morning: %s" % [_spoke(man)])
	check(await _until(func() -> bool: _look(m.global_position + Vector3.UP * 1.4); return hp.replies.options(p) == ["reply.cell.feed"], 5.0), "T gives it him: %s" % [hp.replies.options(p)])
	p.wounds.word.tap()
	check(await _until(func() -> bool: return _spoke(man).size() > before, 6.0), "he's his word to say to it: %s" % [_spoke(man)])
	check(not tm.plate and int(f.law.kept["miner"].fed) == f.town_day() and hp.history[-1].end == "fed", "fed, and kept: %s" % [hp.history.slice(-1)])
	# Nine o'clock: out at the jail's door.
	f.law.kept["miner"].until = f._abs_hours()
	check(await _until(func() -> bool: return tm.cells.is_empty(), 3.0), "let out at his hour")
	check(m.global_position.distance_to(f.law.jail_door()) < 3.0 and not m.has_meta(&"kept"), "out at the jail's door (%.1f m)" % m.global_position.distance_to(f.law.jail_door()))


## A man kept, saved as he stood in his cell, loaded: still there, and the breakfast he had is had.
func test_a_night_in_the_cell_through_a_save() -> void:
	await _valley(9, 7.0)
	var f := valley.folk
	var man := &"miner"
	if f.folk_man(man) != null:
		f._gone(man)
	f.law.kept["miner"] = {"since": 0.0, "why": "fight", "whom": "miner", "name": "the miner", "folk": true, "until": f._abs_hours() + 2.0}
	f.book.put(man, &"jail", &"sit")
	# Woken in the jail's own bed, a wall between them: he doesn't call to nobody.
	await _put(BED)
	check(await _until(func() -> bool: return f.folk_man(man) != null, 3.0), "in his cell")
	check(f.folk_man(man) != null and f.folk_man(man).global_position.distance_to(BED) < 8.0, "(near enough, but for the wall)")
	await physics_frames(120)
	check(f.happen.tomorrow.asked.is_empty() and not f.law.kept["miner"].has("called"), "not called through the wall")
	await _put(f.hall_point("jail", [7.335, 0.6, 16.2]))
	check(await _until(func() -> bool: return f.happen.tomorrow.asked.size() == 1, 5.0), "in his cell, and asked")
	f.happen.tomorrow.laid["rancher"] = {"day": 8, "h": 21.0, "n": 1, "came": 0, "done": false}
	var s := f.save_dict()
	f.load_dict(s)
	await physics_frames(90)
	check(f.happen.tomorrow.laid.has("rancher"), "what he owes, loaded")
	check(f.happen.tomorrow.cells.size() == 1 and f.state.get(man) == &"called" and f.folk_man(man) != null, "still in his cell: %s, %s" % [f.happen.tomorrow.cells, f.state.get(man)])
	check(f.folk_man(man) != null and f.folk_man(man).global_position.distance_to(f.hall_point("jail", [8.75, 0.6, 16.2])) < 0.6, "behind the bars")
	check_eq(f.happen.tomorrow.unfed(), ["miner"], "and still to have his breakfast")
	# Let go by hand, unfed: he's out, and holds no grudge for a breakfast he can go and buy.
	check(f.law.let_go("miner", _player()), "let go")
	await physics_frames(90)
	check(f.happen.tomorrow.cells.is_empty() and f.state.get(man) != &"called", "out of the cell")
	check(not f.happen.history.any(func(e: Dictionary) -> bool: return e.end == "not_fed"), "nothing held")
