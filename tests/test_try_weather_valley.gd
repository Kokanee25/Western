extends TestCase
## A week of weather in the valley (`try weather`, #1825): one storm, one dust storm, one flood. Out in the rain men go in
## or under a roof, each to a place of his own; in the dust a witness sees a man at nine metres and not at twenty; the
## creek shuts the ford, carries you and sends a ride round by the bridge; a stroke picks its target and is written
## down; and the next day the men who were in it can say so and one who slept through it can't; a storm you sleep
## through is held and its rain has washed the street; the test key leaves the summer's own storms be; a save made
## without weather takes the town's seed; the switch off mid-storm leaves nobody hurrying. With the switch off, none
## of it's there.

var _murder_was := ValleyFolk.murder_auto
var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	if holder != null:
		return
	ValleyFolk.murder_auto = false
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was
	Try.all_off()


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _to(day: int, h: float) -> void:
	_clock().day = day
	_clock().set_time(h)
	valley.folk._look = 0.0
	await physics_frames(12)


func _on() -> TryWeather:
	if TryWeather.current == null:
		Try.set_on(&"weather", true, false)
		await physics_frames(3)
		TryWeather.current.clear()
	return TryWeather.current


func _outdoors() -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Dictionary in valley.folk.data.people:
		if p.has("day") and not p.has("act"):
			var b := valley.folk.daybook.own_block(p, valley.folk.hour())
			if b.has("at") and valley.folk.spot(b.at).has("lot"):
				out.append(StringName(p.id))
	return out


func test_1_the_switch() -> void:
	check(valley.get_node_or_null(^"Weather") == null and TryWeather.current == null, "off: no weather in the valley")
	var p: Dictionary = valley.folk.data.people[0]
	check_eq(valley.folk.block_now(p, valley.folk.hour()), valley.folk.daybook.own_block(p, valley.folk.hour()), "off: his day's his own")
	var w: TryWeather = await _on()
	check(w != null and w.get_parent() == valley, "on: it's there")
	check(w.creek.rows.size() > 100 and w.creek.fords.size() >= 2, "it has the creek and its fords")
	Try.set_on(&"weather", false, false)
	await physics_frames(3)
	check(TryWeather.current == null and valley.get_node_or_null(^"Weather") == null, "off again: gone")
	check(not (valley.folk.data.spots as Dictionary).has(WeatherWash.SPOT), "and nothing left of it")


func test_2_the_storm_sends_them_in() -> void:
	var w: TryWeather = await _on()
	await _to(4, 14.6)
	var out := _outdoors()
	check(out.size() >= 3, "men out on the street of an afternoon (%d)" % out.size())
	w.force(WeatherPlan.STORM, -0.4, 2.0, 1.0)
	check(w.raining(), "it's raining: %s" % w.report())
	await physics_frames(60)
	var places := {}
	var saloon := 0
	for pid in out:
		var b := valley.folk.block_now(valley.folk._person(pid), valley.folk.hour())
		if b.has("in"):
			continue
		var sp := valley.folk.spot(b.at)
		check(sp.has("hall") or w.town._roofed.get(str(b.at), false), "%s is under a roof (%s)" % [pid, b.at])
		check(not places.has(str(b.at)), "%s has %s to himself" % [pid, b.at])
		places[str(b.at)] = pid
		saloon += 1 if String(sp.get("hall", "")) == "saloon" else 0
	print("  storm: %d men out in it: %d to the saloon, %d on porches, %d in at a door" % [out.size(), saloon,
			places.size() - saloon, out.size() - places.size()])
	check(saloon >= 2, "the saloon fills (%d)" % saloon)
	# The block holds for the whole of it.
	var man := out[0]
	var one := valley.folk.block_now(valley.folk._person(man), valley.folk.hour())
	await physics_frames(120)
	check_eq(FolkDayBook.block_key(valley.folk.block_now(valley.folk._person(man), valley.folk.hour())), FolkDayBook.block_key(one), "he stays put")


func test_3_a_stroke_on_the_town() -> void:
	var w: TryWeather = await _on()
	var got := []
	var l := func(at: Vector3, info: Dictionary) -> void: got.append([at, info])
	Events.lightning_struck.connect(l)
	var things := WeatherStrike.things(get_tree(), Vector2.ZERO, 260.0, w.ground)
	check(things.size() > 10, "things to strike (%d)" % things.size())
	things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.h > b.h)
	print("  tallest: %s" % [things.slice(0, 4).map(func(t: Dictionary) -> String: return "%s %s %.1f m" % [t.what, t.id, t.h])])
	var before := w.strikes.size()
	w._strike("test", 0, w.hours, false)
	check_eq(w.strikes.size(), before + 1, "written down")
	check_eq(got.size(), 1, "the fire's hook is raised")
	var row: Dictionary = w.strikes[-1]
	check(row.what in ["roof", "tree", "ground"] and (row.at as Vector3).length() < 400.0, "it hit something in town: %s" % row)
	Events.lightning_struck.disconnect(l)


func test_4_thunder_and_the_horses() -> void:
	var w: TryWeather = await _on()
	var heard := []
	w.thundered.connect(func(_at: Vector3, m: float) -> void: heard.append([w._t, m]))
	w.clear()
	w._coming.clear()
	var t0 := w._t
	w.throw(w.ears() + Vector3(686.0, 0, 0), true)
	await physics_frames(60)
	check(heard.is_empty(), "no thunder a second on")
	await physics_frames(80)
	check(heard.size() >= 1 and absf(float(heard[0][0]) - t0 - float(heard[0][1]) / 343.0) < 0.1, "then it's here, as late as it's far: %s" % [heard])
	var horses := get_tree().get_nodes_in_group(&"horses")
	check(not horses.is_empty(), "horses in town")
	check(horses.any(func(h: Node) -> bool: return (h as Horse)._shy_t >= 0.0), "they start at it")


func test_5_the_ford() -> void:
	var w: TryWeather = await _on()
	w.clear()
	await _to(5, 15.0)
	var ford: Dictionary = w.creek.fords[0]
	var line := valley.layout.water_line("creek")
	var pd := ValleyFordWater.point_at(line, ValleyFordWater.along_of(line, ford.at))
	var side := Vector2(-(pd[1] as Vector2).y, (pd[1] as Vector2).x)
	var a := Vector3((ford.at as Vector2).x + side.x * 300.0, 0, (ford.at as Vector2).y + side.y * 300.0)
	var b := Vector3((ford.at as Vector2).x - side.x * 300.0, 0, (ford.at as Vector2).y - side.y * 300.0)
	check(not w.creek.closed(), "open at low water")
	check_eq(w.creek.way(a, b, 780.0, 1.3), 780.0, "a ride goes over it")
	w.force(WeatherPlan.STORM, -2.4, 2.0, 1.0)
	check(w.creek.closed(), "after the storm it's shut: %.2f m" % w.water)
	check(w.creek.way(a, b, 780.0, 1.3) > 900.0, "and the ride goes round by a bridge (%.0f m)" % w.creek.way(a, b, 780.0, 1.3))
	check_eq(w.creek.way(a, a + Vector3(50, 0, 0), 65.0, 1.3), 65.0, "but not one on this side")
	# You in it.
	var you := get_tree().get_first_node_in_group(&"player") as Player
	var mid: Vector2 = pd[0]
	you.global_position = Vector3(mid.x, w.ground(mid.x, mid.y) + 0.3, mid.y)
	you.velocity = Vector3.ZERO
	await physics_frames(60)
	var from := you.global_position
	await physics_frames(60)
	var gone := Vector2(you.global_position.x - from.x, you.global_position.z - from.z)
	check(gone.dot(pd[1]) > 1.0, "the current has you: %.1f m down it in a second" % gone.dot(pd[1]))
	await _to(7, 9.0)
	check(not w.creek.closed(), "two days on it's a ford again (%.2f m)" % w.water)


func test_6_the_dust_and_a_witness() -> void:
	var w: TryWeather = await _on()
	w.clear()
	await _to(8, 11.0)
	var a := HumanBody.new()
	a.person_id = &"watcher"
	var b := HumanBody.new()
	b.person_id = &"seen_man"
	valley.add_child(a)
	valley.add_child(b)
	var at := Vector3(-20, 0, 0)
	a.global_position = at + Vector3.UP * (w.valley.folk.ground(at.x, at.z) + 0.05)
	var put := func(m: float) -> void:
		b.global_position = Vector3(at.x + m, w.valley.folk.ground(at.x + m, 0.0) + 0.05, 0.0)
	put.call(20.0)
	await physics_frames(30)
	check(SightLight.range_of(b, 1.0) > 25.0, "a clear noon: he's to be seen at 20 m (%.0f)" % SightLight.range_of(b, 1.0))
	w.force(WeatherPlan.DUST, -0.5, 1.4, 1.0)
	await physics_frames(30)
	check(w.dusty(), "the dust's up: %s" % w.report())
	var r := SightLight.range_of(b, 1.0)
	check(r > 7.0 and r < 11.0, "in it, not past thirty feet (%.1f m)" % r)
	check(r < 20.0, "so the man at 20 m isn't seen")
	put.call(5.0)
	await physics_frames(30)
	check(SightLight.range_of(b, 1.0) > 5.0, "and the one at 5 m is")
	a.queue_free()
	b.queue_free()


func test_7_the_talk_after() -> void:
	var w: TryWeather = await _on()
	w.clear()
	await _to(10, 15.0)
	w.force(WeatherPlan.STORM, -0.3, 1.5, 0.6)
	await physics_frames(90)
	var news := valley.folk.news
	var holds := []
	var not_holds := []
	for p: Dictionary in valley.folk.data.people:
		if not p.has("day") or p.has("act"):
			continue
		var pid := StringName(p.id)
		var has := false
		for rid: int in (news.versions.get(pid, {}) as Dictionary):
			if news.kind_of(news.version_of(pid, rid)) == &"storm" and int(news.record(rid).day) == 10:
				has = true
				if holds.is_empty():
					print("  %s: \"%s\"" % [pid, news.line_of(pid, rid)])
					var today := WeatherTown.words(pid, news.version_of(pid, rid), 11)
					check("yesterday" in today.to_lower(), "the next day it's yesterday's: %s" % today)
		(holds if has else not_holds).append(pid)
	print("  held by %d, not by %s" % [holds.size(), not_holds])
	check(holds.size() >= 6, "the men who were there for it hold it (%d)" % holds.size())
	for pid: StringName in not_holds:
		var row := valley.folk.book.row(pid)
		check(String(row.get("do", "")) == "sleep" or String(row.get("in", "")).contains("@") or valley.folk.state.get(pid) == &"dead",
				"%s doesn't because he was asleep or away: %s" % [pid, row])
	# Out in it is under no roof at some look while it's on: no man who's stood under one all along says he was.
	await physics_frames(60)
	var key := String((w.now.event as Dictionary).id)
	for pid: StringName in (w.town._out.get(key, {}) as Dictionary):
		check(bool(news.version_of(pid, int(w.town._rids[key])).get("out", false)), "%s was out in it, and his version says so" % pid)
	for pid: StringName in holds:
		var man: HumanBody = valley.folk.people.get(pid)
		if man != null and is_instance_valid(man) and not w.town._under_sky(man) and not (w.town._out.get(key, {}) as Dictionary).has(pid):
			check(not bool(news.version_of(pid, int(w.town._rids[key])).get("out", false)), "%s, under a roof throughout, wasn't out in it" % pid)
	# Saved and back, the storm's still on.
	var d := w.save_dict()
	w.load_dict(bytes_to_var(var_to_bytes(d)))
	check_eq(w.report().event, "storm%d" % (w.plan._made), "the storm's still on after a load")


func test_8_the_test_key() -> void:
	var w: TryWeather = await _on()
	# The summer's own plan under it (day 1: nothing of its own on yet).
	await _to(1, 12.0)
	w.plan = WeatherPlan.new(5, w.tuning)
	w.plan.plan_to(30)
	var own := w.plan.events.duplicate(true)
	var next := w.plan._next_storm
	check(own.size() >= 5 and next < INF, "a summer planned (%d events)" % own.size())
	var press := InputEventAction.new()
	press.action = &"weather_next"
	press.pressed = true
	w._asked = -1
	w._keyed.clear()
	w._unhandled_input(press)
	check(w._keyed.size() == 1 and w.plan.event(w._keyed[0]).kind == WeatherPlan.STORM and w.now.rain == 0.0, "a storm, coming")
	w._unhandled_input(press)
	check(w._keyed.size() == 1 and w.plan.event(w._keyed[0]).kind == WeatherPlan.DUST and w.plan.events.size() == own.size() + 1, "then a dust storm, the storm gone")
	w._unhandled_input(press)
	check(w.creek.closed(), "then the creek in flood")
	w._unhandled_input(press)
	check(w._keyed.is_empty() and not w.creek.closed(), "then clear")
	check(w.plan.events == own and w.plan._next_storm == next, "and the summer's own storms are still to come")
	var back: Dictionary = bytes_to_var(var_to_bytes(w.save_dict()))
	check(float(back.plan.next_storm) < INF, "saved so")


func test_9_the_washing() -> void:
	var w: TryWeather = await _on()
	w.clear()
	var wash := w.town.wash
	await _to(9, 12.0)
	w.now.wet = 0.0
	await physics_frames(60)
	check_eq(wash.up, WeatherWash.PIECES.size(), "a dry noon: the washing's out")
	# A storm on its way: she goes over to it and takes it in a piece at a time.
	w.force(WeatherPlan.STORM, 0.2, 2.0, 1.0)
	var wife := valley.folk._person(WeatherWash.WHO)
	var b := valley.folk.block_now(wife, valley.folk.hour())
	check_eq(str(b.get("at", "")), WeatherWash.SPOT, "with a storm coming she goes to the line")
	var body: HumanBody = valley.folk.people.get(WeatherWash.WHO)
	for i in 40:
		if body != null and is_instance_valid(body):
			break
		await physics_frames(15)
		body = valley.folk.people.get(WeatherWash.WHO)
	if check(body != null, "and comes out for it"):
		var had := wash.up
		body.global_position = wash._at(4.8, 6.3)
		await physics_frames(int(WeatherWash.PIECE_S * 60.0) + 40)
		check(wash.up < had and wash.up > 0, "a piece at a time (%d of %d left)" % [wash.up, had])
	# The clock put on into a storm at night, as a sleep does: it isn't still out there.
	w.clear()
	await _to(10, 12.0)
	await physics_frames(60)
	check(wash.up > 0, "the next day it's out again")
	await _to(10, 21.2)
	w.force(WeatherPlan.STORM, -0.5, 3.0, 1.0)
	await physics_frames(60)
	check(w.town.bad() and wash.up == 0, "a storm at night after a jump of the clock: it's in (%d out)" % wash.up)
	w.clear()


func test_a_the_frame() -> void:
	var w: TryWeather = await _on()
	w.force(WeatherPlan.STORM, -0.4, 2.0, 1.0)
	await physics_frames(30)
	var u := Time.get_ticks_usec()
	for i in 200:
		w.look()
	var ms := (Time.get_ticks_usec() - u) / 200000.0
	print("  a look at the plan: %.3f ms, ten a second" % ms)
	check(ms < 1.0, "a look is cheap (%.3f ms)" % ms)


func _held(kind: StringName, day: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var news := valley.folk.news
	for p: Dictionary in valley.folk.data.people:
		var pid := StringName(p.id)
		for rid: int in (news.versions.get(pid, {}) as Dictionary):
			if news.kind_of(news.version_of(pid, rid)) == kind and int(news.record(rid).day) == day:
				out.append(pid)
				break
	return out


func test_b_slept_through() -> void:
	var w: TryWeather = await _on()
	w.clear()
	await _to(14, 21.0)
	w.force(WeatherPlan.STORM, 0.5, 3.0, 1.0)
	await physics_frames(20)
	check(_held(&"storm", 14).is_empty() and not w.raining(), "not on yet")
	var at := Vector3(-6.0, valley.folk.ground(-6.0, 0.0) + 0.02, 0.0)
	Blood.splat(valley, at, Vector3.UP, 40.0)
	await physics_frames(5)
	check(Blood.amount_near(at, 0.5) > 1.0, "blood on the street")
	# As PlayerSleep.sleep: the clock on to dawn in one step.
	_clock().pass_hours(8.5)
	Events.hours_passed.emit(8.5, &"sleep")
	valley.folk._look = 0.0
	await physics_frames(30)
	check(_clock().day == 15 and not w.raining(), "dawn, the storm over: %s" % w.report())
	var held := _held(&"storm", 14)
	check(held.size() >= 6, "the men who were up for it hold it (%d)" % held.size())
	for pid: StringName in held:
		var b := valley.folk.daybook.own_block(valley.folk._person(pid), 21.5)
		check(not String(b.get("do", "")) in ["sleep", "away"], "%s was up and in town at half past nine" % pid)
	if not held.is_empty():
		var v: Dictionary = {}
		for rid: int in (valley.folk.news.versions[held[0]] as Dictionary):
			if valley.folk.news.kind_of(valley.folk.news.version_of(held[0], rid)) == &"storm" and int(valley.folk.news.record(rid).day) == 14:
				v = valley.folk.news.version_of(held[0], rid)
		var said := WeatherTown.words(held[0], v, 15)
		check("last night" in said.to_lower(), "and it's last night's: %s" % said)
	check(Blood.amount_near(at, 0.5) < 1.0, "the rain took the blood off the street (%.1f ml left)" % Blood.amount_near(at, 0.5))


func test_c_the_seed_is_the_towns() -> void:
	# Made fresh, nothing asked of it by hand.
	Try.set_on(&"weather", false, false)
	await physics_frames(3)
	Try.set_on(&"weather", true, false)
	await physics_frames(3)
	var w := TryWeather.current
	var was := valley.folk.run_seed
	check_eq(w.plan.seed, was, "the summer's the town's run's")
	# A save made with the switch off: its town's seed comes in after the weather's made, and no weather with it.
	valley.folk.run_seed = was + 7
	w.look()
	check_eq(w.plan.seed, was + 7, "an old save's seed, put back after: the summer's made again from it")
	# A save with its weather: that's the summer, whatever the town's seed.
	w.load_dict(bytes_to_var(var_to_bytes({"plan": WeatherPlan.new(99, w.tuning).save_dict(), "hours": w.hours})))
	valley.folk.run_seed = was + 8
	w.look()
	check_eq(w.plan.seed, 99, "a save's own weather stays")
	valley.folk.run_seed = was


func test_d_off_in_the_middle_of_it() -> void:
	var w: TryWeather = await _on()
	w.clear()
	await _to(16, 14.6)
	var slow := {}
	for pid: StringName in valley.folk.people:
		var br := w.town._brain(pid)
		if br != null:
			slow[pid] = br.walk_speed
	w.force(WeatherPlan.STORM, -0.05, 2.0, 1.0)
	await physics_frames(90)
	var hurried := w.town._hurried.duplicate()
	if check(not hurried.is_empty(), "men hurrying in out of it (%s)" % [hurried]):
		check(is_equal_approx(w.town._brain(hurried[0]).walk_speed, WeatherTown.HURRY), "at a hurry")
	w.force(WeatherPlan.DUST, -0.3, 1.0, 1.0)
	await physics_frames(8)
	check(SightLight.air_m < 20.0, "and dust in the air")
	Try.set_on(&"weather", false, false)
	await physics_frames(3)
	check_eq(SightLight.air_m, INF, "off: the air's clear")
	for pid: StringName in hurried:
		var man: HumanBody = valley.folk.people.get(pid)
		if man != null and is_instance_valid(man):
			check_eq((man.get_node(^"Brain") as CivilianBrain).walk_speed, float(slow.get(pid, CivilianBrain.WALK)), "%s is back to his own pace" % pid)
	for p: Dictionary in valley.folk.data.people:
		if p.has("day") and not p.has("act"):
			check_eq(valley.folk.block_now(p, valley.folk.hour()), valley.folk.daybook.own_block(p, valley.folk.hour()), "%s's day is his own again" % p.id)
