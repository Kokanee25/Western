extends TestCase
## The cast holds between the acts (#1526, #1069; the whole-slice playtest docs/playtests/2026-12-03-slice-whole.md
## "People and bodies don't hold between the acts"): one sheriff, one doctor, the facts saying where people are.
## a. The road's sheriff at the doctor's is got inside before "The doctor takes him in" (you carry him in, or
##    the doctor does it out of your view, else under the end card); never left in the street.
## b. One sheriff: the road's man IS day 2's dying sheriff (no second one); a knock on day 2 never replays
##    day 1's taking in.
## c. Bodies where the facts say: Earl laid at the doctor's goes to the undertaker's overnight; the sheriff
##    from the cot to the undertaker's once he's dead and you're gone; the wife and the doctor home.
## d/e. The widow walks to the grave with the mourners before the service; nobody pops in in your view.

const SHERIFF_MODEL := &"sean_s3_talking"
const DOCTOR_MODEL := &"doctor_s2_talking"

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]
var shown: Array[String] = []


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	said.clear()
	shown.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	Input.action_release(&"interact")
	StoryState.clear()
	ValleyFolk.murder_auto = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var p := _player()
	p.wounds.shown.connect(func(text: String) -> void: shown.append(text))


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(day: int, h: float, frames := 30) -> void:
	_clock().day = day
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(frames)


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


## Bodies of a model in the world (alive or dead, limp or not).
func _bodies(model: StringName) -> Array:
	var out: Array = []
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		var m := n as HumanBody
		if m != null and is_instance_valid(m) and not m.is_queued_for_deletion() and m.body_model == model and m.is_inside_tree():
			out.append(m)
	return out


## The road played the card's way (E by his horse) to the doctor's, the doctor's words said: `take_in`.
func _road_to_the_doctors() -> SheriffOnRoad:
	await _valley()
	var m := Moment.start_named(&"the_sheriff", valley, null, {"pace": 0.1}) as SheriffOnRoad
	await physics_frames(10)
	var p := m.player()
	_put(m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 5), "he asks")
	_put(m.horse.global_position + Vector3(1.5, 0, 0))
	await physics_frames(2)
	await _tap_e()
	check(m.taken, "E by his horse: taken in")
	var there := await wait_until(func() -> bool: return m.state == &"take_in" or m.done, 60 * 30)
	check(there and m.state == &"take_in", "at the doctor's, his words said, to get him inside (%s %s)" % [m.state, m.timeline.slice(-4)])
	check(p != null, "you")
	return m


## a. Watching him: not in till he's in; the end card's words only then; then he's inside.
func test_a_the_sheriff_isnt_left_in_the_street_while_you_watch() -> void:
	var m := await _road_to_the_doctors()
	if m == null or m.done:
		return
	var p := _player()
	var street_at := m._sheriff_at()
	_put(street_at + Vector3(-2.0, 0.0, 0.0), street_at)  # stood over him, looking at him
	check(shown.any(func(x: String) -> bool: return x.begins_with("Help Doc get him inside")), "you're asked to help (%s)" % [shown])
	await physics_frames(60 * 2)
	check(not m.handed_in and not m.done, "not in while you watch, and not said to be (%s)" % [m.timeline.slice(-3)])
	check(not m.card_up() or not m._card_label.text.contains("The doctor takes him in"), "no 'The doctor takes him in' yet")
	check(m.sheriff != null and m.sheriff.global_position.distance_to(p.global_position) < 4.0, "he's where you see him")
	var over := await wait_until(func() -> bool: return m.done, 60 * 10)
	check(over and m.handed_in and m.taken_in_by == &"doctor", "the doctor gets him in, under the end card (%s)" % [m.timeline.slice(-4)])
	check(m.card_up() and m._card_label.text.contains("The doctor takes him in"), "the card says so now")
	_check_inside(m)


## a. You carry him in: past the doctor's door and let go, he's in, and it's yours.
func test_a_you_carry_him_in() -> void:
	var m := await _road_to_the_doctors()
	if m == null or m.done:
		return
	var p := _player()
	var collar := PlayerCarry.collar(m.sheriff)
	_put(collar + (p.global_position - collar).normalized() * 0.8 * Vector3(1, 0, 1), collar)
	await _tap_e()
	check(p.carry.carrying(m.sheriff), "over your shoulder (%s)" % p.carry.report())
	var f := valley.folk
	var b: Node3D = valley.buildings.get("doctor")
	var inside := b.global_transform * Vector3(4.7, 0.95, 3.0)
	_put(inside)
	await physics_frames(5)
	check(not m.handed_in, "not in while he's over your shoulder")
	await _tap_e()  # E: put him down
	var over := await wait_until(func() -> bool: return m.done, 60 * 5)
	check(over and m.taken_in_by == &"you", "carried in and let go: in, by you (%s)" % [m.timeline.slice(-4)])
	check(f.past_door(&"doctor", inside), "(where you laid him is inside)")
	_check_inside(m)


## a. You walk off: he's got in out of your view, no card needed.
func test_a_the_doctor_gets_him_in_when_you_go() -> void:
	var m := await _road_to_the_doctors()
	if m == null or m.done:
		return
	var at := m._sheriff_at()
	_put(at + Vector3(0.0, 0.0, 60.0), at + Vector3(0.0, 0.0, 120.0))  # off, your back to him
	var over := await wait_until(func() -> bool: return m.done, 60 * 12)
	check(over and m.taken_in_by == &"doctor", "the doctor's had him in (%s)" % [m.timeline.slice(-4)])
	_check_inside(m)


func _check_inside(m: SheriffOnRoad) -> void:
	var f := valley.folk
	var man := f.folk_man(&"dying_sheriff")
	check(man != null and man == m.sheriff, "the town's dying sheriff is the road's man now")
	if man == null:
		return
	check(f.past_door(&"doctor", ValleyFolk._body_at(man)), "inside the doctor's, not in the street")
	check_eq(_bodies(SHERIFF_MODEL).size(), 1, "one sheriff in the world")
	check(f.state.get(&"doctor") != &"called", "the doctor's back to his day (%s)" % f.state.get(&"doctor"))
	check(_bodies(DOCTOR_MODEL).size() <= 1, "one doctor (%d)" % _bodies(DOCTOR_MODEL).size())


## b. Day 2: a knock at the doctor's never takes him in again, and his last day is his: one sheriff,
## one doctor in the house, his body the road's.
func test_b_one_sheriff_on_day_two() -> void:
	var m := await _road_to_the_doctors()
	if m == null or m.done:
		return
	var at := m._sheriff_at()
	_put(at + Vector3(0.0, 0.0, 60.0), at + Vector3(0.0, 0.0, 120.0))
	await wait_until(func() -> bool: return m.done, 60 * 12)
	var road_man := m.sheriff
	var lost := road_man.physiology.blood_loss() if road_man else -1.0
	var f := valley.folk
	for k: String in ["nolaw.murder", "nolaw.seen_from"]:
		StoryState.set_fact(k, "done" if k == "nolaw.murder" else "table", 1, 22.5)
	# Day 2, before the runner: you knock at the doctor's door.
	await _at(2, 7.0, 30)
	check(road_man != null and is_instance_valid(road_man) and road_man.physiology.alive, "he's lived the night (the doctor's work)")
	var before := f.taken_in.size()
	var had := shown.size()
	var door := f.places.at(&"doctor")
	_put(door + Vector3(0.0, 0.0, -1.2) * signf(door.z if door.z != 0.0 else 1.0), door)
	f.knock(&"doctor", _player(), door)
	await physics_frames(60 * 3)
	var after: Array = shown.slice(had)
	check(not after.has("The doctor takes him in."), "a knock doesn't take him in again (%s)" % [after])
	check(not after.any(func(x: String) -> bool: return x.contains("the doctor's coming")), "nor replay the night's knock (%s)" % [after])
	check_eq(f.taken_in.size(), before, "taken in once")
	# His last day: the road's man on the cot.
	await _at(2, 8.0, 30)
	var s := f.sheriff_scene as SheriffDies
	check(s != null, "the sheriff's last day starts")
	if s == null:
		return
	check(s.from_road and s.sheriff == road_man, "the road's sheriff is the deathbed's (%s)" % [s.result().get("sheriff")])
	check_near(s.sheriff.physiology.blood_loss(), lost, 0.02, "his own body: what he lost on the road")
	check_eq(_bodies(SHERIFF_MODEL).size(), 1, "one sheriff")
	check_eq(_bodies(DOCTOR_MODEL).size(), 1, "one doctor")
	check(s.hold != null and s.hold.on and s.hold.cast.has(s.doctor) and s.hold.cast.has(s.wife), "the scene holds its cast (SceneHold, #1069: %s)" % [s.hold.report() if s.hold else {}])


## c. Earl, carried to the doctor's and laid out there, is at the undertaker's by morning; the sheriff
## dead, his body goes to the undertaker's once you're gone, and the wife and the doctor home.
func test_c_bodies_go_where_the_facts_say() -> void:
	await _valley()
	var f := valley.folk
	ValleyFolk.murder_auto = false
	await _at(1, 21.0, 60)
	var earl := f.folk_man(&"earl")
	check(earl != null, "Earl at the table")
	if earl == null:
		return
	earl.physiology._die(&"blood_loss")
	earl.go_limp()
	await physics_frames(4)
	var b: Node3D = valley.buildings.get("doctor")
	f.lay_out(&"earl", &"doctor", b.global_transform * Vector3(6.7, 1.05, 2.6))
	for kv: Array in [["nolaw.murder", "done"], ["nolaw.seen_from", "table"], ["nolaw.carried_earl", "yes"],
			["nolaw.earl_died", "door"], ["nolaw.earl", "doctor's"]]:
		StoryState.set_fact(kv[0], kv[1], 1, 23.0)
	ValleyFolk.murder_auto = true
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))  # in the street, your back to the doctor's
	await _at(2, 5.5, 30)
	check(f.folk_man(&"earl") == null and f.gone_for_good.has(&"earl"), "Earl's at the undertaker's by morning (%s)" % f.state.get(&"earl"))
	check_eq(StoryState.get_fact("nolaw.earl"), "undertaker", "the facts say so")
	# The sheriff's last day, played to its end (the deathbed's own test hears the lines).
	var s := f.start_sheriff_dies({"care": "good", "pace": 0.1}) as SheriffDies
	await physics_frames(5)
	_put(s._local(s.data.you_spot), s.cot.global_position)
	s._go(&"room")
	s._beats = s._beat_list()
	var over := await wait_until(func() -> bool:
		if s._wait == &"answer":
			s._answered("nod")
		elif s._wait == &"hold":
			s._wait_t = 99.0
		return s.done, 60 * 90)
	check(over and StoryState.get_fact("nolaw.sheriff") == "dead", "he dies (%s)" % [s.result().get("timeline")])
	check(s.body_gone == false, "his body's there while you're by it")
	await physics_frames(60 * 8)
	check(not s.body_gone and f.folk_man(&"dying_sheriff") != null, "nobody's taken from under your eyes (%s)" % [s.result().get("timeline")])
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))
	var gone := await wait_until(func() -> bool: return s.body_gone and s._wife_gone and s._doctor_gone, 60 * 12)
	check(gone, "you gone: his body to the undertaker's, the wife and the doctor home (%s)" % [s.result().get("timeline")])
	check(f.gone_for_good.has(&"dying_sheriff") and f.folk_man(&"dying_sheriff") == null, "his body's at the undertaker's")
	check_eq(StoryState.get_fact("nolaw.sheriff_body"), "undertaker", "the facts say so")
	check(f._waiting.has(&"wife") and f.state.get(&"doctor") != &"act", "the wife waits at home, the doctor's on his day (%s)" % f.state.get(&"doctor"))
	check(s.hold == null or not s.hold.on, "the scene's let its cast go")


## d/e. The day of the funeral, you up at the grave from before they set out, the clock at its own rate:
## the widow walks up with the mourners and nobody appears or jumps in your view; then you go off (the
## rest are at their places only where you can't see), and back at the service's hour the widow's at the
## grave, and the Baron's "ma'am" is to her, stood by her.
func test_d_e_the_widow_walks_to_the_grave_and_nobody_pops() -> void:
	await _valley()
	var f := valley.folk
	# (the sheriff dead on day 2, a Sunday: the funeral Monday's, #1832)
	StoryState.set_fact("nolaw.murder", "done", 1, 22.0)
	for k: String in ["nolaw.morning", "nolaw.deputy"]:
		StoryState.set_fact(k, true, 2, 8.0)
	StoryState.set_fact("nolaw.sheriff", "dead", 2, 9.0)
	var g: Array = f._funeral_data.grave
	var grave := Vector3(float(g[0]), f.ground(float(g[0]), float(g[1])), float(g[1]))
	var fd := f._funeral_data
	var start := float((fd.hours as Array)[0])
	var from := start - float(fd.get("gather_h", 0.0))
	await _at(3, from - 0.1, 10)
	check(f.funeral == null, "not yet")
	# Stood by the grave, looking down the lane they come up.
	var stand := grave + Vector3(0.0, 0.0, 6.0)
	_put(stand, grave + Vector3(30.0, 0.0, 60.0))
	await _at(3, from + 0.01, 10)
	var m := f.funeral as Funeral
	check(m != null and m.state == &"gather", "they set out before the service (%s)" % [m.result() if m else {}])
	if m == null:
		return
	var last := {}
	var pops: Array = []
	var p := _player()
	var c := _clock()
	var per_frame := 1.0 / (PhysiologyTuning.new().game_hour_seconds * 60.0)
	var wife_from := Vector3.INF
	var watch := func() -> void:
		c.set_time(c.time_of_day + per_frame)
		for id: StringName in m.men:
			var man := m.man(id)
			if man == null:
				continue
			var at := man.global_position
			var near := at.distance_to(p.global_position) < 60.0
			if last.has(id) and near and (last[id] as Vector3).distance_to(at) > 2.5:
				pops.append([id, last[id], at])
			elif not last.has(id) and near:
				pops.append([id, "in", at])
			last[id] = at
	for i in 60 * 40:
		watch.call()
		if wife_from == Vector3.INF and m.man(&"wife") != null:
			wife_from = m.man(&"wife").global_position
		await physics_frames(1)
	check(pops.is_empty(), "nobody popped in or jumped in your view (%s)" % [pops])
	var wife := m.man(&"wife")
	check(wife != null and wife_from != Vector3.INF, "the widow's out and on her way")
	if wife == null:
		return
	var walked := Funeral._flat(wife_from, grave) - Funeral._flat(wife.global_position, grave)
	check(walked > 15.0, "she walks toward the grave (%.1f m nearer)" % walked)
	check(m.state == &"gather", "no service before its hour")
	# You go down into town, your back to the hill; back up at its hour.
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))
	await _at(3, start - 0.05, 60)
	_put(stand, grave)
	await _at(3, start + 0.01, 10)
	var served := await wait_until(func() -> bool: return m.state != &"gather", 60 * 60)
	check(served, "the service begins (%s, %.2f)" % [m.state, c.time_of_day])
	wife = m.man(&"wife")
	check(wife != null and Funeral._flat(wife.global_position, m.spot(m._spot_xz(&"wife"))) < 1.5, "the widow at her place by the grave")
	m.opts["pace"] = 0.3
	var offered := await wait_until(func() -> bool: return said.any(func(x: Array) -> bool: return x[0] == "baron" and String(x[1]).contains("ma'am")), 60 * 120)
	check(offered, "the Baron's offer (%s)" % [said.slice(-4)])
	var baron := m.man(&"baron")
	check(baron != null and wife != null and Funeral._flat(baron.global_position, wife.global_position) < 4.0, "to her, by her")
	var answered := await wait_until(func() -> bool: return said.any(func(x: Array) -> bool: return x[0] == "wife"), 60 * 30)
	check(answered, "she answers him (%s)" % [said.slice(-4)])
