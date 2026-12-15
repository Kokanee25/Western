extends TestCase
## No Justice's arrest to its end (#1876; NoJusticeCabin): Kett bound in the storeroom corner follows
## you out the front; E never lets him go in there (letting a bound man go is a held E with its own
## prompt, TownLaw); Joe, dressed, gets up in a minute or two (a broken pelvis too); and the arrest
## says where to take him (the horses on the picket line), the ride home's card when you're there.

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


## A ball through Joe's hips from the side, the pelvis broken (the playtest's): down, awake, can't stand.
func _pelvis_joe(m: NoJusticeCabin) -> void:
	var joe := m.joe
	var t: RevolverTuning = load("res://config/revolver.tres")
	var hips := joe.parts[&"pelvis"] as Node3D
	var dir := -joe.global_basis.x
	joe.take_bullet(hips, hips.global_position - dir * 0.2, dir, 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity,
			t.bullet_diameter * 0.5, t.bullet_mass, 5.0)
	joe.physiology.broken[&"pelvis_bone"] = true
	if not joe.limp:
		joe.go_limp()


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


func test_bound_in_the_storeroom_he_follows_you_out_the_front() -> void:
	var m := await _start()
	if m == null:
		return
	check(m.hideout.in_storeroom(m.kett.global_position), "Kett's in the storeroom (%s)" % m.result())
	if not await _in_and_given_up(m):
		return
	var p := _player()
	# G by him, from the room's side of the storeroom's door (the playtest bound him through it).
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	check(m.kett_brain.arrested_by == p, "bound (%s)" % m.result())
	# Out the front and on a few metres.
	var out := m.hideout._shack_door(6.0)
	out.y = NoJusticeHideout._ground(out.x, out.z)
	await _walk([m._local([1.15, 4.4]), m._local([1.3, 3.0]), m._local([1.35, 1.3]), m._local([2.1, 0.35]), m._local([2.1, -0.5]), out])
	var followed := await wait_until(func() -> bool: return not m.hideout.in_shack(m.kett.global_position) \
			and NoJusticeCabin._flat(m.kett.global_position, p.global_position) < 4.0, 60 * 25)
	check(followed, "he came out the front after you (Kett at %s, %.1f m off; storeroom shut %s; %s)" % [
			m.kett.global_position, NoJusticeCabin._flat(m.kett.global_position, p.global_position), m.store_shut(), m.result()])
	# Taken (Joe in and asked: bound, that's the answer): Joe says where, and the prompt (#1876 item 4,
	# direction.md 6.13).
	await wait_until(func() -> bool: return m.state == &"horses", 60 * 45)
	check(_lines_of("joe").has("The horses are below. Put him up on his. We take him to your jail."), "Joe says where (%s)" % [_lines_of("joe")])
	check_eq(m.state, &"horses", "the walk to the horses (%s)" % m.result())
	check(_shown_has("horses on the picket line"), "the prompt says where (%s)" % [shown.slice(-4)])
	# Down to the picket line, Kett along behind: the ride's card.
	var line_at := m.horses_near(p.global_position)
	var near := line_at + (p.global_position - line_at).normalized() * 1.8  # (#1966: by a horse)
	near.y = NoJusticeHideout._ground(near.x, near.z)
	await _walk([near])
	var rode := await wait_until(func() -> bool: return m.state in [&"ride", &"jail"], 60 * 30)
	check(rode, "at the horses with him: the ride home (Kett %.1f m off; %s)" % [NoJusticeCabin._flat(m.kett.global_position, p.global_position), m.result()])


func test_e_never_lets_kett_go_in_the_cabin() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	# E, tapped and held, facing him by the storeroom's door.
	for i in 3:
		Input.action_press(&"interact")
		await physics_frames(4)
		Input.action_release(&"interact")
		await physics_frames(4)
	Input.action_press(&"interact")
	await physics_frames(60 * 4)
	Input.action_release(&"interact")
	await physics_frames(5)
	check(m.kett_brain.arrested_by == p, "still bound: E didn't let him go (%s)" % m.result())


func test_a_held_e_lets_a_bound_man_go_a_tap_doesnt() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	# Kett as any bound man (the cabin's own meta off): TownLaw's rule, out in the open.
	m.kett.remove_meta(&"no_let_go")
	var law: TownLaw = m.hideout.folk.law
	check(law.may_let_go(p) == m.kett, "a bound man before you is E's (%s)" % law.may_let_go(p))
	var told := await wait_until(func() -> bool: return _shown_has("Hold E: untie him and let him go"), 60 * 12)
	check(told, "the prompt says so (%s)" % [shown.slice(-4)])
	Input.action_press(&"interact")
	await physics_frames(12)
	Input.action_release(&"interact")
	await physics_frames(5)
	check(m.kett_brain.arrested_by == p, "a tap doesn't let him go")
	Input.action_press(&"interact")
	var gone := await wait_until(func() -> bool: return m.kett_brain.arrested_by == null, 60 * 3)
	Input.action_release(&"interact")
	check(gone, "a held E does")


func test_joe_dressed_gets_up_in_a_minute_or_two_a_broken_pelvis_too() -> void:
	var m := await _start()
	if m == null:
		return
	var joe := m.joe
	_pelvis_joe(m)
	await physics_frames(90)
	check(m.joe_down() and not joe.physiology.can_stand(), "Joe's down, his pelvis broken (%s)" % joe.physiology.broken.keys())
	if not await _in_and_given_up(m):
		return
	var p := _player()
	_put(m._joe_wound_at() + m.shack.global_basis.x * 0.8, m._joe_wound_at())
	await physics_frames(30)
	Input.action_press(&"interact")
	var bound := await wait_until(func() -> bool: return m.aided, 60 * 12)
	Input.action_release(&"interact")
	check(bound, "a held E by his wound dresses him (%s)" % [m.timeline.slice(-3)])
	check(not joe.physiology.can_stand(), "dressed, he can't stand yet")
	check(_lines_of("joe").has("Give me a minute. I'll stand."), "Joe: a minute (%s)" % [_lines_of("joe")])
	var t0 := m.t
	var most := float(m.data.joe_up_s) * m._pace() + 20.0
	var up := await wait_until(func() -> bool: return not joe.limp and not joe.rising and not joe.prone, roundi(60 * most))
	check(up, "he gets up himself (%.0f s on; %s)" % [m.t - t0, m.timeline.slice(-4)])
	check(joe.physiology.broken.has(&"pelvis_bone"), "the bone's still broken: the wound stays")
	check(joe.physiology.leg_power("r") <= Physiology.SPLINTED_LEG, "he limps (%.2f)" % joe.physiology.leg_power("r"))
	# And he comes: the knife, the ask (or Kett bound already, the answer).
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var asked := await wait_until(func() -> bool: return m.state in [&"ask", &"stop", &"horses"], 60 * 60)
	check(asked, "he comes in to it, hurt (%s)" % m.result())
