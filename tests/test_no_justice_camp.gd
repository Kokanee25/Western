extends TestCase
## No Justice step 2 (#859; NoJusticeCamp, config/moments/no_justice_camp.json): Joe in the doctor's
## front office, the doctor's warning and the cowboy's, Joe's ask and your answer (a nod; a shake and
## then following him out; a shake and staying), the ride's card, the camp's damage, what the
## survivors said through Joe (and "You saw them ride out." only if you'd followed Cody out), the
## costume, the trail read toward the hideout, and Joe walking with you after.

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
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


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO


func _nod(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(0.0, -12.0 * k - p.get_pitch_degrees()))
		await physics_frames(3)


func _shake(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(12.0 * k, 0.0))
		await physics_frames(3)


## The valley, the scene set up, you walked into the front office and asked; returns the act.
func _to_the_ask(opts := {}) -> NoJusticeCamp:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var o := {"set_up": true, "pace": 0.25, "joe_walk": 4.0}
	o.merge(opts, true)
	var m := Moment.start_named(&"no_justice_camp", valley, null, o) as NoJusticeCamp
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	if m == null or m.done:
		return null
	var p := _player()
	check(p.carries(p.revolver()), "the sheriff's revolver is yours by now")
	check(m.joe != null and m.joe_brain.held, "Joe's there, held by the scene")
	check(m.doctor != null and m.cowboy != null, "the doctor and the cowboy are there")
	check(not m.folk.people.has(&"earl"), "Earl's at the undertaker's, not at cards")
	await physics_frames(10)
	check_eq(m.state, &"walk_in", "waiting for you to come in")
	_put(m._local([4.6, 1.2]))
	var asked := await wait_until(func() -> bool: return m._waiting, 60 * 60)
	check(asked, "to the ask (%s)" % m.result())
	check(_lines_of("doctor").has("Bring them in if you like. I never yet saw a white man hang on an Indian's word."), "the doctor's warning (%s)" % [_lines_of("doctor")])
	check(_lines_of("cowboy").has("A jury? They'd stand him a drink."), "the cowboy's (%s)" % [_lines_of("cowboy")])
	check(_lines_of("joe").has("I'm going today. You coming?"), "Joe asks (%s)" % [_lines_of("joe")])
	return m


## Out after Joe, the card, and the camp played through.
func _out_and_camp(m: NoJusticeCamp) -> void:
	var out := await wait_until(func() -> bool: return m.state == &"out", 60 * 5)
	check(out, "Joe goes out (%s)" % m.result())
	await physics_frames(60 * 2)
	_put(m._local([4.0, -5.5]))
	var rode := await wait_until(func() -> bool: return m.state in [&"ride", &"camp"], 60 * 20)
	check(rode, "the ride's card (%s)" % m.result())
	check(m.ride_s > 600.0 and m.ride_s < 2400.0, "the ride takes 10-40 minutes (%.0f s)" % m.ride_s)
	var at_camp := await wait_until(func() -> bool: return m.state == &"camp", 60 * 8)
	check(at_camp, "at the camp (%s)" % m.result())
	var p := _player()
	var place := ValleyLayout.main().place_at("ute_community")
	check(Vector2(p.global_position.x, p.global_position.z).distance_to(place) < 60.0, "you're at the Ute camp (%s)" % p.global_position)
	check(p.input_enabled, "your hands back after the card")
	var c := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if c:
		check(c.time_of_day > 10.5 and c.time_of_day < 12.0, "you come in by daylight, the ride's minutes on (%.2f h)" % c.time_of_day)
	check(m.props.size() >= 6, "the raid's damage (%d props)" % m.props.size())
	var over := await wait_until(func() -> bool: return m.done, 60 * 150)
	check(over, "it plays out (%s)" % m.result())
	check(m.holes >= 6, "balls put through the camp's things (%d)" % m.holes)
	var jl := _lines_of("joe")
	check(jl.has("Wait here, by the horses. I'll talk to them."), "Joe: wait here (%s)" % [jl])
	check(jl.has("The one who did it to her wore a red shirt. Old. The red gone out of it. Nobody saw his face."), "the faded red shirt (S1)")
	check(jl.has("They rode for the hills. That way."), "which way they went (S10)")
	check(jl.has("A Ute kills a white man, the whites burn the camp. So today I'm a cowboy."), "why the costume (S12)")
	check(jl.has("Six horses. One throws his right fore."), "he reads the trail")
	check(m.joe_brain.costume and StoryState.get_fact("nojustice.costume") == true, "in the cowboy's hat")
	check(not m.joe_brain.held, "with you again")
	check_eq(StoryState.get_fact("nojustice.camp"), "came", "nojustice.camp")
	check_eq(StoryState.get_fact("nojustice.trail"), "hideout", "nojustice.trail")
	# He walks with you now: you go 20 m on, he comes.
	_put(p.global_position + m.camp_on * 20.0)
	await physics_frames(60 * 8)
	check(Vector2(m.joe.global_position.x - p.global_position.x, m.joe.global_position.z - p.global_position.z).length() < 9.0, "Joe follows you (%s)" % m.result().get("you_to_joe_m"))


func test_nod_and_ride() -> void:
	StoryState.set_fact("nolaw.seen_from", "table")  # you sat at Earl's table that night
	var m := await _to_the_ask()
	if m == null:
		return
	var cl := _lines_of("cowboy")
	check(not cl.is_empty() and cl[0] == "That's the one sat at Earl's table. Sat right there.", "the cowboy knows you from the table, first (#1060: %s)" % [cl])
	await _nod(_player())
	await _out_and_camp(m)
	check_eq(m.met, "nod", "you nodded")
	check_eq(StoryState.get_fact("nojustice.met"), "nod", "nojustice.met")
	check(_lines_of("joe").has("Good. Get your horse. Mine's out front. Yours too."), "Joe: then we go now")
	check(not _lines_of("joe").has("You saw them ride out."), "you didn't follow Cody: no 'you knew'")
	check_eq(StoryState.get_fact("nojustice.knew_the_way"), false, "nojustice.knew_the_way")


func test_shake_then_follow_him_out_and_you_knew() -> void:
	var m := await _to_the_ask({"followed": true})
	if m == null:
		return
	await _shake(_player())
	await _out_and_camp(m)
	check_eq(m.answer, "shake", "you shook your head")
	check(_lines_of("joe").has("No. ... All right."), "Joe: I did not think so")
	check_eq(StoryState.get_fact("nojustice.met"), "followed", "followed him out: you came anyway")
	check(_lines_of("joe").has("You saw them ride out."), "you'd followed Cody out: he sees you knew (S10)")
	check_eq(StoryState.get_fact("nojustice.knew_the_way"), true, "nojustice.knew_the_way")


func test_shake_and_stay() -> void:
	var m := await _to_the_ask()
	if m == null:
		return
	check(not _lines_of("cowboy").has("That's the one sat at Earl's table. Sat right there."), "not at the table: the cowboy doesn't know you")
	await _shake(_player())
	var over := await wait_until(func() -> bool: return m.done, 60 * 30)
	check(over and m.state == &"declined", "he rides alone (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.met"), "declined", "nojustice.met")
	check(not StoryState.has_fact("nojustice.camp"), "no camp")


## #1848 (Sean: at the camp Joe walked about, then stood, and the scene never went on): from the ride's
## end the camp reaches Joe walking with you on its own, even with you wandered off as you came in (his
## line waits for you: he comes to you, and the screen says so), and every line he says to you he
## says facing you (within 30 degrees, turning as a man does).
func test_the_camp_plays_out_on_its_own_and_he_faces_you() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var m := Moment.start_named(&"no_justice_camp", valley, null, {"set_up": true, "at_camp": true, "no_next": true, "pace": 0.5}) as NoJusticeCamp
	check(m != null and m.state == &"camp", "at the camp (%s)" % (m.result() if m else {}))
	if m == null:
		return
	var p := _player()
	# A stale walk from the office (followed out before he'd reached its end) is gone with the ride.
	check(m._walk.is_empty(), "no walk left over from the office")
	# You wander off 40 m back down the trail as you come in.
	_put(m.camp_at - m.camp_on * 40.0)
	var worst := 0.0
	var spoke_at := {}  # line -> frame said
	var said_n := 0
	# (#2016: 240 s, not 120: he walks the whole way to the survivors and back now; a stale stuck clock
	# had him drop the point 50 m short.)
	for i in 60 * 240:
		await physics_frames(1)
		if m.done:
			break
		var jl := _lines_of("joe")
		if jl.size() > said_n:
			for k in range(said_n, jl.size()):
				spoke_at[jl[k]] = i
			said_n = jl.size()
		# A second into each line he says to you (not the trail's, said over the ground), he faces you.
		for text: String in spoke_at:
			if i - int(spoke_at[text]) == 60 and not text in ["They rode for the hills. That way."] \
					and m.joe.pose == &"stand" and m._walk.is_empty() and not m.data.lines.trail.any.has(text):
				worst = maxf(worst, m.joe_brain.off_facing(p.camera.global_position))
	check(m.done, "it plays out on its own (%s)" % m.result())
	var jl := _lines_of("joe")
	check(jl.has("Wait here, by the horses. I'll talk to them."), "he came to you for his first word (%s)" % [jl])
	check(jl.has("They rode for the hills. That way."), "the survivors' account")
	check(m.joe_brain.costume, "the hat and neckerchief")
	check(not m.joe_brain.held, "walking with you again")
	check_eq(StoryState.get_fact("nojustice.trail"), "hideout", "the trail read")
	check(worst < 30.0, "he faces you as he talks to you (worst %.0f deg off)" % worst)
