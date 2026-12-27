extends TestCase
## Papers to serve (#2272, TownPapers, config/deputy.json `papers`), its rules on the social lab's town (the walking up, T
## and the screen are test_town_papers_valley.gd's):
## - given one at a time, the mine's only on a payday, a debt's only while it's owing;
## - served by T at the man, and his whatever he makes of it;
## - the doctor's word on it: heard, or asked and answered; a yes that wasn't so found out, once, unless it's made good first;
## - a dollar on the next wage for each he has as served, once; a debt's paid when its day comes; all of it saved.

const Run := preload("res://experiments/social_lab/lab_run.gd")
const DOC := &"doctor"

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## Sworn on day 1 (a payday Saturday) at ten, the round asked for already.
func _town(day := 1, h := 20.0) -> TownDeputy:
	t = Run.make(7, self)
	StoryState.set_fact("nolaw.deputy", true, 1, 10.0)
	_at(day, h)
	var j: TownDeputy = t.folk.badge.job
	j.asked_from = 1
	j.asked_day = day
	return j


func _at(day: int, h: float) -> void:
	t.set_clock(day, h)
	t.place_all()
	if t.folk.badge.job.asked_from > 0:
		t.folk.badge.job.asked_day = day


## Every morning's round heard of already: only what the papers bring is left.
func _no_round(j: TownDeputy) -> void:
	for k: String in j.nights:
		j.nights[k].answered = "heard"


func _ids(j: TownDeputy) -> Array:
	_no_round(j)
	return j.lines().map(func(l: Array) -> String: return l[0])


## Say all he's come to say, `g` the answer to a question of his, as TownBadge does.
func _hear(j: TownDeputy, g: StringName = &"") -> Array:
	_no_round(j)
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
			check(j.ask_keys() != "", "how to answer %s is told" % l[0])
			say = j.answer(g) + j.recount(say)
	j.said_all()
	return out


func _paper_ids(ids: Array) -> Array:
	return ids.filter(func(x: String) -> bool: return x.begins_with("deputy.paper"))


## Given the mine's paper on day 1, and served that evening if `served`.
func _given(served: bool) -> TownDeputy:
	var j := _town()
	_hear(j)
	check_eq(j.papers.in_hand(), "hundred_eighteen", "given")
	if served:
		_serve(j, &"shift_boss")
	return j


func _serve(j: TownDeputy, whom: StringName) -> void:
	j.papers.replied(TownPapers.ID, t._token(whom), t.harlan)


## The doctor's versions of everything so far gone: nobody's told him a thing.
func _untold() -> void:
	(t.folk.news.versions.get(DOC, {}) as Dictionary).clear()


func _purse_of(l: Array) -> int:
	return l.reduce(func(s: int, x: Array) -> int: return s + int((x[2] as Dictionary).get("pay", 0)), 0)


# --- Given ------------------------------------------------------------------------------------------------

func test_the_mines_paper_is_the_first_and_only_of_a_payday() -> void:
	var j := _town(3)
	check(not _paper_ids(_ids(j)).has("deputy.paper.give.hundred_eighteen"), "a Monday: the shift boss isn't in town")
	_at(8, 19.0)
	j.paid_to = 8
	check_eq(_ids(j), ["deputy.paper.give.hundred_eighteen", "deputy.paper.fee.hundred_eighteen"], "a payday")
	_hear(j)
	check_eq(j.papers.in_hand(), "hundred_eighteen", "in your coat")
	check(_ids(j).is_empty(), "one at a time")


func test_a_debts_paper_only_while_its_owing() -> void:
	var j := _town(3)
	check(_ids(j).has("deputy.paper.give"), "three weeks' board: %s" % [_ids(j)])
	t.folk.happen.money.owed.erase("townsman>landlady")
	t.folk.happen.money.owed.erase("section_hand>saloon_girl")
	check(_ids(j).is_empty(), "paid, there's nothing to sue for")


func test_nothing_without_the_badge_or_for_the_dead() -> void:
	var j := _town()
	t.folk.gone_for_good[&"shift_boss"] = true
	check(not _ids(j).has("deputy.paper.give.hundred_eighteen"), "no serving a dead man")
	t.folk.gone_for_good.erase(&"shift_boss")
	_hear(j)
	t.folk.gone_for_good[&"shift_boss"] = true
	j.papers.look()
	check_eq(j.papers.in_hand(), "", "nor carrying his about")
	StoryState.clear("nolaw.deputy")
	check(j.lines().is_empty(), "nor without the badge")


# --- Served, and the doctor's word ------------------------------------------------------------------------------

func test_a_man_on_his_way_along_the_street_can_be_served() -> void:
	var j := _given(false)
	var m: HumanBody = t._token(&"shift_boss")
	t.folk.people[&"shift_boss"] = m
	for s: StringName in [&"in", &"coming", &"going", &"called", &"away"]:
		t.folk.state[&"shift_boss"] = s
		check_eq(t.folk.happen.may_cast(&"shift_boss", TownReplies.ABOUT), s in [&"in", &"coming", &"going"], "%s" % s)
	t.folk.state[&"shift_boss"] = &"coming"
	check(not t.folk.happen.may_cast(&"shift_boss"), "(but no happening is cast with a man on the road)")
	check_eq(j.papers.in_hand(), "hundred_eighteen", "still to serve")


func test_served_and_he_has_heard() -> void:
	var j := _given(true)
	check_eq(j.papers.in_hand(), "", "out of your hands")
	var rid := int(j.papers.held.hundred_eighteen.rid)
	check_eq(String(t.folk.news.version_of(&"shift_boss", rid).get("law", "")), "served", "he'll tell it")
	_untold()
	t.folk.news._told(&"shift_boss", DOC, rid)
	(t.folk.news.version_of(DOC, rid) as Dictionary).who = &""  # (gone wrong on the way: nobody but the deputy serves papers)
	_at(2, 8.0)
	check_eq(_paper_ids(_hear(j)), ["deputy.paper.heard"], "he says so, and asks nothing")
	check(t.folk.news._said.has("%s:%d" % [DOC, rid]), "and doesn't tell you it as news after")
	_at(3, 8.0)
	check(_paper_ids(_ids(j)).is_empty(), "nor again")


func test_what_he_is_told_at_supper_he_has_in_the_morning() -> void:
	var j := _given(true)
	_untold()
	var rid := int(j.papers.held.hundred_eighteen.rid)
	t.folk.news._told(&"shift_boss", DOC, rid)
	j.look(null)
	t.folk.news.overnight()
	check(t.folk.news.version_of(DOC, rid).is_empty(), "faded, as small news told does")
	j.from_dict(bytes_to_var(var_to_bytes(j.to_dict())))
	_at(2, 8.0)
	check_eq(_paper_ids(_ids(j)), ["deputy.paper.heard"], "but it's in his book, saved with the rest")


func test_a_lie_found_out_keeps_till_he_can_say_so() -> void:
	var j := _given(false)
	_at(2, 8.0)
	_hear(j, &"nod")
	_at(3, 8.0)
	j.look(null)
	j.look(null)  # (said to him, and then heard: he's looked at once a second)
	t.folk.news.overnight()
	_at(4, 8.0)
	j.look(null)
	check_eq(_paper_ids(_ids(j)), ["deputy.paper.lied"], "a day he couldn't get to you doesn't lose it")


func test_served_and_he_has_not_heard_a_nod_a_shake_and_nothing() -> void:
	for how: Array in [[&"nod", "good", true], [&"shake", "no", false], [&"", "silent", false]]:
		var j := _given(true)
		_untold()
		_at(2, 8.0)
		check_eq(_paper_ids(_hear(j, how[0])), ["deputy.paper.asks", "deputy.paper." + how[1]], "%s" % how[0])
		check_eq(bool(j.papers.held.hundred_eighteen.known), how[2], "%s: what he has" % how[0])
		t.close()
		StoryState.clear()
	t = null


func test_not_served_and_you_say_so() -> void:
	var j := _given(false)
	_at(2, 8.0)
	check_eq(_paper_ids(_hear(j, &"shake")), ["deputy.paper.asks", "deputy.paper.no"], "find him")
	_at(3, 8.0)
	check(_paper_ids(_ids(j)).is_empty(), "he doesn't ask every day")
	_at(5, 8.0)
	check_eq(_paper_ids(_ids(j)), ["deputy.paper.asks"], "but he does ask")


func test_a_yes_that_was_not_so_comes_out() -> void:
	var j := _given(false)
	_at(2, 8.0)
	check_eq(_paper_ids(_hear(j, &"nod")), ["deputy.paper.asks", "deputy.paper.good"], "he takes your word")
	j.look(null)
	check_eq(int(j.papers.held.hundred_eighteen.told), 0, "for a day")
	_at(3, 8.0)
	j.look(null)
	check_eq(_paper_ids(_hear(j)), ["deputy.paper.lied"], "till the wagonwright's been in")
	t.folk.badge.listen()
	check_eq(t.folk.badge.heard.values().count("lied"), 1, "a lie to him")
	check_eq(j.papers.in_hand(), "hundred_eighteen", "and it's still to serve")
	check(j.papers.unpaid().is_empty(), "no dollar in it yet")
	_at(4, 8.0)
	j.look(null)
	check(_paper_ids(_ids(j)).is_empty(), "said once")


func test_a_yes_made_good_the_same_day_is_a_yes() -> void:
	var j := _given(false)
	_at(2, 8.0)
	_hear(j, &"nod")
	_at(2, 20.0)
	_serve(j, &"shift_boss")
	_at(3, 8.0)
	j.look(null)
	check(_paper_ids(_ids(j)).is_empty(), "nobody comes to complain")
	t.folk.badge.listen()
	check(not t.folk.badge.heard.values().has("lied"), "and there's no lie in it")
	check_eq(j.papers.unpaid(), ["hundred_eighteen"], "and it's paid for")


# --- The fee, and what comes of it ----------------------------------------------------------------------------------

func test_a_dollar_on_the_next_wage_once() -> void:
	var j := _given(true)
	_untold()
	_at(8, 8.0)
	_no_round(j)
	var before: Array = j.lines()
	check(not before.any(func(l: Array) -> bool: return l[0] == "deputy.wage.papers"), "not till he has it as served")
	var said := _hear(j, &"nod")
	check(said.find("deputy.wage.papers") > said.find("deputy.wage") and said.has("deputy.wage"), "your nod puts it on the wage that morning: %s" % [said])
	check(j.papers.unpaid().is_empty(), "paid")
	_at(15, 8.0)
	_no_round(j)
	check(not j.lines().any(func(l: Array) -> bool: return l[0] == "deputy.wage.papers"), "once")
	check_eq(int(TownDeputy.load_data().papers.fee_c), 100, "a dollar, as printed")


func test_a_fee_paid_for_a_lie_is_not_paid_again() -> void:
	var j := _given(false)
	_at(8, 8.0)
	check(_hear(j, &"nod").has("deputy.wage.papers"), "paid on your word")
	_at(9, 8.0)
	j.look(null)
	_hear(j)
	_serve(j, &"shift_boss")
	_at(10, 8.0)
	_hear(j, &"nod")
	check(j.papers.unpaid().is_empty(), "and served at last, there's no second dollar")


func test_caught_at_it_his_word_is_no_good_for_that_paper() -> void:
	var j := _given(false)
	_at(2, 8.0)
	_hear(j, &"nod")
	_at(3, 8.0)
	j.look(null)
	_hear(j)
	_at(8, 8.0)
	j.paid_to = 1
	var l := _hear(j, &"nod")
	check_eq(_paper_ids(l), ["deputy.paper.asks", "deputy.paper.prove"], "he doesn't take it")
	check(j.papers.unpaid().is_empty() and not l.has("deputy.wage.papers"), "and there's no dollar for it: %s" % [l])
	_at(9, 8.0)
	j.look(null)
	check_eq(_paper_ids(_hear(j)), ["deputy.paper.lied"], "a second lie's a second lie")
	_serve(j, &"shift_boss")
	_untold()
	_at(10, 8.0)
	j.look(null)
	check_eq(_paper_ids(_hear(j)), ["deputy.paper.heard"], "served at last, the man says so himself")
	check_eq(j.papers.unpaid().size(), 1, "and that's a dollar")


func test_the_badge_gone_the_paper_is_squared_up_with_the_rest() -> void:
	var j := _given(true)
	_at(2, 8.0)
	_untold()
	_hear(j, &"nod")
	var l := j.pay_off()
	check_eq(int(l[0][2].pay), 2 * 250 + 100, "two days and a paper: %s" % [l])
	j.said(l[0])
	check(j.papers.unpaid().is_empty(), "once")


func test_a_debts_paper_gets_it_paid_every_cent_counted() -> void:
	var j := _town(3)
	var m: TownMoney = t.folk.happen.money
	_hear(j)
	check_eq(j.papers.in_hand(), "board", "the landlady's")
	_serve(j, &"townsman")
	_untold()
	_at(4, 8.0)
	_hear(j, &"nod")
	var had := m.has(&"townsman")
	var hers := m.has(&"landlady")
	check(had > 0 and had < 1050, "he hasn't all of it: %d" % had)
	_at(6, 8.0)
	j.look(null)
	check_eq([m.has(&"townsman"), m.has(&"landlady"), m.debt(&"townsman", &"landlady")], [0, hers + had, 1050 - had], "what he has goes to her")
	j.look(null)
	check_eq(m.has(&"landlady"), hers + had, "once")
	check_eq(_paper_ids(_hear(j)), ["deputy.paper.came.part"], "and he tells you")
	_at(7, 8.0)
	check(not _ids(j).has("deputy.paper.came.part"), "once")


func test_it_all_keeps_through_a_save() -> void:
	var j := _given(false)
	_at(2, 8.0)
	_hear(j, &"nod")
	var snap: Dictionary = bytes_to_var(var_to_bytes(t.folk.badge.to_dict()))
	t.folk.badge.from_dict({})
	check_eq(j.papers.in_hand(), "", "gone")
	t.folk.badge.from_dict(snap)
	check_eq(j.papers.in_hand(), "hundred_eighteen", "back in your coat")
	_at(3, 8.0)
	j.look(null)
	check_eq(_paper_ids(_ids(j)), ["deputy.paper.lied"], "and the lie with it")


func test_every_answer_a_man_can_give_has_words() -> void:
	for how: String in ["takes", "sour", "throws"]:
		check(TownScript.has_words("reply.paper." + how) and TownScript.has_words("reply.paper.%s.hundred_eighteen" % how), how)
	for x: Dictionary in TownDeputy.load_data().papers.list:
		check(TownScript.has_words("deputy.paper.give." + String(x.id)) or bool(x.get("debt", false)), "%s is given with true words" % x.id)
