extends TestCase
## #2113 (the #2094 playtest, docs/playtests/2026-12-19-no-justice-screen-truth-5.md): Joe out cold at the arrest said
## so; the door's hint back by the front wall; G at a bound man behind you waits him; surrendered men say no fight
## lines; the lock-up on your E; the picket line's side word steady; the doctor's card naming the broken bones, a
## faint's hours and Joe true; a wounded man who rides in gets a card; "near fainting" says the pain, not the blood.

var holder: Node
var valley: ValleyWorld
var shown: Array = []


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


func before_each() -> void:
	StoryState.clear()
	shown.clear()


func after_each() -> void:
	Input.action_release(&"interact")
	StoryState.clear()
	var p := _player()
	if p:
		p.input_enabled = true
	if p and p.wounds and p.wounds.shown.is_connected(_on_shown):
		p.wounds.shown.disconnect(_on_shown)
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3, look_at := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if look_at != Vector3.INF:
		var to := look_at - at
		p.rotation.y = atan2(-to.x, -to.z)


func _ground(at: Vector3) -> Vector3:
	return Vector3(at.x, NoJusticeHideout._ground(at.x, at.z), at.z)


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var pl := _player()
	if pl and pl.wounds and not pl.wounds.shown.is_connected(_on_shown):
		pl.wounds.shown.connect(_on_shown)
	if pl and pl.wounds:
		pl.wounds.clear_lines()


func _cabin(opts := {}) -> NoJusticeCabin:
	await _valley()
	var o := {"set_up": true, "pace": 0.25}
	o.merge(opts, true)
	var m := Moment.start_named(&"no_justice_cabin", valley, null, o) as NoJusticeCabin
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


## 1: Joe out cold, the bound-Kett line and the horses' line say so (not "to have his say", not "rides home with you").
func test_joe_out_cold_is_said() -> void:
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	_put(_ground(m.hideout._shack_door(6.0)), m.hideout._shack_door(0.0))
	var up := m.bound_line(p, "bound")
	check(up.contains("to have his say") or up.contains("Joe's here") or up.contains("on his way"), "Joe up: as before (%s)" % up)
	check(m.horses_text(p).contains("Joe rides home with you."), "Joe up: he rides home (%s)" % m.horses_text(p))
	m.joe.physiology.concussion = 600.0
	await physics_frames(3)
	var bound := m.bound_line(p, "bound")
	check(bound.contains("out cold") and not bound.contains("have his say"), "bound line: Joe's out cold (%s)" % bound)
	var horses := m.horses_text(p)
	check(horses.contains("out cold") and not horses.contains("rides home with you"), "horses line: Joe's out cold (%s)" % horses)
	check(m.joe_rides() == "down", "the ride goes without him")


## 2: the door's hint again by the front wall, looking along it, when no kick has landed and it's been a while.
func test_door_hint_returns_by_the_front_wall() -> void:
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	var along := m.shack.global_basis.x.normalized()
	var at := _ground(m.hideout._shack_door(0.9) + along * 2.5)
	_put(at, at + along * 5.0)
	m.door_tells = 9  # (past the lost-off cap: only the by-the-wall one can say it)
	m._door_told_t = -INF
	m.live_line("door", "")
	shown.clear()
	var told := await wait_until(func() -> bool: return _shown_has("The door's"), 60 * 20)
	check(told, "the door's where said again by the wall (%s)" % [shown.slice(-3)])


## 2: G with Kett bound and behind you (a rifle in hand) waits him, not "Drop it!" at nobody.
func test_g_reaches_a_bound_man_behind_you() -> void:
	var m := await _cabin({"kett": NoJusticeHideout.DOWN_OUTSIDE})
	if m == null:
		return
	var p := _player()
	_put(_ground(m.kett.global_position + Vector3(1.5, 0.0, 0.0)), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up (%s)" % m.result())
	if not gave:
		return
	var k := m.kett.global_position
	# You face away from him, 3 m off.
	_put(_ground(k + Vector3(3.0, 0.0, 0.0)), k + Vector3(30.0, 0.0, 0.0))
	await physics_frames(2)
	check(p.wounds._given_up_in_reach() == null, "not bound, behind you: not G's")
	p.wounds._arrest(m.kett)
	await physics_frames(2)
	check(m.kett_brain.arrested_by == p, "bound")
	check(p.wounds._given_up_in_reach() == m.kett, "bound, behind you within 6 m: G's")
	_put(_ground(k + Vector3(9.0, 0.0, 0.0)), k + Vector3(30.0, 0.0, 0.0))
	await physics_frames(2)
	check(p.wounds._given_up_in_reach() == null, "bound but 9 m back: not within G's reach")


## 3: a surrendered man says no fight lines; an unsurrendered one still does.
func test_surrendered_men_say_no_fight_lines() -> void:
	var m := await _cabin({"kett": NoJusticeHideout.DOWN_OUTSIDE})
	if m == null:
		return
	_put(_ground(m.kett.global_position + Vector3(1.5, 0.0, 0.0)), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up")
	if not gave:
		return
	var v := Speech.Tier.VIOLENCE
	for key: String in ["outlaw.call_covering", "outlaw.search", "outlaw.search_far", "outlaw.call_press", "outlaw.call_flank"]:
		check(not Speech.say(m.kett, "Covering!", {"tier": v, "key": key}), "%s: not from a man who's given up" % key)
	check(not Speech._holds("fighting", true, m.kett, {}), "the gate's own reason: he's not fighting")
	var free := HumanBody.new()
	free.body_model = &"outlaw"
	free.person_id = &"nj_fixes_free"
	free.has_gun = true
	add_child(free)
	await physics_frames(2)
	check(Speech.say(free, "Covering!", {"tier": v, "key": "outlaw.call_covering"}), "a man still fighting says it")
	free.queue_free()


## 3: at the jail's door with Kett walked in, the lock-up waits for your E, and the hint says what E does.
func test_lock_up_waits_for_e() -> void:
	var m := await _cabin({"kett": NoJusticeHideout.DOWN_OUTSIDE})
	if m == null:
		return
	var p := _player()
	_put(_ground(m.kett.global_position + Vector3(1.5, 0.0, 0.0)), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up (%s)" % m.result())
	if not gave:
		return
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	m._ride_back()
	var town := await wait_until(func() -> bool: return m.state == &"jail", 60 * 40)
	check(town, "in town (%s)" % m.result())
	if not town:
		return
	var door := m._jail_local(m.data.jail.door)
	_put(door + (p.global_position - door).normalized() * 1.5, door)
	var told := await wait_until(func() -> bool: return _shown_has("E: take Kett in and lock him"), 60 * 30)
	check(told, "the hint says what E does (%s)" % [shown.slice(-3)])
	check(not StoryState.has_fact("nojustice.jail"), "not locked up before E")
	check(not _shown_has("You lock Kett in a cell."), "the lock-up isn't said before E")
	Input.action_press(&"interact")
	var jailed := await wait_until(func() -> bool: return StoryState.has_fact("nojustice.jail"), 60 * 10)
	Input.action_release(&"interact")
	check(jailed, "locked up on E (%s)" % m.result())


## 3: the picket line's side word holds a couple of seconds, though you turn about in the doorway.
func test_horses_side_word_is_steady() -> void:
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	var at := m.horses_near(p.global_position)
	var near := _ground(at + Vector3(-9.0, 0.0, 0.0))
	_put(near, at)
	await physics_frames(3)
	var first := m.horses_text(p)
	# Turn right round at once: the side word holds.
	_put(near, near + (near - at))
	await physics_frames(2)
	var turned := m.horses_text(p)
	var side := func(x: String) -> String:
		for w: String in ["ahead of you", "behind you", "to your left", "to your right"]:
			if x.contains(w):
				return w
		return ""
	check(side.call(first) != "" and side.call(first) == side.call(turned), "the side word holds when you spin (%s / %s)" % [first, turned])
	m.t += 3.0  # (its hold is over)
	var later := m.horses_text(p)
	check(side.call(later) == "behind you", "then it's true to where you look (%s)" % later)


## 4: the hit line named broken ribs, the card names them; a faint's hours; the second card's Joe.
func test_the_doctors_card_is_true() -> void:
	await _valley()
	var w := _player().wounds
	w.physiology.broken[&"ribs_r"] = true
	w.hit_said.clear()
	check(w._what_still_hurts().contains("ribs"), "the card names the ribs (%s)" % w._what_still_hurts())
	w.hit_said = PackedStringArray(["Your right ribs are broken."])
	check(w._what_still_hurts().contains("ribs"), "named when the hit line named it")
	w.hit_said = PackedStringArray(["It's your heart."])
	check(not w._what_still_hurts().contains("ribs"), "not named when the hit line never did")
	# A faint of the pain: 2 hours, not 6; the blood or a blow: the 6.
	w.hit_said.clear()
	w.down_cause = "pain"
	shown.clear()
	w._come_round()
	check(_shown_has("2 hours on"), "a pain faint: 2 hours on (%s)" % [shown.slice(-1)])
	w.physiology.broken[&"ribs_r"] = true
	w.down_cause = "blood"
	shown.clear()
	w._come_round()
	check(_shown_has("6 hours on"), "the blood: 6 hours on (%s)" % [shown.slice(-1)])


func test_the_retry_card_names_only_a_joe_who_can_ride() -> void:
	await _valley()
	var h := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "no_next": true, "arrive": true}) as NoJusticeHideout
	check(h != null, "it starts")
	if h == null:
		return
	await physics_frames(10)
	for g: Dictionary in h.crew:
		(g.brain as Node).process_mode = Node.PROCESS_MODE_DISABLED
	check(h.retry_text().contains("with Joe"), "Joe up: ride out with him (%s)" % h.retry_text())
	h.joe.physiology.concussion = 600.0
	await physics_frames(3)
	check(not h.retry_text().contains("with Joe"), "Joe out cold: not with him (%s)" % h.retry_text())


## 4: a wounded man who rides in gets the doctor's card, once, and is bound up.
func test_a_wounded_man_who_rides_in_gets_a_card() -> void:
	await _valley()
	var w := _player().wounds
	check(w.doctor_sees_you() == "", "unhurt: no card")
	w.physiology.broken[&"pelvis_bone"] = true
	shown.clear()
	var text := w.doctor_sees_you()
	check(text.contains("doctor") and _shown_has("doctor"), "a hip broken: the card (%s)" % text)
	check(w.doctor_sees_you() == "", "once")


## 5: "near fainting" says the pain; the blood only once you've lost a good deal.
func test_near_fainting_says_the_pain() -> void:
	await _valley()
	var w := _player().wounds
	var ph := w.physiology
	check(not w.pain_near_line().contains("blood"), "little blood gone: the pain (%s)" % w.pain_near_line())
	ph.blood_ml = ph.tuning.blood_ml * 0.75
	check(w.pain_near_line().contains("blood cools"), "a quarter gone: the blood too (%s)" % w.pain_near_line())


## 2: out through the kicked-in door on W with Kett bound and following right behind you: you're out (the playtest's
## stick at the sill, A 600-711 s, wasn't reproduced in #2083; this keeps it so).
func test_walk_out_over_the_burst_door_with_kett_behind() -> void:
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	var door := Vector3(m.shack.door_rect.get_center().x, 0.9, 0.0)
	for i in 20:
		if m.door_open():
			break
		m._on_kick({"move": &"kick", "what": &"wall", "speed": p.shove.tuning.kick_speed, "mass": 28.0,
				"at": m.shack.global_transform * door, "result": &"held"})
	check(m.door_open(), "the door's in")
	m.joe_brain.process_mode = Node.PROCESS_MODE_DISABLED
	_put(m._local([2.1, 1.3]), m.kett.global_position)
	await physics_frames(10)
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up (%s)" % m.result())
	if not gave:
		return
	p.wounds._arrest(m.kett)
	_put(m.shack.global_transform * Vector3(m.shack.door_rect.get_center().x, m.shack.floor_top + 0.05, 1.0), m.hideout._shack_door(5.0))
	await physics_frames(10)
	m.kett.global_position = m.shack.global_transform * Vector3(m.shack.door_rect.get_center().x, m.shack.floor_top + 0.05, 2.0)
	Input.action_press(&"move_forward")
	var out := await wait_until(func() -> bool: return NoJusticeHideout._flat(p.global_position, m.hideout._shack_door(0.0)) < 0.5 \
			and not m.hideout.in_shack(p.global_position) or NoJusticeHideout._flat(p.global_position, m.hideout._shack_door(3.0)) < 1.0, 60 * 10)
	Input.action_release(&"move_forward")
	check(out, "out on W with Kett behind (%s; %s m from the door)" % [p.global_position, snappedf(NoJusticeHideout._flat(p.global_position, m.hideout._shack_door(0.0)), 0.01)])
