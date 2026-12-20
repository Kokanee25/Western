extends TestCase
## #2083 (the #2065 playtest, docs/playtests/2026-12-19-no-justice-screen-truth-4.md): Joe walked out of the shack
## after the arrest and the ride waiting on him, saying so; the way lines (the door, the horses, "Joe's down") true as
## you go and steady; "Go in" once the way's open; Kett down or out cold in the open said as it happens; pressing's
## and binding's words true to the bleeding; a pain black-out's card; Joe hit by your ball.

var holder: Node
var valley: ValleyWorld
var shown: Array = []
var said: Array = []  # [speaker id, text]


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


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
	Input.action_release(&"move_forward")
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


## The lines up on the screen now (story prompts are pinned).
func _up() -> PackedStringArray:
	return _player().wounds.pinned_lines()


func _up_has(part: String) -> bool:
	return Array(_up()).any(func(x: String) -> bool: return x.contains(part))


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


func _burst(m: NoJusticeCabin) -> void:
	for i in 20:
		if m.door_open():
			break
		var door := Vector3(m.shack.door_rect.get_center().x, 0.9, 0.0)
		m._on_kick({"move": &"kick", "what": &"wall", "speed": _player().shove.tuning.kick_speed, "mass": 28.0,
				"at": m.shack.global_transform * door, "result": &"held"})


## 1 (What broke, B and K): Joe stood just inside the shack's door after the arrest: the act walks him out; the ride
## waits on him while he's not by you, saying so and where; it goes in the end, the card true to where he is (L).
func test_joe_walks_out_and_the_ride_waits() -> void:
	var m := await _cabin()
	if m == null:
		return
	_burst(m)
	check(m.door_open(), "the door's in")
	var p := _player()
	m._let_joe_go()
	var inside := m.shack.global_transform * Vector3(m.shack.width * 0.5 + 0.4, m.shack.floor_top + 0.05, 1.3)
	m.joe.global_position = inside
	_put(_ground(m.hideout._shack_door(9.0)), m.hideout._shack_door(0.0))
	await physics_frames(3)
	check(m.hideout.in_shack(m.joe.global_position), "Joe in the shack")
	m.state = &"horses"
	m.process_mode = Node.PROCESS_MODE_DISABLED  # (the step driven here)
	var dt := 1.0 / 60.0
	var out := false
	for i in 60 * 20:
		m.t += dt
		var walking := m.joe_out_step(p, dt)
		await physics_frames(1)
		if not walking and not m.hideout.in_shack(m.joe.global_position) and not m._in_doorway(m.joe.global_position):
			out = true
			break
	check(out, "he's walked out (%s, %s)" % [m.joe.global_position, m._joe_out])
	check(not m.joe_brain.held, "and he's his own man again")
	# The ride waits on him: said, with where.
	m.joe.global_position = _ground(p.global_position + Vector3(0.0, 0.0, 30.0)) + Vector3.UP * 0.05
	m.joe_brain.process_mode = Node.PROCESS_MODE_DISABLED
	p.wounds.clear_lines()
	await physics_frames(2)
	check(m._joe_holds_the_ride(p, dt), "it waits while he's 30 m off")
	check(_up_has("Waiting on Joe: he's 30 m"), "and says so (%s)" % [_up()])
	check(m.ride_card("You ride back to Salt Creek, Kett tied on his horse between you and Joe. %d minutes.", true).contains("Joe comes on behind"),
			"the card doesn't put him beside you (L)")
	m.joe.global_position = _ground(p.global_position + Vector3(2.0, 0.0, 0.0)) + Vector3.UP * 0.05
	await physics_frames(2)
	check(not m._joe_holds_the_ride(p, dt), "with you: it goes")
	check(not _up_has("Waiting on Joe"), "and the line's down")
	check(m.ride_card("between you and Joe", true) == "between you and Joe", "by you: as written")
	# Never forever.
	m.joe.global_position = _ground(p.global_position + Vector3(0.0, 0.0, 30.0)) + Vector3.UP * 0.05
	await physics_frames(2)
	var waited := 0.0
	while m._joe_holds_the_ride(p, dt) and waited < 120.0:
		waited += dt
	check(waited < float(m.data.joe_wait_s) * m._pace() + 0.5, "it goes after joe_wait_s (%.1f s)" % waited)


## 2 (points 1, 3): the door's and the horses' lines: words as you are now while they're up, the old taken down;
## steady (the side kept a little past its edge, the metres rounded); "Go in" said once the way's open.
func test_way_lines_follow_you() -> void:
	check_eq(NoJusticeCabin.dir_of_angle(40.0, 12.0, "ahead of you"), "ahead of you", "a little past ahead: still ahead")
	check_eq(NoJusticeCabin.dir_of_angle(50.0, 12.0, "ahead of you"), "to your right", "well past it: right")
	check_eq(NoJusticeCabin.dir_of_angle(30.0, 12.0, "to your right"), "to your right", "back a little: still right")
	check_eq(NoJusticeCabin.dir_of_angle(-90.0, 12.0, "to your right"), "to your left", "the other side: left")
	check_eq(NoJusticeCabin.steady_m(7.4), 7, "whole under 10")
	check_eq(NoJusticeCabin.steady_m(11.0), 10, "to 5 past it")
	check_eq(NoJusticeCabin.steady_m(18.0), 20, "to 5 past it")
	check_eq(NoJusticeCabin.steady_m(0.3), 1, "at least 1")
	var m := await _cabin()
	if m == null:
		return
	var p := _player()
	var door := m.hideout._shack_door(0.0)
	_put(_ground(m.hideout._shack_door(20.0)), door)
	await physics_frames(2)
	m._tell_door(p, "door", 8.0)
	check(_up_has("ahead of you, 20 m off"), "20 m out: said (%s)" % [_up()])
	_put(_ground(m.hideout._shack_door(6.0)), door)
	await physics_frames(2)
	m._door_line_step(p, 0.3)
	check(_up_has("ahead of you, 6 m off"), "walked in: the line says 6 m (%s)" % [_up()])
	check(not _up_has("20 m off"), "and not 20")
	_put(_ground(m.hideout._shack_door(0.6)), door)
	await physics_frames(2)
	m._door_line_step(p, 0.3)
	check(not _up_has("The door's"), "at the door: down, its F hint's there (%s)" % [_up()])
	# Open, however it came open: "Go in", once.
	(m._door_member("door_shut") as StructureMember).broken = true
	check(m.door_open(), "its leaf gone: open")
	m._barred_step(p)
	m._barred_step(p)
	check_eq(shown.filter(func(x: String) -> bool: return x.contains("Go in")).size(), 1, "\"Go in\" once (%s)" % [shown.slice(-3)])
	# The horses' way.
	p.wounds.clear_lines()
	var at := m.horses_near(p.global_position)
	_put(_ground(at + Vector3(-40.0, 0.0, 0.0)), at)
	await physics_frames(2)
	m._tell_horses(5.0)
	check(_up_has("ahead of you, 40 m"), "the horses: said (%s)" % [_up()])
	_put(_ground(at + Vector3(-12.0, 0.0, 0.0)), at)
	await physics_frames(2)
	m.horses_way_step(p, 0.3)
	check(_up_has("ahead of you, 10 m"), "walked on: 10 m now (%s)" % [_up()])
	check(not _up_has("40 m"), "the old words gone")
	var lines := _up().size()
	for i in 10:
		m.horses_way_step(p, 0.3)
	check_eq(_up().size(), lines, "standing: one line, no more")
	check(_up_has("ahead of you, 10 m"), "and steady")


## 2 (B, G): the burst door never stops W at the sill: walked in on W from before the door, you're in.
func test_walk_in_over_the_burst_door() -> void:
	var m := await _cabin()
	if m == null:
		return
	_burst(m)
	check(m.door_open(), "the door's in")
	var p := _player()
	m.joe_brain.process_mode = Node.PROCESS_MODE_DISABLED
	m.joe.global_position = _ground(m.hideout._shack_door(6.0) + Vector3(4.0, 0.0, 0.0)) + Vector3.UP * 0.05
	await physics_frames(30)
	_put(_ground(m.hideout._shack_door(2.5)), m.hideout._shack_door(-3.0))
	await physics_frames(2)
	Input.action_press(&"move_forward")
	var inside := await wait_until(func() -> bool: return m.hideout.in_shack(p.global_position) or m.state != &"barred", 60 * 8)
	Input.action_release(&"move_forward")
	check(inside, "in on W (%s; door %s m off; %s)" % [p.global_position, snappedf(NoJusticeHideout._flat(p.global_position, m.hideout._shack_door(0.0)), 0.01), m.state])


## 3 (9, 13, 14): Kett down from a leg ball and out cold in the open said as it happens, with where; the cabin
## doesn't say "Kett's out cold." again for a man already said so.
func test_kett_down_in_the_open_said() -> void:
	var m := await _hideout()
	if m == null:
		return
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.state = &"fight"
	var p := _player()
	var kett := m.kett
	var dt := 1.0 / 60.0
	kett.physiology.cut[&"cord_lumbar"] = true  # (his legs gone)
	kett.go_limp()
	_put(_ground(kett.global_position + Vector3(40.0, 0.0, 0.0)), kett.global_position)
	await physics_frames(5)
	for i in 60 * 2:
		m.t += dt
		m._kett_down_said_step(p, dt)
	check(_shown_has("The red shirt's down in the open, 40 m ahead of you"), "down: said at once, with where (%s)" % [shown.slice(-2)])
	var n := shown.size()
	for i in 60 * 5:
		m.t += dt
		m._kett_down_said_step(p, dt)
	check_eq(shown.size(), n, "once")
	kett.physiology.concussion = 600.0
	for i in 30:
		m.t += dt
		m._kett_down_said_step(p, dt)
	check(_shown_has("The red shirt's out cold in the open"), "out cold: said as he goes under (%s)" % [shown.slice(-2)])
	check(kett.has_meta(&"out_cold_told"), "marked")


## 4, 5 (4, 5): pressing that doesn't slow him said; "The bleeding's stopped" only when it has; Joe's bind words true
## to his bleeding and his wits.
func test_pressing_words_true() -> void:
	var m := await _hideout()
	if m == null:
		return
	var kett := m.kett
	var ph := kett.physiology
	# His own hand clamped on it already (HumanBody._grab: the playtest's 0.72 -> 0.71 ml/s): yours don't slow it.
	ph._add_bleed(&"thigh_cut", &"thigh_r", 2.0, &"artery")
	ph.bleeds[-1]["hand"] = true
	kett.go_limp()
	await physics_frames(3)
	var aid := WoundAid.new(kett)
	var p := _player()
	_put(_ground(aid.at() + Vector3(0.8, 0.0, 0.0)), aid.at())
	await physics_frames(2)
	var r0 := WoundAid.outside_rate(ph)
	Input.action_press(&"interact")
	var got: Array[StringName] = []
	var dt := 1.0 / 60.0
	for i in 60 * 4:
		var r := aid.step(p, dt, 2.0, 99.0)
		if r != &"":
			got.append(r)
		await physics_frames(1)
	Input.action_release(&"interact")
	check(&"pressing" in got and &"no_help" in got, "pressing, then not slowing it said (%s; %.2f -> %.2f ml/s, pressed %s)" % [got, r0, WoundAid.outside_rate(ph), ph.bleeds.map(func(b: Dictionary) -> bool: return b.pressure)])
	# Bound: the words by what's still running.
	aid.bind()
	var still := WoundAid.outside_rate(ph) > WoundAid.STOPPED_MLS
	check_eq(aid.bound_key(), "kett_bound_still" if still else "kett_bound", "the bind's words by the bleeding (%.2f ml/s)" % WoundAid.outside_rate(ph))
	for b: Dictionary in ph.bleeds:
		b.rate = 0.01
	check_eq(aid.bound_key(), "kett_bound", "stopped: 'The bleeding's stopped.'")
	# Joe: bleeding, out cold, can't stand.
	var joe := m.joe
	joe.physiology._add_bleed(&"chest_cut", &"chest", 0.9, &"artery")
	var pr: Dictionary = m.data.prompts
	check(NoJusticeHideout.joe_bound_words(pr, joe).contains("still bleeding"), "bleeding hard: not 'can't stand yet'")
	joe.physiology.bleeds.clear()
	joe.physiology.concussion = 600.0
	check(NoJusticeHideout.joe_bound_words(pr, joe).contains("out cold"), "out cold: said so")
	joe.physiology.concussion = 0.0
	joe.physiology.cut[&"cord_lumbar"] = true
	check(NoJusticeHideout.joe_bound_words(pr, joe).contains("can't stand yet"), "awake, not bleeding, legs gone: can't stand yet")


## 5 (10, 11): a pain black-out's first card says the pain put you down, the last hit after; the "near fainting"
## line kept up while it's so.
func test_pain_black_out_words() -> void:
	check_eq(PlayerWounds.put_down_line("Lew", false, true, "pain"), "The pain's too much. You blacked out. The last hit was Lew's ball.", "late: the pain")
	check_eq(PlayerWounds.put_down_line("Lew", false, false, "pain"), "Lew shot you down.", "at the hit: the shooter")
	await _valley()
	var w := _player().wounds
	var ph := w.physiology
	ph.adrenaline = 0.0
	ph.pain = ph.tuning.pain_faint * 0.9
	var up := 0
	for i in 60 * 10:
		w._pain_near_step()
		ph.pain = ph.tuning.pain_faint * 0.9
		await physics_frames(1)
		if Array(w.pinned_lines()).has(PlayerWounds.PAIN_NEAR_LINE):
			up += 1
	check(up > 60 * 9, "near fainting: up the whole 10 s it's so (%d frames)" % up)
	check_eq(shown.filter(func(x: String) -> bool: return x == PlayerWounds.PAIN_NEAR_LINE).size(), 1, "said once, kept up")


## 6 (8, 12): your ball in Joe said as a hurt (never "Careful. I am on your side."); a head and a neck ball hurt him
## as they would any man (he's spared death in the fight, not hurt: out cold).
func test_joe_hit_by_you() -> void:
	var m := await _hideout()
	if m == null:
		return
	var p := _player()
	var cb := m.joe_brain
	check(not (cb.data.lines.your_shot as Array).has("Careful. I am on your side."), "the line's gone")
	m.joe.physiology.wounds += 1  # (the ball's wound: the line `needs` it)
	cb._on_any_hit({"person": m.joe, "shooter": p, "segment": &"chest"})
	await physics_frames(2)
	var joes := said.filter(func(s: Array) -> bool: return s[0] == String(m.joe.person_id))
	check(joes.any(func(s: Array) -> bool: return (cb.data.lines.your_shot_bad as Array).has(s[1])), "a chest ball: hurt bad (%s; refused %s)" % [joes, Speech.refused.slice(-3)])
	# A head ball from a gang man: down, as any man (spared: out cold, not dead).
	var head := m.joe.parts.get(&"head") as Node3D
	var t: RevolverTuning = load("res://config/revolver.tres")
	var dir := Vector3(0.0, 0.0, -1.0)
	m.joe.take_bullet(head, head.global_position - dir * 0.15, dir, 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity,
			t.bullet_diameter * 0.5, t.bullet_mass, 30.0)
	await physics_frames(30)
	check(not m.joe.physiology.is_conscious() or m.joe.limp or not m.joe.physiology.alive,
			"a head ball: down (conscious %s, limp %s, cause %s)" % [m.joe.physiology.is_conscious(), m.joe.limp, m.joe.physiology.spared_cause])
