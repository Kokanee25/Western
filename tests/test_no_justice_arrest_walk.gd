extends TestCase
## The arrest walk's faults from #1980's playtest (#1987, docs/playtests/2026-12-15-no-justice-kett-faults.md):
## "E: take him up" not found standing over Kett shot through both thighs ("E: sit down" or nothing); at the
## horses "wait till he comes up" though he couldn't walk; stuck ~30 s in the shack's doorway with Joe in it;
## Kett still on your shoulder in town after the ride's card, and "Not with a man over your shoulder." over it.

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
	# `shift`: that many bodies made before the valley, far off under it, so every body of the valley's has
	# another id and Jolt solves them in another order (as another building's members do, #1752).
	for i in int(opts.get("shift", 0)):
		var b := StaticBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		b.add_child(cs)
		b.position = Vector3(i * 2.0, -500.0, 0.0)
		holder.add_child(b)
	opts.erase("shift")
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
func _walk(pts: Array, on_ground := false) -> void:
	var p := _player()
	for to: Vector3 in pts:
		for i in 200:
			var d := to - p.global_position
			d.y = 0.0
			if d.length() < 0.3:
				break
			var step := d.normalized() * minf(0.12, d.length())
			var at := p.global_position + step
			# (`on_ground`: each step at the ground's own height there, not the far point's: never set into a slope.)
			_put(Vector3(at.x, NoJusticeHideout._ground(at.x, at.z) if on_ground else to.y, at.z), at + step * 4.0 + Vector3.UP * 1.5)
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


## Given up, bound by you (G), his thighs shot and down in the shack's front room by its chairs, off the
## storeroom (reach_clear: its wall would stop your hands).
func _bound_and_down(m: NoJusticeCabin) -> bool:
	if not await _in_and_given_up(m):
		return false
	var p := _player()
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	check(m.kett_brain.arrested_by == p, "bound (%s)" % m.result())
	var h := m.hideout
	var out := h._shack_door(1.0) - h._shack_door(0.0)
	out.y = 0.0
	var side := Vector3.UP.cross(out.normalized()).normalized()
	var spot := h._shack_door(-1.6)
	spot.y = p.global_position.y
	m.kett.global_position = spot + Vector3.UP * 0.3
	m.kett.rotation.y = HumanBody.yaw_toward(spot, spot + side)
	_thighs(m)
	if not m.kett.limp:
		m.kett.go_limp()
	await physics_frames(120)
	check(PlayerCarry.is_down(m.kett), "he's down (limp %s, prone %s)" % [m.kett.limp, m.kett.prone])
	check(not m.kett.physiology.can_stand(), "both thighs shot: he can't stand")
	return true


## Fault 1: stood over him anywhere round his shot thighs, facing them (where you'd tend him), E is his:
## "E: take him up" on the screen, never "E: sit down", and a tap takes him.
func test_e_takes_kett_up_stood_over_his_shot_thighs() -> void:
	var m := await _start()
	if m == null or not await _bound_and_down(m):
		return
	var p := _player()
	var k := m.kett
	var thighs := ((k.parts[&"thigh_l"] as Node3D).global_position + (k.parts[&"thigh_r"] as Node3D).global_position) * 0.5
	# (The door's kicks and his giving up said first: the hint takes a free line, never one over what's told.)
	await wait_until(func() -> bool: return p.wounds._waiting.is_empty() and p.wounds.held_s() <= 0.0 and p.wounds._lines.is_empty(), 60 * 30)
	var spots := 0
	var his := 0
	var sat := 0
	shown.clear()
	for a: int in range(0, 360, 30):
		var at := thighs + Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a))) * 0.7
		if not m.hideout.in_shack(at):
			continue
		at.y = p.global_position.y
		_put(at, thighs)
		await physics_frames(3)
		spots += 1
		if p.carry.man_here() == k:
			his += 1
		if p.seat.chair_here() != null:
			sat += 1
	check(spots >= 8, "most of the ring's in the shack (%d)" % spots)
	check_eq(his, spots, "E is his from every spot round his thighs")
	check_eq(sat, 0, "never the chair's")
	# Moved round him the hint's up (the playtest: once, from the doorway, then never), and stays up.
	check(_shown_has("E: take him up"), "the hint came up over him (%s)" % [shown.slice(-4)])
	var at2 := thighs + Vector3(0.7, 0.0, 0.0)
	at2.y = p.global_position.y
	_put(at2, thighs)
	await physics_frames(60 * 3)
	check_eq(p.wounds.hint_up(), "E: take him up", "still up 3 s on")
	check_eq(p.carry.use(), &"took", "a tap takes him up")
	check(p.carry.carrying(k), "on your shoulder")
	# Still not through a wall (#1980): the reach is to his body, his hands still need a clear line.
	p.carry.drop()


## Fault 2: at the horses with him lying back there, his legs splinted (`can_stand` again, but down): bring
## him (`kett_left`), not "wait till he comes up" (`kett_behind`).
func test_at_the_horses_down_he_is_brought_not_waited_for() -> void:
	var m := await _start()
	if m == null or not await _bound_and_down(m):
		return
	var p := _player()
	m.kett.physiology.bind_up(&"thigh_l")
	m.kett.physiology.bind_up(&"thigh_r")
	check(m.kett.physiology.can_stand(), "splinted, his legs would hold him")
	m._to_horses()
	await physics_frames(5)
	check_eq(m.state, &"horses", "the walk to the horses")
	var line_at := m.horses_near(p.global_position)
	var near := line_at + (m.hideout._shack_door(3.0) - line_at).normalized() * 1.8
	near.y = NoJusticeHideout._ground(near.x, near.z)
	shown.clear()
	_put(near, line_at + Vector3.UP * 1.5)
	await wait_until(func() -> bool: return _shown_has("Kett's down back there") or _shown_has("Wait here"), 60 * 4)
	var left := String(m._prompts().get("kett_left", ""))
	var behind := String(m._prompts().get("kett_behind", ""))
	check(PlayerCarry.is_down(m.kett), "he's still down (%s)" % m.kett.global_position)
	check(shown.has(left), "bring him (%s)" % [shown.slice(-4)])
	check(not shown.has(behind), "never wait for him")
	check(m.state == &"horses", "no ride without him (%s)" % m.state)


## Fault 3: Kett bound and following, the walk to the horses on, Joe standing just inside the door: you walk
## out of the shack from its middle or off it on the storeroom's side (your way out with Kett), and you're out
## within seconds (#1987: before, 0.3-0.45 m off it, the squeeze put you on the door's bar bracket and there you
## stayed). (The far side of the middle, the kicked leaf's, isn't here: walked into the leaf's end, it boxes you.)
func test_out_the_shack_door_off_its_middle_with_joe_in_it() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	await _out_the_door(m, [0.0, -0.3, -0.45, -0.6])


## #1752 (Sean): a man in a doorway always gives way, whatever order the physics found its bodies in. On CI
## another building's four more members (the church's steps) left Joe stood just outside the door in your way
## at -0.6 m; by the open leaf's hinge (+0.6 m) the way is back round its end (#2000's gap step). The valley's body
## order shifted (bodies made before it), each time out at -0.6, 0 and +0.6 m off the door's middle.
func test_out_the_shack_door_whatever_the_body_order() -> void:
	for shift: int in [1, 7, 23]:
		var m := await _start({"shift": shift})
		if m == null or not await _in_and_given_up(m):
			return
		await _out_the_door(m, [-0.6, 0.0, 0.6], "shift %d: " % shift)
		Input.action_release(&"move_forward")
		holder.queue_free()
		holder = null
		await physics_frames(5)


## Kett carried out of the shack's door, from `offs` off its middle, with Joe stood in the doorway each time.
func _out_the_door(m: NoJusticeCabin, offs: Array, label := "") -> void:
	var p := _player()
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	await _walk([m._local([1.15, 4.4]), m._local([1.3, 3.0]), m._local([1.6, 1.8])])
	m._to_horses()
	await physics_frames(5)
	var h := m.hideout
	var out := (h._shack_door(3.0) - h._shack_door(0.0))
	out.y = 0.0
	out = out.normalized()
	for off: float in offs:
		m.joe.global_position = m.shack.global_transform * Vector3(m.shack.width * 0.5, m.shack.floor_top + 0.05, 0.35)  # (on its floor, in the doorway)
		var inside := m._local([2.1 + off, 1.6])
		inside.y = p.global_position.y
		_put(inside, inside + out * 3.0 + Vector3.UP * 1.5)
		await physics_frames(10)
		Input.action_press(&"move_forward")
		var got_out := await wait_until(func() -> bool: return (m.shack.global_transform.affine_inverse() * p.global_position).z < -0.6, 60 * 8)
		var against := _against(p)
		Input.action_release(&"move_forward")
		check(got_out, "%s%.2f m off the door's middle: out within 8 s (you %s, Joe %s, against %s)" % [label, off,
				m.shack.global_transform.affine_inverse() * p.global_position, m.shack.global_transform.affine_inverse() * m.joe.global_position, against])
		await physics_frames(20)


## #2212: a 1.25 m stick of the kicked door across the doorway (CI: from the king stud to the doorstep), at
## several leans across it and turns into the room, dropped there, and at knee height wedged fast (nothing stirs
## it): you're out within 8 s, and it's still there, solid.
func test_out_the_shack_door_past_a_stick_across_it() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	var door := m.shack.door_rect
	var mid := door.get_center().x
	# [lean from level across the doorway, turn about the upright, its middle's height over the floor, m in from the face]
	for c: Array in [[0.0, 0.0, 0.4, 0.2, true], [10.0, 0.0, 0.4, 0.2, true], [0.0, 15.0, 0.4, 0.3, true], [0.0, 0.0, 0.35, 0.2], [20.0, 0.0, 0.4, 0.2], [37.0, 0.0, 0.45, 0.2], [-37.0, 0.0, 0.45, 0.2],
			[50.0, 0.0, 0.55, 0.2], [-50.0, 0.0, 0.55, 0.2], [30.0, 25.0, 0.4, 0.25], [-30.0, -25.0, 0.4, 0.25]]:
		var stick := RigidBody3D.new()
		stick.collision_layer = Layers.WORLD
		stick.collision_mask = Layers.WORLD | Layers.PEOPLE | Layers.BODY_PARTS
		stick.mass = 4.0
		stick.add_to_group(&"rubble")
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.25, 0.09, 0.05)
		cs.shape = box
		stick.add_child(cs)
		holder.add_child(stick)
		if c.size() > 4:
			stick.freeze = true
		stick.global_transform = m.shack.global_transform * Transform3D(
				Basis(Vector3.UP, deg_to_rad(c[1])) * Basis(Vector3.BACK, deg_to_rad(c[0])),
				Vector3(mid, m.shack.floor_top + float(c[2]), float(c[3])))  # (mid: the doorway's)
		var inside := m._local([mid, 1.6])
		inside.y = p.global_position.y
		var out := m.hideout._shack_door(3.0) - m.hideout._shack_door(0.0)
		out.y = 0.0
		_put(inside, inside + out.normalized() * 3.0 + Vector3.UP * 1.5)
		await physics_frames(60)
		var lay := m.shack.global_transform.affine_inverse() * stick.global_position
		Input.action_press(&"move_forward")
		var got_out := await wait_until(func() -> bool: return (m.shack.global_transform.affine_inverse() * p.global_position).z < -0.6, 60 * 8)
		var against := _against(p)
		Input.action_release(&"move_forward")
		check(got_out, "a stick leant %s, turned %s (lay at %s): out within 8 s (you %s, stick %s, against %s)" % [c[0], c[1], lay,
				m.shack.global_transform.affine_inverse() * p.global_position, m.shack.global_transform.affine_inverse() * stick.global_position, against])
		await physics_frames(20)
		# (Clear of it for certain: a loose one can come out with you, under your boots, let through till you're off it.)
		_put(p.global_position + out.normalized() * 2.5)
		await physics_frames(5)
		check(not p.wading_through(stick), "a stick leant %s, turned %s: clear of it, it's solid to you (you %s, stick %s)" % [c[0], c[1],
				m.shack.global_transform.affine_inverse() * p.global_position, m.shack.global_transform.affine_inverse() * stick.global_position])
		check(p.wounds.physiology.broken.is_empty(), "nothing of yours broken (%s)" % [p.wounds.physiology.broken])
		stick.queue_free()
		await physics_frames(3)


## Fault 4: carried to the horses, the ride's card: he's off your shoulder at the card (on his horse), nothing's
## said over it, and in town you're not carrying him.
func test_the_rides_card_takes_kett_off_your_shoulder() -> void:
	var m := await _start()
	if m == null or not await _bound_and_down(m):
		return
	var p := _player()
	m.kett.physiology.bind_up(&"thigh_l")  # (bleeding bound: the ride isn't held for it)
	m.kett.physiology.bind_up(&"thigh_r")
	m._to_horses()
	await physics_frames(5)
	var at := m.kett.global_position
	_put(Vector3(at.x + 0.6, p.global_position.y, at.z), PlayerCarry.collar(m.kett))
	await physics_frames(3)
	check(p.carry.take(m.kett), "you take him up")
	await physics_frames(30)
	# Out the door by the keys, as you'd go (#2208's red, on CI only: `_shack_door` is at the ground's height,
	# 0.3 m under the shack's floor, so set down a step at a time toward it you were put into the floor's boards
	# every step and pushed out of them; where the bodies lay as CI's did that was aside, and you stood in the
	# shack till the wait ran out: no card. The same words both times, t 63.42).
	var inv := m.shack.global_transform.affine_inverse()
	var out := m.hideout._shack_door(3.0) - m.hideout._shack_door(0.0)
	out.y = 0.0
	var inside := m._local([2.1, 1.0])
	inside.y = p.global_position.y
	_put(inside, inside + out.normalized() * 3.0 + Vector3.UP * 1.5)
	await physics_frames(10)
	Input.action_press(&"move_forward")
	var got_out := await wait_until(func() -> bool: return (inv * p.global_position).z < -1.0, 60 * 10)
	var against := _against(p)
	Input.action_release(&"move_forward")
	check(got_out, "out the door with him on your shoulder within 10 s (you %s, against %s)" % [inv * p.global_position, against])
	check(p.carry.carrying(m.kett), "he's on your shoulder outside")
	var line_at := m.horses_near(p.global_position)
	var near := line_at + (p.global_position - line_at).normalized() * 1.8  # (#1966: by a horse)
	near.y = NoJusticeHideout._ground(near.x, near.z)
	await _walk([near], true)
	check(NoJusticeCabin._flat(p.global_position, near) < 0.5, "by the horses (%.1f m off; you %s, against %s)" % [
			NoJusticeCabin._flat(p.global_position, near), inv * p.global_position, _against(p)])
	var rode := await wait_until(func() -> bool: return m.state in [&"ride", &"jail"], 60 * 40)
	check(rode, "the ride's card (%s; %s)" % [m.state, m.result()])
	check(not p.carry.carrying(m.kett), "off your shoulder at the card")
	shown.clear()
	await wait_until(func() -> bool: return m.state == &"jail", 60 * 30)
	check(not shown.any(func(x: String) -> bool: return x.contains("Not with a man") or x.contains("E: take him up")),
			"nothing said under the card (%s)" % [shown])
	check_eq(m.state, &"jail", "in town (%s)" % m.result())
	check(not p.carry.carrying(), "not carrying him in town")
	var kat := PlayerCarry.collar(m.kett)
	check(NoJusticeCabin._flat(kat, p.global_position) < 6.0, "he's there with you (%.1f m)" % NoJusticeCabin._flat(kat, p.global_position))


## What you're pressed against (for a failure's words).
func _against(p: Player) -> String:
	var out := []
	for k in p.get_slide_collision_count():
		var c := p.get_slide_collision(k).get_collider()
		var rb := c as RigidBody3D
		out.append("%s %s%s" % [c.name if c is Node else "?", c.get_class() if c else "", " %.0f kg rubble=%s" % [rb.mass, rb.is_in_group(&"rubble")] if rb else ""])
	return ", ".join(out)

