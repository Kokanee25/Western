extends TestCase
## Kett's faults from #1975's playtest (#1980, docs/playtests/2026-12-15-no-justice-fight-leftovers.md):
## E took him up through the barred shack's siding; he died three times and nothing was said; tending him
## showed nothing on the screen; the doctor said "right in a day" and then "you can only drag yourself";
## Joe's "Bound up" and "Joe's down" took turns every 12 s.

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
	StoryState.clear()
	Input.action_release(&"interact")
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


func _put(at: Vector3) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO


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


## Down and out cold where he is, his right femoral cut (8 ml/s).
func _kett_down_bleeding(kett: HumanBody) -> void:
	var ph := kett.physiology
	ph._add_bleed(&"femoral_artery_r", &"thigh_r", 8.0, &"artery")
	ph.concussion = 600.0
	kett.go_limp()
	await physics_frames(30)


## Beside his thigh, 0.9 m off it on the side away from `from`'s.
func _by_thigh(kett: HumanBody, away_from: Vector3) -> void:
	var thigh := (kett.parts.get(&"thigh_r") as Node3D).global_position
	var away := thigh - away_from
	away.y = 0.0
	var at := thigh + away.normalized() * 0.9
	at.y = NoJusticeHideout._ground(at.x, at.z)
	_put(at)
	await physics_frames(2)


## Fault 1: Kett lying inside the barred shack against its front wall, you outside facing the siding a
## metre off him: E isn't his (no take, no hands on his wound); inside by him, it is.
func test_e_doesnt_reach_kett_through_the_shack_wall() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25, "no_next": true}) as NoJusticeCabin
	check(m != null and not m.done, "it starts")
	if m == null:
		return
	await physics_frames(5)
	check_eq(m.state, &"barred", "barred in")
	var h := m.hideout
	var out := h._shack_door(1.0) - h._shack_door(0.0)
	out.y = 0.0
	out = out.normalized()
	var side := Vector3.UP.cross(out).normalized()
	var inside := h._shack_door(-0.45) + side * 1.3
	check(h.in_shack(inside), "his spot's in the shack")
	m.kett.global_position = inside + Vector3.UP * 0.3
	m.kett.rotation.y = HumanBody.yaw_toward(inside, inside + side)
	await _kett_down_bleeding(m.kett)
	var lies := PlayerCarry.collar(m.kett)
	check(h.in_shack(lies), "lying in the shack (%s)" % lies)
	var p := _player()
	var outside := h._shack_door(0.55) + side * 1.3
	outside.y = NoJusticeHideout._ground(outside.x, outside.z)
	_put(outside)
	p.rotation.y = HumanBody.yaw_toward(outside, lies)
	await physics_frames(3)
	check(not h.in_shack(p.global_position), "you're outside")
	check(NoJusticeCabin._flat(p.global_position, lies) < p.tuning.carry_reach, "within the carry's reach of him (%.2f m)" % NoJusticeCabin._flat(p.global_position, lies))
	check(not PlayerCarry.reach_clear(p, m.kett), "the siding's between")
	check(p.carry.man_here() == null, "E won't take him through the wall")
	check(not m.claims_use(p), "nor is it your hands on his wound")
	Input.action_press(&"interact")
	await physics_frames(60 * 2)
	Input.action_release(&"interact")
	await physics_frames(3)
	check(not p.carry.carrying(), "held and let go: not taken")
	check(not _shown_has("Pressing on his wound"), "no hands on him through the wall (%s)" % [shown.slice(-3)])
	# Inside by him (the door broken in): his.
	var by := h._shack_door(-1.3) + side * 1.3
	check(h.in_shack(by), "your spot inside's in the shack")
	by.y = PlayerCarry.collar(m.kett).y - 0.2
	_put(by)
	p.rotation.y = HumanBody.yaw_toward(by, PlayerCarry.collar(m.kett))
	await physics_frames(3)
	check(PlayerCarry.reach_clear(p, m.kett), "inside: nothing between")


## Fault 2: Kett bleeds out in the fight: said at once, with how; and with nobody fighting you any more
## (one man who'd lost you standing calm with his gun), the fight ends and the act goes on to "outside".
func test_kett_dying_in_the_fight_is_said_and_it_ends_outside() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "arrive": true}) as NoJusticeHideout
	check(m != null and not m.done, "it starts")
	if m == null:
		return
	await physics_frames(10)
	for g: Dictionary in m.crew:
		(g.brain as Node).process_mode = Node.PROCESS_MODE_DISABLED
		(g.brain as OutlawBrain).mood = OutlawBrain.Mood.SURRENDERED
	var g0: Dictionary = m.crew[0]
	if (g0.man as HumanBody).held_gun == null:
		(g0.man as HumanBody).draw_gun()
		await physics_frames(2)
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.CALM
	m.alarm_t = m.t
	m.kett_state = "running"
	m._go(&"fight")
	await physics_frames(3)
	check(m.still_up_in_it(g0), "Dutch stands calm and armed: still up in it")
	m.kett.physiology.concussion = 600.0
	m.kett.go_limp()
	m.kett.physiology._die(&"blood_loss")
	await physics_frames(5)
	check_eq(m.kett_state, NoJusticeHideout.DEAD_OUTSIDE, "dead outside")
	check(_shown_has("The red shirt's dead. He bled out."), "said at once (%s)" % [shown.slice(-3)])
	var over := await wait_until(func() -> bool: return m.done, 60 * 20)
	check(over, "with Kett dead, a man who isn't fighting you doesn't hold the end (%s)" % m.state)
	var ended := await wait_until(func() -> bool: return StoryState.get_fact("nojustice.ending", "") != "", 60 * 10)
	check(ended and StoryState.get_fact("nojustice.ending", "") == "outside", "the ending: outside (%s)" % StoryState.get_fact("nojustice.ending", ""))
	await physics_frames(5)
	check(_shown_has("It's over. The red shirt's dead."), "and said (%s)" % [shown.slice(-3)])
	if m.next_act != null and is_instance_valid(m.next_act):
		m.next_act.reset()
	# A man still fighting holds it, Kett dead or not.
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.FIGHTING
	check(m._holds_the_end(g0), "fighting: holds it")
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.CALM
	m.kett_state = NoJusticeHideout.HOLED_UP
	check(m._holds_the_end(g0), "Kett alive: the calm armed man still holds it (#1975)")


## Smothered in the shack: said, with how.
func test_kett_dead_in_the_shack_is_said() -> void:
	var m := await _hideout()
	if m == null:
		return
	m.alarm_t = m.t
	m.kett_state = NoJusticeHideout.HOLED_UP
	m._go(&"fight")
	m.kett.physiology._die(&"suffocation")
	await physics_frames(5)
	check(_shown_has("The red shirt's dead. He choked on his own blood."), "said (%s)" % [shown.slice(-3)])


## Fault 3 in the fight: E held by his thigh says it's pressing, then that it's bound; a bleed inside him
## with nothing outside to press says your hands can't stop it.
func test_tending_kett_in_the_fight_is_said() -> void:
	var m := await _hideout()
	if m == null:
		return
	var g0: Dictionary = m.crew[0]
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.FIGHTING  # (holds the fight open)
	m.alarm_t = m.t
	m.kett_state = "running"
	m._go(&"fight")
	var kat := m._shack_door(6.0) + m.shack.global_basis.x * 3.0
	kat.y = NoJusticeHideout._ground(kat.x, kat.z) + 0.3
	m.kett.global_position = kat
	await _kett_down_bleeding(m.kett)
	await _by_thigh(m.kett, m.kett.global_position)
	var p := _player()
	check(m.claims_use(p), "E by his thigh is your hands on it")
	var r0 := m.kett.physiology.total_bleed_rate()
	Input.action_press(&"interact")
	await wait_until(func() -> bool: return _shown_has("Pressing on his wound"), 60)
	check(_shown_has("Pressing on his wound..."), "pressing, said (%s)" % [shown.slice(-3)])
	var bound := await wait_until(func() -> bool: return m.kett_tended > 0, 60 * 8)
	Input.action_release(&"interact")
	check(bound, "held: bound (%.2f ml/s, state %s)" % [m.kett.physiology.total_bleed_rate(), m.state])
	# (#2083: "stopped" only when it has.)
	var runs := WoundAid.outside_rate(m.kett.physiology) > WoundAid.STOPPED_MLS
	check(_shown_has("Bound up, but it's still bleeding." if runs else "Bound up. The bleeding's stopped."), "said true to it (%.2f ml/s: %s)" % [WoundAid.outside_rate(m.kett.physiology), shown.slice(-3)])
	check(m.kett.physiology.total_bleed_rate() < r0 * 0.5, "and it's held back (%.2f -> %.2f ml/s)" % [r0, m.kett.physiology.total_bleed_rate()])
	check(not p.carry.carrying(), "the hold didn't take him up")
	await physics_frames(3)
	m.kett.physiology._add_bleed(&"spleen_test", &"abdomen", 2.0, &"internal")
	shown.clear()
	Input.action_press(&"interact")
	await wait_until(func() -> bool: return _shown_has("bleeding inside"), 60 * 2)
	Input.action_release(&"interact")
	check(_shown_has("He's bleeding inside. Your hands can't stop it."), "inside: said (%s; state %s, alive %s, inside %.2f ml/s, wound %s, by %s, tendable %s)" % [
			shown.slice(-3), m.state, m.kett.physiology.alive, m.kett_hands.inside_rate(), m.kett_hands.wound(),
			m.kett_hands.by_him(p, 2.0), m._kett_tendable()])


## Fault 3 before the door, in the cabin's act: down and bleeding outside the shack, tended and said.
func test_tending_kett_before_the_ending_is_said() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25, "no_next": true}) as NoJusticeCabin
	check(m != null and not m.done, "it starts")
	if m == null:
		return
	await physics_frames(5)
	var kat := m.hideout._shack_door(6.0) + m.shack.global_basis.x * 3.0
	kat.y = NoJusticeHideout._ground(kat.x, kat.z) + 0.3
	m.kett.global_position = kat
	await _kett_down_bleeding(m.kett)
	await _by_thigh(m.kett, m.kett.global_position)
	check(m.ending == "" and m.state == &"barred", "before it's ended (%s)" % m.state)
	Input.action_press(&"interact")
	var bound := await wait_until(func() -> bool: return m.kett_aided, 60 * 8)
	Input.action_release(&"interact")
	check(bound, "bound (%s)" % m.state)
	check(_shown_has("Pressing on his wound...") and _shown_has("Bound up."), "said (%s)" % [shown.slice(-4)])


## Fault 4: a cut cord: the doctor says you can't feel your legs and when they come back, not plain
## "right in a day".
func test_the_doctor_says_the_legs() -> void:
	await _valley()
	var w := _player().wounds
	var ph := w.physiology
	ph.broken[&"thoracic_spine"] = true
	ph.cut[&"cord_thoracic"] = true
	var said := w._worst_for_doctor()
	check(said.contains("can't feel your legs"), "the back and the legs (%s)" % said)
	check(w.doctor_says().contains("feel your legs again in 12 hours"), "and when (%s)" % w.doctor_says())
	ph.cut.erase(&"cord_thoracic")
	check(w._worst_for_doctor().begins_with("Your back's broken. The doctor's"), "a broken back alone")
	# (#2057: a broken back isn't small: no "right in a day" for it.)
	check_eq(w.doctor_says(), PlayerWounds.DOCTOR_BAD, "not right in a day")
	ph.broken.erase(&"thoracic_spine")
	ph.broken[&"humerus_r"] = true  # (#1980's playtest: "right in a day", then "You can't hold the gun")
	check(w.doctor_says().contains("hold a gun in that hand again in 12 hours"), "a broken arm: the gun (%s)" % w.doctor_says())
	ph.broken.erase(&"humerus_r")


## Fault 5: Joe bound and still down: "Joe's down" isn't said again (it took turns with "Bound up" every
## 12 s); a new wound on him, it is. The act's own tick is held off (it'd call the step too).
func test_joe_bound_down_isnt_told_again() -> void:
	var m := await _hideout()
	if m == null:
		return
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.state = &"fight"
	var p := _player()
	var joe := m.joe
	var dt := 1.0 / 60.0
	joe.physiology._add_bleed(&"chest_cut", &"chest", 0.8, &"vein")
	joe.physiology.cut[&"cord_lumbar"] = true  # (his legs gone: bound, he still can't stand)
	joe.go_limp()
	await physics_frames(5)
	var at := (joe.parts.get(m.joe_wound()) as Node3D).global_position
	_put(Vector3(at.x + 0.8, joe.global_position.y, at.z))
	await physics_frames(2)
	for i in 60 * 4:
		m.t += dt
		m._joe_aid_step(p, dt)
	check(_shown_has("Joe's down"), "down: said (%s)" % [shown.slice(-2)])
	Input.action_press(&"interact")
	for i in 60 * 7:
		m.t += dt
		m._joe_aid_step(p, dt)
		if m.joe_tended > 0:
			break
	Input.action_release(&"interact")
	m._joe_aid_step(p, dt)
	check_eq(m.joe_tended, 1, "bound")
	check(not joe.physiology.can_stand(), "and he can't stand")
	var runs := WoundAid.outside_rate(joe.physiology) > WoundAid.STOPPED_MLS
	check(_shown_has("Bound up, but he's still bleeding." if runs else "Bound up. He can't stand yet"), "said true to it (%.2f ml/s: %s)" % [WoundAid.outside_rate(joe.physiology), shown.slice(-2)])
	shown.clear()
	for i in 60 * 40:
		m.t += dt
		m._joe_aid_step(p, dt)
	check(not _shown_has("Joe's down"), "bound and down 40 s: not told again (%s)" % [shown])
	joe.physiology._add_bleed(&"arm_cut", &"upperarm_l", 0.8, &"vein")
	for i in 60 * 13:
		m.t += dt
		m._joe_aid_step(p, dt)
	check(_shown_has("Joe's down"), "a new wound: told again (%s)" % [shown])
