extends TestCase
## The arrest walk's faults from #1987's blind playtest (#2000, docs/playtests/2026-12-16-no-justice-arrest-walk.md):
## boxed in the storeroom's corner behind its door's leaf with Kett on your shoulder, and laid down through its
## board wall; two E prompts at once over him; the hint gone looking down at him from 1.9 m; locked up while he
## stood behind you outside the jail; boxed in behind the kicked front leaf's hinge side.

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


## Fault 1: in the storeroom's corner where Kett hides (the partition before you, its door's leaf to your side, the
## siding the other): laid down facing the partition he's laid in the storeroom, not through its boards; taken up
## again and walked at the partition, you're taken round the leaf's end and out through its doorway with him.
func test_out_of_the_store_corner_with_kett_on_your_shoulder() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	var k := m.kett
	_put(m._local([2.1, 0.6]), m._local([1.35, 1.3]))
	await physics_frames(5)
	check(await _walk_keys(m, [[1.35, 1.3], [1.3, 3.0], [1.15, 4.4]], 10.0), "down the lane to the storeroom's door")
	m._open_store("by E")
	await physics_frames(5)
	p.wounds._arrest(k)
	await physics_frames(5)
	_thighs(m)
	if not k.limp:
		k.go_limp()
	await physics_frames(120)
	check(PlayerCarry.is_down(k), "he's down")
	check(await _walk_keys(m, [[1.15, 5.6], [0.9, 6.25], [0.35, 6.0], [0.35, 5.5]], 12.0), "in behind the leaf (%s)" % _here(m))
	_face(PlayerCarry.collar(k))
	await physics_frames(10)
	check_eq(p.carry.use(), &"took", "E takes him up (%s)" % _here(m))
	await physics_frames(40)
	# Facing the partition, a hand off it: laid on this side.
	_put(m._local([0.4, 5.35]))
	p.rotation.y = 0.0  # (the shack's front: the partition's before you)
	await physics_frames(10)
	p.carry.drop()
	await physics_frames(60)
	var laid := PlayerCarry.collar(k)
	check(m.hideout.in_storeroom(laid), "laid in the storeroom, not through its wall (%s)" % (m.shack.global_transform.affine_inverse() * laid))
	var out_of_it := []
	for sid: StringName in k.parts:
		var at := m.shack.global_transform.affine_inverse() * (k.parts[sid] as Node3D).global_position
		if at.z < 5.0 or at.z > 6.45 or at.x < 0.05:
			out_of_it.append("%s %s" % [sid, at])
	check(out_of_it.is_empty(), "all of him on your side of its walls (%s)" % [out_of_it])
	_face(PlayerCarry.collar(k))
	await physics_frames(10)
	check_eq(p.carry.use(), &"took", "taken up again")
	await physics_frames(40)
	_put(m._local([0.4, 5.35]))
	p.rotation.y = 0.0
	await physics_frames(10)
	Input.action_press(&"move_forward")
	var out := await wait_until(func() -> bool: return _here(m).z < 4.6, 60 * 10)
	Input.action_release(&"move_forward")
	check(out, "walked at the partition, round the leaf and out through its doorway within 10 s (you %s, against %s)" % [_here(m), _against(p)])
	check(p.carry.carrying(k), "still on your shoulder")


## #2006 (CI: laid in the corner, a hand 0.4 m through the storeroom's west wall): put down there eight ways (where
## you stand, a hand either way, and which way you face, 20 degrees either way of the partition), all of him on
## your side of its walls each time: laid out straight along it, not folded as he hung (a hung fold's sprawl
## settles differently run to run).
func test_laid_down_in_the_store_corner_eight_ways() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	var k := m.kett
	_put(m._local([2.1, 0.6]), m._local([1.35, 1.3]))
	await physics_frames(5)
	check(await _walk_keys(m, [[1.35, 1.3], [1.3, 3.0], [1.15, 4.4]], 10.0), "down the lane to the storeroom's door")
	m._open_store("by E")
	await physics_frames(5)
	p.wounds._arrest(k)
	await physics_frames(5)
	_thighs(m)
	if not k.limp:
		k.go_limp()
	await physics_frames(120)
	check(await _walk_keys(m, [[1.15, 5.6], [0.9, 6.25], [0.35, 6.0], [0.35, 5.5]], 12.0), "in behind the leaf (%s)" % _here(m))
	var out_of_it := []
	for i in 8:
		_face(PlayerCarry.collar(k))
		await physics_frames(10)
		if p.carry.use() != &"took":
			# (Laid along the storeroom, a step from where you stood: by his neck, toward its middle.)
			var cl := m.shack.global_transform.affine_inverse() * PlayerCarry.collar(k)
			_put(m._local([clampf(cl.x, 0.4, 3.0), clampf(cl.z - 0.55, 5.35, 6.0)]))
			_face(PlayerCarry.collar(k))
			await physics_frames(10)
			p.carry.use()
		check(p.carry.carrying(k), "taken up (%d: %s)" % [i, _here(m)])
		await physics_frames(20 + 9 * i)
		_put(m._local([0.33 + 0.03 * (i % 5), 5.3 + 0.03 * (i % 3)]))
		p.rotation.y = deg_to_rad(-20.0 + 40.0 * float(i) / 7.0)
		await physics_frames(10)
		p.carry.drop()
		await physics_frames(60)
		for sid: StringName in k.parts:
			var at := m.shack.global_transform.affine_inverse() * (k.parts[sid] as Node3D).global_position
			if at.z < 5.0 or at.z > 6.45 or at.x < 0.05:
				out_of_it.append("%d: %s %s" % [i, sid, at])
	check(out_of_it.is_empty(), "all of him on your side of its walls each time (%s)" % [out_of_it.slice(0, 4)])

## Fault 2: over him bound and down, by the front room's bench and chairs, whichever way you face: never two E
## prompts on the screen at once; the bind's "E: take him up" goes once you have him.
func test_one_e_prompt_over_kett() -> void:
	var m := await _start()
	if m == null or not await _down_then_bound(m):
		return
	var p := _player()
	var k := m.kett
	check(p.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains("E: take him up")), "the bind says he can't walk (%s)" % [p.wounds._lines])
	var mid := ((k.parts[&"pelvis"] as Node3D).global_position)
	var most := 0
	var seen := []
	for r: float in [0.7, 1.2, 1.7]:
		for a: int in range(0, 360, 45):
			var at := mid + Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a))) * r
			if not m.hideout.in_shack(at) or m.hideout.in_storeroom(at):
				continue
			at.y = p.global_position.y
			for yaw: int in range(0, 360, 90):
				_put(at)
				p.rotation.y = deg_to_rad(yaw)
				for f in 4:
					await physics_frames(10)
					var es := _e_prompts(p)
					most = maxi(most, es.size())
					if es.size() > 1:
						seen.append(es)
	check(most <= 1, "one E prompt at a time (%s)" % [seen.slice(0, 3)])
	var at := mid + Vector3(0.7, 0.0, 0.0)
	at.y = p.global_position.y
	_put(at)
	_face(PlayerCarry.collar(k))
	await physics_frames(10)
	check_eq(p.carry.use(), &"took", "a tap takes him up")
	await physics_frames(5)
	check(_e_prompts(p).size() <= 1, "one E prompt with him on your shoulder (%s)" % [_e_prompts(p)])
	check(not _e_prompts(p).any(func(x: String) -> bool: return x.contains("take him up")), "nothing still says take him up (%s)" % [_e_prompts(p)])


## Fault 3: stood 1.9 m off him looking down at him (your crosshair on him): the hint stays up and E takes him.
func test_looking_down_at_him_from_1_9_m() -> void:
	var m := await _start()
	if m == null or not await _down_then_bound(m):
		return
	var p := _player()
	var k := m.kett
	p.wounds.clear_lines()
	var mid := (k.parts[&"pelvis"] as Node3D).global_position
	var spots := 0
	var his := 0
	for a: int in range(0, 360, 45):
		var at := mid + Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a))) * 1.9
		if not m.hideout.in_shack(at) or m.hideout.in_storeroom(at) or not PlayerCarry.point_clear(p, mid + Vector3.UP * 0.3):
			continue
		at.y = p.global_position.y
		_put(at)
		_face((k.parts[&"chest"] as Node3D).global_position)
		await physics_frames(5)
		if not PlayerCarry.reach_clear(p, k):
			continue
		spots += 1
		var kept := true
		for f in 12:
			await physics_frames(15)
			kept = kept and p.carry.man_here() == k and p.wounds.hint_up() == "E: take him up"
		if kept:
			his += 1
	check(spots >= 3, "spots 1.9 m off him in the room (%d)" % spots)
	check_eq(his, spots, "looking down at him from 1.9 m the hint stays up 3 s and E is his")
	check_eq(p.carry.use(), &"took", "and a tap takes him up")


## Fault 4: in town, Kett bound and following: you at the jail's door, he isn't locked up 1.8 m behind you; he's
## walked on to the door, and locked up there.
func test_kett_walked_to_the_jail_door() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	m._ride_back()
	var town := await wait_until(func() -> bool: return m.state == &"jail", 60 * 30)
	check(town, "in town (%s)" % m.result())
	if not town:
		return
	m.data.jail["lock_needs_e"] = false  # (the E at the door has its own test: test_no_justice_nj_fixes)
	var door := m._jail_local(m.data.jail.door)
	# You walk to the door; he comes behind you.
	await _walk([door + (p.global_position - door).normalized() * 2.0])
	var t := 0
	var kd := INF
	var first_kd := NoJusticeCabin._flat(m.kett.global_position, door)
	while t < 60 * 15 and not StoryState.has_fact("nojustice.jail"):
		kd = NoJusticeCabin._flat(m.kett.global_position, door)  # (the last before he's in his cell)
		await physics_frames(5)
		t += 5
	check(first_kd > 1.5, "he was behind you as you got to the door (%.1f m off it)" % first_kd)
	check(StoryState.has_fact("nojustice.jail"), "locked up (%s)" % m.result())
	check(kd < 1.3, "at the door himself when he's locked up (%.1f m off it)" % kd)


## Fault 4, down: he can't walk and you're at the door without him: not locked up; carried there, he is.
func test_kett_carried_to_the_jail_door() -> void:
	var m := await _start()
	if m == null or not await _down_then_bound(m):
		return
	var p := _player()
	m.kett.physiology.bind_up(&"thigh_l")
	m.kett.physiology.bind_up(&"thigh_r")
	m._ride_back()
	var town := await wait_until(func() -> bool: return m.state == &"jail", 60 * 30)
	check(town, "in town (%s)" % m.result())
	if not town:
		return
	var door := m._jail_local(m.data.jail.door)
	check(_shown_has("Carry him to the jail's door"), "told to carry him (%s)" % [shown.slice(-4)])
	_put(door + (p.global_position - door).normalized() * 1.5)
	await physics_frames(60 * 3)
	check(not StoryState.has_fact("nojustice.jail"), "not locked up while he lies back there")
	var at := PlayerCarry.collar(m.kett)
	_put(Vector3(at.x + 0.6, door.y, at.z))
	_face(at)
	await physics_frames(10)
	check_eq(p.carry.use(), &"took", "taken up")
	await _walk([door + (p.global_position - door).normalized() * 0.4])
	var jailed := await wait_until(func() -> bool: return StoryState.has_fact("nojustice.jail"), 60 * 5)
	check(jailed, "carried to the door, locked up (%s)" % m.result())


## Fault 5: Joe in the doorway, you off the door's middle on the kicked leaf's side: out within 12 s (#1987's
## test did the other side; on this one the leaf's end boxed you).
func test_out_the_shack_door_on_the_leafs_side() -> void:
	var m := await _start()
	if m == null or not await _in_and_given_up(m):
		return
	var p := _player()
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	await physics_frames(5)
	p.wounds._arrest(m.kett)
	await physics_frames(5)
	await _walk([m._local([1.15, 4.4]), m._local([1.3, 3.0]), m._local([1.6, 1.8])])
	m._to_horses()
	await physics_frames(5)
	m.kett_brain.follow = false  # (G again: he waits in the storeroom; this is the leaf and Joe in its doorway)
	m.kett.global_position = m._local([3.0, 5.8], 0.05)
	var h := m.hideout
	var out := (h._shack_door(3.0) - h._shack_door(0.0))
	out.y = 0.0
	out = out.normalized()
	for off: float in [0.3, 0.45, 0.6]:
		m.joe.global_position = m.shack.global_transform * Vector3(m.shack.width * 0.5, m.shack.floor_top + 0.05, 0.35)
		var inside := m._local([2.1 + off, 1.6])
		inside.y = p.global_position.y
		_put(inside, inside + out * 3.0 + Vector3.UP * 1.5)
		await physics_frames(10)
		Input.action_press(&"move_forward")
		# (12 s: round the leaf's end is longer than the #1987 side's 8 s, and the kicked door's pieces lie on the sill.)
		var got_out := await wait_until(func() -> bool: return (m.shack.global_transform.affine_inverse() * p.global_position).z < -0.6, 60 * 12)
		var against := _against(p)
		Input.action_release(&"move_forward")
		await physics_frames(20)
		check(got_out, "%.2f m off the door's middle on the leaf's side: out within 12 s (you %s, Joe %s, against %s)" % [off,
				_here(m), m.shack.global_transform.affine_inverse() * m.joe.global_position, against])
		await physics_frames(20)


## Given up; down in the front room by its bench and chairs (his thighs shot), then bound (BOUND_DOWN_LINE).
func _down_then_bound(m: NoJusticeCabin) -> bool:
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


