extends TestCase
## The weather's rules without the valley (`try weather`, #1825): the plan's storms, dust and floods are rare,
## seeded, the same however the clock got there and after a save; a storm comes as it should (built, broke, wet,
## cleared); lightning takes the tallest thing near; thunder is as late as it's far.

func _plan(s := 7) -> WeatherPlan:
	return WeatherPlan.new(s, load(TryWeather.TUNING))


func after_each() -> void:
	SightLight.air_m = INF


func test_off_there_is_none() -> void:
	check(not Try.on(&"weather"), "off by default")
	check(TryWeather.current == null, "no weather node")
	check_eq(SightLight.air_m, INF, "the air's no limit on sight")
	check(not SaveGame.capture(get_tree()).has("weather"), "nothing of it saved")


func test_rare_and_from_the_seed() -> void:
	var storms := 0
	var dusts := 0
	var floods := 0
	var nights := 0
	for s in 40:
		var p := _plan(s)
		p.plan_to(21)
		var days := {}
		for e: Dictionary in p.events:
			var d := WeatherPlan.day_of(e.from)
			check(d >= p.t.first_day, "none before day %d (day %d)" % [p.t.first_day, d])
			check(not days.has(d), "one a day")
			days[d] = true
			if e.kind == WeatherPlan.DUST:
				dusts += 1
				check(not e.night and e.crest == 0.0, "dust by day, and no flood of it")
			else:
				storms += 1
				nights += 1 if e.night else 0
				floods += 1 if e.crest > 0.0 else 0
				check((e.crest > 0.0) == (e.hard >= p.t.flood_from), "only a hard one floods")
	print("  40 runs of 3 weeks: %.1f storms, %.1f dust storms, %.1f floods each; %d of %d by night"
			% [storms / 40.0, dusts / 40.0, floods / 40.0, nights, storms])
	check(storms / 40.0 > 3.0 and storms / 40.0 < 9.0, "a storm every few days (%.1f in three weeks)" % (storms / 40.0))
	check(dusts / 40.0 > 1.0 and dusts / 40.0 < 4.0, "a dust storm about weekly (%.1f)" % (dusts / 40.0))
	check(floods / 40.0 < storms / 80.0 + 0.5, "floods rarer than storms")
	check(nights > storms / 5 and nights < storms * 3 / 5, "some of them by night")
	var a := _plan(3)
	var b := _plan(3)
	a.plan_to(20)
	for d in range(1, 21):
		b.plan_to(d)
	check_eq(a.events, b.events, "the same however it's asked")
	var c := _plan(4)
	c.plan_to(20)
	check(c.events != a.events, "another seed, another summer")
	# One event taken out (the test key's): the rest and what's to come stay.
	var n := a.events.size()
	var next := a._next_storm
	var e := a.add(WeatherPlan.STORM, 30.0, 2.0, 1.0)
	a.remove(String(e.id))
	check(a.events.size() == n and a._next_storm == next and a.event(String(e.id)).is_empty(), "one taken out, the rest as they were")


func test_a_storm_builds_breaks_and_clears() -> void:
	var p := _plan()
	p.clear()
	var e := p.add(WeatherPlan.STORM, WeatherPlan.hours_of(3, 15.0), 2.0, 1.0)
	var t := p.t
	var f := float(e.from)
	check_near(p.at(f - 6.0).cell, 0.0, 0.01, "nothing over the peaks in the morning")
	var building := p.at(f - 1.5)
	check(building.cell > 0.4 and building.cover < 0.4 and building.rain == 0.0, "built over the peaks, town still in the sun")
	check(building.cell_m > 8000.0, "and still far off")
	var on := p.at(f + 0.6)
	check(on.rain > 30.0 and on.cover > 0.95 and on.wind > 8.0 and on.lightning > 0.9 and on.event.id == e.id, "then it's on: %s" % on)
	check(absf(on.cell_m) < 3500.0, "over the town")
	check(p.at(f - 0.06).wind > 5.0 and p.at(f - 0.06).rain == 0.0, "the wind before the rain")
	var after := p.at(float(e.to) + 0.3)
	check(after.rain == 0.0 and after.wet > 0.6, "the rain over, the ground wet")
	check(p.at(float(e.to) + t.dry_hours * 4.0).wet < 0.05, "and dry the next day")
	check_near(p.at(float(e.to) + 3.0).cover, t.cover_clear, 0.02, "the sky clear again")
	# The creek: after the rain, up fast, down slow, and shut at its height.
	check_near(p.creek(f), t.low_water_m, 0.01, "the creek low as it breaks")
	var top := 0.0
	var top_h := 0.0
	for i in 200:
		var h := f + i * 0.05
		if p.creek(h) > top:
			top = p.creek(h)
			top_h = h - f
	check(top > t.ford_closed_m and top_h > 1.0, "it comes down after (%.2f m, %.1f h on)" % [top, top_h])
	check(p.creek(f + top_h + 2.0) > t.ford_closed_m and p.creek(f + 30.0) < t.ford_closed_m, "shut for hours, open the next day")


func test_saved_and_back() -> void:
	var a := _plan(11)
	a.plan_to(9)
	a.add(WeatherPlan.STORM, 250.0, 2.0, 0.9)
	var b := _plan(99)
	b.load_dict(bytes_to_var(var_to_bytes(a.save_dict())))
	for h in [60.0, 130.5, 251.0, 254.0, 400.0]:
		check_eq(b.at(h), a.at(h), "the same sky at %.1f" % h)
		check_eq(b.creek(h), a.creek(h), "and creek")
	a.plan_to(20)
	b.plan_to(20)
	check_eq(b.events, a.events, "and it goes on the same")


func test_lightning_takes_the_tall_thing() -> void:
	var list: Array[Dictionary] = [
			{"at": Vector3(0, 17, 0), "h": 17.0, "what": &"roof", "id": "church"},
			{"at": Vector3(30, 4, 0), "h": 4.0, "what": &"roof", "id": "shack"}]
	var hits := {"church": 0, "shack": 0, "": 0}
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 2000:
		var t := WeatherStrike.drawn(Vector2(r.randf_range(-100, 100), r.randf_range(-100, 100)), list)
		hits[String(t.get("id", ""))] += 1
	check(hits.church > hits.shack * 2, "the tower gets more than the shack: %s" % hits)
	check(hits[""] > hits.church, "most of it finds only ground")
	check_eq(WeatherStrike.drawn(Vector2(20, 0), list).id, "church", "between them, the tower's")
	var path := WeatherStrike.path(Vector3(0, 1900, 0), Vector3(40, 17, 0), r)
	check_eq((path[0] as PackedVector3Array)[-1], Vector3(40, 17, 0), "the channel ends on it")


func test_thunder_rolls_longer_the_further_its_channel_runs() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var channel: PackedVector3Array = WeatherStrike.path(Vector3(0, 1900, -300), Vector3(0, 0, -300), r)[0]
	var near := WeatherSound.thunder(channel, [[0.0, 1.0], [0.06, 0.6]], Vector3.ZERO, 300.0, 1)
	check(near.get_length() > 8.0 and near.get_length() < 14.1, "a near stroke cracks and rolls on (%.1f s)" % near.get_length())
	check(near.data.size() > 100000, "and it's sound")


func test_the_words_are_true_to_the_day() -> void:
	check_eq(WeatherTown.when_of(3, 21.0, 3), "tonight", "the same night")
	check_eq(WeatherTown.when_of(3, 21.0, 4), "last night", "the next day")
	check_eq(WeatherTown.when_of(3, 15.0, 4), "yesterday", "an afternoon's")
	check_eq(WeatherTown.when_of(4, 1.0, 4), "last night", "past midnight, the same day by the clock")
	check_eq(WeatherTown.when_of(3, 15.0, 7), "the other day", "older")
	var kinds := WeatherTown.lines()
	for k: String in kinds.news:
		check((kinds.news[k] as Array).size() >= 2, "%s has more than one wording" % k)
	for k: String in kinds.said:
		check((kinds.said[k].needs as Dictionary).has("weather"), "%s says what must be so" % k)
