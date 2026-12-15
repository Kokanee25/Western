extends TestCase
## No Justice's fight leftovers (#1975, docs/playtests/2026-12-15-no-justice-loose-ends.md): "It's quiet out
## here" came with three outlaws standing armed 63-72 m off (they'd lost you for good and stood down to
## CALM, guns on them): now a man up on his feet and not out holds it; at the horses with Kett behind you
## on his feet, the screen says the ride waits for him; a key's hint goes to `shown` once a showing (the
## door's went ~100 times in 2 s); the doctor names the broken back after the lung.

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


## The playtest's game A: the others out, Kett barred in, no shot in `quiet_s`, and one man who's lost
## you standing calm at his post with his gun on him. The act's own tick runs the fight (its brains held
## still, his mood set as `OutlawBrain` leaves it on "lost you for good"): not over while he stands; over
## once he's given up.
func test_a_man_who_lost_you_still_armed_holds_the_quiet() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "no_next": true, "arrive": true}) as NoJusticeHideout
	check(m != null and not m.done, "it starts")
	if m == null:
		return
	await physics_frames(10)
	for g: Dictionary in m.crew:
		(g.brain as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var g0: Dictionary = m.crew[0]
	var man := g0.man as HumanBody
	if man.held_gun == null:
		man.draw_gun()
		await physics_frames(2)
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.CALM
	for g: Dictionary in m.crew.slice(1):
		(g.man as HumanBody).physiology.concussion = 600.0
		(g.man as HumanBody).go_limp()
	m.kett_state = NoJusticeHideout.HOLED_UP
	m.alarm_t = m.t
	m._go(&"fight")
	await physics_frames(3)
	check(not m.is_out(g0) and m.still_up_in_it(g0), "calm, up, his gun on him: still in it")
	check_eq(m.crew_out(), m.crew.size() - 1, "the rest out")
	var quiet_for := (float(m.data.get("quiet_s", 20.0)) * m._pace() + float(m.data.get("end_after_s", 4.0))) * 60.0
	for i in int(quiet_for * 1.5):
		await physics_frames(1)
		if m.state != &"fight":
			break
	check_eq(m.state, &"fight", "past quiet_s with him standing armed: not over (%.1f s)" % (m.t - m.alarm_t))
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.SURRENDERED
	var over := await wait_until(func() -> bool: return m.state != &"fight", int(quiet_for * 1.5))
	check(over, "given up: over (%s)" % m.state)
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.FIGHTING
	var was := man.global_position
	man.global_position = m.centre + Vector3(0.0, 0.0, float(m.data.get("left_m", 260.0)) + 50.0)
	check(not m.still_up_in_it(g0), "fighting, but gone past left_m: lets it go quiet")
	man.global_position = was
	man.go_limp()
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.CALM
	check(not m.still_up_in_it(g0), "down off his feet, not shooting: lets it go quiet")


## The ride's card waits for Kett on his feet behind you (kett_m), and now the screen says so; up with
## you, the card.
func test_at_the_horses_kett_behind_is_said() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25, "no_next": true}) as NoJusticeCabin
	check(m != null and not m.done, "it starts")
	if m == null:
		return
	m.ending = NoJusticeCabin.ARREST
	m.state = &"horses"
	var h := m.horses_near(m.shack.global_position)
	var dir := h - m.shack.global_position
	dir.y = 0.0
	dir = dir.normalized()
	var by := h - dir * 2.0
	by.y = NoJusticeHideout._ground(by.x, by.z)
	var back := h - dir * 14.0
	back.y = NoJusticeHideout._ground(back.x, back.z)
	m.kett.global_position = back + Vector3.UP * 0.2
	_put(by)
	await physics_frames(20)
	check_eq(m.state, &"horses", "Kett 12 m back: no card")
	check(m.kett.physiology.can_stand() and not m.joe_may_come(), "he's on his feet, and it isn't Joe it waits for")
	check(_shown_has("Kett's still back there"), "said (%s)" % [shown.slice(-3)])
	m.kett.global_position = by - dir * 1.0 + Vector3.UP * 0.2
	var rode := await wait_until(func() -> bool: return m.state in [&"ride", &"jail"], 60 * 3)
	check(rode, "up with you: the ride's card (%s)" % m.state)


## A hint renewed each tick (the door's) goes to `shown` once while it's up; gone and shown again, once more.
func test_a_hint_is_said_once_a_showing() -> void:
	await _valley()
	var w := _player().wounds
	w.clear_lines()
	shown.clear()
	for i in 120:
		w.hint("Closer, right up to it: then F to kick the door.", 1.0)
		await physics_frames(1)
	check_eq(shown.size(), 1, "once over 2 s of asking (%d)" % shown.size())
	w.clear_lines()
	w.hint("Closer, right up to it: then F to kick the door.", 1.0)
	check_eq(shown.size(), 2, "shown again after it went: said again")


## The doctor: the worst first, then what else was serious, in one line (the playtest: the lung said,
## the broken back on the retry card not).
func test_the_doctor_says_the_back_after_the_lung() -> void:
	await _valley()
	var ph := _player().wounds.physiology
	ph.lung_damage[&"lung_r"] = 0.0
	ph.broken[&"thoracic_spine"] = true
	var said := _player().wounds._worst_for_doctor()
	check(said.begins_with("A ball holed your lung"), "the lung first (%s)" % said)
	check(said.contains("broken back") and not said.contains("\n"), "then the back, one line (%s)" % said)
	ph.lung_damage.clear()
	said = _player().wounds._worst_for_doctor()
	check(said.begins_with("Your back's broken"), "the back alone (%s)" % said)
	ph.broken.erase(&"thoracic_spine")


## The #1975 playtest's game 1: Kett dead outside, the rest given up, one fled armed far off (FLEEING
## past `fled_m`): the fight's over and it's said.
func test_fled_far_and_kett_dead_ends_it() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "no_next": true, "arrive": true}) as NoJusticeHideout
	check(m != null and not m.done, "it starts")
	if m == null:
		return
	await physics_frames(10)
	for g: Dictionary in m.crew:
		(g.brain as Node).process_mode = Node.PROCESS_MODE_DISABLED
		(g.brain as OutlawBrain).mood = OutlawBrain.Mood.SURRENDERED
	var g0: Dictionary = m.crew[0]
	var man := g0.man as HumanBody
	if man.held_gun == null:
		man.draw_gun()
		await physics_frames(2)
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.FLEEING
	man.global_position = m.centre + Vector3(0.0, 0.0, -float(m.data.get("fled_m", 90.0)) - 40.0)
	m.alarm_t = m.t
	m._go(&"fight")
	m.kett.physiology.alive = false
	await physics_frames(3)
	check(m.is_out(g0), "fled far, armed: out")
	var over := await wait_until(func() -> bool: return m.state != &"fight", 60 * 15)
	check(over, "over (%s, kett %s, out %d of %d)" % [m.state, m.kett_state, m.crew_out(), m.crew.size()])
	await physics_frames(5)
	check(_shown_has("quiet"), "said (%s; %s, kett %s, done %s)" % [shown.slice(-3), m.state, m.kett_state, m.done])
