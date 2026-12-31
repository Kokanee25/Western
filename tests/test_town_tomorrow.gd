extends TestCase
## Tomorrow remembers tonight (#2256, TownTomorrow, config/tomorrow.json), on the social lab's town (the game's
## ValleyFolk, happenings, money and script on tokens; the walking, the screen and the cell are
## test_town_tomorrow_valley.gd's):
## - when it was is said as it was;
## - a man Harlan laid out is planned for a later evening, with a friend, through a save; never the same day, never one he
##   didn't lay out, never once it's been had out; and each way it can end;
## - a debt he stepped into is the one payday asks for, and what he did about it is what's said, once;
## - a day nothing waits on is planned as it always was.

const Run := preload("res://experiments/social_lab/lab_run.gd")
const RANCHER := &"rancher"
const HIRAM := &"liveryman"
const GIRL := &"saloon_girl"
const HAND := &"section_hand"

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


func _town(day := 9, h := 20.0) -> TownHappenings:
	t = Run.make(11, self)
	_day(day, h)
	StoryState.set_fact("nolaw.deputy", true)
	return t.folk.happen


func _day(day: int, h := 20.0) -> void:
	t.set_clock(day, h)
	t.place_all()
	var hp: TownHappenings = t.folk.happen
	hp.planned_day = t.folk.town_day()
	hp.due.clear()
	hp._harlan = t.harlan  # (the lab's: its folk isn't in the tree to find him by)


func _run(s: float) -> void:
	for i in int(s * 60.0):
		t.folk.happen.step(1.0 / 60.0, t.harlan)


func _said(prefix: String) -> Array:
	return (t.folk.heard as Array).filter(func(e: Array) -> bool: return String(e[1]).begins_with(prefix))


func _answers(ans: String) -> void:
	var at: Dictionary = (t.folk.happen.d.word.mind as Dictionary).at
	at.backs_off = 99.0 if ans == "backs_off" else -99.0
	at.mouths_goes = 99.0 if ans == "mouths_goes" else -99.0
	at.mouths_stays = 99.0 if ans == "mouths_stays" else -99.0


func _due(kind: String) -> Array:
	return (t.folk.happen.due as Array).filter(func(x: Dictionary) -> bool: return x.kind == kind)


## A save written and read back as the game's is.
func _reload() -> void:
	var hp: TownHappenings = t.folk.happen
	var s: Dictionary = JSON.parse_string(JSON.stringify(hp.to_dict()))
	hp.tomorrow.laid.clear()
	hp.tomorrow.debts.clear()
	hp.from_dict(s)


## The rancher laid out on day 9, his friend beside him in the room on day 10, both up to Harlan and started.
func _come_back() -> Dictionary:
	var hp := _town()
	hp.tomorrow.put_down(RANCHER)
	_day(10, 20.0)
	t._token(HIRAM).position = t._token(RANCHER).position + Vector3(1.0, 0.0, 0.0)
	t.harlan.position = t._token(RANCHER).position + Vector3(0.0, 0.0, 1.6)
	t.folk.state[RANCHER] = &"in"
	t.folk.state[HIRAM] = &"in"
	if not check(hp.start("comeback", [String(RANCHER)]), "he comes over"):
		return {}
	return hp.running[0]


func test_when_it_was() -> void:
	var tm := _town().tomorrow
	check_eq(tm.when_words(8, 21.0, 9), "last night", "the night before")
	check_eq(tm.when_words(8, 1.5, 9), "last night", "and its small hours")
	check_eq(tm.when_words(8, 14.0, 9), "yesterday", "its afternoon")
	check_eq(tm.when_words(8, 21.0, 11), "Saturday night", "the day it was by name")
	check_eq(tm.when_words(8, 14.0, 11), "on Saturday", "and by day")
	check_eq(tm.when_words(8, 21.0, 15), "last Saturday", "a week on")
	check_eq(tm.when_words(8, 21.0, 20), "a while back", "and longer")


func test_who_you_struck_and_put_down_is_remembered() -> void:
	var hp := _town()
	Events.deed.emit(t.harlan, &"hit_fist", t._token(RANCHER), Vector3.ZERO)
	_run(1.0)
	check(hp.tomorrow.laid.is_empty(), "struck and still on his feet: nothing")
	t._token(RANCHER).limp = true
	Events.deed.emit(t._token(HIRAM), &"hit_fist", t._token(RANCHER), Vector3.ZERO)
	t.folk._ran += 10.0
	_run(1.0)
	check(hp.tomorrow.laid.is_empty(), "put down by another man: nothing")
	Events.deed.emit(t.harlan, &"hit_fist", t._token(RANCHER), Vector3.ZERO)
	_run(1.0)
	check(hp.tomorrow.laid.has("rancher") and int(hp.tomorrow.laid.rancher.n) == 1, "put down by Harlan: kept (%s)" % hp.tomorrow.laid)
	hp.tomorrow.put_down(GIRL)
	hp.tomorrow.put_down(TownDrunk.ID)
	check_eq(hp.tomorrow.laid.keys(), ["rancher"], "no woman comes for a fight, nor the town drunk")
	hp.tomorrow.even(RANCHER)
	check(hp.tomorrow.laid.is_empty(), "he's put Harlan down since: they're even")


func test_he_is_in_the_next_days_plan_and_the_days_after() -> void:
	var hp := _town()
	hp.plan(10)
	var was := hp.due.duplicate(true)
	check(_due("comeback").is_empty(), "nobody laid out, nobody comes")
	hp.tomorrow.put_down(RANCHER)
	hp.due.clear()
	hp.plan(9)
	check(_due("comeback").is_empty(), "not the same night")
	_reload()
	hp.due.clear()
	hp.plan(10)
	var x := _due("comeback")
	if not check(x.size() == 1, "the next, through a save: %s" % [hp.due]):
		return
	check(x[0].with == ["rancher"] and x[0].book == "rancher" and float(x[0].h) >= 19.0 and float(x[0].h) <= 23.2, "him, of an evening: %s" % x[0])
	check_eq(JSON.stringify(hp.due.filter(func(y: Dictionary) -> bool: return y.kind != "comeback")), JSON.stringify(was), "the day's others as they were")
	hp.due.clear()
	hp.plan(12)
	check(_due("comeback").size() == 1, "not met that evening: the ones after")
	hp.due.clear()
	hp.plan(30)
	check(_due("comeback").is_empty(), "nor for ever")


func test_he_comes_with_a_friend_and_says_when_it_was() -> void:
	var h := _come_back()
	if h.is_empty():
		return
	var hp: TownHappenings = t.folk.happen
	check(h.a == RANCHER and h.b == HIRAM and t.folk.state[RANCHER] == &"called" and t.folk.state[HIRAM] == &"called", "he and his friend: %s" % [h])
	check(not _said("tomorrow.").size(), "not a word till they're up to him")
	_run(14.0)
	check_eq(_said("tomorrow.").map(func(e: Array) -> Array: return [e[0], e[1]]),
			[["rancher", "tomorrow.back"], ["liveryman", "tomorrow.back.friend"], ["rancher", "tomorrow.back.asks"]], "his piece, his friend's, and what he wants")
	check(String(_said("tomorrow.back")[0][2]).contains("last night"), "when it was: %s" % [_said("tomorrow.back")[0]])
	check(hp.log.any(func(x: Array) -> bool: return x[0] == "keys" and x[1] == "comeback" and String(x[2]).contains("Nod")), "and how he can be answered is on the screen")
	check_eq(hp.trouble.options(t.harlan), ["easy", "get_out"], "T has a word for it")


func test_a_friend_talks_for_a_frightened_man() -> void:
	var hp := _town()
	hp.tomorrow.put_down(RANCHER)
	(t.folk.regard.dials as Dictionary)["afraid_at"] = -1.0  # (afraid of him)
	_day(10, 20.0)
	t._token(HIRAM).position = t._token(RANCHER).position + Vector3(1.0, 0.0, 0.0)
	t.harlan.position = t._token(RANCHER).position + Vector3(0.0, 0.0, 1.6)
	if not check(hp.start("comeback", ["rancher"]), "they come over"):
		return
	_run(12.0)
	check_eq(_said("tomorrow.").map(func(e: Array) -> Array: return [e[0], e[1]]),
			[["liveryman", "tomorrow.back.for_him"], ["liveryman", "tomorrow.back.asks.for_him"]], "his friend does it")


func test_each_way_it_can_end() -> void:
	for how: String in ["backs_off", "mouths_goes", "escalates", "gun", "hands", "walked", "nothing", "swings"]:
		var h := _come_back()
		if h.is_empty():
			return
		var hp: TownHappenings = t.folk.happen
		_run(14.0)
		check_eq(h.phase, "wait", "%s: he's waiting on an answer" % how)
		var want := ""
		match how:
			"backs_off", "mouths_goes", "escalates":
				_answers(how)
				hp.trouble.word(t.harlan, "easy")
				check(_said("happen.word.").is_empty() and _said("tomorrow.back.swings" if how == "escalates" else "tomorrow.back.word." + how).size() == 1, "%s: in his own words about it: %s" % [how, t.folk.heard.slice(-2)])
				want = {"backs_off": "settled", "mouths_goes": "went", "escalates": "fight"}[how]
			"gun":
				Events.deed.emit(t.harlan, &"draw", null, Vector3.ZERO)
				_run(0.1)
				want = "cowed"
			"hands":
				Events.deed.emit(t.harlan, &"hit_fist", t._token(HIRAM), Vector3.ZERO)
				_run(0.1)
				want = "fight"
			"walked":
				t.harlan.position += Vector3(0.0, 0.0, 12.0)
				_run(0.1)
				want = "walked"
			"nothing":
				_answers("backs_off")
				_run(20.0)
				want = "let_drop"
			"swings":
				_answers("escalates")
				_run(20.0)
				want = "fight"
		check(hp.running.is_empty() and t.folk.state[RANCHER] != &"called" and t.folk.state[HIRAM] != &"called", "%s: over, and both let go" % how)
		var e: Dictionary = hp.history[-1]
		check(e.kind == "comeback" and e.end == want and e.who == "rancher" and e.whom == "liveryman", "%s: kept as %s (%s)" % [how, want, e])
		hp.due.clear()
		hp.plan(11)
		check(_due("comeback").is_empty(), "%s: had out, he doesn't come again" % how)
		if how == "hands":
			hp.tomorrow.put_down(RANCHER)
			hp.due.clear()
			hp.plan(11)
			check(_due("comeback").size() == 1, "but laid out again, he does")
			hp.tomorrow.laid.rancher.came = 2
			hp.due.clear()
			hp.plan(11)
			check(_due("comeback").is_empty(), "and no more than twice")
		t.close()
		t = null


func test_owning_to_it_makes_it_up() -> void:
	var h := _come_back()
	if h.is_empty():
		return
	_run(14.0)
	var liking := float(t.folk.regard.opinions(RANCHER).liking)
	t.folk.happen.tomorrow.end_back(h, "made_up", t.harlan)
	check(_said("tomorrow.back.made_up").size() == 1 and float(t.folk.regard.opinions(RANCHER).liking) > liking, "said, and he likes Harlan the better")


func test_a_scene_puts_it_off_and_he_still_comes() -> void:
	if _come_back().is_empty():
		return
	var hp: TownHappenings = t.folk.happen
	hp.stand_aside("scene")
	check(hp.running.is_empty() and t.folk.state[RANCHER] == &"in", "back to his day")
	hp.due.clear()
	hp.plan(11)
	check(_due("comeback").size() == 1, "and it's still to be said")


func test_he_doesnt_come_with_harlan_out_of_reach() -> void:
	var hp := _town()
	check(not hp.start("comeback", ["rancher"]), "never laid out: nothing to come over for")
	hp.tomorrow.put_down(RANCHER)
	check(not hp.start("comeback", ["rancher"]), "not the same night")
	_day(10, 20.0)
	t.folk.law.kept["rancher"] = {"since": 0.0, "why": "fight", "whom": "rancher", "name": "", "folk": true}
	t.folk.state[RANCHER] = &"out"
	check(not hp.start("comeback", ["rancher"]), "not from a cell")


# --- The debt ---------------------------------------------------------------------------------------------

## The section hand's four dollars to the saloon girl, quarrelled over on `day` with Harlan 3 m off.
func _quarrel(day: int) -> Dictionary:
	var hp: TownHappenings = t.folk.happen
	_day(day, 20.5)
	hp.stand_aside("test")
	for pid: StringName in [HAND, GIRL]:
		t.folk.state[pid] = &"in"
	t._token(HAND).position = t._token(GIRL).position + Vector3(2.0, 0.0, 0.0)
	t.harlan.position = t._token(GIRL).position + Vector3(1.0, 0.0, 3.0)
	hp.running.clear()
	if not check(hp.start("dispute", [String(HAND), String(GIRL)]), "the quarrel on day %d" % day):
		return {}
	return hp.running[0]


func test_what_you_did_about_the_debt_is_what_payday_says() -> void:
	for how: String in ["word", "gun", "part", "broke", "stood_by"]:
		var hp := _town(8)
		var h := _quarrel(8)
		if h.is_empty():
			return
		check(_said("tomorrow.").is_empty(), "%s: the first time it's asked plain" % how)
		match how:
			"word":
				hp._end_dispute(h, "settled", t.harlan, "word")
			"gun":
				Events.deed.emit(t.harlan, &"draw", null, Vector3.ZERO)
				_run(0.1)
			"part":
				hp.money.cents[HAND] = 150
				_answers("backs_off")
				hp.trouble.word(t.harlan, "pay_up")
			"broke":
				hp.money.cents[HAND] = 0
				_answers("backs_off")
				hp.trouble.word(t.harlan, "pay_up")
			"stood_by":
				_run(70.0)
		var k := "section_hand>saloon_girl"
		if not check(hp.tomorrow.debts.has(k) and hp.tomorrow.debts[k].how == how, "%s: kept (%s)" % [how, hp.tomorrow.debts]):
			return
		_reload()
		# The next payday it's the debt that's asked for first (the day's own plan, with the hall's spots: the valley test).
		check_eq(hp.tomorrow.debt_first(15, func(_o: StringName, _t: StringName) -> bool: return true), k, "%s: first of them a week on" % how)
		check_eq(hp.tomorrow.debt_first(8, func(_o: StringName, _t: StringName) -> bool: return true), "", "%s: not the same day" % how)
		check_eq(hp.tomorrow.debt_first(15, func(_o: StringName, _t: StringName) -> bool: return false), "", "%s: nor if the book hasn't them together" % how)
		(t.folk.heard as Array).clear()
		h = _quarrel(15)
		if h.is_empty():
			return
		var first: Array = _said("tomorrow.debt.")
		check(first.size() == 1 and first[0][0] == "saloon_girl" and first[0][1] == "tomorrow.debt." + how, "%s: she says so: %s" % [how, first])
		if not first.is_empty():
			check(String(first[0][2]).contains("last Saturday") and String(first[0][2]).contains("two dollars and a half" if how == "part" else "four dollars") \
					and not String(first[0][2]).contains("{"), "%s: when, and how much: %s" % [how, first[0][2]])
		_run(6.0)
		var ask: Array = _said("tomorrow.debt.ask.")
		check(ask.size() == 1 and ask[0][1] == "tomorrow.debt.ask." + how and not String(ask[0][2]).contains("{"), "%s: and asks Harlan by it: %s" % [how, ask])
		check(_said("happen.debt.ask").is_empty(), "%s: not as if he'd never been in it" % how)
		check(not hp.tomorrow.debts.has(k), "%s: said once" % how)
		t.close()
		t = null


func test_a_debt_paid_off_or_never_stepped_into_isnt_asked_so() -> void:
	var hp := _town(8)
	var h := _quarrel(8)
	if h.is_empty():
		return
	hp.money.cents[HAND] = 900
	_answers("backs_off")
	hp.trouble.word(t.harlan, "pay_up")
	check(hp.money.debt(HAND, GIRL) == 0 and hp.tomorrow.debts.is_empty(), "paid in full: nothing to say next week")
	t.close()
	hp = _town(8)
	hp._end_dispute(_quarrel(8), "walk", null)
	check(hp.tomorrow.debts.is_empty(), "ended on its own, Harlan not in it")
	(t.folk.heard as Array).clear()
	_quarrel(15)
	check(_said("tomorrow.").is_empty() and _said("happen.debt.").size() == 1, "asked again as it ever was")


func test_an_older_save_has_nothing_waiting() -> void:
	var hp := _town()
	hp.tomorrow.put_down(RANCHER)
	var s := hp.to_dict()
	s.erase("tomorrow")
	hp.from_dict(s)
	check(hp.tomorrow.laid.is_empty() and hp.tomorrow.debts.is_empty(), "loads, and nothing's owed")


## Three men in the cells, and the screen said "He wants his breakfast" (played blind, #2292).
func test_more_than_one_in_the_cells_want_theirs() -> void:
	var tm: TownTomorrow = _town().tomorrow
	t.folk.law.kept["rancher"] = {"since": 0.0, "why": "drunk", "whom": "rancher", "folk": true}
	check(tm.cell_keys().begins_with("He wants"), "one: %s" % tm.cell_keys())
	t.folk.law.kept["miner"] = {"since": 0.0, "why": "drunk", "whom": "miner", "folk": true}
	check(tm.cell_keys().begins_with("They want"), "two: %s" % tm.cell_keys())
