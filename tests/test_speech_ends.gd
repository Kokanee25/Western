extends TestCase
## The director's loose ends (#2089 batch 6): an act with no SceneHold claims its cast and lets them go at its end;
## Harlan's own words are asked of the director as the player's tier; a line that waited past its moment on the
## subtitles' list is dropped unshown.

var made: Array = []


func after_each() -> void:
	for n: Variant in made:
		if is_instance_valid(n):
			(n as Node).queue_free()
	made.clear()
	Speech.clear()
	await physics_frames(2)


func _player() -> Player:
	var street := Node3D.new()
	add_child(street)
	made.append(street)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	street.add_child(ground)
	var p: Player = load("res://scenes/player.tscn").instantiate()
	street.add_child(p)
	p.global_position = Vector3.ZERO
	return p


func _man(id: StringName) -> HumanBody:
	var him := HumanBody.new()
	him.body_model = &"outlaw"
	him.person_id = id
	add_child(him)
	made.append(him)
	return him


func test_an_act_claims_its_cast_till_it_ends() -> void:
	var a := _man(&"claim_a")
	var b := _man(&"claim_b")
	var act := Act.new()
	add_child(act)
	made.append(act)
	await physics_frames(2)
	check(not Speech.in_scene(a), "nobody's a scene's before")
	act.claim_cast([a, b])
	check(Speech.in_scene(a) and Speech.in_scene(b), "claimed: the scene's")
	check(not Speech.say(a, "Pass the salt.", {"tier": Speech.Tier.AMBIENT, "key": "heard.x"}), "no ambient line from a scene's man")
	check(Speech.refused[-1].why == "cast", "why: %s" % Speech.refused[-1].why)
	act._finish(&"done")
	check(not Speech.in_scene(a) and not Speech.in_scene(b), "its end lets them go")
	act.claim_cast([a])
	act.queue_free()
	await physics_frames(3)
	check(not Speech.in_scene(a), "a freed act lets them go too")


func test_harlans_words_are_asked_of_the_director() -> void:
	var p := _player()
	await physics_frames(5)
	var w := p.wounds
	var spoke: Array = []
	var on_spoke := func(_who: Node, text: String) -> void: spoke.append(text)
	Events.spoke.connect(on_spoke)
	var before := int(Speech.counts.get("said", 0))
	check(w.own_say("\"Hey! You there!\"", 2.0, "player.shout.hey"), "said")
	check(int(Speech.counts.get("said", 0)) == before + 1, "the director counted it")
	check(w._message.text.contains("Hey! You there!"), "on his screen (%s)" % w._message.text)
	check(spoke.is_empty(), "nothing went out as another man's talk")
	# Mid a higher line of his own: not said, not shown.
	w.clear_lines()
	Speech._voice[p.get_instance_id()] = [Speech.now() + 5.0, Speech.Tier.SCENE, "moment.x.y"]
	check(not w.own_say("\"Drop it!\"", 2.0, "player.shout.drop_it"), "over a scene's line: not said")
	check(not w._message.text.contains("Drop it"), "and not shown (%s)" % w._message.text)
	Events.spoke.disconnect(on_spoke)


## Three spoken lines up and a fourth overheard (#2206, the payday saloon): the overheard one clears them.
func test_an_overheard_line_sits_clear_of_the_spoken_ones() -> void:
	var p := _player()
	var man := _man(&"talker")
	man.position = Vector3(3, 0, 0)
	await physics_frames(5)
	var w := p.wounds
	w.clear_lines()
	w._on_overheard(man, "Wool's twenty-two cents at Pueblo. Last year, twenty-eight.", {"clarity": 1.0, "exchange": "x"})
	await physics_frames(3)
	var alone: Rect2 = w._heard.get_global_rect()
	for i in PlayerWounds.MAX_LINES:
		w.say("Line number %d, still being read by the man it was said to." % i, 4.0)
	await physics_frames(3)
	var said: Rect2 = w._message.get_global_rect()
	var heard: Rect2 = w._heard.get_global_rect()
	check(said.size.y > PlayerWounds.HEARD_ROW * 1.5, "the spoken lines take more than a row (%s)" % said)
	check(not said.intersects(heard), "the overheard line is clear of them (%s, %s)" % [said, heard])
	check(heard.end.y <= said.position.y + 0.5 and heard.position.y < alone.position.y, "and above, moved up from where it sat alone")
	w.clear_lines()
	await physics_frames(3)
	check(is_equal_approx(w._heard.get_global_rect().position.y, alone.position.y), "back down when they've gone")


func test_talk_that_waited_past_its_moment_is_dropped() -> void:
	var p := _player()
	var man := _man(&"waiter")
	man.position = Vector3(3, 0, 0)
	await physics_frames(5)
	var w := p.wounds
	w.clear_lines()
	# The screen full of lines too new to push off.
	for i in PlayerWounds.MAX_LINES:
		w.say("Line number %d, still being read." % i, 4.0)
	check(Speech.say(man, "Someone's coming down the road.", {"tier": Speech.Tier.AMBIENT, "keep_s": 0.2, "to": p}), "said")  # (to you: talk that isn't yours waits for no room, #2230)
	check_eq((w._waiting as Array).size(), 1, "it waits for room")
	await physics_frames(30)
	check((w._waiting as Array).is_empty(), "past its moment: dropped")
	await physics_frames(120)
	check(not w._message.text.contains("coming down the road"), "and never shown late (%s)" % w._message.text)


# --- What's printed (#2230) -----------------------------------------------------------------------------------

func _printed(w: PlayerWounds, man: HumanBody, text: String, opts: Dictionary) -> bool:
	w.clear_lines()
	Speech.clear()
	await physics_frames(1)
	Speech.say(man, text, opts)
	return w._message.text.contains(text)


## The card table's talk was on the screen at the jail and the hotel, 25 to 45 m off and indoors.
func test_talk_is_printed_where_it_could_be_heard() -> void:
	var p := _player()
	var man := _man(&"far_talker")
	man.position = Vector3(0, 0, -30)
	await physics_frames(5)
	var w := p.wounds
	var talk := {"tier": Speech.Tier.AMBIENT, "key": "card.win"}
	check(not await _printed(w, man, "That's two pair, gents.", talk), "talk 30 m off: not printed")
	check(await _printed(w, man, "Doc, come quick!", {"tier": Speech.Tier.VIOLENCE, "key": "civ.fetch"}), "a shout at 30 m in the open: printed")
	check(await _printed(w, man, "Stand where you are.", {"tier": Speech.Tier.SCENE, "key": "moment.x.y"}), "a scene's line: always")
	man.global_position = Vector3(0, 0, -9)
	await physics_frames(2)
	check(await _printed(w, man, "That's two pair, gents.", talk), "talk 9 m off, nothing between: printed")
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 6, 0.3)
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)
	made.append(wall)
	wall.global_position = Vector3(0, 2, -3)
	await physics_frames(3)
	check(not await _printed(w, man, "That's two pair, gents.", talk), "a wall between: not printed")
	man.global_position = Vector3(0, 0, -4.5)
	await physics_frames(2)
	check(await _printed(w, man, "That's two pair, gents.", talk), "just the other side of it: heard through, printed")


## Three to five lines up at once in the full room, each for under a second.
func test_the_rooms_talk_leaves_the_screen_to_yours() -> void:
	var p := _player()
	var man := _man(&"room_talker")
	man.position = Vector3(4, 0, 0)
	await physics_frames(5)
	var w := p.wounds
	w.clear_lines()
	w.say("One line up.", 4.0)
	w.say("And a second.", 4.0)
	check(Speech.say(man, "Rain by Sunday, I'd say.", {"tier": Speech.Tier.AMBIENT, "key": "bark.x"}), "he says it")
	check(not w._message.text.contains("Rain by Sunday") and (w._waiting as Array).is_empty(), "two up: the room's talk isn't printed, nor waits")
	Speech.clear()
	Speech.say(man, "You're the deputy.", {"tier": Speech.Tier.AMBIENT, "key": "bark.x", "to": p})
	check(w._message.text.contains("You're the deputy."), "said to you, it is (%s)" % w._message.text)
	# Not a word made out: nothing printed ("Someone: ...").
	w.clear_lines()
	w._heard.text = ""
	w._on_overheard(man, "To whom?", {"clarity": 0.001, "exchange": "z"})
	check(w._heard.text == "", "a murmur isn't printed (%s)" % w._heard.text)
	# Two talks overheard: the first stays till it could be read.
	w.clear_lines()
	w._on_overheard(man, "Wool's twenty-two cents at Pueblo.", {"clarity": 0.8, "exchange": "a"})
	w._on_overheard(man, "They'll never bring the line up here.", {"clarity": 1.0, "exchange": "b"})
	check(w._heard.text.contains("Pueblo"), "the talk up isn't cut off by another (%s)" % w._heard.text)
	await physics_frames(int(PlayerWounds.floor_s("Someone: Wool's twenty-two cents at Pueblo.") * 60.0) + 30)
	w._on_overheard(man, "They'll never bring the line up here.", {"clarity": 1.0, "exchange": "b"})
	check(w._heard.text.contains("bring the line up"), "read, the nearer talk has it (%s)" % w._heard.text)
