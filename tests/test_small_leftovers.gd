extends TestCase
## Day 1's and day 2's small leftovers (#1985: #1944's replay and #1850's critic), each in the headless
## valley: the horse at home on Day 2, a key's hint under talk, Ctrl+T's fast clock at the night's scene.

var holder: Node
var valley: ValleyWorld
var shown: Array[String] = []


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	shown.clear()


func after_each() -> void:
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_shown(text: String) -> void:
	shown.append(text)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return get_tree().get_first_node_in_group(&"day_cycle") as DayCycle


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


## 1. Day 2 at home (#1944's replay): the sheriff's last day is on (the runner's to find you in town) and
## the horse said "Not now: there's something here to see through". Riding in is the way to him: the
## list lets you go from home; once you're at the doctor's door the scene keeps you.
func test_day_two_rides_from_home() -> void:
	await _valley()
	var m := valley.folk.start_sheriff_dies({"set_up": true, "care": "good"}) as SheriffDies
	check(m != null and not m.done, "the sheriff's last day is on")
	if m == null:
		return
	var p := _player()
	var ride := valley.ride
	check(ride != null and ride.spots.has("harlan_homestead"), "your place is on the list")
	if ride == null or not ride.spots.has("harlan_homestead"):
		return
	p.global_position = (ride.spots["harlan_homestead"].stand as Vector3) + Vector3.UP * 0.3
	p.velocity = Vector3.ZERO
	await physics_frames(10)
	check_eq(m.state, &"send", "no runner at home: still to send")
	check_eq(ride.refusal(), "", "the horse goes from home on Day 2")
	m._go(&"lead")
	check(ride.refusal() != "", "led in at the doctor's: you stay for it (%s)" % ride.refusal())


## 4. A key's hint while men talk (#1944's replay: prompts hidden while anyone talks; Cues: both must be
## readable): the screen's three lines full of talk, the door's hint still comes, on its own line, and the
## talk's still there.
func test_a_hint_shows_under_talk() -> void:
	await _valley()
	var w := _player().wounds
	w.clear_lines()
	for i in 4:
		w._show("Earl: \"Line %d of the quarrel, and it goes on a while.\"" % i, 6.0, false, false, true)
	w._held = 3.0  # a scene's line keeping talk off, as #1873's
	check(w._lines.size() >= PlayerWounds.MAX_LINES, "the screen's full of talk (%d)" % w._lines.size())
	check(w.hint("E: open the door", 1.2), "the hint is shown")
	check_eq(w.hint_up(), "E: open the door", "on its own line")
	check(w._message.text.contains("Line 0"), "the talk's still up (%s)" % w._message.text)
	check(not w._message.text.contains("E: open"), "never in place of what's said")
	await physics_frames(30)
	check_eq(w.hint_up(), "E: open the door", "still up after half a second")
	shown.clear()
	for i in 60:
		w.hint("E: open the door", 1.2)
		await physics_frames(1)
	check_eq(shown.size(), 0, "renewed while up: said once (%d)" % shown.size())
	await physics_frames(60 * 3)
	check_eq(w.hint_up(), "", "gone when not renewed")


## 6. Ctrl+T past dusk (#1850's critic: one press of x30 took noon to dark and the night's scene played
## with Harlan in the street): the key's fast clock comes back to x1 at the night's scene's start, and
## inside its window it won't run fast; the hour key stops there too. After the night, it runs on.
func test_the_fast_clock_stops_for_the_nights_scene() -> void:
	await _valley()
	var c := _clock()
	c.set_time(19.0)
	c.set_held(false)
	c.set_time_scale(1.0)
	c.cycle_time_scale()  # x1 -> x30, as Ctrl+T
	check(c.fast_by_key and c.time_scale > 1.0, "x%s by the key" % c.time_scale)
	var ok := await wait_until(func() -> bool: return c.time_scale <= 1.0, 60 * 120)
	check(ok, "back to x1 (%s)" % c.get_clock_text())
	check(absf(c.time_of_day - 20.0) < 0.02, "at the scene's start, 20:00 (%s)" % c.get_clock_text())
	check(c.describe_speed().contains("New Occidental"), "the toast says why: %s" % c.describe_speed())
	check(not StoryState.has_fact("nolaw.murder"), "the scene isn't played past")
	c.cycle_time_scale()  # x30 again, inside its window
	await physics_frames(3)
	check(c.time_scale <= 1.0 and c.time_of_day < 20.05, "inside the window it won't run fast (%s, x%s)" % [c.get_clock_text(), c.time_scale])
	c.set_time(14.0)
	c.next_hour_stop()
	c.next_hour_stop()
	c.next_hour_stop()
	c.next_hour_stop()
	check(c.time_of_day <= 20.01 or c.time_of_day < 14.0, "the hour key no further than the scene (%s)" % c.get_clock_text())
	StoryState.set_fact("nolaw.murder", "done")
	c.set_time(19.0)
	c.cycle_time_scale()
	await physics_frames(60)
	check(c.time_scale > 1.0, "the night over, it runs fast past 20:00 (%s, x%s)" % [c.get_clock_text(), c.time_scale])


func _put(at: Vector3, toward := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if toward != Vector3.INF:
		p.rotation.y = atan2(-(toward.x - at.x), -(toward.z - at.z))


func _tap_e() -> void:
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(3)


## Walked (your own keys, no teleport) to each point in turn; true if you got to the last.
func _walk(pts: Array, most_s := 12.0) -> bool:
	var p := _player()
	for q: Vector3 in pts:
		var t := 0.0
		Input.action_press(&"move_forward")
		while Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() > 0.4 and t < most_s:
			p.rotation.y = atan2(-(q.x - p.global_position.x), -(q.z - p.global_position.z))
			await physics_frames(1)
			t += 1.0 / Engine.physics_ticks_per_second
		Input.action_release(&"move_forward")
		if t >= most_s:
			print("    stuck on the way to %s at %s" % [q, p.global_position])
			return false
	return true


## 5. The door carry (#1850's critic: E on the sheriff did "nothing", he was gone, no "let him down"):
## at the doctor's after his words, the key's hint says what E does, a tap takes him up and the hint
## says how to put him down (under the doctor's talk too), and you walk him in through the doctor's
## street door on your own feet (test_sheriff's fallback stepped you in) and let him down inside: in, by you.
func test_the_sheriff_carried_in_through_the_door() -> void:
	await _valley()
	var m := Moment.start_named(&"the_sheriff", valley, null, {"pace": 0.1}) as SheriffOnRoad
	await physics_frames(10)
	var p := _player()
	_put(m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he asks")
	_put(m.horse.global_position + Vector3(1.5, 0, 0))
	await physics_frames(2)
	await _tap_e()
	var there := await wait_until(func() -> bool: return m.state == &"take_in" or m.done, 60 * 30)
	check(there and m.state == &"take_in", "at the doctor's, to get him in (%s)" % m.state)
	if not there or m.done:
		return
	var collar := PlayerCarry.collar(m.sheriff)
	_put(collar + (p.global_position - collar).normalized() * 0.8 * Vector3(1, 0, 1), collar)
	await physics_frames(20)
	check_eq(p.wounds.hint_up(), "E: take him up", "the hint by him")
	await _tap_e()
	check(p.carry.carrying(m.sheriff), "over your shoulder (%s)" % p.carry.report())
	await physics_frames(60)
	check_eq(p.wounds.hint_up(), "E: put him down", "the hint while you have him")
	var door := valley.folk.door(&"doctor")
	var b: Node3D = valley.buildings.get("doctor")
	var inside := b.global_transform * Vector3(4.7, 0.95, 3.0)
	var out := door - inside
	out.y = 0.0
	out = out.normalized()
	var walked := await _walk([door + out * 1.5, door, inside], 20.0)
	check(walked and valley.folk.past_door(&"doctor", p.global_position), "walked in with him through the door (%s)" % p.global_position)
	check(p.carry.carrying(m.sheriff), "still on your shoulder")
	if not walked:
		return
	p.rotation.y = atan2(out.x, out.z)  # (turned from the door: E's the carry's, not a knock)
	await physics_frames(20)
	await _tap_e()
	var over := await wait_until(func() -> bool: return m.done, 60 * 10)
	check(over and m.taken_in_by == &"you", "let down inside: in, by you (%s)" % [m.timeline.slice(-4)])
	if not over:
		return
	# (#1879, played blind: on day 2 he spoke his last words from under the bed, his blanket laid out on it.)
	var man := valley.folk.folk_man(&"dying_sheriff")
	check(man != null and man.is_inside_tree(), "the town has him")
	if man == null:
		return
	var cot := m._made_cot as KitProp if m._made_cot else SheriffDies.room_cot(b, valley, JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/sheriff_dies.json")))
	await physics_frames(10)
	check(not PlayerGiveWay.upright(man), "a man in bed isn't one to nudge out of your way")
	p.give_way.nudge(man, Vector3.FORWARD)
	for part in 3:
		await physics_frames([10, 120, 120][part])
		print("  on the cot, +%d: %s" % [part, _lying(man, cot)])
		_check_on(man, cot, "let down inside (%d)" % part)
		if part == 1:
			(_clock() as DayCycle).pass_hours(12.0)
			Events.hours_passed.emit(12.0, &"sleep")
	# Off it some other way in the night, the scene has him back on it.
	man.go_limp()
	var floor_by: Vector3 = cot.global_transform * Vector3(1.2, 0.0, 0.2)
	ValleyFolk.move_body(man, floor_by + Vector3.UP * 0.3)
	await physics_frames(90)
	print("  thrown off it: %s" % _lying(man, cot))
	check(man.limp and absf((cot.global_transform.affine_inverse() * (man.parts[&"chest"] as Node3D).global_position).x) > 0.6,
			"off his bed, limp on the floor (%s)" % _lying(man, cot))
	SheriffDies.lay_on(man, cot)
	await physics_frames(60)
	check(not man.limp, "laid again, not limp")
	_check_on(man, cot, "laid on it again")


## 2. Doc's hall (#1944's replay: "Doc's open door blocks his hall"): the front office's door into the
## hall stands open, and hung on its east jamb it stood 0.3 m off the hall's east wall, across the
## surgery's door. Hung on its west jamb (config/buildings/doctor.json) it lies along the hall's west wall:
## from the street door you walk through the office into the hall, into the surgery and the dispensary, and
## down the hall to its end.
func test_doc_s_hall_is_clear() -> void:
	await _valley()
	_clock().set_time(14.0)
	var ds := Doors.find(get_tree())
	var leaf: DoorLeaf = null
	for d: DoorLeaf in ds.leaves:
		if String(d.id).begins_with("valley_doctor/office_back/"):
			leaf = d
	check(leaf != null and not leaf.is_shut(), "the office's door into the hall stands open")
	if leaf == null:
		return
	var xf := leaf.building.global_transform
	var tip: Vector3 = xf * (leaf.hinge + leaf.dir_at(leaf.deg) * leaf.width)
	var hinge: Vector3 = xf * leaf.hinge
	var dd := valley.folk.door(&"doctor")
	check(tip.x < dd.x - 0.3 and absf(tip.x - hinge.x) < 0.1, "along the hall's west wall (hinge %s, tip %s)" % [hinge, tip])
	var front := ds.door_of(&"doctor", dd)
	# The surgery's door (east), the dispensary's (west), the hall's end.
	for side: Vector3 in [Vector3(1.78, 0, -5.21), Vector3(-1.72, 0, -5.81), Vector3(0.05, 0, -14.0)]:
		_put(dd + Vector3(0, 0, 2.0), dd)
		if front != null and front.is_shut():
			ds.open(front, _player())
		await physics_frames(40)
		var ok := await _walk([dd + Vector3(-0.045, 0, -3.15), dd + Vector3(-0.02, 0, -4.15), dd + Vector3(0.03, 0, side.z if absf(side.x) > 1.0 else -8.5), dd + side])
		check(ok, "walked from the street door to %s" % (dd + side))


## 7. The wagon by the saloon (#1850's critic, at 1:20 am: "stuck fast against a wagon", W, A, S, D and
## Space moved nothing). Not found on main: from every spot you can stand by the two wagons on the run
## from the store to saloon B (the freight wagon and its team west of it, the buckboard by the hotel),
## on a 0.5 m grid round them, at night, you walk away (or, on the team's tongue, jump off).
func test_no_wagon_on_the_way_to_the_saloon_traps_you() -> void:
	await _valley()
	_clock().set_time(1.3)
	var p := _player()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.78
	var seen := 0
	for e: Dictionary in valley.street_dress.made:
		var w := e.node as Node3D
		if not String(e.what) in ["freight_wagon", "buckboard"] or w.global_position.x < -26.0 or w.global_position.x > 0.0:
			continue
		seen += 1
		var box := PropKit.bounds(PropKit.definition(StringName(e.what)))
		var centre: Vector3 = w.global_transform * box.get_center()
		var tried := 0
		var traps: Array = []
		var x := box.position.x - 3.0
		while x <= box.end.x + 0.6:
			var z := box.position.z - 0.9
			while z <= box.end.z + 0.9:
				var g: Vector3 = w.global_transform * Vector3(x, 0.0, z)
				var at := Vector3(g.x, valley.folk.ground(g.x, g.z) + 0.95, g.z)
				z += 0.5
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = shape
				q.transform = Transform3D(Basis(), at)
				q.collision_mask = p.collision_mask
				q.exclude = [p.get_rid()]
				if not World.space(p).intersect_shape(q, 1).is_empty():
					continue
				tried += 1
				if not await _gets_away(at, centre):
					traps.append(at)
			x += 0.5
		check(tried > 40 and traps.is_empty(), "%s at %s: %d spots, none holds you (%s)" % [e.what, w.global_position, tried, traps])
	check(seen >= 2, "the wagons west of saloon B (%d)" % seen)


## Walked away from `at` (four ways, then a jump each way): true once you've moved 0.3 m.
func _gets_away(at: Vector3, centre: Vector3) -> bool:
	var p := _player()
	var away := Vector2(at.x - centre.x, at.z - centre.z).angle()
	for jump in [false, true]:
		for k in 4:
			p.global_position = at
			p.velocity = Vector3.ZERO
			var dir := Vector3(cos(away + k * PI * 0.5), 0.0, sin(away + k * PI * 0.5))
			p.rotation.y = atan2(-dir.x, -dir.z)
			Input.action_press(&"move_forward")
			if jump:
				Input.action_press(&"jump")
				await physics_frames(6)
				Input.action_release(&"jump")
			await physics_frames(36)
			Input.action_release(&"move_forward")
			if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() > 0.3:
				return true
	return false


## Where he lies against the bed: his chest's and head's place in its own space.
func _lying(man: HumanBody, cot: KitProp) -> String:
	var inv := cot.global_transform.affine_inverse()
	return "chest %s head %s limp %s pose %s awake %s blood lost %.2f" % [inv * (man.parts[&"chest"] as Node3D).global_position,
			inv * (man.parts[&"head"] as Node3D).global_position, man.limp, man.pose, man.physiology.is_conscious(), man.physiology.blood_loss()]


func _check_on(man: HumanBody, cot: KitProp, when: String) -> void:
	var at := cot.global_transform.affine_inverse() * (man.parts[&"chest"] as Node3D).global_position
	check(absf(at.x) < 0.45 and at.y > 0.5, "%s: he's on the bed (%s)" % [when, _lying(man, cot)])
