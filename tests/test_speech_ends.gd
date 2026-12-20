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
	check(Speech.say(man, "Someone's coming down the road.", {"tier": Speech.Tier.AMBIENT, "keep_s": 0.2}), "said")
	check_eq((w._waiting as Array).size(), 1, "it waits for room")
	await physics_frames(30)
	check((w._waiting as Array).is_empty(), "past its moment: dropped")
	await physics_frames(120)
	check(not w._message.text.contains("coming down the road"), "and never shown late (%s)" % w._message.text)
