extends TestCase
## The direction pass (#1874; docs/scripts/direction.md, Sean's Script OK on #1915): at every beat a
## person says what to do, and once more in other words if it isn't done after the beat's stall
## (Stalls; Act.again). Each beat's again-line is said once after its stall without the act, and never
## once the act's done; each OK'd line is in its owner's data; and the beats played live: the sheriff's
## far calls and his "Your hand, man", the foreman's man on the boardwalk and the saloon's walk, Joe's leg.

var holder: Node
var valley: ValleyWorld
var heard: Array[String] = []


func before_each() -> void:
	StoryState.clear()
	heard.clear()
	Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(_who: Node, text: String) -> void:
	heard.append(text)


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


# --- The timer --------------------------------------------------------------------------------------

func test_a_stall_is_said_once_after_its_time_and_never_once_done() -> void:
	var s := Stalls.new()
	check(not s.due("a", true, 0.0, 10.0), "its wait starts")
	check(not s.due("a", true, 9.9, 10.0), "not before its stall")
	check(s.due("a", true, 10.1, 10.0), "said at its stall")
	check(not s.due("a", true, 30.0, 10.0), "once")
	check(not s.due("b", false, 0.0, 10.0), "not waiting: nothing starts")
	check(not s.due("b", true, 1.0, 10.0), "b waits")
	check(not s.due("b", false, 5.0, 10.0), "done before its stall")
	check(not s.due("b", true, 20.0, 10.0), "never said once done")
	check(s.due("c", true, 3.0, 0.0), "a stall of 0: the first tick it holds")
	check_eq(s.said, ["a", "c"], "what was said")


## Every beat's again-line from its owner's data: said once after its stall (`again_s`), never once the
## act's done. [moment, beat, band, the line's start].
const AGAINS := [
	["the_sheriff", "press", "clear", "Your hand, man. Here. Press, damn it."],
	["the_sheriff", "horse", "clear", "The horse. I can't sit him by myself."],
	["the_sheriff", "bring_in", "any", "In here, man. The cot by the window."],
	["the_sheriff", "west", "clear", "West, Harlan. Town's west."],
	["sheriff_dies", "in_here", "any", "In here. He hasn't long."],
	["sheriff_dies", "hold", "any", "Hold him, I said!"],
	["no_justice_camp", "horse", "any", "Harlan. We're losing the day."],
	["no_justice_camp", "long", "any", "A while yet."],
	["no_justice_hideout", "behind", "any", "Harlan. They won't wait for us."],
	["no_justice_cabin", "tie_me", "any", "I'm waiting on you, Deputy. Hands behind me, is it?"],
	["no_justice_cabin", "jail", "any", "Jail's yonder, Deputy."],
]


func _act(moment: String) -> Act:
	var a := Act.new()
	a.data = _json("res://config/moments/%s.json" % moment)
	return a


func test_each_beat_says_its_again_line_once_after_its_stall_and_never_when_done() -> void:
	for row: Array in AGAINS:
		var a := _act(row[0])
		var beat := String(row[1])
		var after := float((a.data.get("again_s", {}) as Dictionary).get(beat, -1.0))
		check(after >= 0.0, "%s %s: a stall (again_s)" % [row[0], beat])
		a.t = 0.0
		var first := a.again(beat, true, row[2])
		if after > 0.0:
			check_eq(first, "", "%s %s: not at once" % [row[0], beat])
			a.t = after - 0.05
			check_eq(a.again(beat, true, row[2]), "", "%s %s: not before its stall" % [row[0], beat])
			a.t = after + 0.05
			first = a.again(beat, true, row[2])
		check_eq(first, String(row[3]), "%s %s: said after its stall" % [row[0], beat])
		a.t = after + 30.0
		check_eq(a.again(beat, true, row[2]), "", "%s %s: once" % [row[0], beat])
		a.free()
		# Done before its stall: never said.
		var b := _act(row[0])
		b.t = 0.0
		b.again(beat, true, row[2])
		b.t = after * 0.5
		b.again(beat, false, row[2])
		b.t = after + 30.0
		check_eq(b.again(beat, true, row[2]), "", "%s %s: never once the act's done" % [row[0], beat])
		b.free()


## The OK'd lines in their owners (direction.md's "given" column): [file, line].
const GIVEN := [
	["config/moments/the_sheriff.json", "Not today. The mare's shy a shoe; you walk in."],
	["config/moments/the_sheriff.json", "Hello the road! ... I'm shot! Somebody!"],
	["config/moments/the_sheriff.json", "Doc's. Main Street. Get me there."],
	["config/moments/the_sheriff.json", "Doc's... west, into town."],
	["config/moments/the_sheriff.json", "Bring him in. Through here."],
	["config/moments/the_sheriff.json", "The New Occidental... tonight. A man's waiting on me. Go in my place. Tell him I'm... held up."],
	["config/moments/the_sheriff.json", "He was to meet someone tonight. Didn't say who."],
	["config/town_direction.json", "You're the one brought the sheriff in. A man I work for would like to buy you a drink. The New Occidental, after dark."],
	["config/town_direction.json", "He's inside, at the table by the cards. Go on in."],
	["config/town_direction.json", "His wife's with him. There's nothing here for you tonight. Go and meet your man."],
	["config/town_direction.json", "Bar's shut, mister. Go home, or there's a room upstairs."],
	["config/town_direction.json", "Go to bed, Harlan. I'll send if he wants you."],
	["config/town_direction.json", "Doc sent round. You're to stay in town this morning."],
	["config/town_direction.json", "Doc says come by in the morning. There's a man wants to see the deputy."],
	["config/moments/no_law_murder.json", "The chair's for you. I'd take it kindly."],
	["config/moments/no_law_carry.json", "Doc's! Past the hotel! Go!"],
	["config/moments/no_law_carry.json", "There's beds over the New Occidental, if your place is too far."],
	["config/moments/sheriff_dies.json", "We bury him tomorrow. Ten o'clock, up the hill past the church. Be there."],
	["config/moments/sheriff_dies.json", "And get some sleep. You look worse than he did."],
	["config/moments/sheriff_dies.json", "Tomorrow at ten. He'd want you there."],
	["config/moments/funeral.json", "Come by the office tomorrow, middle of the morning. There's a man you should hear out."],
	["config/moments/no_justice_camp.json", "In here. He's been waiting since ten."],
	["config/moments/no_justice_camp.json", "Mine's out front. Yours too."],
	["config/moments/no_justice_camp.json", "Wait here, by the horses. I'll talk to them."],
	["config/moments/no_justice_camp.json", "Mount up. We follow them."],
	["config/moments/no_justice_hideout.json", "The red shirt. I want him. Not a rope. Not your judge. Him."],
	["config/moments/no_justice_hideout.json", "Quiet, then. Down through the cedars. Stay by me."],
	["config/companion_joe.json", "My leg. Tie it off. Quick."],
	["config/companion_joe.json", "Harlan. My leg."],
	["config/moments/no_justice_cabin.json", "He's barred the door. Kick it in."],
	["config/moments/no_justice_cabin.json", "Well, Deputy? Tie me or don't."],
	["config/moments/no_justice_cabin.json", "Give me a minute. I'll stand."],
	["config/moments/no_justice_cabin.json", "The horses are below. Put him up on his. We take him to your jail."],
	["config/moments/no_justice_cabin.json", "Jail's across the street, Deputy, in case you've lost it."],
	["config/moments/no_justice_cabin.json", "He's yours now. I'm going home to my people."],
	["config/moments/no_justice_cabin.json", "Go home and sleep, Harlan. I'll go to mine."],
]


func test_every_ok_d_line_is_in_its_owner() -> void:
	for row: Array in GIVEN:
		var text := FileAccess.get_file_as_string("res://" + String(row[0]))
		check(text.contains(JSON.stringify(String(row[1])).trim_prefix("\"").trim_suffix("\"")), "%s has \"%s\"" % [row[0], row[1]])


## The retired: the end card's `next` and the cue `evening` (the sheriff, the doctor and the man say it).
func test_the_card_and_the_cue_that_said_tonight_are_gone() -> void:
	check(not _json("res://config/moments/the_sheriff.json").has("next"), "no `next` on the end card")
	check(not (_json("res://config/cues.json").get("cues", {}) as Dictionary).has("evening"), "no cue `evening`")


## R11: no townsman says Harlan's name: the town's own word never does (only the doctor's `bed`).
func test_no_townsman_says_harlans_name() -> void:
	var d := _json("res://config/town_direction.json")
	for k: String in ["hook", "closing", "morning", "missed"]:
		for f: String in (d[k] as Dictionary):
			if not f.begins_with("_") and d[k][f] is String:
				check(not String(d[k][f]).contains("Harlan"), "%s.%s: no name" % [k, f])
	var cabin := _json("res://config/moments/no_justice_cabin.json")
	check(not String(cabin.lines.jail_again.any[0]).contains("Harlan"), "the townsman at the jail: no name")


# --- Played live in the valley ------------------------------------------------------------------------

func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3, facing := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if facing != Vector3.INF:
		var to := facing - at
		p.rotation.y = atan2(-to.x, -to.z)


## 1.2 and 1.4: his calls heard down the road from the shot till he's hailed you; nodded to and no hand
## on him, "Your hand, man" once after its stall; your hand on it after, never again.
func test_the_sheriff_calls_down_the_road_and_asks_for_your_hand() -> void:
	await _valley()
	var m := Moment.start_named(&"the_sheriff", valley, null, {"pace": 0.1}) as SheriffOnRoad
	await physics_frames(10)
	_put(m._sheriff_at() + Vector3(0, 0, 150.0))
	m._fire_shot()
	check(await wait_until(func() -> bool: return m.far_calls >= 2, 60 * 8), "he calls, and again (%d)" % m.far_calls)
	check(m.timeline.any(func(x: Array) -> bool: return String(x[1]).begins_with("far call: Hello the road!")), "the first: Hello the road")
	_put(m._sheriff_at() + Vector3(1.0, 0, 0.6), m._sheriff_at())
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he asks")
	var calls := m.far_calls
	m._answer("nod", m.band_of(m.phys))
	check(await wait_until(func() -> bool: return m.agains.was_said("press"), 60 * 4), "no hand on him: said again")
	check(heard.any(func(x: String) -> bool: return x.begins_with("Your hand, man") or x.begins_with("Press...")), "\"Your hand, man\" (%s)" % [heard])
	check_eq(m.far_calls, calls, "no far calls once he's hailed you")
	check_eq(m.agains.said.count("press"), 1, "once")


## 1.9 and 2.9: the foreman's man steps up as you come out of the doctor's (the sheriff brought in),
## asks you to the New Occidental; at the lamps' hour he's on its walk and says where.
func test_the_foremans_man_asks_you_and_waits_on_the_saloons_walk() -> void:
	await _valley()
	var folk := valley.folk
	check(folk != null and folk.direction != null, "the town's word is run")
	if folk == null or folk.direction == null:
		return
	var c := folk._clock
	c.set_time(13.0)
	StoryState.set_fact("sheriff.care", "good", c.day, 12.0)
	StoryState.set_fact("sheriff.meet", true, c.day, 12.0)
	var door := folk.door(&"doctor")
	_put(door + Vector3(0, 0, 2.5), door + Vector3(0, 0, 6.0))
	check(await wait_until(func() -> bool: return StoryState.has_fact("nolaw.asked"), 60 * 6), "he's asked you")
	check(heard.any(func(x: String) -> bool: return x.begins_with("You're the one brought the sheriff in.")), "his word (%s)" % [heard])
	check(not heard.any(func(x: String) -> bool: return x.contains("Harlan")), "R11: no name")
	await physics_frames(60)
	check_eq(folk.direction.said.filter(func(x: Array) -> bool: return x[0] == "hook.boardwalk").size(), 1, "once")
	# The lamps' hour: on the saloon's walk, out of your sight as he comes.
	_put(Vector3(-120.0, 0, 0), Vector3(-200.0, 0, 0))
	c.set_time(19.0)
	check(await wait_until(func() -> bool: return folk.people.has(TownDirection.HOOK) and is_instance_valid(folk.people[TownDirection.HOOK]) and folk.direction._hook_state == &"walk", 60 * 8), "he's on the saloon's walk (%s)" % folk.direction._hook_state)
	var man := folk.people.get(TownDirection.HOOK) as HumanBody
	if man == null:
		return
	_put(man.global_position + Vector3(2.0, 0, 0), man.global_position)
	check(await wait_until(func() -> bool: return heard.has("He's inside, at the table by the cards. Go on in."), 60 * 4), "he says where (%s)" % [heard.slice(-3)])
