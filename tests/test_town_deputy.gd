extends TestCase
## The deputy's job (#2259, TownDeputy, config/deputy.json), its rules on the social lab's town (the doctor walking up,
## the doors, the screen and the save are test_town_deputy_valley.gd's):
## - the wage: a day's pay a day served and two dollars a man, one fee a man a day, none for one let straight go; due on a
##   payday or after it, paid once, kept through a save, squared up when the badge goes;
## - the round: asked for of an evening, walked by trying its doors; what's said of it in the morning by what he's heard,
##   what you answer and what was found; a yes the open door gives the lie to is held against you;
## - the cells: his word on each man still held, and one held for nothing goes home at noon;
## - the morning's word: only what he's heard, or has in the jail's book.

const Run := preload("res://experiments/social_lab/lab_run.gd")
const DOC := &"doctor"

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## Sworn on day 2 (a Sunday) at ten.
func _town(day := 3, h := 14.0) -> TownDeputy:
	t = Run.make(7, self)
	StoryState.set_fact("nolaw.deputy", true, 2, 10.0)
	_at(day, h)
	t.folk.badge.job.d.papers.list = []  # (papers to serve are test_town_papers.gd's)
	return t.folk.badge.job


func _at(day: int, h: float) -> void:
	t.set_clock(day, h)
	t.place_all()


func _ids(j: TownDeputy, plain := false) -> Array:
	return j.lines(plain).map(func(l: Array) -> String: return l[0])


## Say all he's come to say (`g` the answer to his question).
func _hear(j: TownDeputy, g: StringName = &"") -> Array:
	var say := j.lines()
	var out: Array = []
	while not say.is_empty():
		var l: Array = say.pop_front()
		out.append(l[0])
		check(l[1] != "" and not "{" in String(l[1]), "%s has its words: %s" % [l[0], l[1]])
		var need := String(Speech.needs_of(String(l[0])).get("deputy", ""))
		check(need == "" or j.speech_deputy(need, null, {}), "%s is true as he says it (%s)" % [l[0], need])  # (or Speech turns it down: a fee went unpaid)
		j.said(l)
		if (l[2] as Dictionary).has("ask"):
			say = j.answer(g) + say
	j.said_all()
	return out


## Asked for the round on `day`, and that night's find set by hand.
func _asked(j: TownDeputy, day: int, find := {"kind": ""}) -> Dictionary:
	_at(day, 18.0)
	_hear(j)
	var n := j._night(day)
	n.find = find
	return n


# --- The wage ---------------------------------------------------------------------------------------------

func test_the_wage_is_the_days_and_the_men_paid_once() -> void:
	var j := _town(3)
	check_eq(j.wage_due(), 0, "no payday since he was sworn")
	j.booked(&"miner", "drunk")
	j.booked(&"miner", "drunk")
	j.booked(&"rancher", "theft")
	j.freed(&"rancher")
	check_eq(j._fees().size(), 1, "one fee a man a day, and none for a man let straight go")
	_at(8, 9.0)
	check_eq(j.wage_due(), 8, "Saturday 1 July: payday")
	var l: Array = j.lines().filter(func(x: Array) -> bool: return String(x[0]).begins_with("deputy.wage"))
	check_eq(l.map(func(x: Array) -> String: return x[0]), ["deputy.wage", "deputy.wage.arrests"], "the days, and the men")
	check_eq(int(l[0][2].pay), 7 * 250, "seven days at 75 dollars a month")
	check_eq(int(l[1][2].pay), 200, "and two dollars")
	check(String(l[0][1]).contains("Seventeen dollars and a half"), "in words: %s" % l[0][1])
	_hear(j)
	check_eq(j.wage_due(), 0, "paid")
	check(_ids(j).filter(func(x: String) -> bool: return x.begins_with("deputy.wage")).is_empty(), "once")
	_at(10, 9.0)
	check_eq(j.wage_due(), 0, "nor again before the next payday")
	_at(16, 9.0)
	check_eq(j.wage_due(), 15, "missed on the Saturday, he has it on the Sunday")
	check_eq(j.days_owed(15), 7 * 250, "a week's")
	check(_ids(j).has("deputy.wage.late"), "and says it's late: %s" % [_ids(j)])


func test_a_first_payday_too_soon_waits_for_the_next() -> void:
	t = Run.make(7, self)
	StoryState.set_fact("nolaw.deputy", true, 7, 10.0)
	_at(8, 9.0)
	var j: TownDeputy = t.folk.badge.job
	check_eq(j.wage_due(), 0, "sworn yesterday")
	_at(15, 9.0)
	check_eq(j.days_owed(j.wage_due()), 9 * 250, "the next: every day since")


func test_a_drunk_day_of_arrests_is_paid_for_so_many() -> void:
	var j := _town(3)
	for w: StringName in [&"miner", &"rancher", &"swede", &"section_hand", &"townsman"]:
		j.booked(w, "drunk")
	check_eq(j._fees().size(), 3, "`most_a_day`")


func test_the_badge_taken_squares_you_up() -> void:
	var j := _town(5)
	j.booked(&"miner", "theft")
	var l := j.pay_off()
	check(l.size() == 1 and l[0][0] == "deputy.wage.off" and int(l[0][2].pay) == 4 * 250 + 200, "to the day: %s" % [l])
	StoryState.clear("nolaw.deputy")
	StoryState.set_fact(TownBadge.TAKEN, 5, 5, 14.0)
	check(Speech.holds(&"deputy", "off", null) and not Speech.holds(&"deputy", "heard_round", null), "and it may be said without the badge")
	j.said(l[0])
	check(j.lines().is_empty() and j._fees().is_empty(), "nothing more of the job")


func test_the_jail_books_it() -> void:
	var j := _town(3, 20.0)
	t.folk.law.tank(t._token(&"miner"), t.harlan)
	check_eq(j.arrests.map(func(a: Dictionary) -> Array: return [a.whom, a.why]), [["miner", "drunk"]], "a drunk walked in")
	t.folk.law.jailed(t._token(&"rancher"), t.harlan, "theft", t.folk.law.sober_until(9.0))
	check_eq(j.arrests.size(), 2, "a thief")
	t.folk.law.let_go("rancher", t.harlan)
	check_eq(j.arrests.size(), 1, "let go in the next breath: no arrest")
	StoryState.clear("nolaw.deputy")
	t.folk.law.jailed(t._token(&"rancher"), t.harlan, "theft", t.folk.law.sober_until(9.0))
	check_eq(j.arrests.size(), 1, "nor any without the badge")


# --- The round ----------------------------------------------------------------------------------------------

func test_the_round_is_asked_for_once_and_stands() -> void:
	var j := _town(3, 14.0)
	check(_ids(j).is_empty(), "not of an afternoon")
	_at(3, 18.0)
	check_eq(_hear(j), ["deputy.round.ask", "deputy.round.doors"], "of an evening")
	check(_ids(j).is_empty(), "once")
	check(not j.on_round(), "not yet the hour")
	_at(3, 22.5)
	check(j.on_round() and j.wants(&"general_store") and not j.wants(&"saloon"), "after ten: its own doors")
	_at(4, 2.0)
	check(j.on_round() and t.folk.town_day() == 3, "past midnight it's the same night")
	_at(4, 22.5)
	check(j.on_round(), "and the next night, not asked again")
	StoryState.clear("nolaw.deputy")
	check(not j.on_round() and not j.try_door(&"bank", null), "not without the badge")


func test_walked_and_what_he_says_of_it() -> void:
	for how: Array in [["", "deputy.round.good"], ["door", "deputy.round.good.door"], ["lamp", "deputy.round.good.lamp"]]:
		var j := _town(3)
		var n := _asked(j, 3, {"kind": how[0], "place": "general_store", "up": true, "done": how[0] == "door"})
		_at(3, 23.0)
		check(j.try_door(&"bank", null) and not j.try_door(&"bank", null), "a door's tried once")
		check(not j.walked(n), "one door's not the street")
		if how[0] == "door":
			n.tried.append("general_store")
		else:
			j.try_door(&"general_store", null)
		check(j.walked(n), "two is")
		(t.folk.news.versions as Dictionary).erase(DOC)
		_at(4, 8.0)
		j.look(null)
		check_eq(_ids(j)[0], "deputy.round.asks", "not told: he asks")
		check_eq(_hear(j, &"nod").slice(0, 2), ["deputy.round.asks", how[1]], "%s: a nod" % how[0])
		check(not _ids(j).has("deputy.round.asks"), "asked once")
		t.close()
		StoryState.clear()
	t = null


func test_he_needs_no_telling_when_he_has_heard() -> void:
	var j := _town(3)
	var n := _asked(j, 3)
	_at(3, 23.0)
	j.try_door(&"bank", null)
	j.try_door(&"undertaker", null)
	check(int(n.round) > 0, "whoever's in heard his door tried")
	var v: Dictionary = t.folk.news._version(DOC, t.folk.news.record(int(n.round)), &"told")
	v.merge({"who": TownNews.HARLAN, "law": &"round", "rough": true}, true)
	_at(4, 8.0)
	j.look(null)
	check(Speech.holds(&"deputy", "heard_round", null), "the gate has it so")
	check_eq(_ids(j)[0], "deputy.round.heard", "he's heard: no question")


## A night not walked, its store's door left open; the storekeeper's told the doctor of it (as it was: `true_`).
func _left_open(j: TownDeputy, true_ := true) -> void:
	var n := _asked(j, 3, {"kind": "door", "place": "general_store", "up": true, "done": false})
	_at(4, 8.0)
	j.look(null)
	check(int(n.left) > 0 and not t.folk.news.version_of(&"storekeeper", int(n.left)).is_empty(), "he found it open")
	var v: Dictionary = t.folk.news.version_of(DOC, int(n.left))
	check(not v.is_empty(), "and told the doctor")
	v.who = TownNews.HARLAN if true_ else &""


func test_a_door_left_open_and_each_answer_to_it() -> void:
	for how: Array in [[&"nod", "deputy.round.lied"], [&"shake", "deputy.round.no.door"], [&"", "deputy.round.silent"]]:
		var j := _town(3)
		_left_open(j)
		check_eq(_hear(j, how[0]).slice(0, 2), ["deputy.round.asks", how[1]], "%s" % how[0])
		t.folk.badge.listen()
		check_eq(t.folk.badge.heard.values().count("lied"), 1 if how[0] == &"nod" else 0, "%s: a lie he keeps, and only a lie" % how[0])
		if how[0] == &"nod":
			var rid := int(String(t.folk.badge.heard.find_key("lied")))
			check(t.folk.news._said.has("%s:%d" % [DOC, rid]), "and doesn't tell you of it again as news, days on")
		check(t.folk.badge.due().is_empty(), "the first he lets by")
		_at(4, 18.0)
		check_eq(_ids(j), ["deputy.round.ask.again"], "asked again that evening")
		t.close()
		StoryState.clear()
	t = null


func test_a_lie_he_has_nothing_against_is_believed() -> void:
	var j := _town(3)
	_left_open(j)
	(t.folk.news.versions[DOC] as Dictionary).clear()
	check_eq(_hear(j, &"nod").slice(0, 2), ["deputy.round.asks", "deputy.round.good"], "no word of the door has come to him")


func test_the_open_door_gives_the_lie_whoever_is_blamed() -> void:
	var j := _town(3)
	_left_open(j, false)
	check_eq(_hear(j, &"nod").slice(0, 2), ["deputy.round.asks", "deputy.round.lied"], "it reached him with nobody's name on it")
	check(t.folk.news._said.has("%s:%d" % [DOC, int(j.nights["3"].left)]), "and he doesn't tell you it over again as news")


func test_two_lies_are_a_word_about_the_badge() -> void:
	var j := _town(3)
	_left_open(j)
	_hear(j, &"nod")
	var n := j._night(4)
	n.find = {"kind": "door", "place": "undertaker", "up": true, "done": false}
	_at(5, 8.0)
	j.look(null)
	var v: Dictionary = t.folk.news.version_of(DOC, int(n.left))
	v.who = TownNews.HARLAN
	_hear(j, &"nod")
	t.folk.badge.listen()
	check_eq(t.folk.badge.due().get("charge", ""), "lied", "%s" % [t.folk.badge.heard])
	check_eq(t.folk.badge._words("word", "lied", int(t.folk.badge.due().rid))[0][0], "badge.heard.lied", "with its words")


func test_the_door_that_stood_open_is_one_he_never_tried() -> void:
	var j := _town(3)
	var n := _asked(j, 3, {"kind": "door", "place": "general_store", "up": true, "done": false})
	_at(3, 23.0)
	check(not j.try_door(&"general_store", null), "an open door isn't tried, it's shut")
	j.try_door(&"bank", null)
	j.try_door(&"undertaker", null)
	_at(4, 8.0)
	j.look(null)
	(t.folk.news.version_of(DOC, int(n.left)) as Dictionary).who = TownNews.HARLAN
	check_eq(_hear(j, &"nod").slice(0, 2), ["deputy.round.asks", "deputy.round.missed"], "walked, and missed one")
	# And a night there was nothing up to find, for all it was drawn: nobody found a door open.
	var m := j._night(4)
	m.find = {"kind": "door", "place": "general_store", "up": false, "done": false}
	m["awake"] = true
	_at(5, 8.0)
	j.look(null)
	check_eq(int(m.left), 0, "you were about and it was never open")


func test_a_nights_find_is_the_nights_and_the_first_is_a_door() -> void:
	var j := _town(3)
	_at(3, 18.0)
	_hear(j)
	check_eq(j._night(3).find.kind, "door", "the first night has a door")
	var kinds := {}
	for day in range(10, 60):
		var f := j._draw_find(day)
		check_eq(JSON.stringify(f), JSON.stringify(j._draw_find(day)), "a night's the same drawn twice")
		kinds[f.kind] = true
	check(kinds.has("") and kinds.has("door") and kinds.has("lamp"), "nights differ: %s" % [kinds.keys()])


# --- The cells, and the morning's word --------------------------------------------------------------------------

func test_his_word_on_each_man_held() -> void:
	var j := _town(3, 20.0)
	t.folk.law.jailed(t._token(&"rancher"), t.harlan)
	t.folk.law.jailed(t._token(&"miner"), t.harlan, "theft", t.folk.law.sober_until(9.0))
	t.folk.law.tank(t._token(&"swede"), t.harlan)
	_at(4, 8.0)
	var l: Array = j.lines().filter(func(x: Array) -> bool: return String(x[0]).begins_with("deputy.cell"))
	check_eq(l.map(func(x: Array) -> String: return x[0]), ["deputy.cell.man", "deputy.cell.theft"], "the two he has a word on, not the drunk")
	check(String(l[0][1]).contains("noon") and String(l[1][1]).contains("nine"), "till when: %s" % [l])
	_hear(j)
	check(_ids(j).filter(func(x: String) -> bool: return x.begins_with("deputy.cell")).is_empty(), "once a man")
	check(t.folk.law.kept.has("rancher"), "held till noon")
	_at(4, 12.5)
	t.folk.law.sober_step()
	check(not t.folk.law.kept.has("rancher"), "and home then")


func test_a_shooter_is_kept() -> void:
	var j := _town(3, 20.0)
	t.folk.law.jailed(t._token(&"rancher"), t.harlan, "shooter")
	_at(4, 8.0)
	check(_ids(j).has("deputy.cell.shooter"), "%s" % [_ids(j)])
	_hear(j)
	_at(6, 8.0)
	t.folk.law.sober_step()
	check(t.folk.law.kept.has("rancher") and t.folk.law.kept.rancher.word == "hold", "for the judge")


func test_he_speaks_of_what_he_has_heard_and_the_book() -> void:
	var j := _town(3)
	_at(4, 8.0)
	check_eq(_ids(j), ["deputy.morning.quiet"], "nothing heard, the first morning: so he says")
	var r: Dictionary = t.folk.news._new_record(&"rough", Vector3.ZERO)
	r.merge({"rough": true, "law": &"looked_away", "who": TownNews.HARLAN, "whom": &"miner"}, true)
	j.look(null)
	check_eq(_ids(j), ["deputy.morning.quiet"], "a thing he's not been told of")
	t.folk.news._version(DOC, r, &"told").merge({"rough": true, "law": &"looked_away", "grave": false, "who": TownNews.HARLAN, "whom": &"miner"}, true)
	j.look(null)
	check_eq(_ids(j), ["deputy.heard.looked_away"], "told of it")
	j.arrests.append({"day": 3, "at": 0.0, "whom": "swede", "why": "drunk", "paid": false, "said": false, "name": "the Swede"})
	check_eq(_ids(j), ["deputy.heard.looked_away", "deputy.book.drunk"], "a thing against, and a thing for")
	check(_ids(j, true).is_empty(), "neither with the badge's word just said")
	_hear(j)
	check(_ids(j).is_empty(), "said")
	_at(5, 8.0)
	check(_ids(j).is_empty(), "and not again")


## Played: he stood by while two men fought, then parted them, and the doctor had both of it.
func test_standing_by_and_then_settling_it_is_settling_it() -> void:
	var j := _town(3)
	_at(4, 8.0)
	var r: Dictionary = t.folk.news._new_record(&"rough", Vector3.ZERO)
	var by := {"rough": true, "law": &"looked_away", "grave": false, "who": TownNews.HARLAN, "whom": &"miner"}
	r.merge(by, true)
	t.folk.news._version(DOC, r, &"told").merge(by, true)
	j.listen()
	check_eq(_ids(j), ["deputy.heard.looked_away"], "stood by")
	var r2: Dictionary = t.folk.news._new_record(&"happen", Vector3.ZERO)
	var quiet := {"happen": &"settled", "harlan": true, "who": &"rancher", "whom": &"miner"}
	r2.merge(quiet, true)
	t.folk.news._version(DOC, r2, &"told").merge(quiet, true)
	j.listen()
	check_eq(_ids(j), ["deputy.heard.settled"], "%s" % [j.report()])


func test_it_all_keeps_through_a_save() -> void:
	var j := _town(3)
	_asked(j, 3, {"kind": "door", "place": "general_store", "up": true, "done": false})
	_at(3, 23.0)
	j.try_door(&"bank", null)
	j.booked(&"miner", "drunk")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(t.folk.badge.to_dict()))
	var was := JSON.stringify(j.to_dict())
	t.folk.badge.from_dict({})
	check(not j.on_round() and j._fees().is_empty(), "gone")
	t.folk.badge.from_dict(snap)
	check(j.on_round() and not j.wants(&"bank") and j.wants(&"undertaker") and j._fees().size() == 1, "back: %s" % [j.report()])
	_at(8, 9.0)
	_hear(j)
	check(JSON.stringify(j.to_dict()) != was and j.wage_due() == 0, "paid")
	t.folk.badge.from_dict(JSON.parse_string(JSON.stringify(t.folk.badge.to_dict())))
	check_eq(j.wage_due(), 0, "and paid still, loaded")


func test_every_line_of_his_has_a_need_that_can_hold() -> void:
	_town(3)
	for id: String in TownScript.lines():
		if id.begins_with("deputy.") and String(id.get_slice(".", 1)) in ["morning", "round", "heard", "book", "cell", "wage", "paper", "fines", "table"]:
			var n := TownScript.says_needs(id)
			check(n.has("player") and (n.has("fact") or id.begins_with("deputy.wage.off")), "%s asks for you, and the badge" % id)
