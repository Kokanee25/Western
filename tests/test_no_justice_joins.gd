extends TestCase
## No Justice's joins (#1530, the whole-slice playtest's items): the ride list asked during the camp
## (Act.ride_refusal threw on the camp's `ride` dictionary); "Ride there" from the camp's trail to the
## hideout with Joe (RideThere's companions ride with you, the hideout act starts where you come in);
## the hideout's retry on the world as you came in (GameReset.keep_for_retry: the day, the town);
## Joe's pace after a run (CompanionBrain.follow_speed); the hideout left mid-fight starting again as
## you come back near it, walked or ridden (#1621, the Missions table's `near`).

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = true
	GameReset.clear_statics()
	SaveGame.pending = {}


func after_each() -> void:
	Missions.forced = null
	GameReset.clear_statics()
	SaveGame.pending = {}
	await _drop_valley()


func _drop_valley() -> void:
	for n: Node in get_tree().get_nodes_in_group(&"moment"):
		if n is Moment:
			(n as Moment).opts["no_next"] = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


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
	return get_tree().get_first_node_in_group(&"day_cycle") as DayCycle


func _ride() -> RideThere:
	var r := get_tree().get_first_node_in_group(&"ride_there") as RideThere
	if r:
		r.data["fade_s"] = 0.05
		r.data["card_s"] = 0.05
	return r


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _hideout() -> NoJusticeHideout:
	for n: Node in get_tree().get_nodes_in_group(&"moment"):
		if n is NoJusticeHideout and not (n as NoJusticeHideout).is_queued_for_deletion():
			return n as NoJusticeHideout
	return null


## The hideout trail's points: `off` past the act's left_m (260) from the shack, `back` inside the
## table's `near` (200 m).
func _trail_at(i_from_end: int) -> Vector3:
	var line := ValleyLayout.main().road_line("hideout_trail")
	var xz: Vector2 = line[line.size() - i_from_end]
	return Vector3(xz.x, NoJusticeHideout._ground(xz.x, xz.y) + 0.1, xz.y)


func _put(p: Player, joe: HumanBody, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	joe.global_position = at + Vector3(2.0, 0.0, 0.0)


func _hideouts() -> Array:
	return get_tree().get_nodes_in_group(&"moment").filter(func(n: Node) -> bool:
		return n is NoJusticeHideout and not n.is_queued_for_deletion())


## On the slope, the fight opened, then off down the trail past left_m: the act's done `left`, the fact
## standing, the table on (as a plain start's).
func _left() -> NoJusticeHideout:
	await _valley()
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "arrive": true, "pace": 0.25, "no_next": true}) as NoJusticeHideout
	check(m != null and m.state in [&"approach", &"watch"], "on the slope (%s)" % (m.result() if m else {}))
	if m == null:
		return null
	Missions.forced = true
	m._go(&"fight")
	var off := _trail_at(3)
	check(_flat(off, m.centre) > 300.0, "the trail's point is off past left_m (%.0f m)" % _flat(off, m.centre))
	_put(_player(), m.joe, off)
	var left := await wait_until(func() -> bool: return m.done, 60)
	check(left and m.state == &"left", "left (%s)" % m.state)
	check_eq(String(StoryState.get_fact("nojustice.hideout", "")), "left", "the fact")
	await physics_frames(45)
	check_eq(_hideouts().size(), 1, "nothing starts out there")
	return m


## Left, then walked back in down the trail: the hideout again from its set, you where you are, Joe
## handed on, one act only (one shack, one Kett), the world kept for its retry the hideout's.
func test_left_then_walked_back_starts_the_hideout_again() -> void:
	var old := await _left()
	if old == null:
		return
	var joe := old.joe
	var kett_id := old.kett.person_id
	var back := _trail_at(2)
	check(_flat(back, old.centre) < 200.0, "the trail's point inside `near` (%.0f m)" % _flat(back, old.centre))
	_put(_player(), joe, back)
	var oid := old.get_instance_id()  # (the old act's freed once it's taken back)
	var again := await wait_until(func() -> bool: return _hideout() != null and _hideout().get_instance_id() != oid, 120)
	check(again, "the hideout again")
	var m := _hideout()
	if not again or m == null:
		return
	await physics_frames(3)
	check(m.state in [&"approach", &"watch"], "on its approach (%s)" % m.result())
	check_eq(String(valley.missions_started.back()[3]), "near_walked", "the table started it (%s)" % [valley.missions_started])
	check(_flat(_player().global_position, back) < 3.0, "you where you were (%.1f m)" % _flat(_player().global_position, back))
	check(m.joe == joe and is_instance_valid(joe), "the same Joe, handed on")
	check(_flat(joe.global_position, _player().global_position) < 6.0, "Joe by you")
	check_eq(_hideouts().size(), 1, "one act only")
	var ketts := get_tree().get_nodes_in_group(&"people").filter(func(n: Node) -> bool:
		return n is HumanBody and (n as HumanBody).person_id == kett_id and not n.is_queued_for_deletion())
	check_eq(ketts.size(), 1, "one Kett")
	check_eq(m.crew.size(), 5, "the crew posted again")
	check(GameReset.retry_world_for == &"no_justice_hideout", "the world kept for its retry the hideout's")
	await physics_frames(45)
	check_eq(_hideouts().size(), 1, "and asked again, still one")


## Left, then ridden back ("Ride there"): the hideout again, in on the slope with Joe, as the first ride.
func test_left_then_ridden_back_starts_the_hideout_again() -> void:
	var old := await _left()
	if old == null:
		return
	var joe := old.joe
	var oid := old.get_instance_id()  # (the old act's freed once it's taken back, during the ride)
	var r := _ride()
	check(r.knows(&"hideout") and &"hideout" in r.offered(), "the hideout's on the list (%s)" % [r.offered()])
	check_eq(r.ride(&"hideout"), "", "off")
	var idle := await wait_until(func() -> bool: return r.state == &"idle", 600)
	check(idle, "the ride's done")
	var again := await wait_until(func() -> bool: return _hideout() != null and _hideout().get_instance_id() != oid, 120)
	check(again, "the hideout again")
	var m := _hideout()
	if not again or m == null:
		return
	await physics_frames(3)
	check(m.state in [&"approach", &"watch"], "on its approach (%s)" % m.result())
	check_eq(String(valley.missions_started.back()[3]), "near_rode", "the table started it (%s)" % [valley.missions_started])
	var slope := m.spot(m.data.get("arrive", [-96.0, -34.0]))
	check(_flat(_player().global_position, slope) < 3.0, "in on the slope")
	check(m.joe == joe and _flat(joe.global_position, _player().global_position) < 6.0, "Joe rode back with you")
	check_eq(_hideouts().size(), 1, "one act only")
	check(GameReset.retry_world_for == &"no_justice_hideout", "the world kept for its retry the hideout's")


## Left with Joe not by you (back at the shack): he's taken back with the set and the act makes him
## beside you, as a load does; never two.
func test_left_without_joe_makes_him_once() -> void:
	var old := await _left()
	if old == null:
		return
	var joe := old.joe
	joe.global_position = old.spot(old.data.get("joe_arrive", [-97.5, -36.0]), 0.05)
	_player().global_position = _trail_at(2)
	var oid := old.get_instance_id()  # (the old act's freed once it's taken back)
	var again := await wait_until(func() -> bool: return _hideout() != null and _hideout().get_instance_id() != oid, 120)
	check(again, "the hideout again")
	var m := _hideout()
	if not again or m == null:
		return
	await physics_frames(3)
	check(m.joe != joe and not is_instance_valid(joe), "the old Joe taken back")
	check(_flat(m.joe.global_position, _player().global_position) < 6.0, "a Joe by you")
	var joes := get_tree().get_nodes_in_group(&"people").filter(func(n: Node) -> bool:
		return n is HumanBody and (n as HumanBody).person_id == m.joe.person_id and not n.is_queued_for_deletion())
	check_eq(joes.size(), 1, "one Joe")


## The table's `near` asked by itself: the hideout's within 200 m while its facts stand, not past it,
## not once it's fought.
func test_near_due_by_the_table() -> void:
	StoryState.clear()
	for k: String in {"nojustice.trail": "hideout", "nojustice.hideout": "left"}:
		StoryState.set_fact(k, {"nojustice.trail": "hideout", "nojustice.hideout": "left"}[k], 3, 12.0)
	var at := ValleyLayout.main().place_at("hideout")
	var d := Missions.near_due(at + Vector2(0.0, -150.0), 3, &"walked")
	check_eq(String(d.get("id", "")), "no_justice_hideout", "near it (%s)" % d)
	check(d.get("opts", {}).get("arrive", false) and d.get("opts", {}).get("stay", false), "walked: in where you are (%s)" % d)
	check(not Missions.near_due(at + Vector2(0.0, -150.0), 3, &"rode").get("opts", {}).has("stay"), "rode: on the slope")
	check(Missions.near_due(at + Vector2(0.0, -250.0), 3, &"walked").is_empty(), "not past 200 m")
	StoryState.set_fact("nojustice.hideout", "fought", 3, 12.5)
	check(Missions.near_due(at, 3, &"walked").is_empty(), "not once it's fought")


## The list asked at the camp: the camp's own "not now", and nothing thrown (its `ride` is the card's
## numbers, a dictionary: `String(...)` of it was a script error each time).
func test_the_list_at_the_camp_says_not_now() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_camp", valley, null, {"set_up": true, "at_camp": true, "pace": 0.25, "no_next": true}) as NoJusticeCamp
	check(m != null and not m.done, "the camp's on (%s)" % (m.result() if m else {}))
	if m == null:
		return
	await physics_frames(10)
	check(m.data.get("ride") is Dictionary, "the camp's `ride` is its card's numbers")
	var why := m.ride_refusal()
	check(why != "" and why.begins_with("Not now"), "the camp says not now (%s)" % why)
	var r := _ride()
	check(r != null and r.refusal() == why, "and the list says so (%s)" % (r.refusal() if r else "no RideThere"))
	m.reset()


## From the camp's trail: the ride waits for Joe if he's behind; with him by you, he rides with you, and
## the hideout starts where you come in (on the slope, Joe beside you), the clock on by the ride.
func test_ride_there_from_the_trail_brings_joe_and_starts_the_hideout() -> void:
	await _valley()
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "no_next": true}) as NoJusticeHideout
	check(m != null and m.state == &"trail", "on the trail (%s)" % (m.result() if m else {}))
	if m == null:
		return
	var r := _ride()
	var p := _player()
	check(r.knows(&"hideout") and &"hideout" in r.offered(), "the hideout's on the list (%s)" % [r.offered()])
	m.joe.global_position = p.global_position + Vector3(60.0, 0.0, 0.0)
	await physics_frames(2)
	var why := r.refusal()
	check(why.contains("Joe"), "not without Joe (%s)" % why)
	m.joe.global_position = p.global_position + Vector3(2.0, 0.0, 0.0)
	await physics_frames(2)
	check_eq(r.refusal(), "", "with him by you, the trail lets you ride")
	var c := _clock()
	var was := float(c.day) * 24.0 + c.time_of_day
	check_eq(r.ride(&"hideout"), "", "off")
	var idle := await wait_until(func() -> bool: return r.state == &"idle", 600)
	check(idle, "the ride's done")
	await physics_frames(3)
	check(m.state in [&"approach", &"watch"], "the hideout's started (%s)" % m.result())
	check(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(m.centre.x, m.centre.z)) < 120.0, "you in above it")
	check(_flat(m.joe.global_position, p.global_position) < 6.0, "Joe beside you (%.1f m)" % _flat(m.joe.global_position, p.global_position))
	check((r.last.get("with", []) as Array).has("joe"), "he rode with you (%s)" % [r.last])
	check(m.crew.size() == 5 and m.kett != null, "the crew and Kett there")
	check(float(c.day) * 24.0 + c.time_of_day > was + 0.1, "the clock on by the ride")
	check(m.ride_s > 60.0, "the ride's time kept (%.0f s)" % m.ride_s)
	check(GameReset.retry_world_for == &"no_justice_hideout", "the world kept for its retry")
	var during := r.refusal()
	check(during != "", "once in, the act's own not now (%s)" % during)


## The retry after going down: the world as you came in (the day, the hour, the town), not a new game's.
func test_the_retry_keeps_the_day_and_the_town() -> void:
	await _valley()
	var c := _clock()
	c.day = 4
	c.set_time(13.25)
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "arrive": true, "pace": 0.25, "no_next": true}) as NoJusticeHideout
	check(m != null and m.state in [&"approach", &"watch"], "on the slope (%s)" % (m.result() if m else {}))
	if m == null:
		return
	check(GameReset.retry_world_for == &"no_justice_hideout", "the world kept as you came in")
	var kept := JSON.stringify(GameReset.retry_world).length()
	check(not GameReset.retry_world.has("people") or not (GameReset.retry_world.people as Dictionary).has("joe"), "not Joe (the act makes him)")
	var hour := c.time_of_day
	m.fact("nojustice.started", "opened")  # (this try's: gone after the retry)
	# Enter after going down: GameReset.retry's statics, then the valley again.
	Missions.again(&"no_justice_hideout")
	await _drop_valley()
	check(GameReset.prepare_retry(), "the retry's a load of the kept world")
	SaveGame.last_load = {}
	await _valley()
	var loaded := await wait_until(func() -> bool: return not SaveGame.last_load.is_empty(), 120)
	check(loaded, "put on")
	check((SaveGame.last_load.get("missed", ["?"]) as Array).is_empty(), "everything found its place (%s)" % [SaveGame.last_load.get("missed")])
	var again := await wait_until(func() -> bool: return _hideout() != null and _hideout().state in [&"approach", &"watch"], 120)
	check(again, "the hideout again, on the slope")
	c = _clock()
	check_eq(c.day, 4, "the same day")
	check(absf(c.time_of_day - hour) < 0.2, "the same hour (%.2f, %.2f)" % [c.time_of_day, hour])
	check(not StoryState.has_fact("nojustice.started"), "this try's facts gone")
	check_eq(String(StoryState.get_fact("nojustice.trail", "")), "hideout", "the story before it kept")
	var after := JSON.stringify(SaveGame.capture(get_tree())).length()
	check(after > kept / 2, "a save after it is the world's (%d bytes, %d kept)" % [after, kept])
	var h := _hideout()
	if h:
		h.opts["no_next"] = true


## Joe after you on a run: your pace and more for the gap, within a hard run.
func test_joe_keeps_up_with_a_run() -> void:
	var b := CompanionBrain.new()
	var lead := CharacterBody3D.new()
	b.leader = lead
	lead.velocity = Vector3(6.0, 0.0, 0.0)  # your run
	var near := b.follow_speed(6.5)
	var far := b.follow_speed(40.0)
	check(near >= 6.0, "at your pace a little back (%.2f)" % near)
	check(far > near and far <= 6.6 + 1e-3, "gaining past it, within a hard run (%.2f, %.2f)" % [near, far])
	lead.velocity = Vector3.ZERO
	check(absf(b.follow_speed(8.0) - b.walk_speed * 1.25) < 1e-3, "you stood: his walk")
	lead.velocity = Vector3(2.8, 0.0, 0.0)  # your walk
	check(b.follow_speed(7.0) >= 2.8, "your walk kept (%.2f)" % b.follow_speed(7.0))
	lead.free()
	b.free()
