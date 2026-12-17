extends TestCase
## No Justice after the arrest playtest (#1953, docs/playtests/2026-12-14-no-justice-arrest.md): Kett
## bound before Joe's asked says so at once, and the screen's never empty long while Joe comes; the
## screen's story lines and a surrender stay up over the barks; G's bind is named and confirmed; the
## shack's door has a landmark and a hint under the crosshair; after the ending Joe doesn't hold the
## ride; a man's own ball never takes his own hat.

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]
var shown: Array = []


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func before_each() -> void:
	StoryState.clear()
	said.clear()
	shown.clear()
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


func _start(opts := {}) -> NoJusticeCabin:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var o := {"set_up": true, "pace": 0.25}
	o.merge(opts, true)
	var m := Moment.start_named(&"no_justice_cabin", valley, null, o) as NoJusticeCabin
	var pl := _player()
	if pl and pl.wounds and not pl.wounds.shown.is_connected(_on_shown):
		pl.wounds.shown.connect(_on_shown)
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


func _in_and_given_up(m: NoJusticeCabin) -> bool:
	var door := Vector3(m.shack.door_rect.get_center().x, 0.9, 0.0)
	for i in 12:
		if m.door_open():
			break
		m._on_kick({"move": &"kick", "what": &"wall", "speed": _player().shove.tuning.kick_speed, "mass": 28.0,
				"at": m.shack.global_transform * door, "result": &"held"})
	_put(m._local([2.1, 1.3]), m.kett.global_position)
	await physics_frames(10)
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, 60 * 6)
	check(gave, "Kett gives up (%s)" % m.result())
	return gave


## Bound before Joe's asked (the playtest: 50-75 s of nothing on the screen): the bind's named, Kett and
## the screen say so at once, and while Joe comes from 40 m off the screen's never empty over quiet_s.
func test_bound_before_joe_asks_the_screen_says_so_and_never_goes_quiet() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	# Joe well back, out in the yard (the playtest's run 3 had him 66 m off).
	var far := m.hideout._shack_door(40.0)
	far.y = NoJusticeHideout._ground(far.x, far.z)
	m.joe.global_position = far
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	# G names him first, in reach (only once a man, PlayerWounds' law cue).
	await wait_until(func() -> bool: return _shown_has("G: bind him"), 60)
	check(_shown_has("G: bind him"), "G: bind him is shown for Kett in reach (%s)" % [shown.slice(-4)])
	p.wounds._arrest(m.kett)
	await physics_frames(3)
	check(m.kett_brain.arrested_by == p, "bound (%s)" % m.result())
	check(_shown_has("Kett's bound. He follows you"), "the bind's confirmed on screen (%s)" % [shown.slice(-4)])
	await physics_frames(10)
	# (#2011: what's true of Joe, by you: 40 m off at the bind, not yet seen coming.)
	check(_shown_has("Kett's bound. Joe's") and _shown_has(" m off, "), "the screen says where Joe is (%s)" % [shown.slice(-4)])
	check(said.any(func(s: Array) -> bool: return s[0] == "kett" and String(s[1]).begins_with("Well, Deputy?")), "Kett's word at once (%s)" % [said.slice(-3)])
	var quiet := 0.0
	var longest := 0.0
	var t0 := m.t
	for i in 60 * 60:
		await physics_frames(1)
		if m.state in [&"stop", &"horses", &"ride"]:
			break
		quiet = quiet + 1.0 / 60.0 if p.wounds.line_left_s() <= 0.0 else 0.0
		longest = maxf(longest, quiet)
	check(m.state in [&"stop", &"horses", &"ride"], "Joe came, asked and the bind answered (%s)" % m.result())
	var most := float(m.data.get("quiet_s", 6.0)) * m._pace() + 0.5
	check(longest <= most, "never quiet over %.1f s while Joe came (longest %.1f s, %.1f s in all)" % [most, longest, m.t - t0])
	check(m.answer == "tied", "the binding's the answer (%s)" % m.answer)


## Story prompts stay up their reading time over the barks; a man giving up stays up too; talk with
## only pinned lines up doesn't push them off.
func test_story_lines_and_a_surrender_stay_up_over_barks() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	var w := p.wounds
	w.clear_lines()  # (the door's own lines off)
	m.prompt("The red shirt's barred himself in the shack.", 0.5)
	check(w.line_left_s() >= FaceSpeech.read_seconds("The red shirt's barred himself in the shack.") - 0.05,
			"a story prompt's up for its reading time, not its 0.5 s (%.2f)" % w.line_left_s())
	# Kett's given up: what he says is pinned too.
	Events.spoke.emit(m.kett, "I quit! Don't shoot!")
	for i in 5:
		Events.spoke.emit(m.joe, "Bark number %d!" % i)
	await physics_frames(2)
	var pins := w.pinned_lines()
	check(pins.size() == 2 and pins[0].begins_with("The red shirt's barred") and pins[1].contains("I quit!"),
			"the prompt and the surrender stay up under five barks (%s)" % [pins])
	check(w._message.text.contains("The red shirt's barred") and w._message.text.contains("I quit!"),
			"both on the screen (%s)" % w._message.text)


## The shack's door: its words name the fire, the fire's before the front, and with the shut door under
## your crosshair "F: kick the door" comes up.
func test_the_door_by_the_fire_and_its_hint_under_the_crosshair() -> void:
	var m := await _start()
	if m == null:
		return
	var fire := (m.hideout.street.get_node("HideoutFire") as Node3D).global_position
	check(m.on_the_front(fire), "the fire's before the shack's front (fire %s)" % fire)
	var p := _player()
	var front := m.hideout._shack_door(8.0)
	front.y = NoJusticeHideout._ground(front.x, front.z)
	_put(front, m.hideout._shack_door(0.0))
	await physics_frames(3)
	check("facing the fire" in m.door_where(p), "where it is names the fire (%s)" % m.door_where(p))
	# Up to it, looking at it.
	var close := m.hideout._shack_door(2.5)
	close.y = NoJusticeHideout._ground(close.x, close.z)
	_put(close)
	p.global_position.y = close.y + 0.1
	var aim := m.hideout._shack_door(0.0) + Vector3.UP * (m.shack.door_rect.get_center().y + m.shack.global_position.y - m.hideout._shack_door(0.0).y)
	p.rotation.y = atan2(-(aim - close).x, -(aim - close).z)
	await physics_frames(2)
	var look := aim - p.camera.global_position
	p.camera.rotation.x = atan2(look.y, Vector2(look.x, look.z).length())
	await physics_frames(2)
	check(m.aimed_at_door(p), "the door's under the crosshair (cam %s)" % p.camera.global_position)
	p.wounds.clear_lines()
	await wait_until(func() -> bool: return _shown_has("kick the door"), 60)
	check(_shown_has("Closer, right up to it"), "from 2.5 m: closer first (%s)" % [shown.slice(-3)])
	# Within a kick's reach: F.
	var reach := m.hideout._shack_door(0.7)
	p.global_position.x = reach.x
	p.global_position.z = reach.z
	p.wounds.clear_lines()
	await wait_until(func() -> bool: return _shown_has("F: kick the door"), 60)
	check(_shown_has("F: kick the door"), "in reach: F (%s)" % [shown.slice(-3)])
	# Looking away, it doesn't.
	p.rotation.y += PI
	await physics_frames(2)
	check(not m.aimed_at_door(p), "not with your back to it")


## After the ending Joe's his own man: the ride doesn't wait on him ("Not without Joe").
func test_after_the_ending_joe_doesnt_hold_the_ride() -> void:
	var m := await _start()
	if m == null:
		return
	var p := _player()
	check(m.joe_brain.leader == p, "Joe's with you before (%s)" % m.joe_brain.leader)
	m.ending = NoJusticeCabin.ARREST
	m._closed()
	check(StoryState.get_fact("nojustice.over") == true, "it's over")
	check(m.joe_brain.leader == null, "Joe no longer follows you")
	# You 200 m off from him by a horse.
	var r := get_tree().get_first_node_in_group(&"ride_there") as RideThere
	if r == null:
		return
	_put(m.joe.global_position + Vector3(200.0, 0.0, 0.0))
	check(r.companions(p, false).is_empty(), "no companion left behind (%s)" % [r.companions(p, false)])
	check(not r.refusal().contains("Joe"), "the ride doesn't wait for Joe (%s)" % r.refusal())


## The notebook: Kett taken, the jail's the task till it's over; then "Done with Kett".
func test_the_notebook_says_the_jail_till_its_over() -> void:
	StoryState.set_fact("nojustice.ending", "arrest")
	var d := Notebook.data()
	var taken: Dictionary = (d.entries as Array).filter(func(e: Dictionary) -> bool: return e.id == "kett_taken")[0]
	var done: Dictionary = (d.entries as Array).filter(func(e: Dictionary) -> bool: return e.id == "kett_done")[0]
	check(Missions.holds(taken.needs) and not Missions.holds(done.needs), "taken, the jail's next (%s)" % taken.next)
	StoryState.set_fact("nojustice.over", true)
	check(not Missions.holds(taken.needs) and Missions.holds(done.needs), "over: done with Kett")
