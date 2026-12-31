extends TestCase
## No Law's funeral (#868; Funeral, config/moments/funeral.json, ValleyFolk's `_funeral_step`): the
## town says when it is; the day after the sheriff dies the mourners are at the grave; attended, you
## hear the prayer, the Baron's offer and her refusal, he has a word for you and she thanks you;
## missed, it's said without you and the town says so once; from the lane, it's `distance`; the
## clock past it unseen, the grave's filled. The night's men borrowed for it come to work after.

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[0] == id).map(func(s: Array) -> String: return s[1])


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(day: int, h: float, frames := 10) -> void:
	_clock().day = day
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(frames)


func _put(at: Vector3, toward := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if toward != Vector3.INF:
		p.rotation.y = atan2(-(toward.x - at.x), -(toward.z - at.z))


## The sheriff died on day 2, Sunday 25 June (the facts his last day leaves): the funeral is Monday's
## (#1832's calendar: on a Sunday the townsman's at his breakfast and his walk, not his post).
func _sheriff_dead() -> void:
	StoryState.set_fact("nolaw.murder", "done", 1, 22.0)
	for k: String in ["nolaw.morning", "nolaw.deputy"]:
		StoryState.set_fact(k, true, 2, 8.0)
	StoryState.set_fact("nolaw.sheriff", "dead", 2, 9.0)


func _grave() -> Vector3:
	var g: Array = valley.folk._funeral_data.grave
	return Vector3(float(g[0]), valley.folk.ground(float(g[0]), float(g[1])), float(g[1]))


func test_attended() -> void:
	await _valley()
	var f := valley.folk
	_sheriff_dead()
	# The day he died: the town knows when.
	await _at(2, 12.0, 70)
	check_eq(StoryState.get_fact("nolaw.funeral_due"), "tomorrow", "the day before")
	check_eq(String(f.line_for("townsman")[0]), "funeral.announce", "the townsman says when (%s)" % [f.line_for("townsman")])
	check(f.funeral == null, "not yet")
	# (Down in town, your back to the hill, as they set out: #1526, nobody's put at the grave in your view.)
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))
	await _at(3, 9.0)
	check_eq(StoryState.get_fact("nolaw.funeral_due"), "today", "that morning")
	# You're up at the grave at its hour (the barkeep, at his bar from ten, gathered then: you in town).
	var g := _grave()
	await _at(3, 10.1, 60 * 3)
	_put(g + Vector3(0.0, 0.0, 4.0), g)
	await physics_frames(10)
	var m := f.funeral as Funeral
	check(m != null and m.state == &"gather", "the funeral starts by the clock (%s)" % (m.result() if m else {}))
	if m == null:
		return
	m.opts["pace"] = 0.3
	await physics_frames(90)
	# Everyone's there, heads bowed, the day folk and the night's men among them.
	var want := (m.data.mourners as Array).size()
	check_eq(m.men.size(), want, "all the mourners (%s)" % [m.men.keys()])
	check(m.men.values().all(func(x: Variant) -> bool: return Speech.in_scene(x)), "the mourners are the scene's (Speech.claim, #2089)")
	var held_men: Array = m.men.values()
	var bowed := 0
	var at_spot := 0
	for md: Dictionary in m.data.mourners:
		var man := m.man(StringName(md.id))
		if man == null:
			continue
		if man.pose == &"mourn":
			bowed += 1
		if Funeral._flat(man.global_position, m.spot(md.spot)) < 0.6:
			at_spot += 1
		check(absf(man.global_position.y - g.y) < 0.4, "%s on the ground (%.2f, the grave %.2f)" % [md.id, man.global_position.y, g.y])
	check_eq(at_spot, want, "each at his place by the grave")
	check(bowed >= want - 2, "heads bowed (%d of %d)" % [bowed, want])
	check(m.coffin.visible and not m.filled.visible, "the box by the open grave")
	check(f.folk_man(&"dying_sheriff") == null, "his body isn't at the doctor's any more")
	var over := await wait_until(func() -> bool: return m.done, 60 * 150)
	check(over, "it plays out (%s)" % m.result())
	check_eq(StoryState.get_fact("nolaw.funeral"), "attended", "attended")
	check(_lines_of("preacher").size() == 3 and _lines_of("preacher")[0].begins_with("Man that is born of a woman") and _lines_of("preacher")[2] == "Amen.", "the burial words, the committal, Amen (%s)" % [_lines_of("preacher")])
	check(_lines_of("loudmouth").has("He fined me twice, and I'll own I had it coming both times.") and _lines_of("barkeep").has("Never once took a drink on the house. I'd pour it and he'd leave the dime."), "two of the town (%s)" % [said])
	var bl := _lines_of("baron")
	check(bl.size() == 4 and bl[0].begins_with("It is a hard day, ma'am,") and bl[1].begins_with("Forgive me, ma'am;"), "the Baron's offer, and his pardon after her answer (%s)" % [bl])
	check_eq(bl.slice(2), ["Mr. Harlan. A sad day for the county, and I'd not have chosen it to make your acquaintance.",
			"You have the spring above the creek, I'm told, and the only sweet water for some miles. I have admired it from the road."], "his word to you, and the spring")
	check_eq(_lines_of("wife"), ["He's not covered over yet.", "You came, Mr. Harlan. He'd have noticed that."], "her refusal, her thanks")
	check_eq(StoryState.get_fact("nolaw.offer_heard"), true, "you heard the offer")
	check_eq(StoryState.get_fact("baron.met"), true, "the Baron's met you")
	check(not m.coffin.visible, "the box is down")
	# The town walks back to work, one by one; the widow stays by the grave.
	await wait_until(func() -> bool: return m._go_at.is_empty(), 60 * 30)
	check(m.man(&"wife") != null and m.man(&"townsman") == null, "the widow stays, the town goes")
	check_eq(String(f.state[&"townsman"]), "coming", "the townsman's on his way back to his post")
	check(m._leaving.has(&"baron") or f.state[&"baron"] == &"out", "the Baron's leaving")
	# Nobody's taken out of the world while you're stood there looking, and the grave stays open.
	_put(m.spot([0.0, 14.0]), m.grave)
	await physics_frames(60 * 12)
	check(m.man(&"miner") != null and m.man(&"barkeep") != null, "they walk off; nobody's gone from near you (%s)" % m.result())
	check(not m.filled.visible, "the grave's open while you're there")
	# You go; they go; the grave's filled.
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))  # in the street, your back to the hill
	var gone := await wait_until(func() -> bool: return m.men.is_empty() and m.filled.visible, 60 * 30)
	check(gone, "the hill's empty and the grave filled (%s)" % m.result())
	check(held_men.all(func(x: Variant) -> bool: return not Speech.in_scene(x)), "and nobody's the scene's after it (released)")
	# (The barkeep's day has him at his bar from ten (#1167): given back, he's straight out on it again.)
	var bk_back: bool = f._waiting.has(&"barkeep") or (f.folk_man(&"barkeep") != null and f.state[&"barkeep"] in [&"coming", &"in"])
	check(bk_back and f._waiting.has(&"wife") and f._waiting.has(&"baron"), "the borrowed and the act's men are back waiting (or on their day), not freed")
	# That night the barkeep's behind his bar as ever.
	await _at(3, 21.0, 30)
	var bk := f.folk_man(&"barkeep")
	check(bk != null and f.state[&"barkeep"] == &"in" and bk.physiology.alive and bk.get_node_or_null(^"Brain") != null, "the barkeep's at work that night (%s)" % f.report().get("barkeep"))
	check(f.funeral == m and StoryState.get_fact("nolaw.funeral") == "attended", "once only")


func test_missed_and_from_a_distance() -> void:
	await _valley()
	var f := valley.folk
	_sheriff_dead()
	f._funeral_data["gather_h"] = 0.0  # (started by hand below, not by the folk's clock as they set out: #1526)
	# In town at its hour, by the townsman: he says it's time and walks off up the hill.
	await _at(3, 9.5, 70)
	var tm := f.folk_man(&"townsman")
	check(tm != null, "the townsman's at his post")
	if tm == null:
		return
	f._said_n["funeral.announce_today"] = 1
	_put(tm.global_position + Vector3(2.0, 0.0, 6.0), tm.global_position)
	var m := f.start_funeral({"pace": 0.1}) as Funeral
	await physics_frames(5)
	check(_lines_of("townsman").has("It's time. They're burying him now, up the hill."), "it's time (%s)" % [said])
	check(m.man(&"townsman") == tm and Funeral._flat(tm.global_position, m.grave) > 100.0, "he walks: not gone from under your eyes")
	said.clear()
	var over := await wait_until(func() -> bool: return m.done, 60 * 90)
	check(over, "it's said without you (%s)" % m.result())
	check_eq(StoryState.get_fact("nolaw.funeral"), "missed", "missed")
	check_eq(said, [], "nothing heard from town")
	check_eq(StoryState.get_fact("nolaw.offer_heard"), false, "the offer not heard")
	check(not StoryState.has_fact("baron.met"), "the Baron hasn't met you")
	check_eq(String(f.line_for("townsman")[0]), "funeral.missed", "the town says so, once (%s)" % [f.line_for("townsman")])
	m.reset()
	await physics_frames(3)
	check(f.state[&"baron"] == &"out" and f._waiting.has(&"baron"), "taken back")
	# Again, watched from down the lane: seen, not near.
	StoryState.clear("nolaw.funeral")
	StoryState.clear("nolaw.offer")
	var g := _grave()
	_put(g + Vector3(6.0, 0.0, 30.0), g)
	m = f.start_funeral({"pace": 0.1}) as Funeral
	check(m._in_sight(_player().global_position), "the grave's in sight from the lane")
	over = await wait_until(func() -> bool: return m.done, 60 * 90)
	check(over and StoryState.get_fact("nolaw.funeral") == "distance", "from a distance (%s)" % m.result())
	check(_lines_of("baron").is_empty() and _lines_of("wife").is_empty(), "too far to hear the offer (%s)" % [said])
	check_eq(String(f.line_for("townsman")[0]), "funeral.distance", "the town saw you stand off (%s)" % [f.line_for("townsman")])


func test_the_clock_past_it() -> void:
	await _valley()
	var f := valley.folk
	_sheriff_dead()
	await _at(4, 8.0)
	var m := f.funeral as Funeral
	check(m != null and m.done and m.filled.visible and m.men.is_empty(), "buried without you (%s)" % (m.result() if m else {}))
	check_eq(StoryState.get_fact("nolaw.funeral"), "missed", "missed")


## What's said to you at the grave by what you did before (no_law.json scene funeral, #1060), each
## both ways: the Baron's thanks if you packed the wound, the widow's word if you left him on the
## road or shook your head at his oath, the foreman's if you sat at his table and wear the badge.
func test_the_grave_remembers() -> void:
	var m := Funeral.new()
	check_eq(m.said_as("baron_you"), "baron_you", "no road played: his plain word")
	StoryState.set_fact("sheriff.care", "good")
	check_eq(m.said_as("baron_you"), "baron_you_care", "you packed it: his thanks")
	check_eq(m.said_as("you_came"), "you_came", "packed, and the badge taken: her thanks")
	StoryState.set_fact("nolaw.accepted", "shake")
	check_eq(m.said_as("you_came"), "you_came_shake", "you shook your head at the oath")
	StoryState.set_fact("sheriff.care", "left him")
	check_eq(m.said_as("baron_you"), "baron_you", "you left him: no thanks")
	check_eq(m.said_as("you_came"), "you_came_left", "you left him: 'Mr. Harlan.' and no more")
	StoryState.set_fact("sheriff.care", "poor")
	StoryState.set_fact("nolaw.accepted", "nod")
	check_eq(m.said_as("you_came"), "you_came", "brought in, the badge taken: her thanks")
	check(not m.foreman_knows_you(), "the foreman: you never sat with him")
	StoryState.set_fact("nolaw.seen_from", "table")
	check(not m.foreman_knows_you(), "sat with him, no badge: nothing")
	StoryState.set_fact("nolaw.deputy", true)
	check(m.foreman_knows_you(), "sat with him and a deputy now: 'Good morning to you, Deputy.'")
	StoryState.set_fact("nolaw.seen_from", "yard")
	check(not m.foreman_knows_you(), "from the yard: he never saw you close")
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/funeral.json")).lines
	for k: String in ["baron_pardon", "baron_you_care", "baron_spring", "foreman", "you_came_shake", "you_came_left"]:
		check(lines.has(k) and not (lines[k].any as Array).is_empty(), "%s has its line" % k)
	m.free()


## #1879 (round 2's critic, stood at the graveyard from a quarter past seven, looking down to town): the grave's dug
## before he's there; nothing by it appears before him; the coffin's carried up to it, and the service isn't late.
func test_waiting_at_the_grave_from_the_morning() -> void:
	await _valley()
	var f := valley.folk
	_sheriff_dead()
	StoryState.set_fact("nolaw.sheriff_body", "undertaker", 2, 9.5)
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))
	await _at(3, 7.0, 70)
	check_eq(f.grave_dug.size(), 2, "the grave's dug before the mourners set out")
	if f.grave_dug.size() != 2:
		return
	var hole: Node3D = f.grave_dug[0]
	var g := _grave()
	_put(g + Vector3(3.0, 0.0, 8.0), g + Vector3(3.0, 0.0, 60.0))
	var calls := []
	var heard := func(t: String) -> void: calls.append(t)
	_player().wounds.shown.connect(heard)
	await _at(3, 7.6, 70)
	check(not calls.any(func(t: String) -> bool: return t.contains("runs down the street")), "no boy in the street to a man on the hill (%s)" % [calls])
	_clock().held = false  # (the clock runs, as in play)
	await _at(3, 7.95)
	await wait_until(func() -> bool: return f.funeral != null, 60 * 20)
	var m := f.funeral as Funeral
	check(m != null and m.open_grave == hole, "the funeral has the grave that was dug (%s; %s, %s; clock %.2f)" % [m, m.open_grave if m else null, hole, _clock().time_of_day])
	if m == null:
		return
	# The coffin: every time it moves by more than a stride it's out of your sight, far off.
	var last := Vector3.INF
	var jumps: Array[String] = []
	var began := -1.0
	for i in 60 * 420:
		await physics_frames(1)
		var c := m.coffin
		if c != null and is_instance_valid(c) and c.visible:
			var at := c.global_position
			if last != Vector3.INF and at.distance_to(last) > 1.6 and Funeral._flat(at, g) < 45.0:
				jumps.append("%s to %s at %.2f" % [last, at, _clock().time_of_day])
			last = at
		if m.state == &"service":
			began = _clock().time_of_day
			break
	_player().wounds.shown.disconnect(heard)
	check(m.carry != null and m.carry.borne, "carried up")
	check(jumps.is_empty(), "never there out of the air (%s)" % ", ".join(jumps))
	check(began >= 9.99 and began < 10.5, "the service soon after ten (%.2f; %s)" % [began, m.timeline.slice(-6)])
