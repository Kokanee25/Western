extends TestCase
## The arrest walk's playtest leftovers (#2010, docs/playtests/2026-12-16-no-justice-arrest-walk.md, "What was
## flat or confusing"): "E: take him up" offered walking past the downed gang; balls counted as shooting men
## who'd given up the instant they did; the Winchester's lever threw a live round out unsaid; Kett bled out
## 35 s after a pelvis ball with nothing on the screen.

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


## Fault 1: a downed outlaw of the gang isn't offered to you (E still takes him); bound by you, or Kett (the act's
## man), or a man who isn't an outlaw, he is.
func test_the_carry_hint_only_for_a_man_you_could_take_in() -> void:
	var m := await _hideout()
	if m == null:
		return
	var p := _player()
	var g0: Dictionary = m.crew[0]
	var man := g0.man as HumanBody
	var at := m._shack_door(9.0) + m.shack.global_basis.x * 4.0
	at.y = NoJusticeHideout._ground(at.x, at.z) + 0.3
	man.global_position = at
	man.physiology.concussion = 600.0
	man.go_limp()
	await physics_frames(40)
	var collar := PlayerCarry.collar(man)
	var from := collar + Vector3(0.9, 0.0, 0.0)
	from.y = NoJusticeHideout._ground(from.x, from.z)
	_put(from)
	p.rotation.y = HumanBody.yaw_toward(from, collar)
	await physics_frames(30)
	check(p.carry.man_here() == man, "E would still take him")
	check(not p.carry.hint_for(man), "a downed outlaw of the gang: not offered")
	check(p.wounds.hint_up() != "E: take him up", "no hint walking by him (%s)" % p.wounds.hint_up())
	# Bound by you: yours to take in.
	(g0.brain as OutlawBrain).arrested_by = p
	check(p.carry.hint_for(man), "bound: offered")
	await physics_frames(30)
	check_eq(p.wounds.hint_up(), "E: take him up", "the hint by him, bound")
	(g0.brain as OutlawBrain).arrested_by = null
	check(p.carry.hint_for(m.kett), "Kett: the act's man, offered")
	check(p.carry.hint_for(m.joe), "Joe (no outlaw): offered")


## Fault 2: a ball counts as shot after he gave up only if fired `quit_seen_s` after; the ball that broke him
## (or one in the air) doesn't, and it's noted.
func test_a_ball_already_coming_isnt_shooting_a_man_whod_quit() -> void:
	check(not NoJusticeHideout.quit_before_shot(10.0, 0.0, 10.0, 0.25), "quit the frame it hit: no")
	check(not NoJusticeHideout.quit_before_shot(10.0, 0.1, 10.05, 0.25), "fired before he quit, in the air: no")
	check(not NoJusticeHideout.quit_before_shot(10.0, 0.05, 10.2, 0.25), "fired 0.15 s after: too soon to see it")
	check(NoJusticeHideout.quit_before_shot(10.0, 0.05, 10.5, 0.25), "fired 0.45 s after: yes")
	var m := await _hideout()
	if m == null:
		return
	var p := _player()
	var g0: Dictionary = m.crew[0]
	var b := g0.brain as OutlawBrain
	b.mood_changed.emit(OutlawBrain.Mood.SURRENDERED)
	check(g0.get("quit", false), "he's quit")
	m._on_bullet_hit({"person": g0.man, "shooter": p, "age": 0.0})
	check(not g0.has("shot_after_quit"), "the ball on his quitting frame isn't shooting a man who'd quit")
	check(g0.get("quit_in_air", false), "noted as a ball already coming")
	await physics_frames(60)
	m._on_bullet_hit({"person": g0.man, "shooter": p, "age": 0.1})
	check(g0.get("shot_after_quit") == p, "fired near a second after he quit: it is")


## Fault 3: the lever worked on a loaded rifle throws a live round out (true of the 1873): the count is
## right and the screen says so, with what's left.
func test_a_live_round_thrown_out_is_said() -> void:
	# A bare room (a floor and Harlan), not the old street (#1753).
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
	var player: Player = load("res://scenes/player.tscn").instantiate()
	street.add_child(player)
	player.global_position = Vector3.ZERO
	await physics_frames(5)
	var seen: Array = []
	player.wounds.shown.connect(func(s: String) -> void: seen.append(s))
	var rifle := player.rifle()
	rifle.needs_captured_mouse = false
	player.select_weapon(rifle)
	await wait_until(func() -> bool: return rifle.is_ready_in_hand(), 180)
	rifle.work_lever()
	await wait_until(func() -> bool: return not rifle.state.lever_open and rifle.state.ready(), 120)
	check_eq(rifle.state.chamber, Winchester73State.Round.LOADED, "chambered")
	var before := rifle.state.rounds_ready()
	var tube := rifle.state.tube
	check(not seen.any(func(s: String) -> bool: return s.contains("live round")), "the first stroke threw nothing live")
	rifle.work_lever()
	await wait_until(func() -> bool: return not rifle.state.lever_open and rifle.state.ready(), 120)
	check_eq(rifle.live_thrown, 1, "one live round thrown out")
	check_eq(rifle.state.rounds_ready(), before - 1, "one fewer ready to fire")
	check_eq(rifle.state.tube, tube - 1, "the next one lifted from the tube")
	check_eq(rifle.state.chamber, Winchester73State.Round.LOADED, "and chambered")
	var said := Winchester73Viewmodel.live_line(before - 1)
	check(seen.has(said), "said (%s)" % [seen.slice(-3)])
	check(said.contains(str(before - 1)), "with what's left")
	check_eq(Winchester73Viewmodel.live_line(0), "A live round out of the port. She's empty.", "the last one")
	street.queue_free()
	await physics_frames(2)


## Fault 4: a Kett who'd bleed out within a minute is said once, in time to act; in the shack with you outside,
## said so. One who'd last isn't.
func test_a_dying_kett_is_said_in_time() -> void:
	var m := await _hideout()
	if m == null:
		return
	var g0: Dictionary = m.crew[0]
	(g0.brain as OutlawBrain).mood = OutlawBrain.Mood.FIGHTING  # (holds the fight open)
	m.alarm_t = m.t
	m.kett_state = NoJusticeHideout.HOLED_UP
	m._go(&"fight")
	var ph := m.kett.physiology
	ph._add_bleed(&"seep_test", &"thigh_r", 0.05, &"vein")
	await physics_frames(90)
	check(not _shown_has("bleeding bad"), "a seep he'd live through: nothing (%s)" % [shown.slice(-3)])
	check(not m.kett.has_meta(&"dying_told"), "not told")
	ph._add_bleed(&"femoral_artery_r", &"thigh_r", 100.0, &"artery")  # (~35 s to dead, game 1's)
	check(NoJusticeHideout.dies_within(m.kett, 60.0), "he'd be dead within the minute")
	var told := await wait_until(func() -> bool: return _shown_has("bleeding bad"), 60 * 3)
	check(told, "said (%s)" % [shown.slice(-3)])
	check(ph.alive, "while he lives")
	var inside := m.in_shack(m.kett.global_position) and not m.in_shack(_player().global_position)
	check(_shown_has("bleeding bad in there") == inside, "in there, when he's in the shack and you're not (%s)" % [shown.slice(-3)])
	var n := shown.filter(func(s: String) -> bool: return s.contains("bleeding bad")).size()
	await physics_frames(60 * 3)
	check_eq(shown.filter(func(s: String) -> bool: return s.contains("bleeding bad")).size(), n, "once")
	check(NoJusticeHideout.kett_dying_key(m, m.kett, _player(), 60.0) == "", "and never again, the cabin's included")
