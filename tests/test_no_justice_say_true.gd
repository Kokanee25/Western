extends TestCase
## #2007: say what's true (docs/playtests/2026-12-16-no-justice-arrest-walk.md, "Top three" 3): bound while he can't
## walk, not "He follows you"; not "Walk Kett down" with him on your shoulder; at the horses carrying him, no "Not with
## a man over your shoulder." unasked; in town, Kett's lines on the screen as Joe's are.

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]
var shown: Array = []  # what came up on your screen's line


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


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


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[0] == id).map(func(s: Array) -> String: return s[1])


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


## The door burst by sound kicks (as test_chaos_faults does), you in, Kett given up.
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


## Walks you along `pts` (game metres a step a few frames, as a man walks), facing on.
func _walk(pts: Array) -> void:
	var p := _player()
	for to: Vector3 in pts:
		for i in 200:
			var d := to - p.global_position
			d.y = 0.0
			if d.length() < 0.3:
				break
			var step := d.normalized() * minf(0.12, d.length())
			var at := p.global_position + step
			_put(Vector3(at.x, to.y, at.z), at + step * 4.0 + Vector3.UP * 1.5)
			await physics_frames(3)




## Both his thighs holed by one ball from his side (the playtest's shot through the wall).
func _thighs(m: NoJusticeCabin) -> void:
	var k := m.kett
	var t: RevolverTuning = load("res://config/revolver.tres")
	for sid: StringName in [&"thigh_l", &"thigh_r"]:
		var th := k.parts[sid] as Node3D
		var dir := -k.global_basis.x
		k.take_bullet(th, th.global_position - dir * 0.2, dir, 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity,
				t.bullet_diameter * 0.5, t.bullet_mass, 5.0)


## What's on your screen's lines now (and waiting for room), as text.
func _up(p: Player) -> Array:
	return p.wounds._lines.map(func(l: Array) -> String: return String(l[0]))


## Fault 1: bound on his feet, then down within the bind's moment (the playtest's: lying with a ball through his pelvis
## and thigh, on his way up or down as G went): "He follows you" is taken back for "He can't walk; E: take him up.";
## a G again over him isn't "Come on. Walk."; and the way to the horses is "Carry Kett down", not "Walk".
func test_bound_and_down_he_cant_walk() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	p.wounds.clear_lines()
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	check(m.kett_brain.arrested_by == p, "bound (%s)" % m.result())
	check(_up(p).any(func(l: String) -> bool: return l.contains("He follows you")), "on his feet: he follows you (%s)" % [_up(p)])
	_thighs(m)
	if not m.kett.limp:
		m.kett.go_limp()
	var put_right := await wait_until(func() -> bool: return _up(p).any(func(l: String) -> bool: return l.contains("He can't walk; E: take him up")), 60 * 3)
	check(put_right, "down in the bind's moment: he can't walk (%s)" % [_up(p)])
	check(not _up(p).any(func(l: String) -> bool: return l.contains("He follows you")), "\"He follows you\" taken back (%s)" % [_up(p)])
	await physics_frames(60)
	shown.clear()
	p.wounds._arrest(m.kett)  # (G again)
	await physics_frames(5)
	check(not _shown_has("Come on. Walk."), "no \"Come on. Walk.\" to a man who can't (%s)" % [shown])
	m._end(NoJusticeCabin.ARREST)
	m._to_horses()
	await physics_frames(5)
	check(_shown_has("Carry Kett down to their horses"), "carried down to the horses (%s)" % [shown])
	check(not _shown_has("Walk Kett down"), "not walked (%s)" % [shown])


## Fault 1, from the first: bound lying, his pelvis broken (awake, can't stand), "He can't walk" at once.
func test_bound_lying_he_cant_walk() -> void:
	var m := await _start()
	if m == null or not await _down_then_bound(m, true):
		return
	var p := _player()
	check(_shown_has("He can't walk; E: take him up"), "he can't walk (%s)" % [shown])
	check(not _shown_has("He follows you"), "not \"He follows you\" (%s)" % [shown])


## Fault 2: carrying him down to the horses, nothing said of mounting (you haven't asked; E there is his), and the way's
## told as carried; off your shoulder at the ride's card.
func test_carried_to_the_horses_nothing_said_unasked() -> void:
	var m := await _start()
	if m == null or not await _down_then_bound(m):
		return
	var p := _player()
	m.kett.physiology.bind_up(&"thigh_l")  # (bleeding bound: the ride isn't held for it)
	m.kett.physiology.bind_up(&"thigh_r")
	m._end(NoJusticeCabin.ARREST)
	m._to_horses()
	await physics_frames(5)
	var at := PlayerCarry.collar(m.kett)
	_put(Vector3(at.x + 0.6, p.global_position.y, at.z), at)
	await physics_frames(3)
	check(p.carry.take(m.kett), "you take him up")
	await physics_frames(30)
	# (to the doorstep inside first: where he lay, the straight walk can catch on the bunk, which isn't this test's)
	_put(m.hideout._shack_door(-0.8), m.hideout._shack_door(1.5))
	await physics_frames(3)
	await _walk([m.hideout._shack_door(1.5)])
	var line_at := m.horses_near(p.global_position)
	var near := line_at + (p.global_position - line_at).normalized() * 1.8  # (by a horse)
	near.y = NoJusticeHideout._ground(near.x, near.z)
	await _walk([near])
	var rode := await wait_until(func() -> bool: return m.state in [&"ride", &"jail"], 60 * 40)
	check(rode, "the ride's card (%s)" % m.result())
	check(not _shown_has("Not with a man over your shoulder"), "nothing said of mounting (%s)" % [shown])
	check(not _shown_has("Walk Kett down"), "not told to walk him (%s)" % [shown])
	check(_shown_has("Carry Kett down"), "told to carry him down (%s)" % [shown])


## Kett's lines in town, from the card's end to 10 s after he's locked up: each as said, and whether it came up on
## the screen ({text: [shown, what was up when he said it]}). `carry`: he's down, taken up and carried to the door.
func _town_lines(m: NoJusticeCabin, carry: bool) -> Dictionary:
	var p := _player()
	var seen := {}
	m.data.jail["lock_needs_e"] = false  # (the E at the door has its own test: test_no_justice_nj_fixes)
	var door := m._jail_local(m.data.jail.door)
	var t := 0
	var gone := false
	var jailed_t := -1
	said.clear()
	while t < 60 * 45 and not (jailed_t >= 0 and t - jailed_t > 60 * 10):
		if jailed_t < 0 and StoryState.has_fact("nojustice.jail"):
			jailed_t = t
		if not gone and t > 60 * 6:
			gone = true
			if carry:
				var at := PlayerCarry.collar(m.kett)
				_put(Vector3(at.x + 0.6, door.y, at.z))
				_face(at)
				await physics_frames(10)
				check_eq(p.carry.use(), &"took", "taken up")
				await _walk([door + (p.global_position - door).normalized() * 0.4])
			else:
				await _walk([door + (p.global_position - door).normalized() * 2.0])
		for s: Array in said:
			if s[0] == String(m.kett.person_id) and not seen.has(s[1]):
				seen[s[1]] = [false, "held %.1f, up %s, waiting %d, his root %.0f m off, him %.1f m" % [p.wounds.held_s(), _up(p),
						p.wounds._waiting.size(), NoJusticeCabin._flat(m.kett.global_position, p.global_position),
						NoJusticeCabin._flat(PlayerCarry.collar(m.kett), p.global_position)]]
		for l: String in (_up(p) if not m.card_up() else []):  # (under a card's black, not seen)
			for k: String in seen:
				if l.contains(k):
					seen[k][0] = true
		await physics_frames(2)
		t += 2
	check(StoryState.has_fact("nojustice.jail"), "locked up (%s)" % m.result())
	check(m.kett.physiology.alive and m.ending == NoJusticeCabin.ARREST, "alive in his cell, the arrest's end (%s, %s; %s)" % [m.ending,
			m.kett.physiology.cause_of_death, m.result()])
	check(seen.size() >= 3, "Kett said his three (%s; conscious %s, alive %s, shock %.2f, spoken %s)" % [seen.keys(),
			m.kett.physiology.is_conscious(), m.kett.physiology.alive, m.kett.physiology.shock(), m._spoken.keys()])
	return seen


## Fault 3: walked into town, Kett's lines (as you come in, on the way to the door, as the cell shuts) each come up
## on the screen (the playtest: only in `events`, while Joe's showed).
func test_kett_said_on_screen_in_town_walked() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	p.wounds.clear_lines()  # (the hideout's said and gone: the ride's 19 minutes)
	m._end(NoJusticeCabin.ARREST)  # (as taken in the game: the arrest's end, its jail)
	m._ride_back()
	var town := await wait_until(func() -> bool: return m.state == &"jail", 60 * 30)
	check(town, "in town (%s)" % m.result())
	if not town:
		return
	var seen := await _town_lines(m, false)
	for k: String in seen:
		check(seen[k][0], "on the screen: \"%s\" (said with %s)" % [k, seen[k][1]])


## Fault 3, the playtest's: shot through the legs, down, carried; in town he's laid by you, and his lines are on
## the screen (a limp man's root stays where he fell, back at the hideout: his words were "too far off" to show).
func test_kett_said_on_screen_in_town_carried() -> void:
	var m := await _start()
	if m == null or not await _down_then_bound(m, true):
		return
	var p := _player()
	check(not m.kett.physiology.can_stand() and m.kett.physiology.is_conscious(), "down, can't stand, awake")
	p.wounds.clear_lines()
	m._end(NoJusticeCabin.ARREST)  # (as taken in the game: the arrest's end, its jail)
	m._ride_back()
	var town := await wait_until(func() -> bool: return m.state == &"jail", 60 * 30)
	check(town, "in town (%s)" % m.result())
	if not town:
		return
	var seen := await _town_lines(m, true)
	for k: String in seen:
		check(seen[k][0], "on the screen: \"%s\" (said with %s)" % [k, seen[k][1]])


## `broke`: his pelvis broken (down, awake, not bleeding) in place of the ball through his thighs.
func _down_then_bound(m: NoJusticeCabin, broke := false) -> bool:
	if not await _in_and_given_up(m):
		return false
	var p := _player()
	var h := m.hideout
	var out := h._shack_door(1.0) - h._shack_door(0.0)
	out.y = 0.0
	var side := Vector3.UP.cross(out.normalized()).normalized()
	var spot := h._shack_door(-1.6)
	spot.y = p.global_position.y
	m.kett.global_position = spot + Vector3.UP * 0.3
	m.kett.rotation.y = HumanBody.yaw_toward(spot, spot + side)
	if broke:
		m.kett.physiology.broken[&"pelvis_bone"] = true
	else:
		_thighs(m)
	if not m.kett.limp:
		m.kett.go_limp()
	await physics_frames(120)
	check(PlayerCarry.is_down(m.kett), "he's down")
	_put(spot + side * 1.0, PlayerCarry.collar(m.kett))
	await physics_frames(5)
	p.wounds.clear_lines()
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	check(m.kett_brain.arrested_by == p, "bound (%s)" % m.result())
	return true


## The E prompts on the screen now: the key's hint and any line with one in it.
func _e_prompts(p: Player) -> Array:
	var out := []
	if p.wounds.hint_up().begins_with("E:"):
		out.append(p.wounds.hint_up())
	for l: Array in p.wounds._lines:
		if String(l[0]).contains("E: "):
			out.append(String(l[0]))
	return out


## Your view on `at` (yaw and pitch), as the bridge's `look` does.
func _face(at: Vector3) -> void:
	var p := _player()
	var to := at - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	var was := p.input_enabled
	p.input_enabled = true
	p.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - p.get_pitch_degrees()))
	p.input_enabled = was


func _here(m: NoJusticeCabin) -> Vector3:
	return m.shack.global_transform.affine_inverse() * _player().global_position


## Walks you by the keys (faced at each point, W held) along shack points [x, z]; false if one takes over `secs`.
func _walk_keys(m: NoJusticeCabin, pts: Array, secs: float) -> bool:
	var p := _player()
	for xz: Array in pts:
		var to := m._local(xz)
		var t := 0.0
		Input.action_press(&"move_forward")
		while NoJusticeCabin._flat(p.global_position, to) > 0.2:
			p.rotation.y = atan2(-(to - p.global_position).x, -(to - p.global_position).z)
			await physics_frames(1)
			t += 1.0 / 60.0
			if t > secs:
				Input.action_release(&"move_forward")
				return false
		Input.action_release(&"move_forward")
		await physics_frames(20)
	return true


## What you're pressed against (for a failure's words).
func _against(p: Player) -> String:
	var out := []
	for i in p.get_slide_collision_count():
		var c := p.get_slide_collision(i).get_collider()
		out.append("%s" % (c.name if c is Node else "?"))
	return ", ".join(out)


