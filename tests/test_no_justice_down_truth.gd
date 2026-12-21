extends TestCase
## #2041 (the #2027 playtest, docs/playtests/2026-12-18-no-justice-screen-truth-2.md): what the screen says when Joe
## and Kett go down, and an out-cold Kett's way on. The watch ring that shows the choice; Joe down said wherever you
## are, his hit line by where it hit; the quiet held by an armed man near you; Kett's run said only as he runs; your
## own bleeding, the last round in the gun and one name for a heart ball; Kett out cold: G says so, carried he's
## taken, his death said by name; the ride's card true of Joe; Joe stepped out of the shack's doorway.

var holder: Node
var valley: ValleyWorld
var shown: Array = []
var said: Array = []  # [speaker id, text]


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


func _said_has(part: String) -> bool:
	return said.any(func(s: Array) -> bool: return String(s[1]).contains(part))


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func before_each() -> void:
	StoryState.clear()
	shown.clear()
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	Input.action_release(&"shout")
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


func _hideout() -> NoJusticeHideout:
	await _valley()
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "no_next": true, "arrive": true}) as NoJusticeHideout
	check(m != null and not m.done, "it starts")
	if m == null:
		return null
	await physics_frames(10)
	for g: Dictionary in m.crew:
		(g.brain as Node).process_mode = Node.PROCESS_MODE_DISABLED
	return m


func _cabin(opts := {}) -> NoJusticeCabin:
	await _valley()
	var o := {"set_up": true, "pace": 0.25}
	o.merge(opts, true)
	var m := Moment.start_named(&"no_justice_cabin", valley, null, o) as NoJusticeCabin
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


## 5: stopped on the slope 46 m out, off to the side of the watch spot (the playtest's four approaches): the count,
## the badge and the choice come (#1887: the stand-off's).
func test_the_watch_ring_shows_the_choice() -> void:
	var m := await _hideout()
	if m == null:
		return
	for b: String in ["close", "fury_1", "fury_2", "fury_3", "warn"]:
		m._spoken[b] = m.t
	var w := m.spot(m.data.get("watch", [-40.0, -8.0]))
	var off := Vector3(w.x - m.centre.x, 0.0, w.z - m.centre.z).normalized().rotated(Vector3.UP, deg_to_rad(35.0))
	var at := _ground(m.centre + off * 46.0)
	check(NoJusticeHideout._flat(at, w) > float(m.data.get("watch_m", 7.0)), "not by the watch spot (%.1f m)" % NoJusticeHideout._flat(at, w))
	check(m.at_watch(at), "but on its ring: at the watch")
	check(not m.at_watch(_ground(m.centre + off * 60.0)), "60 m out isn't")
	_put(at, m.centre)
	var came := await wait_until(func() -> bool: return _shown_has("Walk in beside Joe"), 60 * 12)
	check(came, "the choice shown (%s; %s)" % [m.state, shown.slice(-3)])
	check(m._spoken.has("count") and m._spoken.has("badge"), "Joe counted and had you walk in (#1887's stand-off)")


## 2: Joe down said each time wherever you are, with where; his hit line by where it hit.
func test_joe_down_is_said_wherever_you_are() -> void:
	var m := await _hideout()
	if m == null:
		return
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.state = &"fight"
	var p := _player()
	var joe := m.joe
	var dt := 1.0 / 60.0
	_put(_ground(joe.global_position + Vector3(25.0, 0.0, 0.0)), joe.global_position)
	joe.physiology._add_bleed(&"chest_cut", &"chest", 0.8, &"vein")
	joe.physiology.concussion = 600.0
	joe.go_limp()
	await physics_frames(5)
	for i in 60 * 4:
		m.t += dt
		m._joe_aid_step(p, dt)
	# (#2083: out cold he's said so, and that he's bleeding.)
	check(shown.any(func(x: String) -> bool: return x.begins_with("Joe's out cold, 25 m ahead of you, bleeding.")),
			"25 m off: said, with where (%s)" % [shown.slice(-2)])
	var said := func() -> int: return shown.filter(func(x: String) -> bool: return x.begins_with("Joe's out cold")).size()
	var n: int = said.call()
	for i in 60 * 30:
		m.t += dt
		m._joe_aid_step(p, dt)
		await physics_frames(1)  # (the screen's lines run out on its own clock)
	# (#2083, the #2065 playtest: 290 s of an empty screen with him out cold: said again while he lies there.)
	var again: int = said.call()
	check(again > n and again <= n + 1 + int(30.0 / (float(m.data.joe_down_again_s) * m._pace())), "far off and lying there: said again, not every frame (%d -> %d)" % [n, again])
	# Up, then down again: said again at once.
	joe.physiology.concussion = 0.0
	joe.get_up()
	await wait_until(func() -> bool: return not joe.limp and not joe.rising, 60 * 6)
	m._joe_aid_step(p, dt)
	joe.physiology.concussion = 600.0
	joe.go_limp()
	var before: int = said.call()
	for i in 60 * 4:
		m.t += dt
		m._joe_aid_step(p, dt)
	check(said.call() > before, "down again: said again")
	# His hit line.
	var cb := m.joe_brain
	check_eq(cb.hit_kind({"segment": &"chest"}), &"hit_bad", "a ball in the chest is never 'all right'")
	joe.physiology.concussion = 0.0
	joe.physiology.bleeds.clear()
	joe.physiology.blood_ml = joe.physiology.tuning.blood_ml
	joe.get_up()
	await wait_until(func() -> bool: return not joe.limp and not joe.rising, 60 * 6)
	check_eq(cb.hit_kind({"segment": &"upperarm_l"}), &"hit", "an arm, on his feet: 'hit' (%s %s)" % [joe.limp, joe.rising])
	joe.go_limp()
	check_eq(cb.hit_kind({"segment": &"upperarm_l"}), &"hit_bad", "down: never 'all right'")
	check(not (cb.data.lines as Dictionary).get("hit_bad", []).any(func(l: String) -> bool: return l.contains("all right")), "its lines")


## 3, 12: "It's quiet" never with an armed man up near you; Kett's run said only as he runs.
func test_quiet_only_with_nobody_armed_near() -> void:
	var m := await _hideout()
	if m == null:
		return
	var p := _player()
	m.joe_brain.process_mode = Node.PROCESS_MODE_DISABLED  # (he'd take on an armed man)
	for g: Dictionary in m.crew:
		(g.brain as OutlawBrain).mood = OutlawBrain.Mood.SURRENDERED
	# Kett down at the alarm: nobody says he's running.
	m.kett.physiology.cut[&"cord_lumbar"] = true
	m.kett.go_limp()
	m._alarm(null, m.kett.global_position, "test")
	await physics_frames(60)
	check(not _said_has("Red shirt's running"), "he's down: not running (%s)" % [said])
	check(not _said_has("Where you going"), "nor yelled after")
	# A live armed man 6 m off you, calm (he won't shoot you), Kett dead.
	var g0: Dictionary = m.crew[0]
	var man := g0.man as HumanBody
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.CALM
	if man.held_gun == null:
		man.draw_gun()
	await physics_frames(3)
	_put(_ground(man.global_position + Vector3(6.0, 0.0, 0.0)), man.global_position)
	m.kett.physiology._die(&"blood_loss")
	m._their_shot_t = -INF
	m.alarm_t = m.t - 100.0
	await physics_frames(5)
	check(man.held_gun != null and man.physiology.is_conscious(), "he's up and armed")
	check(m.armed_near(g0, p), "armed, near you")
	check(m._holds_the_end(g0), "holds the end")
	var told := await wait_until(func() -> bool: return _shown_has("still armed"), int(60 * (float(m.data.end_after_s) + 6.0)))
	check(told, "who's armed, said (%s)" % [shown.slice(-3)])
	check(_shown_has("%s's still armed, 6 m ahead of you." % String(g0.name)), "his name and where (%s)" % [shown.slice(-2)])
	check(not _shown_has("It's quiet"), "never 'It's quiet' (%s)" % [shown])
	check(m.state == &"fight", "not over (%s)" % m.state)
	# He gives up: quiet, and over.
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.SURRENDERED
	var over := await wait_until(func() -> bool: return m.done, int(60 * (float(m.data.end_after_s) + 4.0)))
	check(over, "over once he's given up (%s)" % m.state)


## 4: your own blood going said, pale then grey; the last round in the gun said; pressing on a ball inside says your
## hands can't stop it; the doctor names the heart the field named.
func test_your_own_blood_the_gun_and_the_heart() -> void:
	var street := Node3D.new()
	add_child(street)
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
	await physics_frames(5)
	p.wounds.shown.connect(_on_shown)
	var w := p.wounds
	var ph := w.physiology
	ph.bleeds.clear()
	ph._add_bleed(&"heart_hole", &"chest", 6.0, &"internal")
	var full := ph.tuning.blood_ml
	# Pale.
	var lo := 0.0
	while ph.shock() <= PlayerWounds.SHOCK_PALE + 0.02 and lo < full:
		lo += 20.0
		ph.blood_ml = full - lo
	await physics_frames(3)
	check(_shown_has("pale and sweating"), "pale: said (%.2f, %s)" % [ph.shock(), shown.slice(-2)])
	check(_shown_has("get to the doctor"), "bleeding inside: no hold B (%s)" % [shown.slice(-1)])
	var n := shown.size()
	await physics_frames(10)
	check_eq(shown.filter(func(x: String) -> bool: return x.contains("pale and sweating")).size(), 1, "once")
	while ph.shock() <= PlayerWounds.SHOCK_GREY + 0.02 and lo < full:
		lo += 20.0
		ph.blood_ml = full - lo
	await physics_frames(3)
	check(_shown_has("pulse thready: you're bleeding out"), "grey: said (%.2f, %s)" % [ph.shock(), shown.slice(n)])
	ph.blood_ml = full
	# Pressing with a ball inside bleeding more than the hole.
	ph._add_bleed(&"arm_cut", &"upperarm_l", 0.3, &"vein")
	Input.action_press(&"tend_wounds")
	await physics_frames(3)
	Input.action_release(&"tend_wounds")
	check(_shown_has("your hands can't stop that"), "pressing: what it can't do (%s)" % [shown.slice(-2)])
	ph.bleeds.clear()
	# The last round in the gun.
	var rev := p.revolver()
	rev.needs_captured_mouse = false
	p.select_weapon(rev)
	await physics_frames(5)
	var ch := rev.state.chambers
	for i in ch.size():
		ch[i] = RevolverState.Chamber.LOADED if i < 3 else RevolverState.Chamber.EMPTY
	await physics_frames(3)
	ch[0] = RevolverState.Chamber.SPENT
	await physics_frames(3)
	check(not _shown_has("left in the gun"), "two left: nothing")
	ch[1] = RevolverState.Chamber.SPENT
	await physics_frames(3)
	check(_shown_has("One left in the gun."), "one left: said (%s)" % [shown.slice(-2)])
	# The heart: the field's word, and the doctor's.
	var heart := {"hits": [{"id": &"heart", "effect": &"holed"}], "segments": [&"chest"], "lodged": true}
	check_eq(w._wound_words({"id": &"heart", "kind": &"organ", "effect": &"holed"}, &"chest"), [10, "It's your heart."], "the field's word")
	w.wounds.append(heart)
	ph.lung_damage[&"lung_l"] = 0.5
	check(w.hit_heart(), "the heart was hit")
	check(w._worst_for_doctor().begins_with("A ball went into your heart."), "the doctor names it first (%s)" % w._worst_for_doctor())
	heart["doctored"] = true
	check(not w.hit_heart(), "told once: not of a later visit")
	street.queue_free()
	await physics_frames(2)


## 10, 9: Kett given up and out cold: G says what it can't do and what to do; taken up he's taken, the walk's way said,
## tied on his horse for the ride; and dying in the cabin, he's named.
func test_kett_out_cold_has_a_way_on() -> void:
	var m := await _cabin({"kett": NoJusticeHideout.DOWN_OUTSIDE})
	if m == null:
		return
	var p := _player()
	_put(_ground(m.kett.global_position + Vector3(1.5, 0.0, 0.0)), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up (%s)" % m.result())
	if not gave:
		return
	m.kett.physiology.concussion = 600.0
	await physics_frames(5)
	check(m.kett_out_cold(), "out cold")
	# G over him.
	var chest := m.kett.parts.get(&"chest") as Node3D
	_put(_ground(chest.global_position + Vector3(1.2, 0.0, 0.0)), chest.global_position)
	await physics_frames(2)
	check(p.wounds._given_up_in_reach() == null, "not one G binds")
	check(p.wounds._given_up_in_reach(false) == m.kett, "but he's there")
	Input.action_press(&"shout")
	await physics_frames(2)
	Input.action_release(&"shout")
	await physics_frames(2)
	check(_shown_has("Kett's out cold: you can't bind him like that. E: take him up and carry him."), "G says so (%s)" % [shown.slice(-2)])
	check(not _shown_has("Hands where I can see"), "not a shout at nobody")
	# Joe's answer taken (a nod): the take's line is the out-cold one, and again on an empty screen.
	m._answered("nod")
	var take := await wait_until(func() -> bool: return _shown_has("Take him up (E) and carry him to their horses"), 60 * 12)
	check(take, "what to do said (%s; %s)" % [m.state, shown.slice(-3)])
	p.wounds.clear_lines()
	var n := shown.filter(func(x: String) -> bool: return x.contains("Take him up (E)")).size()
	var again := await wait_until(func() -> bool: return shown.filter(func(x: String) -> bool: return x.contains("Take him up (E)")).size() > n, int(60 * (float(m.data.get("quiet_s", 6.0)) * 0.25 + 3.0)))
	check(again, "and again on an empty screen")
	# Taken up: he's taken, and the walk down's way said.
	check(p.carry.take(m.kett), "on your shoulder (%s)" % [p.carry.report()])
	check(m.kett_taken(p), "taken")
	var down := await wait_until(func() -> bool: return m.state == &"horses", 60 * 10)
	check(down, "the walk to the horses (%s)" % m.state)
	check(_shown_has("Carry Kett down"), "carried: said so (%s)" % [shown.slice(-3)])
	p.wounds.clear_lines()
	var more := await wait_until(func() -> bool: return _shown_has("east of the shack"), int(60 * (float(m.data.horses.quiet_s) * 0.25 + 3.0)))
	check(more, "the way keeps coming")
	# At the horses, he rides tied.
	m.joe.physiology.concussion = 0.0
	var at := m.horses_near(p.global_position)
	_put(_ground(at + (p.global_position - at).normalized() * 1.5))
	var rode := await wait_until(func() -> bool: return m.state == &"ride", 60 * 8)
	check(rode, "the ride (%s)" % m.state)
	if rode:
		check(m.kett_brain.arrested_by == p, "tied on his horse for it")


func test_kett_dying_in_the_cabin_is_named() -> void:
	var m := await _cabin({"kett": NoJusticeHideout.DOWN_OUTSIDE})
	if m == null:
		return
	m.kett.physiology._die(&"blood_loss")
	var said_it := await wait_until(func() -> bool: return _shown_has("Kett's dead. He bled out."), 60 * 4)
	check(said_it, "named, with how (%s)" % [shown.slice(-3)])
	check(not _shown_has("The red shirt's dead."), "not 'the red shirt' once more")


## 8: the ride's card says where Joe is; down, he's on the doctor's cot in town and the end says so.
func test_the_ride_card_says_where_joe_is() -> void:
	var m := await _cabin()
	if m == null:
		return
	check_eq(m.joe_rides(), "", "up: rides")
	check_eq(m.ride_card("You ride back to Salt Creek, Joe behind you. %d minutes.", false), "You ride back to Salt Creek, Joe behind you. %d minutes.", "as written")
	m.joe.physiology.concussion = 600.0
	m.joe.go_limp()
	await physics_frames(3)
	check_eq(m.joe_rides(), "down", "out cold: down")
	var card := m.ride_card("You ride back to Salt Creek, Joe behind you. %d minutes.", false)
	check(card.contains("across his saddle, out cold") and card.contains("doctor's"), "said where he is (%s)" % card)
	check(m.ride_card("x", true).contains("Kett tied on his horse and Joe across his saddle"), "the arrest's too")
	check(m._joe_to_doctor(), "laid at the doctor's")
	var bs: Dictionary = m.street.get(&"buildings")
	await physics_frames(10)
	var chest := m.joe.parts.get(&"chest") as Node3D
	check(NoJusticeHideout._flat(chest.global_position, (bs.get("doctor") as Node3D).global_position) < 20.0, "in the doctor's (%s)" % chest.global_position)
	m.joe.physiology.spared = false
	m.joe.physiology._die(&"heart")
	check_eq(m.joe_rides(), "dead", "dead")
	check(m.ride_card("x", false).contains("Joe lies dead at the hideout"), "said")


## 6: Joe in the shack's doorway with you inside: he steps out and aside of it.
func test_joe_steps_out_of_the_doorway() -> void:
	var m := await _cabin()
	if m == null:
		return
	for i in 14:
		if m.door_open():
			break
		var door := Vector3(m.shack.door_rect.get_center().x, 0.9, 0.0)
		m._on_kick({"move": &"kick", "what": &"wall", "speed": _player().shove.tuning.kick_speed, "mass": 28.0,
				"at": m.shack.global_transform * door, "result": &"held"})
	check(m.door_open(), "the door's in")
	var p := _player()
	m._let_joe_go()
	m.joe_brain.process_mode = Node.PROCESS_MODE_DISABLED  # (his own give-way off: the playtest's Joe stood)
	var dw := m.hideout._shack_door(0.1)
	m.joe.global_position = _ground(dw) + Vector3.UP * (m.shack.floor_top * 0.5)
	_put(m.hideout._shack_door(-1.2) + Vector3.UP * m.shack.floor_top, dw)
	await physics_frames(2)
	check(m._in_doorway(m.joe.global_position), "Joe in the doorway")
	check(m.hideout.in_shack(p.global_position) or m._in_doorway(p.global_position), "you inside")
	m.state = &"horses"
	m.process_mode = Node.PROCESS_MODE_DISABLED  # (the step driven here)
	var dt := 1.0 / 60.0
	var out := false
	for i in 60 * 8:
		m.joe_clear_doorway(p, dt)
		await physics_frames(1)
		if not m._in_doorway(m.joe.global_position) and m._joe_clearing <= 0.0:
			out = true
			break
	check(out, "he's out of it (%s)" % m.joe.global_position)
