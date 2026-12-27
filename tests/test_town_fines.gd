extends TestCase
## The county's money (#2272, TownFines, config/deputy.json `fines` and `table`), its rules on the social lab's town (T, the
## screen and the real purse are test_town_fines_valley.gd's):
## - a man at fists today can be fined, once: he pays, won't, or hasn't it; every cent goes from pocket to purse to book;
## - turned in, it's in the book and nobody minds; kept and never heard of, it's yours;
## - kept and heard of, it's asked about again, then a charge against the badge and stopped out of the wage, once;
## - the card table's fee, asked for once a month, and the barkeep says when he's paid it; all of it saved.

const Run := preload("res://experiments/social_lab/lab_run.gd")
const DOC := &"doctor"
const MAN := &"miner"

var t: RefCounted
var j: TownDeputy
var f: TownFines
var purse: PlayerPurse


func after_each() -> void:
	StoryState.clear()
	if purse != null:
		purse.free()
		purse = null
	j = null
	f = null
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## Sworn on `sworn` at ten, the round asked for already, no papers out; `h` o'clock on `day`.
func _town(day := 3, h := 20.0, sworn := 2) -> void:
	t = Run.make(7, self)
	StoryState.set_fact("nolaw.deputy", true, sworn, 10.0)
	j = t.folk.badge.job
	f = j.fines
	j.d.papers.list = []
	j.asked_from = 1
	purse = PlayerPurse.new()
	purse.cents = 1000
	f.purse = purse
	_at(day, h)


func _at(day: int, h: float) -> void:
	t.set_clock(day, h)
	t.place_all()
	j.asked_day = day
	j.look(null)


func _lines() -> Array:
	for k: String in j.nights:
		j.nights[k].answered = "heard"
	return j.lines()


## What of the county's he has to say now.
func _ids() -> Array:
	return _county(_lines().map(func(l: Array) -> String: return l[0]))


func _county(ids: Array) -> Array:
	return ids.filter(func(x: String) -> bool: return x.begins_with("deputy.fines") or x.begins_with("deputy.table"))


## Say all he's come to say, `g` the answers to what he asks, in turn (the last for any more), as TownBadge does.
func _hear(g: Array = [&""]) -> Array:
	var say := _lines()
	var out: Array = []
	while not say.is_empty():
		var l: Array = say.pop_front()
		out.append(l[0])
		check(l[1] != "" and not "{" in String(l[1]), "%s has its words: %s" % [l[0], l[1]])
		var need := String(Speech.needs_of(String(l[0])).get("deputy", ""))
		check(need == "" or j.speech_deputy(need, null, {}), "%s is true as he says it (%s)" % [l[0], need])
		j.said(l)
		if (l[2] as Dictionary).has("ask"):
			check(j.ask_keys() != "", "how to answer %s is told" % l[0])
			var a: StringName = g[0]
			if g.size() > 1:
				g = g.slice(1)
			say = j.answer(a) + j.recount(say)
	j.said_all()
	return out


## `whom` has been at fists, and pays his fine.
func _fine(whom := MAN) -> Dictionary:
	t.folk.happen.money.cents[whom] = 900
	f.offence(whom)
	f._take(t._token(whom), t.harlan, int(j.d.fines.fight_c), "fight")
	f.answered(whom)
	return f.takes[-1]


## The doctor's versions of everything so far gone: nobody's told him a thing.
func _untold() -> void:
	(t.folk.news.versions.get(DOC, {}) as Dictionary).clear()
	j.marked.clear()


func _tell(e: Dictionary) -> void:
	t.folk.news._told(StringName(e.whom), DOC, int(e.rid))


## All the money there is: the town's pockets, Harlan's purse, the county's book.
func _all() -> int:
	var hp: TownHappenings = t.folk.happen
	return hp.money.cents.values().reduce(func(s: int, c: int) -> int: return s + c, 0) + purse.cents + hp.money.county


# --- Taken ------------------------------------------------------------------------------------------------

func test_a_fight_in_town_is_a_fine_that_day_only() -> void:
	_town()
	var hp: TownHappenings = t.folk.happen
	hp.offence([MAN, &"drifter"])
	check_eq(f.offences.keys(), [MAN, &"drifter"], "both to be fined")
	f.answered(&"drifter")
	check_eq(f.offences.keys(), [MAN], "one jailed for it: that's answered")
	_at(4, 9.0)
	check(f.offences.is_empty(), "nobody's fined for yesterday's")
	StoryState.clear("nolaw.deputy")
	hp.offence([MAN])
	check(f.offences.is_empty(), "nor by a man with no badge")


func test_every_answer_and_every_cent() -> void:
	_town()
	var hp: TownHappenings = t.folk.happen
	var seen := {}
	for i in 60:
		var pid: StringName = [MAN, &"loudmouth", &"drifter", &"liveryman"][i % 4]
		hp.rng.seed = i
		hp.money.cents[pid] = 100 if i % 5 == 0 else 900
		var all := _all()
		var had := hp.money.has(pid)
		var mine := purse.cents
		f.offence(pid)
		f.replied(TownFines.FINE, t._token(pid), t.harlan)
		var paid: bool = purse.cents == mine + 300
		check_eq(_all(), all, "nothing made or lost")
		check_eq(hp.money.has(pid), had - (300 if paid else 0), "out of his pocket, or not")
		check(paid != f.refused.has(pid), "%s: paid, or there's G for it" % pid)
		check_eq(hp.fighters.has(String(pid)), not paid, "%s: a man who won't pay can be taken in" % pid)
		check(had >= 300 or not paid, "he can't pay what he hasn't got")
		seen["paid" if paid else ("broke" if had < 300 else "wont")] = true
		f.answered(pid)
		hp.fighters.clear()
	check_eq(seen.size(), 3, "they pay, won't and can't: %s" % [seen.keys()])
	for k: String in ["fine.pays", "fine.sour", "fine.wont", "fine.broke", "table.pays", "table.sour", "table.broke"]:
		check(TownScript.has_words("reply." + k), k)


# --- Turned in, or kept -----------------------------------------------------------------------------------------

func test_turned_in_is_in_the_book() -> void:
	_town()
	var e := _fine()
	_tell(e)
	check_eq(purse.cents, 1300, "in your purse")
	check_eq(f.in_pocket(), 300, "the county's")
	_at(4, 8.0)
	var all := _all()
	check_eq(_county(_hear([&"nod"])), ["deputy.fines.asks", "deputy.fines.in"], "asked, and handed over")
	check_eq([purse.cents, t.folk.happen.money.county, _all()], [1000, 300, all], "all of it, once")
	check_eq(f.in_pocket(), 0, "none of it on you")
	_at(5, 8.0)
	check(_ids().is_empty(), "and that's that")
	t.folk.badge.listen()
	check(not t.folk.badge.heard.values().has("kept"), "nothing against you")


func test_nobody_has_told_him_so_he_does_not_ask() -> void:
	_town()
	_fine()
	_untold()
	_at(4, 8.0)
	check(_ids().is_empty(), "he's heard of no fight and no fine")
	_hear()
	_at(8, 8.0)
	_untold()
	j.paid_to = 8
	check_eq(_county(_hear([&"shake"])), ["deputy.fines.asks.payday", "deputy.fines.no"], "but he asks of a payday, and there's none, you say")
	for day in [9, 10, 11]:
		_untold()
		_at(day, 8.0)
		check(_ids().is_empty(), "never heard of")
	check_eq([purse.cents, f.owing()], [1300, 0], "three dollars to the good")


func test_denied_and_heard_and_given_up() -> void:
	_town()
	_tell(_fine())
	_at(4, 8.0)
	check_eq(_county(_hear([&"shake", &"nod"])), ["deputy.fines.asks", "deputy.fines.heard", "deputy.fines.late"], "asked twice")
	check_eq([purse.cents, t.folk.happen.money.county, f.owing()], [1000, 300, 0], "you forgot")
	t.folk.badge.listen()
	check(not t.folk.badge.heard.values().has("kept"), "nothing against you")


func test_denied_twice_is_a_charge_and_stopped_out_of_your_pay_once() -> void:
	for g: StringName in [&"shake", &""]:
		_town(5, 20.0, 5)
		_tell(_fine())
		_at(6, 8.0)
		check_eq(_county(_hear([&"shake", g])).slice(-1), ["deputy.fines.kept" if g == &"shake" else "deputy.fines.mum"], "he doesn't believe it")
		t.folk.badge.listen()
		check_eq(t.folk.badge.heard.values().count("kept"), 1, "a charge")
		check_eq(String(t.folk.badge.due().get("charge", "")), "kept", "and he'll come about it")
		check_eq(purse.cents, 1300, "still yours")
		_at(8, 8.0)
		var all := _all()
		var said := _hear()
		check(said.find("deputy.wage.stopped") > said.find("deputy.wage"), "stopped as he pays you: %s" % [said])
		check_eq([purse.cents, t.folk.happen.money.county], [1300 + 4 * 250 - 300, 300], "the days, less the three dollars")
		check_eq(_all(), all + 4 * 250, "and nothing else made")
		check_eq(f.owing(), 0, "square")
		_at(15, 8.0)
		check(not _hear().has("deputy.wage.stopped"), "once")
		await after_each()


func test_denied_first_and_heard_of_after() -> void:
	_town(7, 20.0)
	var e := _fine()
	_untold()
	_at(8, 8.0)
	j.paid_to = 8
	check_eq(_county(_hear([&"shake"])).slice(-1), ["deputy.fines.no"], "he takes your word")
	_at(9, 8.0)
	check_eq(f.owing(), 0, "for as long as nobody says")
	_tell(e)
	j.look(null)
	j.look(null)
	t.folk.badge.listen()
	check_eq([f.owing(), t.folk.badge.heard.values().count("kept")], [300, 1], "till somebody does: once")


func test_the_wrong_name_on_it_is_still_a_fine() -> void:
	_town()
	var e := _fine()
	_tell(e)
	t.folk.news.versions[DOC][int(e.rid)].whom = &"drifter"
	j.look(null)
	check(f._heard(e), "the money's what he's heard of")
	_at(4, 8.0)
	var said := _lines()
	j.said(said.filter(func(l: Array) -> bool: return l[0] == "deputy.fines.asks")[0])
	var l: Array = j.answer(&"shake")[-1]
	check(l[0] == "deputy.fines.heard" and t.folk.news.name_of(&"drifter") in String(l[1]), "and he says the name he was told: %s" % l[1])


func test_what_he_is_told_at_supper_he_has_in_the_morning() -> void:
	_town()
	var e := _fine()
	_tell(e)
	j.look(null)
	t.folk.news.overnight()
	check(t.folk.news.version_of(DOC, int(e.rid)).is_empty() or t.folk.news.version_of(DOC, int(e.rid)).how == &"saw", "small news told fades")
	_at(4, 8.0)
	check_eq(_ids(), ["deputy.fines.asks"], "it's in his book")


func test_he_asks_for_the_fighting_he_heard_of() -> void:
	_town()
	_fine()
	_untold()
	var a: HumanBody = t._token(MAN)
	var b: HumanBody = t._token(&"drifter")
	t.folk.news.happen(&"fist_fight", a, b, a.global_position, "nothing much", [a, b], [a, b], null)
	var r: Dictionary = t.folk.news.records[-1]
	t.folk.news._told(MAN, DOC, int(r.id))
	_at(4, 8.0)
	check_eq(_ids(), ["deputy.fines.asks"], "nobody's told him of a fine, but there was a fight")


func test_a_spent_fine_cannot_be_handed_over() -> void:
	_town()
	_tell(_fine())
	purse.cents = 120
	_at(4, 8.0)
	check_eq(_county(_hear([&"nod", &"nod"])), ["deputy.fines.asks", "deputy.fines.spent"], "a nod's no good with an empty purse")
	check_eq([purse.cents, t.folk.happen.money.county, f.owing()], [120, 0, 300], "it's owed")


func test_the_badge_going_it_comes_off_what_you_are_owed() -> void:
	for days: int in [1, 3]:
		_town(3, 20.0, 3)
		var e := _fine()
		_tell(e)
		_at(3 + days - 1, 21.0)
		var l: Array = j.pay_off()[0]
		var due := days * 250
		check_eq(String(l[0]), "deputy.wage.off." + ("less" if due > 300 else "none"), "%d days" % days)
		check(l[1] != "" and not "{" in String(l[1]), "in words: %s" % l[1])
		var all := _all()
		j.said(l)
		check_eq(purse.cents, 1300 + maxi(due - 300, 0), "what's over")
		check_eq(t.folk.happen.money.county, mini(300, due), "the rest in the book")
		check_eq(_all(), all + due, "every cent")
		await after_each()


# --- The card table's fee -------------------------------------------------------------------------------------------

func test_the_tables_fee_once_a_month() -> void:
	_town(7, 14.0)
	check(_ids().is_empty(), "June: he's nothing to ask for")
	_at(8, 14.0)
	j.paid_to = 8
	check_eq(_county(_hear()), ["deputy.table.ask"], "the first of July")
	check(_ids().is_empty(), "asked")
	_at(9, 8.0)
	check_eq(_county(_hear([&"shake"])), ["deputy.table.asks", "deputy.table.no"], "not got yet")
	t.folk.happen.money.cents[TownFines.KEEPER] = 2000
	check(f._to_collect(), "T at the barkeep")
	var all := _all()
	f.replied(TownFines.TABLE, t._token(TownFines.KEEPER), t.harlan)
	check_eq([purse.cents, t.folk.happen.money.has(TownFines.KEEPER), _all()], [1500, 1500, all], "five dollars")
	check(not f._to_collect(), "once")
	_at(10, 8.0)
	check_eq(_county(_hear([&"nod"])), ["deputy.table.asks", "deputy.table.in"], "in the book")
	check_eq([purse.cents, t.folk.happen.money.county], [1000, 500], "all of it")
	_at(12, 8.0)
	check(_ids().is_empty(), "till next month")
	_at(39, 14.0)
	j.paid_to = 39
	check(_ids().has("deputy.table.ask"), "the first of August")


func test_the_tables_fee_goes_before_another_paper() -> void:
	_town(8, 14.0)
	j.paid_to = 8
	t.folk.badge.job.d.papers.list = [{"id": "board", "whom": "townsman", "by": "landlady", "debt": true}]
	check(not j.papers._next().is_empty(), "he's a paper to give as well")
	check_eq(_ids(), ["deputy.table.ask"], "the table's first: a paper keeps")


func test_the_barkeep_says_he_paid_it() -> void:
	_town(8, 14.0)
	j.paid_to = 8
	_hear()
	t.folk.happen.money.cents[TownFines.KEEPER] = 2000
	f.replied(TownFines.TABLE, t._token(TownFines.KEEPER), t.harlan)
	_untold()
	_at(9, 8.0)
	check_eq(_county(_hear([&"shake"])), ["deputy.table.asks", "deputy.table.no"], "you say you haven't it")
	j.look(null)
	check_eq(f.owing(), 0, "for a day")
	_at(10, 8.0)
	j.look(null)
	check_eq(f.owing(), 500, "then he's asked the barkeep")
	t.folk.badge.listen()
	check_eq(String(t.folk.badge.due().get("charge", "")), "kept", "a charge")


func test_got_late_or_with_no_barkeep() -> void:
	_town(8, 14.0)
	j.paid_to = 8
	_hear()
	for day in [9, 10, 11]:
		_at(day, 8.0)
		_hear([&"shake"])
	_at(12, 8.0)
	check(_ids().is_empty(), "asked three mornings, he leaves it")
	t.folk.happen.money.cents[TownFines.KEEPER] = 2000
	f.replied(TownFines.TABLE, t._token(TownFines.KEEPER), t.harlan)
	_at(13, 8.0)
	check_eq(_county(_hear([&"nod"])), ["deputy.table.asks", "deputy.table.in"], "got after all: he takes it")
	await after_each()
	_town(8, 14.0)
	j.paid_to = 8
	_hear()
	t.folk.gone_for_good[TownFines.KEEPER] = true
	_at(9, 8.0)
	check(_ids().is_empty(), "nobody to get it from")


func test_an_empty_till_is_asked_again_tomorrow() -> void:
	_town(8, 14.0)
	j.paid_to = 8
	_hear()
	t.folk.happen.money.cents[TownFines.KEEPER] = 100
	f.replied(TownFines.TABLE, t._token(TownFines.KEEPER), t.harlan)
	check(purse.cents == 1000 and not f._to_collect(), "not today")
	_at(9, 14.0)
	check(f._to_collect(), "tomorrow")


# --- Saved ----------------------------------------------------------------------------------------------------------

func test_it_all_keeps_through_a_save() -> void:
	_town(7, 20.0)
	var e := _fine()
	_untold()
	_at(8, 8.0)
	j.paid_to = 8
	_hear([&"shake"])
	_fine(&"drifter")
	t.folk.happen.money.county_in(125, "miner")
	var badge: Dictionary = bytes_to_var(var_to_bytes(t.folk.badge.to_dict()))
	var money: Dictionary = bytes_to_var(var_to_bytes(t.folk.happen.money.to_dict()))
	var table := f.table.duplicate()
	f.takes = []
	f.table = {}
	t.folk.happen.money.county = 0
	t.folk.badge.from_dict(badge)
	t.folk.happen.money.from_dict(money)
	check_eq(f.takes.map(func(x: Dictionary) -> String: return x.state), ["denied", "held"], "one denied, one on you")
	check_eq(f.table, table, "the month's fee as it was")
	check_eq(t.folk.happen.money.county, 125, "the book")
	_tell(e)
	j.look(null)
	check_eq(f.owing(), 300, "and it still comes out")


func test_the_figures_are_the_printed_ones() -> void:
	var d := TownDeputy.load_data()
	check(int(d.fines.fight_c) >= 100 and int(d.fines.fight_c) <= 1000, "Caldwell: from one to ten dollars")
	check_eq(int(d.table.fee_c), 500, "Dodge: five dollars a month a table")
