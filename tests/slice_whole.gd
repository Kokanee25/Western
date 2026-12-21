extends TestCase
## The slice played whole (#1390; the Missions table, config/missions.json), shared by its two halves:
## test_slice_whole.gd (a plain start: the road, No Law's night by the clock, day 2, the funeral, the
## free evening, sleep) and test_slice_whole_load.gd (that evening's story, sleep, quit and load, No
## Justice's camp at 10:30 by the table, the hideout and the cabin): split at the sleep, each under a
## CI shard's time. At each seam: the facts the act set (its `sets`) and where the table says the
## story is (its next act's `needs`). The acts' own tests check each act's insides; these are about the
## joins. Set by hand, as each act's own test does: where your feet go, Earl's wound once Cody's ball is
## in and his death on the doctor's step, the hideout's crew put down once the fight's begun.

const SLOT := "test_slice_whole"
## The acts' beats this many times as long (the acts' own tests run them at 0.1-0.3).
const PACE := 0.25
## Earl's wound once Cody's ball's in (as test_no_law_carry: where the ball lands rides on how he fell).
const KNOWN_ML_S := 14.0
const KNOWN_LOST_ML := 300.0

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]
var stalls: Array = []
var seams: Array = []  # [where, day, hour, msec]: where the time goes, printed after


func before_each() -> void:
	_wipe()
	StoryState.wipe()
	Missions.forced = true
	Missions.again_on_load = &""
	ValleyFolk.murder_auto = true
	said.clear()
	stalls.clear()
	seams.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	print("  the seams (where, day, hour, s): %s" % [seams])
	if not stalls.is_empty():
		print("  walk stalls: %s" % [stalls])
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"interact", &"shove", &"kick"]:
		Input.action_release(a)
	var p := _player()
	if p:
		p.input_enabled = true
	Missions.forced = null
	Missions.again_on_load = &""
	ValleyFolk.murder_auto = true
	StoryState.wipe()
	SaveGame.pending = {}
	_wipe()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _wipe() -> void:
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SaveGame.path_of(SLOT) + ext):
			DirAccess.remove_absolute(SaveGame.path_of(SLOT) + ext)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[0] == id).map(func(s: Array) -> String: return s[1])


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _folk() -> ValleyFolk:
	return valley.folk


func _moments(kind: Variant) -> Array:
	return get_tree().get_nodes_in_group(&"moment").filter(func(n: Node) -> bool: return is_instance_of(n, kind) and not (n as Moment).done)


func _ids(due: Array) -> Array:
	return due.map(func(d: Dictionary) -> String: return String(d.id))


func _seam(where: String) -> void:
	var c := _clock() if valley != null and is_instance_valid(valley) else null
	seams.append([where, c.day if c else 0, snappedf(c.time_of_day, 0.01) if c else -1.0, Time.get_ticks_msec() / 1000])


## The clock on to `day` at `h` the way time passes (the hours each go by: dawn asks the table).
func _on_to(day: int, h: float, frames := 30) -> void:
	var c := _clock()
	var hours := float(day) * 24.0 + h - (float(c.day) * 24.0 + c.time_of_day)
	if hours > 0.0:
		c.pass_hours(hours)
		c.apply_visuals()
	await physics_frames(1)
	_folk()._look = 0.0
	await physics_frames(frames)


## The clock to `h` today and everyone at their posts.
func _at(h: float, frames := 60) -> void:
	_clock().set_time(h)
	await physics_frames(1)
	_folk()._look = 0.0
	await physics_frames(frames)


func _put(at: Vector3, look_at := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if look_at != Vector3.INF:
		var to := look_at - at
		p.rotation.y = atan2(-to.x, -to.z)


func _nod(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(0.0, -12.0 * k - p.get_pitch_degrees()))
		await physics_frames(3)


func _shake(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(12.0 * k, 0.0))
		await physics_frames(3)


## E, as the key's tap.
func _tap_e() -> void:
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(2)


func _press(action: StringName, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	ev.strength = 1.0 if down else 0.0
	Input.parse_input_event(ev)


## A wait's most frames for `s` seconds of the act (upper bounds: Joe's walks take their own time).
func _frames(s: float) -> int:
	return int(60.0 * s)


## Every fact an act's row says it sets that the story holds now (some are only set one way).
func _set_of(id: StringName) -> Array:
	return (Missions.act(id).sets as Array).filter(func(k: String) -> bool: return StoryState.has_fact(k))


# --- The road ---------------------------------------------------------------------------------------

## The table starts it; you nod, pack his wound and lead him in on his horse (as test_sheriff's well).
func _the_road() -> bool:
	var ok := await wait_until(func() -> bool: return not _moments(SheriffOnRoad).is_empty(), 60 * 3)
	check(ok, "a plain start: the table starts the road (%s)" % [valley.missions_started])
	if not ok:
		return false
	check_eq(valley.missions_started[0][2], &"the_sheriff", "the road, by the table")
	check_eq(valley.missions_started[0][3], "start", "at the start")
	var m := _moments(SheriffOnRoad)[0] as SheriffOnRoad
	m.pace = 0.1
	var p := m.player()
	check(p.lacks.has(&"revolver"), "unarmed on the road")
	_put(m._sheriff_at() + Vector3(1.0, 0, 0.6))
	check(await wait_until(func() -> bool: return m.asked, 60 * 30), "he hails you, then asks")
	await _nod(p)
	check_eq(m.answer, "nod", "you nod")
	# Kneel beside him and look at his wound (#1845: the press is at the wound, not anywhere by him).
	var belly: Vector3 = m.sheriff.parts[&"abdomen"].global_position
	_put(belly + Vector3(0.9, 0, 0))
	await physics_frames(2)
	var to := belly - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.add_look(Vector2(0.0, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - p.get_pitch_degrees()), false)
	await physics_frames(2)
	Input.action_press(&"interact")
	check(await wait_until(func() -> bool: return m.packed, 60 * 8), "packed and bound (%.1f s)" % m.pressed_s)
	Input.action_release(&"interact")
	await physics_frames(2)
	_put(m.horse.global_position + Vector3(1.5, 0, 0))
	await physics_frames(2)
	await _tap_e()
	check(m.taken, "E by his horse: taken in")
	# (#1845: the doctor comes to him, says his piece, then leads him in: as test_sheriff's well, 40 s;
	# #1874: then the sheriff's errand and the doctor's word on the cot before the card, so 60 s)
	var over := await wait_until(func() -> bool: return m.done, 60 * 60)
	check(over, "the doctor takes him (%s; %s)" % [m.state, m.timeline.slice(-4)])
	_seam("road done")
	# The seam: the road's facts, and the story on to No Law's night.
	check_eq(StoryState.get_fact("sheriff.care"), "good", "sheriff.care")
	check_eq(StoryState.get_fact("sheriff.answer"), "nod", "sheriff.answer")
	check_eq(StoryState.get_fact("sheriff.shook"), false, "sheriff.shook")
	check(_set_of(&"the_sheriff").size() >= 4, "the road set its facts (%s)" % [_set_of(&"the_sheriff")])
	check_eq(Missions.now(_clock().day), &"no_law_night", "the table: No Law's night next")
	check(Missions.due(&"start", 1).is_empty() and Missions.due(&"dawn", 1).is_empty(), "nothing more from the table today")
	return over


# --- No Law's night ---------------------------------------------------------------------------------

func _overlaps(p: Player, at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = p.collision.shape
	q.transform = Transform3D(Basis(), at) * p.collision.transform
	q.collision_mask = p.collision_mask
	q.exclude = [p.get_rid()]
	return not World.space(p).intersect_shape(q, 1).is_empty()


## You by `man`'s collar, facing it, where you can stand (test_no_law_carry's).
func _by(man: HumanBody) -> void:
	var p := _player()
	var c := PlayerCarry.collar(man)
	var off := Vector3(0.9, 0.0, 0.0)
	for k in 8:
		var o := Vector3(0.9, 0.0, 0.0).rotated(Vector3.UP, TAU * k / 8.0)
		var try := c + o
		try.y = _folk().floor_under(try.x, try.z, c.y - 0.3) + 0.05
		if not _overlaps(p, try):
			off = o
			break
	var at := c + off
	at.y = _folk().floor_under(at.x, at.z, c.y - 0.3) + 0.05
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(off.x, off.z)
	await physics_frames(2)


## Walk (the forward key, steered) by `way` to its end, stepping back and round when held with a man
## on your shoulder (test_no_law_carry's): false if it took over `max_s`.
## `replan` (optional, from where you are to the same end): taken after three dodges at one point
## (#1873: with Earl on your shoulder at the open stair's foot in saloon B, the route's next point was
## round the newel and the dodges went back and forth there for two minutes till he died).
func _walk(way: Array[Vector3], max_s: float, replan := Callable()) -> bool:
	var p := _player()
	var stuck := 0
	var dodges := 0  # (each one the other side and wider: #1568)
	var at_point := 0  # dodges at the point it's walking to now
	var point := way[0] if not way.is_empty() else Vector3.INF
	var last := p.global_position
	for i in int(max_s * 60.0):
		while not way.is_empty() and Vector2(p.global_position.x - way[0].x, p.global_position.z - way[0].z).length() < 0.6:
			way.pop_front()
		if way.is_empty():
			Input.action_release(&"move_forward")
			return true
		var to := way[0] - p.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		Input.action_press(&"move_forward")
		await physics_frames(1)
		if i % 60 == 59:
			stuck = stuck + 1 if p.global_position.distance_to(last) < 0.2 else 0
			last = p.global_position
			if stuck >= 1 and p.carry.carrying():
				Input.action_release(&"move_forward")
				Input.action_press(&"move_back")
				await physics_frames(20)
				Input.action_release(&"move_back")
				dodges += 1
				# Right, left, wider right, wider left...: by `stuck` it was always right (the step round
				# moves you, so `stuck` is back to 0 and never 2), and CI's walk went round the same three
				# points every 30 s for 200 s with Earl on your shoulder (#1568).
				var right := dodges % 2 == 1
				Input.action_press(&"move_right" if right else &"move_left")
				await physics_frames(mini(50 * ((dodges + 1) / 2), 150))
				Input.action_release(&"move_right" if right else &"move_left")
				at_point = at_point + 1 if not way.is_empty() and way[0] == point else 1
				point = way[0] if not way.is_empty() else Vector3.INF
				if at_point >= 3 and replan.is_valid():
					var stuck_on := point
					way = replan.call()
					# (not that point again: from where you are, the next one past it)
					while way.size() > 1 and Vector2(way[0].x - stuck_on.x, way[0].z - stuck_on.z).length() < 0.3:
						way.pop_front()
					at_point = 0
					point = way[0] if not way.is_empty() else Vector3.INF
			if stuck >= 10:
				stalls.append(["carry", p.global_position])
				break
	Input.action_release(&"move_forward")
	return false


## Earl's wound as test_no_law_carry makes it: a ball under the collarbone that doesn't clot, his head
## clear, so he talks on your shoulder.
func _known_wound(man: HumanBody) -> void:
	var ph := man.physiology
	ph.bleeds.clear()
	ph.cut.clear()
	ph.torn.clear()
	ph.lung_damage.clear()
	ph.airway_blood = false
	ph.brain_dead = false
	ph.concussion = 0.0
	ph.oxygen = 1.0
	ph.bleeds.append({"id": 0, "source": &"subclavian_r", "kind": &"artery", "segment": &"chest",
			"rate": KNOWN_ML_S, "clots": false, "clot": 1.0, "pressure": false, "tourniquet": false,
			"lost": 0.0, "limit": 99999.0})
	ph.blood_ml = ph.tuning.blood_ml - KNOWN_LOST_ML
	ph.wound_pain = 0.8
	ph.pain = 0.8
	ph.alive = true
	for w: Dictionary in man.wounds:
		if w.has("bleeds"):
			w.bleeds = [0]


## The night: in saloon B's bar room by the clock, the murder at its hour (nobody starts it but the
## folk's clock), Earl down and breathing, carried to the doctor's, laid out.
func _no_law_night() -> bool:
	var f := _folk()
	var p := _player()
	await _at(21.0)
	check(f.murder == null, "nothing before its hour")
	# You walk over to saloon B for the evening (put by the bar, as the no_law act's set-up does).
	var you := f.room_place()
	if you != &"":
		var at := f.places.at(you)
		at.y = f.floor_under(at.x, at.z, at.y) + 0.1
		_put(at - Vector3.UP * 0.1, (f.props.get("table") as Node3D).global_position if f.props.get("table") else Vector3.INF)
	await _at(22.0)
	var m := f.murder as NoLawMurder
	check(m != null, "the murder starts at 22:00 by the folk's clock (%s)" % f.report())
	if m == null:
		return false
	check(valley.missions_started.size() == 1, "not the table's: the folk's (%s)" % [valley.missions_started])
	var shot := await wait_until(func() -> bool: return m.shots > 0, 60 * 120)
	check(shot, "Cody fires (%s)" % [m.events])
	if not shot:
		return false
	await physics_frames(30)
	var earl := m.cheater
	check(earl.physiology.alive and earl.limp, "Earl down and breathing (%s)" % earl.physiology.describe())
	_known_wound(earl)
	var started := await wait_until(func() -> bool: return f.carry_act != null, 60 * 60)
	check(started, "the carry starts (%s)" % [m.result().get("events")])
	if not started:
		return false
	var c := f.carry_act as NoLawCarry
	await wait_until(func() -> bool: return c.said.any(func(s: Array) -> bool: return s[2] == "after.help"), 60 * 10)
	if not earl.physiology.alive:
		check(false, "Earl died before you got to him (%s)" % earl.physiology.describe())
		return false
	await _by(earl)
	await _tap_e()
	check(p.carry.carrying(earl), "you have him (%s)" % p.carry.report())
	var there := false
	for attempt in 3:
		var to_doc := func() -> Array[Vector3]: return f.places.route(World.space(p), p.global_position, &"doctor")
		there = await _walk(to_doc.call(), 200.0, to_doc)
		if not is_instance_valid(earl):
			check(false, "Earl's body gone on the way (%s)" % f.state.get(&"earl"))
			return false
		if p.carry.carrying(earl):
			break
		await _by(earl)
		await _tap_e()
	check(there and p.carry.carrying(earl), "to the doctor's door with him (%s)" % p.carry.report())
	await _tap_e()  # the bang on his door
	var opened := await wait_until(func() -> bool: return c.state in [&"lay", &"laid"] or c.done, 60 * 60)
	check(opened, "the doctor opens to you (%s)" % c.result())
	if p.carry.carrying():
		p.carry.drop()
	# He dies of it on the step (his own clock takes minutes more: test_no_law_carry waits it out).
	if earl.physiology.alive:
		earl.physiology._die(&"blood_loss")
	var away := c.door_point() + Vector3(-22.0, 0.0, -4.0)
	p.global_position = away
	p.global_position.y = f.ground(away.x, away.z) + 0.1
	p.rotation.y = atan2(1.0, 0.0)
	var laid := await wait_until(func() -> bool: return c.done, 60 * 120)
	check(laid and c.state == &"laid", "laid in the front room (%s)" % c.result())
	var murder_over := await wait_until(func() -> bool: return m.done, 60 * 120)
	check(murder_over, "the murder's played out (%s)" % m.result())
	_seam("night done")
	check_eq(StoryState.get_fact("nolaw.murder"), "done", "nolaw.murder")
	check(StoryState.has_fact("nolaw.seen_from"), "nolaw.seen_from (%s)" % StoryState.get_fact("nolaw.seen_from"))
	check_eq(StoryState.get_fact("nolaw.carried_earl"), "yes", "nolaw.carried_earl")
	check_eq(StoryState.get_fact("nolaw.earl"), "doctor's", "nolaw.earl")
	check(not (Missions.act(&"no_law_night") as Dictionary).is_empty() and not Missions.ready(Missions.act(&"no_law_night"), 1), "the night's over by the table")
	check_eq(Missions.now(2), &"no_law_day", "the table: day 2 next")
	return laid


# --- Day 2: the sheriff dies --------------------------------------------------------------------------

func _day_two() -> bool:
	var f := _folk()
	var p := _player()
	var door := _folk().places.at(&"doctor")
	_put(door + Vector3(-14.0, 0.0, -5.0))
	await _on_to(2, 7.6)
	check(StoryState.has_fact("nolaw.morning"), "the morning")
	check_eq(_clock().day, 2, "day 2")
	var sd := await wait_until(func() -> bool: return f.sheriff_scene != null, 60 * 10)
	check(sd, "the sheriff's last day starts by the folk's clock")
	if not sd:
		return false
	var m := f.sheriff_scene as SheriffDies
	m.opts["pace"] = PACE
	await physics_frames(5)
	# To his door yourself: the doctor there, he leads you in; put by the cot (the hall's walk is the
	# playtest's, as test_sheriff_dies).
	_put(m._local(m.data.get("door_out", [4.71, -1.2])) + Vector3(0.0, 0.0, -3.0))
	var came := await wait_until(func() -> bool: return m.state in [&"go", &"lead"], 60 * 40)
	check(came, "to the doctor's (%s)" % m.result())
	_put(m.doctor.global_position + (m._local([4.71, -4.0]) - m.doctor.global_position).normalized() * 2.0)
	var led := await wait_until(func() -> bool: return m.state == &"lead", 60 * 5)
	check(led, "the doctor at his door leads you in (%s)" % m.result())
	await physics_frames(60 * 4)
	_put(m._local(m.data.you_spot))
	var in_room := await wait_until(func() -> bool: return m.state == &"room", 60 * 5)
	check(in_room, "by the cot (%s)" % m.result())
	var asked := await wait_until(func() -> bool: return m._wait == &"answer" or m._wait == &"hold", 60 * 60)
	check(asked, "to your part (%s)" % m.result())
	if m._wait == &"hold":
		Input.action_press(&"interact")
		await wait_until(func() -> bool: return m._wait != &"hold", 60 * 6)
		Input.action_release(&"interact")
		await wait_until(func() -> bool: return m._early_from or m._wait == &"answer", 60 * 30)
	await _nod(p)
	var over := await wait_until(func() -> bool: return m.done, 60 * 120)
	check(over, "it plays out (%s)" % m.result())
	_seam("day 2 done")
	check_eq(StoryState.get_fact("nolaw.sheriff"), "dead", "nolaw.sheriff")
	check_eq(StoryState.get_fact("nolaw.deputy"), true, "nolaw.deputy")
	check_eq(StoryState.get_fact("nolaw.revolver"), "given", "nolaw.revolver")
	check_eq(StoryState.get_fact("nolaw.accepted"), "nod", "nolaw.accepted")
	check(p.carries(p.revolver()), "the revolver's yours")
	check(not Missions.ready(Missions.act(&"funeral"), 2), "no funeral the day he died")
	check_eq(Missions.now(3), &"funeral", "the table: the funeral tomorrow")
	return over


# --- Day 3: the funeral and the evening ---------------------------------------------------------------

func _funeral() -> bool:
	var f := _folk()
	var gd: Array = f._funeral_data.grave
	var g := Vector3(float(gd[0]), f.ground(float(gd[0]), float(gd[1])), float(gd[1]))
	await _on_to(3, 9.0, 10)
	check_eq(StoryState.get_fact("nolaw.funeral_due"), "today", "the town says it's today")
	_put(g + Vector3(0.0, 0.0, 4.0), g)
	await _on_to(3, 10.1, 10)
	var m := f.funeral as Funeral
	check(m != null and not m.done, "the funeral starts by the folk's clock (%s)" % (m.result() if m else {}))
	if m == null:
		return false
	m.opts["pace"] = 0.3
	# (#2016: 480 s, not 150: the widow walks up from Doc's, ~255 m by the town's ways; before, she
	# never left the cot and the Baron made his offer to nobody.)
	var over := await wait_until(func() -> bool: return m.done, 60 * 480)
	check(over, "it plays out (%s)" % m.result())
	_seam("funeral done")
	check_eq(StoryState.get_fact("nolaw.funeral"), "attended", "nolaw.funeral")
	check_eq(StoryState.get_fact("nolaw.offer_heard"), true, "nolaw.offer_heard")
	# The free evening: no act running, nothing waiting.
	_put(f.lot_point("hotel", 4.0, -12.0))
	await _at(18.0)
	check_eq(Missions.now(3), &"evening", "the table: the free evening")
	check(valley.missions_due.is_empty(), "nothing due (%s)" % [valley.missions_due])
	check(not valley.mission_running(), "no act running")
	check(Missions.due(&"dawn", 3).is_empty() and Missions.due(&"load", 3).is_empty(), "no camp the funeral's day")
	return over


# --- No Justice -------------------------------------------------------------------------------------

func _walk_to(to: Vector3, stop_m := 0.4, most_s := 180.0, until := Callable()) -> void:
	var p := _player()
	_press(&"move_forward", true)
	var best := INF
	var best_t := 0
	var was := p.global_position
	for i in int(most_s * 20.0):
		var d := to - p.global_position
		d.y = 0.0
		if d.length() < stop_m or not p.input_enabled or p.global_position.distance_to(was) > 6.0 \
				or until.is_valid() and until.call():
			break
		p.rotation.y = atan2(-d.x, -d.z)
		if d.length() < best - 0.1:
			best = d.length()
			best_t = i
		elif i - best_t > 80:
			stalls.append([snappedf(p.global_position.x, 0.1), snappedf(p.global_position.z, 0.1), "to", snappedf(to.x, 0.1), snappedf(to.z, 0.1)])
			_press(&"move_forward", false)
			_put(p.global_position + d.normalized() * minf(1.0, d.length()) + Vector3.UP * 0.3)
			_press(&"move_forward", true)
			best_t = i
		was = p.global_position
		await physics_frames(3)
	_press(&"move_forward", false)
	p.velocity = Vector3.ZERO


func _shoot(from: Vector3, to: Vector3) -> void:
	var p := _player()
	var bal := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
	var tu: RevolverTuning = load("res://config/revolver.tres")
	Events.shot_fired.emit(from, (to - from).normalized(), p)
	var b := bal.fire(from, (to - from).normalized(), tu.muzzle_velocity, tu.bullet_mass, tu.bullet_diameter, [p.get_rid()])
	b.shooter = p
	await wait_until(func() -> bool: return not b.alive, 60)
	await physics_frames(2)


## In at the doctor's, a nod, after Joe to the camp, the trail; the hideout's fight to Kett barred in;
## the cabin: kicked in, Joe's ask, a shake (his revenge). As test_no_justice_whole drives them.
func _no_justice(m: NoJusticeCamp) -> bool:
	var p := _player()
	m.opts["pace"] = PACE
	var door: Array = m.data.get("door_out", [4.71, -1.2])
	_put(m._local(door) + Vector3(-12.0, 0.0, 5.0), m._local(door))
	await physics_frames(10)
	await _walk_to(m._local([float(door[0]), float(door[1]) - 1.5]))
	await _walk_to(m._local(door))
	await _walk_to(m._local([4.6, 1.2]))
	var asked := await wait_until(func() -> bool: return m._waiting and _lines_of("joe").has("I'm going today. You coming?"), _frames(120))
	check(asked, "Joe asks at the doctor's (%s)" % m.result())
	if not asked:
		return false
	await _nod(p)
	check(await wait_until(func() -> bool: return m.state == &"out", _frames(20)), "Joe goes out (%s)" % m.result())
	await physics_frames(60 * 2)
	await _walk_to(m._local([4.0, -5.5]))
	check(await wait_until(func() -> bool: return m.state == &"camp", _frames(90)), "the ride's card to the camp (%s)" % m.result())
	var camp := await wait_until(func() -> bool: return m.done, _frames(300))
	check(camp and m.next_act is NoJusticeHideout, "the camp plays out and the hideout follows (%s)" % m.result())
	if not m.next_act is NoJusticeHideout:
		return false
	_seam("camp done")
	check_eq(StoryState.get_fact("nojustice.met"), "nod", "nojustice.met")
	check_eq(StoryState.get_fact("nojustice.trail"), "hideout", "nojustice.trail")
	check_eq(Missions.now(_clock().day), &"no_justice_hideout", "the table: the hideout next")
	# The trail.
	var h := m.next_act as NoJusticeHideout
	var to := h.centre - h._trail_from
	to.y = 0.0
	await _walk_to(h._trail_from + to.normalized() * 30.0)
	var rode := await wait_until(func() -> bool: return h.state == &"ride", _frames(80))
	check(rode, "Joe kept up and the ride's card came (%s)" % h.result())
	var there := await wait_until(func() -> bool: return h.state in [&"approach", &"watch"], _frames(30))
	check(there, "on the slope above it (%s)" % h.result())
	if not there:
		return false
	# The fight: open it from the slope, back up, the crew put down as the hideout's tests do.
	await _walk_to(h.spot(h.data.watch))
	await wait_until(func() -> bool: return _lines_of("joe").has("You have the badge. Walk in with me. Slow. Let them see it.") or h.alarm_t >= 0.0, _frames(40))
	await _walk_to(h.spot([-26.0, -6.0]), 0.4, 60.0, func() -> bool: return h.alarm_t >= 0.0)
	if h.alarm_t < 0.0:
		await _shoot(p.global_position + Vector3.UP * 1.5, h.spot([-4.0, -3.0]))
	check(await wait_until(func() -> bool: return h.alarm_t >= 0.0, 60 * 3), "the alarm (%s)" % h.result())
	_put(h.spot([-120.0, -45.0]))
	check(await wait_until(func() -> bool: return h.kett_state == NoJusticeHideout.HOLED_UP, 60 * 30), "Kett barred in the shack (%s)" % h.result())
	await physics_frames(60 * 4)
	for gm: Dictionary in h.crew:
		var man := gm.man as HumanBody
		if is_instance_valid(man) and man.physiology.alive:
			man.physiology._die(&"heart")
	var fought := await wait_until(func() -> bool: return h.done, _frames(90))
	check(fought and h.next_act is NoJusticeCabin, "the fight's over and the cabin follows (%s)" % h.result())
	if not h.next_act is NoJusticeCabin:
		return false
	_seam("hideout done")
	check_eq(StoryState.get_fact("nojustice.hideout"), "fought", "nojustice.hideout")
	check(StoryState.has_fact("nojustice.kett"), "nojustice.kett (%s)" % StoryState.get_fact("nojustice.kett"))
	check_eq(Missions.now(_clock().day), &"no_justice_cabin", "the table: the cabin next")
	# The cabin: down to the barred door, kicked in, Joe's ask.
	var c := h.next_act as NoJusticeCabin
	check_eq(c.state, &"barred", "at the barred door (%s)" % c.result())
	await _walk_to(c.hideout._shack_door(3.0))
	var sdoor := c.hideout._shack_door(0.0)
	for i in 9:
		if c.door_open():
			break
		_put(c.hideout._shack_door(0.75), sdoor + Vector3.UP * 0.8)
		p.add_look(Vector2(0.0, -8.0 - p.get_pitch_degrees()))
		await physics_frames(2)
		var was := c.kicks
		p.shove.wants = &"kick"
		await wait_until(func() -> bool: return c.kicks > was or p.shove.move == &"", 90)
		await wait_until(func() -> bool: return p.shove.move == &"", 120)
		await physics_frames(20)
	check(c.door_open(), "the door's in (%s)" % c.result())
	_put(c._local([2.1, 1.3]), c.kett.global_position)
	await physics_frames(10)
	_put(c._local([3.5, 2.4]), c.kett.global_position)
	var ask := await wait_until(func() -> bool: return c.state == &"ask", _frames(160))
	check(ask and is_instance_valid(c.joe), "Joe in and his ask (%s)" % c.result())
	if not ask or not is_instance_valid(c.joe):
		return false
	c.joe.global_position = c._joe_in_spot()
	c._joe_way.clear()
	await physics_frames(2)
	_put(c._local([3.5, 2.4]), c.joe.global_position + Vector3.UP * 1.5)
	await physics_frames(5)
	await _shake(p)
	check_eq(c.answer, "shake", "you shook your head (%s)" % c.result())
	var over := await wait_until(func() -> bool: return c.done, _frames(300))
	check(over, "it ends (%s)" % c.result())
	_seam("cabin done")
	return over


## You by the valley's first bed, facing it (test_sleep's).
func _by_a_bed(p: Player) -> Node3D:
	var beds := get_tree().get_nodes_in_group(&"beds")
	if beds.is_empty():
		return null
	var bed := beds[0] as Node3D
	var off := bed.global_basis.z
	off.y = 0.0
	var at := p.clear_spot_near(bed.global_position + off.normalized() * 1.0 - Vector3.UP * 0.5, 1.5)
	p.global_position = at
	p.velocity = Vector3.ZERO
	var to := bed.global_position - at
	p.rotation.y = atan2(-to.x, -to.z)
	return bed


## Evening on the day: by a bed and asleep; dawn asks the table (the camp's due today at its hour).
func _sleep() -> bool:
	var p := _player()
	p.sleep.slot = SLOT
	await _at(21.0, 30)
	var bed := _by_a_bed(p)
	check(bed != null, "a bed in the valley")
	if bed == null:
		return false
	await physics_frames(3)
	var day := _clock().day
	var slept: bool = await p.sleep.sleep()
	check(slept, "you sleep (%s)" % p.sleep.refused)
	if not slept:
		return false
	_seam("slept")
	check_eq(_clock().day, day + 1, "the next day")
	check_eq(_ids(valley.missions_due), ["no_justice_camp"], "dawn asked the table: the camp's due")
	check(FileAccess.file_exists(SaveGame.path_of(SLOT)), "the save's written")
	return slept


## Quit and Continue: the world freed, a fresh one built with the save on it; the camp at 10:30 by the
## table, then the hideout and the cabin.
func _load_and_no_justice() -> void:
	var day := _clock().day
	holder.queue_free()
	holder = null
	valley = null
	await physics_frames(3)
	GameReset.clear_statics()
	check(not StoryState.has_fact("nolaw.funeral"), "a fresh start forgets")
	var d := SaveGame.read(SLOT)
	check(not d.is_empty(), "the save reads (%s)" % SaveGame.last_error)
	GameReset.clear_for_load(d)
	Missions.forced = true
	SaveGame.last_load = {}
	await _valley()
	await wait_until(func() -> bool: return not SaveGame.last_load.is_empty(), 120)
	check(not SaveGame.last_load.is_empty(), "the save's on")
	_seam("loaded")
	check_eq(_clock().day, day, "the day slept to")
	for k: String in ["sheriff.care", "nolaw.murder", "nolaw.sheriff", "nolaw.deputy", "nolaw.funeral"]:
		check(StoryState.has_fact(k), "the story kept %s" % k)
	check_eq(_ids(valley.missions_due), ["no_justice_camp"], "the load asked the table: the camp's due")
	# (The free roam runs on till you meet Joe: `now` says evening; the camp's ready from today.)
	check(Missions.now(day) in [&"evening", &"no_justice_camp"] and Missions.ready(Missions.act(&"no_justice_camp"), day),
			"the story's at No Justice's day (%s)" % Missions.now(day))
	check(_moments(SheriffOnRoad).is_empty(), "not the road again")
	check(_player().carries(_player().revolver()), "the sheriff's revolver still yours")
	await physics_frames(30)
	check(_moments(NoJusticeCamp).is_empty(), "not before its hour")
	await _at(10.6, 5)
	var ok := await wait_until(func() -> bool: return not _moments(NoJusticeCamp).is_empty(), 60 * 3)
	check(ok, "at 10:30 the table starts the camp (%s)" % [valley.missions_started])
	if not ok:
		return
	check_eq(valley.missions_started.back()[2], &"no_justice_camp", "the camp, by the table")
	check_eq(valley.missions_started.back()[3], "hour", "at its hour")
	if not await _no_justice(_moments(NoJusticeCamp)[0] as NoJusticeCamp):
		return
	check_eq(StoryState.get_fact("nojustice.ending"), "revenge", "nojustice.ending")
	check(_set_of(&"no_justice_cabin").has("nojustice.answer"), "the cabin set its facts (%s)" % [_set_of(&"no_justice_cabin")])
	var now := _clock().day
	check_eq(Missions.now(now), &"", "the slice is over by the table")
	for w: StringName in [&"start", &"dawn", &"load"]:
		check(Missions.due(w, now + 1).is_empty(), "nothing more to start (%s)" % w)
