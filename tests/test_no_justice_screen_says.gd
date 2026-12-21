extends TestCase
## The blind playtest's "Does the screen tell the truth?" (#2011, docs/playtests/2026-12-16-no-justice-screen-truth.md):
## going down said and the hit lines held; Kett's bluff only with a gun; Kett's killer by who wounded him; the bind's
## Joe and Kett lines true, the way to the horses said again; a kick at an open door not "The door gives." again,
## F only when the boot meets the door; a man who gave up dying said; the smaller lines.

var holder: Node
var valley: ValleyWorld
var shown: Array = []
var said: Array = []  # [speaker id, text]


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


func _count(part: String) -> int:
	return shown.filter(func(x: String) -> bool: return x.contains(part)).size()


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


func _cabin() -> NoJusticeCabin:
	await _valley()
	var m := Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25}) as NoJusticeCabin
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


func _kick_door(m: NoJusticeCabin) -> void:
	var door := Vector3(m.shack.door_rect.get_center().x, 0.9, 0.0)
	m._on_kick({"move": &"kick", "what": &"wall", "speed": _player().shove.tuning.kick_speed, "mass": 28.0,
			"at": m.shack.global_transform * door, "result": &"held"})


## 1: two balls in one moment are one line, held over talk; going under is said and talk isn't shown while you're
## out; the belt running low is said before it's empty.
func test_going_down_is_said_and_the_hit_held() -> void:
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
	w._say_hit("Hit in the pelvis. You're gut-shot.")
	await physics_frames(10)
	w._say_hit("Hit in the pelvis.")
	await physics_frames(2)
	var hits := (w._lines as Array).filter(func(l: Array) -> bool: return String(l[0]).begins_with("Hit in the pelvis"))
	check_eq(hits.size(), 1, "one line for two balls together (%s)" % [w._message.text])
	check(w._message.text.contains("Again: in the pelvis."), "the second joined to it (%s)" % w._message.text)
	# Talk round you doesn't push it off before it's read.
	var man := Node3D.new()
	street.add_child(man)
	for i in 4:
		Events.spoke.emit(man, "Harlan! Get down %d." % i)
		await physics_frames(20)
	check(w._message.text.contains("Again: in the pelvis."), "held over talk, %.1f s on (%s)" % [80.0 / 60.0, w._message.text])
	# Out cold: said, and talk not shown.
	w.physiology.concussion = 600.0
	await physics_frames(10)
	check(not w.physiology.is_conscious(), "out")
	check(_shown_has(PlayerWounds.BLACKED_OUT), "going under said (%s)" % [shown.slice(-3)])
	Events.spoke.emit(man, "You are hit. Stay low.")
	await physics_frames(2)
	check(not w._message.text.contains("Stay low"), "nothing heard while you're out (%s)" % w._message.text)
	# Come round: the gun's not complained of under the doctor's lines.
	await wait_until(func() -> bool: return w._woke_t > -INF, 60 * 8)
	w.physiology.concussion = 0.0
	await physics_frames(2)
	check(w._throb_t - w._woke_t < PlayerWounds.WOKE_QUIET_S, "just come round: the gun's quiet")
	# The belt.
	var rev := p.revolver()
	rev.needs_captured_mouse = false
	p.select_weapon(rev)
	await physics_frames(5)
	rev.state.belt = 8
	await physics_frames(3)
	rev.state.belt = 7
	await physics_frames(3)
	check(not _shown_has("left on your belt"), "7 isn't low")
	rev.state.belt = 6
	await physics_frames(3)
	check(_shown_has("6 cartridges left on your belt."), "low: said (%s)" % [shown.slice(-3)])
	rev.state.belt = 5
	await physics_frames(3)
	check_eq(_count("left on your belt"), 1, "once going under")
	rev.state.belt = 0
	await physics_frames(3)
	check(_shown_has("last off your belt"), "the last said (%s)" % [shown.slice(-3)])
	street.queue_free()
	await physics_frames(2)


## 2, 3, 5: in the cabin. Kett's bluff only with a gun; his killer by who wounded him, not who last touched him; a
## kick at the door once it's given says it's open, once, and "The door gives." isn't said again; F only when the
## boot would meet the door.
func test_the_cabin_says_true() -> void:
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	check(m.kett.held_gun == null, "Kett's unarmed")
	check_eq(m.line_beat(m.kett, "barred"), "barred_unarmed", "so his barred lines are the unarmed ones")
	check_eq(m.line_beat(m.joe, "barred"), "barred", "(only Kett's)")
	# The killer: your ball in him, Joe's push after.
	m.kett.set_meta(&"wounded_by", p)
	m.kett.set_meta(&"last_hit_by", m.joe)
	check(NoJusticeHideout.wounded_by(m.kett) == p, "who wounded him, not who pushed him")
	check(m.killer() == p, "the cabin's killer")
	check(m.hideout.kett_killer == p, "kept for the card")
	m.ending = NoJusticeCabin.OUTSIDE
	check(m._ending_entry() == (m.data.endings as Dictionary).get("outside_yours"), "the card and Joe's lines are yours")
	m.ending = ""
	# F only on the door itself.
	var door := m.hideout._shack_door(0.7)
	door.y = NoJusticeHideout._ground(door.x, door.z)
	var centre := m.shack.global_transform * Vector3(m.shack.door_rect.get_center().x, 0.6, 0.0)
	_put(door, centre)
	var look := centre - p.camera.global_position
	p.camera.rotation.x = atan2(look.y, Vector2(look.x, look.z).length())
	await physics_frames(3)
	check(m.kick_lands_on_door(p), "square on the door: the boot meets it (%s)" % [p.shove.kick_would_hit()])
	# The door in: a kick at the doorway then.
	for i in 14:
		if m.door_open():
			break
		_kick_door(m)
	check(m.door_open(), "the door's in (%s)" % m.result())
	var gives := _count("The door gives.")
	for i in 3:
		_kick_door(m)
		await physics_frames(2)
	check_eq(_count("The door gives."), gives, "not said again once it's open")
	check_eq(_count("The door's open. Go in."), 1, "it's open: said, once (%s)" % [shown.slice(-4)])


## 4: Kett bound before Joe asks: what's said of Joe is where he is by you (coming only once he's closer), and of
## Kett whether he follows; on the walk down the way's said again, and at once when you go the wrong way; the
## gang's horses aren't RideThere's while the walk's on.
func test_the_bind_and_the_walk_say_true() -> void:
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	for i in 14:
		if m.door_open():
			break
		_kick_door(m)
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up (%s)" % m.result())
	if not gave:
		return
	var far := m.hideout._shack_door(40.0)
	far.y = NoJusticeHideout._ground(far.x, far.z)
	m.joe.global_position = far
	m.joe_brain.process_mode = Node.PROCESS_MODE_DISABLED  # (he stays: the playtest's Joe at the shack)
	m.kett_brain.arrested_by = p
	m.kett_brain.follow = true
	m._joe_was_m = INF
	var first := m.bound_line(p, "bound")
	check(first.begins_with("Kett's bound. Joe's ") and first.contains(" m off, "), "Joe where he is (%s)" % first)
	check(first.contains("Kett follows you"), "Kett following (%s)" % first)
	check(not m.bound_line(p, "").contains("on his way"), "Joe stood still: not coming")
	m.joe.global_position = far.lerp(p.global_position, 0.3)
	check(m.bound_line(p, "").contains("Joe's on his way"), "closer since: coming")
	m.kett_brain.follow = false
	m.joe.global_position = p.global_position + Vector3(2.0, 0.0, 0.0)
	var here := m.bound_line(p, "")
	check(here.contains("Joe's here.") and here.contains("Kett waits, bound."), "by you, and Kett told to wait (%s)" % here)
	# The walk down: the gang's horses the act's, the way said again going wrong.
	m.joe_brain.process_mode = Node.PROCESS_MODE_INHERIT
	m._to_horses()
	check_eq(m.state, &"horses", "the walk down (%s)" % m.result())
	check(m.hideout.horses.all(func(h: Node3D) -> bool: return not is_instance_valid(h) or h.has_meta(&"not_to_ride")), "the gang's horses aren't for RideThere now")
	check(_shown_has("Walk Kett down") or _shown_has("Carry Kett down"), "the way said (%s)" % [shown.slice(-3)])
	var at := m.horses_near(p.global_position)
	var away := p.global_position + (p.global_position - at).normalized() * 30.0
	away.y = NoJusticeHideout._ground(away.x, away.z)
	_put(away)
	var strayed := await wait_until(func() -> bool: return _shown_has("Wrong way."), 60 * 2)
	check(strayed, "going the wrong way: said at once (%s)" % [shown.slice(-3)])
	check(_shown_has("behind you") or _shown_has("to your") or _shown_has("ahead of you"), "with which way")
	# An empty screen: said again.
	p.wounds.clear_lines()
	var n := _count("east of the shack")
	var again := await wait_until(func() -> bool: return _count("east of the shack") > n, int(60 * (float(m.data.horses.quiet_s) * m._pace() + 3.0)))
	check(again, "said again on an empty screen (%s)" % [shown.slice(-3)])
	m.gang_horses_ours(false)
	check(m.hideout.horses.all(func(h: Node3D) -> bool: return not is_instance_valid(h) or not h.has_meta(&"not_to_ride")), "theirs again after")


## 6, 7: at the hideout. A man who gave up bleeding out is said once while he lives; one still in it who bled out
## said dead; a mate's ball cussed only close; the choice names its keys.
func test_the_hideout_says_true() -> void:
	var m := await _hideout()
	if m == null:
		return
	var p := _player()
	check(String(m._prompts().get("choose", "")).contains("C to crouch"), "the choice names its keys")
	check(String(m._prompts().get("standoff", "")).contains("right mouse aims") and String(m._prompts().get("hold", "")).contains("(T)"), "so does the stand-off's (#1887)")
	var g0: Dictionary = m.crew[0]
	var g1: Dictionary = m.crew[1]
	(g1.brain as OutlawBrain).mood = OutlawBrain.Mood.FIGHTING  # (holds the fight open)
	m.alarm_t = m.t
	m.kett_state = NoJusticeHideout.HOLED_UP
	m._go(&"fight")
	var man := g0.man as HumanBody
	_put(man.global_position + Vector3(4.0, 0.0, 0.0))
	g0["quit"] = true
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.SURRENDERED
	man.physiology._add_bleed(&"femoral_artery_r", &"thigh_r", 100.0, &"artery")
	check(NoJusticeHideout.dies_within(man, 60.0), "he'd be dead within the minute")
	var name := String(g0.name)
	var told := await wait_until(func() -> bool: return _shown_has("%s's bleeding bad. He gave up" % name), 60 * 8)
	check(told, "said (%s)" % [shown.slice(-3)])
	check(man.physiology.alive, "while he lives")
	var n := _count("bleeding bad. He gave up")
	await physics_frames(60 * 6)
	check_eq(_count("bleeding bad. He gave up"), n, "once")
	# One still in it who bled out, near you.
	_put((g1.man as HumanBody).global_position + Vector3(4.0, 0.0, 0.0))
	m._bled_died(g1, &"blood_loss")
	check(_shown_has("%s's dead. He bled out." % String(g1.name)), "his death said (%s)" % [shown.slice(-3)])
	# A mate's ball 2 m off isn't cussed; one 0.5 m off is.
	var b1 := g1.brain as OutlawBrain
	b1.mood = OutlawBrain.Mood.FIGHTING
	said.clear()
	b1._on_near_miss(b1.body, g0.man, 2.0, b1.body.global_position, 300.0, false)
	await physics_frames(2)
	check(not said.any(func(s: Array) -> bool: return String(s[1]).contains("Mind where") or String(s[1]).contains("Watch where")), "a miss 2 m off: nothing (%s)" % [said])
	b1._on_near_miss(b1.body, g0.man, 0.5, b1.body.global_position, 300.0, false)
	await physics_frames(2)
	check(said.any(func(s: Array) -> bool: return String(s[1]).contains("Mind where") or String(s[1]).contains("Watch where")) or not b1.can_say(), "0.5 m off: cussed (%s)" % [said])
	check(p != null, "(you)")
