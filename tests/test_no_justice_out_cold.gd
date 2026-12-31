extends TestCase
## #2057 (the #2051 playtest, docs/playtests/2026-12-18-no-justice-screen-truth-3.md): an out-cold Kett said, pressed
## and named; Joe's knife on a man already down; no ride with a body on your shoulder; "Creep in" true to a man
## crouched and gone at the first shot; your own black-outs, hobble and doctor's card true to what hit you; the shack
## door's lines and Joe out of its way; "My leg..." only from a leg.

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
	Input.action_release(&"interact")
	StoryState.clear()
	var p := _player()
	if p:
		p.input_enabled = true
		p.is_crouching = false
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


func _cabin(opts := {}) -> NoJusticeCabin:
	await _valley()
	var o := {"set_up": true, "pace": 0.25}
	o.merge(opts, true)
	var m := Moment.start_named(&"no_justice_cabin", valley, null, o) as NoJusticeCabin
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


## Kett lying outside, given up (you by him).
func _kett_given_up() -> NoJusticeCabin:
	var m := await _cabin({"kett": NoJusticeHideout.DOWN_OUTSIDE})
	if m == null:
		return null
	_put(_ground(m.kett.global_position + Vector3(1.5, 0.0, 0.0)), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up (%s)" % m.result())
	return m if gave else null


## 1 (points 11-13): out cold and bleeding, said as he goes under; by his wound E's two uses said; held, the pressing
## said and the bleed slowed, in the stop (after Joe's answer) as before it.
func test_kett_out_cold_said_and_pressed() -> void:
	var m := await _kett_given_up()
	if m == null:
		return
	m.kett.physiology._add_bleed(&"femoral_artery_r", &"thigh_r", 9.5, &"artery")
	m.kett.physiology.concussion = 600.0
	var told := await wait_until(func() -> bool: return _shown_has("Kett's out cold and bleeding bad"), 60 * 3)
	check(told, "said as he goes under (%s)" % [shown.slice(-3)])
	m._answered("nod")
	await physics_frames(3)
	check_eq(m.state, &"stop", "Joe's answer taken")
	var p := _player()
	var at := m._hands().at()
	_put(_ground(at + Vector3(0.9, 0.0, 0.0)), at)
	await physics_frames(20)
	check(p.wounds.hint_up().contains("hold to press on his wound"), "the key's two uses (%s)" % p.wounds.hint_up())
	var before := m.kett.physiology.total_bleed_rate()
	Input.action_press(&"interact")
	var pressed := await wait_until(func() -> bool: return _shown_has("Pressing on his wound..."), 60 * 2)
	check(pressed, "pressing said after the ending (%s)" % [shown.slice(-3)])
	await physics_frames(30)
	check(m.kett.physiology.total_bleed_rate() < before * 0.5, "and it slows (%.2f -> %.2f ml/s)" % [before, m.kett.physiology.total_bleed_rate()])
	Input.action_release(&"interact")


## 1 (6, 10): the shake with Kett lying outside: not "Go outside"; Joe's knife on a man already out cold goes on to
## his neck, and his death's named.
func test_the_knife_on_a_man_down_and_his_death_named() -> void:
	var m := await _kett_given_up()
	if m == null:
		return
	m.kett.physiology.concussion = 600.0
	m.kett.go_limp()
	await physics_frames(3)
	m._answered("shake")
	await physics_frames(2)
	check(not _said_has("Go outside"), "not 'Go outside' in the open (%s)" % [said.slice(-2)])
	check(_said_has("Walk off a way"), "the open's line (%s)" % [said.slice(-2)])
	var dead := await wait_until(func() -> bool: return not m.kett.physiology.alive, 60 * 130)
	check(dead, "Joe's knife kills him (%d cuts, %s; %s)" % [m.stabs, m.kett.physiology.describe(), _lie(m)])
	check(m.stabs > int((m.data.get("stab", {}) as Dictionary).get("slash_after", 3)), "cut on past the neck (%d cuts)" % m.stabs)
	var named := await wait_until(func() -> bool: return _shown_has("Kett's dead."), 60 * 10)
	check(named, "named (%s)" % [shown.slice(-3)])


## Where Joe stood and how Kett lay, for the knife's failing message (art's, #2313: on CI the knife left him alive
## with no big vessel cut, and here it kills in 25 s; which it is goes by how the limp man lies, and the message
## didn't say).
func _lie(m: NoJusticeCabin) -> String:
	var bleeds: PackedStringArray = []
	for b: Dictionary in m.kett.physiology.bleeds:
		bleeds.append("%s %.1f" % [b.get("source", "?"), float(b.get("rate", 0.0))])
	var chest := m.kett.parts[&"chest"] as Node3D
	var neck := m.kett.parts[&"neck"] as Node3D
	return "Joe %s, Kett's root %s, chest %s facing %s, neck %s; bleeds %s" % [m.joe.global_position, m.kett.global_position,
			chest.global_position, -chest.global_basis.z, neck.global_position, ", ".join(bleeds)]


## 2 (9): a body on your shoulder at the end: "It's over" waits, the ride's card waits and says why; put down, it goes
## on, and in town you carry nothing.
func test_no_ride_with_a_body_on_you() -> void:
	var m := await _cabin({"kett": NoJusticeHideout.DOWN_OUTSIDE})
	if m == null:
		return
	var p := _player()
	m.kett.physiology.concussion = 600.0
	await physics_frames(3)
	_put(_ground(m.kett.global_position + Vector3(0.8, 0.0, 0.0)), m.kett.global_position)
	check(p.carry.take(m.kett), "on your shoulder (%s)" % [p.carry.report()])
	m.kett.physiology._die(&"blood_loss")
	var ended := await wait_until(func() -> bool: return m.ending != "", 60 * 2)
	check(ended, "it ends (%s)" % m.result())
	check(_shown_has("Kett's dead."), "his death said (%s)" % [shown.slice(-3)])
	check(not _shown_has("It's over"), "not 'It's over' with him on you (%s)" % [shown.slice(-3)])
	await physics_frames(60 * 6)
	check(m.state in [&"after", &"closing"], "no ride with him on you (%s)" % m.state)
	check(not m.card_up(), "no card")
	check(_shown_has("He's dead on your shoulder."), "and why (%s)" % [shown.slice(-3)])
	p.carry.drop()
	var over := await wait_until(func() -> bool: return _shown_has("It's over"), 60 * 3)
	check(over, "put down: it's over (%s)" % [shown.slice(-3)])
	var home := await wait_until(func() -> bool: return m.state in [&"home", &"in_town"] or m.done, 60 * 30)
	check(home, "the ride (%s)" % m.state)
	check(not p.carry.carrying(), "nothing on you in town")


## 5 (8, What broke): a kick beside the door isn't "The bar holds"; the burst leaf left part-swung is pushed back as you
## come into the doorway; Joe a step inside the door is in the way.
func test_the_shack_door() -> void:
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	var door := Vector3(m.shack.door_rect.get_center().x, 0.9, 0.0)
	var kick := {"move": &"kick", "what": &"wall", "speed": p.shove.tuning.kick_speed, "mass": 28.0,
			"at": m.shack.global_transform * door, "result": &"held"}
	m._on_kick(kick.duplicate())
	m._on_kick(kick.duplicate())
	check(_shown_has("That's beside the door."), "said where it landed (%s)" % [shown.slice(-2)])
	check(not _shown_has("The bar holds"), "not 'the bar holds'")
	shown.clear()
	var on := kick.duplicate()
	on["door"] = {"stage": &"held", "hold": 0.2}
	m.kicks = 1
	m._on_kick(on)
	check(_shown_has("The bar holds"), "on the leaf it is (%s)" % [shown.slice(-2)])
	for i in 20:
		if m.door_open():
			break
		m._on_kick(kick.duplicate())
	check(m.door_open(), "the door's in")
	var leaf := m.door_leaf() if m._leaf == null else m._leaf
	if leaf != null:
		await physics_frames(60)
		leaf.pose(leaf.max_deg * 0.2)
		leaf.target = leaf.max_deg * 0.2
		_put(m.hideout._shack_door(0.9), m.hideout._shack_door(-1.0))
		var cleared := await wait_until(func() -> bool: return leaf.deg >= leaf.max_deg - 2.0 or m.state != &"barred", 60 * 3)
		check(cleared, "the leaf pushed back (%.0f of %.0f deg, %s)" % [leaf.deg, leaf.max_deg, m.state])
	m.joe.global_position = m.hideout._shack_door(-1.0) + Vector3.UP * m.shack.floor_top
	check(not m._in_doorway(m.joe.global_position), "a step inside isn't the doorway")
	check(m.joe_in_the_way(), "but he's in the way")


## 3 (1): "Creep in" to a man low already isn't "C to crouch"; it's down at the first shot.
func test_creep_in_true_and_gone() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "no_next": true, "arrive": true}) as NoJusticeHideout
	if m == null:
		check(false, "it starts")
		return
	await physics_frames(5)
	for g: Dictionary in m.crew:
		(g.brain as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var p := _player()
	check(m.choose_line(p).contains("C to crouch"), "standing: the key (%s)" % m.choose_line(p))
	p.is_crouching = true
	check(not m.choose_line(p).contains("C to crouch") and m.choose_line(p).contains("eyeline"), "low: not the key, and why it's seen (%s)" % m.choose_line(p))
	m.prompt(m.choose_line(p), 8.0)
	m.prompt(String(m._prompts().get("standoff", "")), 8.0)  # (#1887: the stand-off's, down at the first shot too)
	await physics_frames(2)
	check(p.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains("Walk in beside Joe")), "the stand-off's up")
	check(p.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains("Creep in")), "up")
	m._on_shot(Vector3.ZERO, Vector3.FORWARD, p)
	await physics_frames(2)
	check(not p.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains("Creep in")), "down at the first shot")
	check(not p.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains("Walk in beside Joe")), "and the stand-off's")
	check_eq(m.crew_dead_words("Boyd", &"suffocation", 10.0), "Boyd's dead. He choked on his own blood.", "a death long after his hit named, how")
	check_eq(m.crew_dead_words("Dutch", &"brain", 0.2), "", "one dropped by the ball: seen")
	m.queue_free()


## 4 (2-5): a black-out says why; the pain warns first; the hip's hobble at the break; the doctor's card names only what
## was said, the head too, and no day for a bad wound.
func test_your_wounds_told_true() -> void:
	await _valley()
	var p := _player()
	var w := p.wounds
	var ph := w.physiology
	ph.adrenaline = 0.0
	ph.pain = ph.tuning.pain_faint * 0.9
	await physics_frames(3)
	check(_shown_has(PlayerWounds.PAIN_NEAR_LINE), "near fainting said (%s)" % [shown.slice(-2)])
	w.last_hurt = {"kind": &"ball", "words": "Hit in the shin.", "by": null, "t": w._throb_t - 30.0}
	ph.pain = ph.tuning.pain_faint * 1.5
	ph.wound_pain = ph.pain
	await physics_frames(3)
	check(_shown_has("The pain's too much. You black out."), "the black-out's why (%s)" % [shown.slice(-2)])
	check(w.down_line().begins_with("The pain's too much. The last hit: A ball. Hit in the shin."), "and what put you down (%s)" % w.down_line())
	w.stays_down = true
	ph.pain = 0.0
	ph.wound_pain = 0.0
	await physics_frames(3)
	w.stays_down = false
	shown.clear()
	ph.break_bone(&"pelvis_bone")
	await physics_frames(5)
	check(_shown_has("Your hip's broken: you can only hobble."), "the hip at the break, standing still (%s)" % [shown.slice(-2)])
	ph.broken.erase(&"pelvis_bone")
	# The doctor's card: a heart ball whose line named only the heart.
	w.hit_said = PackedStringArray(["Hit in the chest. It's your heart. You're bleeding inside, bad."])
	w.wounds.append({"hits": [{"id": &"heart", "effect": &"holed"}], "segments": [&"chest"], "lodged": true})
	ph.lung_damage[&"lung_l"] = 0.5
	ph.broken[&"thoracic_spine"] = true
	var worst := w._worst_for_doctor()
	check(worst.begins_with("A ball went into your heart.") and not worst.contains("lung") and not worst.contains("back"), "only the heart (%s)" % worst)
	check(not w.doctor_says().contains("right in a day"), "no day for it (%s)" % w.doctor_says())
	ph.lung_damage.clear()
	ph.broken.erase(&"thoracic_spine")
	w.wounds.clear()
	# The head.
	w.hit_said = PackedStringArray(["Hit in the head. It's in your head. Your skull's broken."])
	w.wounds.append({"hits": [{"id": &"brain", "effect": &"holed"}], "segments": [&"head"], "lodged": true})
	check(w._worst_for_doctor().contains("your head"), "the head on the card (%s)" % w._worst_for_doctor())
	w.wounds.clear()
	w.hit_said = PackedStringArray(["Hit in the forearm. It's bleeding steady."])
	check_eq(w.doctor_says(), PlayerWounds.DOCTOR_DAY, "a small wound: a day")
	w.hit_said.clear()


## 6 (14) and the notebook (7): "My leg..." only from a leg; Kett down outside isn't "barred in the shack".
func test_my_leg_and_the_notebook() -> void:
	var ph := Physiology.new()
	check(not OutlawBrain.leg_hit(ph), "unhurt: no leg")
	ph._add_bleed(&"lung_l", &"chest", 2.0, &"internal")
	check(not OutlawBrain.leg_hit(ph), "the chest: no leg")
	ph._add_bleed(&"femoral_vein_r", &"thigh_r", 2.0, &"vein")
	check(OutlawBrain.leg_hit(ph), "the thigh: his leg")
	check(not (OutlawBrain.LINES[&"down_hurt"] as Array).any(func(l: String) -> bool: return l.contains("leg")), "the other down line has no leg")
	StoryState.set_fact("nojustice.hideout", "fought")
	StoryState.set_fact("nojustice.kett", NoJusticeHideout.DOWN_OUTSIDE)
	var by_id := {}
	for e: Dictionary in Notebook.data().get("entries", []):
		by_id[String(e.get("id", ""))] = e
	check(by_id.has("fought_down") and Missions.holds(by_id.fought_down.needs), "down outside: its entry")
	check(not Missions.holds(by_id.fought.needs), "not the barred one")
	StoryState.set_fact("nojustice.kett", NoJusticeHideout.HOLED_UP)
	check(Missions.holds(by_id.fought.needs) and not Missions.holds(by_id.fought_down.needs), "barred: the barred one")
