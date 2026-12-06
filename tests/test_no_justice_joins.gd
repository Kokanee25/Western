extends TestCase
## No Justice's joins (#1530, the whole-slice playtest's items): the ride list asked during the camp
## (Act.ride_refusal threw on the camp's `ride` dictionary); "Ride there" from the camp's trail to the
## hideout with Joe (RideThere's companions ride with you, the hideout act starts where you come in);
## the hideout's retry on the world as you came in (GameReset.keep_for_retry: the day, the town);
## Joe's pace after a run (CompanionBrain.follow_speed).

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = true
	GameReset.clear_statics()
	SaveGame.pending = {}


func after_each() -> void:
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
