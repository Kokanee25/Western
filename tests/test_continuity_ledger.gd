extends TestCase
## The continuity soak's rules (#2078, ContinuityLedger.check): each one on a ledger written by hand, so a rule's
## failure is its own and quick to read. The run itself is the nightly's (tools/continuity_soak.gd).


func _ledger() -> Dictionary:
	return {"dead": {"townsman": {"body": true, "state": "dead", "stage": "in", "grave": false}},
			"alive": {"barber": {"wounds": 2}, "storekeeper": {"wounds": 0}}, "gone": ["townsman"],
			"player": {"alive": true, "wounds": 1}, "teeth": 0,
			"structures": {"saloon": {"broken": ["chair_leg"], "holes": ["wall_3"]}},
			"records": {"1": {"what": "killing", "who": "harlan", "whom": "townsman", "happen": ""},
					"2": {"what": "rough", "who": "drifter", "whom": "barber", "happen": "theft"}},
			"versions": {"barber": {"1": {"how": "told", "who": "harlan", "whom": "townsman", "down": "true", "dead": "true"}}},
			"book_out": ["barber", "storekeeper"], "in_world": ["barber", "storekeeper"]}


func _fails(after: Dictionary, morning := true, book := true) -> Array:
	return ContinuityLedger.check(_ledger(), after, morning, book)


func _rules(fs: Array) -> Array:
	return fs.map(func(f: Array) -> String: return String(f[0]))


func test_the_same_world_passes() -> void:
	check_eq(_fails(_ledger()), [], "nothing changed: no failures")


func test_the_dead_stay_dead_and_nobody_comes_back() -> void:
	var a := _ledger()
	a.dead.erase("townsman")
	a.alive["townsman"] = {"wounds": 0}
	a.in_world.append("townsman")
	var fs := _fails(a)
	check(fs.any(func(f: Array) -> bool: return f[0] == "dead" and f[1] == "townsman" and "alive" in String(f[2])), "back alive: %s" % [fs])
	check(fs.any(func(f: Array) -> bool: return "back in the world" in String(f[2])), "gone for good, back: %s" % [fs])
	var b := _ledger()
	b.dead.townsman.stage = ""
	check(_rules(_fails(b)).has("dead"), "his body's stage lost")
	var c := _ledger()
	c.dead.townsman.state = "in"
	check(_rules(_fails(c)).has("dead"), "the book has him out again")


func test_wounds_stay_on_the_town_and_harlan_heals() -> void:
	var a := _ledger()
	a.alive.barber.wounds = 1
	check(_rules(_fails(a)).has("wounds"), "a man's wound gone overnight (#2025 A2)")
	var b := _ledger()
	b.alive.erase("barber")
	b.dead["barber"] = {"state": "dead", "stage": "", "grave": false}
	b.book_out.erase("barber")
	b.in_world.erase("barber")
	check(not _rules(_fails(b)).has("wounds"), "one who died of them in the night isn't a wound lost")
	var c := _ledger()
	c.player = {"alive": true, "wounds": 0}
	check(_fails(c).is_empty(), "Harlan healing is right (A2)")
	c.player = {"alive": true, "wounds": 3}
	check(_rules(_fails(c)).has("wounds"), "Harlan worse in the morning")
	c.player = {"alive": false, "wounds": 1}
	check(_rules(_fails(c)).has("wounds"), "Harlan dead in his bed")


func test_a_tooth_is_swept_by_morning() -> void:
	var a := _ledger()
	a.teeth = 1
	check(_rules(_fails(a)).has("teeth"), "a tooth on the ground in the morning (#2025 B2)")
	check(not _rules(_fails(a, false)).has("teeth"), "not before the sweep")


func test_nothing_mends() -> void:
	var a := _ledger()
	a.structures.saloon.broken = []
	check(_rules(_fails(a)).has("structures"), "a broken chair whole again")
	var b := _ledger()
	b.structures.saloon.holes = []
	check(_rules(_fails(b)).has("structures"), "a board's holes gone")
	var c := _ledger()
	c.structures.saloon.broken = ["chair_leg", "wall_3"]
	c.structures.saloon.holes = []
	check(_fails(c).is_empty(), "the holed board burnt or broken since: more harm is no failure")


func test_the_news_and_each_mans_memory() -> void:
	var a := _ledger()
	a.records.erase("2")
	check(_rules(_fails(a)).has("news"), "the theft forgotten by the town")
	var b := _ledger()
	b.versions.barber["1"].who = ""
	check(_fails(b).any(func(f: Array) -> bool: return f[0] == "news" and f[1] == "barber"), "the barber's version lost its doer")
	var c := _ledger()
	c.versions = {}
	check(_rules(_fails(c)).has("news"), "the barber forgot it")
	var e := _ledger()
	e.versions.barber["2"] = {"how": "told", "who": "drifter", "whom": "barber", "down": "false", "dead": "false"}
	var b4 := _ledger()
	b4.versions.barber["2"] = e.versions.barber["2"]
	b4.records["2"]["small"] = true
	check(ContinuityLedger.check(b4, _ledger()).is_empty(), "small news he was only told fades overnight (TownNews.overnight)")
	b4.records["2"]["small"] = false
	check(_rules(ContinuityLedger.check(b4, _ledger())).has("news"), "big news doesn't")
	var d := _ledger()
	d.records["1"].what = "shooting"
	check(_rules(_fails(d)).has("news"), "a killing become a shooting")


func test_people_where_their_day_book_puts_them() -> void:
	var a := _ledger()
	a.in_world.erase("storekeeper")
	a.alive.erase("storekeeper")
	check(_rules(_fails(a)).has("book"), "out on his book, not in the world")
	check(not _rules(_fails(a, true, false)).has("book"), "not checked before the folk have stepped")
	check_eq(ContinuityLedger.counts([["a", "", ""], ["a", "", ""], ["b", "", ""]]), {"a": 2, "b": 1}, "counted by rule")
