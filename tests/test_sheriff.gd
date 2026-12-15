extends TestCase
## The sheriff on the road (#746, docs/missions/the-sheriff.md): `sheriff.care`'s rules (good / poor /
## left him), his wound by the numbers (hours, not minutes; how well you did shows in his blood
## loss), the nod and the shake (HeadGesture), the story's facts (StoryState), and the scene played
## in the valley each way through (SheriffOnRoad, config/moments/the_sheriff.json).

const DATA := "res://config/moments/the_sheriff.json"

var holder: Node
var valley: ValleyWorld


func after_each() -> void:
	StoryState.clear()
	Input.action_release(&"interact")
	Input.action_release(&"mission_retry")
	Input.action_release(&"move_forward")
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA))


func _body() -> Physiology:
	var p := Physiology.new()
	p.roll_rng.seed = 746
	SheriffOnRoad.shape_wound(p, _data().wound)
	return p


## His blood loss at the doctor's after: `arrive_s` to reach him, your hand on it `press_s` (packed
## past pack_s), then the walk in (the trip's own seconds as the scene works them out from ~470 m).
func _loss(arrive_s: float, press_s: float) -> float:
	var d := _data()
	var p := _body()
	SheriffOnRoad.run_body(p, arrive_s)
	if press_s > 0.0:
		p.bleeds[0].hand = true
		SheriffOnRoad.run_body(p, press_s)
		p.bleeds[0].hand = false
		if press_s >= float(d.care.pack_s):
			p.apply_pressure(&"abdomen", true)
	SheriffOnRoad.run_body(p, float(d.trip.load_s) + 470.0 / float(d.trip.lead_mps))
	return p.blood_loss()


func test_care_by_the_rules() -> void:
	check_eq(SheriffOnRoad.care_for(false, true, 0.1, 0.3), "left him", "not taken in: left him, however you'd tended him")
	check_eq(SheriffOnRoad.care_for(true, true, 0.25, 0.3), "good", "packed, and not bled too much by the doctor's")
	check_eq(SheriffOnRoad.care_for(true, true, 0.35, 0.3), "poor", "packed, but too late: he'd bled too much")
	check_eq(SheriffOnRoad.care_for(true, false, 0.2, 0.3), "poor", "taken in without the wound packed")


func test_a_gut_shot_has_hours_not_minutes() -> void:
	var p := _body()
	check(p.is_conscious(), "conscious when you find him")
	check_eq(Act.band_for_loss(p.blood_loss(), _data().bands), "clear", "and clear-spoken at first")
	SheriffOnRoad.run_body(p, 2000.0)
	check(p.alive, "left 2,000 s (18 game hours) untended, he's still alive (%s)" % p.cause_of_death)
	check(not p.is_conscious(), "but he's passed out (%.2f lost)" % p.blood_loss())
	check(p.blood_loss() < p.tuning.death_at_loss, "short of bleeding to death")
	# The gut itself does for him, about 30 game hours after the shot (gut_death_game_hours): on
	# day 2, as the story has it.
	SheriffOnRoad.run_body(p, 1500.0)
	check(not p.alive and p.cause_of_death == &"gut_wound", "the gut does for him on day 2 (%s)" % p.cause_of_death)


## #1869: fresh-shot as you set out, about 290 m off: walked down that's ~2 minutes (240 s with a
## look round), run ~1.
func test_how_well_you_did_shows_in_his_blood_loss() -> void:
	var good_max := float(_data().care.good_max_loss)
	var walked_packed := _loss(240.0, 7.0)
	var ran_packed := _loss(60.0, 7.0)
	var walked_unpacked := _loss(240.0, 0.0)
	var dawdled_packed := _loss(240.0 + 420.0, 7.0)
	check(walked_packed <= good_max - 0.05, "walked down, packed it: good (%.3f)" % walked_packed)
	check(ran_packed < walked_packed, "ran down: less lost (%.3f)" % ran_packed)
	check(walked_unpacked > good_max, "walked down, never packed it: past good (%.3f)" % walked_unpacked)
	check(walked_unpacked > walked_packed + 0.08, "the packing tells: %.3f unpacked, %.3f packed" % [walked_unpacked, walked_packed])
	check(dawdled_packed > good_max, "seven minutes dawdling first: poor even packed (%.3f)" % dawdled_packed)
	check(_loss(240.0, 3.0) > walked_packed, "your hand on it a few seconds, not packed: worse than packed")


func test_the_bands_of_his_words() -> void:
	var bands: Dictionary = _data().bands
	check_eq(Act.band_for_loss(0.1, bands), "clear", "a tenth lost: clear")
	check_eq(Act.band_for_loss(0.25, bands), "weak", "a quarter: weak")
	check_eq(Act.band_for_loss(0.36, bands), "fading", "over a third: fading")


func _feed(g: HeadGesture, path: Array, axis: Vector2, step_s: float) -> StringName:
	var got := &""
	for k: float in path:
		var r := g.feed(axis.x * k, axis.y * k, step_s)
		if r != &"":
			got = r
	return got


func test_a_nod_and_a_shake() -> void:
	var swing := [0.0, 5.0, 10.0, 5.0, 0.0, -5.0, -10.0, -5.0, 0.0, 5.0, 10.0, 5.0, 0.0]
	check_eq(_feed(HeadGesture.new(), swing, Vector2(0, 1), 0.05), &"nod", "the view down, up, down: a nod")
	check_eq(_feed(HeadGesture.new(), swing, Vector2(1, 0), 0.05), &"shake", "left, right, left: a shake")
	check_eq(_feed(HeadGesture.new(), swing, Vector2(1, 0), 0.4), &"", "the same swings slowly: looking round, not a shake")
	check_eq(_feed(HeadGesture.new(), [0.0, 3.0, 0.0, -3.0, 0.0, 3.0, 0.0], Vector2(1, 0), 0.05), &"", "small wobbles: nothing")
	check_eq(_feed(HeadGesture.new(), swing, Vector2(1, 1), 0.05), &"", "round and round on both: neither")
	# Looking round first doesn't stop a nod after.
	var g := HeadGesture.new()
	_feed(g, [0.0, 20.0, 40.0, 60.0, 80.0], Vector2(1, 0), 0.2)
	check_eq(_feed(g, swing, Vector2(0, 1), 0.05), &"nod", "a nod after turning to face him")
	# The yaw wraps at +-180.
	var w := HeadGesture.new()
	var wrap: Array = [170.0, 175.0, 180.0, 185.0, 190.0, 185.0, 180.0, 175.0, 170.0, 175.0, 180.0, 185.0, 190.0]
	var got := &""
	for y: float in wrap:
		var r := w.feed(wrapf(y, -180.0, 180.0), 0.0, 0.05)
		if r != &"":
			got = r
	check_eq(got, &"shake", "a shake across the wrap")


func test_story_state() -> void:
	StoryState.set_fact("sheriff.care", "poor", 1, 6.5)
	check_eq(StoryState.get_fact("sheriff.care"), "poor", "kept")
	check_eq(StoryState.to_dict().when["sheriff.care"], [1, 6.5], "with when")
	StoryState.set_fact("other.thing", true)
	StoryState.clear("sheriff.")
	check(not StoryState.has_fact("sheriff.care"), "a mission's own facts cleared")
	check(StoryState.has_fact("other.thing"), "others kept")


# --- The scene in the valley -------------------------------------------------------------------------

func _start() -> SheriffOnRoad:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	# (#1869: the shot at once, `shot_now`; the morning before it is test_sheriff_opening's)
	var m := Moment.start_named(&"the_sheriff", valley, null, {"pace": 0.1, "shot_now": true}) as SheriffOnRoad
	await physics_frames(10)
	return m


func _put(p: Player, at: Vector3) -> void:
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO


## Your view on `at` (the camera's, as the bridge's `look`).
func _face(p: Player, at: Vector3) -> void:
	var to := at - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - p.get_pitch_degrees()), false)


## Beside him, an arm's length from his wound, looking at it (#1845).
func _kneel_by(m: SheriffOnRoad, p: Player) -> void:
	var belly: Vector3 = m.sheriff.parts[&"abdomen"].global_position
	var out := Vector3(0.9, 0, 0)
	var at := belly + out
	at.y = m._ground(at.x, at.z) + 0.05
	p.global_position = at
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	_face(p, belly)
	await physics_frames(2)
	_face(p, belly)


func _nod(m: SheriffOnRoad, p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(0.0, -12.0 * k - p.get_pitch_degrees()))
		await physics_frames(3)


func test_at_harlan_s_and_the_sheriff_shot_on_the_road() -> void:
	var m := await _start()
	check(m != null, "the scene starts in the valley")
	if m == null:
		return
	var p := m.player()
	var home := ValleyLayout.main().place_at("harlan_homestead")
	check(Vector2(p.global_position.x, p.global_position.z).distance_to(home) < 15.0, "you start at Harlan's place")
	check_near(m.clock().time_of_day, float(_data().hour), 0.05, "at the opening's hour")
	check_eq(String(m.state), "road", "he's on the road")
	check(m.sheriff.limp and m.phys.is_conscious(), "down, and with it")
	var site := ValleyLayout.main().place_at("opening_site")
	check(Vector2(m.site.x, m.site.z).distance_to(site) < 3.0, "at the opening site")
	check(m.horse != null and m.horse.global_position.distance_to(m.site) < 12.0, "his horse stands by")
	check(m.phys.total_bleed_rate() > 1.0, "bleeding (%.2f ml/s)" % m.phys.total_bleed_rate())


func test_help_him_well() -> void:
	var m := await _start()
	var p := m.player()
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he hails you, then asks")
	await _nod(m, p)
	check_eq(m.answer, "nod", "you nod")
	await _kneel_by(m, p)
	Input.action_press(&"interact")
	var ok := await wait_until(func() -> bool: return m.packed, 60 * 8)
	check(ok, "held on the wound long enough: packed and bound (%.1f s)" % m.pressed_s)
	check(m.phys.bleeds[0].pressure, "the dressing holds it")
	Input.action_release(&"interact")
	await physics_frames(2)
	_put(p, m.horse.global_position + Vector3(1.5, 0, 0))
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	check(m.taken, "E by his horse: taken in")
	check(m.trip_m > 350.0 and m.trip_m < 700.0, "about 480 m into town (%.0f)" % m.trip_m)
	var over := await wait_until(func() -> bool: return m.done, 60 * 40)
	check(over, "the doctor takes him (%s; %s)" % [m.state, m.timeline.slice(-6)])
	check_eq(m.care, "good", "care good (lost %.3f)" % m.loss_at_doctor)
	check_eq(StoryState.get_fact("sheriff.care"), "good", "the story knows")
	check_eq(StoryState.get_fact("sheriff.shook"), false, "never shook your head at him (#1060)")
	_one_sheriff(m, "help him well")
	var walk_in := m.clock().time_of_day - float(_data().hour)
	check(walk_in > 0.5 and walk_in < 2.0, "about an hour on the clock, not the morning (#1082: %.2f h)" % walk_in)
	check_eq(m.clock().time_scale, 1.0, "the day's rate again once it's over")


func test_help_him_poorly() -> void:
	var m := await _start()
	var p := m.player()
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6))
	await wait_until(func() -> bool: return m.asked, 60 * 5)
	m._answer("shake", "clear")  # a shake first ("Go on, then."), then you think better of it
	await _nod(m, p)
	check_eq(m.answer, "nod", "the last answer's the nod")
	# Straight to his horse, the wound not tended.
	_put(p, m.horse.global_position + Vector3(1.5, 0, 0))
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	var over := await wait_until(func() -> bool: return m.done, 60 * 40)
	check(over, "done (%s; %s)" % [m.state, m.timeline.slice(-6)])
	check_eq(m.care, "poor", "care poor (lost %.3f)" % m.loss_at_doctor)
	check_eq(StoryState.get_fact("sheriff.care"), "poor", "the story knows")
	check_eq(StoryState.get_fact("sheriff.answer"), "nod", "sheriff.answer keeps the last")
	check_eq(StoryState.get_fact("sheriff.shook"), true, "sheriff.shook keeps the shake, whatever came after (#1060)")


func test_leave_him() -> void:
	var m := await _start()
	var p := m.player()
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6))
	await wait_until(func() -> bool: return m.asked, 60 * 5)
	var was := 0.0
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(12.0 * k - was, 0.0))
		was = 12.0 * k
		await physics_frames(3)
	check_eq(m.answer, "shake", "you shake your head")
	_put(p, m.site + Vector3(0, 0, 60.0))
	var over := await wait_until(func() -> bool: return m.done, 60 * 4)
	check(over, "done once you've walked off")
	check_eq(m.care, "left him", "care: left him")
	check_eq(StoryState.get_fact("sheriff.care"), "left him", "the story knows")
	check_eq(StoryState.get_fact("sheriff.shook"), true, "you shook your head at him")
	check(m.phys.alive, "a freighter finds him alive")


# --- The playtest's faults (#1081) ----------------------------------------------------------------

## A slow, deliberate nod (the view down, up, down a second apart: the playtester's turns) answers.
func test_a_slow_nod_answers() -> void:
	var m := await _start()
	var p := m.player()
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he asks")
	for k: float in [-1.0, 1.0, -1.0, 0.0]:
		p.add_look(Vector2(0.0, 12.0 * k - p.get_pitch_degrees()))
		await physics_frames(60)
	check_eq(m.answer, "nod", "a slow nod's a yes")


## #1845 items 3 and 4: the wound's pressed kneeling beside him, looking at it: a tap there is your hand on
## it, never a pick-up; you kneel, your hand's on it, a bar fills; his "Keep on it" and "That'll hold" are
## each on screen long enough to read, the "Packed and bound" prompt after, not over them. Looking at his
## head, a tap takes him up.
func test_kneel_by_him_and_press_the_wound() -> void:
	var m := await _start()
	var p := m.player()
	var shown: Array[String] = []
	p.wounds.shown.connect(func(text: String) -> void: shown.append(text))
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he asks")
	await _nod(m, p)
	await physics_frames(60 * 2)
	# Too far to reach: no press.
	var belly: Vector3 = m.sheriff.parts[&"abdomen"].global_position
	_put(p, belly + Vector3(2.6, 0, 0))
	await physics_frames(2)
	_face(p, belly)
	check(not m._by_wound(p), "2.6 m off, his wound's out of reach")
	await _kneel_by(m, p)
	check(m._by_wound(p) and m._looks_at_wound(p), "kneeling distance beside him, looking at it: his wound's yours to press")
	# A tap on the wound: your hand on it a moment, not him over your shoulder.
	Input.action_press(&"interact")
	await physics_frames(3)
	check(m.pressing and p.kneeling, "your hand's on it from the moment E's down, and you're down on a knee (pressing %s, kneel %s, by %s, looks %s, state %s)" % [m.pressing, p.kneeling, m._by_wound(p), m._looks_at_wound(p), m.state])
	Input.action_release(&"interact")
	await physics_frames(20)
	check(not p.carry.carrying(), "a tap on his wound never takes him up (%s)" % p.carry.report())
	check(not m.pressing and not p.kneeling, "let go: up again")
	# (#1944: the hold's length said: held 5 s of 6 and marked poor.)
	check(shown.any(func(x: String) -> bool: return x.contains("hold E") and x.contains("seconds to pack it") or x.contains("Hold E") and x.contains("seconds to pack it")), "how long it takes, said up front (%s)" % [shown])
	var short_words := m._bar.get_node_or_null(^"Words") as Label if m._bar else null
	check(shown.any(func(x: String) -> bool: return x.begins_with("Not packed yet")) or (m._bar_layer.visible and short_words != null and short_words.text.begins_with("Not packed yet")),
			"let go too soon: said so (%s / %s)" % [shown, short_words.text if short_words else "no bar"])
	# Held: the hand, the bar, the lines.
	var keep_frames := 0
	var hold_frames := 0
	_face(p, m.sheriff.parts[&"abdomen"].global_position)
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(30)
	check(m._hand != null and m._hand.visible, "your hand on his wound")
	check(m._bar != null and m._bar_layer.visible and m._bar.value > 0.0, "the packing shows as it fills (%.2f)" % (m._bar.value if m._bar else -1.0))
	var words := m._bar.get_node_or_null(^"Words") as Label if m._bar else null
	check(words != null and words.text.contains("hold E") and words.text.contains("s more"), "the bar says how long's left (%s)" % (words.text if words else "none"))
	for i in 60 * 18:
		if p.wounds._message.text.contains("That'll hold"):
			hold_frames += 1
		elif p.wounds._message.text.contains("Keep on it"):
			keep_frames += 1
		if m.packed and hold_frames > 0 and not p.wounds._message.text.contains("That'll hold"):
			if OS.has_environment("SHERIFF_DEBUG"):
				print("      gone at %d: %s / %s" % [hold_frames, p.wounds._message.text, p.wounds._lines])
			break
		await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(5)
	check(m.packed, "held long enough: packed (%.1f s)" % m.pressed_s)
	var keep_s := FaceSpeech.read_seconds("Christ! That's it. Keep on it.")
	var hold_s := FaceSpeech.read_seconds("That'll hold. My horse is yonder. Get me up on him.")
	check(keep_frames >= roundi(60 * keep_s * 0.9) or m.timeline.any(func(x: Array) -> bool: return String(x[1]).contains("shown: Christ")),
			"\"Keep on it\" said as you press, up to be read (%d frames, %.1f s)" % [keep_frames, keep_s])
	check(hold_frames >= roundi(60 * hold_s * 0.9), "\"That'll hold\" up long enough to read (%d frames of %.1f s)" % [hold_frames, hold_s])
	await wait_until(func() -> bool: return shown.any(func(x: String) -> bool: return x.begins_with("Packed and bound")), 60 * 8)
	check(shown.any(func(x: String) -> bool: return x.begins_with("Packed and bound")), "the prompt comes after his word, not over it (%s)" % [shown.slice(-4)])
	check(not m._bar_layer.visible and not m._hand.visible, "packed and let go: bar and hand gone (bar %s, hand %s, pressing %s, %s)" % [m._bar_layer.visible, m._hand.visible, m.pressing, m.timeline.slice(-5)])
	# Looking at his head: a tap takes him up.
	_face(p, PlayerCarry.collar(m.sheriff))
	await physics_frames(2)
	check(not m._looks_at_wound(p), "looking at his head, not his wound")
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(5)
	check(p.carry.carrying(m.sheriff), "a tap at him (not his wound) takes him up (%s)" % p.carry.report())


## The town's doctor (ValleyFolk's) and the doctor's door's point, its front (out of the building).
func _door() -> Array:
	var f := valley.folk
	var door := f.places.at(&"doctor")
	var bldg := (valley.buildings as Dictionary).get("doctor") as Node3D
	var front := bldg.global_basis.z
	front.y = 0.0
	return [door, front.normalized()]


## Carried to the doctor's at noon (the playtest's way in, not the horse's card) and a knock: the
## doctor answers by day, comes out to him and takes him in. Your hands on him don't pack his wound,
## and the horse's caption isn't shown once you've carried him.
func test_carried_to_the_doctors_door_by_day_the_doctor_answers() -> void:
	var m := await _start()
	var p := m.player()
	var shown: Array[String] = []
	p.wounds.shown.connect(func(text: String) -> void: shown.append(text))
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he asks")
	await _nod(m, p)
	check_eq(m.answer, "nod", "you nod")
	m.clock().set_time(12.0)
	valley.folk._look = 0.0
	# (#1869: at ten he's on his morning round, maybe at the hotel: in for his dinner at noon, a walk back.)
	var home := await wait_until(func() -> bool: return valley.folk.book.inside(&"doctor").has(&"doctor"), 60 * 60)
	check(home, "noon: the doctor's in (%s)" % [valley.folk.book.inside(&"doctor")])
	# Him lying at the foot of the doctor's door (moved whole: the 480 m is No Law's carry test's).
	var d := _door()
	var door: Vector3 = d[0]
	var out: Vector3 = -d[1]
	var lie := door + out * 1.9
	lie.y = valley.folk.ground(lie.x, lie.z)
	var stand := door + out * 0.9
	stand.y = valley.folk.ground(stand.x, stand.z) + 0.05
	# (You and he moved on the same frame: apart, the scene would have you walked off.)
	p.global_position = stand
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(-out.x, -out.z)  # facing out, at him
	ValleyFolk.move_body(m.sheriff, lie)
	await physics_frames(30)
	# His collar (what E reaches for, carry_reach 1.4 m) lay 1.30 m from you head-away: 0.1 m spare,
	# and a settling body's drift took it out of reach (main's run 5998). Slid in to 0.9 m.
	var to_collar := PlayerCarry.collar(m.sheriff) - p.global_position
	to_collar.y = 0.0
	if to_collar.length() > 1.0:
		ValleyFolk.move_body(m.sheriff, lie - to_collar.normalized() * (to_collar.length() - 0.9))
		await physics_frames(30)
	var took := shown.size()
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(3)
	check(p.carry.carrying(m.sheriff), "you have him over your shoulder (%s)" % p.carry.report())
	# E held a while with him over your shoulder: your hands are on him, not his wound.
	p.rotation.y = atan2(out.x, out.z)  # facing the door
	await physics_frames(3)
	check(p.knock.door_here().get("place", &"") == &"doctor", "at the doctor's door (%s)" % p.knock.report())
	var pressed := m.pressed_s
	Input.action_press(&"interact")
	await physics_frames(60)
	Input.action_release(&"interact")
	await physics_frames(3)
	check(m.pressed_s == pressed and not m.packed, "carrying him, E doesn't press his wound (%.2f s)" % m.pressed_s)
	check(m.knocks >= 1, "E at the door bangs on it (%s)" % p.knock.report())
	check(m.state in [&"knocked", &"doctor"] or m.done, "the knock's the beat (%s)" % m.state)
	check(shown.any(func(x: String) -> bool: return x.begins_with("Doctor, inside")), "a voice through the door (%s)" % [shown])
	var doc_spoke := [INF]
	var heard := func(who: Node, _text: String) -> void:
		if who == m.doctor and doc_spoke[0] == INF:
			doc_spoke[0] = m.doctor_dist()
	Events.spoke.connect(heard)
	var out_to_him := await wait_until(func() -> bool: return m.state == &"doctor" or m.done, 60 * 30)
	check(out_to_him and m.doctor != null and is_instance_valid(m.doctor) and m.doctor == valley.folk.folk_man(&"doctor"), "the town's doctor, out of his door")
	# #1845 item 8: he comes out through his door, not put on his step.
	check(valley.folk.past_door(&"doctor", m.doctor.global_position), "he starts inside his door (%s)" % m.doctor.global_position)
	# #1845 item 1: the sheriff's still on your shoulder, and the doctor's sent to him there (before you).
	check(p.carry.carrying(m.sheriff), "still on your shoulder: the scene doesn't let him down for you")
	check(m.doctor_target.distance_to(p.global_position) < 1.6, "the doctor's sent to you, him on your shoulder (%.2f m)" % m.doctor_target.distance_to(p.global_position))
	# Let down (turned from the door: E's the carry's, not a knock), the doctor's sent to where he lies now.
	p.rotation.y = atan2(-out.x, -out.z)
	await physics_frames(3)
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(40)
	check(not p.carry.carrying(), "let down (%s)" % p.carry.report())
	var lies := m._sheriff_at()
	check(Vector2(m.doctor_target.x - lies.x, m.doctor_target.z - lies.z).length() < 1.4,
			"the doctor's sent to him where he lies now (%.2f m off)" % Vector2(m.doctor_target.x - lies.x, m.doctor_target.z - lies.z).length())
	# Taken up again: the doctor follows him to you (Sean's play: he went to where he'd lain).
	var to_c := PlayerCarry.collar(m.sheriff) - p.global_position
	_face(p, PlayerCarry.collar(m.sheriff))
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(20)
	check(p.carry.carrying(m.sheriff), "taken up again (%s, collar %.2f m)" % [p.carry.report(), to_c.length()])
	if m.state == &"doctor":
		check(m.doctor_target.distance_to(p.global_position) < 1.6, "the doctor's sent to you again (%.2f m)" % m.doctor_target.distance_to(p.global_position))
	# #1845 item 5: he speaks of the wound only once he's by the man.
	var talked := await wait_until(func() -> bool: return m.state == &"take_in" or m.done, 60 * 60)
	check(talked, "his lines said: on to getting him in (%s; %s)" % [m.state, m.timeline.slice(-6)])
	check(doc_spoke[0] <= 1.6, "the doctor within ~1.5 m of him before a word of the wound (%.2f m)" % doc_spoke[0])
	Events.spoke.disconnect(heard)
	await physics_frames(60)
	check(valley.folk.past_door(&"doctor", m.doctor.global_position) or m.doctor_target.distance_to(door) < 2.5,
			"he leads the way in and holds the door (%s)" % m.doctor_target)
	# Carried in through the door and let down inside: in, by you.
	p.rotation.y = atan2(out.x, out.z)  # facing in
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return valley.folk.past_door(&"doctor", p.global_position + p.get_forward() * 0.8), 60 * 8)
	await physics_frames(30)
	Input.action_release(&"move_forward")
	if not valley.folk.past_door(&"doctor", p.global_position + p.get_forward() * 0.8):
		# (the doorway's tight with him over your shoulder and the doctor by it: stepped in)
		p.global_position = door - out * 2.2 + Vector3.UP * 0.1
		await physics_frames(10)
	var inside_at := p.global_position - door
	var why := "you %.2f in, %s, knock %s" % [inside_at.dot(-out), p.carry.report(), p.knock.report()]
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	var over := await wait_until(func() -> bool: return m.done, 60 * 30)
	why += "; after: %s, him past the door %s" % [p.carry.report(), valley.folk.past_door(&"doctor", m._sheriff_at())]
	check(over, "the doctor comes out and takes him (%s; %s)" % [m.state, m.timeline.slice(-6)])
	check_eq(String(m.taken_in_by), "you", "carried in by you (%s)" % why)
	check(m.timeline.any(func(x: Array) -> bool: return String(x[1]).begins_with("shown: Leave him with me")),
			"the doctor's last word to you before the card (%s)" % [m.timeline.slice(-8)])
	check(m.carried_in and m.taken, "taken in, carried")
	_one_sheriff(m, "carried")
	check(not p.carry.carrying(), "you've let go of him")
	check_eq(m.care, "poor", "unpacked: care poor (lost %.3f)" % m.loss_at_doctor)
	check_eq(StoryState.get_fact("sheriff.care"), "poor", "the story knows")
	var after: Array = shown.slice(took)
	check(not after.any(func(x: String) -> bool: return x.contains("E by his horse")), "no horse caption once you've carried him (%s)" % [after])
	# #1845 item 2/6: the end card says what's next, waits for a key, and no key starts it again.
	check(m.card_up(), "the end card's up")
	if not m.card_up():
		return
	check(m._card_label.text.contains("New Occidental"), "it says what's next (%s)" % m._card_label.text)
	await physics_frames(roundi(60 * (FaceSpeech.read_seconds(m._card_label.text) * m.read_pace + 0.5)))
	check(m.card_up() and m._card_hint.visible, "read, it waits for a key")
	Input.action_press(&"mission_retry")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	Input.parse_input_event(enter)
	await physics_frames(150)
	Input.action_release(&"mission_retry")
	await physics_frames(3)
	check(is_instance_valid(m) and m.done, "Enter after the take-in doesn't start the opening again")
	check(is_instance_valid(m) and not m.card_up(), "Enter goes on: the card's put away")
	check(StoryState.get_fact("sheriff.care") == "poor", "the story's kept (%s)" % StoryState.get_fact("sheriff.care"))


## Out on his rounds by the book: a knock gets nobody, and says where he is.
func test_the_doctor_out_says_where() -> void:
	var m := await _start()
	var p := m.player()
	var shown: Array[String] = []
	p.wounds.shown.connect(func(text: String) -> void: shown.append(text))
	var d := _door()
	var door: Vector3 = d[0]
	var out: Vector3 = -d[1]
	var lie := door + out * 1.9
	lie.y = valley.folk.ground(lie.x, lie.z)
	ValleyFolk.move_body(m.sheriff, lie)
	await physics_frames(10)
	valley.folk.book.rows[&"doctor"]["in"] = "general_store"
	var heard := valley.folk.knock(&"doctor", p, door + Vector3.UP * 1.3)
	check(not heard.has(&"doctor"), "nobody in")
	await physics_frames(2)
	check(m.state == &"road" and m.knocks == 1, "the scene waits (%s)" % m.state)
	check(shown.any(func(x: String) -> bool: return x.begins_with("Nobody answers") and x.contains("general store")), "told where he is (%s)" % [shown])


## Carried (Sean, 2026-11-18: not dragged): taken up over your shoulder, clear of the ground, no blood
## left on it while you carry him; and the clock at the prologue's rate (clock_scale of the day's, #1082).
func test_carried_off_the_ground_no_trail_and_the_clock_at_its_rate() -> void:
	var m := await _start()
	var p := m.player()
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6))
	await wait_until(func() -> bool: return m.asked, 60 * 5)
	await _nod(m, p)
	var c := PlayerCarry.collar(m.sheriff)
	var at := c + Vector3(0.9, 0.0, 0.0)
	at.y = m._ground(at.x, at.z) + 0.05
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(0.9, 0.0)  # facing back along -x: at his collar
	await physics_frames(2)
	await physics_frames(60 * 5)  # (his pool started where he lies; the nod's lines said)
	var said: Array[String] = []
	var heard := func(who: Node, text: String) -> void:
		if who == m.sheriff:
			said.append(text)
	Events.spoke.connect(heard)
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(3)
	check(p.carry.carrying(m.sheriff) and m.sheriff.carried, "a tap of E: you take him up (%s)" % p.carry.report())
	await physics_frames(60)  # (lifted)
	var marks := get_tree().get_nodes_in_group(&"blood_marks").size()
	var bleed := m.phys.total_bleed_rate()
	var h0 := m.clock().time_of_day
	p.rotation.y = atan2(-1.0, 0.0)
	Input.action_press(&"move_forward")
	var low := INF
	for i in 10:
		await physics_frames(60)
		var ground := m._ground(p.global_position.x, p.global_position.z)
		for v: Variant in m.sheriff.parts.values():
			low = minf(low, (v as Node3D).global_position.y - ground)
	Input.action_release(&"move_forward")
	var hours := m.clock().time_of_day - h0
	var rate := 10.0 / m.phys.tuning.game_hour_seconds * float(_data().clock_scale)
	check(absf(hours - rate) < rate * 0.1, "10 s carrying him: %.4f game hours (the prologue's rate %.4f, #1082)" % [hours, rate])
	check(p.carry.dragged_m > 6.0, "carried him (%.1f m)" % p.carry.dragged_m)
	check(low > 0.15, "clear of the ground all the way (his lowest part %.2f m up)" % low)
	check(bleed > 0.5 and get_tree().get_nodes_in_group(&"blood_marks").size() == marks,
			"bleeding (%.2f ml/s) but no blood left on the ground (%d marks, %d before)" % [bleed, get_tree().get_nodes_in_group(&"blood_marks").size(), marks])
	if OS.has_environment("CARRY_DEBUG"):
		var f := p.get_forward()
		f.y = 0.0
		f = f.normalized()
		var r := f.cross(Vector3.UP)
		for sid: Variant in m.sheriff.parts:
			var d := (m.sheriff.parts[sid] as Node3D).global_position - p.global_position
			print("      %s fwd %.2f right %.2f up %.2f" % [sid, d.dot(f), d.dot(r), d.y])
	var head := (m.sheriff.parts[&"head"] as Node3D).global_position - p.global_position
	var fwd := p.get_forward()
	check(head.dot(fwd) < 0.0, "his head down your back (%.2f along your view)" % head.dot(fwd))
	check(p.carry.blood_on_you > 0.0, "his blood on you (%s)" % p.carry.report())
	Events.spoke.disconnect(heard)
	check(said.size() == 1 and String(said[0]).begins_with("Don't let me lie here."),
			"over your shoulder: his word once as you take him up, then quiet a while (%s)" % [said])
	# Laid down: in front of you, on the ground; his blood pools there again.
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(60)
	check(not p.carry.carrying() and not m.sheriff.carried, "a tap again: laid down (%s)" % p.carry.report())
	var laid := ValleyFolk._body_at(m.sheriff)
	check(laid.y - m._ground(laid.x, laid.z) < 0.45, "on the ground (%.2f m up)" % (laid.y - m._ground(laid.x, laid.z)))
	check((laid - p.global_position).dot(p.get_forward()) > 0.2, "in front of you (%.2f m along your view)" % (laid - p.global_position).dot(p.get_forward()))


## Enter after (or held): the scene starts again from dawn with the story as it stood when it
## began (#864): an earlier fact kept, what the try set gone.
func test_a_restart_starts_it_from_the_story_as_it_began() -> void:
	StoryState.clear()
	StoryState.set_fact("earlier.thing", true)
	var m := await _start()
	check(m != null, "started")
	if m == null:
		return
	StoryState.set_fact("sheriff.care", "left him")
	StoryState.set_fact("during.try", true)
	var pl := get_tree().get_first_node_in_group(&"player") as Player
	if pl and pl.carry:
		pl.carry.dragged_m = 488.3
		pl.carry.blood_on_you = 6.0
	var again := m.restart() as SheriffOnRoad
	await physics_frames(10)
	check(again != null and not again.done, "started again")
	if pl and pl.carry:
		check(pl.carry.dragged_m == 0.0 and pl.carry.blood_on_you == 0.0,
				"the last run's carry gone (#1116: %.1f m, %.1f blood)" % [pl.carry.dragged_m, pl.carry.blood_on_you])
	check(StoryState.has_fact("earlier.thing"), "the earlier fact kept")
	check(not StoryState.has_fact("during.try"), "the try's fact gone")
	check(not StoryState.has_fact("sheriff.care"), "no care yet")


## Over, the road's sheriff is inside (#1526): the town's dying sheriff is his body, on the sick room's
## cot (past the doctor's door), not in the street; the doctor's back to his day (not stood over him).
func _one_sheriff(m: SheriffOnRoad, how: String) -> void:
	var f := valley.folk
	check(m.handed_in, "%s: handed in to the town (%s)" % [how, m.timeline.slice(-5)])
	var man := f.folk_man(&"dying_sheriff")
	check(man != null and man == m.sheriff, "%s: the town's dying sheriff is the road's man" % how)
	if man == null:
		return
	check(f.past_door(&"doctor", ValleyFolk._body_at(man)), "%s: inside the doctor's (%s)" % [how, ValleyFolk._body_at(man)])
	check_near(man.physiology.blood_loss(), m.loss_at_doctor, 0.03, "%s: his own body (what he lost on the road)" % how)
	check(man.physiology.alive and man.physiology.bleeds.is_empty(), "%s: alive, the bleeding stopped" % how)
	check(f.state.get(&"doctor") != &"called", "%s: the doctor's back to his day (%s)" % [how, f.state.get(&"doctor")])
	var shown := 0
	for x: Array in m.timeline:
		if String(x[1]).begins_with("taken in ("):
			shown += 1
	check_eq(shown, 1, "%s: taken in once" % how)
	# In the cot, not on it like a plank (#1872): every part over its mattress, none far up off it, his head
	# at the pillow end, his hands lower than his chest.
	var cot: Node3D = null
	for n: Node in get_tree().get_nodes_in_group(&"structures"):
		if n is KitProp and (n as KitProp).definition.get("id", "") == "iron_cot" \
				and (cot == null or (n as Node3D).global_position.distance_to(man.global_position) < cot.global_position.distance_to(man.global_position)):
			cot = n
	check(cot != null and cot.global_position.distance_to(man.global_position) < 1.5, "%s: by a cot" % how)
	if cot == null:
		return
	PartsSync.place(man)  # (his hitboxes where he's drawn, as a shot places them: parked, they're left as made)
	var inv := cot.global_transform.affine_inverse()
	var off := []
	for sid: StringName in man.parts:
		var q: Vector3 = inv * (man.parts[sid] as Node3D).global_position
		if absf(q.x) > 0.41 or absf(q.z) > 0.96 or q.y > 0.55 + 0.3 or q.y < 0.5:
			off.append("%s %s" % [sid, q.snappedf(0.01)])
	check(off.is_empty(), "%s: all of him on the mattress (%s)" % [how, off])
	var head: Vector3 = inv * (man.parts[&"head"] as Node3D).global_position
	var chest: Vector3 = inv * (man.parts[&"chest"] as Node3D).global_position
	check(absf(head.z + 0.74) < 0.15, "%s: his head on the pillow (%s)" % [how, head.snappedf(0.01)])
	for h: StringName in [&"hand_l", &"hand_r"]:
		check((inv * (man.parts[h] as Node3D).global_position).y < chest.y, "%s: his %s at his side, under his chest" % [how, h])


## #1873: the blind critic heard "Hold it! Who's that?" and took five turns to find him. Coming down
## Harlan's track to the East Road, a man looking his way with a level head has him on the screen with
## nothing between (25, 15 and 8 m), and his hail is a voice placed at him: with your back to him the
## look key has him to turn to.
func test_found_from_the_track_and_his_hail_turns_the_look_key() -> void:
	var m := await _start()
	if m == null:
		return
	var p := m.player()
	var track := ValleyLayout.main().road_line("harlan_ford_path")
	var from := track[track.size() - 2]
	var him := m._sheriff_at()
	var to := Vector2(him.x, him.z)
	# His far call, shown as heard 100 m off ("A man's voice, down the road"): the look key has it too.
	var far := to + (from - to).normalized() * 100.0
	_put(p, Vector3(far.x, m._ground(far.x, far.y), far.y))
	await physics_frames(2)
	var eye_f := p.camera.global_position
	p.rotation.y = atan2(-(eye_f.x - him.x), -(eye_f.z - him.z))  # (facing away)
	await physics_frames(2)
	p.noise_look.heard = false
	var calls := m.far_calls
	m._far_next = m.t
	await physics_frames(3)
	check(m.far_calls > calls, "he called down the road")
	check(p.noise_look.has_target() and p.noise_look.at.distance_to(m._sheriff_at()) < 2.0, "a far call heard: the look key has him (%s)" % p.noise_look.at)
	for d: float in [25.0, 15.0, 8.0]:
		var at2 := to + (from - to).normalized() * d
		_put(p, Vector3(at2.x, m._ground(at2.x, at2.y), at2.y))
		await physics_frames(3)
		var eye := p.camera.global_position
		p.rotation.y = atan2(-(him.x - eye.x), -(him.z - eye.z))
		p.add_look(Vector2(0.0, -p.get_pitch_degrees()), false)
		await physics_frames(2)
		var chest: Vector3 = m.sheriff.parts[&"chest"].global_position
		check(p.camera.is_position_in_frustum(chest), "at %d m, looking his way level, he's on the screen" % d)
		var q := PhysicsRayQueryParameters3D.create(p.camera.global_position, chest, Layers.WORLD)
		var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
		check(hit.is_empty(), "at %d m nothing's between (%s)" % [d, hit.get("collider")])
	# His hail, your back to him: the look key has him.
	var m2 := m
	m2._far_next = 1e9  # (his far calls are a voice too, #1874: only the hail here)
	var away := to + (from - to).normalized() * 20.0
	_put(p, Vector3(away.x, m._ground(away.x, away.y), away.y))
	await physics_frames(2)
	var eye2 := p.camera.global_position
	p.rotation.y = atan2(-(eye2.x - him.x), -(eye2.z - him.z))  # (facing away)
	await physics_frames(2)
	p.noise_look.heard = false
	m2.hailed = false
	await physics_frames(3)
	check(m2.hailed, "he's hailed you")
	var now := m2._sheriff_at()
	check(p.noise_look.has_target() and p.noise_look.at.distance_to(now) < 2.0, "the look key turns you to him (%s, %.2f m from him)" % [p.noise_look.at, p.noise_look.at.distance_to(now)])
	check(String(p.noise_look.kind) == "shout", "his voice (%s)" % p.noise_look.kind)
